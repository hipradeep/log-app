import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/url_blocker_models.dart';
import 'cache_service.dart';

class UrlBlockerService {
  static const MethodChannel _channel =
      MethodChannel('com.pradeepapp.log/url_blocker');
  static const EventChannel _events =
      EventChannel('com.pradeepapp.log/url_blocker_events');

  final CacheService _cacheService = CacheService();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Stream<Map<dynamic, dynamic>> get nativeEvents {
    if (!_isAndroid) return const Stream.empty();
    return _events
        .receiveBroadcastStream()
        .where((event) => event is Map)
        .map((event) => event as Map<dynamic, dynamic>);
  }

  Future<BlockerNativeStatus> getStatus() async {
    if (!_isAndroid) return const BlockerNativeStatus();
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>('getStatus');
      if (map == null) return const BlockerNativeStatus();
      return BlockerNativeStatus.fromMap(map);
    } catch (e) {
      debugPrint('UrlBlockerService.getStatus error: $e');
      return const BlockerNativeStatus();
    }
  }

  Future<bool> requestVpnPermission() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('requestVpnPermission') ?? false;
    } catch (e) {
      debugPrint('UrlBlockerService.requestVpnPermission error: $e');
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('openAccessibilitySettings');
    } catch (e) {
      debugPrint('UrlBlockerService.openAccessibilitySettings error: $e');
    }
  }

  Future<void> openAppInfoSettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('openAppInfoSettings');
    } catch (e) {
      debugPrint('UrlBlockerService.openAppInfoSettings error: $e');
    }
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimizations');
    } catch (e) {
      debugPrint(
        'UrlBlockerService.requestIgnoreBatteryOptimizations error: $e',
      );
    }
  }

  Future<BlockerNativeStatus> setMasterEnabled(bool enabled) async {
    if (!_isAndroid) return const BlockerNativeStatus();
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>(
        'setMasterEnabled',
        {'enabled': enabled},
      );
      if (map == null) return const BlockerNativeStatus();
      return BlockerNativeStatus.fromMap(map);
    } catch (e) {
      debugPrint('UrlBlockerService.setMasterEnabled error: $e');
      return const BlockerNativeStatus();
    }
  }

  Future<BlockerNativeStatus> setFocusOnlyMode(bool focusOnly) async {
    if (!_isAndroid) return const BlockerNativeStatus();
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>(
        'setFocusOnlyMode',
        {'focusOnly': focusOnly},
      );
      if (map == null) return const BlockerNativeStatus();
      return BlockerNativeStatus.fromMap(map);
    } catch (e) {
      debugPrint('UrlBlockerService.setFocusOnlyMode error: $e');
      return const BlockerNativeStatus();
    }
  }

  Future<BlockerNativeStatus> setStrictDoH(bool enabled) async {
    if (!_isAndroid) return const BlockerNativeStatus();
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>(
        'setStrictDoH',
        {'enabled': enabled},
      );
      if (map == null) return const BlockerNativeStatus();
      return BlockerNativeStatus.fromMap(map);
    } catch (e) {
      debugPrint('UrlBlockerService.setStrictDoH error: $e');
      return const BlockerNativeStatus();
    }
  }

  Future<void> setFocusSessionActive(bool active, {int endTimeMs = 0}) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('setFocusSessionActive', {
        'active': active,
        'endTimeMs': endTimeMs,
      });
    } catch (e) {
      debugPrint('UrlBlockerService.setFocusSessionActive error: $e');
    }
  }

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    if (!_isAndroid) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (raw == null) return const [];
      return raw.whereType<Map>().map((item) {
        final m = Map<String, dynamic>.from(item);
        return InstalledAppInfo(
          packageName: m['packageName'] as String? ?? '',
          appName: m['appName'] as String? ?? '',
        );
      }).where((app) => app.packageName.isNotEmpty && app.appName.isNotEmpty).toList();
    } catch (e) {
      debugPrint('UrlBlockerService.getInstalledApps error: $e');
      return const [];
    }
  }

  Future<({List<BlockedRuleItem> items, Set<String> blockedSocialIds})>
      loadRules() async {
    final data = await _cacheService.getUrlBlockerData();
    final rawItems = data['items'];
    final rawSocialIds = data['blockedSocialIds'];

    final items = <BlockedRuleItem>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          items.add(
            BlockedRuleItem.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final socialIds = <String>{};
    if (rawSocialIds is List) {
      for (final id in rawSocialIds) {
        socialIds.add(id.toString());
      }
    }

    return (items: items, blockedSocialIds: socialIds);
  }

  Future<void> saveAndSyncRules({
    required List<BlockedRuleItem> items,
    required List<SocialPlatformRule> socialPlatforms,
  }) async {
    final blockedSocialIds =
        socialPlatforms.where((e) => e.isBlocked).map((e) => e.id).toList();

    await _cacheService.saveUrlBlockerData({
      'items': items.map((e) => e.toJson()).toList(),
      'blockedSocialIds': blockedSocialIds,
    });

    if (!_isAndroid) return;

    final domains = <String>{};
    final keywords = <String>{};
    final packages = <String>{};

    for (final item in items) {
      if (!item.isEnabled) continue;
      switch (item.type) {
        case UrlBlockRuleType.domain:
          domains.add(item.value);
          break;
        case UrlBlockRuleType.keyword:
          keywords.add(item.value);
          break;
        case UrlBlockRuleType.app:
          packages.add(item.value);
          break;
      }
    }

    for (final platform in socialPlatforms) {
      if (!platform.isBlocked) continue;
      domains.addAll(platform.domains);
      packages.addAll(platform.packages);
    }

    try {
      await _channel.invokeMethod<bool>('syncRules', {
        'domains': domains.toList(),
        'keywords': keywords.toList(),
        'packages': packages.toList(),
      });
    } catch (e) {
      debugPrint('UrlBlockerService.syncRules error: $e');
    }
  }
}
