# Releasing the mobile app

Store builds come from the **Mobile release** workflow
(`.github/workflows/mobile-release.yml`). It builds a signed Android App
Bundle and iOS IPA and keeps them as workflow artifacts. You upload them to
Google Play and App Store Connect yourself.

Every build, local or CI, goes through `scripts/build-release.mjs`. The
script:

- reads the version from `pubspec.yaml`
- checks `config/<env>.json` before building
- passes the version to the app as the Sentry release (`mobile@1.2.3+45`)
- keeps the Dart debug symbols in `build/symbols/<platform>`

## Cut a release

1. Bump `version:` in `pubspec.yaml`. The build number (`+N`) must be higher
   than any build already uploaded, on both stores. Also change the default
   `version` and `buildNumber` in `lib/core/constants/app_info.dart`; a test
   fails until they match the pubspec.
2. Merge the bump, then tag the merge commit and push the tag:

   ```bash
   git tag mobile-v1.2.3
   git push origin mobile-v1.2.3
   ```

   The tag builds prod. If the tag doesn't match the pubspec version, the
   build stops.
3. When the run finishes, download the artifacts:
   - `android-prod-bundle`: upload the `.aab` in Play Console.
   - `ios-prod-ipa`: upload with Apple's Transporter app, or
     `xcrun altool --upload-app`.
   - `*-symbols`: keep these. Crash reports from this exact build need them.
     They stay 90 days, and are uploaded to Sentry when it is configured.

4. Once the store has approved the build and it is live, set the backend's
   `MOBILE_ANDROID_LATEST_VERSION` / `MOBILE_IOS_LATEST_VERSION` to it, so
   older builds are offered the update. To force everyone onto it, raise
   `MOBILE_<PLATFORM>_MIN_VERSION` too. Never raise a minimum before that
   version is downloadable: users would be blocked with nothing to update
   to. Set `MOBILE_<PLATFORM>_STORE_URL` once, to the store listing.

**Staging:** go to Actions › Mobile release › Run workflow, choose
`staging`, and choose a platform. This runs from any branch. Prod runs only
from a `mobile-v*` tag.

## One-time setup

### GitHub environments

Create two environments under Settings › Environments: `mobile-staging` and
`mobile-prod`. Give `mobile-prod` required reviewers, and a deployment rule
that allows only `mobile-v*` tags. Put these secrets in each environment:

| Secret | What |
| --- | --- |
| `MOBILE_CONFIG_JSON` | The whole `config/<env>.json` (see [config/README.md](config/README.md)) |
| `ANDROID_KEYSTORE_BASE64` | The upload keystore, base64 |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Its passwords and alias |
| `IOS_DIST_CERT_P12_BASE64` | Apple Distribution certificate with its private key (`.p12`), base64 |
| `IOS_DIST_CERT_PASSWORD` | The `.p12` password |
| `IOS_PROVISIONING_PROFILE_BASE64` | App Store provisioning profile for this environment's bundle id, base64 |
| `IOS_TEAM_ID` | Apple team id (10 characters) |
| `SENTRY_AUTH_TOKEN` | Optional. A Sentry token that can upload debug files |

Variables (not secrets) `SENTRY_ORG` and `SENTRY_PROJECT` go with the
Sentry token. Without the token, symbols are kept only as artifacts.

To base64 a file on a single line:

```bash
base64 -w0 upload-keystore.jks          # Linux
base64 -i upload-keystore.jks           # macOS
```

On Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`

### Android

1. Create an upload keystore once and store it somewhere safe. If it is lost,
   resetting the key goes through Google support.

   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA \
     -keysize 2048 -validity 10000 -alias upload
   ```

2. Turn on Play App Signing. Google re-signs the bundle with its own app
   signing key.
3. App links (`DEEP_LINK_HOST`) are verified against the key that signs the
   installed app. For Play installs, that is Google's **app signing key**, not
   your upload key. Put its SHA-256 (Play Console, App integrity page) in the web app's `MOBILE_ANDROID_SHA256_FINGERPRINTS`. If you
   also install builds outside Play, add the upload key's SHA-256 too.

For a local release build, use `android/key.properties`; see
`android/key.properties.example`.

### iOS

Do this once per bundle id. Prod is the base id; staging is the base id plus
`.staging`.

1. Register the App ID in the Apple Developer portal. If the environment sets
   `DEEP_LINK_HOST`, turn on **Associated Domains** for it.
2. Create an **Apple Distribution** certificate, and export it from Keychain
   Access with its private key as a `.p12`.
3. Create an **App Store Connect** provisioning profile for that App ID and
   certificate. Create it again after the capabilities change. Profiles and
   certificates expire after a year; the build fails when they do.
4. Create the app in App Store Connect.

CI checks that the profile matches the bundle id the config produces before
it builds. It writes `ios/Flutter/Signing.xcconfig` (manual signing) and an
`ExportOptions.plist`, then deletes them along with the keychain afterwards.

For local builds, copy `ios/Flutter/Signing.xcconfig.example` to
`Signing.xcconfig` and set your team. Don't set the team in Xcode's Signing
tab: Xcode writes it into `project.pbxproj`, which would override CI's
signing, so `test/platform` rejects it.

## What CI checks on every pull request

- **Mobile job**, on any `apps/mobile` change:
  - format, analyze and tests
  - the rename script
  - the feature brick
  - a dry run of `build-release.mjs`
- **Mobile build (android / ios)**, when native files, `pubspec`, configs or
  the release script change:
  - an Android debug APK, with the packaged manifest checked for the app-link
    filter
  - an unsigned iOS release build, checked for the bundle id suffix, display
    name and app-link entitlement written by the Runner scheme

## Not automated

- **Store upload.** Add `fastlane supply` / `pilot`, or Play's and App Store
  Connect's APIs, when a project wants hands-off releases.
- **Dart obfuscation (`--obfuscate`).** Release builds aren't obfuscated.
  Obfuscation hides little that matters, since secrets don't belong in the
  app. If you turn it on, also upload the obfuscation map to Sentry, or Dart
  stack traces become unreadable.
