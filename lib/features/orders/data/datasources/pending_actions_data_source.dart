import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/pending_action_dto.dart';

class PendingActionsDataSource {
  PendingActionsDataSource([Box? box]) : _box = box;

  final Box? _box;

  Box get _effectiveBox => _box ?? Hive.box('pending_actions');

  Future<void> addPendingAction(PendingActionDto action) async {
    await _effectiveBox.put(action.id, jsonEncode(action.toJson()));
  }

  Future<List<PendingActionDto>> getPendingActions() async {
    // ترحيل تلقائي من النمط القديم 'actions_list'
    final legacyList = _effectiveBox.get('actions_list') as List<dynamic>?;
    if (legacyList != null && legacyList.isNotEmpty) {
      for (final raw in legacyList) {
        try {
          final item = PendingActionDto.fromJson(
            jsonDecode(raw as String) as Map<String, dynamic>,
          );
          await _effectiveBox.put(item.id, jsonEncode(item.toJson()));
        } catch (e) {
          // بدلاً من الحذف الصامت، نحفظ سجلاً تالفاً محظوراً
          final corruptId =
              'corrupt_legacy_${DateTime.now().millisecondsSinceEpoch}';
          final blocked = PendingActionDto(
            id: corruptId,
            actionType: 'unknown',
            payload: {'raw': raw?.toString() ?? ''},
            createdAt: DateTime.now(),
            failureMessage:
                'سجل تالف تم اكتشافه أثناء ترحيل actions_list القديم',
            isBlocked: true,
          );
          await _effectiveBox.put(corruptId, jsonEncode(blocked.toJson()));
        }
      }
      await _effectiveBox.delete('actions_list');
    }

    final actions = <PendingActionDto>[];
    for (final key in _effectiveBox.keys) {
      if (key == 'actions_list') continue;
      final raw = _effectiveBox.get(key);
      if (raw is String) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          actions.add(PendingActionDto.fromJson(map));
        } catch (e) {
          AppLogger.warning(
            'PendingActionsDataSource',
            'تم رصد سجل تالف للمفتاح $key: $e',
          );
          // لا نحذف بصمت؛ ننقله إلى blocked
          final blocked = PendingActionDto(
            id: key.toString(),
            actionType: 'unknown',
            payload: {},
            createdAt: DateTime.now(),
            failureMessage: 'سجل تالف غير قابل للتحليل: $e',
            isBlocked: true,
          );
          await _effectiveBox.put(key, jsonEncode(blocked.toJson()));
          actions.add(blocked);
        }
      }
    }
    return actions;
  }

  Future<void> removePendingAction(String id) async {
    await _effectiveBox.delete(id);
  }

  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    await _effectiveBox.put(
      updatedAction.id,
      jsonEncode(updatedAction.toJson()),
    );
  }
}
