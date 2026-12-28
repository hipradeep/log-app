import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/url_blocker_models.dart';
import '../screens/url_blocker_screen.dart';
import '../services/service_locator.dart';
import '../services/url_blocker_service.dart';
import 'app_spacers.dart';

class BlockerDashboardBanner extends StatefulWidget {
  const BlockerDashboardBanner({super.key});

  @override
  State<BlockerDashboardBanner> createState() => _BlockerDashboardBannerState();
}

class _BlockerDashboardBannerState extends State<BlockerDashboardBanner>
    with WidgetsBindingObserver {
  final UrlBlockerService _service = getIt<UrlBlockerService>();
  StreamSubscription<Map<dynamic, dynamic>>? _sub;
  BlockerNativeStatus _status = const BlockerNativeStatus();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _service.nativeEvents.listen(_onNativeEvent);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final next = await _service.getStatus();
    if (!mounted) return;
    if (next.effectiveActive == _status.effectiveActive &&
        next.blockedTodayCount == _status.blockedTodayCount &&
        next.lastBlockedTarget == _status.lastBlockedTarget) {
      return;
    }
    setState(() => _status = next);
  }

  void _onNativeEvent(Map<dynamic, dynamic> event) {
    if (!mounted) return;
    final type = event['type'] as String?;
    if (type == 'targetBlocked') {
      final count = (event['blockedTodayCount'] as num?)?.toInt();
      final target = event['target'] as String?;
      setState(() {
        _status = _status.copyWith(
          blockedTodayCount: count ?? _status.blockedTodayCount,
          lastBlockedTarget: target ?? _status.lastBlockedTarget,
        );
      });
      return;
    }
    final statusMap = event['status'];
    if (statusMap is Map) {
      setState(() => _status = BlockerNativeStatus.fromMap(statusMap));
    }
  }

  Future<void> _openBlockerScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UrlBlockerScreen()),
    );
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_status.effectiveActive) return const SizedBox.shrink();

    final count = _status.blockedTodayCount;
    final subtitle = count > 0
        ? '$count distraction${count == 1 ? '' : 's'} blocked today'
        : 'Protection is running';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: InkWell(
        onTap: _openBlockerScreen,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_rounded,
                  size: 18,
                  color: AppTheme.primaryColor,
                ),
              ),
              const HGapSm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: AppTheme.successColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const HGapXs(),
                        Text(
                          'Focus Blocker Active',
                          style: AppTheme.bodySmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimaryColor(context),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodySmall.copyWith(
                        fontSize: 11,
                        color: AppTheme.textSecondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppTheme.primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
