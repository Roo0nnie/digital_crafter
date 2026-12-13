# feature brick

Generates a feature module that follows the app's feature standard
(`.ruler/mobile-rules.md`, "Feature Module Pattern"), with tests that mirror
`lib/`.

## Use

From `apps/mobile`:

```bash
dart pub global activate mason_cli   # once per machine
mason get                            # once per clone

mason make feature --name orders --entity order --api true
dart run build_runner build --delete-conflicting-outputs
```

Run `mason make feature` with no flags to be prompted instead.

| Variable | Meaning |
| --- | --- |
| `name` | Feature folder, plural, snake_case: `orders`, `order_items` |
| `entity` | The thing the feature owns, singular: `order`. Unused when `api` is false |
| `api` | `true`: the feature owns API data and gets `domain/`, `data/` and `presentation/`. `false`: presentation only |

After generating, the hook adds the screen's strings to
`lib/l10n/app_en.arb` (`<name>Title`, plus `<name>Empty` with `--api true`),
regenerates the localizations, formats the new folders and prints what is
left:

1. Run `build_runner` (freezed, json_serializable, Riverpod).
2. Add a route for the screen in `lib/core/navigation/app_router.dart`.
3. Reword the new strings, and add them to every other `app_*.arb`.
4. Replace the placeholder `id` / `name` / `createdAt` fields on the entity
   and the DTO with the real ones, and check the endpoint in the remote data
   source against the contract in `packages/contracts`. The endpoint defaults
   to `<versionedUrl>/<name in kebab-case>`.

## What `--api true` writes

```
lib/features/orders/
  domain/entities/order.dart                       freezed, no JSON
  domain/repositories/orders_repository.dart       interface: fetchAll, fetchById
  data/models/order_dto.dart                       freezed + json, toEntity()
  data/datasources/orders_remote_data_source.dart  endpoints + ApiService calls
  data/repositories/orders_repository_impl.dart    impl + ordersRepositoryProvider
  presentation/providers/orders_provider.dart      OrdersList (AsyncNotifier)
  presentation/screens/orders_screen.dart          AsyncValueView list, pull to refresh
  presentation/widgets/
test/features/orders/
  data/repositories/orders_repository_impl_test.dart   decoding, path, typed failures
  presentation/screens/orders_screen_test.dart         data, empty and error states
```

`--api false` writes only the screen, an empty `widgets/` and a widget test.

The brick deliberately stops at reads. Add mutations to the repository and
the notifier as the feature needs them; `features/todos/` shows create,
update and delete with optimistic updates and rollback.

## Changing the brick

The templates under `__brick__/` are Dart with `{{mustache}}` placeholders,
so the analyzer skips them (`analysis_options.yaml`). CI catches mistakes:
the Mobile job generates one feature of each kind and runs format, analyze,
the architecture and spacing guards, and the generated tests. To check
locally, generate a throwaway feature, run the same commands, then delete
`lib/features/<name>` and `test/features/<name>`.
