# خريطة سريعة — تصفية نهاية الخدمة

مرجع مطوّر مختصر: نقطة البداية في الكود لكل حقل ظاهر ولكل أثر جانبي. رُوجع من الكود الحالي بتاريخ **2026-11-30** (فرونت: `eo-service-calc` / `eo-service-review` — باك: `EOServiceTrxHService.cs`). التسميات العربية الظاهرة قد تأتي من Field Dictionary حسب `pageid`.

- `{HR}` = `environment.baseUrlHR` (مثال dev: `https://dev-hr-api.tab-erp.com/api/v1/`). Controllers على `api/v1/[controller]/[action]`. JSON بالـ camelCase.
- `{HOST}` = `environment.baseUrl`.

**نقطة البداية**

| الطبقة | الملف |
|---|---|
| خدمة الفرونت | `Tab-MS-Front/src/app/tabms/services/hr-system/EO-service/eo-service-trx-h.service.ts` |
| فورم الحساب | `.../pages/hr-system/EO-service/eo-service-calc/eo-service-calc-form/` |
| شاشة المراجعة | `.../pages/hr-system/EO-service/eo-service-review/` |
| الباك | `HRModule.Application/Services/EOService/EOServiceTrxHService.cs` |

وثائق أطول وأقدم (قد تختلف عن الكود الحالي، خصوصاً تفاصيل الصرف): `Clearance/EOS-CALC-SCREEN-DATA-SOURCES.md`، `EOS-CALC-HTTP-MAP.md`، `EOS-REVIEW-SCREEN-HTTP-MAP.md`، `EOS-STAGES-EFFECTS.md`.

---

## 1) مصدر كل معلومة على الشاشة (القراءة)

### 1.1 رأس شاشة حساب التصفية (`EOService-calc`)

| الحقل على الشاشة (فورم) | الخدمة + المسار | الحقل الراجع / المصدر | متى يُنادى |
|---|---|---|---|
| المسلسل (`serial`) | `GET {HR}EOServiceTrxH/GetById?id=` ← `GetbyidAsync` (يعيد `ToTrxDtoWithPaymentAsync`) | `serial` (يُولَّد في `Create` إن كان فارغاً) | فتح التعديل (شريط الأدوات) |
| الموظف (`empid` / `empName`) | نافذة البحث غالباً `POST {HOST}SqlExecution/SearchWithFilterAsync`. بعد الاختيار أو بالكود/المعرّف: `GET {HR}Employee/GetalldatabyfilterWithCount` (`EmployeeService`) | `result.items[0]._entitydto.id` و`empcode` | اختيار موظف، أو فتح التعديل (`getEmpData` بـ `id`) |
| الإدارة / الموقع / الوظيفة / الجنسية / آخر مباشرة / بداية التعيين (`department` `location` `job` `nationality` `lastReturnDate` `rectutingStartDate`) | نفس رد الموظف — لا Endpoint مستقل | `empdepartment.deparaname` / `deplatname`، وكذلك `emplocation` و`empjob` و`empnationality`؛ `lastreturndate`؛ `recruitingstartdate` | اختيار موظف أو فتح التعديل |
| ملصق جاهزية الراتب (بجوار الموظف — غير محفوظ) | `GET {HR}PayrollReadiness/CheckReadiness?year=&month=&empid=&maxresultcount=1&skipcount=0`. الشهر من `GET {HR}PayCurrentMonth/GetCurrentMonth` لأن الشاشة **لا تمرّر** `refDate`. وإن `checkVacationBalance`: `GET {HR}VacEmpBalance/HasAnyBalance?empId=` | قائمة فارغة = جاهز. تُستبعد الأكواد `5/6/15/23`. تحذير محلي `9001` إن لم يوجد أي رصيد إجازات | عند وجود `empid` (الشهر المفتوح دائماً في هذه الشاشة) |
| تاريخ التصفية (`startdate`) | محفوظ في الرأس (`GetById`) | `startdate` — يُرسل باسم `eosdate` في كل حسابات التصفية | فتح التعديل / إدخال المستخدم |
| نوع التصفية (`eoservicetypeid`) | القائمة: `GET {HR}EOServiceType/GetAllData` (`getAll`). عند التعديل: `GET {HR}EOServiceType/GetById?id=` (`get`) | `id`، `eotypearaname` / `eotypelatname`، `isvacation`، `eowithstay`، `flightticketstype`، `deductloans`، `vacationdefid` | اختيار النوع / فتح التعديل (`getEOSType`) |
| نوع تذاكر الطيران (`flightticketstype`) | قائمة ثابتة محلية `EOServiceTypeService.flightTicketsType` (`0` بدون / `1` ذهاب / `2` ذهاب وعودة) | يُترجم من `flightticketstype` في نوع التصفية | اختيار النوع / فتح التعديل |
| الملاحظات (`notes`) | `GetById` | `notes` | فتح التعديل |
| القيمة الصافية / صافي المكافأة والبنود (`netvalue`) | محفوظ في الرأس؛ ويُعاد حسابه في الفرونت (انظر المعادلات) | `netvalue` | فتح التعديل؛ ويتحدّث محلياً عند تغيّر المكافأة أو الرسوم أو البدلات |
| كارت «ملخص التصفية» | لا Endpoint — من `form.getRawValue()` (`eosSummary`) | حقول الفورم نفسها | يتحدّث مع الفورم |

