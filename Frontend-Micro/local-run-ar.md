# تشغيل الـ Front الجديد (Micro) لوكال

> الريبو: `D:\Projects\Tab-MS\TABMS-Front-Micro` — كل الأوامر من جوه الفولدر ده.
## 0) التجهيز (أول مرة، وبعد أي pull فيه تغيير في المكتبات)
- محتاج Node 22 و pnpm. لو pnpm مش متسطب:
```powershell
corepack enable
corepack prepare pnpm@10 --activate
```
- تحميل المكتبات (ممكن ياخد حوالي 4 دقايق أول مرة):
```powershell
pnpm install
```
- مهم: استخدم `pnpm` مش `npm`، عشان المكتبات المشتركة (`@tab/*`) بتتربط بالـ workspace.

## البورتات
| الجزء | البورت |
|---|---|
| **الـ Shell (اللي بتفتحه في المتصفح)** | **4200** |
| Shell dev server (وراه الـ 4200) | 4205 |
| POS | 4201 |
| legacy (كل الأنظمة اللي لسه ما اتقسمتش: HR, GL, Inventory, Admin, ...) | 4202 |
| Secretary | 4204 |

افتح دايماً: **http://localhost:4200**

## 1) تشغيل الكل (Shell + POS + Secretary + legacy)
```powershell
pnpm dev:all
```
استنى رسالة `READY -> open http://localhost:4200/` وافتح **http://localhost:4200**.

## 2) تشغيل مشروع واحد (مثلاً POS)
الـ Shell **بيشتغل معاه أوتوماتيك**:
```powershell
pnpm dev:pos
```
Secretary بس:
```powershell
pnpm dev:secretary
```
الأنظمة اللي لسه ما اتقسمتش (legacy) بس:
```powershell
pnpm dev:legacy
```
- `legacy` ده remote عادي زي POS: فيه كل الأنظمة اللي لسه ما اتقسمتش (HR, GL, Inventory, Admin, Self-services, ...) وبيفتحوا جوه الـ Shell على نفس الروابط القديمة (مثال `/hr-system/...`).

## 3) الـ Shell لوحده
```powershell
pnpm dev:shell
```

## 4) نظام مش شغال لوكال ← يفتح من dev-micro (fallback)
- **من غير fallback:** أي نظام مش شغال لوكال (POS / Secretary / legacy) بيظهر له **«النظام غير متاح حاليًا»**.
- **مع fallback:** الأنظمة اللي مش شغالة لوكال بتتحمّل من النسخة المنشورة على dev-micro. اللي شغال لوكال دايماً بيكسب.

Shell + POS لوكال، والسكرتارية والـ legacy من dev-micro:
```powershell
node tools/dev.js pos --fallback=https://dev-micro.tab-erp.com
```
الـ Shell بس لوكال، وكل الأنظمة من dev-micro:
```powershell
node tools/dev.js --fallback=https://dev-micro.tab-erp.com
```
- الأداة بتقرا `https://dev-micro.tab-erp.com/assets/federation.manifest.json` وبتاخد منه الأنظمة اللي مش شغالة لوكال. لو ما قدرتش تقراه بتطبع تحذير وبتكمل عادي.
- **بديل يدوي:** ملف `tools/dev-manifest.local.json` (متجاهل في git) فيه:
  ```json
  {
    "secretary": "https://dev-micro.tab-erp.com/mfe/secretary/<version>/remoteEntry.json"
  }
  ```
  لو الملف موجود بيتقري بدل ما الأداة تسأل الدومين. الأنظمة اللي شغالة لوكال برضه بتكسب.
- **dev-micro لسه ما اتنشرش**، فالخيار ده هيتجرّب بعد أول نشر. ولازم السيرفر يسمح لـ `http://localhost:4200` يحمّل ملفات `/mfe/*` (CORS — مكتوب في برومبت الأدمن).

## 5) البيئات والـ login
- زي المشروع القديم بالظبط: 4 ملفات في **مكان واحد** `libs/platform/src/environments/`:

| الملف | امتى بيستخدم | الدومين |
|---|---|---|
| `environment.ts` | **لوكال** — أي `pnpm dev:*` من غير أي flag | `http://localhost:4200` (clientId `TABMS_Front`) |
| `environment.dev.ts` | نشر branch `development` | `https://dev-micro.tab-erp.com` |
| `environment.staging.ts` | نشر branch `staging` | `https://staging-micro.tab-erp.com` |
| `environment.prod.ts` | نشر branch `main` | `https://micro.tab-erp.com` |

- روابط الـ APIs في كل ملف = نفس ملف القديم بالظبط. الفرق الوحيد: الدومين، ومكتوب مرة واحدة في `const APP_URL` أول الملف (الـ workflow بيقراه من هناك).
- لوكال = **dev backends** زي القديم. **Login:** يرجع لـ `http://localhost:4200/auth-callback`، عشان كده افتح **4200** مش 4205.
- الـ Shell بس هو اللي بيتبني لكل بيئة. POS والسكرتارية بيستخدموا بيئة الـ Shell وقت التشغيل.

## 6) تعديل الكود وإعادة البناء
- تعديل في `apps/<app>` أو `libs/ui` أو `libs/api/*` أو `libs/platform`: الـ dev server بيعمل rebuild لوحده (watch).
- المتصفح مش بيعمل reload لوحده. اعمل **F5** بعد ما تشوف `Application bundle generation complete`.

## مشاكل شائعة
| المشكلة | الحل |
|---|---|
| الـ login مش راجع صح | إنت فاتح 4205. افتح 4200 |
| «النظام غير متاح حاليًا» | النظام ده مش شغال لوكال: شغّله، أو استخدم `--fallback` (قسم 4) |
| بورت مشغول (`EADDRINUSE`) | فيه تشغيل تاني شغال على 4200: `Get-NetTCPConnection -LocalPort 4200 -State Listen` |
| الجهاز بطيء / الرام قليلة | شغّل Shell + نظام واحد بس. كل dev server بياخد حوالي 1 جيجا |
