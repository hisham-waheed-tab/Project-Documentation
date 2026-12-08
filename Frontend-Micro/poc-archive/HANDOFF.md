# HANDOFF — TAB ERP Micro Frontend POC (GB-29)

> ملف التسليم للموديل اللي هيكمل الشغل. آخر تحديث: 2026-12-08 11:45 (توقيت القاهرة).
> الفهرس: [START_HERE.md](START_HERE.md) · التفاصيل الزمنية: [progress-notes.md](progress-notes.md) (آخر نقطة P2.5).

## 0. اقرأ ده الأول
1. المتطلبات الأصلية (36 قسم): [requirements/advanced-poc-brief.md](requirements/advanced-poc-brief.md).
2. القرارات: [architecture/decisions.md](architecture/decisions.md) (ADR-01 … ADR-23).
3. مصفوفة الاختبارات T01–T38: [testing/test-results.md](testing/test-results.md).
4. النشر الحالي على Hetzner + المقترح: [deployment/current-hetzner-front-deploy-ar.md](deployment/current-hetzner-front-deploy-ar.md).

## 1. الهدف والحالة الحالية

**الهدف:** كل نظام (Shell / POS / Real Estate / Secretary) يتنشر لوحده، بـ Native Federation داخل pnpm monorepo (POC-B)، مع releases ثابتة (immutable)، promotion بين البيئات، وفحص التوافق قبل النشر.

**المسارات:**
| إيه | فين |
|---|---|
| ريبو الـ POC (git محلي) | `D:\Projects\TAB-Frontend-Architecture-POC\POC-B-Monorepo` (الفرع `main`) |
| الدوكيومنتس (برّه git، ما عدا ملفات النشر والـ HANDOFF) | `D:\Projects\TAB-Frontend-Architecture-POC\docs` |
| المشروع الأصلي (**للقراءة فقط**) | `D:\Projects\Tab-MS\Tab-MS-Front` |
| الريبو الجديد (فاضي، مفيش commits، remote `TAB-ERP/TABMS-Front-Micro`) | `D:\Projects\Tab-MS\TABMS-Front-Micro` |

**Commits مهمة على `main`:**
| commit | إيه |
|---|---|
| `88d79a5` | Shell 3.0.2 (tag `checkpoint/pre-advanced-phase1`) |
| `9024776` | المرحلة 1 خلصت (tag `checkpoint/pre-phase2`) |
| `9dcc7b0` | أدوات المرحلة 2: release v2، analyzer، env-server، runtime config + guard في مصدر shell-lite 1.1.0 |
| `91f21d6` | سيناريوهات الـ analyzer (19 حالة) |
| `a967e98` | ui revision B = `ui-3-unfinished` |
| `b1f3e7a` | EXPAND: مكتبة جديدة `@tab/export` + MIGRATE (ui، real-estate، secretary) |
| `26c3e33` / `31d51ac` | مصدر POS 1.0.8 (cherry-pick) / POS 1.0.9 |
| `d425501` | إصلاح الـ login المحلي (`local-sim` = `environment.ts`) — ADR-22 |
| `b1f5d85` | shell-lite 1.0.2: label في التوب بار + رجوع `module-launcher` — ADR-23 |
| `8fdfa59` | نفس الـ label في مصدر الـ Shell القديم (مش مبني) |
| `d6eefc0` / `a44dded` | ملف النشر على Hetzner (+ تعديل Caddy) |

**Worktrees (git worktree):**
| المسار | فرع | commit | ملاحظة |
|---|---|---|---|
| `D:\Projects\TAB-Frontend-Architecture-POC\POC-B-hotfix-pos` | `hotfix/pos-1.0.8` | `f8c91a9` | من tag `pos-1.0.7` (Shared UI = ui-2). **مش مبني** |
| `D:\Projects\TAB-Frontend-Architecture-POC\POC-B-hotfix-shell-lite` | `hotfix/shell-lite-1.0.2` | `cf64669` | من 1.0.1. مبني ومنشور |
(`node_modules` فيها junctions للريبو الأساسي.)

