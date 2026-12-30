import 'package:material_ui/material_ui.dart';

import '../../../domain/utils/date_utils.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Raised Neumorphic card (`radius: 16`).
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 16,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: AppColors.raised,
      ),
      child: child,
    );
  }
}

/// Smaller raised Neumorphic container (`radius: 12`).
class NeuRaisedSmall extends StatelessWidget {
  const NeuRaisedSmall({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius = 12,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: AppColors.raisedSm,
      ),
      child: child,
    );
  }
}

/// Recessed Neumorphic inset surface simulated with subtle directional shading.
class NeuInsetContainer extends StatelessWidget {
  const NeuInsetContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius = 12,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? const Color(0xFFD0D4E2)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFD6D9E5),
            Color(0xFFE4E6EF),
            Color(0xFFEEF0F6),
          ],
          stops: <double>[0.0, 0.42, 1.0],
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

enum NeuButtonVariant { primary, secondary, danger, ghost }

enum NeuButtonSize { sm, md, lg }

class NeuButton extends StatelessWidget {
  const NeuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = NeuButtonVariant.primary,
    this.size = NeuButtonSize.md,
    this.isLoading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final NeuButtonVariant variant;
  final NeuButtonSize size;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final minHeight = switch (size) {
      NeuButtonSize.sm => 42.0,
      NeuButtonSize.md => 46.0,
      NeuButtonSize.lg => 50.0,
    };
    final fontSize = switch (size) {
      NeuButtonSize.sm => 13.5,
      NeuButtonSize.md => 15.0,
      NeuButtonSize.lg => 16.0,
    };
    final hPad = switch (size) {
      NeuButtonSize.sm => 12.0,
      NeuButtonSize.md => 16.0,
      NeuButtonSize.lg => 22.0,
    };

    final bgColor = switch (variant) {
      NeuButtonVariant.primary => AppColors.text,
      NeuButtonVariant.secondary => AppColors.bg,
      NeuButtonVariant.danger => AppColors.bg,
      NeuButtonVariant.ghost => Colors.transparent,
    };
    final fgColor = switch (variant) {
      NeuButtonVariant.primary => Colors.white,
      NeuButtonVariant.secondary => AppColors.text,
      NeuButtonVariant.danger => AppColors.danger,
      NeuButtonVariant.ghost => AppColors.text,
    };
    final border = switch (variant) {
      NeuButtonVariant.primary => null,
      NeuButtonVariant.secondary => Border.all(color: AppColors.border),
      NeuButtonVariant.danger => Border.all(color: AppColors.danger),
      NeuButtonVariant.ghost => null,
    };
    final shadows = switch (variant) {
      NeuButtonVariant.secondary ||
      NeuButtonVariant.danger => enabled ? AppColors.raisedSm : null,
      NeuButtonVariant.primary =>
        enabled
            ? const <BoxShadow>[
                BoxShadow(
                  color: Color(0x330A1F4D),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ]
            : null,
      NeuButtonVariant.ghost => null,
    };

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading) ...<Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...<Widget>[
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled || isLoading ? 1.0 : 0.55,
      child: Container(
        constraints: BoxConstraints(
          minHeight: minHeight,
          minWidth: expand ? double.infinity : 0,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: border,
          boxShadow: shadows,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 10),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class NeuIconButton extends StatelessWidget {
  const NeuIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.text,
    this.isActive = false,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final bool isActive;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: isActive
            ? NeuInsetContainer(
                padding: EdgeInsets.zero,
                borderRadius: 12,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: onPressed,
                      borderRadius: BorderRadius.circular(12),
                      child: Icon(icon, size: 20, color: color),
                    ),
                  ),
                ),
              )
            : Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppColors.raisedSm,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onPressed,
                    borderRadius: BorderRadius.circular(12),
                    child: Icon(icon, size: 20, color: color),
                  ),
                ),
              ),
      ),
    );
  }
}

