# TABMS-Front-Micro: Handoff

آخر تحديث: 10 ديسمبر 2026 (بعد تعديل Promote Source للـ push المباشر).
- `development` = `d026506`، `staging` = `2c7ace9`، `main` = `9d4f8ed`. الـ branches القديمة (`promote/*` و `experiment/shared-runtime-libraries`) اتمسحت.
- الفروق بين البرانشات (غير ملفات الـ ledger في `.promotion/`): development فيها Promote Source الجديد (push مباشر) وعلامات التست بتاعة POS و Secretary؛ staging فيها علامة تست POS بس؛ main من غير علامات. ملفات الـ workflows في staging و main لسه بالنسخة القديمة، علشان كده Promote Source يتشغّل من development.
- المتنشر: dev = shell + legacy `969ff4f`، pos + secretary `417079c` (علامات تست)؛ staging = POS `2c7ace9` (علامة تست POS)، shell + legacy + secretary `0db6ae2`؛ prod = shell + pos + secretary `9d4f8ed` (legacy لسه مش على prod: اتشغّل Build & Publish لـ legacy على main وفشل في خطوة الـ build لأن الـ runner اتوقف).

## المشروع في سطور
- الريبو: `D:\Projects\Tab-MS\TABMS-Front-Micro`، والـ remote: `TAB-ERP/TABMS-Front-Micro`.
- Angular 17.3 + pnpm 10 + Native Federation 17.1.8، Node 22.
- Apps: `shell` (host)، `pos`، `secretary`، `legacy` (كل الأنظمة اللي لسه ما اتقسمتش).
- المشروع الأصلي `TABMS-Front` مكمل لوحده، ومفيش sync.

## المشاركة
- runtime: Angular + `@tab/platform` بس (من الـ shell). build-time: `@tab/ui` و `@tab/api-*` و `@tab/export`.
- Native Federation بيستخدم نسخة الـ shell دايمًا ومن غير فحص نسخ؛ علشان كده فيه حارس توافق في الـ publish (تحت).

## الأداء
- Export برة platform، و xlsx/pdfmake/Amiri بيتحملوا وقت الـ export بس.
- الـ shell: manifest و remoteEntry بالتوازي ومرة واحدة لكل remote.
- `tools/shell-preload.mjs` (بيشتغل بعد build الـ shell): بيكتب `modulepreload-shim` لكل الـ 76 module اللي محتاجهم البداية، فيتحملوا مرة واحدة بدل موجات ورا بعض، ومفيش ملفات بتتحمل مرتين.
- `index.html`: preload لـ `/assets/config.json`.
- السيرفر: HTTP/2 + HTTP/3 (alt-svc) + zstd، وملفات الـ shell `immutable`.

| (live من الـ box، الـ app لحد ما يبدأ الـ login) | Micro قبل | Micro بعد | Monolith |
|---|---|---|---|
| Cold | 4.1–6.1 ث (3.30 MB) | 3.1–3.5 ث (1.60 MB) | 2.6–2.9 ث (1.42 MB) |
| Warm (زيارة تانية) | 1.18 ث | 1.29–1.36 ث (6 requests من الشبكة) | ~0.1 ث (0 requests) |
| فتح POS بعد البداية | 2.12 MB، 1.86 ث | 0.51 MB، ~1.5 ث | — |
| محلي (HTTP/2، RTT 150ms) cold | 2.23 ث | 1.43 ث | — |

- الـ warm أبطأ من الـ monolith لأن `remoteEntry.json` في الفولدرات المتنسخة `no-store` وملفات `/mfe/` من غير cache headers (طلب لـ «مهندس محمود» تحت)، وكمان es-module-shims بيعالج كل module في المتصفح (معماري، ما اتغيرش).

## Workflows (ثلاثة)
1. **Build & Publish**: push على development/staging/main → dev/staging/prod.
   - لكل app بيقارن الـ commit اللي live بالـ commit الحالي؛ عمره ما ينشر كود أقدم.
   - **حارس التوافق**: أي remote live (legacy كمان) لازم يكون مبني من نفس `libs/platform` و `federation.shared.js` و `pnpm-lock.yaml` بتوع الـ shell. لو مختلف بيتبني في نفس الـ release، والتفعيل اللي يسيب remote مش متوافق بيتمنع.
   - **legacy**: مش بيتنشر أوتوماتيك. لو التغيير بيأثر عليه بيتعمل build check بس (من غير نشر) والنشر بيستناه. النشر يدوي: systems = `legacy`.
   - الـ apps المبنية بتتفعل مع بعض (`micro-activate-set`).
