import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sequential stages of the 4-stage progressive onboarding flow.
enum OnboardingStage {
  /// Onboarding is complete (or returning user goes straight to Home).
  idle,

  /// Stage 1: Branded splash + 4-slide value carousel.
  carousel,

  /// Stage 2: Live spotlight tour overlaid on the real Home screen.
  spotlightTour,

  /// Stage 3a: "What should we call you?" modal bottom sheet.
  nameSheet,

  /// Stage 3b: "Set your first budget" prompt modal bottom sheet.
  budgetPrompt,

  /// Stage 4: Live-preview first budget setup modal bottom sheet.
  budgetSetup,
}

/// Manages active in-progress progressive onboarding stages in memory while
/// final completion (`onboardingCompleted`) and profile values persist in Drift.
class OnboardingFlowNotifier extends Notifier<OnboardingStage> {
  @override
  OnboardingStage build() => OnboardingStage.idle;

  void startCarousel() => state = OnboardingStage.carousel;

  void enterSpotlightTour() => state = OnboardingStage.spotlightTour;

  void openNameSheet() => state = OnboardingStage.nameSheet;

  void openBudgetPrompt() => state = OnboardingStage.budgetPrompt;

  void openBudgetSetup() => state = OnboardingStage.budgetSetup;

  void complete() => state = OnboardingStage.idle;
}

final onboardingStageProvider =
    NotifierProvider<OnboardingFlowNotifier, OnboardingStage>(
      OnboardingFlowNotifier.new,
    );
