<div dir="rtl" markdown="1">

# سير عمل مبرمج الفرونت بعد فصل الأنظمة — Tab-MS-Front

> **أُعدّ لـ:** م. هشام — **التاريخ:** 2026-12-06 — **تابع لـ:** [الخطة](Micro-Frontends-Plan.md) · [سيناريوهات الرفع في الريبوهات المنفصلة](Release-Scenarios-MultiRepo.md)
> **الحالة:** تصوّر مقترح. **لا يوجد تنفيذ بعد.** أسماء الأدوات والأوامر (مثل `tab-dev`) **مقترحات** وليست موجودة.
> **الرموز:** ✅ حقيقة تحققت منها في الكود/التوثيق — 🟡 مقترح — ❓ تخمين يحتاج تجربة (POC).

---

## 0) الصورة في دقيقة

- **ريبو واحد** (workspace واحد) فيه: **Shell** + **تطبيق لكل نظام** (HR, GL …) + **مكتبات** (`libs/`).
- كل نظام له **بناء وصورة ونشر ورجوع** مستقل. الـ Shell يعرف أي إصدار نشط لكل نظام من **manifest**.
- المبرمج يشغّل محليًا **الـ Shell + نظامه فقط**؛ بقية الأنظمة تُحمَّل من **dev على Hetzner**.
- تعديل مكتبة داخلية (مثل `libs/api/hr`) **لا يحتاج `npm`**؛ هي كود في نفس الريبو، والـ CI يعيد بناء **المتأثرين فقط**.

```mermaid
graph LR
  subgraph PC[جهاز المبرمج]
    SH[Shell :4200] -->|يحمّل| HRL[HR محلي :4201]
  end
  SH -->|manifest + بقية الأنظمة| DEV[(dev-app.tab-erp.com/mfe)]
  DEV --> GLR[GL على Hetzner]
  DEV --> INVR[Inventory على Hetzner]
  SH -->|APIs| API[dev-*-api.tab-erp.com]
```

---

## 1) سؤالك: «هل `npm i` سيحدّث كل شيء؟»

**لا.** في الريبو الواحد:

| الأمر | ماذا يفعل |
|---|---|
| `npm ci` (أو `npm i`) | يثبّت ما في `package-lock.json` **مرة واحدة لكل الريبو**. لا يرقّي شيئًا ما لم تغيّر `package.json`. |
| تعديل `libs/api/hr` | **كود مصدر** وليس حزمة npm؛ لا تحتاج تثبيتًا. يظهر في البناء التالي لأي نظام يستورده. |
| ترقية حزمة (مثل Kendo) | تغيير سطر واحد في `package.json` ⇒ تصير نسخة **واحدة للجميع**. لكن لا يتغير شيء في الإنتاج حتى **يُبنى ويُنشر** كل نظام. |

بالمقارنة: في **ريبوهات منفصلة** تصير `libs/api/hr` حزمة npm خاصة، وكل ريبو يحتاج `npm i @tab-erp/api-hr@1.4.0` ليأخذ التعديل (انظر §11).

---

## 2) هيكل الـ workspace المقترح 🟡

```text
Tab-MS-Front/
  apps/
    shell/            ← layout, auth callback, menu, launcher, admin, tab-administration, account-settings*
    hr/  gl/  inventory/  pos/  work-orders/  ...   ← تطبيق (remote) لكل نظام يُقرَّر
  libs/
    api/              ← مكتبة لكل backend (models + HTTP services بلا حالة)
      hr/  gl/  inv/  pos/  fa/  re/  sec/  ss/  tm/  zatca/  marketing/  dd/  wo/  admin/
    platform/         ← مشترك بحالة (يُحمَّل مرة واحدة): auth, session, data-access (BaseHttpService), config, localization, events
    ui/               ← layout, theme, controls, grid, forms (Base Entry/Grid)
  tools/tab-dev/      ← سكربت التشغيل المحلي (مقترح)
```
\* أي الأنظمة تصير تطبيقات منفصلة يقرره م. هشام لاحقًا؛ admin وtab-administration وaccount-settings غالبًا تبقى في الـ Shell.

