# RetroPlay AIR Companion (HARMAN AIR SDK)

تطبيق مرافق مستقل مبني بلغة **ActionScript 3** وموجّه لنظام **Android ARM64** باستخدام **HARMAN AIR SDK (Free Tier)**.

## قيود وملاحظات مهمة
- هذا المشروع يستخدم **HARMAN AIR SDK** (مغلق المصدر؛ الخطة المجانية تعرض شاشة بداية شعار HARMAN عند التشغيل).
- يدعم تحميل ملفات **ActionScript 3 (`.swf`)** الخارجية عبر `flash.display.Loader`، ولا يدعم ألعاب AS1/AS2.
- يتطلب تنزيل حزمة **HARMAN AIR SDK** الرسمية من https://airsdk.harman.com/download بعد الموافقة على اتفاقية الترخيص الخاصة بهم.

## خطوات البناء عبر GitHub Actions
1. ارفع هذا المشروع إلى مستودع جديد على GitHub (مثلاً `retroplay-air-companion`).
2. حمّل حزمة **HARMAN AIR SDK for Linux** من `https://airsdk.harman.com/download` وارفعها في مكان آمن أو أنشئ Secret في GitHub باسم `AIR_SDK_URL` يحتوي على رابط الحزمة، ثم شغّل سير العمل من تبويب **Actions**.
3. أو قم بتشغيل أوامر البناء التالية على جهازك/سيرفر Linux بعد فك ضغط AIR SDK في مجلد `air-sdk`:
```bash
./air-sdk/bin/amxmlc -configname=airmobile src/Main.as -output bin/Main.swf
cp src/Main-app.xml bin/Main-app.xml
./air-sdk/bin/adt -package -target apk-captive-runtime -storetype pkcs12 -keystore cert.p12 -storepass 123456 RetroPlayAirCompanion.apk bin/Main-app.xml -C bin Main.swf
```
