---
description: Flutter mobile app conventions for apps/mobile
globs: ["apps/mobile/**/*.dart"]
alwaysApply: false
---

# Flutter Mobile Rules (`apps/mobile/`)

## Directory Organization

```
apps/mobile/lib/
├── main.dart              # Entry point: bootstrap, provider overrides
├── app.dart               # MaterialApp configuration
├── core/                  # App-wide building blocks, no feature logic
│   ├── config/            # AppConfig: environment + startup validation
│   ├── constants/         # Values read from the build config
│   ├── error/             # AppFailure, failure_mapper, failure_message
│   ├── navigation/        # go_router, redirect rules, home_shell (tabs)
│   ├── theme/             # Theme, AppSpacing, AppInsets, AppRadii
│   ├── tour/              # Optional feature tour (item, registry, storage)
│   └── widgets/           # App-level widgets (startup screen)
├── features/              # One folder per user-facing feature
│   └── [feature]/         # see "Feature Module Pattern"
├── services/              # Integrations
│   ├── api/               # api_client.dart (Dio + cookies), api_service.dart
│   ├── analytics/         # PostHog, feature flags
│   ├── notifications/     # Local notifications
│   └── storage/           # Device preferences, secure storage
└── shared/
    └── widgets/           # Reusable UI: buttons, fields, state_views
```

Current features: `auth`, `todos` (full three layers), `account`,
`dashboard`, `settings`, `onboarding` (presentation only).

The mobile app is the **end-user** app. Admin features (user management,
roles) live in `apps/web` only.

**Dependency direction:** `presentation → domain ← data`. Presentation never
imports another feature's `data/`; it reads other features through their
providers (e.g. `currentUserProvider`). `core/` and `services/` never import
a feature, except `core/navigation/`, which composes the screens.

## File Naming Conventions

Use **snake_case** for all file names (required by Dart linter):

| Type         | Pattern                                                             | Example                                               |
| ------------ | ------------------------------------------------------------------- | ----------------------------------------------------- |
| Screens      | `[name]_screen.dart`                                                | `home_screen.dart`, `login_screen.dart`               |
| Widgets      | `[name]_widget.dart` or `[name].dart`                               | `user_avatar.dart`, `todo_card.dart`                  |
| Services     | `[name]_service.dart`                                               | `auth_service.dart`, `api_service.dart`               |
| Models       | `[name]_model.dart` or `[name].dart`                                | `user_model.dart`, `todo.dart`                        |
| Providers    | `[name]_provider.dart`                                              | `auth_provider.dart`, `todos_provider.dart`           |
| Repositories | `[name]_repository.dart` (interface), `[name]_repository_impl.dart` | `todos_repository.dart`, `todos_repository_impl.dart` |
| Data sources | `[name]_remote_data_source.dart`                                    | `todos_remote_data_source.dart`                       |
| DTOs         | `[name]_dto.dart`                                                   | `todo_dto.dart`                                       |
| Extensions   | `[type]_extensions.dart`                                            | `string_extensions.dart`                              |

## Class Naming Conventions

Dart uses **PascalCase** for class names:

```dart
// Screens
class HomeScreen extends StatelessWidget {}
class LoginScreen extends StatefulWidget {}

// Widgets
class UserAvatar extends StatelessWidget {}
class TodoCard extends StatelessWidget {}

// Services
class AuthService {}
class ApiService {}

// Models
class User {}
class Todo {}

// Providers (Riverpod 3, code-generated)
@riverpod
class TodosList extends _$TodosList { ... }   // -> todosListProvider
```

## State Management

**Riverpod 3 with code generation** (`@riverpod`). No `StateNotifierProvider`,
no `ChangeNotifier`.

```dart
// presentation/providers/todos_provider.dart
@riverpod
class TodosList extends _$TodosList {
  @override
  Future<List<Todo>> build() => ref.read(todosRepositoryProvider).fetchAll();
}

// presentation/screens/todos_screen.dart
final todosAsync = ref.watch(todosListProvider);
return AsyncValueView(
  value: todosAsync,
  onRetry: () => ref.invalidate(todosListProvider),
  isEmpty: (todos) => todos.isEmpty,
  empty: const EmptyView(icon: Icons.checklist_rounded, title: 'No tasks yet'),
  data: (todos) => TodoList(todos: todos),
);
```

Render every `AsyncValue` through `AsyncValueView`
(`shared/widgets/state_views.dart`) so loading, error and empty look the same
on every screen. Its `ErrorView` shows only `context.l10n.failureMessage(error)`.

