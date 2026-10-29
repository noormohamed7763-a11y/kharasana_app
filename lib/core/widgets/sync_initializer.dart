import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/sync_notifier.dart';

class SyncInitializer extends ConsumerWidget {
  final Widget child;
  const SyncInitializer({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncNotifierProvider); // Initialize the sync listener
    return child;
  }
}
