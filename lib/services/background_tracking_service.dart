import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import 'package:flutter/foundation.dart';
import '../core/utils/app_logger.dart';
import '../core/storage/secure_storage_service.dart';

Future<void> initializeBackgroundService(int orderId, String hubUrl) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    throw UnsupportedError(
      'Background tracking is supported on Android and iOS.',
    );
  }

  final service = FlutterBackgroundService();
  final ready = Completer<void>();
  final readySubscription = service.on('serviceReady').listen((_) {
    if (!ready.isCompleted) ready.complete();
  });

  try {
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.configure(
        androidConfiguration: AndroidConfiguration(
          onStart: onStart,
          autoStart: false,
          isForegroundMode: true,
          foregroundServiceNotificationId: 888,
          initialNotificationTitle: 'خرسانة',
          initialNotificationContent: 'مشاركة موقع الشحنة جارية',
          foregroundServiceTypes: [AndroidForegroundType.location],
        ),
        iosConfiguration: IosConfiguration(
          onForeground: onStart,
          autoStart: false,
        ),
      );
      await service.startService();
    } else {
      service.invoke('ping');
    }

    await ready.future.timeout(const Duration(seconds: 10));
    service.invoke('setTrackingData', {'orderId': orderId, 'hubUrl': hubUrl});
  } finally {
    await readySubscription.cancel();
  }
}

void stopBackgroundTracking() {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  FlutterBackgroundService().invoke('stopService');
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  HubConnection? hubConnection;
  int? orderId;
  String? hubUrl;
  final secureStorage = SecureStorageService(const FlutterSecureStorage());
  StreamSubscription<Position>? positionSubscription;
  StreamSubscription<Map<String, dynamic>?>? trackingSubscription;
  StreamSubscription<Map<String, dynamic>?>? stopSubscription;
  StreamSubscription<Map<String, dynamic>?>? pingSubscription;
  var isConnecting = false;

  Future<void> sendLocation(Position position) async {
    final connection = hubConnection;
    final currentOrderId = orderId;
    if (connection?.state != HubConnectionState.Connected ||
        currentOrderId == null) {
      return;
    }

    try {
      await connection!.invoke(
        'UpdateDriverLocation',
        args: [currentOrderId, position.latitude, position.longitude],
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'BackgroundTracking',
        error,
        stackTrace,
        'تعذّر إرسال موقع الشحنة #$currentOrderId',
      );
    }
  }

  void startLocationStream() {
    positionSubscription?.cancel();
    positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((position) {
      unawaited(sendLocation(position));
    }, onError: (error, stackTrace) {
      AppLogger.error(
        'BackgroundTracking',
        error,
        stackTrace,
        'خطأ في تدفق الموقع الجغرافي',
      );
    });

    Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    ).then((initialPosition) {
      unawaited(sendLocation(initialPosition));
    }).catchError((error, stackTrace) {
      AppLogger.error(
        'BackgroundTracking',
        error,
        stackTrace,
        'تعذّر الحصول على الموقع المبدئي للشحنة',
      );
    });
  }

  Future<void> connectAndTrack() async {
    if (hubConnection?.state == HubConnectionState.Connected ||
        isConnecting ||
        orderId == null ||
        hubUrl == null) {
      return;
    }

    isConnecting = true;
    final previousConnection = hubConnection;
    if (previousConnection != null) {
      try {
        await previousConnection.stop();
      } catch (_) {
        // The previous SignalR connection may already be closed.
      }
    }

    final connection = HubConnectionBuilder()
        .withUrl(
          hubUrl!,
          options: HttpConnectionOptions(
            accessTokenFactory: () async =>
                await secureStorage.readToken() ?? '',
          ),
        )
        .withAutomaticReconnect()
        .build();
    hubConnection = connection;
    try {
      await connection.start();
      isConnecting = false;
      startLocationStream();
    } catch (error, stackTrace) {
      isConnecting = false;
      AppLogger.error(
        'BackgroundTracking',
        error,
        stackTrace,
        'تعذّر الاتصال بخدمة تتبع الشحنة',
      );
      hubConnection = null;
      try {
        await connection.stop();
      } catch (_) {
        // The failed connection may already be disposed.
      }
    }
  }

  trackingSubscription = service.on('setTrackingData').listen((event) async {
    orderId = event?["orderId"];
    hubUrl = event?['hubUrl'] as String?;
    await positionSubscription?.cancel();
    positionSubscription = null;
    await hubConnection?.stop();
    hubConnection = null;
    await connectAndTrack();
  });

  pingSubscription = service.on('ping').listen((_) {
    service.invoke('serviceReady');
  });

  service.invoke('serviceReady');

  stopSubscription = service.on('stopService').listen((event) async {
    await positionSubscription?.cancel();
    positionSubscription = null;
    await trackingSubscription?.cancel();
    await stopSubscription?.cancel();
    await pingSubscription?.cancel();
    final connection = hubConnection;
    hubConnection = null;
    if (connection?.state == HubConnectionState.Connected) {
      await connection!.stop();
    }
    await service.stopSelf();
  });

  if (kDebugMode) debugPrint('Background tracking service initialized.');
}
