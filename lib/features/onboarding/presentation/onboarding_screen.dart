import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/keepr_theme.dart';
import '../../../core/widgets/keepr_splash_screen.dart';
import '../../../core/widgets/keepr_widgets.dart';
import '../providers/onboarding_flow_provider.dart';

class _ValueSlide {
  const _ValueSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String badge;
  final String title;
  final String description;
}

/// Stage 1 of progressive onboarding:
/// Brief branded splash (`keepr.` / `by twive.`) transitioning into a skippable
/// 4-slide value carousel using existing keepr theme tokens and components.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.skipSplashIntro = false});

  final bool skipSplashIntro;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<_ValueSlide> _slides = [
    _ValueSlide(
      icon: Icons.account_balance_wallet_outlined,
      badge: 'Keep Room',
      title: 'Know your real daily safe-to-spend.',
      description:
          'See what is truly free to spend today, this week, or this month—with zero guesswork.',
    ),
    _ValueSlide(
      icon: Icons.bolt_rounded,
      badge: 'Fast Entry',
      title: 'Log expenses in one tap.',
      description:
          'Tap + or speak naturally to log expenses, income, and savings in seconds.',
    ),
    _ValueSlide(
      icon: Icons.savings_outlined,
      badge: 'Bills & Jars',
      title: 'Keep recurring bills & savings jars organized.',
      description:
          'Reserve upcoming bills before they hit and watch your named Keep Jars grow.',
    ),
    _ValueSlide(
      icon: Icons.offline_pin_rounded,
      badge: '100% On-Device',
      title: '100% offline-first & private.',
      description:
          'No accounts, no cloud syncs, no bank links. Your data stays privately on this device.',
    ),
  ];

  final PageController _pageController = PageController();
  Timer? _splashTimer;
  late bool _showingSplash;
  int _currentPage = 0;
  bool _isAdvancing = false;

  @override
  void initState() {
    super.initState();
    _showingSplash = !widget.skipSplashIntro;
    if (_showingSplash) {
      _splashTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted && _showingSplash) {
          setState(() => _showingSplash = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _enterLiveTour() async {
    if (_isAdvancing) return;
    setState(() => _isAdvancing = true);
    try {
      await ref.read(databaseProvider).prepareOnboardingProfile();
      if (!mounted) return;
      ref.read(onboardingStageProvider.notifier).enterSpotlightTour();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('Could not prepare local setup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAdvancing = false);
    }
  }

  void _onNextPressed() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      _enterLiveTour();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _showingSplash
          ? GestureDetector(
              key: const ValueKey('onboarding_splash'),
              onTap: () {
                _splashTimer?.cancel();
                setState(() => _showingSplash = false);
              },
              child: const KeeprSplashScreen(),
            )
          : Scaffold(
              key: const ValueKey('onboarding_carousel'),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        KeeprSpacing.xl,
                        KeeprSpacing.md,
                        KeeprSpacing.xl,
                        KeeprSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top header: keepr. mark + top-right "Skip"
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const KeeprLogo(size: 32),
                                    const SizedBox(width: KeeprSpacing.xs),
                                    Flexible(
                                      child: Text(
                                        'keepr.',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.8,
                                              color: theme.colorScheme.primary,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                key: const Key('onboarding_carousel_skip'),
                                onPressed: _isAdvancing ? null : _enterLiveTour,
                                child: const Text('Skip'),
                              ),
                            ],
                          ),
                          const SizedBox(height: KeeprSpacing.lg),

                          // 4-slide Value Carousel
                          Expanded(
                            child: PageView.builder(
                              controller: _pageController,
                              itemCount: _slides.length,
                              onPageChanged: (index) {
                                setState(() => _currentPage = index);
                              },
                              itemBuilder: (context, index) {
                                final slide = _slides[index];
                                return _CarouselSlideView(slide: slide);
                              },
                            ),
                          ),
                          const SizedBox(height: KeeprSpacing.lg),

                          // Page indicator dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < _slides.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: KeeprSpacing.xxs,
                                  ),
                                  width: i == _currentPage ? 24 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: i == _currentPage
                                        ? theme.colorScheme.primary
                                        : colors.borderSubtle,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: KeeprSpacing.xl),

                          // Primary bottom CTA: Next -> Get started
                          FilledButton(
                            key: const Key('onboarding_carousel_next'),
                            onPressed: _isAdvancing ? null : _onNextPressed,
                            child: Text(
                              _currentPage == _slides.length - 1
                                  ? 'Get started'
                                  : 'Next',
                            ),
                          ),
                          const SizedBox(height: KeeprSpacing.sm),
                          Center(
                            child: Text(
                              'by twive.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.textMuted,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _CarouselSlideView extends StatelessWidget {
  const _CarouselSlideView({required this.slide});

  final _ValueSlide slide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.keeprColors;

    return Center(
      child: SingleChildScrollView(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(KeeprSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: colors.positiveContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        slide.icon,
                        size: 28,
                        color: colors.positive,
                      ),
                    ),
                    const SizedBox(width: KeeprSpacing.sm),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KeeprSpacing.sm,
                          vertical: KeeprSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          slide.badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KeeprSpacing.xl),
                Text(
                  slide.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: KeeprSpacing.sm),
                Text(
                  slide.description,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.textMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
