<div dir="rtl" markdown="1">

# خطة فصل نشر الفرونت (Micro-Frontends) — Tab-MS

> **النوع:** خطة معمارية عالية المستوى (الـ «ماذا» ثم «كيف» باختصار). ليست تصميمًا تفصيليًا ولا تنفيذًا.
> **أُعدّت لـ:** م. هشام — **التاريخ:** 2026-12-03 — **آخر تحديث:** 2026-12-06 (قرارات م. هشام الجديدة) — سبقه 2026-12-03 بعد مراجعة حزمة `TAB-Frontend-Migration` (انظر §11).
> **وثائق مرافقة:** [سير عمل المبرمج بعد الفصل](Developer-Workflow-After-Split.md) — [سيناريوهات الرفع في الريبوهات المنفصلة](Release-Scenarios-MultiRepo.md) (للمقارنة؛ قرار الريبو لم يُغلق بعد، والتوصية ريبو واحد).
> **النطاق:** الخطة على **Tab-MS-Front** فقط. نظام الذهب مشروع منفصل تمامًا (دومين خاص وعدة أنظمة مستقلة) وهو **خارج النطاق**.
> **ملاحظة مهمة:** لا يوجد في الريبو أي تنفيذ لهذه الخطة بعد. وهي **تبني على** حزمة تخطيط سابقة موجودة فعلًا في [`docs/Project-Documentation/TAB-Frontend-Migration`](../TAB-Frontend-Migration/START_HERE.md) (قرارات ADR-01..07)، وتوافقها في الأغلب، وتوضّح أين أختلف أو أضيف. أهم اختلاف عن ADR-03/04: **ريبو واحد قرار نهائي**؛ فصل الريبوهات وحزم npm الخاصة **غير مخطّط**.

---

## 0) الملخص

1. **الهدف الأساسي: نشر مستقل لكل نظام** في الفرونت — الفريق نفسه (3 مطورين) يعمل على الكل.
2. **التوصية:** **Shell** صغير + **Remote** لكل نظام بتقنية **Native Federation** (المرشح الأول لأن البناء عندنا esbuild)، مع **Webpack Module Federation** بديلًا إن فشل الـ POC.
3. **التوصية: ريبو واحد / workspace واحد** (بنمط Nx أو Angular workspace مع libs). كل remote له بناء وصورة ونشر مستقل عبر CI بفلاتر المسار. قرار الريبو لم يُغلق؛ للمقارنة: [سيناريوهات الرفع في الريبوهات المنفصلة](Release-Scenarios-MultiRepo.md).
4. **دومين واحد ومسارات** (`/hr-system`, `/gl` …)؛ لا دومين لكل نظام.
5. **توكن واحد ولوجن واحد** يملكهما الـ Shell؛ و**SignalR (WebSocket) وBroadcastChannel** اتصال/قناة مشتركة من الـ Shell.
6. **البنية:** كل البيئات بما فيها الإنتاج على **Hetzner** (Caddy مع WAF + Docker compose يديره الأدمن).
7. **تحديث النسخة (موافق عليه):** الـ Shell يتحقق دوريًا من manifest الإصدارات ويعرض تنبيهًا غير قاطع «تتوفر نسخة جديدة، حدّث الصفحة». الملفات المهشَّشة تُبقي الجلسات القديمة تعمل حتى التحديث. الوضع الحالي والكاش: انظر أسفل قرارات محسومة.
8. **التشغيل المحلي:** الـ Shell + نظامك فقط؛ البقية من dev المنشور.
9. **الهجرة تدريجية (Strangler) وبشريحة رأسية:** تدقيق خفيف → POC → «تجهيز الأرض» بتغييرات آمنة تُنشر وحدها → Shell + أول remote → CI/manifest → موجات. طريقة ونظام التجربة **مؤجَّلان للمرحلة القادمة**. لا نمس HR إلا في الآخر.
10. **ليس كل نظام ملزَمًا بأن يصير remote** (انظر قرار م. هشام في §9).

### قرارات محسومة (إجابات م. هشام — 2026-12-03 و2026-12-06)

| القرار | التفصيل |
|---|---|
| **ريبو واحد** | الهدف النشر المستقل لا فصل الفرق. Workspace واحد (Nx أو Angular workspace + libs). كل remote: بناء/صورة/نشر مستقل، CI بفلاتر المسار. التوصية ما زالت ريبوًا واحدًا. سيناريوهات الرفع لو اخترنا ريبوهات: [Release-Scenarios-MultiRepo.md](Release-Scenarios-MultiRepo.md). القرار لم يُغلق. |
| **تحديث النسخة للمستخدم** | **موافق عليه.** الـ Shell يتحقق دوريًا من manifest الإصدارات، ويعرض تنبيهًا غير قاطع: «تتوفر نسخة جديدة، حدّث الصفحة». ملفات الـ remotes ثابتة ومُهشَّشة؛ الجلسة المفتوحة تبقى تعمل حتى يحدّث المستخدم. لا إعادة تحميل قسرية. (الوضع الحالي ومكسب سريع: أسفل الجدول.) |
| **البنية** | كل البيئات بما فيها الإنتاج على Hetzner: **Caddy (WAF)** + Docker compose يديره الأدمن. |
| **الـ Gateway (Caddy)** | **مؤكد:** الأدمن ينفّذ المسارات عند الطلب. عند مرحلة النشر نطلب: مسار Caddy لكل remote (مثل `/mfe/hr/` → الحاوية أو الملفات الثابتة) وإدخالات في `pipelines.yml`. |
| **نظام التجربة (Pilot)** | الاتفاق على الطريقة والنظام **مؤجَّل للمرحلة القادمة**. |
| **النطاق** | **الوحدات داخل Tab-MS-Front فقط** (`src/app/tabms/pages`): hr-system, gl, inventory, inventory-system, pos-system, fixed-asset, work-orders, real-estate, marketing, secretary, self-services, tm-system, zatca, desktop-dashboard. أما admin وtab-administration وaccount-settings فغالبًا تبقى في الـ Shell، وكذلك المسارات التجريبية (demos…). **المشاريع المنفصلة أصلًا** (RealEstate وCommunication كريبوهات مستقلة) و**نظام الذهب**: خارج النطاق تمامًا. |
| **مكتبات الـ API** | **مكتبة workspace لكل backend** (`libs/api/hr`, `gl`, `inv`, `pos` … بحسب مفاتيح `environment`: `apiUrlHR/GL/Inv/POS/FA/RE/Sec/SS/TM/Zatca/Marketing/DesktopDashboard`) تحوي الـ models وخدمات HTTP **بلا حالة**. ليست مكتبة واحدة كبيرة، و**لا تُشارَك بـ Federation** (تُدمج في كل تطبيق يستوردها). وتحديثها يكون **كودًا في نفس الريبو** وليس عبر `npm`. التفاصيل: [سير العمل](Developer-Workflow-After-Split.md). |
| **ترقية Angular** | **بعد الفصل** (محسوم). نفصل أولًا على 17.3 ثم نرقّي. |
| **أي الوحدات تصير remotes** | يقرره م. هشام **لاحقًا** (مع طريقة الـ Pilot). |

