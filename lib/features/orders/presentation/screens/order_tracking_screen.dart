import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';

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
    if (mounted) {
      setState(() {
        _connectionError = null;
        _isConnecting = true;
      });
    }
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
    _mapController?.dispose();
    _mapController = null;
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

    final markers = trackingState.driverLatitude != null &&
            trackingState.driverLongitude != null
        ? {
            Marker(
              markerId: const MarkerId('driver_marker'),
              position: LatLng(
                trackingState.driverLatitude!,
                trackingState.driverLongitude!,
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange,
              ),
              infoWindow: const InfoWindow(title: 'موقع الخلاطة'),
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
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderError),
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _connectionError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _connect,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.brand700,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'إعادة المحاولة',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // لوحة معلومات في الأسفل
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadow.withValues(alpha: 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: AppColors.brand700,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isConnecting
                              ? 'جارٍ الاتصال بخدمة التتبع...'
                              : trackingState.isTrackingActive
                                  ? 'السائق في الطريق إليك'
                                  : 'بانتظار بدء تحرك السائق...',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.ink900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (trackingState.driverLatitude != null) ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.gps_fixed_rounded,
                          size: 14,
                          color: AppColors.ink500,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'يتم التحديث المباشر للموقع عبر SignalR',
                          style: TextStyle(
                            color: AppColors.ink500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
