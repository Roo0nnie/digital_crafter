#!/usr/bin/env node
// Builds a store release: an Android App Bundle or an iOS IPA.
//
//   node scripts/build-release.mjs --platform android --env prod
//   node scripts/build-release.mjs --platform ios --env staging \
//     --export-options build/ExportOptions.plist
//   node scripts/build-release.mjs --platform android --env prod --dry-run
//
// The release workflow (.github/workflows/mobile-release.yml) runs exactly
// this, so a local release and a CI release are the same build. It:
//
//   1. reads the version from pubspec.yaml (X.Y.Z+N), and with --tag checks
//      the tag is mobile-vX.Y.Z, so a tag cannot ship a different version;
//   2. checks config/<env>.json with test/core/config/release_config_test.dart
//      (the file is gitignored, so nothing else checks it before the build);
//   3. builds with that config, passes the version to Dart as APP_VERSION /
//      APP_BUILD_NUMBER (the Sentry release name), and writes Dart debug
//      symbols to build/symbols/<platform> for crash symbolication.
//
// --dry-run does steps 1 and 2 and prints the build command.

import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const usage =
  'Usage: node scripts/build-release.mjs --platform android|ios --env staging|prod\n' +
  '         [--config <file>] [--tag mobile-vX.Y.Z] [--export-options <plist>] [--dry-run]';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function fail(message) {
  console.error(`build-release: ${message}`);
  process.exit(1);
}

function parseArgs(argv) {
  const args = { dryRun: false };
  const value = (i, flag) => {
    const v = argv[i];
    if (v === undefined || v.startsWith('--')) fail(`${flag} needs a value\n${usage}`);
    return v;
  };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--dry-run') args.dryRun = true;
    else if (arg === '--platform') args.platform = value(++i, arg);
    else if (arg === '--env') args.env = value(++i, arg);
    else if (arg === '--config') args.config = value(++i, arg);
    else if (arg === '--tag') args.tag = value(++i, arg);
    else if (arg === '--export-options') args.exportOptions = value(++i, arg);
    else if (arg === '--help' || arg === '-h') {
      console.log(usage);
      process.exit(0);
    } else fail(`unknown argument ${arg}\n${usage}`);
  }
  if (!['android', 'ios'].includes(args.platform)) fail(`--platform must be android or ios\n${usage}`);
  // dev is for flutter run: its config has no API_BASE_URL and an id suffix.
  if (!['staging', 'prod'].includes(args.env)) fail(`--env must be staging or prod\n${usage}`);
  if (args.exportOptions && args.platform !== 'ios') fail('--export-options is for --platform ios');
  return args;
}

function pubspecVersion() {
  const pubspec = fs.readFileSync(path.join(root, 'pubspec.yaml'), 'utf8');
  const match = /^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$/m.exec(pubspec);
  if (!match) fail('pubspec.yaml version must look like 1.2.3+4');
  return { name: match[1], number: match[2] };
}

function run(command, args, env) {
  const options = { cwd: root, stdio: 'inherit', env: { ...process.env, ...env } };
  // flutter is a .bat on Windows, which only runs through a shell. Node warns
  // when args are passed alongside shell: true, so quote them into one line.
  // The command stays bare: flutter.bat finds its SDK from how it was called.
  const result =
    process.platform === 'win32'
      ? spawnSync([command, ...args.map(a => `"${a.replaceAll('"', '\\"')}"`)].join(' '), {
          ...options,
          shell: true,
        })
      : spawnSync(command, args, options);
  if (result.error) fail(result.error.message);
  if (result.status !== 0) process.exit(result.status ?? 1);
}

const args = parseArgs(process.argv.slice(2));
const version = pubspecVersion();

if (args.tag !== undefined && args.tag !== `mobile-v${version.name}`) {
  fail(
    `tag ${args.tag} does not match pubspec.yaml version ${version.name}. ` +
      `Bump the pubspec (and the build number) or tag mobile-v${version.name}.`,
  );
}

const config = args.config ?? `config/${args.env}.json`;
if (!fs.existsSync(path.join(root, config))) {
  fail(`${config} not found. Copy config/${args.env}.example.json and fill it in (see config/README.md).`);
}

console.log(`Checking ${config} for ${args.env}...`);
run('flutter', ['test', 'test/core/config/release_config_test.dart'], {
  RELEASE_CONFIG: config,
  RELEASE_ENV: args.env,
});

const buildArgs = [
  'build',
  args.platform === 'android' ? 'appbundle' : 'ipa',
  '--release',
  `--dart-define-from-file=${config}`,
  `--dart-define=APP_VERSION=${version.name}`,
  `--dart-define=APP_BUILD_NUMBER=${version.number}`,
  `--split-debug-info=build/symbols/${args.platform}`,
];
if (args.exportOptions) buildArgs.push(`--export-options-plist=${args.exportOptions}`);

if (args.dryRun) {
  console.log(`Would run: flutter ${buildArgs.join(' ')}`);
  process.exit(0);
}

console.log(`Building ${args.platform} ${args.env} ${version.name}+${version.number}...`);
run('flutter', buildArgs);

console.log(
  args.platform === 'android'
    ? 'Bundle: build/app/outputs/bundle/release/app-release.aab'
    : 'IPA: build/ios/ipa/',
);
console.log(`Debug symbols: build/symbols/${args.platform} (keep them: crash reports need them)`);
