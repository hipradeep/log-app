import 'package:flutter/foundation.dart';

enum UrlBlockRuleType { domain, keyword, app }

@immutable
class BlockedRuleItem {
  final String id;
  final String title;
  final String value;
  final UrlBlockRuleType type;
  final bool isEnabled;

  const BlockedRuleItem({
    required this.id,
    required this.title,
    required this.value,
    required this.type,
    this.isEnabled = true,
  });

  String get subtitle {
    switch (type) {
      case UrlBlockRuleType.domain:
        return 'Domain • All browsers';
      case UrlBlockRuleType.keyword:
        return 'URL Keyword • Browser bar';
      case UrlBlockRuleType.app:
        return 'App • $value';
    }
  }

  BlockedRuleItem copyWith({
    String? title,
    String? value,
    UrlBlockRuleType? type,
    bool? isEnabled,
  }) {
    return BlockedRuleItem(
      id: id,
      title: title ?? this.title,
      value: value ?? this.value,
      type: type ?? this.type,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'value': value,
        'type': type.name,
        'isEnabled': isEnabled,
      };

  factory BlockedRuleItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'domain';
    final type = UrlBlockRuleType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => UrlBlockRuleType.domain,
    );
    return BlockedRuleItem(
      id: json['id'] as String? ?? 'rule_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? '',
      value: json['value'] as String? ?? (json['title'] as String? ?? ''),
      type: type,
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }
}

@immutable
class SocialPlatformRule {
  final String id;
  final String name;
  final String emoji;
  final List<String> domains;
  final List<String> packages;
  final bool isBlocked;

  const SocialPlatformRule({
    required this.id,
    required this.name,
    required this.emoji,
    required this.domains,
    required this.packages,
    this.isBlocked = false,
  });

  String get primaryDomain => domains.isNotEmpty ? domains.first : '';

  SocialPlatformRule copyWith({bool? isBlocked}) {
    return SocialPlatformRule(
      id: id,
      name: name,
      emoji: emoji,
      domains: domains,
      packages: packages,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  static const List<SocialPlatformRule> defaults = [
    SocialPlatformRule(
      id: 'yt',
      name: 'YouTube',
      emoji: '▶️',
      domains: [
        'youtube.com',
        'youtu.be',
        'youtube-nocookie.com',
        'youtubei.googleapis.com',
      ],
      packages: ['com.google.android.youtube'],
    ),
    SocialPlatformRule(
      id: 'ig',
      name: 'Instagram',
      emoji: '📸',
      domains: ['instagram.com', 'cdninstagram.com'],
      packages: ['com.instagram.android'],
    ),
    SocialPlatformRule(
      id: 'fb',
      name: 'Facebook',
      emoji: '📘',
      domains: ['facebook.com', 'fb.com', 'fb.watch'],
      packages: ['com.facebook.katana', 'com.facebook.lite'],
    ),
    SocialPlatformRule(
      id: 'x',
      name: 'X (Twitter)',
      emoji: '𝕏',
      domains: ['x.com', 'twitter.com', 't.co'],
      packages: ['com.twitter.android'],
    ),
    SocialPlatformRule(
      id: 'reddit',
      name: 'Reddit',
      emoji: '👽',
      domains: ['reddit.com', 'redd.it'],
      packages: ['com.reddit.frontpage'],
    ),
    SocialPlatformRule(
      id: 'tiktok',
      name: 'TikTok',
      emoji: '🎵',
      domains: ['tiktok.com', 'vm.tiktok.com'],
      packages: ['com.zhiliaoapp.musically', 'com.ss.android.ugc.trill'],
    ),
    SocialPlatformRule(
      id: 'snap',
      name: 'Snapchat',
      emoji: '👻',
      domains: ['snapchat.com'],
      packages: ['com.snapchat.android'],
    ),
    SocialPlatformRule(
      id: 'linkedin',
      name: 'LinkedIn',
      emoji: '💼',
      domains: ['linkedin.com'],
      packages: ['com.linkedin.android'],
    ),
    SocialPlatformRule(
      id: 'threads',
      name: 'Threads',
      emoji: '🧵',
      domains: ['threads.net'],
      packages: ['com.instagram.barcelona'],
    ),
    SocialPlatformRule(
      id: 'pinterest',
      name: 'Pinterest',
      emoji: '📌',
      domains: ['pinterest.com', 'pin.it'],
      packages: ['com.pinterest'],
    ),
    SocialPlatformRule(
      id: 'discord',
      name: 'Discord',
      emoji: '🎮',
      domains: ['discord.com', 'discordapp.com'],
      packages: ['com.discord'],
    ),
  ];
}

@immutable
class InstalledAppInfo {
  final String packageName;
  final String appName;

  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
  });
}

