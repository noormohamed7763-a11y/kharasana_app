import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/client_statement_provider.dart';

class ClientStatementScreen extends ConsumerWidget {
  const ClientStatementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('كشف الحساب المالي')),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const ErrorStateView(message: 'تعذر جلب بيانات الجلسة'),
        data: (user) {
          final statementAsync = ref.watch(clientStatementProvider(user.userId!));

          return statementAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, __) => ErrorStateView(
              message: 'تعذر جلب كشف الحساب',
              onRetry: () => ref.invalidate(clientStatementProvider(user.userId!)),
            ),
            data: (statement) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // ملخص الحساب
                  _buildSummaryCard(statement),
                  const SizedBox(height: 16),
                  // العمليات
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: statement.ledgerItems.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = statement.ledgerItems[index];
                      return ListTile(
                        title: Text(item.description, style: AppTextStyles.bodyMedium),
                        subtitle: Text(item.date.toString().substring(0, 10), style: AppTextStyles.caption),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${item.debit > 0 ? '+' : ''}${item.debit > 0 ? item.debit : -item.credit} ${AppConstants.currencySymbol}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: item.debit > 0 ? AppColors.error : AppColors.success,
                              ),
                            ),
                            Text('الرصيد: ${item.runningBalance} ${AppConstants.currencySymbol}', style: AppTextStyles.caption),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(dynamic statement) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text('الرصيد الحالي', style: TextStyle(color: Colors.white70)),
          Text('${statement.balance} ${AppConstants.currencySymbol}',
               style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('إجمالي الطلبات', '${statement.totalAmount}'),
              _buildSummaryItem('إجمالي المسدد', '${statement.totalPaid}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text('$value ${AppConstants.currencySymbol}',
             style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
