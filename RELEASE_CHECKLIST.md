# قائمة التحقق من جاهزية الإصدار للإنتاج (Release Checklist)

يجب التأكد من استيفاء جميع العناصر التالية قبل بناء أي حزمة إنتاجية (`APK` أو `AppBundle`) أو رفعها للمتاجر:

---

## 1. الأمان وإدارة المفاتيح (Security & Secrets)
- [ ] **عدم استخدام مفاتيح تصحيح الأخطاء (No Debug Signing):**
  - تم إلغاء `signingConfig = signingConfigs.getByName("debug")` في `android/app/build.gradle.kts`.
  - يتم تمرير مفاتيح الإنتاج عبر المتغيرات البيئية أو أسرار GitHub Secrets (`RELEASE_STORE_FILE`, `RELEASE_KEY_ALIAS`, `RELEASE_STORE_PASSWORD`, `RELEASE_KEY_PASSWORD`).
- [ ] **نظافة مستودع Git:**
  - لا توجد ملفات `.jks`, `.keystore`, `google-services.json`, أو `GoogleService-Info.plist` تحوي بيانات إنتاج حساسة داخل تتبع Git.
- [ ] **عزل السجلات في الإنتاج (Production Logging):**
  - تم تعطيل طباعة الأجسام والترويسات في وضع `Release` داخل `AppLogger`.
  - حجب التوكنات (`accessToken`, `refreshToken`) والكلمات السرية وأرقام الهواتف ومبالغ العمليات.

---

## 2. بيئة العمل وعقد الشبكة (Environment & API)
- [ ] **التحقق من عنوان الخادم (API_BASE_URL Guard):**
  - التأكد من تمرير `--dart-define=API_BASE_URL=https://...` صالح.
  - تم وضع حارس برمجي يمنع تشغيل أو بناء التطبيق في `Release` على روابط محلية (`localhost`, `127.0.0.1`) أو رابط فارغ.
- [ ] **منع التكرار (Idempotency):**
  - التأكد من إرسال ترويسة `Idempotency-Key` مع كافة عمليات إنشاء الطلبات وتسجيل الدفعات.
- [ ] **تجديد الجلسة (Single-Flight Refresh):**
  - التأكد من تجديد التوكن بسلاسة دون سباق متزامن مع إيقاف الجلسة ومسحها بالكامل عند الفشل.

---

## 3. تكامل الجلسة وتجربة المستخدم (Lifecycle & UX)
- [ ] **تسجيل الخروج الشامل (Session Teardown):**
  - التحقق من قطع اتصال SignalR للعميل والسائق فوراً عند تسجيل الخروج.
  - إيقاف خدمة التتبع في الخلفية (`stopBackgroundTracking`).
  - مسح البيانات المؤقتة المحلية في Hive وحماية خصوصية المستخدمين.
- [ ] **الواجهة واستجابتها (UI & Accessibility):**
  - اختبار الواجهات مع الاتجاه العربي الكامل (RTL).
  - اختبار الشاشات على أحجام مختلفة (320dp, 360dp, 412dp).
  - التحقق من عدم حدوث تجاوزات بصرية (Overflow) عند تفعيل تكبير الخطوط (`TextScaler 1.3 - 2.0`).
  - معالجة حالات: التحميل (Loading)، الخطأ (Error)، والقائمة الفارغة (Empty).

---

## 4. التحقق الآلي والتجميع (Automated Verification)
- [ ] **تنسيق الشيفرة البرمجية:**
  ```bash
  dart format --set-exit-if-changed .
  ```
- [ ] **التحليل الساكن:**
  ```bash
  flutter analyze
  ```
- [ ] **تشغيل حزمة الاختبارات الآلية:**
  ```bash
  flutter test --coverage
  ```
- [ ] **بناء الحزم الإنتاجية:**
  ```bash
  flutter build apk --release --dart-define=API_BASE_URL=https://kharasana-api.runasp.net/api/v1
  flutter build appbundle --release --dart-define=API_BASE_URL=https://kharasana-api.runasp.net/api/v1
  ```
