import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../../core/models/quote_models.dart';

class QuotesNotifier extends StateNotifier<AsyncValue<QuoteModel>> {
  QuotesNotifier() : super(const AsyncValue.loading()) {
    initAndLoadQuote();
  }

  List<QuoteModel> _allQuotes = [];

  Future<void> initAndLoadQuote() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/data/quotes_kn_en.json');
      final List<dynamic> list = jsonDecode(jsonStr);
      _allQuotes = list.map((item) => QuoteModel.fromJson(item as Map<String, dynamic>)).toList();

      if (_allQuotes.isEmpty) {
        state = AsyncValue.data(const QuoteModel(
          id: 0,
          quoteKn: 'ಕಾಯಕವೇ ಕೈಲಾಸ',
          quoteEn: 'Work is Worship',
          author: 'Basavanna',
          source: 'Vachana Sahitya',
        ));
        return;
      }

      final nowHourEpoch = DateTime.now().millisecondsSinceEpoch ~/ 3600000;
      var rotState = DatabaseService.instance.getQuoteRotationState();

      if (rotState == null || rotState.shuffledQueue.isEmpty) {
        // Generate a new non-repeating shuffled queue
        final indices = List<int>.generate(_allQuotes.length, (i) => i);
        indices.shuffle(Random());
        rotState = QuoteRotationState(
          lastUpdatedHourEpoch: nowHourEpoch,
          currentQuoteIndex: 0,
          shuffledQueue: indices,
        );
        DatabaseService.instance.saveQuoteRotationState(rotState);
      } else if (nowHourEpoch > rotState.lastUpdatedHourEpoch) {
        // Advanced by at least one hour!
        final hoursPassed = nowHourEpoch - rotState.lastUpdatedHourEpoch;
        var nextIdx = rotState.currentQuoteIndex + hoursPassed;
        var queue = List<int>.from(rotState.shuffledQueue);

        // If cycle finished, reshuffle before repeating
        if (nextIdx >= queue.length) {
          queue.shuffle(Random());
          nextIdx = nextIdx % queue.length;
        }

        rotState = QuoteRotationState(
          lastUpdatedHourEpoch: nowHourEpoch,
          currentQuoteIndex: nextIdx,
          shuffledQueue: queue,
        );
        DatabaseService.instance.saveQuoteRotationState(rotState);
      }

      final quoteIndex = rotState.shuffledQueue[rotState.currentQuoteIndex % rotState.shuffledQueue.length];
      final quote = _allQuotes[quoteIndex % _allQuotes.length];
      state = AsyncValue.data(quote);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void nextQuote() {
    if (_allQuotes.isEmpty) return;
    final nowHourEpoch = DateTime.now().millisecondsSinceEpoch ~/ 3600000;
    var rotState = DatabaseService.instance.getQuoteRotationState();

    if (rotState != null && rotState.shuffledQueue.isNotEmpty) {
      var nextIdx = rotState.currentQuoteIndex + 1;
      var queue = List<int>.from(rotState.shuffledQueue);
      if (nextIdx >= queue.length) {
        queue.shuffle(Random());
        nextIdx = 0;
      }
      rotState = QuoteRotationState(
        lastUpdatedHourEpoch: nowHourEpoch,
        currentQuoteIndex: nextIdx,
        shuffledQueue: queue,
      );
      DatabaseService.instance.saveQuoteRotationState(rotState);
      final quoteIndex = queue[nextIdx];
      state = AsyncValue.data(_allQuotes[quoteIndex % _allQuotes.length]);
    }
  }
}

final quotesProvider =
    StateNotifierProvider<QuotesNotifier, AsyncValue<QuoteModel>>((ref) {
  return QuotesNotifier();
});
