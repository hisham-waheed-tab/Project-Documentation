# TAB ERP — Master execution instructions
[Start](../START_HERE.md) | [Audit](01-Audit-POC.md) | [Platform](02-Platform.md) | [Delivery](03-Delivery.md) | [Tests](04-Testing.md) | [Prompts](CURSOR_PROMPTS.md)

Act as principal Angular architect, DevOps architect and enterprise SaaS migration specialist. Migrate TAB-ERP/TABMS-Front development from modular monolith to independently buildable, deployable, versioned and rollbackable micro frontends. One integrated UX, one frontend domain per environment, existing authentication, navigation and business behavior. TAB Gold is separate and out of scope.

Read AGENTS.md and docs/handbook rules, architecture, templates and workflows. Record actual commit SHA, check working tree, create feature/micro-frontend-architecture from latest development without discarding changes. Do not modify development directly. No remote repo creation, package publication, production infrastructure changes or production deployment without explicit approval.

Read all linked implementation documents before editing. The Arabic guide records prior findings and proposed decisions; verify them against checkout. Do not treat illustrative versions, timings or dependency graph as measured results.

Preserve all existing URLs, syscodes, menu IDs, menu keys, page parameters, TABSystemMenu, Field Dictionary, GridList, BaseHttpService, DTOs, endpoints, permissions, validation, reports, printing, all languages, RTL/LTR, unsaved-change guards, and special/public routes. No UI redesign, unrelated cleanup, database changes, backend API changes or Angular upgrade without separate approval. Never invent business requirements.

Evaluate Native Federation first because development previously used browser-esbuild; Webpack 5 Module Federation fallback. Verify Angular 17.3.10, TS ~5.2.2, RxJS 7.8.x, Zone ~0.14.2 and all library versions. Do not assume compatibility. Stop at architecture approval gate after audit and isolated POC. Then execute approved phases only. Small reviewable commits, evidence-based decisions, no mass moves before audit. Maintain STATUS, DECISIONS, RISK_REGISTER, TEST_RESULTS and CHANGE_LOG under docs/migration. Record objective, changed files, decisions, risks, actual test results, blockers, rollback and next steps. Do not claim success without execution.

Final success: compatible change in one business frontend can be built, tested, published, activated and rolled back without rebuilding or redeploying unrelated systems, while users experience one TAB ERP platform.