**الوضع الحالي — تحديث النسخة والكاش (قبل تنفيذ التنبيه):**
- لا يوجد Service Worker ولا فحص إصدار اليوم.
- الـ Dockerfile يشغّل `http-server dist` **بدون** `-c`؛ الافتراضي الشائع لكاش المتصفح نحو ساعة، بما فيها `index.html`. لم يُتحقق من ترويسات Caddy أمام الحاوية (قد تزيد أو تنقص الكاش).
- إعداد `development` في `angular.json` فيه `outputHashing: "none"` (وكذلك `local`)؛ بينما `production` و`staging` و`dev-optimized` تستخدم `"all"`. بيئة dev المنشورة (`BUILD_CONFIGURATION=development`) قد تبقي `main.js` قديمًا حتى تحديث قسري.
- `nginx/default.conf` يضع `no-cache` لـ `index.html` بشكل صحيح، لكن الـ Dockerfile **لا يستخدمه** (يشغّل http-server).
- **مكسب سريع** (مستقل عن فصل الـ Federation، ويُنفَّذ عند الاتفاق): `Cache-Control: no-cache` لـ `index.html` في السيرفر الفعلي + تفعيل hashing على إعداد `development` (مثل `outputHashing: "all"`).

---

## 1) الأهداف

### 1.1 أهدافك (كما فهمتها بعد التنقيح)

| # | الهدف | هل هو منطقي؟ | لماذا (سطر) |
|---|---|---|---|
| A1 | **نشر مستقل لكل نظام/موديول** في الفرونت | ✅ الهدف الرئيسي | نشر HR لا يجب أن يلمس GL أو POS. |
| A2 | **دومين واحد بمسارات** (`/hr-system`…) | ✅ | يحافظ على نفس الـ origin فيتشارك التخزين والـ cookies بلا CORS. |
| A3 | **لوجن واحد وتوكن OpenIddict واحد** | ✅ | تجربة SaaS واحدة؛ الـ Shell يملك الـ OAuth. |
| A4 | **تخزين مشترك + BroadcastChannel + SignalR (WebSocket)** | ✅ | نفس الـ origin يعطي التخزين مجانًا؛ SignalR اتصال واحد يوفر الموارد. |
| A5 | **مكتبة مشتركة** (layout, themes, controls…) بلا copy-paste | ✅ | تفادي تكرار الكود؛ وهي أكبر جزء في العمل (انظر §6). |
| A6 | **تشغيل محلي خفيف** على جهاز محدود الذاكرة | ✅ | `ng serve` الحالي ≈ 7GB؛ نريد تشغيل نظامك فقط. |
| A7 | **ملفات إعدادات/Environment مشتركة** | ✅ مع تعديل | الأفضل أن تكون **إعدادات وقت التشغيل** (`config.json`) لا ملفات build (§5.5). |

**تنقيح مهم على A1:** عبارتك «لو نشرنا الفرونت لازم ننشر الباك» لها سببان: (1) كل الفرونت ملف واحد — وهذا ما تحله الخطة، و(2) **تعاقد الـ API**: لو تغيير فرونت يحتاج تغييرًا في الباك فسيبقى النشر مرتبطًا. الحل الثاني ليس معماريًا في الفرونت بل **انضباط توافق خلفي** (أضف قبل أن تحذف: expand → migrate → contract). سأذكره كهدف مضاف (B9).

### 1.2 أهداف مضافة (احترافية وشائعة)

| # | الهدف المضاف | لماذا (سطر) |
|---|---|---|
| B1 | **توافق الإصدارات بين الـ Shell والـ Remotes (Contracts)** | بدونه يكسر نشر Shell جديد الـ Remotes القديمة. |
| B2 | **رجوع (Rollback) لكل موديول لوحده** | الرجوع يجب أن يكون تغيير سطر في manifest لا إعادة بناء. |
| B3 | **عزل الأعطال (Fault isolation)** | فشل تحميل HR لا يُسقط الـ Shell؛ تظهر واجهة بديلة ورسالة. |
| B4 | **Singletons تُحمَّل مرة واحدة** (Angular, UI libs, ngx-translate, OAuth) | نسختان من Angular = أعطال DI غامضة وحجم مضاعف. |
| B5 | **CI لكل موديول بفلاتر المسار (path filters)** | تعديل HR لا يبني GL؛ يوفر وقتًا وذاكرة. |
| B6 | **صلاحيات وقائمة مركزية** | الـ Shell يقرر ما يظهر؛ والـ Backend هو الحَكَم الأمني. |
| B7 | **الأداء وكسر الكاش (cache busting)** | ملفات بأسماء/مسارات مُصدَّرة (versioned) فلا يرى المستخدم نسخة قديمة. |
| B8 | **المراقبة لكل موديول** (أي إصدار منشور الآن؟ أين الأخطاء؟) | تشخيص أسرع؛ عندنا Grafana/Loki للباك ويمكن إضافة الفرونت. |
| B9 | **توافق خلفي للـ API** (expand/contract) | يفك ارتباط نشر الفرونت بنشر الباك فعليًا. |
| B10 | **هجرة تدريجية (Strangler) بنظام تجريبي أولًا** | تقليل المخاطرة؛ لا إعادة كتابة شاملة. |
| B11 | **حدود بين الأنظمة (Ownership)** | حتى مع فريق واحد: قواعد lint/CODEOWNERS تمنع استيراد سورس نظام من آخر. |

---

## 2) ما رأيته فعلًا في الريبو والتوثيق (حقائق مؤكدة)

مصدر كل بند بين قوسين. (قُرئت الملفات للقراءة فقط.)

