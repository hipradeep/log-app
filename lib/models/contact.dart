import 'package:cloud_firestore/cloud_firestore.dart';

class Contact {
  final String id;
  final String name;
  final String? phone;
  final String? upiId;
  final int avatarColorIndex;
  final DateTime createdAt;

  const Contact({
    required this.id,
    required this.name,
    this.phone,
    this.upiId,
    this.avatarColorIndex = 0,
    required this.createdAt,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phone': phone,
      'upiId': upiId,
      'avatarColorIndex': avatarColorIndex,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Contact.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawCreated = data['createdAt'];
    return Contact(
      id: doc.id,
      name: data['name'] as String? ?? 'Unknown',
      phone: data['phone'] as String?,
      upiId: data['upiId'] as String?,
      avatarColorIndex: (data['avatarColorIndex'] as num?)?.toInt() ?? 0,
      createdAt: rawCreated is Timestamp ? rawCreated.toDate() : DateTime.now(),
    );
  }

  Contact copyWith({
    String? id,
    String? name,
    String? phone,
    String? upiId,
    int? avatarColorIndex,
    DateTime? createdAt,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      upiId: upiId ?? this.upiId,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
