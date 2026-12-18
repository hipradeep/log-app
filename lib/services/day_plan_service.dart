import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/day_plan_item.dart';

class DayPlanService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('day_plans');

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Stream<List<DayPlanItem>> getItemsForDateStream(DateTime date) {
    final key = formatDateKey(date);
    return _collection
        .where('dateKey', isEqualTo: key)
        .snapshots()
        .map((snap) {
      final items = snap.docs.map((d) => DayPlanItem.fromFirestore(d)).toList();
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return items;
    });
  }

  Stream<List<DayPlanItem>> getDueCustomItemsStream(DateTime today) {
    final todayKey = formatDateKey(today);
    return _collection
        .where('isCompleted', isEqualTo: false)
        .snapshots()
        .map((snap) {
      final items = snap.docs
          .map((d) => DayPlanItem.fromFirestore(d))
          .where((item) =>
              item.activityId == null && item.dateKey.compareTo(todayKey) < 0)
          .toList();
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return items;
    });
  }

  Future<void> addItem({
    required String title,
    required DayPlanPriority priority,
    required DateTime date,
    String? activityId,
    String? symbolValue,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    final item = DayPlanItem(
      id: '',
      title: trimmed,
      priority: priority,
      dateKey: formatDateKey(date),
      isCompleted: false,
      activityId: activityId,
      symbolValue: symbolValue,
      createdAt: DateTime.now(),
    );
    await _collection.add(item.toFirestore());
  }

  Future<void> updatePriority(String id, DayPlanPriority priority) async {
    await _collection.doc(id).update({'priority': priority.name});
  }

  Future<void> reprioritizeItem(
    String id,
    DayPlanPriority priority,
    DateTime date,
  ) async {
    await _collection.doc(id).update({
      'priority': priority.name,
      'dateKey': formatDateKey(date),
    });
  }

  Future<void> toggleCompleted(String id, bool isCompleted) async {
    await _collection.doc(id).update({'isCompleted': isCompleted});
  }

  Future<void> deleteItem(String id) async {
    await _collection.doc(id).delete();
  }
}
