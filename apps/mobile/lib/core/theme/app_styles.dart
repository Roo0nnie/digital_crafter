import 'package:flutter/material.dart';

/// The spacing scale. Every gap, padding and margin in the app comes from
/// here; see `.ruler/mobile-spacing.md` for which token to use where.
///
/// An 8-point grid: every value is a multiple of 8, with 4 and 12 as the only
/// half-steps, for tight pairs such as an icon and its label.
class AppSpacing {
  AppSpacing._();

  // Scale. Use a semantic token below when one fits; reach for these only
  // when none does.
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;
  static const double s40 = 40.0;
  static const double s48 = 48.0;
  static const double s56 = 56.0;
  static const double s64 = 64.0;

  // Semantic tokens: what the space is for, not how big it is.

  /// Left and right edge of every screen's content.
  static const double screenHorizontal = s24;

  /// Top and bottom edge of scrollable screen content.
  static const double screenVertical = s16;

  /// Between unrelated sections of a screen, e.g. "Select color" and
  /// "Select size".
  static const double section = s24;

  /// Between related blocks inside one section, e.g. form fields.
  static const double group = s16;

  /// Between a label and the control or value it names.
  static const double label = s8;

  /// Between sibling items in a row or wrap: chips, swatches, buttons.
  static const double item = s8;

  /// Between an icon and the text next to it.
  static const double inline = s12;

  /// Inside cards, tiles and sheets.
  static const double card = s16;

  /// Minimum height of anything tappable (Material and Apple guidance).
  static const double minTapTarget = s48;
}

/// Ready-made [EdgeInsets] for the semantic tokens in [AppSpacing].
class AppInsets {
  AppInsets._();

  /// Horizontal screen padding only. Use for content that scrolls to the edge.
  static const EdgeInsets screenH = EdgeInsets.symmetric(
    horizontal: AppSpacing.screenHorizontal,
  );

  /// Full screen padding.
  static const EdgeInsets screen = EdgeInsets.symmetric(
    horizontal: AppSpacing.screenHorizontal,
    vertical: AppSpacing.screenVertical,
  );

  /// Padding inside cards, tiles and sheets.
  static const EdgeInsets card = EdgeInsets.all(AppSpacing.card);
}

class AppRadii {
  AppRadii._();
  static const double small = 8.0;
  static const double medium = 12.0;
  static const double pill = 24.0;
  static const double circle = 999.0;

  static final BorderRadius smallRadius = BorderRadius.circular(small);
  static final BorderRadius mediumRadius = BorderRadius.circular(medium);
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
}

class AppShadows {
  AppShadows._();

  static BoxShadow subtle(ColorScheme colorScheme) {
    return BoxShadow(
      offset: const Offset(0, 2),
      blurRadius: 20,
      color: colorScheme.shadow.withValues(alpha: 0.06),
    );
  }
}

class AppMotion {
  AppMotion._();
  static const Duration durationFast = Duration(milliseconds: 200);
  static const Duration durationStandard = Duration(milliseconds: 300);
  static const Curve enterCurve = Curves.easeOutCubic;
  static const Curve transitionCurve = Curves.easeInOutQuart;
}
