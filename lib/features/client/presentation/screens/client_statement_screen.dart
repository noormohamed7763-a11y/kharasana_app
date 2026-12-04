import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/error_state.dart';
import '../../data/models/client_statement_dto.dart';
import '../providers/client_statement_provider.dart';

class ClientStatementScreen extends ConsumerWidget {
  const ClientStatementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف الحساب المالي'),
        actions: [
          sessionAsync.maybeWhen(
            data: (user) {
              final userId = user.userId;
              if (userId == null) return const SizedBox.shrink();
              final statement =
                  ref.watch(clientStatementProvider(userId)).valueOrNull;
              if (statement == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'مشاركة ملخص كشف الحساب',
                onPressed: () => _shareStatementOnWhatsApp(statement),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => ErrorStateView(
          message: 'تعذر جلب بيانات الجلسة',
          onRetry: () => ref.invalidate(sessionUserProvider),
        ),
        data: (user) {
          final userId = user.userId;
          if (userId == null) {
            return const ErrorStateView(
                message: 'تعذر التحقق من هوية المستخدم');
          }
          final statementAsync = ref.watch(clientStatementProvider(userId));

          return statementAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, __) => ErrorStateView(
              message: 'تعذر جلب كشف الحساب',
              onRetry: () => ref.invalidate(clientStatementProvider(userId)),
            ),
            data: (statement) => RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(clientStatementProvider(userId));
                await ref.read(clientStatementProvider(userId).future);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ملخص الحساب
                    _buildSummaryCard(statement),
                    const SizedBox(height: AppSpacing.lg),

                    // عنوان قسم العمليات
                    Text(
                      'سجل العمليات المالية (${statement.ledgerItems.length})',
                      style: AppTextStyles.h3,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    if (statement.ledgerItems.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Text('لا توجد عمليات مسجلة حتى الآن'),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: statement.ledgerItems.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (context, index) {
                          final item = statement.ledgerItems[index];
                          final isDebit = item.debit > 0;
                          final amount = isDebit ? item.debit : item.credit;

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            title: Text(
                              item.description,
                              style: AppTextStyles.bodyMedium,
                            ),
                            subtitle: Text(
                              AppFormat.date(item.date),
                              style: AppTextStyles.caption,
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isDebit ? '+' : '-'}${AppFormat.money(amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDebit
                                        ? AppColors.error
                                        : AppColors.success,
                                  ),
                                ),
                                Text(
                                  'الرصيد: ${AppFormat.money(item.runningBalance)}',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(ClientStatementDto statement) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          const Text(
            'الرصيد المستحق',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppFormat.money(statement.balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _buildSummaryItem(
                    'إجمالي الطلبات', AppFormat.money(statement.totalAmount)),
              ),
              Expanded(
                child: _buildSummaryItem(
                    'إجمالي المسدد', AppFormat.money(statement.totalPaid)),
              ),
              Expanded(
                child: _buildSummaryItem(
                    'الطلبات المنجزة', '${statement.totalOrders} طلب'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String formattedValue) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          formattedValue,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Future<void> _shareStatementOnWhatsApp(ClientStatementDto statement) async {
    final buffer = StringBuffer();
    buffer.writeln('📊 ملخص كشف الحساب المالي');
    buffer.writeln('👤 العميل: ${statement.clientName}');
    buffer.writeln('💰 الرصيد الحالي: ${AppFormat.money(statement.balance)}');
    buffer.writeln(
        '📦 إجمالي الطلبات: ${AppFormat.money(statement.totalAmount)}');
    buffer.writeln('💳 إجمالي المسدد: ${AppFormat.money(statement.totalPaid)}');
    buffer.writeln('🔢 عدد الطلبات: ${statement.totalOrders}');
    buffer.writeln('📅 التاريخ: ${AppFormat.date(statement.statementDate)}');

    final text = Uri.encodeComponent(buffer.toString());
    final uri = Uri.parse('https://wa.me/?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
