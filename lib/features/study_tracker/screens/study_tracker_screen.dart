import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/gs_chapter_model.dart';
import '../../../core/models/study_models.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/study_tracker_provider.dart';
import '../widgets/heatmap_calendar.dart';

class StudyTrackerScreen extends ConsumerStatefulWidget {
  final String? initialSubjectId;
  final String? initialGsChapterId;

  const StudyTrackerScreen({
    super.key,
    this.initialSubjectId,
    this.initialGsChapterId,
  });

  @override
  ConsumerState<StudyTrackerScreen> createState() => _StudyTrackerScreenState();
}

class _StudyTrackerScreenState extends ConsumerState<StudyTrackerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _analyticsPeriod = 'Today'; // 'Today' | 'Week' | 'Month' | 'All-Time'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialSubjectId != null) {
        ref.read(studyTimerProvider.notifier).selectSubject(widget.initialSubjectId!);
      }
      if (widget.initialGsChapterId != null) {
        ref.read(studyTimerProvider.notifier).selectGsChapter(widget.initialGsChapterId);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Tracker'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentGold,
          labelColor: AppTheme.accentGold,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(icon: Icon(Icons.timer_outlined), text: 'Timer'),
            Tab(icon: Icon(Icons.insights_outlined), text: 'Analytics'),
            Tab(icon: Icon(Icons.history_outlined), text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTimerTab(),
          _buildAnalyticsTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 1: TIMER ENGINE
  // -------------------------------------------------------------
  Widget _buildTimerTab() {
    final timerState = ref.watch(studyTimerProvider);
    final timerNotifier = ref.read(studyTimerProvider.notifier);
    final subjects = ref.watch(subjectsProvider);

    final selectedSubject = subjects.firstWhere(
      (s) => s.id == timerState.selectedSubjectId,
      orElse: () => subjects.isNotEmpty
          ? subjects.first
          : SubjectModel(
              id: 'temp',
              name: 'General',
              colorHex: '#2196F3',
              createdAt: DateTime.now(),
            ),
    );

    final isUpscGsSubject = selectedSubject.name.contains('GS Static') ||
        selectedSubject.name.contains('UPSC');
    final allChapters = DatabaseService.instance.getAllGsChapters();

    final minutes = timerState.mode == 'pomodoro'
        ? (timerState.remainingSeconds ~/ 60).toString().padLeft(2, '0')
        : (timerState.elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = timerState.mode == 'pomodoro'
        ? (timerState.remainingSeconds % 60).toString().padLeft(2, '0')
        : (timerState.elapsedSeconds % 60).toString().padLeft(2, '0');

    final progress = timerState.mode == 'pomodoro'
        ? (timerState.isBreak
            ? (timerState.remainingSeconds / (timerState.breakDurationMinutes * 60))
            : (timerState.remainingSeconds / (timerState.workDurationMinutes * 60)))
        : 1.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Mode Switcher (Pomodoro vs Stopwatch)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.cardBlack,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildModeTab('Pomodoro', timerState.mode == 'pomodoro', () {
                  timerNotifier.setMode('pomodoro');
                }),
                const SizedBox(width: 4),
                _buildModeTab('Stopwatch', timerState.mode == 'stopwatch', () {
                  timerNotifier.setMode('stopwatch');
                }),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Subject Selection Strip
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: subjects.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == subjects.length) {
                  return ActionChip(
                    backgroundColor: AppTheme.cardBlack,
                    side: const BorderSide(color: AppTheme.borderSubtle),
                    avatar: const Icon(Icons.add, size: 16, color: AppTheme.accentGold),
                    label: const Text('Add Subject', style: TextStyle(color: AppTheme.accentGold, fontSize: 12)),
                    onPressed: _showAddSubjectDialog,
                  );
                }

                final s = subjects[index];
                final isSelected = s.id == timerState.selectedSubjectId;
                final color = _parseColor(s.colorHex);

                return ChoiceChip(
                  selected: isSelected,
                  backgroundColor: AppTheme.cardBlack,
                  selectedColor: color.withOpacity(0.2),
                  side: BorderSide(color: isSelected ? color : AppTheme.borderSubtle),
                  avatar: CircleAvatar(backgroundColor: color, radius: 5),
                  label: Text(
                    s.name,
                    style: TextStyle(
                      color: isSelected ? color : AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) timerNotifier.selectSubject(s.id);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Optional GS Chapter Link Dropdown
          if (isUpscGsSubject && allChapters.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surfaceBlack,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: timerState.selectedGsChapterId,
                  hint: const Text(
                    'Link to GS Paper Chapter (Optional)',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  dropdownColor: AppTheme.cardBlack,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('No chapter linked', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                    ),
                    ...allChapters.map((ch) {
                      return DropdownMenuItem<String?>(
                        value: ch.id,
                        child: Text(
                          '[${ch.paper}] ${ch.title}',
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    timerNotifier.selectGsChapter(val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
          ] else ...[
            const SizedBox(height: 8),
          ],

          // Pomodoro Presets
          if (timerState.mode == 'pomodoro' && !timerState.isRunning) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildPresetChip('50/10 Coding/Math', 50, 10, timerState),
                _buildPresetChip('35/5 CA Chunk', 35, 5, timerState),
                _buildPresetChip('25/5 NCERT', 25, 5, timerState),
                ActionChip(
                  backgroundColor: AppTheme.cardBlack,
                  side: const BorderSide(color: AppTheme.borderSubtle),
                  avatar: const Icon(Icons.tune, size: 14, color: AppTheme.textSecondary),
                  label: const Text('Custom', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                  onPressed: _showCustomTimerDialog,
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],

          // Timer Dial Container
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 250,
                height: 250,
                child: CircularProgressIndicator(
                  value: timerState.mode == 'pomodoro' ? progress : 1.0,
                  strokeWidth: 10,
                  backgroundColor: AppTheme.cardBlack,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    timerState.isBreak
                        ? AppTheme.accentGreen
                        : _parseColor(selectedSubject.colorHex),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (timerState.isBreak ? AppTheme.accentGreen : AppTheme.accentGold)
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      timerState.isBreak
                          ? '☕ REST BREAK'
                          : (timerState.isRunning
                              ? (timerState.isPaused ? '⏸ PAUSED' : '🎯 DEEP FOCUS')
                              : 'READY'),
                      style: TextStyle(
                        color: timerState.isBreak ? AppTheme.accentGreen : AppTheme.accentGold,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$minutes:$seconds',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 54,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    selectedSubject.name,
                    style: TextStyle(
                      color: _parseColor(selectedSubject.colorHex),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 36),

          // Action Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!timerState.isRunning || timerState.isPaused)
                ElevatedButton.icon(
                  onPressed: () {
                    if (timerState.isPaused) {
                      timerNotifier.resume();
                    } else {
                      timerNotifier.start();
                    }
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(timerState.isPaused ? 'RESUME' : 'START FOCUS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentGold,
                    foregroundColor: AppTheme.pureBlack,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => timerNotifier.pause(),
                  icon: const Icon(Icons.pause_rounded, size: 28),
                  label: const Text('PAUSE'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade700,
                    foregroundColor: AppTheme.pureBlack,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
              const SizedBox(width: 16),
              if (timerState.elapsedSeconds > 0)
                OutlinedButton.icon(
                  onPressed: () {
                    timerNotifier.saveCurrentSession();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Study session saved successfully!')),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline, color: AppTheme.accentGreen),
                  label: const Text('DONE', style: TextStyle(color: AppTheme.accentGreen)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.accentGreen),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  ),
                ),
              if (timerState.isRunning || timerState.elapsedSeconds > 0) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => timerNotifier.reset(),
                  icon: const Icon(Icons.refresh, color: AppTheme.textMuted),
                  tooltip: 'Reset',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab(String label, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentGold : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.pureBlack : AppTheme.textMuted,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, int workMin, int breakMin, StudyTimerState state) {
    final isSelected = state.workDurationMinutes == workMin && state.breakDurationMinutes == breakMin;
    return ChoiceChip(
      selected: isSelected,
      backgroundColor: AppTheme.cardBlack,
      selectedColor: AppTheme.accentGold.withOpacity(0.2),
      side: BorderSide(color: isSelected ? AppTheme.accentGold : AppTheme.borderSubtle),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? AppTheme.accentGold : AppTheme.textSecondary,
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onSelected: (_) {
        ref.read(studyTimerProvider.notifier).setPreset(workMin, breakMin);
      },
    );
  }

  // -------------------------------------------------------------
  // TAB 2: ANALYTICS & 365-DAY CONSISTENCY HEATMAP
  // -------------------------------------------------------------
  Widget _buildAnalyticsTab() {
    final sessions = ref.watch(studySessionsProvider);
    final subjects = ref.watch(subjectsProvider);
    final heatmapData = ref.watch(heatmapDataProvider);

    final subjectMap = {for (var s in subjects) s.id: s};

    // Filter sessions by period
    final now = DateTime.now();
    final filteredSessions = sessions.where((s) {
      if (_analyticsPeriod == 'Today') {
        final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
        return s.dateString == todayStr;
      } else if (_analyticsPeriod == 'Week') {
        final weekAgo = now.subtract(const Duration(days: 7));
        return s.startTime.isAfter(weekAgo);
      } else if (_analyticsPeriod == 'Month') {
        final monthAgo = now.subtract(const Duration(days: 30));
        return s.startTime.isAfter(monthAgo);
      }
      return true; // All-Time
    }).toList();

    int totalSeconds = 0;
    final subjectSecondsMap = <String, int>{};
    for (final s in filteredSessions) {
      totalSeconds += s.durationSeconds;
      subjectSecondsMap[s.subjectId] = (subjectSecondsMap[s.subjectId] ?? 0) + s.durationSeconds;
    }

    final totalHours = (totalSeconds / 3600).toStringAsFixed(1);
    final totalMinutes = ((totalSeconds % 3600) / 60).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period Selector Chips
          Row(
            children: ['Today', 'Week', 'Month', 'All-Time'].map((p) {
              final isSel = _analyticsPeriod == p;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: isSel,
                  backgroundColor: AppTheme.cardBlack,
                  selectedColor: AppTheme.accentGold.withOpacity(0.2),
                  side: BorderSide(color: isSel ? AppTheme.accentGold : AppTheme.borderSubtle),
                  label: Text(
                    p,
                    style: TextStyle(
                      color: isSel ? AppTheme.accentGold : AppTheme.textMuted,
                      fontSize: 12,
                      fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _analyticsPeriod = p);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Total Study Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardBlack,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Study Time ($_analyticsPeriod)',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$totalHours',
                          style: const TextStyle(
                            color: AppTheme.accentGold,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('hrs', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                        const SizedBox(width: 8),
                        Text('($totalMinutes mins)', style: const TextStyle(color: AppTheme.textMuted, fontSize: 14)),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGold.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bolt, color: AppTheme.accentGold, size: 32),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 365-Day Consistency Heatmap Widget
          HeatmapCalendar(studyMinutesByDate: heatmapData),
          const SizedBox(height: 20),

          // Subject-wise Breakdown Bars
          const Text(
            'Subject Breakdown',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (subjectSecondsMap.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.cardBlack,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: const Text('No study sessions logged for this period.', style: TextStyle(color: AppTheme.textMuted)),
            )
          else
            ...subjectSecondsMap.entries.map((entry) {
              final sub = subjectMap[entry.key] ??
                  SubjectModel(id: entry.key, name: 'Other', colorHex: '#9E9E9E', createdAt: DateTime.now());
              final color = _parseColor(sub.colorHex);
              final pct = totalSeconds > 0 ? (entry.value / totalSeconds) : 0.0;
              final mins = (entry.value / 60).round();

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlack,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(backgroundColor: color, radius: 5),
                            const SizedBox(width: 8),
                            Text(
                              sub.name,
                              style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ],
                        ),
                        Text(
                          '$mins mins (${(pct * 100).toStringAsFixed(0)}%)',
                          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: AppTheme.surfaceBlack,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 3: PERMANENT HISTORY LOG
  // -------------------------------------------------------------
  Widget _buildHistoryTab() {
    final sessions = ref.watch(studySessionsProvider);
    final subjects = ref.watch(subjectsProvider);
    final subjectMap = {for (var s in subjects) s.id: s};

    if (sessions.isEmpty) {
      return const Center(
        child: Text('No study sessions logged yet. Complete a Pomodoro session to see it here!',
            style: TextStyle(color: AppTheme.textMuted)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = sessions[index];
        final sub = subjectMap[s.subjectId] ??
            SubjectModel(id: s.subjectId, name: 'Subject', colorHex: '#9E9E9E', createdAt: DateTime.now());
        final color = _parseColor(sub.colorHex);
        final mins = (s.durationSeconds / 60).round();

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBlack,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${s.dateString} • ${s.mode.toUpperCase()}',
                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                        ),
                        if (s.gsChapterId != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentCyan.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('GS Chapter', style: TextStyle(color: AppTheme.accentCyan, fontSize: 10)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$mins mins',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.textMuted),
                    onPressed: () {
                      ref.read(studySessionsProvider.notifier).deleteSession(s.id);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddSubjectDialog() {
    final nameCtrl = TextEditingController();
    String selectedHex = '#2196F3';
    final colors = ['#2196F3', '#4CAF50', '#FF9800', '#9C27B0', '#00BCD4', '#E91E63', '#FF5722', '#3F51B5'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Custom Subject'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Subject Name'),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: colors.map((hex) {
                  final c = _parseColor(hex);
                  final isSel = selectedHex == hex;
                  return InkWell(
                    onTap: () => setDialogState(() => selectedHex = hex),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: isSel ? Border.all(color: Colors.white, width: 2.5) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isNotEmpty) {
                  ref.read(subjectsProvider.notifier).addSubject(name, selectedHex);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomTimerDialog() {
    final workCtrl = TextEditingController(text: '45');
    final breakCtrl = TextEditingController(text: '10');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Pomodoro Durations'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: workCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Work Duration (minutes)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: breakCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Break Duration (minutes)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final w = int.tryParse(workCtrl.text.trim()) ?? 50;
              final b = int.tryParse(breakCtrl.text.trim()) ?? 10;
              ref.read(studyTimerProvider.notifier).setPreset(w, b);
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return AppTheme.accentGold;
    }
  }
}