| الحقيقة | المصدر |
|---|---|
| تطبيق Angular **واحد**، **Angular 17.3.10**، وبناء `browser-esbuild`، و`tsconfig` بـ ES2022 | `Tab-MS-Front/package.json`, `angular.json` |
| لا يوجد `nx.json` ولا `project.json` ولا `module-federation`/`native-federation` في الريبو | بحث في جذر الريبو |
| أنظمة كثيرة تحت `src/app/tabms/pages/` (hr-system أكبرها بـ ≈549 ملف ts، ثم gl، admin، work-orders، tab-administration…) | عدّ الملفات |
| الراوتر الرئيسي `app-routing.module.ts` يستعمل `loadComponent`/lazy، وحراس: `AuthGuard`, `PermissionGuard`, `SystemRouteGuard` | `app-routing.module.ts` |
| التوكن: `OAuthService` من `angular-oauth2-oidc` مع **`setStorage(localStorage)`**؛ والحارس يفحص `localStorage['access_token']` (أي **localStorage وليس session**) | `services/Auth/auth2Service.service.ts`, `@theme/helpers/auth.guard.ts` |
| **SignalR** بـ `transport: HttpTransportType.WebSockets` في خدمة واحدة | `services/global/signalr-manager.service.ts` |
| **BroadcastChannel** مستعمل: `data-updates` (في `BaseHttpService`)، و`announcement-updates`، و`engagement-survey-updates` | بحث في الكود |
| ملفات `environment.*.ts` تُستبدل وقت البناء (`fileReplacements`) وتحوي عناوين كل الـ APIs (`dev-hr-api…`, `dev-gl-api…` …) و`SystemBaseUrls` لكل نظام و`redirectUri = https://dev-app.tab-erp.com/auth-callback` و`scope` يضم كل الأنظمة | `src/environments/environment.dev.ts` |
| **الـ Dockerfile:** `node:18-alpine`، `npm ci --legacy-peer-deps`، بناء بـ `BUILD_CONFIGURATION` (development/staging/production) بذاكرة 6GB، ثم تشغيل `http-server` | `Dockerfile` |
| يوجد أيضًا `nginx.conf` و`nginx/default.conf` (gzip، كاش سنة للملفات ذات الـ hash، `no-cache` لـ `index.html` و`config*.json` والترجمة، وfallback للـ SPA) | `nginx/default.conf` |
| **النشر:** workflows مولَّدة (`hetzner-dev/staging/prod.yml`) تستدعي `TAB-ERP/infrastructure/.github/workflows/deploy.yml@v1` بصورة واحدة `tabms-web`، تُولَّد من `services/pipelines.yml` في ريبو infrastructure (لا تُعدَّل يدويًا) | `.github/workflows/hetzner-dev.yml` |
| التشغيل على Hetzner بـ Docker compose يديره أدمن منفصل؛ الوصول للداتا بيز وGrafana عبر WireGuard؛ اللوجات في Loki. **(قرار 2026-12-03، لم يُراجع في ملفات infra):** كل البيئات بما فيها الإنتاج على Hetzner، والـ gateway هو Caddy مع WAF | `docs/_HTZNER/handover.txt`, `Project-Documentation/Hetzner/loki-search.md`, `LOGS-GUIDE-HETZNER.md`؛ Caddy/الإنتاج من إجابة م. هشام |
| الصلاحيات: على سجل `TABSystemMenu` بست قيم (access/insert/edit/delete/print/export)، تُدمج في الـ Backend، والواجهة تستلم الصلاحية الفعلية؛ `PermissionGuard` على كل route | `Tab-MS-Front/docs/handbook/architecture/permissions.md` |
| سلسلة الشاشة: `TABSystemMenu → pageurl/menuId → Router → GetById → menukey/pageparameters → SessionWrapperService → FieldDictionary → Base Components → BaseHttpService → API` | `TAB-Frontend-Migration/01-Team-AR/01-AS-IS.md`, handbook |
| توجد اعتمادات **عابرة للأنظمة**: مسارات `:module/employees-basic/:id` تستورد شاشات HR | `01-AS-IS.md` |
| الراوتر الرئيسي يحمّل كل نظام بـ `loadChildren` لوحدة NgModule مستقلة (hr-system, gl, inventory, pos-system, work-orders, zatca, marketing, fixed-asset, secretary, tm-system, desktop-dashboard, admin, tab-admin, self-services, real-estate) — أي أن خط الفصل موجود أصلًا | `app-routing.module.ts` |
| مسارات عامة مشتركة بين الأنظمة: `:module/employees-basic/:id` و`:module/departments-basic/:id` و`:module/interactive-reports/:id` و`custom-report/:id` | `app-routing.module.ts`, `tabms/routing/shared/*` |
| **كود النظام الواحد موزّع على 3 مجلدات:** `tabms/pages/<system>` و`tabms/services/<system>` و`tabms/models/<system>` | هيكل المجلدات |
| الاستيراد المباشر بين صفحات الأنظمة (`pages` → `pages`) **قليل جدًا** (≈ 7 على الأكثر، أغلبها work-orders → hr-system). لكن الأنظمة تستورد **services/models** لـ HR: admin (16 ملفًا)، work-orders (9)، fixed-asset (8) | فحص imports (grep، ليس AST) |
| **المشترك يعتمد على business:** مكوّنات `components/{base,global,shared}` تستورد صفحات (2) و services/models أنظمة (admin 18، hr-system 11، secretary 1) — مثال: `payroll-readiness-badge` يستورد dialog من صفحات HR | فحص imports |
| **510 ملفًا** تستورد `environment` مباشرة (484 منها في `tabms/services`) | فحص imports |
| الترجمة تُدمج وقت البناء: `CustomTranslateLoader` يستورد 7 ملفات JSON (ar≈507KB، en≈404KB…) داخل الـ bundle ⇒ **تعديل نص واحد في أي نظام يستلزم نشر الفرونت كله** | `demo/shared/custom-translate-loader.ts`, `assets/i18n` |
| `/assets/config.json` + `AppConfigService` + `APP_INITIALIZER` **موجودة فعلًا** (تُستعمل الآن لمفتاح AG Grid وغيره) | `app-config.service.ts`, `app.module.ts` |
| ترتيب الـ interceptors الستة مسجّل مرة واحدة في `AppModule` (Session → Stimulsoft → BasicAuth → HrContext → Error → RateLimitRetry). `HrContextInterceptor` اسمه HR لكنه يخدم HR/WO/GL/FA/POS | `app.module.ts`, `@theme/helpers/hr-context.interceptor.ts` |
| أصول عامة تُحمَّل في الـ Shell فقط: `scripts: apexcharts.min.js` و`styles` (PrimeNG theme، AG Grid، Material overrides…) | `angular.json` |
| الـ builder الحالي `@angular-devkit/build-angular:browser-esbuild` (قديم/توافقي) — و`defaultConfiguration` للبناء `production` | `angular.json` |
| حزمة تخطيط سابقة تقترح Native Federation أولًا، ومكتبات `@tab-erp/*`، وmanifest للنشر والرجوع، و9 مراحل بحدود 16 أسبوعًا، وتحدد حالتها: **«Phase 0 لم يبدأ»** | `TAB-Frontend-Migration/*` (START_HERE, 02-Architecture, 03-Shared-Platform, 04-Deployment, 05-Roadmap, 03-Tracking/DECISIONS+STATUS) |

