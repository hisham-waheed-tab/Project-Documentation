# المعمارية المستهدفة
[الفهرس](../START_HERE.md) | [التالي](03-Shared-Platform.md)

الهدف استقلال البناء والنشر والرجوع لكل نظام مع تجربة SaaS واحدة. Lazy Loading وحده لا يحقق ذلك. تعدد التطبيقات المستقلة يحقق النشر لكنه قد يسبب إعادة تحميل كاملة؛ Federation يتيح تحميل الكود داخل Shell واحد. لا يلزم فصل الريبو لتحقيق استقلال النشر، لكنه هدف تنظيمي لاحق.

```mermaid
graph TD
 U[Single domain] --> G[Gateway]
 G --> S[TAB Shell]
 G --> R[Versioned remote assets]
 S --> H[HR remote]
 S --> I[Inventory remote]
 S --> L[GL remote]
 S --> P[POS remote]
 H --> HA[HR API / DB]
 I --> IA[Inventory API / DB]
 L --> LA[GL API / DB]
 P --> PA[POS API / DB]
 S --> C[Shared runtime]
 H --> C
 I --> C
 L --> C
 P --> C
```

## اختيار التقنية
| معيار | Native Federation | Webpack Module Federation |
|---|---|---|
| أساس | ES Modules / Import Maps | Webpack 5 |
| ESBuild الحالي | أقرب | يحتاج تكامل أو تغيير builder |
| النشر المستقل | نعم | نعم |
| المكتبات القديمة | اختبار إلزامي | بديل عند عدم التوافق |

Native Federation مرشح أول وليس قرارًا نهائيًا. POC مع Angular 17 وNgModules وstandalone وDI وlazy routes والمكتبات الثقيلة. لا ترقية Angular أو إعادة تصميم أثناء البداية. تحقق من دعم الإصدارات والأمان قبل اعتماد الإنتاج.

## المسؤوليات
Shell: bootstrap, login/logout, OAuth callback, tenant/user/branch/pay slip, system launcher, navigation, menus, permissions context, global layout, language/direction, notifications, HTTP pipeline, config, manifest, failure recovery.
Remote: شاشات ومنطق النظام وDTOs وخدماته وترجماته وأصوله، route entry ثابت. Backend هو صاحب القرار الأمني. Federation ليس sandbox؛ كل remote كود موثوق داخل نفس سياق المتصفح.

## الريبو
ابدأ multi-app workspace داخل الريبو الحالي، ثم 17 repo مقترحة: TABMS.Front.Shell وTABMS.Front.Shared و15 business repos (Admin, TabAdmin, HR, SelfServices, Inventory, GL, POS, FixedAsset, Zatca, RealEstate, Marketing, Secretary, WorkOrders, DesktopDashboard, TM). لا تنشئها دفعة واحدة. الاستقلال التجاري يحتاج standalone host adapter وليس remote فقط. لا تدخل TAB Gold في النطاق تلقائيًا.

احتفظ بكل route موجود وsyscode وmenuId وmenukey وpageparameters. الشاشات المشتركة إما مكتبة business shared أو exposed feature أو API/navigation contract، دون استيراد سورس نظام آخر. حافظ على special routes وAsk TAB والتقارير وQR والحسابات وصلاحياتها.
