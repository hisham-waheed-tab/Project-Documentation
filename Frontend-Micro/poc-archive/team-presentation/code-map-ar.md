# خريطة الكود: كل حاجة مكانها فين — TAB ERP Micro Frontends

> خريطة "where is everything" للريبو `POC-B-Monorepo`. كل المسارات متأكد منها من الريبو نفسه.

## 1) شكل الريبو (زي VS Code Explorer)

```text
POC-B-Monorepo/
├─ apps/
│  ├─ shell-lite/              # الـ Shell (Host): layout، login/callback، systems، module-launcher، تحميل الـ remotes
│  ├─ pos/                     # remote نظام POS
│  ├─ secretary/               # remote نظام السكرتارية
│  ├─ real-estate/             # remote نظام العقارات
│  └─ shell/                   # نسخة الـ Shell القديم (baseline للمقارنة فقط، مش جزء من الشكل الجديد)
├─ libs/
│  ├─ platform/src/            # @tab/platform — runtime-shared singleton (نسخة واحدة لكل الأنظمة)
│  ├─ ui/src/                  # @tab/ui — مكونات الـ template (build-time: نسخة جوه كل remote)
│  ├─ api/
│  │  ├─ admin/src/            # @tab/api-admin/*  (build-time)
│  │  ├─ hr/src/               # @tab/api-hr/*
│  │  ├─ inventory/src/        # @tab/api-inventory/*
│  │  └─ pos/src/              # @tab/api-pos/*
│  └─ export/src/              # @tab/export — Excel/PDF export (build-time)
├─ tools/                      # سكريبتات: dev.js، release.js، release-plan.js، add-remote.js، use-version.js ...
├─ envs/                      # runtime-config لكل بيئة (dev، stage، prodsim)
├─ release-catalog/           # كتالوج بيانات الـ releases (backends.json)
├─ releases/                   # النسخ المنشورة (immutable) لكل app: releases/<app>/<version>/
├─ server-sim/                 # محاكاة السيرفر المنشور محلياً (shell-lite على 4200)
├─ federation.shared.js        # إعدادات الـ shared لكل التطبيقات (الـ singletons)
├─ tsconfig.base.json          # الـ paths: ربط @tab/* بمجلدات libs
├─ pnpm-workspace.yaml         # الـ workspace: apps/*، libs/platform، libs/ui، libs/api/*
└─ angular.json / package.json # مشاريع الـ build والـ scripts
```

## 2) مجموعة Runtime-shared (إصدار واحد لكل الأنظمة، بييجي من الـ Shell وقت التشغيل)

- **`@tab/platform`** → `libs/platform/src` (الـ public API في `libs/platform/src/index.ts`):
  - الـ session والـ token والـ branch: `services/session/session-wrapper.service.ts` (`access_token`، `currentDefaultBranchSubject$`).
  - الـ env والـ runtime-config: `environments/environment.ts`، `runtime-config.ts`، `services/app-config.service.ts`.
  - الأساس: `BaseHttpService` (`services/base/base-http.service.ts`)، `BaseService` (`services/base/base.service.ts`)، `FormItem` (`models/base/base.ts`).
  - الـ theme والـ constants: `RTL` وconst (`app/@theme/const.ts`)، `ThemeLayoutService` (`app/@theme/services/theme-layout.service.ts`).
  - القائمة والصلاحيات: `services/menu/*`، `services/admin/userPermissions/*`، `permission.guard`، `SystemRouteService`.
- **Angular، Material/CDK، `@ngx-translate/core`، `ngx-toastr`، `rxjs`** → من `node_modules`، ومتعلّمة `singleton: true` في `federation.shared.js`.
- **كود خاص بالـ Shell فقط** → `apps/shell-lite/src/app`:
  - الـ layout: `@theme/layouts` (toolbar، menu، breadcrumb، footer، configuration) + `@theme/helpers` (guards وinterceptors مثل `auth.guard`، `basic-auth.interceptor`).
  - login وcallback وhome وsystems: `tabms/components/admin/tab-systems` (routes: `systems`، `default`، `auth-callback`)، و`tabms/services/Auth` (`auth2Service`، `auth-token-refresh`).
  - `tabms/components/module-launcher`، و`tabms/remote` (تحميل الـ remotes + out-of-scope + incompatible/unavailable)، و`poc/update-watcher.ts`.
