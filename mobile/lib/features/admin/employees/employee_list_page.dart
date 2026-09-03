import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_form_dialog.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/employee_repository.dart';
import '../widgets/admin_drawer.dart';

class EmployeeListPage extends ConsumerStatefulWidget { const EmployeeListPage({super.key}); @override ConsumerState<EmployeeListPage> createState()=>_EmployeeListPageState(); }
class _EmployeeListPageState extends ConsumerState<EmployeeListPage> {
  late Future<EmployeeListResult> _future; String _search=''; int _version=0; final _searchCtl=TextEditingController();
  @override void initState(){ super.initState(); _future = ref.read(employeeRepositoryProvider).list(q: _search); }
  void _reload(){ _version++; final f = ref.read(employeeRepositoryProvider).list(q: _search); setState((){ _future = f; }); }
  Future<void> _delete(Employee e) async{
    final confirm = await AppConfirmDialog.show(context, title: 'Hapus pegawai?', message: 'Yakin hapus ${e.name} (${e.employeeCode})?');
    if(confirm==true){ try{ await ref.read(employeeRepositoryProvider).delete(e.id); _reload();} catch(err){ if(context.mounted) AppSnackbar.error(context, AppErrors.message(err));}}
  }
  @override void dispose(){ _searchCtl.dispose(); super.dispose();}
  @override Widget build(BuildContext context){
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Kelola Pegawai'), actions:[IconButton(icon:const Icon(Icons.refresh_rounded), onPressed:_reload)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: ()async{ final ok=await showDialog<bool>(context:context, builder:(_)=>const _EmployeeFormDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.person_add_rounded,size:18), label:const Text('Pegawai')),
      body: Column(children:[
        AppSearchBar(
          controller: _searchCtl,
          hintText: 'Cari nama / email / kode',
          hasQuery: _search.isNotEmpty,
          onSubmitted: (v){ _search=v.trim(); _reload();},
          onClear: (){ _search=''; _searchCtl.clear(); _reload();},
        ),
        Expanded(child: FutureBuilder<EmployeeListResult>(key: ValueKey(_version), future:_future, builder:(context,snap){
          if(snap.connectionState==ConnectionState.waiting) return const AppListSkeleton();
          if(snap.hasError) return AppErrorState(message: AppErrors.message(snap.error!), onRetry:_reload);
          final list=snap.data?.rows??[];
          if(list.isEmpty) return const AppEmptyState(icon: Icons.people_outline_rounded, title:'Belum ada pegawai', subtitle:'Tambahkan pegawai baru untuk memulai.');
          return RefreshIndicator(color: AppColors.primary, onRefresh: ()async=>_reload(), child: ListView.separated(padding: const EdgeInsets.all(AppSpacing.pagePadding), itemCount:list.length, separatorBuilder:(_,_)=>const SizedBox(height:AppSpacing.s12), itemBuilder:(_,i){
            final e=list[i]; final isAktif=e.status==EmployeeStatus.aktif;
            return AppListItem(
              title: e.name,
              meta: ['${e.employeeCode} • ${e.email}', '${e.position??"-"} • ${e.phone??"-"}'],
              avatarLetter: e.name.isNotEmpty?e.name[0].toUpperCase():'?',
              avatarColor: isAktif?AppColors.primary:AppColors.textTertiary,
              avatarBg: isAktif? AppColors.primaryContainer: AppColors.surfaceVariant,
              onTap: ()async{ final ok=await showDialog<bool>(context:context, builder:(_)=>_EmployeeFormDialog(existing:e)); if(ok==true) _reload();},
              badge: Container(padding: const EdgeInsets.symmetric(horizontal:6,vertical:2), decoration: BoxDecoration(color: isAktif? AppColors.successBg: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.rFull), border: Border.all(color: isAktif?AppColors.success.withValues(alpha:0.2):AppColors.border)), child: Text(isAktif?'Aktif':'Nonaktif', style: TextStyle(fontSize:10,fontWeight:FontWeight.w700,color: isAktif?AppColors.successFg:AppColors.textSecondary))),
              trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded,size:18,color:AppColors.textTertiary), onPressed:()=>_delete(e)),
            );
          }));
        })),
      ]),
    );
  }
}
class _EmployeeFormDialog extends ConsumerStatefulWidget { const _EmployeeFormDialog({this.existing}); final Employee? existing; @override ConsumerState<_EmployeeFormDialog> createState()=>_EmployeeFormDialogState(); }
class _EmployeeFormDialogState extends ConsumerState<_EmployeeFormDialog> {
  final _formKey=GlobalKey<FormState>();
  late final TextEditingController _name,_email,_password,_code,_phone,_position; EmployeeStatus _status=EmployeeStatus.aktif; bool _saving=false;
  @override void initState(){ super.initState(); final e=widget.existing; _name=TextEditingController(text:e?.name??''); _email=TextEditingController(text:e?.email??''); _password=TextEditingController(); _code=TextEditingController(text:e?.employeeCode??''); _phone=TextEditingController(text:e?.phone??''); _position=TextEditingController(text:e?.position??''); _status=e?.status??EmployeeStatus.aktif; }
  @override void dispose(){ _name.dispose(); _email.dispose(); _password.dispose(); _code.dispose(); _phone.dispose(); _position.dispose(); super.dispose();}
  Future<void> _save() async{ if(!_formKey.currentState!.validate()) return; setState(()=>_saving=true); try{ final repo=ref.read(employeeRepositoryProvider); if(widget.existing==null){ await repo.create({'name':_name.text.trim(),'email':_email.text.trim(),'password':_password.text,'employee_code':_code.text.trim(),'phone':_phone.text.trim(),'position':_position.text.trim(),'status':_status==EmployeeStatus.aktif?'aktif':'nonaktif'});} else { await repo.update(widget.existing!.id, {'name':_name.text.trim(),'phone':_phone.text.trim(),'position':_position.text.trim(),'status':_status==EmployeeStatus.aktif?'aktif':'nonaktif'});} if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) AppSnackbar.error(context, AppErrors.message(e));} finally{ if(mounted) setState(()=>_saving=false);} }
  @override Widget build(BuildContext context){ final isEdit=widget.existing!=null; return AppFormDialog(
    title: isEdit?'Edit Pegawai':'Tambah Pegawai',
    formKey: _formKey,
    saving: _saving,
    onSave: _save,
    children: [
      TextFormField(controller:_name, decoration: const InputDecoration(labelText:'Nama lengkap'), validator:(v)=>(v==null||v.trim().length<2)?'Minimal 2 karakter':null),
      TextFormField(controller:_email, enabled:!isEdit, decoration: InputDecoration(labelText:'Email', helperText:isEdit?'Email tidak bisa diubah':null), keyboardType:TextInputType.emailAddress, validator:(v)=>(v==null||!v.contains('@'))?'Email tidak valid':null),
      if(!isEdit) TextFormField(controller:_password, obscureText:true, decoration: const InputDecoration(labelText:'Password awal'), validator:(v)=>(v==null||v.length<6)?'Minimal 6 karakter':null),
      TextFormField(controller:_code, enabled:!isEdit, decoration: InputDecoration(labelText:'Kode pegawai', helperText:isEdit?'Kode tidak bisa diubah':null), validator:(v)=>(v==null||v.trim().isEmpty)?'Wajib diisi':null),
      TextFormField(controller:_phone, decoration: const InputDecoration(labelText:'Telepon (opsional)')),
      TextFormField(controller:_position, decoration: const InputDecoration(labelText:'Jabatan (opsional)')),
      SwitchListTile(value:_status==EmployeeStatus.aktif, onChanged:(v)=>setState(()=>_status=v?EmployeeStatus.aktif:EmployeeStatus.nonaktif), title: const Text('Status aktif',style: TextStyle(fontWeight:FontWeight.w600)), contentPadding:EdgeInsets.zero, activeThumbColor:AppColors.primary),
    ],
  );
  }
}
