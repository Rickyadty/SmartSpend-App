import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/neu_widgets.dart';
import '../../../core/widgets/proposal_card.dart';
import '../view_models/approvals_view_model.dart';

class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).approvalsVm;

    const tabs = <({ApprovalFilter key, String label})>[
      (key: ApprovalFilter.pending, label: 'Menunggu'),
      (key: ApprovalFilter.all, label: 'Semua'),
      (key: ApprovalFilter.executed, label: 'Diterapkan'),
      (key: ApprovalFilter.rejected, label: 'Ditolak'),
      (key: ApprovalFilter.failed, label: 'Gagal'),
    ];

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final visible = vm.visibleActions;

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
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Persetujuan Proposal',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        'Tinjau, setujui, atau tolak usulan budget dari SmartSpend AI.',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      NeuButton(
                        label: vm.isLoading ? 'Memuat...' : 'Muat Ulang',
                        icon: Icons.refresh_rounded,
                        variant: NeuButtonVariant.secondary,
                        size: NeuButtonSize.sm,
                        onPressed: vm.isLoading ? null : () => vm.load(),
                      ),
                      NeuButton(
                        label: 'Tanya AI',
                        icon: Icons.forum_outlined,
                        size: NeuButtonSize.sm,
                        onPressed: () => context.go('/assistant'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: tabs.map((tab) {
                    final selected = vm.filter == tab.key;
                    final count = vm.countFor(tab.key);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${tab.label} ($count)'),
                        selected: selected,
                        selectedColor: AppColors.text,
                        backgroundColor: AppColors.bg,
                        labelStyle: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.text,
                        ),
                        onSelected: (_) => vm.setFilter(tab.key),
                      ),
                    );
                  }).toList(),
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

              if (vm.isLoading && vm.actions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.text),
                  ),
                )
              else if (visible.isEmpty)
                EmptyStateBox(
                  icon: Icons.fact_check_outlined,
                  message: vm.filter == ApprovalFilter.pending
                      ? 'Tidak ada proposal yang menunggu persetujuan saat ini.'
                      : 'Tidak ada proposal pada kategori filter ini.',
                  actionLabel: 'Susun Proposal di AI',
                  onAction: () => context.go('/assistant'),
                )
              else
                Column(
                  children: visible.map((action) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ProposalCard(
                        action: action,
                        onApprove: (id) async => (await vm.approve(id)).error,
                        onReject: (id) async => (await vm.reject(id)).error,
                        onRequestRevision: () => context.go(
                          '/assistant?revisi=${Uri.encodeComponent(action.id)}',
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
