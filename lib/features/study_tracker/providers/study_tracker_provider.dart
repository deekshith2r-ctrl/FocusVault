import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/gs_chapter_model.dart';
import '../../../core/models/study_models.dart';

// State for Study Tracker
class StudyTimerState {
  final bool isRunning;
  final bool isPaused;
  final bool isBreak;
  final String mode; // 'pomodoro' | 'stopwatch'
  final String selectedSubjectId;
  final String? selectedGsChapterId;
  final int workDurationMinutes;
  final int breakDurationMinutes;
  final int remainingSeconds;
  final int elapsedSeconds;
  final DateTime? sessionStartTime;

  const StudyTimerState({
    required this.isRunning,
    required this.isPaused,
    required this.isBreak,
    required this.mode,
    required this.selectedSubjectId,
    this.selectedGsChapterId,
    required this.workDurationMinutes,
    required this.breakDurationMinutes,
    required this.remainingSeconds,
    required this.elapsedSeconds,
    this.sessionStartTime,
  });

  factory StudyTimerState.initial(String defaultSubjectId) {
    return StudyTimerState(
      isRunning: false,
      isPaused: false,
      isBreak: false,
      mode: 'pomodoro',
      selectedSubjectId: defaultSubjectId,
      selectedGsChapterId: null,
      workDurationMinutes: 50,
      breakDurationMinutes: 10,
      remainingSeconds: 50 * 60,
      elapsedSeconds: 0,
      sessionStartTime: null,
    );
  }

  StudyTimerState copyWith({
    bool? isRunning,
    bool? isPaused,
    bool? isBreak,
    String? mode,
    String? selectedSubjectId,
    String? selectedGsChapterId,
    bool clearGsChapter = false,
    int? workDurationMinutes,
    int? breakDurationMinutes,
    int? remainingSeconds,
    int? elapsedSeconds,
    DateTime? sessionStartTime,
  }) {
    return StudyTimerState(
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      isBreak: isBreak ?? this.isBreak,
      mode: mode ?? this.mode,
      selectedSubjectId: selectedSubjectId ?? this.selectedSubjectId,
      selectedGsChapterId:
          clearGsChapter ? null : (selectedGsChapterId ?? this.selectedGsChapterId),
      workDurationMinutes: workDurationMinutes ?? this.workDurationMinutes,
      breakDurationMinutes: breakDurationMinutes ?? this.breakDurationMinutes,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      sessionStartTime: sessionStartTime ?? this.sessionStartTime,
    );
  }
}

class StudyTimerNotifier extends StateNotifier<StudyTimerState> {
  final Ref ref;
  Timer? _ticker;

  StudyTimerNotifier(this.ref)
      : super(StudyTimerState.initial('sub_upsc_ca')) {
    // Pick first subject if available
    final subjects = DatabaseService.instance.getAllSubjects();
    if (subjects.isNotEmpty) {
      state = state.copyWith(selectedSubjectId: subjects.first.id);
    }
  }

  void selectSubject(String subjectId) {
    state = state.copyWith(
      selectedSubjectId: subjectId,
      clearGsChapter: true,
    );
  }

  void selectGsChapter(String? chapterId) {
    state = state.copyWith(selectedGsChapterId: chapterId);
  }

  void setMode(String mode) {
    pause();
    if (mode == 'stopwatch') {
      state = state.copyWith(
        mode: 'stopwatch',
        elapsedSeconds: 0,
        remainingSeconds: 0,
        isRunning: false,
        isPaused: false,
      );
    } else {
      state = state.copyWith(
        mode: 'pomodoro',
        remainingSeconds: state.workDurationMinutes * 60,
        elapsedSeconds: 0,
        isRunning: false,
        isPaused: false,
        isBreak: false,
      );
    }
  }

  void setPreset(int workMinutes, int breakMinutes) {
    if (state.isRunning) return;
    state = state.copyWith(
      mode: 'pomodoro',
      workDurationMinutes: workMinutes,
      breakDurationMinutes: breakMinutes,
      remainingSeconds: workMinutes * 60,
      elapsedSeconds: 0,
      isBreak: false,
      isPaused: false,
    );
  }

