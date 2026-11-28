import 'package:uuid/uuid.dart';

class PlaylistModel {
  final String id;
  final String title;
  final DateTime createdAt;

  const PlaylistModel({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  factory PlaylistModel.create({
    required String title,
  }) {
    return PlaylistModel(
      id: const Uuid().v4(),
      title: title,
      createdAt: DateTime.now(),
    );
  }

  PlaylistModel copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PlaylistModel.fromJson(Map<String, dynamic> json) => PlaylistModel(
        id: json['id'] as String,
        title: json['title'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class PlaylistVideoModel {
  final String id;
  final String playlistId;
  final String youtubeVideoId;
  final String title;
  final String thumbnailUrl;
  final String? channelTitle;
  final int durationSeconds;
  final int lastPositionSeconds;
  final bool isWatched;
  final DateTime addedAt;
  final DateTime? watchedAt;

  const PlaylistVideoModel({
    required this.id,
    required this.playlistId,
    required this.youtubeVideoId,
    required this.title,
    required this.thumbnailUrl,
    this.channelTitle,
    this.durationSeconds = 0,
    this.lastPositionSeconds = 0,
    this.isWatched = false,
    required this.addedAt,
    this.watchedAt,
  });

  factory PlaylistVideoModel.create({
    required String playlistId,
    required String youtubeVideoId,
    required String title,
    required String thumbnailUrl,
    String? channelTitle,
    int durationSeconds = 0,
  }) {
    return PlaylistVideoModel(
      id: const Uuid().v4(),
      playlistId: playlistId,
      youtubeVideoId: youtubeVideoId,
      title: title,
      thumbnailUrl: thumbnailUrl,
      channelTitle: channelTitle,
      durationSeconds: durationSeconds,
      lastPositionSeconds: 0,
      isWatched: false,
      addedAt: DateTime.now(),
    );
  }

  PlaylistVideoModel copyWith({
    String? id,
    String? playlistId,
    String? youtubeVideoId,
    String? title,
    String? thumbnailUrl,
    String? channelTitle,
    int? durationSeconds,
    int? lastPositionSeconds,
    bool? isWatched,
    DateTime? addedAt,
    DateTime? watchedAt,
  }) {
    return PlaylistVideoModel(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      youtubeVideoId: youtubeVideoId ?? this.youtubeVideoId,
      title: title ?? this.title,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      channelTitle: channelTitle ?? this.channelTitle,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
      isWatched: isWatched ?? this.isWatched,
      addedAt: addedAt ?? this.addedAt,
      watchedAt: watchedAt ?? this.watchedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'playlistId': playlistId,
        'youtubeVideoId': youtubeVideoId,
        'title': title,
        'thumbnailUrl': thumbnailUrl,
        'channelTitle': channelTitle,
        'durationSeconds': durationSeconds,
        'lastPositionSeconds': lastPositionSeconds,
        'isWatched': isWatched,
        'addedAt': addedAt.toIso8601String(),
        'watchedAt': watchedAt?.toIso8601String(),
      };

  factory PlaylistVideoModel.fromJson(Map<String, dynamic> json) =>
      PlaylistVideoModel(
        id: json['id'] as String,
        playlistId: json['playlistId'] as String,
        youtubeVideoId: json['youtubeVideoId'] as String,
        title: json['title'] as String,
        thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
        channelTitle: json['channelTitle'] as String?,
        durationSeconds: json['durationSeconds'] as int? ?? 0,
        lastPositionSeconds: json['lastPositionSeconds'] as int? ?? 0,
        isWatched: json['isWatched'] as bool? ?? false,
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
            DateTime.now(),
        watchedAt: json['watchedAt'] != null
            ? DateTime.tryParse(json['watchedAt'] as String)
            : null,
      );
}
