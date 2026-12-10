# TABMS-Front-Micro: تحليل الـ shared runtime ومراجعة الـ prompt الجديد

آخر تحديث: 9 ديسمبر 2026، 21:50 بتوقيت القاهرة. التحليل للقراءة فقط، ومفيش أي تعديل اتعمل في أي ريبو.

- **المراجع اللي اتراجعت:**
  - الأصل `TAB-ERP/TABMS-Front`، على `origin/development` = `69abee962`.
  - الميكرو `TAB-ERP/TABMS-Front-Micro`، على `origin/experiment/shared-runtime-libraries` = `046ab33`، وده `development` (`ab6e78a`) زائد 4 commits.
- **الطريقة:**
  - مقارنة blob hashes لكل ملف مع 190 commit من الأصل.
  - import graph فعلي من `main.ts` لكل app، بالـ tsconfig paths بتاعته.
  - قراءة كود Native Federation 17.1.8 و `@softarc/native-federation` 2.0.9 والـ runtime في `node_modules`.
  - قياس الملفات المنشورة فعلًا على dev-micro و staging-micro و app.tab-erp.com.

---

## 1. الميكرو اتنسخ من أنهي commit؟

- **نقطة النسخ:** `91d93c475` على `development` في الأصل، يوم 6 ديسمبر 2026 الساعة 17:24 بتوقيت القاهرة ("Merge branch 'Aya-new-branch-dev' into development").
  - 4637 من 6845 ملف في النسخة الأولى (`7bd1005 start`) متطابقين byte-for-byte مع الـ commit ده، ودي أعلى نسبة تطابق بين كل الـ commits.
  - الـ commit اللي بعده (`d44ee9955`، 7 ديسمبر) نسبته أقل.
- **الفرق الباقي معظمه تغيير imports بس:**

