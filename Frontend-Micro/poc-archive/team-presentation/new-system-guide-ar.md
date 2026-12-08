# طريقة عمل system جديد (remote) — دليل مبرمج الـ Front

> المثال المرجعي: **Secretary** (`apps/secretary`). كل الخطوات تحت مأخوذة من ملفاته الفعلية في `POC-B-Monorepo`.
> الفكرة باختصار: كل system = مشروع مستقل في `apps/<name>` بيتعرض (expose) الـ routes بتاعته، والـ Shell (`apps/shell-lite`) بيحمّله وقت التشغيل من `federation.manifest.json`.

## 1) تجهيز مشروع الـ remote

1. **الأسرع: استخدم السكريبت المساعد** `tools/add-remote.js` (بينسخ نظام من `apps/shell` كنسخة، مش نقل):
   ```
   node tools/add-remote.js <system-folder> <appName> <port> <ExportName> [api-libs]
   # مثال secretary: node tools/add-remote.js secretary secretary 4204 SECRETARY_ROUTES admin,hr,inventory
   ```
   السكريبت بيعمل: مجلد النظام + الـ closure بتاعه، `package.json`، `federation.config.js`، `tsconfig*.json`، `secretary.routes.ts`، `poc-probe.ts`، نسخ `main.ts`/`styles.scss`/`index.html`/`bootstrap.ts` من `pos`، ونسخة من مشروع `pos` في `angular.json`، والـ scripts `serve:`/`build:`/`release:` في الـ root `package.json`.
   **السكريبت لا يعمل:** تسجيل الـ remote في الـ Shell، ولا `dev:<app>` (شوف الخطوة 3 و4).
2. **الملفات الناتجة (زي Secretary):**
   - `apps/secretary/package.json` — الاسم والإصدار `1.0.0` وdeps: `@tab/platform`, `@tab/ui`, `@tab/api-admin`, `@tab/api-hr`, `@tab/api-inventory` كلها `workspace:*`.
   - `apps/secretary/federation.config.js` — `name: 'secretary'`، و`exposes`: `'./routes'` → `secretary.routes.ts` و`'./probe'`، والـ shared بييجي من `../../federation.shared`.
   - `apps/secretary/src/app/tabms/pages/secretary/secretary.routes.ts` — `export const SECRETARY_ROUTES` بيحمّل `SecretaryModule` الأصلي زي ما هو.
   - `apps/secretary/src/main.ts` و`bootstrap.ts` — الـ standalone على 4204 بس لتجربة الـ UI لوحدها؛ الشغل العادي من الـ Shell على 4200.
   - `apps/secretary/tsconfig.json` — الـ paths لـ `@tab/*` + `"src/*": ["apps/secretary/src/*"]` (يعني `src/` بيشاور على الـ remote نفسه، مش على الـ Shell).
   - `apps/secretary/tsconfig.app.json` — `files`: `main.ts` + الـ routes + `poc-probe.ts`.
   - `apps/secretary/release-deps.json` — `requiresCapabilities` (مثال: `secretary.letters.v1`, `admin.branch.v1`).
   - `angular.json` — مشروع `secretary` (build: Native Federation، `serve-original` port **4204**، output `dist/secretary`).
3. **بعد السكريبت:** شغّل `pnpm install` عشان الـ workspace يربط `@tab/*` (الـ workspace: `apps/*`, `libs/*`).

## 2) تسجيل الـ system في الـ Shell (`apps/shell-lite`)

4. **Route في الـ Shell** — `apps/shell-lite/src/app/app-routing.module.ts`:
   ```
   { path: 'secretary', loadChildren: loadRemoteRoutes('secretary', './routes', 'SECRETARY_ROUTES') }
   ```
   لو اسم النظام في `OUT_OF_SCOPE_SYSTEMS` شيله (Secretary مش موجود فيها). الـ runtime guard في `apps/shell-lite/src/app/tabms/remote/load-remote-routes.ts` بيمنع تحميل remote غير متوافق مع الـ Shell.
5. **Manifest** — `apps/shell-lite/src/assets/federation.manifest.json`:
   ```
   "secretary": "http://localhost:4204/remoteEntry.json"
   ```
