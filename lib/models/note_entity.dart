import 'package:cloud_firestore/cloud_firestore.dart';

class NoteEntity {
  final String id;
  final String title;
  final String content;
  final DateTime timestamp;
  final String mood;
  final String color;
  final List<String> tags;
  final bool isPinned;
  final String type;
  final bool isAcknowledged;

  NoteEntity({
    required this.id,
    required this.title,
    required this.content,
    required this.timestamp,
    required this.mood,
    required this.tags,
    this.color = '',
    this.isPinned = false,
    this.type = 'note',
    this.isAcknowledged = false,
  });

  // Convert to Firestore Map
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'mood': mood,
      'color': color,
      'tags': tags,
      'isPinned': isPinned,
      'type': type,
      'isAcknowledged': isAcknowledged,
    };
  }

  // Create from Firestore Document Snapshot
  factory NoteEntity.fromFirestore(DocumentSnapshot doc) {
    final rawData = doc.data();
    final data = rawData is Map<String, dynamic>
        ? rawData
        : (rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{});

    // Handle Timestamp parsing defensively
    final dynamic rawTimestamp = data['timestamp'];
    DateTime dateTime = DateTime.now();
    if (rawTimestamp is Timestamp) {
      dateTime = rawTimestamp.toDate();
    } else if (rawTimestamp is DateTime) {
      dateTime = rawTimestamp;
    } else if (rawTimestamp is int) {
      dateTime = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    } else if (rawTimestamp is String) {
      dateTime = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    }

    // Handle Tags parsing defensively
    final dynamic rawTags = data['tags'];
    final List<String> tagsList = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : <String>[];

    return NoteEntity(
      id: doc.id,
      title: data['title']?.toString() ?? '',
      content: data['content']?.toString() ?? '',
      timestamp: dateTime,
      mood: data['mood']?.toString() ?? '😊',
      color: data['color']?.toString() ?? '',
      tags: tagsList,
      isPinned: data['isPinned'] == true,
      type: data['type']?.toString() ?? 'note',
      isAcknowledged: data['isAcknowledged'] == true,
    );
  }

  // Copy with helper for modifications
  NoteEntity copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? timestamp,
    String? mood,
    String? color,
    List<String>? tags,
    bool? isPinned,
    String? type,
    bool? isAcknowledged,
  }) {
    return NoteEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      mood: mood ?? this.mood,
      color: color ?? this.color,
      tags: tags ?? this.tags,
      isPinned: isPinned ?? this.isPinned,
      type: type ?? this.type,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
    );
  }
}
