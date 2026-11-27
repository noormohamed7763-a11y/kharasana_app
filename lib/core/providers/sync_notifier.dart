import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/sync_service.dart';
import 'connectivity_provider.dart';

class SyncNotifier extends Notifier<void> {
  @override
  void build() {
    ref.listen(connectivityProvider, (previous, next) {
      final wasConnected =
          previous?.valueOrNull?.any((e) => e != ConnectivityResult.none) ??
              false;
      final isConnected =
          next.valueOrNull?.any((e) => e != ConnectivityResult.none) ?? false;

      // Trigger sync ONLY when transitioning from disconnected to connected
      if (!wasConnected && isConnected) {
        ref.read(syncServiceProvider).sync();
      }
    });
  }
}

final syncNotifierProvider =
    NotifierProvider<SyncNotifier, void>(() => SyncNotifier());