**ربطه بالكود الحالي ✅:** كود النظام اليوم موزّع على `tabms/pages/<sys>` و`tabms/services/<sys>` و`tabms/models/<sys>`.
- `pages/hr-system` ← `apps/hr`
- `services/hr-system` + `models/hr-system` ← `libs/api/hr`
- `tabms/components/{base,global,shared}` ← `libs/ui` (بعد عكس الاعتماد على business؛ انظر الخطة §2)

**مكتبات `libs/api/*` (قرارك):** واحدة لكل backend بحسب مفاتيح `environment` ✅: `apiUrlHR, GL, Inv, POS, FA, RE, Sec, SS, TM, Zatca, Marketing, DesktopDashboard`، وأضفت 🟡 `WOrder` (work-orders) و`host` (admin). **لا تُشارَك بـ Federation**؛ تُدمج داخل كل تطبيق يستوردها لأنها بلا حالة.

**ما يُشارَك بـ Federation 🟡:** `libs/platform/*` (Angular, RxJS, OAuth, ngx-translate، الجلسة، SignalR) و`libs/ui` الثقيلة (Base Grid/Entry) كي لا تتكرر في كل تطبيق. ❓ يحسمها الـ POC.

---

## 3) اليوم الأول

```bash
git clone https://github.com/TAB-ERP/TABMS-Front.git
cd TABMS-Front
git checkout development
npm ci                      # مرة واحدة فقط لكل الريبو
npm run dev:hr              # 🟡 يشغّل Shell + HR (انظر §4)
```
- ✅ حاليًا: `npm start` يشغّل `ng serve --open` بذاكرة `--max_old_space_size=8192` (`package.json`).
- ✅ جهازك عليه Node v22 والـ Dockerfile على `node:18-alpine`. ❓ Angular 17.3 يدعم رسميًا 18/20 — تأكد من نسخة Node قبل التجربة.
- ✅ `config.local.json` ملف محلي مستثنى من git (`.gitignore`) ويُقرأ على localhost فقط (`AppConfigService`).

---

## 4) التشغيل المحلي اليومي

### كيف يعمل 🟡
1. `npm run dev:hr` يشغّل **تطبيق HR** على `4201` (يقدّم `remoteEntry.json` فقط) و**الـ Shell** على `4200`.
2. الـ Shell يقرأ manifest بيئة dev: `https://dev-app.tab-erp.com/mfe/manifest.json` ويحمّل منه GL وInventory …
3. السكربت يضبط **override** لـ HR: `hr → http://localhost:4201/remoteEntry.json` (مثلًا في `localStorage` أو `?mfe=hr@4201`، **في بناء التطوير فقط** ولا يعمل في production؛ لا روابط عشوائية في الإنتاج).

| الخدمة | المنفذ | مصدر الكود |
|---|---|---|
| Shell | 4200 | محلي |
| HR | 4201 | محلي (ما تعدّله) |
| GL / Inventory / POS … | — | dev على Hetzner |
| APIs | — | `dev-*-api.tab-erp.com` |

`npm run dev:hr gl` ⇒ HR على 4201 وGL على 4202 محليين. `npm run dev:stop` يوقف الكل.

### الدخول (Login) ✅
- بناء `local` الحالي يستعمل `environment.ts`: `redirectUri = http://localhost:4200/auth-callback` و`clientId = TABMS_Front` ويتصل بـ **dev-auth** و**dev APIs**.
- **لذلك المنفذ 4200 يجب أن يبقى للـ Shell.** الـ Remotes على 4201+ **لا تحتاج تسجيل redirect** لأنها لا تنفّذ لوجن؛ تُحمَّل داخل صفحة الـ Shell.

