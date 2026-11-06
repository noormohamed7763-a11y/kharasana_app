class PendingActionDto {
  final String id;
  final String actionType; // e.g., 'create_order', 'add_payment'
  final int? userId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final String? failureMessage;
  final bool isBlocked;

  PendingActionDto({
    required this.id,
    required this.actionType,
    this.userId,
    required this.payload,
    required this.createdAt,
    this.failureMessage,
    this.isBlocked = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actionType': actionType,
        'userId': userId,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'failureMessage': failureMessage,
        'isBlocked': isBlocked,
      };

  factory PendingActionDto.fromJson(Map<String, dynamic> json) => PendingActionDto(
        id: json['id'],
        actionType: json['actionType'],
        userId: json['userId'] as int? ?? (json['payload'] as Map?)?['clientId'] as int?,
        payload: json['payload'],
        createdAt: DateTime.parse(json['createdAt']),
        failureMessage: json['failureMessage'] as String?,
        isBlocked: json['isBlocked'] as bool? ?? false,
      );

  PendingActionDto copyWith({String? failureMessage, bool? isBlocked}) =>
      PendingActionDto(
        id: id,
        actionType: actionType,
        userId: userId,
        payload: payload,
        createdAt: createdAt,
        failureMessage: failureMessage ?? this.failureMessage,
        isBlocked: isBlocked ?? this.isBlocked,
      );
}
