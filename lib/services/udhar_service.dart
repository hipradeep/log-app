import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/contact.dart';
import '../models/udhar_entry.dart';

class UdharService {
  static const String settlementBudgetId = 'udhar';
  static const String settlementTag = 'Udhar';

  final CollectionReference _contactsCollection =
      FirebaseFirestore.instance.collection('udhar_contacts');

  final CollectionReference _entriesCollection =
      FirebaseFirestore.instance.collection('udhar_entries');

  final CollectionReference _transactionsCollection =
      FirebaseFirestore.instance.collection('transactions');

  // ==================== CONTACT OPERATIONS ====================

  Stream<List<Contact>> getContactsStream() {
    return _contactsCollection.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => Contact.fromFirestore(doc)).toList();
      list.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return list;
    });
  }

  Future<Contact> addContact(Contact contact) async {
    final ref = await _contactsCollection.add(contact.toFirestore());
    return contact.copyWith(id: ref.id);
  }

  Future<void> updateContact(Contact contact) async {
    await _contactsCollection.doc(contact.id).update(contact.toFirestore());
  }

  Future<void> deleteContact(String contactId) async {
    final entries = await _entriesCollection
        .where('contactId', isEqualTo: contactId)
        .get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in entries.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_contactsCollection.doc(contactId));
    await batch.commit();
  }

  // ==================== ENTRY OPERATIONS ====================

  Stream<List<UdharEntry>> getEntriesStream() {
    return _entriesCollection.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => UdharEntry.fromFirestore(doc)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<UdharEntry> addEntry(UdharEntry entry) async {
    final ref = await _entriesCollection.add(entry.toFirestore());
    return entry.copyWith(id: ref.id);
  }

  Future<void> deleteEntry(String entryId) async {
    await _entriesCollection.doc(entryId).delete();
  }

  Future<void> settleEntry({
    required String entryId,
    required double paymentAmount,
    required String contactName,
    required String paymentMethod,
  }) async {
    final entryRef = _entriesCollection.doc(entryId);
    final transactionRef = _transactionsCollection.doc();

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(entryRef);
      if (!snapshot.exists) return;

      final entry = UdharEntry.fromFirestore(snapshot);
      final applied = paymentAmount.clamp(0, entry.outstanding).toDouble();
      if (applied <= 0) return;

      final nextSettled =
          (entry.settledAmount + applied).clamp(0, entry.amount).toDouble();
      final fullySettled = nextSettled >= entry.amount - 0.000001;
      final nextStatus = fullySettled
          ? 'settled'
          : nextSettled > 0
              ? 'partially_settled'
              : 'pending';
      final now = DateTime.now();
      final name = contactName.trim().isEmpty ? 'Contact' : contactName.trim();

      transaction.update(entryRef, {
        'settledAmount': nextSettled,
        'status': nextStatus,
        'settledAt': fullySettled ? Timestamp.fromDate(now) : null,
        'transactionId': transactionRef.id,
      });

      transaction.set(transactionRef, {
        'budgetId': settlementBudgetId,
        'tag': settlementTag,
        'description': entry.isGiven ? '$name repaid' : 'Repaid $name',
        'amount': entry.isGiven ? -applied : applied,
        'entryDate': Timestamp.fromDate(now),
        'expenseDate': Timestamp.fromDate(now),
        'isValidated': true,
        'rawBody': null,
        'paymentMethod': paymentMethod,
      });
    });
  }
}