class NeuTextField extends StatelessWidget {
  const NeuTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.prefixText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.readOnly = false,
    this.onTap,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? errorText;
  final String? prefixText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: obscureText ? 1 : maxLines,
          minLines: minLines,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: textInputAction,
          readOnly: readOnly,
          onTap: onTap,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 15,
            color: AppColors.text,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            prefixText: prefixText,
            prefixStyle: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 19, color: AppColors.textMuted)
                : null,
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

enum StatusBadgeVariant { neutral, success, warning, danger, pending }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.variant = StatusBadgeVariant.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusBadgeVariant variant;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (variant) {
      StatusBadgeVariant.neutral => (AppColors.neutralBg, AppColors.text),
      StatusBadgeVariant.success => (AppColors.successBg, AppColors.success),
      StatusBadgeVariant.warning => (AppColors.warningBg, AppColors.warning),
      StatusBadgeVariant.danger => (AppColors.dangerBg, AppColors.danger),
      StatusBadgeVariant.pending => (AppColors.pendingBg, AppColors.text),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: variant == StatusBadgeVariant.neutral ? AppColors.border : fg,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: compact ? 13 : 15, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: compact ? 12 : 13,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: AppColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  message,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.5,
                    color: AppColors.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (onRetry != null) ...<Widget>[
                  const SizedBox(height: 8),
                  NeuButton(
                    label: 'Coba Lagi',
                    size: NeuButtonSize.sm,
                    variant: NeuButtonVariant.danger,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateBox extends StatelessWidget {
  const EmptyStateBox({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return NeuInsetContainer(
      padding: const EdgeInsets.all(22),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 32, color: AppColors.textMuted),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 14),
              NeuButton(
                label: actionLabel!,
                size: NeuButtonSize.sm,
                icon: Icons.add_rounded,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Mobile-friendly `< Desember 2026 >` stepper with modal month/year picker.
class PeriodSelectorBar extends StatelessWidget {
  const PeriodSelectorBar({
    super.key,
    required this.period,
    required this.onChanged,
  });

  final String period;
  final ValueChanged<String> onChanged;

  Future<void> _openMonthPicker(BuildContext context) async {
    final parts = period.split('-');
    var selectedYear = int.tryParse(parts.first) ?? DateTime.now().year;
    final selectedMonth = parts.length > 1
        ? (int.tryParse(parts[1]) ?? DateTime.now().month)
        : 1;

    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Tahun sebelumnya',
                    onPressed: () => setState(() => selectedYear -= 1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    '$selectedYear',
                    style: AppTheme.tabularStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tahun berikutnya',
                    onPressed: () => setState(() => selectedYear += 1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              content: SizedBox(
                width: 280,
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.0,
                  ),
                  itemBuilder: (context, index) {
                    final monthNum = index + 1;
                    final value =
                        '$selectedYear-${monthNum.toString().padLeft(2, '0')}';
                    final isSelected =
                        value ==
                        '${parts.first}-${selectedMonth.toString().padLeft(2, '0')}';
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(ctx).pop(value),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.text : AppColors.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.text
                                : AppColors.divider,
                          ),
                        ),
                        child: Text(
                          months[index],
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.text,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            );
          },
        );
      },
    );

    if (picked != null && picked != period) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NeuRaisedSmall(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      borderRadius: 14,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Bulan sebelumnya',
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: EdgeInsets.zero,
            onPressed: () => onChanged(shiftMonth(period, -1)),
            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.text),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _openMonthPicker(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 15,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    formatBulanIndonesia(period),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            padding: EdgeInsets.zero,
            onPressed: () => onChanged(shiftMonth(period, 1)),
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact KPI summary card used on Dashboard, Transactions, and Budgets.
class KpiMetricCard extends StatelessWidget {
  const KpiMetricCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.valueColor = AppColors.text,
    this.iconBgColor = AppColors.pendingBg,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color valueColor;
  final Color iconBgColor;

  @override
  Widget build(BuildContext context) {
    return NeuCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 17, color: valueColor),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.tabularStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
