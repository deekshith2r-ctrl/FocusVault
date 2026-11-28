class GsChapterModel {
  final String id;
  final String paper; // 'GS-1' | 'GS-2' | 'GS-3' | 'GS-4'
  final int chapterNumber;
  final String title;
  final String subtopics;
  final String status; // 'notStarted' | 'ncertDone' | 'standardDone' | 'mastered'
  final int revisionCount;
  final int totalStudyMinutes;
  final DateTime? lastRevisedDate;
  final String? sourceNotes;

  const GsChapterModel({
    required this.id,
    required this.paper,
    required this.chapterNumber,
    required this.title,
    required this.subtopics,
    this.status = 'notStarted',
    this.revisionCount = 0,
    this.totalStudyMinutes = 0,
    this.lastRevisedDate,
    this.sourceNotes,
  });

  double get completionPercentage {
    switch (status) {
      case 'mastered':
        return 1.0;
      case 'standardDone':
        return 0.60;
      case 'ncertDone':
        return 0.25;
      case 'notStarted':
      default:
        return 0.0;
    }
  }

  String get statusDisplay {
    switch (status) {
      case 'mastered':
        return 'Mastered (100%)';
      case 'standardDone':
        return 'Standard Books Done (60%)';
      case 'ncertDone':
        return 'NCERT Done (25%)';
      case 'notStarted':
      default:
        return 'Not Started (0%)';
    }
  }

  GsChapterModel copyWith({
    String? id,
    String? paper,
    int? chapterNumber,
    String? title,
    String? subtopics,
    String? status,
    int? revisionCount,
    int? totalStudyMinutes,
    DateTime? lastRevisedDate,
    String? sourceNotes,
  }) {
    return GsChapterModel(
      id: id ?? this.id,
      paper: paper ?? this.paper,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      title: title ?? this.title,
      subtopics: subtopics ?? this.subtopics,
      status: status ?? this.status,
      revisionCount: revisionCount ?? this.revisionCount,
      totalStudyMinutes: totalStudyMinutes ?? this.totalStudyMinutes,
      lastRevisedDate: lastRevisedDate ?? this.lastRevisedDate,
      sourceNotes: sourceNotes ?? this.sourceNotes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'paper': paper,
        'chapterNumber': chapterNumber,
        'title': title,
        'subtopics': subtopics,
        'status': status,
        'revisionCount': revisionCount,
        'totalStudyMinutes': totalStudyMinutes,
        'lastRevisedDate': lastRevisedDate?.toIso8601String(),
        'sourceNotes': sourceNotes,
      };

  factory GsChapterModel.fromJson(Map<String, dynamic> json) => GsChapterModel(
        id: json['id'] as String,
        paper: json['paper'] as String,
        chapterNumber: json['chapterNumber'] as int? ?? 1,
        title: json['title'] as String,
        subtopics: json['subtopics'] as String? ?? '',
        status: json['status'] as String? ?? 'notStarted',
        revisionCount: json['revisionCount'] as int? ?? 0,
        totalStudyMinutes: json['totalStudyMinutes'] as int? ?? 0,
        lastRevisedDate: json['lastRevisedDate'] != null
            ? DateTime.tryParse(json['lastRevisedDate'] as String)
            : null,
        sourceNotes: json['sourceNotes'] as String?,
      );
}
