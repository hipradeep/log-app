import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/url_blocker_models.dart';
import '../services/service_locator.dart';
import '../services/url_blocker_service.dart';

class UrlBlockerController extends ChangeNotifier {
  final UrlBlockerService _service = getIt<UrlBlockerService>();

  StreamSubscription<Map<dynamic, dynamic>>? _eventSub;
  bool _isLoading = true;
  bool _isLoadingApps = false;
  BlockerNativeStatus _status = const BlockerNativeStatus();
  final ValueNotifier<BlockerNativeStatus> statusNotifier =
      ValueNotifier<BlockerNativeStatus>(const BlockerNativeStatus());
  final ValueNotifier<int> activeCountNotifier = ValueNotifier<int>(0);
  List<BlockedRuleItem> _blockList = [];
  List<BlockedRuleItem> _filteredBlockList = const [];
  String _searchQuery = '';
  List<SocialPlatformRule> _socialPlatforms =
      List<SocialPlatformRule>.from(SocialPlatformRule.defaults);
  List<InstalledAppInfo>? _installedApps;
  int _activeRuleCount = 0;
  bool _allSocialBlocked = false;

  bool get isLoading => _isLoading;
  bool get isLoadingApps => _isLoadingApps;
  BlockerNativeStatus get status => _status;
  List<BlockedRuleItem> get blockList => _blockList;
  List<BlockedRuleItem> get filteredBlockList => _filteredBlockList;
  bool get hasSearchQuery => _searchQuery.isNotEmpty;
  List<SocialPlatformRule> get socialPlatforms => _socialPlatforms;
  List<InstalledAppInfo> get installedApps => _installedApps ?? const [];

  int get activeRuleCount => _activeRuleCount;

  bool get allSocialBlocked => _allSocialBlocked;

  void _setStatus(BlockerNativeStatus next) {
    _status = next;
    statusNotifier.value = next;
  }

  void setSearchQuery(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    _recomputeFiltered();
    notifyListeners();
  }

  void _recomputeFiltered() {
    if (_searchQuery.isEmpty) {
      _filteredBlockList = _blockList;
      return;
    }
    _filteredBlockList = _blockList
        .where((item) =>
            item.title.toLowerCase().contains(_searchQuery) ||
            item.subtitle.toLowerCase().contains(_searchQuery))
        .toList(growable: false);
  }

  void _recomputeCounts() {
    var active = 0;
    for (final item in _blockList) {
      if (item.isEnabled) active++;
    }
    var blockedSocial = 0;
    for (final p in _socialPlatforms) {
      if (p.isBlocked) blockedSocial++;
    }
    _activeRuleCount = active + blockedSocial;
    activeCountNotifier.value = _activeRuleCount;
    _allSocialBlocked = _socialPlatforms.isNotEmpty &&
        blockedSocial == _socialPlatforms.length;
    _recomputeFiltered();
  }

  Future<void> init() async {
    _eventSub ??= _service.nativeEvents.listen(_handleNativeEvent);
    final results = await Future.wait([
      _service.loadRules(),
      _service.getStatus(),
    ]);

    final loaded = results[0]
        as ({List<BlockedRuleItem> items, Set<String> blockedSocialIds});
    _blockList = List<BlockedRuleItem>.from(loaded.items);
    _socialPlatforms = SocialPlatformRule.defaults
        .map((p) => p.copyWith(isBlocked: loaded.blockedSocialIds.contains(p.id)))
        .toList();
    _recomputeCounts();
    _setStatus(results[1] as BlockerNativeStatus);
    _isLoading = false;
    notifyListeners();

    await _service.saveAndSyncRules(
      items: _blockList,
      socialPlatforms: _socialPlatforms,
    );
  }

  void _handleNativeEvent(Map<dynamic, dynamic> event) {
    final type = event['type'] as String?;
    if (type == 'targetBlocked') {
      final count = (event['blockedTodayCount'] as num?)?.toInt();
      final target = event['target'] as String?;
      final atMs = (event['lastBlockedAtMs'] as num?)?.toInt();
      _setStatus(_status.copyWith(
        blockedTodayCount: count ?? _status.blockedTodayCount,
        lastBlockedTarget: target ?? _status.lastBlockedTarget,
        lastBlockedAtMs: atMs ?? _status.lastBlockedAtMs,
      ));
      return;
    }

    final statusMap = event['status'];
    if (statusMap is Map) {
      _setStatus(BlockerNativeStatus.fromMap(statusMap));
    }
  }

