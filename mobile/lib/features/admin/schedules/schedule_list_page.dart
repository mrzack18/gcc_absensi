import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/models/employee.dart';
import '../../../data/models/schedule.dart';
import '../../../data/models/shift.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../data/repositories/schedule_repository.dart';
import '../../../data/repositories/shift_repository.dart';
import '../widgets/admin_drawer.dart';

class ScheduleListPage extends ConsumerStatefulWidget { const ScheduleListPage({super.key}); @override ConsumerState<ScheduleListPage> createState()=>_ScheduleListPageState(); }
class _ScheduleListPageState extends ConsumerState<ScheduleListPage> {
  DateTime _from=DateTime.now(); DateTime _to=DateTime.now().add(const Duration(days:7)); int? _employeeFilter; int? _shiftFilter; late Future<List<Schedule>> _future; int _version=0;
  @override void initState(){ super.initState(); _reload(); }
  void _reload(){ _version++; final f = ref.read(scheduleRepositoryProvider).list(dateFrom: _fmt(_from), dateTo: _fmt(_to), employeeId: _employeeFilter, shiftId: _shiftFilter); setState((){ _future = f; });}
  String _fmt(DateTime d)=> '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  String _formatDay(String dateStr){ try{ final d=DateTime.parse(dateStr); return DateFormat('EEEE, d MMM yyyy', 'id_ID').format(d);}catch(_){ return dateStr;}}
  Future<void> _pickRange() async{ final res=await showDateRangePicker(context:context, firstDate:DateTime(2025), lastDate:DateTime(2030), initialDateRange: DateTimeRange(start:_from,end:_to)); if(res!=null){ setState((){ _from=res.start; _to=res.end;}); _reload();}}
  void _openFilter(){
    int? tmpEmp=_employeeFilter; int? tmpShift=_shiftFilter;
    showAppFilterSheet(context, title:'Filter Jadwal', child: StatefulBuilder(builder:(ctx,setSheet){
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children:[
        FutureBuilder<EmployeeListResult>(future: ref.read(employeeRepositoryProvider).list(limit:100), builder:(c,s){ final items=s.data?.rows??[]; return DropdownButtonFormField<int?>(isExpanded:true, initialValue:tmpEmp, decoration: const InputDecoration(labelText:'Pegawai', isDense:true), items:[const DropdownMenuItem(value:null, child:Text('Semua')), ...items.map((e)=>DropdownMenuItem(value:e.id, child:Text(e.name)))], onChanged:(v)=>setSheet(()=>tmpEmp=v));}),
        const SizedBox(height:AppSpacing.s12),
        FutureBuilder<List<Shift>>(future: ref.read(shiftRepositoryProvider).list(), builder:(c,s){ final items=s.data??[]; return DropdownButtonFormField<int?>(isExpanded:true, initialValue:tmpShift, decoration: const InputDecoration(labelText:'Shift', isDense:true), items:[const DropdownMenuItem(value:null, child:Text('Semua')), ...items.map((e)=>DropdownMenuItem(value:e.id, child:Text('${e.name} (${e.startTime})')))], onChanged:(v)=>setSheet(()=>tmpShift=v));}),
        const SizedBox(height:AppSpacing.s20),
        FilterActionBar(onReset:(){ setSheet((){ tmpEmp=null; tmpShift=null;});}, onApply:(){ setState((){ _employeeFilter=tmpEmp; _shiftFilter=tmpShift;}); Navigator.pop(ctx); _reload();}),
      ]);
    }));
  }
  @override Widget build(BuildContext context){
    final df=DateFormat('d MMM yyyy');
    final hasFilter=_employeeFilter!=null||_shiftFilter!=null;
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Kelola Jadwal'), actions:[IconButton(icon: const Icon(Icons.tune_rounded), onPressed:_openFilter), IconButton(icon: const Icon(Icons.refresh_rounded), onPressed:_reload)]),
      floatingActionButton: Column(mainAxisSize:MainAxisSize.min, crossAxisAlignment:CrossAxisAlignment.end, children:[
        FloatingActionButton.extended(heroTag:'fab_bulk', onPressed:()async{ final ok=await showDialog<bool>(context:context, builder:(_)=>const _BulkScheduleDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.playlist_add_rounded,size:18), label:const Text('Bulk')),
        const SizedBox(height:AppSpacing.s12),
        FloatingActionButton.extended(heroTag:'fab_add', onPressed:()async{ final ok=await showDialog<bool>(context:context, builder:(_)=>const _SingleScheduleDialog()); if(ok==true) _reload();}, icon: const Icon(Icons.add_rounded,size:18), label:const Text('Jadwal')),
      ]),
      body: Column(children:[
        Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.s16,AppSpacing.s12,AppSpacing.s16,AppSpacing.s8), child: Row(children:[
          Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.date_range_rounded,size:18), label: Text('${df.format(_from)} – ${df.format(_to)}', style: const TextStyle(fontSize:13)), onPressed:_pickRange)),
          const SizedBox(width:AppSpacing.s8),
          if(hasFilter) ActionChip(label: const Text('Reset',style:TextStyle(fontSize:12)), avatar: const Icon(Icons.filter_alt_off_rounded,size:14), onPressed:(){ setState((){ _employeeFilter=null; _shiftFilter=null;}); _reload();}),
        ])),
        Expanded(child: FutureBuilder<List<Schedule>>(key: ValueKey(_version), future:_future, builder:(context,snap){
          if(snap.connectionState==ConnectionState.waiting) return const AppListSkeleton();
          if(snap.hasError) return AppErrorState(message: snap.error.toString(), onRetry:_reload);
          final list=snap.data??[];
          if(list.isEmpty) return const AppEmptyState(icon:Icons.calendar_month_rounded, title:'Tidak ada jadwal', subtitle:'Tidak ada jadwal pada rentang ini.');
          return RefreshIndicator(color: AppColors.primary, onRefresh: ()async=>_reload(), child: ListView.separated(padding: const EdgeInsets.all(AppSpacing.s16), itemCount:list.length, separatorBuilder:(_,_)=>const SizedBox(height:AppSpacing.s8), itemBuilder:(_,i){
            final s=list[i]; final statusColor=switch(s.status){'libur'=>AppColors.textSecondary,'cuti'=>AppColors.warning,'tidak_masuk'=>AppColors.error,_=>AppColors.success,};
            final dayLabel = _formatDay(s.date);
            return Material(color: AppColors.surfaceContainer, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.r12), side: const BorderSide(color: AppColors.outlineVariant)), child: Padding(padding: const EdgeInsets.all(AppSpacing.s12), child: Row(children:[
              Container(width:40,height:40, decoration: BoxDecoration(color: statusColor.withValues(alpha:0.12), borderRadius: BorderRadius.circular(AppSpacing.r12)), child: Center(child: Text(s.employeeName.isNotEmpty?s.employeeName[0].toUpperCase():'?', style: TextStyle(color:statusColor, fontWeight:FontWeight.w800)))),
              const SizedBox(width:AppSpacing.s12),
              Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[Text('${s.employeeName} (${s.employeeCode})', style: const TextStyle(fontWeight:FontWeight.w700,fontSize:13)), Text('$dayLabel • ${s.shiftName??s.status}${s.shiftStart!=null?" (${s.shiftStart}–${s.shiftEnd})":""}', style: const TextStyle(fontSize:11,color:AppColors.textSecondary))])),
              IconButton(icon: const Icon(Icons.delete_outline_rounded,size:18,color:AppColors.textTertiary), onPressed:()async{ final confirm=await showDialog<bool>(context:context, builder:(_)=>AlertDialog(title: const Text('Hapus jadwal?'),content: Text('Hapus jadwal ${s.employeeName} tanggal ${s.date}?'),actions:[TextButton(onPressed:()=>Navigator.pop(context,false), child:const Text('Batal')), FilledButton(onPressed:()=>Navigator.pop(context,true), child:const Text('Hapus'))])); if(confirm==true){ try{ await ref.read(scheduleRepositoryProvider).delete(s.id); _reload();} catch(e){ if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Gagal: $e')));} }}),
            ])));
          }));
        })),
      ]),
    );
  }
}

