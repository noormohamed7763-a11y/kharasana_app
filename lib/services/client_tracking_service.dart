import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:flutter/foundation.dart';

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
  }) {
    return TrackingState(
      driverLatitude: driverLatitude ?? this.driverLatitude,
      driverLongitude: driverLongitude ?? this.driverLongitude,
      isTrackingActive: isTrackingActive ?? this.isTrackingActive,
    );
  }
}

/// كلاس خدمة التتبع الخاص بالعميل باستخدام StateNotifier
class ClientTrackingService extends StateNotifier<TrackingState> {
  HubConnection? _hubConnection;
  String? _apiUrl;
  int? _currentOrderId;

  ClientTrackingService() : super(TrackingState());

  // عند الاتصال، يمكنك تمرير الـ API URL
  Future<void> connect(String apiUrl) async {
    _apiUrl = apiUrl;
    _hubConnection = HubConnectionBuilder()
        .withUrl("$apiUrl/trackingHub")
        .build();

    // الاستماع لأحداث تحديث الموقع
    _hubConnection?.on("ReceiveLocationUpdate", (arguments) {
      if (arguments != null && arguments.length >= 2) {
        state = state.copyWith(
          driverLatitude: (arguments[0] as num?)?.toDouble(),
          driverLongitude: (arguments[1] as num?)?.toDouble(),
          isTrackingActive: true,
        );
      }
    });

    await _hubConnection?.start();
    debugPrint("Client Tracking Hub Connected!");
  }

  // للانضمام إلى مجموعة تتبع طلب معين
  Future<void> joinOrderTracking(int orderId) async {
    if (_hubConnection?.state == HubConnectionState.Connected) {
      await _hubConnection?.invoke("JoinOrderTracking", args: [orderId as Object]);
      _currentOrderId = orderId;
      debugPrint("Joined tracking for order $orderId");
    }
  }

  // لمغادرة مجموعة تتبع طلب معين
  Future<void> leaveOrderTracking() async {
    if (_hubConnection?.state == HubConnectionState.Connected && _currentOrderId != null) {
      await _hubConnection?.invoke("LeaveOrderTracking", args: [_currentOrderId as Object]);
      _currentOrderId = null;
      state = state.copyWith(
        driverLatitude: null,
        driverLongitude: null,
        isTrackingActive: false,
      );
      debugPrint("Left tracking group.");
    }
  }

  // لقطع الاتصال بالكامل
  Future<void> disconnect() async {
    await leaveOrderTracking();
    await _hubConnection?.stop();
    state = TrackingState(); // إعادة تعيين الحالة عند قطع الاتصال
    debugPrint("Client Tracking Hub Disconnected!");
  }
}

// Provider لـ ClientTrackingService
final clientTrackingServiceProvider = StateNotifierProvider<ClientTrackingService, TrackingState>((ref) {
  return ClientTrackingService();
});
