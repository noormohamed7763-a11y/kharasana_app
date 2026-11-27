# خرسانة — تطبيق العميل والسائق (Kharasana Flutter App)

[![Flutter CI/CD](https://github.com/noormohamed7763-a11y/kharasana_app/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/noormohamed7763-a11y/kharasana_app/actions/workflows/flutter_ci.yml)

تطبيق الموبايل الرسمي لمنصة **خرسانة** لإدارة طلبات وتوصيل الخرسانة الجاهزة في اليمن، يخدم **المقاول (العميل)** و**سائق الخلاطة** ضمن تطبيق واحد معزول المسارات ومصمم للعمل على شبكات 2G/3G وأجهزة أندرويد المتوسطة.

> الخادم والواجهة الإدارية للمصانع: [Kharasana-System](https://github.com/noormohamed7763-a11y/Kharasana-System)

---

## 1. لمن هذا التطبيق وماذا يحل؟

- **للمقاول (العميل)**:
  - إنشاء طلب خرسانة خلال ثوانٍ مع اختصارات الكميات الشائعة، وإعادة الطلب السريع من نفس المصنع، واختيار نوع الخرسانة والمضخة.
  - متابعة مراحل الطلب وحالة البيع بالآجل والكمية الفعلية المسلمة وتتبع الخلاطة على الخريطة عبر `SignalR`.
  - تسجيل إشعارات الحوالات (الكريمي، إيداع بنكي، محافظ إلكترونية) مع تعبئة تلقائية للمبلغ المتبقي و**إرفاق صورة إيصال الحوالة (اختياري)** مضغوطة تلقائياً (`imageQuality: 70`، `maxWidth: 1280`) ومراجعة كشف الحساب.
- **لسائق الخلاطة**:
  - استعراض الطلبات والرحلات المسندة له مع بانر للمهمة النشطة، وواجهة عالية التباين (WCAG AA) وأزرار كبيرة للاستخدام بيد واحدة تحت الشمس.
  - تحديث حالة كل رحلة (`مجدولة ← مغادرة ← في الطريق ← في الموقع ← تم التفريغ ← مكتملة`) وتوثيق **الكمية الفعلية المسلمة وملاحظات الموقع** في نافذة تأكيد سريعة (مع دعم الأرقام العربية `٠-٩`) دون تعديل تلقائي على الفاتورة.
  - طابور مزامنة دون إنترنت (`SyncService`) يحفظ عمليات السائق والعميل (بما فيها الكمية الفعلية وملاحظات التسليم) ويعيد إرسالها تلقائياً عند عودة الشبكة.

---

## 2. المزايا التقنية الفعلية

- **مقاومة ضعف الاتصال (Yemen 2G/3G Ready)**:
  - ضغط `Accept-Encoding: gzip` على جميع الطلبات (توفير ~90% من حجم البيانات مع الـ Backend).
  - إعادة محاولة تلقائية بتأخير تصاعدي (`Exponential Backoff`) لطلبات `GET` الآمنة فقط مع الرجوع التلقائي لكاش `Hive` عند انقطاع الشبكة، وتخزين رابط صورة الإيصال مؤقتاً في `AddPaymentController` لعدم إعادة رفع الصورة عند إعادة المحاولة.
  - طابور عمليات محلي (`Hive`) للعميل (`create_order`) وللسائق (`start_delivery`، `deliver_order` مع الكمية الفعلية والملاحظات، `update_trip_status`) مع ربط كل عملية بـ `userId` وتنظيف كاش `Hive` قبل مسح التوكن عند انتهاء الجلسة.
- **أمان الجلسة والتخزين**:
  - حفظ `JWT` و`RefreshToken` في `FlutterSecureStorage`.
  - تجديد توكن أحادي الرحلة (`Single-Flight Refresh`) يحافظ على الجلسة عند أخطاء الشبكة العابرة ولا يُخرج المستخدم إلا عند رفض الخادم الصريح (`401/403`).
- **دعم عربي أصيل (RTL)**:
  - خط `Cairo` مدمج محلياً، تحويل تلقائي للأرقام العربية والهندية (`ArabicNumberInputFormatter`)، تطبيع أرقام الهواتف والواتساب اليمنية (`+967`)، وتجاوب مختبَر على عرض `320dp` وتكبير خط `1.5x`.
- **توافق كامل مع الـ API**:
  - مزامنة تلقائية لرمز الإشعارات (`FCM`) عبر `PUT /api/v1/Users/me/fcm-token`.
  - اختبارات عقد (`api_contract_test.dart`) تضمن تطابق الـ DTOs والـ Enums الرقمية والنصية مع ASP.NET Core Web API.

---

## 3. دورة التدفق داخل التطبيق (Mermaid)

```mermaid
flowchart TD
    Start["Splash / Auth Check"] --> HasToken{"جلسة صالحة؟"}
    HasToken -- لا --> Login["تسجيل الدخول / إنشاء حساب عميل"]
    HasToken -- نعم --> Role{"الدور (UserRole)"}
    Role -- Client --> ClientHome["رئيسية العميل: المصانع والطلبات"]
    ClientHome --> CreateOrder["طلب خرسانة (أو حفظ في طابور Offline)"]
    ClientHome --> OrderDetails["تفاصيل الطلب + تتبع SignalR + تسجيل حوالة"]
    Role -- Driver --> DriverHome["مهام السائق المسندة"]
    DriverHome --> DriverTrip["تفاصيل الطلب والرحلات: بدء التوصيل / تحديث الرحلة / التسليم"]
```

---

## 4. التشغيل والبناء (بدون عناوين إنتاج داخل الكود)

### المتطلبات
- `Flutter SDK` (`>= 3.3.0`) و`Java 17`.
- مفتاح Google Maps في `android/local.properties`:
  ```properties
  MAPS_API_KEY=YOUR_GOOGLE_MAPS_API_KEY
  ```

### التشغيل في بيئة التطوير (`dev`)
```powershell
Copy-Item env/dev.json.example env/dev.json
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

### بناء إصدار الإنتاج المقسّم (`Split-per-ABI` + `R8`)
```powershell
Copy-Item env/prod.json.example env/prod.json
# عدّل env/prod.json برابط الإنتاج الحقيقي وأضف android/key.properties للتوقيع
.\scripts\build-release.ps1
```

---

## 5. تشغيل الاختبارات

```powershell
flutter analyze
flutter test
```
تغطي الاختبارات (**141 اختباراً**): عزل الأدوار في التوجيه (`auth_redirect_test`)، تزامن تجديد التوكن (`auth_refresh_concurrency_test`)، طابور عدم الاتصال للعميل والسائق (`sync_service_test`، `driver_offline_queue_test`)، إعادة المحاولة لشبكات 2G/3G (`dio_retry_backoff_test`)، اختبارات العقد مع الـ API (`api_contract_test`)، وحساب الدفعات والتجاوب على `320dp` (`ui_hardening_test`).

---

## 6. الحدود المعروفة وخارطة الطريق

- **الحدود الحالية**:
  - التطبيق مخصص للهواتف (`Android` / `iOS`)؛ لوحة إدارة المصنع والمدير العام تعمل عبر تطبيق الويب (`Kharasana.Web`).
  - الخرائط التفاعلية تتطلب توفير `MAPS_API_KEY` محلياً في `android/local.properties` قبل البناء.
- **خارطة الطريق**:
  - تفعيل اختبارات `integration_test` على محاكي أندرويد ضمن CI.
  - إضافة إشعارات صوتية تنبيهية للسائق عند إسناد رحلة جديدة.
  - ترقية إصدارات الحزم الرئيسية (`Riverpod 3` و`GoRouter 17+`) في دورة ترقية مخصصة.