After changing an annotated file, run
`dart run build_runner build --delete-conflicting-outputs` and commit the
generated `*.g.dart` / `*.freezed.dart` files.

## Errors

Every failure is an `AppFailure` (`lib/core/error/app_failure.dart`), a sealed
type: `NetworkFailure`, `TimeoutFailure`, `UnauthorizedFailure`,
`ForbiddenFailure`, `NotFoundFailure`, `ConflictFailure`, `ValidationFailure`,
`RateLimitedFailure`, `ServerFailure`, `ParseFailure`, `UnknownFailure`.

- `mapDioException` in `failure_mapper.dart` is the **only** code that reads a
  `DioException` or a backend error body. It reads `code`, `details`,
  `X-Request-Id` and `Retry-After`; it ignores the server's `message`.
- Show errors with `context.l10n.failureMessage(error)` (`failure_message.dart`). It returns a
  fixed sentence per failure type. **Never** render `error.toString()`,
  `error.message` or any server text: they leak hosts, URLs and internals.
- A feature that needs different wording switches on the failure first and
  falls back to `failureMessage` (see `auth_error_message.dart`: 401 and 403 share
  one message so the login screen is not an account-enumeration oracle).
- Use thrown failures, not a `Result`/`Either` type: Riverpod's `AsyncValue`
  already carries the error.

## Backend API Integration

Requests go `screen → provider → repository → data source → ApiService → Dio`.

- **`ApiClient` / `dioProvider`** (`services/api/api_client.dart`): the single
  Dio, with the persistent cookie jar Better Auth needs. Do not create another
  Dio.
- **`ApiService`** (`services/api/api_service.dart`): `get` / `post` / `put` /
  `patch` / `delete` with a `decode` function. Returns a model or throws an
  `AppFailure`; a body of the wrong shape becomes `ParseFailure`.
- **Data source**: HTTP only, returns DTOs. Uses `ApiService`, except auth
  (see below).
- **Repository impl**: DTO → entity. Implements the domain interface.
- **Repository interface**: what providers depend on, and what tests fake.

The oRPC contracts return payloads **unwrapped** (a bare array or object), so
decoders read the body directly. A feature's endpoint paths live in its
remote data source, built from `ApiConstants.versionedUrl`, so deleting the
feature folder removes them. `ApiConstants` keeps the base URL and the auth
routes.

```dart
// data/datasources/todos_remote_data_source.dart
class TodosRemoteDataSource {
  const TodosRemoteDataSource(this._api);
  final ApiService _api;

  static String get _base => '${ApiConstants.versionedUrl}/example/todos';

  Future<List<TodoDto>> fetchAll() => _api.get(
    _base,
    decode: (json) => Json.list(json, TodoDto.fromJson),
  );
}

// data/repositories/todos_repository_impl.dart
class TodosRepositoryImpl implements TodosRepository {
  const TodosRepositoryImpl(this._remote);
  final TodosRemoteDataSource _remote;

  @override
  Future<List<Todo>> fetchAll() async =>
      (await _remote.fetchAll()).map((dto) => dto.toEntity()).toList();
}

@riverpod
TodosRepository todosRepository(Ref ref) =>
    TodosRepositoryImpl(TodosRemoteDataSource(ref.watch(apiServiceProvider)));
```

### Authentication

Better Auth uses **cookie sessions** held in the Dio `PersistCookieJar`. Do not
copy the session into headers or write tokens yourself.

- `AuthRemoteDataSource` talks to Better Auth with `Dio` directly (it needs
  status codes for diagnostics) and maps failures to `AppFailure`. It holds
  the only logger, guarded by `kDebugMode`, and logs status and shape, never a
  body.
- `AuthRepositoryImpl` owns every credential: it stores the token, and purges
  the cookie jar and secure storage on sign-out (always) and on a successful
  account deletion (only then, so a refused delete leaves the user signed in).
- Read the signed-in user with `currentUserProvider`; never reach into
  `auth/data/` from another feature.

### Config and secrets

Config arrives from `--dart-define-from-file=config/<env>.json` (dev,
staging, prod; see `apps/mobile/config/README.md`) and is read by
`AppConfig`, `ApiConstants`, `SentryConstants` and `PosthogConstants`.

- Add a new build-time value to all three config files, to
  `ConfigValues` (with a rule in `AppConfig.validate` if it can be wrong),
  and to `config/README.md`. The config test rejects unknown keys.
- The same file drives the native app id suffix and launcher name; there are
  no `--flavor`s. Rename the app only with `scripts/rename.mjs`.
