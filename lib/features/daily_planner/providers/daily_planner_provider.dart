import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/daily_task_model.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

class DailyTasksNotifier extends StateNotifier<List<DailyTaskModel>> {
  final Ref ref;

  DailyTasksNotifier(this.ref) : super([]) {
    refresh();
  }

  String get _currentDateString {
    final d = ref.read(selectedDateProvider);
    return DateFormat('yyyy-MM-dd').format(d);
  }

  void refresh() {
    state = DatabaseService.instance.getTasksForDate(_currentDateString);
  }

  void addTask(String title, {String priority = 'Medium', String? subjectTag, int? estimatedMinutes}) {
    final t = DailyTaskModel.create(
      dateString: _currentDateString,
      title: title,
      priority: priority,
      subjectTag: subjectTag,
      estimatedMinutes: estimatedMinutes,
    );
    DatabaseService.instance.addTask(t);
    refresh();
  }

  void toggleTask(String id, bool isCompleted) {
    final task = state.firstWhere((t) => t.id == id);
    final updated = task.copyWith(
      isCompleted: isCompleted,
      completedAt: isCompleted ? DateTime.now() : null,
    );
    DatabaseService.instance.updateTask(updated);
    refresh();
  }

  void updateTask(DailyTaskModel task) {
    DatabaseService.instance.updateTask(task);
    refresh();
  }

  void deleteTask(String id) {
    DatabaseService.instance.deleteTask(id);
    refresh();
  }

  int carryForwardFromDate(String fromDateString) {
    final carried = DatabaseService.instance.carryForwardIncompleteTasks(
      fromDateString,
      _currentDateString,
    );
    refresh();
    return carried;
  }
}

final dailyTasksProvider =
    StateNotifierProvider<DailyTasksNotifier, List<DailyTaskModel>>((ref) {
  // Listen to date changes and refresh
  ref.watch(selectedDateProvider);
  return DailyTasksNotifier(ref);
});

// Daily Completion % Provider
final dailyProgressProvider = Provider<double>((ref) {
  final tasks = ref.watch(dailyTasksProvider);
  if (tasks.isEmpty) return 0.0;
  final done = tasks.where((t) => t.isCompleted).length;
  return done / tasks.length;
});
