import 'package:cloud_firestore/cloud_firestore.dart';

enum DayPlanPriority {
  high,
  medium,
  low;

  String get label {
    switch (this) {
      case DayPlanPriority.high:
        return 'High';
      case DayPlanPriority.medium:
        return 'Medium';
      case DayPlanPriority.low:
        return 'Low';
    }
  }

  static DayPlanPriority fromString(String? value) {
    switch (value) {
      case 'high':
        return DayPlanPriority.high;
      case 'low':
        return DayPlanPriority.low;
      case 'medium':
      default:
        return DayPlanPriority.medium;
    }
  }
}

class DayPlanItem {
  final String id;
  final String title;
  final DayPlanPriority priority;
  final String dateKey; // yyyy-MM-dd
  final bool isCompleted;
  final String? activityId;
  final String? symbolValue;
  final DateTime createdAt;

  const DayPlanItem({
    required this.id,
    required this.title,
    required this.priority,
    required this.dateKey,
    this.isCompleted = false,
    this.activityId,
    this.symbolValue,
    required this.createdAt,
  });

  factory DayPlanItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return DayPlanItem(
      id: doc.id,
      title: data['title'] as String? ?? '',
      priority: DayPlanPriority.fromString(data['priority'] as String?),
      dateKey: data['dateKey'] as String? ?? '',
      isCompleted: data['isCompleted'] as bool? ?? false,
      activityId: data['activityId'] as String?,
      symbolValue: data['symbolValue'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'priority': priority.name,
      'dateKey': dateKey,
      'isCompleted': isCompleted,
      'activityId': activityId,
      'symbolValue': symbolValue,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
