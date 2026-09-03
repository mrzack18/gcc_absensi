import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../controllers/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();
  bool _obscure = true;
  bool _emailFocused = false;
  bool _passFocused = false;

  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _emailCtl.dispose();
    _passCtl.dispose();
    _bgController.dispose();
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
    final size = MediaQuery.of(context).size;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // ── Full-screen gradient background ──
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1E40AF), // deep blue
                  Color(0xFF2563EB), // primary
                  Color(0xFF0EA5E9), // sky accent
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),

          // ── Animated decorative circles ──
          AnimatedBuilder(
            animation: _bgController,
            builder: (_, __) {
              final v = _bgController.value;
              return Stack(
                children: [
                  Positioned(
                    top: -80 + (v * 30),
                    right: -60 + (v * 20),
                    child: _DecorCircle(size: 260, opacity: 0.10),
                  ),
                  Positioned(
                    top: 120 - (v * 20),
                    right: 40 + (v * 15),
                    child: _DecorCircle(size: 100, opacity: 0.07),
                  ),
                  Positioned(
                    bottom: 100 + (v * 30),
                    left: -80 + (v * 15),
                    child: _DecorCircle(size: 220, opacity: 0.08),
                  ),
                  Positioned(
                    bottom: -40 - (v * 20),
                    right: -30,
                    child: _DecorCircle(size: 180, opacity: 0.09),
                  ),
                  // Rotating accent ring
                  Positioned(
                    top: size.height * 0.12,
                    left: -30,
                    child: Transform.rotate(
                      angle: v * math.pi * 0.5,
                      child: _DecorRing(size: 140, opacity: 0.10),
                    ),
                  ),
                ],
              );
            },
          ),

          // ── Content ──
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),

                      // ── Logo area ──
                      Column(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 40,
                                  offset: const Offset(0, 16),
                                ),
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  blurRadius: 0,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Image.asset('assets/images/gcc_logo.png'),
                            ),
                          )
                              .animate()
                              .scale(
                                  duration: 600.ms,
                                  curve: Curves.easeOutBack)
                              .fade(duration: 400.ms),
                          const SizedBox(height: 20),
                          Text(
                            'GCC Absensi',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          )
                              .animate()
                              .fade(delay: 200.ms, duration: 400.ms)
                              .slideY(begin: 0.3, end: 0, curve: Curves.easeOutQuad),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Text(
                              'Sistem Absensi Pegawai',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
                              ),
                            ),
                          )
                              .animate()
                              .fade(delay: 350.ms, duration: 400.ms)
                              .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
                        ],
                      ),

                      const SizedBox(height: 36),

                      // ── Form card ──
                      _FormCard(
                        formKey: _formKey,
                        emailCtl: _emailCtl,
                        passCtl: _passCtl,
                        obscure: _obscure,
                        emailFocused: _emailFocused,
                        passFocused: _passFocused,
                        state: state,
                        onToggleObscure: () =>
                            setState(() => _obscure = !_obscure),
                        onEmailFocus: (v) =>
                            setState(() => _emailFocused = v),
                        onPassFocus: (v) =>
                            setState(() => _passFocused = v),
                        onSubmit: _submit,
                      )
                          .animate()
                          .fade(delay: 450.ms, duration: 500.ms)
                          .slideY(
                              begin: 0.15,
                              end: 0,
                              curve: Curves.easeOutQuad,
                              delay: 450.ms),

                      const SizedBox(height: 24),

                      // ── Footer ──
                      Text(
                        '© 2025 GCC Absensi • Aman & Terverifikasi',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                        ),
                        textAlign: TextAlign.center,
                      ).animate().fade(delay: 700.ms, duration: 400.ms),

                      const SizedBox(height: 16),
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

// ── Glassmorphism form card ──────────────────────────────────────────────────
class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.formKey,
    required this.emailCtl,
    required this.passCtl,
    required this.obscure,
    required this.emailFocused,
    required this.passFocused,
    required this.state,
    required this.onToggleObscure,
    required this.onEmailFocus,
    required this.onPassFocus,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtl;
  final TextEditingController passCtl;
  final bool obscure;
  final bool emailFocused;
  final bool passFocused;
  final AuthState state;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool> onEmailFocus;
  final ValueChanged<bool> onPassFocus;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.18),
            blurRadius: 48,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.8),
            blurRadius: 0,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.login_rounded,
                        size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selamat Datang',
                          style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3)),
                      Text('Masuk untuk melanjutkan',
                          style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Divider
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppColors.outlineVariant.withValues(alpha: 0),
                    AppColors.outlineVariant,
                    AppColors.outlineVariant.withValues(alpha: 0),
                  ]),
                ),
              ),

              const SizedBox(height: 24),

              // Error banner
              if (state.error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 18, color: AppColors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.error!,
                          style: textTheme.bodySmall?.copyWith(
                              color: AppColors.errorFg,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ).animate().shake(duration: 400.ms),

              // Email field
              TextFormField(
                controller: emailCtl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onTap: () => onEmailFocus(true),
                onTapOutside: (_) => onEmailFocus(false),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'nama@perusahaan.com',
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(10),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: emailFocused ? AppColors.primary : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: emailFocused ? AppColors.primary : AppColors.outlineVariant),
                    ),
                    child: Icon(
                      Icons.mail_outline_rounded,
                      size: 16,
                      color: emailFocused ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                  filled: true,
                  fillColor: emailFocused ? AppColors.primaryContainer.withValues(alpha: 0.3) : AppColors.surfaceVariant,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.outlineVariant, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.error, width: 1.2),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.error, width: 1.8),
                  ),
                  labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  floatingLabelStyle: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
              ),

              const SizedBox(height: 16),

              // Password field
              TextFormField(
                controller: passCtl,
                obscureText: obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => onSubmit(),
                onTap: () => onPassFocus(true),
                onTapOutside: (_) => onPassFocus(false),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: '••••••••',
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(10),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: passFocused ? AppColors.primary : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: passFocused ? AppColors.primary : AppColors.outlineVariant),
                    ),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: passFocused ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                    onPressed: onToggleObscure,
                  ),
                  filled: true,
                  fillColor: passFocused ? AppColors.primaryContainer.withValues(alpha: 0.3) : AppColors.surfaceVariant,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.outlineVariant, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.error, width: 1.2),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.error, width: 1.8),
                  ),
                  labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  floatingLabelStyle: const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
              ),

              const SizedBox(height: 28),

              // Submit button
              SizedBox(
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: state.loading
                        ? null
                        : const LinearGradient(
                            colors: [
                              Color(0xFF2563EB),
                              Color(0xFF0EA5E9),
                            ],
                          ),
                    color: state.loading ? AppColors.surfaceVariant : null,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: state.loading
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                  ),
                  child: MaterialButton(
                    onPressed: state.loading ? null : onSubmit,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: state.loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary))
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Masuk',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white, size: 18),
                            ],
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Center(
                child: Text(
                  'Lupa password? Hubungi administrator',
                  style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Animated input field wrapper ─────────────────────────────────────────────

// ── Decorative elements ───────────────────────────────────────────────────────
class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      );
}

class _DecorRing extends StatelessWidget {
  const _DecorRing({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: opacity),
            width: 20,
          ),
        ),
      );
}
