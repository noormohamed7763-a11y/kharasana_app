# سياسة الأمان — Security Policy

## الإبلاغ عن الثغرات الأمنية
إذا اكتشفت ثغرة أمنية في تطبيق **خرسانة (Flutter App)** (مثل تسريب توكنات الجلسة، تجاوز عزل الأدوار، أو كشف مفاتيح API):
- **لا تفتح Issue عامة** بتفاصيل الاستغلال.
- أبلغ فريق المشروع عبر **GitHub Private Vulnerability Reporting**.

## قواعد الأسرار
- يُمنع رفع `android/key.properties` أو `*.jks` أو `*.keystore` أو `env/*.json` أو مفاتيح Google Maps.
