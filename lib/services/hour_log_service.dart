import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/hour_log_entry.dart';

/// Persists manual hour logs and app usage entries in the `hour_logs`
/// Firestore collection. Focus sessions stay in `pomodoro_sessions` and are
/// merged in memory by the controller.
class HourLogService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('hour_logs');

  Stream<List<HourLogEntry>> getHourLogsStream() {
    return _collection.orderBy('endTime', descending: true).snapshots().map(
          (snapshot) =>
              snapshot.docs.map(HourLogEntry.fromFirestore).toList(),
        );
  }

  Future<void> addHourLog(HourLogEntry entry) async {
    unawaited(_collection.add({
      ...entry.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    }));
  }

  Future<void> updateHourLog(HourLogEntry entry) async {
    if (entry.id.isEmpty) return;
    unawaited(_collection.doc(entry.id).update({
      ...entry.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    }));
  }

  Future<void> deleteHourLog(String id) async {
    if (id.isEmpty) return;
    unawaited(_collection.doc(id).delete());
  }
}
