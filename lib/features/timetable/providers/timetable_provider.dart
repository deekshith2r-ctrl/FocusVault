import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/timetable_models.dart';

class TimetableTemplatesNotifier extends StateNotifier<List<TimetableTemplateModel>> {
  final Ref ref;

  TimetableTemplatesNotifier(this.ref) : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getTimetableTemplates();
  }

  void setActiveTemplate(String templateId) {
    DatabaseService.instance.setActiveTimetableTemplate(templateId);
    refresh();
    ref.read(activeSlotsNotifierProvider.notifier).refresh();
  }

  void addTemplate(String name) {
    DatabaseService.instance.addTimetableTemplate(name);
    refresh();
  }
}

class ActiveSlotsNotifier extends StateNotifier<List<TimetableSlotModel>> {
  ActiveSlotsNotifier() : super([]) {
    refresh();
  }

  void refresh() {
    final active = DatabaseService.instance.getActiveTimetableTemplate();
    if (active != null) {
      state = DatabaseService.instance.getSlotsForTemplate(active.id);
    } else {
      state = [];
    }
  }

  void saveSlot(TimetableSlotModel slot) {
    DatabaseService.instance.saveTimetableSlot(slot);
    refresh();
  }

  void deleteSlot(String id) {
    DatabaseService.instance.deleteTimetableSlot(id);
    refresh();
  }
}

final timetableTemplatesProvider =
    StateNotifierProvider<TimetableTemplatesNotifier, List<TimetableTemplateModel>>((ref) {
  return TimetableTemplatesNotifier(ref);
});

final activeSlotsNotifierProvider =
    StateNotifierProvider<ActiveSlotsNotifier, List<TimetableSlotModel>>((ref) {
  return ActiveSlotsNotifier();
});

// Returns the slot matching the current system wall clock time
final currentActiveSlotProvider = Provider<TimetableSlotModel?>((ref) {
  final slots = ref.watch(activeSlotsNotifierProvider);
  if (slots.isEmpty) return null;

  final now = DateTime.now();
  final currentMinutes = now.hour * 60 + now.minute;

  for (final slot in slots) {
    final startParts = slot.startTime.split(':');
    final endParts = slot.endTime.split(':');
    if (startParts.length == 2 && endParts.length == 2) {
      final startMin = int.parse(startParts[0]) * 60 + int.parse(startParts[1]);
      final endMin = int.parse(endParts[0]) * 60 + int.parse(endParts[1]);

      if (currentMinutes >= startMin && currentMinutes < endMin) {
        return slot;
      }
    }
  }
  return null;
});