---

## 3) البدائل ومقارنتها

| البديل | الفكرة | مزايا | عيوب | الحكم |
|---|---|---|---|---|
| **0. الوضع الحالي + Lazy Loading** | تطبيق واحد، أنظمة lazy | لا عمل إضافي | نشر واحد لكل شيء — لا يحقق الهدف | ❌ |
| **1. Native Federation (Shell + Remotes)** | الـ Shell يحمّل remotes وقت التشغيل عبر ES Modules/Import Maps، ويشارك Angular | نشر مستقل حقيقي؛ تجربة واحدة بلا reload؛ متوافق مع esbuild | تقنية أحدث؛ يلزم POC مع Angular 17 والمكتبات الثقيلة | ✅ **موصى به** |
| **2. Webpack Module Federation** | نفس الفكرة بأدوات Webpack 5 | الأنضج والأوسع استعمالًا | يحتاج الرجوع لـ Webpack builder (نحن esbuild) | 🔄 بديل عند فشل POC |
| **3. تطبيقات مستقلة بمسارات (Path-routed apps)** | كل نظام تطبيق Angular منفصل خلف gateway على نفس الدومين | الأبسط تقنيًا؛ نشر مستقل؛ سابقة خارج نطاقنا (RealEstate / Communication ريبوهات منفصلة أصلًا) | إعادة تحميل كامل عند التنقل؛ تكرار Shell/Layout في كل تطبيق؛ تفاوت الإصدارات | 🟡 مقبول لأنظمة بعيدة عن البقية |
| **4. Nx / monorepo مع affected builds فقط** | بناء واختبار ما تغيّر فقط داخل الريبو الواحد | يسرّع CI ويضبط حدود المكتبات | **لا ينشر مستقلًا** وحده؛ يُكمّل Federation | ➕ مكمّل أساسي للـ workspace الواحد |
| **5. iframes** | كل نظام داخل iframe | عزل تام | تنقل/توكن/SignalR/UX صعبة ومُحبطة | ❌ |
| **6. Web Components / Single-SPA** | تغليف كل نظام | مرونة بين الأطر | تعقيد زائد لفريق Angular فقط | ❌ غير لازم |

**قراري:** (1) مع (4) كمكمّل أساسي: الريبو واحد (Nx أو Angular workspace + libs)، والنشر مستقل لكل remote. و(3) لا نبدأ به، لكنه **خطة الطوارئ** لو واجهنا مكتبة لا تقبل المشاركة.

---

## 4) المعمارية المقترحة (الـ «ماذا»)

```mermaid
graph TD
  U[المتصفح: دومين واحد] --> GW[Caddy WAF على Hetzner]
  GW -->|/ و /hr-system و /gl ...| SH[Shell SPA]
  GW -->|/mfe/hr/releases/1.3.0/...| ART[(ملفات static ثابتة لكل إصدار)]
  SH --> MF[manifest.json: أي إصدار لكل نظام]
  SH -->|يحمّل وقت التشغيل| HR[Remote: HR]
  SH -->|يحمّل وقت التشغيل| GL[Remote: GL]
  SH -->|يحمّل وقت التشغيل| POS[Remote: POS]
  SH --- CORE[(Shared runtime: Angular, Router, OAuth, Translate, SignalR, Session)]
  HR --- CORE
  GL --- CORE
  POS --- CORE
  HR --> HRAPI[HR API + DB]
  GL --> GLAPI[GL API + DB]
  POS --> POSAPI[POS API + DB]
  SH --> AUTH[OpenIddict dev-auth...]
```

### 4.1 المسؤوليات
- **Shell:** الإقلاع، اللوجن/اللوجاوت، `auth-callback`، تجديد التوكن، سياق (tenant/user/branch)، قائمة الأنظمة والقائمة الجانبية، الصلاحيات، الـ layout/theme/اللغة والاتجاه، الإشعارات، SignalR، الـ HTTP interceptors، قراءة الـ manifest، واجهة الأعطال.
- **Remote (لكل نظام):** شاشاته وخدماته وDTOs وترجماته وأصوله فقط، ويكشف **نقطة دخول routes واحدة ثابتة**.
- **قاعدة:** لا remote يستورد سورس remote آخر. المشترك يمرّ بالمكتبة المشتركة أو بعقد (contract).

### 4.2 المكتبة المشتركة (A5)
- نقسمها لحزم بحدود واضحة (مقترح الحزمة السابقة، يُدمج حسب الـ dependency graph): `contracts`, `config`, `runtime`(session/events), `auth`, `data-access`(BaseHttpService), `ui`(layout/theme), `controls`(lookup/autocomplete), `metadata`(Field Dictionary/menu), `grid`, `forms`(Base Entry), `reporting`, `charts`, `localization`.
- **القاعدة الذهبية:** المكتبات المشتركة **لا تستورد أي نظام business** (اتجاه واحد للاعتماد).
- **أين تسكن؟** **داخل نفس الريبو** (workspace libs بحدود مفروضة بـ ESLint أو Nx) — التوصية أن تبقى هنا لأن الفريق واحد (3 مطورين) والهدف نشر مستقل لا ملكية منفصلة. تتعدل المكتبة والنظام في PR واحد. توافق الإصدارات يبقى بحدود SemVer داخل الـ workspace. حزم GitHub Packages وفصل الريبوهات **غير مخطّطين** (اختياري بعيد فقط إن كبر الفريق). هنا نختلف عن ADR-03/04 في الحزمة السابقة.
- **قبل الاستخراج (من فحص الكود):** (1) نجمع كود كل نظام في مكان واحد (`pages` + `services` + `models`) كي يصير وحدة قابلة للنقل، (2) نعكس الاعتماد: المشترك لا يستورد business — اليوم 2 صفحات + ≈29 services/models (انظر §2)، (3) services/models المشتركة بين الأنظمة (مثل HR المستعملة في admin وwork-orders وfixed-asset) تنتقل إلى مكتبة مشتركة أو تُكشف بعقد.
- **مكتبة API لكل backend (قرار 2026-12-06):** `services/<sys>` + `models/<sys>` ← `libs/api/<sys>`. بلا حالة ⇒ تُدمج داخل كل تطبيق يستعملها ولا تُشارَك بـ Federation. الـ `BaseHttpService` (فيه `BroadcastChannel`) يبقى في مكتبة المنصة المشتركة لا في مكتبة API.
- **الحجم الحقيقي للعمل:** الـ Base Components (حوالي 252 ملفًا) والـ Global Components (191) تشبه «منصة» وليست «مكتبة صغيرة»؛ استخراجها هو **أكبر وأخطر** جزء — وليس إعداد الـ Federation نفسه.

