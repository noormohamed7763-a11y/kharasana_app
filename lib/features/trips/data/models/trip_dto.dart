import '../../../../core/utils/api_enums.dart';

class TripDto {
  final int tripId;
  final int orderId;
  final int factoryId;
  final int sequence;
  final double quantity;
  final int? driverId;
  final String? driverName;
  final String? truckPlate;
  final bool hasPump;
  final int? pumpDriverId;
  final String? pumpDriverName;
  final TripStatus status;
  final String statusNameAr;
  final DateTime? scheduledAt;
  final DateTime? departedAt;
  final DateTime? arrivedAt;
  final DateTime? unloadedAt;
  final DateTime? completedAt;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  TripDto({
    required this.tripId,
    required this.orderId,
    required this.factoryId,
    required this.sequence,
    required this.quantity,
    this.driverId,
    this.driverName,
    this.truckPlate,
    required this.hasPump,
    this.pumpDriverId,
    this.pumpDriverName,
    required this.status,
    required this.statusNameAr,
    this.scheduledAt,
    this.departedAt,
    this.arrivedAt,
    this.unloadedAt,
    this.completedAt,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  factory TripDto.fromJson(Map<String, dynamic> json) {
    return TripDto(
      tripId: json['tripId'] as int,
      orderId: json['orderId'] as int,
      factoryId: json['factoryId'] as int? ?? 0,
      sequence: json['sequence'] as int? ?? 0,
      quantity: (json['quantity'] as num).toDouble(),
      driverId: json['driverId'] as int?,
      driverName: json['driverName'] as String?,
      truckPlate: json['truckPlate'] as String?,
      hasPump: json['hasPump'] as bool? ?? false,
      pumpDriverId: json['pumpDriverId'] as int?,
      pumpDriverName: json['pumpDriverName'] as String?,
      status: TripStatus.fromApiValue(json['status']),
      statusNameAr: json['statusNameAr'] as String? ?? '',
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.tryParse(json['scheduledAt'] as String)
          : null,
      departedAt: json['departedAt'] != null
          ? DateTime.tryParse(json['departedAt'] as String)
          : null,
      arrivedAt: json['arrivedAt'] != null
          ? DateTime.tryParse(json['arrivedAt'] as String)
          : null,
      unloadedAt: json['unloadedAt'] != null
          ? DateTime.tryParse(json['unloadedAt'] as String)
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tripId': tripId,
      'orderId': orderId,
      'factoryId': factoryId,
      'sequence': sequence,
      'quantity': quantity,
      'driverId': driverId,
      'driverName': driverName,
      'truckPlate': truckPlate,
      'hasPump': hasPump,
      'pumpDriverId': pumpDriverId,
      'pumpDriverName': pumpDriverName,
      'status': status.toApiValue(),
      'statusNameAr': statusNameAr,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'departedAt': departedAt?.toIso8601String(),
      'arrivedAt': arrivedAt?.toIso8601String(),
      'unloadedAt': unloadedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
