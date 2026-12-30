import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/enums.dart';
import '../../../../domain/models/transaction.dart';
import '../../../../domain/utils/currency.dart';
import '../../../../domain/utils/date_utils.dart';
import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/neu_widgets.dart';
import 'category_manager_sheet.dart';
import 'transaction_form_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.autoOpenAdd = false});

  final bool autoOpenAdd;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  bool _handledAutoOpen = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeAutoOpenAdd();
  }

  @override
  void didUpdateWidget(TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoOpenAdd && !oldWidget.autoOpenAdd) {
      _handledAutoOpen = false;
      _maybeAutoOpenAdd();
    }
  }

  void _maybeAutoOpenAdd() {
    if (widget.autoOpenAdd && !_handledAutoOpen) {
      _handledAutoOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openAddSheet();
        // Clear `?tambah=1` query param so reloading doesn't reopen sheet.
        context.go('/transactions');
      });
    }
  }

  Future<void> _openAddSheet({TransactionModel? existing}) async {
    final vm = AppScope.of(context).transactionsVm;
    if (vm.categories.isEmpty) {
      await vm.load();
    }
    if (!mounted) return;
    await showTransactionFormSheet(
      context: context,
      categories: vm.categories,
      existing: existing,
      onSave:
          ({
            required type,
            required categoryId,
            required amount,
            required description,
            required transactionDate,
          }) {
            if (existing != null) {
              return vm.updateTransaction(
                id: existing.id,
                type: type,
                categoryId: categoryId,
                amount: amount,
                description: description,
                transactionDate: transactionDate,
              );
            }
            return vm.createTransaction(
              type: type,
              categoryId: categoryId,
              amount: amount,
              description: description,
              transactionDate: transactionDate,
            );
          },
    );
  }

  Future<void> _confirmDelete(TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Transaksi "${tx.categoryName}" sebesar '
          '${formatRupiah(tx.amount)} pada '
          '${formatTanggalIndonesia(tx.transactionDate)} akan dihapus permanen.',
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
    if (confirmed == true && mounted) {
      final err = await AppScope.of(context).transactionsVm
          .deleteTransaction(tx.id);
      if (err != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).transactionsVm;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final filterCats = vm.typeFilter == null
            ? vm.categories
            : vm.categories.where((c) => c.type == vm.typeFilter).toList();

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
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: <Widget>[
                  const Text(
                    'Transaksi',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  PeriodSelectorBar(
                    period: vm.period,
                    onChanged: (next) => vm.setPeriod(next),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  NeuButton(
                    label: 'Tambah Transaksi',
                    icon: Icons.add_rounded,
                    size: NeuButtonSize.sm,
                    onPressed: () => _openAddSheet(),
                  ),
                  NeuButton(
                    label: 'Kelola Kategori',
                    icon: Icons.label_outline_rounded,
                    variant: NeuButtonVariant.secondary,
                    size: NeuButtonSize.sm,
                    onPressed: () => showCategoryManagerSheet(
                      context: context,
                      viewModel: vm,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Summary KPIs
              Row(
                children: <Widget>[
                  Expanded(
                    child: KpiMetricCard(
                      title: 'Pemasukan',
                      value: formatRupiah(vm.summary.totalIncome),
                      valueColor: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiMetricCard(
                      title: 'Pengeluaran',
                      value: formatRupiah(vm.summary.totalExpense),
                      valueColor: AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              KpiMetricCard(
                title: 'Arus Kas Bersih',
                value: formatRupiah(vm.summary.netCashFlow),
                subtitle: '${vm.summary.count} transaksi pada filter aktif',
                valueColor: vm.summary.netCashFlow >= 0
                    ? AppColors.success
                    : AppColors.danger,
              ),
              const SizedBox(height: 16),

              // Filters
              NeuCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (val) => vm.setSearchQuery(val),
                      decoration: InputDecoration(
                        hintText: 'Cari catatan atau kategori...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  vm.setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: vm.typeFilter == null,
                          onSelected: (_) => vm.setTypeFilter(null),
                        ),
                        ChoiceChip(
                          label: const Text('Pemasukan'),
                          selected: vm.typeFilter == TransactionType.income,
                          onSelected: (_) =>
                              vm.setTypeFilter(TransactionType.income),
                        ),
                        ChoiceChip(
                          label: const Text('Pengeluaran'),
                          selected: vm.typeFilter == TransactionType.expense,
                          onSelected: (_) =>
                              vm.setTypeFilter(TransactionType.expense),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      key: ValueKey<String>(
                        'filter-cat-${vm.typeFilter?.value ?? 'all'}-${vm.categoryFilterId ?? 'all'}',
                      ),
                      isExpanded: true,
                      initialValue:
                          filterCats.any((c) => c.id == vm.categoryFilterId)
                          ? vm.categoryFilterId
                          : null,
                      dropdownColor: AppColors.bg,
                      decoration: const InputDecoration(
                        labelText: 'Filter Kategori',
                      ),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'Semua Kategori',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...filterCats.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) => vm.setCategoryFilter(val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (vm.errorMessage != null) ...<Widget>[
                ErrorBanner(
                  message: vm.errorMessage!,
                  onRetry: () => vm.load(),
                ),
                const SizedBox(height: 12),
              ],

              if (vm.isLoading && vm.transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.text),
                  ),
                )
              else if (vm.transactions.isEmpty)
                EmptyStateBox(
                  icon: Icons.receipt_long_outlined,
                  message: 'Belum ada transaksi yang sesuai filter ini.',
                  actionLabel: 'Tambah Transaksi',
                  onAction: () => _openAddSheet(),
                )
              else
                Column(
                  children: vm.transactions.map((tx) {
                    final isIncome = tx.type == TransactionType.income;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: NeuRaisedSmall(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    tx.categoryName,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tx.description.isNotEmpty
                                        ? tx.description
                                        : (isIncome
                                              ? 'Pemasukan'
                                              : 'Pengeluaran'),
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 13.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatTanggalIndonesia(tx.transactionDate),
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Text(
                                  formatSignedRupiah(tx.amount, tx.type),
                                  style: AppTheme.tabularStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: isIncome
                                        ? AppColors.success
                                        : AppColors.danger,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    NeuIconButton(
                                      icon: Icons.edit_outlined,
                                      tooltip: 'Ubah transaksi',
                                      size: 36,
                                      onPressed: () =>
                                          _openAddSheet(existing: tx),
                                    ),
                                    const SizedBox(width: 8),
                                    NeuIconButton(
                                      icon: Icons.delete_outline_rounded,
                                      tooltip: 'Hapus transaksi',
                                      color: AppColors.danger,
                                      size: 36,
                                      onPressed: () => _confirmDelete(tx),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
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