**اللي شغّال دلوقتي في server-sim (اللي هشام بيعمل عليه اختباراته اليدوية):**
| السيرفر | المحتوى |
|---|---|
| `pnpm serve:sim:shell-lite` → 4200 | **shell-lite 1.0.2** (local-sim = clientId `TABMS_Front`، redirect `http://localhost:4200/auth-callback`) |
| `pnpm serve:releases` → 4301 | POS **1.0.7**، real-estate **1.0.1**، secretary **1.0.0** |
| `server-sim\shell` (قديم) | Shell 3.0.2 |

**Freeze:** طول ما هشام بيختبر: متشغّلش حاجة على 4200–4205 و4301، متغيّرش `server-sim/*` ولا `releases/*`، متقتلش node مش إنت اللي شغّلته. اختبارات المرحلة 2 كلها في نسخة: `.sandbox\releases` (`TAB_RELEASES_DIR`) و`.sandbox\envs` (`TAB_ENVS_DIR`) على بورتات 4410–4440.

## 2. اللي اتعمل في كل مرحلة

### قبل المراحل (المقارنة A/B)
- مقارنة multi-repo (A) ضد monorepo (B). التوصية B. ملفات: `01-comparison-ar.md`، `A-multirepo-results.md`، `B-monorepo-results.md`.

### المرحلة 1 — Architecture محلية ✅ (مقبولة)
- `apps/shell-lite` (نسخة Shell مختصرة: الإطار + systems + login + remotes pos/real-estate/secretary، والباقي صفحة "خارج النطاق"). `apps/secretary` remote ثالث (بورت 4204، هو نظام الاختبارات اليدوية مع backend حقيقي).
- Dev mode خفيف: `tools/dev.js` + `dev:pos` / `dev:real-estate` / `dev:secretary` / `dev:all` (Tests A–F PASS؛ C عند حد الـ RAM).
- أرقام: build shell-lite dev ‏~60–65s / 2.0GB مقابل Shell ‏~270s / 5.9GB.
- ملفات: `development/developer-workflow-ar.md`، `architecture/shell-and-platform.md`، `architecture/shared-libraries.md`، `testing/manual-acceptance-ar.md`.

### المرحلة 2 — Release lifecycle 🟡 (الكود مكتوب، الاختبارات ناقصة)
| الجزء | الحالة |
|---|---|
| `tools/release.js` v2: يرفض tree مش committed (أو `--allow-dirty` = Dev فقط)، clean build، فحص تلوث dev، metadata `<ver>.release.json` (sha256، platform requires/provides من الـ artifact نفسه، shared npm، backends، loginTarget)، tag `<app>-<ver>` | ✅ |
| `tools/release-backfill.js`: metadata + tags للإصدارات القديمة | ✅ (في الـ sandbox) |
| Runtime config: `main.ts` يحمّل `assets/runtime-config.json` قبل bootstrap ← `window.__TAB_RUNTIME_CONFIG__` ← bridge في `libs/platform/src/runtime-config.ts` + `environment.runtime.ts`؛ build config `runtime` | ✅ مصدر، البناء في sandbox |
| Runtime guard: `load-remote-routes.ts` يمنع تحميل remote محتاج platform export مش موجود، ويعرض `RemoteIncompatibleComponent` | ✅ مصدر |
| Update banner للتابات المفتوحة: `apps/shell-lite/src/app/poc/update-watcher.ts` | ✅ مصدر |
| `tools/env-server.js`: بيئة واحدة لكل بورت، Shell من `releases` بـ pointer، `/mfe/<app>/<ver>/`، 404 للملفات الناقصة | ✅ |
| `tools/release-plan.js` (plan / promote / rollback / apply --approve / verify / history / init) + `tools/lib/planner.js` | ✅ 19/19 حالة (T19، T20، T21، T25، T26 على بيانات حقيقية؛ §24 backends SIMULATED) → `docs\evidence\phase2-analyzer-scenarios.txt` |
| Shared-lib versioning experiment (Alt A: hotfix branch/worktree) | 🟡 commit بس، مش مبني |
| Slimming `@tab/platform`: expand–migrate–contract | 🟡 expand + migrate اتعملوا؛ contract (shell-lite 1.2.0 من غير `ExportService`/`pdfMakeInstance`) لسه |
| Test matrix / measurements / docs للمرحلة 2 | ❌ لسه (المصفوفة لسه بنتائج المرحلة 1: T20/T26 FAIL) |

