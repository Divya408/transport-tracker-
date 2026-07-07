import 'package:flutter/material.dart';

/// Small colored dot + label showing a bus's live/offline status.
class StatusIndicator extends StatelessWidget {
  final bool isLive;

  const StatusIndicator({super.key, required this.isLive});

  @override
  Widget build(BuildContext context) {
    final color = isLive ? Colors.green : Colors.grey;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          isLive ? 'Live' : 'Offline',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
