import 'package:drift/drift.dart';

@DataClassName('SubjectData')
class SubjectsTable extends Table {
  @override
  String get tableName => 'subjects';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get colorHex => text()();
  BoolColumn get isPreset => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StudySessionData')
class StudySessionsTable extends Table {
  @override
  String get tableName => 'study_sessions';

  TextColumn get id => text()();
  TextColumn get subjectId => text()();
  TextColumn get gsChapterId => text().nullable()();
  TextColumn get mode => text()(); // 'pomodoro' | 'stopwatch'
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  IntColumn get durationSeconds => integer()();
  TextColumn get dateString => text()(); // 'YYYY-MM-DD'
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('GsChapterData')
class GsChaptersTable extends Table {
  @override
  String get tableName => 'gs_chapters';

  TextColumn get id => text()();
  TextColumn get paper => text()(); // 'GS-1' | 'GS-2' | 'GS-3' | 'GS-4'
  IntColumn get chapterNumber => integer()();
  TextColumn get title => text()();
  TextColumn get subtopics => text()();
  TextColumn get status => text().withDefault(const Constant('notStarted'))();
  IntColumn get revisionCount => integer().withDefault(const Constant(0))();
  IntColumn get totalStudyMinutes => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastRevisedDate => dateTime().nullable()();
  TextColumn get sourceNotes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DailyTaskData')
class DailyTasksTable extends Table {
  @override
  String get tableName => 'daily_tasks';

  TextColumn get id => text()();
  TextColumn get dateString => text()();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  TextColumn get priority => text().withDefault(const Constant('Medium'))();
  TextColumn get subjectTag => text().nullable()();
  IntColumn get estimatedMinutes => integer().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TimetableTemplateData')
class TimetableTemplatesTable extends Table {
  @override
  String get tableName => 'timetable_templates';

  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TimetableSlotData')
class TimetableSlotsTable extends Table {
  @override
  String get tableName => 'timetable_slots';

  TextColumn get id => text()();
  TextColumn get templateId => text()();
  TextColumn get startTime => text()();
  TextColumn get endTime => text()();
  TextColumn get title => text()();
  TextColumn get category => text().withDefault(const Constant('Study'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PlaylistData')
class PlaylistsTable extends Table {
  @override
  String get tableName => 'playlists';

  TextColumn get id => text()();
  TextColumn get title => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PlaylistVideoData')
class PlaylistVideosTable extends Table {
  @override
  String get tableName => 'playlist_videos';

  TextColumn get id => text()();
  TextColumn get playlistId => text()();
  TextColumn get youtubeVideoId => text()();
  TextColumn get title => text()();
  TextColumn get thumbnailUrl => text()();
  TextColumn get channelTitle => text().nullable()();
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();
  IntColumn get lastPositionSeconds => integer().withDefault(const Constant(0))();
  BoolColumn get isWatched => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get watchedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('QuoteRotationData')
class QuoteRotationTable extends Table {
  @override
  String get tableName => 'quote_rotation';

  TextColumn get id => text()();
  IntColumn get lastUpdatedHourEpoch => integer()();
  IntColumn get currentQuoteIndex => integer()();
  TextColumn get shuffledQueueJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}
