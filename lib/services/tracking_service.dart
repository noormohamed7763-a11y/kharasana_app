import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/app_logger.dart';

enum TrackingConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

class TrackingService {
  HubConnection? _hubConnection;
  StreamSubscription<Position>? _positionSubscription;
  String? _hubUrl;
  final Set<int> _trackedOrderIds = {};
  final SecureStorageService _secureStorage;

  TrackingConnectionStatus _status = TrackingConnectionStatus.disconnected;
  TrackingConnectionStatus get status => _status;

  // Coalescing: منع تداخل نداءات invoke وبث أحدث موقع فقط
  bool _isSending = false;
  Position? _pendingPosition;

  TrackingService(this._secureStorage);

  Future<void> connect(String hubUrl) async {
    if (_status == TrackingConnectionStatus.connected && _hubUrl == hubUrl) {
      return;
    }
    await stopTracking();

    _status = TrackingConnectionStatus.connecting;

    try {
      final connection = HubConnectionBuilder()
          .withUrl(
        hubUrl,
        options: HttpConnectionOptions(
          accessTokenFactory: () async =>
              await _secureStorage.readToken() ?? '',
        ),
      )
          .withAutomaticReconnect(
        retryDelays: [0, 2000, 5000, 10000, 20000],
      ).build();

      connection.onreconnecting(({error}) {
        _status = TrackingConnectionStatus.reconnecting;
        AppLogger.warning(
            'TrackingService', 'جارٍ إعادة الاتصال بمركز التتبع...');
      });

      connection.onreconnected(({connectionId}) {
        _status = TrackingConnectionStatus.connected;
        AppLogger.info(
            'TrackingService', 'تمت استعادة الاتصال بمركز التتبع بنجاح');
      });

      connection.onclose(({error}) {
        _status = TrackingConnectionStatus.disconnected;
        AppLogger.warning('TrackingService', 'انقطع الاتصال بمركز التتبع');
      });

      _hubConnection = connection;
      _hubUrl = hubUrl;
      await connection.start();
      _status = TrackingConnectionStatus.connected;
    } catch (e, st) {
      _status = TrackingConnectionStatus.disconnected;
      AppLogger.error('TrackingService', e, st, 'تعذر الاتصال بمركز التتبع');
      rethrow;
    }
  }

  Future<bool> checkAndRequestLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      AppLogger.warning(
          'TrackingService', 'خدمة تحديد الموقع الجغرافي (GPS) معطلة');
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        AppLogger.warning('TrackingService', 'تم رفض إذن الوصول إلى الموقع');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      AppLogger.warning(
        'TrackingService',
        'تم رفض إذن الموقع بشكل دائم. يتطلب التفعيل من إعدادات الهاتف',
      );
      return false;
    }

    return true;
  }

  Future<void> startTracking(int orderId) async {
    if (_status != TrackingConnectionStatus.connected ||
        _hubConnection == null) {
      throw StateError('Tracking hub is not connected.');
    }

    final hasPermission = await checkAndRequestLocationPermission();
    if (!hasPermission) {
      throw StateError('Location permission was denied or GPS is disabled.');
    }

    if (!_trackedOrderIds.add(orderId) || _positionSubscription != null) return;

    final locationSettings = defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
            allowBackgroundLocationUpdates: true,
            showBackgroundLocationIndicator: true,
            pauseLocationUpdatesAutomatically: false,
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      _onPositionUpdate,
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error(
          'TrackingService',
          error,
          stackTrace,
          'فشل تدفق موقع السائق',
        );
      },
    );
  }

  void _onPositionUpdate(Position position) {
    _pendingPosition = position;
    if (!_isSending) {
      _dispatchCoalescedLocation();
    }
  }

  Future<void> _dispatchCoalescedLocation() async {
    if (_isSending) return;
    _isSending = true;

    while (_pendingPosition != null) {
      final pos = _pendingPosition!;
      _pendingPosition = null;

      final connection = _hubConnection;
      if (_status != TrackingConnectionStatus.connected ||
          connection?.state != HubConnectionState.Connected) {
        break;
      }

      for (final orderId in _trackedOrderIds.toList()) {
        try {
          await connection!.invoke(
            'UpdateDriverLocation',
            args: [orderId, pos.latitude, pos.longitude],
          );
        } catch (error, stackTrace) {
          AppLogger.error(
            'TrackingService',
            error,
            stackTrace,
            'تعذّر إرسال موقع السائق للطلب #$orderId',
          );
        }
      }
    }

    _isSending = false;
  }

  Future<void> stopTracking({int? orderId}) async {
    if (orderId == null) {
      _trackedOrderIds.clear();
    } else {
      _trackedOrderIds.remove(orderId);
    }
    if (_trackedOrderIds.isNotEmpty) return;

    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _pendingPosition = null;
    _isSending = false;

    final connection = _hubConnection;
    _hubConnection = null;
    _hubUrl = null;
    _status = TrackingConnectionStatus.disconnected;

    if (connection?.state == HubConnectionState.Connected) {
      try {
        await connection!.stop();
      } catch (e) {
        AppLogger.warning('TrackingService', 'خطأ أثناء إيقاف الاتصال: $e');
      }
    }
  }
}
