import 'package:flutter/material.dart';

class DashboardErrorState extends StatelessWidget {
  const DashboardErrorState({
    required this.title,
    required this.retryLabel,
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String retryLabel;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            const SizedBox(height: 8),
            Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onRetry, child: Text(retryLabel)),
            ),
          ],
        ),
      ),
    );
  }
}
