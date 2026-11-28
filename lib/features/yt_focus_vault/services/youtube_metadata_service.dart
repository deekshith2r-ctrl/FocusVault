import 'dart:convert';
import 'package:http/http.dart' as http;

class YouTubeMetadataService {
  static final YouTubeMetadataService instance = YouTubeMetadataService._internal();

  YouTubeMetadataService._internal();

  /// Extracts the 11-character YouTube video ID from various URL formats.
  static String? extractVideoId(String input) {
    input = input.trim();
    if (input.isEmpty) return null;

    // Bare 11-char ID
    if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(input)) {
      return input;
    }

    // youtu.be/<id>
    final shortMatch = RegExp(r'youtu\.be\/([a-zA-Z0-9_-]{11})').firstMatch(input);
    if (shortMatch != null) return shortMatch.group(1);

    // youtube.com/watch?v=<id>
    final watchMatch = RegExp(r'[?&]v=([a-zA-Z0-9_-]{11})').firstMatch(input);
    if (watchMatch != null) return watchMatch.group(1);

    // youtube.com/embed/<id> or youtube.com/shorts/<id>
    final embedMatch = RegExp(r'youtube\.com\/(?:embed|shorts)\/([a-zA-Z0-9_-]{11})').firstMatch(input);
    if (embedMatch != null) return embedMatch.group(1);

    return null;
  }

  /// Fetches video title, author, and thumbnail via YouTube's public oEmbed endpoint without an API key.
  Future<Map<String, String>> fetchVideoMetadata(String videoId) async {
    final defaultThumb = 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
    final fallback = {
      'title': 'YouTube Video ($videoId)',
      'author': 'YouTube',
      'thumbnail': defaultThumb,
    };

    try {
      final oEmbedUrl = Uri.parse(
        'https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=$videoId&format=json',
      );
      final response = await http.get(oEmbedUrl).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'title': data['title'] as String? ?? fallback['title']!,
          'author': data['author_name'] as String? ?? fallback['author']!,
          'thumbnail': data['thumbnail_url'] as String? ?? defaultThumb,
        };
      }
    } catch (_) {
      // Offline or network timeout, return fallback
    }

    return fallback;
  }
}
