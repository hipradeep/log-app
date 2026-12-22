import 'package:cloud_firestore/cloud_firestore.dart';

/// Canonical source values for an [HourLogEntry].
class HourLogSource {
  static const String manual = 'manual';
  static const String appUsage = 'app_usage';
  static const String focus = 'focus';
}

/// A single block of logged time (manual hours, app usage or a focus session).
class HourLogEntry {
  final String id;
  final String label;
  final String source;
  final String? appName;
  final String? activityId;
  final DateTime startTime;
  final DateTime endTime;
  final String? note;

  const HourLogEntry({
    required this.id,
    required this.label,
    required this.source,
    this.appName,
    this.activityId,
    required this.startTime,
    required this.endTime,
    this.note,
  });

  Duration get duration => endTime.difference(startTime);

  int get durationMinutes => duration.inMinutes;

  double get durationHours => duration.inMinutes / 60.0;

  bool get isFocus => source == HourLogSource.focus;

  /// Focus entries are derived from pomodoro sessions and cannot be edited here.
  bool get isReadOnly => isFocus;

  Map<String, dynamic> toFirestore() {
    return {
      'label': label,
      'source': source,
      'appName': appName,
      'activityId': activityId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'note': note,
    };
  }

  factory HourLogEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final DateTime start = _parseDate(data['startTime']) ?? DateTime.now();
    final DateTime end = _parseDate(data['endTime']) ?? start;
    final String rawLabel = (data['label'] as String?)?.trim() ?? '';

    return HourLogEntry(
      id: doc.id,
      label: rawLabel.isEmpty ? 'Untitled' : rawLabel,
      source: data['source'] as String? ?? HourLogSource.manual,
      appName: data['appName'] as String?,
      activityId: data['activityId'] as String?,
      startTime: start,
      endTime: end,
      note: data['note'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  HourLogEntry copyWith({
    String? id,
    String? label,
    String? source,
    String? appName,
    String? activityId,
    DateTime? startTime,
    DateTime? endTime,
    String? note,
  }) {
    return HourLogEntry(
      id: id ?? this.id,
      label: label ?? this.label,
      source: source ?? this.source,
      appName: appName ?? this.appName,
      activityId: activityId ?? this.activityId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      note: note ?? this.note,
    );
  }
}
