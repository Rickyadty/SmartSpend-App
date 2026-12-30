import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/agent_models.dart';
import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/neu_widgets.dart';
import '../../../core/widgets/proposal_card.dart';

const List<String> _examplePrompts = <String>[
  'Analisis pengeluaran saya bulan ini dan buatkan rencana anggaran bulan depan agar saya bisa menabung.',
  'Evaluasi pemakaian budget kategori saya bulan ini.',
  'Hitung berapa kapasitas tabungan saya bulan ini.',
];

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.revisionActionId});

  final String? revisionActionId;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();
  String? _loadedRevisionId;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoadRevision();
  }

  @override
  void didUpdateWidget(AssistantScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revisionActionId != oldWidget.revisionActionId) {
      _maybeLoadRevision();
    }
  }

  Future<void> _maybeLoadRevision() async {
    final revId = widget.revisionActionId;
    if (revId == null || revId.isEmpty || revId == _loadedRevisionId) {
      return;
    }
    _loadedRevisionId = revId;
    final prompt = await AppScope.of(context).assistantVm
        .buildRevisionPrompt(revId);
    if (prompt != null && mounted) {
      setState(() => _inputCtrl.text = prompt);
      _focusNode.requestFocus();
    }
  }

  void _prefillRevisionFromAction(AgentAction action) {
    final periodText =
        action.payload.periodStart.isNotEmpty &&
            action.payload.periodEnd.isNotEmpty
        ? '${action.payload.periodStart} s.d. ${action.payload.periodEnd}'
        : 'periode terkait';
    setState(() {
      _inputCtrl.text =
          'Tolong revisi proposal budget untuk periode $periodText. '
          'Sesuaikan kembali batas kategori agar lebih realistis.';
    });
    _focusNode.requestFocus();
  }

  Future<void> _send([String? overrideText]) async {
    final text = overrideText ?? _inputCtrl.text;
    final vm = AppScope.of(context).assistantVm;
    final sent = await vm.sendInstruction(text);
    if (sent && mounted) {
      _inputCtrl.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.of(context).assistantVm;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final isLive = vm.isLiveGeminiConfigured;
        return Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                controller: _scrollCtrl,
                padding: EdgeInsets.fromLTRB(
                  16,
                  appShellTopPadding(context),
                  16,
                  16,
                ),
                children: <Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: <Widget>[
                      const Text(
                        'SmartSpend AI',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      StatusBadge(
                        label: isLive ? 'Gemini AI' : 'Analisis Lokal',
                        variant: isLive
                            ? StatusBadgeVariant.success
                            : StatusBadgeVariant.pending,
                        icon: isLive
                            ? Icons.auto_awesome_outlined
                            : Icons.memory_rounded,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isLive
                        ? 'Asisten AI aktif dengan persetujuan manual untuk setiap perubahan budget.'
                        : 'Berjalan dengan analisis deterministik lokal. Tambahkan kunci Gemini API di Pengaturan untuk AI cloud.',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Inline pending proposals
                  if (vm.pendingActions.isNotEmpty) ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Proposal Menunggu Persetujuan (${vm.pendingActions.length})',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/approvals'),
                          child: const Text(
                            'Buka halaman',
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
                    for (final action in vm.pendingActions.take(2)) ...<Widget>[
                      ProposalCard(
                        action: action,
                        onApprove: vm.approveProposal,
                        onReject: vm.rejectProposal,
                        onRequestRevision: () =>
                            _prefillRevisionFromAction(action),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],

                  // Example prompts when conversation is empty
                  if (vm.messages.isEmpty) ...<Widget>[
                    NeuCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Contoh Pertanyaan',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final prompt in _examplePrompts)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: vm.isSending
                                      ? null
                                      : () => _send(prompt),
                                  child: NeuRaisedSmall(
                                    padding: const EdgeInsets.all(12),
                                    borderColor: AppColors.divider,
                                    child: Row(
                                      children: <Widget>[
                                        const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            prompt,
                                            style: const TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 13.5,
                                              color: AppColors.text,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Conversation bubbles
                  for (final msg in vm.messages) ...<Widget>[
                    const SizedBox(height: 12),
                    _ChatBubble(
                      message: msg,
                      onApprove: vm.approveProposal,
                      onReject: vm.rejectProposal,
                      onRequestRevision: _prefillRevisionFromAction,
                    ),
                  ],

                  if (vm.isSending) ...<Widget>[
                    const SizedBox(height: 14),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: NeuRaisedSmall(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.text,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Menganalisis data keuangan...',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 13.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bottom composer (padded above floating pill nav on mobile)
            Container(
              padding: EdgeInsets.fromLTRB(
                14,
                10,
                14,
                MediaQuery.sizeOf(context).width > 720 ? 16 : 98,
              ),
              decoration: const BoxDecoration(
                color: AppColors.bg,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (vm.formError != null) ...<Widget>[
                    Text(
                      vm.formError!,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          focusNode: _focusNode,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: 'Tanya analisis atau rencana budget...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      NeuButton(
                        label: 'Kirim',
                        icon: Icons.send_rounded,
                        isLoading: vm.isSending,
                        onPressed: vm.isSending ? null : _send,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.onApprove,
    required this.onReject,
    required this.onRequestRevision,
  });

  final ChatMessage message;
  final Future<String?> Function(String actionId) onApprove;
  final Future<String?> Function(String actionId) onReject;
  final void Function(AgentAction action) onRequestRevision;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.text,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            message.content,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14.5,
              color: Colors.white,
              height: 1.45,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NeuCard(
            padding: const EdgeInsets.all(14),
            borderColor: message.isUnavailable ? AppColors.warning : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (message.isUnavailable) ...<Widget>[
                  const StatusBadge(
                    label: 'AI tidak tersedia',
                    variant: StatusBadgeVariant.warning,
                    icon: Icons.warning_amber_rounded,
                    compact: true,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  message.content,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14.5,
                    color: AppColors.text,
                    height: 1.5,
                  ),
                ),
                if (message.steps.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.steps.map((step) {
                      final (
                        StatusBadgeVariant variant,
                        IconData icon,
                      ) = switch (step.status) {
                        AgentStepStatus.completed => (
                          StatusBadgeVariant.success,
                          Icons.check_circle_outline_rounded,
                        ),
                        AgentStepStatus.blocked => (
                          StatusBadgeVariant.warning,
                          Icons.shield_outlined,
                        ),
                        AgentStepStatus.error => (
                          StatusBadgeVariant.danger,
                          Icons.error_outline_rounded,
                        ),
                      };
                      return StatusBadge(
                        label: step.label,
                        variant: variant,
                        icon: icon,
                        compact: true,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          for (final proposal in message.proposals) ...<Widget>[
            const SizedBox(height: 10),
            ProposalCard(
              action: proposal,
              onApprove: onApprove,
              onReject: onReject,
              onRequestRevision: () => onRequestRevision(proposal),
            ),
          ],
        ],
      ),
    );
  }
}