### الذاكرة ❓
- اليوم: `ng serve` واحد لكل التطبيق ≈ 7GB (كلام م. هشام).
- بعد الفصل: عمليتان أصغر (Shell + نظام واحد). **تخمين:** أقل بوضوح؛ **نقيسها في الـ POC** ولا نعد بأرقام.
- خيار أوفر 🟡: شغّل HR فقط وافتح **Shell المنشور على dev** مع override إلى `localhost:4201` (بلا Shell محلي).

### يلزم من الأدمن 🟡
ترويسات CORS على `/mfe/*` في dev (Caddy) لأن صفحة `localhost:4200` تحمّل ملفات من `dev-app.tab-erp.com`. ❓ غير مُتحقق.

---

## 5) سيناريوهات العمل اليومي

### 5.1 إضافة/تعديل شاشة داخل نظام (مثال: شاشة جديدة في HR)
1. أنشئ فرعًا: `Hisham/task/123-new-hr-screen` ✅ (نمط الفروع الحالي، مثل `Aya/task/11-HRSystem`).
2. `npm run dev:hr`، وعدّل في `apps/hr/...` كما تفعل اليوم (BaseEntry/Field Dictionary/GridList).
3. **لا يتغير شيء** في: المسار `<path>/:id` و`PermissionGuard` وmenuId/menukey/pageparameters وقاموس الحقول وتسجيل القائمة (تبقى خطوات منفصلة بطلب صريح — `AGENTS.md` ✅).
4. PR إلى `development` ⇒ CI يبني **HR فقط** وينشره على dev (§7).

### 5.2 استعمال backend نظام آخر (مثال: work-orders تحتاج Employee من HR)
- ✅ اليوم: `work-orders` تستورد `hr-system/.../employees-lookup.model` مباشرة، وadmin وfixed-asset تستوردان services/models HR.
- بعد الفصل: `import { EmployeeLookup } from '@tab/api-hr'` (🟡 اسم الـ alias). **ممنوع** `import ... from 'apps/hr/...'` (قاعدة lint).
- `libs/api/hr` تُدمج داخل work-orders عند بنائه (لا مشاركة Federation).

### 5.3 تعديل service/model مشترك (مثال: حقل جديد في Employee)
1. عدّل `libs/api/hr` (نفس الـ PR الذي يعدّل الشاشة).
2. `npx nx affected -t build` (🟡 Nx) يبني: **hr + work-orders + admin + fixed-asset** (المستهلكون فقط).
3. **قاعدة:** تغيير **إضافي** فقط (حقل جديد اختياري). لا حذف ولا إعادة تسمية قبل أن يتوقف الجميع عن استعمالها (expand → migrate → contract — الخطة B9).
4. ما يُنشر: المتأثرون فقط. ولو لم تنشر work-orders بعد فهي تعمل بنسختها القديمة ولا تنكسر (لأن التغيير إضافي).

### 5.4 تعديل UI مشترك أو Shell
| ما عدّلته | من يتأثر | القاعدة |
|---|---|---|
| زر/كنترول في `libs/ui` | كل من يستعمله (تقريبًا الكل) | CI يبني الكل. التغيير **متوافق خلفيًا**. تنشر على موجات (نظام نظام). |
| Theme / layout | الـ Shell أساسًا | يُنشر الـ Shell فقط ما لم تتغير واجهة بين Shell وRemotes. |
| Auth / interceptors / SignalR / القائمة (`libs/platform`, Shell) | **الكل** (مشترك singleton) | كسر الواجهة = MAJOR ⇒ **نافذة نشر منسّقة** (Shell + كل الأنظمة) مع رجوع كامل. |

- ✅ الـ interceptors الستة تُسجَّل مرة واحدة في `AppModule` (Session → Stimulsoft → BasicAuth → HrContext → Error → RateLimitRetry)؛ **التطبيقات الفرعية لا تسجّل interceptors** 🟡.
- **ترتيب النشر عند تغيير مشترك مهم:** الـ Shell أولًا ثم الأنظمة؛ ويتحقق الـ Shell من `platformCompatibility` في manifest (الخطة B1).

