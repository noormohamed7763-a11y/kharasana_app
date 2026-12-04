# المعمارية (Architecture) — تطبيق خرسانة (`kharasana_app`)

## 1. الهيكل الطبقي (Feature-First Clean Architecture)

يُنظَّم التطبيق حسب الميزة داخل `lib/features/` (`authentication`, `client`, `concrete_types`, `driver`, `factories`, `orders`, `trips`, `users`)، حيث تحتوي كل ميزة على:

```mermaid
flowchart TB
    UI["Presentation<br/>(Screens, Widgets, Riverpod StateNotifier/Providers)"]
    DOM["Domain<br/>(Entities, Draft Models, Repository Interfaces)"]
    DATA["Data<br/>(RemoteDataSources via Dio, LocalDataSources via Hive, DTOs)"]
    CORE["Core & Services<br/>(DioClient, ApiEndpoints, SecureStorage, GoRouter, SyncService, SignalR)"]

    UI --> DOM
    UI --> CORE
    DATA --> DOM
    DATA --> CORE
```

## 2. مكونات أساسية
- **الشبكة والمصادقة (`lib/core/network/`)**:
  - `DioClient`: يحقن `Authorization: Bearer <jwt>`، وينفّذ تجديداً تلقائياً أحادي الرحلة (**Single-Flight Refresh**) عند `401`، مع إعادة محاولة لطلبات `GET` الآمنة فقط عند الأخطاء العابرة.
  - `SecureStorageService`: تخزين مشفر للـ JWT و`RefreshToken` عبر `flutter_secure_storage`.
- **تحمّل ضعف الشبكة (`lib/core/sync/`)**:
  - `PendingActionsDataSource` (على `Hive`) + `SyncService`: يحفظان العمليات الحرجة (`create_order`, `start_delivery`, `deliver_order`, `update_trip_status`) ويعيدان مزامنتها بتأخير متصاعد (`Exponential Backoff`) مع الحفاظ على `Idempotency-Key`.
- **التتبع المباشر (`lib/services/`)**:
  - `TrackingService` و`ClientTrackingService`: اتصال `SignalR` بنقطة `/trackingHub` لبث واستقبال إحداثيات السائق (`UpdateDriverLocation` / `ReceiveLocationUpdate`).
  - `BackgroundTrackingService`: خدمة خلفية على Android/iOS لاستمرار البث أثناء الرحلة.
- **فصل الأدوار (`GoRouter`)**:
  - توجيه صارم بين تدفق **العميل (`Client`)** وتدفق **السائق (`Driver`)** بناءً على الدور المسترجع من التوكن/الجلسة.
