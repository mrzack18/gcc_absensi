import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/controllers/auth_controller.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordOldController = TextEditingController();
  final _passwordNewController = TextEditingController();
  final _passwordConfirmController = TextEditingController();

  bool _loadingProfile = false;
  bool _loadingPassword = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _phoneController.text = user?.phone ?? '';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordOldController.dispose();
    _passwordNewController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loadingProfile = true);
    try {
      await ref.read(authRepositoryProvider).updateProfile(_phoneController.text);
      // Update local user state
      final currentUser = ref.read(authControllerProvider).user;
      if (currentUser != null) {
        ref.read(authControllerProvider.notifier).updateUserPhone(_phoneController.text);
      }
      if (mounted) {
        AppSnackbar.success(context, 'Profil berhasil diperbarui');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Gagal menyimpan: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (_passwordOldController.text.isEmpty ||
        _passwordNewController.text.isEmpty ||
        _passwordConfirmController.text.isEmpty) {
      AppSnackbar.error(context, 'Semua field password harus diisi');
      return;
    }
    if (_passwordNewController.text != _passwordConfirmController.text) {
      AppSnackbar.error(context, 'Password baru tidak cocok');
      return;
    }
    if (_passwordNewController.text.length < 6) {
      AppSnackbar.error(context, 'Password minimal 6 karakter');
      return;
    }

    setState(() => _loadingPassword = true);
    try {
      await ref.read(authRepositoryProvider).updatePassword(
            _passwordOldController.text,
            _passwordNewController.text,
          );
      if (mounted) {
        _passwordOldController.clear();
        _passwordNewController.clear();
        _passwordConfirmController.clear();
        AppSnackbar.success(context, 'Password berhasil diubah');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Gagal mengubah password: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _loadingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final isEmployee = user?.isEmployee == true;
    final isAdminOrOwner = user?.isAdmin == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            // Avatar & Name Section
            _buildHeader(user?.name ?? 'User', user?.role.name ?? ''),
            const SizedBox(height: AppSpacing.s24),

            // Profile Info Card
            _buildSectionCard(
              title: 'Informasi Profil',
              icon: Icons.person_rounded,
              children: [
                _buildReadOnlyField('Nama', user?.name ?? '-'),
                const SizedBox(height: AppSpacing.s12),
                _buildReadOnlyField('Email', user?.email ?? '-'),
                const SizedBox(height: AppSpacing.s12),
                if (isEmployee) ...[
                  _buildEditableField(
                    controller: _phoneController,
                    label: 'No. HP',
                    hint: 'Masukkan nomor HP',
                    icon: Icons.phone_rounded,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'No. HP wajib diisi';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  _buildReadOnlyField('Kode Pegawai', user?.employeeCode ?? '-'),
                ] else if (isAdminOrOwner) ...[
                  _buildReadOnlyField('No. HP', user?.phone ?? '-'),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.s16),

            // Save Profile Button (only for employees)
            if (isEmployee)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loadingProfile ? null : _saveProfile,
                  icon: _loadingProfile
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(_loadingProfile ? 'Menyimpan...' : 'Simpan Perubahan'),
                ),
              ),
            const SizedBox(height: AppSpacing.s24),

            // Password Section
            _buildSectionCard(
              title: 'Ubah Password',
              icon: Icons.lock_rounded,
              children: [
                _buildPasswordField(
                  controller: _passwordOldController,
                  label: 'Password Lama',
                  hint: 'Masukkan password lama',
                  obscure: _obscureOld,
                  onToggle: () => setState(() => _obscureOld = !_obscureOld),
                ),
                const SizedBox(height: AppSpacing.s12),
                _buildPasswordField(
                  controller: _passwordNewController,
                  label: 'Password Baru',
                  hint: 'Masukkan password baru',
                  obscure: _obscureNew,
                  onToggle: () => setState(() => _obscureNew = !_obscureNew),
                ),
                const SizedBox(height: AppSpacing.s12),
                _buildPasswordField(
                  controller: _passwordConfirmController,
                  label: 'Konfirmasi Password Baru',
                  hint: 'Ulangi password baru',
                  obscure: _obscureConfirm,
                  onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),

            // Change Password Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loadingPassword ? null : _changePassword,
                icon: _loadingPassword
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.key_rounded),
                label: Text(_loadingPassword ? 'Mengubah...' : 'Ubah Password'),
              ),
            ),
            const SizedBox(height: AppSpacing.s32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String name, String role) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.r20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        Text(
          name,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppSpacing.rFull),
          ),
          child: Text(
            role == 'admin' ? 'Administrator' : role == 'owner' ? 'Owner' : 'Pegawai',
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s12,
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppSpacing.r12),
            border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditableField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                size: 20,
              ),
              onPressed: onToggle,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}