### مراجعة النشر على Hetzner ✅ (read-only)
- [deployment/current-hetzner-front-deploy-ar.md](deployment/current-hetzner-front-deploy-ar.md): اليوم (push على فرع ← workflow ← `deploy.yml@v1` ← image ← container ← Caddy ← دومين)، والمقترح (build مرة واحدة، نسخ ثابتة، manifest/runtime-config لكل بيئة، دومين واحد + `/mfe/*`).
- الوظائف المطلوبة من الـ static web server مكتوبة من غير ما نلزم Nginx؛ **Caddy مفضّل**؛ فيه مثال Caddyfile.

## 2ب. تنظيف `apps/shell-lite` (الهدف: شكل الهيكل النهائي الحقيقي)

**الهدف:** `POC-B-Monorepo` يبقى شبه الهيكل النهائي بجد (تجربة حقيقية مش copy-and-prune): `apps/shell-lite` فيه بس اللي الـ Shell محتاجه فعلاً، وأي كود مشترك يبقى في `libs/*`، والـ remotes (`pos`, `secretary`, `real-estate`) ما بتستوردش حاجة من `apps/shell*`.

**اللي الـ Shell لازم يحتفظ بيه:** `@theme` layout، auth و auth-callback، home، systems، default، `module-launcher`، تحميل الـ remotes + صفحة out-of-scope، الـ update watcher والـ runtime config.

**الخطة (خطوات صغيرة، commit بعد كل خطوة، في الـ POC repo بس):**
1. حساب الـ TS closure من `tsconfig.app.json` (`tsc --listFilesOnly`) + بحث references للـ scss/html/md/css؛ حذف اللي مفيش حاجة بتشاور عليه بـ `git rm` (قابل للاسترجاع). كرر لحد ما مفيش جديد.
2. نقل الكود المشترك (Auth، global services، ...) لـ `@tab/platform` (أو `@tab/ui` للـ UI) لو سريع وآمن، وإلا يتسجل تحت "مستني النقل" تحت.
3. فحص إن `apps/pos` و`apps/secretary` (و`real-estate`) ما بيستوردوش من `apps/shell` أو `apps/shell-lite` (إلا `@tab/*` + الكود بتاعهم).
4. build واحد خفيف: `shell-lite` بـ configuration `local-sim` (من غير publish، من غير لمس `server-sim`/`releases`، من غير بورتات 4200-4205/4301). لو فشل بسبب import ناقص: `git checkout` للملف المطلوب بس (مش reset).
5. **لاحقاً (مش في الجولة دي):** نقل الأنظمة الأخرى من `apps/shell` القديم (gl, inventory, fixed-asset, self-services, ...) لكل واحد remote خاص بيه.

