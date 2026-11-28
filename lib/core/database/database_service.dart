import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../models/daily_task_model.dart';
import '../models/gs_chapter_model.dart';
import '../models/quote_models.dart';
import '../models/study_models.dart';
import '../models/timetable_models.dart';
import '../models/yt_vault_models.dart';
import '../storage/vault_sync_service.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._internal();

  DatabaseService._internal();

  Database? _db;
  bool _initialized = false;

  Database get db {
    if (_db == null) {
      throw StateError('DatabaseService has not been initialized. Call initialize() first.');
    }
    return _db!;
  }

  Future<void> initialize() async {
    if (_initialized) return;

    final appDocDir = await getApplicationDocumentsDirectory();
    final dbDir = Directory(p.join(appDocDir.path, 'databases'));
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }

    final dbPath = p.join(dbDir.path, 'focus_vault.sqlite');
    _db = sqlite3.open(dbPath);

    _createTables();
    await _seedDefaultsIfEmpty();

    _initialized = true;

    // Check zero-click restore if empty
    await VaultSyncService.instance.checkAndRestoreIfEmpty();
  }

  void _createTables() {
    db.execute('''
      CREATE TABLE IF NOT EXISTS subjects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        colorHex TEXT NOT NULL,
        isPreset INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS study_sessions (
        id TEXT PRIMARY KEY,
        subjectId TEXT NOT NULL,
        gsChapterId TEXT,
        mode TEXT NOT NULL,
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL,
        durationSeconds INTEGER NOT NULL,
        dateString TEXT NOT NULL,
        notes TEXT
      );

      CREATE TABLE IF NOT EXISTS gs_chapters (
        id TEXT PRIMARY KEY,
        paper TEXT NOT NULL,
        chapterNumber INTEGER NOT NULL,
        title TEXT NOT NULL,
        subtopics TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'notStarted',
        revisionCount INTEGER NOT NULL DEFAULT 0,
        totalStudyMinutes INTEGER NOT NULL DEFAULT 0,
        lastRevisedDate TEXT,
        sourceNotes TEXT
      );

      CREATE TABLE IF NOT EXISTS daily_tasks (
        id TEXT PRIMARY KEY,
        dateString TEXT NOT NULL,
        title TEXT NOT NULL,
        isCompleted INTEGER NOT NULL DEFAULT 0,
        priority TEXT NOT NULL DEFAULT 'Medium',
        subjectTag TEXT,
        estimatedMinutes INTEGER,
        completedAt TEXT,
        createdAt TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS timetable_templates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 0
      );

      CREATE TABLE IF NOT EXISTS timetable_slots (
        id TEXT PRIMARY KEY,
        templateId TEXT NOT NULL,
        startTime TEXT NOT NULL,
        endTime TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Study',
        sortOrder INTEGER NOT NULL DEFAULT 0
      );

      CREATE TABLE IF NOT EXISTS playlists (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        createdAt TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS playlist_videos (
        id TEXT PRIMARY KEY,
        playlistId TEXT NOT NULL,
        youtubeVideoId TEXT NOT NULL,
        title TEXT NOT NULL,
        thumbnailUrl TEXT NOT NULL,
        channelTitle TEXT,
        durationSeconds INTEGER NOT NULL DEFAULT 0,
        lastPositionSeconds INTEGER NOT NULL DEFAULT 0,
        isWatched INTEGER NOT NULL DEFAULT 0,
        addedAt TEXT NOT NULL,
        watchedAt TEXT
      );

      CREATE TABLE IF NOT EXISTS quote_rotation (
        id TEXT PRIMARY KEY,
        lastUpdatedHourEpoch INTEGER NOT NULL,
        currentQuoteIndex INTEGER NOT NULL,
        shuffledQueueJson TEXT NOT NULL
      );
    ''');
  }

  Future<void> _seedDefaultsIfEmpty() async {
    // 1. Seed Subjects
    final subCount = db.select('SELECT COUNT(*) as count FROM subjects').first['count'] as int;
    if (subCount == 0) {
      final presets = [
        SubjectModel(
          id: 'sub_upsc_ca',
          name: 'UPSC - Current Affairs (PW OnlyIAS)',
          colorHex: '#FF9800',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
        SubjectModel(
          id: 'sub_upsc_gs',
          name: 'UPSC - GS Static & NCERTs',
          colorHex: '#4CAF50',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
        SubjectModel(
          id: 'sub_gate_math',
          name: 'GATE - Engineering Math & Core',
          colorHex: '#2196F3',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
        SubjectModel(
          id: 'sub_aiml',
          name: 'AI/ML Coding & Projects',
          colorHex: '#9C27B0',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
        SubjectModel(
          id: 'sub_drait',
          name: 'Dr. AIT College Revision',
          colorHex: '#00BCD4',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
        SubjectModel(
          id: 'sub_yt_appu',
          name: 'YouTube Content (Scroll with Appu07)',
          colorHex: '#E91E63',
          isPreset: true,
          createdAt: DateTime.now(),
        ),
      ];

      for (final s in presets) {
        db.prepare('''
          INSERT INTO subjects (id, name, colorHex, isPreset, createdAt)
          VALUES (?, ?, ?, ?, ?)
        ''').execute([s.id, s.name, s.colorHex, s.isPreset ? 1 : 0, s.createdAt.toIso8601String()]);
      }
    }

    // 2. Seed GS Syllabus
    final chapterCount = db.select('SELECT COUNT(*) as count FROM gs_chapters').first['count'] as int;
    if (chapterCount == 0) {
      try {
        final syllabusJsonStr = await rootBundle.loadString('assets/data/upsc_gs_syllabus.json');
        final List<dynamic> list = jsonDecode(syllabusJsonStr);
        for (final item in list) {
          final c = GsChapterModel.fromJson(item as Map<String, dynamic>);
          db.prepare('''
            INSERT INTO gs_chapters (id, paper, chapterNumber, title, subtopics, status, revisionCount, totalStudyMinutes, lastRevisedDate, sourceNotes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            c.id,
            c.paper,
            c.chapterNumber,
            c.title,
            c.subtopics,
            c.status,
            c.revisionCount,
            c.totalStudyMinutes,
            c.lastRevisedDate?.toIso8601String(),
            c.sourceNotes,
          ]);
        }
      } catch (e) {
        // Fallback or handle error
      }
    }

    // 3. Seed Timetable Templates ("Dr. AIT Weekday")
    final templateCount = db.select('SELECT COUNT(*) as count FROM timetable_templates').first['count'] as int;
    if (templateCount == 0) {
      const templateId = 'template_drait_weekday';
      db.prepare('''
        INSERT INTO timetable_templates (id, name, isActive)
        VALUES (?, ?, 1)
      ''').execute([templateId, 'Dr. AIT Weekday']);

      final slots = [
        {'start': '06:30', 'end': '07:30', 'title': 'Morning Current Affairs / NCERTs', 'cat': 'Study', 'sort': 1},
        {'start': '07:30', 'end': '09:00', 'title': 'Fresh Up & Commute to Dr. AIT', 'cat': 'Commute', 'sort': 2},
        {'start': '09:00', 'end': '15:30', 'title': 'Dr. AIT College Classes & Labs', 'cat': 'College', 'sort': 3},
        {'start': '15:30', 'end': '16:15', 'title': 'Commute Home', 'cat': 'Commute', 'sort': 4},
        {'start': '16:15', 'end': '17:45', 'title': 'YouTube Clipping Block (3 Clips)', 'cat': 'Content', 'sort': 5},
        {'start': '17:45', 'end': '18:15', 'title': 'Snacks & Decompress', 'cat': 'Break', 'sort': 6},
        {'start': '18:15', 'end': '20:25', 'title': 'Engineering + GATE Math + AI/ML Coding', 'cat': 'Study', 'sort': 7},
        {'start': '20:25', 'end': '21:30', 'title': 'Dinner & Walk', 'cat': 'Break', 'sort': 8},
        {'start': '21:30', 'end': '23:00', 'title': 'UPSC Static / GS Chapter Study', 'cat': 'Study', 'sort': 9},
        {'start': '23:00', 'end': '23:30', 'title': 'Wind Down & Sleep Prep', 'cat': 'Rest', 'sort': 10},
      ];

      for (final slot in slots) {
        db.prepare('''
          INSERT INTO timetable_slots (id, templateId, startTime, endTime, title, category, sortOrder)
          VALUES (?, ?, ?, ?, ?, ?, ?)
        ''').execute([
          const Uuid().v4(),
          templateId,
          slot['start'],
          slot['end'],
          slot['title'],
          slot['cat'],
          slot['sort'],
        ]);
      }

      // Also create empty Weekend Deep Study & Semester Exam Mode templates
      db.prepare('INSERT INTO timetable_templates (id, name, isActive) VALUES (?, ?, 0)')
        .execute(['template_weekend_study', 'Weekend Deep Study']);
      db.prepare('INSERT INTO timetable_templates (id, name, isActive) VALUES (?, ?, 0)')
        .execute(['template_semester_exam', 'Semester Exam Mode']);
    }

    // 4. Seed default study playlists
    final playlistCount = db.select('SELECT COUNT(*) as count FROM playlists').first['count'] as int;
    if (playlistCount == 0) {
      final nowStr = DateTime.now().toIso8601String();
      db.prepare('INSERT INTO playlists (id, title, createdAt) VALUES (?, ?, ?)')
        .execute(['pl_upsc_ca', 'PW OnlyIAS Weekly Current Affairs', nowStr]);
      db.prepare('INSERT INTO playlists (id, title, createdAt) VALUES (?, ?, ?)')
        .execute(['pl_gate_math', 'GATE Engineering Math & Core', nowStr]);
    }
  }

  // ---------------------------------------------------------
  // SUBJECTS CRUD
  // ---------------------------------------------------------
  List<SubjectModel> getAllSubjects() {
    final rs = db.select('SELECT * FROM subjects ORDER BY isPreset DESC, name ASC');
    return rs.map((row) => SubjectModel(
      id: row['id'] as String,
      name: row['name'] as String,
      colorHex: row['colorHex'] as String,
      isPreset: (row['isPreset'] as int) == 1,
      createdAt: DateTime.parse(row['createdAt'] as String),
    )).toList();
  }

  void addSubject(SubjectModel s) {
    db.prepare('''
      INSERT INTO subjects (id, name, colorHex, isPreset, createdAt)
      VALUES (?, ?, ?, ?, ?)
    ''').execute([s.id, s.name, s.colorHex, s.isPreset ? 1 : 0, s.createdAt.toIso8601String()]);
    VaultSyncService.instance.scheduleBackup();
  }

  void updateSubject(SubjectModel s) {
    db.prepare('''
      UPDATE subjects SET name = ?, colorHex = ? WHERE id = ?
    ''').execute([s.name, s.colorHex, s.id]);
    VaultSyncService.instance.scheduleBackup();
  }

  void deleteSubject(String id) {
    db.prepare('DELETE FROM subjects WHERE id = ? AND isPreset = 0').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // STUDY SESSIONS CRUD
  // ---------------------------------------------------------
  List<StudySessionModel> getAllSessions() {
    final rs = db.select('SELECT * FROM study_sessions ORDER BY startTime DESC');
    return rs.map((row) => StudySessionModel(
      id: row['id'] as String,
      subjectId: row['subjectId'] as String,
      gsChapterId: row['gsChapterId'] as String?,
      mode: row['mode'] as String,
      startTime: DateTime.parse(row['startTime'] as String),
      endTime: DateTime.parse(row['endTime'] as String),
      durationSeconds: row['durationSeconds'] as int,
      dateString: row['dateString'] as String,
      notes: row['notes'] as String?,
    )).toList();
  }

  List<StudySessionModel> getSessionsForDate(String dateString) {
    final rs = db.select('SELECT * FROM study_sessions WHERE dateString = ? ORDER BY startTime DESC', [dateString]);
    return rs.map((row) => StudySessionModel(
      id: row['id'] as String,
      subjectId: row['subjectId'] as String,
      gsChapterId: row['gsChapterId'] as String?,
      mode: row['mode'] as String,
      startTime: DateTime.parse(row['startTime'] as String),
      endTime: DateTime.parse(row['endTime'] as String),
      durationSeconds: row['durationSeconds'] as int,
      dateString: row['dateString'] as String,
      notes: row['notes'] as String?,
    )).toList();
  }

  void saveSession(StudySessionModel s) {
    db.prepare('''
      INSERT INTO study_sessions (id, subjectId, gsChapterId, mode, startTime, endTime, durationSeconds, dateString, notes)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''').execute([
      s.id,
      s.subjectId,
      s.gsChapterId,
      s.mode,
      s.startTime.toIso8601String(),
      s.endTime.toIso8601String(),
      s.durationSeconds,
      s.dateString,
      s.notes,
    ]);

    // If session is linked to a GS chapter, update chapter minutes and last revised date
    if (s.gsChapterId != null && s.gsChapterId!.isNotEmpty) {
      final additionalMinutes = (s.durationSeconds / 60).round();
      db.prepare('''
        UPDATE gs_chapters
        SET totalStudyMinutes = totalStudyMinutes + ?,
            lastRevisedDate = ?
        WHERE id = ?
      ''').execute([additionalMinutes, s.endTime.toIso8601String(), s.gsChapterId]);
    }

    VaultSyncService.instance.scheduleBackup();
  }

  void deleteSession(String id) {
    db.prepare('DELETE FROM study_sessions WHERE id = ?').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // GS CHAPTERS CRUD
  // ---------------------------------------------------------
  List<GsChapterModel> getAllGsChapters() {
    final rs = db.select('SELECT * FROM gs_chapters ORDER BY paper ASC, chapterNumber ASC');
    return rs.map((row) => GsChapterModel(
      id: row['id'] as String,
      paper: row['paper'] as String,
      chapterNumber: row['chapterNumber'] as int,
      title: row['title'] as String,
      subtopics: row['subtopics'] as String,
      status: row['status'] as String,
      revisionCount: row['revisionCount'] as int,
      totalStudyMinutes: row['totalStudyMinutes'] as int,
      lastRevisedDate: row['lastRevisedDate'] != null ? DateTime.parse(row['lastRevisedDate'] as String) : null,
      sourceNotes: row['sourceNotes'] as String?,
    )).toList();
  }

  GsChapterModel? getGsChapterById(String id) {
    final rs = db.select('SELECT * FROM gs_chapters WHERE id = ?', [id]);
    if (rs.isEmpty) return null;
    final row = rs.first;
    return GsChapterModel(
      id: row['id'] as String,
      paper: row['paper'] as String,
      chapterNumber: row['chapterNumber'] as int,
      title: row['title'] as String,
      subtopics: row['subtopics'] as String,
      status: row['status'] as String,
      revisionCount: row['revisionCount'] as int,
      totalStudyMinutes: row['totalStudyMinutes'] as int,
      lastRevisedDate: row['lastRevisedDate'] != null ? DateTime.parse(row['lastRevisedDate'] as String) : null,
      sourceNotes: row['sourceNotes'] as String?,
    );
  }

  void updateGsChapter(GsChapterModel c) {
    db.prepare('''
      UPDATE gs_chapters
      SET status = ?, revisionCount = ?, totalStudyMinutes = ?, lastRevisedDate = ?, sourceNotes = ?
      WHERE id = ?
    ''').execute([
      c.status,
      c.revisionCount,
      c.totalStudyMinutes,
      c.lastRevisedDate?.toIso8601String(),
      c.sourceNotes,
      c.id,
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // DAILY TASKS CRUD
  // ---------------------------------------------------------
  List<DailyTaskModel> getTasksForDate(String dateString) {
    final rs = db.select('SELECT * FROM daily_tasks WHERE dateString = ? ORDER BY createdAt ASC', [dateString]);
    return rs.map((row) => DailyTaskModel(
      id: row['id'] as String,
      dateString: row['dateString'] as String,
      title: row['title'] as String,
      isCompleted: (row['isCompleted'] as int) == 1,
      priority: row['priority'] as String,
      subjectTag: row['subjectTag'] as String?,
      estimatedMinutes: row['estimatedMinutes'] as int?,
      completedAt: row['completedAt'] != null ? DateTime.parse(row['completedAt'] as String) : null,
      createdAt: DateTime.parse(row['createdAt'] as String),
    )).toList();
  }

  void addTask(DailyTaskModel t) {
    db.prepare('''
      INSERT INTO daily_tasks (id, dateString, title, isCompleted, priority, subjectTag, estimatedMinutes, completedAt, createdAt)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''').execute([
      t.id,
      t.dateString,
      t.title,
      t.isCompleted ? 1 : 0,
      t.priority,
      t.subjectTag,
      t.estimatedMinutes,
      t.completedAt?.toIso8601String(),
      t.createdAt.toIso8601String(),
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  void updateTask(DailyTaskModel t) {
    db.prepare('''
      UPDATE daily_tasks
      SET title = ?, isCompleted = ?, priority = ?, subjectTag = ?, estimatedMinutes = ?, completedAt = ?
      WHERE id = ?
    ''').execute([
      t.title,
      t.isCompleted ? 1 : 0,
      t.priority,
      t.subjectTag,
      t.estimatedMinutes,
      t.completedAt?.toIso8601String(),
      t.id,
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  void deleteTask(String id) {
    db.prepare('DELETE FROM daily_tasks WHERE id = ?').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  int carryForwardIncompleteTasks(String fromDate, String toDate) {
    final incomplete = db.select(
      'SELECT * FROM daily_tasks WHERE dateString = ? AND isCompleted = 0',
      [fromDate],
    );

    int carriedCount = 0;
    for (final row in incomplete) {
      final newId = const Uuid().v4();
      db.prepare('''
        INSERT INTO daily_tasks (id, dateString, title, isCompleted, priority, subjectTag, estimatedMinutes, completedAt, createdAt)
        VALUES (?, ?, ?, 0, ?, ?, ?, NULL, ?)
      ''').execute([
        newId,
        toDate,
        row['title'],
        row['priority'],
        row['subjectTag'],
        row['estimatedMinutes'],
        DateTime.now().toIso8601String(),
      ]);
      carriedCount++;
    }

    if (carriedCount > 0) {
      VaultSyncService.instance.scheduleBackup();
    }
    return carriedCount;
  }

  // ---------------------------------------------------------
  // TIMETABLE CRUD
  // ---------------------------------------------------------
  List<TimetableTemplateModel> getTimetableTemplates() {
    final rs = db.select('SELECT * FROM timetable_templates ORDER BY name ASC');
    return rs.map((row) => TimetableTemplateModel(
      id: row['id'] as String,
      name: row['name'] as String,
      isActive: (row['isActive'] as int) == 1,
    )).toList();
  }

  TimetableTemplateModel? getActiveTimetableTemplate() {
    final rs = db.select('SELECT * FROM timetable_templates WHERE isActive = 1 LIMIT 1');
    if (rs.isEmpty) return null;
    final row = rs.first;
    return TimetableTemplateModel(
      id: row['id'] as String,
      name: row['name'] as String,
      isActive: true,
    );
  }

  void setActiveTimetableTemplate(String templateId) {
    db.execute('UPDATE timetable_templates SET isActive = 0');
    db.prepare('UPDATE timetable_templates SET isActive = 1 WHERE id = ?').execute([templateId]);
    VaultSyncService.instance.scheduleBackup();
  }

  List<TimetableSlotModel> getSlotsForTemplate(String templateId) {
    final rs = db.select(
      'SELECT * FROM timetable_slots WHERE templateId = ? ORDER BY sortOrder ASC, startTime ASC',
      [templateId],
    );
    return rs.map((row) => TimetableSlotModel(
      id: row['id'] as String,
      templateId: row['templateId'] as String,
      startTime: row['startTime'] as String,
      endTime: row['endTime'] as String,
      title: row['title'] as String,
      category: row['category'] as String,
      sortOrder: row['sortOrder'] as int,
    )).toList();
  }

  void addTimetableTemplate(String name) {
    final id = const Uuid().v4();
    db.prepare('INSERT INTO timetable_templates (id, name, isActive) VALUES (?, ?, 0)')
      .execute([id, name]);
    VaultSyncService.instance.scheduleBackup();
  }

  void saveTimetableSlot(TimetableSlotModel slot) {
    db.prepare('''
      INSERT OR REPLACE INTO timetable_slots (id, templateId, startTime, endTime, title, category, sortOrder)
      VALUES (?, ?, ?, ?, ?, ?, ?)
    ''').execute([
      slot.id,
      slot.templateId,
      slot.startTime,
      slot.endTime,
      slot.title,
      slot.category,
      slot.sortOrder,
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  void deleteTimetableSlot(String id) {
    db.prepare('DELETE FROM timetable_slots WHERE id = ?').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // PLAYLISTS & VIDEOS CRUD
  // ---------------------------------------------------------
  List<PlaylistModel> getAllPlaylists() {
    final rs = db.select('SELECT * FROM playlists ORDER BY createdAt ASC');
    return rs.map((row) => PlaylistModel(
      id: row['id'] as String,
      title: row['title'] as String,
      createdAt: DateTime.parse(row['createdAt'] as String),
    )).toList();
  }

  void addPlaylist(String title) {
    final id = const Uuid().v4();
    db.prepare('INSERT INTO playlists (id, title, createdAt) VALUES (?, ?, ?)')
      .execute([id, title, DateTime.now().toIso8601String()]);
    VaultSyncService.instance.scheduleBackup();
  }

  void deletePlaylist(String id) {
    db.prepare('DELETE FROM playlist_videos WHERE playlistId = ?').execute([id]);
    db.prepare('DELETE FROM playlists WHERE id = ?').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  List<PlaylistVideoModel> getVideosForPlaylist(String playlistId) {
    final rs = db.select(
      'SELECT * FROM playlist_videos WHERE playlistId = ? ORDER BY addedAt DESC',
      [playlistId],
    );
    return rs.map((row) => PlaylistVideoModel(
      id: row['id'] as String,
      playlistId: row['playlistId'] as String,
      youtubeVideoId: row['youtubeVideoId'] as String,
      title: row['title'] as String,
      thumbnailUrl: row['thumbnailUrl'] as String,
      channelTitle: row['channelTitle'] as String?,
      durationSeconds: row['durationSeconds'] as int,
      lastPositionSeconds: row['lastPositionSeconds'] as int,
      isWatched: (row['isWatched'] as int) == 1,
      addedAt: DateTime.parse(row['addedAt'] as String),
      watchedAt: row['watchedAt'] != null ? DateTime.parse(row['watchedAt'] as String) : null,
    )).toList();
  }

  void addVideoToPlaylist(PlaylistVideoModel v) {
    db.prepare('''
      INSERT INTO playlist_videos (id, playlistId, youtubeVideoId, title, thumbnailUrl, channelTitle, durationSeconds, lastPositionSeconds, isWatched, addedAt, watchedAt)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''').execute([
      v.id,
      v.playlistId,
      v.youtubeVideoId,
      v.title,
      v.thumbnailUrl,
      v.channelTitle,
      v.durationSeconds,
      v.lastPositionSeconds,
      v.isWatched ? 1 : 0,
      v.addedAt.toIso8601String(),
      v.watchedAt?.toIso8601String(),
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  void updateVideoProgress(String id, int positionSeconds, {bool? markWatched}) {
    if (markWatched != null) {
      db.prepare('''
        UPDATE playlist_videos
        SET lastPositionSeconds = ?, isWatched = ?, watchedAt = ?
        WHERE id = ?
      ''').execute([
        positionSeconds,
        markWatched ? 1 : 0,
        markWatched ? DateTime.now().toIso8601String() : null,
        id,
      ]);
    } else {
      db.prepare('''
        UPDATE playlist_videos
        SET lastPositionSeconds = ?
        WHERE id = ?
      ''').execute([positionSeconds, id]);
    }
    VaultSyncService.instance.scheduleBackup();
  }

  void toggleVideoWatched(String id, bool isWatched) {
    db.prepare('''
      UPDATE playlist_videos
      SET isWatched = ?, watchedAt = ?
      WHERE id = ?
    ''').execute([
      isWatched ? 1 : 0,
      isWatched ? DateTime.now().toIso8601String() : null,
      id,
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  void deleteVideo(String id) {
    db.prepare('DELETE FROM playlist_videos WHERE id = ?').execute([id]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // QUOTE ROTATION STATE
  // ---------------------------------------------------------
  QuoteRotationState? getQuoteRotationState() {
    final rs = db.select('SELECT * FROM quote_rotation WHERE id = ?', ['singleton']);
    if (rs.isEmpty) return null;
    final row = rs.first;
    final List<dynamic> queue = jsonDecode(row['shuffledQueueJson'] as String);
    return QuoteRotationState(
      lastUpdatedHourEpoch: row['lastUpdatedHourEpoch'] as int,
      currentQuoteIndex: row['currentQuoteIndex'] as int,
      shuffledQueue: queue.map((e) => e as int).toList(),
    );
  }

  void saveQuoteRotationState(QuoteRotationState state) {
    db.prepare('''
      INSERT OR REPLACE INTO quote_rotation (id, lastUpdatedHourEpoch, currentQuoteIndex, shuffledQueueJson)
      VALUES (?, ?, ?, ?)
    ''').execute([
      'singleton',
      state.lastUpdatedHourEpoch,
      state.currentQuoteIndex,
      jsonEncode(state.shuffledQueue),
    ]);
    VaultSyncService.instance.scheduleBackup();
  }

  // ---------------------------------------------------------
  // FULL VAULT EXPORT / IMPORT (UNINSTALL-PROOF ENGINE)
  // ---------------------------------------------------------
  bool isDatabaseEmpty() {
    final sessionCount = db.select('SELECT COUNT(*) as count FROM study_sessions').first['count'] as int;
    final taskCount = db.select('SELECT COUNT(*) as count FROM daily_tasks').first['count'] as int;
    return sessionCount == 0 && taskCount == 0;
  }

  Map<String, dynamic> exportFullDatabaseToJson() {
    return {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'subjects': db.select('SELECT * FROM subjects').map((r) => Map<String, dynamic>.from(r)).toList(),
      'study_sessions': db.select('SELECT * FROM study_sessions').map((r) => Map<String, dynamic>.from(r)).toList(),
      'gs_chapters': db.select('SELECT * FROM gs_chapters').map((r) => Map<String, dynamic>.from(r)).toList(),
      'daily_tasks': db.select('SELECT * FROM daily_tasks').map((r) => Map<String, dynamic>.from(r)).toList(),
      'timetable_templates': db.select('SELECT * FROM timetable_templates').map((r) => Map<String, dynamic>.from(r)).toList(),
      'timetable_slots': db.select('SELECT * FROM timetable_slots').map((r) => Map<String, dynamic>.from(r)).toList(),
      'playlists': db.select('SELECT * FROM playlists').map((r) => Map<String, dynamic>.from(r)).toList(),
      'playlist_videos': db.select('SELECT * FROM playlist_videos').map((r) => Map<String, dynamic>.from(r)).toList(),
      'quote_rotation': db.select('SELECT * FROM quote_rotation').map((r) => Map<String, dynamic>.from(r)).toList(),
    };
  }

  void importFullDatabaseFromJson(Map<String, dynamic> data) {
    db.execute('BEGIN TRANSACTION;');
    try {
      if (data.containsKey('subjects')) {
        db.execute('DELETE FROM subjects;');
        final list = data['subjects'] as List;
        for (final item in list) {
          db.prepare('INSERT INTO subjects (id, name, colorHex, isPreset, createdAt) VALUES (?, ?, ?, ?, ?)')
            .execute([item['id'], item['name'], item['colorHex'], item['isPreset'], item['createdAt']]);
        }
      }

      if (data.containsKey('study_sessions')) {
        db.execute('DELETE FROM study_sessions;');
        final list = data['study_sessions'] as List;
        for (final item in list) {
          db.prepare('''
            INSERT INTO study_sessions (id, subjectId, gsChapterId, mode, startTime, endTime, durationSeconds, dateString, notes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            item['id'], item['subjectId'], item['gsChapterId'], item['mode'],
            item['startTime'], item['endTime'], item['durationSeconds'], item['dateString'], item['notes'],
          ]);
        }
      }

      if (data.containsKey('gs_chapters')) {
        db.execute('DELETE FROM gs_chapters;');
        final list = data['gs_chapters'] as List;
        for (final item in list) {
          db.prepare('''
            INSERT INTO gs_chapters (id, paper, chapterNumber, title, subtopics, status, revisionCount, totalStudyMinutes, lastRevisedDate, sourceNotes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            item['id'], item['paper'], item['chapterNumber'], item['title'], item['subtopics'],
            item['status'], item['revisionCount'], item['totalStudyMinutes'], item['lastRevisedDate'], item['sourceNotes'],
          ]);
        }
      }

      if (data.containsKey('daily_tasks')) {
        db.execute('DELETE FROM daily_tasks;');
        final list = data['daily_tasks'] as List;
        for (final item in list) {
          db.prepare('''
            INSERT INTO daily_tasks (id, dateString, title, isCompleted, priority, subjectTag, estimatedMinutes, completedAt, createdAt)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            item['id'], item['dateString'], item['title'], item['isCompleted'], item['priority'],
            item['subjectTag'], item['estimatedMinutes'], item['completedAt'], item['createdAt'],
          ]);
        }
      }

      if (data.containsKey('timetable_templates')) {
        db.execute('DELETE FROM timetable_templates;');
        final list = data['timetable_templates'] as List;
        for (final item in list) {
          db.prepare('INSERT INTO timetable_templates (id, name, isActive) VALUES (?, ?, ?)')
            .execute([item['id'], item['name'], item['isActive']]);
        }
      }

      if (data.containsKey('timetable_slots')) {
        db.execute('DELETE FROM timetable_slots;');
        final list = data['timetable_slots'] as List;
        for (final item in list) {
          db.prepare('''
            INSERT INTO timetable_slots (id, templateId, startTime, endTime, title, category, sortOrder)
            VALUES (?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            item['id'], item['templateId'], item['startTime'], item['endTime'],
            item['title'], item['category'], item['sortOrder'],
          ]);
        }
      }

      if (data.containsKey('playlists')) {
        db.execute('DELETE FROM playlists;');
        final list = data['playlists'] as List;
        for (final item in list) {
          db.prepare('INSERT INTO playlists (id, title, createdAt) VALUES (?, ?, ?)')
            .execute([item['id'], item['title'], item['createdAt']]);
        }
      }

      if (data.containsKey('playlist_videos')) {
        db.execute('DELETE FROM playlist_videos;');
        final list = data['playlist_videos'] as List;
        for (final item in list) {
          db.prepare('''
            INSERT INTO playlist_videos (id, playlistId, youtubeVideoId, title, thumbnailUrl, channelTitle, durationSeconds, lastPositionSeconds, isWatched, addedAt, watchedAt)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''').execute([
            item['id'], item['playlistId'], item['youtubeVideoId'], item['title'], item['thumbnailUrl'],
            item['channelTitle'], item['durationSeconds'], item['lastPositionSeconds'], item['isWatched'],
            item['addedAt'], item['watchedAt'],
          ]);
        }
      }

      if (data.containsKey('quote_rotation')) {
        db.execute('DELETE FROM quote_rotation;');
        final list = data['quote_rotation'] as List;
        for (final item in list) {
          db.prepare('INSERT INTO quote_rotation (id, lastUpdatedHourEpoch, currentQuoteIndex, shuffledQueueJson) VALUES (?, ?, ?, ?)')
            .execute([item['id'], item['lastUpdatedHourEpoch'], item['currentQuoteIndex'], item['shuffledQueueJson']]);
        }
      }

      db.execute('COMMIT;');
    } catch (e) {
      db.execute('ROLLBACK;');
      rethrow;
    }
  }
}
