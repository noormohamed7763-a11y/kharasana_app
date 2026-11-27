import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/app_logger.dart';

class FavoriteFactoriesNotifier extends StateNotifier<Set<int>> {
  FavoriteFactoriesNotifier(this._dio, this._ref) : super(const <int>{}) {
    _loadAndSync();
  }

  final Dio _dio;
  final Ref _ref;
  static const String _boxName = 'favorites_box';

  Future<String> _storageKey() async {
    final userId = await _ref.read(secureStorageProvider).readUserId();
    return 'fav_factories_${userId ?? 0}';
  }

  Future<Box<dynamic>?> _openBoxSafely() async {
    try {
      if (Hive.isBoxOpen(_boxName)) {
        return Hive.box<dynamic>(_boxName);
      }
      return await Hive.openBox<dynamic>(_boxName);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveLocal(Set<int> ids) async {
    final box = await _openBoxSafely();
    if (box == null) return;
    final key = await _storageKey();
    await box.put(key, ids.toList());
  }

  Future<void> _loadAndSync() async {
    // 1. تحميل فوري من الكاش المحلي Hive للعمل السريع حتى بدون إنترنت
    final box = await _openBoxSafely();
    if (box != null) {
      final key = await _storageKey();
      final cached = box.get(key);
      if (cached is List && mounted) {
        state = cached.whereType<int>().toSet();
      }
    }

    // 2. مزامنة بالخلفية مع الخادم
    try {
      final response = await _dio.get(ApiEndpoints.favoriteFactories);
      if (response.data is Map<String, dynamic>) {
        final apiResponse = ApiResponse<List<int>>.fromJson(
          response.data as Map<String, dynamic>,
          (json) =>
              (json as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        );
        if (apiResponse.success && apiResponse.data != null && mounted) {
          final remoteIds = apiResponse.data!.toSet();
          state = remoteIds;
          await _saveLocal(remoteIds);
        }
      }
    } catch (e) {
      AppLogger.warning(
        'FavoriteFactories',
        'تعذرت مزامنة المفضلة من الخادم — استخدام الكاش المحلي: $e',
      );
    }
  }

  Future<void> toggle(int factoryId) async {
    final wasFavorite = state.contains(factoryId);
    final next = Set<int>.from(state);
    if (wasFavorite) {
      next.remove(factoryId);
    } else {
      next.add(factoryId);
    }

    // تحديث فوري متفائل (Optimistic UI)
    state = next;
    await _saveLocal(next);

    try {
      if (wasFavorite) {
        await _dio.delete(ApiEndpoints.favoriteFactoryById(factoryId));
      } else {
        await _dio.post(ApiEndpoints.favoriteFactoryById(factoryId));
      }
    } catch (e) {
      // في حال فشل الخادم لأسباب غير الشبكة نُعيد الحالة كما كانت
      if (e is DioException &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout)) {
        return;
      }
      if (mounted) {
        final rollback = Set<int>.from(state);
        if (wasFavorite) {
          rollback.add(factoryId);
        } else {
          rollback.remove(factoryId);
        }
        state = rollback;
        await _saveLocal(rollback);
      }
    }
  }
}

final favoriteFactoriesProvider =
    StateNotifierProvider<FavoriteFactoriesNotifier, Set<int>>((ref) {
  final dio = ref.watch(dioClientProvider);
  return FavoriteFactoriesNotifier(dio, ref);
});
