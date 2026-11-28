import 'package:uuid/uuid.dart';

class DailyTaskModel {
  final String id;
  final String dateString; // 'YYYY-MM-DD'
  final String title;
  final bool isCompleted;
  final String priority; // 'High' | 'Medium' | 'Low'
  final String? subjectTag;
  final int? estimatedMinutes;
  final DateTime? completedAt;
  final DateTime createdAt;

  const DailyTaskModel({
    required this.id,
    required this.dateString,
    required this.title,
    this.isCompleted = false,
    this.priority = 'Medium',
    this.subjectTag,
    this.estimatedMinutes,
    this.completedAt,
    required this.createdAt,
  });

  factory DailyTaskModel.create({
    required String dateString,
    required String title,
    String priority = 'Medium',
    String? subjectTag,
    int? estimatedMinutes,
  }) {
    return DailyTaskModel(
      id: const Uuid().v4(),
      dateString: dateString,
      title: title,
      isCompleted: false,
      priority: priority,
      subjectTag: subjectTag,
      estimatedMinutes: estimatedMinutes,
      createdAt: DateTime.now(),
    );
  }

  DailyTaskModel copyWith({
    String? id,
    String? dateString,
    String? title,
    bool? isCompleted,
    String? priority,
    String? subjectTag,
    int? estimatedMinutes,
    DateTime? completedAt,
    DateTime? createdAt,
  }) {
    return DailyTaskModel(
      id: id ?? this.id,
      dateString: dateString ?? this.dateString,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      subjectTag: subjectTag ?? this.subjectTag,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateString': dateString,
        'title': title,
        'isCompleted': isCompleted,
        'priority': priority,
        'subjectTag': subjectTag,
        'estimatedMinutes': estimatedMinutes,
        'completedAt': completedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory DailyTaskModel.fromJson(Map<String, dynamic> json) => DailyTaskModel(
        id: json['id'] as String,
        dateString: json['dateString'] as String,
        title: json['title'] as String,
        isCompleted: json['isCompleted'] as bool? ?? false,
        priority: json['priority'] as String? ?? 'Medium',
        subjectTag: json['subjectTag'] as String?,
        estimatedMinutes: json['estimatedMinutes'] as int?,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'] as String)
            : null,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
