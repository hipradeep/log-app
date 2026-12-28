import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../utils/responsive.dart';
import '../overlay/global_overlay_registry.dart';
import 'app_spacers.dart';

enum PageAlignment {
  topLeft,
  topCenter,
  topRight,
  center,
  centerLeft,
  centerRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

class FullScreenPage extends StatelessWidget {
  final List<Widget> children;
  final List<Widget>? slivers;
  final bool useSafeArea;
  final bool isScrollable;
  final EdgeInsetsGeometry padding;
  final PageAlignment alignment;
  final String? title;
  final Widget? titleWidget;
  final TextStyle? titleStyle;
  final bool showBackButton;
  final VoidCallback? onBackPress;
  final List<Widget>? backgroundWidgets;
  final bool showBackground;
  final bool showScaffold;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? leading;
  final double? headerSpacing;

  const FullScreenPage({
    super.key,
    this.children = const [],
    this.slivers,
    this.useSafeArea = true,
    this.isScrollable = true,
    this.padding = AppTheme.defaultScreenPadding,
    this.alignment = PageAlignment.topLeft,
    this.title,
    this.titleWidget,
    this.titleStyle,
    this.showBackButton = false,
    this.onBackPress,
    this.backgroundWidgets,
    this.showBackground = true,
    this.showScaffold = true,
    this.actions,
    this.floatingActionButton,
    this.leading,
    this.headerSpacing,
  });

  MainAxisAlignment _getMainAxisAlignment() {
    switch (alignment) {
      case PageAlignment.topLeft:
      case PageAlignment.topCenter:
      case PageAlignment.topRight:
        return MainAxisAlignment.start;
      case PageAlignment.center:
      case PageAlignment.centerLeft:
      case PageAlignment.centerRight:
        return MainAxisAlignment.center;
      case PageAlignment.bottomLeft:
      case PageAlignment.bottomCenter:
      case PageAlignment.bottomRight:
        return MainAxisAlignment.end;
    }
  }

  CrossAxisAlignment _getCrossAxisAlignment() {
    switch (alignment) {
      case PageAlignment.topLeft:
      case PageAlignment.centerLeft:
      case PageAlignment.bottomLeft:
        return CrossAxisAlignment.start;
      case PageAlignment.topCenter:
      case PageAlignment.center:
      case PageAlignment.bottomCenter:
        return CrossAxisAlignment.center;
      case PageAlignment.topRight:
      case PageAlignment.centerRight:
      case PageAlignment.bottomRight:
        return CrossAxisAlignment.end;
    }
  }

  Alignment _getAlignment() {
    switch (alignment) {
      case PageAlignment.topLeft:
        return Alignment.topLeft;
      case PageAlignment.topCenter:
        return Alignment.topCenter;
      case PageAlignment.topRight:
        return Alignment.topRight;
      case PageAlignment.center:
        return Alignment.center;
      case PageAlignment.centerLeft:
        return Alignment.centerLeft;
      case PageAlignment.centerRight:
        return Alignment.centerRight;
      case PageAlignment.bottomLeft:
        return Alignment.bottomLeft;
      case PageAlignment.bottomCenter:
        return Alignment.bottomCenter;
      case PageAlignment.bottomRight:
        return Alignment.bottomRight;
    }
  }

  Widget _buildHeader(BuildContext context) {
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    if (title == null && !showBackButton && leading == null && !hasDrawer && (actions == null || actions!.isEmpty)) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppTheme.background(context),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.borderColor(context),
            width: AppDimensions.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (showBackButton)
              GestureDetector(
                onTap: onBackPress ?? () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainerColor(context),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppTheme.primaryAccentColor(context),
                    size: AppDimensions.iconSm,
                  ),
                ),
              )
            else if (hasDrawer)
              GestureDetector(
                onTap: () => Scaffold.of(context).openDrawer(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.transparent,
                  child: Icon(
                    Icons.menu_rounded,
                    color: AppTheme.headingTextColor(context),
                    size: 24,
                  ),
                ),
              ),
            if ((leading != null || showBackButton || hasDrawer) &&
                (title != null || titleWidget != null))
              const HGapMd(),
            if (titleWidget != null)
              Expanded(child: titleWidget!)
            else if (title != null)
              Expanded(
                child: Text(
                  title!,
                  style: titleStyle ?? AppTextStyles.heading1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (actions != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: actions!,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainAxis = _getMainAxisAlignment();
    final crossAxis = _getCrossAxisAlignment();
    
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    final double statusBarHeight = MediaQuery.paddingOf(context).top;

    return ValueListenableBuilder<bool>(
      valueListenable: GlobalOverlayRegistry.showBannerNotifier,
      builder: (context, showBanner, _) {
        final double bannerHeight = showBanner ? GlobalOverlayRegistry.bannerHeight : 0.0;

        final bool hasTitle = title != null || titleWidget != null;
        final double headerPadding = (hasTitle || showBackButton || leading != null || hasDrawer)
            ? (statusBarHeight + (headerSpacing ?? 72.0) + bannerHeight)
            : (showBanner ? (statusBarHeight + bannerHeight) : 0.0);

        Widget content;
        if (isScrollable) {
          final resolvedPadding = padding.resolve(TextDirection.ltr);
          final double topGap = resolvedPadding.top + headerPadding;
          
          content = CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              if (topGap > 0) SliverToBoxAdapter(child: SizedBox(height: topGap)),
              ...?slivers,
              if (slivers == null)
                SliverPadding(
                  padding: EdgeInsets.only(
                    left: resolvedPadding.left,
                    right: resolvedPadding.right,
                    bottom: resolvedPadding.bottom,
                    top: 0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: mainAxis,
                      crossAxisAlignment: crossAxis,
                      children: children,
                    ),
                  ),
                ),
            ],
          );
        } else {
          content = Padding(
            padding: EdgeInsets.only(
              top: padding.resolve(TextDirection.ltr).top + headerPadding,
              left: padding.resolve(TextDirection.ltr).left,
              right: padding.resolve(TextDirection.ltr).right,
              bottom: padding.resolve(TextDirection.ltr).bottom,
            ),
            child: Align(
              alignment: _getAlignment(),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: mainAxis,
                crossAxisAlignment: crossAxis,
                children: children,
              ),
            ),
          );
        }

        if (useSafeArea && !((hasTitle || showBackButton || leading != null || hasDrawer))) {
          content = SafeArea(child: content);
        }

        Widget body = Container(
          width: Responsive.width(context),
          height: Responsive.height(context),
          decoration: showBackground
              ? BoxDecoration(
                  gradient: AppTheme.resolvedBackgroundGradient(context),
                )
              : null,
          child: Stack(
            children: [
              if (backgroundWidgets != null) ...backgroundWidgets!,
              content,
              if (hasTitle || showBackButton || leading != null || hasDrawer || showBanner)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: RepaintBoundary(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showBanner && GlobalOverlayRegistry.bannerBuilder != null)
                          GlobalOverlayRegistry.bannerBuilder!(context),
                        if (hasTitle || showBackButton || leading != null || hasDrawer)
                          showBanner
                              ? MediaQuery(
                                  data: MediaQuery.of(context).copyWith(
                                    padding: MediaQuery.of(context).padding.copyWith(top: 0),
                                  ),
                                  child: _buildHeader(context),
                                )
                              : _buildHeader(context),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );

        final mainBody = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          child: body,
        );

        if (!showScaffold) return mainBody;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: mainBody,
          floatingActionButton: floatingActionButton,
        );
      },
    );
  }
}
