import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';

/// A premium, reusable action button component that supports both single primary button
/// and dual action buttons (Secondary Outline + Primary Elevated) side by side.
class AppActionButtons extends StatelessWidget {
  final String primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final bool isPrimaryLoading;
  final bool isSecondaryLoading;
  final Color? primaryColor;
  final Color? secondaryColor;
  final int primaryFlex;
  final int secondaryFlex;
  final double height;

  const AppActionButtons({
    super.key,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.isPrimaryLoading = false,
    this.isSecondaryLoading = false,
    this.primaryColor,
    this.secondaryColor,
    this.primaryFlex = 2,
    this.secondaryFlex = 1,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final actualPrimaryColor = primaryColor ?? AppTheme.primaryColor;
    final actualSecondaryColor = secondaryColor ?? AppTheme.errorColor;
    final hasSecondary = onSecondaryPressed != null && secondaryLabel != null && secondaryLabel!.isNotEmpty;

    final primaryBtn = ElevatedButton(
      onPressed: (isPrimaryLoading || isSecondaryLoading) ? null : onPrimaryPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: Size(double.infinity, height),
        backgroundColor: actualPrimaryColor,
        foregroundColor: Colors.white,
        textStyle: AppTextStyles.buttonLabel.copyWith(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.buttonRadius,
        ),
        elevation: 0,
      ),
      child: isPrimaryLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(primaryLabel),
    );

    if (!hasSecondary) {
      return primaryBtn;
    }

    return Row(
      children: [
        // Secondary Button (Flex 1)
        Expanded(
          flex: secondaryFlex,
          child: OutlinedButton(
            onPressed: (isPrimaryLoading || isSecondaryLoading) ? null : onSecondaryPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: Size(0, height),
              foregroundColor: actualSecondaryColor,
              side: BorderSide(color: actualSecondaryColor, width: 1),
              textStyle: AppTextStyles.buttonLabel
                  .copyWith(color: actualSecondaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.buttonRadius,
              ),
            ),
            child: isSecondaryLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: actualSecondaryColor,
                    ),
                  )
                : Text(secondaryLabel!),
          ),
        ),
        const HGapMd(),
        // Primary Button (Flex 2)
        Expanded(
          flex: primaryFlex,
          child: primaryBtn,
        ),
      ],
    );
  }
}
