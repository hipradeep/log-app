import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';
import 'welcome_screen.dart';

/// Developer / preview hub for newly added or redesigned screens.
class DevScreen extends StatelessWidget {
  const DevScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryAccent = AppColors.primaryAccentColor(context);

    return FullScreenPage(
      title: 'Dev',
      showBackButton: true,
      padding: const EdgeInsets.all(AppDimensions.screenHorizontalPadding),
      children: [
        Container(
          decoration: AppComponents.cardDecoration(context),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: AppRadius.cardRadius,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const WelcomeScreen(popOnComplete: true),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: AppComponents.iconContainerDecoration(context),
                      child: Icon(
                        Icons.rocket_launch_outlined,
                        size: AppDimensions.iconSm,
                        color: primaryAccent,
                      ),
                    ),
                    const HGapMd(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Onboarding Screens',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.headingTextColor(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Preview welcome & onboarding flow',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondaryColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: AppDimensions.iconSm,
                      color: AppColors.textSecondaryColor(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
