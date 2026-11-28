import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/timetable_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../study_tracker/screens/study_tracker_screen.dart';
import '../providers/timetable_provider.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  @override
  Widget build(BuildContext context) {
    final templates = ref.watch(timetableTemplatesProvider);
    final activeSlots = ref.watch(activeSlotsNotifierProvider);
    final currentSlot = ref.watch(currentActiveSlotProvider);

    final activeTemplate = templates.firstWhere(
      (t) => t.isActive,
      orElse: () => templates.isNotEmpty
          ? templates.first
          : const TimetableTemplateModel(id: 'temp', name: 'Standard', isActive: true),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule & Timetable'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppTheme.accentGold),
            tooltip: 'Add Slot',
            onPressed: () => _showAddSlotDialog(context, activeTemplate.id),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Template Selector Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppTheme.surfaceBlack,
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: templates.map((t) {
                        final isSel = t.isActive;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: isSel,
                            backgroundColor: AppTheme.cardBlack,
                            selectedColor: AppTheme.accentGold.withOpacity(0.2),
                            side: BorderSide(
                              color: isSel ? AppTheme.accentGold : AppTheme.borderSubtle,
                            ),
                            label: Text(
                              t.name,
                              style: TextStyle(
                                color: isSel ? AppTheme.accentGold : AppTheme.textMuted,
                                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                fontSize: 12,
                              ),
                            ),
                            onSelected: (val) {
                              if (val) {
                                ref
                                    .read(timetableTemplatesProvider.notifier)
                                    .setActiveTemplate(t.id);
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.playlist_add, color: AppTheme.textMuted, size: 20),
                  tooltip: 'New Template',
                  onPressed: () => _showAddTemplateDialog(context),
                ),
              ],
            ),
          ),

          // Active Slot Banner if running right now
          if (currentSlot != null) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.accentGold.withOpacity(0.18),
                    AppTheme.cardBlack,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentGold, width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.access_time_filled, color: AppTheme.accentGold, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NOW ACTIVE',
                          style: TextStyle(
                            color: AppTheme.accentGold,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentSlot.title,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${currentSlot.startTime} – ${currentSlot.endTime} • ${currentSlot.category}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (currentSlot.category == 'Study')
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGold,
                        foregroundColor: AppTheme.pureBlack,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const StudyTrackerScreen()),
                        );
                      },
                      child: const Text('Start', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
          ],

          // Slot Timeline List
          Expanded(
            child: activeSlots.isEmpty
                ? const Center(
                    child: Text('No slots in this template yet. Tap + to add.',
                        style: TextStyle(color: AppTheme.textMuted)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: activeSlots.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final slot = activeSlots[index];
                      final isCurrent = currentSlot?.id == slot.id;
                      final catColor = _getCategoryColor(slot.category);

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBlack,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent ? AppTheme.accentGold : AppTheme.borderSubtle,
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? AppTheme.accentGold.withOpacity(0.18)
                                    : AppTheme.surfaceBlack,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isCurrent
                                      ? AppTheme.accentGold.withOpacity(0.4)
                                      : AppTheme.borderSubtle,
                                ),
                              ),
                              child: Text(
                                '${slot.startTime}\n${slot.endTime}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isCurrent ? AppTheme.accentGold : AppTheme.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: catColor.withOpacity(0.18),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          slot.category,
                                          style: TextStyle(
                                            color: catColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (isCurrent) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.accentGold.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text('CURRENT', style: TextStyle(color: AppTheme.accentGold, fontSize: 9, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    slot.title,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.textMuted),
                              onPressed: () {
                                ref.read(activeSlotsNotifierProvider.notifier).deleteSlot(slot.id);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'Study':
        return AppTheme.accentGold;
      case 'College':
        return AppTheme.accentCyan;
      case 'Content':
        return AppTheme.accentPurple;
      case 'Commute':
        return AppTheme.accentOrange;
      case 'Break':
        return AppTheme.accentGreen;
      case 'Rest':
      default:
        return AppTheme.textMuted;
    }
  }

  void _showAddTemplateDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Schedule Template'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'e.g. Weekend Deep Study'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                ref.read(timetableTemplatesProvider.notifier).addTemplate(name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddSlotDialog(BuildContext context, String templateId) {
    final titleCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '08:00');
    final endCtrl = TextEditingController(text: '09:00');
    String selectedCat = 'Study';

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
              const Text('Add Schedule Time Slot', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Activity Title'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: startCtrl,
                      decoration: const InputDecoration(labelText: 'Start (HH:mm)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: endCtrl,
                      decoration: const InputDecoration(labelText: 'End (HH:mm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCat,
                dropdownColor: AppTheme.cardBlack,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'Study', child: Text('Study')),
                  DropdownMenuItem(value: 'College', child: Text('College')),
                  DropdownMenuItem(value: 'Content', child: Text('Content')),
                  DropdownMenuItem(value: 'Commute', child: Text('Commute')),
                  DropdownMenuItem(value: 'Break', child: Text('Break')),
                  DropdownMenuItem(value: 'Rest', child: Text('Rest')),
                ],
                onChanged: (val) => setSheetState(() => selectedCat = val ?? 'Study'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    if (title.isNotEmpty) {
                      final slot = TimetableSlotModel.create(
                        templateId: templateId,
                        startTime: startCtrl.text.trim(),
                        endTime: endCtrl.text.trim(),
                        title: title,
                        category: selectedCat,
                        sortOrder: 0,
                      );
                      ref.read(activeSlotsNotifierProvider.notifier).saveSlot(slot);
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Add Slot'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
