import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/gs_chapter_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../study_tracker/screens/study_tracker_screen.dart';
import '../providers/gs_syllabus_provider.dart';

class GsSyllabusScreen extends ConsumerStatefulWidget {
  const GsSyllabusScreen({super.key});

  @override
  ConsumerState<GsSyllabusScreen> createState() => _GsSyllabusScreenState();
}

class _GsSyllabusScreenState extends ConsumerState<GsSyllabusScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final papers = ['ALL', 'GS-1', 'GS-2', 'GS-3', 'GS-4'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: papers.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overallProgress = ref.watch(gsOverallCompletionProvider);
    final gs1Progress = ref.watch(gsPaperCompletionProvider('GS-1'));
    final gs2Progress = ref.watch(gsPaperCompletionProvider('GS-2'));
    final gs3Progress = ref.watch(gsPaperCompletionProvider('GS-3'));
    final gs4Progress = ref.watch(gsPaperCompletionProvider('GS-4'));
    final allChapters = ref.watch(gsSyllabusProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('UPSC GS Syllabus Tracker'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.accentGold,
          labelColor: AppTheme.accentGold,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: papers.map((p) => Tab(text: p)).toList(),
        ),
      ),
      body: Column(
        children: [
          // Top Overall & Paper-wise Progress Bars Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBlack,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Overall GS Syllabus Progress',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${(overallProgress * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: overallProgress,
                    minHeight: 10,
                    backgroundColor: AppTheme.surfaceBlack,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentGold),
                  ),
                ),
                const SizedBox(height: 14),
                // 4 Paper Bars in a Row
                Row(
                  children: [
                    _buildPaperMiniProgress('GS-1', gs1Progress, AppTheme.accentOrange),
                    const SizedBox(width: 8),
                    _buildPaperMiniProgress('GS-2', gs2Progress, AppTheme.accentCyan),
                    const SizedBox(width: 8),
                    _buildPaperMiniProgress('GS-3', gs3Progress, AppTheme.accentGreen),
                    const SizedBox(width: 8),
                    _buildPaperMiniProgress('GS-4', gs4Progress, AppTheme.accentPurple),
                  ],
                ),
              ],
            ),
          ),

          // Chapter List View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: papers.map((paper) {
                final filtered = paper == 'ALL'
                    ? allChapters
                    : allChapters.where((c) => c.paper == paper).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No chapters available.', style: TextStyle(color: AppTheme.textMuted)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final chapter = filtered[index];
                    return _buildChapterCard(chapter);
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaperMiniProgress(String label, double pct, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceBlack,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                Text('${(pct * 100).toStringAsFixed(0)}%', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 4,
                backgroundColor: AppTheme.cardBlack,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterCard(GsChapterModel chapter) {
    final statusColor = _getStatusColor(chapter.status);
    final hours = (chapter.totalStudyMinutes / 60).toStringAsFixed(1);

    return InkWell(
      onTap: () => _openChapterDetailSheet(chapter),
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
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getPaperColor(chapter.paper).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    chapter.paper,
                    style: TextStyle(
                      color: _getPaperColor(chapter.paper),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Ch ${chapter.chapterNumber}',
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    chapter.statusDisplay,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              chapter.title,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              chapter.subtopics,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12, height: 1.3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.refresh, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                  '${chapter.revisionCount} revisions',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(width: 14),
                const Icon(Icons.timer_outlined, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                  '$hours hrs studied',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, size: 18, color: AppTheme.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openChapterDetailSheet(GsChapterModel chapter) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final currentChapter = ref
                .watch(gsSyllabusProvider)
                .firstWhere((c) => c.id == chapter.id, orElse: () => chapter);

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.borderSubtle,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getPaperColor(currentChapter.paper).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            currentChapter.paper,
                            style: TextStyle(
                              color: _getPaperColor(currentChapter.paper),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            currentChapter.title,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      currentChapter.subtopics,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 20),

                    // Status Dropdown
                    const Text('Study Status', style: TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceBlack,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: currentChapter.status,
                          dropdownColor: AppTheme.cardBlack,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'notStarted', child: Text('Not Started (0%)')),
                            DropdownMenuItem(value: 'ncertDone', child: Text('NCERT Done (25%)')),
                            DropdownMenuItem(value: 'standardDone', child: Text('Standard Books Done (60%)')),
                            DropdownMenuItem(value: 'mastered', child: Text('Mastered (100%)')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              ref.read(gsSyllabusProvider.notifier).updateStatus(currentChapter.id, val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Revision Counter
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Revision Count', style: TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.bold)),
                            Text('${currentChapter.revisionCount} revisions completed', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: currentChapter.revisionCount > 0
                                  ? () {
                                      final updated = currentChapter.copyWith(
                                        revisionCount: currentChapter.revisionCount - 1,
                                      );
                                      ref.read(gsSyllabusProvider.notifier).updateChapter(updated);
                                    }
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline, color: AppTheme.textMuted),
                            ),
                            Text(
                              '${currentChapter.revisionCount}',
                              style: const TextStyle(color: AppTheme.accentGold, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              onPressed: () {
                                ref.read(gsSyllabusProvider.notifier).incrementRevision(currentChapter.id);
                              },
                              icon: const Icon(Icons.add_circle_outline, color: AppTheme.accentGold),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Study Time Synced Display
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceBlack,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.timelapse, color: AppTheme.accentCyan, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Time Invested', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                Text(
                                  '${currentChapter.totalStudyMinutes} mins (~${(currentChapter.totalStudyMinutes / 60).toStringAsFixed(1)} hrs)',
                                  style: const TextStyle(color: AppTheme.accentCyan, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // "Start Pomodoro for this Chapter" Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudyTrackerScreen(
                                initialSubjectId: 'sub_upsc_gs',
                                initialGsChapterId: currentChapter.id,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.timer),
                        label: const Text('Start Pomodoro for this Chapter'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentGold,
                          foregroundColor: AppTheme.pureBlack,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'mastered':
        return AppTheme.accentGreen;
      case 'standardDone':
        return AppTheme.accentGold;
      case 'ncertDone':
        return AppTheme.accentCyan;
      case 'notStarted':
      default:
        return AppTheme.textMuted;
    }
  }

  Color _getPaperColor(String paper) {
    switch (paper) {
      case 'GS-1':
        return AppTheme.accentOrange;
      case 'GS-2':
        return AppTheme.accentCyan;
      case 'GS-3':
        return AppTheme.accentGreen;
      case 'GS-4':
        return AppTheme.accentPurple;
      default:
        return AppTheme.accentGold;
    }
  }
}