### 4.3 الـ Singletons (B4)
- يُشارَك مرة واحدة: `@angular/*` (core/common/router/forms/animations)، RxJS، Zone، `angular-oauth2-oidc`، `@ngx-translate/core`، ومكتبة الأوامر/الجلسة الخاصة بنا.
- **لا `shareAll` عشوائي.** المكتبات الثقيلة (AG Grid + ترخيصه، Kendo، Material، ECharts/Highcharts/amCharts، Stimulsoft) تُختبر **واحدة واحدة** وتُحمَّل عند الحاجة؛ ما لا يحتاج هوية مشتركة يمكن أن يختلف إصداره بين الـ Remotes.
- **قيد الإصدار:** كل الأنظمة على **Angular 17.3.x نفسه**. الترقية = قرار منصة للجميع في وقت واحد، وليست لكل موديول، وتتم **بعد الفصل** (قرار محسوم). (غير مؤكد: نسخة الـ Native Federation المطابقة لـ Angular 17 — تحدَّد في الـ POC.)

### 4.4 الترجمة i18n
`ngx-translate` خدمة واحدة للـ Shell. **اليوم الترجمة داخل الـ bundle** (ar≈507KB وen≈404KB)، فتعديل نص في أي نظام = نشر كامل — وهذا يناقض الهدف. الحل: ملفات ترجمة **تُحمَّل وقت التشغيل** لكل نظام (JSON خارج الـ bundle، بكاش `revalidate` أو بإصدار)، يسجّلها كل remote بـ **namespace** مع سياسة تعارض المفاتيح. لا نعيد إنشاء `TranslateService` داخل remote. ترجمة قاعدة البيانات وField Dictionary تبقى كما هي.

---

## 5) كيف نغطي تحدياتك

### 5.1 تجربة المستخدم (دومين/توكن/تخزين/SignalR)
| الموضوع | الحل الشائع |
|---|---|
| دومين واحد | الـ gateway يوجّه `/hr-system/*` للـ Shell (SPA fallback)، و`/mfe/<system>/releases/<ver>/*` لملفات static. أي ملف JS مفقود يرجع **404** وليس `index.html`. |
| لوجن/توكن واحد | الـ Shell وحده ينفّذ OAuth (`angular-oauth2-oidc` موجود) ويخزّن في `localStorage` (كما الآن). الـ Remotes تأخذ نفس `OAuthService` من الـ injector المشترك فلا لوجن ثان. |
| التخزين | نفس الـ origin ⇒ نفس `localStorage`/`sessionStorage` تلقائيًا. **نحتاج مفاتيح بـ namespace** (مثل `hr.*`) لتفادي التعارض. |
| BroadcastChannel | نفس الـ origin يكفي. نحوّل أسماء القنوات الحالية لـ **عقود مكتوبة (typed events)** في `contracts`. |
| SignalR | **اتصال واحد** يملكه الـ Shell (`WebSockets` كما هو الآن) وتُعرض الأحداث عبر خدمة مشتركة؛ الـ Remotes لا تفتح اتصالاتها. |
| التنقل بين الأنظمة | داخل الـ Shell بـ Angular Router بلا reload. |
| نشر نسخة جديدة والمستخدم فاتح الصفحة | الـ Shell يتحقق دوريًا من manifest الإصدارات ويعرض تنبيهًا غير قاطع: «تتوفر نسخة جديدة، حدّث الصفحة». ملفات الـ remotes ثابتة ومُهشَّشة؛ الجلسة الحالية تبقى تعمل حتى التحديث. لا إعادة تحميل قسرية. |

### 5.2 التطوير (مكونات عامة بلا نسخ)
انظر §4.2. والمبدأ: **مكتبات مشتركة بحدود + public API لكل مكتبة + SemVer**. ومنع الحلقات والاستيراد العميق بقواعد lint.

### 5.3 التشغيل المحلي (A6)
- المشكلة الأصلية: `ng serve` ≈ 7GB لأن التطبيق كله يُبنى. بعد الفصل يصبح الـ Shell صغيرًا، والـ Remote الواحد أصغر بكثير.
- **الطريقة الشائعة (local override):** تشغّل **الـ Shell محليًا + الـ Remote الذي تعمل عليه**؛ وبقية الأنظمة تأتي من manifest بيئة dev المنشورة. وأحيانًا تشغّل **Remote فقط** وتفتح الـ Shell المنشور على dev مع override لعنوان الـ remote (مثل `import-map-overrides`).
- **لا حاجة لتشغيل 15 سيرفرًا.** الاستثناء: شاشة تعتمد على نظام آخر (مثل HR من الراوتر المشترك) فتُحمَّل من dev.
- ✅ بناء `local` الحالي يستعمل بالفعل `redirectUri = http://localhost:4200/auth-callback` و`clientId = TABMS_Front` مع dev-auth (من `environment.ts`)؛ فنحافظ على **المنفذ 4200 للـ Shell**. الـ Remotes على 4201+ لا تنفّذ لوجن ولا تحتاج تسجيل redirect. (تسجيله فعليًا في OpenIddict غير مُتحقق منه.) التفاصيل في [سير العمل](Developer-Workflow-After-Split.md).

### 5.4 النشر والبنية (Hetzner / Caddy / Docker / CI)
**الآن:** صورة واحدة `tabms-web` ⇒ pipeline واحد. كل البيئات (dev وstaging والإنتاج) على **Hetzner**: Caddy (WAF) + Docker compose يديره الأدمن.
**المقترح:**
1. **صورة لكل remote** (أو artifact في مجلد static) + صورة للـ Shell، وفق `pipelines.yml` في ريبو infrastructure (يعدّله الأدمن/نحن بـ PR هناك، لا الـ workflows المولَّدة).
2. كل إصدار منشور **ثابت لا يتغير** (`/mfe/hr/releases/1.3.0/`)، والـ **manifest** هو الذي يقول أي إصدار نشط.
3. **CI بفلاتر مسار:** تغيير `libs/hr/**` أو `apps/hr/**` يبني HR فقط. وتغيير مكتبة مشتركة يُشغّل اختبار/بناء كل من يعتمد عليها (affected).
4. **سلسلة النشر:** build/test → نشر artifact → smoke test → **تفعيل ذري** (تحديث manifest) → مراقبة → rollback بتغيير manifest. الـ Shell يتحقق دوريًا من الـ manifest ويعرض تنبيه «تتوفر نسخة جديدة، حدّث الصفحة» دون قطع الجلسة.
5. **كاش (المستهدف):** `index.html` والـ manifest والـ config = `no-cache`؛ الملفات المصدَّرة/المهَشَّة = `immutable` لسنة. القاعدة موجودة في `nginx/default.conf` لكنه غير مستعمل في الـ Dockerfile الحالي — انظر «الوضع الحالي» ومكسب `no-cache` + hashing على dev.
6. **الفروع:** يبقى مسار `development → staging → production`، وكلها على Hetzner بنفس النمط.
7. **مسارات Caddy:** الأدمن ينفّذها عند الطلب (مؤكد). عند مرحلة النشر نطلب: مسار لكل remote (مثل `/mfe/hr/` → الحاوية أو الملفات الثابتة) وإدخالات الصور/الخدمات في `pipelines.yml`.
8. **بناء الصور في CI:** لا نكرر `npm ci` وبناء كل شيء داخل كل Dockerfile (ذاكرة 6GB لكل صورة). نبني في CI مرة بـ cache (affected فقط) ثم ننسخ ناتج كل remote إلى صورة nginx صغيرة.
9. الأفضل تحديث `Dockerfile` (node 18 قديم، و`http-server`) إلى nginx بملف `default.conf` الموجود — بقرار منفصل.

