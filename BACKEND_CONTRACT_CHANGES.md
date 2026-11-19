# مقترحات وتوثيق تغييرات عقد واجهة البرمجة الخلفية (Backend Contract Proposals)

**تطبيق:** خرسانة (Kharasana Flutter App)  
**المرجع للباكند:** Kharasana ERP (.NET 10 API)  
**الحالة:** مقترحات معمارية لتعزيز الأداء والأمان ومطابقة التطبيق المحمول

---

## 1. دعم ترويسة منع التكرار (Idempotency-Key Header) في مسارات التحويل والمدفوعات

- **المسار المستهدف:** `POST /api/v1/Orders/{id}/payments` و `POST /api/v1/Orders`
- **الداعي:** يقوم التطبيق المحمول حالياً بتوليد UUID فريد وتمريره في الترويسة `Idempotency-Key` لمنع تكرار قيد الدفعات أو الطلبات في حال انقطاع الشبكة أو إعادة الإرسال الآلية (Retry/Timeout).
- **العقد المقترح:**
  - قراءة الترويسة `Idempotency-Key: <UUID>` من الطلب الوارد.
  - تخزين مفتاح العملية في جدول معالجة الطلبات بالخادم مع نافذة زمنية (مثلاً 24 ساعة).
  - إذا تم استلام نفس المفتاح لعملية مكتملة مسبقاً، يُعاد نفس رد النجاح السابق مع كود HTTP 200 أو 201 دون خصم أو إضافة دفعة ثانية في دفتر الأستاذ.

---

## 2. تسجيل رمز الإشعارات (FCM Device Token Registration)

- **المسار المقترح:** `POST /api/v1/Users/me/device-token` أو `POST /api/v1/Notifications/register-device`
- **الداعي:** يمتلك التطبيق المحمول خدمة `NotificationService` التي تستخرج رمز Firebase Cloud Messaging (FCM)، ولكن لا يوجد Endpoint بالخادم لربط رمز الجهاز بحساب المستخدم الحالي.
- **جسم الطلب المقترح (Payload):**
  ```json
  {
    "deviceToken": "fcm_token_string_here",
    "platform": "Android", // or "iOS"
    "appVersion": "1.0.0"
  }
  ```
- **الاستجابة المتوقعة:**
  ```json
  {
    "success": true,
    "message": "تم تسجيل رمز الجهاز بنجاح"
  }
  ```

---

## 3. استرجاع قائمة الإشعارات السابقة (Notifications History)

- **المسار المقترح:** `GET /api/v1/Notifications`
- **المعاملات المقترحة:** `?PageNumber=1&PageSize=20&UnreadOnly=false`
- **الداعي:** يتيح للمستخدم استعراض الإشعارات التي فاتته عند إغلاق التطبيق ومراجعة تحديثات شحناته وسندات الدفع.
- **الاستجابة المقترحة:**
  ```json
  {
    "success": true,
    "data": {
      "items": [
        {
          "id": 1,
          "title": "تم انطلاق الشحنة",
          "body": "السائق في طريقه إلى موقع الصب للطلب #104",
          "orderId": 104,
          "isRead": false,
          "createdAt": "2026-11-19T20:00:00Z"
        }
      ],
      "totalCount": 1,
      "pageNumber": 1,
      "pageSize": 20
    }
  }
  ```

---

## 4. فلترة أنواع الخرسانة حسب المصنع مباشرة من الخادم

- **المسار المقترح:** `GET /api/v1/ConcreteTypes?factoryId={factoryId}`
- **الوضع الحالي:** التطبيق يستدعي `GET /api/v1/ConcreteTypes` فيجلب كافة الأنواع لكافة المصانع ثم يقوم بتصفيتها محلياً بـ `where((t) => t.factoryId == factoryId)`.
- **الداعي:** تقليل استهلاك البيانات وسرعة استجابة التطبيق، خصوصاً مع نمو عدد المصانع والأنواع.
