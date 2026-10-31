import '../../../../core/utils/api_enums.dart';

class UpdateTripStatusDto {
  final TripStatus status;
  final String? notes;

  UpdateTripStatusDto({
    required this.status,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'status': status.toApiValue(),
      'notes': notes,
    };
  }
}