### 5.5 الإعدادات المشتركة (A7)
- بدل `environment.*.ts` (يُدمج وقت البناء، فيحتاج build لكل بيئة)، نستعمل **`/assets/config.json` وقت التشغيل** عبر `AppConfigService` (موجود في الكود أصلًا) ويحمله الـ Shell ويمرره للـ Remotes بـ DI token. ⇒ **نفس artifact يعمل في dev/staging/prod**. لا أسرار داخله.
- **عمليًا:** `config.json` و`APP_INITIALIZER` موجودان فعلًا، لكن 510 ملفًا تستورد `environment` مباشرة. لا نعدّلها كلها: نُبقي كائن `environment` ونملؤه من `config.json` وقت الإقلاع (واجهة توافق)، ثم نُقلّل الاستيراد المباشر تدريجيًا بخدمة config مُحقَنة.
- الـ manifest منفصل عن الـ config.

---

## 6) نقاط جودة (B1–B11) باختصار

| البند | الحل |
|---|---|
| **B1 التوافق** | لكل remote `platformCompatibility` (SemVer range) في الـ manifest؛ الـ Shell يرفض تحميل remote غير متوافق ويعرض رسالة. حزم `contracts` و`runtime` لها سياسة توافق صارمة (MAJOR = كسر). |
| **B2 Rollback** | الاحتفاظ بآخر N إصدارات؛ الرجوع = تغيير manifest. شرط: توافق الـ Backend مع الإصدار القديم. |
| **B3 عزل الأعطال** | `loadRemoteModule` داخل try/catch + مهلة + صفحة بديلة «النظام غير متاح مؤقتًا» + تسجيل الخطأ؛ ويبقى باقي الـ Shell شغالًا. |
| **B5 CI** | `on.push.paths` في GitHub Actions + مصفوفة affected. |
| **B6 الصلاحيات والقائمة** | تبقى كما هي: القائمة من `TABSystemMenu`، و`PermissionGuard` على كل route، والـ Backend يتحقق. الـ Federation **ليس sandbox**؛ كل remote كود موثوق في نفس المتصفح. |
| **B7 الأداء وكسر الكاش** | تحميل الـ remote عند الحاجة (lazy)، وملفات مهشَّشة ثابتة، وpreload بسيط للأنظمة الأكثر استعمالًا. بعد النشر: تنبيه تحديث غير قاطع (انظر القرارات المحسومة). |
| **B8 المراقبة** | يظهر رقم إصدار كل remote في شاشة «حول» وفي لوج الأخطاء؛ نرسل أخطاء الفرونت مع اسم النظام والإصدار إلى Loki/Grafana الموجودين. |
| **B9 توافق الـ API** | قاعدة: لا حذف/تغيير حقل قبل أن تتوقف كل إصدارات الفرونت عن استعماله. |
| **B11 الحدود بين الأنظمة** | حتى مع فريق واحد: CODEOWNERS أو قواعد lint تمنع استيراد سورس نظام من آخر. |

---

## 7) مراحل الهجرة (Strangler Fig — شريحة رأسية)

الفكرة: نثبت النشر المستقل **مبكرًا** على شريحة صغيرة، ولا نقضي أسابيع في استخراج منصة قبل أن نرى نتيجة. كل خطوة في المرحلة 2 مفيدة **حتى لو توقفنا** (no-regret).

| المرحلة | المخرج | بوابة النجاح (Gate) |
|---|---|---|
| **0. تدقيق خفيف (أيام)** | تقرير واحد بأداة (madge / dependency-cruiser أو Nx graph): اعتمادات بين الأنظمة، المشترك→business، استيراد `environment`؛ تثبيت SHA | قائمة قصيرة بما يجب فكّه |
| **1. POC** | فرع: التحويل من `browser-esbuild` إلى Application builder + Native Federation 17.1.x، Shell + remote تجريبي، AG Grid ورسم بياني واحد حقيقي، **بناء production** على dev | نشر remote وحده + رجوع + إسقاط remote عمدًا دون سقوط الـ Shell |
| **2. تجهيز الأرض** (تغييرات آمنة تُنشر وحدها على الأحادي الحالي) | (أ) إصلاح الكاش: `no-cache` للـ index + hashing على dev؛ (ب) واجهة `environment` من `config.json`؛ (ج) ترجمة وقت التشغيل لنظام واحد؛ (د) عكس اعتماد المشترك→business؛ (هـ) تجميع كود النظام التجريبي في مكان واحد وإنشاء `libs/api/<sys>` له | لا تغيّر سلوكي؛ اختبار ريجريشن لما لُمس |
| **3. Shell + أول remote (Pilot)** | الـ Shell يحمّل النظام التجريبي كـ remote خلف feature flag مع fallback محلي مؤقت؛ نستخرج من المنصة **ما يحتاجه فقط** | تكافؤ وظيفي على dev ثم staging |
| **4. CI/CD والتنبيه والرجوع** | pipeline بفلاتر المسار، artifacts ثابتة، manifest، تنبيه التحديث، تمرين رجوع (مع مسارات Caddy من الأدمن) | رجوع ناجح دون إعادة بناء |
| **5. موجات الأنظمة** | الأصغر فالأكبر؛ **HR وGL وAdmin في الآخر** (إن قرّرنا جعلها remotes) | كل موجة: baseline → اختبار → dev → staging → موافقة → prod |
| **6. تحقق نهائي** | ريجريشن + أمان + أداء مقارنةً بالـ baseline | لا تراجع جوهري |

فصل الريبوهات وحزم npm: **غير موصى به الآن** (القرار لم يُغلق). للمقارنة: [سيناريوهات الرفع](Release-Scenarios-MultiRepo.md). مراحل GPT التسع في §11.

