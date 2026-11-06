import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/providers/core_providers.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final int orderId;
  final String? hubUrl;

  const OrderTrackingScreen({super.key, required this.orderId, this.hubUrl});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  GoogleMapController? _mapController;
  String? _connectionError;
  bool _isConnecting = true;

  @override
  void initState() {
    super.initState();
    // بدء الاتصال والاشتراك في تتبع الطلب بمجرد فتح الصفحة
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() async {
    try {
      final notifier = ref.read(clientTrackingServiceProvider.notifier);
      await notifier.connect(widget.hubUrl ?? AppConstants.trackingHubUrl);
      await notifier.joinOrderTracking(widget.orderId);
      if (mounted) setState(() => _isConnecting = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _connectionError =
              'تعذّر الاتصال بموقع الشحنة. تحقق من اتصالك وحاول مجدداً.';
          _isConnecting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    // قطع الاتصال عند مغادرة الصفحة للحفاظ على الموارد
    unawaited(ref.read(clientTrackingServiceProvider.notifier).disconnect());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // مراقبة حالة التتبع (موقع السائق)
    final trackingState = ref.watch(clientTrackingServiceProvider);
    ref.listen(clientTrackingServiceProvider, (previous, next) {
      if (next.driverLatitude == null || next.driverLongitude == null) return;
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(next.driverLatitude!, next.driverLongitude!),
        ),
      );
    });

    final markers =
        trackingState.driverLatitude != null &&
            trackingState.driverLongitude != null
        ? {
            Marker(
              markerId: const MarkerId('driver_marker'),
              position: LatLng(
                trackingState.driverLatitude!,
                trackingState.driverLongitude!,
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              ),
              infoWindow: const InfoWindow(title: 'موقع السائق'),
            ),
          }
        : <Marker>{};

    return Scaffold(
      appBar: AppBar(
        title: Text('تتبع الطلب #${widget.orderId}'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(15.3694, 44.1910),
              zoom: 14,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              final latitude = trackingState.driverLatitude;
              final longitude = trackingState.driverLongitude;
              if (latitude != null && longitude != null) {
                controller.animateCamera(
                  CameraUpdate.newLatLng(LatLng(latitude, longitude)),
                );
              }
            },
            markers: markers,
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            mapType: MapType.normal,
          ),

          if (_connectionError != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Material(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(child: Text(_connectionError!)),
                      TextButton(
                        onPressed: _connect,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // لوحة معلومات في الأسفل
          Positioned(
            bottom: 20,
            left: 15,
            right: 15,
            child: Card(
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_shipping, color: Colors.blue),
                        const SizedBox(width: 10),
                        Text(
                          _isConnecting
                              ? 'جارٍ الاتصال بخدمة التتبع...'
                              : trackingState.isTrackingActive
                              ? "السائق في الطريق إليك"
                              : "بانتظار بدء تحرك السائق...",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    if (trackingState.driverLatitude != null) ...[
                      const Divider(),
                      const Text(
                        'آخر موقع معروف للسائق',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
