# خطة الانتقال
[الفهرس](../START_HERE.md) | [التالي](06-Risks.md)

Strangler Fig: التطبيق الحالي يتحول تدريجيًا إلى Shell مع local fallback وراء feature flag. لا تحذف القديم قبل functional parity. لا تغير DB أو APIs أو permissions أو UI إلا بموافقة منفصلة.

| Phase | أسابيع إرشادية | المخرج / Gate |
|---|---|---|
| 0 | 1 | Audit + baseline + SHA |
| 1 | 2 | Synthetic POC + ADR + independent deployment |
| 2 | 3–5 | Shared platform: auth/session/HTTP |
| 3 | 4–5 | Shell preserves routes |
| 4 | 6–7 | Pilot functional parity |
| 5 | 7–8 | CI/CD, manifest, rollback |
| 6 | 9–13 | Business migration waves |
| 7 | 12–14 | Multi-repo extraction |
| 8 | 15–16 | Regression, security, performance |

16 أسبوعًا تصور مبدئي وليس التزامًا؛ التداخل مشروط بالموارد والاعتماديات. لا تبدأ phase تابعة قبل gate.

| Wave | Systems |
|---|---|
| 0 | Synthetic remote |
| 1 | Desktop Dashboard (55 page files; chart compatibility gate) |
| 2 | POS, TM |
| 3 | Secretary, Real Estate, Marketing |
| 4 | Fixed Assets, ZATCA, Work Orders |
| 5 | Inventory, GL |
| 6 | Self Services, HR |
| 7 | Admin, TAB Administration |

الترتيب مبدئي؛ AST graph قد يغيره. HR أكبر نظام وله cross-module routes، لذلك ليس البداية. افصل شاشات Admin عن خدمات المنصة. كل wave: baseline → extraction → build → functional/security tests → dev → stage → approval → prod → monitor → retire fallback. لا يلزم تشغيل 15 remote محليًا؛ local override لواحد والباقي deployed.