**اختيار الـ Pilot:** الاتفاق على الطريقة والنظام **مؤجَّل للمرحلة القادمة** (قرار م. هشام). ترشيح فقط: Desktop Dashboard أو POS أو TM. **لا نبدأ بـ HR.**

---

## 8) المخاطر ومتى لا نفصل

**مخاطر رئيسية:** (0) **تحويل الـ builder** من `browser-esbuild` إلى Application builder شرط لـ Native Federation 17.1+ (يغيّر `angular.json` ومجلد الإخراج وأصول مثل `scripts`) ⇒ يُختبر في الـ POC أولًا. وAngular 17 خارج الدعم الرسمي حسب علمي (يُتحقق) — الترقية مسار منفصل (§9). (1) المكتبات الثقيلة (AG Grid/Kendo/Stimulsoft) قد لا تتحمل المشاركة ⇒ POC يحسم. (2) ازدواج Angular أو Zone ⇒ أعطال DI. (3) انحراف الإصدارات بين الأنظمة. (4) تعقيد التشغيل والمراقبة (ندفع ثمنه مقابل استقلال النشر). (5) المسارات العابرة للأنظمة (HR) ⇒ نحوّلها لعقد/ميزة مكشوفة (exposed feature). (6) التوكن في `localStorage` عرضة لـ XSS أكثر من cookie محمي — خارج نطاق هذه الخطة لكن لا يتفاقم بالفصل لأن الـ origin واحد. (7) مسارات Caddy و`pipelines.yml`: الأدمن ينفّذها عند الطلب؛ التأخير في طلبها عند مرحلة النشر يؤخر تفعيل النشر المستقل.

**متى لا نفصل (أو نؤجل):** الفريق واحد وهذا **لا يلغي** الفصل لأن الهدف الأساسي هو النشر المستقل. نؤجّل أو نتوقف فقط إذا:
- قرر الفريق لاحقًا أن كل الأنظمة تُنشر معًا في إصدار أسبوعي واحد دائمًا — عندها التكلفة قد لا تساوي العائد.
- التغييرات الغالبة في الفرونت تحتاج تغيير باك متزامن (لم يُحل B9) — لن يتحقق النشر المستقل فعليًا.
- فشل الـ POC مع المكتبات الثقيلة ولم يوجد حل — نعود للبديل 2 أو 3.

---

## 9) أسئلة متبقية

**حُسمت:** الفريق/الريبو، تحديث النسخة، Hetzner، الـ Gateway، الذهب، **نطاق الوحدات داخل Tab-MS-Front** (RealEstate/Communication المنفصلتان خارج النطاق)، **مكتبة API لكل backend**، و**ترقية Angular بعد الفصل** — انظر «قرارات محسومة».

**مؤجَّلة بقرار م. هشام:** أي الوحدات تصير remotes، وطريقة/نظام الـ Pilot (المرحلة القادمة).

**مفتوحة (للأدمن أو الـ POC):**
1. هل `gen_workflows.py` / `pipelines.yml` يدعم تشغيلًا بحسب المسارات (path filters) أو matrix ديناميكي؟ *(مثال: دفع يمس `apps/hr` فقط يبني HR.)*
2. أين يُخدَّم `manifest.json` ومن يحدّثه عند كل نشر؟ *(مثال: ملف على volume يخدمه Caddy تحت `/mfe/manifest.json`.)*
3. هل نبدأ بـ **Nx** أم Angular workspace عادي؟ *(توصيتي Nx؛ يحسمها الـ POC.)*
4. هل `http://localhost:4200/auth-callback` مسجّل فعليًا في OpenIddict لعميل `TABMS_Front` على dev؟ *(الكود يستعمله اليوم، فغالبًا نعم؛ نؤكد.)*

---

## 10) ما لم أستطع التحقق منه

- إعدادات Caddy وDocker compose الفعلية على السيرفر — لم أراجع ريبو `TAB-ERP/infrastructure`. قرار البنية (Hetzner + Caddy مع WAF + compose يديره الأدمن، بما فيها الإنتاج) من إجابة م. هشام.
- ترويسات الكاش الفعلية أمام المستخدم: الـ Dockerfile يشغّل `http-server` بدون `-c` و`nginx/default.conf` غير مستعمل فيه؛ لم يُتحقق من ترويسات Caddy أمام الحاوية.
- نسخة `@angular-architects/native-federation` المتوافقة مع Angular 17.3.10، وتوافق AG Grid 34 / Kendo 17 / Stimulsoft مع المشاركة (مهمة الـ POC).
- لم أشغّل build أو أي POC؛ كل الأعداد من عدّ الملفات ومن الحزمة السابقة، وليست عدد الشاشات.
- **المراجع الخارجية أدناه لم أفتح صفحاتها في هذه الجلسة** (اعتمدت على معرفتي بها)؛ تُراجع قبل الاعتماد.

---

## 11) مراجعة حزمة `TAB-Frontend-Migration` (كتبها GPT — استرشاد فقط)

قارنتها بخطتنا وبالكود الفعلي. الأرقام من فحصي (grep وليس AST) وقد تختلف قليلًا عن AST.

### أ) أعترض على
1. **الحجم أكبر من فريقنا:** 17 ريبو و14 حزمة `@tab-erp/*` وحزم GitHub Packages و9 مراحل و16 أسبوعًا و50 خطرًا و18 اختبارًا. يخالف قرار الريبو الواحد (3 مطورين). *الحل عندنا:* workspace واحد، مكتبات داخلية، 6 مراحل، ما يلزم فقط.
2. **المرحلة 7 (فصل الريبوهات) و«host adapter» للبيع المستقل:** غير مطلوبَين. نحذفهما.
3. **التدقيق بـ AST ومعه 11 ملفًا في `docs/migration` قبل أي عمل:** ثقيل. أرقام مهمة حصلت عليها بفحص بسيط خلال دقائق. *الحل:* تقرير واحد بأداة جاهزة (madge/Nx graph).
4. **الترتيب:** استخراج المنصة المشتركة كلها (المرحلتان 2 و3 بحدود 8–10 أسابيع) قبل إثبات النشر المستقل (المرحلة 5). *الحل:* شريحة رأسية: POC ثم pilot يستخرج ما يحتاجه فقط، وإثبات النشر والرجوع مبكرًا.
5. **تصنيف «الاستيراد المباشر بين الأنظمة = حرج»** مبالَغ فيه للصفحات: `pages → pages` شبه معدوم. **الخطر الحقيقي** أن المشترك يستورد business (صفحتان + ≈29 من services/models) وأن أنظمة تستورد services/models HR (admin 16، work-orders 9، fixed-asset 8) — وهذا لم تذكره الحزمة.
6. **«15 remote»:** كل الأنظمة دفعة واحدة، حتى Admin وTab-Admin، دون سؤال: هل تحتاج كلها استقلالًا؟ *الحل:* نقرّر ذلك (قرار A في §9).
7. **«الـ esbuild الحالي أقرب»:** مضلِّل. الـ builder الحالي `browser-esbuild` (توافقي)، وNative Federation من 17.1 يتطلب **Application builder** (حسب توثيق المكتبة). فيجب إدخال التحويل في الـ POC.
8. **الحزمة صامتة عن مشكلات الكاش/النشر الفعلية** (انظر «الوضع الحالي» أعلاه): `http-server` بلا `-c`، `outputHashing: none` على dev، و`nginx/default.conf` غير مستعمل. تقول فقط «راجع Node وserving».
9. **استبدال استيراد `environment` بـ DI نظيف:** فكرة سليمة لكن 510 ملفًا تستورده؛ تعديلها كلها مخاطرة. *الحل:* واجهة توافق (نملأ `environment` من `config.json`) ثم تقليل تدريجي.
10. **ضمن أمثلة الجدول:** أرقام وإصدارات وصور أمثلة (مثل `tabms-front-hr`، HR 3.4.0) وأعداد «page files» (HR 1485) تشمل كل أنواع الملفات؛ ليست عدد شاشات (تقول هي ذلك أيضًا) — لا تُبنى عليها تقديرات.

