import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../domain/repositories/orders_repository.dart';
import '../../data/models/add_payment_dto.dart';



class AddPaymentController extends StateNotifier<AsyncValue<void>> {
  AddPaymentController(this._repository) : super(const AsyncValue.data(null));

  final OrdersRepository _repository;

  Future<bool> addPayment(int orderId, AddPaymentDto dto) async {
    state = const AsyncValue.loading();
    final result = await _repository.addPayment(orderId, dto);

    if (result is Error) {
      state = AsyncValue.error((result as Error).failure, StackTrace.current);
      return false;
    }
    // result is Success
    state = const AsyncValue.data(null);
    return true;
  }
}

final addPaymentControllerProvider =
    StateNotifierProvider.autoDispose<AddPaymentController, AsyncValue<void>>((ref) {
  return AddPaymentController(ref.watch(ordersRepositoryProvider));
});
