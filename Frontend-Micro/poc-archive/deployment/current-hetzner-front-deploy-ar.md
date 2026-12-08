# نشر الفرونت على Hetzner: الوضع الحالي والنشر الجديد المقترح

> للقراءة والتصميم فقط. مفيش حاجة اتغيرت على Hetzner ولا في `Tab-MS-Front`. مفيش أي سر اتنسخ هنا.
> **حدود المراجعة:** ريبو `TAB-ERP/infrastructure` (فيه `deploy.yml` و`services/pipelines.yml`) **مش ظاهر** لحساب `gh` بتاع هشام (404)، ومفيش نسخة محلية منه. فكل اللي يخص الـ shared workflow تحت (registry، السيرفر، الـ rollback، الأسرار) **استنتاج من الملفات اللي قدامنا** ومعلّم بـ «؟ للتأكيد».

## 1. الوضع الحالي (Tab-MS-Front)

### المسار من الـ push للدومين
```text
push على فرع  →  GitHub Actions (hetzner-<env>.yml)  →  deploy.yml@v1 (ريبو infrastructure)
   →  docker build (Dockerfile)  →  image "tabms-web"  →  registry (؟ ghcr، permissions: packages: write)
   →  السيرفر يسحب الـ image ويشغّله كـ container  <env>-tabms-web-<رقم>  (؟ للتأكيد)
   →  Caddy (البوابة قدام كل الدومينات)  →  dev-app / staging-app / app .tab-erp.com
```
- الـ workflows الثلاثة **متولّدة** من `TAB-ERP/infrastructure/scripts/gen_workflows.py` ← `services/pipelines.yml`. التعديل بيتم هناك مش في الريبو.
- الـ trigger: فرع `development` ← dev، فرع `staging` ← staging، فرع `main` ← prod. كمان فروع `infra/hetzner-<env>` لتجربة الـ workflow، و`workflow_dispatch` (تشغيل يدوي).
- الـ build جوه الـ Dockerfile (`node:18-alpine`, `npm ci --legacy-peer-deps`, ذاكرة 6GB). الـ build_arg `BUILD_CONFIGURATION` = `development` / `staging` / `production` بيختار `npm run build-dev|build-stage|build-prod`.

### الفرق بين البيئات
| | dev | staging | prod |
|---|---|---|---|
| فرع | `development` | `staging` | `main` |
| angular config | `development` (بدون hashing، بدون optimization) | `staging` (optimized + hashing) | `production` (optimized + hashing) |
| ملف environment | `environment.dev.ts` | `environment.staging.ts` | `environment.prod.ts` |
| دومين الفرونت | `dev-app.tab-erp.com` | `staging-app.tab-erp.com` | `app.tab-erp.com` |
| client OpenIddict | `TABMS_Front_Prod` | `TABMS_Front_Prod` | `TABMS_Front_Prod` |

- اختيار الـ environment بيحصل **وقت الـ build** بـ `fileReplacements` في `angular.json`. يعني **artifact مختلف لكل بيئة** (مفيش promotion لنفس الـ artifact).
- فيه فعلاً `assets/config.json` بيتحمّل وقت التشغيل (`AppConfigService`)، لكن `environment.*.ts` هي اللي بتحدد معظم القيم وقت الـ build.
- الأسرار: `secrets: inherit` يعني الـ workflow بياخد GitHub secrets (أسماؤها مش ظاهرة لنا؟). الفرونت نفسه مفيهوش password، **لكن** `googleMapsApiKey` و`agGridLicenseKey` موجودين في ملفات الـ environment المتسجلة في git (مفاتيح عامة النوع، لكن الأفضل تتحرك للـ runtime config).

