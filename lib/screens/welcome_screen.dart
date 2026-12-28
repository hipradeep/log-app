import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/cache_service.dart';
import '../core/theme/app_theme.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';
import 'main_navigation_screen.dart';

class WelcomeScreen extends StatefulWidget {
  final bool popOnComplete;

  const WelcomeScreen({super.key, this.popOnComplete = false});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const int _pageCount = 4;

  final PageController _pageController = PageController();
  bool _isStarting = false;
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _getStarted() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);

    await CacheService().saveHasSeenWelcome(true);

    if (!mounted) return;
    if (widget.popOnComplete) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  void _next() {
    if (_currentPage == _pageCount - 1) {
      _getStarted();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    if (_currentPage == 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFirstPage = _currentPage == 0;
    final isLastPage = _currentPage == _pageCount - 1;
    final brightness = Theme.of(context).brightness;

    return FullScreenPage(
      showScaffold: true,
      isScrollable: false,
      backgroundWidgets: [
        Positioned(
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: SvgPicture.asset(
              'assets/images/onboarding_bg.svg',
              width: MediaQuery.sizeOf(context).width * 1.05,
              fit: BoxFit.contain,
              alignment: Alignment.bottomRight,
              colorFilter: ColorFilter.mode(
                Colors.white.withValues(alpha: 0.8),
                BlendMode.modulate,
              ),
            ),
          ),
        ),
      ],
      padding: EdgeInsets.fromLTRB(
        AppDimensions.screenHorizontalPadding,
        AppSpacing.md,
        AppDimensions.screenHorizontalPadding,
        AppSpacing.lg,
      ),
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _pageCount,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => _buildPage(context, index),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_pageCount, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 8,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryAccentColor(context)
                    : AppColors.primaryBorderColor(context),
                borderRadius: AppRadius.pillRadius,
              ),
            );
          }),
        ),
        const VGapLg(),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isStarting ? null : _next,
            style: AppComponents.primaryButtonStyle(brightness: brightness),
            child: _isStarting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isLastPage
                            ? 'Start Logging'
                            : (isFirstPage ? 'Get Started' : 'Continue'),
                        style: AppTextStyles.buttonLabel.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const HGapSm(),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFirstPage(BuildContext context) {
    final primaryAccent = AppColors.primaryAccentColor(context);
    final headingColor = AppColors.headingTextColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogLogo(fontSize: 32),
            const Spacer(),
            TextButton(
              onPressed: _isStarting ? null : _getStarted,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondaryColor(context),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
              ),
              child: Text(
                'Skip',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const VGapXl(),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Track your\ndaily life,\n',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: headingColor,
                ),
              ),
              TextSpan(
                text: 'your way.',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: primaryAccent,
                ),
              ),
            ],
          ),
        ),
        const VGapMd(),
        Text(
          'Build healthy habits, stay focused and make steady progress towards a better you.',
          style: AppTextStyles.onboardingBody.copyWith(
            color: headingColor,
          ),
        ),
        const VGapLg(),
        Expanded(
          child: Center(
            child: ClipRRect(
              borderRadius: AppRadius.largeCardRadius,
              child: SvgPicture.asset(
                'assets/images/welcome_logbook_illustration.svg',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        const VGapMd(),
      ],
    );
  }

  Widget _buildSecondPage(BuildContext context) {
    final primaryAccent = AppColors.primaryAccentColor(context);
    final headingColor = AppColors.headingTextColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogLogo(fontSize: 32),
            const Spacer(),
            TextButton(
              onPressed: _isStarting ? null : _getStarted,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondaryColor(context),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
              ),
              child: Text(
                'Skip',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const VGapXl(),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'All your life\nlogs in one\n',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: headingColor,
                ),
              ),
              TextSpan(
                text: 'simple space.',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: primaryAccent,
                ),
              ),
            ],
          ),
        ),
        const VGapMd(),
        Text(
          'Track activities, notes, expenses, weight, fasting and more — all in one place.',
          style: AppTextStyles.onboardingBody.copyWith(
            color: headingColor,
          ),
        ),
        const VGapXl(),
        Expanded(
          child: Center(
            child: SvgPicture.asset(
              'assets/images/welcome_feature_cards.svg',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const VGapMd(),
      ],
    );
  }

  Widget _buildThirdPage(BuildContext context) {
    final primaryAccent = AppColors.primaryAccentColor(context);
    final headingColor = AppColors.headingTextColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogLogo(fontSize: 32),
            const Spacer(),
            TextButton(
              onPressed: _isStarting ? null : _getStarted,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondaryColor(context),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
              ),
              child: Text(
                'Skip',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const VGapXl(),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Build\nconsistency\nwith visible\n',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: headingColor,
                ),
              ),
              TextSpan(
                text: 'progress.',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: primaryAccent,
                ),
              ),
            ],
          ),
        ),
        const VGapMd(),
        Text(
          'Track your streaks, see your activity history and stay motivated every day.',
          style: AppTextStyles.onboardingBody.copyWith(
            color: headingColor,
          ),
        ),
        const VGapXl(),
        Expanded(
          child: Center(
            child: SvgPicture.asset(
              'assets/images/welcome_streak_card.svg',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const VGapMd(),
      ],
    );
  }

  Widget _buildFourthPage(BuildContext context) {
    final primaryAccent = AppColors.primaryAccentColor(context);
    final headingColor = AppColors.headingTextColor(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppLogLogo(fontSize: 32),
            const Spacer(),
            TextButton(
              onPressed: _isStarting ? null : _getStarted,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondaryColor(context),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
              ),
              child: Text(
                'Skip',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const VGapXl(),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Understand\nyourself and\nimprove\n',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: headingColor,
                ),
              ),
              TextSpan(
                text: 'every day.',
                style: AppTextStyles.onboardingHeadline.copyWith(
                  color: primaryAccent,
                ),
              ),
            ],
          ),
        ),
        const VGapMd(),
        Text(
          'Turn your logs into meaningful insights and make better choices for a healthier, happier you.',
          style: AppTextStyles.onboardingBody.copyWith(
            color: headingColor,
          ),
        ),
        const VGapXl(),
        Expanded(
          child: Center(
            child: SvgPicture.asset(
              'assets/images/welcome_insights_card.svg',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const VGapMd(),
      ],
    );
  }

  Widget _buildPage(BuildContext context, int index) {
    if (index == 0) {
      return _buildFirstPage(context);
    }
    if (index == 1) {
      return _buildSecondPage(context);
    }
    if (index == 2) {
      return _buildThirdPage(context);
    }
    return _buildFourthPage(context);
  }
}
