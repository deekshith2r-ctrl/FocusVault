import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../bilingual_quotes/widgets/bilingual_quote_banner.dart';
import '../../daily_planner/providers/daily_planner_provider.dart';
import '../../gs_syllabus/providers/gs_syllabus_provider.dart';
import '../../study_tracker/providers/study_tracker_provider.dart';
import '../../study_tracker/screens/study_tracker_screen.dart';
import '../../timetable/providers/timetable_provider.dart';
import '../../yt_focus_vault/screens/yt_vault_screen.dart';

class HomeDashboardScreen extends ConsumerWidget {
  final Function(int) onTabSelected;

  const HomeDashboardScreen({super.key, required this.onTabSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Dual Countdown metrics
    final now = DateTime.now();
    final gate2029Date = DateTime(2029, 2, 3);
    final upsc2030Date = DateTime(2030, 5, 26);
    final gateDaysLeft = gate2029Date.difference(now).inDays;
    final upscDaysLeft = upsc2030Date.difference(now).inDays;

    // 2. Timetable Active Slot
    final activeSlot = ref.watch(currentActiveSlotProvider);

    // 3. Today's Metrics
    final todaySeconds = ref.watch(todayStudySecondsProvider);
    final todayHoursStr = (todaySeconds / 3600).toStringAsFixed(1);
    final todayMins = ((todaySeconds % 3600) / 60).round();

    final tasks = ref.watch(dailyTasksProvider);
    final completedTasks = tasks.where((t) => t.isCompleted).length;
    final taskProgress = ref.watch(dailyProgressProvider);

    final gsCompletion = ref.watch(gsOverallCompletionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.accentGold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.shield_outlined, color: AppTheme.accentGold, size: 22),
            ),
            const SizedBox(width: 10),
            const Text(
              'FocusVault',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ondemand_video, color: AppTheme.accentGold),
            tooltip: 'YouTube Focus Vault',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const YtVaultScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Hourly Bilingual Kannada + English Quote Banner
            const BilingualQuoteBanner(),

            // 2. Dual Countdown Chips (GATE 2029 3rd Yr & UPSC CSE 2030)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _buildCountdownCard(
                      examTitle: 'GATE 2029 (3rd Yr)',
                      daysLeft: gateDaysLeft,
                      badgeColor: AppTheme.accentCyan,
                      icon: Icons.engineering,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCountdownCard(
                      examTitle: 'UPSC CSE 2030',
                      daysLeft: upscDaysLeft,
                      badgeColor: AppTheme.accentOrange,
                      icon: Icons.account_balance,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // 3. Active Timetable Slot Card + Quick Start Pomodoro
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBlack,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: activeSlot != null
                        ? AppTheme.accentGold
                        : AppTheme.borderSubtle,
                    width: activeSlot != null ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: activeSlot != null ? AppTheme.accentGreen : AppTheme.textMuted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              activeSlot != null ? 'CURRENT SCHEDULE SLOT' : 'SCHEDULE IDLE',
                              style: TextStyle(
                                color: activeSlot != null ? AppTheme.accentGold : AppTheme.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                        if (activeSlot != null)
                          Text(
                            '${activeSlot.startTime} – ${activeSlot.endTime}',
                            style: const TextStyle(color: AppTheme.accentCyan, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      activeSlot != null ? activeSlot.title : 'Free Time / Personal Study Slot',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const StudyTrackerScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.timer_outlined, size: 20),
                            label: const Text('Start Pomodoro Session'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentGold,
                              foregroundColor: AppTheme.pureBlack,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () => onTabSelected(4), // Navigate to Timetable tab
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.borderSubtle),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          ),
                          child: const Text('View All', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 4. Three Summary KPI Cards (Today's Study Time, Tasks, UPSC GS Progress)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // KPI 1: Study Time
                  Expanded(
                    child: _buildKpiCard(
                      title: "Today's Study",
                      value: '${todayHoursStr}h',
                      subtext: '$todayMins mins',
                      icon: Icons.timer,
                      iconColor: AppTheme.accentGold,
                      onTap: () => onTabSelected(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // KPI 2: Tasks Done
                  Expanded(
                    child: _buildKpiCard(
                      title: "To-Do Today",
                      value: '$completedTasks/${tasks.length}',
                      subtext: '${(taskProgress * 100).toStringAsFixed(0)}% done',
                      icon: Icons.task_alt,
                      iconColor: AppTheme.accentCyan,
                      onTap: () => onTabSelected(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // KPI 3: GS Progress
                  Expanded(
                    child: _buildKpiCard(
                      title: "UPSC GS",
                      value: '${(gsCompletion * 100).toStringAsFixed(0)}%',
                      subtext: '33 chapters',
                      icon: Icons.auto_stories,
                      iconColor: AppTheme.accentGreen,
                      onTap: () => onTabSelected(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Feature Access Grid
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'FocusVault Core Engines',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  _buildEngineNavTile(
                    title: 'Study Tracker',
                    subtitle: 'Pomodoro & Heatmap',
                    icon: Icons.timer_outlined,
                    color: AppTheme.accentGold,
                    onTap: () => onTabSelected(1),
                  ),
                  _buildEngineNavTile(
                    title: 'GS Syllabus',
                    subtitle: 'Papers 1–4 Mastery',
                    icon: Icons.library_books_outlined,
                    color: AppTheme.accentCyan,
                    onTap: () => onTabSelected(2),
                  ),
                  _buildEngineNavTile(
                    title: 'Daily Planner',
                    subtitle: 'Carry Forward To-Do',
                    icon: Icons.checklist_outlined,
                    color: AppTheme.accentGreen,
                    onTap: () => onTabSelected(3),
                  ),
                  _buildEngineNavTile(
                    title: 'YouTube Vault',
                    subtitle: 'Distraction-Free Video',
                    icon: Icons.ondemand_video,
                    color: AppTheme.accentPurple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const YtVaultScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownCard({
    required String examTitle,
    required int daysLeft,
    required Color badgeColor,
    required IconData icon,
  }) {
    return Container(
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
            children: [
              Icon(icon, color: badgeColor, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  examTitle,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$daysLeft',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'days left',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtext,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, color: iconColor, size: 14),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtext,
              style: TextStyle(color: iconColor, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEngineNavTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardBlack,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
