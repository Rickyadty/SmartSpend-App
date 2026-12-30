import 'package:material_ui/material_ui.dart';

import '../../../domain/utils/currency.dart';
import '../../../domain/validations/validators.dart';
import '../../core/state/app_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _allowanceCtrl = TextEditingController();
  String? _nameError;
  String? _allowanceError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final profile = AppScope.of(context).authVm.profile;
      _nameCtrl.text = profile?.fullName ?? '';
      final allowance = profile?.monthlyAllowance ?? 0;
      _allowanceCtrl.text = allowance > 0 ? allowance.round().toString() : '0';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _allowanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final nameErr = Validators.validateFullName(_nameCtrl.text);
    final allowanceErr = Validators.validateMonthlyAllowance(
      _allowanceCtrl.text,
    );
    setState(() {
      _nameError = nameErr;
      _allowanceError = allowanceErr;
    });
    if (nameErr != null || allowanceErr != null) {
      return;
    }

    final parsed = parseRupiahInput(_allowanceCtrl.text) ?? 0;
    await AppScope.of(context).authVm.updateProfile(
      fullName: _nameCtrl.text.trim(),
      monthlyAllowance: parsed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = AppScope.of(context).authVm;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListenableBuilder(
                listenable: authVm,
                builder: (context, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'SmartSpend',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 20),
                      NeuCard(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const Text(
                              'Lengkapi Profil Awal',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Data ini menjadi patokan dasar saat Anda memantau '
                              'sisa dana dan menyusun budget bulanan. Anda bisa '
                              'mengubahnya kapan saja di Pengaturan.',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (authVm.errorMessage != null) ...<Widget>[
                              const SizedBox(height: 16),
                              ErrorBanner(message: authVm.errorMessage!),
                            ],
                            const SizedBox(height: 20),
                            NeuTextField(
                              label: 'Nama Tampilan',
                              controller: _nameCtrl,
                              hintText: 'Contoh: Budi Santoso',
                              errorText: _nameError,
                              prefixIcon: Icons.person_outline_rounded,
                            ),
                            const SizedBox(height: 14),
                            NeuTextField(
                              label: 'Uang Saku / Pemasukan Rutin Bulanan',
                              controller: _allowanceCtrl,
                              hintText: '2000000',
                              prefixText: 'Rp ',
                              errorText: _allowanceError,
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 20),
                            NeuButton(
                              label: 'Simpan & Lanjutkan',
                              expand: true,
                              size: NeuButtonSize.lg,
                              isLoading: authVm.isBusy,
                              onPressed: _submit,
                            ),
                            const SizedBox(height: 18),
                            const Divider(color: AppColors.divider, height: 1),
                            const SizedBox(height: 12),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    authVm.profile?.email ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 13,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => authVm.signOut(),
                                  child: const Text(
                                    'Keluar',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
