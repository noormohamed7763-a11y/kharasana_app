import 'package:dio/dio.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/repositories/trips_repository.dart';
import '../datasources/trips_remote_data_source.dart';
import '../models/create_trip_dto.dart';
import '../models/create_trips_batch_dto.dart';
import '../models/trip_dto.dart';
import '../models/update_trip_status_dto.dart';

class TripsRepositoryImpl implements TripsRepository {
  TripsRepositoryImpl(this._remote);
  final TripsRemoteDataSource _remote;

  @override
  Future<Result<List<TripDto>>> getByOrder(int orderId) async {
    try {
      final result = await _remote.getByOrder(orderId);
      return Success(result);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
          'TripsRepository', e, st, 'فشل جلب رحلات الطلب #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<TripDto>> create(int orderId, CreateTripDto dto) async {
    try {
      final result = await _remote.create(orderId, dto);
      return Success(result);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
          'TripsRepository', e, st, 'فشل إنشاء رحلة للطلب #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<List<TripDto>>> createBatch(
      int orderId, CreateTripsBatchDto dto) async {
    try {
      final result = await _remote.createBatch(orderId, dto);
      return Success(result);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
          'TripsRepository', e, st, 'فشل إنشاء رحلات مجمعة للطلب #$orderId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> updateStatus(int tripId, UpdateTripStatusDto dto) async {
    try {
      await _remote.updateStatus(tripId, dto);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error(
          'TripsRepository', e, st, 'فشل تحديث حالة الرحلة #$tripId');
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> softDelete(int tripId) async {
    try {
      await _remote.softDelete(tripId);
      return const Success(null);
    } on DioException catch (e) {
      return Error(mapDioError(e));
    } on Failure catch (f) {
      return Error(f);
    } catch (e, st) {
      AppLogger.error('TripsRepository', e, st, 'فشل حذف الرحلة #$tripId');
      return const Error(UnknownFailure());
    }
  }
}