@immutable
class BlockerNativeStatus {
  final bool vpnGranted;
  final bool accessibilityEnabled;
  final bool batteryOptimizationIgnored;
  final bool privateDnsActive;
  final bool vpnRunning;
  final bool masterEnabled;
  final bool focusOnlyMode;
  final bool focusSessionActive;
  final bool effectiveActive;
  final bool strictDoH;
  final int blockedTodayCount;
  final String? lastBlockedTarget;
  final int lastBlockedAtMs;

  const BlockerNativeStatus({
    this.vpnGranted = false,
    this.accessibilityEnabled = false,
    this.batteryOptimizationIgnored = true,
    this.privateDnsActive = false,
    this.vpnRunning = false,
    this.masterEnabled = false,
    this.focusOnlyMode = true,
    this.focusSessionActive = false,
    this.effectiveActive = false,
    this.strictDoH = true,
    this.blockedTodayCount = 0,
    this.lastBlockedTarget,
    this.lastBlockedAtMs = 0,
  });

  bool get allPermissionsGranted =>
      vpnGranted && accessibilityEnabled && batteryOptimizationIgnored;

  BlockerNativeStatus copyWith({
    int? blockedTodayCount,
    String? lastBlockedTarget,
    int? lastBlockedAtMs,
  }) {
    return BlockerNativeStatus(
      vpnGranted: vpnGranted,
      accessibilityEnabled: accessibilityEnabled,
      batteryOptimizationIgnored: batteryOptimizationIgnored,
      privateDnsActive: privateDnsActive,
      vpnRunning: vpnRunning,
      masterEnabled: masterEnabled,
      focusOnlyMode: focusOnlyMode,
      focusSessionActive: focusSessionActive,
      effectiveActive: effectiveActive,
      strictDoH: strictDoH,
      blockedTodayCount: blockedTodayCount ?? this.blockedTodayCount,
      lastBlockedTarget: lastBlockedTarget ?? this.lastBlockedTarget,
      lastBlockedAtMs: lastBlockedAtMs ?? this.lastBlockedAtMs,
    );
  }

  factory BlockerNativeStatus.fromMap(Map<dynamic, dynamic> map) {
    return BlockerNativeStatus(
      vpnGranted: map['vpnGranted'] as bool? ?? false,
      accessibilityEnabled: map['accessibilityEnabled'] as bool? ?? false,
      batteryOptimizationIgnored:
          map['batteryOptimizationIgnored'] as bool? ?? true,
      privateDnsActive: map['privateDnsActive'] as bool? ?? false,
      vpnRunning: map['vpnRunning'] as bool? ?? false,
      masterEnabled: map['masterEnabled'] as bool? ?? false,
      focusOnlyMode: map['focusOnlyMode'] as bool? ?? true,
      focusSessionActive: map['focusSessionActive'] as bool? ?? false,
      effectiveActive: map['effectiveActive'] as bool? ?? false,
      strictDoH: map['strictDoH'] as bool? ?? true,
      blockedTodayCount: (map['blockedTodayCount'] as num?)?.toInt() ?? 0,
      lastBlockedTarget: map['lastBlockedTarget'] as String?,
      lastBlockedAtMs: (map['lastBlockedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}
