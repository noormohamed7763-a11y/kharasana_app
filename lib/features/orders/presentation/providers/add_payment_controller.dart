import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/result.dart';
import '../../domain/repositories/orders_repository.dart';
import '../../data/models/add_payment_dto.dart';

class AddPaymentController extends StateNotifier<AsyncValue<void>> {
  AddPaymentController(this._repository) : super(const AsyncValue.data(null));

  final OrdersRepository _repository;

  Future<bool> addPayment(int orderId, AddPaymentDto dto) async {
    state = const AsyncValue.loading();
    final result = await _repository.addPayment(orderId, dto);

    switch (result) {
      case Success():
        state = const AsyncValue.data(null);
        return true;
      case Error(:final failure):
        state = AsyncValue.error(failure, StackTrace.current);
        return false;
    }
  }
}

final addPaymentControllerProvider =
    StateNotifierProvider.autoDispose<AddPaymentController, AsyncValue<void>>(
        (ref) {
  return AddPaymentController(ref.watch(ordersRepositoryProvider));
});
