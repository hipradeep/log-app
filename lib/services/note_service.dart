import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:log/core/core_services.dart' show JournalLogger;
import '../models/note_entity.dart';

class NoteService implements JournalLogger {
  final CollectionReference _logsCollection =
      FirebaseFirestore.instance.collection('notes');

  // ==================== LOGS OPERATIONS ====================

  Stream<List<NoteEntity>> getNotesStream({
    DateTime? oldestDate,
    bool includeHidden = false,
  }) {
    var query = _logsCollection.orderBy('timestamp', descending: true);
    if (oldestDate != null) {
      query = query.where('timestamp', isGreaterThanOrEqualTo: oldestDate);
    }
    return query
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => NoteEntity.fromFirestore(doc))
          .where((note) =>
              note.type == 'note' ||
              note.type == 'reminder' ||
              (includeHidden && note.type == 'hidden'))
          .toList();
    });
  }

  Stream<List<NoteEntity>> _getNotesByTypeStream(String type) {
    return _logsCollection
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => NoteEntity.fromFirestore(doc))
          .where((note) => note.type == type)
          .toList();
    });
  }

  Stream<List<NoteEntity>> getRemindersStream() =>
      _getNotesByTypeStream('reminder');

  Stream<List<NoteEntity>> getHiddenNotesStream() =>
      _getNotesByTypeStream('hidden');

  Future<List<NoteEntity>> getUnacknowledgedReminders() async {
    QuerySnapshot snapshot;
    try {
      snapshot = await _logsCollection
          .where('type', isEqualTo: 'reminder')
          .get()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      snapshot = await _logsCollection
          .where('type', isEqualTo: 'reminder')
          .get(const GetOptions(source: Source.cache));
    }
    final list = snapshot.docs
        .map((doc) => NoteEntity.fromFirestore(doc))
        .where((note) => !note.isAcknowledged)
        .toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  Future<int> getNextDayNumber() async {
    QuerySnapshot snapshot;
    try {
      snapshot = await _logsCollection
          .get()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      snapshot = await _logsCollection.get(
        const GetOptions(source: Source.cache),
      );
    }
    final uniqueDates = <String>{};
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final Timestamp? ts = data['timestamp'] as Timestamp?;
      if (ts != null) {
        final date = ts.toDate();
        final dateStr = '${date.year}-${date.month}-${date.day}';
        uniqueDates.add(dateStr);
      }
    }
    
    if (uniqueDates.contains(todayStr)) {
      return uniqueDates.length;
    } else {
      return uniqueDates.length + 1;
    }
  }

  Future<String> addEntry(
    String title,
    String content,
    String mood,
    List<String> tags, {
    String color = '',
    bool isPinned = false,
    String type = 'note',
    bool isAcknowledged = false,
  }) async {
    final newEntry = NoteEntity(
      id: '',
      title: title,
      content: content,
      timestamp: DateTime.now(),
      mood: mood,
      tags: tags,
      color: color,
      isPinned: isPinned,
      type: type,
      isAcknowledged: isAcknowledged,
    );
    final docRef = _logsCollection.doc();
    unawaited(docRef.set(newEntry.toFirestore()));
    return docRef.id;
  }

  /// JournalLogger interface implementation used by pomodoro_module.
  @override
  Future<void> createEntry({
    required String title,
    required String body,
    String? category,
    Map<String, dynamic>? metadata,
  }) async {
    final tags = (metadata?['tags'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    await addEntry(title, body, category ?? '🎯', tags);
  }

  Future<void> updateEntry(
    String id,
    String title,
    String content,
    String mood,
    List<String> tags, {
    String color = '',
    bool isPinned = false,
    String type = 'note',
    bool? isAcknowledged,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'content': content,
      'mood': mood,
      'color': color,
      'tags': tags,
      'isPinned': isPinned,
      'type': type,
    };
    if (isAcknowledged != null) {
      data['isAcknowledged'] = isAcknowledged;
    }
    unawaited(_logsCollection.doc(id).update(data));
  }

  Future<void> acknowledgeReminder(String id) async {
    unawaited(_logsCollection.doc(id).update({'isAcknowledged': true}));
  }

  Future<void> reactivateReminder(String id) async {
    unawaited(_logsCollection.doc(id).update({'isAcknowledged': false}));
  }

  Future<void> togglePin(String id, bool isPinned) async {
    unawaited(_logsCollection.doc(id).update({'isPinned': isPinned}));
  }

  Future<void> deleteEntry(String id) async {
    unawaited(_logsCollection.doc(id).delete());
  }
}
