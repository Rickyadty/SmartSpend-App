import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/utils/currency.dart';
import '../../../domain/validations/validators.dart';
import '../../core/state/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _allowanceCtrl = TextEditingController();
  String? _nameError;
  String? _allowanceError;
  String? _successMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final profile = AppScope.of(context).authVm.profile;
      _nameCtrl.text = profile?.fullName ?? '';
      _allowanceCtrl.text = profile != null
          ? profile.monthlyAllowance.round().toString()
          : '0';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _allowanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final nameErr = Validators.validateFullName(_nameCtrl.text);
    final allowErr = Validators.validateMonthlyAllowance(_allowanceCtrl.text);
    setState(() {
      _nameError = nameErr;
      _allowanceError = allowErr;
      _successMessage = null;
    });
    if (nameErr != null || allowErr != null) {
      return;
    }

    final parsed = parseRupiahInput(_allowanceCtrl.text) ?? 0;
    final ok = await AppScope.of(context).authVm.updateProfile(
      fullName: _nameCtrl.text.trim(),
      monthlyAllowance: parsed,
    );
    if (ok && mounted) {
      setState(() => _successMessage = 'Profil keuangan berhasil diperbarui.');
    }
  }

  Future<void> _openGeminiKeyDialog() async {
    final container = AppScope.of(context);
    final keyCtrl = TextEditingController(
      text: container.settingsStorage.savedGeminiApiKey,
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfigurasi Gemini API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Kunci disimpan lokal di perangkat ini. Kosongkan untuk memakai '
              'Analisis Lokal deterministik.',
              style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'GEMINI_API_KEY',
                hintText: 'AIza...',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Simpan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      await container.settingsStorage.setGeminiApiKey(keyCtrl.text);
      container.assistantVm.notifyModeChanged();
      if (!mounted) {
        keyCtrl.dispose();
        return;
      }
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            container.settingsStorage.isGeminiConfigured
                ? 'Gemini AI diaktifkan.'
                : 'Kunci dihapus. Kembali ke mode Analisis Lokal.',
          ),
        ),
      );
    }
    keyCtrl.dispose();
  }

  Future<void> _confirmResetDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Data Demo?'),
        content: const Text(
          'Semua perubahan lokal pada akun ini akan dikembalikan ke data awal.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Reset',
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
      await AppScope.of(context).authVm.resetDemoData();
      if (mounted) {
        final profile = AppScope.of(context).authVm.profile;
        _nameCtrl.text = profile?.fullName ?? '';
        _allowanceCtrl.text = profile != null
            ? profile.monthlyAllowance.round().toString()
            : '0';
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data demo berhasil direset.')),
        );
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses data keuangan Anda.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Keluar',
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
      await AppScope.of(context).authVm.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final container = AppScope.of(context);
    final authVm = container.authVm;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Pengaturan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: authVm,
          builder: (context, _) {
            final isGemini = container.settingsStorage.isGeminiConfigured;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: <Widget>[
                // Profile Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Profil Keuangan',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          StatusBadge(
                            label: 'Profil aktif',
                            variant: StatusBadgeVariant.success,
                            icon: Icons.check_circle_outline_rounded,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Email akun: ${authVm.profile?.email ?? '-'}',
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (authVm.errorMessage != null) ...<Widget>[
                        const SizedBox(height: 12),
                        ErrorBanner(message: authVm.errorMessage!),
                      ],
                      if (_successMessage != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.successBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.success),
                          ),
                          child: Text(
                            _successMessage!,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.5,
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      NeuTextField(
                        label: 'Nama Tampilan',
                        controller: _nameCtrl,
                        errorText: _nameError,
                      ),
                      const SizedBox(height: 14),
                      NeuTextField(
                        label: 'Uang Saku / Pemasukan Rutin Bulanan',
                        controller: _allowanceCtrl,
                        prefixText: 'Rp ',
                        errorText: _allowanceError,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      NeuButton(
                        label: 'Simpan Perubahan',
                        isLoading: authVm.isBusy,
                        onPressed: _saveProfile,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Backend & AI Mode Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text(
                        'Koneksi & Mode AI',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          const Text(
                            'Penyimpanan Data',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              color: AppColors.textMuted,
                            ),
                          ),
                          StatusBadge(
                            label: authVm.isCloudMode
                                ? 'Supabase Cloud'
                                : 'Penyimpanan Lokal',
                            variant: authVm.isCloudMode
                                ? StatusBadgeVariant.success
                                : StatusBadgeVariant.pending,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          const Text(
                            'Asisten AI',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                              color: AppColors.textMuted,
                            ),
                          ),
                          StatusBadge(
                            label: isGemini ? 'Gemini AI' : 'Analisis Lokal',
                            variant: isGemini
                                ? StatusBadgeVariant.success
                                : StatusBadgeVariant.pending,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: <Widget>[
                          NeuButton(
                            label: 'Atur Kunci Gemini',
                            icon: Icons.key_rounded,
                            variant: NeuButtonVariant.secondary,
                            size: NeuButtonSize.sm,
                            onPressed: _openGeminiKeyDialog,
                          ),
                          if (!authVm.isCloudMode)
                            NeuButton(
                              label: 'Reset Data Demo',
                              icon: Icons.restore_rounded,
                              variant: NeuButtonVariant.danger,
                              size: NeuButtonSize.sm,
                              onPressed: _confirmResetDemo,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Disclaimer Card
                const NeuInsetContainer(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'SmartSpend adalah alat bantu perencanaan anggaran dan '
                          'edukasi keuangan, bukan bank, layanan pembayaran, atau '
                          'penasihat keuangan berlisensi.',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Sign Out Card
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text(
                        'Sesi Akun',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Keluar dari perangkat ini jika Anda memakai perangkat bersama.',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      NeuButton(
                        label: 'Keluar dari Akun',
                        icon: Icons.logout_rounded,
                        variant: NeuButtonVariant.danger,
                        onPressed: _confirmSignOut,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
