import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

// Mascot + title + optional message + optional Retry. Used by the "couldn't load" states.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.asset = 'assets/images/mascot_no_results.png', // swap for the sad mascot PNG later
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            asset,
            width: 200,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.sentiment_dissatisfied_outlined,
              size: 72,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.mutedText,
                height: 1.4,
              ),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(retryLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}