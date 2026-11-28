import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/gs_chapter_model.dart';

class GsSyllabusNotifier extends StateNotifier<List<GsChapterModel>> {
  GsSyllabusNotifier() : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getAllGsChapters();
  }

  void updateChapter(GsChapterModel chapter) {
    DatabaseService.instance.updateGsChapter(chapter);
    refresh();
  }

  void incrementRevision(String chapterId) {
    final chapter = state.firstWhere((c) => c.id == chapterId);
    final updated = chapter.copyWith(
      revisionCount: chapter.revisionCount + 1,
      lastRevisedDate: DateTime.now(),
    );
    updateChapter(updated);
  }

  void updateStatus(String chapterId, String newStatus) {
    final chapter = state.firstWhere((c) => c.id == chapterId);
    final updated = chapter.copyWith(
      status: newStatus,
      lastRevisedDate: DateTime.now(),
    );
    updateChapter(updated);
  }
}

final gsSyllabusProvider =
    StateNotifierProvider<GsSyllabusNotifier, List<GsChapterModel>>((ref) {
  return GsSyllabusNotifier();
});

// Overall Completion Percentage Provider
final gsOverallCompletionProvider = Provider<double>((ref) {
  final chapters = ref.watch(gsSyllabusProvider);
  if (chapters.isEmpty) return 0.0;
  double sum = 0.0;
  for (final c in chapters) {
    sum += c.completionPercentage;
  }
  return sum / chapters.length;
});

// Paper-wise Completion Provider
final gsPaperCompletionProvider = Provider.family<double, String>((ref, paper) {
  final chapters = ref.watch(gsSyllabusProvider).where((c) => c.paper == paper).toList();
  if (chapters.isEmpty) return 0.0;
  double sum = 0.0;
  for (final c in chapters) {
    sum += c.completionPercentage;
  }
  return sum / chapters.length;
});
