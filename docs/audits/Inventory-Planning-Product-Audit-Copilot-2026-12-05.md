# GMSOFT

## Inventory Planning — Product Audit

**Audit date:** 2026-12-05  
**Application:** Inventory Planning 2.0.0.0  
**Git revision:** `0e619d94ecba24dddf4f543b2b2465a5c0c49504` (`main`)  
**Audit type:** Read-only product, AL, ERP, AppSource, and market review  
**Verdict:** **HOLD pending verification and release gates**

> **Evidence labels used in this report**
>
> - **Verified:** directly observed in the working tree, an actual MCP response, or a cited primary source.
> - **Assessment:** an auditor’s interpretation of verified evidence.
> - **Unknown:** not established by the available source or by an unexecuted build/test.

## Table of contents

1. [Executive summary](#1-executive-summary)
2. [Application version and Git revision](#2-application-version-and-git-revision)
3. [Technical bugs and runtime errors](#3-technical-bugs-and-runtime-errors)
4. [Business logic errors](#4-business-logic-errors)
5. [ERP business best practices](#5-erp-business-best-practices)
6. [Missing functionality](#6-missing-functionality)
7. [Competitor comparison](#7-competitor-comparison)
8. [SAP, Oracle, and Dynamics 365 Finance and Supply Chain benchmarking](#8-sap-oracle-and-dynamics-365-finance-and-supply-chain-benchmarking)
9. [AppSource compliance](#9-appsource-compliance)
10. [Security, performance, and scalability](#10-security-performance-and-scalability)
11. [Weighted product rating out of 100](#11-weighted-product-rating-out-of-100)
12. [Prioritized improvement roadmap](#12-prioritized-improvement-roadmap)
13. [Recommendations to achieve a market-leading product](#13-recommendations-to-achieve-a-market-leading-product)
14. [Release readiness verdict](#14-release-readiness-verdict)
15. [Evidence and source citations](#15-evidence-and-source-citations)
16. [Complete source-code coverage ledger](#16-complete-source-code-coverage-ledger)
17. [MCP execution results](#17-mcp-execution-results)
18. [Audit limitations](#18-audit-limitations)

## 1. Executive summary

**Assessment:** Inventory Planning is a focused, native Business Central extension that combines safety-stock, reorder-point, EOQ, replenishment-policy advice, a planning worksheet, job-queue execution, and an opt-in dynamic planning provider. Its shared demand engine, explicit audit log, cache invalidation, item exclusions, warning text, and test suite structure are meaningful strengths for a free item-level planning tool.

**Release verdict: HOLD, not FAIL.** No critical defect was confirmed. Three medium-priority findings need attention:

1. The dynamic planning provider does not set `Maximum Inventory`, although Run All computes that value for `Maximum Qty.` items. Planning can therefore mix live reorder parameters with a stale order-up-to level.
2. A nonzero item service-level override below 50% is accepted, but the Z-score helper returns zero. The resulting zero buffer is described as evidence of perfectly stable demand and lead time, which is not necessarily true.
3. The README says Business Central v28 or later, but the app manifest requires platform/application 29.0 and runtime 18.0.

The README also explicitly marks the extension telemetry disclosure, screenshots, and Partner Center offer listing as outstanding. Treat those as release gates until verified complete.

The source tree was already dirty before this audit. It includes multiple modified AL and translation files, two deleted documentation files, and untracked demo/test assets. This report describes that **working tree**, not only the committed revision. No source, tests, configuration, or existing documentation were changed by the audit.

**Confidence:** medium. A workspace-aware AL analyzer scanned all 45 discovered AL files, but no compiler, automated tests, live BC sandbox, AppSource submission, or customer-facing usability study was performed. Manual inspection focused on the central calculation, provider, run-all, setup, permissions, and selected test paths; this is not a claim of complete manual line-by-line coverage.

## 2. Application version and Git revision

| Property | Verified value |
|---|---|
| Repository root | `C:\GMSOFT\OneDrive - Gmsoft\GMSOFT-ISV\10-AppSource-Live\Free\Inventory Planning\source` |
| Branch and base revision | `main`, `0e619d94ecba24dddf4f543b2b2465a5c0c49504` |
| App version | `2.0.0.0` |
| Platform / application | `29.0.0.0` / `29.0.0.0` |
| AL runtime | `18.0` |
| Runtime mapping | Microsoft Learn maps runtime 18.0 to Business Central 2026 release wave 2 / version 29.0 [R1] |
| Dependencies | None declared in the production app manifest |
| Object range | `73030575–73030604` |
| Supported locales | `en-US`, `en-GB`, `de-DE`, `el-GR`, `es-ES`, `fr-FR`, `it-IT` |
| Target stated in README | Cloud; README says BC v28 or later, inconsistent with the manifest |
| Worktree | Dirty before audit; current modified/deleted/untracked paths were preserved |

No `AGENTS.md` or `APP.md` was found in the repository. The `docs` directory and the two files named in the README’s repository-layout description are absent in the audited worktree; Git status records `docs/user-guide.md` and `docs/user-test-manual.md` as deleted. The manifest’s help URLs point to the external product documentation site.

## 3. Technical bugs and runtime errors

### Confirmed findings

**T1 — Runtime documentation mismatch (Medium; P1).** The manifest requires Business Central 29.0, while the README’s minimum version is v28. Microsoft’s runtime guidance confirms runtime 18.0 ships with BC 29.0 [R1]. A customer following the README on v28 will not meet the declared platform/application/runtime requirements. Correct the README and any related marketplace/help copy, or deliberately change the manifest after symbol and compiler validation.

### No confirmed compile-time or runtime error

**Unknown:** No AL compiler or BC environment was used. Therefore, the audit cannot assert successful compilation, AppSourceCop/CodeCop/UICop compliance, installation, event subscription binding, or runtime behavior. The MCP AL analysis is a source-pattern analyzer, not a compiler. It reported 45 files analyzed and 26 low-severity items; all reported items were advisory pattern observations, with no critical/high/medium item. Treat that result as a triage aid, not proof of correctness.

### Static technical observations

- The demand engine uses an item/posting-date key, filters ledger entries by item and history window, and uses `SetLoadFields` for the data it reads. It shares a five-minute per-item cache and documents cache invalidation inputs.
- Bulk paths commit every 100 items. Callers must understand that a later failure can occur after earlier batches have committed; this behavior is documented in the code.
- The app uses `Validate` before writes to planning fields in the main calculation path, and the worksheet applies through the logged calculation path rather than blindly copying preview values.
- AppSourceCop configuration contains the `GSO` mandatory affix and a baseline-cache path. No baseline/package validation was run. The configuration does not visibly specify `supportedCountries`; verify whether the current AppSourceCop configuration and target-country requirements require that property.
- The MCP analyzer’s generic SIFT-index suggestions are not accepted as performance findings: the demand engine performs per-day netting of selected ledger entry types, and no database workload or query plan was measured.

## 4. Business logic errors

### B1 — Dynamic provider omits `Maximum Inventory` (Medium; P1; high confidence)

**Evidence:** The subscriber fills `Safety Stock Quantity`, `Reorder Point`, and optionally `Reorder Quantity`, but not `Maximum Inventory` [R2]. Separately, Run All documents and writes `Maximum Inventory = reorder point + EOQ` for items on the `Maximum Qty.` policy [R3]. The provider tests set up fixed-reorder-quantity items and do not test a `Maximum Qty.` item [R4]. Microsoft’s planning guidance identifies Maximum Inventory as a planning parameter for the `Maximum Qty.` policy [R5].

**Scenario and impact:** With the opt-in dynamic provider enabled for a no-SKU item on `Maximum Qty.`, the temporary planning record can receive live safety stock/reorder point while retaining the item’s stored maximum. The resulting supply target is stale and can differ from the live calculation.

**Recommendation:** For applicable `Maximum Qty.` items, calculate and populate the temporary planning buffer’s maximum using the same EOQ and setup rules as Run All. Keep real SKU records authoritative and do not write dynamic values back to the item. Add an event-path test that asserts the temporary maximum is based on the live values and the stored item remains unchanged.

### B2 — Low service-level overrides silently yield zero (Medium; P1; high confidence)

**Evidence:** The [item field](../../app/src/TableExtensions/GSOItemExt.TableExt.al) allows `0–99.99`; zero is the default sentinel. The [setup default](../../app/src/Tables/GSOSetup.Table.al) has a minimum of 70. The [Z-score function](../../app/src/Codeunits/GSOMath.Codeunit.al) returns zero at or below 50%, and the [safety-stock explanation](../../app/src/Codeunits/GSOSafetyStock.Codeunit.al) reports “No buffer needed” because demand and lead time are perfectly stable whenever the calculated result is nonpositive.

**Assessment:** The inverse-normal quantile at 50% is zero. Below 50%, the true quantile is negative; clamping it to zero is a deliberate nonnegative-buffer policy, not the mathematical inverse-normal result. The defect is the mismatch between the accepted override range and the silent, misleading outcome. A variable-demand item configured with a 49% service level can receive zero safety stock and a false stability explanation.

**Recommendation:** Preserve `0` as “use setup default,” but validate that any nonzero override and explicit calculation input meet the supported minimum. Aligning with the setup’s 70% floor is the clearest policy; if levels from 50% through 69.99% are intentionally supported, document the boundary and return a specific no-buffer explanation. Test 49.99%, 50%, and the selected minimum.

### Other business logic and workflow assessment

- The documented safety-stock formula is `Z × sqrt(LT × σD² + D² × σLT²)`. Demand is derived from Item Ledger Entries, with same-day sales returns netted against sales and consumption optionally counted.
- The shared lead-time resolver prioritizes receipt history for purchased items, then item lead-time formula, then setup fallback. Safety stock and reorder point call the shared resolver.
- Reorder point is based on average daily demand × lead time plus safety stock, with a Maximum Inventory cap outside the specific Run All path that will rewrite the cap.
- Run All orchestrates policy advice, safety stock, EOQ, reorder point, and maximum-inventory handling. Tests in the source cover ordering, caps, worksheet proposals, and selected policy transitions, but were not executed.
- The policy advisor uses ADI/CV² classification. The README states that intermittent/lumpy-demand results include a caution about normal-approximation limits.
- No other confirmed formula or transaction-integrity error was established from the reviewed code. This is not equivalent to executed numerical or planning-engine verification.

## 5. ERP business best practices

### Strengths observed

- Separate user/admin permission sets; item updates rely on the user’s standard Business Central permissions.
- Exclusion and blocked-item checks across calculation and planning-provider paths.
- `Validate`-based updates, calculation logging, result codes, previous values, and `Applied` state for traceability.
- A planning worksheet with selected apply, and a note that standard planning uses SKU values rather than item-card values where SKUs exist.
- A retention-policy registration for calculation logs is described in the README.
- Cache invalidation checks cover work date, setup modification, item modification, and explicit clearing in relevant paths.
- Tests are organized around formulas, statistics, calculators, job queue, upgrades, permissions, pages, provider, and Run All.

### Gaps and controls to verify

- The calculation engine is item-level; location/variant demand is not independently computed. This is a disclosed scope choice, but users with SKU-specific policies need clear safeguards and onboarding.
- The dynamic provider skips existing SKU records by design. Verify on BC29 that the subscribed event still runs at the intended stage for all applicable planning entry paths and respects the tenant’s missing-SKU policy.
- Run All and bulk operations commit in batches; operational guidance should explain partial completion and recovery.
- The app’s own README marks extension telemetry disclosure as outstanding. Verify the linked privacy statement and Partner Center disclosure before release.
- Effective segregation of duties, error recovery after a failed batch, and multi-session cache behavior were not runtime-tested.

## 6. Missing functionality

These are scope and competitive observations, not automatically defects:

1. **Location/variant-specific calculations:** no distinct history, lead time, safety stock, or replenishment policy per SKU. This is explicitly called out as out of scope.
2. **Forecast-aware planning:** calculations are history-based; forecast, promotion, seasonality, and lifecycle changes are not part of the shared demand engine.
3. **Supplier-aware lead-time distribution:** receipt-history lead time is item-level, not a richer vendor/source-of-supply model.
4. **Dynamic Maximum Inventory:** omitted by the current planning-time provider; this is a confirmed gap for `Maximum Qty.` policies (B1).
5. **Inventory KPIs and redistribution:** no verified multi-site balancing, redistribution, or broad planner KPI dashboard.
6. **Market evidence:** public source evidence does not establish customer adoption, independently measured service-level performance, or head-to-head product outcomes.

Prioritize by declared target customer. A small distributor or manufacturer may value understandable native calculations more than enterprise forecasting breadth; do not add complexity without validated demand.

## 7. Competitor comparison

Evidence here is from public product/vendor pages and marketplace descriptions. These are marketing claims, not independently tested implementations.

| Product | Verified/vendor-described capabilities | Comparison to audited app | Unknowns / caveats |
|---|---|---|---|
| Inventory Planning | Native BC extension; statistical safety stock, reorder point, Wilson EOQ, ADI/CV² policy advice, log, warnings, worksheet and optional dynamic provider | Free and calculation-oriented, with explainability and a shared history engine | Customer outcomes and live BC29 behavior are unverified; calculations are item-level |
| Insight Works Item Planning Review | Vendor describes item/SKU usage review, configurable formulas, planning-field edits and confirmation before bulk update | Stronger review/edit workflow and formula configurability; audited app has statistical service-level calculations and logged explanations | Actual current pricing, implementation, independently measured outcomes and market share are unknown |
| EazyStock | AppSource/vendor pages claim forecasting, automated replenishment, supplier features, alerts/KPIs, multi-site and redistribution | Broader forecast/optimization service; different integration and licensing tradeoff from a native calculator | Forecast quality, pricing, deployment effort and customer outcomes are not independently verified |

Sources: [Insight Works product page](https://insight-works.com/apps/item-planning-review/), [EazyStock AppSource listing](https://appsource.microsoft.com/en-ie/product/saas/eazystock.eazystock-inventory-optimization).

## 8. SAP, Oracle, and Dynamics 365 Finance and Supply Chain benchmarking

This is process-level benchmarking, not a requirement for parity with enterprise suites.

| Suite | Verified documentation evidence | Comparison and relevance |
|---|---|---|
| SAP S/4HANA | SAP Help describes static safety stock, time-dependent safety stock, and safety-days-of-supply approaches [R10]. | More time-phased and policy-configurable than this app’s history-window static calculations. Relevant as an advanced-planning benchmark, not a minimum requirement for a focused BC extension. |
| Oracle Fusion Cloud SCM | Oracle documents inventory-optimization safety stock feeding supply/replenishment planning, static and time-phased policies, minimum/maximum quantities, reorder points, and EOQ-related sizing [R11]. | Stronger planning-horizon and policy integration. The audited app’s value proposition is simpler, explainable, item-level BC-native calculations. |
| Dynamics 365 Supply Chain Management | Microsoft documents safety-stock minimum replenishment and `Min/Max` coverage behavior [R12]. | Provides planning-engine controls within a broader suite. Compare only for analogous replenishment workflows, not feature parity across the full SCM product. |
| Business Central platform baseline | Microsoft documents planning parameters at item or SKU level, including reorder point, maximum inventory, safety stock, and order modifiers [R5]. | Directly relevant: the provider should not leave a stale `Maximum Inventory` when supporting a live `Maximum Qty.` workflow. Microsoft recommends SKUs for location-specific planning. |

## 9. AppSource compliance

### Verified configuration

- `AppSourceCop.json` sets mandatory affix `GSO`, app name/publisher, and a baseline package-cache path [R13].
- The app manifest declares a 30-ID range and supported locales, and enables the `TranslationFile` feature.
- The app manifest configures Application Insights. The connection-string value is intentionally not reproduced in this report.
- `resourceExposurePolicy` disables debugging and source download in the app manifest.
- AppSourceCop’s current Microsoft Learn rule reference describes affix, version/upgrade, translation, and configuration rules [R14].

### Unverified or outstanding

- No AppSourceCop, CodeCop, UICop, or compiler run was made. The README’s clean-compilation statement therefore remains unverified by this audit.
- No baseline compatibility check was performed against a released package; the configured cache path alone does not demonstrate that a usable baseline exists.
- `supportedCountries` is not visible in the AppSourceCop configuration. Validate against current analyzer and Partner Center requirements; do not treat hidden analyzer rules as automatically irrelevant.
- The manifest’s screenshots array is empty. The README separately lists screenshots, telemetry disclosure, and Partner Center offer listing as outstanding.
- Supported translations were not built or compared with all seven declared locales.
- The README version mismatch described in F3 affects customer expectations and listing accuracy.

**Release gate:** complete current compiler/analyzer validation and Partner Center/privacy review against the actual submission package.

## 10. Security, performance, and scalability

### Security and data handling

- Permission sets are explicit and divided between user and administrative access. The user set includes execution access to relevant app objects and read/insert permissions for logs/setup as described in source comments.
- Item writes use standard user permissions; no broad table wildcard was observed in the reviewed permission set.
- The app’s records/fields use customer-content/system metadata classifications in the inspected table definitions.
- The log stores calculation context and user ID; retention policy support is documented. Confirm the retention period and the privacy statement in the release environment.
- Telemetry is enabled/configured, and README says extension telemetry disclosure is pending. This is a release-compliance concern, not evidence of credential exposure.
- The AppSourceCop suppression for `AS0081` concerns `InternalsVisibleTo`; Microsoft warns it should not be used as a security boundary. Do not rely on friend-app visibility to enforce permissions.
- No dedicated security test or independent permission review was run. No critical security defect was confirmed by this static audit.

### Performance and scalability

- **Positive static evidence:** filtered Item Ledger Entry reads, selected field loading, per-item statistics caching, early eligibility checks, and periodic bulk commits.
- **Unmeasured risks:** a cold history scan still processes applicable ledger entries per item; worksheet previews and broad bulk runs may be expensive for large catalogs or ledger histories. No dataset-scale or telemetry performance measurement was available.
- The analyzer’s broad SIFT recommendation was not treated as an actionable finding: same-day netting and optional entry-type selection need workload-specific profiling before changing query strategy.
- Validate large catalogs, high-volume ILE history, job-queue duration, cache hit rates, and partial-batch recovery in a representative sandbox before making performance claims.

## 11. Weighted product rating out of 100

Ratings use the requested product rubric. The weights and category ratings below sum to 62 weighted points before accounting for unresolved evidence.

| Category | Weight | Rating / 5 | Weighted points | Basis |
|---|---:|---:|---:|---|
| Technical quality | 20 | 3.5 | 14.0 | Shared engine and caching; compiler not run |
| Business logic | 20 | 3.0 | 12.0 | Strong formula intent; B1 and B2 remain |
| ERP practices | 15 | 3.5 | 10.5 | Logs, permissions and explicit SKU boundary; operational behavior untested |
| Functional completeness | 10 | 3.0 | 6.0 | Useful calculator and worksheet scope; static/item-level limitations |
| Competitor positioning | 10 | 2.5 | 5.0 | Explainability/native positioning; less breadth than direct competitors |
| Tier-1 ERP benchmarking | 10 | 2.5 | 5.0 | Product does not offer time-phased/enterprise planning scope |
| UX | 5 | 3.5 | 3.5 | Notes, warnings and worksheet; no user study |
| AppSource readiness | 5 | 2.5 | 2.5 | Affix/range configured; listing and validation outstanding |
| Security/enterprise readiness | 5 | 3.5 | 3.5 | Scoped design; telemetry disclosure and runtime controls unverified |
| **Observed weighted total** | **100** |  | **62.0** | **Provisional evidence-based assessment** |

**Uncertainty bounds:** Approximately 80% of rubric evidence was treated as assessable from source, MCP analysis, and public documentation. The remaining 20%—including compilation/tests, live BC29 behavior, user validation, and final release evidence—is bounded at 0/5 for the lower score and 5/5 for the upper score. Assigning the midpoint to unknown criteria gives **60/100**, with a broad **50–70** range. The score is not a release authorization or market-rank claim.

## 12. Prioritized improvement roadmap

Effort estimates are engineering estimates, not measured commitments.

| Priority | Improvement | Affected objects / dependencies | Estimate | Acceptance criteria |
|---|---|---|---:|---|
| P1 | Supply live Maximum Inventory for supported `Maximum Qty.` dynamic planning | `GSO Planning Provider`, provider tests; verify BC29 event buffer | 1–3 days | No-SKU `Maximum Qty.` test proves planning buffer maximum follows live ROP/EOQ rules; real SKU remains unchanged; item record is not written |
| P1 | Validate nonzero service levels and correct zero-buffer explanation | `GSO Item Ext`, `GSO Math`, `GSO Safety Stock`, tests, translations | 0.5–1.5 days | Unsupported nonzero values are rejected or handled explicitly; 0 sentinel still uses setup; boundary tests verify result and log explanation |
| P1 | Correct the stated minimum BC version | README and external help/listing copy | 0.25–0.5 day | Every customer-facing requirement agrees with platform/application 29.0 and runtime 18.0 |
| P1 | Complete telemetry disclosure and AppSource listing artifacts | Privacy statement, Partner Center offer, screenshots; legal/partner review | 1–3 days plus review | Extension telemetry description is published and linked; screenshots/listing materials are approved |
| P1 | Run release validation on isolated BC29 target | App, demo, test manifests; analyzer baseline packages and BC29 sandbox | 1–3 days plus environment | Compiler and applicable CodeCop/AppSourceCop/UICop diagnostics recorded; all test apps compile and authorized tests pass; no production environment used |
| P2 | Decide whether to support SKU-level calculation | Demand engine/calculators/provider; product requirements and SKU policy | 5–10 days for scoped design/prototype | Approved behavior for item/variant/location histories, real SKU overrides, missing-SKU policy, and consistent worksheet/bulk/provider results |
| P2 | Validate performance on representative ledger sizes | Demand statistics, worksheet, job queue, telemetry | 2–5 days | Recorded duration/memory/cache evidence at agreed item and ILE volumes; query changes justified by measurement |
| P2 | Reconcile deleted local docs and README layout | README and documentation set | 0.5–1 day | Repository layout accurately reflects files; public links and manual acceptance guidance resolve |

## 13. Recommendations to achieve a market-leading product

1. **Close correctness and trust gaps first.** Make the planning-time `Maximum Qty.` path consistent with Run All; eliminate silent service-level surprises; maintain meaningful calculation explanations.
2. **Own the native-BC explainability niche.** Show source history window, demand definition, lead-time source, variability, selected service target, and reason for each proposed value in a planner-friendly drill-down.
3. **Make location scope an explicit product decision.** Either build SKU/location-specific calculations with deliberate override behavior, or keep the item-level boundary prominent in setup, worksheet, listing, and dynamic-provider guidance.
4. **Add forecasting only with evidence.** Consider seasonality, trend, lifecycle, promotion, forecast inputs, and supplier constraints as separately validated capabilities; do not overstate the current historical method as a forecast.
5. **Measure outcomes.** Provide opt-in, privacy-disclosed KPIs such as stockout frequency, inventory investment, service-level attainment, and parameter drift only where the underlying data and calculation method support them.
6. **Protect operational trust.** Document batch commits, resumption, retention, failure logs, and the distinction between stored values, temporary dynamic parameters, and SKU-owned values.
7. **Differentiate on low complexity and cost.** Against external optimization services, emphasize native data ownership, transparent calculations, explainable warnings, and controlled apply—not unverified claims of superior forecast accuracy.

## 14. Release readiness verdict

### Verdict: **HOLD pending verification**

There is no confirmed P0 critical defect. Do not treat the current audit as a passing release certification.

Release gates:

- Resolve or explicitly accept B1 for `Maximum Qty.` items.
- Resolve B2, including the user-facing result/log semantics.
- Correct the v28/v29 requirement mismatch.
- Verify extension telemetry disclosure and complete the listed marketplace materials.
- Compile and run applicable analyzers/tests on an isolated BC29 environment with the correct baseline packages.
- Reconcile the deleted docs and README’s repository layout before merging.

After these gates, re-evaluate the release against the actual candidate commit and execution results.

## 15. Evidence and source citations

### Local source evidence

- [Production manifest](../../app/app.json) — app version, platform, application, runtime, dependencies, locale list, ID range, exposure settings.
- [AppSourceCop configuration](../../app/AppSourceCop.json) and [ruleset](../../app/app.ruleset.json) — affix, baseline path, and suppressions.
- [Demand statistics engine](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al) — demand netting, daily statistics, lead time, caches.
- [Math helper](../../app/src/Codeunits/GSOMath.Codeunit.al) — inverse-normal conversion and `<=50%` behavior.
- [Safety stock calculator](../../app/src/Codeunits/GSOSafetyStock.Codeunit.al) — service resolution, formula, result message and apply/log path.
- [Item extension](../../app/src/TableExtensions/GSOItemExt.TableExt.al) and [setup table](../../app/src/Tables/GSOSetup.Table.al) — override range and setup minimum.
- [Planning provider](../../app/src/Codeunits/GSOPlanningProvider.Codeunit.al), [Run All](../../app/src/Codeunits/GSORunAll.Codeunit.al), and [provider tests](../../test/src/GSOPlanningProviderTests.Codeunit.al) — dynamic values, maximum-inventory behavior, and test coverage.
- [README](../../README.md) — product claims, minimum version, submission checklist and repository layout.

### Official platform documentation

- **[R1]** Microsoft Learn, [Choose an AL Runtime Version for Business Central](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-choosing-runtime) — runtime 18.0 maps to BC 29.0.
- **[R5]** Microsoft Learn, [Design details: Planning parameters](https://learn.microsoft.com/dynamics365/business-central/design-details-planning-parameters) — item/SKU planning parameters, including Maximum Inventory and Safety Stock Quantity.
- **[R12]** Microsoft Learn, [Safety stock fulfillment for items — Supply Chain Management](https://learn.microsoft.com/en-us/dynamics365/supply-chain/master-planning/safety-stock-replenishment).
- **[R14]** Microsoft Learn, [AppSourceCop analyzer](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop).

### Competitor and Tier-1 references

- **[R6]** [Insight Works Item Planning Review](https://insight-works.com/apps/item-planning-review/) — vendor description of item/SKU review, configurable formulas, and bulk update workflow.
- **[R7]** [EazyStock on Microsoft AppSource](https://appsource.microsoft.com/en-ie/product/saas/eazystock.eazystock-inventory-optimization) — vendor claims for forecasting, optimization, supplier and multi-site capabilities.
- **[R10]** SAP Help Portal, [Safety Stock Methods](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/fe39e10a9a864a8f8dc9537704f0fa13/c6f52b36785c42e2a3296e94d15fd753.html) — static and time-dependent safety stock/days-of-supply approaches.
- **[R11]** Oracle, [Static Policies or Time-Phased Policies in Oracle Replenishment Planning](https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26c/faurp/static-policies-or-time-phased-policies-in-oracle-replenishment-planning.html).
- **[R11a]** Oracle, [Use Safety Stock from an Inventory Optimization Plan in Replenishment Planning](https://docs.oracle.com/en/cloud/saas/readiness/scm/26c/demand26c/26C-demand-wn-f45792.htm).
- **[R5a]** Microsoft Learn, [Setup best practices: Planning parameters](https://learn.microsoft.com/dynamics365/business-central/setup-best-practices-planning-parameters) — recommends SKU setup for location-specific planning.

References are public documentation and vendor descriptions accessed for this audit. Vendor feature descriptions are not independent implementation or outcome verification.

## 16. Complete source-code coverage ledger

The repository scan found 45 AL source files: 28 app, 5 demo, and 12 test files. The BC Code Intelligence comprehensive analysis reported all 45 scanned. This ledger records the inventory and test mapping, **not complete manual coverage**. `MCP scan` means the analyzer processed the file; `manual focus` means the file/object was among the areas read in detail for this audit, not a claim that every statement or range was independently reviewed.

### App project (28 files)

| AL file / object | Coverage status | Test mapping / notes |
|---|---|---|
| [GSODemandStatistics.Codeunit.al](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al) | MCP scan; manual focus | `GSODemandStatsTests`; demand/lead-time paths |
| [GSOEOQ.Codeunit.al](../../app/src/Codeunits/GSOEOQ.Codeunit.al) | MCP scan | `GSOEOQTests`, calculator and Run All tests |
| [GSOInstall.Codeunit.al](../../app/src/Codeunits/GSOInstall.Codeunit.al) | MCP scan | `GSOLifecycleTests` |
| [GSOJobQueue.Codeunit.al](../../app/src/Codeunits/GSOJobQueue.Codeunit.al) | MCP scan | `GSOLifecycleTests` |
| [GSOMath.Codeunit.al](../../app/src/Codeunits/GSOMath.Codeunit.al) | MCP scan; manual focus | `GSOMathTests`; service-level boundary |
| [GSOPlanningProvider.Codeunit.al](../../app/src/Codeunits/GSOPlanningProvider.Codeunit.al) | MCP scan; manual focus | `GSOPlanningProviderTests`; B1 |
| [GSOPolicyAdvisor.Codeunit.al](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al) | MCP scan | `GSOPolicyAdvisorTests`, Run All tests |
| [GSOReorderPoint.Codeunit.al](../../app/src/Codeunits/GSOReorderPoint.Codeunit.al) | MCP scan | `GSOSafetyStockROPTests`, calculator and Run All tests |
| [GSORunAll.Codeunit.al](../../app/src/Codeunits/GSORunAll.Codeunit.al) | MCP scan; manual focus | `GSORunAllTests`; B1 comparison |
| [GSOSafetyStock.Codeunit.al](../../app/src/Codeunits/GSOSafetyStock.Codeunit.al) | MCP scan; manual focus | `GSOSafetyStockROPTests`, `GSOCalculatorTests`; B2 |
| [GSOTelemetry.Codeunit.al](../../app/src/Codeunits/GSOTelemetry.Codeunit.al) | MCP scan | No dedicated telemetry test identified in inspected mapping |
| [GSOUpgrade.Codeunit.al](../../app/src/Codeunits/GSOUpgrade.Codeunit.al) | MCP scan | `GSOLifecycleTests` |
| [GSOCalculationType.Enum.al](../../app/src/Enums/GSOCalculationType.Enum.al) | MCP scan | Log/calculator test suites |
| [GSOCostSource.Enum.al](../../app/src/Enums/GSOCostSource.Enum.al) | MCP scan | `GSOEOQTests`, calculator tests |
| [GSOEOQWriteTarget.Enum.al](../../app/src/Enums/GSOEOQWriteTarget.Enum.al) | MCP scan | `GSOEOQTests`, provider tests |
| [GSOPolicyRecommendation.Enum.al](../../app/src/Enums/GSOPolicyRecommendation.Enum.al) | MCP scan | `GSOPolicyAdvisorTests`, Run All tests |
| [GSOResultCode.Enum.al](../../app/src/Enums/GSOResultCode.Enum.al) | MCP scan | Calculator and provider tests |
| [GSOItemCardExt.PageExt.al](../../app/src/PageExtensions/GSOItemCardExt.PageExt.al) | MCP scan | `GSOPageTests` |
| [GSOItemListExt.PageExt.al](../../app/src/PageExtensions/GSOItemListExt.PageExt.al) | MCP scan | `GSOPageTests`, calculator/bulk tests |
| [GSOCalculationLog.Page.al](../../app/src/Pages/GSOCalculationLog.Page.al) | MCP scan | `GSOPageTests` |
| [GSOPlanningWorksheet.Page.al](../../app/src/Pages/GSOPlanningWorksheet.Page.al) | MCP scan | `GSOPageTests`, `GSORunAllTests` |
| [GSOSetup.Page.al](../../app/src/Pages/GSOSetup.Page.al) | MCP scan | `GSOPageTests`, `GSOLifecycleTests` |
| [GSO.PermissionSet.al](../../app/src/PermissionSets/GSO.PermissionSet.al) | MCP scan | `GSOPermissionTests`, lifecycle tests |
| [GSOUser.PermissionSet.al](../../app/src/PermissionSets/GSOUser.PermissionSet.al) | MCP scan | `GSOPermissionTests`, lifecycle tests |
| [GSOItemExt.TableExt.al](../../app/src/TableExtensions/GSOItemExt.TableExt.al) | MCP scan; manual focus | `GSOPageTests`, calculator/provider tests; B2 |
| [GSOCalculationLog.Table.al](../../app/src/Tables/GSOCalculationLog.Table.al) | MCP scan | Calculator, provider, page and lifecycle tests |
| [GSOPlanningProposal.Table.al](../../app/src/Tables/GSOPlanningProposal.Table.al) | MCP scan | `GSORunAllTests`, worksheet/page tests |
| [GSOSetup.Table.al](../../app/src/Tables/GSOSetup.Table.al) | MCP scan; manual focus | `GSOLifecycleTests`, calculator tests |

### Demo project (5 files)

| AL file / object | Coverage status | Test mapping / notes |
|---|---|---|
| [GSODemo.PermissionSet.al](../../demo/src/GSODemo.PermissionSet.al) | MCP scan | No direct demo-specific test identified |
| [GSODemoData.Codeunit.al](../../demo/src/GSODemoData.Codeunit.al) | MCP scan | No direct demo-specific test identified |
| [GSODemoSetupExt.PageExt.al](../../demo/src/GSODemoSetupExt.PageExt.al) | MCP scan | No direct demo-specific test identified |
| [GSOTestData.Codeunit.al](../../demo/src/GSOTestData.Codeunit.al) | MCP scan; untracked in audited tree | No direct demo-specific test identified |
| [GSOTestHistoryProfile.Enum.al](../../demo/src/GSOTestHistoryProfile.Enum.al) | MCP scan; untracked in audited tree | No direct demo-specific test identified |

### Test project (12 files)

| AL file / object | Coverage status | Test mapping / notes |
|---|---|---|
| [GSOCalculatorTests.Codeunit.al](../../test/src/GSOCalculatorTests.Codeunit.al) | MCP scan; selected ranges read | Calculator/eligibility and output tests; not executed |
| [GSODemandStatsTests.Codeunit.al](../../test/src/GSODemandStatsTests.Codeunit.al) | MCP scan | Demand statistics; not executed |
| [GSOEOQTests.Codeunit.al](../../test/src/GSOEOQTests.Codeunit.al) | MCP scan | EOQ; not executed |
| [GSOLifecycleTests.Codeunit.al](../../test/src/GSOLifecycleTests.Codeunit.al) | MCP scan; selected ranges read | Install, upgrade, job queue and permission lifecycle; not executed |
| [GSOMathTests.Codeunit.al](../../test/src/GSOMathTests.Codeunit.al) | MCP scan; manual focus | Math/Z-score tests; lacks item-override <50% case; not executed |
| [GSOPageTests.Codeunit.al](../../test/src/GSOPageTests.Codeunit.al) | MCP scan | Page/setup tests; not executed |
| [GSOPermissionTests.Codeunit.al](../../test/src/GSOPermissionTests.Codeunit.al) | MCP scan | Permission behavior; not executed |
| [GSOPlanningProviderTests.Codeunit.al](../../test/src/GSOPlanningProviderTests.Codeunit.al) | MCP scan; manual focus | Provider tests; no `Maximum Qty.` dynamic max case; not executed |
| [GSOPolicyAdvisorTests.Codeunit.al](../../test/src/GSOPolicyAdvisorTests.Codeunit.al) | MCP scan | Policy classification tests; not executed |
| [GSORunAllTests.Codeunit.al](../../test/src/GSORunAllTests.Codeunit.al) | MCP scan; selected ranges read | Run All, maximum-inventory and worksheet scenarios; not executed |
| [GSOSafetyStockROPTests.Codeunit.al](../../test/src/GSOSafetyStockROPTests.Codeunit.al) | MCP scan; selected ranges read | Safety stock/ROP and service-level precedence; not executed |
| [GSOTestLibrary.Codeunit.al](../../test/src/GSOTestLibrary.Codeunit.al) | MCP scan | Shared fixtures and helpers; not executed |

**Coverage totals:** 45/45 analyzer-scanned; 28 app, 5 demo, 12 test. `test/.coverage/coverage.json` was present but its mostly zero status entries were treated as non-authoritative. No tests were run. No generated/vendor AL source was identified in the scan.

## 17. MCP execution results

| MCP | Actual calls and outcome |
|---|---|
| Microsoft Learn | Documentation search and fetch calls succeeded for AppSourceCop rules and AL runtime guidance. Planning-parameter search returned official BC documentation. One attempted direct fetch using an incorrect/unsupported URL failed; search results were used instead. |
| BC Code Intelligence | `set_workspace_info` succeeded for the current repository; `get_workspace_info` confirmed it. The filtered specialist query returned no matches; unfiltered specialist listing succeeded. Best-practices knowledge search returned generic results. Comprehensive AL analysis reported 45 files scanned and 26 low-severity advisory items, with no higher-severity items. This tool is not an AL compiler. |
| GitHub MCP | `get_me` succeeded and confirmed authenticated access; repository metadata search succeeded for `grigoriosmavrogeorgis/bc-inventory-planning`. A read-only code search found the `OnAtSKUOnAfterCopyFromItem` event in the Microsoft BCApps source. No GitHub write action was used. |

No credentials or connection-string values are included in this report. Workspace initialization was the only permitted stateful MCP setup action. No workflow/content-creation or repository-writing MCP operation was invoked.

## 18. Audit limitations

1. **No build or tests:** no authorization was provided to run them under the audit workflow. Compilation, analyzer diagnostics, test results, and runtime compatibility remain unknown.
2. **No production activity:** no production tenant, posting, installation, or publishing action was performed.
3. **Working tree vs commit:** the checkout was already dirty. Several findings concern the current working tree and may not exist in the base commit; changes were not attributed to this audit.
4. **Manual coverage:** the 45-file inventory and analyzer scan are verified, but a full human line-by-line read of all 45 files is not claimed.
5. **Business behavior:** formulas and code paths were statically reasoned; numerical scenarios and the BC planning engine were not executed.
6. **Market evidence:** competitor and Tier-1 comparisons rely on public official/vendor documentation. Marketing claims, pricing, customer outcomes, and comparative performance are not independently verified.
7. **AppSource evidence:** Partner Center submission, current listing materials, privacy/legal approval, package baseline availability, and all locale translations were not independently validated.
8. **Security/performance:** no dedicated security assessment, permission impersonation, load test, or telemetry analysis was performed.

---

**End of audit.** This report is an evidence-based static product review, not a certification, legal opinion, or substitute for BC29 compilation, test execution, AppSource validation, or customer acceptance testing.
