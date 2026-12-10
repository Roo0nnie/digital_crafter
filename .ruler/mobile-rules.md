---
description: Flutter mobile app conventions for apps/mobile
globs: ["apps/mobile/**/*.dart"]
alwaysApply: false
---

# Flutter Mobile Rules (`apps/mobile/`)

## Directory Organization

```
apps/mobile/lib/
├── main.dart              # App entry point
├── app.dart               # MaterialApp configuration
├── core/                  # App-wide building blocks
│   ├── constants/         # Config read from --dart-define
│   ├── error/             # AppFailure, failure_mapper, failure_message
│   ├── navigation/        # go_router, redirect logic
│   ├── theme/             # Theme, AppSpacing, AppInsets, AppRadii
│   └── widgets/           # App-level widgets (startup, tour)
├── features/              # One folder per user-facing feature
│   └── [feature]/
│       ├── domain/
│       │   ├── entities/      # App models (freezed, no JSON)
│       │   └── repositories/  # Abstract repository interfaces
│       ├── data/
│       │   ├── models/        # DTOs: the wire shape (freezed + json)
│       │   ├── datasources/   # HTTP calls through ApiService only
│       │   └── repositories/  # *_repository_impl.dart + its provider
│       └── presentation/
│           ├── providers/     # Riverpod notifiers
│           ├── screens/       # Full-page widgets
│           └── widgets/       # Feature-only widgets
├── services/              # Integrations: api, analytics, notifications, storage
│   └── api/               # api_client.dart (Dio + cookies), api_service.dart
└── shared/
    └── widgets/           # Reusable UI components
```

`features/todos/` is the reference implementation of this layout. Features
not yet migrated keep `data/` + `presentation/` until they are touched.

The mobile app is the **end-user** app. Admin features (user management,
roles) live in `apps/web` only.

## File Naming Conventions

Use **snake_case** for all file names (required by Dart linter):

| Type         | Pattern                               | Example                                     |
| ------------ | ------------------------------------- | ------------------------------------------- |
| Screens      | `[name]_screen.dart`                  | `home_screen.dart`, `login_screen.dart`     |
| Widgets      | `[name]_widget.dart` or `[name].dart` | `user_avatar.dart`, `todo_card.dart`        |
| Services     | `[name]_service.dart`                 | `auth_service.dart`, `api_service.dart`     |
| Models       | `[name]_model.dart` or `[name].dart`  | `user_model.dart`, `todo.dart`              |
| Providers    | `[name]_provider.dart`                | `auth_provider.dart`, `todos_provider.dart` |
| Repositories | `[name]_repository.dart` (interface), `[name]_repository_impl.dart` | `todos_repository.dart`, `todos_repository_impl.dart` |
| Data sources | `[name]_remote_data_source.dart`      | `todos_remote_data_source.dart`             |
| DTOs         | `[name]_dto.dart`                     | `todo_dto.dart`                             |
| Extensions   | `[type]_extensions.dart`              | `string_extensions.dart`                    |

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
return todosAsync.when(
  data: (todos) => TodoList(todos: todos),
  loading: () => const Center(child: CircularProgressIndicator()),
  error: (error, _) => ErrorView(message: error.userMessage), // never error.toString()
);
```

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
- Show errors with `error.userMessage` (`failure_message.dart`). It returns a
  fixed sentence per failure type. **Never** render `error.toString()`,
  `error.message` or any server text: they leak hosts, URLs and internals.
- A feature that needs different wording switches on the failure first and
  falls back to `userMessage` (see `auth_error_message.dart`: 401 and 403 share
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
- **Data source**: HTTP only, returns DTOs.
- **Repository impl**: DTO → entity. Implements the domain interface.
- **Repository interface**: what providers depend on, and what tests fake.

The oRPC contracts return payloads **unwrapped** (a bare array or object), so
decoders read the body directly. Endpoint paths live in `ApiConstants`.

```dart
// data/datasources/todos_remote_data_source.dart
class TodosRemoteDataSource {
  const TodosRemoteDataSource(this._api);
  final ApiService _api;

  Future<List<TodoDto>> fetchAll() => _api.get(
    ApiConstants.todos,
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
copy the session into headers or write tokens yourself; `AuthRepository` owns
sign-in, sign-out (which purges the jar and secure storage) and account
deletion.

### Config and secrets

Config arrives via `--dart-define` (`ApiConstants`, `SentryConstants`,
`PosthogConstants`). Never bundle `.env` as an asset, and never log a response
body from an auth endpoint.

## Feature Module Pattern

Each feature is self-contained; copy `features/todos/`:

```
features/todos/
├── domain/
│   ├── entities/todo.dart
│   └── repositories/todos_repository.dart
├── data/
│   ├── models/todo_dto.dart
│   ├── datasources/todos_remote_data_source.dart
│   └── repositories/todos_repository_impl.dart
└── presentation/
    ├── providers/todos_provider.dart
    └── screens/todos_screen.dart
```

Add a `domain/usecases/` folder only when a feature has logic beyond CRUD.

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

- Unit and widget tests: `test/` directory
- Fake a feature by overriding its repository provider with a class that
  implements the domain interface; fake HTTP with a custom
  `HttpClientAdapter` (see `test/services/api/api_service_test.dart`), not a mocking library
- Integration tests: `integration_test/` directory
- Use `flutter_test` package

```dart
// test/features/todos/presentation/widgets/todo_card_test.dart
testWidgets('TodoCard displays title', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: TodoCard(todo: Todo(title: 'Test')),
  ));
  expect(find.text('Test'), findsOneWidget);
});
```
