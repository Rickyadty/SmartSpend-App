import 'package:material_ui/material_ui.dart';

import '../../../domain/models/agent_models.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/utils/currency.dart';
import '../../../domain/utils/date_utils.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neu_widgets.dart';

class ProposalCard extends StatefulWidget {
  const ProposalCard({
    super.key,
    required this.action,
    required this.onApprove,
    required this.onReject,
    this.onRequestRevision,
  });

  final AgentAction action;
  final Future<String?> Function(String actionId) onApprove;
  final Future<String?> Function(String actionId) onReject;
  final VoidCallback? onRequestRevision;

  @override
  State<ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends State<ProposalCard> {
  String? _submitting; // 'approve' | 'reject'
  String? _errorMessage;
  bool _isStaleBlocked = false;

  Future<void> _handleApprove() async {
    if (_submitting != null ||
        widget.action.status != ActionStatus.pending ||
        _isStaleBlocked) {
      return;
    }
    setState(() {
      _submitting = 'approve';
      _errorMessage = null;
    });
    final error = await widget.onApprove(widget.action.id);
    if (!mounted) return;
    setState(() {
      _submitting = null;
      _errorMessage = error;
      if (error != null &&
          (error.toLowerCase().contains('usang') ||
              error.toLowerCase().contains('sudah berubah') ||
              error.toLowerCase().contains('tidak tersedia'))) {
        _isStaleBlocked = true;
      }
    });
  }

  Future<void> _handleReject() async {
    if (_submitting != null || widget.action.status != ActionStatus.pending) {
      return;
    }
    setState(() {
      _submitting = 'reject';
      _errorMessage = null;
    });
    final error = await widget.onReject(widget.action.id);
    if (!mounted) return;
    setState(() {
      _submitting = null;
      _errorMessage = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final payload = action.payload;

    final (
      String statusLabel,
      StatusBadgeVariant variant,
      IconData icon,
    ) = switch (action.status) {
      ActionStatus.pending => (
        'Menunggu persetujuan',
        StatusBadgeVariant.pending,
        Icons.schedule_rounded,
      ),
      ActionStatus.approved => (
        'Disetujui',
        StatusBadgeVariant.pending,
        Icons.verified_user_outlined,
      ),
      ActionStatus.executed => (
        'Diterapkan',
        StatusBadgeVariant.success,
        Icons.check_circle_outline_rounded,
      ),
      ActionStatus.rejected => (
        'Ditolak',
        StatusBadgeVariant.neutral,
        Icons.cancel_outlined,
      ),
      ActionStatus.cancelled => (
        'Dibatalkan',
        StatusBadgeVariant.neutral,
        Icons.cancel_outlined,
      ),
      ActionStatus.failed => (
        'Gagal',
        StatusBadgeVariant.danger,
        Icons.error_outline_rounded,
      ),
    };

    var totalCurrentCents = 0;
    var totalProposedCents = 0;
    for (final item in payload.items) {
      totalCurrentCents += toCents(item.currentLimit);
      totalProposedCents += toCents(item.proposedLimit);
    }
    final totalDiffCents = totalProposedCents - totalCurrentCents;
    final isPending = action.status == ActionStatus.pending;
    final executedTime = formatDateTimeIndonesia(action.executedAt);

    return NeuCard(
      padding: const EdgeInsets.all(16),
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
                    const Text(
                      'Proposal Budget AI',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payload.periodStart.isNotEmpty &&
                              payload.periodEnd.isNotEmpty
                          ? '${formatTanggalIndonesia(payload.periodStart)} s.d. '
                                '${formatTanggalIndonesia(payload.periodEnd)}'
                          : 'Periode tidak tersedia',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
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
          const SizedBox(height: 12),
          Text(
            payload.summary,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              color: AppColors.text,
              height: 1.45,
            ),
          ),
          if (payload.assumptions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            NeuInsetContainer(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Asumsi perhitungan:',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final assumption in payload.assumptions)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• $assumption',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final item in payload.items) ...<Widget>[
            _ProposalItemRow(item: item),
            const SizedBox(height: 8),
          ],
          const Divider(color: AppColors.divider, height: 18),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Total batas budget',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Text(
                formatRupiah(fromCents(totalProposedCents)),
                style: AppTheme.tabularStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                totalDiffCents == 0
                    ? '(tetap)'
                    : '(${totalDiffCents > 0 ? '+' : ''}${formatRupiah(fromCents(totalDiffCents))})',
                style: AppTheme.tabularStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: totalDiffCents > 0
                      ? AppColors.warning
                      : totalDiffCents < 0
                      ? AppColors.success
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
          if (action.status == ActionStatus.executed &&
              executedTime != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.success),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Diterapkan pada $executedTime '
                      '(${action.executionResult?.appliedCount ?? payload.items.length} kategori).',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _isStaleBlocked
                    ? AppColors.warningBg
                    : AppColors.dangerBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _isStaleBlocked ? AppColors.warning : AppColors.danger,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    _isStaleBlocked
                        ? Icons.warning_amber_rounded
                        : Icons.error_outline_rounded,
                    size: 17,
                    color: _isStaleBlocked
                        ? AppColors.warning
                        : AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12.5,
                        color: _isStaleBlocked
                            ? AppColors.warning
                            : AppColors.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isPending || widget.onRequestRevision != null) ...<Widget>[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (isPending) ...<Widget>[
                  NeuButton(
                    label: 'Setujui & Terapkan',
                    icon: Icons.check_rounded,
                    size: NeuButtonSize.sm,
                    isLoading: _submitting == 'approve',
                    onPressed: (_submitting != null || _isStaleBlocked)
                        ? null
                        : _handleApprove,
                  ),
                  NeuButton(
                    label: 'Tolak',
                    icon: Icons.close_rounded,
                    variant: NeuButtonVariant.danger,
                    size: NeuButtonSize.sm,
                    isLoading: _submitting == 'reject',
                    onPressed: _submitting != null ? null : _handleReject,
                  ),
                ],
                if (widget.onRequestRevision != null)
                  NeuButton(
                    label: 'Minta Revisi',
                    icon: Icons.refresh_rounded,
                    variant: NeuButtonVariant.secondary,
                    size: NeuButtonSize.sm,
                    onPressed: widget.onRequestRevision,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProposalItemRow extends StatelessWidget {
  const _ProposalItemRow({required this.item});

  final BudgetProposalItem item;

  @override
  Widget build(BuildContext context) {
    final diffCents = toCents(item.difference);
    final diffColor = diffCents > 0
        ? AppColors.warning
        : diffCents < 0
        ? AppColors.success
        : AppColors.textMuted;
    final diffText = diffCents == 0
        ? 'Tetap'
        : '${diffCents > 0 ? '+' : ''}${formatRupiah(item.difference)}';

    return NeuRaisedSmall(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.categoryName,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              Text(
                diffText,
                style: AppTheme.tabularStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: diffColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: <Widget>[
              Text(
                formatRupiah(item.currentLimit),
                style: AppTheme.tabularStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              Text(
                formatRupiah(item.proposedLimit),
                style: AppTheme.tabularStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (item.reason != null &&
              item.reason!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              item.reason!,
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
