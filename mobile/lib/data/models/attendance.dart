enum AttendanceStatus { hadir, terlambat, tidakHadir, belumCheckout }

AttendanceStatus attendanceStatusFromString(String s) {
  switch (s) {
    case 'hadir':
      return AttendanceStatus.hadir;
    case 'terlambat':
      return AttendanceStatus.terlambat;
    case 'tidak_hadir':
      return AttendanceStatus.tidakHadir;
    case 'belum_checkout':
      return AttendanceStatus.belumCheckout;
    default:
      throw ArgumentError('Unknown attendance status: $s');
  }
}

String attendanceStatusLabel(AttendanceStatus s) {
  switch (s) {
    case AttendanceStatus.hadir:
      return 'Hadir';
    case AttendanceStatus.terlambat:
      return 'Terlambat';
    case AttendanceStatus.tidakHadir:
      return 'Tidak Hadir';
    case AttendanceStatus.belumCheckout:
      return 'Belum Checkout';
  }
}

class ChecklistItemLite {
  ChecklistItemLite({
    required this.id,
    required this.title,
    this.orderIndex = 0,
  });
  final int id;
  final String title;
  final int orderIndex;

  factory ChecklistItemLite.fromJson(Map<String, dynamic> json) => ChecklistItemLite(
        id: json['id'] as int,
        title: json['title'] as String,
        orderIndex: json['order_index'] as int? ?? 0,
      );
}

class ChecklistEntry {
  ChecklistEntry({
    required this.checklistItemId,
    required this.title,
    required this.isChecked,
  });
  final int checklistItemId;
  final String title;
  final bool isChecked;

  factory ChecklistEntry.fromJson(Map<String, dynamic> json) => ChecklistEntry(
        checklistItemId: json['checklist_item_id'] as int,
        title: json['title'] as String,
        isChecked: (json['is_checked'] as int? ?? 0) == 1,
      );
}

class TodaySchedule {
  TodaySchedule({
    required this.id,
    required this.status,
    this.shiftId,
    this.shiftName,
    this.startTime,
    this.endTime,
    this.lateToleranceMin = 15,
  });
  final int id;
  final String status;
  final int? shiftId;
  final String? shiftName;
  final String? startTime;
  final String? endTime;
  final int lateToleranceMin;

  factory TodaySchedule.fromJson(Map<String, dynamic> json) => TodaySchedule(
        id: json['schedule_id'] as int,
        status: json['schedule_status'] as String,
        shiftId: json['shift_id'] as int?,
        shiftName: json['shift_name'] as String?,
        startTime: json['start_time'] as String?,
        endTime: json['end_time'] as String?,
        lateToleranceMin: json['late_tolerance_min'] as int? ?? 15,
      );
}

class TodayAttendance {
  TodayAttendance({
    required this.id,
    this.checkInAt,
    this.checkOutAt,
    required this.date,
    required this.status,
    this.overtimeMinutes = 0,
  });
  final int id;
  final String? checkInAt;
  final String? checkOutAt;
  final String date;
  final AttendanceStatus status;
  final int overtimeMinutes;

  bool get hasCheckedIn => checkInAt != null;
  bool get hasCheckedOut => checkOutAt != null;

  factory TodayAttendance.fromJson(Map<String, dynamic> json) => TodayAttendance(
        id: json['id'] as int,
        checkInAt: json['check_in_at'] as String?,
        checkOutAt: json['check_out_at'] as String?,
        date: json['date'] as String,
        status: attendanceStatusFromString(json['status'] as String),
        overtimeMinutes: json['overtime_minutes'] as int? ?? 0,
      );
}

class UpcomingScheduleItem {
  UpcomingScheduleItem({
    required this.scheduleId,
    required this.date,
    required this.status,
    this.shiftId,
    this.shiftName,
    this.startTime,
    this.endTime,
  });
  final int scheduleId;
  final String date; // YYYY-MM-DD
  final String status;
  final int? shiftId;
  final String? shiftName;
  final String? startTime;
  final String? endTime;

  factory UpcomingScheduleItem.fromJson(Map<String, dynamic> json) =>
      UpcomingScheduleItem(
        scheduleId: json['schedule_id'] as int,
        date: json['date'] as String,
        status: json['schedule_status'] as String,
        shiftId: json['shift_id'] as int?,
        shiftName: json['shift_name'] as String?,
        startTime: json['start_time'] as String?,
        endTime: json['end_time'] as String?,
      );
}

class TodayBundle {
  TodayBundle({
    required this.date,
    required this.schedule,
    required this.attendance,
    required this.activeChecklists,
    required this.upcomingSchedule,
  });
  final String date;
  final TodaySchedule? schedule;
  final TodayAttendance? attendance;
  final List<ChecklistItemLite> activeChecklists;
  final List<UpcomingScheduleItem> upcomingSchedule;

