# Prompt للأدمن: نشر الـ Front الجديد (Micro Frontends) على Hetzner

> انسخ الملف ده كله وادّيه للـ AI بتاعك. المطلوب منه يساعدك تجهّز النشر **التجريبي** على السيرفر.
> إنت عارف النشر العادي للـ front والـ back والـ subdomains، فالملف ده فيه **الفرق بس** بين الطريقة القديمة والجديدة.

---

## الدور
إنت بتساعد أدمن سيرفر Hetzner بتاع TAB ERP. السيرفر عليه Docker containers وقدامهم Caddy كبوابة لكل الدومينات، والنشر بيتم بـ GitHub Actions عن طريق `TAB-ERP/infrastructure` (`deploy.yml@v1` والـ workflows بتتولد من `services/pipelines.yml` بـ `gen_workflows.py`).
عايزين نضيف نشر تجريبي لـ front جديد مقسوم لأجزاء، **من غير ما نلمس النشر الحالي** (`dev-app` / `staging-app` / `app` `.tab-erp.com` تفضل زي ما هي).

## الطريقة القديمة (للمقارنة)
- ريبو `Tab-MS-Front`: Angular app واحدة.
- push على `development` / `staging` / `main` ← build كامل جوه Dockerfile ← image `tabms-web` ← container ← Caddy.
- البيئة بتتحدد **وقت الـ build** (`environment.*.ts`)، يعني artifact مختلف لكل بيئة.
- أي تعديل في أي شاشة = build ونشر للـ front كله. والـ rollback = rebuild.

## الطريقة الجديدة باختصار
- ريبو جديد: **`TAB-ERP/TABMS-Front-Micro`** (pnpm monorepo، Angular 17 + Native Federation).
- الـ front بقى **4 أجزاء كل واحد بيتنشر لوحده**:
  - `shell` = الـ Shell (الإطار، login، المنيو، اختيار الأنظمة). هو اللي بيتفتح على جذر الدومين `/`.
  - `pos` و `secretary` و `legacy` = أنظمة (remotes) الـ Shell بيحمّلها وقت التشغيل. `legacy` = كل الأنظمة اللي لسه ما اتقسمتش (HR, GL, Inventory, Admin, ...) في remote واحد، وبيتعامل معاه بالظبط زي أي remote تاني.
- كل build بيطلع **نسخة ثابتة (immutable)** في فولدر باسم `<version>-<sha7>` (مثال `1.0.9-1a2b3c4`). الفولدر ده عمره ما يتعدّل ولا يتكتب فوقه.
- البيئة زي القديم: 4 ملفات `environment*.ts` (local / dev / staging / prod) في `libs/platform/src/environments/`. **الـ Shell بس** هو اللي بيتبني لكل بيئة (`development` / `staging` / `production`). الـ remotes (POS والسكرتارية والـ legacy) مالهمش بيئة (بيستخدموا إعدادات الـ Shell وقت التشغيل)، فمفيش أي ملف config بيتنسخ على السيرفر غير الـ manifest.
- الـ Shell بيعرف مكان كل نظام من ملف **`assets/federation.manifest.json`** (لكل بيئة). تغيير نسخة نظام = تغيير سطر واحد في الـ manifest.
- **نشر نظام واحد ما يعيدش نشر الباقي.** والـ rollback = نرجّع السطر في الـ manifest لنسخة قديمة (ثواني، من غير build).

## الـ branches والبيئات
نفس عادة الريبو القديم:

| branch | GitHub Environment | الدومين | ملف البيئة في الريبو | الـ backends |
|---|---|---|---|---|
| `development` | `dev` | `dev-micro.tab-erp.com` (أول تجربة) | `environment.dev.ts` | dev الحالية |
| `staging` | `staging` | `staging-micro.tab-erp.com` | `environment.staging.ts` | staging الحالية |
| `main` | `prod` | `micro.tab-erp.com` | `environment.prod.ts` | prod الحالية |

- كل بيئة بتكلم **نفس backends البيئة دي في الـ front القديم** (نفس الروابط بالظبط). مفيش backend جديد.
- الدومين مكتوب في مكان واحد: `const APP_URL` في ملف البيئة، والـ workflow بيقراه من هناك.
- أول تجربة: `dev-micro` بس. بعدها staging وprod بنفس الشكل.