- **الأثر:** أي تغيير في المجموعة دي بيوصل لكل الأنظمة لما الـ Shell يتبني ويتنشر.

## 3) مجموعة Build-time (كل system بياخد نسخته، فالإصدار لكل system لوحده)

- **`@tab/ui`** → `libs/ui/src`: `app/tabms/components/base` (`base-entry`، `base-grid`، `base-form`، `base-criteria` ...) و`app/demo/shared` (`SharedModule`) و`app/@theme/components` و`app/tabms/pipes`.
- **`@tab/api-*`** → `libs/api/<name>/src` (models وservices للـ API): admin، hr، inventory، pos.
- **`@tab/export`** → `libs/export/src` (`ExportService`، Excel/PDF). اتنقل من `@tab/platform` في المرحلة 2.
- **ليه "نسخة" مش "ربط مباشر"؟** الـ import بيتحل وقت الـ build عن طريق `paths` في `tsconfig.base.json` (مثلاً `"@tab/ui/*": ["libs/ui/src/*"]`) وربط pnpm `workspace:*` في `package.json` بتاع الـ app. الكود بيتدمج جوه ملفات الـ remote نفسه (bundle). فالـ POS ممكن يكون فيه إصدار من `ui`، والـ Secretary إصدار تاني، لحد ما الـ Secretary يتبني ويتنشر من جديد. مفيش حاجة بتتغيّر "live" عند الـ Secretary لما `libs/ui` يتغيّر.

## 4) كود خاص بالـ system (System-private)

- `apps/<system>/src/app/tabms/`: الـ pages والخدمات والـ models بتاعته. مثال Secretary:
  - `apps/secretary/src/app/tabms/pages/secretary/` و`pages/contacts/`
  - `apps/secretary/src/app/tabms/services/contacts/ledger-codes/ledger-codes.service.ts`
  - `apps/secretary/src/app/tabms/models/secretary/meeting-types/meeting-type.ts`
- الـ alias `src/*` في `apps/secretary/tsconfig.json` بيشاور على `apps/secretary/src/*` (الـ remote نفسه).

## 5) قاعدة: الكود الجديد أحطه فين؟

1. مستخدم في **system واحد بس** → جوه `apps/<system>`.
2. **UI أو API مشترك** بين أكتر من system → `libs/ui` أو `libs/api/<name>` (نسخة لكل system).
3. لازم يكون **نسخة واحدة وقت التشغيل** (login، token، branch، global state، env) → `libs/platform`.
4. مش متأكد؟ اسأل: "لو كل system عنده نسخة مختلفة، هيبوظ حاجة؟" لو أيوه → platform. لو لأ → ui/api أو الـ app.

## 6) أعرف الـ lib في أنهي مجموعة إزاي؟

- افتح `federation.shared.js` (كل `federation.config.js` في التطبيقات بيعمل `...sharedConfig` منه):
  ```js
  shared: share({ '@angular/core': { singleton: true, strictVersion: true, requiredVersion: 'auto' }, ... }),
  sharedMappings: ['@tab/platform'],
  ```
- اللي في `shared` أو `sharedMappings` = **runtime-shared** (Angular/Material/translate/toastr/rxjs و`@tab/platform`).
- اللي مش موجود فيهم (`@tab/ui`، `@tab/api-*`، `@tab/export`) = **build-time** (نسخة جوه كل app).
- مفيش `skip` في إعدادات الريبو حالياً؛ الفصل معمول بـ `sharedMappings: ['@tab/platform']` بس.
