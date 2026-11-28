import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  SubjectsTable,
  StudySessionsTable,
  GsChaptersTable,
  DailyTasksTable,
  TimetableTemplatesTable,
  TimetableSlotsTable,
  PlaylistsTable,
  PlaylistVideosTable,
  QuoteRotationTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'focus_vault_db');
  }
}
