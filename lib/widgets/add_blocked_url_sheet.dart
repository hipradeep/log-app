import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/url_blocker_models.dart';
import 'app_spacers.dart';
import 'app_text_field.dart';
import 'glass_modal_sheet.dart';

class AddBlockedRuleResult {
  final String? pattern;
  final bool isKeyword;
  final InstalledAppInfo? app;

  const AddBlockedRuleResult.url({
    required String this.pattern,
    required this.isKeyword,
  }) : app = null;

  const AddBlockedRuleResult.app({
    required InstalledAppInfo this.app,
  })  : pattern = null,
        isKeyword = false;
}

class AddBlockedUrlSheet extends StatefulWidget {
  final Future<List<InstalledAppInfo>> Function()? loadInstalledApps;

  const AddBlockedUrlSheet({
    super.key,
    this.loadInstalledApps,
  });

  @override
  State<AddBlockedUrlSheet> createState() => _AddBlockedUrlSheetState();
}

class _AddBlockedUrlSheetState extends State<AddBlockedUrlSheet> {
  static final RegExp _schemeRegex = RegExp(r'^https?://');
  static final RegExp _wwwRegex = RegExp(r'^www\.');

  final TextEditingController _urlController = TextEditingController();
  final FocusNode _urlFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  bool _isAppMode = false;
  bool _isKeyword = false;
  bool _isLoadingApps = false;
  List<InstalledAppInfo> _allApps = const [];
  List<InstalledAppInfo> _filteredApps = const [];
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
  }

  void _handleSearchChanged() => _onSearchChanged(_searchController.text);

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_handleSearchChanged);
    _urlController.dispose();
    _urlFocusNode.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _switchToAppMode() async {
    if (_isAppMode) return;
    setState(() => _isAppMode = true);
    if (_allApps.isEmpty && widget.loadInstalledApps != null) {
      setState(() => _isLoadingApps = true);
      final apps = await widget.loadInstalledApps!();
      if (!mounted) return;
      setState(() {
        _allApps = apps;
        _filteredApps = apps;
        _isLoadingApps = false;
      });
    }
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final q = raw.trim().toLowerCase();
      setState(() {
        _filteredApps = q.isEmpty
            ? _allApps
            : _allApps
                .where((a) =>
                    a.appName.toLowerCase().contains(q) ||
                    a.packageName.toLowerCase().contains(q))
                .toList();
      });
    });
  }

  void _submitUrl() {
    final raw = _urlController.text.trim();
    if (raw.isEmpty) return;

    var normalized = raw.toLowerCase();
    normalized = normalized.replaceFirst(_schemeRegex, '');
    if (!_isKeyword) {
      normalized = normalized.replaceFirst(_wwwRegex, '');
      final slashIndex = normalized.indexOf('/');
      if (slashIndex != -1) {
        normalized = normalized.substring(0, slashIndex);
      }
      final queryIndex = normalized.indexOf('?');
      if (queryIndex != -1) {
        normalized = normalized.substring(0, queryIndex);
      }
    }
    normalized = normalized.trim();
    if (normalized.isEmpty) return;

    Navigator.pop(
      context,
      AddBlockedRuleResult.url(pattern: normalized, isKeyword: _isKeyword),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassModalSheet(
      title: 'Add Block Rule',
      isScrollable: true,
      subtitle: _isAppMode
          ? 'Select an installed app to block'
          : 'Block a website domain or URL keyword',
      leadingIcon: Icon(
        Icons.shield_outlined,
        color: AppTheme.primaryColor,
        size: 22,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: _ModeTabButton(
                label: 'Website / URL',
                icon: Icons.language_rounded,
                isSelected: !_isAppMode,
                onTap: () => setState(() => _isAppMode = false),
              ),
            ),
            const HGapSm(),
            Expanded(
              child: _ModeTabButton(
                label: 'Installed App',
                icon: Icons.apps_rounded,
                isSelected: _isAppMode,
                onTap: _switchToAppMode,
              ),
            ),
          ],
        ),
        const VGapMd(),
        if (!_isAppMode) ...[
          AppTextField(
            controller: _urlController,
            focusNode: _urlFocusNode,
            hintText:
                _isKeyword ? 'e.g. youtube.com/shorts' : 'e.g. youtube.com',
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submitUrl(),
          ),
          const VGapMd(),
          Text(
            'MATCH TYPE',
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textSecondaryColor(context),
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const VGapSm(),
          Row(
            children: [
              Expanded(
                child: _MatchTypeChip(
                  label: 'Domain',
                  subtitle: 'Blocks entire site',
                  isSelected: !_isKeyword,
                  onTap: () => setState(() => _isKeyword = false),
                ),
              ),
              const HGapSm(),
              Expanded(
                child: _MatchTypeChip(
                  label: 'URL Keyword',
                  subtitle: 'Blocks matching path',
                  isSelected: _isKeyword,
                  onTap: () => setState(() => _isKeyword = true),
                ),
              ),
            ],
          ),
          const VGapLg(),
          ElevatedButton(
            onPressed: _submitUrl,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            child: const Text(
              'Add to Block List',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
          const VGapSm(),
        ] else ...[
          AppTextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            hintText: 'Search installed apps...',
          ),
          const VGapSm(),
          SizedBox(
            height: 240,
            child: _isLoadingApps
                ? Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  )
                : _filteredApps.isEmpty
                    ? Center(
                        child: Text(
                          'No matching apps found.',
                          style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.textSecondaryColor(context),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredApps.length,
                        itemExtent: 64.0,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final app = _filteredApps[index];
                          return ListTile(
                            key: ValueKey(app.packageName),
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.secondaryColor
                                    .withValues(alpha: 0.12),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.input),
                              ),
                              child: Icon(
                                Icons.apps_rounded,
                                size: 18,
                                color: AppTheme.secondaryColor,
                              ),
                            ),
                            title: Text(
                              app.appName,
                              style: AppTheme.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimaryColor(context),
                              ),
                            ),
                            subtitle: Text(
                              app.packageName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.bodySmall.copyWith(
                                fontSize: 11,
                                color: AppTheme.textSecondaryColor(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppTheme.primaryColor,
                            ),
                            onTap: () => Navigator.pop(
                              context,
                              AddBlockedRuleResult.app(app: app),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ],
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.primaryColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.14)
              : AppTheme.surfaceSecondary(context),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isSelected ? accent : AppTheme.borderColor(context),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? accent : AppTheme.textSecondaryColor(context),
            ),
            const HGapXs(),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? accent
                      : AppTheme.textSecondaryColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchTypeChip extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _MatchTypeChip({
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.primaryColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.14)
              : AppTheme.surfaceSecondary(context),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isSelected ? accent : AppTheme.borderColor(context),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color:
                    isSelected ? accent : AppTheme.textPrimaryColor(context),
              ),
            ),
            const VGapXs(),
            Text(
              subtitle,
              style: AppTheme.bodySmall.copyWith(
                fontSize: 11,
                color: AppTheme.textSecondaryColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
