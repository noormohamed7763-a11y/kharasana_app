import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/pending_action_dto.dart';

class PendingActionsDataSource {
  PendingActionsDataSource([Box? box]) : _box = box;

  final Box? _box;

  Box get _effectiveBox => _box ?? Hive.box('pending_actions');

  Future<void> addPendingAction(PendingActionDto action) async {
    final actions = await getPendingActions();
    actions.add(action);
    await _effectiveBox.put('actions_list', actions.map((a) => jsonEncode(a.toJson())).toList());
  }

  Future<List<PendingActionDto>> getPendingActions() async {
    final data = _effectiveBox.get('actions_list') as List<dynamic>?;
    if (data == null) return [];
    return data.map((json) => PendingActionDto.fromJson(jsonDecode(json))).toList();
  }

  Future<void> removePendingAction(String id) async {
    final actions = await getPendingActions();
    actions.removeWhere((a) => a.id == id);
    await _effectiveBox.put('actions_list', actions.map((a) => jsonEncode(a.toJson())).toList());
  }

  Future<void> updatePendingAction(PendingActionDto updatedAction) async {
    final actions = await getPendingActions();
    final index = actions.indexWhere((action) => action.id == updatedAction.id);
    if (index < 0) return;
    actions[index] = updatedAction;
    await _effectiveBox.put('actions_list', actions.map((action) => jsonEncode(action.toJson())).toList());
  }
}
