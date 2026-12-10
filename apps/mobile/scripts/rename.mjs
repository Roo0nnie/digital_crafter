#!/usr/bin/env node
// Renames the app: bundle id (Android applicationId + namespace, iOS
// PRODUCT_BUNDLE_IDENTIFIER) and product name (launcher label, iOS display
// name, AppInfo.name, APP_NAME in config/*.json).
//
//   node scripts/rename.mjs --id com.acme.shop --name "Acme Shop"
//   node scripts/rename.mjs --id com.acme.shop --name "Acme Shop" --dry-run
//
// Run it once, before the first store upload: a published bundle id can
// never change. It reads the current values from android/app/build.gradle.kts,
// so running it again with new values works too.

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const usage =
  'Usage: node scripts/rename.mjs --id com.acme.shop --name "Acme Shop" [--dry-run]';

function parseArgs(argv) {
  const args = { dryRun: false };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--dry-run') args.dryRun = true;
    else if (arg === '--id') args.id = argv[++i];
    else if (arg === '--name') args.name = argv[++i];
    else if (arg === '--root') args.root = argv[++i];
    else if (arg === '--help' || arg === '-h') {
      console.log(usage);
      process.exit(0);
    } else fail(`Unknown argument: ${arg}\n${usage}`);
  }
  return args;
}

function fail(message) {
  console.error(message);
  process.exit(1);
}

const args = parseArgs(process.argv.slice(2));
if (!args.id || !args.name) fail(usage);

// Reverse-DNS, lowercase, at least two segments. Lowercase and underscores
// only, because the id is also the Kotlin package name.
if (!/^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/.test(args.id)) {
  fail(`--id must look like com.acme.shop (lowercase, dots), got "${args.id}".`);
}
if (/^com\.example(\.|$)/.test(args.id)) {
  fail('--id must not be com.example.*: the stores reject it.');
}
// The name lands in a Kotlin string, a Dart string, an xcconfig value and an
// Android string resource. Keep it to characters that need no escaping.
if (!/^[\p{L}\p{N} .\-]+$/u.test(args.name) || args.name.trim() !== args.name) {
  fail(
    `--name may contain letters, digits, spaces, "." and "-" only, got "${args.name}".`,
  );
}

const root = path.resolve(
  args.root ?? path.join(path.dirname(fileURLToPath(import.meta.url)), '..'),
);
const p = (...segments) => path.join(root, ...segments);
const gradlePath = p('android', 'app', 'build.gradle.kts');

const gradle = fs.readFileSync(gradlePath, 'utf8');
const oldId = gradle.match(/val baseApplicationId = "([^"]+)"/)?.[1];
const oldName = gradle.match(/val baseAppName = "([^"]+)"/)?.[1];
if (!oldId || !oldName) {
  fail(`Could not read baseApplicationId / baseAppName from ${gradlePath}.`);
}

console.log(`id:   ${oldId} -> ${args.id}`);
console.log(`name: ${oldName} -> ${args.name}`);
if (args.dryRun) console.log('(dry run: nothing is written)');

// Every edit is computed first and written only if all of them succeed, so a
// failure leaves the project untouched.
const pending = [];
const changed = [];

/** Applies [edits] (pairs of [search, replace]) to a file; each must match. */
function edit(file, edits) {
  const original = fs.readFileSync(file, 'utf8');
  let text = original;
  for (const [search, replace] of edits) {
    if (!text.includes(search)) {
      fail(`Expected to find ${JSON.stringify(search)} in ${file}. Nothing was written.`);
    }
    text = text.split(search).join(replace);
  }
  if (text !== original) pending.push([file, text]);
}

edit(gradlePath, [
  [`val baseApplicationId = "${oldId}"`, `val baseApplicationId = "${args.id}"`],
  [`val baseAppName = "${oldName}"`, `val baseAppName = "${args.name}"`],
]);

edit(p('ios', 'Runner.xcodeproj', 'project.pbxproj'), [
  [`"${oldId}$(APP_ID_SUFFIX)"`, `"${args.id}$(APP_ID_SUFFIX)"`],
  [`${oldId}.RunnerTests;`, `${args.id}.RunnerTests;`],
]);

for (const config of ['Debug', 'Release']) {
  const file = p('ios', 'Flutter', `${config}.xcconfig`);
  const text = fs.readFileSync(file, 'utf8');
  // `.` stops at \r and \n, so the line ending is kept.
  const line = /^APP_NAME=.*$/m;
  if (!line.test(text)) fail(`Expected an APP_NAME= line in ${file}. Nothing was written.`);
  const next = text.replace(line, `APP_NAME=${args.name}`);
  if (next !== text) pending.push([file, next]);
}

edit(p('lib', 'core', 'constants', 'app_info.dart'), [
  [`static const String name = '${oldName}';`, `static const String name = '${args.name}';`],
]);

// "<old name>" or "<old name> Dev" -> the same with the new name.
for (const file of fs.readdirSync(p('config')).filter((f) => f.endsWith('.json'))) {
  const full = p('config', file);
  const text = fs.readFileSync(full, 'utf8');
  const next = text.replace(
    /("APP_NAME":\s*")([^"]*)(")/,
    (match, open, value, close) =>
      value === oldName || value.startsWith(`${oldName} `)
        ? `${open}${args.name}${value.slice(oldName.length)}${close}`
        : match,
  );
  if (next !== text) pending.push([full, next]);
}

// Android resolves `.MainActivity` against the namespace, so the Kotlin file
// must move with the id. Its package line changes with it.
const kotlinRoot = p('android', 'app', 'src', 'main', 'kotlin');
const oldActivity = path.join(kotlinRoot, ...oldId.split('.'), 'MainActivity.kt');
const newActivity = path.join(kotlinRoot, ...args.id.split('.'), 'MainActivity.kt');
if (!fs.existsSync(oldActivity)) fail(`Expected ${oldActivity}. Nothing was written.`);
const activity = fs
  .readFileSync(oldActivity, 'utf8')
  .replace(`package ${oldId}`, `package ${args.id}`);

for (const [file] of pending) changed.push(path.relative(root, file));
if (oldActivity !== newActivity) {
  changed.push(
    `${path.relative(root, oldActivity)} -> ${path.relative(root, newActivity)}`,
  );
}

if (changed.length === 0) {
  console.log('Already named that. Nothing to do.');
  process.exit(0);
}
for (const line of changed) console.log(`  ${line}`);
if (args.dryRun) process.exit(0);

for (const [file, text] of pending) fs.writeFileSync(file, text);
if (oldActivity !== newActivity) {
  fs.mkdirSync(path.dirname(newActivity), { recursive: true });
  fs.writeFileSync(newActivity, activity);
  fs.rmSync(oldActivity);
  // Remove the old package folders that are now empty.
  let dir = path.dirname(oldActivity);
  while (dir !== kotlinRoot && fs.readdirSync(dir).length === 0) {
    fs.rmdirSync(dir);
    dir = path.dirname(dir);
  }
}

console.log(`
Done. Next:
  1. flutter clean, then run the app once per platform.
  2. Update the id anywhere outside this repo that knows it: Sentry and
     PostHog projects, push-notification and deep-link setup, store listings.
  3. flutter test test/platform  (checks Android and iOS agree)`);