### 1.2 الإجازات والمستحقات

**قاعدة اللقطة:** التصفية المحفوظة تعرض رصيد الإجازة كما كان وقت الحساب (`vacationdaysused` + `vacationaccrued`؛ الإجمالي = مجموعهما). لا يُعاد قراءة `VacEmpBalance` الحي إلا عند الضغط على «حساب التصفية».

| الحقل على الشاشة (فورم) | الخدمة + المسار | الحقل الراجع / المصدر | متى يُنادى |
|---|---|---|---|
| إجمالي الإجازات / المستخدمة / الرصيد المتبقي (`vacationtotalaccrued` `vacationdaysused` `vacationaccrued`) | عند الفتح: من الرأس المحفوظ فقط. عند «حساب التصفية»: `GET {HR}EOServiceTrxH/CalcVacValue?employeeid=&eostypeid=&eosdate=` ← `CalcVacValue` | `vacationdaysused` يُحفظ على الرأس. `vacationaccrued` = المتبقي (`Credit`). الإجمالي = المستخدمة + المتبقي (فرونت فقط). الصفوف القديمة (`vacationdaysused` فارغ) تُعرض المستخدمة = 0 | فتح التعديل/العرض: لقطة الحركة فقط — **لا** `CalcVacValue`. الرصيد الحي فقط عند «حساب التصفية» (`getCalcVacValue`) |
| أيام الإجازة / تاريخ الانتهاء (`vacationdays` `enddate`) | `vacationdays` و`enddate` محفوظان في الرأس؛ أو يُحسبان محلياً (النهاية − البداية + 1) | `vacationdays` / `enddate` | فتح التعديل أو إدخال المستخدم. عند «حساب التصفية» يُضبط `vacationdays` من `CalcVacValue` بحيث لا يتجاوز المتاح |
| بدل الإجازة (`vacationallowvalue`) | نفس `CalcVacValue` ثم حساب فرونت: `(monthsalary / 30) * vacationdays` إن كان المتاح > 0 | `monthsalary` من الـ API؛ الناتج يُحفظ على الرأس | «حساب التصفية». في وضع التعديل يُعرض المحفوظ حتى يُضغط الحساب |
| قيمة التذكرة (`flightvalue`) — للعرض فقط ولا تدخل الإجمالي | `GET {HR}EOServiceTrxH/GetTicket_Loan_Amount?empid=&eostypeid=&eosdate=` ← `GetTicketAndAdvanceValuesAsync` | `ticketvalue` (من `EOServiceBalances` حسب نوع التذكرة) | «حساب التصفية» (`getTicketLoansData`)؛ وفي التعديل من `GetById` |
| المكافأة المصروفة سابقاً (`exchangedrewardbefore`) | نفس `GetTicket_Loan_Amount` | `eoservicespentbefore` | «حساب التصفية»؛ وفي التعديل من `GetById` |
| السلف (`loansvalue`) | نفس `GetTicket_Loan_Amount` | `loanvalue` = مجموع أقساط `PayLoansF` غير المحسوبة (`GetEmpRemainTotalLoanAsync`؛ `untilDate=null` فلا فلترة بتاريخ التصفية) | «حساب التصفية»؛ وفي التعديل من `GetById` |
| خصم السلف (`deductloans`) | من الرأس أو افتراض النوع | `deductloans` على الحركة. عند **اختيار نوع جديد** (وليس فتح تعديل): من `EOServiceType.deductloans`، وإلا `!isvacation` | فتح التعديل (`GetById`) / اختيار نوع جديد |
| المبلغ المستحق للصرف (`payableamount`) | **ليس عموداً في الجدول** — يُحسب في الفرونت وفي `ToTrxDtoWithPaymentAsync` و`GetReviewList` (`ComputePayableAmount`) | انظر المعادلات أدناه | يتحدّث محلياً؛ ويأتي محسوباً من `GetById` |
| إجمالي البدلات / الاستقطاعات الأخرى (`totalotherallowance` `totalotherdeduction`) | `GET {HR}EOServicesOtherElementsF/GetalldatabyfilterWithCount` (مفتاح الرأس `eoserviceshid`) | مجموع `amount` حسب `element.payelementtypecode` (`2` بدل / `3` استقطاع) | فتح التعديل |
| الرواتب المستحقة (`salariesowed`) — تُصرف مع الرواتب الشهرية ولا تدخل إجمالي التصفية. مخفي إن `eowithstay` | القيمة: لقطة على الرأس من `EOSCalc`. زر التفاصيل: `GET {HR}EOServiceTrxH/GetSalariesOwed?empid=&eosdate=&trxid=` ← `GetSalariesOwed` | الحقل: `salariesowed`. التفاصيل: `months[]` فيها `year` `month` `grosssalary` `netsalary` `actualdays` `payrollstatus` | القيمة عند الحساب أو `GetById`. زر «تفاصيل»: عند الطلب |
| مكافأة نهاية الخدمة (`endofservicebenefitsvalue`) — لأنواع إنهاء الخدمة فقط | `GET {HR}EOServiceTrxH/CalcEOService?employeeid=&eostypeid=&eosdate=` ← `CalculateAsync` | `totalamount`، `totalyears` / `totalmonths` / `totaldays`، `details[]` (`fromyear` `toyear` `daysperyear` `factor` `amount`) | «حساب التصفية» عندما `!isVacation && !isWithStay`. ديالوج التفاصيل يعتمد على `eosDetails` في الذاكرة (لا يُعاد ملؤه من `GetById`) |
| الرسوم الإدارية (`managementfeesvalue` + الشبكة) | قائمة المستحق: `GET {HR}ManagmentFees/GetEmpRemainingFees?employeeid=&exitdate=`. المحدَّد على الحركة: `GET {HR}EOServicesManagmentFeesF/GetalldatabyfilterWithCount` | يُحوَّل المستحق إلى أعمدة الشبكة (`remainamount` ← `remainingamount`…) ثم يُجمع في `managementfeesvalue` | فتح التعديل. عند تغيير الموظف/`startdate` تُعاد المستحقات (بدون تحديد الفوتر إن لم تُمرَّر حركة) |

