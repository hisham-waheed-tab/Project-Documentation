# النشر وإدارة الإصدارات
[الفهرس](../START_HERE.md) | [التالي](05-Roadmap.md)

دومين واحد لكل بيئة. `/hr-system/...` و`/gl/...` تذهب إلى Shell SPA fallback؛ `/mfe/hr/releases/1.3.0/...` إلى static artifacts. لا تعيد index.html عند غياب JS أو remote entry. لا حاجة لسيرفر مستقل لكل remote؛ يمكن استخدام containers على نفس Hetzner host أو static artifact storage وفق البنية الفعلية.

المصدر المركزي: [pipelines.yml](https://github.com/TAB-ERP/infrastructure/blob/main/services/pipelines.yml) و[deploy.yml](https://github.com/TAB-ERP/infrastructure/blob/main/.github/workflows/deploy.yml). workflow السابق يستدعي deploy.yml@v1 ويتم توليده عبر scripts/gen_workflows.py؛ تحقق قبل التعديل. لا تعدل generated workflows كمصدر أساسي. Dockerfile السابق node:18-alpine وnpm ci --legacy-peer-deps وhttp-server؛ راجع Node المدعوم أمنيًا وAngular compatibility وNGINX/static serving دون ترقية عشوائية. تحقق من gateway الفعلي (لا تفترض NGINX خارجيًا).

## Manifest مثال Native Federation
```json
{"hr":{"version":"1.3.0","entry":"/mfe/hr/releases/1.3.0/remoteEntry.json","route":"hr-system","platformCompatibility":"^1.0.0","enabled":true},"inventory":{"version":"2.1.0","entry":"/mfe/inventory/releases/2.1.0/remoteEntry.json","route":"inventory","platformCompatibility":"^1.0.0","enabled":true}}
```
هذا TAB release manifest وليس بالضرورة صيغة loader الأصلية. تحقق schema وtrusted origins وcompatibility. Build/test → publish immutable artifact → smoke test → atomic activation → monitor → rollback manifest. احتفظ بالإصدارات القديمة وملفاتها؛ لا تستبدل محتوى إصدار منشور. الجلسات الحالية تثبت الإصدار حتى reload آمن. توافق Backend شرط rollback. قد تتطلب import maps reload عند التبديل؛ اختبر ذلك.

| Resource | Cache |
|---|---|
| index.html / active manifest / runtime config | revalidate أو no-store حسب الحاجة |
| Versioned entry / hashed JS CSS / versioned translations | immutable long cache |
| Unversioned translations | revalidate |

Dev/Stage/Prod منفصلة. Images مقترحة tabms-front-shell, tabms-front-hr, tabms-front-gl, tabms-front-inventory, tabms-front-pos وغيرها. لا production deployment دون موافقة. مستقبلًا يمكن إنشاء Admin Deployment Center لإدارة الإصدارات والrollback؛ ليس شرطًا للمرحلة الأولى.
