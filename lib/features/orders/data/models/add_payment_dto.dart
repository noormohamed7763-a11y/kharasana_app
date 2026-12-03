import '../../../../core/utils/api_enums.dart';

class AddPaymentDto {
  final double amount;
  final PaymentMethod paymentMethod;
  final String? referenceNo;
  final String? notes;
  final String? receiptImageUrl;

  AddPaymentDto({
    required this.amount,
    required this.paymentMethod,
    this.referenceNo,
    this.notes,
    this.receiptImageUrl,
  });

  AddPaymentDto copyWith({String? receiptImageUrl}) {
    return AddPaymentDto(
      amount: amount,
      paymentMethod: paymentMethod,
      referenceNo: referenceNo,
      notes: notes,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'paymentMethod': paymentMethod.toApiValue(),
      'referenceNo': referenceNo,
      'notes': notes,
      if (receiptImageUrl != null && receiptImageUrl!.isNotEmpty)
        'receiptImageUrl': receiptImageUrl,
    };
  }
}