### 1.3 العهد وشبكات الفوتر

| العنصر | الخدمة + المسار | المصدر | متى يُنادى |
|---|---|---|---|
| العهد غير المسلّمة (عرض وإخلاء طرف فقط — لا تُخصم ولا تُحفظ مع الحركة) | `GET {HR}CustodyTrxH/GetUndeliveredCustodiesForEmployee?empid=&untilDate=` | `custodyaraname` `custodylatname` `custodyvalue` | فتح التعديل؛ وعند تغيير الموظف أو `startdate` |
| شبكة بدلات/استقطاعات أخرى | قراءة: `EOServicesOtherElementsF/GetalldatabyfilterWithCount`. حفظ الصف: `Create` / `Update` لنفس المورد | صفوف الفوتر | فتح التعديل / حفظ الصف |
| أسطر المكافأة `EOServiceTrxF` | تُحفظ داخل `EOSCalc` (`SaveEosBenefitLinesAsync`). في التعديل: `GET {HR}EOServiceTrxF/GetalldatabyfilterWithCount?eoservicetrxhid=` | صفوف الفوتر | `EOSCalc` للكتابة؛ `getEOSTrxFData` عند فتح التعديل (حالياً لا يملأ ديالوج التفاصيل) |

### 1.4 شاشة مراجعة وصرف التصفيات (`EOService-review`)