**اللي اتعمل (جولة التنظيف 1 — خلصت):**
- Phase 1 السابق (commit `163dc0e` وقبله): `apps/shell-lite` كان اتقص لـ TS closure بس (القائمة في `apps/shell-lite/PRUNED-FILES.txt`).
- commit `a754a2e`: القسم ده في HANDOFF.
- commit `bf72227`: `git rm` لـ 20 ملف يتيم (scss/css/md/oldMenu متبقية من gl/inventory/fixed-asset/self-services والـ demo، و`_rtl.css`/`.min.css` و`*.min.css` و`*.md`). اتأكدنا بـ import graph (relative + alias `src/`) + angular.json إن مفيش حاجة بتشاور عليهم (استثناء: `material-overrides.scss` متسجل في angular.json فاتساب).
- commit `d90b23c`: `git rm -r` لـ 10 مجلدات صور demo غير مستخدمة (`assets/images/{application,e-commerce,landing,light-box,widget,slider,profile,user,pages,component}`).
- النتيجة: ملفات `apps/shell-lite` المتتبعة من 537 → 351. كل ملفات الـ `.ts` (114) متشاور عليها من الـ closure (يعني الـ closure السابق كان نضيف بالفعل).
- فحص `pos`/`secretary`/`real-estate`: **صفر violations** — ما بيستوردوش من `apps/shell` ولا `apps/shell-lite`؛ الـ alias `src/*` في tsconfig بتاعهم بيشاور على الـ app نفسه، والـ `libs/*` ما بتستوردش من أي app (فيه تعليق بس في `libs/platform/src/runtime-config.ts`).
- Build تحقق: `ng build shell-lite --configuration=local-sim` (`--max_old_space_size=3072`) **نجح** في ~71 ثانية (exit 0) → الناتج في `dist/shell-lite` (ignored، مش `server-sim`/`releases`، ما اتعملش publish ولا اتلمست بورتات).

**لسه (مستني قرار/وقت):**
- كود في `apps/shell-lite` مستخدم فعلاً لكن مش "Shell core" بالتعريف: `tabms/components/ask-tab/*` (FAB لـ Ask-TAB، chunk ~409KB في الـ build، بيتحمل في `admin.component.html` و`tab-systems.component.html`)، `change-password` و`change-pay-slip` + `tab-user-pay-slip.service`، `favourite-pages-side-panel`، `notifications` + `signalr-manager.service` + `notification-settings*`، `wf-employees*`، `stimulsoft-report*` interceptor/context، `current-month.service`. إزالتهم = تعديل في toolbar/menu/admin layout (تغيير سلوك UI) → محتاج موافقة هشام، وبعدها build واحد تاني للتأكد.
- كود مشترك محتاج نقله لـ `@tab/platform`: `tabms/services/Auth/*` (auth2Service, auth-token-refresh)، `services/global/*` (api-session, breadcrumb-hint, custom-paginator, signalr-manager)، `services/session/session-context.service`، `services/preferences/*`، `services/loading`، `shared/utils/*` (apply-user-branch-change, get-default-branch/payslip)، و`@theme/helpers/*` (interceptors + guards). **ما اتنقلوش** (مش آمن/سريع: بيتحقن منهم في الـ Shell بس حالياً و`@tab/platform` singleton shared بين الـ remotes، فمحتاج مراجعة exports/versioning وbuild للـ remotes).
- الـ assets: `src/assets/images/{authentication,customizer,layout,notification,system-images,icons}` و`fonts/*` لسه موجودين (فيه مراجع ديناميكية محتملة) — راجعهم قبل الحذف.
- `apps/shell` القديم لسه موجود فيه gl, inventory, fixed-asset, self-services, ... → كل واحد remote خاص بيه لاحقاً (مش في الجولة دي).
## 3. اللي متبقي (بالأولوية)

### أ) باقي المرحلة 2 (الأساسي) — build واحد في المرة، وفقط لو الـ RAM الفاضي > 4GB
كل الـ releases هنا **في الـ sandbox**:
```powershell
$env:TAB_RELEASES_DIR = "D:\Projects\TAB-Frontend-Architecture-POC\POC-B-Monorepo\.sandbox\releases"
$env:TAB_ENVS_DIR    = "D:\Projects\TAB-Frontend-Architecture-POC\POC-B-Monorepo\.sandbox\envs"
```
1. **Builds:**
   - POS 1.0.8 في الـ worktree (`node tools/release.js pos` من الـ worktree، والأداة بتكتب في releases الرئيسي) ← يتأكد إنه ui-2 (مش ui-3-unfinished).
   - POS 1.0.9 على main (محتاج platform export `getTabRuntimeConfig` ← shell-lite ≥ 1.1.0).
   - real-estate 1.0.2 و secretary 1.0.1 (مصدرهم migrate لـ `@tab/export`، ارفع النسخة في `apps/<app>/package.json`).
   - shell-lite 1.1.0 runtime rebuild (الـ defaults بقت من `environment.local.ts`).
   - contract: فرع `contract/shell-lite-1.2.0` يشيل تصدير `ExportService`/`pdfmake.utils` من `libs/platform/src/index.ts` ← shell-lite 1.2.0. الـ analyzer لازم يمنع 1.2.0 لو POS قديم منشور، ويسمح لو كل الـ remotes migrated.
