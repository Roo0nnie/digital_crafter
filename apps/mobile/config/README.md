# Build configuration

Each file here is one environment. Pass it to every `flutter run` and
`flutter build`:

```bash
flutter run --dart-define-from-file=config/dev.json
flutter build appbundle --release --dart-define-from-file=config/prod.json
flutter build ipa --release --dart-define-from-file=config/prod.json
```

`flutter run` with no file still works: it is a dev debug build against the
local backend, installed under the base app id.

| File | Committed | Use |
| --- | --- | --- |
| `dev.json` | yes | Local work. Installs beside the store app as `<id>.dev` |
| `staging.example.json` | yes | Copy to `staging.json` (gitignored) and fill in |
| `prod.example.json` | yes | Copy to `prod.json` (gitignored) and fill in |

The release workflow writes `staging.json` / `prod.json` from the
`MOBILE_CONFIG_JSON` secret of the `mobile-staging` / `mobile-prod` GitHub
environment, and `scripts/build-release.mjs` checks the file
(`test/core/config/release_config_test.dart`) before building. See
[RELEASING.md](../RELEASING.md).

## Keys

| Key | Meaning |
| --- | --- |
| `APP_ENV` | `dev`, `staging` or `prod` |
| `APP_NAME` | Launcher label, Android and iOS |
| `APP_ID_SUFFIX` | Appended to the bundle id (`.dev`), so environments install side by side. Must be empty for `prod` |
| `DEEP_LINK_HOST` | Host of the web app whose emailed links open the app (`app.example.com`). Empty: no app links. See below |
| `API_BASE_URL` | Backend base URL. Empty only for dev debug builds, which fall back to the emulator / simulator host. `https://` for prod and every release build |
| `API_VERSION` | `v1` |
| `SENTRY_ENABLED`, `SENTRY_DSN` | Crash reporting; on only when both are set |
| `SENTRY_ENVIRONMENT` | Optional; defaults to `development` / `staging` / `production` from `APP_ENV` |
| `POSTHOG_ENABLED`, `POSTHOG_PROJECT_TOKEN`, `POSTHOG_HOST` | Analytics; on only when flag and token are set |

`AppConfig.ensureValid()` (`lib/core/config/app_config.dart`) checks these
on startup and stops a misconfigured build with every problem listed.
`test/core/config/` holds the committed files to the same rules and rejects
unknown keys.

## How the native side gets the values

The Flutter tool hands defines to native builds only as the base64
`DART_DEFINES` list, so:

- **Android:** `android/app/build.gradle.kts` decodes `-Pdart-defines` and
  sets `applicationId` (base + `APP_ID_SUFFIX`) and the `app_name` string.
- **Android:** the same values set the `deepLinkHost` manifest placeholder
  for the app-link intent filter.
- **iOS:** a pre-action in the `Runner` scheme decodes `DART_DEFINES` into
  `ios/Flutter/DartDefines.xcconfig` (gitignored), which `Debug.xcconfig` and
  `Release.xcconfig` include. The bundle id is
  `<base>$(APP_ID_SUFFIX)` and the display name `$(APP_NAME)`. A non-empty
  `DEEP_LINK_HOST` also switches on `Runner/Runner.entitlements`
  (`applinks:$(DEEP_LINK_HOST)`).

## App links (emailed reset and verification links)

The auth emails link to the web app: `https://<web>/reset-password?token=`
and `/verify-email?token=`. With app links set up, those URLs open the app
when it is installed and the website when it is not. No backend change.

1. Set `DEEP_LINK_HOST` to the web app's host (the host of the backend's
   `APP_WEB_URL`) in each config that should open links.
2. On that web deployment set `MOBILE_ANDROID_PACKAGES`,
   `MOBILE_ANDROID_SHA256_FINGERPRINTS` and `MOBILE_IOS_APP_IDS` (see
   `apps/web/.env.example`). It then serves
   `/.well-known/assetlinks.json` and `/.well-known/apple-app-site-association`.
3. iOS: enable Associated Domains on the App ID (Xcode does this with
   automatic signing). The entitlement is added only when `DEEP_LINK_HOST` is
   set, so builds without it, including free Apple accounts, are unaffected.

The claimed paths are `AppRoutes.linkPaths`; the Android intent filter, the
web's `MOBILE_APP_LINK_PATHS` and a platform test keep them in step.

To try a link on an Android emulator before verification works:

```bash
adb shell am start -a android.intent.action.VIEW   -d "https://<DEEP_LINK_HOST>/reset-password?token=test" <package>
```

## Secrets

Nothing here is secret in the server sense: every compiled-in value can be
recovered from the binary. Real secrets stay on the backend. The Sentry DSN
is still a write credential for the error stream, which is why the filled
`staging.json` and `prod.json` are not committed.
