/// The product's name as the UI shows it.
///
/// `scripts/rename.mjs` rewrites this together with the bundle id and the
/// native app names, so there is one place to look. The launcher label per
/// environment (`<name> Dev`) comes from APP_NAME in `config/<env>.json`.
class AppInfo {
  AppInfo._();

  static const String name = 'Turbo Template';
}
