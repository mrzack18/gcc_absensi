class ChecklistItem {
  ChecklistItem({
    required this.id,
    required this.title,
    required this.isActive,
    required this.orderIndex,
  });

  final int id;
  final String title;
  final bool isActive;
  final int orderIndex;

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as int,
        title: json['title'] as String,
        isActive: (json['is_active'] as int? ?? 1) == 1,
        orderIndex: json['order_index'] as int? ?? 0,
      );
}
