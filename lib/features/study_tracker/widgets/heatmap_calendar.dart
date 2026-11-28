import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class HeatmapCalendar extends StatelessWidget {
  final Map<String, int> studyMinutesByDate;

  const HeatmapCalendar({
    super.key,
    required this.studyMinutesByDate,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Build 52 weeks (364 days + today)
    final endDate = DateTime(now.year, now.month, now.day);
    // Align end date to Sunday of current week so grid is rectangular
    final daysToSunday = DateTime.sunday - endDate.weekday;
    final gridEndDate = endDate.add(Duration(days: daysToSunday));
    final gridStartDate = gridEndDate.subtract(const Duration(days: 52 * 7 - 1));

    int totalActiveDays = 0;
    int currentStreak = 0;
    int longestStreak = 0;
    int tempStreak = 0;

    // Calculate streaks
    var iter = DateTime(now.year, now.month, now.day);
    bool streakBroken = false;
    for (int i = 0; i < 365; i++) {
      final dateKey = _formatDate(iter);
      final mins = studyMinutesByDate[dateKey] ?? 0;
      if (mins > 0) {
        totalActiveDays++;
        if (!streakBroken) currentStreak++;
        tempStreak++;
        if (tempStreak > longestStreak) longestStreak = tempStreak;
      } else {
        if (i > 0) streakBroken = true;
        tempStreak = 0;
      }
      iter = iter.subtract(const Duration(days: 1));
    }

    return Container(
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
                'Consistency Heatmap',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  _MetricBadge(label: 'Active Days', value: '$totalActiveDays'),
                  const SizedBox(width: 8),
                  _MetricBadge(label: 'Streak', value: '$currentStreak d'),
                  const SizedBox(width: 8),
                  _MetricBadge(label: 'Max', value: '$longestStreak d'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Scrollable Grid of 52 weeks
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true, // Scroll to recent days by default
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(52, (weekIndex) {
                return Column(
                  children: List.generate(7, (dayIndex) {
                    final cellDate = gridStartDate.add(
                      Duration(days: weekIndex * 7 + dayIndex),
                    );
                    final isFuture = cellDate.isAfter(endDate);
                    final dateKey = _formatDate(cellDate);
                    final minutes = isFuture ? 0 : (studyMinutesByDate[dateKey] ?? 0);

                    return Padding(
                      padding: const EdgeInsets.all(2.0),
                      child: Tooltip(
                        message: isFuture
                            ? ''
                            : '$dateKey: $minutes mins',
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: isFuture
                                ? Colors.transparent
                                : _getColorForMinutes(minutes),
                            borderRadius: BorderRadius.circular(3),
                            border: isFuture
                                ? null
                                : Border.all(
                                    color: Colors.white.withOpacity(0.04),
                                    width: 0.5,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text(
                'Less',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
              const SizedBox(width: 6),
              _LegendCell(color: const Color(0xFF1E1E1E)),
              const SizedBox(width: 4),
              _LegendCell(color: const Color(0xFF004D40)),
              const SizedBox(width: 4),
              _LegendCell(color: const Color(0xFF00796B)),
              const SizedBox(width: 4),
              _LegendCell(color: const Color(0xFF00BFA5)),
              const SizedBox(width: 4),
              _LegendCell(color: const Color(0xFF00E676)),
              const SizedBox(width: 6),
              const Text(
                'More',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getColorForMinutes(int mins) {
    if (mins <= 0) return const Color(0xFF1E1E1E);
    if (mins <= 45) return const Color(0xFF004D40);
    if (mins <= 90) return const Color(0xFF00796B);
    if (mins <= 180) return const Color(0xFF00BFA5);
    return const Color(0xFF00E676);
  }

  String _formatDate(DateTime d) {
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }
}

class _MetricBadge extends StatelessWidget {
  final String label;
  final String value;

  const _MetricBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBlack,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.accentGold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendCell extends StatelessWidget {
  final Color color;

  const _LegendCell({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