- Never bundle `.env` as an asset, never commit a filled `staging.json` /
  `prod.json`, and never log a response body from an auth endpoint.

## Navigation

go_router, configured in `core/navigation/app_router.dart`.

- **Tabs** are the branches of a `StatefulShellRoute.indexedStack`
  (`/home`, `/todos`, `/profile`, `/settings`); `HomeShell` draws the bar.
  Each tab keeps its own stack. Add a tab's detail screen as a child route
  of the tab (`/profile/change-password`) with `name:` set to its full path,
  so it opens inside the tab and gets a stable analytics name.
- **Redirects** live in the pure `appRedirect()`; test new rules in
  `test/core/navigation/app_redirect_test.dart`.
- **Links from emails** (`AppRoutes.linkPaths`: `/reset-password`,
  `/verify-email`) skip every gate so their token survives. Adding a link
  path means updating the Android intent filter, the web's
  `MOBILE_APP_LINK_PATHS` and `appRedirect`; `test/platform/` checks they
  agree.
- **Never put an email, token or other personal data in a URL** you build.
  Pass it as `extra`. Locations reach logs, and query parameters reach Sentry
  breadcrumbs (scrubbed by `breadcrumb_scrub.dart`, but do not rely on it).

## Offline

- `isOnlineProvider` (`services/connectivity`) says whether the device has a
  network. It is a hint, not a gate: never block a request on it; a failed
  request is still a `NetworkFailure`.
- The offline strip is global (`MaterialApp.builder`); screens add nothing.
- Give every `AsyncValueView` / `ErrorView` an `onRetry`: connection
  failures then retry by themselves when the network returns.
- Caching data for offline use is per feature, not in the template.

## App updates

`features/app_update` asks `GET /v1/mobile/version-policy` at launch and on
each return to the foreground (at most every 30 minutes after a success).

- Below the platform's minimum version, the router sends every location to
  `/update-required`; nothing else opens until a later check lifts it.
- Below the latest version, the signed-in shell offers an update once.
  "Later" is remembered per version in SharedPreferences.
- Fail open: a failed check never blocks. Unset backend variables mean no
  policy.
- The versions are backend env vars (`MOBILE_<PLATFORM>_MIN_VERSION`,
  `_LATEST_VERSION`, `_STORE_URL`). Raise a minimum only once that build is
  live in the store.

## Localization

Flutter gen-l10n; settings in `apps/mobile/l10n.yaml`.

- Every string a user sees comes from `lib/l10n/app_en.arb` through
  `context.l10n` (`import 'package:mobile/l10n/l10n.dart'`). Add the key
  with a `description` for translators; `flutter run` or `pub get`
  regenerates `lib/l10n/gen/` (gitignored).
- Values go in through placeholders (`l10n.verifyEmailSentTo(email)`),
  never by joining strings: word order differs between languages.
- Code without a `BuildContext` takes an `AppLocalizations` parameter
  (`authErrorMessage(l10n, error)`), or uses `deviceLocalizations()`.
- Format dates with `MaterialLocalizations.of(context)` or `intl`, never by
  hand.
- Tests pump screens with `localizedApp(home: ...)` and assert on
  `en.<key>` (`test/helpers/l10n.dart`).
- `test/l10n/` rejects hard-coded widget strings, unused keys, and a
  locale whose keys or placeholders differ from English.

## Releases

See `apps/mobile/RELEASING.md`.

- Store builds go through `scripts/build-release.mjs`, never a bare
  `flutter build appbundle|ipa`: it validates the config and stamps the
  Sentry release.
- The version lives in `pubspec.yaml`. Bumping it means bumping the
  defaults of `AppInfo.version` / `buildNumber` too (a test checks): the
  update check and Sentry both read them.
- iOS signing goes in `ios/Flutter/Signing.xcconfig`, never in
  `project.pbxproj` (a test checks). Never commit keystores, `.p12` files,
  profiles or `key.properties`.

## Feature Module Pattern

The template's standard. Every feature has the same shape, so any developer
can open any feature in any project built from it and know where things are.

```
features/<feature>/
├── domain/
│   ├── entities/<name>.dart              # app model: freezed, no JSON
│   └── repositories/<feature>_repository.dart   # abstract interface
├── data/
│   ├── models/<name>_dto.dart            # wire shape: freezed + json, toEntity()
│   ├── datasources/<feature>_remote_data_source.dart   # HTTP only
│   └── repositories/<feature>_repository_impl.dart     # + its provider
├── application/                          # OPTIONAL, see below
│   └── <verb>_<noun>.dart                # use case / service
└── presentation/
    ├── providers/<feature>_provider.dart # Riverpod notifiers
    ├── screens/<name>_screen.dart
    └── widgets/
```

