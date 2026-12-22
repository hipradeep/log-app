import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sticky_reminder_entity.dart';

class StickyReminderService {
  final CollectionReference _remindersCollection =
      FirebaseFirestore.instance.collection('sticky_reminders');

  Stream<List<StickyReminderEntity>> getRemindersStream() {
    return _remindersCollection
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final items =
          snapshot.docs.map((doc) => StickyReminderEntity.fromFirestore(doc)).toList();
      items.sort((a, b) {
        if (a.isAcknowledged != b.isAcknowledged) {
          return a.isAcknowledged ? 1 : -1;
        }
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return items;
    });
  }

  Future<List<StickyReminderEntity>> getUnacknowledgedReminders() async {
    QuerySnapshot snapshot;
    try {
      snapshot = await _remindersCollection
          .where('isAcknowledged', isEqualTo: false)
          .get()
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      snapshot = await _remindersCollection
          .where('isAcknowledged', isEqualTo: false)
          .get(const GetOptions(source: Source.cache));
    }
    final items =
        snapshot.docs.map((doc) => StickyReminderEntity.fromFirestore(doc)).toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  Future<String> addReminder(
    String title,
    String content, {
    int colorIndex = 0,
  }) async {
    final now = DateTime.now();
    final docRef = _remindersCollection.doc();
    await docRef.set(
      StickyReminderEntity(
        id: docRef.id,
        title: title,
        content: content,
        colorIndex: colorIndex,
        isAcknowledged: false,
        createdAt: now,
        updatedAt: now,
      ).toFirestore(),
    );
    return docRef.id;
  }

  Future<void> updateReminder(
    String id,
    String title,
    String content, {
    int? colorIndex,
    bool? isAcknowledged,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'content': content,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    if (colorIndex != null) data['colorIndex'] = colorIndex;
    if (isAcknowledged != null) data['isAcknowledged'] = isAcknowledged;
    await _remindersCollection.doc(id).update(data);
  }

  Future<void> acknowledgeReminder(String id) async {
    final now = DateTime.now();
    await _remindersCollection.doc(id).update({
      'isAcknowledged': true,
      'acknowledgedAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  Future<void> reactivateReminder(String id) async {
    await _remindersCollection.doc(id).update({
      'isAcknowledged': false,
      'acknowledgedAt': null,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> deleteReminder(String id) async {
    await _remindersCollection.doc(id).delete();
  }
}
