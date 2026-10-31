import '../../../../core/utils/api_enums.dart';

class CreateTripDto {
  final double quantity;
  final int? driverId;
  final String? truckPlate;
  final bool hasPump;
  final int? pumpDriverId;
  final DateTime? scheduledAt;
  final String? notes;

  CreateTripDto({
    required this.quantity,
    this.driverId,
    this.truckPlate,
    required this.hasPump,
    this.pumpDriverId,
    this.scheduledAt,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'quantity': quantity,
      'driverId': driverId,
      'truckPlate': truckPlate,
      'hasPump': hasPump,
      'pumpDriverId': pumpDriverId,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'notes': notes,
    };
  }
}
