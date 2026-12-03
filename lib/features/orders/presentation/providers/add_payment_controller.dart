import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/result.dart';
import '../../domain/repositories/orders_repository.dart';
import '../../data/models/add_payment_dto.dart';
import 'order_details_provider.dart';
import 'orders_list_controller.dart';

class AddPaymentController extends StateNotifier<AsyncValue<void>> {
  AddPaymentController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  final OrdersRepository _repository;
  final Ref _ref;
  String? _idempotencyKey;
  String? _uploadedReceiptPath;
  String? _uploadedReceiptUrl;

  /// مفتاح فريد لعملية الدفع يظل ثابتاً أثناء إعادة المحاولة ويُعاد توليده عند نجاح العملية
  String get currentIdempotencyKey {
    return _idempotencyKey ??= const Uuid().v4();
  }

  Future<bool> addPayment(
    int orderId,
    AddPaymentDto dto, {
    String? receiptFilePath,
  }) async {
    if (state.isLoading) return false;

    state = const AsyncValue.loading();
    final key = currentIdempotencyKey;

    var payload = dto;
    if (receiptFilePath != null && receiptFilePath.isNotEmpty) {
      if (receiptFilePath == _uploadedReceiptPath &&
          _uploadedReceiptUrl != null) {
        payload = dto.copyWith(receiptImageUrl: _uploadedReceiptUrl);
      } else {
        final uploadResult = await _repository.uploadPaymentReceipt(
          orderId,
          receiptFilePath,
        );
        switch (uploadResult) {
          case Success(:final data):
            _uploadedReceiptPath = receiptFilePath;
            _uploadedReceiptUrl = data;
            payload = dto.copyWith(receiptImageUrl: data);
          case Error(:final failure):
            state = AsyncValue.error(failure, StackTrace.current);
            return false;
        }
      }
    }

    final result = await _repository.addPayment(
      orderId,
      payload,
      idempotencyKey: key,
    );

    switch (result) {
      case Success():
        _idempotencyKey = null; // إعادة تعيين المفتاح بعد نجاح الدفع
        _uploadedReceiptPath = null;
        _uploadedReceiptUrl = null;
        // إبطال المزودات لتحديث واجهة تفاصيل الطلب وقائمة الطلبات فوراً
        if (_ref.exists(orderDetailsProvider(orderId))) {
          _ref.invalidate(orderDetailsProvider(orderId));
        }
        if (_ref.exists(ordersListControllerProvider)) {
          _ref.invalidate(ordersListControllerProvider);
        }
        state = const AsyncValue.data(null);
        return true;
      case Error(:final failure):
        if (!failure.isRetryable) {
          _idempotencyKey = null;
        }
        state = AsyncValue.error(failure, StackTrace.current);
        return false;
    }
  }
}

final addPaymentControllerProvider =
    StateNotifierProvider.autoDispose<AddPaymentController, AsyncValue<void>>(
        (ref) {
  return AddPaymentController(ref.watch(ordersRepositoryProvider), ref);
});
