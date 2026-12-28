import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/url_blocker_controller.dart';
import '../core/theme/app_theme.dart';
import '../models/url_blocker_models.dart';
import '../widgets/add_blocked_url_sheet.dart';
import '../widgets/app_bar_icon_button.dart';
import '../widgets/app_spacers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/full_screen_page.dart';
import 'url_blocker_settings_screen.dart';

class UrlBlockerScreen extends StatefulWidget {
  const UrlBlockerScreen({super.key});

  @override
  State<UrlBlockerScreen> createState() => _UrlBlockerScreenState();
}

class _UrlBlockerScreenState extends State<UrlBlockerScreen>
    with WidgetsBindingObserver {
  final UrlBlockerController _controller = UrlBlockerController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ValueNotifier<String> _searchQuery = ValueNotifier<String>('');
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(_onSearchChanged);
    _controller.init();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      final q = _searchController.text.trim().toLowerCase();
      if (_searchQuery.value != q) {
        _searchQuery.value = q;
        _controller.setSearchQuery(q);
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchQuery.value = '';
    _controller.setSearchQuery('');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshStatus();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _searchQuery.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openAddSheet() async {
    final result = await showModalBottomSheet<AddBlockedRuleResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBlockedUrlSheet(
        loadInstalledApps: _controller.ensureInstalledAppsLoaded,
      ),
    );
    if (result == null || !mounted) return;

    if (result.app != null) {
      await _controller.addAppRule(result.app!);
    } else if (result.pattern != null && result.pattern!.isNotEmpty) {
      await _controller.addUrlRule(
        pattern: result.pattern!,
        isKeyword: result.isKeyword,
      );
    }
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UrlBlockerSettingsScreen(controller: _controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 96;
    return FullScreenPage(
      showScaffold: true,
      isScrollable: true,
      title: 'Focus Blocker',
      showBackButton: true,
      actions: [
        AppBarIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'Blocker settings',
          onPressed: _openSettings,
        ),
      ],
      padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddSheet,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 24),
      ),
      children: [
        _BlockerSettingsSection(controller: _controller),
        const VGapLg(),
        _RulesHeader(controller: _controller),
        const VGapSm(),
        _BlockerSearchBar(
          searchController: _searchController,
          searchFocusNode: _searchFocusNode,
          searchQuery: _searchQuery,
          onClear: _clearSearch,
        ),
        const VGapSm(),
        _BlockerListSection(controller: _controller),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTheme.bodySmall.copyWith(
        color: AppTheme.textSecondaryColor(context),
        fontWeight: FontWeight.w700,
        fontSize: 11,
        letterSpacing: 0.9,
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;
  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(context).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadius.largeCard),
        border: Border.all(
          color: AppTheme.borderColor(context),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _LavenderSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _LavenderSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Transform.scale(
      scale: 0.74,
      alignment: Alignment.centerRight,
      child: Switch.adaptive(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        value: value,
        activeTrackColor: primaryAccent,
        activeThumbColor: Theme.of(context).colorScheme.onPrimary,
        inactiveThumbColor: AppTheme.switchInactiveThumbColor(context),
        inactiveTrackColor: AppTheme.switchInactiveTrackColor(context),
        onChanged: onChanged,
      ),
    );
  }
}

class _BlockerSettingsSection extends StatelessWidget {
  final UrlBlockerController controller;

  const _BlockerSettingsSection({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<BlockerNativeStatus>(
      valueListenable: controller.statusNotifier,
      builder: (context, status, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: _SectionLabel('Protection'),
            ),
            const VGapSm(),
            _GroupedCard(
              children: [
                _ProtectionToggleRow(
                  status: status,
                  activeCountNotifier: controller.activeCountNotifier,
                  onToggle: controller.setMasterEnabled,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ProtectionToggleRow extends StatelessWidget {
  final BlockerNativeStatus status;
  final ValueNotifier<int> activeCountNotifier;
  final ValueChanged<bool> onToggle;

  const _ProtectionToggleRow({
    required this.status,
    required this.activeCountNotifier,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isOn = status.masterEnabled;
    final blockedCount = status.blockedTodayCount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOn ? 'Blocker On' : 'Blocker Off',
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppTheme.textPrimaryColor(context),
                  ),
                ),
                const VGapXs(),
                ValueListenableBuilder<int>(
                  valueListenable: activeCountNotifier,
                  builder: (context, activeCount, _) {
                    return Text(
                      '$activeCount active · $blockedCount blocked today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const HGapSm(),
          _LavenderSwitch(value: isOn, onChanged: onToggle),
        ],
      ),
    );
  }
}

class _RulesHeader extends StatelessWidget {
  final UrlBlockerController controller;
  const _RulesHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const _SectionLabel('Rules'),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final total = controller.blockList.length;
              return Text(
                total == 1 ? '1 item' : '$total items',
                style: AppTheme.bodySmall.copyWith(
                  fontSize: 12,
                  color: AppTheme.textSecondaryColor(context),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BlockerSearchBar extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueNotifier<String> searchQuery;
  final VoidCallback onClear;

  const _BlockerSearchBar({
    required this.searchController,
    required this.searchFocusNode,
    required this.searchQuery,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: searchQuery,
      child: AppTextField(
        controller: searchController,
        focusNode: searchFocusNode,
        hintText: 'Search URLs or apps...',
        textInputAction: TextInputAction.search,
      ),
      builder: (context, query, child) {
        return Stack(
          alignment: Alignment.centerRight,
          children: [
            child!,
            if (query.isNotEmpty)
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppTheme.textSecondaryColor(context),
                ),
                onPressed: onClear,
              ),
          ],
        );
      },
    );
  }
}

class _BlockerListSection extends StatelessWidget {
  final UrlBlockerController controller;
  const _BlockerListSection({required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          );
        }

        final items = controller.filteredBlockList;
        if (items.isEmpty) {
          return _GroupedCard(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                child: Column(
                  children: [
                    Text(
                      controller.hasSearchQuery
                          ? 'No matching rules'
                          : 'Nothing blocked yet',
                      style: AppTheme.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimaryColor(context),
                      ),
                    ),
                    const VGapXs(),
                    Text(
                      controller.hasSearchQuery
                          ? 'Try a different keyword or domain.'
                          : 'Tap + to add a website, keyword, or app.',
                      textAlign: TextAlign.center,
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        final dividerColor = AppTheme.borderColor(context);
        return _GroupedCard(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Divider(height: 1, indent: 60, endIndent: 16, color: dividerColor),
              _RuleRow(
                key: ValueKey(items[i].id),
                item: items[i],
                onToggle: controller.toggleBlockItem,
                onDelete: controller.deleteBlockItem,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _RuleRow extends StatelessWidget {
  final BlockedRuleItem item;
  final void Function(String id, bool value) onToggle;
  final ValueChanged<String> onDelete;

  const _RuleRow({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isApp = item.type == UrlBlockRuleType.app;
    final muted = !item.isEnabled;
    final textColor = muted
        ? AppTheme.textMutedColor(context)
        : AppTheme.textPrimaryColor(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.surfaceSecondary(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isApp ? Icons.apps_rounded : Icons.language_rounded,
              size: 18,
              color: muted
                  ? AppTheme.textMutedColor(context)
                  : AppTheme.textSecondaryColor(context),
            ),
          ),
          const HGapSm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const VGapXs(),
                Text(
                  item.isEnabled ? item.subtitle : 'Paused · ${item.subtitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          _LavenderSwitch(
            value: item.isEnabled,
            onChanged: (v) => onToggle(item.id, v),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: AppTheme.textMutedColor(context),
            ),
            onPressed: () => onDelete(item.id),
          ),
        ],
      ),
    );
  }
}
