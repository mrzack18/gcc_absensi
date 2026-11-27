class Owner {
  Owner({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? createdAt;

  factory Owner.fromJson(Map<String, dynamic> json) => Owner(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        createdAt: json['created_at'] as String?,
      );
}