## الـ Workflows في الريبو (موجودة)
`.github/workflows/`:
- `micro-dev.yml` / `micro-staging.yml` / `micro-prod.yml`: push على الـ branch أو تشغيل يدوي (`workflow_dispatch`).
- `_micro-publish.yml` (reusable) فيه 3 jobs:
  1. **plan**: بيشوف إيه اللي اتغيّر ويحدد الأنظمة اللي هتتبني (تعديل في `apps/pos` = POS بس، تعديل في `libs/platform` أو ملفات البيئة = الـ Shell بس، تعديل في `libs/ui` = الأربعة).
  2. **build**: job لكل نظام ← artifact اسمه `<app>-<version>-<sha7>` (`.tgz` + `sha256`).
  3. **publish**: بيجهّز فولدر `out/` بنفس شكل السيرفر (تحت) ويرفعه كـ artifact اسمه `publish-<env>-<run>`، وبعدين خطوتين **`Publish Shell to server (ADMIN)`** ثم **`Publish remotes to server (ADMIN)`** — **دول فاضيين ومستنيينك توصّلهم** بطريقتكم (SSH/rsync، أو `deploy.yml` بنوع جديد "static publish"، أو أي طريقة تفضّلها).
- التشغيل اليدوي فيه `apps` (all / shell / pos / secretary / legacy) و`activate` للـ rollback (مثال `pos@1.0.9-1a2b3c4`) من غير build.
- خطوة الأدمن بتشتغل بس لما تحط variable `MICRO_DEPLOY_ENABLED=true` على الـ Environment. قبل كده تقدر تنزّل artifact الـ `publish-...` وتحطه يدوي أول مرة.
- المطلوب على كل GitHub Environment (`dev`/`staging`/`prod`) في الريبو الجديد:
  - variable `MICRO_DEPLOY_ENABLED` = `true` لما خطوة النشر تكون جاهزة.
  - أي secrets محتاجها خطوة النشر بتاعتك (مفتاح SSH محصور في فولدر الـ front بس، أو اللي `deploy.yml` محتاجه). **الريبو الجديد مفيهوش أي secrets لحد دلوقتي.**
  - لـ `prod`: required reviewers (موافقة قبل النشر).
- لو هتولّد الـ workflows من `pipelines.yml` بدل الملفات دي، خليها تعمل نفس الوظايف.

## شكل الفولدرات على السيرفر (لكل بيئة)
مثال (المسار نفسه اختيارك):
```text
/srv/tabms-front-micro/dev/
  shell/<folder>/              ← نسخ الـ Shell (add-only)
  active-shell -> shell/<folder>   ← pointer للنسخة الشغالة (symlink أو أي طريقة ذرّية)
  mfe/pos/<folder>/            ← نسخ POS (add-only)
  mfe/secretary/<folder>/      ← نسخ Secretary (add-only)
  mfe/legacy/<folder>/         ← نسخ legacy (add-only)
  env/federation.manifest.json ← { "pos": "/mfe/pos/<folder>/remoteEntry.json", "secretary": "...", "legacy": "..." }
```
فولدر `out/` اللي بيطلع من الـ workflow بنفس الترتيب: `out/shell/<folder>`، `out/mfe/<app>/<folder>`، `out/env/*`، و`out/env/active-shell` (فيه اسم فولدر الـ Shell لو اتنشر).

**ترتيب النشر:**
- **الـ workflow هو اللي بيضمن الترتيب:** الـ publish job فيه مرحلتين ورا بعض: الأول `Publish Shell to server (ADMIN)` (فولدر الـ Shell + `active-shell`)، وبعد ما تخلص `Publish remotes to server (ADMIN)` (فولدرات الـ mfe + سطور الـ manifest). لو الـ Shell مش في الخطة، الـ remotes بتتنشر لوحدها زي العادي. الـ builds بتفضل parallel. **مش مطلوب منك أي ترتيب يدوي.**
- جوه كل مرحلة: انسخ فولدر النسخة الجديدة (**add-only**: لو الفولدر موجود ارفض، ما تكتبش فوقه)، وبعدين فعّلها **ذرّياً** (`active-shell` للـ Shell، أو `env/federation.manifest.json` للـ remotes).
- **rollback** = نفس الخطوات 2/3 بنسخة قديمة موجودة (مفيش build ولا copy).

## الـ Web server (Caddy مفضّل لأنكم بتستخدموه، أو nginx جوه container — اختيارك)
دومين واحد لكل بيئة + **path routing** (مش subdomain لكل نظام) ← **مفيش CORS** لأن كله same-origin.

