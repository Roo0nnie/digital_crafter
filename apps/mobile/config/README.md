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

CI writes `staging.json` / `prod.json` from its secrets before building.

## Keys

| Key | Meaning |
| --- | --- |
| `APP_ENV` | `dev`, `staging` or `prod` |
| `APP_NAME` | Launcher label, Android and iOS |
| `APP_ID_SUFFIX` | Appended to the bundle id (`.dev`), so environments install side by side. Must be empty for `prod` |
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
- **iOS:** a pre-action in the `Runner` scheme decodes `DART_DEFINES` into
  `ios/Flutter/DartDefines.xcconfig` (gitignored), which `Debug.xcconfig` and
  `Release.xcconfig` include. The bundle id is
  `<base>$(APP_ID_SUFFIX)` and the display name `$(APP_NAME)`.

## Secrets

Nothing here is secret in the server sense: every compiled-in value can be
recovered from the binary. Real secrets stay on the backend. The Sentry DSN
is still a write credential for the error stream, which is why the filled
`staging.json` and `prod.json` are not committed.
