class PendingActionDto {
  final String id;
  final String actionType; // e.g., 'create_order', 'add_payment'
  final int? userId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final String? failureMessage;
  final bool isBlocked;
  final int retryCount;
  final DateTime? lastAttemptAt;

  PendingActionDto({
    required this.id,
    required this.actionType,
    this.userId,
    required this.payload,
    required this.createdAt,
    this.failureMessage,
    this.isBlocked = false,
    this.retryCount = 0,
    this.lastAttemptAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actionType': actionType,
        'userId': userId,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'failureMessage': failureMessage,
        'isBlocked': isBlocked,
        'retryCount': retryCount,
        if (lastAttemptAt != null)
          'lastAttemptAt': lastAttemptAt!.toIso8601String(),
      };

  factory PendingActionDto.fromJson(Map<String, dynamic> json) =>
      PendingActionDto(
        id: json['id'] as String? ??
            'corrupt_${DateTime.now().millisecondsSinceEpoch}',
        actionType: json['actionType'] as String? ?? 'unknown',
        userId: json['userId'] as int? ??
            (json['payload'] as Map?)?['clientId'] as int?,
        payload: json['payload'] is Map<String, dynamic>
            ? json['payload'] as Map<String, dynamic>
            : (json['payload'] is Map
                ? Map<String, dynamic>.from(json['payload'] as Map)
                : <String, dynamic>{}),
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
        failureMessage: json['failureMessage'] as String?,
        isBlocked: json['isBlocked'] as bool? ?? false,
        retryCount: json['retryCount'] as int? ?? 0,
        lastAttemptAt: json['lastAttemptAt'] != null
            ? DateTime.tryParse(json['lastAttemptAt'] as String)
            : null,
      );

  PendingActionDto copyWith({
    String? failureMessage,
    bool? isBlocked,
    int? retryCount,
    DateTime? lastAttemptAt,
  }) =>
      PendingActionDto(
        id: id,
        actionType: actionType,
        userId: userId,
        payload: payload,
        createdAt: createdAt,
        failureMessage: failureMessage ?? this.failureMessage,
        isBlocked: isBlocked ?? this.isBlocked,
        retryCount: retryCount ?? this.retryCount,
        lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      );
}