  Future<void> refreshStatus() async {
    _setStatus(await _service.getStatus());
  }

  Future<bool> requestVpnPermission() async {
    final granted = await _service.requestVpnPermission();
    await refreshStatus();
    return granted;
  }

  Future<void> openAccessibilitySettings() =>
      _service.openAccessibilitySettings();

  Future<void> openAppInfoSettings() => _service.openAppInfoSettings();

  Future<void> requestIgnoreBatteryOptimizations() async {
    await _service.requestIgnoreBatteryOptimizations();
    await refreshStatus();
  }

  Future<void> setMasterEnabled(bool enabled) async {
    if (enabled && !_status.vpnGranted) {
      await _service.requestVpnPermission();
    }
    _setStatus(await _service.setMasterEnabled(enabled));
  }

  Future<void> setFocusOnlyMode(bool focusOnly) async {
    _setStatus(await _service.setFocusOnlyMode(focusOnly));
  }

  Future<void> setStrictDoH(bool enabled) async {
    _setStatus(await _service.setStrictDoH(enabled));
  }

  Future<void> addUrlRule({
    required String pattern,
    required bool isKeyword,
  }) async {
    final type = isKeyword ? UrlBlockRuleType.keyword : UrlBlockRuleType.domain;
    final exists = _blockList.any(
      (e) => e.type == type && e.value.toLowerCase() == pattern.toLowerCase(),
    );
    if (exists) return;

    _blockList.insert(
      0,
      BlockedRuleItem(
        id: 'url_${DateTime.now().microsecondsSinceEpoch}',
        title: pattern,
        value: pattern,
        type: type,
        isEnabled: true,
      ),
    );
    _recomputeCounts();
    notifyListeners();
    await _sync();
  }

  Future<void> addAppRule(InstalledAppInfo app) async {
    final exists = _blockList.any(
      (e) => e.type == UrlBlockRuleType.app && e.value == app.packageName,
    );
    if (exists) return;

    _blockList.insert(
      0,
      BlockedRuleItem(
        id: 'app_${app.packageName}',
        title: app.appName,
        value: app.packageName,
        type: UrlBlockRuleType.app,
        isEnabled: true,
      ),
    );
    _recomputeCounts();
    notifyListeners();
    await _sync();
  }

  Future<void> toggleBlockItem(String id, bool value) async {
    final idx = _blockList.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _blockList[idx] = _blockList[idx].copyWith(isEnabled: value);
    _recomputeCounts();
    notifyListeners();
    await _sync();
  }

  Future<void> deleteBlockItem(String id) async {
    _blockList.removeWhere((e) => e.id == id);
    _recomputeCounts();
    notifyListeners();
    await _sync();
  }

  Future<void> toggleSocialPlatform(String id, bool value) async {
    final idx = _socialPlatforms.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _socialPlatforms[idx] = _socialPlatforms[idx].copyWith(isBlocked: value);
    notifyListeners();
    await _sync();
  }

  Future<void> setAllSocialBlocked(bool blocked) async {
    _socialPlatforms =
        _socialPlatforms.map((p) => p.copyWith(isBlocked: blocked)).toList();
    notifyListeners();
    await _sync();
  }

  Future<List<InstalledAppInfo>> ensureInstalledAppsLoaded() async {
    if (_installedApps != null) return _installedApps!;
    _isLoadingApps = true;
    notifyListeners();
    _installedApps = await _service.getInstalledApps();
    _isLoadingApps = false;
    notifyListeners();
    return _installedApps!;
  }

  Future<void> _sync() {
    _recomputeCounts();
    return _service.saveAndSyncRules(
      items: _blockList,
      socialPlatforms: _socialPlatforms,
    );
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    statusNotifier.dispose();
    activeCountNotifier.dispose();
    super.dispose();
  }
}
