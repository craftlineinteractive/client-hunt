import 'package:flutter/material.dart';

import '../../core/constants/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'pro_badge.dart';

/// The padlock plus Pro badge shown on a locked control.
///
/// One widget for every locked row, chip heading and filter row: a 14 px lock in
/// `textSecondary` followed by the filled [ProBadge]. Purely informational — the
/// control that owns it decides what a tap does (usually opening the paywall).
class LockBadge extends StatelessWidget {
  const LockBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(AppIcons.lock, size: 14, color: colors.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        const ProBadge(),
      ],
    );
  }
}
