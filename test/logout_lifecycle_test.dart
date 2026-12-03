import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/providers/core_providers.dart';
import 'package:kharasana_app/core/session/session_coordinator.dart';
import 'package:kharasana_app/core/storage/secure_storage_service.dart';
import 'package:kharasana_app/core/utils/result.dart';
import 'package:kharasana_app/features/authentication/presentation/providers/auth_controller.dart';
import 'package:kharasana_app/features/authentication/presentation/providers/auth_state.dart';
import 'package:kharasana_app/features/driver/presentation/providers/driver_status_controller.dart';
import 'package:kharasana_app/features/orders/data/datasources/orders_local_data_source.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/users/data/models/user_dto.dart';
import 'package:kharasana_app/features/users/domain/repositories/profile_repository.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';

class _MockSecureStorage extends SecureStorageService {
  final Map<String, String> data = {};

  _MockSecureStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> readToken() async => data['kharasana_jwt_token'];

  @override
  Future<int?> readUserId() async {
    final raw = data['kharasana_user_id'];
    return raw != null ? int.tryParse(raw) : null;
  }

  @override
  Future<String?> readRole() async => data['kharasana_user_role'];

  @override
  Future<String?> readFullName() async => data['kharasana_user_full_name'];

  @override
  Future<void> saveSession({
    required String token,
    required String role,
    required int userId,
    required String fullName,
    String? refreshToken,
  }) async {
    data['kharasana_jwt_token'] = token;
    data['kharasana_user_role'] = role;
    data['kharasana_user_id'] = userId.toString();
    data['kharasana_user_full_name'] = fullName;
    if (refreshToken != null) {
      data['kharasana_refresh_token'] = refreshToken;
    }
  }

  @override
  Future<int?> readDriverStatus() async {
    final raw = data['kharasana_driver_status'];
    return raw != null ? int.tryParse(raw) : null;
  }

  @override
  Future<void> saveDriverStatus(int statusIndex) async {
    data['kharasana_driver_status'] = statusIndex.toString();
  }

  @override
  Future<void> clearSession() async {
    data.clear();
  }

  @override
  Future<bool> hasActiveSession() async =>
      data.containsKey('kharasana_jwt_token');
}

class _MockProfileRepository implements ProfileRepository {
  @override
  Future<Result<void>> updateDriverStatus(
          int userId, DriverStatus status) async =>
      const Success<void>(null);

  @override
  Future<Result<UserDto>> getMyProfile() => throw UnimplementedError();

  @override
  Future<Result<void>> updateMyProfile({
    String? fullName,
    String? phone,
    String? whatsApp,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

class _MockLocalDataSource extends OrdersLocalDataSource {
  final Map<int, List<OrderSummaryDto>> cache = {};

  @override
  Future<void> cacheOrders(
    int userId,
    List<OrderSummaryDto> orders, {
    String? resourceVersion,
  }) async {
    cache[userId] = orders;
  }

  @override
  Future<CacheMetadata<List<OrderSummaryDto>>?> getCachedOrders(
    int userId,
  ) async {
    final list = cache[userId];
    if (list == null) return null;
    return CacheMetadata(userId: userId, fetchedAt: DateTime.now(), data: list);
  }

  @override
  Future<void> clearCache(int userId) async {
    cache.remove(userId);
  }
}

void main() {
  test(
      'SessionCoordinator: إنهاء الجلسة يمسح التخزين، ويفصل الخدمات، ويبطل المزودات',
      () async {
    final mockStorage = _MockSecureStorage();
    await mockStorage.saveSession(
      token: 'jwt_token_123',
      role: 'Client',
      userId: 77,
      fullName: 'أحمد علي',
    );

    final mockLocalDataSource = _MockLocalDataSource();
    await mockLocalDataSource.cacheOrders(77, [
      OrderSummaryDto(
        orderId: 1,
        orderNumber: 'ORD-1',
        clientName: 'أحمد علي',
        factoryName: 'مصنع الأمل',
        concreteTypeName: 'C30',
        quantity: 20,
        transportMethod: TransportMethod.factoryTransport,
        status: OrderStatus.newOrder,
        createdAt: DateTime.now(),
      )
    ]);

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(mockStorage),
        ordersLocalDataSourceProvider.overrideWithValue(mockLocalDataSource),
        profileRepositoryProvider.overrideWithValue(_MockProfileRepository()),
      ],
    );

    addTearDown(container.dispose);

    // التحقق المبدئي: توجد جلسة وبيانات محلية ومزودات نشطة
    expect(await mockStorage.hasActiveSession(), isTrue);
    expect(await mockLocalDataSource.getCachedOrders(77), isNotNull);

    // تعيين حالة أولية نشطة للسائق والمصادقة
    await container
        .read(driverStatusControllerProvider.notifier)
        .select(DriverStatus.busy);
    expect(
      container.read(driverStatusControllerProvider).current,
      DriverStatus.busy,
    );

    // تنفيذ إنهاء الجلسة الشامل عبر SessionCoordinator
    final coordinator = container.read(sessionCoordinatorProvider);
    await coordinator.terminateSession(notifyAuth: true);

    // 1. التخزين الآمن ممسوح بالكامل
    expect(await mockStorage.hasActiveSession(), isFalse);
    expect(await mockStorage.readToken(), isNull);
    expect(await mockStorage.readUserId(), isNull);

    // 2. الذاكرة المؤقتة للطلبات في Hive ممسوحة لهذا المستخدم
    expect(await mockLocalDataSource.getCachedOrders(77), isNull);

    // 3. حالة المصادقة أصبحت Unauthenticated
    expect(container.read(authControllerProvider), const AuthUnauthenticated());

    // 4. خدمات التتبع متوقفة والحالة ممسوحة
    final clientTrackingState = container.read(clientTrackingServiceProvider);
    expect(clientTrackingState.isTrackingActive, isFalse);
    expect(clientTrackingState.driverLatitude, isNull);
    expect(clientTrackingState.driverLongitude, isNull);
  });
}
