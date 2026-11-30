# المكتبات والمنصة المشتركة
[الفهرس](../START_HERE.md) | [التالي](04-Deployment.md)

| Package | المسؤولية |
|---|---|
| `@tab-erp/contracts` | DTOs, interfaces, injection tokens |
| `@tab-erp/config` | Runtime configuration |
| `@tab-erp/runtime` | Session, context, events |
| `@tab-erp/auth` | OAuth, guards, permissions |
| `@tab-erp/data-access` | BaseHttpService, interceptors |
| `@tab-erp/ui` | Theme, layout primitives |
| `@tab-erp/controls` | Lookup, inputs, dropdown |
| `@tab-erp/metadata` | Field Dictionary, menu |
| `@tab-erp/grid` | Base Grid, details grid |
| `@tab-erp/forms` | Base Entry, footer, toolbar |
| `@tab-erp/reporting` | Stimulsoft, export |
| `@tab-erp/charts` | Chart wrappers |
| `@tab-erp/localization` | Language, direction, translations |
| `@tab-erp/business-shared` | Cross-module features |

حدود مقترحة قابلة للدمج وفق dependency graph. لا تستورد shared libraries أي business app. استخدم public entry points وpeer dependencies وDI contracts. لا circular dependencies ولا wrappers بلا داعٍ.

## Runtime identity
Singleton فعلي عبر نفس Angular root injector ونفس package identity/token، وليس providedIn root فقط. تحقق من Angular core/common/router/forms/animations وRxJS وZone (مرة واحدة) وOAuth وTranslateService وTAB Runtime. لا shareAll عشوائيًا. AG Grid وترخيصه وStimulsoft وKendo وPrimeNG وECharts وMaterial تُختبر منفردة؛ تحميل عند الحاجة. المكتبات العادية يمكن أن تختلف إصداراتها إذا كانت متوافقة ولا تتطلب identity مشتركة.

Session: user, tenant, token, default branch, default pay slip, employee, workflow employee, current system, menu key, page parameter, language, permissions. افصل global عن screen context دون تغيير السلوك. اختبر cross-tab/logout/refresh. لا token إلى origin غير موثوق. راجع مهلة readiness 15 ثانية ولا تغيرها خفية.

HTTP pipeline بالترتيب الحالي (تحقق من المصدر): SessionContextInterceptor → StimulsoftReportInterceptor → BasicAuthInterceptor → HrContextInterceptor → ErrorInterceptor → RateLimitRetryInterceptor. سجل مرة واحدة؛ لا HttpClient pipeline منفصل في remote. راجع X-Skip-Loading والـ headers وretry للطلبات غير idempotent.

Configuration: استخدم AppConfigService و/assets/config.json مع typed DI contract بدلاً من environment imports. يحتوي environment/auth/apiEndpoints/assetsBaseUrl؛ لا secrets. افصل manifest عن config. حافظ على Dev/Stage/Prod/local.

Localization: registry مركزي يدمج shared + remote JSON عند التحميل، مع collision policy وnamespace، ويحتفظ بترجمة DB وField Dictionary وكل اللغات وRTL/LTR. لا إعادة إنشاء TranslateService. CSS scoped مع theme/fonts/icons/overlays موحدة.

Events: application/session/module/screen/cross-tab scopes. حافظ على Subjects وBroadcastChannel مع cleanup وtyped events. SignalR والnotifications بملكية واضحة.

## نشر المكتبات
GitHub Packages private NPM، SemVer وlockfiles وCI credentials scoped وDependabot/Renovate. مثال .npmrc: `@tab-erp:registry=https://npm.pkg.github.com`؛ token من CI فقط. نشر package لا يعني نشر كل الأنظمة. المستهلك يحدث ويختبر ويعيد build. Runtime packages لها compatibility policy أشد.

| App | Version (مثال) | Platform | Controls |
|---|---|---|---|
| Shell | 1.2.0 | 1.x | 2.1.0 |
| HR | 3.4.0 | 1.x | 2.2.0 |
| GL | 2.1.0 | 1.x | 2.1.0 |
| Inventory | 1.8.0 | 1.x | 2.2.0 |
| POS | 1.3.0 | 1.x | 2.0.0 |

الإصدارات أمثلة وليست إصدارات فعلية. CI يمنع incompatibility.
