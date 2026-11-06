import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/app_logger.dart';

class TrackingService {
  HubConnection? _hubConnection;
  StreamSubscription<Position>? _positionSubscription;
  bool _isConnected = false;
  String? _hubUrl;
  final Set<int> _trackedOrderIds = {};
  final SecureStorageService _secureStorage;

  TrackingService(this._secureStorage);

  Future<void> connect(String hubUrl) async {
    if (_isConnected && _hubUrl == hubUrl) return;
    await stopTracking();

    final connection = HubConnectionBuilder()
        .withUrl(
          hubUrl,
          options: HttpConnectionOptions(
            accessTokenFactory: () async =>
                await _secureStorage.readToken() ?? '',
          ),
        )
        .build();

    _hubConnection = connection;
    _hubUrl = hubUrl;
    await connection.start();
    _isConnected = true;
  }

  Future<void> startTracking(int orderId) async {
    if (!_isConnected || _hubConnection == null) {
      throw StateError('Tracking hub is not connected.');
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
          (position) => unawaited(_sendLocation(position)),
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

  Future<void> _sendLocation(Position position) async {
    final connection = _hubConnection;
    if (!_isConnected || connection?.state != HubConnectionState.Connected) {
      return;
    }

    for (final orderId in _trackedOrderIds.toList()) {
      try {
        await connection!.invoke(
          'UpdateDriverLocation',
          args: [orderId, position.latitude, position.longitude],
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

  Future<void> stopTracking({int? orderId}) async {
    if (orderId == null) {
      _trackedOrderIds.clear();
    } else {
      _trackedOrderIds.remove(orderId);
    }
    if (_trackedOrderIds.isNotEmpty) return;

    await _positionSubscription?.cancel();
    _positionSubscription = null;
    final connection = _hubConnection;
    _hubConnection = null;
    _hubUrl = null;
    _isConnected = false;
    if (connection?.state == HubConnectionState.Connected) {
      await connection!.stop();
    }
  }
}