### 5.5 الترجمة والإعدادات والأصول
- **الترجمة:** ✅ اليوم داخل الـ bundle (`ar.json` ≈ 507KB). بعد الفصل 🟡 ملف ترجمة لكل نظام يُحمَّل وقت التشغيل (`/assets/i18n/hr/ar.json`) بـ namespace. فتعديل نص في HR = نشر HR فقط.
- **الإعدادات:** ✅ `/assets/config.json` + `AppConfigService` موجودان. 🟡 نملأ `environment` منه (واجهة توافق) وهو واحد للـ Shell ويُمرَّر للأنظمة. مفتاح التخزين بـ namespace (`hr.*`).
- **الأصول (صور/خطوط):** كل تطبيق يحمل أصوله تحت `/mfe/<sys>/releases/<ver>/assets`. ✅ الأصول العامة (`apexcharts` script وstyles في `angular.json`) تبقى في الـ Shell فقط.

### 5.6 التنقل بين الأنظمة وفتح شاشة نظام آخر
- **تنقل عادي:** `router.navigate(['/hr-system', pageId])` — لا يتطلب استيراد كود HR، ويعمل داخل نفس الـ Shell بلا إعادة تحميل.
- **تضمين مكوّن من نظام آخر** (مثل اختيار موظف داخل work-orders): بالترتيب من الأفضل: (1) `libs/ui` إن كان عامًا، (2) **feature مكشوفة** من HR تُحمَّل `loadRemoteModule` (HR يجب أن يكون متاحًا)، (3) رابط/نافذة.
- ✅ المسارات العامة `:module/employees-basic/:id` و`:module/departments-basic/:id` موجودة في الراوتر الرئيسي وتبقى في الـ Shell وتحمّل المكوّن من HR remote.
- **الأحداث بين الأنظمة:** ✅ `BroadcastChannel('data-updates')` وغيرها تعمل لأن الـ origin واحد. 🟡 نعرّف أسماء القنوات وأنواع الرسائل في `libs/platform/events` ولا يخترع كل نظام قناته.

---

## 6) Git: الفروع، PR، التعارضات
- ✅ الفروع: `development` ← `staging` ← `main` (الإنتاج). كل دفع على واحد منها يشغّل workflow نشر (`hetzner-dev/staging/prod.yml`).
- 🟡 **نفس المسار بعد الفصل.** لا ريبوهات ولا فروع جديدة. فرع المبرمج: `<الاسم>/task/<رقم>-<وصف>`، PR إلى `development`.
- **التعارضات:** كل نظام مجلد مستقل (`apps/hr`) فتقل التعارضات بين من يعملون على أنظمة مختلفة. مجلدات `libs/` المشتركة تستحق مراجعة PR أدق: 🟡 `CODEOWNERS` وقواعد lint تمنع استيراد نظام لآخر.
- **Hotfix 🟡 (للتأكيد):** فرع من `main` ⇒ إصلاح ⇒ PR إلى `main` ⇒ نشر النظام المتأثر فقط ⇒ `cherry-pick` إلى `staging` و`development`.

---

## 7) CI/CD: النشر والرجوع

### الوضع اليوم ✅
ثلاث workflows مولَّدة من `TAB-ERP/infrastructure` (`pipelines.yml` + `gen_workflows.py`) تستدعي `deploy.yml@v1` بصورة واحدة `tabms-web`، والـ Dockerfile يبني ثم يقدّم بـ `http-server`.

### بعد الفصل 🟡
| الخطوة | ما يحدث |
|---|---|
| 1. دفع إلى `development` | CI يحسب **affected** (`nx affected`) ويبني التطبيقات المتأثرة فقط |
| 2. صورة لكل تطبيق | `tabms-shell`, `tabms-hr`, `tabms-gl` … (إدخالات في `pipelines.yml`) — **نبني في CI مرة** وننسخ الناتج لصورة nginx صغيرة |
| 3. نشر ثابت | `/mfe/hr/releases/1.3.0/` لا يُستبدل أبدًا |
| 4. تفعيل | تحديث سطر HR في `manifest.json` (ذريًا) |
| 5. إشعار المستخدم | الـ Shell يفحص `manifest.json` (no-cache) كل بضع دقائق وعند عودة التبويب، ويعرض «تتوفر نسخة جديدة، حدّث الصفحة» دون قطع الجلسة |
| 6. رجوع | تغيير سطر HR إلى `1.2.0` (نسخ الأصول القديمة محفوظة): لا بناء، ولا لمس بقية الأنظمة |

