import 'dart:async';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:geolocator/geolocator.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';

@pragma('vm:entry-point')
Future<void> initializeBackgroundService(int orderId, String apiUrl) async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(autoStart: false),
  );

  await service.startService();
  service.invoke("setTrackingData", {"orderId": orderId, "apiUrl": apiUrl});
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  HubConnection? hubConnection;
  int? orderId;
  String? apiUrl;

  // استقبال البيانات من التطبيق الرئيسي
  service.on("setTrackingData").listen((event) {
    orderId = event?["orderId"];
    apiUrl = event?["apiUrl"];

    if (apiUrl != null && orderId != null) {
      hubConnection = HubConnectionBuilder()
          .withUrl("$apiUrl/trackingHub")
          .build();
      hubConnection?.start();
    }
  });

  // تحديث الموقع دورياً
  Timer.periodic(const Duration(seconds: 10), (timer) async {
    if (hubConnection != null && orderId != null) {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      await hubConnection!.invoke("UpdateDriverLocation",
        args: [orderId, position.latitude, position.longitude]
      );
    }
  });

  service.on("stopService").listen((event) {
    service.stopSelf();
  });
}
