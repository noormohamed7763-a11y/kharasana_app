import '../../../../core/utils/api_enums.dart';
import 'create_trip_dto.dart';

class CreateTripsBatchDto {
  final List<CreateTripDto> trips;

  CreateTripsBatchDto({required this.trips});

  Map<String, dynamic> toJson() {
    return {
      'trips': trips.map((t) => t.toJson()).toList(),
    };
  }
}
