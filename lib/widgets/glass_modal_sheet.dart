import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';

class GlassModalSheet extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool isScrollable;

  const GlassModalSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.isScrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    // Register dependency for dynamic theme switching
    Theme.of(context);

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const VGapMd(),
        // Drag handle
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderColor(context),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
        const VGapLg(),
        // Header (Title, Subtitle, Close Button)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.heading2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const VGapXs(),
                      Text(
                        subtitle!,
                        style: AppTextStyles.bodyRegular.copyWith(
                          color: AppTheme.textSecondaryColor(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const HGapMd(),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainerColor(context),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppTheme.primaryAccentColor(context),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const VGapLg(),
        Divider(
          color: AppTheme.dividerColor,
          height: 1,
          thickness: AppDimensions.borderWidth,
          indent: AppSpacing.screenHorizontal,
          endIndent: AppSpacing.screenHorizontal,
        ),
        const VGapMd(),
        if (isScrollable)
          Flexible(
            child: ListView(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              children: children,
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...children,
                const VGapMd(),
              ],
            ),
          ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.largeCard),
          ),
          border: Border.all(
            color: AppTheme.borderColor(context),
            width: AppDimensions.borderWidth,
          ),
        ),
        child: SafeArea(
          child: content,
        ),
      ),
    );
  }
}