### الـ serving والـ cache
- الـ Dockerfile الأصلي على `main` و`development` (آخر `origin` عندنا بتاريخ 2026-12-06): `http-server` على بورت 8080 مع `-P` (proxy للـ SPA).
- فرع `staging` **اتحوّل لـ nginx** (`nginx:1.27.5-alpine` + `nginx.conf`) بعد commit «Serve the build with nginx instead of http-server» (تعليق الملف بيقول إن `-P` كان بيعمل loop لحد OOM). يعني **الفروع الثلاثة مش متطابقة**، وprod ممكن لسه على http-server.
- `nginx.conf`: SPA fallback لـ `index.html`، `no-cache` لـ `index.html` و`/assets/`، و`immutable` لسنة للملفات اللي اسمها `*.<16 hex>.js|css|...`.
  - **خطر:** الـ builder هو `browser-esbuild` وبيطلّع غالباً أسماء `main-XXXXXXXX.js` (شرطة + 8 حروف). لو صح، regex الـ immutable **مش بيطابق** والملفات بتاخد `no-cache` بالغلط (بطء مش كسر). ؟ للتأكيد بـ build حقيقي.
  - `http-server` الافتراضي بيحط `max-age=3600` لكل حاجة، حتى `index.html` (ساعة cache) ؟ للتأكيد.
- Caddy قدام الـ containers (من دليل اللوج). مفيش IIS ولا Cloud Run.

### الـ rollback النهارده
- مفيش آلية rollback ظاهرة في الملفات اللي شفناها. الأرجح: **revert/رجوع لـ commit قديم ثم push أو Run workflow** (يعني **rebuild** كامل بدقائق). اسم الـ container بيزيد رقمه مع كل نشر وممكن يتواجد قديم وجديد مع بعض وقت النشر، لكن مفيش دليل إن الـ image القديم متحفوظ وجاهز للتفعيل. ؟ للأدمن.
- الـ promotion بين البيئات = merge فرع (development → staging → main) ثم build جديد. مفيش artifact بيتنقل.

## 2. النشر الجديد هيختلف في إيه (مقترح)

### الفكرة في سطرين
**Build مرة واحدة، artifact ثابت (immutable) بنسخة، وكل بيئة بس بتشاور على النسخ اللي تشتغل (manifest) وليها runtime config خاص بيها.** الـ Shell والـ remotes كل واحد له workflow ونسخ.

### الشكل على السيرفر (لكل بيئة دومين واحد)
```text
https://app.tab-erp.com/                         → Shell النشط (من فولدر نسخته)
https://app.tab-erp.com/assets/runtime-config.json   → config البيئة (مش جوه الـ artifact)
https://app.tab-erp.com/assets/federation.manifest.json → remote → /mfe/<app>/<ver>/remoteEntry.json
https://app.tab-erp.com/mfe/pos/1.0.8/...        → artifact ثابت، كل النسخ القديمة تفضل موجودة
```
Volume على السيرفر (مثال): `/srv/tabms-front/{shell/<ver>, mfe/<app>/<ver>, env/<env>/{state.json, runtime-config.json}}`.

### القرار: دومين واحد + path routing (مش subdomains)
| | دومين واحد + `/mfe/...` (**موصى به**) | subdomain لكل remote |
|---|---|---|
| CORS | مش مطلوب (same-origin) | لازم `Access-Control-Allow-Origin` على كل subdomain |
| Auth / OpenIddict | الـ `redirectUri` و`post_logout_redirect_uri` **زي ما هم** (`<env>-app/auth-callback`)، مفيش تسجيل جديد | لو الـ Shell اتحرك أو اتقسم لازم تسجيل redirect جديد |
| الـ token/session | نفس الـ origin، `localStorage` مشترك بين التابات | origins مختلفة = مشاكل تشارك |
| TLS/DNS | شهادة ودومين موجودين | DNS + شهادة لكل subdomain |
| ملاحظة | إضافة مسار `/mfe/*` في الـ static web server (Caddy أو nginx) | تعقيد أكبر بدون فايدة هنا |

> الشرط: الـ Shell يفضل على الجذر `/`، وده بيخلي الـ redirect URI بدون تغيير.

### الـ workflows (Nx affected للبناء فقط)
1. **`build-<app>`** لكل تطبيق (shell-lite, pos, real-estate, secretary…): `on: push` على `development` مع `paths` (`apps/<app>/**` + المكتبات اللي بيستخدمها مثل `libs/ui/**`, `libs/platform/**`) + `workflow_dispatch`. بيبني **مرة واحدة**، بيشغّل `release.js` (فحص tree نضيف، checksum، metadata، tag `<app>-<ver>`) ويرفع الـ artifact (image أو tar) بنسخة + sha.
   - `affected` بيحدد **إيه نبني ونختبر**، مش **إيه ننشر**. النشر قرار منفصل (بعد `release:plan`).
