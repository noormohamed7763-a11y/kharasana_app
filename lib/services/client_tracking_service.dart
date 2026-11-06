import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import 'package:flutter/foundation.dart';
import '../../core/storage/secure_storage_service.dart';

class TrackingState {
  final double? driverLatitude;
  final double? driverLongitude;
  final bool isTrackingActive;

  TrackingState({
    this.driverLatitude,
    this.driverLongitude,
    this.isTrackingActive = false,
  });

  TrackingState copyWith({
    double? driverLatitude,
    double? driverLongitude,
    bool? isTrackingActive,
    bool clearLocation = false,
  }) {
    return TrackingState(
      driverLatitude: clearLocation
          ? null
          : driverLatitude ?? this.driverLatitude,
      driverLongitude: clearLocation
          ? null
          : driverLongitude ?? this.driverLongitude,
      isTrackingActive: isTrackingActive ?? this.isTrackingActive,
    );
  }
}

/// كلاس خدمة التتبع الخاص بالعميل باستخدام StateNotifier
class ClientTrackingService extends StateNotifier<TrackingState> {
  HubConnection? _hubConnection;
  String? _apiUrl;
  int? _currentOrderId;
  final SecureStorageService _secureStorage;

  ClientTrackingService(this._secureStorage) : super(TrackingState());

  Future<void> connect(String hubUrl) async {
    if (_hubConnection?.state == HubConnectionState.Connected &&
        _apiUrl == hubUrl) {
      return;
    }
    await disconnect();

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
    _apiUrl = hubUrl;

    // الاستماع لأحداث تحديث الموقع
    connection.on('ReceiveLocationUpdate', (arguments) {
      if (arguments != null && arguments.length >= 2) {
        state = state.copyWith(
          driverLatitude: (arguments[0] as num?)?.toDouble(),
          driverLongitude: (arguments[1] as num?)?.toDouble(),
          isTrackingActive: true,
        );
      }
    });

    await connection.start();
    debugPrint("Client Tracking Hub Connected!");
  }

  // للانضمام إلى مجموعة تتبع طلب معين
  Future<void> joinOrderTracking(int orderId) async {
    final connection = _hubConnection;
    if (connection?.state != HubConnectionState.Connected) {
      throw StateError('Tracking hub is not connected.');
    }
    if (_currentOrderId == orderId) return;
    if (_currentOrderId != null) await leaveOrderTracking();
    await connection!.invoke('JoinOrderTracking', args: [orderId]);
    _currentOrderId = orderId;
    debugPrint('Joined tracking for order $orderId');
  }

  // لمغادرة مجموعة تتبع طلب معين
  Future<void> leaveOrderTracking() async {
    final orderId = _currentOrderId;
    _currentOrderId = null;
    state = state.copyWith(clearLocation: true, isTrackingActive: false);

    final connection = _hubConnection;
    if (orderId != null && connection?.state == HubConnectionState.Connected) {
      await connection!.invoke('LeaveOrderTracking', args: [orderId]);
      debugPrint('Left tracking group.');
    }
  }

  // لقطع الاتصال بالكامل
  Future<void> disconnect() async {
    try {
      await leaveOrderTracking();
    } finally {
      final connection = _hubConnection;
      _hubConnection = null;
      _apiUrl = null;
      if (connection?.state == HubConnectionState.Connected) {
        await connection!.stop();
      }
      state = TrackingState();
      debugPrint('Client Tracking Hub Disconnected!');
    }
  }
}