class _SingleScheduleDialog extends ConsumerStatefulWidget { const _SingleScheduleDialog(); @override ConsumerState<_SingleScheduleDialog> createState()=>_SingleScheduleDialogState(); }
class _SingleScheduleDialogState extends ConsumerState<_SingleScheduleDialog> {
  final _formKey=GlobalKey<FormState>(); DateTime _date=DateTime.now(); Employee? _employee; Shift? _shift; String _status='terjadwal'; bool _saving=false; bool _loading=true; List<Employee> _employees=[]; List<Shift> _shifts=[];
  @override void initState(){ super.initState(); _loadOptions(); }
  Future<void> _loadOptions() async{ try{ final empRes=await ref.read(employeeRepositoryProvider).list(limit:100); final shifts=await ref.read(shiftRepositoryProvider).list(); if(!mounted) return; setState((){ _employees=empRes.rows; _shifts=shifts; _loading=false;});} catch(e){ if(mounted){ setState(()=>_loading=false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));}}}
  String _fmt(DateTime d)=> '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  Future<void> _pickDate() async{ final picked=await showDatePicker(context:context, initialDate:_date, firstDate:DateTime(2025), lastDate:DateTime(2030)); if(picked!=null) setState(()=>_date=picked);}
  Future<void> _save() async{ if(!_formKey.currentState!.validate()||_employee==null){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih pegawai dulu'))); return;} setState(()=>_saving=true); try{ await ref.read(scheduleRepositoryProvider).create({'employee_id':_employee!.id,'date':_fmt(_date),'shift_id':_shift?.id,'status':_status}); if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));} finally{ if(mounted) setState(()=>_saving=false);} }
  @override Widget build(BuildContext context){ return AlertDialog(title: const Text('Tambah Jadwal'), content: Form(key:_formKey, child: SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min, children:[
    if(_loading) const Padding(padding: EdgeInsets.symmetric(vertical:32), child: Center(child:CircularProgressIndicator())) else DropdownButtonFormField<Employee>(isExpanded:true, initialValue:_employee, decoration: const InputDecoration(labelText:'Pegawai'), items:[const DropdownMenuItem(value:null, child:Text('— Pilih pegawai —')), ..._employees.map((e)=>DropdownMenuItem(value:e, child:Text('${e.name} (${e.employeeCode})', overflow:TextOverflow.ellipsis)))], onChanged:(v)=>setState(()=>_employee=v), validator:(v)=>v==null?'Pilih pegawai':null),
    const SizedBox(height:AppSpacing.s8),
    OutlinedButton.icon(icon: const Icon(Icons.calendar_today_rounded,size:16), label: Text('Tanggal: ${_fmt(_date)}'), onPressed:_pickDate),
    const SizedBox(height:AppSpacing.s8),
    DropdownButtonFormField<Shift>(isExpanded:true, initialValue:_shift, decoration: const InputDecoration(labelText:'Shift (opsional)', helperText:'Pilih "Libur" untuk set status libur'), items:[const DropdownMenuItem(value:null, child:Text('— (tidak ada shift / libur)')), ..._shifts.map((e)=>DropdownMenuItem(value:e, child:Text('${e.name} (${e.startTime}-${e.endTime})', overflow:TextOverflow.ellipsis)))], onChanged:(v)=>setState((){ _shift=v; if(v==null) _status='libur'; else if(_status=='libur') _status='terjadwal';})),
    const SizedBox(height:AppSpacing.s8),
    DropdownButtonFormField<String>(initialValue:_status, decoration: const InputDecoration(labelText:'Status'), items:const[DropdownMenuItem(value:'terjadwal', child:Text('Terjadwal')), DropdownMenuItem(value:'libur', child:Text('Libur')), DropdownMenuItem(value:'cuti', child:Text('Cuti')), DropdownMenuItem(value:'tidak_masuk', child:Text('Tidak masuk'))], onChanged:(v)=>setState(()=>_status=v??'terjadwal')),
  ]))), actions:[TextButton(onPressed:_saving?null:()=>Navigator.of(context).pop(false), child:const Text('Batal')), FilledButton(onPressed:_saving?null:_save, child:_saving?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('Simpan'))]);
  }
}
class _BulkScheduleDialog extends ConsumerStatefulWidget { const _BulkScheduleDialog(); @override ConsumerState<_BulkScheduleDialog> createState()=>_BulkScheduleDialogState(); }
class _BulkScheduleDialogState extends ConsumerState<_BulkScheduleDialog> {
  DateTime _start=DateTime.now(); DateTime _end=DateTime.now().add(const Duration(days:6)); int? _shiftId; final Set<int> _selectedEmployees={}; bool _skipWeekends=true; bool _saving=false;
  String _fmt(DateTime d)=> '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  Future<void> _pickStart() async{ final p=await showDatePicker(context:context, initialDate:_start, firstDate:DateTime(2025), lastDate:DateTime(2030)); if(p!=null) setState(()=>_start=p);}
  Future<void> _pickEnd() async{ final p=await showDatePicker(context:context, initialDate:_end, firstDate:DateTime(2025), lastDate:DateTime(2030)); if(p!=null) setState(()=>_end=p);}
  Future<void> _save() async{ if(_shiftId==null||_selectedEmployees.isEmpty){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Pilih shift dan minimal 1 pegawai'))); return;} if(_end.isBefore(_start)){ ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tanggal akhir harus setelah tanggal mulai'))); return;} setState(()=>_saving=true); try{ await ref.read(scheduleRepositoryProvider).bulk({'start_date':_fmt(_start),'end_date':_fmt(_end),'employee_ids':_selectedEmployees.toList(),'shift_id':_shiftId,'skip_weekends':_skipWeekends}); if(mounted) Navigator.of(context).pop(true);} catch(e){ if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Gagal: $e')));} finally{ if(mounted) setState(()=>_saving=false);} }
  @override Widget build(BuildContext context){ return AlertDialog(title: const Text('Bulk Jadwal'), content: SizedBox(width:480, child: SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min, crossAxisAlignment:CrossAxisAlignment.stretch, children:[
    FutureBuilder<List<Shift>>(future: ref.read(shiftRepositoryProvider).list(), builder:(context,snap){ final items=snap.data??[]; return DropdownButtonFormField<int?>(isExpanded:true, value:_shiftId, decoration: const InputDecoration(labelText:'Shift'), items:[const DropdownMenuItem<int?>(value:null, child:Text('— Pilih shift —')), ...items.map((e)=>DropdownMenuItem<int?>(value:e.id, child:Text('${e.name} (${e.startTime}-${e.endTime})', overflow:TextOverflow.ellipsis)))], onChanged:(v)=>setState(()=>_shiftId=v));}),
    const SizedBox(height:AppSpacing.s8),
    Row(children:[Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today_rounded,size:16), label: Text('Mulai\n${_fmt(_start)}'), onPressed:_pickStart)), const SizedBox(width:AppSpacing.s8), Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today_rounded,size:16), label: Text('Sampai\n${_fmt(_end)}'), onPressed:_pickEnd))]),
    const SizedBox(height:AppSpacing.s8),
    SwitchListTile(value:_skipWeekends, onChanged:(v)=>setState(()=>_skipWeekends=v), title: const Text('Lewati weekend',style: TextStyle(fontWeight:FontWeight.w600)), contentPadding:EdgeInsets.zero, activeThumbColor:AppColors.primary),
    const SizedBox(height:4), const Text('Pilih pegawai:', style: TextStyle(fontWeight:FontWeight.w600, fontSize:13)),
    FutureBuilder<EmployeeListResult>(future: ref.read(employeeRepositoryProvider).list(limit:100), builder:(context,snap){ final items=snap.data?.rows??[]; if(snap.connectionState==ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()); return Container(constraints: const BoxConstraints(maxHeight:240), decoration: BoxDecoration(border: Border.all(color:AppColors.outlineVariant), borderRadius: BorderRadius.circular(AppSpacing.r12)), child: ListView(shrinkWrap:true, children: items.map((e){ final sel=_selectedEmployees.contains(e.id); return CheckboxListTile(dense:true, value:sel, title: Text('${e.name} (${e.employeeCode})', style: const TextStyle(fontSize:13)), activeColor:AppColors.primary, onChanged:(v){ setState((){ if(v==true) _selectedEmployees.add(e.id); else _selectedEmployees.remove(e.id);});});}).toList()));}),
  ]))), actions:[TextButton(onPressed:_saving?null:()=>Navigator.of(context).pop(false), child:const Text('Batal')), FilledButton(onPressed:_saving?null:_save, child:_saving?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('Generate'))]);
  }
}
