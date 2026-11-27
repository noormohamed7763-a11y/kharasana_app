<#
.SYNOPSIS
    بناء إصدار Android مقسّم حسب المعمارية (Split-per-ABI) لتقليل حجم الـ APK لبيئة اليمن.
#>
param(
    [string]$EnvFile = "env/prod.json"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $EnvFile)) {
    throw "ملف البيئة غير موجود: $EnvFile — انسخ env/prod.json.example إلى $EnvFile وحدد API_BASE_URL الحقيقي."
}

Write-Host "بناء حزم APK منفصلة لكل معمارية (armeabi-v7a / arm64-v8a / x86_64) ..." -ForegroundColor Cyan
flutter build apk --release --split-per-abi --dart-define-from-file=$EnvFile

Write-Host "`nأحجام حزم APK الناتجة:" -ForegroundColor Green
Get-ChildItem "build\app\outputs\flutter-apk\*.apk" | ForEach-Object {
    "{0,-45} {1,8:N2} MB" -f $_.Name, ($_.Length / 1MB)
}
