import 'package:cloud_firestore/cloud_firestore.dart';

class PomodoroSessionRecord {
  final String id;
  final String activityId;
  final String activityName;
  final String symbol;
  final int durationMinutes;
  final String status;
  final DateTime? startedAt;
  final DateTime? completedAt;

  const PomodoroSessionRecord({
    required this.id,
    required this.activityId,
    required this.activityName,
    required this.symbol,
    required this.durationMinutes,
    this.status = 'completed',
    this.startedAt,
    this.completedAt,
  });

  factory PomodoroSessionRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return PomodoroSessionRecord(
      id: doc.id,
      activityId: data['activityId'] as String? ?? '',
      activityName: data['activityName'] as String? ?? 'Focus Session',
      symbol: data['symbol'] as String? ?? '🎯',
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'completed',
      startedAt: _parseTimestamp(data['startedAt']),
      completedAt: _parseTimestamp(data['completedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

/// Stores Pomodoro focus sessions in Firestore.
///
/// Every focus session is kept as a document in the
/// `pomodoro_sessions` collection.
class PomodoroHistoryService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('pomodoro_sessions');

  static Future<void> recordSession({
    String? id,
    required String activityId,
    required String activityName,
    required String symbol,
    required int durationMinutes,
    String status = 'completed',
    DateTime? startedAt,
    DateTime? completedAt,
  }) async {
    final now = completedAt ?? DateTime.now();
    final start = startedAt ??
        now.subtract(Duration(minutes: durationMinutes));
    final data = <String, dynamic>{
      'activityId': activityId,
      'activityName': activityName,
      'symbol': symbol,
      'durationMinutes': durationMinutes,
      'status': status,
      'startedAt': Timestamp.fromDate(start),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (status != 'in_progress') {
      data['completedAt'] = Timestamp.fromDate(now);
    }
    final docRef = id != null ? _collection.doc(id) : _collection.doc();
    await docRef.set(data, SetOptions(merge: true));
  }

  static Stream<List<PomodoroSessionRecord>> watchSessions({int limit = 50}) {
    return _collection
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(PomodoroSessionRecord.fromDoc).toList());
  }

  static Stream<List<PomodoroSessionRecord>> watchSessionsSince(DateTime since) {
    return _collection
        .where('startedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
        .orderBy('startedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(PomodoroSessionRecord.fromDoc).toList());
  }

  static Future<void> deleteSession(String id) async {
    await _collection.doc(id).delete();
  }
}
