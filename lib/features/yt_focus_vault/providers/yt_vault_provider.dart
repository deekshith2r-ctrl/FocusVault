import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/yt_vault_models.dart';
import '../services/youtube_metadata_service.dart';

class PlaylistsNotifier extends StateNotifier<List<PlaylistModel>> {
  PlaylistsNotifier() : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getAllPlaylists();
  }

  void addPlaylist(String title) {
    DatabaseService.instance.addPlaylist(title);
    refresh();
  }

  void deletePlaylist(String id) {
    DatabaseService.instance.deletePlaylist(id);
    refresh();
  }
}

class PlaylistVideosNotifier extends StateNotifier<List<PlaylistVideoModel>> {
  final String playlistId;

  PlaylistVideosNotifier(this.playlistId) : super([]) {
    refresh();
  }

  void refresh() {
    state = DatabaseService.instance.getVideosForPlaylist(playlistId);
  }

  Future<void> addVideoFromUrlOrId(String input) async {
    final videoId = YouTubeMetadataService.extractVideoId(input);
    if (videoId == null) {
      throw Exception('Invalid YouTube URL or Video ID');
    }

    final metadata = await YouTubeMetadataService.instance.fetchVideoMetadata(videoId);

    final video = PlaylistVideoModel.create(
      playlistId: playlistId,
      youtubeVideoId: videoId,
      title: metadata['title']!,
      thumbnailUrl: metadata['thumbnail']!,
      channelTitle: metadata['author'],
    );

    DatabaseService.instance.addVideoToPlaylist(video);
    refresh();
  }

  void toggleWatched(String id, bool isWatched) {
    DatabaseService.instance.toggleVideoWatched(id, isWatched);
    refresh();
  }

  void updateProgress(String id, int positionSeconds, {bool? markWatched}) {
    DatabaseService.instance.updateVideoProgress(id, positionSeconds, markWatched: markWatched);
    refresh();
  }

  void deleteVideo(String id) {
    DatabaseService.instance.deleteVideo(id);
    refresh();
  }
}

final playlistsProvider =
    StateNotifierProvider<PlaylistsNotifier, List<PlaylistModel>>((ref) {
  return PlaylistsNotifier();
});

final playlistVideosProvider =
    StateNotifierProvider.family<PlaylistVideosNotifier, List<PlaylistVideoModel>, String>((ref, playlistId) {
  return PlaylistVideosNotifier(playlistId);
});
