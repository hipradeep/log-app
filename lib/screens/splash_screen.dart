import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/full_screen_page.dart';
import '../widgets/app_spacers.dart';
import 'main_navigation_screen.dart';
import 'welcome_screen.dart';
import 'pomodoro_timer_screen.dart';
import '../services/cache_service.dart';
import '../models/activity.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _pulseController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _taglineFadeAnimation;
  late final Animation<Offset> _taglineSlideAnimation;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.9, curve: Curves.easeOut),
    );

    _taglineSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    );

    _controller.forward();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    // Wait for the animation and display duration (3 seconds total)
    await Future.delayed(const Duration(seconds: 3));
    
    if (!mounted) return;

    // Check if there is an active running Pomodoro session
    final activeSession = await CacheService().getActivePomodoroSession();
    if (activeSession != null) {
      final endTimestamp = activeSession['endTimestamp'] as int? ?? 0;
      final isRunning = activeSession['isRunning'] as bool? ?? false;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (isRunning && now < endTimestamp) {
        final activityJson = activeSession['activity'] as Map<String, dynamic>;
        final remainingQueueJson = activeSession['remainingQueue'] as List<dynamic>? ?? [];
        final initialDurationMinutes = activeSession['initialDurationMinutes'] as int?;

        final activity = Activity.fromJson(activityJson);
        final remainingQueue = remainingQueueJson
            .map((a) => Activity.fromJson(Map<String, dynamic>.from(a as Map)))
            .toList();

        final secondsRemaining = ((endTimestamp - now) / 1000).round();

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PomodoroTimerScreen(
                activity: activity,
                remainingQueue: remainingQueue,
                initialDurationMinutes: initialDurationMinutes,
                initialSecondsRemaining: secondsRemaining,
              ),
            ),
          );
          return;
        }
      } else {
        await CacheService().clearActivePomodoroSession();
      }
    }

    final hasSeenWelcome = await CacheService().getHasSeenWelcome();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            hasSeenWelcome ? const MainNavigationScreen() : const WelcomeScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // CRITICAL: Registers this component to rebuild on theme switch
    return FullScreenPage(
      isScrollable: false,
      alignment: PageAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    child: Image.asset(
                      AppColors.isDarkMode(context)
                          ? 'assets/images/splash_logo_dark.png'
                          : 'assets/images/splash_logo.png',
                      width: 180,
                      height: 180,
                      fit: BoxFit.contain,
                      opacity: AlwaysStoppedAnimation<double>(
                        AppColors.isDarkMode(context) ? 0.70 : 0.85,
                      ),
                    ),
                    builder: (context, child) {
                      final t = _pulseAnimation.value;
                      return Transform.scale(
                        scale: 0.97 + (t * 0.05),
                        child: Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.primaryColor.withValues(
                              alpha: 0.08 + (t * 0.05),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryColor.withValues(
                                  alpha: 0.14 + (t * 0.10),
                                ),
                                blurRadius: 42 + (t * 16),
                                spreadRadius: 12 + (t * 8),
                              ),
                            ],
                          ),
                          child: child,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const VGapXl(),
            FadeTransition(
              opacity: _taglineFadeAnimation,
              child: SlideTransition(
                position: _taglineSlideAnimation,
                child: Text(
                  'TRACK YOUR LIFE',
                  style: AppTheme.bodySmall.copyWith(
                    letterSpacing: 4,
                    color: AppTheme.primaryAccentColor(context)
                        .withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const VGapXxl(),
        const VGapXxl(),
        // Loading Indicator at bottom
        FadeTransition(
          opacity: _fadeAnimation,
          child: SizedBox(
            width: 40,
            height: 2,
            child: LinearProgressIndicator(
              backgroundColor: AppTheme.borderColor(context),
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          ),
        ),
      ],
    );
  }
}
