import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'mono_text.dart';

/// A small mono count inside a bordered pill ("42", "128").
///
/// One implementation for the Results export count, the Saved title count and
/// the Export scope rows. The mockups draw two sizes: 32 px beside a pushed title
/// and 28 px beside a tab title, so [height] and [minWidth] are parameters rather
/// than two classes.
class CountPill extends StatelessWidget {
  const CountPill({
    required this.count,
    this.height = 32,
    this.minWidth = 36,
    super.key,
  });

  /// The number to show.
  final int count;

  /// Visual height; 32 beside a pushed title, 28 beside a tab title.
  final double height;

  /// Smallest width so a single digit still reads as a pill.
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      height: height,
      constraints: BoxConstraints(minWidth: minWidth),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      alignment: Alignment.center,
      child: MonoText(
        '$count',
        style: AppTypography.monoSm,
        color: colors.textPrimary,
      ),
    );
  }
}
