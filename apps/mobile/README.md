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
- Every failure is a typed `AppFailure`; screens show `error.userMessage`,
  never server text.
- Spacing comes from `AppSpacing` / `AppInsets` on an 8-point grid.

The full rules are in [`.ruler/mobile-rules.md`](../../.ruler/mobile-rules.md)
and [`.ruler/mobile-spacing.md`](../../.ruler/mobile-spacing.md).
`test/architecture_test.dart` and `test/core/theme/spacing_guard_test.dart`
enforce them.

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

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after editing @riverpod / @freezed files
flutter run

# Before pushing (CI runs the same)
dart format lib test && flutter analyze && flutter test
```

## Build configuration

Configuration is compiled in with `--dart-define`. It is **not** read from a
bundled `.env`: a Flutter asset ships inside the APK in cleartext and is
readable by unzipping the package.

```bash
# Local development — no flags needed; debug falls back to the emulator alias
flutter run

# Explicit backend
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api

# Release
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.example.com/api \
  --dart-define=API_VERSION=v1
```

A **release build refuses to start without `API_BASE_URL`** and requires
`https://`. There is deliberately no fallback — a silent default is how a
production build ends up talking plaintext to a laptop address. The release
manifest denies cleartext traffic (`usesCleartextTraffic="false"`); the
debug-only manifest re-enables it for local HTTP work.

CI builds must pass the define.

Never put a secret in a `--dart-define` either: compiled-in values are still
recoverable from the binary. Secrets belong on the server.
