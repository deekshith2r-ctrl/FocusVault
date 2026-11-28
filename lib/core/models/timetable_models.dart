import 'package:uuid/uuid.dart';

class TimetableTemplateModel {
  final String id;
  final String name;
  final bool isActive;

  const TimetableTemplateModel({
    required this.id,
    required this.name,
    this.isActive = false,
  });

  factory TimetableTemplateModel.create({
    required String name,
    bool isActive = false,
  }) {
    return TimetableTemplateModel(
      id: const Uuid().v4(),
      name: name,
      isActive: isActive,
    );
  }

  TimetableTemplateModel copyWith({
    String? id,
    String? name,
    bool? isActive,
  }) {
    return TimetableTemplateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isActive': isActive,
      };

  factory TimetableTemplateModel.fromJson(Map<String, dynamic> json) =>
      TimetableTemplateModel(
        id: json['id'] as String,
        name: json['name'] as String,
        isActive: json['isActive'] as bool? ?? false,
      );
}

class TimetableSlotModel {
  final String id;
  final String templateId;
  final String startTime; // '06:30'
  final String endTime;   // '07:30'
  final String title;
  final String category; // 'Study', 'College', 'Break', 'Content', 'Rest'
  final int sortOrder;

  const TimetableSlotModel({
    required this.id,
    required this.templateId,
    required this.startTime,
    required this.endTime,
    required this.title,
    required this.category,
    required this.sortOrder,
  });

  factory TimetableSlotModel.create({
    required String templateId,
    required String startTime,
    required String endTime,
    required String title,
    String category = 'Study',
    required int sortOrder,
  }) {
    return TimetableSlotModel(
      id: const Uuid().v4(),
      templateId: templateId,
      startTime: startTime,
      endTime: endTime,
      title: title,
      category: category,
      sortOrder: sortOrder,
    );
  }

  TimetableSlotModel copyWith({
    String? id,
    String? templateId,
    String? startTime,
    String? endTime,
    String? title,
    String? category,
    int? sortOrder,
  }) {
    return TimetableSlotModel(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      title: title ?? this.title,
      category: category ?? this.category,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'startTime': startTime,
        'endTime': endTime,
        'title': title,
        'category': category,
        'sortOrder': sortOrder,
      };

  factory TimetableSlotModel.fromJson(Map<String, dynamic> json) =>
      TimetableSlotModel(
        id: json['id'] as String,
        templateId: json['templateId'] as String,
        startTime: json['startTime'] as String,
        endTime: json['endTime'] as String,
        title: json['title'] as String,
        category: json['category'] as String? ?? 'Study',
        sortOrder: json['sortOrder'] as int? ?? 0,
      );
}
