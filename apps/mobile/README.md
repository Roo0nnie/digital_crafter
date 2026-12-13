# mobile

The Flutter end-user app of this monorepo: Riverpod 3, go_router, Dio with
Better Auth cookie sessions, Sentry and PostHog. Admin features live in
`apps/web`.

## Structure

Feature-first, three layers per feature:

```
lib/
  core/        error, navigation, theme, tour, constants, widgets
  services/    api (Dio + ApiService), analytics, notifications, storage
  shared/      reusable widgets, including the loading/error/empty views
  features/<feature>/
    domain/        entities + repository interface
    data/          DTOs, data sources, repository impl + provider
    application/   optional: use cases, only when there is real logic
    presentation/  providers, screens, widgets
```

- `features/todos/` is the reference feature; `features/auth/` shows custom
  error handling. Presentation-only features (`dashboard`, `settings`,
  `account`, `onboarding`) skip `domain/` and `data/`.
- Every failure is a typed `AppFailure`; screens show
  `context.l10n.failureMessage(error)`, never server text.
- Offline: a strip shows across the top while the device has no network,
  and an error view for a connection failure retries by itself when the
  network returns (`services/connectivity`, `shared/widgets/offline_banner.dart`).
- Updates: the backend's version policy blocks builds below a minimum and
  offers an update below the latest (`features/app_update`; backend env vars
  `MOBILE_<PLATFORM>_*`). A failed check never blocks.
- Every string the user sees is in `lib/l10n/app_en.arb` and read through
  `context.l10n`. The app follows the device language when an
  `app_<locale>.arb` exists for it; add one to translate.
- Navigation: go_router with the tabs as shell branches. Auth covers sign-in,
  sign-up, forgot/reset password, email verification, change password and
  account deletion; the emailed links open the app when app links are set up
  ([config/README.md](config/README.md#app-links-emailed-reset-and-verification-links)).
- Spacing comes from `AppSpacing` / `AppInsets` on an 8-point grid.

The full rules are in [`.ruler/mobile-rules.md`](../../.ruler/mobile-rules.md)
and [`.ruler/mobile-spacing.md`](../../.ruler/mobile-spacing.md).
`test/architecture_test.dart`, `test/core/theme/spacing_guard_test.dart`
and `test/l10n/` enforce them.

## New feature

```bash
dart pub global activate mason_cli   # once per machine
mason get                            # once per clone
mason make feature --name orders --entity order --api true
dart run build_runner build --delete-conflicting-outputs
```

`--api false` makes a presentation-only feature. Details in
[`bricks/feature/README.md`](bricks/feature/README.md).

## Develop

`flutter run` alone is a dev build against the local backend. See
[Build configuration](#build-configuration) for environments.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after editing @riverpod / @freezed files
flutter run

# Before pushing (CI runs the same)
dart format lib test && flutter analyze && flutter test
```

## Build configuration

Configuration is compiled in from one JSON file per environment in
[`config/`](config/README.md). It is **not** read from a bundled `.env`: a
Flutter asset ships inside the APK in cleartext.

```bash
flutter run                                          # dev debug, local backend, base app id
flutter run --dart-define-from-file=config/dev.json  # dev: installs as <id>.dev, "<name> Dev"

cp config/prod.example.json config/prod.json         # fill in; gitignored
node scripts/build-release.mjs --platform android --env prod   # or: pnpm build:android
node scripts/build-release.mjs --platform ios --env prod
```

Store builds go through `scripts/build-release.mjs`, which checks the config
and passes the pubspec version to Sentry. CI builds them from a
`mobile-vX.Y.Z` tag: see [RELEASING.md](RELEASING.md).

The same file sets the API URL, Sentry and PostHog, and the app id suffix
and launcher name, on Android and iOS, so dev, staging and prod install side
by side. There is no `--flavor`.

`AppConfig.ensureValid()` runs first in `main()` and stops a misconfigured
build with every problem listed: a release or staging/prod build without
`API_BASE_URL`, plain `http://` for prod or release, a switch on without its
credential, a misspelled boolean, an id suffix on prod. The release manifest
denies cleartext traffic; the debug-only manifest re-enables it for local work.

Never put a secret in the config: compiled-in values are recoverable from the
binary. Secrets belong on the server.

## Rename the app

```bash
node scripts/rename.mjs --id com.acme.shop --name "Acme Shop" --dry-run
node scripts/rename.mjs --id com.acme.shop --name "Acme Shop"
```

Changes the bundle id and product name everywhere they live (Gradle, Kotlin
package, Xcode project, xcconfig, `AppInfo`, `config/*.json`).
`test/platform/app_identity_test.dart` fails if Android and iOS disagree.
Do it before the first store upload: a published bundle id can never change.
