import 'package:cloud_firestore/cloud_firestore.dart';

class CheckIn {
  final String id;
  final String activityId;
  final DateTime timestamp;
  final bool checked;
  final String? subTaskName;
  final bool? _skipped;

  /// Day bucket (`yyyy-MM-dd`) used to scope writes/deletes to a single day.
  final String dateKey;

  /// Snapshot values captured at log time so history does not change when the
  /// parent activity is later edited.
  final double? pointsAwarded;
  final String? activityName;
  final String? symbol;

  CheckIn({
    required this.id,
    required this.activityId,
    required this.timestamp,
    required this.checked,
    this.subTaskName,
    bool? skipped = false,
    String? dateKey,
    this.pointsAwarded,
    this.activityName,
    this.symbol,
  })  : _skipped = skipped,
        dateKey = dateKey ?? formatDateKey(timestamp);

  bool get skipped => _skipped ?? false;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // Convert to Firestore Map
  Map<String, dynamic> toFirestore() {
    final Map<String, dynamic> data = {
      'activityId': activityId,
      'timestamp': Timestamp.fromDate(timestamp),
      'checked': checked,
      'skipped': skipped,
      'dateKey': dateKey,
    };
    if (subTaskName != null) {
      data['subTaskName'] = subTaskName;
    }
    if (pointsAwarded != null) {
      data['pointsAwarded'] = pointsAwarded;
    }
    if (activityName != null) {
      data['activityName'] = activityName;
    }
    if (symbol != null) {
      data['symbol'] = symbol;
    }
    return data;
  }

  // Create from Firestore Document Snapshot
  factory CheckIn.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    final Timestamp? firestoreTimestamp = data['timestamp'] as Timestamp?;
    final DateTime dateTime = firestoreTimestamp != null 
        ? firestoreTimestamp.toDate() 
        : DateTime.now();

    return CheckIn(
      id: doc.id,
      activityId: data['activityId'] as String? ?? '',
      timestamp: dateTime,
      checked: data['checked'] as bool? ?? false,
      subTaskName: data['subTaskName'] as String?,
      skipped: data['skipped'] as bool? ?? false,
      dateKey: data['dateKey'] as String? ?? formatDateKey(dateTime),
      pointsAwarded: (data['pointsAwarded'] as num?)?.toDouble(),
      activityName: data['activityName'] as String?,
      symbol: data['symbol'] as String?,
    );
  }

  CheckIn copyWith({
    String? id,
    String? activityId,
    DateTime? timestamp,
    bool? checked,
    String? subTaskName,
    bool? skipped,
    String? dateKey,
    double? pointsAwarded,
    String? activityName,
    String? symbol,
  }) {
    return CheckIn(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      timestamp: timestamp ?? this.timestamp,
      checked: checked ?? this.checked,
      subTaskName: subTaskName ?? this.subTaskName,
      skipped: skipped ?? this.skipped,
      dateKey: dateKey ?? this.dateKey,
      pointsAwarded: pointsAwarded ?? this.pointsAwarded,
      activityName: activityName ?? this.activityName,
      symbol: symbol ?? this.symbol,
    );
  }
}