  factory TodayBundle.fromJson(Map<String, dynamic> json) => TodayBundle(
        date: json['date'] as String,
        schedule: json['schedule'] != null
            ? TodaySchedule.fromJson(json['schedule'] as Map<String, dynamic>)
            : null,
        attendance: json['attendance'] != null
            ? TodayAttendance.fromJson(json['attendance'] as Map<String, dynamic>)
            : null,
        activeChecklists: ((json['active_checklists'] as List?) ?? const [])
            .map((e) => ChecklistItemLite.fromJson(e as Map<String, dynamic>))
            .toList(),
        upcomingSchedule: ((json['upcoming_schedule'] as List?) ?? const [])
            .map((e) => UpcomingScheduleItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AttendanceListItem {
  AttendanceListItem({
    required this.id,
    required this.date,
    this.checkInAt,
    this.checkOutAt,
    required this.status,
    this.overtimeMinutes = 0,
    this.shiftName,
    this.shiftStart,
    this.shiftEnd,
  });
  final int id;
  final String date;
  final String? checkInAt;
  final String? checkOutAt;
  final AttendanceStatus status;
  final int overtimeMinutes;
  final String? shiftName;
  final String? shiftStart;
  final String? shiftEnd;

  factory AttendanceListItem.fromJson(Map<String, dynamic> json) => AttendanceListItem(
        id: json['id'] as int,
        date: json['date'] as String,
        checkInAt: json['check_in_at'] as String?,
        checkOutAt: json['check_out_at'] as String?,
        status: attendanceStatusFromString(json['status'] as String),
        overtimeMinutes: json['overtime_minutes'] as int? ?? 0,
        shiftName: json['shift_name'] as String?,
        shiftStart: json['shift_start'] as String?,
        shiftEnd: json['shift_end'] as String?,
      );
}

class AttendanceDetail {
  AttendanceDetail({
    required this.id,
    required this.date,
    required this.status,
    required this.checkInAt,
    required this.checkInPhotoPath,
    required this.checkInLat,
    required this.checkInLng,
    this.checkOutAt,
    this.checkOutPhotoPath,
    this.checkOutLat,
    this.checkOutLng,
    required this.overtimeMinutes,
    required this.employeeName,
    required this.employeeCode,
    required this.checklists,
    this.shiftName,
    this.shiftStart,
    this.shiftEnd,
    this.workReport,
  });

  final int id;
  final String date;
  final AttendanceStatus status;
  final String? checkInAt;
  final String? checkInPhotoPath;
  final double? checkInLat;
  final double? checkInLng;
  final String? checkOutAt;
  final String? checkOutPhotoPath;
  final double? checkOutLat;
  final double? checkOutLng;
  final int overtimeMinutes;
  final String employeeName;
  final String employeeCode;
  final List<ChecklistEntry> checklists;
  final String? shiftName;
  final String? shiftStart;
  final String? shiftEnd;
  final String? workReport;

  Duration? get workingDuration {
    if (checkInAt == null || checkOutAt == null) return null;
    try {
      final inTime = DateTime.parse(checkInAt!);
      final outTime = DateTime.parse(checkOutAt!);
      final diff = outTime.difference(inTime);
      return diff.isNegative ? null : diff;
    } catch (_) {
      return null;
    }
  }

  String? get workingDurationFormatted {
    final diff = workingDuration;
    if (diff == null) return null;

    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final hours = twoDigits(diff.inHours);
    final minutes = twoDigits(diff.inMinutes.remainder(60));
    final seconds = twoDigits(diff.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  bool get isWorkingDurationMet {
    final diff = workingDuration;
    if (diff == null) return false;
    return diff >= const Duration(hours: 5);
  }

  String? get workingDurationStatusText {
    final diff = workingDuration;
    if (diff == null) return null;

    final target = const Duration(hours: 5);
    String twoDigits(int n) => n.toString().padLeft(2, "0");

    if (diff < target) {
      final shortfall = target - diff;
      final h = twoDigits(shortfall.inHours);
      final m = twoDigits(shortfall.inMinutes.remainder(60));
      final s = twoDigits(shortfall.inSeconds.remainder(60));
      return "Belum Memenuhi Jam Kerja -$h:$m:$s";
    } else {
      final surplus = diff - target;
      final h = twoDigits(surplus.inHours);
      final m = twoDigits(surplus.inMinutes.remainder(60));
      final s = twoDigits(surplus.inSeconds.remainder(60));
      return "Memenuhi Jam Kerja +$h:$m:$s";
    }
  }

  factory AttendanceDetail.fromJson(Map<String, dynamic> json) => AttendanceDetail(
        id: json['id'] as int,
        date: json['date'] as String,
        status: attendanceStatusFromString(json['status'] as String),
        checkInAt: json['check_in_at'] as String?,
        checkInPhotoPath: json['check_in_photo_path'] as String?,
        checkInLat: (json['check_in_lat'] as num?)?.toDouble(),
        checkInLng: (json['check_in_lng'] as num?)?.toDouble(),
        checkOutAt: json['check_out_at'] as String?,
        checkOutPhotoPath: json['check_out_photo_path'] as String?,
        checkOutLat: (json['check_out_lat'] as num?)?.toDouble(),
        checkOutLng: (json['check_out_lng'] as num?)?.toDouble(),
        overtimeMinutes: json['overtime_minutes'] as int? ?? 0,
        employeeName: json['employee_name'] as String,
        employeeCode: json['employee_code'] as String,
        checklists: ((json['checklists'] as List?) ?? const [])
            .map((e) => ChecklistEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        shiftName: json['shift_name'] as String?,
        shiftStart: json['shift_start'] as String?,
        shiftEnd: json['shift_end'] as String?,
        workReport: json['work_report'] as String?,
      );
}
