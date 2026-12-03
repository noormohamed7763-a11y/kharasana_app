import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_client.dart';
import '../session/session_user.dart';
import '../session/session_coordinator.dart';
import '../storage/secure_storage_service.dart';
import '../../features/authentication/data/datasources/auth_remote_data_source.dart';
import '../../features/authentication/data/repositories/auth_repository_impl.dart';
import '../../features/authentication/domain/repositories/auth_repository.dart';
import '../../features/factories/data/datasources/factories_remote_data_source.dart';
import '../../features/factories/data/models/factory_dto.dart';
import '../../features/concrete_types/data/datasources/concrete_types_remote_data_source.dart';
import '../../features/concrete_types/data/models/concrete_type_dto.dart';
import '../../features/orders/data/datasources/orders_remote_data_source.dart';
import '../../features/orders/data/datasources/orders_local_data_source.dart';
import '../../features/orders/data/repositories/orders_repository_impl.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/trips/data/datasources/trips_remote_data_source.dart';
import '../../features/trips/data/repositories/trips_repository_impl.dart';
import '../../features/trips/domain/repositories/trips_repository.dart';
import '../../features/trips/data/models/trip_dto.dart';
import '../../core/utils/result.dart';
import '../../core/services/location_service.dart';
import '../../services/tracking_service.dart';
import '../../services/client_tracking_service.dart';

// ✅ استيراد ملفات Users
import '../../features/users/data/datasources/users_remote_data_source.dart';
import '../../features/users/data/repositories/profile_repository_impl.dart';
import '../../features/users/domain/repositories/profile_repository.dart';

// ============================================================
// 🔐 Storage Providers
// ============================================================
// ✅ تغيير: تهيئة افتراضية لمنع UnimplementedError في التطوير
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // ✅ إضافة الاستيراد

// ...

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService(const FlutterSecureStorage());
});

// ============================================================
// 🌐 Network Providers
// ============================================================
final dioClientProvider = Provider<Dio>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return DioClient(
    secureStorage,
    onSessionExpired: () =>
        ref.read(sessionCoordinatorProvider).terminateSession(notifyAuth: true),
  ).dio;
});

// ============================================================
// 🔑 Auth Providers
// ============================================================
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(dioClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(secureStorageProvider),
  );
});

// ============================================================
// 🏭 Factories Providers
// ============================================================
final factoriesRemoteDataSourceProvider = Provider<FactoriesRemoteDataSource>((
  ref,
) {
  return FactoriesRemoteDataSource(ref.watch(dioClientProvider));
});

// ============================================================
// 🧱 Concrete Types Providers
// ============================================================
final concreteTypesRemoteDataSourceProvider =
    Provider<ConcreteTypesRemoteDataSource>((ref) {
      return ConcreteTypesRemoteDataSource(ref.watch(dioClientProvider));
    });

// ============================================================
// 📦 Orders Providers
// ============================================================
final ordersRemoteDataSourceProvider = Provider<OrdersRemoteDataSource>((ref) {
  return OrdersRemoteDataSource(ref.watch(dioClientProvider));
});

final ordersLocalDataSourceProvider = Provider<OrdersLocalDataSource>((ref) {
  return OrdersLocalDataSource();
});

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepositoryImpl(
    ref.watch(ordersRemoteDataSourceProvider),
    ref.watch(ordersLocalDataSourceProvider),
    ref.watch(secureStorageProvider),
  );
});

// 🚛 Trips Providers
final tripsRemoteDataSourceProvider = Provider<TripsRemoteDataSource>((ref) {
  return TripsRemoteDataSource(ref.watch(dioClientProvider));
});

final tripsRepositoryProvider = Provider<TripsRepository>((ref) {
  return TripsRepositoryImpl(ref.watch(tripsRemoteDataSourceProvider));
});

final tripsByOrderProvider =
    FutureProvider.autoDispose.family<List<TripDto>, int>((ref, orderId) async {
  final repository = ref.watch(tripsRepositoryProvider);
  final result = await repository.getByOrder(orderId);
  return switch (result) {
    Success(data: final data) => data,
    Error(failure: final failure) => throw failure,
  };
});

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepositoryImpl(
    ref.watch(ordersRemoteDataSourceProvider),
    ref.watch(ordersLocalDataSourceProvider),
    ref.watch(secureStorageProvider),
  );
});

