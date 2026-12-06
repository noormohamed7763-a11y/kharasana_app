import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/api_enums.dart';

/// ويدجت تتبع مراحل الطلب بشكل احترافي مع خطوط واصلة وأيقونات واضحة
class OrderTimelineWidget extends StatelessWidget {
  final OrderStatus currentStatus;

  const OrderTimelineWidget({super.key, required this.currentStatus});

  @override
  Widget build(BuildContext context) {
    // حالة خاصة: الطلب مرفوض أو ملغي أو مرفوض من العميل أو منتهي صلاحية العرض
    if (currentStatus == OrderStatus.rejected ||
        currentStatus == OrderStatus.cancelled ||
        currentStatus == OrderStatus.clientRejectedQuote ||
        currentStatus == OrderStatus.quoteExpired) {
      final isCancelled = currentStatus == OrderStatus.cancelled;
      final isClientRejected = currentStatus == OrderStatus.clientRejectedQuote;
      final isExpired = currentStatus == OrderStatus.quoteExpired;
      final title = isCancelled
          ? 'تم إلغاء هذا الطلب'
          : isClientRejected
              ? 'تم رفض عرض السعر وإغلاق الطلب'
              : isExpired
                  ? 'انتهت صلاحية عرض السعر'
                  : 'تم رفض هذا الطلب';
      final subtitle = isCancelled
          ? 'قام العميل أو الإدارة بإلغاء الطلب.'
          : isClientRejected
              ? 'أُغلق الطلب لرفض السعر؛ ويمكن للمصنع إعادة فتحه بعرض جديد في حال الاتفاق.'
              : isExpired
                  ? 'تواصل مع المصنع لإعادة فتح الطلب بعرض سعر محدث.'
                  : 'تعذر قبول الطلب من قبل المصنع أو الإدارة.';
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.borderError),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCancelled
                    ? Icons.cancel_outlined
                    : isExpired
                        ? Icons.timer_off_outlined
                        : Icons.highlight_off_rounded,
                color: AppColors.error,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.ink700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // المراحل الخمس المتتالية لطلب الخرسانة
    final stages = [
      _TimelineStage(
        title: 'الإنشاء',
        subtitle: 'طلب جديد',
        icon: Icons.assignment_outlined,
        isCompleted: true, // دائما مكتمل إذا كان الطلب موجوداً
        isActive: currentStatus == OrderStatus.newOrder,
      ),
      _TimelineStage(
        title: 'المراجعة',
        subtitle: 'الموافقة',
        icon: Icons.fact_check_outlined,
        isCompleted: currentStatus == OrderStatus.approved ||
            currentStatus == OrderStatus.scheduled ||
            currentStatus == OrderStatus.onTheWay ||
            currentStatus == OrderStatus.delivered ||
            currentStatus == OrderStatus.closed,
        isActive: currentStatus == OrderStatus.pending ||
            currentStatus == OrderStatus.awaitingFactoryQuote ||
            currentStatus == OrderStatus.awaitingClientApproval ||
            currentStatus == OrderStatus.approved,
      ),
      _TimelineStage(
        title: 'الجدولة',
        subtitle: 'مجدول',
        icon: Icons.calendar_month_outlined,
        isCompleted: currentStatus == OrderStatus.scheduled ||
            currentStatus == OrderStatus.onTheWay ||
            currentStatus == OrderStatus.delivered ||
            currentStatus == OrderStatus.closed,
        isActive: currentStatus == OrderStatus.scheduled,
      ),
      _TimelineStage(
        title: 'الشحن',
        subtitle: 'في الطريق',
        icon: Icons.local_shipping_outlined,
        isCompleted: currentStatus == OrderStatus.delivered ||
            currentStatus == OrderStatus.closed,
        isActive: currentStatus == OrderStatus.onTheWay,
      ),
      _TimelineStage(
        title: 'التسليم',
        subtitle: 'مكتمل',
        icon: Icons.check_circle_outline_rounded,
        isCompleted: currentStatus == OrderStatus.delivered ||
            currentStatus == OrderStatus.closed,
        isActive: currentStatus == OrderStatus.delivered ||
            currentStatus == OrderStatus.closed,
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stages.length * 2 - 1, (index) {
          if (index.isOdd) {
            // خط واصل بين نقطتين
            final stageIndex = index ~/ 2;
            final isPrevCompleted = stages[stageIndex].isCompleted;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                height: 3,
                decoration: BoxDecoration(
                  color: isPrevCompleted
                      ? AppColors.brand700
                      : AppColors.borderWarm,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }

          // أيقونة المرحلة وعنوانها
          final stage = stages[index ~/ 2];
          return _StageNode(stage: stage);
        }),
      ),
    );
  }
}

class _TimelineStage {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;

  const _TimelineStage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isCompleted,
    required this.isActive,
  });
}

class _StageNode extends StatelessWidget {
  const _StageNode({required this.stage});
  final _TimelineStage stage;

  @override
  Widget build(BuildContext context) {
    final color = stage.isActive
        ? AppColors.brand800
        : stage.isCompleted
            ? AppColors.success
            : AppColors.ink300;

    final bgColor = stage.isActive
        ? AppColors.brand50
        : stage.isCompleted
            ? AppColors.successBg
            : AppColors.surfaceSunken;

    final borderColor = stage.isActive
        ? AppColors.brand700
        : stage.isCompleted
            ? AppColors.successBorder
            : AppColors.border;

    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(
                  color: borderColor, width: stage.isActive ? 2 : 1.5),
            ),
            child: Icon(
              stage.isCompleted && !stage.isActive
                  ? Icons.check_rounded
                  : stage.icon,
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stage.title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: stage.isActive ? FontWeight.bold : FontWeight.w600,
              color: stage.isActive ? AppColors.brand800 : AppColors.ink900,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            stage.subtitle,
            style: TextStyle(
              fontSize: 9,
              color: stage.isActive ? AppColors.brand700 : AppColors.ink500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
