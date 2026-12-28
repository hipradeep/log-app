import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/manage_labels_screen.dart';

class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('com.pradeepapp.log/home_widget');
  static const String actionCheckPending = 'check_pending_activity';
  static const String actionOpenWater = 'open_water_log';
  static const String actionAddWater250 = 'add_water_250';

  static String? _lastSyncedKey;
  static String? _lastWaterSyncedKey;
  static final Map<String, String> _iconB64Cache = {};
  static ({String action, String activityId})? _cachedInitialAction;
  static bool _hasPeekedInitialAction = false;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String> _renderSymbolIconBase64(String symbol) async {
    if (symbol.isEmpty || HourLogLabelConfig.isEmoji(symbol)) return '';
    final cached = _iconB64Cache[symbol];
    if (cached != null) return cached;

    try {
      final iconData = HourLogLabelConfig.iconForName(symbol);
      const double size = 72.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final textPainter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(iconData.codePoint),
          style: TextStyle(
            fontSize: size * 0.78,
            fontFamily: iconData.fontFamily,
            package: iconData.fontPackage,
            color: Colors.white,
          ),
        ),
      )..layout();
      textPainter.paint(
        canvas,
        Offset(
          (size - textPainter.width) / 2,
          (size - textPainter.height) / 2,
        ),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(size.toInt(), size.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return '';
      final b64 = base64Encode(byteData.buffer.asUint8List());
      _iconB64Cache[symbol] = b64;
      return b64;
    } catch (e) {
      debugPrint('HomeWidgetService._renderSymbolIconBase64 error: $e');
      return '';
    }
  }

  static Future<void> updatePendingActivity({
    required String id,
    required String name,
    required int pendingCount,
    String nextId = '',
    String nextName = '',
    String nextTimeLabel = '',
    int nextDueAtMs = 0,
    int upcomingCount = 0,
    String symbol = '',
    String nextSymbol = '',
    String activityTimeLabel = '',
  }) async {
    if (!_isAndroid) return;
    final iconBase64 = await _renderSymbolIconBase64(symbol);
    final nextIconBase64 = await _renderSymbolIconBase64(nextSymbol);
    final syncKey = '$id|$name|$symbol|$iconBase64|$activityTimeLabel|$pendingCount|$nextId|$nextName|$nextSymbol|$nextIconBase64|$nextTimeLabel|$nextDueAtMs|$upcomingCount';
    if (_lastSyncedKey == syncKey) return;
    _lastSyncedKey = syncKey;

    try {
      await _channel.invokeMethod('updatePendingActivity', {
        'id': id,
        'name': name,
        'symbol': symbol,
        'iconBase64': iconBase64,
        'activityTimeLabel': activityTimeLabel,
        'pendingCount': pendingCount,
        'nextId': nextId,
        'nextName': nextName,
        'nextSymbol': nextSymbol,
        'nextIconBase64': nextIconBase64,
        'nextTimeLabel': nextTimeLabel,
        'nextDueAtMs': nextDueAtMs,
        'upcomingCount': upcomingCount,
      });
    } catch (e) {
      debugPrint('HomeWidgetService.updatePendingActivity error: $e');
    }
  }

  static Future<void> updateWaterLog({
    required int todayMl,
    required int dailyGoalMl,
  }) async {
    if (!_isAndroid) return;
    final syncKey = '$todayMl|$dailyGoalMl';
    if (_lastWaterSyncedKey == syncKey) return;
    _lastWaterSyncedKey = syncKey;

    try {
      await _channel.invokeMethod('updateWaterLog', {
        'todayMl': todayMl,
        'dailyGoalMl': dailyGoalMl,
      });
    } catch (e) {
      debugPrint('HomeWidgetService.updateWaterLog error: $e');
    }
  }

  static Future<({String action, String activityId})?> _fetchInitialWidgetAction() async {
    if (!_isAndroid) return null;
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getInitialWidgetAction');
      if (result == null) return null;
      final action = result['action'] as String?;
      if (action == null || action.isEmpty) return null;
      return (
        action: action,
        activityId: (result['activityId'] as String?) ?? '',
      );
    } catch (e) {
      debugPrint('HomeWidgetService.getInitialWidgetAction error: $e');
      return null;
    }
  }

  /// Non-destructively peeks the initial widget action at startup so
  /// `main.dart` can skip the splash screen without losing the action for
  /// `DashboardScreen`.
  static Future<({String action, String activityId})?> peekInitialWidgetAction() async {
    if (_hasPeekedInitialAction) return _cachedInitialAction;
    _hasPeekedInitialAction = true;
    _cachedInitialAction = await _fetchInitialWidgetAction();
    return _cachedInitialAction;
  }

  static Future<({String action, String activityId})?> getInitialWidgetAction() async {
    if (_hasPeekedInitialAction) {
      final cached = _cachedInitialAction;
      _cachedInitialAction = null;
      _hasPeekedInitialAction = false;
      return cached;
    }
    return _fetchInitialWidgetAction();
  }

  static void setWidgetActionHandler(
    void Function(String action, String activityId) onAction,
  ) {
    if (!_isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction' && call.arguments is Map) {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final action = args['action'] as String? ?? '';
        final activityId = args['activityId'] as String? ?? '';
        if (action.isNotEmpty) {
          onAction(action, activityId);
        }
      }
    });
  }
}
