# تقرير المراجعة الشاملة والتفصيلية للتطبيق (Phase 1 Audit Report)
**المشروع:** تطبيق خرسانة (Kharasana App - Flutter)  
**الفرع:** `chore/flutter-production-hardening`  
**التاريخ:** 2026-11-19  
**حالة الفحص الأولي:** 
- `flutter analyze`: ناجح (0 issues).
- `flutter test`: 113 / 113 ناجح (الاختبارات الحالية الأساسية).

---

## 1. الأخطاء المؤكدة (Confirmed Issues)

| # | الملف | السطر التقريبي | وصف الخطأ | التأثير والخطورة |
|---|---|---|---|---|
| 1 | `lib/core/network/dio_client.dart` | 66–136 | غياب آلية Single-Flight عند Refresh Token، وعدم مشاركة `Future` موحدة بين الطلبات المتزامنة، وعدم وضع علامة `isRetry` في `RequestOptions.extra`، واستدعاء `clearSession()` دون إخطار منسق الجلسة. | **P0 (حرج):** سباق متزامن (Race Condition) يؤدي لطلبات refresh متعددة وحظر المستخدم أو تكرار لا نهائي. |
| 2 | `android/app/build.gradle.kts` | 39 | استخدام توقيع تصحيح الأخطاء في الإنتاج: `signingConfig = signingConfigs.getByName("debug")`. | **P0 (أمان):** ثغرة أمنية تمنع نشر التطبيق كإصدار إنتاجي موثوق في المتاجر. |
| 3 | `lib/core/session/logout_action.dart` | 43–50 | تسجيل الخروج لا يوقف `ClientTrackingService` (SignalR للعميل)، ولا يمسح بيانات الطلبات المحلية من Hive، ولا يلغي الاشتراكات. | **P0 (بيانات وأمان):** تسريب بيانات العميل السابق للعميل اللاحق واستمرار الاتصالات في الخلفية. |
| 4 | `lib/core/utils/app_logger.dart` | 31–61 | دالة `_redact` لا تحجب سوى `password`, `confirmPassword`, `token`، وتمرر `refreshToken`, `accessToken`, `Authorization`, أرقام الهواتف، ومبالغ الدفع. كما تفتقر لتسجيل آمن في وضع Release. | **P0 (خصوصية وأمان):** تسريب بيانات الاعتماد وأرقام العملاء والسائقين إلى السجلات. |
| 5 | `lib/features/orders/data/repositories/orders_repository_impl.dart` | 73–88, 110–125 | اعتراض أي `DioException` وإرجاع `Success(cached)` حتى في حالات `401 Unauthorized`, `403 Forbidden`, `404 NotFound`! | **P1 (سلامة البيانات):** إخفاء أخطاء الصلاحيات والتوكن وانتهاء الجلسة على أنها نجاح كاذب من الذاكرة المؤقتة. |
| 6 | `lib/features/orders/data/datasources/orders_local_data_source.dart` | 13–40 | غياب بيانات التعريف (Metadata: `userId`, `fetchedAt`, `schemaVersion`, `isStale`)، وعدم وجود آلية إبطال (Invalidation) بعد العمليات الجديدة. | **P1 (تزامن وبيانات):** عرض بيانات قديمة دون تنبيه المستخدم وعدم عزل بيانات المستخدمين عند التبديل. |
| 7 | `lib/features/orders/data/models/order_details_dto.dart` | 155–160 | احتساب `paidAmount` بجمع كافة المدفوعات دون استبعاد المدفوعات المرفوضة (`verificationStatus == 'Rejected'`). | **P1 (مالي وحسابي):** تضليل العميل برصيد مدفوع ومتبقٍ خاطئ وغير مطابق للواقع البنكي. |
| 8 | `lib/features/orders/presentation/screens/add_payment_screen.dart` + `app_router.dart` | كامل الشاشة | شاشة تسجيل الدفع `AddPaymentScreen` موجودة ولكنها غير مربوطة بأي مسار في `GoRouter` وغير قابلة للوصول من تفاصيل الطلب `OrderDetailsScreen`. | **P1 (ميزة معطلة):** عدم قدرة العميل على تسجيل أي دفعة بنكية أو نقدية من داخل التطبيق. |
| 9 | `lib/features/trips/data/datasources/trips_remote_data_source.dart` | 22, 37, 54 | رمي استثناء نصي `throw Exception(apiResponse.message)` يتم التقاطه في الـ Repository كـ `UnknownFailure`، مما يبتلع رسالة الخطأ من الخادم. | **P1 (تجربة مستخدم وأخطاء):** فقدان رسائل الخطأ التفصيلية الصادرة من الـ Backend وتحولها لنص غامض. |
| 10 | `lib/features/factories/data/datasources/factories_remote_data_source.dart` | 22 | دالة `getFactories()` لا تتحقق من `apiResponse.success` وترجع `[]` فارغة عند فشل الاستجابة. | **P1 (معمارية البيانات):** إخفاء فشل الخادم وتقديمه كقائمة مصانع فارغة. |
| 11 | `lib/features/concrete_types/data/datasources/concrete_types_remote_data_source.dart` | 13, 23 | إرجاع قائمة فارغة `[]` عند عدم مطابقة الرد دون فحص `success` أو رمي `Failure`. | **P1 (معمارية البيانات):** ابتلاع الخطأ وإخفائه عن واجهة المستخدم. |
| 12 | `lib/features/orders/data/datasources/pending_actions_data_source.dart` | 26, 42 | ابتلاع الاستثناءات بصمت (`catch (_) {}`) عند وجود سجل تالف، مما يؤدي لضياع سجلات المزامنة دون تشخيص. | **P1 (تكامل ومزامنة):** فقدان بيانات العمليات المعلقة دون سبب واضح أو إشعار. |
| 13 | `lib/app.dart` (24) و `lib/core/providers/sync_notifier.dart` (9) | 24, 9 | ازدواجية الاستماع لـ `connectivityProvider` وتشغيل المزامنة من مكانين مختلفين في الوقت ذاته. | **P1 (أداء وشبكة):** تكرار استدعاءات المزامنة وإرباك معالجة العمليات المتزامنة. |
| 14 | `lib/services/tracking_service.dart` | 62, 80–95 | إرسال إحداثيات الموقع بشكل حر `unawaited` في كل نبضة GPS دون Coalescing أو كبح، مع غياب فحص الصلاحيات وbackoff لإعادة الاتصال. | **P1 (أداء وتتبع):** استنزاف البطارية والشبكة وتراكم استدعاءات SignalR عند بطء الشبكة. |
| 15 | غياب مسار ومجلد `.github/workflows` | — | عدم وجود أي إعدادات تكامل مستمر (CI) لفحص وتجميع التطبيق آلياً مع التحقق من المتغيرات والأمان. | **P0/P1 (DevOps):** غياب خط دفاع آلي للتحقق من جودة الكود وبنائه. |

