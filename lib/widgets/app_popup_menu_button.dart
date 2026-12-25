import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';


class AppPopupMenuButton extends StatelessWidget {
  final PopupMenuItemSelected<String> onSelected;
  final List<PopupMenuEntry<String>> Function(BuildContext) itemBuilder;

  const AppPopupMenuButton({
    super.key,
    required this.onSelected,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      color: AppTheme.surface(context),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.inputRadius,
        side: BorderSide(color: AppTheme.borderColor(context), width: 1),
      ),
      onSelected: onSelected,
      itemBuilder: itemBuilder,
      child: Container(
        padding: const EdgeInsets.only(left: 12, right: 4, top: 8, bottom: 8),
        color: Colors.transparent,
        child: Icon(
          Icons.more_vert,
          color: AppTheme.textSecondaryColor(context),
          size: 20,
        ),
      ),
    );
  }
}