  void start() {
    if (state.isRunning && !state.isPaused) return;

    final now = DateTime.now();
    state = state.copyWith(
      isRunning: true,
      isPaused: false,
      sessionStartTime: state.sessionStartTime ?? now,
    );

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.mode == 'stopwatch') {
        state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
      } else {
        // Pomodoro
        if (state.remainingSeconds > 0) {
          state = state.copyWith(
            remainingSeconds: state.remainingSeconds - 1,
            elapsedSeconds: state.elapsedSeconds + 1,
          );
        } else {
          // Timer finished
          _handlePomodoroFinished();
        }
      }
    });
  }

  void pause() {
    _ticker?.cancel();
    state = state.copyWith(isPaused: true);
  }

  void resume() {
    start();
  }

  void reset() {
    _ticker?.cancel();
    state = state.copyWith(
      isRunning: false,
      isPaused: false,
      isBreak: false,
      remainingSeconds: state.mode == 'pomodoro' ? state.workDurationMinutes * 60 : 0,
      elapsedSeconds: 0,
      sessionStartTime: null,
    );
  }

  void _handlePomodoroFinished() {
    _ticker?.cancel();
    if (!state.isBreak) {
      // Completed a study session! Save it automatically.
      saveCurrentSession(notes: 'Pomodoro Completed');
      // Switch to break
      state = state.copyWith(
        isBreak: true,
        remainingSeconds: state.breakDurationMinutes * 60,
        isRunning: false,
        isPaused: false,
      );
    } else {
      // Break finished, reset to work
      reset();
    }
  }

  void saveCurrentSession({String? notes}) {
    if (state.elapsedSeconds < 10) {
      // Ignore sessions under 10 seconds
      reset();
      return;
    }

    final startTime = state.sessionStartTime ??
        DateTime.now().subtract(Duration(seconds: state.elapsedSeconds));
    final endTime = DateTime.now();

    final session = StudySessionModel.create(
      subjectId: state.selectedSubjectId,
      gsChapterId: state.selectedGsChapterId,
      mode: state.mode,
      startTime: startTime,
      endTime: endTime,
      durationSeconds: state.elapsedSeconds,
      notes: notes,
    );

    DatabaseService.instance.saveSession(session);
    ref.read(studySessionsProvider.notifier).refresh();
    reset();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

// StateNotifier for Study Sessions list
class StudySessionsNotifier extends StateNotifier<List<StudySessionModel>> {
  StudySessionsNotifier() : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getAllSessions();
  }

  void deleteSession(String id) {
    DatabaseService.instance.deleteSession(id);
    refresh();
  }
}

// StateNotifier for Subjects
class SubjectsNotifier extends StateNotifier<List<SubjectModel>> {
  SubjectsNotifier() : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getAllSubjects();
  }

  void addSubject(String name, String colorHex) {
    final s = SubjectModel.create(name: name, colorHex: colorHex);
    DatabaseService.instance.addSubject(s);
    refresh();
  }

  void updateSubject(SubjectModel s) {
    DatabaseService.instance.updateSubject(s);
    refresh();
  }

  void deleteSubject(String id) {
    DatabaseService.instance.deleteSubject(id);
    refresh();
  }
}

// Providers
final studyTimerProvider =
    StateNotifierProvider<StudyTimerNotifier, StudyTimerState>((ref) {
  return StudyTimerNotifier(ref);
});

final studySessionsProvider =
    StateNotifierProvider<StudySessionsNotifier, List<StudySessionModel>>((ref) {
  return StudySessionsNotifier();
});

final subjectsProvider =
    StateNotifierProvider<SubjectsNotifier, List<SubjectModel>>((ref) {
  return SubjectsNotifier();
});

// Analytics Helper Providers
final todayStudySecondsProvider = Provider<int>((ref) {
  final sessions = ref.watch(studySessionsProvider);
  final now = DateTime.now();
  final todayStr =
      "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  int total = 0;
  for (final s in sessions) {
    if (s.dateString == todayStr) {
      total += s.durationSeconds;
    }
  }
  return total;
});

final heatmapDataProvider = Provider<Map<String, int>>((ref) {
  final sessions = ref.watch(studySessionsProvider);
  final map = <String, int>{};
  for (final s in sessions) {
    final mins = (s.durationSeconds / 60).round();
    map[s.dateString] = (map[s.dateString] ?? 0) + mins;
  }
  return map;
});