| العنصر | الخدمة + المسار | المصدر | متى يُنادى |
|---|---|---|---|
| الجدول + بطاقات الحالة + الإجماليات | `GET {HR}EOServiceTrxH/GetReviewList?empid=&eoservicetypeid=&fromdate=&todate=&status=&skipcount=&maxresultcount=` ← `GetReviewList` | أعمدة السطر: `serial`، `empcode` + `emparaname`/`emplatname`، `eoservicetypearaname` + `eowithstay`، `startdate`، `salariesowed`، `netvalue`، `loansvalue`، `deductloans`، `payableamount` (محسوب)، `status`. الحالة: `paid` إن `posted` ← وإلا `reviewed` ← وإلا `calculated` إن وُجد إيقاف موسوم بالحركة ← وإلا `draft`. كذلك `counts` و`totalsalariesowed` و`totalnetvalue` | تحميل الصفحة / بحث / تغيير فلتر الحالة |
| نافذة «تأثير التصفية» | `GET {HR}EOServiceTrxH/GetEOSEffects?id=` ← `GetEOSEffects` | `stops`، `vacations`، `variables`، `payments`، `months` (من `FinalData`) | زر «تأثير التصفية» |

أزرار السطر (حساب / مراجعة / صرف…) في القسم 2.

### 1.5 معادلات (فرونت + خادم)

تُحسب في `eo-service-calc.component.ts`، وتُحفظ `netvalue` على الرأس عند الحفظ. `payableamount` محسوب فقط (ليس عموداً).

- `netvalue` = `endofservicebenefitsvalue − exchangedrewardbefore − managementfeesvalue + totalotherallowance − totalotherdeduction`
  - لا يشمل: بدل الإجازة، السلف، التذكرة، الرواتب المستحقة، العهد.
- `payableamount` = `max(0, vacationallowvalue + netvalue − (deductloans ? loansvalue : 0))`
  - نفس `ComputePayableAmount` في الباك. عند **الصرف** تُستخدم السلف الفعلية المتبقية (`GetEmpRemainTotalLoanAsync`) إذا لم تكن الحركة مصروفة بعد.

---

## 2) خريطة التأثيرات الجانبية (الكتابة)

وسم الآثار:

- الإيقاف والإجازة وسند الصرف: `MySource = 'EOServiceTrxH'` و`MyKey =` معرّف الحركة.
- متغير الرواتب: `MySource =` معرّف الحركة و`MySourceTable = 'EOServiceTrxH'`.

أزرار المراجعة والحساب والصرف موجودة في شاشة **مراجعة وصرف التصفيات** فقط (`hideToolbarReview = true` على شاشة الحساب).

### حفظ / تعديل (شريط الأدوات)

| | |
|---|---|
| Endpoint | `POST {HR}EOServiceTrxH/Create` ← `Create` — أو — `POST {HR}EOServiceTrxH/Update?id=` ← `UpdateAsync` |
| الجداول | `EOServiceTrxH` فقط |
| ماذا يكتب | رأس الحركة من `getRawValue()` بعد `normalizeTrxPayload`. `Create` يولّد `serial` ويضبط `deductloans` من النوع إن لم يُرسل. `Update` **يحافظ** على `reviewed` و`posted` و`salariesowed`، ويرفض التعديل بعد المراجعة أو الصرف |
| لا يكتب | لا إيقاف ولا `FinalData` ولا متغيرات ولا إجازة ولا سلف ولا صرف. شبكات البدلات/الرسوم تُحفظ منفصلة عبر `EOServicesOtherElementsF` و`EOServicesManagmentFeesF` (`saveOnSelect` للرسوم) |