Start a feature with the generator, not by copying a folder:

```bash
# once per machine, then once per clone
dart pub global activate mason_cli
cd apps/mobile && mason get

mason make feature --name orders --entity order --api true    # owns API data
mason make feature --name profile_stats --api false           # presentation only
dart run build_runner build --delete-conflicting-outputs
```

It writes the layers in the table below plus mirrored tests, formats them,
and prints the remaining steps (route, real fields, endpoint). See
`apps/mobile/bricks/feature/README.md`. For patterns the brick leaves out,
read `features/todos/` (mutations, optimistic updates) and `features/auth/`
(credentials, custom error classification).

When you change this standard, change the brick in the same PR. CI generates
both kinds of feature from it and runs the format, analyze, architecture and
spacing checks on the result.

### Which layers a feature has

| Feature kind                                          | Layers                                | Example                                          |
| ----------------------------------------------------- | ------------------------------------- | ------------------------------------------------ |
| Owns data from the API                                | `domain/` + `data/` + `presentation/` | `todos`, `auth`                                  |
| Only shows other features' data or device preferences | `presentation/` only                  | `dashboard`, `settings`, `account`, `onboarding` |
| Has real client-side logic                            | add `application/`                    | multi-step checkout, offline sync, pricing rules |

- Device preferences (theme, onboarding flag) live in `services/storage/`,
  not in a feature's `data/`.
- **`application/` is opt-in.** Add a use case only when it does something:
  combines repositories, enforces a rule, sequences steps. A use case that
  only forwards to a repository is noise; providers call repositories
  directly.
- A second data source (e.g. `<feature>_local_data_source.dart` for an
  offline cache) goes beside the remote one; the repository impl decides
  which to use.

### Layer rules

| Layer           | May import                                                 | Must not                                      |
| --------------- | ---------------------------------------------------------- | --------------------------------------------- |
| `domain/`       | `freezed_annotation`, other `domain/`                      | Flutter, Dio, JSON, `data/`, `presentation/`  |
| `data/`         | `domain/`, `services/api`, `core/error`                    | `presentation/`, widgets                      |
| `application/`  | `domain/`                                                  | `data/` (receives repositories via providers) |
| `presentation/` | `domain/`, its own repository provider, `shared/`, `core/` | DTOs, data sources, `ApiService`              |

- Entities never carry credentials. `AuthSession` has no token; the token
  stays in `auth/data/`.
- The repository provider lives in the impl file and returns the
  **interface** type, so tests override it with a fake.

## Spacing

See `mobile-spacing.md`. No raw numbers in `SizedBox` / `EdgeInsets`; use
`AppSpacing` and `AppInsets`.

## Best Practices

### Widget Composition

- Prefer composition over inheritance
- Extract widgets when they become complex (50+ lines)
- Use `const` constructors where possible

```dart
// Good: const constructor
class TodoCard extends StatelessWidget {
  const TodoCard({super.key, required this.todo});
  final Todo todo;
}
```

### Avoid Deep Nesting

```dart
// Bad: deeply nested
Scaffold(
  body: Container(
    child: Column(
      children: [
        Container(
          child: Row(
            children: [...]
          )
        )
      ]
    )
  )
)

// Good: extract widgets
Scaffold(
  body: TodoList(),
)
```

## Testing

`test/` mirrors `lib/`: the test for `lib/features/todos/data/repositories/
todos_repository_impl.dart` lives in `test/features/todos/data/repositories/`.
Checks on native config (manifests, Gradle, privacy manifest) live in
`test/platform/`.

- **Repositories:** fake HTTP with a custom `HttpClientAdapter` (see
  `test/services/api/api_service_test.dart`), not a mocking library.
- **Providers:** override the repository provider with a class that
  implements the domain interface (see
  `test/features/todos/data/repositories/todos_repository_test.dart`).
- **Widgets:** `testWidgets` with `ProviderScope` overrides.
- **Source guards:** some rules are enforced by reading source, because the
  violation renders fine: spacing tokens (`test/core/theme/`), log redaction
  (`test/features/auth/data/`), config handling (`test/core/constants/`).
  Moving a guarded file means updating its guard, not deleting it.
- Integration tests go in `integration_test/`.

Before pushing: `dart format lib test`, `flutter analyze`, `flutter test`.
