import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_form_dialog.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/location.dart';
import '../../../data/repositories/location_repository.dart';
import '../widgets/admin_drawer.dart';

class LocationListPage extends ConsumerStatefulWidget {
  const LocationListPage({super.key});
  @override ConsumerState<LocationListPage> createState() => _LocationListPageState();
}
class _LocationListPageState extends ConsumerState<LocationListPage> {
  late Future<List<OfficeLocation>> _future; int _version=0;
  @override void initState(){ super.initState(); _future=ref.read(locationRepositoryProvider).list(); }
  void _reload(){ _version++; final f = ref.read(locationRepositoryProvider).list(); setState((){ _future = f; }); }
  Future<void> _delete(OfficeLocation l) async{
    final confirm = await AppConfirmDialog.show(context, title: 'Hapus lokasi?', message: 'Yakin hapus "${l.name}"?');
    if(confirm==true){ try{ await ref.read(locationRepositoryProvider).delete(l.id); _reload();} catch(e){ if(context.mounted) AppSnackbar.error(context, AppErrors.message(e));} }
  }
  @override Widget build(BuildContext context){
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Lokasi Kantor'), actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload)]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () async{ final ok=await showDialog<bool>(context: context, builder: (_)=>const _LocationFormDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.add_location_alt_rounded,size:18), label: const Text('Lokasi')),
      body: FutureBuilder<List<OfficeLocation>>(key: ValueKey(_version), future: _future, builder: (context,snap){
        if(snap.connectionState==ConnectionState.waiting) return const AppListSkeleton();
        if(snap.hasError) return AppErrorState(message: AppErrors.message(snap.error!), onRetry: _reload);
        final list=snap.data??[];
        if(list.isEmpty) return AppEmptyState(icon: Icons.location_off_rounded, title: 'Belum ada lokasi', subtitle: 'Tambahkan lokasi kantor dan radius absensi.', actionLabel: 'Tambah Lokasi', onAction: () async{ final ok=await showDialog<bool>(context: context, builder: (_)=>const _LocationFormDialog()); if(ok==true) _reload();});
        return RefreshIndicator(color: AppColors.primary, onRefresh: () async=>_reload(), child: ListView.separated(padding: const EdgeInsets.all(AppSpacing.pagePadding), itemCount: list.length, separatorBuilder: (_,_)=>const SizedBox(height: AppSpacing.s12), itemBuilder: (_,i){
          final l=list[i]; final isActive=l.isActive;
          return AppListItem(
            title: l.name,
            meta: ['lat ${l.latitude.toStringAsFixed(5)} • lng ${l.longitude.toStringAsFixed(5)}', 'Radius ${l.radiusMeter} m'],
            avatarIcon: Icons.location_on_rounded,
            avatarColor: isActive? AppColors.success: AppColors.textTertiary,
            avatarBg: isActive? AppColors.successBg: AppColors.surfaceVariant,
            onTap: ()async{ final ok=await showDialog<bool>(context: context, builder: (_)=>_LocationFormDialog(existing: l)); if(ok==true) _reload();},
            badge: Container(padding: const EdgeInsets.symmetric(horizontal:8,vertical:4), decoration: BoxDecoration(color: isActive?AppColors.successBg:AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.rFull), border: Border.all(color: isActive?AppColors.success.withValues(alpha:0.2):AppColors.border)), child: Text(isActive?'Aktif':'Nonaktif', style: TextStyle(fontSize:10,fontWeight:FontWeight.w700,color: isActive?AppColors.successFg:AppColors.textSecondary))),
            trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded,size:18,color: AppColors.textTertiary), onPressed: ()=>_delete(l)),
          );
        }));
      }),
    );
  }
}
class _LocationFormDialog extends ConsumerStatefulWidget { const _LocationFormDialog({this.existing}); final OfficeLocation? existing; @override ConsumerState<_LocationFormDialog> createState()=>_LocationFormDialogState(); }
class _LocationFormDialogState extends ConsumerState<_LocationFormDialog> {
  final _formKey=GlobalKey<FormState>();
  late final TextEditingController _name,_lat,_lng,_radius; bool _active=true; bool _saving=false; bool _gettingLocation=false; String? _locationError; final _locationService=LocationService();
  @override void initState(){ super.initState(); final e=widget.existing; _name=TextEditingController(text: e?.name??''); _lat=TextEditingController(text: e?.latitude.toString()??''); _lng=TextEditingController(text: e?.longitude.toString()??''); _radius=TextEditingController(text: e?.radiusMeter.toString()??'50'); _active=e?.isActive??true; }
  @override void dispose(){ _name.dispose(); _lat.dispose(); _lng.dispose(); _radius.dispose(); super.dispose(); }
  Future<void> _save() async{ if(!_formKey.currentState!.validate()) return; setState(()=>_saving=true); final body={'name':_name.text.trim(),'latitude':double.parse(_lat.text.trim()),'longitude':double.parse(_lng.text.trim()),'radius_meter':int.parse(_radius.text.trim()),'is_active':_active}; try{ final repo=ref.read(locationRepositoryProvider); if(widget.existing==null) await repo.create(body); else await repo.update(widget.existing!.id, body); if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) AppSnackbar.error(context, AppErrors.message(e));} finally{if(mounted) setState(()=>_saving=false);} }
  Future<void> _useCurrentLocation() async{ setState((){ _gettingLocation=true; _locationError=null;}); try{ final Position pos=await _locationService.getCurrent(); if(!mounted) return; setState((){ _lat.text=pos.latitude.toStringAsFixed(7); _lng.text=pos.longitude.toStringAsFixed(7); _gettingLocation=false;});} catch(e){ if(!mounted) return; setState((){ _locationError=AppErrors.message(e); _gettingLocation=false;});} }
  @override Widget build(BuildContext context){ final isEdit=widget.existing!=null; return AppFormDialog(
    title: isEdit?'Edit Lokasi':'Tambah Lokasi',
    formKey: _formKey,
    saving: _saving,
    onSave: _save,
    children: [
      TextFormField(controller: _name, decoration: const InputDecoration(labelText:'Nama lokasi', hintText:'Kantor Pusat'), validator: (v)=>(v==null||v.trim().length<2)?'Minimal 2 karakter':null),
      Row(children:[const Expanded(child: Text('Koordinat', style: TextStyle(fontSize:12,color: AppColors.textSecondary,fontWeight:FontWeight.w600))), TextButton.icon(onPressed: _gettingLocation?null:_useCurrentLocation, icon: _gettingLocation? const SizedBox(width:14,height:14,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.my_location_rounded,size:16), label: const Text('GPS saat ini'))]),
      if(_locationError!=null) Text(_locationError!, style: const TextStyle(color: AppColors.error,fontSize:12)),
      TextFormField(controller: _lat, keyboardType: const TextInputType.numberWithOptions(signed:true,decimal:true), decoration: const InputDecoration(labelText:'Latitude (-90..90)'), validator: (v){ final n=double.tryParse(v??''); if(n==null||n<-90||n>90) return 'Invalid'; return null;}),
      TextFormField(controller: _lng, keyboardType: const TextInputType.numberWithOptions(signed:true,decimal:true), decoration: const InputDecoration(labelText:'Longitude (-180..180)'), validator: (v){ final n=double.tryParse(v??''); if(n==null||n<-180||n>180) return 'Invalid'; return null;}),
      TextFormField(controller: _radius, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText:'Radius (meter)'), validator: (v){ final n=int.tryParse(v??''); if(n==null||n<1) return 'Minimal 1'; return null;}),
      SwitchListTile(value: _active, onChanged: (v)=>setState(()=>_active=v), title: const Text('Aktif',style: TextStyle(fontWeight:FontWeight.w600)), contentPadding: EdgeInsets.zero, activeThumbColor: AppColors.primary),
    ],
  );
  }
}