| المسار | منين | Cache |
|---|---|---|
| `/assets/federation.manifest.json` | `env/` | `no-cache` |
| `/mfe/*` | `mfe/` | `public, max-age=31536000, immutable` (الفولدر نفسه بنسخة، فآمن) |
| أي ملف تاني | `active-shell/` | `index.html` = `no-cache`. الملفات اللي في اسمها hash = immutable. الباقي `no-cache` |

قواعد مهمة:
- **SPA fallback (`index.html`) للـ Shell بس**، وللمسارات اللي **من غير امتداد** بس.
- **أي ملف مش موجود تحت `/mfe/*` يرجّع 404**، مش `index.html` (لو رجّع index.html الـ Shell هيقع بخطأ JSON غريب).
- أسماء الملفات hash بتاعت esbuild شكلها `name-XXXXXXXX.js` (شرطة + 8 حروف/أرقام كابيتال)، مثال `main-OTUYHJUV.js`, `chunk-3Z6BXOVK.js`, `_tab_platform-LU2BOGT4.js`. **الـ regex القديم في `nginx.conf` بتاع `Tab-MS-Front` (`.<16 hex>.`) مش هيطابقهم.**
- ملفات زي `_angular_core-17_3_10.js` و `rxjs-7_8_2.js` اسمها بالإصدار مش بالـ hash: في الـ Shell خليها `no-cache` (أو immutable لو متأكد إن الإصدار في الاسم كفاية).
- ملف الـ manifest جوه artifact الـ Shell (`assets/federation.manifest.json` فيه `localhost`) **لازم يتغطّى** بالنسخة اللي في `env/`.
- gzip/zstd، و`X-Content-Type-Options: nosniff`، و`Referrer-Policy`، وHSTS من البوابة زي العادة.

مثال Caddy (توضيحي، ما اتجربش على السيرفر):
```caddyfile
dev-micro.tab-erp.com {
	encode zstd gzip
	header X-Content-Type-Options nosniff
	header Referrer-Policy strict-origin-when-cross-origin

	handle_path /mfe/* {
		root * /srv/tabms-front-micro/dev/mfe
		header Cache-Control "public, max-age=31536000, immutable"
		file_server
	}

	@envfiles path /assets/federation.manifest.json
	handle @envfiles {
		root * /srv/tabms-front-micro/dev/env
		uri strip_prefix /assets
		header Cache-Control "no-cache"
		file_server
	}

	handle {
		root * /srv/tabms-front-micro/dev/active-shell
		@hashed path_regexp hashed `-[A-Z0-9]{8}\.(js|css|woff2?|ttf|png|jpg|svg)$`
		header @hashed Cache-Control "public, max-age=31536000, immutable"
		@nohash not path_regexp nohash `-[A-Z0-9]{8}\.(js|css|woff2?|ttf|png|jpg|svg)$`
		header @nohash Cache-Control "no-cache"
		# SPA fallback only for paths without an extension (missing .js/.css stays 404)
		@spa {
			not path_regexp spaext `\.[A-Za-z0-9]+$`
			not file
		}
		rewrite @spa /index.html
		file_server
	}
}
```
(لو الـ Caddy المركزي بيعمل reverse proxy لـ container بس، حط نفس القواعد دي جوه container static واعمل volume للفولدرات.)

## Auth (OpenIddict) — مفيش clientId جديد
- هنستخدم **نفس الـ clientId بتاع الـ dev الحالي**: `TABMS_Front_Prod` (نفس اللي في `environment.dev/.staging/.prod.ts` بتاع `Tab-MS-Front`).
- الفريق **بنفسه** هيضيف الدومين الجديد في تطبيق الـ OpenIddict ده في الـ DB (RedirectUris / PostLogoutRedirectUris):
  - Redirect URI: `https://dev-micro.tab-erp.com/auth-callback`
  - Post-logout redirect URI: `https://dev-micro.tab-erp.com`
- ولـ staging وprod نفس الحكاية: `https://staging-micro.tab-erp.com` و`https://micro.tab-erp.com` (+ `/auth-callback`).
- **ما تغيّرش** أي redirect موجود (`dev-app` / `staging-app` / `app`).

