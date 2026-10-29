class PendingActionDto {
  final String id;
  final String actionType; // e.g., 'create_order', 'add_payment'
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  PendingActionDto({
    required this.id,
    required this.actionType,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actionType': actionType,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PendingActionDto.fromJson(Map<String, dynamic> json) => PendingActionDto(
        id: json['id'],
        actionType: json['actionType'],
        payload: json['payload'],
        createdAt: DateTime.parse(json['createdAt']),
      );
}
