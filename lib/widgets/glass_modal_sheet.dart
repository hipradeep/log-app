import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';
import 'sheet_header.dart';

class GlassModalSheet extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool isScrollable;
  final String? headerIllustrationAsset;
  final Widget? leadingIcon;

  const GlassModalSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.isScrollable = false,
    this.headerIllustrationAsset,
    this.leadingIcon,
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
        // Header (Title, Subtitle, Close Button, Divider)
        SheetHeader(
          title: title,
          subtitle: subtitle,
          leading: leadingIcon,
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
