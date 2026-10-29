import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/orders/data/datasources/pending_actions_data_source.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/data/models/create_order_dto.dart';
import '../../core/utils/result.dart';
import '../../features/orders/presentation/providers/order_creation_controller.dart';
import '../../core/providers/core_providers.dart';

class SyncService {
  final OrdersRepository _repository;
  final PendingActionsDataSource _pendingActions;

  SyncService(this._repository, this._pendingActions);

  Future<void> sync() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    // إذا لم يوجد اتصال، لا تقم بالمزامنة
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final actions = await _pendingActions.getPendingActions();

    for (final action in actions) {
      if (action.actionType == 'create_order') {
        final dto = CreateOrderDto.fromJson(action.payload);
        final result = await _repository.createOrder(dto);

        if (result is Success) {
          await _pendingActions.removePendingAction(action.id);
        }
      }
      // يمكن إضافة أنواع أخرى (مثل addPayment) هنا لاحقاً
    }
  }
}

final syncServiceProvider = Provider((ref) => SyncService(
      ref.watch(ordersRepositoryProvider),
      ref.watch(pendingActionsDataSourceProvider),
    ));
