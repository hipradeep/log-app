import 'package:cloud_firestore/cloud_firestore.dart';

class FastingEntry {
  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final int goalHours;

  const FastingEntry({
    required this.id,
    required this.startTime,
    this.endTime,
    this.goalHours = 16,
  });

  bool get isActive => endTime == null;

  Duration get elapsed => (endTime ?? DateTime.now()).difference(startTime);

  double get durationHours => elapsed.inMinutes / 60.0;

  Map<String, dynamic> toFirestore() {
    return {
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'goalHours': goalHours,
    };
  }

  factory FastingEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawStart = data['startTime'];
    final rawEnd = data['endTime'];

    DateTime start = DateTime.now();
    if (rawStart is Timestamp) {
      start = rawStart.toDate();
    } else if (rawStart is DateTime) {
      start = rawStart;
    }

    DateTime? end;
    if (rawEnd is Timestamp) {
      end = rawEnd.toDate();
    } else if (rawEnd is DateTime) {
      end = rawEnd;
    }

    return FastingEntry(
      id: doc.id,
      startTime: start,
      endTime: end,
      goalHours: (data['goalHours'] as num?)?.toInt() ?? 16,
    );
  }
}

class FastingSettings {
  final int goalHours;

  const FastingSettings({
    this.goalHours = 16,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'goalHours': goalHours,
    };
  }

  factory FastingSettings.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) return const FastingSettings();
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return FastingSettings(
      goalHours: (data['goalHours'] as num?)?.toInt() ?? 16,
    );
  }
}
