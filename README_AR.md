# لومورا LUMORA — أساس التطبيق

هذا المستودع يحتوي على تطبيق Flutter بواجهة عربية RTL داكنة باللون الأسود والفيروزي، مع تسجيل بالبريد الإلكتروني وكلمة المرور وتسجيل Google عبر Supabase OAuth.

## تشغيل المشروع
1. ثبّت Flutter SDK بإصدار Dart 3.3 أو أحدث.
2. من جذر المشروع نفّذ: `flutter pub get`
3. شغّل على جهاز Android: `flutter run`
4. لبناء APK تجريبي: `flutter build apk --debug`

## تسجيل الدخول بواسطة Google
1. افتح مشروع Supabase ثم Authentication ثم Providers ثم Google، وفعّل المزود.
2. أنشئ OAuth Client من نوع Web application في Google Cloud Console.
3. أضف رابط callback الذي يعرضه Supabase ضمن Authorized redirect URIs في Google Cloud.
4. ضع Google Client ID وClient Secret في حقول مزود Google داخل Supabase فقط، ولا تضعهما في التطبيق أو GitHub.
5. في Supabase Authentication URL Configuration أضف عنوان إعادة التوجيه التالي إلى Redirect URLs:
   `io.supabase.lumora://login-callback/`
6. يعالج تطبيق Android رابط العودة عبر intent-filter الذي يضيفه سير عمل البناء.

## الموجود حالياً
- واجهة تطبيق عربية واتجاه RTL.
- تبويبات الاكتشاف والمطابقة والمحادثات والملف الشخصي.
- تسجيل بالبريد الإلكتروني وكلمة المرور.
- زر متابعة باستخدام Google عبر Supabase OAuth.
- نموذج طلب وكالة يوضح أن إنشاء الوكالة لا يتم إلا بعد موافقة الإدارة.

## غير موصول بعد — لا تعتبره جاهزاً للإنتاج
- مكالمات الفيديو والمطابقة الحقيقية.
- رفع الصور والتخزين.
- المحفظة وشحن الرصيد وسجل المعاملات.
- إدارة الوكالات والموافقة الإدارية والرواتب الشهرية.
- أدوات الإبلاغ والحظر ولوحة الإدارة.

## قواعد المنتج المعتمدة
- التطبيق موجه للتواصل العالمي.
- الوكالات تُنشأ بطلب وموافقة الإدارة فقط.
- أرباح الوكالات تكون رواتب شهرية وفق شروط نشاط معلنة، وليست عمولات تلقائية.
- لا تُضاف مفاتيح API أو كلمات مرور إلى GitHub. استخدم إعدادات بيئة آمنة عند ربط الخدمات.

## ربط Supabase
1. استخدم Project URL وPublishable key الخاصين بمشروع LUMORA.
2. مرّر القيم عند التشغيل دون وضعها في ملفات Git:
   `flutter run --dart-define=SUPABASE_URL=YOUR_PROJECT_URL --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY`
3. لا تستخدم `service_role` أو Secret key داخل تطبيق Android.
