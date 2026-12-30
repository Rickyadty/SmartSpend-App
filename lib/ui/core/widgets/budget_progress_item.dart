import 'package:material_ui/material_ui.dart';

import '../../../domain/models/budget.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/utils/currency.dart';
import '../../../domain/utils/date_utils.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neu_widgets.dart';

class BudgetProgressItemWidget extends StatelessWidget {
  const BudgetProgressItemWidget({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
  });

  final BudgetUsageItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final (
      String statusLabel,
      StatusBadgeVariant variant,
      Color barColor,
      IconData icon,
    ) = switch (item.status) {
      BudgetStatus.safe => (
        'Aman',
        StatusBadgeVariant.success,
        AppColors.accent,
        Icons.check_circle_outline_rounded,
      ),
      BudgetStatus.warning => (
        'Hampir habis',
        StatusBadgeVariant.warning,
        AppColors.warning,
        Icons.warning_amber_rounded,
      ),
      BudgetStatus.over => (
        'Terlewat',
        StatusBadgeVariant.danger,
        AppColors.danger,
        Icons.error_outline_rounded,
      ),
    };

    final clampedRatio = (item.usagePercentage / 100.0).clamp(0.0, 1.0);
    final isOver = item.remainingAmount < 0;

    return NeuRaisedSmall(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatTanggalIndonesia(item.periodStart)} s.d. '
                      '${formatTanggalIndonesia(item.periodEnd)}',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: statusLabel,
                variant: variant,
                icon: icon,
                compact: true,
              ),
            ],
          ),
          if (onEdit != null || onDelete != null) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                if (onEdit != null)
                  NeuIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: 'Ubah budget ${item.categoryName}',
                    onPressed: onEdit,
                    size: 38,
                  ),
                if (onEdit != null && onDelete != null)
                  const SizedBox(width: 8),
                if (onDelete != null)
                  NeuIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Hapus budget ${item.categoryName}',
                    color: AppColors.danger,
                    onPressed: onDelete,
                    size: 38,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Semantics(
            label:
                'Pemakaian budget ${item.categoryName} ${formatPercentId(item.usagePercentage)}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 12,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFD2D6E4),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: clampedRatio),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              Text(
                '${formatRupiah(item.spentAmount)} / '
                '${formatRupiah(item.limitAmount)} '
                '(${formatPercentId(item.usagePercentage)})',
                style: AppTheme.tabularStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                isOver
                    ? 'Melebihi ${formatRupiah(item.remainingAmount.abs())}'
                    : 'Sisa ${formatRupiah(item.remainingAmount)}',
                style: AppTheme.tabularStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isOver ? AppColors.danger : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
