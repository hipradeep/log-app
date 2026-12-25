import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        title,
        style: AppTextStyles.heading3.copyWith(
          color: AppTheme.headingTextColor(context),
        ),
      ),
      content: Text(
        message,
        style: AppTextStyles.bodyRegular.copyWith(
          color: AppTheme.textSecondaryColor(context),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Cancel',
            style: AppTextStyles.label.copyWith(
              color: AppTheme.textSecondaryColor(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            'Delete',
            style: AppTextStyles.label.copyWith(
              color: AppTheme.errorColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
