// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'custom_button.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry case final retry?) ...[
            const SizedBox(height: 12),
            CustomButton(label: 'Retry', onPressed: retry),
          ],
        ],
      ),
    ),
  );
}
