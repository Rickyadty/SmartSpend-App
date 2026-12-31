import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/validations/validators.dart';
import '../../../core/state/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/neu_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final emailErr = Validators.validateEmail(_emailCtrl.text);
    final passErr = Validators.validateLoginPassword(_passwordCtrl.text);
    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });
    if (emailErr != null || passErr != null) {
      return;
    }

    final authVm = AppScope.of(context).authVm;
    await authVm.signIn(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = AppScope.of(context).authVm;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'SmartSpend',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            authVm.clearError();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/welcome');
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ListenableBuilder(
                listenable: authVm,
                builder: (context, _) {
                  return NeuCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                'Masuk ke Akun',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              label: authVm.isCloudMode ? 'Cloud' : 'Lokal',
                              variant: authVm.isCloudMode
                                  ? StatusBadgeVariant.success
                                  : StatusBadgeVariant.pending,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Lanjutkan pencatatan uang saku dan pantau budget bulanan Anda.',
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
                          label: 'Email',
                          controller: _emailCtrl,
                          hintText: 'nama@mahasiswa.ac.id',
                          errorText: _emailError,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.mail_outline_rounded,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        NeuTextField(
                          label: 'Kata Sandi',
                          controller: _passwordCtrl,
                          hintText: 'Masukkan kata sandi',
                          errorText: _passwordError,
                          obscureText: _obscurePassword,
                          prefixIcon: Icons.lock_outline_rounded,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textMuted,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        NeuButton(
                          label: 'Masuk',
                          expand: true,
                          size: NeuButtonSize.lg,
                          isLoading: authVm.isBusy,
                          onPressed: _submit,
                        ),
                        if (!authVm.isCloudMode) ...<Widget>[
                          const SizedBox(height: 10),
                          NeuButton(
                            label: 'Masuk dengan Data Demo',
                            variant: NeuButtonVariant.secondary,
                            icon: Icons.play_arrow_rounded,
                            expand: true,
                            onPressed: authVm.isBusy
                                ? null
                                : () => authVm.signInDemo(),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14,
                                color: AppColors.textMuted,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                authVm.clearError();
                                context.go('/daftar');
                              },
                              child: const Text(
                                'Daftar sekarang',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
