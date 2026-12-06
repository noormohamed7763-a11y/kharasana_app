import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/map_links.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_list.dart';
import '../../../../core/widgets/status_badge.dart';
import '../widgets/order_timeline_widget.dart';
import '../providers/order_details_provider.dart';
import '../../data/models/order_details_dto.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/api_enums.dart';
import '../../../../core/router/app_routes.dart';
import '../widgets/official_bond_dialog.dart';

class OrderDetailsScreen extends ConsumerWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(orderDetailsProvider(orderId));
    final sessionUser = ref.watch(sessionUserProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text('تفاصيل الطلب #$orderId'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_rounded),
            tooltip: 'سند طلب خرسانة جاهزة',
            onPressed: () {
              final order = detailsAsync.valueOrNull;
              if (order != null) OfficialBondDialog.show(context, order);
            },
          ),
        ],
      ),
      body: detailsAsync.when(
        loading: () => const OrderDetailsSkeleton(),
        error: (error, _) => ErrorStateView(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(orderDetailsProvider(orderId)),
        ),
        data: (order) {
          final hasCoordinates =
              order.latitude != null && order.longitude != null;
          final hasSiteData =
              (order.siteArea != null && order.siteArea!.isNotEmpty) ||
                  (order.landmarks != null && order.landmarks!.isNotEmpty) ||
                  (order.siteDescription != null &&
                      order.siteDescription!.isNotEmpty) ||
                  hasCoordinates;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(tripsByOrderProvider(orderId));
              final _ = await ref.refresh(orderDetailsProvider(orderId).future);
            },
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (order.isStale) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.warning),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'أنت تتصفح نسخة محفوظة محلياً (غير متصل بالإنترنت حالياً)',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // رقم الطلب والحالة
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(order.orderNumber, style: AppTextStyles.h3),
                        StatusBadge(status: order.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OrderTimelineWidget(currentStatus: order.status),
                  const SizedBox(height: AppSpacing.md),
                  if (order.status == OrderStatus.awaitingClientApproval &&
                      sessionUser?.role?.toLowerCase() == 'client') ...[
                    _FactoryQuoteApprovalCard(order: order),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (order.isCustomConcreteType &&
                      order.status == OrderStatus.awaitingFactoryQuote) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.warning),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.request_quote_outlined,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'طلب خرسانة مخصص — بانتظار فحص التوفر وتحديد السعر من المصنع.',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (order.rejectionReason != null &&
                      order.rejectionReason!.trim().isNotEmpty &&
                      (order.status == OrderStatus.rejected ||
                          order.status == OrderStatus.clientRejectedQuote)) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.errorBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.borderError),
                      ),
                      child: Text(
                        'سبب الرفض: ${order.rejectionReason}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => OfficialBondDialog.show(context, order),
                      icon: const Icon(Icons.receipt_long_outlined, size: 20),
                      label: const Text(
                          'سند طلب الخرسانة الرسمي (النموذج المعتمد)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // معلومات المشروع
                  const _SectionTitle('معلومات المشروع والموقع'),
                  _InfoCard([
                    _InfoRow('اسم المشروع', order.projectName ?? '—'),
                    _InfoRow('مالك المشروع', order.projectOwnerName ?? '—'),
                    _InfoRow('المنطقة', order.siteArea ?? '—'),
                    if (order.siteDescription != null)
                      _InfoRow('وصف الموقع', order.siteDescription!),
                    if (order.landmarks != null && order.landmarks!.isNotEmpty)
                      _InfoRow(
                        'معالم بارزة',
                        order.landmarks!,
                        icon: Icons.location_on_outlined,
                      ),
                    if (order.supervisorName != null &&
                        order.supervisorName!.isNotEmpty)
                      _InfoRow('المشرف بالموقع', order.supervisorName!),
                    if (order.supervisorPhone != null &&
                        order.supervisorPhone!.isNotEmpty)
                      _InfoRow('هاتف المشرف', order.supervisorPhone!),
                    if (hasCoordinates)
                      _InfoRow(
                        'إحداثيات الموقع',
                        '${order.latitude!.toStringAsFixed(4)}, ${order.longitude!.toStringAsFixed(4)}',
                        icon: Icons.my_location_rounded,
                      ),
                    if (hasSiteData) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: Divider(height: 1),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton.icon(
                              onPressed: () => _shareLocationOnWhatsApp(order),
                              icon: const Icon(Icons.share_outlined, size: 16),
                              label: const Text('مشاركة الموقع'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _openInMaps(order),
                            icon: const Icon(Icons.map_outlined, size: 16),
                            label: Text(
                              hasCoordinates
                                  ? 'عرض على الخريطة'
                                  : 'بحث بالخرائط',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ]),

                  const SizedBox(height: AppSpacing.md),

                  // معلومات الخرسانة
                  const _SectionTitle('مواصفات الخرسانة'),
                  _InfoCard([
                    _InfoRow('المصنع', order.factoryName),
                    _InfoRow('نوع الخرسانة', order.concreteTypeName),
                    _InfoRow('نوع الإسمنت', order.cementType.arabicLabel),
                    _InfoRow('مقاس الكري', order.aggregateSize.arabicLabel),
                    _InfoRow('الإضافات', order.admixture.arabicLabel),
                    _InfoRow('الكمية', AppFormat.cubicMetres(order.quantity)),
                    _InfoRow('نوع البلاطة', order.slabType.arabicLabel),
                    _InfoRow(
                      'طريقة النقل',
                      order.transportMethod.arabicLabel,
                      icon: order.transportMethod.icon,
                    ),
                    _InfoRow('المضخة', order.needPump ? 'نعم' : 'لا'),
                    if (order.needPump && order.floorNumber != null)
                      _InfoRow('الطابق', order.floorNumber!.toString()),
                    if (order.pouringDate != null)
                      _InfoRow('موعد الصب', AppFormat.date(order.pouringDate!)),
                  ]),

                  const SizedBox(height: AppSpacing.md),

                  // معلومات السائق
                  if (order.hasDriverAssigned) ...[
                    const _SectionTitle('السائق المكلف'),
                    _InfoCard([
                      _InfoRow('اسم السائق', order.driverName ?? '—'),
                      if (order.truckPlate != null)
                        _InfoRow('رقم الخلاطة', order.truckPlate!),
                      if (order.driverPhone != null &&
                          order.driverPhone!.isNotEmpty)
                        _InfoRow('رقم الهاتف', order.driverPhone!),
                      if (order.driverPhone != null &&
                          order.driverPhone!.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Divider(height: 1),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _callNumber(order.driverPhone!),
                                icon: const Icon(Icons.call_rounded, size: 16),
                                label: const Text('اتصال بالسائق'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    _openWhatsApp(order.driverPhone!),
                                icon: const Icon(Icons.chat_rounded, size: 16),
                                label: const Text('واتساب السائق'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: AppColors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ]),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (order.status == OrderStatus.onTheWay) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => context.push(
                          AppRoutes.clientOrderTracking.replaceFirst(
                            ':id',
                            order.orderId.toString(),
                          ),
                        ),
                        icon: const Icon(Icons.location_searching_rounded),
                        label: const Text('تتبع موقع الشحنة'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // قائمة الرحلات
                  const _SectionTitle('الرحلات المنفذة'),
                  ref.watch(tripsByOrderProvider(order.orderId)).when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (error, _) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'تعذر جلب الرحلات: ${failureMessage(error)}',
                                textAlign: TextAlign.center,
                              ),
                              TextButton.icon(
                                onPressed: () => ref.invalidate(
                                    tripsByOrderProvider(order.orderId)),
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                        data: (trips) {
                          if (trips.isEmpty) {
                            return const _InfoCard([
                              Center(
                                child: Text(
                                  'لا توجد رحلات مسجلة لهذا الطلب بعد.',
                                ),
                              ),
                            ]);
                          }
                          return Column(
                            children: trips
                                .map(
                                  (trip) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: _InfoCard([
                                      _InfoRow(
                                        'الرحلة #${trip.sequence}',
                                        trip.status.arabicLabel,
                                        isBold: true,
                                        textColor:
                                            trip.status == TripStatus.completed
                                                ? AppColors.success
                                                : AppColors.primary,
                                      ),
                                      _InfoRow(
                                        'الكمية',
                                        AppFormat.cubicMetres(trip.quantity),
                                      ),
                                      if (trip.driverName != null)
                                        _InfoRow('السائق', trip.driverName!),
                                      if (trip.truckPlate != null)
                                        _InfoRow(
                                          'رقم الخلاطة',
                                          trip.truckPlate!,
                                        ),
                                      if (trip.completedAt != null)
                                        _InfoRow(
                                          'وقت الاكتمال',
                                          AppFormat.time(trip.completedAt!),
                                        ),
                                    ]),
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),

                  const SizedBox(height: AppSpacing.md),

                  // معلومات السعر والدفع
                  const _SectionTitle('التكلفة والمدفوعات'),
                  _InfoCard([
                    _InfoRow(
                      'سعر المتر المكعب',
                      order.unitPrice != null
                          ? AppFormat.money(order.unitPrice!)
                          : 'قيد التسعير',
                    ),
                    if (order.totalDiscountAmount != null &&
                        order.totalDiscountAmount! > 0)
                      _InfoRow(
                        'الخصم',
                        AppFormat.money(order.totalDiscountAmount!),
                        textColor: AppColors.success,
                      ),
                    _InfoRow(
                      'الإجمالي النهائي',
                      order.netAmount != null
                          ? AppFormat.money(order.netAmount!)
                          : order.totalPrice != null
                              ? AppFormat.money(order.totalPrice!)
                              : 'قيد التحديد',
                      isBold: true,
                    ),
                    if (order.paidAmount > 0 || order.remainingAmount > 0) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                        child: Divider(height: 1),
                      ),
                      _InfoRow(
                        'المدفوع',
                        AppFormat.money(order.paidAmount),
                        textColor: AppColors.success,
                      ),
                      _InfoRow(
                        'المتبقي',
                        AppFormat.money(order.remainingAmount),
                        textColor: order.remainingAmount > 0
                            ? AppColors.error
                            : AppColors.ink500,
                        isBold: order.remainingAmount > 0,
                      ),
                    ],
                    if (order.isCreditSale) ...[
                      _InfoRow(
                        'نوع السداد',
                        order.creditDueDate != null
                            ? 'بيع بالآجل (يستحق ${AppFormat.date(order.creditDueDate!)})'
                            : 'بيع بالآجل',
                        textColor: AppColors.warning,
                        isBold: true,
                      ),
                    ],
                    if (order.actualDeliveredQuantity != null) ...[
                      _InfoRow(
                        'الكمية الفعلية المسلمة',
                        AppFormat.cubicMetres(order.actualDeliveredQuantity!),
                        textColor:
                            order.actualDeliveredQuantity != order.quantity
                                ? AppColors.warning
                                : AppColors.success,
                        isBold: true,
                      ),
                    ],
                  ]),

                  // سجل الدفعات التفصيلية
                  if (order.payments.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ...order.payments.map((p) {
                      final statusLower =
                          p.verificationStatus?.toLowerCase() ?? 'pending';
                      final isVerified = statusLower == 'verified' ||
                          statusLower == 'notapplicable';
                      final isRejected = statusLower == 'rejected';

                      final statusText = statusLower == 'notapplicable'
                          ? 'مسجّلة (نقدي)'
                          : (isVerified
                              ? 'معتمدة'
                              : (isRejected ? 'مرفوضة' : 'قيد المراجعة'));
                      final statusColor = isVerified
                          ? AppColors.success
                          : (isRejected ? AppColors.error : AppColors.warning);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: isRejected
                                  ? AppColors.error.withValues(alpha: 0.4)
                                  : AppColors.divider,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    AppFormat.money(p.amount),
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isRejected
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                      decoration: isRejected
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
                                      border: Border.all(color: statusColor),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    p.paymentMethodDisplay.isNotEmpty
                                        ? p.paymentMethodDisplay
                                        : p.paymentMethod.arabicLabel,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (p.referenceNo != null &&
                                      p.referenceNo!.isNotEmpty) ...[
                                    const Text(' • '),
                                    Text(
                                      'مرجع: ${p.referenceNo}',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (isRejected &&
                                  p.verificationNotes != null &&
                                  p.verificationNotes!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'سبب الرفض: ${p.verificationNotes}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  ],

                  // أزرار العميل: تسجيل دفعة (للطلبات النشطة غير المسددة) + إلغاء (قيد الانتظار) + إعادة الطلب
                  if (sessionUser?.role == UserRole.client.name) ...[
                    if (order.status != OrderStatus.cancelled &&
                        order.status != OrderStatus.rejected &&
                        order.remainingAmount > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(
                            AppRoutes.clientOrderAddPayment.replaceFirst(
                              ':id',
                              order.orderId.toString(),
                            ),
                          ),
                          icon: const Icon(Icons.add_card_rounded, size: 18),
                          label: const Text('تسجيل دفعة مالية'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (order.status == OrderStatus.newOrder ||
                        order.status == OrderStatus.pending) ...[
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dlgCtx) => AlertDialog(
                                title: const Text('إلغاء الطلب'),
                                content: const Text(
                                  'هل أنت متأكد من إلغاء هذا الطلب قبل اعتماده من المصنع؟',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dlgCtx).pop(false),
                                    child: const Text('تراجع'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dlgCtx).pop(true),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                    ),
                                    child: const Text('تأكيد الإلغاء'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true || !context.mounted) return;
                            final res = await ref
                                .read(ordersRepositoryProvider)
                                .cancelOrder(order.orderId);
                            if (!context.mounted) return;
                            switch (res) {
                              case Success():
                                ref.invalidate(orderDetailsProvider(orderId));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم إلغاء الطلب بنجاح'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              case Error(:final failure):
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(failure.messageAr),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                            }
                          },
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text('إلغاء الطلب'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () => context.push(
                          '${AppRoutes.clientOrderCreate}?factoryId=${order.factoryId}&concreteTypeId=${order.concreteTypeId}',
                        ),
                        icon: const Icon(Icons.replay_rounded, size: 18),
                        label: const Text('إعادة الطلب من نفس المصنع'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brand700,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],

                  if (order.deliveryNotes != null &&
                      order.deliveryNotes!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    const _SectionTitle('ملاحظات التسليم بالموقع'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        order.deliveryNotes!,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.md),

                  // الملاحظات
                  if (order.notes != null && order.notes!.isNotEmpty) ...[
                    const _SectionTitle('ملاحظات'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        order.notes!,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.xl),

                  // زرار التواصل السريع مع المصنع
                  _ContactBar(
                    factoryName: order.factoryName,
                    phone: order.factoryPhone ??
                        ref
                            .watch(factoryByIdProvider(order.factoryId))
                            .valueOrNull
                            ?.phone,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(title, style: AppTextStyles.h3),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(
    this.label,
    this.value, {
    this.isBold = false,
    this.icon,
    this.textColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final IconData? icon;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppSizes.iconSm, color: AppColors.ink500),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: isBold
                        ? AppTextStyles.h3.copyWith(
                            color: textColor ?? AppColors.primary,
                          )
                        : AppTextStyles.bodyLarge.copyWith(color: textColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة التواصل السريع مع المصنع
class _ContactBar extends StatelessWidget {
  const _ContactBar({required this.factoryName, this.phone});

  final String factoryName;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final hasPhone = phone != null && phone!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تواصل مع المصنع: $factoryName',
                  style: AppTextStyles.h3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!hasPhone)
            Text(
              'رقم التواصل سيُضاف قريباً عبر ملف المصنع.',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.ink500),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _callNumber(phone!),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('اتصال'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openWhatsApp(phone!),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('واتساب'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

Future<void> _callNumber(String phone) async {
  final uri = Uri(scheme: 'tel', path: phone);
  if (await canLaunchUrl(uri)) await launchUrl(uri);
}

Future<void> _openWhatsApp(String phone) async {
  var cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (cleaned.startsWith('00967')) {
    cleaned = cleaned.substring(2);
  } else if (cleaned.startsWith('0')) {
    cleaned = '967${cleaned.substring(1)}';
  } else if (!cleaned.startsWith('967')) {
    cleaned = '967$cleaned';
  }
  final uri = Uri.parse('https://wa.me/$cleaned');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> _shareLocationOnWhatsApp(OrderDetailsDto order) async {
  final buffer = StringBuffer();
  buffer.writeln('📍 تفاصيل موقع الصب - طلب #${order.orderNumber}');
  if (order.projectName != null && order.projectName!.isNotEmpty) {
    buffer.writeln('🏗 المشروع: ${order.projectName}');
  }
  if (order.siteArea != null && order.siteArea!.isNotEmpty) {
    buffer.writeln('🏙 المنطقة: ${order.siteArea}');
  }
  if (order.siteDescription != null && order.siteDescription!.isNotEmpty) {
    buffer.writeln('📝 وصف الموقع: ${order.siteDescription}');
  }
  if (order.landmarks != null && order.landmarks!.isNotEmpty) {
    buffer.writeln('📌 معالم بارزة: ${order.landmarks}');
  }
  if (order.latitude != null && order.longitude != null) {
    buffer.writeln(
      '🗺 موقع الخريطة: https://maps.google.com/?q=${order.latitude},${order.longitude}',
    );
  }
  buffer.writeln(
    '🧪 الخرسانة: ${order.concreteTypeName} (${order.quantity} م³)',
  );

  final text = Uri.encodeComponent(buffer.toString());
  final uri = Uri.parse('https://wa.me/?text=$text');
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> _openInMaps(OrderDetailsDto order) async {
  if (order.latitude != null && order.longitude != null) {
    await MapLink.open(
      order.latitude!,
      order.longitude!,
      label: order.projectName ?? 'موقع الصب',
    );
    return;
  }

  final query = [
    if (order.siteArea != null && order.siteArea!.isNotEmpty) order.siteArea!,
    if (order.landmarks != null && order.landmarks!.isNotEmpty)
      order.landmarks!,
    'اليمن',
  ].join(' ').trim();

  if (query.isEmpty) return;
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _FactoryQuoteApprovalCard extends ConsumerStatefulWidget {
  const _FactoryQuoteApprovalCard({required this.order});
  final OrderDetailsDto order;

  @override
  ConsumerState<_FactoryQuoteApprovalCard> createState() =>
      _FactoryQuoteApprovalCardState();
}

class _FactoryQuoteApprovalCardState
    extends ConsumerState<_FactoryQuoteApprovalCard> {
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // تسجيل إيصال قراءة عرض السعر (لا يعني الموافقة)
    if (widget.order.quoteViewedAt == null) {
      Future.microtask(() {
        if (!mounted) return;
        ref
            .read(ordersRepositoryProvider)
            .markQuoteViewed(widget.order.orderId);
      });
    }
  }

  Future<void> _handleApprove() async {
    final order = widget.order;
    final unitPrice = order.unitPrice ?? 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الموافقة على السعر'),
        content: Text(
          'هل توافق على سعر المتر (${AppFormat.pricePerCubicMetre(unitPrice)}) '
          'والإجمالي (${AppFormat.money(order.netAmount ?? order.totalPrice ?? 0)}) '
          'لاعتماد الطلب #${order.orderNumber}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('نعم، أوافق على السعر'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    final idempotencyKey =
        'approve-quote-${order.orderId}-v${order.quoteVersion}';
    final result = await ref.read(ordersRepositoryProvider).approveQuote(
          order.orderId,
          quoteVersion: order.quoteVersion,
          expectedUnitPrice: unitPrice,
          idempotencyKey: idempotencyKey,
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (result) {
      case Success():
        ref.invalidate(orderDetailsProvider(order.orderId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تمت الموافقة على السعر واعتماد الطلب بنجاح.'),
          ),
        );
      case Error(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.messageAr)),
        );
    }
  }

  Future<void> _handleReject() async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض عرض السعر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'سيتم إغلاق الطلب لديك؛ ويمكن للمصنع إعادة فتحه بعرض سعر جديد في حال الاتفاق لاحقاً.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'سبب الرفض (اختياري)',
                hintText: 'مثال: السعر مرتفع',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    final result = await ref.read(ordersRepositoryProvider).rejectQuote(
          widget.order.orderId,
          reason: reason.isEmpty ? null : reason,
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (result) {
      case Success():
        ref.invalidate(orderDetailsProvider(widget.order.orderId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم رفض عرض السعر وإغلاق الطلب.'),
          ),
        );
      case Error(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.messageAr)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final unitPrice = order.unitPrice ?? 0;
    final total = order.netAmount ?? order.totalPrice ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.info, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.price_check_rounded, color: AppColors.info),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'عرض سعر من المصنع (إصدار #${order.quoteVersion})',
                  style: AppTextStyles.h3.copyWith(color: AppColors.info),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'سعر المتر: ${AppFormat.pricePerCubicMetre(unitPrice)} — الإجمالي: ${AppFormat.money(total)}',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (order.quoteExpiresAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'صالح حتى: ${AppFormat.date(order.quoteExpiresAt!)} ${AppFormat.time(order.quoteExpiresAt!)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (order.quoteTerms != null &&
              order.quoteTerms!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'الشروط والملاحظات: ${order.quoteTerms}',
              style: AppTextStyles.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _handleApprove,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('موافقة على السعر'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _handleReject,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('رفض السعر'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
