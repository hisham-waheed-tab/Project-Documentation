# Phase 2–4 | Shared platform, shell and pilot
[Master](MASTER_PLAN.md) | [Next](03-Delivery.md)

Extract publishable Angular libraries within existing workspace first. Proposed packages and responsibilities: [shared platform inventory](../01-Team-AR/03-Shared-Platform.md). Consolidate if justified by graph. Explicit public APIs, peer dependencies, no duplicate Angular runtime, no shared-to-business imports, no cross-app internal imports, no cycles. Use typed contracts/DI, preserve selectors and DTOs. Avoid unnecessary wrappers.

Audit ownership of SessionWrapperService, SessionContextService, Auth2Service, AuthTokenRefreshService, AuthenticationService, LoadingService, ThemeLayoutService, PermissionsListService, MenuBuilderService, SystemRouteService, AppConfigService. One effective stateful instance where required; same token/package identity and root injector. Preserve user/tenant/token/branch/pay slip/employee/workflow employee/system/menu/language/direction/permissions. Separate global and screen context safely. One OAuth session and refresh owner, existing callback, cross-tab sync, no token logging or untrusted origins. Review 15-second readiness timeout separately; no silent change.

Preserve interceptor order after verification: SessionContextInterceptor, StimulsoftReportInterceptor, BasicAuthInterceptor, HrContextInterceptor, ErrorInterceptor, RateLimitRetryInterceptor. Root pipeline once; no accidental remote HttpClient pipeline. Test headers, X-Skip-Loading, loading, errors, rate limits, reports, API origin matching and non-idempotent retries.

Replace application environment imports in publishable libraries with typed DI runtime configuration, reuse AppConfigService and /assets/config.json. Local/dev/staging/prod, module endpoints and asset bases; no secrets.

Shell owns bootstrap, login/logout, launcher, navigation, menus, profile, context, loading, notifications, language/RTL, root HTTP, config, manifest and error recovery. Reuse current layout. Preserve callback, reports, Ask TAB, launcher, account settings, QR and special access policies. Keep existing route prefixes verbatim.

Remote exposes stable route/NgModule entry, builds and deploys independently, declares platform compatibility, uses Shell context, owns module translations/assets and cleans resources. Support lightweight local host adapter; standalone commercial distribution needs separate host configuration. Cross-module HR employee/department routes: choose shared business library, exposed feature, API integration or typed navigation; preserve permissions and URLs.

One effective TranslateService; dynamic registry merges remote and shared translations, preserves DB/Field Dictionary and all languages, avoids collisions. Scope CSS, preserve fonts/icons/theme/dialogs/overlays/reports. Share only dependencies requiring identity or measured benefit; no indiscriminate shareAll. Angular core/common/router/forms/animations, RxJS, Zone once, OAuth, TAB runtime and translations require explicit compatibility/identity tests. Evaluate heavy libraries individually. Scope events to application/session/module/screen/cross-tab; clean subscriptions and BroadcastChannels; avoid duplicate SignalR/notifications.

Pilot Desktop Dashboard only if graph and chart POC support it. Keep local fallback flag; compare functional parity before deletion. Do not migrate HR first without evidence.
