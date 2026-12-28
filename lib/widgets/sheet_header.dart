import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';

/// Standardized bottom-sheet header with optional leading icon, 22px title,
/// subtitle or custom widget below the title, and a compact 32x32 close button.
class SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? leading;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry padding;
  final bool showDivider;

  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.onClose,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontal,
    ),
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (leading != null) ...[
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.isDarkMode(context)
                        ? AppTheme.primaryColor.withValues(alpha: 0.12)
                        : const Color(0xFFF3EFFF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.22),
                      width: AppDimensions.borderWidth,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: leading,
                ),
                const HGapMd(),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 22,
                        height: 1.18,
                      ),
                    ),
                    if (subtitleWidget != null) ...[
                      const VGapXs(),
                      subtitleWidget!,
                    ] else if (subtitle != null) ...[
                      const VGapXs(),
                      Text(
                        subtitle!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondaryColor(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const HGapMd(),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.subtleFillColor(context),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.borderColor(context),
                    width: AppDimensions.borderWidth,
                  ),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onClose ?? () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppTheme.textSecondaryColor(context),
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) ...[
          const VGapMd(),
          Padding(
            padding: padding,
            child: Divider(
              color: AppTheme.borderColor(context),
              height: 1,
              thickness: AppDimensions.borderWidth,
            ),
          ),
        ],
      ],
    );
  }
}
