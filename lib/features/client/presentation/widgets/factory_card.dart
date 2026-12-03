import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../factories/data/models/factory_dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/yemeni_contact_helper.dart';

class FactoryCard extends StatelessWidget {
  const FactoryCard({
    super.key,
    required this.factory,
    this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onQuickOrder,
  });

  final FactoryDto factory;
  final VoidCallback? onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onQuickOrder;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Name, Active Badge & Logo
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Factory Info (Name, Owner)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Active status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: factory.isActive
                            ? AppColors.successBg
                            : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        factory.isActive ? 'نشط' : 'غير نشط',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: factory.isActive
                              ? AppColors.success
                              : AppColors.ink500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            factory.factoryName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (factory.whatsApp != null &&
                            factory.whatsApp!.trim().isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'تواصل عبر واتساب',
                            child: InkWell(
                              onTap: () {
                                final uri =
                                    YemeniContactHelper.buildWhatsAppUri(
                                  factory.whatsApp!,
                                  message:
                                      'السلام عليكم ${factory.factoryName}، أود الاستفسار عن طلب خرسانة جاهزة عبر تطبيق خرسانة.',
                                );
                                if (uri != null) {
                                  YemeniContactHelper.launchExternalUri(
                                    context,
                                    uri,
                                    errorMessage:
                                        'تعذر فتح واتساب على هذا الجهاز.',
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF25D366)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFF25D366)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.chat_rounded,
                                      size: 14,
                                      color: Color(0xFF128C7E),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'واتساب',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF128C7E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (factory.ownerName != null &&
                        factory.ownerName!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'المالك: ${factory.ownerName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.ink500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Factory Logo / Icon Container + Favorite Star
              Column(
                children: [
                  _logoBadge(),
                  if (onToggleFavorite != null) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: onToggleFavorite,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          isFavorite
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color:
                              isFavorite ? AppColors.warning : AppColors.ink300,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),

          // Location & Phone
          Row(
            children: [
              if (factory.area != null || factory.address != null) ...[
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.ink300),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    factory.area ?? factory.address ?? '',
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.ink500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (factory.phone != null && factory.phone!.isNotEmpty) ...[
                const SizedBox(width: 12),
                InkWell(
                  onTap: () {
                    final uri = YemeniContactHelper.buildTelUri(factory.phone!);
                    if (uri != null) {
                      YemeniContactHelper.launchExternalUri(context, uri);
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          factory.phone!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),

          // Action buttons: "اطلب الآن" + "عرض التفاصيل"
          Row(
            children: [
              if (onQuickOrder != null && factory.isActive) ...[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: onQuickOrder,
                      icon:
                          const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: const Text(
                        'اطلب الآن',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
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
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'عرض التفاصيل',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_left_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// شارة الشعار: الصورة الحقيقية إن وُجدت، وسقوط احتياطي للأيقونة بغيرها
  /// أو عند فشل التحميل.
  Widget _logoBadge() {
    final logo = factory.logo;
    return Container(
      width: 54,
      height: 54,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: (logo == null || logo.isEmpty)
          ? const _FactoryLogoFallback(size: 54)
          : CachedNetworkImage(
              imageUrl: logo,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              placeholder: (_, __) => const _FactoryLogoFallback(size: 54),
              errorWidget: (_, __, ___) => const _FactoryLogoFallback(size: 54),
            ),
    );
  }
}

/// أيقونة مصنع تُرسم حيث لا يوجد شعار حقيقي (أو أثناء تحميله).
class _FactoryLogoFallback extends StatelessWidget {
  const _FactoryLogoFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.factory_rounded,
        color: AppColors.brand800,
        size: size * 0.52,
      ),
    );
  }
}