6. **القائمة / module-launcher:** مفيش mapping ثابت للأنظمة في الكود؛ الـ module-launcher والقائمة بيقروا من الـ menu API (backend) عن طريق `@tab/platform` (`TabSystemMenuService`)، و`SystemRouteService` بيحدد النظام من أول جزء في الـ URL = أول جزء من `PageUrl` بتاع النظام. يعني لازم الـ `PageUrl` المسجّل في الـ backend يبدأ بـ `secretary` (نفس الـ path في الخطوة 4). **ده محتاج تأكيد من الـ backend/الأدمن.**

## 3) التشغيل المحلي

7. **البورتات** — `tools/dev.js`: `PORTS = { pos: 4201, 'real-estate': 4203, secretary: 4204 }`، والـ Shell على 4200 (الـ proxy لـ 4205)، والـ releases على 4301.
   - أضف البورت بتاعك في `PORTS` في `tools/dev.js` (وكمان في `LOCAL_PORTS` في `tools/use-version.js`).
   - أضف `dev:<app>` في الـ root `package.json` (مثال: `"dev:secretary": "node tools/dev.js secretary"`) — السكريبت مش بيعملها.
8. **التشغيل:** `pnpm dev:secretary` → الـ Shell على 4200، وSecretary من 4204 محلياً، والباقي من الـ releases. تسجيل الدخول يدوي.

## 4) النشر (Release)

9. زوّد الإصدار في `apps/<app>/package.json` (لو مش أول release)، واتأكد إن الـ git tree نضيف.
10. `pnpm release:secretary` (= `node tools/release.js secretary`) → `releases/secretary/<version>/` (immutable) + `releases/secretary/<version>.release.json` + git tag `<app>-<version>`.
11. توجيه الـ manifest لنسخة: `node tools/use-version.js secretary <version> <manifestPath>` (الـ default بتاعه `apps/shell/...` فحدد manifest بتاع `shell-lite`؛ الـ rollback = نفس الأمر بنسخة أقدم). قبل النشر شغّل `pnpm release:plan`.
12. **CI path filter:** مفيش `.github/workflows` في الـ POC حالياً؛ المقترح (workflow لكل app مع `paths`: `apps/<app>/**` + `libs/*` اللي بيستخدمها) مكتوب في `docs/deployment/current-hetzner-front-deploy-ar.md`.

## 5) إضافة شاشة جديدة

الشاشات بنفس template الطريقة القديمة (`base-entry` وأخواته في `libs/ui/src/app/tabms/components/base/base-entry/`). **الفرق الوحيد هو الـ imports:**

| الحاجة | منين |
|---|---|
| UI (base components, shared module) | `@tab/ui/...` |
| base / theme / constants / common models وservices | `@tab/platform` |
| models وservices الخاصة بالنظام | `src/app/tabms/...` (جوه الـ remote نفسه) |

**مثال meeting-types** (`apps/secretary/src/app/tabms/pages/secretary/meeting-types/`):
- `meeting-types.component.ts`: `BaseModule` و`SharedModule` من `@tab/ui/...`، و`MeetingTypesService` من `src/app/tabms/services/secretary/meeting-types/...`.
- `meeting-types-form/meeting-types-form.component.ts`: `FormItem`, `BaseService` من `@tab/platform`، و`MeetingTypeDto` من `src/app/tabms/models/secretary/meeting-types/meeting-type`.
- `meeting-types-criteria/...`: `BaseService`, `ThemeLayoutService`, `RTL` من `@tab/platform`.
- الـ service: `BaseHttpService` و`environment` من `@tab/platform`.
- الـ route: `secretary-routing.module.ts` → `path: 'meeting-types/:id'` + `canActivate: [PermissionGuard]` + `loadComponent`.

## 6) الاختلافات عن الطريقة القديمة

| | الطريقة القديمة | الطريقة الجديدة |
|---|---|---|
| المشروع | app واحدة كبيرة (`Tab-MS-Front`) | Shell (`apps/shell-lite`) + remote لكل system (`apps/*`) |
| إضافة system | مجلد pages + routing جوه نفس الـ app | مشروع remote جديد (`add-remote.js`) + تسجيله في الـ Shell (route + manifest) |
| البناء والنشر | build واحد ونشر واحد لكل الأنظمة | build ونشر لكل system لوحده (`pnpm release:<app>`)، ونسخ immutable |
| الشاشات | template `base-entry` | **نفس الـ template**، الـ imports بس بتختلف (`@tab/ui`, `@tab/platform`) |
| الكود المشترك | جوه الـ app | `@tab/platform` (singleton من الـ Shell) و`@tab/ui` و`@tab/api-*` (libs) |
