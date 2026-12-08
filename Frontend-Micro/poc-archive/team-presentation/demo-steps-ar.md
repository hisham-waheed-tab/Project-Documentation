# خطوات العرض الحي للفريق — طريقة العمل الجديدة (Micro-Frontends)

> الريبو: `D:\Projects\TAB-Frontend-Architecture-POC\POC-B-Monorepo`
> ملف الشرح بالرسومات: [architecture-overview-ar.html](architecture-overview-ar.html)

## 0) قبل البدء
1. افتح PowerShell في مجلد الريبو:
   ```powershell
   cd D:\Projects\TAB-Frontend-Architecture-POC\POC-B-Monorepo
   ```
2. اقفل أي سيرفر شغال على البورتات **4200–4205** و **4301** (مثلاً `serve:sim:shell-lite` و `serve:releases`) بـ `Ctrl+C` في نافذته.
   للتأكد:
   ```powershell
   Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -in 4200,4201,4202,4203,4204,4205,4301 } | Select-Object LocalPort,OwningProcess
   ```
   **المتوقع:** لا توجد نتائج.
3. تسجيل الدخول يتم **يدوياً** من عضو مصرّح له (لا تكتب أي كلمة مرور في ملفات).
4. شغّل **عرض واحد في المرة** (الذاكرة محدودة).

البورتات (من `tools/dev.js`): Shell = **4200** (Shell محلي = `ng serve` على 4205 خلف 4200) · POS = **4201** · Real-estate = **4203** · Secretary = **4204** · releases = **4301**.

---

## العرض 1 — نظام واحد محلي، والباقي من النشر
```powershell
pnpm dev:secretary
```
**المتوقع في الشاشة:**
```text
[dev ..s] shell: prebuilt shell-lite@1.0.2 | local: secretary
[dev ..s] dev manifest (memory only): {"pos":"http://localhost:4301/pos/1.0.7/remoteEntry.json", ... "secretary":"http://localhost:4204/remoteEntry.json" ...}
[dev ..s] READY -> open http://localhost:4200/
```
1. افتح `http://localhost:4200` وسجّل الدخول.
2. افتح **DevTools → Network**، واكتب في خانة الفلتر: `remoteEntry`.
3. افتح نظام **Secretary** ثم نظام **POS**.

**المتوقع في Network:**
| الطلب | يأتي من |
|---|---|
| `localhost:4204/remoteEntry.json` | Secretary **محلي** |
| `localhost:4301/pos/1.0.7/remoteEntry.json` | POS **منشور** (releases) |

قل للفريق: "نفس الصفحة، كل نظام يُحمَّل من مصدر مختلف حسب الـ manifest."

أوقف بـ `Ctrl+C`.

---

## العرض 2 — تغيير في الـ Shell يظهر لكل الأنظمة
```powershell
pnpm dev:shell
```
**المتوقع:** `shell: LOCAL ng serve shell-lite (via :4200 -> :4205)` ثم `READY`.

1. افتح الملف:
   `apps\shell-lite\src\app\@theme\layouts\toolbar\toolbar-left\toolbar-left.component.ts`
2. في **السطر 28**:
   ```ts
   readonly shellReleaseLabel = 'Shell-lite ' + shellPkg.version;
   ```
   غيّره إلى:
   ```ts
   readonly shellReleaseLabel = 'Shell-lite DEMO ' + shellPkg.version;
   ```
3. انتظر رسالة إعادة البناء في الشاشة، ثم حدّث المتصفح (`F5`).
4. تنقّل بين POS و Secretary و Real-estate.

**المتوقع:** التوب بار يعرض `Shell-lite DEMO 1.1.0` (النسخة من `apps/shell-lite/package.json` على `main`) في **كل الأنظمة**، لأن التوب بار جزء من الـ Shell.

أوقف بـ `Ctrl+C`.

---

## العرض 3 — تغيير في مكتبة مشتركة (@tab/ui) يؤثر على نظام دون الآخر
```powershell
pnpm dev:pos
```
**المتوقع:** `shell: prebuilt shell-lite@... | local: pos` (POS محلي على 4201).

1. افتح الملف:
   `libs\ui\src\app\tabms\components\base\base-entry\base-entry.component.html`
2. أضف في **أول الملف**:
   ```html
   <div style="color:red">UI-NEW</div>
   ```
3. حدّث المتصفح، وافتح شاشة POS تستخدم `app-base-entry`، مثلاً: `/pos-system/pos-terminal`.
4. افتح شاشة Secretary تستخدم نفس المكوّن، مثلاً: `/secretary/meetings`.

**المتوقع:**
| النظام | المصدر | يظهر `UI-NEW`؟ |
|---|---|---|
| POS | محلي (4201) | **نعم** |
| Secretary | منشور (4301) | **لا** (نسخته مبنية قبل التعديل) |

قل للفريق: "`@tab/ui` مكتبة build-time: التغيير يصل فقط للنظام الذي يُعاد بناؤه."

أوقف بـ `Ctrl+C`.

---

## العرض 4 (كلام فقط، اختياري) — النشر والرجوع بأدوات الـ release
> **لم يُختبر بعد من البداية للنهاية** (المرحلة 2 غير مكتملة). للشرح فقط.

```text
build  →  release (مجلد نسخة ثابت)  →  manifest switch  →  rollback = manifest يرجع للنسخة السابقة
```
- `tools/release.js` v2: build نظيف + metadata (commit، checksum) + tag، ويرفض الكتابة فوق نسخة موجودة.
- `pnpm release:plan` : يفحص التوافق (هل الـ remote يحتاج Shell أحدث؟) قبل التفعيل.
- `pnpm release:promote` : نقل **نفس** الـ artifact بين البيئات بدون build.
- `pnpm release:rollback` : الرجوع لنسخة أقدم (الـ remote أولاً ثم الـ Shell).

---

## في النهاية
1. أوقف أي سيرفر شغال بـ `Ctrl+C`.
2. في **Fork**: اعمل **Discard** لتعديلات الملفين (toolbar-left و base-entry) **بدون commit**.
3. تأكد أن الشجرة نظيفة:
   ```powershell
   git status --short
   ```
   **المتوقع:** لا توجد نتائج.
