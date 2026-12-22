import 'package:cloud_firestore/cloud_firestore.dart';

class StickyReminderEntity {
  final String id;
  final String title;
  final String content;
  final int colorIndex;
  final bool isAcknowledged;
  final DateTime? acknowledgedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  StickyReminderEntity({
    required this.id,
    required this.title,
    required this.content,
    this.colorIndex = 0,
    this.isAcknowledged = false,
    this.acknowledgedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'content': content,
      'colorIndex': colorIndex,
      'isAcknowledged': isAcknowledged,
      'acknowledgedAt':
          acknowledgedAt == null ? null : Timestamp.fromDate(acknowledgedAt!),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseDate(dynamic raw, DateTime fallback) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) return DateTime.tryParse(raw) ?? fallback;
    return fallback;
  }

  factory StickyReminderEntity.fromFirestore(DocumentSnapshot doc) {
    final rawData = doc.data();
    final data = rawData is Map<String, dynamic>
        ? rawData
        : (rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{});

    final now = DateTime.now();
    final updatedAt = _parseDate(data['updatedAt'], now);
    final createdAt = _parseDate(data['createdAt'], updatedAt);
    final rawAcknowledgedAt = data['acknowledgedAt'];

    return StickyReminderEntity(
      id: doc.id,
      title: data['title']?.toString() ?? '',
      content: data['content']?.toString() ?? '',
      colorIndex: (data['colorIndex'] as num?)?.toInt() ?? 0,
      isAcknowledged: data['isAcknowledged'] == true,
      acknowledgedAt: rawAcknowledgedAt == null
          ? null
          : _parseDate(rawAcknowledgedAt, updatedAt),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  StickyReminderEntity copyWith({
    String? id,
    String? title,
    String? content,
    int? colorIndex,
    bool? isAcknowledged,
    DateTime? acknowledgedAt,
    bool clearAcknowledgedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StickyReminderEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      colorIndex: colorIndex ?? this.colorIndex,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
      acknowledgedAt:
          clearAcknowledgedAt ? null : (acknowledgedAt ?? this.acknowledgedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
