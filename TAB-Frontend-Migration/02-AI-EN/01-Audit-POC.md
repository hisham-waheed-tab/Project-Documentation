# Phase 0–1 | Audit and proof of concept
[Master](MASTER_PLAN.md) | [Next](02-Platform.md)

Perform TypeScript AST-based analysis (not folder counts or grep alone). Inspect app.module.ts, app-routing.module.ts, @theme, tabms/components, services, models, shared, routing, pages, environments, assets, styles.scss, scss and actual equivalents. Analyze static/dynamic imports, re-exports, barrels, absolute/relative paths, NgModules, standalone components, providers, injection tokens, routes, templates, stylesheet imports, asset URLs, environment imports, storage keys, Subjects, BroadcastChannels, SignalR, third-party dependencies, reports and translations. Identify cross-module imports, shared-to-business dependencies, cycles, duplicate/root/module providers, unreachable features, shared candidates, singleton candidates and runtime dependencies. Explicitly audit HR employee/department shared routes. Verify all 15 routes in [inventory](../01-Team-AR/01-AS-IS.md) and additional special/demo/unrouted features; do not delete them.

Create actual files under docs/migration:
- 00-baseline.md
- 01-module-inventory.md
- 02-dependency-matrix.md
- 03-cross-module-imports.csv
- 04-shared-library-inventory.md
- 05-provider-and-singleton-audit.md
- 06-route-compatibility-inventory.md
- 07-risk-register.md
- 08-migration-roadmap.md
- 09-acceptance-criteria.md
- dependency-graph.json
- dependency-graph.mmd

Include paths, source references, evidence, severity, ownership, remediation and unverified categories. Record SHA, install using existing lockfile, run existing builds/tests, capture warnings/errors, bundle sizes, build duration, loading performance and representative screen screenshots if possible. Separate pre-existing defects. If baseline fails, document and assess before proceeding.

POC: isolated synthetic remote, no existing business module migration. Compare Native Federation and Webpack in ADR. Verify independent build/deployment, dynamic remote loading, NgModule and standalone routes, root injector identity, OAuth/session, interceptor order, translation merge, AG Grid Enterprise license, AG Charts, Stimulsoft, Kendo, PrimeNG, Material, ECharts/GL, SignalR, CSS/assets, production optimization, remote failure, old cached assets and rollback. Use compatible versions and test actual production build, not only dev server. If real integrations cannot be tested, label unverified and do not declare full compatibility. Demonstrate a remote update without Shell rebuild. Record commands and actual outcomes. Stop for architecture approval before extraction.
