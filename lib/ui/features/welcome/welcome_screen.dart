import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu_widgets.dart';

enum _DemoStatus { pending, approved, rejected }

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  _DemoStatus _demoStatus = _DemoStatus.pending;

  @override
  Widget build(BuildContext context) {
    final container = AppScope.of(context);
    final authVm = container.authVm;

    final (
      String statusLabel,
      StatusBadgeVariant badgeVariant,
    ) = switch (_demoStatus) {
      _DemoStatus.pending => (
        'Menunggu persetujuan',
        StatusBadgeVariant.pending,
      ),
      _DemoStatus.approved => (
        'Diterapkan (contoh)',
        StatusBadgeVariant.success,
      ),
      _DemoStatus.rejected => ('Ditolak (contoh)', StatusBadgeVariant.neutral),
    };

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'SmartSpend',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: authVm.isCloudMode
                            ? 'Supabase Cloud'
                            : 'Mode Lokal',
                        variant: authVm.isCloudMode
                            ? StatusBadgeVariant.success
                            : StatusBadgeVariant.pending,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Kelola uang saku dan rencana budget kuliah dengan tenang.',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                      height: 1.18,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Catat pemasukan dan pengeluaran harian, pantau batas budget '
                    'tiap kategori, dan tinjau usulan anggaran dari SmartSpend AI '
                    'sebelum diterapkan.',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15.5,
                      color: AppColors.textMuted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ListenableBuilder(
                    listenable: authVm,
                    builder: (context, _) {
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: <Widget>[
                          if (!authVm.isCloudMode)
                            NeuButton(
                              label: 'Coba Mode Demo',
                              icon: Icons.play_arrow_rounded,
                              size: NeuButtonSize.lg,
                              isLoading: authVm.isBusy,
                              onPressed: () async {
                                await authVm.signInDemo();
                              },
                            ),
                          NeuButton(
                            label: 'Masuk',
                            variant: authVm.isCloudMode
                                ? NeuButtonVariant.primary
                                : NeuButtonVariant.secondary,
                            size: NeuButtonSize.lg,
                            onPressed: () => context.push('/masuk'),
                          ),
                          NeuButton(
                            label: 'Buat Akun',
                            variant: NeuButtonVariant.secondary,
                            size: NeuButtonSize.lg,
                            onPressed: () => context.push('/daftar'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  // Interactive Demo Proposal Card
                  NeuCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Contoh Proposal Budget AI',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Data ilustrasi, bukan data akun Anda.',
                                    style: TextStyle(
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
                              variant: badgeVariant,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const _DemoProposalLine(
                          category: 'Makan',
                          fromAmount: 'Rp600.000',
                          toAmount: 'Rp550.000',
                        ),
                        const SizedBox(height: 8),
                        const _DemoProposalLine(
                          category: 'Transportasi',
                          fromAmount: 'Rp200.000',
                          toAmount: 'Rp250.000',
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            if (_demoStatus == _DemoStatus.pending) ...<Widget>[
                              NeuButton(
                                label: 'Setujui',
                                icon: Icons.check_rounded,
                                size: NeuButtonSize.sm,
                                onPressed: () => setState(
                                  () => _demoStatus = _DemoStatus.approved,
                                ),
                              ),
                              NeuButton(
                                label: 'Tolak',
                                icon: Icons.close_rounded,
                                variant: NeuButtonVariant.danger,
                                size: NeuButtonSize.sm,
                                onPressed: () => setState(
                                  () => _demoStatus = _DemoStatus.rejected,
                                ),
                              ),
                            ] else
                              NeuButton(
                                label: 'Ulangi',
                                icon: Icons.refresh_rounded,
                                variant: NeuButtonVariant.secondary,
                                size: NeuButtonSize.sm,
                                onPressed: () => setState(
                                  () => _demoStatus = _DemoStatus.pending,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Compact Feature Highlights
                  const Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      _FeaturePill(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Arus Kas Presisi',
                        subtitle: 'Hitungan integer sen bebas selisih.',
                      ),
                      _FeaturePill(
                        icon: Icons.tune_rounded,
                        title: 'Budget Kategori',
                        subtitle: 'Indikator Aman, Hampir habis, Terlewat.',
                      ),
                      _FeaturePill(
                        icon: Icons.verified_user_outlined,
                        title: 'Kendali Penuh',
                        subtitle: 'AI hanya mengusulkan, perubahan butuh persetujuan Anda.',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoProposalLine extends StatelessWidget {
  const _DemoProposalLine({
    required this.category,
    required this.fromAmount,
    required this.toAmount,
  });

  final String category;
  final String fromAmount;
  final String toAmount;

  @override
  Widget build(BuildContext context) {
    return NeuRaisedSmall(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              category,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
          Text(
            fromAmount,
            style: AppTheme.tabularStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 14,
              color: AppColors.textMuted,
            ),
          ),
          Text(
            toAmount,
            style: AppTheme.tabularStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return NeuRaisedSmall(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.pendingBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppColors.text),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