---

## 2. المخاطر المحتملة التي تحتاج تحققاً (Potential Risks)

1. **التعامل مع Firebase عند غياب الإعدادات البيئية:**
   - تطبيق `NotificationService` يتجاهل التهيئة بصمت إذا كان `Firebase.apps.isEmpty`. يجب ضمان عدم انهيار التطبيق وتقديم تنبيه آمن للمستخدم ومحاكاة آمنة في الاختبارات.
2. **عزل التخزين المحلي للطلبات (Multi-tenant Local Storage):**
   - في حال كان مفتاح التخزين في Hive يعتمد فقط على `userId` المقروء من التخزين، يجب التأكد من مسح أو عزل الصناديق فوراً عند تسجيل الخروج لمنع التداخل بين الحسابات.
3. **توافق متغير `API_BASE_URL` في Release:**
   - إذا تم تجميع التطبيق بدون تمرير `--dart-define=API_BASE_URL=...`، يتم استخدام الرابط الافتراضي. في بيئة الإنتاج يجب منع التجميع على روابط الاختبار أو المحلية (`localhost`, `127.0.0.1`).

---

## 3. الميزات الموجودة في الكود وغير المرتبطة بالـ Router أو الواجهة

1. **شاشة تسجيل الدفع (`AddPaymentScreen`):**
   - موجودة في `lib/features/orders/presentation/screens/add_payment_screen.dart`.
   - غير معرّفة في `AppRoutes` أو `app_router.dart`.
   - لا يوجد زر في `OrderDetailsScreen` للانتقال إليها.
2. **شاشة كشف حساب العميل (`ClientStatementScreen`):**
   - موجودة في `lib/features/client/presentation/screens/client_statement_screen.dart` ومدعومة بمزود `clientStatementProvider`.
   - غير مسجلة في `AppRoutes` أو `app_router.dart`، وغير مربوطة بقائمة الملف الشخصي `ClientProfileScreen`.
3. **عرض تفاصيل المدفوعات وحالاتها:**
   - نموذج `OrderPaymentDto` يدعم `verificationStatus` و `verificationNotes` و `verifiedAt`، ولكن واجهة `OrderDetailsScreen` لا تعرض قائمة سندات الدفع ولا حالاتها.

---

## 4. الملفات التي ستتأثر بكل إصلاح

