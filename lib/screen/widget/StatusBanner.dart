// lib/core/ui/status_banner.dart
import 'package:flutter/material.dart';

class StatusBanner extends StatelessWidget {
  final String message;
  final Color? color;
  const StatusBanner({super.key, required this.message, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ]),
    );
  }
}