**جدول النشر:**

| عدّلت | يُبنى | يُنشر | الرجوع |
|---|---|---|---|
| شاشة في HR | hr | hr | hr فقط |
| `libs/api/hr` | hr + مستهلكوها | هؤلاء | كل واحد |
| `libs/ui` | الكل | الكل (على موجات) | كل واحد |
| Shell | shell (+ اختبار توافق) | shell | shell |

**يلزم من الأدمن 🟡:** مسار Caddy لكل `/mfe/<sys>/` + مكان الـ manifest + إدخالات `pipelines.yml`. ❓ لا أعرف إن كان `gen_workflows.py` يدعم **path filters** أو matrix ديناميكي؛ يُسأل الأدمن (انظر الأسئلة).

**قبل ذلك (مكسب سريع ✅):** `no-cache` لـ `index.html` وتفعيل hashing على `development` (انظر الخطة).

---

## 8) الترقيات

- **حزمة طرف ثالث (Kendo / AG Grid):** `npm i @progress/kendo-angular-grid@x` في فرع ⇒ نسخة واحدة للجميع ⇒ `nx affected` يبني من يستعملها ⇒ اختبار ⇒ نشر **نظامًا نظامًا**. الحزم غير المشتركة تُدمج في كل تطبيق عند بنائه، فلا مشكلة إن بقي نظام على نسخته القديمة مؤقتًا. ❓ AG Grid/Kendo/Stimulsoft تُختبر في الـ POC.
- **Angular (بعد الفصل — قراره):** `ng update` **مرة واحدة** للـ workspace. Angular وRxJS وOAuth وTranslate مشتركة (singleton) ⇒ **قرار منصة للجميع**: نافذة نشر واحدة (Shell + كل الأنظمة) ورجوع كامل. ✅ اليوم: Angular 17.3.10، و`@angular/cli` 17.3.10.

---

## 9) تشخيص مشكلة إنتاج وسقوط remote

- **أين المشكلة؟** ✅ اللوجات في Grafana/Loki (label `container`). 🟡 نضيف اسم النظام وإصداره لأخطاء الفرونت، وشاشة «حول» تعرض إصدار كل نظام.
- **إعادة الإنتاج:** افحص إصدار HR المنشور (مثل `1.3.0`) ⇒ `git checkout hr-1.3.0` (🟡 tag لكل إصدار) ⇒ `npm run dev:hr`.
- **إن سقط remote:** الـ Shell يعرض «النظام غير متاح مؤقتًا» مع إعادة المحاولة؛ بقية الأنظمة والـ Shell تعمل. الإصلاح السريع: **رجوع manifest** لإصدار سليم.
- ✅ الصلاحية الحاسمة في الـ Backend دائمًا، لا في إخفاء الشاشة.

---

## 10) يوم في حياة مبرمج (مثال متخيَّل)

**أحمد** يعمل على HR:
- **9:00** `git pull` على `development` ثم `npm run dev:hr`. يفتح `localhost:4200`، يدخل بنفس حسابه على dev-auth، ويرى HR المحلي وبقية الأنظمة من dev.
- **10:00** مهمة: حقل «رقم الهوية» في Employee يُستعمل في work-orders أيضًا. يعدّل `libs/api/hr` وشاشة HR وشاشة work-orders. يشغّل `npm run dev:hr work-orders`.
- **12:00** PR. CI يبني 4 تطبيقات (hr, work-orders, admin, fixed-asset) ولا يبني GL ولا POS.
- **13:00** بعد الدمج في `development`: ينشر 4 تطبيقات على dev. الـ manifest يتحدّث، ومن فتح الصفحة يرى التنبيه «نسخة جديدة».
- **16:00** مهمة صغيرة: تعديل نص ترجمة في HR ⇒ نشر HR وحده.
- **الأسبوع القادم** staging ثم production بالموافقة. لو ظهر عطل في HR على production: **رجوع HR فقط** بسطر في manifest.

