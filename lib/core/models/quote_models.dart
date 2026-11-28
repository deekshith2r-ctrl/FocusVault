class QuoteModel {
  final int id;
  final String quoteKn;
  final String quoteEn;
  final String author;
  final String source;

  const QuoteModel({
    required this.id,
    required this.quoteKn,
    required this.quoteEn,
    required this.author,
    required this.source,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'quote_kn': quoteKn,
        'quote_en': quoteEn,
        'author': author,
        'source': source,
      };

  factory QuoteModel.fromJson(Map<String, dynamic> json) => QuoteModel(
        id: json['id'] as int,
        quoteKn: json['quote_kn'] as String? ?? '',
        quoteEn: json['quote_en'] as String? ?? '',
        author: json['author'] as String? ?? 'Unknown',
        source: json['source'] as String? ?? '',
      );
}

class QuoteRotationState {
  final int lastUpdatedHourEpoch;
  final int currentQuoteIndex;
  final List<int> shuffledQueue;

  const QuoteRotationState({
    required this.lastUpdatedHourEpoch,
    required this.currentQuoteIndex,
    required this.shuffledQueue,
  });

  Map<String, dynamic> toJson() => {
        'lastUpdatedHourEpoch': lastUpdatedHourEpoch,
        'currentQuoteIndex': currentQuoteIndex,
        'shuffledQueue': shuffledQueue,
      };

  factory QuoteRotationState.fromJson(Map<String, dynamic> json) =>
      QuoteRotationState(
        lastUpdatedHourEpoch: json['lastUpdatedHourEpoch'] as int? ?? 0,
        currentQuoteIndex: json['currentQuoteIndex'] as int? ?? 0,
        shuffledQueue: (json['shuffledQueue'] as List<dynamic>?)
                ?.map((e) => e as int)
                .toList() ??
            [],
      );
}
