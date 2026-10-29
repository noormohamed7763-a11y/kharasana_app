import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/utils/api_enums.dart';
import '../../data/models/add_payment_dto.dart';
import '../providers/add_payment_controller.dart';

class AddPaymentScreen extends ConsumerStatefulWidget {
  final int orderId;
  const AddPaymentScreen({super.key, required this.orderId});

  @override
  ConsumerState<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends ConsumerState<AddPaymentScreen> {
  final _amountController = TextEditingController();
  final _refNumberController = TextEditingController();
  final _notesController = TextEditingController();
  PaymentMethod _selectedMethod = PaymentMethod.cash;

  @override
  Widget build(BuildContext context) {
    ref.listen(addPaymentControllerProvider, (previous, next) {
      if (next is AsyncError) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: ${next.error}'), backgroundColor: AppColors.error));
      } else if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم تسجيل الدفعة بنجاح'), backgroundColor: AppColors.success));
        Navigator.pop(context);
      }
    });

    final isLoading = ref.watch(addPaymentControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل دفعة مالية')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AppTextField(
              controller: _amountController,
              label: 'المبلغ المدفوع (ر.ي)',
              keyboardType: TextInputType.number,
              inputFormatters: [
                CurrencyInputFormatter(
                  leadingSymbol: '',
                  thousandSeparator: ThousandSeparator.Comma,
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<PaymentMethod>(
              initialValue: _selectedMethod,
              items: PaymentMethod.values.map((method) => DropdownMenuItem(
                value: method,
                child: Text(method.arabicLabel),
              )).toList(),
              onChanged: (value) => setState(() => _selectedMethod = value!),
              decoration: const InputDecoration(labelText: 'طريقة الدفع', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _refNumberController,
              label: 'رقم مرجع الحوالة / الإيصال',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _notesController,
              label: 'ملاحظات (اختياري)',
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: isLoading ? 'جاري الإرسال...' : 'تأكيد إرسال الدفعة',
              onPressed: isLoading ? null : () async {
                final amount = double.tryParse(
                  _amountController.text.replaceAll(',', '').trim(),
                );
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إدخال مبلغ صحيح')));
                  return;
                }

                final dto = AddPaymentDto(
                  amount: amount,
                  paymentMethod: _selectedMethod,
                  referenceNo: _refNumberController.text,
                  notes: _notesController.text,
                );

                await ref.read(addPaymentControllerProvider.notifier).addPayment(widget.orderId, dto);
              },
            ),
          ],
        ),
      ),
    );
  }
}