### حساب التصفية (زر «حساب التصفية»)

التسلسل في `getEOServiceData`:

1. `saveTrxForCalc` → `Create` أو `Update` (لازم قبل `EOSCalc` للحصول على `id`؛ قد يحفظ قيماً ناقصة مؤقتاً).
2. إن لم تكن «مع البقاء»: `POST {HR}EOServiceTrxH/EOSCalc?id=` ← `EOSCalc`، ثم يُملأ `salariesowed` من `result.salariesowed`.
3. `runOtherCalcs`: `GetTicket_Loan_Amount` دائماً؛ `CalcVacValue` إن `isvacation`؛ `CalcEOService` إن إنهاء خدمة (`!isVacation && !isWithStay`).
4. `persistHeaderAfterCalc` → `Update` مرة ثانية بالقيم الكاملة (بدل الإجازة، التذكرة، السلف، المكافأة، `netvalue`…).

إن `eowithstay`: لا يُستدعى `EOSCalc`؛ تُحفظ الحركة إن لم يكن لها `id`، ثم البنود، ثم `Update`.

#### ماذا يفعل `EOSCalc`؟

- **الشرط:** حركة محفوظة؛ ليست مراجعة/مصروفة؛ ليست مع البقاء؛ شهر التصفية لا يسبق الشهر المفتوح.
- **`PayEmpStatusTrx`:** يحذف إيقاف الحركة ثم ينشئه (`FromDate = startdate`، الوسم أعلاه، `Reviewed = true`).
- **`FinalData`:** إعادة حساب الموظف من الشهر المفتوح حتى شهر التصفية (يتخطى `Reviewed` / `FinalClosed`).
- **`EOServiceTrxF`:** يستبدل أسطر المكافأة لإنهاء الخدمة فقط (`IsVacation` أو `EOWithStay` → لا مكافأة).
- **`EOServiceTrxH.salariesowed`:** لقطة الإجمالي من `FinalData`.
- يُستدعى أيضاً من شاشة المراجعة: زر «حساب الشهر / إعادة الحساب».

### المراجعة (`EOSReview`)

`POST {HR}EOServiceTrxH/EOSReview?id=`

**الشرط:** ليست مراجعة/مصروفة؛ إن كان المبلغ > 0 يلزم `BankId` للموظف؛ ونطاق الأشهر صالح.

| حسب نوع التصفية | التأثير |
|---|---|
| مع البقاء (`eowithstay`) | `VacEmpTrx` إجازة **مدفوعة** (`PaymentType.paid`) بالوسم. لا إيقاف |
| إجازة وليست مع البقاء (`isvacation`) | يتأكد من الإيقاف (`EnsureEosStopAsync`)؛ `VacEmpTrx` إجازة **رصيد** (`PaymentType.Vacation`) تخصم من `VacEmpBalance.Debit` بعدد `vacationdays` (لا تتجاوز المتاح). يُتخطى إن لم يوجد `vacationdefid` أو كانت الأيام 0 |
| إنهاء خدمة | يتأكد من الإيقاف فقط (لا إجازة) |
| دائماً (إن المبلغ ≠ 0) | `PayVariableElements`: متغير واحد على عنصر `SetupBranch.EOSPayElementId` في **شهر التصفية**، القيمة = `vacationallowvalue + netvalue` (**بدون خصم السلف**). ثم إعادة حساب شهر التصفية فقط، وتعليم `FinalData` كمراجَع للأشهر (المفتوح..التصفية). `reviewed = true` |

### إلغاء المراجعة (`EOSCancelReview`)

`POST {HR}EOServiceTrxH/EOSCancelReview?id=`

**الشرط:** مراجعة ولم تُصرف.

