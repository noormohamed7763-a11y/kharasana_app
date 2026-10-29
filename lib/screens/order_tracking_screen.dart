import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kharasana_app/services/client_tracking_service.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final int orderId;
  final String apiUrl; // يمكن تمريره من الإعدادات العامة أو الـ Environment

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    this.apiUrl = "https://api.yourdomain.com", // استبدله بالرابط الفعلي
  });

  @override
  ConsumerState<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    // بدء الاتصال والاشتراك في تتبع الطلب بمجرد فتح الصفحة
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notifier = ref.read(clientTrackingServiceProvider.notifier);
      await notifier.connect(widget.apiUrl);
      await notifier.joinOrderTracking(widget.orderId);
    });
  }

  @override
  void dispose() {
    // قطع الاتصال عند مغادرة الصفحة للحفاظ على الموارد
    ref.read(clientTrackingServiceProvider.notifier).disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // مراقبة حالة التتبع (موقع السائق)
    final trackingState = ref.watch(clientTrackingServiceProvider);

    // تحديث العلامة (Marker) وتحريك الكاميرا عند وصول إحداثيات جديدة
    if (trackingState.driverLatitude != null && trackingState.driverLongitude != null) {
      final driverPos = LatLng(trackingState.driverLatitude!, trackingState.driverLongitude!);

      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId("driver_marker"),
          position: driverPos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: "موقع السائق"),
        ),
      );

      // تحريك الكاميرا لمواكبة حركة السائق
      _mapController?.animateCamera(CameraUpdate.newLatLng(driverPos));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('تتبع الطلب #${widget.orderId}'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(15.5007, 32.5599), // إحداثيات افتراضية (مثلاً الخرطوم)
              zoom: 14,
            ),
            onMapCreated: (controller) => _mapController = controller,
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            mapType: MapType.normal,
          ),

          // لوحة معلومات في الأسفل
          Positioned(
            bottom: 20,
            left: 15,
            right: 15,
            child: Card(
              elevation: 5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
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
                          trackingState.isTrackingActive
                            ? "السائق في الطريق إليك"
                            : "بانتظار بدء تحرك السائق...",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    if (trackingState.driverLatitude != null) ...[
                      const Divider(),
                      const Text(
                        "تحديث الموقع يتم لحظياً عبر الأقمار الصناعية",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ]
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
