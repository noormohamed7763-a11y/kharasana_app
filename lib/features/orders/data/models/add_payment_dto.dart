import '../../../../core/utils/api_enums.dart';

class AddPaymentDto {
  final double amount;
  final PaymentMethod paymentMethod;
  final String? referenceNo;
  final String? notes;

  AddPaymentDto({
    required this.amount,
    required this.paymentMethod,
    this.referenceNo,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'paymentMethod': paymentMethod.toApiValue(),
      'referenceNo': referenceNo,
      'notes': notes,
    };
  }
}
