import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/app_error.dart';

/// Full-page message when nothing could be loaded.
class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final offline = error is NetworkError;
    return EmptyView(
      icon: offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: offline ? 'No connection' : 'Could not load this page',
      subtitle: offline ? 'Check your internet and try again.' : friendlyError(error),
      action: ElevatedButton.icon(
        onPressed: onRetry,
        style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Try again'),
      ),
    );
  }
}

/// Inline error banner (used inside cards/lists).
class ErrorBanner extends StatelessWidget {
  final Object error;
  final VoidCallback? onDismiss;

  const ErrorBanner({super.key, required this.error, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final c   = context.colors;
    final msg = friendlyError(error);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.short.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.short.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: c.short, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(msg,
                style: TextStyle(color: c.short, fontSize: 13)),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Icon(Icons.close_rounded, color: c.short, size: 16),
            ),
        ],
      ),
    );
  }
}

/// Centred message with an optional action, for empty lists and errors.
class EmptyView extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? action;

  const EmptyView({
    super.key,
    required this.title,
    this.subtitle = '',
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: c.t3, size: 32),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: c.t1, fontSize: 16, fontWeight: FontWeight.w600)),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.t2, fontSize: 14, height: 1.45)),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Error as a SnackBar, for a failed refresh while older data stays visible.
void showErrorSnack(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(friendlyError(error)),
      behavior: SnackBarBehavior.floating,
    ));
}
