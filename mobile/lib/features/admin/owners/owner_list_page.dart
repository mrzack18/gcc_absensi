import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_form_dialog.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/owner.dart';
import '../../../data/repositories/owner_repository.dart';
import '../widgets/admin_drawer.dart';

class OwnerListPage extends ConsumerStatefulWidget {
  const OwnerListPage({super.key});

  @override
  ConsumerState<OwnerListPage> createState() => _OwnerListPageState();
}

class _OwnerListPageState extends ConsumerState<OwnerListPage> {
  late Future<List<Owner>> _future;
  final _searchController = TextEditingController();
  String _search = '';
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _future = ref.read(ownerRepositoryProvider).list(q: _search);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _load({String? q}) {
    _version++;
    final f = ref.read(ownerRepositoryProvider).list(q: q ?? _search);
    setState(() {
      _future = f;
    });
  }

  Future<void> _openForm([Owner? owner]) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _OwnerFormDialog(existing: owner),
    );
    if (ok == true) _load();
  }

  Future<void> _delete(Owner owner) async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Hapus Owner',
      message: 'Yakin hapus "${owner.name}"?',
    );
    if (!confirm) return;
    try {
      await ref.read(ownerRepositoryProvider).delete(owner.id);
      if (!mounted) return;
      AppSnackbar.success(context, 'Owner berhasil dihapus');
      _load();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, AppErrors.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Owner'),
      ),
      drawer: const AdminDrawer(),
      body: Column(
        children: [
          AppSearchBar(
            controller: _searchController,
            hintText: 'Cari owner...',
            hasQuery: _search.isNotEmpty,
            onSubmitted: (v) {
              _search = v.trim();
              _load();
            },
            onClear: () {
              _search = '';
              _searchController.clear();
              _load();
            },
          ),
          Expanded(
            child: FutureBuilder<List<Owner>>(
              key: ValueKey(_version),
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const AppLoadingCenter();
                }
                if (snap.hasError) {
                  return AppErrorState(
                      message: AppErrors.message(snap.error!),
                      onRetry: () => _load());
                }
                final owners = snap.data!;
                if (owners.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'Belum ada owner',
                    subtitle: 'Tambahkan owner baru untuk memulai.',
                    actionLabel: 'Tambah Owner',
                    onAction: () => _openForm(),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async => _load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.pagePadding),
                    itemCount: owners.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.s12),
                    itemBuilder: (_, i) {
                      final o = owners[i];
                      return AppListItem(
                        title: o.name,
                        meta: [
                          o.email,
                          if (o.createdAt != null)
                            'Dibuat: ${DateFormat('dd MMM yyyy').format(DateTime.parse(o.createdAt!).toLocal())}',
                        ],
                        avatarLetter: o.name.isNotEmpty
                            ? o.name[0].toUpperCase()
                            : 'O',
                        onTap: () => _openForm(o),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 20),
                          color: AppColors.textTertiary,
                          onPressed: () => _delete(o),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Owner'),
      ),
    );
  }
}

class _OwnerFormDialog extends ConsumerStatefulWidget {
  const _OwnerFormDialog({this.existing});
  final Owner? existing;

  @override
  ConsumerState<_OwnerFormDialog> createState() => _OwnerFormDialogState();
}

class _OwnerFormDialogState extends ConsumerState<_OwnerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passCtrl;
  bool _saving = false;
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _emailCtrl = TextEditingController(text: widget.existing?.email ?? '');
    _passCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(ownerRepositoryProvider);
      if (widget.existing == null) {
        await repo.create(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );
      } else {
        await repo.update(
          widget.existing!.id,
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.isNotEmpty ? _passCtrl.text : null,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, AppErrors.message(e));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AppFormDialog(
      title: isEdit ? 'Edit Owner' : 'Tambah Owner',
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      saveLabel: isEdit ? 'Simpan' : 'Buat',
      children: [
        TextFormField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Nama'),
          textCapitalization: TextCapitalization.words,
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
        ),
        TextFormField(
          controller: _emailCtrl,
          decoration: const InputDecoration(labelText: 'Email'),
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
            if (!v.contains('@')) return 'Email tidak valid';
            return null;
          },
        ),
        TextFormField(
          controller: _passCtrl,
          obscureText: _obscurePass,
          decoration: InputDecoration(
            labelText: isEdit
                ? 'Password Baru (kosongkan jika tidak diubah)'
                : 'Password',
            suffixIcon: IconButton(
              icon: Icon(
                  _obscurePass ? Icons.visibility_off : Icons.visibility),
              onPressed: () =>
                  setState(() => _obscurePass = !_obscurePass),
            ),
          ),
          validator: isEdit
              ? null
              : (v) {
                  if (v == null || v.isEmpty) return 'Password wajib diisi';
                  if (v.length < 6) return 'Minimal 6 karakter';
                  return null;
                },
        ),
      ],
    );
  }
}
