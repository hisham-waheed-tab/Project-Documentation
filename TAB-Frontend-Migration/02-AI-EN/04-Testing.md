# Acceptance and test specification
[Master](MASTER_PLAN.md)

For each case record baseline, environment, command or steps, expected result, actual result, evidence, status, owner and defect link. Use automated architecture and regression tests where feasible. Never mark unexecuted tests passed. Establish measurable performance budgets from baseline before approving rollout.

| ID | Test scope | Expected |
|---|---|---|
| T01 | Independent build/deploy/rollback without Shell rebuild | Pass with recorded evidence; no material regression |
| T02 | Existing URLs, deep links, refresh, back/forward | Pass with recorded evidence; no material regression |
| T03 | Dynamic menu, menuId, menukey, page parameters, Field Dictionary | Pass with recorded evidence; no material regression |
| T04 | Permissions and backend authorization | Pass with recorded evidence; no material regression |
| T05 | Login/logout, callback, token expiry/refresh, user switch | Pass with recorded evidence; no material regression |
| T06 | Tenant isolation, branch/pay slip/employee context and HTTP headers | Pass with recorded evidence; no material regression |
| T07 | Multiple tabs and session readiness | Pass with recorded evidence; no material regression |
| T08 | CRUD, forms, validation, grids, lookups, unsaved changes | Pass with recorded evidence; no material regression |
| T09 | Reports, printing, export, Stimulsoft | Pass with recorded evidence; no material regression |
| T10 | All languages, DB translations, RTL/LTR, theme and overlays | Pass with recorded evidence; no material regression |
| T11 | Notifications, SignalR, scoped events and cleanup | Pass with recorded evidence; no material regression |
| T12 | Remote missing, network failure, incompatible release, bootstrap failure | Pass with recorded evidence; no material regression |
| T13 | Old cached release, active session deployment, rollback | Pass with recorded evidence; no material regression |
| T14 | Bundle size, startup and navigation performance, memory | Pass with recorded evidence; no material regression |
| T15 | No cross-app internal imports; reproducible package builds | Pass with recorded evidence; no material regression |
| T16 | Dev/Stage/Prod isolation and standalone local development | Pass with recorded evidence; no material regression |
| T17 | Trusted origins, no secrets, dependency scanning, CSP | Pass with recorded evidence; no material regression |
| T18 | Retry safety for non-idempotent requests | Pass with recorded evidence; no material regression |

Additional gate: deploy a compatible HR/GL or pilot update without rebuilding Shell or another remote; compare artifact digests and pipeline logs. Roll back without rebuilding. Simulate missing remote and ensure unrelated routes remain usable. Verify actual network requests and backend permission denials, not just UI visibility. Verify runtime service identity using instrumentation in test builds only. Verify stale tenant requests cannot leak data. Record limitations for unavailable test accounts or services.
