import 'package:uuid/uuid.dart';

class SubjectModel {
  final String id;
  final String name;
  final String colorHex;
  final bool isPreset;
  final DateTime createdAt;

  const SubjectModel({
    required this.id,
    required this.name,
    required this.colorHex,
    this.isPreset = false,
    required this.createdAt,
  });

  factory SubjectModel.create({
    required String name,
    required String colorHex,
    bool isPreset = false,
  }) {
    return SubjectModel(
      id: const Uuid().v4(),
      name: name,
      colorHex: colorHex,
      isPreset: isPreset,
      createdAt: DateTime.now(),
    );
  }

  SubjectModel copyWith({
    String? id,
    String? name,
    String? colorHex,
    bool? isPreset,
    DateTime? createdAt,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      isPreset: isPreset ?? this.isPreset,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorHex': colorHex,
        'isPreset': isPreset,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SubjectModel.fromJson(Map<String, dynamic> json) => SubjectModel(
        id: json['id'] as String,
        name: json['name'] as String,
        colorHex: json['colorHex'] as String? ?? '#2196F3',
        isPreset: json['isPreset'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class StudySessionModel {
  final String id;
  final String subjectId;
  final String? gsChapterId;
  final String mode; // 'pomodoro' | 'stopwatch'
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final String dateString; // 'YYYY-MM-DD'
  final String? notes;

  const StudySessionModel({
    required this.id,
    required this.subjectId,
    this.gsChapterId,
    required this.mode,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.dateString,
    this.notes,
  });

  factory StudySessionModel.create({
    required String subjectId,
    String? gsChapterId,
    required String mode,
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    String? notes,
  }) {
    final dateStr =
        "${startTime.year}-${startTime.month.toString().padLeft(2, '0')}-${startTime.day.toString().padLeft(2, '0')}";
    return StudySessionModel(
      id: const Uuid().v4(),
      subjectId: subjectId,
      gsChapterId: gsChapterId,
      mode: mode,
      startTime: startTime,
      endTime: endTime,
      durationSeconds: durationSeconds,
      dateString: dateStr,
      notes: notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'gsChapterId': gsChapterId,
        'mode': mode,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'durationSeconds': durationSeconds,
        'dateString': dateString,
        'notes': notes,
      };

  factory StudySessionModel.fromJson(Map<String, dynamic> json) =>
      StudySessionModel(
        id: json['id'] as String,
        subjectId: json['subjectId'] as String,
        gsChapterId: json['gsChapterId'] as String?,
        mode: json['mode'] as String? ?? 'pomodoro',
        startTime: DateTime.tryParse(json['startTime'] as String? ?? '') ??
            DateTime.now(),
        endTime: DateTime.tryParse(json['endTime'] as String? ?? '') ??
            DateTime.now(),
        durationSeconds: json['durationSeconds'] as int? ?? 0,
        dateString: json['dateString'] as String,
        notes: json['notes'] as String?,
      );
}
