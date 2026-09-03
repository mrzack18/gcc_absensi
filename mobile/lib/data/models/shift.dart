class Shift {
  Shift({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.lateToleranceMin,
    required this.isActive,
  });

  final int id;
  final String name;
  final String startTime; // HH:MM
  final String endTime; // HH:MM
  final int lateToleranceMin;
  final bool isActive;

  factory Shift.fromJson(Map<String, dynamic> json) => Shift(
        id: json['id'] as int,
        name: json['name'] as String,
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        lateToleranceMin: json['late_tolerance_min'] as int? ?? 15,
        isActive: (json['is_active'] as int? ?? 1) == 1,
      );

  @override
  bool operator ==(Object other) => identical(this, other) || (other is Shift && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
