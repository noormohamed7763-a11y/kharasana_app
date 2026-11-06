import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/pending_action_dto.dart';

class PendingActionsDataSource {
  PendingActionsDataSource([Box? box]) : _box = box;

  final Box? _box;

  Box get _effectiveBox => _box ?? Hive.box('pending_actions');

  Future<void> addPendingAction(PendingActionDto action) async {
    await _effectiveBox.put(action.id, jsonEncode(action.toJson()));
  }

  Future<List<PendingActionDto>> getPendingActions() async {
    // ترحيل تلقائي من النمط القديم 'actions_list' لضمان عدم ضياع أي عمليات معلقة سابقة
    final legacyList = _effectiveBox.get('actions_list') as List<dynamic>?;
    if (legacyList != null && legacyList.isNotEmpty) {
      for (final raw in legacyList) {
        try {
          final item = PendingActionDto.fromJson(
            jsonDecode(raw as String) as Map<String, dynamic>,
          );
          await _effectiveBox.put(item.id, jsonEncode(item.toJson()));
        } catch (_) {}
      }
      await _effectiveBox.delete('actions_list');
    }

    final actions = <PendingActionDto>[];
    for (final key in _effectiveBox.keys) {
      if (key == 'actions_list') continue;
      final raw = _effectiveBox.get(key);
      if (raw is String) {
        try {
          actions.add(
            PendingActionDto.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            ),
          );
        } catch (_) {}
      }
    }
    return actions;
  }

  Future<void> removePendingAction(String id) async {
    await _effectiveBox.delete(id);
  }

  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    await _effectiveBox.put(updatedAction.id, jsonEncode(updatedAction.toJson()));
  }
}
