# خرسانة — تطبيق العميل والسائق (`kharasana_app`)

[![Flutter CI/CD](https://github.com/noormohamed7763-a11y/kharasana_app/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/noormohamed7763-a11y/kharasana_app/actions/workflows/flutter_ci.yml)

تطبيق Flutter للموبايل يخدم دورَي **المقاول (العميل)** و**السائق** ضمن منصة خرسانة لإدارة طلبات الخرسانة الجاهزة، ويتصل بالخادم الخلفي [Kharasana-System](https://github.com/noormohamed7763-a11y/Kharasana-System) عبر `REST API` (`/api/v1`) و`SignalR` (`/trackingHub`).

---

## 1. ما يفعله التطبيق فعلياً

- **دور العميل (`Client`)**:
  - تصفح المصانع والمفضلة وأنواع الخرسانة، وإنشاء طلب خرسانة عادي أو **نوع خرسانة مخصص** (مع حفظ مسودة محلية عبر `Hive`، حاسبة السقف الهوردي، ودليل الخلطات `SanaaConcreteGuide`).
  - مراجعة عروض أسعار المصنع للطلبات المخصصة (إرسال إشعار قراءة تلقائي، الموافقة الصريحة المحمية بـ `Idempotency-Key` و`QuoteVersion`، أو رفض العرض مع دعم إعادة فتح الطلب من المصنع بعرض جديد)، مع تبويب تصفية «عروض أسعار» في قائمة الطلبات.
  - متابعة حالة الطلب وتفاصيل الرحلات (`Trips`)، وتتبع موقع السائق على الخريطة عبر `SignalR` (`/trackingHub`).
  - تسجيل إشعارات الحوالات البنكية/المحافظ مع رفع اختياري لصورة الإيصال، وعرض كشف الحساب (`ClientStatement`).
- **دور السائق (`Driver`)**:
  - عرض الطلبات والرحلات المسندة له، وتحديث حالته (`DriverStatus`)، وبدء التوصيل وتحديث حالات الرحلة، وتأكيد التسليم مع توثيق الكمية الفعلية المسلمة وملاحظات الموقع.
  - بث الإحداثيات الحية (`UpdateDriverLocation`) عبر `SignalR` (أمامياً وعبر `BackgroundTrackingService` على Android/iOS).
- **العمل مع الاتصال المتقطع**:
  - طابور محلي (`PendingActionsDataSource` + `SyncService`) لحفظ عمليات `create_order` و`start_delivery` و`deliver_order` و`update_trip_status` وإعادة مزامنتها بـ `Exponential Backoff` مع إعادة استخدام `Idempotency-Key` لإنشاء الطلبات والدفعات.
  - تجديد تلقائي للتوكن (`Single-Flight Refresh`) في `DioClient` مع إعادة المحاولة لطلبات `GET` الآمنة فقط عند الأخطاء العابرة.

---

## 2. البنية والطبقات

```mermaid
flowchart TB
    UI["Presentation<br/>(Screens, Widgets, Riverpod Controllers/Providers)"]
    DOMAIN["Domain<br/>(Repository Interfaces & Entities/Drafts)"]
    DATA["Data<br/>(RemoteDataSources via Dio, LocalDataSources via Hive, DTOs)"]
    CORE["Core & Services<br/>(DioClient, ApiEndpoints, SecureStorage, SyncService, TrackingService/SignalR)"]

    UI --> DOMAIN
    UI --> CORE
    DATA --> DOMAIN
    DATA --> CORE
```

- التنظيم داخل `lib/features/` مقسّم حسب الميزة (`authentication`, `client`, `concrete_types`, `driver`, `factories`, `orders`, `trips`, `users`)، وتحت كل ميزة `data / domain / presentation`.
- `lib/core/` يضم الشبكة (`DioClient`, `ApiEndpoints`, `ApiResponse`)، التخزين الآمن (`SecureStorageService`)، المزامنة (`SyncService`)، التوجيه (`GoRouter`)، والقواعد المشتركة.
- `lib/services/` يضم خدمات التتبع عبر `SignalR` (`TrackingService`, `ClientTrackingService`, `BackgroundTrackingService`).

---

## 3. دورة حياة الطلب في الخادم كما يتعامل معها التطبيق

```mermaid
stateDiagram-v2
    [*] --> Pending : POST /Orders (طلب عادي)
    [*] --> AwaitingFactoryQuote : POST /Orders (طلب مخصص Custom Concrete)
    AwaitingFactoryQuote --> AwaitingClientApproval : عرض سعر المصنع (السعر + الصلاحية)
    AwaitingFactoryQuote --> Rejected : رفض المصنع مع سبب إلزامي
    AwaitingClientApproval --> Approved : POST /Orders/{id}/quote/approve (موافقة العميل الصريحة)
    AwaitingClientApproval --> ClientRejectedQuote : POST /Orders/{id}/quote/reject (يُغلق لدى العميل)
    AwaitingClientApproval --> QuoteExpired : انتهاء صلاحية العرض
    ClientRejectedQuote --> AwaitingClientApproval : إعادة فتح من المصنع بعرض سعر جديد
    QuoteExpired --> AwaitingClientApproval : إعادة فتح من المصنع بعرض سعر جديد
    Pending --> Approved : اعتماد المصنع
    Pending --> Rejected : رفض المصنع
    Pending --> Cancelled : PUT /Orders/{id}/cancel
    Approved --> Scheduled : جدولة رحلات (/Trips)
    Approved --> OnTheWay : PUT /Orders/{id}/start-delivery
    Scheduled --> OnTheWay : PUT /Orders/{id}/start-delivery
    OnTheWay --> Delivered : PUT /Orders/{id}/deliver
    Delivered --> Closed : إغلاق الطلب
```

---

## 4. الأدوار والصلاحيات داخل التطبيق

- **`Client`**: يصل إلى شاشات العميل فقط (المصانع، إنشاء الطلب، تفاصيل الطلب والتتبع، تسجيل الحوالات، كشف الحساب، الملف الشخصي).
- **`Driver`**: يصل إلى شاشات السائق فقط (الطلبات والرحلات المسندة له، تحديث حالة السائق، بدء التوصيل/التسليم، وبث الموقع) بدون عرض أسعار الطلبات.
- أي أدوار أخرى لا تُوجَّه إلى لوحة إدارة المصنع في هذا التطبيق (مخصّصة لـ `Kharasana.Web`).

---

## 5. متطلبات التشغيل ومتغيرات الإعدادات

### المتطلبات
- `Flutter SDK 3.38.7` (`Dart 3.10.7`) — الإصدار المثبّت في `.github/workflows/flutter_ci.yml`.
- خادم `Kharasana.API` يعمل محلياً أو عن بُعد.

### متغيرات البناء والتشغيل (`--dart-define` — الأسماء فقط)
- `APP_ENV`: قيمة البيئة (`dev` افتراضياً، أو `prod` للإنتاج).
- `API_BASE_URL`: رابط الـ API الأساسي منتهياً بـ `/api/v1` (في وضع `dev` يسقط افتراضياً إلى `http://10.0.2.2:5000/api/v1`؛ في وضع `prod`/Release يُرفض أي رابط محلي بـ `StateError`).
- لبيئة Android مع Firebase (اختياري محلياً): ملف `android/app/google-services.json` (مستثنى في `.gitignore` ولا يُرفع إلى Git؛ ويُطبّق ملحق `com.google.gms.google-services` شرطياً عند وجوده فقط).

---

## 6. التشغيل المحلي وتشغيل الاختبارات

### الفحص والاختبارات (مجرَّب ومتحقق منه — 152 اختباراً آلياً)
```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
```

### التشغيل والبناء المحلي
```powershell
# تشغيل محلي على محاكي أندرويد (يستخدم 10.0.2.2:5000/api/v1 افتراضياً)
flutter run

# تشغيل مع رابط API مخصص
flutter run --dart-define=API_BASE_URL=https://<your-api-host>/api/v1

# بناء نسخة Release
flutter build apk --release --split-per-abi --dart-define=APP_ENV=prod --dart-define=API_BASE_URL=https://<your-api-host>/api/v1
```
*(ملاحظة: أوامر `dart format` و`flutter analyze` و`flutter test` مجرَّبة؛ أما `flutter run` و`flutter build apk` فلم تُشغّل في هذه المراجعة.)*

---

## 7. عقد الـ API الأساسي المستهلَك من التطبيق (`ApiEndpoints`)

- **البادئة:** `API_BASE_URL` (ينتهي بـ `/api/v1`).
- **المصادقة:** `/Auth/register`, `/Auth/login`, `/Auth/refresh-token`, `/Auth/revoke-token` (مع حفظ التوكن في `FlutterSecureStorage` وتجديد تلقائي عند `401`).
- **المصانع والأنواع والمفضلة:** `/Factories`, `/Factories/{id}`, `/Favorites/factories`, `/Favorites/factories/{id}`, `/ConcreteTypes`.
- **الطلبات والدفعات وكشف الحساب:** `/Orders` (`GET` مرقّم / `POST` مع `Idempotency-Key` ويدعم `isCustomConcreteType`), `/Orders/{id}`, `/Orders/{id}/quote/viewed`, `/Orders/{id}/quote/approve` (مع `Idempotency-Key`), `/Orders/{id}/quote/reject`, `/Orders/{id}/start-delivery`, `/Orders/{id}/deliver`, `/Orders/{id}/cancel`, `/Orders/{id}/payments` (مع `Idempotency-Key`), `/Orders/{id}/payments/receipt`, `/Orders/customers/{userId}/statement`.
- **الرحلات والمستخدم:** `/Trips/orders/{orderId}`, `/Trips/orders/{orderId}/trips[/batch]`, `/Trips/{tripId}/status`, `/Trips/{tripId}`, `/Users/{id}`, `/Users/me`, `/Users/me/fcm-token`, `/Users/{id}/driver-status`.
- **SignalR:** `Uri.parse(apiBaseUrl).resolve('/trackingHub')` مع `?access_token=<jwt>`؛ يستدعي `UpdateDriverLocation` / `JoinOrderTracking` / `LeaveOrderTracking` ويستقبل `ReceiveLocationUpdate`.
- لا يستدعي التطبيق نقاط `FinanceController` (مخصّصة للوحة الويب فقط).

---

## 8. الحدود المعروفة

- `SyncService` لا يزامن تسجيل الدفعات (`add_payment`) في الطابور الخلفي دون إنترنت (يعتمد `AddPaymentController` على إعادة المحاولة الفورية مع الاحتفاظ بـ `Idempotency-Key` ورابط الإيصال المرفوع).
- إشعارات الدفع الفورية (`FCM`) مؤجلة للإصدار القادم؛ التهيئة في `lib/main.dart` آمنة ومعزولة دون ربط `onTokenSync` أو `onOrderTapped` حالياً.
- التتبع في الخلفية (`BackgroundTrackingService`) مدعوم على Android وiOS فقط.
- التطبيق يستهدف Android/iOS فقط؛ مجلدات سطح المكتب والويب مستثناة في `.gitignore`.

---

## 9. لقطات الشاشة (Screenshots — قوالب جاهزة للتعبئة)

> لإبراز التطبيق على GitHub، التقط صوراً حقيقية (ببيانات تجريبية) وضعها في `docs/screenshots/` ثم فعّل الروابط التالية:
> - `docs/screenshots/client-factories.png` — استعراض المصانع والمفضلة للعميل
> - `docs/screenshots/client-create-order.png` — إنشاء طلب خرسانة + حاسبة السقف الهوردي
> - `docs/screenshots/client-live-tracking.png` — تتبّع السائق الحي على الخريطة عبر SignalR
> - `docs/screenshots/client-statement-payment.png` — كشف حساب العميل وإرفاق إشعار الحوالة
> - `docs/screenshots/driver-order-trips.png` — شاشة السائق وتحديث حالة التوصيل والرحلات

---

## 10. الوثائق والملفات المرجعية

- [المعمارية (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [سجل القرارات المعمارية (`docs/ADR.md`)](docs/ADR.md)
- [دليل المطور (`docs/DEVELOPER_GUIDE.md`)](docs/DEVELOPER_GUIDE.md)
- [قائمة الإصدار (`docs/RELEASE_CHECKLIST.md`)](docs/RELEASE_CHECKLIST.md)
- [سجل التغييرات (`CHANGELOG.md`)](CHANGELOG.md) | [المساهمة (`CONTRIBUTING.md`)](CONTRIBUTING.md) | [سياسة الأمان (`SECURITY.md`)](SECURITY.md)
