import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/budget.dart';
import '../../../../domain/utils/currency.dart';
import '../../../../domain/utils/date_utils.dart';
import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/budget_progress_item.dart';
import '../../../core/widgets/neu_widgets.dart';
import 'budget_form_sheet.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _openForm(
    BuildContext context, {
    BudgetUsageItem? existing,
  }) async {
    final vm = AppScope.of(context).budgetsVm;
    if (vm.expenseCategories.isEmpty) {
      await vm.load();
    }
    if (!context.mounted) return;
    await showBudgetFormSheet(
      context: context,
      expenseCategories: vm.expenseCategories,
      defaultPeriod: vm.period,
      existing: existing,
      onSave:
          ({
            required categoryId,
            required limitAmount,
            required periodStart,
            required periodEnd,
          }) {
            if (existing != null) {
              return vm.updateBudget(
                id: existing.id,
                limitAmount: limitAmount,
                periodStart: periodStart,
                periodEnd: periodEnd,
              );
            }
            return vm.createBudget(
              categoryId: categoryId,
              limitAmount: limitAmount,
              periodStart: periodStart,
              periodEnd: periodEnd,
            );
          },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetUsageItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Budget?'),
        content: Text(
          'Budget kategori "${item.categoryName}" sebesar '
          '${formatRupiah(item.limitAmount)} akan dihapus.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final err = await AppScope.of(context).budgetsVm.deleteBudget(item.id);
      if (err != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).budgetsVm;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final summary = vm.summary;
        final isOver = summary.totalRemaining < 0;

        return RefreshIndicator(
          color: AppColors.text,
          backgroundColor: AppColors.bg,
          onRefresh: () => vm.load(),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              appShellTopPadding(context),
              16,
              116,
            ),
            children: <Widget>[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Budget Kategori',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        'Periode: ${formatBulanIndonesia(vm.period)}',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  PeriodSelectorBar(
                    period: vm.period,
                    onChanged: (next) => vm.load(targetPeriod: next),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  NeuButton(
                    label: 'Tambah Budget',
                    icon: Icons.add_rounded,
                    size: NeuButtonSize.sm,
                    onPressed: () => _openForm(context),
                  ),
                  NeuButton(
                    label: 'Susun dengan AI',
                    icon: Icons.auto_awesome_outlined,
                    variant: NeuButtonVariant.secondary,
                    size: NeuButtonSize.sm,
                    onPressed: () => context.go('/assistant'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Overview KPIs
              Row(
                children: <Widget>[
                  Expanded(
                    child: KpiMetricCard(
                      title: 'Total Batas',
                      value: formatRupiah(summary.totalLimit),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiMetricCard(
                      title: 'Total Terpakai',
                      value: formatRupiah(summary.totalSpent),
                      subtitle: formatPercentId(summary.overallUsagePercentage),
                      valueColor: summary.overallUsagePercentage > 100
                          ? AppColors.danger
                          : AppColors.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              KpiMetricCard(
                title: isOver ? 'Melebihi Total' : 'Sisa Budget',
                value: formatRupiah(summary.totalRemaining.abs()),
                subtitle:
                    '${summary.safeCount} aman • ${summary.warningCount} hampir habis • '
                    '${summary.overCount} terlewat',
                valueColor: isOver ? AppColors.danger : AppColors.success,
              ),
              const SizedBox(height: 18),

              if (vm.errorMessage != null) ...<Widget>[
                ErrorBanner(
                  message: vm.errorMessage!,
                  onRetry: () => vm.load(),
                ),
                const SizedBox(height: 12),
              ],

              if (vm.isLoading && vm.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.text),
                  ),
                )
              else if (vm.items.isEmpty)
                EmptyStateBox(
                  icon: Icons.pie_chart_outline_rounded,
                  message:
                      'Belum ada budget untuk ${formatBulanIndonesia(vm.period)}.',
                  actionLabel: 'Tambah Budget',
                  onAction: () => _openForm(context),
                )
              else
                Column(
                  children: vm.items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BudgetProgressItemWidget(
                        item: item,
                        onEdit: () => _openForm(context, existing: item),
                        onDelete: () => _confirmDelete(context, item),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}
