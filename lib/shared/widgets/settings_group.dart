import 'package:flutter/material.dart';

import '../../core/constants/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Trailing affordance of a [SettingsRow].
enum SettingsTrailing {
  /// A right chevron (pushes a screen).
  chevron,

  /// An external-link icon (opens a URL).
  external,

  /// Nothing.
  none,
}

/// A titled group of settings rows in one bordered card.
///
/// The title sits above the card at 13/600; rows are separated by 1 px dividers
/// and clipped by the 16 px radius, exactly as in the settings mockup.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.children, this.title, super.key});

  /// Optional group title ("Appearance", "Search defaults").
  final String? title;

  /// [SettingsRow] and [ToggleRow] children.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              title!,
              style: AppTypography.labelMd.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.border),
            boxShadow: <BoxShadow>[
              if (!colors.isDark)
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int index = 0; index < children.length; index++) ...<Widget>[
                if (index > 0) Divider(height: 1, color: colors.divider),
                children[index],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One row inside a [SettingsGroup].
///
/// A 28 px icon tile on `surface`, a 14/500 label, an optional value, and a
/// chevron or external-link affordance. Rows are at least 52 px tall with a 48 px
/// tap target when [onTap] is set.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.label,
    this.icon,
    this.value,
    this.trailing = SettingsTrailing.chevron,
    this.onTap,
    this.trailingWidget,
    this.isMonoValue = false,
    this.isEnabled = true,
    super.key,
  });

  /// Row label.
  final String label;

  /// Optional leading icon, 16 px inside a 28 px tile.
  final IconData? icon;

  /// Optional value shown before the trailing affordance.
  final String? value;

  /// Chevron, external link or nothing.
  final SettingsTrailing trailing;

  /// Tap handler.
  final VoidCallback? onTap;

  /// Replaces the value + affordance entirely (a switch, badge or custom control).
  final Widget? trailingWidget;

  /// Renders the value in mono (numbers, versions, emails).
  final bool isMonoValue;

  /// Dims the row and disables the tap.
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final IconData? trailingIcon = switch (trailing) {
      SettingsTrailing.chevron => AppIcons.chevronRight,
      SettingsTrailing.external => AppIcons.external,
      SettingsTrailing.none => null,
    };
    final TextStyle labelStyle = AppTypography.bodyMd.copyWith(
      color: colors.textPrimary,
      fontWeight: FontWeight.w500,
    );
    final TextStyle valueStyle =
        (isMonoValue ? AppTypography.monoSm : AppTypography.bodySm).copyWith(
          color: colors.textMuted,
        );

    return Semantics(
      button: isEnabled && onTap != null,
      enabled: isEnabled,
      label: label,
      value: value,
      child: Opacity(
        opacity: isEnabled ? 1 : 0.5,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          splashColor: colors.overlayPressed,
          highlightColor: colors.overlayHover,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  // A trailing value that cannot fit is shown in full on its
                  // own line instead of being ellipsized: the support address
                  // must stay readable at 320 dp and at 1.3 text scale.
                  final bool stackValue = _mustStackValue(
                    context,
                    constraints.maxWidth,
                    labelStyle,
                    valueStyle,
                    trailingIcon,
                  );
                  final Widget iconTile = icon == null
                      ? const SizedBox.shrink()
                      : Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(AppSpacing.sm),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            icon,
                            size: 16,
                            color: colors.textPrimary,
                          ),
                        );
                  final double labelIndent = icon == null
                      ? 0
                      : 28 + AppSpacing.md;

                  if (stackValue) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            if (icon != null) ...<Widget>[
                              iconTile,
                              const SizedBox(width: AppSpacing.md),
                            ],
                            Expanded(child: Text(label, style: labelStyle)),
                            if (trailingIcon != null) ...<Widget>[
                              const SizedBox(width: AppSpacing.xs),
                              Icon(
                                trailingIcon,
                                size: 16,
                                color: colors.textMuted,
                              ),
                            ],
                          ],
                        ),
                        if (value != null)
                          Padding(
                            padding: EdgeInsets.only(
                              left: labelIndent,
                              top: AppSpacing.xs,
                            ),
                            child: Text(value!, style: valueStyle),
                          ),
                      ],
                    );
                  }

                  return Row(
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        iconTile,
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(child: Text(label, style: labelStyle)),
                      if (trailingWidget != null)
                        trailingWidget!
                      else ...<Widget>[
                        if (value != null)
                          Flexible(
                            child: Text(
                              value!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: valueStyle,
                            ),
                          ),
                        if (trailingIcon != null) ...<Widget>[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            trailingIcon,
                            size: 16,
                            color: colors.textMuted,
                          ),
                        ],
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// True when the label and the value cannot share one line.
  ///
  /// Measured with the live text scaler, so 1.3 text at 320 dp stacks the value
  /// even when the same row fits at 1.0. A custom trailing widget owns its own
  /// layout and never stacks.
  bool _mustStackValue(
    BuildContext context,
    double available,
    TextStyle labelStyle,
    TextStyle valueStyle,
    IconData? trailingIcon,
  ) {
    if (value == null || trailingWidget != null) {
      return false;
    }
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double iconWidth = icon == null ? 0 : 28 + AppSpacing.md;
    final double trailingWidth = trailingIcon == null
        ? 0
        : 16 + AppSpacing.xs;
    final double needed =
        iconWidth +
        _measure(context, label, labelStyle, scaler) +
        AppSpacing.sm +
        _measure(context, value!, valueStyle, scaler) +
        trailingWidth;
    return needed > available;
  }

  double _measure(
    BuildContext context,
    String text,
    TextStyle style,
    TextScaler scaler,
  ) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }
}
