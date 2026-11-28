import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/daily_task_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../study_tracker/providers/study_tracker_provider.dart';
import '../providers/daily_planner_provider.dart';

class DailyPlannerScreen extends ConsumerStatefulWidget {
  const DailyPlannerScreen({super.key});

  @override
  ConsumerState<DailyPlannerScreen> createState() => _DailyPlannerScreenState();
}

class _DailyPlannerScreenState extends ConsumerState<DailyPlannerScreen> {
  final ScrollController _dateStripController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final tasks = ref.watch(dailyTasksProvider);
    final progress = ref.watch(dailyProgressProvider);
    final isToday = _isSameDay(selectedDate, DateTime.now());

    final completedCount = tasks.where((t) => t.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Planner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, color: AppTheme.accentGold),
            tooltip: 'Pick Date',
            onPressed: () => _pickDate(context, selectedDate),
          ),
          IconButton(
            icon: const Icon(Icons.redo_outlined, color: AppTheme.accentCyan),
            tooltip: 'Carry Forward Incomplete Tasks',
            onPressed: () => _carryForwardDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Horizontal Scrollable Date Strip
          _buildDateStrip(selectedDate),

          // Daily Progress Summary Card
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBlack,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isToday
                            ? "Today's Tasks (${DateFormat('MMM d').format(selectedDate)})"
                            : DateFormat('EEEE, MMM d, yyyy').format(selectedDate),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tasks.isEmpty
                            ? 'No tasks scheduled'
                            : '$completedCount of ${tasks.length} tasks completed',
                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: AppTheme.surfaceBlack,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress == 1.0 ? AppTheme.accentGreen : AppTheme.accentGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (progress == 1.0 ? AppTheme.accentGreen : AppTheme.accentGold)
                        .withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: progress == 1.0 ? AppTheme.accentGreen : AppTheme.accentGold,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: progress == 1.0 ? AppTheme.accentGreen : AppTheme.accentGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Task List
          Expanded(
            child: tasks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.task_alt, size: 54, color: AppTheme.borderSubtle),
                        const SizedBox(height: 12),
                        const Text(
                          'No tasks for this day',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => _showAddTaskDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Add First Task'),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: tasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return _buildTaskItem(task);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accentGold,
        foregroundColor: AppTheme.pureBlack,
        onPressed: () => _showAddTaskDialog(context),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  Widget _buildDateStrip(DateTime selectedDate) {
    final now = DateTime.now();
    // 30 days before, 30 days after
    const totalDays = 61;
    const startIndex = 30; // today is index 30

    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(vertical: 6),
      color: AppTheme.surfaceBlack,
      child: ListView.builder(
        controller: _dateStripController,
        scrollDirection: Axis.horizontal,
        itemCount: totalDays,
        itemBuilder: (context, index) {
          final dayOffset = index - startIndex;
          final date = now.add(Duration(days: dayOffset));
          final isSelected = _isSameDay(date, selectedDate);
          final isToday = _isSameDay(date, now);

          return GestureDetector(
            onTap: () {
              ref.read(selectedDateProvider.notifier).state = date;
            },
            child: Container(
              width: 54,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.accentGold : AppTheme.cardBlack,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.accentGold
                      : (isToday ? AppTheme.accentGold.withOpacity(0.5) : AppTheme.borderSubtle),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('E').format(date).toUpperCase(),
                    style: TextStyle(
                      color: isSelected
                          ? AppTheme.pureBlack
                          : (isToday ? AppTheme.accentGold : AppTheme.textMuted),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date.day.toString(),
                    style: TextStyle(
                      color: isSelected
                          ? AppTheme.pureBlack
                          : (isToday ? AppTheme.accentGold : AppTheme.textPrimary),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTaskItem(DailyTaskModel task) {
    final priorityColor = _getPriorityColor(task.priority);

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBlack,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Checkbox(
          value: task.isCompleted,
          activeColor: AppTheme.accentGreen,
          checkColor: AppTheme.pureBlack,
          side: const BorderSide(color: AppTheme.textMuted),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          onChanged: (val) {
            if (val != null) {
              ref.read(dailyTasksProvider.notifier).toggleTask(task.id, val);
            }
          },
        ),
        title: Text(
          task.title,
          style: TextStyle(
            color: task.isCompleted ? AppTheme.textMuted : AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: priorityColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                task.priority,
                style: TextStyle(color: priorityColor, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            if (task.subjectTag != null && task.subjectTag!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.accentCyan.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  task.subjectTag!,
                  style: const TextStyle(color: AppTheme.accentCyan, fontSize: 10),
                ),
              ),
            ],
            if (task.estimatedMinutes != null) ...[
              const SizedBox(width: 8),
              Text(
                '~${task.estimatedMinutes}m',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.textMuted),
          onPressed: () {
            ref.read(dailyTasksProvider.notifier).deleteTask(task.id);
          },
        ),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final minutesCtrl = TextEditingController();
    String selectedPriority = 'Medium';
    String? selectedSubject;

    final subjects = ref.read(subjectsProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add New Task', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'What needs to be done?'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedPriority,
                      dropdownColor: AppTheme.cardBlack,
                      decoration: const InputDecoration(labelText: 'Priority'),
                      items: const [
                        DropdownMenuItem(value: 'High', child: Text('High Priority')),
                        DropdownMenuItem(value: 'Medium', child: Text('Medium Priority')),
                        DropdownMenuItem(value: 'Low', child: Text('Low Priority')),
                      ],
                      onChanged: (val) => setSheetState(() => selectedPriority = val ?? 'Medium'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: minutesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Est. Mins (e.g. 45)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                value: selectedSubject,
                dropdownColor: AppTheme.cardBlack,
                decoration: const InputDecoration(labelText: 'Subject Tag (Optional)'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('No Subject')),
                  ...subjects.map((s) => DropdownMenuItem(value: s.name, child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (val) => setSheetState(() => selectedSubject = val),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final text = titleCtrl.text.trim();
                    if (text.isNotEmpty) {
                      final mins = int.tryParse(minutesCtrl.text.trim());
                      ref.read(dailyTasksProvider.notifier).addTask(
                            text,
                            priority: selectedPriority,
                            subjectTag: selectedSubject,
                            estimatedMinutes: mins,
                          );
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Add Task'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _carryForwardDialog(BuildContext context) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(yesterday);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Carry Forward Tasks'),
        content: Text(
          'Do you want to copy all incomplete tasks from yesterday ($yesterdayStr) into today\'s plan?',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final count = ref.read(dailyTasksProvider.notifier).carryForwardFromDate(yesterdayStr);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Carried forward $count incomplete tasks to today!')),
              );
            },
            child: const Text('Carry Forward'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.accentGold,
              onPrimary: AppTheme.pureBlack,
              surface: AppTheme.cardBlack,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = picked;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return AppTheme.accentRed;
      case 'Medium':
        return AppTheme.accentGold;
      case 'Low':
      default:
        return AppTheme.accentCyan;
    }
  }
}
