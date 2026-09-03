import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../controllers/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtl.dispose();
    _passCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(authControllerProvider.notifier)
        .login(_emailCtl.text.trim(), _passCtl.text);
    if (!mounted) return;
    if (ok) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          // Header gradient
          Container(
            height: 280,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
            ),
          ),
          // Subtle pattern overlay
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.1, duration: 4.seconds, curve: Curves.easeInOutSine),
          ),
          Positioned(
            top: 40,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.15, duration: 3.5.seconds, curve: Curves.easeInOutSine),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16, 32, AppSpacing.s16, AppSpacing.s24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.s16),
                      // Logo
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppSpacing.r20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.fingerprint_rounded, size: 40, color: AppColors.primary),
                      ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                      const SizedBox(height: AppSpacing.s16),
                      Text(
                        'GCC Absensi',
                        style: textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                      ).animate().fade(delay: 200.ms, duration: 400.ms).slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        'Sistem Absensi Pegawai',
                        style: textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                      ).animate().fade(delay: 300.ms, duration: 400.ms).slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: AppSpacing.s32),
                      // Form card
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.s24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Masuk ke akun', style: textTheme.titleLarge),
                              const SizedBox(height: AppSpacing.s4),
                              Text('Gunakan email dan password yang terdaftar',
                                  style: textTheme.bodySmall),
                              const SizedBox(height: AppSpacing.s24),
                              if (state.error != null)
                                Container(
                                  margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                                  padding: const EdgeInsets.all(AppSpacing.s12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorBg,
                                    borderRadius: BorderRadius.circular(AppSpacing.r12),
                                    border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.error_outline, size: 18, color: AppColors.error),
                                      const SizedBox(width: AppSpacing.s8),
                                      Expanded(
                                        child: Text(state.error!,
                                            style: textTheme.bodySmall?.copyWith(color: AppColors.errorFg, fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  ),
                                ),
                              TextFormField(
                                controller: _emailCtl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'nama@perusahaan.com',
                                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                                ),
                                validator: (v) =>
                                    (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                              ),
                              const SizedBox(height: AppSpacing.s16),
                              TextFormField(
                                controller: _passCtl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: AppColors.textTertiary,
                                    ),
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) =>
                                    (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
                              ),
                              const SizedBox(height: AppSpacing.s24),
                              FilledButton(
                                onPressed: state.loading ? null : _submit,
                                child: state.loading
                                    ? const SizedBox(
                                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Text('Masuk'),
                              ),
                              const SizedBox(height: AppSpacing.s16),
                              Center(
                                child: Text(
                                  'Lupa password? Hubungi admin',
                                  style: textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fade(delay: 400.ms, duration: 500.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
                      const SizedBox(height: AppSpacing.s16),
                      Text('GCC Absensi v0.1 • Aman & Terverifikasi',
                          style: textTheme.labelSmall?.copyWith(color: AppColors.textTertiary)).animate().fade(delay: 600.ms),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
