import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/yt_vault_models.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/yt_vault_provider.dart';
import 'in_app_player_screen.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  final PlaylistModel playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  ConsumerState<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allVideos = ref.watch(playlistVideosProvider(widget.playlist.id));
    final toBeWatched = allVideos.where((v) => !v.isWatched).toList();
    final watched = allVideos.where((v) => v.isWatched).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppTheme.accentGold),
            tooltip: 'Add Video',
            onPressed: () => _showAddVideoDialog(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentGold,
          labelColor: AppTheme.accentGold,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: [
            Tab(text: 'To Be Watched (${toBeWatched.length})'),
            Tab(text: 'Watched (${watched.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildVideoList(toBeWatched, isWatchedTab: false),
          _buildVideoList(watched, isWatchedTab: true),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accentGold,
        foregroundColor: AppTheme.pureBlack,
        onPressed: () => _showAddVideoDialog(context),
        child: const Icon(Icons.add_link, size: 28),
      ),
    );
  }

  Widget _buildVideoList(List<PlaylistVideoModel> videos, {required bool isWatchedTab}) {
    if (videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isWatchedTab ? Icons.check_circle_outline : Icons.ondemand_video,
              size: 48,
              color: AppTheme.borderSubtle,
            ),
            const SizedBox(height: 12),
            Text(
              isWatchedTab ? 'No videos watched yet' : 'No videos in To Be Watched',
              style: const TextStyle(color: AppTheme.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: videos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final video = videos[index];
        return _buildVideoCard(video, isWatchedTab: isWatchedTab);
      },
    );
  }

  Widget _buildVideoCard(PlaylistVideoModel video, {required bool isWatchedTab}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBlack,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          // Thumbnail & Play Button Tap
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InAppPlayerScreen(video: video),
                ),
              );
            },
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      video.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppTheme.surfaceBlack,
                        child: const Icon(Icons.video_library, color: AppTheme.textMuted, size: 40),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: AppTheme.accentGold, size: 36),
                ),
                if (video.lastPositionSeconds > 0)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Resume at ${video.lastPositionSeconds ~/ 60}:${(video.lastPositionSeconds % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(color: AppTheme.accentGold, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Info & 1-Tap Toggle
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (video.channelTitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          video.channelTitle!,
                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // 1-Tap Toggle Button
                IconButton(
                  tooltip: isWatchedTab ? 'Move to To Be Watched' : 'Mark as Watched',
                  icon: Icon(
                    isWatchedTab ? Icons.check_circle : Icons.check_circle_outline,
                    color: isWatchedTab ? AppTheme.accentGreen : AppTheme.textMuted,
                  ),
                  onPressed: () {
                    ref
                        .read(playlistVideosProvider(widget.playlist.id).notifier)
                        .toggleWatched(video.id, !video.isWatched);
                  },
                ),
                IconButton(
                  tooltip: 'Delete Video',
                  icon: const Icon(Icons.delete_outline, color: AppTheme.textMuted, size: 20),
                  onPressed: () {
                    ref
                        .read(playlistVideosProvider(widget.playlist.id).notifier)
                        .deleteVideo(video.id);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddVideoDialog(BuildContext context) {
    final urlCtrl = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add YouTube Video'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter YouTube URL or Video ID (e.g. youtu.be/... or watch?v=...):',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'https://www.youtube.com/watch?v=...',
                  prefixIcon: Icon(Icons.link, color: AppTheme.accentGold),
                ),
              ),
              if (isLoading) ...[
                const SizedBox(height: 16),
                const Center(
                  child: CircularProgressIndicator(color: AppTheme.accentGold),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      final input = urlCtrl.text.trim();
                      if (input.isNotEmpty) {
                        setDialogState(() => isLoading = true);
                        try {
                          await ref
                              .read(playlistVideosProvider(widget.playlist.id).notifier)
                              .addVideoFromUrlOrId(input);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() => isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: ${e.toString()}')),
                            );
                          }
                        }
                      }
                    },
              child: const Text('Add to Playlist'),
            ),
          ],
        ),
      ),
    );
  }
}