// 🚛 Trips Providers
final tripsRemoteDataSourceProvider = Provider<TripsRemoteDataSource>((ref) {
  return TripsRemoteDataSource(ref.watch(dioClientProvider));
});

final tripsRepositoryProvider = Provider<TripsRepository>((ref) {
  return TripsRepositoryImpl(ref.watch(tripsRemoteDataSourceProvider));
});

final tripsByOrderProvider = FutureProvider.autoDispose
    .family<List<TripDto>, int>((ref, orderId) async {
      final repository = ref.watch(tripsRepositoryProvider);
      final result = await repository.getByOrder(orderId);
      return switch (result) {
        Success(data: final data) => data,
        Error(failure: final failure) => throw Exception(failure.messageAr),
      };
    });

// ============================================================
// 👤 Users / Profile Providers
// ============================================================
final usersRemoteDataSourceProvider = Provider<UsersRemoteDataSource>((ref) {
  return UsersRemoteDataSource(ref.watch(dioClientProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(
    ref.watch(usersRemoteDataSourceProvider),
    ref.watch(secureStorageProvider),
  );
});

// ============================================================
// 👤 Session User Provider (من التخزين المحلي)
// ============================================================
//
// حالة توفّر السائق ليست هنا: يقرأها `DriverStatusController` من التخزين
// مباشرةً. إبقاؤها هنا كان يعني إبطال هذا المزوّد بعد كل تبديل حالة.
//
// غير `autoDispose` عمداً: بيانات الجلسة تتغيّر فقط عند تسجيل الدخول/الخروج.
// إبقاؤها حية يتجنّب قراءات متكرّرة من التخزين المشفّر عند التنقّل بين الشاشات.
final sessionUserProvider = FutureProvider<SessionUser>((ref) async {
  final storage = ref.watch(secureStorageProvider);
  final userId = await storage.readUserId();
  final fullName = await storage.readFullName();
  final role = await storage.readRole();

  return SessionUser(userId: userId, fullName: fullName, role: role);
});

// ============================================================
// 📋 Simple Data Providers (تستخدم في الشاشات)
// ============================================================
final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

// ============================================================
// 🛰️ Tracking Providers
// ============================================================
final trackingServiceProvider = Provider<TrackingService>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return TrackingService(secureStorage);
});

final clientTrackingServiceProvider =
    StateNotifierProvider<ClientTrackingService, TrackingState>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return ClientTrackingService(secureStorage);
});

final factoriesListProvider = FutureProvider.autoDispose((ref) async {
  final dataSource = ref.watch(factoriesRemoteDataSourceProvider);
  final factories = await guardFailure(dataSource.getFactories);
  return factories.where((f) => f.isActive).toList();
});

/// مصنع واحد بالمعرّف — لشاشة التفاصيل عند الفتح المباشر للمسار بـ `:id`
/// (استعادة الحالة أو deep link) حيث لا يتوفّر الـ [FactoryDto] من `extra`.
/// حين تأتي الشاشة وهي تحمل المصنع نفسه لا يُستدعى هذا المزوّد أبداً،
/// فيُجنَّب طلب شبكة مهدور.
final factoryByIdProvider = FutureProvider.autoDispose.family<FactoryDto, int>((
  ref,
  id,
) async {
  final dataSource = ref.watch(factoriesRemoteDataSourceProvider);
  return guardFailure(() => dataSource.getFactoryById(id));
});

final concreteTypesListProvider = FutureProvider.autoDispose((ref) async {
  final dataSource = ref.watch(concreteTypesRemoteDataSourceProvider);
  final types = await guardFailure(dataSource.getConcreteTypes);
  return types.where((t) => t.isActive).toList();
});

/// أنواع الخرسانة التابعة لمصنع واحد.
///
/// الخادم لا يوفّر مساراً لأنواع مصنع بعينه (`/api/ConcreteTypes` تُرجع الكل)،
/// فنُرشِّح القائمة محلياً بـ `factoryId`. عرض كل الأنواع للعميل يجعله يطلب
/// نوعاً لا يوفّره المصنع المختار.
final concreteTypesByFactoryProvider = FutureProvider.autoDispose
    .family<List<ConcreteTypeDto>, int>((ref, factoryId) async {
  final types = await ref.watch(concreteTypesListProvider.future);
  return types.where((t) => t.factoryId == factoryId).toList();
});
