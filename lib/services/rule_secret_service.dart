import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/rule_secret_entity.dart';

class RuleSecretService {
  final CollectionReference _rulesCollection =
      FirebaseFirestore.instance.collection('rules_secrets');

  Stream<List<RuleSecretEntity>> getRulesStream() {
    return _rulesCollection
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final items =
          snapshot.docs.map((doc) => RuleSecretEntity.fromFirestore(doc)).toList();
      items.sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return items;
    });
  }

  Future<String> addRule(
    String title,
    String content, {
    bool isPinned = false,
  }) async {
    final now = DateTime.now();
    final docRef = _rulesCollection.doc();
    await docRef.set(
      RuleSecretEntity(
        id: docRef.id,
        title: title,
        content: content,
        isPinned: isPinned,
        createdAt: now,
        updatedAt: now,
      ).toFirestore(),
    );
    return docRef.id;
  }

  Future<void> updateRule(
    String id,
    String title,
    String content, {
    bool? isPinned,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'content': content,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    if (isPinned != null) data['isPinned'] = isPinned;
    await _rulesCollection.doc(id).update(data);
  }

  Future<void> deleteRule(String id) async {
    await _rulesCollection.doc(id).delete();
  }
}