2. **Promote Source** (development → staging → main): نظام أو أكتر أو all، والـ libs المطلوبة أوتوماتيك، و `git apply --3way`، و ledger في `.promotion/`.
   - **push مباشر للـ target branch، من غير PR ومن غير branches `promote/...`**: الـ workflow بيعمل commit للـ promotion فوق الـ target ويعمل push له على طول. بعده بيشغّل **Build & Publish أوتوماتيك** على الـ target (`systems=auto`)، لأن push معمول بتوكن الـ workflow مش بيشغّل workflows تانية.
   - **`dry_run` اختياري وافتراضيًا `false`**: لو اتعلّم، بيعرض الخطة وملخص الـ diff في job summary ومش بيعمل push.
   - **شغّله من `development`** (Use workflow from = development)، علشان يستخدم آخر نسخة من الـ workflow.
   - موافقة اختيارية لـ main: لو اتعمل GitHub Environment اسمه `promote-main` وفيه required reviewers، الـ promotion الحقيقي لـ main هيستنى الموافقة (الـ preview مش بيستنى).
   - **ملفات `.github/workflows` مش بتتنقل بالـ promotion (حتى مع all)، وده مقصود**: الـ GITHUB_TOKEN ممنوع يعدل workflows، والـ workflows بتتحكم في النشر للبيئات فلازم تتراجع من إنسان. بتظهر في الـ job summary تحت "Workflow files left out". انقلها يدوي: `git checkout -b wf origin/staging && git checkout origin/development -- .github/workflows && commit && push` ثم PR لـ staging (ونفس الكلام لـ main). مافيش حاجة بتتنشر غلط لأن الـ workflow القديم بيفضل شغال لحد ما الـ PR ده يتعمل merge.
3. **Rollback**: من برانش البيئة، `app@folder` واحد أو أكتر؛ الحارس بيمنع مجموعة مش متوافقة (مثلًا shell قديم لوحده).

## قواعد affected-apps
- app → نفسه. ui/api → اللي بيستخدموها. platform → shell + الـ consumers. ملفات عامة → الكل. legacy بس مع `--with-legacy`.

## إعدادات GitHub
- Environments: `dev` ← development، `staging` ← staging، `prod` ← main.
- Promote Source بيعمل push مباشر للـ target، فمش محتاج إنشاء PR من الـ Actions.

## نتائج التحقق (10 ديسمبر)
- Legacy على dev يدوي (`1.0.0-5cc2e3c`): nginx بيقدم `/mfe/legacy/<folder>/` صح (200، content-type سليم، 404 للملف الناقص). من نفس الـ shell اتحملوا: أنظمة legacy (dashboard/application/admin) و POS و Secretary، ونسخة Angular و `@tab/platform` واحدة (بتاعة الـ shell)، ومن غير أخطاء.
- Promote Source حقيقي: تعليق تجريبي في POS → PR #1 من الـ compare link → merge → Build & Publish على staging بنى pos بس. الرجوع: revert على development → PR #2 (الـ base من الـ ledger) → merge.
- Rollback على staging: shell قديم لوحده اتمنع (حارس التوافق)؛ pos لنسخة أقدم اتفعل.
- Hotfix على staging مباشر اتقبل (مش اتمنع)؛ وبعد الـ rollback الـ Build & Publish اليدوي نشر pos من جديد (`a82069b`).
- Excel/PDF من شاشات حقيقية على dev: **نجح** (10 ديسمبر) — **باستخدام access token متحقن** (مش من صفحة الـ login).
  - التوكن: طلب واحد لـ `connect/token` بنفس بارامترات امبارح + scope بتاع صفحة الـ login (من غير openid). الـ aud مش فاضي (Adminstration, HR, Inventory, POS, Secretary, ...) ومفيش 401.
  - Legacy (إدارة النظام → الشركات): Excel و PDF اتنزلوا من "المزيد → استخراج Excel/PDF" بعد تحديد الصف. العربي سليم (شركة النخبة للمقاولات والتجارة)، والـ PDF فيه Amiri-Regular و Amiri-Bold embedded. xlsx اتحمل وقت الـ Excel بس، و pdfmake/vfs_fonts/Amiri وقت الـ PDF بس (من `/mfe/legacy/1.0.0-5cc2e3c/`).
  - POS (طرق الدفع): Excel و PDF اتنزلوا، العربي سليم (نقدي، بطاقة)، Amiri embedded، ونفس lazy loading (من `/mfe/pos/1.0.9-6bbeabd/`).
  - ملاحظة: تصدير صف واحد من قائمة الصف (⋮) في الشركات طلّع headers بس من غير بيانات؛ التصدير من قائمة "المزيد" فوق الـ grid طلّع البيانات. يتراجع.
  - ملاحظة شكلية: عنوان العمود "اسم الشركة(EN)" في الـ PDF بيظهر "( NE )" بسبب اتجاه النص.
  - التنقل وهو signed-in: Legacy (إدارة النظام) → الرئيسية → POS → الرئيسية → السكرتير: كله اشتغل ومن غير أخطاء HTTP.
  - بيانات الدخول (Hisham، tenant Tab) شغالة على `connect/token` (password grant) بس **صفحة login بتاعة dev-auth بترفضها** "Invalid username or password!" حتى مع `__tenant` في الـ URL والـ cookie. محتاج فحص منفصل (إعداد صفحة الـ login / الـ tenant فيها).
  - اتجرب (بموافقة) حقن الـ access token من الـ password grant في localStorage بتاع dev-micro. الـ app قرا التوكن وبعت `Authorization`، بس الـ API رجّع 401: `invalid_token — The audience 'empty' is invalid`، وعمل logout ورجع لصفحة الـ login. السبب إن التوكن اتطلب بـ `scope=openid` بس، فمفيهوش audience؛ صفحة الـ login بتطلب scopes كتير (Adminstration HR Inventory POS Secretary ...).
  - اختبار المتصفح لكود الـ export نجح قبل كده (xlsx بالعربي، PDF فيه Amiri).