2. **`deploy-env`** (`workflow_dispatch`: env + قائمة app@version): بيشغّل `release:plan` (يمنع التركيبات غير المتوافقة) ← **بيضيف** فولدرات النسخ (add-only، مفيش overwrite) ← بيبدّل `state.json`/manifest ذرّياً. **مفيش build.**
3. **promotion** = نفس الـ workflow بـ `from` و`to`: بينقل نفس النسخ (نفس checksum). prod بـ GitHub Environment + موافقة يدوية.
4. **rollback** = نفس الـ workflow بنسخة أقدم: **الـ remote الأول ثم الـ Shell** (والـ planner بيتأكد إن التركيبة سليمة وإن الـ backend/DB يسمح).

### الـ static web server والـ cache
| الملف | Cache |
|---|---|
| `index.html`, `federation.manifest.json`, `remoteEntry.json` (لو ممكن يتغير)، `runtime-config.json`, `deployment.json` | `no-cache` (أو `no-store`) |
| ملفات `/mfe/<app>/<ver>/*` الـ hashed و`chunk-*.js` و`_tab_platform-*.js` | `public, max-age=31536000, immutable` |
| ملفات ترجمة بدون hash | `no-cache` |
- **الوظائف المطلوبة من الـ static web server** (مش مربوط ببرنامج معيّن):
  1. فولدرات نسخ ثابتة لكل تطبيق (`/shell/<ver>`, `/mfe/<app>/<ver>`) بدون تعديل أو كتابة فوق نسخة موجودة.
  2. long cache (`immutable`) للملفات اللي في اسمها hash.
  3. `no-cache` لـ `index.html` والـ manifest و`remoteEntry.json` و`runtime-config.json` (و`deployment.json`).
  4. SPA fallback للـ Shell routes فقط؛ أي ملف مش موجود تحت `/mfe/*` يرجّع 404 (مش `index.html`).
  5. CORS فقط لو فيه origin تاني (مع دومين واحد + path routing مش مطلوب).
  6. ضغط gzip/brotli.
  7. security headers (مثلاً `X-Content-Type-Options`, `Referrer-Policy`, HSTS عبر الـ gateway).
- **اختيار Caddy أو Nginx جوه الـ container متروك لفريق البنية التحتية** حسب خبرتهم والإعداد الحالي. **المفضّل Caddy** لأن الفريق بيستخدمه فعلاً كبوابة قدام كل الدومينات، فمش محتاجين تقنية إضافية. (لم نقم بقياس أداء بينهما على سيرفر TAB.)
- **لازم** الـ matcher يطابق أسماء esbuild (`-[A-Z0-9]{8}`). وأي ملف مش موجود في `/mfe/*` يرجّع **404 (مش index.html)**.
- نسخ الـ Shell القديمة تفضل موجودة عشان التابات المفتوحة تكمل (الـ chunks بتتحمّل lazy).

#### مثال Caddyfile (اختياري؛ Nginx ممكن يعمل نفس الوظائف)
> مثال توضيحي للتصميم فقط، مش متطبّق ولا متجرّب على السيرفر. `remoteEntry.json` جوه فولدر النسخة الثابت، فـ immutable مقبول له؛ لو اتقرر إنه يتغير جوه نفس النسخة يبقى `no-cache`. البوابة الخارجية (Caddy قدام الدومينات) زي ما هي، وده جوه الـ container اللي بيقدّم الملفات. المسارات على الـ volume مثال.
```caddyfile
:8080 {
	encode zstd gzip
	header {
		X-Content-Type-Options nosniff
		Referrer-Policy strict-origin-when-cross-origin
	}

	# remotes: versioned immutable folders, no SPA fallback (missing file = 404)
	handle_path /mfe/* {
		root * /srv/tabms-front/mfe
		file_server
		header Cache-Control "public, max-age=31536000, immutable"
	}

	# per-environment files (not inside the Shell artifact)
	@envfiles path /assets/federation.manifest.json /assets/runtime-config.json /assets/deployment.json
	handle @envfiles {
		root * /srv/tabms-front/env/prod
		file_server
		header Cache-Control "no-cache"
	}

	# active Shell (a pointer to its version folder; older Shell versions stay available for open tabs)
	handle {
		root * /srv/tabms-front/active-shell
		@hashed path_regexp hashed `-[A-Za-z0-9]{8}\.(js|css|woff2?)$`
		header @hashed Cache-Control "public, max-age=31536000, immutable"
		@nohash not path_regexp hashed `-[A-Za-z0-9]{8}\.(js|css|woff2?)$`
		header @nohash Cache-Control "no-cache"
		@spa {
			not path_regexp spaext `\.[a-z0-9]+$`
			not file
		}
		rewrite @spa /index.html
		file_server
	}
}
```
- «active Shell» ممكن يتنفذ بـ symlink أو بنسخ pointer، والأهم إن التفعيل ذرّي وما يعرضش ملفات نص متكتبة. الـ Caddy matcher هنا تقريبي ويتأكد منه على staging.