2. **Promotion** على 4410 (dev) / 4420 (stage) / 4430 (prodsim):
   - POS 1.0.8 dev ← stage، بعدين POS 1.0.9 في dev، بعدين 1.0.8 من stage ← prodsim.
   - يتأكد: checksum واحد، 1.0.9 مش داخل، Shell و RE زي ما هم.
   - يعيد نفس التجربة للـ Shell، ولـ POS+RE مع بعض. `release:verify`.
3. **Open tab (T27):** `tools/runtime-probe.js` + hooks `window.__tabPoc.loadRemote/checkRemote`؛ tab مفتوح وقت النشر ← pinned ← banner ← refresh.
4. **Rollback:** remote الأول ثم Shell (`release:rollback`)، وحالة legacy-sim (4440) لـ T20/T26.
5. **Concurrent (T29):** اتنين apply على نفس revision ← التاني يترفض.
6. حدّث test-results / measurements.csv / decisions (ADR-07، 11–16) ← **تقرير المرحلة 2 بالعامية المصرية**.

### ب) المرحلة 4 — IIS/Hetzner preparation (قبل المرحلة 3)
- Publish package لكل نظام + رسالة للأدمن بالفرق عن النشر القديم.
- Caddy مفضّل (الفريق بيستخدمه). اكتب **الوظائف**: فولدرات نسخ ثابتة لكل app، long cache للملفات الـ hashed، `no-cache` لـ index.html/manifest/remoteEntry.json/runtime-config، SPA fallback لـ Shell routes فقط و404 للملفات الناقصة تحت `/mfe/*`، CORS فقط لو فيه origin تاني، gzip/brotli، security headers. **Nginx مش إلزامي.**

### ج) المرحلة 3 — Management demo: **مؤجلة**.

## 4. الخطة الجديدة من هشام: الريبو الجديد `TABMS-Front-Micro`
قبل أي publish: ننقل المشروع لـ `D:\Projects\Tab-MS\TABMS-Front-Micro`، ونعمل **test publish** على دومين تست مثل `dev-micro.tab-erp.com`. بعد نجاحه نعيد نفس الخطوات على `Tab-MS-Front`. **هشام بيعمل git بنفسه في الريبو الجديد.**