---

## 11) ريبو واحد أم ريبوهات منفصلة؟

### الفكرة
- **ريبو واحد:** كل الكود في مكان واحد، لكن **النشر منفصل** لكل نظام. (قرارنا.)
- **ريبوهات منفصلة:** كل نظام ريبو، والمشترك يصير **حزم npm خاصة** (GitHub Packages)، وبعض الفرق يعمل في VS Code multi-root.

```mermaid
graph TD
  subgraph واحد[ريبو واحد]
    A[apps/hr] --> L[libs/api/hr]
    B[apps/work-orders] --> L
    C[apps/shell]
  end
  subgraph متعدد[ريبوهات]
    H[ريبو hr] -->|npm i @tab/api-hr| P[(Private NPM)]
    W[ريبو work-orders] -->|npm i @tab/api-hr| P
    LIB[ريبو api-hr] -->|publish| P
  end
```

### نفس التغيير في النموذجين

| المثال | ريبو واحد | ريبوهات منفصلة |
|---|---|---|
| **إضافة حقل في Employee** (HR + work-orders) | PR واحد، `nx affected` يبني التطبيقين، ويُختبران معًا | 3 PR: ريبو `api-hr` ⇒ نشر الحزمة `1.4.0` ⇒ PR في hr لرفع النسخة ⇒ PR في work-orders. وفترة تفاوت إصدارات |
| **ترقية Angular** | `ng update` مرة، PR واحد | 15–17 ريبو، كل واحد على حدة، ولا بد من تنسيق الـ Shell والـ Remotes |
| **إصلاح زر مشترك** | تعديل `libs/ui` ويُبنى المتأثرون | نشر نسخة المكتبة ثم رفعها في كل ريبو ثم نشر كل ريبو |
| **إعادة هيكلة (تغيير اسم دالة مشتركة)** | عملية بحث/استبدال واحدة وبناء واحد يتأكد | تغيير عبر عدة ريبوهات ونسخ |
| **صعود مبرمج جديد** | `git clone` واحد و`npm ci` واحد | عدة clones وصلاحيات وتسجيل الدخول على registry |

### المزايا والعيوب

| | ريبو واحد | ريبوهات منفصلة |
|---|---|---|
| **المزايا** | تغيير ذري عبر الأنظمة؛ بلا registry؛ إعداد واحد للـ CI؛ ترقية واحدة؛ فهم أسهل | عزل صلاحيات الكود؛ CI أصغر لكل ريبو؛ ملكية واضحة؛ فرق مستقلة تمامًا |
| **العيوب** | CI يحتاج affected وإلا بطيء؛ الريبو أكبر؛ كل الفرق ترى كل الكود؛ يحتاج انضباط حدود (lint) | تكلفة نشر الحزم؛ تفاوت إصدارات؛ ترقيات مرهقة؛ تعارضات وجسور بين الريبوهات؛ نسخ متعددة لإعدادات CI |
| **تكلفة فريق من 3** | ❓ منخفضة: أيام لإعداد Nx وCI | ❓ أعلى بوضوح: registry + 15 pipeline + أدوات تنسيق (تخمين) |

### متى تستحق الريبوهات؟ ❓
عند **فرق مستقلة** (عشرة مبرمجين فأكثر)، أو **مقاول خارجي** يجب ألا يرى بقية الكود، أو متطلبات امتثال تفصل الصلاحيات، أو حين يبطؤ الريبو الواحد رغم `affected` والـ cache. **ليس عندنا أي منها اليوم.**

