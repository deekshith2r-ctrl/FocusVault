import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../core/models/yt_vault_models.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/yt_vault_provider.dart';

class InAppPlayerScreen extends ConsumerStatefulWidget {
  final PlaylistVideoModel video;

  const InAppPlayerScreen({super.key, required this.video});

  @override
  ConsumerState<InAppPlayerScreen> createState() => _InAppPlayerScreenState();
}

class _InAppPlayerScreenState extends ConsumerState<InAppPlayerScreen> {
  late YoutubePlayerController _controller;
  double _currentSpeed = 1.0;
  final speeds = [1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  void initState() {
    super.initState();
    // Resume from lastPositionSeconds if > 5 seconds
    final startSec = widget.video.lastPositionSeconds > 5
        ? widget.video.lastPositionSeconds.toDouble()
        : 0.0;

    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.video.youtubeVideoId,
      autoPlay: true,
      startSeconds: startSec,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        mute: false,
      ),
    );
  }

  @override
  void dispose() {
    _saveProgress();
    _controller.close();
    super.dispose();
  }

  void _saveProgress() {
    // Save position before exit
    try {
      final posSec = _controller.currentTime.round();
      final totalSec = _controller.duration.round();
      bool autoWatched = false;
      if (totalSec > 0 && (posSec / totalSec) >= 0.90) {
        autoWatched = true;
      }
      ref.read(playlistVideosProvider(widget.video.playlistId).notifier).updateProgress(
            widget.video.id,
            posSec,
            markWatched: autoWatched ? true : null,
          );
    } catch (_) {
      // Best-effort position persistence
    }
  }

  void _skip(int seconds) {
    try {
      final cur = _controller.currentTime;
      final target = (cur + seconds).clamp(0.0, _controller.duration);
      _controller.seekTo(seconds: target);
    } catch (_) {}
  }

  void _setSpeed(double speed) {
    setState(() => _currentSpeed = speed);
    try {
      _controller.setPlaybackRate(speed);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerScaffold(
      controller: _controller,
      aspectRatio: 16 / 9,
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.video.title,
              style: const TextStyle(fontSize: 15),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // In-App Player Frame
              player,

              // Distraction-Free Study Controls
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.video.title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.video.channelTitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.video.channelTitle!,
                        style: const TextStyle(color: AppTheme.accentGold, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Quick Skip +/- 10s & Speed Controls Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _skip(-10),
                          icon: const Icon(Icons.replay_10, size: 20),
                          label: const Text('-10s'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.borderSubtle),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _skip(10),
                          icon: const Icon(Icons.forward_10, size: 20),
                          label: const Text('+10s'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.borderSubtle),
                          ),
                        ),
                        // Mark Watched Button
                        ElevatedButton.icon(
                          onPressed: () {
                            ref
                                .read(playlistVideosProvider(widget.video.playlistId).notifier)
                                .toggleWatched(widget.video.id, true);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Video marked as Watched!')),
                            );
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Mark Watched'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGreen,
                            foregroundColor: AppTheme.pureBlack,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Playback Speed Selector
                    const Text(
                      'Playback Speed',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: speeds.map((s) {
                        final isSel = _currentSpeed == s;
                        return ChoiceChip(
                          selected: isSel,
                          backgroundColor: AppTheme.cardBlack,
                          selectedColor: AppTheme.accentGold.withOpacity(0.2),
                          side: BorderSide(
                            color: isSel ? AppTheme.accentGold : AppTheme.borderSubtle,
                          ),
                          label: Text(
                            '${s}x',
                            style: TextStyle(
                              color: isSel ? AppTheme.accentGold : AppTheme.textSecondary,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                          ),
                          onSelected: (_) => _setSpeed(s),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Distraction-Free Notice
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBlack,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.shield_outlined, color: AppTheme.accentGold, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Distraction-Free Mode Active. Comments, algorithmic recommendations, and external redirects are blocked.',
                              style: TextStyle(color: AppTheme.textMuted, fontSize: 12, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
