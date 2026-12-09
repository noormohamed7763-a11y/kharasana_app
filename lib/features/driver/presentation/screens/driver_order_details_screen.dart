import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/api_enums.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_list.dart';
import '../../../../core/utils/map_links.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../orders/presentation/providers/order_details_provider.dart';
import '../../../orders/data/models/order_details_dto.dart';
import '../../../orders/data/models/pending_action_dto.dart';
import '../../../orders/presentation/providers/order_creation_controller.dart';
import '../../../orders/presentation/widgets/official_bond_dialog.dart';
import '../../../trips/data/models/update_trip_status_dto.dart';
import '../providers/driver_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../services/background_tracking_service.dart';
import '../../../../core/utils/location_permission_handler.dart';

class DriverOrderDetailsScreen extends ConsumerStatefulWidget {
  const DriverOrderDetailsScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<DriverOrderDetailsScreen> createState() =>
      _DriverOrderDetailsScreenState();
}

class _DriverOrderDetailsScreenState
    extends ConsumerState<DriverOrderDetailsScreen> {
  bool _isActionInProgress = false;

  Future<void> _runAction(
    Future<Result<void>> Function() action,
    String successMessage, {
    Future<void> Function()? onSuccess,
    Future<bool> Function(Failure failure)? onRetryableFailure,
    String? queuedMessage,
  }) async {
    if (_isActionInProgress) return;
    setState(() => _isActionInProgress = true);

    final result = await action();

    if (!mounted) return;
    setState(() => _isActionInProgress = false);

    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Success():
        try {
          await onSuccess?.call();
        } catch (error, stackTrace) {
          AppLogger.error(
            'DriverUI',
            error,
            stackTrace,
            'نجح تحديث حالة الطلب وتعذّر تحديث خدمة التتبع',
          );
          if (mounted) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'تم تحديث حالة الطلب، لكن تعذّر تشغيل تتبع الموقع.',
                ),
              ),
            );
          }
        }
        ref.invalidate(orderDetailsProvider(widget.orderId));
        ref.invalidate(tripsByOrderProvider(widget.orderId));
        ref.invalidate(driverOrdersProvider);
        messenger.showSnackBar(SnackBar(content: Text(successMessage)));
      case Error(failure: final failure):
        if (failure.isRetryable && onRetryableFailure != null) {
          final queued = await onRetryableFailure(failure);
          if (!mounted) return;
          if (queued) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  queuedMessage ??
                      'لا يوجد اتصال حالياً — تم حفظ العملية للمزامنة التلقائية عند عودة الشبكة.',
                ),
              ),
            );
            return;
          }
        }
        ref.invalidate(orderDetailsProvider(widget.orderId));
        ref.invalidate(tripsByOrderProvider(widget.orderId));
        messenger.showSnackBar(SnackBar(content: Text(failure.messageAr)));
    }
  }

  Future<void> _startDelivery() async {
    final granted = await LocationPermissionHandler.requestLocationPermission(
      context,
    );
    if (!mounted) return;

    await _runAction(
      () => ref.read(ordersRepositoryProvider).startDelivery(widget.orderId),
      granted
          ? 'تم بدء التوصيل وتفعيل التتبع بنجاح'
          : 'تم بدء التوصيل بدون تتبع GPS (يمكنك تفعيل الموقع من الإعدادات)',
      onSuccess: () async {
        if (!granted) return;
        if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
          final hasSession =
              await ref.read(secureStorageProvider).hasActiveSession();
          if (!hasSession) {
            throw StateError('لا يوجد رمز مصادقة لتشغيل تتبع الموقع.');
          }
          await initializeBackgroundService(
            widget.orderId,
            AppConstants.trackingHubUrl,
          );
        } else {
          final tracking = ref.read(trackingServiceProvider);
          await tracking.connect(AppConstants.trackingHubUrl);
          await tracking.startTracking(widget.orderId);
        }
      },
    );
  }

  Future<void> _confirmDelivery(OrderDetailsDto order) async {
    final qtyController = TextEditingController(
      text: order.quantity.toStringAsFixed(
        order.quantity.truncateToDouble() == order.quantity ? 0 : 2,
      ),
    );
    final notesController = TextEditingController();

    String normalizeDigits(String input) {
      const arabic = '٠١٢٣٤٥٦٧٨٩';
      const persian = '۰۱۲۳۴۵۶۷۸۹';
      final buf = StringBuffer();
      for (final ch in input.split('')) {
        final aIdx = arabic.indexOf(ch);
        if (aIdx >= 0) {
          buf.write(aIdx);
        } else {
          final pIdx = persian.indexOf(ch);
          buf.write(pIdx >= 0 ? pIdx : ch);
        }
      }
      return buf.toString().replaceAll(',', '.').trim();
    }

    String? qtyError;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'توثيق وتأكيد التسليم بالموقع',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'الكمية المطلوبة: ${AppFormat.cubicMetres(order.quantity)}. أي فرق يُسجَّل للتوثيق ومراجعة المحاسب فقط.',
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.ink500),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) {
                      if (qtyError != null) {
                        setSheetState(() => qtyError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'الكمية الفعلية المسلمة (م³)',
                      errorText: qtyError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات التسليم (اختياري)',
                      hintText: 'مثال: تم التفريغ بالكامل بحضور المهندس المشرف',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      'تم التفريغ بالكامل بحضور المشرف',
                      'اكتمل صب العنصر بالموقع',
                      'فائض رجيع للمصنع',
                      'توقف الصب بطلب المشرف',
                    ]
                        .map(
                          (reason) => ActionChip(
                            label: Text(
                              reason,
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setSheetState(() {
                                notesController.text = reason;
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final parsed = double.tryParse(
                          normalizeDigits(qtyController.text),
                        );
                        if (parsed == null || parsed <= 0) {
                          setSheetState(
                            () => qtyError =
                                'يرجى إدخال كمية فعلية صحيحة أكبر من صفر',
                          );
                          return;
                        }
                        Navigator.of(sheetCtx).pop(true);
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text(
                        'تأكيد إتمام التسليم',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: AppColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    final actualQty = double.tryParse(normalizeDigits(qtyController.text));
    final deliveryNotes = notesController.text.trim();
    qtyController.dispose();
    notesController.dispose();

    if (confirmed != true || !mounted) return;

    await _runAction(
      () => ref.read(ordersRepositoryProvider).deliverOrder(
            widget.orderId,
            actualDeliveredQuantity:
                (actualQty != null && actualQty > 0) ? actualQty : null,
            deliveryNotes: deliveryNotes.isEmpty ? null : deliveryNotes,
          ),
      'تم تسليم الطلب وتوثيق الكمية بنجاح',
      onSuccess: () async {
        stopBackgroundTracking();
        await ref
            .read(trackingServiceProvider)
            .stopTracking(orderId: widget.orderId);
      },
    );
  }

  TripStatus? _nextTripStatus(TripStatus current) => switch (current) {
        TripStatus.scheduled => TripStatus.departed,
        TripStatus.departed => TripStatus.onTheWay,
        TripStatus.onTheWay => TripStatus.atSite,
        TripStatus.atSite => TripStatus.unloaded,
        TripStatus.unloaded => TripStatus.completed,
        _ => null,
      };

  Future<void> _advanceTripStatus(int tripId, TripStatus nextStatus) =>
      _runAction(
        () => ref
            .read(tripsRepositoryProvider)
            .updateStatus(tripId, UpdateTripStatusDto(status: nextStatus)),
        'تم تحديث حالة الرحلة إلى: ${nextStatus.arabicLabel}',
        onRetryableFailure: (_) async {
          final currentUserId =
              await ref.read(secureStorageProvider).readUserId();
          if (currentUserId == null) return false;
          await ref.read(pendingActionsDataSourceProvider).addPendingAction(
                PendingActionDto(
                  id: 'trip_${tripId}_${nextStatus.toApiValue()}',
                  actionType: 'update_trip_status',
                  userId: currentUserId,
                  payload: {
                    'tripId': tripId,
                    'status': nextStatus.toApiValue(),
                  },
                  createdAt: DateTime.now(),
                ),
              );
          return true;
        },
        queuedMessage:
            'تعذّر الاتصال حالياً — تم حفظ تحديث الرحلة (${nextStatus.arabicLabel}) وسيُزامَن تلقائياً عند عودة الشبكة.',
      );

  Future<void> _callClient(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (e, st) {
      launched = false;
      AppLogger.error('DriverUI', e, st, 'فشل أثناء محاولة الاتصال');
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر بدء الاتصال من هذا الجهاز.')),
      );
    }
  }

  Future<void> _whatsappClient(String phone, String orderNumber) async {
    var cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.startsWith('00967')) {
      cleaned = cleaned.substring(2);
    } else if (cleaned.startsWith('0') && cleaned.length == 10) {
      cleaned = '967${cleaned.substring(1)}';
    }
    final intl = cleaned.startsWith('967') ? cleaned : '967$cleaned';
    final text = Uri.encodeComponent(
      'مرحباً، معك سائق خلاطة الخرسانة بخصوص الطلب رقم #$orderNumber',
    );
    final uri = Uri.parse('https://wa.me/$intl?text=$text');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e, st) {
      AppLogger.error('DriverUI', e, st, 'فشل فتح واتساب');
    }
  }

  Future<void> _openMaps(OrderDetailsDto order) async {
    if (order.latitude != null && order.longitude != null) {
      await MapLink.open(
        order.latitude!,
        order.longitude!,
        label: order.projectName ?? 'موقع التسليم #${order.orderNumber}',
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
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e, st) {
      AppLogger.error('DriverUI', e, st, 'فشل فتح تطبيق الخرائط');
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailsProvider(widget.orderId));

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        // الزرّ في `actions` هو الرجوع الوحيد. بلا هذا كان الشريط يعرض زرين
        // متطابقين: زرّ Flutter التلقائي في `leading` وهذا، وكلاهما
        // `context.pop` — الفرق في عدد عناصر التحكم المكافئة لا في السلوك.
        automaticallyImplyLeading: false,
        title: const Text(
          'تفاصيل التوصيل',
          style: TextStyle(
            color: AppColors.brand700,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 18,
              color: AppColors.brand700,
            ),
            tooltip: 'الرجوع',
            onPressed: () {
              if (context.canPop()) context.pop();
            },
          ),
        ],
      ),
      body: orderAsync.when(
        loading: () => const OrderDetailsSkeleton(),
        error: (error, __) => ErrorStateView(
          // سبب الفشل كما جاء من الطبقة الدنيا، لا نصّ واحد لكل الأسباب.
          message: failureMessage(error),
          onRetry: () {
            ref.invalidate(orderDetailsProvider(widget.orderId));
            ref.invalidate(tripsByOrderProvider(widget.orderId));
          },
        ),
        data: (order) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(orderDetailsProvider(widget.orderId));
            ref.invalidate(tripsByOrderProvider(widget.orderId));
            await ref.read(orderDetailsProvider(widget.orderId).future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Order Header Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'طلب #${order.orderNumber}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.factoryName,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.ink500,
                            ),
                          ),
                        ],
                      ),
                      StatusBadge(status: order.status),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // زر سند التوريد الرسمي للسائق
                SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () => OfficialBondDialog.show(context, order),
                    icon: const Icon(Icons.receipt_long_rounded, size: 20),
                    label: const Text(
                      'معاينة سند التوريد الرسمي (أمر التسليم)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brand800,
                      side: const BorderSide(color: AppColors.brand800),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Client Info Card with Direct Call Action
                _SectionCard(
                  title: 'بيانات العميل',
                  icon: Icons.person_rounded,
                  children: [
                    _InfoRow(label: 'اسم العميل', value: order.clientName),
                    if (order.clientPhone != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(label: 'رقم الهاتف', value: order.clientPhone!),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () =>
                                    _callClient(order.clientPhone!),
                                icon: const Icon(Icons.call_rounded, size: 18),
                                label: const Text(
                                  'اتصال مباشر',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.info,
                                  foregroundColor: AppColors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () => _whatsappClient(
                                  order.clientPhone!,
                                  order.orderNumber,
                                ),
                                icon: const Icon(Icons.chat_rounded, size: 18),
                                label: const Text(
                                  'واتساب',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: AppColors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                if (order.supervisorName != null &&
                    order.supervisorName!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'المشرف المسؤول بالموقع',
                    icon: Icons.engineering_rounded,
                    children: [
                      _InfoRow(
                          label: 'اسم المشرف', value: order.supervisorName!),
                      if (order.supervisorPhone != null &&
                          order.supervisorPhone!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _InfoRow(
                            label: 'هاتف المشرف',
                            value: order.supervisorPhone!),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _callClient(order.supervisorPhone!),
                                  icon:
                                      const Icon(Icons.call_rounded, size: 18),
                                  label: const Text('اتصال بالمشرف',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand800,
                                    foregroundColor: AppColors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: () => _whatsappClient(
                                      order.supervisorPhone!,
                                      order.orderNumber),
                                  icon:
                                      const Icon(Icons.chat_rounded, size: 18),
                                  label: const Text('واتساب المشرف',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF25D366),
                                    foregroundColor: AppColors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 14),

                // 3. Delivery Location Card
                _SectionCard(
                  title: 'موقع التسليم والمشروع',
                  icon: Icons.location_on_rounded,
                  children: [
                    _InfoRow(
                      label: 'المنطقة',
                      value: order.siteArea ?? 'غير محدد',
                    ),
                    if (order.projectName != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(label: 'اسم المشروع', value: order.projectName!),
                    ],
                    if (order.siteDescription != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'تفاصيل العنوان',
                        value: order.siteDescription!,
                      ),
                    ],
                    if (order.landmarks != null &&
                        order.landmarks!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.brand100),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.pin_drop_rounded,
                              size: 20,
                              color: AppColors.brand700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'معالم الموقع البارزة (علامات استدلال):',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brand700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    order.landmarks!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if ((order.latitude != null && order.longitude != null) ||
                        (order.siteArea != null &&
                            order.siteArea!.isNotEmpty) ||
                        (order.landmarks != null &&
                            order.landmarks!.isNotEmpty)) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 42,
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _openMaps(order),
                          icon: const Icon(Icons.navigation_rounded, size: 18),
                          label: const Text(
                            'فتح الموقع والملاحة في خرائط جوجل',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),

                // 4. Concrete & Shipment Specifications
                _SectionCard(
                  title: 'مواصفات الشحنة والخرسانة',
                  icon: Icons.layers_rounded,
                  children: [
                    _InfoRow(label: 'المصنع', value: order.factoryName),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'نوع الخرسانة',
                      value: order.concreteTypeName,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'الكمية',
                      value: AppFormat.cubicMetres(order.quantity),
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'نوع الإسمنت',
                      value: order.cementType.arabicLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'مقاس الكري (الحجر)',
                      value: order.aggregateSize.arabicLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'الإضافات الكيميائية',
                      value: order.admixture.arabicLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'نوع البلاطة',
                      value: order.slabType.arabicLabel,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'المضخة',
                      value: order.needPump ? 'نعم (مطلوبة)' : 'لا',
                    ),
                    if (order.needPump && order.floorNumber != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'رقم الطابق',
                        value: order.floorNumber!.toString(),
                      ),
                    ],
                    if (order.pouringDate != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'موعد الصب',
                        value: AppFormat.date(order.pouringDate!),
                      ),
                    ],
                  ],
                ),

                // 4.5 Scheduled Mixer Trips Breakdown
                ref.watch(tripsByOrderProvider(order.orderId)).when(
                      loading: () => const SizedBox.shrink(),
                      error: (error, __) => Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                size: 18, color: AppColors.error),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'تعذر جلب الرحلات: ${failureMessage(error)}',
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.error),
                              ),
                            ),
                            TextButton(
                              onPressed: () => ref.invalidate(
                                  tripsByOrderProvider(order.orderId)),
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                      data: (trips) {
                        if (trips.isEmpty) return const SizedBox.shrink();
                        return Column(
                          children: [
                            const SizedBox(height: 14),
                            _SectionCard(
                              title: 'رحلات الخلاطات المجدولة للطلب',
                              icon: Icons.local_shipping_outlined,
                              children: trips.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final trip = entry.value;
                                final pumpLabel = trip.hasPump
                                    ? (trip.pumpDriverName != null
                                        ? 'مضخة: ${trip.pumpDriverName}'
                                        : 'بمضخة')
                                    : null;
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: idx < trips.length - 1 ? 10 : 0,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'رحلة #${trip.sequence}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: AppColors.ink900,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: trip.status ==
                                                        TripStatus.completed
                                                    ? AppColors.successBg
                                                    : AppColors.infoBg,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                trip.status.arabicLabel,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: trip.status ==
                                                          TripStatus.completed
                                                      ? AppColors.success
                                                      : AppColors.info,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        _InfoRow(
                                          label: 'الكمية',
                                          value: AppFormat.cubicMetres(
                                            trip.quantity,
                                          ),
                                        ),
                                        if (trip.truckPlate != null &&
                                            trip.truckPlate!.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          _InfoRow(
                                            label: 'لوحة الخلاطة',
                                            value: trip.truckPlate!,
                                          ),
                                        ],
                                        if (pumpLabel != null) ...[
                                          const SizedBox(height: 4),
                                          _InfoRow(
                                            label: 'المضخة',
                                            value: pumpLabel,
                                          ),
                                        ],
                                        if (_nextTripStatus(trip.status)
                                            case final nextStatus?) ...[
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton.icon(
                                              onPressed: _isActionInProgress
                                                  ? null
                                                  : () => _advanceTripStatus(
                                                        trip.tripId,
                                                        nextStatus,
                                                      ),
                                              icon: const Icon(
                                                Icons
                                                    .arrow_circle_left_outlined,
                                                size: 18,
                                              ),
                                              label: Text(
                                                'تحديث الرحلة: ${nextStatus.arabicLabel}',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      },
                    ),

                // 5. Notes
                if (order.notes != null && order.notes!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'ملاحظات إضافية',
                    icon: Icons.notes_rounded,
                    children: [
                      Text(
                        order.notes!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.ink900,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // تنبيه مهلة التفريغ الهندسية
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoftPink,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderError),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.timer_outlined,
                          color: AppColors.brand800, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تنبيه هندسي: أقصى مدة انتظار مسموحة في الموقع 45 دقيقة لتفريغ الشحنة. يُمنع منعاً باتاً إضافة الماء داخل الموقع بدون إذن المهندس المسؤول.',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.brand800,
                              height: 1.4,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 6. Action Button for Current Status
                _DeliveryAction(
                  status: order.status,
                  isLoading: _isActionInProgress,
                  onStartDelivery: _startDelivery,
                  onDeliver: () => _confirmDelivery(order),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeliveryAction extends StatelessWidget {
  const _DeliveryAction({
    required this.status,
    required this.isLoading,
    required this.onStartDelivery,
    required this.onDeliver,
  });

  final OrderStatus status;
  final bool isLoading;
  final VoidCallback onStartDelivery;
  final VoidCallback onDeliver;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      OrderStatus.approved || OrderStatus.scheduled => SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onStartDelivery,
            icon: const Icon(Icons.local_shipping_rounded, size: 20),
            label: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: AppColors.textOnPrimary,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'بدء التوصيل الآن',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
            style: ElevatedButton.styleFrom(
              // primary لا brand500: الأخير مع أبيض 3.79:1، دون حدّ AA.
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      OrderStatus.onTheWay => SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onDeliver,
            icon: const Icon(Icons.check_circle_rounded, size: 20),
            label: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: AppColors.textOnPrimary,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'تأكيد التسليم بنجاح',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: AppColors.textOnPrimary,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      OrderStatus.delivered || OrderStatus.closed => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.successBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.successBorder),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: AppColors.success, size: 22),
              SizedBox(width: 8),
              Text(
                'تم إكمال وتفريغ هذا التوصيل بنجاح',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.brand800),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    // القيمة مرنة: «تفاصيل العنوان» و«وصف الموقع» نصوص حرّة يكتبها العميل،
    // وصفّ من نصّين غير مقيّدين يتجاوز حدوده بمجرّد أن تطول القيمة.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.ink500),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink900,
            ),
          ),
        ),
      ],
    );
  }
}
