import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/yemeni_contact_helper.dart';
import '../../../../core/widgets/error_state.dart';
import '../../data/models/factory_dto.dart';

/// تفاصيل مصنع واحد للعميل: الشعار، معلومات الاتصال، وزر إنشاء طلب.
///
/// مساران للوصول:
/// 1. من بطاقة القائمة عبر `extra` — الـ [FactoryDto] جاهز، فيُعرض فوراً
///    بلا إعادة جلب (القائمة تحمل كل الحقول، فطلب آخر مضيعة بلا داعٍ).
/// 2. فتح المسار مباشرةً بـ `:id` (استعادة الحالة أو deep link) حيث لا
///    يتوفّر `extra` — يُجلب المصنع من الخادم حسب المعرّف عبر
///    [factoryByIdProvider].
class FactoryDetailsScreen extends ConsumerWidget {
  const FactoryDetailsScreen({super.key, this.factory, this.factoryId});

  final FactoryDto? factory;

  /// معرّف المصنع عند الفتح المباشر للمسار دون كائن جاهز.
  final int? factoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          factory?.factoryName ?? 'تفاصيل المصنع',
          style: const TextStyle(
            color: AppColors.brand700,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _buildBody(context, ref),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref) {
    final known = factory;
    if (known != null) return _FactoryBody(factory: known);

    final id = factoryId;
    if (id == null) {
      return const Center(
        child: Text(
          'بيانات المصنع غير متاحة',
          style: TextStyle(color: AppColors.ink500),
        ),
      );
    }

    final factoryAsync = ref.watch(factoryByIdProvider(id));
    return factoryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => ErrorStateView(
        message: failureMessage(error),
        onRetry: () => ref.invalidate(factoryByIdProvider(id)),
      ),
      data: (factory) => _FactoryBody(factory: factory),
    );
  }
}

/// محتوى الصفحة لمصنف معلوم — يُرسم فور توفّر الكيان (جاهزاً أو جُلِب).
class _FactoryBody extends StatelessWidget {
  const _FactoryBody({required this.factory});

  final FactoryDto factory;

  Future<void> _launch(BuildContext context, Uri uri) =>
      YemeniContactHelper.launchExternalUri(context, uri);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ١) الشعار
          Center(child: _logoHero()),
          const SizedBox(height: 18),

          // ٢) الاسم وحالة النشاط
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  factory.factoryName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: factory.isActive
                    ? AppColors.successBg
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                factory.isActive ? 'مصنع نشط' : 'غير نشط',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color:
                      factory.isActive ? AppColors.success : AppColors.ink500,
                ),
              ),
            ),
          ),
          if (factory.ownerName != null && factory.ownerName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'المالك',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.ink500),
            ),
            const SizedBox(height: 2),
            Text(
              factory.ownerName!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.ink900,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // شريط التواصل السريع (واتساب / اتصال / الموقع على الخريطة)
          if ((factory.whatsApp != null &&
                  factory.whatsApp!.trim().isNotEmpty) ||
              (factory.phone != null && factory.phone!.trim().isNotEmpty) ||
              (factory.latitude != null && factory.longitude != null)) ...[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                if (factory.whatsApp != null &&
                    factory.whatsApp!.trim().isNotEmpty)
                  FilledButton.icon(
                    onPressed: () {
                      final uri = YemeniContactHelper.buildWhatsAppUri(
                        factory.whatsApp!,
                        message:
                            'السلام عليكم ${factory.factoryName}، أود الاستفسار عن طلب خرسانة جاهزة عبر تطبيق خرسانة.',
                      );
                      if (uri != null) _launch(context, uri);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF128C7E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text(
                      'واتساب المصنع',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                if (factory.phone != null && factory.phone!.trim().isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () {
                      final uri =
                          YemeniContactHelper.buildTelUri(factory.phone!);
                      if (uri != null) _launch(context, uri);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.phone_outlined, size: 18),
                    label: const Text(
                      'اتصال',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                if (factory.latitude != null && factory.longitude != null)
                  OutlinedButton.icon(
                    onPressed: () => _launch(
                      context,
                      YemeniContactHelper.buildGoogleMapsUri(
                        factory.latitude!,
                        factory.longitude!,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink700,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text(
                      'الموقع',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],

          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 18),

          // ٣) معلومات الاتصال والموقع
          if (factory.phone != null && factory.phone!.isNotEmpty)
            _InfoTile(
              icon: Icons.phone_outlined,
              iconColor: AppColors.success,
              label: 'رقم الموبايل',
              value: factory.phone!,
              onTap: () {
                final uri = YemeniContactHelper.buildTelUri(factory.phone!);
                if (uri != null) _launch(context, uri);
              },
            ),
          if (factory.whatsApp != null && factory.whatsApp!.isNotEmpty)
            _InfoTile(
              icon: Icons.chat_rounded,
              iconColor: const Color(0xFF128C7E),
              label: 'واتساب',
              value: factory.whatsApp!,
              onTap: () {
                final uri = YemeniContactHelper.buildWhatsAppUri(
                  factory.whatsApp!,
                  message:
                      'السلام عليكم ${factory.factoryName}، أود الاستفسار عن طلب خرسانة جاهزة عبر تطبيق خرسانة.',
                );
                if (uri != null) _launch(context, uri);
              },
            ),
          if (factory.email != null && factory.email!.isNotEmpty)
            _InfoTile(
              icon: Icons.mail_outline_rounded,
              iconColor: AppColors.info,
              label: 'البريد الإلكتروني',
              value: factory.email!,
              onTap: () => _launch(
                context,
                Uri(scheme: 'mailto', path: factory.email),
              ),
            ),
          if (factory.area != null && factory.area!.isNotEmpty)
            _InfoTile(
              icon: Icons.location_on_outlined,
              iconColor: AppColors.brand500,
              label: 'المنطقة',
              value: factory.area!,
            ),
          if (factory.address != null && factory.address!.isNotEmpty)
            _InfoTile(
              icon: Icons.map_outlined,
              iconColor: AppColors.brand500,
              label: 'العنوان',
              value: factory.address!,
            ),
          const SizedBox(height: 26),

          // ٤) زر إنشاء طلب من هذا المصنع
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => context.push(
                '${AppRoutes.clientOrderCreate}?factoryId=${factory.factoryId}',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_road_rounded, size: 20),
              label: const Text(
                'اطلب خرسانة الآن',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// شعار المصنع بحجم كبير، مع سقوط احتياطي على أيقونة المصنع.
  Widget _logoHero() {
    final logo = factory.logo;
    return Container(
      width: 140,
      height: 140,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: (logo == null || logo.isEmpty)
          ? _logoHeroFallback()
          : CachedNetworkImage(
              imageUrl: logo,
              fit: BoxFit.cover,
              placeholder: (_, __) => _logoHeroFallback(),
              errorWidget: (_, __, ___) => _logoHeroFallback(),
            ),
    );
  }

  Widget _logoHeroFallback() => Container(
        color: AppColors.surfaceSunken,
        alignment: Alignment.center,
        child: const Icon(
          Icons.factory_rounded,
          color: AppColors.brand800,
          size: 64,
        ),
      );
}

/// صفّ معلومة: أيقونة، عنوان، قيمة، ولمسة اختيارية.
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.ink500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink900,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(14),
                child: content,
              ),
            ),
    );
  }
}
