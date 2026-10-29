import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class TrackingService {
  HubConnection? _hubConnection;
  StreamSubscription<Position>? _positionSubscription;
  bool _isConnected = false;

  Future<void> connect(String apiUrl) async {
    _hubConnection = HubConnectionBuilder()
        .withUrl("$apiUrl/trackingHub")
        .build();

    await _hubConnection?.start();
    _isConnected = true;
  }

  Future<void> startTracking(int orderId) async {
    if (!_isConnected) return;

    // الحصول على الموقع وتحديثه دورياً (كل 10 ثوانٍ)
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // تحديث فقط عند التحرك مسافة 10 أمتار
      ),
    ).listen((Position position) async {
      await _hubConnection?.invoke("UpdateDriverLocation", args: [orderId, position.latitude, position.longitude]);
    });
  }

  Future<void> stopTracking() async {
    _positionSubscription?.cancel();
    await _hubConnection?.stop();
    _isConnected = false;
  }
}
