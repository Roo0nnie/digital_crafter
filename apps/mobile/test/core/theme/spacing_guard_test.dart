import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_styles.dart';

/// Enforces `.ruler/mobile-spacing.md`: every gap and padding comes from
/// `AppSpacing` / `AppInsets`, never a raw number.
///
/// Source-level on purpose, like the other guards in this suite: a raw
/// `SizedBox(height: 10)` renders fine, so only reading the source catches it.
void main() {
  /// A gap: `SizedBox(height: 12)` or `SizedBox(width: 12)` with no child.
  /// A sized child (a spinner in a `SizedBox(height: 20, width: 20, child:`)
  /// is a size, not spacing, and is left alone.
  final rawGap = RegExp(
    r'SizedBox\(\s*(?:height|width):\s*[1-9]\d*(?:\.\d+)?\s*\)',
  );

  /// Any non-zero literal inside an `EdgeInsets` constructor, first argument
  /// or later, positional or named.
  final rawInsets = RegExp(
    r'EdgeInsets\.(?:all|symmetric|only|fromLTRB)\((?:[^)]*?[,:])?\s*[1-9]\d*(?:\.\d+)?\s*[,)]',
  );

  /// `spacing: 8` / `runSpacing: 8` on Row, Column and Wrap.
  final rawSpacing = RegExp(
    r'\b(?:spacing|runSpacing):\s*[1-9]\d*(?:\.\d+)?\b',
  );

  List<File> sources() => Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.endsWith('.g.dart'))
      .where((f) => !f.path.endsWith('.freezed.dart'))
      .toList();

  test('the patterns catch what the rule forbids', () {
    bool flagged(String code) => [
      rawGap,
      rawInsets,
      rawSpacing,
    ].any((pattern) => pattern.hasMatch(code));

    for (final bad in [
      'const SizedBox(height: 10)',
      'SizedBox(width: 16)',
      'EdgeInsets.all(12)',
      'EdgeInsets.symmetric(horizontal: 20)',
      'EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: 10)',
      'EdgeInsets.fromLTRB(24, 0, 24, 24)',
      'EdgeInsets.only(\n  top: 8,\n)',
      'Wrap(spacing: 8)',
    ]) {
      expect(flagged(bad), isTrue, reason: 'should flag: $bad');
    }

    for (final good in [
      'const SizedBox(height: AppSpacing.section)',
      'SizedBox(height: 20, width: 20, child: spinner)',
      'EdgeInsets.all(AppSpacing.card)',
      'EdgeInsets.fromLTRB(AppSpacing.s24, 0, AppSpacing.s24, AppSpacing.s24)',
      'EdgeInsets.only(bottom: 0)',
      'EdgeInsets.zero',
      'Wrap(spacing: AppSpacing.item)',
    ]) {
      expect(flagged(good), isFalse, reason: 'should allow: $good');
    }
  });

  test('no raw spacing numbers in lib/', () {
    final offenders = <String>[];
    for (final file in sources()) {
      final source = file.readAsStringSync();
      for (final pattern in [rawGap, rawInsets, rawSpacing]) {
        for (final match in pattern.allMatches(source)) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length;
          offenders.add('${file.path}:${line + 1}  ${match.group(0)!.trim()}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Use AppSpacing / AppInsets (see .ruler/mobile-spacing.md):\n'
          '${offenders.join('\n')}',
    );
  });

  test('the scale stays on the 8-point grid', () {
    const scale = [
      AppSpacing.s4,
      AppSpacing.s8,
      AppSpacing.s12,
      AppSpacing.s16,
      AppSpacing.s24,
      AppSpacing.s32,
      AppSpacing.s40,
      AppSpacing.s48,
      AppSpacing.s56,
      AppSpacing.s64,
    ];
    for (final value in scale) {
      expect(value % 4, 0, reason: '$value is off the grid');
    }
  });

  test('semantic tokens point at scale values', () {
    expect(AppSpacing.screenHorizontal, AppSpacing.s24);
    expect(AppSpacing.section, AppSpacing.s24);
    expect(AppSpacing.group, AppSpacing.s16);
    expect(AppSpacing.label, AppSpacing.s8);
    expect(AppSpacing.item, AppSpacing.s8);
    expect(AppSpacing.inline, AppSpacing.s12);
    expect(AppSpacing.card, AppSpacing.s16);
    expect(AppSpacing.minTapTarget, AppSpacing.s48);
  });
}
