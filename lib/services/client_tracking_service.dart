import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/app_logger.dart';

class TrackingState {
  final double? driverLatitude;
  final double? driverLongitude;
  final bool isTrackingActive;
  final bool isConnected;

  TrackingState({
    this.driverLatitude,
    this.driverLongitude,
    this.isTrackingActive = false,
    this.isConnected = false,
  });

  TrackingState copyWith({
    double? driverLatitude,
    double? driverLongitude,
    bool? isTrackingActive,
    bool? isConnected,
    bool clearLocation = false,
  }) {
    return TrackingState(
      driverLatitude:
          clearLocation ? null : driverLatitude ?? this.driverLatitude,
      driverLongitude:
          clearLocation ? null : driverLongitude ?? this.driverLongitude,
      isTrackingActive: isTrackingActive ?? this.isTrackingActive,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}

/// خدمة تتبع الشحنة للعميل باستخدام SignalR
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
        accessTokenFactory: () async => await _secureStorage.readToken() ?? '',
      ),
    )
        .withAutomaticReconnect(
      retryDelays: [0, 2000, 5000, 10000, 20000],
    ).build();

    _hubConnection = connection;
    _apiUrl = hubUrl;

    connection.onreconnecting(({error}) {
      state = state.copyWith(isConnected: false);
      AppLogger.warning(
          'ClientTrackingService', 'جارٍ استعادة اتصال تتبع العميل...');
    });

    connection.onreconnected(({connectionId}) {
      state = state.copyWith(isConnected: true);
      AppLogger.info('ClientTrackingService', 'تمت استعادة اتصال تتبع العميل');
      // إعادة الاشتراك في الطلب بعد استعادة الاتصال
      if (_currentOrderId != null) {
        connection
            .invoke('JoinOrderTracking', args: <Object>[_currentOrderId!]);
      }
    });

    connection.onclose(({error}) {
      state = state.copyWith(isConnected: false);
      AppLogger.warning('ClientTrackingService', 'انقطع اتصال تتبع العميل');
    });

    // الاستماع لأحداث تحديث الموقع
    connection.on('ReceiveLocationUpdate', _onLocationUpdate);

    await connection.start();
    state = state.copyWith(isConnected: true);
    AppLogger.info('ClientTrackingService', 'تم الاتصال بمركز تتبع الشحنة');
  }

  void _onLocationUpdate(List<Object?>? arguments) {
    if (arguments != null && arguments.length >= 2) {
      state = state.copyWith(
        driverLatitude: (arguments[0] as num?)?.toDouble(),
        driverLongitude: (arguments[1] as num?)?.toDouble(),
        isTrackingActive: true,
      );
    }
  }

  // الانضمام إلى تتبع طلب معين
  Future<void> joinOrderTracking(int orderId) async {
    final connection = _hubConnection;
    if (connection?.state != HubConnectionState.Connected) {
      throw StateError('Tracking hub is not connected.');
    }
    if (_currentOrderId == orderId) return;
    if (_currentOrderId != null) await leaveOrderTracking();
    await connection!.invoke('JoinOrderTracking', args: [orderId]);
    _currentOrderId = orderId;
    AppLogger.info(
        'ClientTrackingService', 'انضم العميل لتتبع الطلب #$orderId');
  }

  // مغادرة تتبع طلب معين
  Future<void> leaveOrderTracking() async {
    final orderId = _currentOrderId;
    _currentOrderId = null;
    state = state.copyWith(clearLocation: true, isTrackingActive: false);

    final connection = _hubConnection;
    if (orderId != null && connection?.state == HubConnectionState.Connected) {
      try {
        await connection!.invoke('LeaveOrderTracking', args: [orderId]);
      } catch (e) {
        AppLogger.warning(
            'ClientTrackingService', 'تعذر مغادرة مجموعة التتبع: $e');
      }
    }
  }

  // قطع الاتصال وإلغاء كافة الـ Callbacks بالكامل
  Future<void> disconnect() async {
    final connection = _hubConnection;
    _hubConnection = null;
    _apiUrl = null;
    _currentOrderId = null;

    if (connection != null) {
      // إلغاء الاشتراك من أحداث SignalR تماماً لمنع استقبال أي callback لاحق
      connection.off('ReceiveLocationUpdate');
      if (connection.state == HubConnectionState.Connected) {
        try {
          await connection.stop();
        } catch (e) {
          AppLogger.warning(
              'ClientTrackingService', 'خطأ أثناء إيقاف الاتصال: $e');
        }
      }
    }

    state = TrackingState();
    AppLogger.info(
        'ClientTrackingService', 'تم إنهاء اتصال تتبع العميل ومسح الحالة');
  }
}
