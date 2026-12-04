# دليل المطور (Developer Guide) — `kharasana_app`

## 1. المتطلبات
- `Flutter SDK 3.38.7` (`Dart 3.10.7`)
- Android Studio / Xcode (حسب منصة التشغيل)
- خادم `Kharasana.API` يعمل محلياً أو عن بُعد

## 2. الإعداد من الصفر (Clean Clone)
```powershell
git clone <repo-url>
cd kharasana_app
flutter pub get
```

## 3. فحص الجودة والاختبارات (مجرَّب ومتحقق منه)
```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
```

## 4. التشغيل المحلي والبناء
```powershell
# محاكي أندرويد (يتصل افتراضياً بـ http://10.0.2.2:5000/api/v1)
flutter run

# ربط بخادم محدد
flutter run --dart-define=API_BASE_URL=https://<your-api-host>/api/v1

# بناء نسخة إنتاجية (Release APK)
flutter build apk --release --split-per-abi `
  --dart-define=APP_ENV=prod `
  --dart-define=API_BASE_URL=https://<your-api-host>/api/v1
```

## 5. إعدادات اختيارية (Firebase / التوقيع)
- لتفعيل إشعارات FCM على Android، ضع ملف `android/app/google-services.json` محلياً (مُستثنى في `.gitignore` ولا يُرفع إلى Git).
- لإصدارات Google Play، راجع [RELEASE_CHECKLIST.md](../RELEASE_CHECKLIST.md) وملف `.github/workflows/flutter_ci.yml`.
