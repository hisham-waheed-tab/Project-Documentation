# Copy-ready Cursor prompts
[Master](MASTER_PLAN.md)

## First session — execute now
```text
Read START_HERE.md, 02-AI-EN/MASTER_PLAN.md and all linked implementation documents, then AGENTS.md and the repository handbook. Use the latest development branch of TAB-ERP/TABMS-Front as baseline. Check the working tree, record SHA and create a dedicated migration branch without discarding changes. Execute Phase 0 fully: AST dependency analysis, provider audit, module inventory, baseline builds/tests, route inventory, risk register and migration documentation. Then implement an isolated synthetic Federation POC, evaluating Native Federation first and Webpack Module Federation as fallback. Produce actual audit files, working code, executed test evidence and ADR. Do not move business modules or perform mass refactoring. Stop at architecture approval gate. Do not merely describe work; execute it. Report blockers honestly.
```

## After approval — platform
```text
Read MASTER_PLAN.md, 02-Platform.md and the actual audit/ADR/status. Execute only approved phases 2–3. Extract essential shared runtime/config libraries and prepare Shell while preserving existing routes and behavior. Run identity, auth, HTTP and metadata regression tests. Record changes and rollback. Stop before pilot if any critical gate fails.
```

## Pilot and deployment
```text
Use approved dependency graph to select the pilot. Execute phases 4–5 using 02-Platform.md, 03-Delivery.md and 04-Testing.md. Keep legacy fallback. Demonstrate independent build, deployment, activation and rollback in authorized non-production environment. Do not deploy production or publish packages without approval. Report evidence and request wave approval.
```

## Each subsequent wave
```text
Read current STATUS, ADRs, risk register and test results. Execute only the next approved migration wave. Preserve all contracts, routes and UI. Test against baseline, update documentation and rollback instructions. Do not delete fallback or create remote repositories without approval. Stop at gate and report actual results.
```
