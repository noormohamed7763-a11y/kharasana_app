import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/utils/api_enums.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/arabic_number_input_formatter.dart';
import '../../data/models/add_payment_dto.dart';
import '../providers/add_payment_controller.dart';
import '../providers/order_details_provider.dart';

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
  final _imagePicker = ImagePicker();
  PaymentMethod _selectedMethod = PaymentMethod.kareemiTransfer;
  XFile? _selectedReceiptFile;

  Future<void> _pickReceiptImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (picked != null && mounted) {
        setState(() => _selectedReceiptFile = picked);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('تعذر الوصول إلى الصورة. يمكنك المتابعة بدون إرفاقها.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _refNumberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(addPaymentControllerProvider, (previous, next) {
      if (next is AsyncError) {
        final message = failureMessage(next.error);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.error),
        );
      } else if (next is AsyncData && previous is AsyncLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تسجيل الدفعة بنجاح وهي قيد المراجعة والاعتماد'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    });

    final isLoading = ref.watch(addPaymentControllerProvider).isLoading;
    final orderDetails = ref.exists(orderDetailsProvider(widget.orderId))
        ? ref.watch(orderDetailsProvider(widget.orderId)).valueOrNull
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('تسجيل دفعة للطلب #${widget.orderId}'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppColors.primary, size: 24),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'يتم تسجيل الدفعة وإرسالها لإدارة المصنع للتحقق والمطابقة قبل اعتمادها نهائياً.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (orderDetails != null && orderDetails.remainingAmount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        'المتبقي على الطلب: ${AppFormat.money(orderDetails.remainingAmount)}',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: isLoading
                            ? null
                            : () {
                                _amountController.text = orderDetails
                                    .remainingAmount
                                    .toStringAsFixed(0);
                              },
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                        label: const Text('تعبئة المتبقي'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppTextField(
                controller: _amountController,
                label: 'المبلغ المدفوع (ر.ي)',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  ArabicNumberInputFormatter(),
                  CurrencyInputFormatter(
                    leadingSymbol: '',
                    thousandSeparator: ThousandSeparator.Comma,
                    mantissaLength: 0,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // Payment method dropdown
              DropdownButtonFormField<PaymentMethod>(
                isExpanded: true,
                initialValue: _selectedMethod,
                items: PaymentMethod.values
                    .where((method) => method != PaymentMethod.cash)
                    .map((method) => DropdownMenuItem<PaymentMethod>(
                          value: method,
                          child: Text(method.arabicLabel),
                        ))
                    .toList(),
                onChanged: isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedMethod = value);
                        }
                      },
                decoration: const InputDecoration(
                  labelText: 'طريقة الدفع',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _refNumberController,
                label: 'رقم مرجع الحوالة / رقم الإيصال',
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _notesController,
                label: 'ملاحظات إضافية (اختياري)',
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'صورة إيصال الحوالة (اختياري)',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_selectedReceiptFile != null)
                          TextButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => setState(
                                      () => _selectedReceiptFile = null,
                                    ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            label: const Text(
                              'إزالة',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'إرفاق صورة الإيصال يسرّع مطابقة الحوالة لدى المحاسب.',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (_selectedReceiptFile != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image.file(
                          File(_selectedReceiptFile!.path),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => _pickReceiptImage(ImageSource.camera),
                            icon:
                                const Icon(Icons.camera_alt_outlined, size: 18),
                            label: const Text('تصوير الإيصال'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => _pickReceiptImage(ImageSource.gallery),
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: const Text('من المعرض'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label:
                    isLoading ? 'جاري تسجيل الدفعة...' : 'تأكيد وإرسال الدفعة',
                isLoading: isLoading,
                onPressed: isLoading
                    ? null
                    : () async {
                        final rawAmount =
                            _amountController.text.replaceAll(',', '').trim();
                        final amount = double.tryParse(rawAmount);
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('الرجاء إدخال مبلغ صحيح أكبر من الصفر'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                          return;
                        }

                        final dto = AddPaymentDto(
                          amount: amount,
                          paymentMethod: _selectedMethod,
                          referenceNo: _refNumberController.text.trim().isEmpty
                              ? null
                              : _refNumberController.text.trim(),
                          notes: _notesController.text.trim().isEmpty
                              ? null
                              : _notesController.text.trim(),
                        );

                        await ref
                            .read(addPaymentControllerProvider.notifier)
                            .addPayment(
                              widget.orderId,
                              dto,
                              receiptFilePath: _selectedReceiptFile?.path,
                            );
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