### التوصية
**ريبو واحد.** السبب: فريق من 3 يعمل على كل الأنظمة، والهدف **نشر منفصل لا ملكية منفصلة**، والريبو الواحد يعطي النشر المنفصل دون تكلفة الحزم الخاصة. يمكن لاحقًا استخراج نظام لريبو منفصل لأن الحدود (`apps/` و`libs/`) موجودة مسبقًا — فالقرار **قابل للتراجع**. لسيناريوهات الرفع لو اخترنا ريبوهات منفصلة (مثل رفع Inventory دون شغل HR غير المنتهي في المشترك): [Release-Scenarios-MultiRepo.md](Release-Scenarios-MultiRepo.md). القرار لم يُغلق.

---

## 12) ما أخذناه من تصور ChatGPT وما خالفناه

| الفكرة | الموقف | السبب |
|---|---|---|
| `tab-dev start hr` / `start hr gl` / `stop` | ✅ **أخذناها** (أوامر npm مقترحة) | تغني عن تشغيل كل شيء. نبدأ بسكربت بسيط، وواجهة UI اختيارية لاحقًا. |
| جدول «Shell 4200 / HR 4201 / GL من Hetzner» | ✅ أخذناه | نفس منطق §4. |
| جدول النشر (تعديل HR ⇒ نشر ورجوع HR فقط) | ✅ أخذناه | هو الهدف الأساسي (§7). |
| manifest ديناميكي | ✅ أخذناه | مع تنبيه التحديث ورجوع بسطر واحد. |
| **ريبوهات منفصلة + Private NPM + VS Code multi-root** | ❌ **خالفناه** | قرار الريبو الواحد (§11). لا نحتاج registry. مجلد واحد في VS Code يكفي. |
| UI/Launcher مستقل | 🟡 مؤجل | أمر CLI يكفي في البداية؛ واجهة لاحقًا إن رأينا فائدة. |

---

## 13) حقائق ومقترحات وتخمينات

**✅ مؤكد في الكود/التوثيق:** `local` serve default ويستعمل `environment.ts` (dev APIs وdev-auth وclient `TABMS_Front` وredirect `localhost:4200`)؛ `config.json` و`config.local.json` و`AppConfigService`؛ الـ workflows الثلاثة وصورة `tabms-web` والـ `http-server`؛ فروع `development/staging/main`؛ نمط أسماء الفروع؛ الـ interceptors الستة في `AppModule`؛ كود النظام موزّع على pages/services/models؛ الترجمة داخل الـ bundle؛ الاستيراد بين الأنظمة (work-orders ← hr، وadmin/fixed-asset ← services/models HR).

**🟡 مقترح (غير موجود):** `apps/` و`libs/` وNx، `npm run dev:*`، override للـ manifest، `@tab/api-*`، tag لكل إصدار، `CODEOWNERS`، ترجمة وقت التشغيل لكل نظام.

**❓ تخمين/يحتاج POC:** الذاكرة بعد الفصل؛ مشاركة `libs/ui` عبر Federation؛ CORS على `/mfe/*`؛ توافق AG Grid/Kendo/Stimulsoft؛ توافق Node 22 مع Angular 17.3؛ هل `gen_workflows.py` يدعم path filters؛ هل Nx يدعم ترحيل المشروع الحالي بسلاسة؛ تكاليف الريبوهات المنفصلة.

**أسئلة (للأدمن/هشام):**
1. هل نبدأ بـ **Nx** أم **Angular workspace** عادي؟ *(توصيتي: Nx لأن `affected` والـ graph وحدود المكتبات جاهزة؛ يُحسم في الـ POC.)*
2. هل يدعم `gen_workflows.py`/`pipelines.yml` تشغيلًا شرطيًا بحسب المسارات أو matrix ديناميكي؟ *(مثال: دفع يمس `apps/hr` فقط يبني hr.)*
3. من يحدّث `manifest.json` على الخادم ومن أين يُخدَّم؟ *(Caddy + ملف على volume؟)*

</div>
