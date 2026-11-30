# الوضع الحالي AS-IS
[الفهرس](../START_HERE.md) | [التالي](02-Architecture.md)

المشروع Angular modular monolith: تطبيق واحد، Lazy Loading للأنظمة، نشر واحد. Backend مستقل لكل نظام مع الإدارة المركزية. الشجرة السابقة 9,277 عنصرًا. يوجد 15 نظامًا وليس 14، بالإضافة إلى مسارات عامة وتجريبية وخاصة.

| النظام | Route | Page files | Services | Models |
|---|---|---:|---:|---:|
| HR | `/hr-system` | 1485 | 219 | 186 |
| GL | `/gl` | 455 | 51 | 85 |
| Administration | `/admin` | 383 | 72 | 16 |
| Work Orders | `/work-orders` | 319 | 43 | 45 |
| TAB Administration | `/tab-admin` | 293 | 21 | 16 |
| Marketing | `/marketing` | 223 | 26 | 4 |
| ZATCA | `/zatca` | 217 | 20 | 24 |
| Inventory | `/inventory` | 151 | 34 | 19 |
| Fixed Assets | `/fixed-asset` | 142 | 12 | 13 |
| Secretary | `/secretary` | 115 | 15 | 11 |
| Self Services | `/self-services` | 115 | 4 | 11 |
| TM | `/tm-system` | 103 | 14 | 10 |
| Real Estate | `/real-estate` | 94 | 16 | 8 |
| POS | `/pos-system` | 91 | 12 | 12 |
| Desktop Dashboard | `/desktop-dashboard` | 55 | 4 | 1 |

252 ملف Base Components و191 Global Components و30 Global Services و9 Base Services. لا تعني الأعداد أن كل ملف مستقل أو أن كل شاشة محصورة في مجلدها.

## المعمارية القائمة
TABSystemMenu → pageurl/menuId → Router → GetById → menukey/pageparameters → SessionWrapperService → FieldDictionaryListService → Base Components → BaseHttpService → Business API. يجب الحفاظ على السلسلة بالكامل.

مسارات `:module/employees-basic/:id` و`:module/departments-basic/:id` تستورد شاشات من HR؛ دليل على اعتماد عابر للأنظمة. لا يمكن فصل HR بالنقل فقط.

فرع development يستخدم browser-esbuild، بينما main كان يستخدم Webpack browser builder. Angular 17.3.10 وTS ~5.2.2 وZone ~0.14.2 وفق المراجعة السابقة؛ تحقق من lockfile. توجد مكتبات AG Grid/Charts وKendo وPrimeNG وMaterial وStimulsoft وECharts/GL وOAuth وSignalR. الترجمة تستورد JSON أثناء البناء؛ سبعة ملفات لغات. BaseHttpService يستورد environment مباشرة ويستخدم BroadcastChannel('data-updates'). SessionWrapperService يستخدم Subjects وstorage. SessionContextService لديه مهلة 15 ثانية تستحق مراجعة أمنية.

## أدلة المراجعة السابقة
- [angular.json](https://github.com/TAB-ERP/TABMS-Front/blob/development/angular.json)
- [package.json](https://github.com/TAB-ERP/TABMS-Front/blob/development/package.json)
- [src/app/app-routing.module.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/app-routing.module.ts)
- [src/app/app.module.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/app.module.ts)
- [docs/handbook/architecture/overview.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/overview.md)
- [docs/handbook/architecture/menu-and-page-param.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/menu-and-page-param.md)
- [docs/handbook/architecture/services-data-layer.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/services-data-layer.md)
- [docs/handbook/architecture/permissions.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/permissions.md)
- [docs/handbook/architecture/screen-registration.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/screen-registration.md)
- [docs/handbook/architecture/translation.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/docs/handbook/architecture/translation.md)
- [src/app/tabms/services/session/session-wrapper.service.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/tabms/services/session/session-wrapper.service.ts)
- [src/app/tabms/services/session/session-context.service.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/tabms/services/session/session-context.service.ts)
- [src/app/tabms/services/base/base-http.service.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/tabms/services/base/base-http.service.ts)
- [src/app/@theme/helpers/session-context.interceptor.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/@theme/helpers/session-context.interceptor.ts)
- [src/app/demo/shared/custom-translate-loader.ts](https://github.com/TAB-ERP/TABMS-Front/blob/development/src/app/demo/shared/custom-translate-loader.ts)
- [Dockerfile](https://github.com/TAB-ERP/TABMS-Front/blob/development/Dockerfile)
- [nginx/default.conf](https://github.com/TAB-ERP/TABMS-Front/blob/development/nginx/default.conf)
- [.github/workflows/hetzner-dev.yml](https://github.com/TAB-ERP/TABMS-Front/blob/development/.github/workflows/hetzner-dev.yml)
- [AGENTS.md](https://github.com/TAB-ERP/TABMS-Front/blob/development/AGENTS.md)

الروابط متحركة على development وليست snapshot مثبتة. يجب التحقق من وجود كل ملف ومحتواه عند بدء التنفيذ.
