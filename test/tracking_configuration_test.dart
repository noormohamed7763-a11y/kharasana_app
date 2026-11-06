import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/constants/app_constants.dart';
import 'package:kharasana_app/services/client_tracking_service.dart';

void main() {
  test('tracking hub uses the API host and the root hub path', () {
    final apiUri = Uri.parse(AppConstants.apiBaseUrl);
    final hubUri = Uri.parse(AppConstants.trackingHubUrl);

    expect(hubUri.scheme, apiUri.scheme);
    expect(hubUri.authority, apiUri.authority);
    expect(hubUri.path, '/trackingHub');
  });

  test('clearing tracking state removes old driver coordinates', () {
    final state = TrackingState(
      driverLatitude: 15.3,
      driverLongitude: 44.2,
      isTrackingActive: true,
    );

    final cleared = state.copyWith(
      clearLocation: true,
      isTrackingActive: false,
    );

    expect(cleared.driverLatitude, isNull);
    expect(cleared.driverLongitude, isNull);
    expect(cleared.isTrackingActive, isFalse);
  });
}