## الـ backends — مفيش deploy ولا تعديل
- الـ front الجديد بيكلم **نفس الـ backends الحقيقية** بتاعة الـ front القديم. مفيش backend تجريبي منفصل.
- ملفات البيئة في الريبو الجديد = نفس ملفات `Tab-MS-Front` حرفياً (اتقارنوا)، الفرق الوحيد روابط الـ redirect بتاعة الـ login (الدومين الجديد).
- المطلوب من الـ backend **بس** إنه يقبل الـ origin الجديد:
  - **CORS:** الـ backends (ABP) بتاخد الـ origins من `App:CorsOrigins` في الـ appsettings (مثال: `http://localhost:4200` موجود فيها). لو الـ APIs بتفرض CORS، لازم يتضاف الدومين الجديد للبيئة (`https://dev-micro.tab-erp.com` / `https://staging-micro.tab-erp.com` / `https://micro.tab-erp.com`) في إعدادات كل backend بيكلمه الـ front (Admin/Auth, HR, Inventory, POS, Secretary, ...) — في إعدادات الـ deploy على السيرفر، **من غير تعديل كود**.
  - الـ auth server نفسه (OpenIddict) عنده CORS برضه + الـ redirect URIs اللي فوق.

## CORS للتشغيل المحلي (localhost + remotes من dev-micro)
- المبرمج ممكن يشغّل الـ Shell لوكال على `http://localhost:4200` ويحمّل أنظمة مش شغالة عنده من dev-micro (`node tools/dev.js pos --fallback=https://dev-micro.tab-erp.com`).
- ده معناه إن المتصفح على `http://localhost:4200` بيحمّل JS/JSON من `https://dev-micro.tab-erp.com/mfe/*`، فلازم السيرفر يرجّع على `/mfe/*`:
  ```text
  Access-Control-Allow-Origin: http://localhost:4200
  ```
  (أو `*` لأن الملفات static وعامة). ونفس الحاجة لـ `/assets/federation.manifest.json` لأن الأداة بتقراه من الدومين.
- الـ Shell المحلي بيستخدم login المحلي (clientId `TABMS_Front` + `http://localhost:4200/auth-callback`)، فالـ remote اللي جاي من dev-micro بيشتغل بنفس الـ session بتاعة الـ Shell المحلي.

## DNS / TLS
- `dev-micro.tab-erp.com` (أول تجربة)، وبعدين `staging-micro.tab-erp.com` و`micro.tab-erp.com` ← نفس السيرفر، والشهادة من Caddy زي العادة.

## الاحتفاظ بالنسخ القديمة
- ما تمسحش أي فولدر نسخة **نشط** في أي بيئة (موجود في الـ manifest أو `active-shell`).
- اقتراح: احتفظ بآخر 10 نسخ لكل نظام في كل بيئة، وامسح الأقدم بشكل دوري. نسخ الـ Shell القديمة مفيدة للتابات المفتوحة والـ rollback.
- الـ artifacts في GitHub بتتحفظ 90 يوم (الـ build) و30 يوم (`publish-...`).

## المطلوب منك (checklist)
1. صلاحيات على الريبو `TAB-ERP/TABMS-Front-Micro` + GitHub Environments `dev`/`staging`/`prod` بالـ variables والـ secrets اللي فوق.
2. DNS + Caddy site لـ `dev-micro.tab-erp.com` بالقواعد اللي فوق.
3. فولدرات/volume للبيئة (`shell/`, `mfe/`, `env/`, `active-shell`) — الكتابة للنشر بس، والـ web قراءة بس.
4. توصيل خطوتي `Publish Shell / remotes to server (ADMIN)` في `_micro-publish.yml` (أو بديلها في `deploy.yml`) (الخطوتين: Shell الأول وبعدين الـ remotes — الترتيب ده الـ workflow ضامنه): add-only لفولدر النسخة ← بعدين التفعيل ذرّياً.
5. الـ login: الفريق هيضيف `https://dev-micro.tab-erp.com/auth-callback` و`https://dev-micro.tab-erp.com` لتطبيق `TABMS_Front_Prod` بنفسه. لو ظهر خطأ CORS من أي backend: ضيف `https://dev-micro.tab-erp.com` في `App:CorsOrigins` بتاعه.
6. بعد أول نشر: افتح `https://dev-micro.tab-erp.com`، اعمل login، افتح POS والسكرتارية. اتأكد إن `/mfe/pos/<folder>/remoteEntry.json` = 200 وإن `/mfe/pos/not-there.js` = 404.

## أسئلة محتاجين ردك عليها
1. هتوصّل النشر بـ SSH/rsync من الـ workflow، ولا هتضيف نوع "static publish" في `deploy.yml`؟
2. الملفات هتتقدّم من الـ Caddy المركزي مباشرة، ولا container static جديد + volume؟