- اتصلح: الـ update-watcher كان بيقرا `/shell/<folder>/` (404 كل دقيقة) فبانر "إصدار جديد" ماكانش هيظهر للـ shell؛ دلوقتي بيقرا `/`.

## روابط نظيفة بدون نسخة الـ Shell (10 ديسمبر)
- المشكلة: الـ URL كان `/shell/<version>/admin/...` لأن `<base href>` بتاع الـ Shell منسّخ، والـ Router كان بيستخدمه.
- الحل (commit `969ff4f`): `APP_BASE_HREF = '/'` في `apps/shell/src/app/app.module.ts` (الـ Router من الجذر)، و `<base href="/shell/<version>/">` فاضل للـ assets. تفاصيل وسبب التصميم: القسم 25 في `TABMS-Front-Micro-Architecture-Development-AR.html`.
- تعديلات تابعة: `SystemRouteService.openInNewTab` بقى `window.location.origin + '/'` بدل `document.baseURI`؛ تحديد اللينك النشط في قوائم الـ Shell بـ `prepareExternalUrl()`. باقي استخدامات `baseURI`/`location.*` اتفحصت: `main.ts` (asset) فاضل، والباقي بيستخدم origin أو `serializeUrl` (مش محتاج تغيير).
- التحقق على dev (signed-in بتوكن متحقن): URL نضيف في Shell و Legacy و POS و Secretary، و deep link مباشر و refresh شغالين، back/forward نضيفين، الـ assets والـ remotes بتتحمل من `/shell/<v>/` و `/mfe/<app>/<v>/` فقط وبدون أخطاء HTTP، ومكتبات xlsx/pdfmake مش بتتحمل من غير export. رابط التاب الجديد (نفس تعبير `openInNewTab` الجديد، اتفتح بـ `window.open`): `/admin/Companies/...` نضيف وبيفتح signed-in. الـ `redirect_uri` ما اتغيرش.
- Rollback على dev: shell لوحده لنسخة أقدم اتمنع (الحارس)؛ رجوع للمجموعة الكاملة القديمة نجح ثم اترجعت المجموعة الجديدة. ملحوظة: الرجوع لـ shell قديم (قبل التغيير) بيرجّع الـ URLs المنسّخة لحد ما المجموعة الجديدة تتفعل تاني؛ أي rollback بين نسختين بعد التغيير ما بيغيّرش أي URL.
- الترقية: Promote Source (all) لـ staging (PR #3) ثم main (PR #4)، ونُشرت. staging و prod: base نضيف + deep link شغال. **prod auth (`auth.tab-erp.com`) بيرفض `redirect_uri` الخاص بـ `micro.tab-erp.com`** (تسجيل ناقص، مش من الكود) — الطلب في `infra-requests-ar.md` بند 4. لذلك فحص signed-in على staging/prod لسه.
- redirect اختياري للروابط القديمة `/shell/<v>/...`: `infra-requests-ar.md` بند 3.

## ملاحظات لـ Infrastructure («مهندس محمود») — في `infra-requests-ar.md` جنب الملف ده.

## المفتوح
- تصدير صف واحد من قائمة الصف (⋮): هل المفروض يطلع بيانات الصف؟
- فحص ليه صفحة login بتاعة dev-auth بترفض بيانات الدخول اللي `connect/token` بيقبلها.
- طلب الـ cache لـ nginx (اختياري للأداء).
