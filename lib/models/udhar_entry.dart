import 'package:cloud_firestore/cloud_firestore.dart';

class UdharEntry {
  final String id;
  final String contactId;
  final String? transactionId;
  final String direction;
  final double amount;
  final double settledAmount;
  final String status;
  final DateTime? dueDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime? settledAt;

  const UdharEntry({
    required this.id,
    required this.contactId,
    this.transactionId,
    required this.direction,
    required this.amount,
    this.settledAmount = 0,
    this.status = 'pending',
    this.dueDate,
    this.notes,
    required this.createdAt,
    this.settledAt,
  });

  bool get isGiven => direction == 'give';
  bool get isTaken => direction == 'take';
  bool get isSettled => status == 'settled';
  double get outstanding =>
      (amount - settledAmount).clamp(0, amount).toDouble();

  Map<String, dynamic> toFirestore() {
    return {
      'contactId': contactId,
      'transactionId': transactionId,
      'direction': direction,
      'amount': amount,
      'settledAmount': settledAmount,
      'status': status,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'settledAt': settledAt != null ? Timestamp.fromDate(settledAt!) : null,
    };
  }

  factory UdharEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawDue = data['dueDate'];
    final rawCreated = data['createdAt'];
    final rawSettled = data['settledAt'];
    return UdharEntry(
      id: doc.id,
      contactId: data['contactId'] as String? ?? '',
      transactionId: data['transactionId'] as String?,
      direction: data['direction'] as String? ?? 'give',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      settledAmount: (data['settledAmount'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'pending',
      dueDate: rawDue is Timestamp ? rawDue.toDate() : null,
      notes: data['notes'] as String?,
      createdAt: rawCreated is Timestamp ? rawCreated.toDate() : DateTime.now(),
      settledAt: rawSettled is Timestamp ? rawSettled.toDate() : null,
    );
  }

  UdharEntry copyWith({
    String? id,
    String? contactId,
    String? transactionId,
    String? direction,
    double? amount,
    double? settledAmount,
    String? status,
    DateTime? dueDate,
    String? notes,
    DateTime? createdAt,
    DateTime? settledAt,
  }) {
    return UdharEntry(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      transactionId: transactionId ?? this.transactionId,
      direction: direction ?? this.direction,
      amount: amount ?? this.amount,
      settledAmount: settledAmount ?? this.settledAmount,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      settledAt: settledAt ?? this.settledAt,
    );
  }
}
