import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:mobile/l10n/gen/app_localizations.dart';

// One import gives a screen both the extension and the generated class.
export 'package:mobile/l10n/gen/app_localizations.dart';

/// `context.l10n.signIn` instead of `AppLocalizations.of(context).signIn`.
///
/// Every user-facing string comes from here: add it to `lib/l10n/app_en.arb`
/// (with a description) and run `flutter gen-l10n`, or let `flutter run` do it.
/// `test/l10n/hardcoded_strings_test.dart` rejects string literals in widgets.
extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Strings in the device language, for code that runs without a
/// [BuildContext]: notification channels registered before `runApp`, for one.
/// Resolves the same way [MaterialApp] does, English when unsupported.
AppLocalizations deviceLocalizations() => lookupAppLocalizations(
  basicLocaleListResolution(
    PlatformDispatcher.instance.locales,
    AppLocalizations.supportedLocales,
  ),
);
