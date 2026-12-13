import 'package:flutter/material.dart';
import 'package:mobile/l10n/l10n.dart';

/// English strings, for asserting on what a screen shows:
/// `expect(find.text(en.commonRetry), findsOneWidget)`.
final en = lookupAppLocalizations(const Locale('en'));

/// A [MaterialApp] with the app's localizations, for pumping one screen.
/// Screens read `context.l10n`, which fails without the delegates.
Widget localizedApp({required Widget home}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
