import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/enums.dart';
import '../../../../domain/utils/currency.dart';
import '../../../../domain/utils/date_utils.dart';
import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/budget_progress_item.dart';
import '../../../core/widgets/expense_breakdown_chart.dart';
import '../../../core/widgets/neu_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final container = AppScope.of(context);
    final vm = container.dashboardVm;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final data = vm.data;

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
              // Header
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Dashboard',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data != null
                            ? 'Halo, ${data.profile.displayName}. '
                                  'Uang saku: ${formatRupiah(data.profile.monthlyAllowance)}'
                            : 'Memuat ringkasan keuangan...',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14.5,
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
              const SizedBox(height: 18),

              if (vm.errorMessage != null) ...<Widget>[
                ErrorBanner(
                  message: vm.errorMessage!,
                  onRetry: () => vm.load(),
                ),
                const SizedBox(height: 16),
              ],

              if (vm.isLoading && data == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.text),
                  ),
                )
              else if (data != null) ...<Widget>[
                // KPI Cards (Responsive LayoutBuilder)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final netColor = data.summary.netCashFlow >= 0
                        ? AppColors.success
                        : AppColors.danger;
                    final netBg = data.summary.netCashFlow >= 0
                        ? AppColors.successBg
                        : AppColors.dangerBg;
                    final cards = <Widget>[
                      KpiMetricCard(
                        title: 'Pemasukan',
                        value: formatRupiah(data.summary.totalIncome),
                        subtitle: formatBulanIndonesia(data.period),
                        icon: Icons.south_west_rounded,
                        valueColor: AppColors.success,
                        iconBgColor: AppColors.successBg,
                      ),
                      KpiMetricCard(
                        title: 'Pengeluaran',
                        value: formatRupiah(data.summary.totalExpense),
                        subtitle: '${data.summary.count} transaksi tercatat',
                        icon: Icons.north_east_rounded,
                        valueColor: AppColors.danger,
                        iconBgColor: AppColors.dangerBg,
                      ),
                      KpiMetricCard(
                        title: 'Arus Kas Bersih',
                        value: formatRupiah(data.summary.netCashFlow),
                        subtitle: data.summary.netCashFlow >= 0
                            ? 'Surplus bulan ini'
                            : 'Defisit bulan ini',
                        icon: Icons.account_balance_wallet_outlined,
                        valueColor: netColor,
                        iconBgColor: netBg,
                      ),
                    ];
                    if (constraints.maxWidth >= 680) {
                      return Row(
                        children: <Widget>[
                          for (var i = 0; i < cards.length; i++) ...<Widget>[
                            Expanded(child: cards[i]),
                            if (i < cards.length - 1) const SizedBox(width: 12),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(child: cards[0]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[1]),
                          ],
                        ),
                        const SizedBox(height: 12),
                        cards[2],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),

                // Expense Breakdown Chart Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Distribusi Pengeluaran',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Periode ${formatBulanIndonesia(data.period)}. '
                        'Ketuk batang untuk detail nominal.',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ExpenseBreakdownChart(items: data.expenseBreakdown),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Active Budgets Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Budget Aktif',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/budgets'),
                            child: const Text(
                              'Lihat semua',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (data.budgetItems.isEmpty)
                        EmptyStateBox(
                          icon: Icons.pie_chart_outline_rounded,
                          message:
                              'Belum ada budget kategori untuk ${formatBulanIndonesia(data.period)}.',
                          actionLabel: 'Atur Budget',
                          onAction: () => context.go('/budgets'),
                        )
                      else
                        Column(
                          children: data.budgetItems.take(4).map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: BudgetProgressItemWidget(item: item),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Recent Transactions Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Transaksi Terbaru',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/transactions'),
                            child: const Text(
                              'Semua',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (data.recentTransactions.isEmpty)
                        EmptyStateBox(
                          icon: Icons.receipt_long_outlined,
                          message:
                              'Belum ada transaksi pada ${formatBulanIndonesia(data.period)}.',
                          actionLabel: 'Tambah Transaksi',
                          onAction: () => context.go('/transactions?tambah=1'),
                        )
                      else
                        Column(
                          children: <Widget>[
                            for (
                              var i = 0;
                              i < data.recentTransactions.length;
                              i++
                            ) ...<Widget>[
                              Builder(
                                builder: (context) {
                                  final tx = data.recentTransactions[i];
                                  final isIncome =
                                      tx.type == TransactionType.income;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                tx.categoryName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTheme.fontFamily,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.text,
                                                ),
                                              ),
                                              Text(
                                                tx.description.isNotEmpty
                                                    ? tx.description
                                                    : (isIncome
                                                          ? 'Pemasukan'
                                                          : 'Pengeluaran'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTheme.fontFamily,
                                                  fontSize: 13,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                              Text(
                                                formatTanggalIndonesia(
                                                  tx.transactionDate,
                                                ),
                                                style: const TextStyle(
                                                  fontFamily:
                                                      AppTheme.fontFamily,
                                                  fontSize: 12,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          formatSignedRupiah(
                                            tx.amount,
                                            tx.type,
                                          ),
                                          style: AppTheme.tabularStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: isIncome
                                                ? AppColors.success
                                                : AppColors.danger,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              if (i < data.recentTransactions.length - 1)
                                const Divider(
                                  color: AppColors.divider,
                                  height: 1,
                                ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
