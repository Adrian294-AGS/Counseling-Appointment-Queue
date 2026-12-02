import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LiveIndicator extends StatelessWidget {
  final bool isLive;

  const LiveIndicator({super.key, required this.isLive});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final semantic = isLive ? colors.success : colors.neutral;
    return Semantics(
      label: isLive ? 'Live updates' : 'Live updates unavailable',
      child: Tooltip(
        message: 'Updates automatically every 15 seconds',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: semantic.foreground),
            const SizedBox(width: 6),
            Text(
              isLive ? 'Live' : 'Offline',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: semantic.foreground,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
