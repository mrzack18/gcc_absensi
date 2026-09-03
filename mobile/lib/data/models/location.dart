class OfficeLocation {
  OfficeLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeter,
    required this.isActive,
  });

  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final int radiusMeter;
  final bool isActive;

  factory OfficeLocation.fromJson(Map<String, dynamic> json) => OfficeLocation(
        id: json['id'] as int,
        name: json['name'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        radiusMeter: json['radius_meter'] as int? ?? 50,
        isActive: (json['is_active'] as int? ?? 1) == 1,
      );
}
