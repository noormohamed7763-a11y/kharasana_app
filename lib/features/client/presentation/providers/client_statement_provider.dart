import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/models/client_statement_dto.dart';
import '../../../../core/utils/result.dart';

final clientStatementProvider = FutureProvider.autoDispose
    .family<ClientStatementDto, int>((ref, userId) async {
  final repository = ref.watch(ordersRepositoryProvider);
  final result = await repository.getClientStatement(userId);

  return switch (result) {
    Success(data: final statement) => statement,
    Error(failure: final failure) => throw failure,
  };
});
