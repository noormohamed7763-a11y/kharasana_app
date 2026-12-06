import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/notifications_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/arabic_number_input_formatter.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/api_enums.dart';
import '../../../../core/utils/sanaa_concrete_guide.dart';
import '../providers/order_creation_controller.dart';
import '../providers/order_draft.dart';
import '../../../factories/presentation/providers/favorite_factories_provider.dart';
import 'order_success_screen.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key, this.initialFactoryId});
  final int? initialFactoryId;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  // FocusNodes لضبط التنقل
  final _projectNameNode = FocusNode();
  final _ownerNameNode = FocusNode();
  final _siteAreaNode = FocusNode();
  final _quantityNode = FocusNode();
  final _siteDescNode = FocusNode();
  final _landmarksNode = FocusNode();
  final _supervisorNameNode = FocusNode();
  final _supervisorPhoneNode = FocusNode();
  final _latNode = FocusNode();
  final _lngNode = FocusNode();
  final _floorNode = FocusNode();
  final _notesNode = FocusNode();

  final _projectNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _siteAreaCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _siteDescCtrl = TextEditingController();
  final _landmarksCtrl = TextEditingController();
  final _supervisorNameCtrl = TextEditingController();
  final _supervisorPhoneCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _floorCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _customConcreteNameCtrl = TextEditingController();
  final _customStrengthCtrl = TextEditingController();
  final _customDescCtrl = TextEditingController();

  DateTime? _selectedDate;
  bool _isSubmitting = false;
  bool _isFetchingLocation = false;
  bool _showCustomMixSpecs = false;
  bool _showManualCoords = false;
  bool _showExtraSiteDetails = false;
  bool _showCreditAndNotes = false;

  @override
  void dispose() {
    _projectNameNode.dispose();
    _ownerNameNode.dispose();
    _siteAreaNode.dispose();
    _quantityNode.dispose();
    _siteDescNode.dispose();
    _landmarksNode.dispose();
    _supervisorNameNode.dispose();
    _supervisorPhoneNode.dispose();
    _latNode.dispose();
    _lngNode.dispose();
    _floorNode.dispose();
    _notesNode.dispose();

    _projectNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _siteAreaCtrl.dispose();
    _quantityCtrl.dispose();
    _siteDescCtrl.dispose();
    _landmarksCtrl.dispose();
    _supervisorNameCtrl.dispose();
    _supervisorPhoneCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _floorCtrl.dispose();
    _notesCtrl.dispose();
    _customConcreteNameCtrl.dispose();
    _customStrengthCtrl.dispose();
    _customDescCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() => _selectedDate = picked);
      ref
          .read(
              orderCreationControllerProvider(widget.initialFactoryId).notifier)
          .updateDraft(
            (d) => d.copyWith(pouringDate: picked),
          );
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      final position =
          await ref.read(locationServiceProvider).getCurrentPosition();
      if (!mounted) return;
      _latCtrl.text = position.latitude.toStringAsFixed(6);
      _lngCtrl.text = position.longitude.toStringAsFixed(6);
      final controller = ref.read(
          orderCreationControllerProvider(widget.initialFactoryId).notifier);
      controller.updateDraft((d) => d.copyWith(
            latitude: position.latitude,
            longitude: position.longitude,
          ));
    } on LocationCaptureException catch (e) {
      if (mounted) _showActionableError(e.messageAr);
    } catch (e) {
      if (mounted) {
        _showActionableError('حدث خطأ غير متوقع أثناء تحديد الموقع.');
      }
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  Future<void> _submitOrder() async {
    final draft =
        ref.read(orderCreationControllerProvider(widget.initialFactoryId));

    if (draft.factoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار المصنع')),
      );
      return;
    }
    if (draft.isCustomConcreteType) {
      if (draft.customConcreteDescription == null ||
          draft.customConcreteDescription!.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى كتابة مواصفات نوع الخرسانة المخصص المطلوب'),
          ),
        );
        return;
      }
    } else if (draft.concreteTypeId == null) {
      // رسالة دقيقة: «اختر النوع» طريق مسدود إن كان المصنع لا يوفّر أنواعاً.
      final types = ref
          .read(concreteTypesByFactoryProvider(draft.factoryId!))
          .valueOrNull;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            types != null && types.isEmpty
                ? 'هذا المصنع لا يوفّر أنواعاً جاهزة حالياً، يمكنك طلب نوع مخصص أو اختيار مصنع آخر'
                : 'يرجى اختيار نوع الخرسانة أو تفعيل خيار نوع خرسانة مخصص',
          ),
        ),
      );
      return;
    }
    if (draft.quantity == null || draft.quantity! <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال الكمية بالمتر المكعب')),
      );
      return;
    }
    // المضخة تُلزم رقم الدور في `OrderDraft.isSiteAndTechnicalValid`.
    if (draft.needPump && draft.floorNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اخترت المضخة، فيرجى إدخال رقم الدور (الأرضي = 0)'),
        ),
      );
      return;
    }

    // إظهار شاشة التأكيد بعد التحقق من صحة المدخلات
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrderConfirmationSheet(draft: draft),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final controller = ref.read(
        orderCreationControllerProvider(widget.initialFactoryId).notifier);

    setState(() => _isSubmitting = true);
    final result = await controller.submit();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case SubmissionSuccess(orderId: final orderId):
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(
              orderId: orderId,
              factoryName: draft.factoryName ?? 'المصنع',
              concreteTypeName: draft.isCustomConcreteType
                  ? (draft.customConcreteName?.trim().isNotEmpty == true
                      ? draft.customConcreteName!
                      : 'نوع خرسانة مخصص (بانتظار التسعير)')
                  : (draft.concreteTypeName ?? 'خرسانة جاهزة'),
              pouringDate: draft.pouringDate,
            ),
          ),
        );
      case SubmissionFailed(message: final message):
        _showActionableError(message);
      case SubmissionQueued():
        _showActionableError('لا يوجد اتصال بالإنترنت. تم حفظ الطلب محلياً.');
        Navigator.of(context).pop();
      case SubmissionInProgress():
      case SubmissionIdle():
        break;
    }
  }

  void _showActionableError(String message, {VoidCallback? onRetry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.white,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.error, width: 2),
        ),
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 16)),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  onRetry();
                },
                child: const Text('إعادة',
                    style: TextStyle(color: AppColors.brand800)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final factoriesAsync = ref.watch(factoriesListProvider);
    final favoriteFactoryIds = ref.watch(favoriteFactoriesProvider);
    final sessionUser = ref.watch(sessionUserProvider).valueOrNull;
    final draft =
        ref.watch(orderCreationControllerProvider(widget.initialFactoryId));
    final controller = ref.read(
        orderCreationControllerProvider(widget.initialFactoryId).notifier);

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'طلب خرسانة جديد',
          style: TextStyle(
            color: AppColors.brand700,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: const NotificationsButton(),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded,
                size: 18, color: AppColors.brand700),
            tooltip: 'الرجوع',
            onPressed: () => context.pop(),
          ),
        ],
      ),
      // لا شريط تنقّل سفلي هنا عن قصد: هذه شاشة نموذج مدفوعة على المكدّس،
      // وليست إحدى وجهات التنقّل الثلاث. كان الشريط موجوداً بـ currentIndex: 0
      // فيُضيء "الرئيسية" بينما المستخدم في منتصف طلبه، ولمسة واحدة على أي
      // زر تستدعي context.go فتُبدّل المكدّس وتُتلف المسوّدة بلا إنذار.
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(
                top: BorderSide(color: AppColors.borderDark, width: 1.5)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand800,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: AppColors.white))
                  : const Text('إرسال الطلب',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Construction Banner Card
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppColors.borderDark,
                    width: 1.5), // استبدال الظل بحدود
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/order_banner.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.shadow.withValues(alpha: 0.25),
                              AppColors.shadow.withValues(alpha: 0.75),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'بيانات الطلب',
                            style: TextStyle(
                              color: AppColors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'أدخل تفاصيل الصبة والكميات المطلوبة بدقة',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.88),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 2. Form Container Card
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.borderDark,
                    width: 1.5), // استبدال الظل بحدود
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // المصنع (Factory Dropdown)
                  const _FormLabel('المصنع'),
                  SizedBox(
                    height: 56,
                    child: factoriesAsync.when(
                      data: (factories) {
                        final sortedFactories = [...factories]..sort((a, b) {
                            final aFav =
                                favoriteFactoryIds.contains(a.factoryId)
                                    ? 0
                                    : 1;
                            final bFav =
                                favoriteFactoryIds.contains(b.factoryId)
                                    ? 0
                                    : 1;
                            final favCmp = aFav.compareTo(bFav);
                            if (favCmp != 0) return favCmp;
                            return a.factoryName.compareTo(b.factoryName);
                          });
                        return _CustomDropdown<int>(
                          hint: 'اختر المصنع...',
                          value: draft.factoryId,
                          items: sortedFactories
                              .map((f) => DropdownMenuItem(
                                    value: f.factoryId,
                                    child: Text(
                                      favoriteFactoryIds.contains(f.factoryId)
                                          ? '★ ${f.factoryName}'
                                          : f.factoryName,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            final selectedFactory = sortedFactories
                                .firstWhere((f) => f.factoryId == val);
                            controller.selectFactory(
                              factoryId: val,
                              factoryName: selectedFactory.factoryName,
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: LinearProgressIndicator()),
                      error: (error, __) => _ErrorRetryButton(
                        onRetry: () => ref.refresh(factoriesListProvider),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // نوع الخرسانة — الأنواع التابعة للمصنع المختار فقط أو طلب نوع مخصص
                  const _FormLabel('نوع الخرسانة'),
                  if (!draft.isCustomConcreteType)
                    SizedBox(
                      height: 56,
                      child: draft.factoryId == null
                          ? const _InlineNotice(
                              icon: Icons.info_outline_rounded,
                              text: 'اختر المصنع أولاً',
                            )
                          : ref
                              .watch(concreteTypesByFactoryProvider(
                                  draft.factoryId!))
                              .when(
                                loading: () => const Center(
                                    child: LinearProgressIndicator()),
                                error: (error, __) => _ErrorRetryButton(
                                  onRetry: () => ref.refresh(
                                      concreteTypesByFactoryProvider(
                                          draft.factoryId!)),
                                ),
                                data: (types) {
                                  if (types.isEmpty) {
                                    return const _InlineNotice(
                                      icon: Icons
                                          .production_quantity_limits_rounded,
                                      text:
                                          'لا توجد أنواع جاهزة حالياً — يمكنك طلب نوع مخصص أدناه.',
                                      isError: true,
                                    );
                                  }
                                  final selectedId = types.any((t) =>
                                          t.concreteTypeId ==
                                          draft.concreteTypeId)
                                      ? draft.concreteTypeId
                                      : null;

                                  return _CustomDropdown<int>(
                                    hint: 'اختر النوع...',
                                    value: selectedId,
                                    items: types
                                        .map((t) => DropdownMenuItem(
                                              value: t.concreteTypeId,
                                              child: Text(
                                                SanaaConcreteGuide
                                                    .formatConcreteDisplayName(
                                                        t.name, t.strength),
                                                style: const TextStyle(
                                                    fontSize: 13),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val == null) return;
                                      final selectedType = types.firstWhere(
                                          (t) => t.concreteTypeId == val);
                                      controller.selectConcreteType(
                                        concreteTypeId:
                                            selectedType.concreteTypeId,
                                        name: selectedType.name,
                                        unitPrice: selectedType.unitPrice,
                                      );
                                    },
                                  );
                                },
                              ),
                    ),
                  if (draft.factoryId != null) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.brand800,
                      title: const Text(
                        'لم تجد النوع المطلوب؟ اطلب نوع خرسانة مخصص',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand800,
                        ),
                      ),
                      subtitle: const Text(
                        'سيقوم المصنع بمراجعة المواصفات والرد عليك بعرض سعر للموافقة.',
                        style: TextStyle(fontSize: 11, color: AppColors.ink500),
                      ),
                      value: draft.isCustomConcreteType,
                      onChanged: (checked) =>
                          controller.toggleCustomConcreteType(checked ?? false),
                    ),
                  ],
                  if (draft.isCustomConcreteType) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.warning),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _customConcreteNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'اسم النوع المخصص (اختياري)',
                              hintText: 'مثال: خرسانة عالية المقاومة',
                              filled: true,
                              fillColor: AppColors.white,
                            ),
                            onChanged: (v) => controller.updateDraft(
                              (d) => d.copyWith(customConcreteName: v.trim()),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _customStrengthCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              ArabicNumberInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'درجة المقاومة MPa (اختياري)',
                              hintText: 'مثال: 45',
                              filled: true,
                              fillColor: AppColors.white,
                            ),
                            onChanged: (v) => controller.updateDraft(
                              (d) => d.copyWith(customStrength: v.trim()),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _customDescCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'مواصفات النوع المخصص المطلوب *',
                              hintText:
                                  'اشرح المواصفة المطلوبة بدقة ليتمكن المصنع من التسعير...',
                              filled: true,
                              fillColor: AppColors.white,
                            ),
                            onChanged: (v) => controller.updateDraft(
                              (d) => d.copyWith(
                                  customConcreteDescription: v.trim()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // قوالب الصب اليمنية السريعة بنقرة واحدة
                  const _FormLabel('نماذج صب سريعة (تعبئة المواصفات بنقرة)'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.roofing_rounded, size: 16),
                        label: const Text('سقف هوردي (مضخة)',
                            style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          controller.updateDraft((d) => d.copyWith(
                                slabType: SlabType.hordiRoof,
                                cementType: CementType.ordinary,
                                aggregateSize: AggregateSize.size20mm,
                                admixture: Admixture.plasticizer,
                                needPump: true,
                              ));
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.foundation_rounded, size: 16),
                        label: const Text('قواعد مقاومة (SRC)',
                            style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          controller.updateDraft((d) => d.copyWith(
                                slabType: SlabType.foundation,
                                cementType: CementType.sulphateResistant,
                                aggregateSize: AggregateSize.size20mm,
                                admixture: Admixture.plasticizer,
                              ));
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.view_column_rounded, size: 16),
                        label: const Text('أعمدة (كري 12 ملم)',
                            style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          controller.updateDraft((d) => d.copyWith(
                                slabType: SlabType.columns,
                                cementType: CementType.ordinary,
                                aggregateSize: AggregateSize.size12mm,
                                admixture: Admixture.plasticizer,
                                needPump: true,
                              ));
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.water_drop_outlined, size: 16),
                        label: const Text('خزان أرضي (SRC + عازل)',
                            style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          controller.updateDraft((d) => d.copyWith(
                                slabType: SlabType.groundTank,
                                cementType: CementType.sulphateResistant,
                                aggregateSize: AggregateSize.size20mm,
                                admixture: Admixture.waterproof,
                                needPump: true,
                              ));
                        },
                      ),
                      ActionChip(
                        avatar:
                            const Icon(Icons.layers_clear_rounded, size: 16),
                        label: const Text('نظافة / أرضيات',
                            style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          controller.updateDraft((d) => d.copyWith(
                                slabType: SlabType.blinding,
                                cementType: CementType.ordinary,
                                aggregateSize: AggregateSize.size20mm,
                                admixture: Admixture.none,
                                needPump: false,
                                clearFloorNumber: true,
                              ));
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // شريط المواصفة الهندسية المعتمد مع خيار تخصيص الخلطة (Progressive Disclosure)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune_rounded,
                                size: 18, color: AppColors.brand800),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'المواصفة الهندسية للخلطة',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${draft.cementType.arabicLabel} · ${draft.aggregateSize.arabicLabel} · ${draft.admixture.arabicLabel}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.ink500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() =>
                                  _showCustomMixSpecs = !_showCustomMixSpecs),
                              child: Text(
                                _showCustomMixSpecs
                                    ? 'إخفاء التخصيص'
                                    : 'تخصيص الخلطة',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_showCustomMixSpecs) ...[
                          const Divider(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FormLabel('نوع الإسمنت'),
                                    _CustomDropdown<CementType>(
                                      hint: 'نوع الإسمنت',
                                      value: draft.cementType,
                                      items: CementType.values
                                          .map((s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(s.arabicLabel,
                                                    style: const TextStyle(
                                                        fontSize: 13)),
                                              ))
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          controller.updateDraft((d) =>
                                              d.copyWith(cementType: val));
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FormLabel('حجم الكري'),
                                    _CustomDropdown<AggregateSize>(
                                      hint: 'حجم الكري',
                                      value: draft.aggregateSize,
                                      items: AggregateSize.values
                                          .map((s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(s.arabicLabel,
                                                    style: const TextStyle(
                                                        fontSize: 13)),
                                              ))
                                          .toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          controller.updateDraft((d) =>
                                              d.copyWith(aggregateSize: val));
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const _FormLabel('الإضافات الكيميائية'),
                          _CustomDropdown<Admixture>(
                            hint: 'الإضافات',
                            value: draft.admixture,
                            items: Admixture.values
                                .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s.arabicLabel,
                                          style: const TextStyle(fontSize: 13)),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                controller.updateDraft(
                                    (d) => d.copyWith(admixture: val));
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // اسم المشروع
                  const _FormLabel('اسم المشروع'),
                  _CustomTextField(
                    controller: _projectNameCtrl,
                    focusNode: _projectNameNode,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => _siteAreaNode.requestFocus(),
                    hint: 'مثلاً: مشروع برج العليا',
                    onChanged: (val) => controller
                        .updateDraft((d) => d.copyWith(projectName: val)),
                  ),
                  const SizedBox(height: 14),

                  // Row: مساحة الموقع (م²) & الكمية (م³)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FormLabel('مساحة الموقع (م²)'),
                            _CustomTextField(
                              controller: _siteAreaCtrl,
                              focusNode: _siteAreaNode,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _quantityNode.requestFocus(),
                              hint: '0',
                              keyboardType: TextInputType.number,
                              onChanged: (val) => controller.updateDraft(
                                  (d) => d.copyWith(siteArea: val)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FormLabel('الكمية (م³) *'),
                            // استخدام Container لاحتواء TextField والـ Stepper
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _quantityCtrl,
                                      focusNode: _quantityNode,
                                      textInputAction: TextInputAction.next,
                                      onSubmitted: (_) =>
                                          _floorNode.requestFocus(),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      inputFormatters: [
                                        ArabicNumberInputFormatter()
                                      ],
                                      onChanged: (val) {
                                        final parsed =
                                            double.tryParse(val.trim());
                                        controller.updateDraft(
                                          (d) => parsed == null
                                              ? d.copyWith(clearQuantity: true)
                                              : d.copyWith(quantity: parsed),
                                        );
                                      },
                                      decoration: const InputDecoration(
                                        hintText: '0',
                                        contentPadding: EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 12),
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  // Stepper UI
                                  Column(
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          final current = double.tryParse(
                                                  _quantityCtrl.text) ??
                                              0;
                                          final newValue = current + 1;
                                          _quantityCtrl.text =
                                              newValue.toString();
                                          controller.updateDraft((d) =>
                                              d.copyWith(quantity: newValue));
                                        },
                                        child: const Icon(
                                            Icons.keyboard_arrow_up,
                                            size: 20,
                                            color: AppColors.ink500),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          final current = double.tryParse(
                                                  _quantityCtrl.text) ??
                                              0;
                                          if (current > 0) {
                                            final newValue = current - 1;
                                            _quantityCtrl.text =
                                                newValue.toString();
                                            controller.updateDraft((d) =>
                                                d.copyWith(quantity: newValue));
                                          }
                                        },
                                        child: const Icon(
                                            Icons.keyboard_arrow_down,
                                            size: 20,
                                            color: AppColors.ink500),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if ((draft.slabType == SlabType.hordiRoof ||
                          draft.slabType == SlabType.roof) &&
                      double.tryParse(_siteAreaCtrl.text.trim()) != null &&
                      double.parse(_siteAreaCtrl.text.trim()) > 0) ...[
                    Builder(
                      builder: (context) {
                        final areaSqm = double.parse(_siteAreaCtrl.text.trim());
                        final estVol = SanaaConcreteGuide.calculateHordiVolume(
                          areaSqm,
                          includeWaste5Percent: true,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              _quantityCtrl.text = estVol.toString();
                              controller.updateDraft(
                                (d) => d.copyWith(quantity: estVol),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calculate_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'حاسبة السقف (${areaSqm.toStringAsFixed(0)} م² × 0.20 + 5% هالك): اضغط لاعتماد $estVol م³',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brand700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  // اختيارات سريعة للكميات الشائعة
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [10, 15, 20, 30, 50].map((preset) {
                      final isSelected = draft.quantity == preset.toDouble();
                      return ChoiceChip(
                        label: Text(
                          '$preset م³',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color:
                                isSelected ? AppColors.white : AppColors.ink700,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceSubtle,
                        side: BorderSide(
                          color:
                              isSelected ? AppColors.primary : AppColors.border,
                        ),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          _quantityCtrl.text = preset.toString();
                          controller.updateDraft(
                            (d) => d.copyWith(quantity: preset.toDouble()),
                          );
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // تقدير التكلفة — يظهر بمجرد اختيار نوع الخرسانة
                  if (draft.concreteUnitPrice != null) ...[
                    _PriceSummaryCard(
                      unitPrice: draft.concreteUnitPrice!,
                      quantity: draft.quantity,
                      total: draft.estimatedTotal,
                      transportMethod: draft.transportMethod,
                      needPump: draft.needPump,
                      floorNumber: draft.floorNumber,
                      cementType: draft.cementType,
                      aggregateSize: draft.aggregateSize,
                      admixture: draft.admixture,
                    ),
                    const SizedBox(height: 10),
                  ],

                  // تنبيهات هندسية ذكية للبيئة اليمنية («ماذا لو؟»)
                  if (draft.quantity != null && draft.quantity! > 9) ...[
                    _InlineNotice(
                      icon: Icons.local_shipping_outlined,
                      text:
                          'سيتم توريد الكمية على نحو ${(draft.quantity! / 9).ceil()} رحلات خلاطة متتابعة (بمعدل 8–9 م³ للرحلة).',
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (draft.slabType == SlabType.foundation &&
                      draft.cementType == CementType.ordinary) ...[
                    const _InlineNotice(
                      icon: Icons.tips_and_updates_outlined,
                      text:
                          'نصيحة هندسية: للقواعد والأساسات يُنصح غالباً بالإسمنت المقاوم للأملاح (SRC).',
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (draft.needPump &&
                      draft.floorNumber != null &&
                      draft.floorNumber! >= 4) ...[
                    const _InlineNotice(
                      icon: Icons.height_rounded,
                      text:
                          'الطابق مرتفع (الدور 4 فأعلى) — تأكد من توفر مساحة كافية لذراع المضخة بالموقع.',
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Row: نوع الصبة & رقم الدور (حقول أساسية مباشرة بعد الكمية والسعر)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FormLabel('نوع الصبة'),
                            _CustomDropdown<SlabType>(
                              hint: 'نوع الصبة',
                              value: draft.slabType,
                              items: SlabType.values
                                  .map((s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.arabicLabel,
                                            style:
                                                const TextStyle(fontSize: 14)),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  controller.updateDraft(
                                      (d) => d.copyWith(slabType: val));
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FormLabel('رقم الدور'),
                            _CustomTextField(
                              controller: _floorCtrl,
                              focusNode: _floorNode,
                              textInputAction: TextInputAction.done,
                              hint: 'أرضي - 0',
                              keyboardType: TextInputType.number,
                              onChanged: (val) {
                                final parsed = int.tryParse(val);
                                controller.updateDraft(
                                  (d) => parsed == null
                                      ? d.copyWith(clearFloorNumber: true)
                                      : d.copyWith(floorNumber: parsed),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // وسيلة النقل والتوريد
                  const _FormLabel('وسيلة النقل والتوريد'),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            TransportMethod.factoryTransport.icon,
                            size: 16,
                            color: draft.transportMethod ==
                                    TransportMethod.factoryTransport
                                ? AppColors.white
                                : AppColors.brand800,
                          ),
                          label: const Text('شاحنات المصنع'),
                          selected: draft.transportMethod ==
                              TransportMethod.factoryTransport,
                          selectedColor: AppColors.brand800,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: draft.transportMethod ==
                                    TransportMethod.factoryTransport
                                ? AppColors.white
                                : AppColors.ink900,
                          ),
                          onSelected: (_) => controller.updateDraft(
                            (d) => d.copyWith(
                              transportMethod: TransportMethod.factoryTransport,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          avatar: Icon(
                            TransportMethod.clientOwnTransport.icon,
                            size: 16,
                            color: draft.transportMethod ==
                                    TransportMethod.clientOwnTransport
                                ? AppColors.white
                                : AppColors.brand800,
                          ),
                          label: const Text('نقل ذاتي (العميل)'),
                          selected: draft.transportMethod ==
                              TransportMethod.clientOwnTransport,
                          selectedColor: AppColors.brand800,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: draft.transportMethod ==
                                    TransportMethod.clientOwnTransport
                                ? AppColors.white
                                : AppColors.ink900,
                          ),
                          onSelected: (_) => controller.updateDraft(
                            (d) => d.copyWith(
                              transportMethod:
                                  TransportMethod.clientOwnTransport,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // هل تحتاج مضخة؟ (Pump Switch Container)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSunken,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined,
                            color: AppColors.brand800, size: 22),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'هل تحتاج مضخة؟',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink900,
                            ),
                          ),
                        ),
                        Switch(
                          value: draft.needPump,
                          activeThumbColor: AppColors.brand500,
                          onChanged: (val) => controller
                              .updateDraft((d) => d.copyWith(needPump: val)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // تاريخ الصب (Date Picker Field)
                  const _FormLabel('تاريخ الصب'),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 18, color: AppColors.ink300),
                          const SizedBox(width: 10),
                          Text(
                            _selectedDate != null
                                ? AppFormat.date(_selectedDate!)
                                : 'اختر تاريخ الصب',
                            style: TextStyle(
                              fontSize: 14,
                              color: _selectedDate != null
                                  ? AppColors.ink900
                                  : AppColors.ink500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // تحديد الموقع تلقائياً + إدخال الإحداثيات يدوياً (Progressive Disclosure)
                  const _FormLabel('موقع الصب (GPS)'),
                  SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isFetchingLocation ? null : _getCurrentLocation,
                      icon: _isFetchingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.location_on_outlined, size: 18),
                      label: Text(
                        draft.latitude != null && draft.longitude != null
                            ? 'تم تحديد الموقع (${draft.latitude!.toStringAsFixed(4)}, ${draft.longitude!.toStringAsFixed(4)}) — تحديث'
                            : 'تحديد الموقع تلقائياً',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brand800,
                        side: const BorderSide(color: AppColors.brand800),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => setState(
                          () => _showManualCoords = !_showManualCoords),
                      icon: Icon(
                        _showManualCoords
                            ? Icons.expand_less_rounded
                            : Icons.edit_location_alt_outlined,
                        size: 16,
                      ),
                      label: Text(
                        _showManualCoords
                            ? 'إخفاء الإحداثيات اليدوية'
                            : 'إدخال الإحداثيات يدوياً',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brand800,
                        ),
                      ),
                    ),
                  ),
                  if (_showManualCoords) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FormLabel('خط العرض (Latitude)'),
                              _CustomTextField(
                                controller: _latCtrl,
                                focusNode: _latNode,
                                textInputAction: TextInputAction.next,
                                onSubmitted: (_) => _lngNode.requestFocus(),
                                hint: '0.0',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                onChanged: (val) {
                                  final parsed = double.tryParse(val);
                                  controller.updateDraft(
                                      (d) => d.copyWith(latitude: parsed));
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FormLabel('خط الطول (Longitude)'),
                              _CustomTextField(
                                controller: _lngCtrl,
                                focusNode: _lngNode,
                                textInputAction: TextInputAction.done,
                                hint: '0.0',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                onChanged: (val) {
                                  final parsed = double.tryParse(val);
                                  controller.updateDraft(
                                      (d) => d.copyWith(longitude: parsed));
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // بطاقة الكشف التدريجي 1: تفاصيل الموقع والمالك والمشرف (اختياري)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person_pin_circle_outlined,
                                size: 18, color: AppColors.brand800),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'تفاصيل الموقع والمالك والمشرف (اختياري)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    () {
                                      final filled = [
                                        _ownerNameCtrl.text,
                                        _siteDescCtrl.text,
                                        _landmarksCtrl.text,
                                        _supervisorNameCtrl.text,
                                        _supervisorPhoneCtrl.text,
                                      ]
                                          .where((s) => s.trim().isNotEmpty)
                                          .length;
                                      return filled > 0
                                          ? 'تمت تعبئة $filled من 5 حقول إضافية'
                                          : 'المالك، وصف الموقع، المعالم البارزة، والمشرف';
                                    }(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.ink500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() =>
                                  _showExtraSiteDetails =
                                      !_showExtraSiteDetails),
                              child: Text(
                                _showExtraSiteDetails ? 'إخفاء' : 'إضافة',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_showExtraSiteDetails) ...[
                          const Divider(height: 18),
                          // اسم مالك المشروع
                          const _FormLabel('اسم مالك المشروع'),
                          _CustomTextField(
                            controller: _ownerNameCtrl,
                            focusNode: _ownerNameNode,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => _siteDescNode.requestFocus(),
                            hint: 'الاسم الرباعي',
                            onChanged: (val) => controller.updateDraft(
                                (d) => d.copyWith(projectOwnerName: val)),
                          ),
                          const SizedBox(height: 12),

                          // وصف الموقع
                          const _FormLabel('وصف الموقع'),
                          _CustomTextField(
                            controller: _siteDescCtrl,
                            focusNode: _siteDescNode,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => _landmarksNode.requestFocus(),
                            hint: 'الحي، الشارع، علامات مميزة',
                            onChanged: (val) => controller.updateDraft(
                                (d) => d.copyWith(siteDescription: val)),
                          ),
                          const SizedBox(height: 12),

                          // معالم بارزة للموقع (Landmarks)
                          const _FormLabel('معالم بارزة قريبة من الموقع'),
                          _CustomTextField(
                            controller: _landmarksCtrl,
                            focusNode: _landmarksNode,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) =>
                                _supervisorNameNode.requestFocus(),
                            hint:
                                'مثال: بجانب مسجد التقوى، خلف خزان الماء الأزرق',
                            maxLines: 2,
                            onChanged: (val) => controller
                                .updateDraft((d) => d.copyWith(landmarks: val)),
                          ),
                          const SizedBox(height: 10),

                          // بيانات المشرف + زر تعبئة سريعة «أنا المشرف»
                          if (sessionUser != null &&
                              sessionUser.fullName != null &&
                              sessionUser.fullName!.isNotEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton.icon(
                                onPressed: () {
                                  final name = sessionUser.fullName!;
                                  _supervisorNameCtrl.text = name;
                                  controller.updateDraft(
                                    (d) => d.copyWith(supervisorName: name),
                                  );
                                },
                                icon: const Icon(Icons.person_pin_rounded,
                                    size: 18),
                                label: const Text(
                                  'أنا المشرف بالموقع (تعبئة الاسم)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FormLabel('اسم المشرف'),
                                    _CustomTextField(
                                      controller: _supervisorNameCtrl,
                                      focusNode: _supervisorNameNode,
                                      textInputAction: TextInputAction.next,
                                      onSubmitted: (_) =>
                                          _supervisorPhoneNode.requestFocus(),
                                      hint: 'اسم المشرف',
                                      onChanged: (val) =>
                                          controller.updateDraft((d) =>
                                              d.copyWith(supervisorName: val)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const _FormLabel('هاتف المشرف'),
                                    _CustomTextField(
                                      controller: _supervisorPhoneCtrl,
                                      focusNode: _supervisorPhoneNode,
                                      textInputAction: TextInputAction.done,
                                      hint: '0xxxxxxxxx',
                                      keyboardType: TextInputType.phone,
                                      onChanged: (val) =>
                                          controller.updateDraft((d) =>
                                              d.copyWith(supervisorPhone: val)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // بطاقة الكشف التدريجي 2: البيع بالآجل وملاحظات إضافية (اختياري)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.note_alt_outlined,
                                size: 18, color: AppColors.brand800),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'البيع بالآجل وملاحظات إضافية (اختياري)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    draft.isCreditSale
                                        ? 'طلب بيع بالآجل مفعّل'
                                        : (_notesCtrl.text.trim().isNotEmpty
                                            ? 'توجد ملاحظات مضافة'
                                            : 'خيار البيع بالآجل أو تعليمات خاصة للصب'),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.ink500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() =>
                                  _showCreditAndNotes = !_showCreditAndNotes),
                              child: Text(
                                _showCreditAndNotes ? 'إخفاء' : 'خيارات',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_showCreditAndNotes) ...[
                          const Divider(height: 18),
                          // خيار البيع بالآجل
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'طلب بيع بالآجل',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink900,
                              ),
                            ),
                            subtitle: const Text(
                              'يخضع للسقف الائتماني المعتمد لديك في المصنع (الافتراضي 30 يوماً).',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.ink500),
                            ),
                            value: draft.isCreditSale,
                            activeTrackColor: AppColors.primary,
                            onChanged: (val) => controller.updateDraft(
                              (d) => d.copyWith(
                                isCreditSale: val,
                                clearCreditDueDate: !val,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // ملاحظات إضافية
                          const _FormLabel('ملاحظات إضافية'),
                          _CustomTextField(
                            controller: _notesCtrl,
                            focusNode: _notesNode,
                            textInputAction: TextInputAction.done,
                            hint: 'اكتب أي تعليمات خاصة هنا...',
                            maxLines: 3,
                            onChanged: (val) => controller
                                .updateDraft((d) => d.copyWith(notes: val)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ErrorRetryButton extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorRetryButton({required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: IconButton(
        icon: const Icon(Icons.refresh_rounded, color: AppColors.brand800),
        onPressed: onRetry,
      ),
    );
  }
}

/// تنبيه سطري داخل النموذج — يحلّ محلّ حقل لا يمكن عرضه
/// (لم يُختر مصنع بعد، أو المصنع بلا أنواع خرسانة).
class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.icon,
    required this.text,
    this.isError = false,
  });

  final IconData icon;
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final fg = isError ? AppColors.brand800 : AppColors.ink300;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isError ? AppColors.surfaceSoftPink : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? AppColors.borderError : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: fg, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// تقدير التكلفة قبل الإرسال: سعر المصنع للمتر المكعب × الكمية.
class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard({
    required this.unitPrice,
    required this.quantity,
    required this.total,
    required this.transportMethod,
    required this.needPump,
    required this.floorNumber,
    required this.cementType,
    required this.aggregateSize,
    required this.admixture,
  });

  final double unitPrice;
  final double? quantity;
  final double? total;
  final TransportMethod transportMethod;
  final bool needPump;
  final int? floorNumber;
  final CementType cementType;
  final AggregateSize aggregateSize;
  final Admixture admixture;

  @override
  Widget build(BuildContext context) {
    final qty = quantity;
    final sum = total;
    final trips = SanaaConcreteGuide.estimateMixerTrips(
      quantity: qty,
      transportMethod: transportMethod,
    );
    final customSpecs = SanaaConcreteGuide.customMixHighlights(
      cement: cementType,
      aggregate: aggregateSize,
      admixture: admixture,
    );
    final pumpLumpSum = SanaaConcreteGuide.requiresPumpLumpSumNotice(
      needPump: needPump,
      quantity: qty,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long_rounded,
                  size: 18, color: AppColors.brand800),
              SizedBox(width: 8),
              Text(
                'ملخص وتفصيل التكلفة',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _row(
            'سعر المتر الأساسي',
            AppFormat.money(unitPrice),
          ),
          const SizedBox(height: 6),
          _row('الكمية المطلوبة',
              qty != null ? AppFormat.cubicMetres(qty) : '—'),
          const SizedBox(height: 6),
          _row(
            'التوريد والنقل',
            transportMethod == TransportMethod.factoryTransport
                ? (trips > 0
                    ? 'شاحنات المصنع (نحو $trips رحلات)'
                    : 'شاحنات المصنع')
                : 'نقل ذاتي (استلام من المحطة)',
          ),
          const SizedBox(height: 6),
          _row(
            'خدمة المضخة',
            needPump
                ? (floorNumber != null
                    ? 'مطلوبة (الدور $floorNumber)'
                    : 'مطلوبة')
                : 'صب مباشر بدون مضخة',
          ),
          if (customSpecs.isNotEmpty) ...[
            const SizedBox(height: 6),
            _row('مواصفات مخصصة', customSpecs.join(' + ')),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.borderAccent),
          ),
          if (sum != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'الإجمالي التقديري للخرسانة',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink900,
                  ),
                ),
                Text(
                  AppFormat.money(sum),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brand800,
                  ),
                ),
              ],
            )
          else
            const Text(
              'أدخل الكمية (م³) ليُحسب الإجمالي',
              style: TextStyle(fontSize: 12, color: AppColors.ink500),
            ),
          if (pumpLumpSum) ...[
            const SizedBox(height: 8),
            const Text(
              'تنبيه: الكمية أقل من 25 م³ — تُحتسب مقطوعية فتح المضخة (فتحة البمب) عند اعتماد المصنع للسعر النهائي.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.brand800,
                height: 1.4,
              ),
            ),
          ],
          if (customSpecs.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'طلبك يتضمن مواصفات خاصة؛ سيقوم المصنع بمراجعة التكلفة واعتماد السعر النهائي لك.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.ink700,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 6),
          const Text(
            'تقدير مبني على سعر المصنع الأساسي. يعتمد المصنع السعر النهائي بعد مراجعة الطلب والموقع.',
            style:
                TextStyle(fontSize: 12, color: AppColors.ink500, height: 1.5),
          ),
        ],
      ),
    );
  }

  static Widget _row(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.ink700),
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

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.ink700,
        ),
      ),
    );
  }
}

class _CustomTextField extends StatelessWidget {
  const _CustomTextField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.onChanged,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        maxLines: maxLines,
        onChanged: onChanged,
        inputFormatters: [ArabicNumberInputFormatter()],
        style: const TextStyle(fontSize: 14, color: AppColors.ink900),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 12, color: AppColors.ink200),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

class _CustomDropdown<T> extends StatelessWidget {
  const _CustomDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint,
              style: const TextStyle(fontSize: 12, color: AppColors.ink200)),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.ink300),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _OrderConfirmationSheet extends StatelessWidget {
  final OrderDraft draft;

  const _OrderConfirmationSheet({required this.draft});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.assignment_turned_in_outlined,
                  color: AppColors.brand800, size: 24),
              SizedBox(width: 8),
              Text(
                'مراجعة وتأكيد طلب التوريد',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _infoRow('المصنع', draft.factoryName ?? '-'),
                  _infoRow('نوع الخرسانة', draft.concreteTypeName ?? '-'),
                  _infoRow('نوع الإسمنت', draft.cementType.arabicLabel),
                  _infoRow('مقاس الكري', draft.aggregateSize.arabicLabel),
                  _infoRow('الإضافات الكيميائية', draft.admixture.arabicLabel),
                  _infoRow(
                      'الكمية المطلوبة',
                      draft.quantity != null
                          ? AppFormat.cubicMetres(draft.quantity!)
                          : '-'),
                  _infoRow('نوع الصبة', draft.slabType.arabicLabel),
                  _infoRow('وسيلة النقل', draft.transportMethod.arabicLabel),
                  _infoRow(
                      'المضخة',
                      draft.needPump
                          ? (draft.floorNumber != null
                              ? 'نعم (الدور ${draft.floorNumber})'
                              : 'نعم')
                          : 'صب مباشر / بدون مضخة'),
                  if (draft.supervisorName != null &&
                      draft.supervisorName!.isNotEmpty)
                    _infoRow('مشرف الموقع', draft.supervisorName!),
                  if (draft.supervisorPhone != null &&
                      draft.supervisorPhone!.isNotEmpty)
                    _infoRow('هاتف المشرف', draft.supervisorPhone!),
                  if (draft.pouringDate != null)
                    _infoRow('تاريخ الصب', AppFormat.date(draft.pouringDate!)),
                  if (draft.estimatedTotal != null) ...[
                    const Divider(height: 16),
                    _infoRow(
                      'التكلفة التقديرية',
                      AppFormat.money(draft.estimatedTotal!),
                      isBold: true,
                      color: AppColors.brand800,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand800,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('تأكيد وإرسال الطلب',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('متابعة التعديل',
                style: TextStyle(color: AppColors.ink500)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value,
      {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.ink700, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: color ?? AppColors.ink900,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