### خطوات النقل (اقتراح)
1. **انسخ** من `POC-B-Monorepo` للريبو الجديد (robocopy مثلاً): `apps/` `libs/` `tools/` `envs/` (runtime-config فقط) `release-catalog/` `package.json` `pnpm-lock.yaml` `pnpm-workspace.yaml` `angular.json` `nx.json` `tsconfig*.json` `federation.shared.js` `.gitignore` `.npmrc` (لو موجود).
2. **استبعد:** `node_modules/` (كل المستويات)، `.sandbox/`، `dist/`، `.angular/`، `.nx/`، `.tmp-measure/`، `server-sim/`.
3. **`releases/`:** متتنقلش (artifacts محلية للـ POC). الريبو الجديد يعمل releases جديدة بـ `release.js` v2. لو محتاجين دليل قديم، يفضل في مكانه في الـ POC.
4. **Worktrees:** متتنقلش. شغلهم موجود في main: POS 1.0.8 (cherry-pick `26c3e33`)، وتعديلات shell-lite 1.0.2 (الـ label + `module-launcher`) في `b1f5d85` (اتأكدت: موجودين في مصدر shell-lite 1.1.0 على main). يعني الريبو الجديد يبدأ من `main`.
5. **History:** لو عايزين تاريخ الـ POC: `git clone --no-hardlinks` من الـ POC ثم تغيير الـ remote. غير كده: commit واحد "import from POC". القرار لهشام.
6. `pnpm install` في الريبو الجديد، build واحد خفيف للتأكد (shell-lite local-sim).
7. **Workflows لكل app** (يتولدوا من `services/pipelines.yml` في ريبو infrastructure): `build-<app>` مع `paths` (`apps/<app>/**` + `libs/ui/**`, `libs/platform/**`, `libs/export/**`, `libs/api/<x>/**`)؛ و`deploy-env` (`workflow_dispatch`) بيشغّل `release:plan` وينشر/يرقّي/يرجّع بتبديل الـ manifest من غير build.
8. **env `dev-micro`:** ملف `envs/dev-micro/runtime-config.json` (من `tools/env-config.js` مع تعديل):
   - `redirectUri` = `https://dev-micro.tab-erp.com/auth-callback`، `post_logout_redirect_uri` = `https://dev-micro.tab-erp.com`.
   - **clientId جديد** يتسجّل عند أدمن الـ auth (OpenIddict) — **مش** `TABMS_Front` ولا `TABMS_Front_Prod`. التسجيل نفسه مش شغلنا.
   - API URLs: نفس dev backends؟ قرار.
9. Caddy: دومين `dev-micro.tab-erp.com` + مسار `/mfe/*` + قواعد الـ cache (شوف ملف النشر).
10. بعد نجاح التست: نفس الخطوات على `Tab-MS-Front` (بموافقة).

### أسئلة مفتوحة لأدمن Hetzner
1. قراءة `TAB-ERP/infrastructure` (`deploy.yml`, `services/pipelines.yml`, `gen_workflows.py`).
2. الـ image بيتسحب على السيرفر إزاي؟ فين أسرار النشر؟
3. نقدر نضيف container static للـ micro، وvolume للنسخ الثابتة؟
4. تعديل Caddy (دومين جديد + `/mfe/*`) منين ومين يعمله؟
5. DNS + شهادة لـ `dev-micro.tab-erp.com`.
6. الـ rollback الحالي فعلاً rebuild؟

## 5. قواعد صارمة للموديل الجاي
- **مفيش أي git action في ريبوهات Tab-MS** (Tab-MS-Front و TABMS-Front-Micro). هشام بيعمل commit/push بنفسه. في ريبو الـ POC: commits محلية كنقاط حفظ مسموحة.
- مفيش تعديل في `Tab-MS-Front` (قراءة فقط)، ولا في backends حقيقية، ولا database، ولا OpenIddict.
- مفيش deploy على أي سيرفر حقيقي.
- مفيش secrets في ملفات أو logs (متفتحش `D:\Projects\Tab-MS\docs\_HTZNER\token-*.json` ولا ملفات WireGuard).
- الـ RAM محدودة: أخف اختيار، build واحد في المرة، وقّف السيرفرات اللي إنت شغّلتها بس.
- **متمسحش أي حاجة على D:**.
- ملفات جديدة: UTF-8 بدون BOM + CRLF. الدوكيومنتس قصيرة وبالعربي. الردود لهشام في الشات بالعامية المصرية.
- `docs\docs.zip` متلمسوش. متسمّيش PowerShell helpers `Rd` أو `H`.
- حدّث `progress-notes.md` بعد كل خطوة.

## 6. مفتوح ومستني هشام
1. صلاحية قراءة `TAB-ERP/infrastructure`.
2. ملاحظات أمنية: ملفات `_HTZNER` فيها باسوردات و private key بنص واضح؛ `googleMapsApiKey` و`agGridLicenseKey` متسجلين في git؛ Node 18 انتهى دعمه.
3. الاختبارات اليدوية المحلية بتاعة هشام (3 اختبارات) على 4200/4301 — النتيجة لسه ما وصلتش.