يحذف متغيرات الحركة؛ يرجع حالة `FinalData`؛ يحذف الإيقاف (أو إجازة «مع البقاء») و`VacEmpTrx` الموسومة مع إرجاع `VacEmpBalance`؛ `reviewed = false`؛ يعيد حساب الأشهر (المفتوح..التصفية). الحالة ترجع عملياً إلى `draft` لأن الإيقاف يُحذف.

### إلغاء الحساب (`EOSCancelCalc`) — من شاشة المراجعة

`POST {HR}EOServiceTrxH/EOSCancelCalc?id=`

**الشرط:** ليست مراجعة/مصروفة؛ ليست مع البقاء؛ يوجد إيقاف أو `salariesowed`.

يحذف إيقاف الحركة؛ يعيد حساب الأشهر؛ `salariesowed = null`. لا يحذف رأس الحركة ولا أسطر `EOServiceTrxF`.

### حذف المسودة (`Delete`)

`POST {HR}EOServiceTrxH/Delete?id=` ← `DeleteByIdAsync`

**الشرط:** ليست مراجعة/مصروفة.

يحذف المتغيرات والإجازات الموسومة والإيقاف (إن لم تكن مع البقاء) ويعيد حساب الأشهر إن وُجد إيقاف، ثم يحذف صف `EOServiceTrxH`.

### الصرف (`EosPayment`)

`POST {HR}EOServiceTrxH/EosPayment?id=`

**الشرط:** مراجعة ولم تُصرف.

- المبلغ = `max(0, vacationallowvalue + netvalue − (deductloans ? السلف الفعلية المتبقية : 0))`.
- إن المبلغ > 0: ينشئ `SalaryPayment` (مسودة) + `SalaryPaymentLine` للموظف: `Year`/`Month` = **شهر التصفية** (`startdate`)، `PayDate = enddate ?? startdate`، `ReferenceNo = serial`، الوسم أعلاه، نسبة 100%، بنك الموظف. إن وُجد سند سابق بنفس الوسم: يعلّم `posted` ولا ينشئ سنداً جديداً.
- إن المبلغ = 0: `posted = true` بدون سند وبدون فحص بنك.
- إن `deductloans`: `SettleRemainingLoanInstallmentsAsync` — كل أقساط `PayLoansF` المفتوحة للموظف تصبح `Calculated = true`، و`PayLoansH.RemainAmont = 0` و`RemainInstallCount = 0`.

### ملخص الجداول حسب العملية

| العملية | `EOServiceTrxH` | `PayEmpStatusTrx` | `FinalData` | `EOServiceTrxF` | `VacEmpTrx` / `VacEmpBalance` | `PayVariableElements` | `PayLoansH` / `PayLoansF` | `SalaryPayment` + Line |
|---|---|---|---|---|---|---|---|---|
| حفظ / تعديل | الرأس فقط | — | — | — | — | — | — | — |
| `EOSCalc` | `salariesowed` | إنشاء إيقاف | إعادة حساب المفتوح..التصفية | أسطر المكافأة (إنهاء خدمة) | — | — | — | — |
| حساب التصفية (كامل) | + قيم البنود في `Update` الثاني | كما فوق | كما فوق | كما فوق | — | — | — | — |
| `EOSReview` | `reviewed` | يتأكد / ينشئ إن لزم | حساب شهر التصفية + تعليم مراجَع | — | إجازة حسب النوع | متغير الإجمالي (بدون سلف) | — | — |
| `EOSCancelReview` | `reviewed = false` | حذف | إرجاع الحالة ثم إعادة حساب | — | حذف + إرجاع الرصيد | حذف | — | — |
| `EOSCancelCalc` | `salariesowed = null` | حذف | إعادة حساب | — | — | — | — | — |
| `Delete` | حذف الحركة | حذف | إعادة حساب إن وُجد إيقاف | — | حذف إن وُجد | حذف | — | — |
| `EosPayment` | `posted` | — | — | — | — | — | تسوية إن `deductloans` | سند مسودة إن المبلغ > 0 |