### إيه اللي الأدمن هيضيفه أو يغيّره
1. في الـ static web server لكل بيئة (Caddy مفضّل، أو nginx): مسار `/mfe/*` ← `file_server` من الـ volume، و`handle` لـ `/assets/runtime-config.json` و`manifest` من فولدر البيئة، والباقي للـ Shell النشط (SPA fallback للمسارات بدون امتداد فقط)، وقواعد الـ cache فوق.
2. Volume (أو bind mount) للنسخ وفولدر `env/<env>` (قراءة فقط للـ web، كتابة للـ deploy فقط).
3. Workflow لكل تطبيق + `deploy-env` (يتولدوا من `pipelines.yml` بدل ما نكتبهم يدوي): إضافة نوع جديد **«static publish»** في `deploy.yml` (أو أمر `tab-deploy publish --env --app --version`) بدل «استبدل الـ container».
4. صلاحيات: مفتاح/سر نشر محصور في فولدر الفرونت بس، وGitHub Environments (`dev`/`staging`/`prod`) مع موافقة لـ prod.
5. تنضيف دوري للنسخ القديمة بعد فترة احتفاظ (مثلاً آخر N نسخ + أي نسخة نشطة في أي بيئة).
6. تحديث Node (18 انتهى دعمه) وتوحيد الـ Dockerfile على الفروع الثلاثة لو لسه هنبني بالـ Docker.

### اللي بيفضل زي ما هو
الدومينات والـ Caddy وGitHub Actions + shared workflow وDocker وregistry؛ الـ backend وكل الـ APIs؛ OpenIddict و`TABMS_Front_Prod` و`redirectUri`؛ Grafana/Loki وWireGuard؛ بيئات dev/staging/prod المنفصلة؛ وأي نشر على السيرفر الحقيقي **بموافقة صريحة**.

## 3. أسئلة مفتوحة (لهشام / الأدمن)
1. ممكن نقرأ `TAB-ERP/infrastructure` (`deploy.yml`, `pipelines.yml`, `gen_workflows.py`)؟ حساب هشام مش شايفه.
2. الـ image بيتسحب إزاي على السيرفر (registry، SSH، compose، watchtower)؟ وأسماء الأسرار بتتحقن فين؟
3. الـ rollback النهارده فعلاً rebuild؟ والـ images القديمة متحفوظة كام نسخة؟
4. هل `main` فعلاً لسه على `http-server`؟ ولو آه، ليه staging بس اتحوّل لـ nginx؟
5. Caddy بيتعدّل من فين (Caddyfile في ريبو؟ generated؟) ومين يقدر يضيف `handle /mfe/*`؟
6. ينفع volume مشترك للنسخ على نفس السيرفر؟ ولا لازم container لكل app؟
7. قيود الـ downtime في prod؟ وهل `app.tab-erp.com` هو الـ Shell على الجذر دايماً؟
8. فيه دومينات `tabmshr.com` في `environment.prod.ts` (قديمة؟) لسه مستخدمة؟
9. موافقين على نقل `googleMapsApiKey` و`agGridLicenseKey` للـ runtime config وتقييد المفتاح بالدومين؟
10. مين يوافق على prod promotion (GitHub Environment reviewers)؟
