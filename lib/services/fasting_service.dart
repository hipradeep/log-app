import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/fasting_entry.dart';

class FastingService {
  final CollectionReference _logsCollection =
      FirebaseFirestore.instance.collection('fasting_logs');
  final DocumentReference _settingsDoc =
      FirebaseFirestore.instance.collection('fasting_settings').doc('default');

  Stream<List<FastingEntry>> getFastingLogsStream() {
    return _logsCollection
        .orderBy('startTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => FastingEntry.fromFirestore(doc))
          .toList();
    });
  }

  Stream<FastingSettings> getFastingSettingsStream() {
    return _settingsDoc.snapshots().map((doc) {
      return FastingSettings.fromFirestore(doc);
    });
  }

  Future<void> startFast(int goalHours, {DateTime? startTime}) async {
    final entry = FastingEntry(
      id: '',
      startTime: startTime ?? DateTime.now(),
      goalHours: goalHours,
    );
    await _logsCollection.add(entry.toFirestore());
  }

  Future<void> endFast(String id, {DateTime? endTime}) async {
    await _logsCollection.doc(id).update({
      'endTime': Timestamp.fromDate(endTime ?? DateTime.now()),
    });
  }

  Future<void> updateStartTime(String id, DateTime startTime) async {
    await _logsCollection.doc(id).update({
      'startTime': Timestamp.fromDate(startTime),
    });
  }

  Future<void> updateActiveGoalHours(String id, int goalHours) async {
    await _logsCollection.doc(id).update({
      'goalHours': goalHours,
    });
  }

  Future<void> updateGoalHours(int goalHours) async {
    await _settingsDoc.set(
      {'goalHours': goalHours},
      SetOptions(merge: true),
    );
  }

  Future<void> deleteFast(String id) async {
    await _logsCollection.doc(id).delete();
  }
}
