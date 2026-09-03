import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/checklist_item.dart';
import '../../../data/repositories/checklist_repository.dart';
import '../widgets/admin_drawer.dart';

class ChecklistListPage extends ConsumerStatefulWidget { const ChecklistListPage({super.key}); @override ConsumerState<ChecklistListPage> createState()=>_ChecklistListPageState(); }
class _ChecklistListPageState extends ConsumerState<ChecklistListPage> {
  late Future<List<ChecklistItem>> _future; int _version=0;
  @override void initState(){ super.initState(); _future=ref.read(checklistRepositoryProvider).list(); }
  void _reload(){ _version++; final f = ref.read(checklistRepositoryProvider).list(); setState((){ _future = f; });}
  Future<void> _toggle(ChecklistItem item) async{ try{ await ref.read(checklistRepositoryProvider).toggle(item.id); _reload();} catch(e){ if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));} }
  Future<void> _delete(ChecklistItem item) async{ final confirm=await showDialog<bool>(context: context, builder:(_)=>AlertDialog(title: const Text('Hapus checklist?'),content: Text('Yakin hapus "${item.title}"?'),actions:[TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Batal')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Hapus'))])); if(confirm==true){ try{ await ref.read(checklistRepositoryProvider).delete(item.id); _reload();} catch(e){ if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));} } }
  @override Widget build(BuildContext context){
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Checklist Checkout'), actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>const _ChecklistFormDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.add_rounded,size:18), label: const Text('Item')),
      body: FutureBuilder<List<ChecklistItem>>(key: ValueKey(_version), future: _future, builder: (context,snap){
        if(snap.connectionState==ConnectionState.waiting) return const AppListSkeleton();
        if(snap.hasError) return AppErrorState(message: snap.error.toString(), onRetry: _reload);
        final list=snap.data??[];
        if(list.isEmpty) return AppEmptyState(icon: Icons.checklist_rounded, title: 'Belum ada checklist', subtitle:'Tambahkan item wajib checkout untuk pegawai.', actionLabel:'Tambah Item', onAction: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>const _ChecklistFormDialog()); if(ok==true) _reload();});
        return RefreshIndicator(color: AppColors.primary, onRefresh: ()async=>_reload(), child: ListView.separated(padding: const EdgeInsets.all(AppSpacing.s16), itemCount:list.length, separatorBuilder:(_,_)=>const SizedBox(height:AppSpacing.s12), itemBuilder:(_,i){
          final item=list[i]; final isActive=item.isActive;
          return Material(color: AppColors.surfaceContainer, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.r12), side: const BorderSide(color: AppColors.outlineVariant)), child: InkWell(onTap: ()async{ final ok=await showDialog<bool>(context: context, builder:(_)=>_ChecklistFormDialog(existing:item)); if(ok==true) _reload();}, borderRadius: BorderRadius.circular(AppSpacing.r12), child: Padding(padding: const EdgeInsets.all(AppSpacing.s12), child: Row(children:[
            Container(width:44,height:44, decoration: BoxDecoration(color: isActive?AppColors.warningBg:AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.r12)), child: Icon(isActive?Icons.check_box_rounded:Icons.check_box_outline_blank_rounded, color: isActive?AppColors.warningFg:AppColors.textTertiary)),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text(item.title, style: TextStyle(fontWeight:FontWeight.w600, fontSize:13, decoration: isActive?null:TextDecoration.lineThrough, color: isActive?null:AppColors.textTertiary)), const SizedBox(height:2), Text('Urutan: ${item.orderIndex}', style: const TextStyle(fontSize:11,color:AppColors.textSecondary))])),
            Switch(value: isActive, onChanged: (_)=>_toggle(item), activeThumbColor: AppColors.primary),
            IconButton(icon: const Icon(Icons.delete_outline_rounded,size:18,color:AppColors.textTertiary), onPressed: ()=>_delete(item)),
          ]))));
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
  Future<void> _save() async{ if(!_formKey.currentState!.validate()) return; setState(()=>_saving=true); final body={'title':_title.text.trim(),'order_index':int.parse(_order.text.trim()),'is_active':_active}; try{ final repo=ref.read(checklistRepositoryProvider); if(widget.existing==null) await repo.create(body); else await repo.update(widget.existing!.id, body); if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));} finally{if(mounted) setState(()=>_saving=false);} }
  @override Widget build(BuildContext context){ final isEdit=widget.existing!=null; return AlertDialog(title: Text(isEdit?'Edit Checklist':'Tambah Checklist'), content: Form(key:_formKey, child: SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min, children:[
    TextFormField(controller:_title, decoration: const InputDecoration(labelText:'Judul checklist', hintText:'Pastikan komputer dimatikan'), validator:(v)=>(v==null||v.trim().length<2)?'Minimal 2 karakter':null),
    const SizedBox(height:AppSpacing.s12),
    TextFormField(controller:_order, keyboardType:TextInputType.number, decoration: const InputDecoration(labelText:'Urutan'), validator:(v){ final n=int.tryParse(v??''); if(n==null||n<0) return 'Harus >=0'; return null;}),
    SwitchListTile(value:_active,onChanged:(v)=>setState(()=>_active=v),title: const Text('Aktif',style: TextStyle(fontWeight:FontWeight.w600)),contentPadding:EdgeInsets.zero, activeThumbColor:AppColors.primary),
  ]))), actions:[TextButton(onPressed:_saving?null:()=>Navigator.of(context).pop(false), child: const Text('Batal')), FilledButton(onPressed:_saving?null:_save, child:_saving?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('Simpan'))]);
  }
}
