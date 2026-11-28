import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/quotes_provider.dart';

class BilingualQuoteBanner extends ConsumerWidget {
  const BilingualQuoteBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quoteAsync = ref.watch(quotesProvider);

    return quoteAsync.when(
      loading: () => Container(
        height: 140,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBlack,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppTheme.accentGold),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (quote) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardBlack,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accentGold.withOpacity(0.35), width: 1.2),
            gradient: LinearGradient(
              colors: [
                AppTheme.accentGold.withOpacity(0.08),
                AppTheme.cardBlack,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.format_quote, color: AppTheme.accentGold, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'HOURLY MOTIVATION',
                        style: TextStyle(
                          color: AppTheme.accentGold.withOpacity(0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 18, color: AppTheme.textMuted),
                    tooltip: 'Next Quote',
                    onPressed: () {
                      ref.read(quotesProvider.notifier).nextQuote();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Kannada Quote (Prominent Kannada Noto Sans rendering)
              Text(
                quote.quoteKn,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              // English Quote / Translation
              Text(
                quote.quoteEn,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              // Author & Source Tag
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceBlack,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Text(
                      '— ${quote.author}${quote.source.isNotEmpty ? " (${quote.source})" : ""}',
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
