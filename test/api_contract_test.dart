import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/constants/api_endpoints.dart';
import 'package:kharasana_app/core/network/api_response.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/features/orders/data/models/order_details_dto.dart';
import 'package:kharasana_app/features/orders/data/models/order_summary_dto.dart';
import 'package:kharasana_app/features/trips/data/models/trip_dto.dart';

/// اختبار العقد (Contract Test) بين نماذج Flutter واستجابات ASP.NET Core Web API الفعلية.
/// يضمن توافق أسماء الحقول (camelCase) وقيم الـ Enums الرقمية والنصية وأغلفة ApiResponse.
void main() {
  group('Backend <-> Flutter API Contract', () {
    test('ApiEndpoints match versioned Backend controller routes', () {
      expect(ApiEndpoints.login, '/Auth/login');
      expect(ApiEndpoints.register, '/Auth/register');
      expect(ApiEndpoints.orders, '/Orders');
      expect(ApiEndpoints.myFcmToken, '/Users/me/fcm-token');
    });

    test(
        'OrderDetailsDto parses real Backend JSON with integer enums, trips, and payments',
        () {
      const backendPayload = '''
      {
        "success": true,
        "message": "تم جلب تفاصيل الطلب بنجاح.",
        "data": {
          "orderId": 412,
          "orderNumber": "ORD-20261126-ABCD1234",
          "clientId": 15,
          "clientName": "مقاول صنعاء",
          "clientPhone": "777123456",
          "factoryId": 3,
          "factoryName": "مصنع الأمل للخرسانة",
          "concreteTypeId": 9,
          "concreteTypeName": "خرسانة C30",
          "projectName": "مشروع برج السبعين",
          "projectOwnerName": "محمد علي",
          "siteArea": "صنعاء - السبعين",
          "siteDescription": "شارع الستين",
          "slabType": 2,
          "quantity": 25.5,
          "needPump": true,
          "floorNumber": 4,
          "unitPrice": 45000.0,
          "totalPrice": 1147500.0,
          "pouringDate": "2026-11-30T08:00:00Z",
          "transportMethod": 0,
          "driverId": 88,
          "driverName": "أحمد السائق",
          "truckPlate": "صنعاء-12345",
          "status": 5,
          "notes": "يرجى الحضور باكراً",
          "payments": [
            {
              "id": 1,
              "orderId": 412,
              "amount": 500000.0,
              "paymentMethod": 2,
              "referenceNo": "KUR-1001",
              "verificationStatus": 2,
              "paymentDate": "2026-11-26T10:00:00Z"
            },
            {
              "id": 2,
              "orderId": 412,
              "amount": 647500.0,
              "paymentMethod": 2,
              "referenceNo": "KUR-BAD",
              "verificationStatus": 3,
              "paymentDate": "2026-11-26T11:00:00Z"
            }
          ]
        }
      }
      ''';

      final map = jsonDecode(backendPayload) as Map<String, dynamic>;
      final apiResp = ApiResponse<OrderDetailsDto>.fromJson(
        map,
        (data) => OrderDetailsDto.fromJson(data as Map<String, dynamic>),
      );

      expect(apiResp.success, isTrue);
      final order = apiResp.data!;
      expect(order.orderId, 412);
      expect(order.status, OrderStatus.onTheWay); // 4 == OnTheWay
      expect(order.slabType, SlabType.fromApiValue(2));
      expect(order.transportMethod, TransportMethod.factoryTransport);
      expect(order.quantity, 25.5);
      expect(order.totalPrice, 1147500.0);
      // الدفعة المرفوضة (verificationStatus == 3) يجب أن تُستثنى من paidAmount
      expect(order.paidAmount, 500000.0);
    });

    test('TripDto parses real Backend TripsController JSON payload', () {
      const tripPayload = '''
      {
        "tripId": 91,
        "orderId": 412,
        "tripNumber": 1,
        "quantity": 10.0,
        "driverId": 88,
        "driverName": "أحمد السائق",
        "truckPlate": "صنعاء-12345",
        "hasPump": true,
        "status": 2,
        "scheduledAt": "2026-11-30T08:00:00Z",
        "notes": "الرحلة الأولى"
      }
      ''';

      final trip =
          TripDto.fromJson(jsonDecode(tripPayload) as Map<String, dynamic>);
      expect(trip.tripId, 91);
      expect(trip.orderId, 412);
      expect(trip.quantity, 10.0);
      expect(trip.status, TripStatus.onTheWay);
      expect(trip.driverName, 'أحمد السائق');
    });

    test('PagedResult<OrderSummaryDto> matches Backend pagination contract',
        () {
      const pagedPayload = '''
      {
        "items": [
          {
            "orderId": 10,
            "orderNumber": "ORD-10",
            "clientName": "عميل",
            "factoryName": "مصنع",
            "concreteTypeName": "C25",
            "quantity": 15,
            "totalPrice": 600000,
            "transportMethod": 0,
            "status": 1,
            "createdAt": "2026-11-26T00:00:00Z"
          }
        ],
        "pageNumber": 1,
        "pageSize": 20,
        "totalCount": 1,
        "totalPages": 1
      }
      ''';

      final paged = PagedResult<OrderSummaryDto>.fromJson(
        jsonDecode(pagedPayload) as Map<String, dynamic>,
        (e) => OrderSummaryDto.fromJson(e),
      );

      expect(paged.pageNumber, 1);
      expect(paged.totalCount, 1);
      expect(paged.items, hasLength(1));
      expect(paged.items.first.status, OrderStatus.pending);
    });
  });
}
