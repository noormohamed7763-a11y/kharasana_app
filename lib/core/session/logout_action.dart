import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/core_providers.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import 'session_coordinator.dart';

/// تسجيل خروج موحد لكل الشاشات: تأكيد، ثم إنهاء كافة الخدمات والاشتراكات عبر
/// [SessionCoordinator]، ثم العودة لشاشة الدخول.
Future<void> confirmAndLogout(BuildContext context, WidgetRef ref) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('تسجيل الخروج'),
      content: const Text('هل تريد الخروج من حسابك؟'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('خروج'),
        ),
      ],
    ),
  );
  if (leave != true || !context.mounted) return;

  await ref.read(sessionCoordinatorProvider).terminateSession(notifyAuth: true);

  if (!context.mounted) return;
  context.go(AppRoutes.login);
}