### ب) جيد وتبنّيناه
- Strangler مع fallback خلف feature flag (مؤقت للـ pilot).
- manifest بإصدارات ثابتة، تفعيل ذري، رجوع بتغيير المؤشر، والاحتفاظ بالإصدارات القديمة، وكاش `immutable` للمهشَّش و`revalidate` للـ index/manifest/config.
- `/mfe/<remote>/releases/<version>/` وأن الملف المفقود يرجع 404 لا `index.html`.
- مالك واحد للـ OAuth والجلسة وسجل الـ interceptors (مرة واحدة وبنفس الترتيب) — تحققت أن الترتيب مسجَّل فعلًا في `AppModule`.
- لا `shareAll` عشوائي؛ المكتبات الثقيلة تُختبر كل واحدة.
- أن الـ Federation ليس sandbox؛ الصلاحية النهائية في الـ Backend؛ origins موثوقة فقط.
- الحفاظ على كل المسارات والـ syscode وmenuId وpageparameters.
- اختبارات القبول الأساسية (نشر ورجوع مستقلان، إسقاط remote، روابط عميقة، تعدد التبويبات) وقاعدة «لا نعتبر النجاح دون تشغيل».
- عدم تغيير الـ DB/API في الهجرة.

### ج) ما ينقصها (أضفناه)
- مشكلات الكاش الحالية وسبب بقاء النسخة القديمة (§2 و§5.4).
- **الترجمة داخل الـ bundle** ⇒ تعديل نص = نشر كامل (ar≈507KB، en≈404KB).
- **كود النظام موزّع على `pages` و`services` و`models`**، والمشترك يعتمد على business.
- تحويل الـ builder شرط للـ Native Federation 17.1+.
- الأصول العامة (`scripts` و`styles` في `angular.json`) تبقى في الـ Shell.
- بناء الصور في CI (build مرة وcache) بدل `npm ci` في كل Dockerfile.
- تنبيه التحديث للمستخدم (قرار هشام) وربطه بالـ manifest.
- Angular 17 خارج الدعم: قرار الترقية منفصل.

### د) ما غيّرته في خطتنا بسبب المراجعة
تبسيط المراحل إلى 6 بشريحة رأسية؛ إضافة «تجهيز الأرض» (مرحلة 2)؛ تحويل builder في الـ POC؛ ترجمة وقت التشغيل؛ واجهة `environment`؛ عكس اعتماد المشترك→business؛ تجميع كود النظام؛ بناء CI مرة واحدة؛ وسؤالان جديدان لهشام (A وB). **لم أغيّر أي قرار محسوم**.

---

## 12) المراجع

**داخلية (قُرئت):**
`docs/Project-Documentation/TAB-Frontend-Migration/*` كاملة (بما فيها 02-AI-EN و03-Tracking)؛ وكود: `app.module.ts`, `app-config.service.ts`, `custom-translate-loader.ts`, `hr-context.interceptor.ts`، وفحوص imports.
`Tab-MS-Front/{package.json, angular.json, Dockerfile, nginx/default.conf, nginx.conf, .github/workflows/hetzner-dev.yml, src/environments/environment.dev.ts, src/app/app-routing.module.ts, src/app/tabms/services/Auth/auth2Service.service.ts, src/app/tabms/services/global/signalr-manager.service.ts, src/app/tabms/services/base/base-http.service.ts, AGENTS.md, docs/handbook/architecture/{overview,folder-structure,permissions}.md}`؛
`docs/Project-Documentation/TAB-Frontend-Migration/*` (START_HERE، 01-AS-IS، 02-Architecture، 03-Shared-Platform، 04-Deployment، 05-Roadmap، 06-Risks، 03-Tracking/DECISIONS+STATUS)؛
`docs/_HTZNER/handover.txt`، `docs/Project-Documentation/README.md`، `LOGS-GUIDE-HETZNER.md`، `Hetzner/loki-search.md`، `POS/POS-DESKTOP-PUBLISH.md`.

**خارجية (ممارسات شائعة):**
- Martin Fowler — Micro Frontends: https://martinfowler.com/articles/micro-frontends.html
- Martin Fowler — Strangler Fig: https://martinfowler.com/bliki/StranglerFigApplication.html
- Angular Architects — Native/Module Federation: https://github.com/angular-architects/module-federation-plugin
- Native Federation (npm): https://www.npmjs.com/package/@angular-architects/native-federation
- Native Federation لـ Angular 17.1 (الانتقال لـ Application builder): https://www.angulararchitects.io/en/blog/announcing-native-federation-for-angular-17-1/ (فُتحت نتيجتها في البحث هذه الجلسة؛ المحتوى مقتبس من مقتطف البحث)
- Module Federation (الموقع الرسمي): https://module-federation.io/
- Import Maps (MDN): https://developer.mozilla.org/en-US/docs/Web/HTML/Element/script/type/importmap
- Nx (حدود الوحدات و affected): https://nx.dev/
- Angular Package Format: https://angular.dev/tools/libraries/angular-package-format
- GitHub Packages — npm registry: https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-npm-registry
- GitHub Actions — `paths` filters: https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions
- SignalR transports/config: https://learn.microsoft.com/en-us/aspnet/core/signalr/configuration
- BroadcastChannel (MDN): https://developer.mozilla.org/en-US/docs/Web/API/Broadcast_Channel_API
- Semantic Versioning: https://semver.org

</div>
