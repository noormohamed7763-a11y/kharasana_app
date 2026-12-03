import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/app_format.dart';
import '../../data/models/order_details_dto.dart';

/// يعرض سند طلب الخرسانة الجاهزة الرسمي المعتمد في السوق اليمني
class OfficialBondDialog extends StatelessWidget {
  const OfficialBondDialog({super.key, required this.order});

  final OrderDetailsDto order;

  static void show(BuildContext context, OrderDetailsDto order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OfficialBondDialog(order: order),
    );
  }

  Future<void> _shareOnWhatsApp() async {
    final buffer = StringBuffer();
    buffer.writeln('📋 *سند طلب خرسانة جاهزة*');
    buffer.writeln('--------------------------------');
    buffer.writeln('رقم الطلب: #${order.orderNumber}');
    buffer.writeln('المصنع: ${order.factoryName}');
    if (order.pouringDate != null) {
      buffer.writeln('تاريخ الصب: ${AppFormat.date(order.pouringDate!)}');
    }
    buffer.writeln('');
    buffer.writeln('1️⃣ *بيانات العميل والموقع:*');
    buffer.writeln('• العميل: ${order.projectOwnerName ?? order.clientName}');
    if (order.clientPhone != null) {
      buffer.writeln('• هاتف: ${order.clientPhone}');
    }
    if (order.projectName != null) {
      buffer.writeln('• المشروع: ${order.projectName}');
    }
    if (order.siteArea != null) buffer.writeln('• العنوان: ${order.siteArea}');
    if (order.siteDescription != null) {
      buffer.writeln('• وصف الموقع: ${order.siteDescription}');
    }
    if (order.supervisorName != null) {
      buffer.writeln(
          '• المشرف: ${order.supervisorName} (${order.supervisorPhone ?? ""})');
    }
    buffer.writeln('');
    buffer.writeln('2️⃣ *المواصفات الفنية للخلطة:*');
    buffer.writeln(
        '• الصنف والقوة: ${order.concreteTypeName} (${order.concreteStrength > 0 ? "قوة ${order.concreteStrength} كجم/سم²" : ""})');
    buffer.writeln('• نوع الإسمنت: ${order.cementType.arabicLabel}');
    buffer.writeln('• مقاس الكري (الحجر): ${order.aggregateSize.arabicLabel}');
    buffer.writeln('• الإضافات: ${order.admixture.arabicLabel}');
    buffer.writeln('• نوع الصبة: ${order.slabType.arabicLabel}');
    buffer.writeln('');
    buffer.writeln('3️⃣ *الكمية والمواعيد:*');
    buffer.writeln(
        '• الكمية الإجمالية: ${AppFormat.cubicMetres(order.quantity)}');
    buffer.writeln(
        '• نوع التوريد: ${order.needPump ? "مضخة (بمب) - دور ${order.floorNumber ?? 0}" : "صب مباشر"}');
    buffer.writeln('• وسيلة النقل: ${order.transportMethod.arabicLabel}');
    buffer.writeln('');
    buffer.writeln('4️⃣ *الحساب المالي:*');
    if (order.unitPrice != null) {
      buffer.writeln('• سعر المتر: ${AppFormat.money(order.unitPrice!)}');
    }
    if (order.netAmount != null) {
      buffer.writeln('• الإجمالي: ${AppFormat.money(order.netAmount!)}');
    }
    buffer.writeln('• المدفوع: ${AppFormat.money(order.paidAmount)}');
    buffer.writeln('• المتبقي: ${AppFormat.money(order.remainingAmount)}');
    buffer.writeln('');
    buffer.writeln('5️⃣ *شروط التوريد الهامة:*');
    buffer.writeln('• أقصى مدة تفريغ للخلاطة 45 دقيقة.');
    buffer.writeln('• يمنع إضافة الماء للخرسانة قطعياً في الموقع.');
    buffer.writeln('• فحص المكعبات وفق المعايير المعتمدة.');

    final text = Uri.encodeComponent(buffer.toString());
    final uri = Uri.parse('https://wa.me/?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.ink200,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'إغلاق',
                ),
                const Column(
                  children: [
                    Text(
                      'سند طلب خرسانة جاهزة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.brand900,
                      ),
                    ),
                    Text(
                      'النموذج الرسمي المعتمد في اليمن',
                      style: TextStyle(fontSize: 11, color: AppColors.ink500),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: _shareOnWhatsApp,
                  icon: const Icon(Icons.share_outlined,
                      color: AppColors.brand800),
                  tooltip: 'مشاركة السند',
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Scrollable Bond Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.borderDark, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Info Row
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('رقم الطلب: #${order.orderNumber}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(
                            order.pouringDate != null
                                ? 'التاريخ: ${AppFormat.date(order.pouringDate!)}'
                                : 'التاريخ: —',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.ink700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Section 1
                    _BondSection(
                      title: '1. بيانات العميل والموقع',
                      icon: Icons.person_outline_rounded,
                      rows: [
                        _BondRow('اسم العميل / المالك',
                            order.projectOwnerName ?? order.clientName),
                        _BondRow('رقم الهاتف', order.clientPhone ?? '—'),
                        _BondRow('اسم المشروع', order.projectName ?? '—'),
                        _BondRow(
                            'موقع الصب (العنوان)',
                            [
                              if (order.siteArea != null) order.siteArea!,
                              if (order.siteDescription != null)
                                order.siteDescription!,
                              if (order.landmarks != null)
                                'معالم: ${order.landmarks}',
                            ].join(' - ')),
                        _BondRow('المشرف المسؤول بالموقع',
                            order.supervisorName ?? '—'),
                        _BondRow('هاتف المشرف', order.supervisorPhone ?? '—'),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section 2
                    _BondSection(
                      title: '2. المواصفات الفنية للخلطة الخرسانية',
                      icon: Icons.science_outlined,
                      rows: [
                        _BondRow('المقاومة والصنف',
                            '${order.concreteTypeName}${order.concreteStrength > 0 ? " (قوة ${order.concreteStrength} كجم/سم²)" : ""}'),
                        _BondRow('نوع الإسمنت', order.cementType.arabicLabel),
                        _BondRow('نوع الصبة', order.slabType.arabicLabel),
                        _BondRow('حجم الحجر (الكري)',
                            order.aggregateSize.arabicLabel),
                        _BondRow(
                            'الإضافات الكيميائية', order.admixture.arabicLabel),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section 3
                    _BondSection(
                      title: '3. الكمية والمواعيد والتوريد',
                      icon: Icons.local_shipping_outlined,
                      rows: [
                        _BondRow('الكمية المطلوبة الإجمالية',
                            AppFormat.cubicMetres(order.quantity)),
                        _BondRow(
                            'تاريخ الصب المطلوب',
                            order.pouringDate != null
                                ? AppFormat.date(order.pouringDate!)
                                : '—'),
                        _BondRow(
                            'نوع التوريد',
                            order.needPump
                                ? 'بمب (مضخة خرسانية) - الدور ${order.floorNumber ?? 0}'
                                : 'صب مباشر (مزراب)'),
                        _BondRow(
                            'طريقة النقل', order.transportMethod.arabicLabel),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section 4
                    _BondSection(
                      title: '4. تفاصيل الحساب المالي',
                      icon: Icons.payments_outlined,
                      rows: [
                        _BondRow(
                            'سعر المتر المكعب الواصل',
                            order.unitPrice != null
                                ? AppFormat.money(order.unitPrice!)
                                : 'قيد التسعير'),
                        if (order.totalPrice != null)
                          _BondRow('إجمالي قيمة الخرسانة',
                              AppFormat.money(order.totalPrice!)),
                        if (order.totalDiscountAmount != null &&
                            order.totalDiscountAmount! > 0)
                          _BondRow('الخصم المعتمد',
                              AppFormat.money(order.totalDiscountAmount!)),
                        _BondRow(
                          'إجمالي المبلغ الكلي',
                          order.netAmount != null
                              ? AppFormat.money(order.netAmount!)
                              : (order.totalPrice != null
                                  ? AppFormat.money(order.totalPrice!)
                                  : '—'),
                          isBold: true,
                        ),
                        _BondRow('المبلغ المدفوع (مقدماً)',
                            AppFormat.money(order.paidAmount)),
                        _BondRow(
                          'المبلغ المتبقي',
                          AppFormat.money(order.remainingAmount),
                          isBold: order.remainingAmount > 0,
                          color: order.remainingAmount > 0
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section 5: الشروط والأحكام الرسمية
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.gavel_outlined,
                                  size: 16, color: AppColors.brand800),
                              SizedBox(width: 6),
                              Text(
                                '5. شروط وأحكام التوريد (هام وفق العرف الهندسي اليمني):',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppColors.ink900),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          _ConditionItem(
                            number: '1',
                            title: 'تجهيز الموقع',
                            text:
                                'يلتزم العميل بتجهيز الموقع، وتأمين مسار آمن وخالٍ من العوائق لمرور الخلاطات والمضخة، وتوفير العمالة اللازمة للصب والتسوية.',
                          ),
                          _ConditionItem(
                            number: '2',
                            title: 'فترة الانتظار',
                            text:
                                'يُسمح بالخلاطة في الموقع لمدة أقصاها (45 دقيقة) لتفريغ الشحنة، وأي تأخير إضافي ناتج عن الموقع يتحمل العميل مسؤوليته وما يترتب عليه من تلف الخرسانة.',
                          ),
                          _ConditionItem(
                            number: '3',
                            title: 'إضافة الماء',
                            text:
                                'يُمنع منعاً باتاً إضافة الماء إلى الخرسانة داخل الموقع بدون إذن وإشراف المهندس المسؤول، والشركة غير مسؤولة عن هبوط المقاومة في حال تم إضافة الماء بطلب من العميل.',
                          ),
                          _ConditionItem(
                            number: '4',
                            title: 'الفحص والاختبار',
                            text:
                                'يتم أخذ مكعبات الفحص (الخرسانة) في الموقع وفقاً للمواصفات الهندسية المعتمدة في اليمن.',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // التواقيع والأختام
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.borderDark,
                            style: BorderStyle.solid),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text('توقيع وبصمة المشرف / العميل',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                                SizedBox(height: 36),
                                Text('..................................',
                                    style: TextStyle(color: AppColors.ink300)),
                              ],
                            ),
                          ),
                          Container(
                              width: 1, height: 60, color: AppColors.border),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text('ختم وتوقيع إدارة المبيعات / المصنع',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                                SizedBox(height: 36),
                                Text('..................................',
                                    style: TextStyle(color: AppColors.ink300)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Actions
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _shareOnWhatsApp,
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('مشاركة السند عبر واتساب'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 20),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('إغلاق'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BondSection extends StatelessWidget {
  const _BondSection({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<_BondRow> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.brand800),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.brand900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: rows.map((r) => _buildRow(r)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRow(_BondRow r) {
    if (r.value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.label,
              style: const TextStyle(fontSize: 12, color: AppColors.ink700)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              r.value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: r.isBold ? FontWeight.bold : FontWeight.w600,
                color: r.color ?? AppColors.ink900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BondRow {
  final String label;
  final String value;
  final bool isBold;
  final Color? color;

  _BondRow(this.label, this.value, {this.isBold = false, this.color});
}

class _ConditionItem extends StatelessWidget {
  const _ConditionItem({
    required this.number,
    required this.title,
    required this.text,
  });

  final String number;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$number. ',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand800)),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                    fontSize: 11, color: AppColors.ink900, height: 1.4),
                children: [
                  TextSpan(
                      text: '$title: ',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
