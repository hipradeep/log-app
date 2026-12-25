import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class AppPremiumFab extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final double right;

  const AppPremiumFab({
    super.key,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    this.right = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Positioned(
      bottom: bottomPadding + 36,
      right: right,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.primaryColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
