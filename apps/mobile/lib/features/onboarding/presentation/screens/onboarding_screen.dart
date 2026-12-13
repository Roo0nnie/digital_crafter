import 'package:mobile/core/theme/app_styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:mobile/core/constants/app_info.dart';
import 'package:mobile/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:mobile/l10n/l10n.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return IntroductionScreen(
      globalBackgroundColor: theme.scaffoldBackgroundColor,
      pages: [
        _buildPage(
          theme: theme,
          icon: CupertinoIcons.rocket_fill,
          gradientColors: [colorScheme.primary, colorScheme.tertiary],
          title: l10n.onboardingWelcomeTitle(AppInfo.name),
          body: l10n.onboardingWelcomeBody,
        ),
        _buildPage(
          theme: theme,
          icon: CupertinoIcons.checkmark_seal_fill,
          gradientColors: [colorScheme.tertiary, colorScheme.secondary],
          title: l10n.onboardingOrganizedTitle,
          body: l10n.onboardingOrganizedBody,
        ),
        _buildPage(
          theme: theme,
          icon: CupertinoIcons.person_2_fill,
          gradientColors: [colorScheme.secondary, colorScheme.primary],
          title: l10n.onboardingSecureTitle,
          body: l10n.onboardingSecureBody,
        ),
      ],
      showSkipButton: true,
      skip: Text(
        l10n.onboardingSkip,
        style: TextStyle(
          color: colorScheme.onSurface.withValues(alpha: 0.6),
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
        ),
      ),
      next: Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          CupertinoIcons.arrow_right,
          color: colorScheme.onPrimaryContainer,
          size: 20,
        ),
      ),
      done: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          l10n.onboardingStart,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      onDone: () {
        ref.read(onboardingStateProvider.notifier).completeOnboarding();
      },
      onSkip: () {
        ref.read(onboardingStateProvider.notifier).completeOnboarding();
      },
      dotsDecorator: DotsDecorator(
        size: const Size.square(8.0),
        activeSize: const Size(24.0, 8.0),
        activeColor: colorScheme.primary,
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        activeShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        spacing: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      ),
      isProgressTap: false,
      curve: Curves.easeOutCubic,
      scrollPhysics: const BouncingScrollPhysics(),
      controlsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        0,
        AppSpacing.s24,
        AppSpacing.s24,
      ),
    );
  }

  PageViewModel _buildPage({
    required ThemeData theme,
    required IconData icon,
    required List<Color> gradientColors,
    required String title,
    required String body,
  }) {
    return PageViewModel(
      titleWidget: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s48), // Generous spacing
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineLarge!.copyWith(
            fontWeight: FontWeight.w600, // Semibold Apple style
            color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
      ),
      bodyWidget: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s24,
          vertical: AppSpacing.s16,
        ),
        child: Text(
          body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            height: 1.47,
          ),
        ),
      ),
      image: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Flexible, not a fixed box: this is decorative top spacing, and
            // on a short viewport 64 + the 180 circle exceeds the slot the
            // carousel gives this widget, overflowing by a few pixels.
            // Letting the spacer absorb the shortfall keeps the art intact.
            const Flexible(child: SizedBox(height: AppSpacing.s64)),
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh.withValues(
                  alpha: 0.5,
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 32,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      decoration: PageDecoration(
        imagePadding: EdgeInsets.zero,
        bodyPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        titlePadding: EdgeInsets.zero,
        bodyAlignment: Alignment.center,
        imageAlignment: Alignment.center,
      ),
    );
  }
}
