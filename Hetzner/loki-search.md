# البحث عن الأخطاء في Loki (Grafana)

**المكان:** `http://10.8.0.1:3000` ← Explore ← Loki (يتطلب WireGuard). يُفضّل استخدام وضع **Code** بدل Builder.

## 1. اختيار الخدمة
- الرقم في آخر الاسم (44، 46...) هو رقم الـ container فقط، والمهم هو الاسم.
- `connect/token` ← `dev-admin-auth-*`
- `dev-host/api/...` (الأدمن، التقارير، الديزاينر) ← `dev-admin-api-*`
- طلبات HR ← `dev-hr-*`
- لكل الأرقام مرة واحدة: `{service_name=~"dev-admin-api.*"}`
- إذا لم تعرف الخدمة: `{env="dev"} |= "/api/designer"`، ثم افتح السطر واقرأ `service_name`.

## 2. استعلامات جاهزة
```
# كل أخطاء 5xx
{service_name=~"dev-admin-api.*"} |= "Request finished" |~ " - 5\\d\\d "

# رابط معيّن
{service_name=~"dev-admin-api.*"} |= "Request finished" |= "/api/designer"

# رابط معيّن رجع 500
{service_name=~"dev-admin-api.*"} |= "Request finished" |= "DownloadPdf" |~ " - 500 "

# الأخطاء والـ stack trace
{service_name=~"dev-admin-api.*"} |~ "\\[(ERR|FTL)\\]|Exception"
```
لأخطاء 4xx استبدل `5\\d\\d` بـ `4\\d\\d`.

## 3. طريقة البحث
1. ضيّق الوقت إلى دقيقة أو دقيقتين حول وقت الخطأ.
2. ابحث بالرابط والـ status، وخذ وقت السطر بالضبط.
3. احذف الفلتر واجعل الوقت ثوانيَ حوله لرؤية سطر ERR والـ stack.
4. إذا وُجد TraceId/RequestId فابحث به: `|= "<id>"`.
5. ابدأ دائمًا بـ `|=` لأنه أسرع، واستخدم `|~` للـ regex فقط.