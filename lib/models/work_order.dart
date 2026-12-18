
enum WorkOrderStatus {
  open,
  inProgress,
  completed,
}

class WorkOrder {
  const WorkOrder({
    required this.id,
    required this.title,
    required this.location,
    required this.description,
    required this.dueDate,
    required this.createdAt,
    this.status = WorkOrderStatus.open,
  });

  final String id;
  final String title;
  final String location;
  final String description;
  final DateTime dueDate;
  final DateTime createdAt;
  final WorkOrderStatus status;

  bool get isOverdue {
    return status != WorkOrderStatus.completed &&
        dueDate.isBefore(DateTime.now());
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'location': location,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
    };
  }

  factory WorkOrder.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return WorkOrder(
      id: id,
      title: map['title'] as String? ?? '',
      location: map['location'] as String? ?? '',
      description: map['description'] as String? ?? '',
      dueDate: DateTime.tryParse(
            map['dueDate'] as String? ?? '',
          ) ??
          DateTime.now(),
      createdAt: DateTime.tryParse(
            map['createdAt'] as String? ?? '',
          ) ??
          DateTime.now(),
      status: WorkOrderStatus.values.firstWhere(
        (status) => status.name == map['status'],
        orElse: () => WorkOrderStatus.open,
      ),
    );
  }

  WorkOrder copyWith({
    String? title,
    String? location,
    String? description,
    DateTime? dueDate,
    WorkOrderStatus? status,
  }) {
    return WorkOrder(
      id: id,
      title: title ?? this.title,
      location: location ?? this.location,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }
}
