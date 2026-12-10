# طلبات/ملاحظات لـ Infrastructure («مهندس محمود») — TABMS-Front-Micro

مش متبعتة؛ محفوظة هنا علشان تتبعت لما يتقرر.

## 1) ملاحظة: Environment branch restrictions و workflows الـ Hetzner
في TABMS-Front-Micro الـ environments بقت تقبل برانش واحد بس: `dev` ← `development`، `staging` ← `staging`، `prod` ← `main`.
كل تشغيلات `Deploy dev/staging/prod to Hetzner` اللي فاتت كانت من البرانش المطابق، فمفيش تعارض فعلي لحد دلوقتي.
بس الـ workflows دي بقت يدوي، والتشغيل اليدوي بيختار `development` افتراضيًا؛ لو `deploy.yml@v1` بيستخدم الـ GitHub environment، تشغيل staging/prod من development هيترفض.
المطلوب: عند التشغيل اختار "Use workflow from" = `staging` أو `main` حسب البيئة. مفيش تعديل مطلوب في الـ workflows.

## 2) طلب (اختياري، أداء الزيارات المتكررة): cache headers في nginx
لكل البيئات (dev-micro، staging-micro، micro):
1. الملفات تحت `/mfe/<app>/<version>/` تتقدم بـ `Cache-Control: public, max-age=31536000, immutable` زي ملفات الـ shell (دلوقتي من غير cache headers).
2. `remoteEntry.json` جوه فولدر متنسخ (`/shell/<version>/` و `/mfe/<app>/<version>/`) نفس الكلام، لأن اسم الفولدر هو النسخة (دلوقتي `no-store`).
3. يفضل `no-store`/`no-cache` لـ `/assets/federation.manifest.json` و `index.html` على `/` بس.
الأثر المتوقع: الزيارة التانية تنزل من ~1.3 ث وحوالي 6 requests للشبكة لأقل بكتير. مفيش تغيير في أوامر السيرفر أو طريقة النشر.

## Legacy
نشر legacy على dev اشتغل من غير أي تعديل في السيرفر أو nginx.

## 3) طلب اختياري منفصل: redirect للروابط القديمة اللي فيها نسخة الـ Shell
بعد ما الـ URLs بقت نضيفة (`/admin/...`)، الروابط والـ bookmarks القديمة اللي على الشكل `/shell/<version>/<route>` بترجّع 404 (الملفات الفعلية تحت `/shell/<version>/` زي ما هي).
المطلوب (لكل البيئات): أي GET تحت `/shell/<version>/<path>` ومش ملف موجود يتحوّل 301 لـ `/<path>`. من غير تغيير في الملفات المنسّخة (immutable) ولا في `/` و `/assets/federation.manifest.json`.
نص الطلب: «مهندس محمود: طلب اختياري لـ TABMS-Front-Micro (dev/staging/prod): أي طلب تحت `/shell/<version>/<route>` مش ملف موجود يتحوّل 301 لـ `/<route>` بدل 404، علشان الروابط القديمة اللي فيها نسخة الـ Shell. الملفات الفعلية تفضل زي ما هي.»

## 4) ملاحظة: prod auth (`auth.tab-erp.com`) مش بيقبل `https://micro.tab-erp.com/auth-callback`
الـ authorize لـ `client_id=TABMS_Front_Prod` بـ `redirect_uri=https://micro.tab-erp.com/auth-callback` بيرجّع `Error?httpStatusCode=400`، زيه زي redirect_uri غير مسجّل (`example.invalid`)، بينما staging و dev بيقبلوا نظيرهم. الـ redirect_uri في الكود ما اتغيرش (origin + `/auth-callback`)، فده تسجيل ناقص في prod.
نص الطلب: «مهندس محمود: لتطبيق `TABMS_Front_Prod` في `auth.tab-erp.com` من فضلك سجّل `https://micro.tab-erp.com/auth-callback` في Redirect URIs و `https://micro.tab-erp.com` في Post-logout redirect URIs (زي dev و staging).»