| المكان في الميكرو | مطابق | imports بس | متغير فعلًا | جديد |
|---|---|---|---|---|
| apps/legacy | 3957 | 1864 | 2 (main.ts و index.html) | 3 |
| apps/shell | 323 | 52 | 8 | 5 |
| apps/pos | 59 | 30 | 6 | 3 |
| apps/secretary | 127 | 68 | 3 | 2 |
| libs/platform | 58 | 32 | 4 (ملفات الـ environment) | 1 (`index.ts`) |
| libs/ui | 162 | 57 | 3 | 0 |
| libs/api/* | 23 | 16 | 0 | 0 |
| libs/export | 0 | 0 | 0 | 4 (نسخ) |

- **الخلاصة:** النقل اتعمل ميكانيكيًا ونضيف. مفيش منطق business اتغير.
  - مفيش import مكسور في shell و pos و secretary و legacy، حسب الـ graph من `main.ts` والـ lazy routes.
  - legacy فيها 2467 ملف ts، وكلهم reachable.
- **الأصل مكمل شغل بعد نقطة النسخ:** 135 ملف في `src` اتغيروا من وقتها. معظمهم gl و marketing، وده مكانه legacy. لكن فيهم كمان ملفات shared:
  - `components/base/base-entry` (ts و html)، و `base-grid.component.ts`، و `base-tool-bar.component.ts`، و `shared-grid/shared-details-grid` (ts و html). مكانهم في الميكرو `libs/ui`.
  - `@theme/layouts/breadcrumb` (html و scss). مكانهم `apps/shell`.
  - `services/global/breadcrumb-hint.service.ts` و `assets/i18n/ar.json` و `en.json`. مكانهم `libs/platform`.
  - يعني الميكرو بيبعد عن الأصل كل يوم، ومفيش آلية sync. التفاصيل في قسم 6.

---

## 2. أخطاء النقل الفعلية (بالمسارات)

### خطيرة
1. **`@tab/platform` بيتحمل eager وحجمه 5.4 MB (1.97 MB gzip)، وجواه xlsx و pdfmake و vfs_fonts وخط Amiri.**
   - **القياس:** الملف `_tab_platform-*.js` على staging-micro حجمه 5,419,508 bytes (1,968,685 gzip). على dev-micro نفس الحجم تقريبًا، يعني الـ shared mapping مش بيتعمله minify فعلي.
   - **السبب:** الـ index بتاع platform لسه بيصدّر `services/global/export.service` (DEPRECATED Phase 2)، و `shared/utils/pdfmake.utils`، و `assets/fonts/pdf-font/Amiri`. ده في `libs/platform/src/index.ts` حوالي السطور 30 و 57 و 60.
   - Native Federation بيبني الـ shared mapping كـ bundle واحد للـ barrel كله، فكل ده بينزل مع أول تحميل للـ shell.
   - في الأصل، xlsx و pdfmake كانوا بيتحملوا مع الشاشات اللي بتستخدمهم بس.
   - **المرحلة اللي اتسابت (contract) لسه ماتعملتش:** legacy لسه بتعمل import لـ `ExportService` من `@tab/platform` في حوالي 13 ملف، ولـ `pdfMakeInstance` من `@tab/platform` في 3 ملفات. الـ 7 ملفات التانية بتستخدم `@tab/export`.
   - **مقارنة أولية:** الأصل (`app.tab-erp.com`) الـ main بتاعه 0.79 MB gzip. الميكرو قبل أي شاشة: platform لوحده 1.97 MB gzip، زائد Angular و Material المشتركين. الـ 81 shared bundle كلهم مع بعض 2.54 MB gzip، ومش كلهم بيتحملوا في البداية.
   - **الحل:** نحوّل الـ 16 import في legacy لـ `@tab/export`، ونشيل الـ 3 exports من platform. لازم ده يحصل قبل أي كلام عن مشاركة UI.
2. **علامة تجربة من الـ POC ظاهرة للمستخدم.** `libs/ui/src/app/tabms/components/base/base-create/base-create-tools/base-create-tools.component.html:12` فيها `{{'save' | translate}} (ui-2)`، فزرار الحفظ بيظهر "Save (ui-2)" في كل شاشة create في pos و secretary والـ shell. نسخة legacy من نفس الملف سليمة.
3. **UI شغالة بـ `instanceof` على class من مكتبة API.** `libs/ui/.../input-with-sql-search.component.ts:169` و `:190` فيهم `instanceof EmployeeService`، والـ class ده من `@tab/api-hr`. لو UI بقت مشتركة runtime (بيوفرها الـ shell) و api-hr فضلت مبنية جوه كل app، الـ class اللي جوه UI غير الـ class اللي في الـ remote، فالشرط هيرجع false من غير أي error. ده دليل عملي إن مشاركة UI مع بقاء الـ API لكل app مش آمنة غير بعد ما نفصل UI عن API.

### متوسطة
4. **UI بتعتمد على API.** في 4 components:
   - `global/shared-grid/shared-details-grid` بيستخدم `InsRelationshipService` من api-hr، وده business HR جوه grid عام.
   - `base/base-form/input-with-sql-search` بيستخدم `EmployeeService` من api-hr.
   - `base/base-create/base-create-tools` و `base/base-entry-report/.../base-report-view-tools` بيستخدموا `ReportDesignService` من api-admin. ده infrastructure للتقارير بيخدم كل الأنظمة، فمكانه الطبيعي platform أو ui، مش API.
5. **platform بتعتمد على api-admin.** `libs/platform/.../session/session-wrapper.service.ts:4` و `.../admin/account/account.service.ts:5` بيعملوا import لـ `userBranches` و `branchesDto` من `@tab/api-admin/.../models/admin/branch`. دي types بس، لكن الفرع جزء من الـ session، فمكانه platform. الـ shell كمان بيعمل import لنفس الـ types ولـ `EmployeeService` و `IEmployee` من api-hr في `vertical-menu` و `tab-systems` و `toolbar-branch-select` وغيرهم.
6. **الـ shell بيعمل import لـ `SharedModule` من `@tab/ui/app/demo/shared/shared.module` في 15 ملف**، وده module كبير فيه حوالي 40 Material module و ngx-scrollbar. لو UI اتعملها barrel واحد مشترك، الـ shell هيحمّل الـ UI كلها eager، بما فيها `shared-details-grid` (حوالي 6000 سطر) وأي API جواها.
7. **138 ملف html و scss و css و md يتامى في `apps/legacy`.** دي نسخ من components الـ UI، والـ ts بتاعهم اتنقل لـ `libs/ui`. مفيش ts بيستخدمهم، والصح يتمسحوا.
8. **ExportService و pdfmake.utils و Amiri متكررين** بين platform و export (Amiri 1.1 MB مرتين). التعليقات بتشاور على أداة `release:plan` مش موجودة في الريبو، في `libs/platform/src/index.ts:30` و `libs/export/src/*.ts:1`.
9. **secretary و legacy فيهم نسختين مختلفتين** من `dashboard-ag-chart` (9 ملفات) و `google-maps-loader.service.ts` و `ledger-code.ts`، وهيبعدوا عن بعض مع الوقت.

### بسيطة
10. `libs/export` مش في `pnpm-workspace.yaml`، ومالوش `package.json`، وفيه `project.json` فاضل من Nx.
11. `apps/shell/tsconfig.json` بيعمل override للـ paths ومفيهوش `@tab/export`. ده مالوش أثر النهارده، لكنه ممكن يلخبط لو export بقت مشتركة.
12. حاجات real-estate فاضلة: `toolbar-right.component.ts:181` بيروح على `real-estate/pre-customers/<guid>`، و URLs `real-estate` موجودة في الـ 4 environment files. real-estate اتشال من legacy (118 ملف) وكان قرار مقصود.
13. legacy مش "نسخة كاملة": 671 ملف من الأصل مش موجودين في أي مكان في الميكرو. دول real-estate و demos و specs و dead code. اتأكدت إن مفيش ملف باقي بيعمل import لأي واحد منهم، فده مش bug، بس لازم يتكتب.
14. GitHub Environments (`dev` و `staging` و `prod`) مفيهاش protection rules ولا branch policy. أي workflow على أي branch يقدر يستخدم `prod`.

---

## 3. تصنيف الـ services اللي الـ prompt سأل عنها

- **ملاحظة أساسية:** الـ 20 service اللي اتنقلوا لـ platform في Phase 2 مستخدمين من **shell و legacy بس**. pos و secretary مش بيستخدموا ولا واحد فيهم. اتنقلوا عشان legacy بقت remote، والـ shell والـ legacy محتاجين نفس الـ instance ونفس الـ state، زي الشهر الحالي و الـ breadcrumb hints.
- يعني وجودهم في platform **صح طول ما legacy موجودة**، وهو مؤقت. لما HR أو Payroll يتفصل remote، ينتقلوا معاه أو لـ `@tab/features-hr`.
- نقلهم لمكتبة API تتبني جوه كل app هيعمل نسختين: واحدة في الـ shell وواحدة في legacy، والـ state هتتقسم. وده bug.

| Service | مكانه في الأصل | مكانه في الميكرو | بيستخدمه مين | state | محتاج instance واحد؟ | الأنسب |
|---|---|---|---|---|---|---|
| CurrentMonthService | services/reports | platform | shell 2، legacy 27 | BehaviorSubject و shareReplay | نعم (الشهر الحالي في الـ toolbar والشاشات) | platform لحد ما HR يتفصل |
| TabUserPaySlipService | services/admin/tab-user-pay-slip | platform | shell 3، legacy 4 | مفيش | لا | platform مؤقتًا، بعدها features-hr |
| WfEmployeesService | services/admin/workflow | platform | shell 1، legacy 6 | مفيش | لا | زي اللي فوقه |
| NotificationSettingsService | hr-system/engagement | platform | legacy 1، platform 1 | مفيش | لا | زي اللي فوقه |
| EngagementNotificationPrefsService | hr-system/engagement | platform | shell 1، legacy 1 | cache و localStorage | نعم (cache مشترك) | platform |
| ExportService | services/global | platform (deprecated) و export (نسختين) | legacy 13 من platform و 7 من export، ui 2 | مفيش | لا | **export بس**، ونشيله من platform (خطأ 1) |
| StimulsoftReportContextService | services/reports | platform | shell 1، legacy 1 | sessionStorage | نعم | platform |
| BreadcrumbHintService | services/global | platform | shell 1، legacy 29 | BehaviorSubject و Map | نعم | platform |
| AccountService | admin/account | platform | shell 6، legacy 13 | shareReplay و Map | نعم | platform، ونقل types الفرع جواه |
| AskTab* (3 services) | components/ask-tab | platform | shell و legacy | signal و storage | نعم | platform |
| GeneralSettingSideService و TabSystemsService و ApiSessionService و LoadingService | زي ما هم | platform | shell و legacy | Loading فيها BehaviorSubject | Loading: نعم | platform |
| ReportDesignService | services/admin | api-admin | ui 2 | مفيش | لا | platform أو ui (infrastructure للتقارير، مش business) |
| EmployeeService و InsRelationshipService | hr-system | api-hr | ui و shell و legacy | مفيش | لا، بس فيه `instanceof` | يفضلوا في API، والـ components اللي بتستخدمهم تتنقل لـ features (أو inject بـ token) |

- **ردًا على الـ prompt:** رأي إن "CurrentMonthService ما يتنقلش أعمى لمكتبة API" صح. لكن نفس الكلام ينطبق على كل الـ services اللي فيها state وبيتشاركوا بين الـ shell والـ legacy. وفيه خطوة أهم: نشيل ExportService و pdfmake و Amiri من platform.

---

## 4. UI → API، وهل `@tab/features` يحلها؟

- **السبب:** الـ 4 components اللي في خطأ 4.
- **`@tab/features` بيحلها جزئيًا.** ننقل `shared-details-grid` (الجزء اللي بيستخدم InsRelationship) و `input-with-sql-search` لـ features تتبني جوه كل app. لكن `shared-details-grid` و `base-create-tools` جزء من أساس شاشات الـ CRUD، وكل الأنظمة بتستخدمها. لو اتنقلت لـ features، يبقى معظم الـ UI اتنقل، ومشاركة UI تبقى بلا فايدة.
- **الحل الأبسط والأنضف:**
  1. `ReportDesignService` يتنقل لـ platform، لأنه infrastructure بيخدم كل الأنظمة.
  2. الـ grid العام يبطّل يعرف حاجة اسمها InsRelationship: الـ dropdown بتاع الـ relationship يتبعت كـ input أو callback من الشاشة اللي بتستخدمه.
  3. `input-with-sql-search` يشيل `instanceof EmployeeService` ويستخدم input flag أو interface، يعني duck typing بدل الـ class.
  - بعد التلات خطوات دول، UI يبقى من غير أي dependency على API، من غير ما نحتاج مكتبة features جديدة.

---

## 5. هل كل جزء من الـ prompt ممكن يتنفذ؟ (بالدليل)

### 5.1 مشاركة UI في NF 17.1.8
- **الـ wildcard مرفوض:** `normalizeSharedMappings` في `@softarc/native-federation/src/lib/config/with-native-federation.js:53-56` بيشيل أي key فيه `*`، وبيكتب warning: "Sharing mapped paths with wildcards (*) not supported". يعني إضافة ChatGPT لـ `'@tab/ui/*'` **مالهاش أي أثر**، والـ UI لسه بتتبني جوه كل app.
- **الممكن:**
  - keys صريحة في tsconfig paths، زي `@tab/ui` أو `@tab/ui/grid` أو `@tab/ui/forms`، وكل واحد بيشاور على `index.ts`.
  - كل key بيتبني shared bundle منفصل، وبيتحمل أول ما حد يعمل له import.
  - مفيش "secondary entry points" بالمعنى بتاع ng-packagr. كل entry لازم يتسجل كـ path منفصل في tsconfig ويتكتب في `sharedMappings`.
- **التكلفة:**
  - الـ 1305 deep import في legacy لازم تتحول لـ entries.
  - كل remote برضه بيبني نسخته من كل mapping، وده بيطوّل الـ build، رغم إن النسخة دي مش بتُستخدم runtime.
  - barrel واحد كبير هيبقى eager في الـ shell (خطأ 6). عشان كده لازم تقسيم لـ 4 أو 5 entries، أو نسيب UI تتبني جوه كل app زي النهارده.

### 5.2 تحديث مكتبة مشتركة من الـ shell بس
- الـ metadata بتاعة أي shared mapping فيها `version: ''`، و `singleton: true`، و `strictVersion: false`، وده في `bundle-exposed-and-mappings.js:87-104`.
- الـ runtime (`native-federation-runtime/esm2022/lib/model/externals.mjs`) بيستخدم key = `packageName@version`، يعني `@tab/platform@` لكل الـ builds. نسخة الـ host بتكسب دايمًا، ونسخة الـ remote عمرها ما بتتحمل.
- **النتيجة:**
  - تحديث الـ shell بس "شغال ميكانيكيًا" لأي تغيير، compatible أو breaking.
  - لكن **مفيش أي حماية للتوافق**. لو اتغير شكل method أو token، الـ remote القديم هيقع runtime من غير أي تحذير.
  - الـ semver الحقيقي مش هيفرق، لأن الـ runtime مش بيقارن versions للـ mapped paths.
- **عشان يبقى آمن محتاجين واحد من دول:**
  - (أ) كل الـ consumers يتبنوا تاني مع أي تغيير في مكتبة مشتركة. ده القاعدة الحالية في `affected-apps.py` على الـ branch، وهي الأبسط والأأمن.
  - (ب) contract version جوه المكتبة (`PLATFORM_API_VERSION`) وكل remote يكتب الـ major اللي محتاجه في `release.json`. الـ shell يرفض يحمّل الـ remote اللي مش متوافق ويعرض "remote unavailable"، والـ publish workflow يمنع النشر لو فيه عدم توافق.
- قرار "compatible" ما ينفعش يتاخد آليًا بشكل موثوق من الـ diff بس. محتاج إنسان يقرر، أو API extractor. وده تعقيد مش لازم دلوقتي.

### 5.3 تتبع الـ promotion بالمسارات
- `merge-base` مش كفاية بعد selective promotions متكررة، وده صح زي ما الـ prompt قال.
- **تصميم بسيط:**
  - ملف ledger في الـ target branch: `.promotion/ledger.json`، فيه `{ "pos": { "source": "development", "sourceCommit": "<sha>", "promotedAt": "..." } }`.
  - **الخطوات:**
    1. نحسب الـ paths: `apps/<app>/**` زائد الـ libs اللي بتعتمد عليها، من نفس الـ dependency graph بتاع `affected-apps.py`.
    2. نطلع `git diff <last-sourceCommit>..<source-head> -- <paths>`، ونطبقه بـ `git apply --3way` على الـ target. ده بيحافظ على أي hotfix اتعمل على الـ target بس، والتعارض بيظهر كـ conflict.
    3. الملفات اللي اتمسحت أو اتغير اسمها بتيجي طبيعي من الـ diff، مع `-M`.
    4. لو فيه تغيير في lib مشتركة مستخدمة من app مش مختار: نوقف، ونطبع قائمة الـ apps اللي هتتأثر، ونطلب "coordinated" (نختار كل الـ apps دي، أو نعمل promotion للكل).
    5. لو فيه تغيير في config عام (`package.json`، `pnpm-lock`، `angular.json`، `federation.shared.js`، `tsconfig*`): نوقف ونقترح promotion للكل.
  - "ALL" = merge عادي للـ branch كله.
- **الـ PR:** الـ setting بتاع الريبو `can_approve_pull_request_reviews=false`، والـ default workflow permissions = read. الإعداد ده نفسه هو اللي بيسمح أو يمنع إن GitHub Actions يعمل PR، فـ `gh pr create` بالـ GITHUB_TOKEN هيفشل.
  - **الحلول:** (أ) حد admin يفعّل "Allow GitHub Actions to create and approve pull requests" (المستخدم الحالي admin على الريبو)، أو (ب) الـ workflow يعمل push لـ branch الـ promotion ويطبع رابط compare، والمطوّر يفتح الـ PR بنفسه، أو (ج) نستخدم GitHub App أو PAT. أنصح بـ (أ) أو (ب).

### 5.4 قياس الأداء
- **فيه أرقام حقيقية متاحة من غير browser:**
  - الأصل `app.tab-erp.com`: main 3.70 MB (0.79 MB gzip)، و styles 0.35 MB gzip.
  - الميكرو staging: platform لوحده 1.97 MB gzip، والـ shared كلهم 2.54 MB gzip (مش كلهم بيتحملوا eager).
- **القياس الكامل** (cold و warm، والوقت من login لحد ما الصفحة تجهز، والـ memory، وتبديل الأنظمة):
  - محتاج browser automation (Playwright أو Lighthouse) على جهاز ثابت ونفس الـ backend.
  - ممكن يتعمل، لكن هياخد يوم أو يوم ونص، والنتايج فيها noise.
  - مقارنة monolith بـ micro مش عادلة طول ما platform فيه 4 MB زيادة. لازم نصلّح خطأ 1 الأول، وبعدين نقيس.
- **الاقتراح:** قياس محدود يتعمل مرتين، قبل وبعد تصليح خطأ 1: الـ JS المنقول عند الدخول، والفتح الأول لـ POS و Secretary، وأوقات الـ build.

### 5.5 مشكلة المسارات الطويلة على Windows
- الريبو فيه مسارات طولها لحد 228 حرف. الريبو الأصلي `core.longpaths=true`، و `LongPathsEnabled=1` على الجهاز، لكن الإعداد ده مش global.
- clone جديد في `%TEMP%` فشل بـ "Filename too long".
- **الحل:** `git worktree add` من الريبو نفسه (بياخد الـ config المحلي)، أو `git -c core.longpaths=true clone`. مش مشكلة في التصميم.

### 5.6 الجهد التقريبي لكل جزء من الـ prompt
| جزء | تقدير | ملاحظة |
|---|---|---|
| 1-2 مراجعة الأصل والتصنيف | خلص في التقرير ده | |
| 3-4 مكتبات targets ونقل UI بالكامل (1305 import في legacy) | 2-3 أيام، زائد مخاطرة | مش أولوية |
| 5 التحقق من الـ runtime sharing | يوم | بعد تصليح خطأ 1 |
| 6 Promote Source بالـ ledger | 1-1.5 يوم | |
| 7 sync للـ env branches | ساعتين | merge واحد فيه تعارضين تافهين، والـ auto-publish مقفول |
| 8 Build & Publish لكل branch ومنع النشر القديم | نص يوم | |
| 9 تنظيف الـ workflows | ساعتين | |
| 10 قياس الأداء | 1-1.5 يوم | محدود |
| 11 فحوصات الـ architecture (script بـ node أو python) | نص يوم | |
| **المجموع** | **7-10 أيام عمل** | مش "مهمة واحدة" |

---

## 6. حاجات الـ prompt ما اتكلمش عنها، وهي أهم
- **الأصل لسه شغال:** الفريق بيطوّر في TABMS-Front (135 ملف من 6 ديسمبر). محتاجين قرار: إمتى الميكرو يبقى هو مصدر الحقيقة (cutover)؟ ولحد ساعتها، إزاي نعمل sync؟
  - الـ sync ممكن يبقى أوتوماتيك، لأن النقل كان ميكانيكي (مسار + import rewrite).
  - script ياخد diff الأصل من آخر sync، ويحوّل المسارات (`src/app/...` → legacy أو `libs/ui` أو `libs/platform` حسب مكان الملف)، ويعمل نفس rewrite للـ imports.
- **حالة البيئات:** staging و main على مستوى الـ source ناقصهم commit الـ "all sys" (`67193ec`)، يعني legacy كـ remote وأوامر legacy و singleton الـ oauth. لكن المنشور عليهم مبني من `ab6e78a`، اللي هو development.
- **الحماية:** مفيش protection على الـ branches ولا على الـ environments.

---

## 7. Objections and answers for GPT (English, ready to paste)

**Context facts (verified, not assumed)**
- The micro repo was copied from TABMS-Front `development` at `91d93c475` (2026-12-06). 4637 of 6845 files are byte-identical. Of the rest, 1864 differ only in import statements. There are no broken imports in any app.
- The original repo has since changed 135 files under `src`. That includes shared UI (`base-entry`, `base-grid`, `base-tool-bar`, `shared-details-grid`), `breadcrumb`, `breadcrumb-hint.service` and i18n.

**Objections**
1. **The `@tab/ui/*` change is a no-op.** Native Federation 17.1.8 (`@softarc/native-federation` 2.0.9, `with-native-federation.js` lines 53-56) filters out every mapping key containing `*` and logs "Sharing mapped paths with wildcards (*) not supported". UI is still bundled per app. Only explicit tsconfig path keys (for example `@tab/ui`, `@tab/ui/grid`) can be shared. Each key becomes one non-tree-shaken bundle.
2. **"Shell-only compatible update" has no version semantics in NF.**
   - Shared mappings are emitted with `version: ''`, `singleton: true` and `strictVersion: false`, and the runtime keys externals by `name@version`, which gives `@tab/platform@` for every build. The host copy therefore always wins, and remotes' copies are never loaded.
   - Any Shell-only change, including a breaking one, reaches deployed remotes silently. Semver on workspace packages would not change this.
   - Either keep "shared lib change ⇒ rebuild all consumers" (the current conservative rule, which I recommend), or add an explicit contract version check: remote `release.json` declares the required platform major, and the Shell refuses incompatible remotes. Do not try to auto-detect "compatible" from a diff.
3. **Fix the real performance regression before adding more shared libs.**
   - The live `@tab/platform` shared bundle is 5.42 MB raw / 1.97 MB gzip, loaded eagerly. It contains xlsx, pdfmake, vfs_fonts and the Amiri font, because `libs/platform/src/index.ts` still exports the deprecated `ExportService`, `pdfmake.utils` and `Amiri`.
   - Legacy still imports `ExportService` from `@tab/platform` in about 13 files and `pdfMakeInstance` in 3. Migrate those to `@tab/export` and remove the three exports.
   - The original monolith's main bundle is 0.79 MB gzip.
4. **Sharing UI while API libs stay per-app breaks behavior.** `input-with-sql-search.component.ts:169,190` uses `instanceof EmployeeService` (from `@tab/api-hr`). With a Shell-owned UI and per-app api-hr, those classes differ and the check silently returns false.
5. **UI→API coupling is only 4 components. Fix it by decoupling, not by a new features library.**
   - `ReportDesignService` is cross-system report infrastructure: move it to platform.
   - `shared-details-grid` should receive the insurance-relationship lookup as an input or callback instead of injecting `InsRelationshipService`.
   - `input-with-sql-search` should use a flag or interface instead of `instanceof`.
   - A separate `@tab/features` library would end up holding the core CRUD components, which defeats sharing UI. Introduce it only if a real need appears.
6. **Do not move the 20 platform root services into per-app API libs.** They are used only by the Shell and legacy, never by pos or secretary. They live in platform because legacy is now a remote and must share one instance and state with the Shell (`CurrentMonthService`, `BreadcrumbHintService`, `AccountService`, `AskTab*`, `EngagementNotificationPrefsService`, `StimulsoftReportContextService`, `LoadingService`). This is temporary and correct: they move with HR or Payroll when those systems are split out. Moving them to per-app libs would duplicate state.
7. **Sharing UI as one barrel would make it eager in the Shell.** The Shell imports `@tab/ui/app/demo/shared/shared.module` in 15 files. A single `@tab/ui` barrel would download all UI (including `shared-details-grid`, about 6000 lines) at startup. Runtime-sharing UI needs 4-5 explicit entries and 1305 import rewrites in legacy, and each remote still builds its own copy. Benefit vs. cost is unproven, so **defer UI runtime sharing**. Keep UI bundled per app until measurements show it matters.
8. **GitHub Actions cannot open the promotion PR today.** The repo's `can_approve_pull_request_reviews` is false and default workflow permissions are read-only, so `gh pr create` with `GITHUB_TOKEN` will fail. Either a repo admin enables "Allow GitHub Actions to create and approve pull requests", or the workflow pushes the promotion branch and prints a compare URL for the developer to open the PR.
9. **Commit-based selective promotion is the wrong unit.** Every pending development→staging commit touches shared files (`.github`, `tools`, libs), so the current script aborts for any single-system selection. Use path-level promotion with a ledger:
   - Store `.promotion/ledger.json` on the target with the last promoted source commit per app.
   - Apply `git diff <last>..<head> -- <app paths + dependent libs>` with `git apply --3way` (`-M` for renames). This preserves target-only hotfixes and surfaces conflicts.
   - Block, or require selecting all affected apps, when a shared lib or global config changed.
   - ALL = plain merge.
10. **Env-branch sync is required before enabling auto-publish on staging and main.**
    - Their source lacks `67193ec` (legacy remote, oauth singleton), while their deployed builds come from `ab6e78a`.
    - A full merge development→staging has only two trivial comment conflicts (`micro-staging.yml`, `micro-prod.yml`).
    - Sync first with auto-publish gated, and add a guard in `_micro-publish.yml`: refuse to activate when the live `release.json` commit is not an ancestor of the new commit (`git merge-base --is-ancestor`).
11. **The prompt ignores the biggest process risk: the original repo is still the team's working repo.** We need an explicit cutover decision, plus an automated sync until then: diff the original since the last sync, map paths to legacy / libs/ui / libs/platform, and apply the same import rewrite. Otherwise every week of micro work diverges further.
12. **Scope is about 7-10 working days, not one task.** The performance benchmark (cold/warm, login-to-ready, memory) needs browser automation on a fixed machine and is noisy. Do a limited before/after measurement around objection 3 instead of a full study now.
13. **GitHub Environments have no protection rules or branch policies.** Add a branch policy (`prod` → `main` only, `staging` → `staging`, `dev` → `development`). That lives in repo settings, not code.
14. **Concrete migration bugs to fix immediately:**
    - The visible POC marker `"(ui-2)"` in `libs/ui/.../base-create-tools.component.html:12`.
    - 138 orphan html/scss/css/md copies in `apps/legacy` whose ts moved to `libs/ui`.
    - Duplicate ExportService, pdfmake utils and Amiri (1.1 MB twice).
    - Stale comments referencing a non-existent `release:plan`.
    - `libs/export` missing from `pnpm-workspace.yaml`, with an Nx `project.json`.
    - The platform → api-admin type import (move the branch types into platform).
    - Duplicated `dashboard-ag-chart` and `google-maps-loader` between secretary and legacy.
    - The dead real-estate link in `toolbar-right.component.ts:181`.

**Suggested phasing**
- **Phase A, about 1 day: no architecture change.**
  - Fix objection 14 and objection 3 (finish the export contract and shrink platform).
  - Sync staging/main source to the deployed baseline.
  - Build & Publish per branch with the "no older activation" guard.
  - Keep the "shared change ⇒ rebuild consumers" rule.
- **Phase B, about 1.5 days.**
  - Folder-based Promote Source with the ledger.
  - PR via an enabled setting or a compare link.
  - Deprecate the `Micro front - *` manual workflows.
  - Keep Hetzner and the reusable workflow.
  - Add a legacy manual option.
- **Phase C, about 1 day.**
  - Decouple UI from API (objection 5).
  - Add an architecture check script (ui→api, cross-app imports, wildcard mappings, duplicate stateful services).
  - Run a limited before/after performance measurement.
- **Phase D, optional, only with evidence from C.**
  - UI runtime sharing via 4-5 explicit entries, plus a contract version check if we want Shell-only updates.
- **Separately:** a cutover/sync plan with TABMS-Front, which is a decision for the team lead.

---

## 8. أسئلة محتاجة قرار
1. مشاركة UI runtime: نأجلها لمرحلة D زي ما أنا مقترح، ولا لازم دلوقتي؟
2. الأصل TABMS-Front: إمتى الـ cutover؟ ولحد ساعتها، نعمل script للـ sync؟
3. الـ PR بتاع الـ promotion: نفعّل الـ setting في الريبو، ولا الـ workflow يكتفي بلينك compare؟
4. نضيف protection للـ environments (prod من main بس)؟
5. التحديث من الـ shell بس: نكتفي بإعادة بناء الـ consumers مع كل تغيير في مكتبة مشتركة، ولا نعمل contract version check؟
