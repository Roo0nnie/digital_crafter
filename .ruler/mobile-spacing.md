---
description: Spacing, gaps and layout rhythm for the Flutter app in apps/mobile
globs: ["apps/mobile/lib/**/*.dart"]
alwaysApply: false
---

# Mobile Spacing Rules (`apps/mobile/`)

Every gap, padding and margin comes from `AppSpacing` or `AppInsets` in
`lib/core/theme/app_styles.dart`. A raw number in `SizedBox`, `EdgeInsets`,
`Padding`, `spacing:` or `runSpacing:` is a review finding.

## The grid

8-point grid. Every value is a multiple of 8; 4 and 12 are the only
half-steps, for tight pairs such as an icon and its label.

| Scale token | px | Typical use |
| --- | --- | --- |
| `s4` | 4 | Hairline nudges: a badge against its icon, text baseline fixes |
| `s8` | 8 | Label → value, sibling chips, swatches, small buttons |
| `s12` | 12 | Icon → text, inside compact tiles |
| `s16` | 16 | Between form fields, card padding, screen top/bottom |
| `s24` | 24 | Screen left/right edge, between sections |
| `s32` | 32 | Above a primary action, around a hero block |
| `s40` | 40 | Large header blocks |
| `s48` | 48 | Minimum tap target height; empty-state spacing |
| `s56` | 56 | App bar / bottom bar height |

## Semantic tokens: use these first

Pick by **what the space is for**, not by how big it looks. A semantic token
lets the whole app's rhythm change in one place.

| Token | Value | Use it for |
| --- | --- | --- |
| `AppSpacing.screenHorizontal` | 24 | Left and right edge of every screen's content |
| `AppSpacing.screenVertical` | 16 | Top and bottom edge of scrollable content |
| `AppSpacing.section` | 24 | Between unrelated sections ("Select color" ↔ "Select size") |
| `AppSpacing.group` | 16 | Between related blocks inside a section (form fields) |
| `AppSpacing.label` | 8 | Between a label and the control or value it names |
| `AppSpacing.item` | 8 | Between siblings in a `Row` or `Wrap` (chips, swatches) |
| `AppSpacing.inline` | 12 | Between an icon and the text beside it |
| `AppSpacing.card` | 16 | Inside cards, tiles, sheets, dialogs |
| `AppSpacing.minTapTarget` | 48 | Minimum height of anything tappable |

| Insets | Equals |
| --- | --- |
| `AppInsets.screenH` | horizontal `screenHorizontal` |
| `AppInsets.screen` | horizontal `screenHorizontal`, vertical `screenVertical` |
| `AppInsets.card` | all sides `card` |

## Reference layout

How the tokens land on a typical detail screen. Copy this rhythm for new
screens.

```
┌──────────────────────────────────────────┐
│ ←        Screen title             [icon] │  app bar: s56 tall
├──────────────────────────────────────────┤
│                                          │  screenVertical (16)
│ ├24┤┌──────────────────────────────┐├24┤ │  screenHorizontal (24) each side
│    │                              │      │
│    │         hero / media         │      │
│    │                              │      │
│    └──────────────────────────────┘      │
│      [thumb]├8┤[thumb]├8┤[thumb]         │  item (8) between siblings
│                                          │  ── section (24) ──
│    Label                                 │
│      ↕ label (8)                         │
│    Value / control                       │
│                                          │  ── section (24) ──
│    Section title                         │
│      ↕ label (8)                         │
│    (●)├8┤( )├8┤( )├8┤( )                 │  item (8)
│                                          │  ── section (24) ──
│    [icon]├12┤Row action             ›    │  inline (12); row ≥ 48 tall
│      ↕ group (16)                        │
│    [icon]├12┤Row action             ›    │
│                                          │  s32 above the primary action
│    ┌──────────────────────────────┐      │
│    │        Primary action        │      │  height ≥ minTapTarget (48)
│    └──────────────────────────────┘      │
│                                          │  screenVertical (16) + safe area
└──────────────────────────────────────────┘
```

## How to write it

```dart
// Good: semantic tokens, const-friendly
Padding(
  padding: AppInsets.screen,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Select size', style: theme.textTheme.titleSmall),
      const SizedBox(height: AppSpacing.label),
      Wrap(spacing: AppSpacing.item, runSpacing: AppSpacing.item, children: chips),
      const SizedBox(height: AppSpacing.section),
      const _PickupSection(),
    ],
  ),
);

// Bad: raw numbers, and a size that is not on the grid
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 20),
  child: Column(children: [title, const SizedBox(height: 10), chips]),
);
```

## Rules

1. **No raw spacing numbers.** Use a semantic token; fall back to a scale token
   (`AppSpacing.s32`) only when no semantic token describes the space.
2. **Never off-grid.** No 5, 10, 14, 15, 20, 30. If a design shows one, round
   to the nearest token and note it in the PR.
3. **One screen edge.** Content aligns to `screenHorizontal`. Only full-bleed
   media and dividers may cross it.
4. **Space by relationship.** Closer means more related: `label` (8) <
   `inline` (12) < `group` (16) < `section` (24). Never put a larger gap
   inside a group than between groups.
5. **Prefer `spacing:`** on `Row`, `Column` (Flutter 3.27+) and `Wrap` over
   interleaved `SizedBox`es for evenly spaced siblings.
6. **Tap targets ≥ 48.** Grow the hit area with padding, not the icon.
7. **Respect the safe area.** Screens use `SafeArea` or `Scaffold`; never pad
   for a notch by hand.
8. **Sizes of things are not spacing.** Icon sizes, radii (`AppRadii`) and
   font sizes (`textTheme`) have their own tokens; do not borrow `AppSpacing`
   for them.

## Migrating existing code

Older screens still use raw numbers that sit on the grid
(`SizedBox(height: 24)`). Replace them with the semantic token for the
relationship when you touch the file; do not mass-rewrite unrelated files.
