# طلبات/ملاحظات لـ Infrastructure (Mahmoud) — TABMS-Front-Micro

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
