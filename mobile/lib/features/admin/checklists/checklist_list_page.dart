import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_form_dialog.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/checklist_item.dart';
import '../../../data/repositories/checklist_repository.dart';
import '../widgets/admin_drawer.dart';

class ChecklistListPage extends ConsumerStatefulWidget { const ChecklistListPage({super.key}); @override ConsumerState<ChecklistListPage> createState()=>_ChecklistListPageState(); }
class _ChecklistListPageState extends ConsumerState<ChecklistListPage> {
  late Future<List<ChecklistItem>> _future; int _version=0;
  @override void initState(){ super.initState(); _future=ref.read(checklistRepositoryProvider).list(); }
  void _reload(){ _version++; final f = ref.read(checklistRepositoryProvider).list(); setState((){ _future = f; });}
  Future<void> _toggle(ChecklistItem item) async{ try{ await ref.read(checklistRepositoryProvider).toggle(item.id); _reload();} catch(e){ if(context.mounted) AppSnackbar.error(context, AppErrors.message(e));} }
  Future<void> _delete(ChecklistItem item) async{
    final confirm = await AppConfirmDialog.show(context, title: 'Hapus checklist?', message: 'Yakin hapus "${item.title}"?');
    if(confirm==true){ try{ await ref.read(checklistRepositoryProvider).delete(item.id); _reload();} catch(e){ if(context.mounted) AppSnackbar.error(context, AppErrors.message(e));} }
  }
  @override Widget build(BuildContext context){
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Checklist Checkout'), actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>const _ChecklistFormDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.add_rounded,size:18), label: const Text('Item')),
      body: FutureBuilder<List<ChecklistItem>>(key: ValueKey(_version), future:_future, builder: (context,snap){
        if(snap.connectionState==ConnectionState.waiting) return const AppListSkeleton();
        if(snap.hasError) return AppErrorState(message: AppErrors.message(snap.error!), onRetry: _reload);
        final list=snap.data??[];
        if(list.isEmpty) return AppEmptyState(icon: Icons.checklist_rounded, title: 'Belum ada checklist', subtitle:'Tambahkan item wajib checkout untuk pegawai.', actionLabel:'Tambah Item', onAction: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>const _ChecklistFormDialog()); if(ok==true) _reload();});
        return RefreshIndicator(color: AppColors.primary, onRefresh: ()async=>_reload(), child: ListView.separated(padding: const EdgeInsets.all(AppSpacing.pagePadding), itemCount:list.length, separatorBuilder:(_,_)=>const SizedBox(height:AppSpacing.s12), itemBuilder:(_,i){
          final item=list[i]; final isActive=item.isActive;
          return AppListItem(
            title: item.title,
            meta: ['Urutan: ${item.orderIndex}'],
            avatarIcon: isActive?Icons.check_box_rounded:Icons.check_box_outline_blank_rounded,
            avatarColor: isActive?AppColors.warningFg:AppColors.textTertiary,
            avatarBg: isActive?AppColors.warningBg:AppColors.surfaceVariant,
            onTap: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>_ChecklistFormDialog(existing:item)); if(ok==true) _reload();},
            badge: Container(padding: const EdgeInsets.symmetric(horizontal:6,vertical:2), decoration: BoxDecoration(color: isActive? AppColors.successBg: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.rFull), border: Border.all(color: isActive?AppColors.success.withValues(alpha:0.2):AppColors.border)), child: Text(isActive?'Aktif':'Nonaktif', style: TextStyle(fontSize:10,fontWeight:FontWeight.w700,color: isActive?AppColors.successFg:AppColors.textSecondary))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(value: isActive, onChanged: (_)=>_toggle(item), activeThumbColor: AppColors.primary),
                IconButton(icon: const Icon(Icons.delete_outline_rounded,size:18,color:AppColors.textTertiary), onPressed: ()=>_delete(item)),
              ],
            ),
          );
        }));
      }),
    );
  }
}
class _ChecklistFormDialog extends ConsumerStatefulWidget { const _ChecklistFormDialog({this.existing}); final ChecklistItem? existing; @override ConsumerState<_ChecklistFormDialog> createState()=>_ChecklistFormDialogState(); }
class _ChecklistFormDialogState extends ConsumerState<_ChecklistFormDialog> {
  final _formKey=GlobalKey<FormState>(); late final TextEditingController _title,_order; bool _active=true; bool _saving=false;
  @override void initState(){ super.initState(); final e=widget.existing; _title=TextEditingController(text: e?.title??''); _order=TextEditingController(text: e?.orderIndex.toString()??'0'); _active=e?.isActive??true; }
  @override void dispose(){ _title.dispose(); _order.dispose(); super.dispose(); }
  Future<void> _save() async{ if(!_formKey.currentState!.validate()) return; setState(()=>_saving=true); final body={'title':_title.text.trim(),'order_index':int.parse(_order.text.trim()),'is_active':_active}; try{ final repo=ref.read(checklistRepositoryProvider); if(widget.existing==null) await repo.create(body); else await repo.update(widget.existing!.id, body); if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) AppSnackbar.error(context, AppErrors.message(e));} finally{if(mounted) setState(()=>_saving=false);} }
  @override Widget build(BuildContext context){ final isEdit=widget.existing!=null; return AppFormDialog(
    title: isEdit?'Edit Checklist':'Tambah Checklist',
    formKey: _formKey,
    saving: _saving,
    onSave: _save,
    children: [
      TextFormField(controller:_title, decoration: const InputDecoration(labelText:'Judul checklist', hintText:'Pastikan komputer dimatikan'), validator:(v)=>(v==null||v.trim().length<2)?'Minimal 2 karakter':null),
      TextFormField(controller:_order, keyboardType:TextInputType.number, decoration: const InputDecoration(labelText:'Urutan'), validator:(v){ final n=int.tryParse(v??''); if(n==null||n<0) return 'Harus >=0'; return null;}),
      SwitchListTile(value:_active,onChanged:(v)=>setState(()=>_active=v),title: const Text('Aktif',style: TextStyle(fontWeight:FontWeight.w600)),contentPadding:EdgeInsets.zero, activeThumbColor:AppColors.primary),
    ],
  );
  }
}