| مجال الإصلاح | الملفات المتأثرة |
|---|---|
| **P0: الجلسة والتجديد والأمان** | `lib/core/network/dio_client.dart`<br>`lib/core/session/session_coordinator.dart` (جديد)<br>`lib/core/session/logout_action.dart`<br>`lib/core/storage/secure_storage_service.dart`<br>`lib/core/utils/app_logger.dart`<br>`android/app/build.gradle.kts` |
| **P1: المزامنة والشبكة والتخزين** | `lib/features/orders/data/repositories/orders_repository_impl.dart`<br>`lib/features/orders/data/datasources/orders_local_data_source.dart`<br>`lib/features/orders/data/datasources/pending_actions_data_source.dart`<br>`lib/core/services/sync_service.dart`<br>`lib/core/providers/sync_notifier.dart`<br>`lib/app.dart` |
| **P1: توحيد أخطاء مصادر البيانات** | `lib/features/trips/data/datasources/trips_remote_data_source.dart`<br>`lib/features/factories/data/datasources/factories_remote_data_source.dart`<br>`lib/features/concrete_types/data/datasources/concrete_types_remote_data_source.dart`<br>`lib/features/orders/data/datasources/orders_remote_data_source.dart`<br>`lib/core/providers/core_providers.dart` |
| **P1: دورة الدفع والتتبع والإشعارات** | `lib/features/orders/presentation/screens/add_payment_screen.dart`<br>`lib/features/orders/presentation/screens/order_details_screen.dart`<br>`lib/features/orders/presentation/providers/add_payment_controller.dart`<br>`lib/features/orders/data/models/order_details_dto.dart`<br>`lib/core/router/app_routes.dart`<br>`lib/core/router/app_router.dart`<br>`lib/features/client/presentation/screens/client_profile_screen.dart`<br>`lib/services/tracking_service.dart`<br>`lib/services/client_tracking_service.dart`<br>`lib/core/services/notification_service.dart` |
| **P0/P1: CI والأتمتة** | `.github/workflows/flutter_ci.yml` (جديد)<br>`lib/core/constants/app_constants.dart`<br>`RELEASE_CHECKLIST.md` (جديد)<br>`BACKEND_CONTRACT_CHANGES.md` (جديد) |

---

## 5. حالة الاختبارات: المتاحة والناقصة

### الاختبارات المتاحة الحالية (14 ملفاً - 113 اختباراً):
- اختبارات نماذج API و DTO (`api_response_test`, `order_summary_dto_test`, `order_status_enum_test`, `order_draft_test`).
- اختبارات التوجيه الأساسي وقواعد الأدوار (`auth_redirect_test`).
- اختبارات تخطيط بطاقة الطلب واستجابتها لأحجام الشاشات (`order_card_layout_test`).
- اختبارات المزودات البسيطة (`driver_status_controller_test`, `factory_by_id_provider_test`, `concrete_types_by_factory_test`, `orders_list_controller_test`).
- اختبارات المزامنة والتتبع الأساسية (`sync_service_test`, `tracking_configuration_test`).

### الاختبارات الناقصة والمطلوب إضافتها:
1. **اختبارات Concurrency لـ Refresh Token:**
   - طلب واحد يتلقى 401.
   - 5 طلبات متزامنة تتلقى 401 في نفس اللحظة (التحقق من single-flight).
   - نجاح Refresh وتمرير التوكن لكافة الطلبات العالقة.
   - فشل Refresh وإلغاء الجلسة مركزياً مرة واحدة.
   - طلب معاد يتلقى 401 مجدداً (منع التكرار اللانهائي).
2. **اختبارات دورة حياة الجلسة (Logout Lifecycle):**
   - التحقق من قطع اتصالات SignalR (العميل والسائق).
   - إيقاف خدمة التتبع وتدفق الموقع الجغرافي.
   - مسح التخزين المؤقت للطلبات من الذاكرة المحلية Hive.
   - إبطال مزودات Riverpod بالكامل وعدم استقبال callbacks لمستخدم سابق.
3. **اختبارات Cache الأمني والصلاحيات:**
   - التحقق من عدم إرجاع بيانات الـ Cache عند تلقي 401 أو 403 أو 404.
   - إرجاع Stale Cache فقط عند انقطاع الشبكة أو انتهاء المهلة (Timeout) مع وسم الحالة بـ `isStale`.
   - عزل بيانات مستخدمين مختلفين محلياً.
4. **اختبارات العمليات المعلقة الفاسدة (Malformed Pending Actions):**
   - حظر العمليات التالفة وعدم حذفها بصمت مع توثيق السبب.
   - الاحتفاظ بـ idempotency key ثابتاً أثناء إعادة المحاولة.
5. **اختبارات الدفع والـ Idempotency:**
   - توليد وتمرير مفتاح Idempotency إلى ترويسة HTTP Header (`Idempotency-Key`).
   - استبعاد الدفعات المرفوضة (`Rejected`) من حساب المبالغ المدفوعة والمتبقية.
6. **اختبارات الواجهة وتجربة المستخدم:**
   - دعم التوسيع النصي العالي (`TextScaler 1.3 - 2.0`).
   - التجاوب على شاشات بعرض 320dp, 360dp, 412dp في مختلف الحالات.
   - توفير حالات الودجات (Loading, Error, Empty, Success).
   - الحفاظ على الاتجاه الصحيح RTL والترجمة العربية.
