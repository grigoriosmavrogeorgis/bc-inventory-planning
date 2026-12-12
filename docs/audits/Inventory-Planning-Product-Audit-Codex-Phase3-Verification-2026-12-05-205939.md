**GMSOFT**

# Inventory Planning

**Phase 3 independent source verification**

Business Central AL extension 2.0.0.0. GMSOFT product auditor v1.1. Verified 2026-12-05 at 20:59:39 GMT (Europe/London).

**Release blocked.** 29 consolidated work items verified. 45/45 AL fingerprints matched. 236 tests identified. Provisional score 50.88/100.

## Contents

1. [Decision and release gates](#1-decision-and-release-gates)
2. [Validated implementation roadmap](#2-validated-implementation-roadmap)
3. [Source verification register](#3-source-verification-register)
4. [Benchmark and provisional score](#4-benchmark-and-provisional-score)
5. [Coverage and evidence](#5-coverage-and-evidence)
6. [Repository integrity and delivery](#6-repository-integrity-and-delivery)

## 1. Decision and release gates

**Release verdict: BLOCKED.** M01 confirms a bulk authorization defect. An Item List user can approve a scope whose eligibility filters are later overwritten. M04 and M05 confirm risks to effective native planning values and protection of make-to-order items. Source-level findings also support safeguards for demo posting, planning calculation integrity and deployment continuity.

The verification resolves all 29 master items as **22 confirmed source observations, two conditional risks, four business policy decisions and one evidence task**. Confirmed observations include configuration and documentation gaps. Microsoft Base Application source corroborates platform behavior at the cached BC29 build. Tenant entitlements, requisition-line results, deployment and load measurements still require a controlled BC29 sandbox.

| Gate | Decision | Evidence required to close |
| --- | --- | --- |
| A Bulk authorization | FAIL | M01 exact approval scope and M10 checkpoint/retry verification. |
| B Native BC safety | HOLD | M02 and M14 effective role matrix, optional subscribers and shared job failure handling. |
| C Planning accuracy | FAIL | M04-M05, M07-M09 and M15-M17 parameter coherence, eligibility, receipts and persisted values. |
| D Upgrade and AppSource | HOLD | M06, M19-M21 supported identity, data reconciliation, privacy and signed country validation. |
| E Compile, tests and scale | HOLD | M26-M27 pinned build and test results, native UI and posted transactions, and representative workload data. |
| Demo distribution | FAIL if demo ships without controls | M03 codeunit denial before writes, separate package evidence and partial-fixture recovery. |

### Product scope and workflow

Inventory Planning 2.0.0.0 by GMSOFT Limited is a free, item-level extension for Business Central Online. The production manifest targets application/platform 29.0.0.0 and AL runtime 18.0 with no declared third-party dependency. Production AL IDs occupy 73030575-73030596 within 73030575-73030604. Demo and test apps separately depend on the production identity 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5. The test project also requires Microsoft test-library packages. Its manifest declares platform 1.0.0.0, application 29.0.0.0 and runtime 18.0. Seven locale entries include en-US and six translated targets. The target Marketplace country list remains open.

Install initializes company setup and registers manual setup and retention. The statistics engine reads dated item-ledger demand and purchase receipts, with item/date-formula and company fallbacks for lead time. Four calculators feed Item Card, Item List, Run All, temporary Planning Worksheet and Job Queue actions. The optional Planning Provider injects item-level numbers through a native BC fallback event. Writes use standard Item validation. Calculation logs and publisher telemetry support operations. Purchasing, manufacturing and assembly appear in the inputs. Real SKU data takes precedence in native planning.

## 2. Validated implementation roadmap

The master priority levels remain in force. Each M item in section 3 specifies its affected source, recommended change, effort, dependencies and acceptance. Estimates are engineering days for an authorized implementation and overlap across shared changes.

| Priority | Implementation order and exit criteria |
| --- | --- |
| P0 Critical | Freeze approval scope (M01), prove native permission fallback (M02) and guard demo posting (M03). Apply shared MTO rules (M05) before validating coherent native supply (M04). Capture the corresponding role, scope, posting and planning tests immediately. |
| P1 Essential | Open the identity and supported-runtime decisions (M06, M20) early. Agree receipt/demand policies (M07, M11-M13), then stabilize retained inputs, state validation and constraints (M08-M09, M15-M18, M23). Define batch recovery and schedule identity (M10, M22) with least privilege, telemetry and upgrade defaults (M14, M19, M21). Release requires migration, signed package and target-country evidence. |
| P2 Competitive | After gate-critical regression fixtures are in place, improve worksheet accuracy and structured auditability (M24-M25), profile scale (M26) and finish the native UI, permission and coverage evidence (M27). Resolve zero-buffer policy and navigation (M28-M29). |
| P3 Differentiation | Pilot editable, reconfirmable proposals and structured exception filters in the worksheet and log. Evaluate ABC service levels, validated vendor/category EOQ costs and documented IntegrationEvent contracts for partners. |
| P4 Innovation | Pilot calendar-aware forecast blending and intermittent-demand backtests. Consider a separately scoped commercial SKU bridge after evidence and a commercial decision. |

### P3 Worksheet review and partner extensibility

**Effort and dependency.** 5-12 engineering days for a medium/high-complexity pilot after P0-P2 decision and log semantics are stable. Use GSO Planning Worksheet, GSO Planning Proposal, GSO Calculation Log, GSO Setup, Demand Statistics, EOQ and the provider integration boundary. Preserve user-entered proposals with explicit approvals and show the before/after state. Define ABC default precedence and the supported vendor/category cost inputs. Publish only stable event contracts with subscriber tests.

**Acceptance.** In a pilot company, verify a planner can filter exceptions and approve a revised proposal with a reproducible audit record. Verify service-level and cost precedence and run a partner extension test with and without a subscriber. Use validated least-privilege and failure handling from the earlier phases.

### P4 Forecasting and optional SKU bridge

**Effort and dependency.** 10-20 engineering days for a high-complexity pilot after demand exposure and receipt definitions are approved, P0-P2 controls are proven and representative history is available. Use Demand Statistics, Policy Advisor, provider and a separately versioned integration boundary for any commercial SKU work. Compare calendar-aware, forecast-blended and intermittent methods to the current baseline.

**Acceptance.** Use held-out periods and approved inventory service/stock criteria. Compare bias, replenishment exceptions and service outcomes against the current method on stocked and intermittent categories. Prove opt-in behavior, real SKU precedence and rollback before broadening scope.

## 3. Source verification register

Short AL references resolve to full paths in the coverage ledger. Cached Base citations refer to Microsoft Base Application 29.0.54011.56136. Master provenance codes refer to the verified inputs in section 5. Acceptance cases specify future evidence.

### P0 Critical controls

#### M01 Bulk scope can exceed the confirmed Item List view

**Confirmed | Critical | P0.** Confidence high. Master provenance D F01; C F-08; A F-007.

The page counts the caller view before confirmation. `GetScope` restores the list filters when the selection count is at most one. All five bulk methods then use `SetRange` on Type, Blocked and exclusion in the copied record's active group. In group 0 a filter such as Blocked = Yes is replaced by Blocked = No. With other filters permissive, the count can describe blocked items while the approved run writes unblocked items. Marks still bound a genuine marked subset. Advise calls apply without its own confirmation when auto-update permits a write.

**Source evidence.** `GSOItemListExt.PageExt.al:39-55,65-78,100-106`; `GSORunAll.Codeunit.al:190-219,244-254`; `GSOSafetyStock.Codeunit.al:185-217`; `GSOReorderPoint.Codeunit.al:234-266`; `GSOEOQ.Codeunit.al:212-244`; `GSOPolicyAdvisor.Codeunit.al:163-195`. [BC selection semantics](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-setselectionfilter-method), [BC filter replacement](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-setcurrentkey-setrange-setfilter-getrangemin-and-getrangemax-methods), [BC filter groups](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-filtergroup-method).

**Existing coverage.** Page tests at 183-243 check a No. filter and cancellation. Run All tests at 309-385 cover marks and exclusion with a No. filter. The group-0 collision and changes across a commit are uncovered.

**Implementation.** Intersect eligibility with the original filters and marks, materialize eligible Item identities before consent and recheck eligibility at execution. Apply the same scope contract to the advisor, standalone batches and proposal building. Require explicit scope confirmation for interactive policy writes. Protect planner consent and restrict Item and log writes to approved records. Effort 2-4 days. Dependencies. No prerequisite. Share the result with M10 and M24.

**Acceptance.** With filters on Type, Blocked and Exclude, test single cursor, explicit multi-selection, all visible rows, cancel and >100 rows. Assert count equals frozen identities and that no log or Item write targets another identity. Move an item out of eligibility after consent and assert skip.

#### M02 Optional subscribers can interrupt standard Business Central flows

**Conditional risk | Critical risk | P0.** Confidence high for the permission path, tenant-role result pending. Master provenance C F-01; D F03; A F-001.

The real-SKU fast path is in Base App. A missing SKU reaches an automatic subscriber with both skip flags false. The runtime can raise on subscriber execute permission before the feature check. Inside the subscriber the SKU lookup and creating `GetSetup` also precede the enabled branch. Object Permissions cannot provide a wholly absent caller grant. The install and telemetry subscribers use the same skip flags. The shared job error event precedes native finalization and commit, including for unrelated jobs.

**Source evidence.** `GSOPlanningProvider.Codeunit.al:41-45,59-77,85-98,250-269`; `GSOSetup.Table.al:183-190`; `GSOUser.PermissionSet.al:16-34`; `GSOInstall.Codeunit.al:41-60`; `GSOUpgrade.Codeunit.al:92-108`; `GSOTelemetry.Codeunit.al:133-150`. Cached Base `PlanningGetParameters.Codeunit.al:35-45` and `JobQueueErrorHandler.Codeunit.al:48-63`. [BC subscriber permissions](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-eventsubscriber-attribute), [BC object permissions](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-permissions-property).

**Existing coverage.** Permission tests at 33-78 assign D365 BUS FULL ACCESS plus GSO - User, then call the provider directly. Provider AtSKU tests disable test permissions. Native-only effective entitlements remain open.

**Implementation.** Make optional subscriptions permission-safe, read setup without initialization on native paths, and authorize only required objects and table access for opted-in users. Apply the same review to Manual Setup, retention, company tag callbacks and Job Queue error handling. Keep core planning, setup and job error handling usable by standard roles. Effort 2-4 days. Dependencies. BC29 native-role sandbox and permission matrix. Pair with M14; carry the native tests into M27.

**Acceptance.** Run native planning and reservation paths that reach AtSKU with no real SKU, feature off/on and setup present/absent. Repeat for native-only, planner, maintenance and scheduler roles. Check no permission fault, normal native fallback, eligible opted-in values, and unimpeded unrelated job finalization.

#### M03 Demo code can post when deployed in a live company

**Confirmed | High | P0.** Confidence high for the code path, deployment state unverified. Master provenance D F08.

Both public fixture entry points accept the current company, and the page displays a warning and confirmation without enforcing an environment boundary. A caller with the demo app and normal posting rights can create item ledger history, purchase receipts, locations and SKUs. Earlier fixtures commit. `T-RCPT` runs standard purchase posting and the existence check alone can hide an interrupted fixture if part of it persisted. Separate app manifests show that demo has its own package and depends on production.

**Source evidence.** `demo/app.json:2-11`; `GSODemoSetupExt.PageExt.al:15-58`; `GSODemo.PermissionSet.al:7-12`; `GSODemoData.Codeunit.al:30-44,62-92,109-146`; `GSOTestData.Codeunit.al:34-53,174-187,209-225,265-278,368-410`.

**Existing coverage.** Demo source contains deterministic fixture builders. The app tests do not exercise denial before the first demo or fixture write.

**Implementation.** Guard both codeunit entry points with an eligible sandbox and approved disposable-company check before writes, verify demo separation in the actual release package, and make partial fixture state detectable and safe to resume. Prevent test posting and partial fixtures in operational companies. Effort 1-3 days. Dependencies. Demo release owner and environment/company eligibility decision.

**Acceptance.** Invoke both entry points in a disallowed environment through the UI and directly and assert zero Item, document, journal, ILE, location or SKU writes. Interrupt the receipt sequence in a disposable company and verify diagnosis or safe continuation with no duplicate posts.

#### M04 Dynamic supply can produce effective values that differ from its log

**Confirmed | High | P0.** Confidence high for al and cached bc29 normalization. Master provenance A F-004; D F07; C F-07; P B1.

The provider injects SS/ROP/RQ into the Item fallback buffer, never Maximum Inventory. With Maximum Qty., ROP supplied as 50 and SS as 80 against stored max 50, Base raises ROP to 80 and zeroes the max. Base can also clear the three supplied values in its Lot-for-Lot missing-SKU path. The log is written before that normalization and only on a fresh item computation. With no real SKU, cache and stats are item-level, so different variant/location requests can receive the same values. Existing SKU precedence is confirmed.

**Source evidence.** `GSOPlanningProvider.Codeunit.al:59-77,85-130,209-236,250-269`; `GSORunAll.Codeunit.al:70-77,98-120`; `GSOReorderPoint.Codeunit.al:199-210`. Cached Base `PlanningGetParameters.Codeunit.al:39-91,138-208,221-286,354-365`; `StockkeepingUnit.Table.al:912-916`. [BC planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters), [BC missing-SKU policies](https://learn.microsoft.com/en-us/dynamics365/business-central/production-about-planning-functionality#other-important-planning-fields).

**Existing coverage.** Provider tests at 43-153 exercise AtSKU on an item fallback and a real SKU and test Order Multiple targeting. They do not assert a real requisition line or the final Maximum Qty./missing-SKU parameter pair.

**Implementation.** Define supported item/location/variant calls, fall back to native values outside them and supply a policy-coherent set for supported calls. Capture or label pre-normalization and effective inputs distinctly. Define whether persistent write switches apply to dynamic supply, which is an independent feature. Keep native planning parameters coherent and preserve real SKU settings. Effort 3-6 days. Dependencies. M02 safe event path, M05 eligibility and M16 policy-aware caps. Revalidate after M07 and M18.

**Acceptance.** In BC29 run MRP/requisition paths for Fixed, Maximum Qty. with too-low max, Lot-for-Lot and location missing-SKU policies. Exercise multiple locations/variants, blank dimensions and a real SKU. Reconcile the final parameters and order proposal with the log and verify the real SKU is unchanged.

#### M05 EOQ bypasses Skip Make-to-Order

**Confirmed | High | P0.** Confidence high. Master provenance D F06; A F-003.

EOQ eligibility handles Type, Blocked and exclusion and has no MTO branch. The shared predicate recognizes both Make-to-Order manufacturing and Order reordering. Safety Stock, Reorder Point, advisor and provider use the predicate. EOQ can still write either configured target and can cause a worksheet line to be preselected. The provider itself guards before EOQ.

**Source evidence.** `GSOEOQ.Codeunit.al:63-112,119-141,324-340`; `GSODemandStatistics.Codeunit.al:242-254`; `GSORunAll.Codeunit.al:62-76,271-286`; `GSOItemCardExt.PageExt.al:98-118`; `GSOJobQueue.Codeunit.al:35-45`; `GSOPlanningProvider.Codeunit.al:209-219`.

**Existing coverage.** Demand Stats tests at 285-299 verify both markers. Safety Stock and ROP and provider have MTO cases. The 22 EOQ tests contain no matching MTO/Order behavior for either target.

**Implementation.** Use the shared eligibility rule in EOQ and propagate a skipped result to logs, preview selection and totals. Keep configured MTO/Order items and their planning fields protected. Effort 1-2 days. Dependencies. Shared eligibility contract with M01 and M04.

**Acceptance.** Use enough history and positive costs for both MTO markers and both EOQ write targets. Run Item Card, standalone/bulk, Run All, worksheet and job modes with the switch on/off. Confirm protected fields and policy stay unchanged when on and calculation remains available when off.

### P1 Essential correctness and release readiness

#### M06 Changed App ID breaks continuity for the published unified app

**Confirmed | High | P1.** Confidence high for identity break, migration route unverified. Master provenance C F-03,F-17; D F02; A F-006,F-014.

Marketplace and 1.29.x packages use `16b338f4-22c0-4426-8d1b-946290d76d30`. The 2.0.0.0 manifest, cached package and demo/test dependencies use `1847f862-8f8f-41bf-9bc1-e3093dc9c5b5`. GitHub commit 38e8758 records intent to submit a new app. Packages share setup, Item extension, log and job object IDs. Microsoft documents separate app identity, dependency binding and SaaS data migration. The README path covers the four standalone apps, and the new app's upgrade handler does not migrate the prior ID.

**Source evidence.** `app/app.json:2-5`; `demo/app.json:7-13`; `test/app.json:13-19`; `README.md:132-144`; `GSOInstall.Codeunit.al:22-33`; `GSOUpgrade.Codeunit.al:17-21`; `app/AppSourceCop.json:5-7`; cached 1.29.1.0, 1.29.3.0 and 2.0.0.0 package manifests/symbols. [Marketplace app identity](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission-app-identity), [Legacy Marketplace offer](https://marketplace.microsoft.com/en-us/product/PUBID.gmsoftlimited1760036575353%7CAID.inventory-planning%7CPAPPID.16b338f4-22c0-4426-8d1b-946290d76d30), [GitHub App ID change](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/38e875837b907873f087958011dafe7b9f045c41).

**Existing coverage.** Lifecycle helper tests verify same-app tags/defaults. Published predecessor install, side-by-side constraints, approved replacement and rollback were not demonstrated.

**Implementation.** Choose the installed-base identity or an approved replacement path. Inventory ownership and object conflicts, define supported transfer and dependency changes, reconcile data, and bind the actual package baseline to the chosen route. Preserve customer setup, data, dependent apps and planned jobs through deployment. Effort 4-10 days. Dependencies. Product owner selects released identity update or supported replacement. Gate M20 and M21 on this decision.

**Acceptance.** In two BC29 sandbox companies with the published predecessor, customize setup/item fields, logs and active jobs and install a dependent extension. Run the approved path, reconcile before/after data and permissions, exercise rollback, and test clean install separately.

#### M07 Purchase receipt samples include reversals and nonrepresentative lines

**Confirmed | High | P1.** Confidence high for sample contamination, recommended sample policy pending. Master provenance C F-06; D F09; A F-002.

Receipt sampling limits Item/Type and a two-year Posting Date window. Every valid date pair contributes one observation. Native undo marks the original Correction and inserts a copied negative Correction with the dates intact, so both can survive the current filter. Zero quantities also pass and each split receipt line has equal weight. Stocked versus drop-shipped procurement needs the supported receipt-to-ledger relationship and a defined sampling policy.

**Source evidence.** `GSODemandStatistics.Codeunit.al:154-175,184-225,469-475`; `GSOTestLibrary.Codeunit.al:157-171`; cached Base `PurchRcptLine.Table.al:685-714` and `UndoPurchaseReceiptLine.Codeunit.al:128-147,420-438`.

**Existing coverage.** Demand Stats tests at 302-454 cover dates, mean, single sample and fallbacks using mock lines that omit Quantity and Correction. The demo receives three ordinary POs. Undo and mixed posted fixtures are uncovered.

**Implementation.** Define an eligible stocked receipt observation, handle reversals and legitimate zero-day receipts distinctly, and decide treatment of split lines, vendor/location pooling and sparse history. Update fixtures to represent real quantities and reversals. Make lead-time mean, spread and downstream stock values reflect valid replenishment. Effort 2-4 days. Dependencies. Agree receipt observation rules. Feed M04, M08 and M18 baselines.

**Acceptance.** Post eligible lead times 5, 7 and 9 days plus an undo/repost, a zero line, partials and drop shipments. Verify only the agreed samples contribute. For exactly 5, 7 and 9, assert count 3, mean 7 and sample deviation 2. Assert documented fallback when no eligible positive mean remains.

#### M08 Run All uses an unwritten safety buffer for reorder point

**Confirmed | High | P1.** Confidence high. Master provenance D F04; A F-008.

Safety Stock calculates a result with OK even when Apply Safety Stock is false. Run All and proposal preview pass any OK result, including zero, as the ROP override. The ROP code uses nonnegative overrides ahead of the retained Item buffer when inclusion is enabled. A correct zero proposed buffer can therefore lower the written ROP while the stored buffer is untouched.

**Source evidence.** `GSORunAll.Codeunit.al:56-74,271-282,305-314`; `GSOSafetyStock.Codeunit.al:86-108,166-172`; `GSOReorderPoint.Codeunit.al:110-120,186-192`.

**Existing coverage.** Safety Stock/ROP tests at 108-127 and 462-510 verify the separate write switch and override behavior. Run All's retained ROP/Maximum and calculated EOQ cases at 231-305 address different fields.

**Implementation.** Feed ROP the safety stock the operation keeps. Distinguish the raw safety stock proposal from the effective input and use the same contract for preview and persist. Keep a saved reorder point consistent with the buffer that stays on the Item. Effort 1-2 days. Dependencies. Agree retained field contract with M09 and preview outcomes in M24.

**Acceptance.** Stored SS 100, computed SS 0 and lead-time demand 70 with no limiting cap must yield 170 in preview and apply when SS write is off and inclusion is on. Also test write on, inclusion off, a binding ROP cap or skipped safety-stock calculation and an existing Maximum Qty. value.

#### M09 Policy can be written before its required parameters are ready

**Confirmed | High | P1.** Confidence high for write ordering, effective plan pending. Master provenance D F05.

With auto-update enabled the advisor validates and modifies Reordering Policy before Run All checks lead time, costs, write switches or target-state readiness. A normal skip can leave a changed policy without a usable pair. Standalone advisor can update without calculating any parameters. Standard Item validation also assigns Include Inventory even when a make-to-stock recommendation equals the existing policy.

**Source evidence.** `GSOPolicyAdvisor.Codeunit.al:82-98,137-157,230-250`; `GSORunAll.Codeunit.al:52-77,98-145,351-359`; `GSOEOQ.Codeunit.al:166-184`; `GSOReorderPoint.Codeunit.al:160-178,213-221`; cached Base `Item.Table.al:1608-1623`. [BC planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters).

**Existing coverage.** Policy and Run All tests assert auto-update and the successful chain. They do not pair auto-update with missing cost/lead time, disabled target writes and retained Include Inventory.

**Implementation.** Evaluate the planned final policy, retained values and writes first. Validate the required parameter set and Include Inventory outcome, then apply the approved state atomically per Item. Report why a transition is withheld. Avoid a policy transition with missing, stale or inconsistent parameters. Effort 2-4 days. Dependencies. M05, M08 and M16. Design the apply transaction with M10.

**Acceptance.** On Fixed and Maximum Qty. transitions, test absent lead time and costs, disabled writes, a prior manual Include Inventory value, an unchanged recommendation and a valid successful transition. Verify rejected transitions leave prior state and logs match final writes.

#### M10 Bulk checkpoints leave partial writes and no application-level resume

**Confirmed | High | P1.** Confidence high for transaction boundaries, retries/concurrency pending. Master provenance C F-04; D F11; A F-007.

Every calculator bulk finishes the write transaction after every 100 visits. A failure after the first checkpoint can retain earlier Item and log writes. Dispatch uses a fresh Item record and no run checkpoint. The log schema lacks a run or job key. Worksheet Apply has a distinct loop without those explicit checkpoints. Exact native retry and lock effects are deployment-dependent.

**Source evidence.** `GSORunAll.Codeunit.al:190-219,387-399`; `GSOSafetyStock.Codeunit.al:185-217`; `GSOReorderPoint.Codeunit.al:234-266`; `GSOEOQ.Codeunit.al:212-244`; `GSOPolicyAdvisor.Codeunit.al:163-195`; `GSOJobQueue.Codeunit.al:19-51`; `GSOCalculationLog.Table.al:15-149`. [BC transaction commit](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/database/database-commit-method).

**Existing coverage.** Lifecycle tests exercise dispatch and invalid mode before any writes. Bulk tests cover small filtered sets. A second-chunk failure, concurrent writer and resume are uncovered.

**Implementation.** Define atomicity and per-item outcomes, persist a run identifier and checkpoint where batch commits remain, and serialize or detect conflicting jobs and manual updates. Tie reports and telemetry to the same run. Make partial batch outcomes explainable and retries safe. Effort 3-6 days. Dependencies. M01 frozen scope, M09 atomic target state and M22 job overlap policy.

**Acceptance.** Fail at item 101 of a larger approved scope, inspect committed/skipped work, then retry with and without overlap. Reconcile source identities, log rows, effective values and attempts. No duplicated business change or unexplained checkpoint.

#### M11 Calendar-day ADI classifies weekday selling as intermittent

**Policy decision | High risk | P1.** Confidence high for arithmetic, exposure policy pending. Master provenance C F-02.

The calendar denominator includes every day in the window. Five demand days every seven give ADI 1.40, above the default 1.32. Constant selling-day size clears the CV2 threshold and the advisor classifies it as intermittent, recommending Lot-for-Lot. The documented demand mean uses calendar days to match calendar lead time. Whether this ADI is appropriate depends on exposure and demand semantics.

**Source evidence.** `GSODemandStatistics.Codeunit.al:99-127,411-425`; `GSOPolicyAdvisor.Codeunit.al:218-236`; `GSOSetup.Table.al:138-144`; `GSODemandStatsTests.Codeunit.al:147-180`.

**Existing coverage.** The calendar divisor is asserted. Working-day patterns, regional calendars and business outcomes are uncovered.

**Implementation.** Compare calendar and operating-day ADI on actual exposure. Approve thresholds and preserve the daily-rate/lead-time unit contract. Require a policy owner sign-off before changing classification defaults. Keep policy recommendations in line with how customers can actually order. Effort 2-4 days. Dependencies. Approve demand-exposure semantics alongside M12 and M13.

**Acceptance.** Backtest five-day and seven-day sellers, closures and genuinely intermittent demand. Verify approved class and advice for each calendar and unchanged unit consistency in SS and ROP.

#### M12 Drop-shipment sales flow into item-level demand

**Policy decision | Medium | P1.** Confidence high for inclusion, stocked-demand rule pending. Master provenance C F-05.

Sale rows are selected by item, date and entry type. The native ledger carries the Drop Shipment flag from posting and the app never uses it. Flagged sales enter daily demand and flow through the shared statistics to all four calculators. Mixed sales and returns may need the same exclusion rule.

**Source evidence.** `GSODemandStatistics.Codeunit.al:376-402`; cached Base `ItemLedgerEntry.Table.al:158-163,629-636` and `ItemJnlPostLine.Codeunit.al:2021-2026`.

**Existing coverage.** Demand tests cover signed sales/returns, optional consumption and other entry types. No posted mixed stocked/drop-ship case asserts the intended population.

**Implementation.** Approve the stocked-demand definition. Filter the flagged demand and reversals if required or disclose intentional inclusion with the affected metrics. Avoid sizing stocked replenishment from demand fulfilled directly by suppliers where policy excludes it. Effort 1-2 days. Dependencies. Stocked versus total-demand decision. Keep receipt/sample treatment under M07 consistent.

**Acceptance.** Post stocked and drop-ship sales plus a matched reversal. Assert expected daily quantities, observation count and annual demand, and verify purchase lead-time scope agrees with M07.

#### M13 Returns only reduce demand on their own posting day

**Policy decision | High risk | P1.** Confidence high for present behavior, approved net-demand model pending. Master provenance A F-005.

A 100-unit sale on day 1 and its 100-unit return on day 10 produce +100 on day 1 and a day-10 contribution of zero. Negative daily totals never reduce the sum. A day-10 return can also offset unrelated day-10 sales. That matches documented same-day netting and differs from an order-matched net model.

**Source evidence.** `GSODemandStatistics.Codeunit.al:22-31,376-425`; `GSODemandStatsTests.Codeunit.al:25-61`; `GSOTestData.Codeunit.al:195-205`; `README.md:30-33`.

**Existing coverage.** Tests assert same-day net and nonpositive day clipping. Demo returns share sale dates. Cross-day, prior-window and partial returns are uncovered.

**Implementation.** Decide which demand signal to forecast and when links permit a sale adjustment. Keep mean, variation, observations and audit notes consistent. Define treatment for receipts or sales outside the window and unlinked returns. Keep measured demand consistent with the chosen gross, daily-net or matched-return policy. Effort 2-4 days. Dependencies. Decide with M11 and M12 before changing shared statistics.

**Acceptance.** Validate different-day, prior-window, partial, same-day unrelated and unlinked returns against approved expected daily samples and their mean, variance and ADI.

#### M14 Planner setup initialization and lifecycle grants need narrower rights

**Confirmed | Medium | P1.** Confidence high for indirect-insert mismatch, effective roles pending. Master provenance A F-009.

The page directly calls the creating table procedure. Neither page nor table declares operation elevation, and the planner has direct Read plus indirect Insert, with no direct Modify. An existing row can be read, while a missing row can require an Insert the page path cannot elevate for that role. The role also grants Install and Upgrade execute. Removal depends on subscriber and lifecycle execution paths.

**Source evidence.** `GSOSetup.Page.al:8-18,232-249`; `GSOSetup.Table.al:178-190`; `GSOUser.PermissionSet.al:16-37`; `GSO.PermissionSet.al:7-16`. [BC object permissions](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-permissions-property).

**Existing coverage.** Page tests at 412-423 create the row with test permissions disabled. Lifecycle tests at 335-395 inspect grants, including direct admin writes, without exercising real role access to the setup page.

**Implementation.** Use separate read and admin initialization paths, and keep only execute permissions proven necessary after optional subscriber handling. Provide an explicit missing-setup outcome. Let planners read setup safely and reserve administrative changes for admins. Effort 1-2 days. Dependencies. Coordinate with M02 before removing shared subscriber execute rights.

**Acceptance.** Open the page with minimum planner grants with and without setup and verify deterministic behavior, no admin writes and correct admin initialization. Verify native registration and lifecycle flows under their intended identities.

#### M15 Low service levels silently yield zero with the wrong explanation

**Confirmed | Medium | P1.** Confidence high. Master provenance A F-010; D F14; P B2.

The Item field accepts 0 through 99.99 and positive overrides take precedence. Setup permits 70 through 99.99. The public calculator accepts explicit levels through 100 and math clamps its upper tail. Numeric inputs such as 0.95 or 50 are valid on the Item and produce Z = 0. BuildReason treats any zero as perfect stability even with positive demand or lead-time deviation.

**Source evidence.** `GSOItemExt.TableExt.al:19-26`; `GSOSetup.Table.al:68-75`; `GSOSafetyStock.Codeunit.al:29,86-105,114-121,240-258`; `GSOMath.Codeunit.al:33-42`.

**Existing coverage.** Math tests at 47-70 assert typical tails and the zero clamp. Safety Stock/ROP tests at 56-105 and 273-303 cover override, fallback and stability. There is no volatile low-override diagnosis test.

**Implementation.** Define one percent input contract and zero sentinel, enforce it where saved and consumed, and handle existing out-of-range values explicitly. Emit distinct explanations for zero-Z and zero-variance cases. Make percent inputs predictable and prevent a misleading zero buffer. Effort 1-2 days. Dependencies. Agree supported range and existing-value compatibility with M28.

**Acceptance.** Test Item/API values 0, 0.95, 50, 70, 99.99 and 100 with stable and volatile histories. Assert correct fallback or validation and explanations that match the formula.

#### M16 Order modifiers can yield an infeasible EOQ and a stale maximum can cap ROP

**Confirmed | Medium | P1.** Confidence high. Master provenance D F10; A F-015.

EOQ raises to minimum, rounds up to the multiple and rounds down under the maximum. With min 55, max 60 and multiple 25, it can return 50 as usable even though 50 violates the minimum. Order Multiple target bypasses this modifier routine. ROP caps against any positive Maximum Inventory when the bypass is off. Native Fixed policy disables Maximum Inventory. Current tests intentionally preserve the old cap in some non-Maximum-policy cases.

**Source evidence.** `GSOEOQ.Codeunit.al:89-111,192-205,273-294`; `GSOReorderPoint.Codeunit.al:199-210`; `GSORunAll.Codeunit.al:84-91,321-328`; cached Base `PlanningGetParameters.Codeunit.al:138-154,230-237`. [BC planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters).

**Existing coverage.** EOQ tests at 96-170 cover modifiers individually or max plus multiple. Run All tests at 492-548 explicitly encode cap behavior after policy selection. No test checks the jointly infeasible triple.

**Implementation.** Calculate whether the feasible interval contains a valid multiple. Return a diagnosed outcome when it does not and make the ROP cap follow the effective policy, with an explicit compatibility decision for legacy caps. Make math outcomes valid for native planning and explain constraint collisions. Effort 1-3 days. Dependencies. Define modifier precedence and reuse policy coherence from M04 and M09.

**Acceptance.** Use 55/60/25 and a nearby feasible set. Assert correct invalid result or approved precedence for the configured target. Confirm a stale maximum is ignored for Fixed and an applicable retained cap still works for Maximum Qty.

#### M17 Minimum observations can exceed the history window

**Confirmed | Medium | P1.** Confidence high. Master provenance D F15.

The independent field bounds permit a 30-day window and 31 required observations. Observations count unique positive demand days in an inclusive window and can never exceed the number of days. All four calculation paths use the threshold; reports can therefore show systematic skips.

**Source evidence.** `GSOSetup.Table.al:21-33`; `GSODemandStatistics.Codeunit.al:99-117,411-425`; `GSOSafetyStock.Codeunit.al:148-155`; `GSOReorderPoint.Codeunit.al:160-170`; `GSOPolicyAdvisor.Codeunit.al:82-90`; `GSOEOQ.Codeunit.al:147-157`.

**Existing coverage.** Window-boundary and insufficient-history behavior have tests. A setup with crossed bounds in either edit order has no corresponding test.

**Implementation.** Validate the fields together for both edit orders and validate the imported or existing setup before calculations. Preserve existing data while surfacing an actionable correction. Prevent a valid-looking setup from making every item ineligible. Effort 0.5-1 day. Dependencies. Confirm the existing setup upgrade and import policy with M21.

**Acceptance.** Reject or clearly diagnose 30/31 in either edit order and when loaded as a legacy pair. Validate 30/30 with 30 distinct positive days and assert that valid boundary calculations run.

#### M18 Receipt, SKU and provider caches do not share a freshness contract

**Confirmed | Medium | P1.** Confidence high for cache paths, observed lifetime pending. Master provenance A F-011; D R01.

Demand statistics check a five-minute lifetime, work date, window and consumption policy. A direct receipt request checks WorkDate only. Direct SKU count checks only its dictionary. A demand refresh clears all these dictionaries, so ordinary calculator paths may refresh them opportunistically. The provider clears its output cache by age/WorkDate/setup stamp and invalidates item entries by item stamp, while the separate demand source cache can still be warm.

**Source evidence.** `GSODemandStatistics.Codeunit.al:93-97,184-225,260-273,317-327,498-520`; `GSOPlanningProvider.Codeunit.al:96-130,137-192`.

**Existing coverage.** Demand Stats tests at 202-262 and 339-360 check explicit clears, inputs and WorkDate. Provider tests at 157-262 cover the output cache. Direct receipt/SKU expiry and independent session freshness remain open.

**Implementation.** Set a common refresh contract for all inputs and both SingleInstance caches. Check versions or timestamps at appropriate run boundaries and document allowed freshness lag. Refresh planning inputs predictably in long-lived sessions and scheduled jobs. Effort 1-3 days. Dependencies. M07 sample rules and M04 provider context. Measure under M26.

**Acceptance.** In one long-lived session post a receipt, add or remove a SKU and change setup with a fixed WorkDate. Exercise direct and provider routes before/after the agreed refresh and confirm values, warnings and misses reflect the same snapshot.

#### M19 Failed-job telemetry can publish a free-form parameter

**Confirmed | Medium | P1.** Confidence high for payload construction, received tenant telemetry unverified. Master provenance D F13; A F-016.

Dispatch accepts specific modes and rejects other strings. In the job error subscriber, uppercasing and trimming do not constrain the contents. `INVPL-0021` sends that text as `mode` via `TelemetryScope::ExtensionPublisher` labelled SystemMetadata. The configured publisher sink and documented AL routing make egress possible. An actual received event was not inspected.

**Source evidence.** `GSOJobQueue.Codeunit.al:31-50`; `GSOTelemetry.Codeunit.al:129-150`; `app/app.json:27` and cached Base `JobQueueErrorHandler.Codeunit.al:60-67`. [BC publisher telemetry](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/session/session-logmessage-string-string-verbosity-dataclassification-telemetryscope-dictionary%5Btext%2Ctext%5D-method), [BC developer privacy](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/security/privacy-developers).

**Existing coverage.** The lifecycle test at 150-164 checks rejection and Item fields. Captured publisher events and retention behavior remain unverified.

**Implementation.** Emit one allowlisted value for each valid mode and a constant invalid-mode category. Audit publisher dimensions and retention against the disclosure. Prevent customer-entered text from leaving the tenant through a failure dimension. Effort 0.5-1 day. Dependencies. Coordinate event-subscriber safety with M02 and privacy evidence with M20.

**Acceptance.** In the authorized sandbox, use a unique synthetic token in an invalid parameter. Confirm it is absent from all publisher events and the event has the safe code. Cover blank, valid and invalid modes and independently verify the current disclosure.

#### M20 Packaging and documentation disagree with the release candidate

**Confirmed | Medium | P1.** Confidence high for repository facts and product page, validation pending. Master provenance C F-09,F-14,F-15,F-17; D F16; A F-014,F-017; P T1.

Application/platform 29 and runtime 18 require BC29 or later, while the README promises BC28. The public product page already says BC29. Two tracked guides were already absent at baseline. The ID-tool ranges exclude the production range, while all 28 shipped AL objects fit it. The configured baseline cache includes an old-ID package. AS0081 is suppressed for the test friend module and LC0092 for released names. Actual analyzer compatibility and accepted suppressions remain open. README lists unfinished screenshots, privacy and offer copy. A legacy listing cannot establish readiness for the new ID.

**Source evidence.** `app/app.json:11-27,34-46`; `README.md:102-107,158-203`; `app/.objidconfig:1-14`; `app/AppSourceCop.json:1-8`; `app/app.ruleset.json:5-13`; `app/.vscode/settings.json:1-12`; `test/app.json:8-11,45-58`. [BC runtime mapping](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-choosing-runtime), [BC Marketplace technical validation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission), [BC AppSourceCop AS0081](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0081), [GMSOFT product requirements](https://gmsoftdynamics.com/apps/free/inventory-planning/).

**Existing coverage.** Local manifest and documentation alignments were checked. The linked help/privacy content could not be fully confirmed from the public fetch, and no current signed artifact, country validation, packaging transcript or Partner Center assets were observed.

**Implementation.** Reconcile target versions and docs, object-ID tooling, supported analyzer/rule settings and package baseline. Pin dependencies, verify exclusion of demo/test, and reconcile listing, help, licence and telemetry disclosures against the selected offer. Qualify the exact deployable package against supported Business Central markets. Effort 2-5 days. Dependencies. M06 App ID and supported version/country decisions. M19 privacy payload and M27 release evidence.

**Acceptance.** Produce signed packages with versions and package hashes, a per-target `Run-AlValidation` matrix, link and listing checks and explicit decisions for suppressions and dependency versions. Exercise authorized clean install and the M06 upgrade path.

#### M21 Job migration rewrites the same ID and can re-enable setup options

**Confirmed | Low | P1.** Confidence high for cached predecessors, supported upgrade path pending. Master provenance C F-16; D F17; A F-006.

OldJobQueueCodeunitId returns 73030593, matching all examined package symbols and the current codeunit. `ModifyAll` writes the same ID. The test seeds 73030593 and can pass without exercising a move. The separate tagged defaults step forces Apply Maximum Inventory true and converts a zero trend threshold to 30 if the tag is absent. This can overwrite an existing opt-out if the step reaches a company with populated fields.

**Source evidence.** `GSOUpgrade.Codeunit.al:17-46,49-72,78-98,110-127`; `GSOJobQueue.Codeunit.al:12-14`; `GSOLifecycleTests.Codeunit.al:180-269`; cached package symbols 1.29.1.0, 1.29.3.0 and 2.0.0.0.

**Existing coverage.** Tests prove fresh tags, positive threshold preservation and defaulting. They do not prove a distinct historical ID or preservation of previously configured false/zero values.

**Implementation.** Map each supported predecessor and keep only the migration it needs. Populate new fields when source version and upgrade state show they are new. Preserve genuine false and zero values in already configured companies. Preserve planner opt-outs and ensure genuine migrations are tested. Effort 1-2 days. Dependencies. M06 package/identity decision and M17 invalid legacy setups.

**Acceptance.** Test tagged and tag-missing companies with explicit off settings and a version where the fields are new. If a distinct old ID exists, prove conversion from it and preservation of unrelated jobs. Test a second run with the same data.

#### M22 Repeated setup actions create duplicate recurring jobs

**Confirmed | Low | P1.** Confidence high. Master provenance C F-13; A F-016.

Each click creates a fresh GUID and inserts a nightly ALL job on hold with no search for an existing entry. The user can later release several equivalent schedules. Fields are assigned directly; standard validation and whether a category should serialize overlaps are unresolved.

**Source evidence.** `GSOSetup.Page.al:154-183`; `GSOJobQueue.Codeunit.al:19-51`; `GSOPageTests.Codeunit.al:427-450`.

**Existing coverage.** The current TestPage case asserts a single newly created on-hold entry. It does not invoke the action twice.

**Implementation.** Open or reuse the existing schedule for the same intent, or require explicit confirmation for another one. Use native field validation for the chosen scheduling contract. Prevent accidental double runs while permitting deliberate schedules. Effort 0.5-1 day. Dependencies. Define schedule identity and coordination with M10.

**Acceptance.** Invoke twice and verify only one unintended schedule. Verify on-hold defaults, 03:00 start, intended recurrence, valid mode, company isolation and explicit handling of deliberately distinct schedules.

#### M23 Missing item leaves a success or stale result code

**Confirmed | Low | P1.** Confidence high. Master provenance C F-11.

Both functions exit with zero for a missing item without assigning their by-reference result code or note. The enum's default zero is OK, and repeated calls may retain a prior code or note. Item write and normal log insertion are bypassed. Apply Selected independently increments its visited count.

**Source evidence.** `GSOSafetyStock.Codeunit.al:54-74`; `GSOReorderPoint.Codeunit.al:82-100`; `GSOResultCode.Enum.al:7-15,64-67`; `GSORunAll.Codeunit.al:52-54,387-398`.

**Existing coverage.** The ROP unknown-item test at 698-708 checks only the quantity. Run All tests at 143-150 check lack of an error. A result-code or prefilled-note assertion is missing.

**Implementation.** Set an explicit missing-item result and clear or replace the note for both paths. Preserve released enum values and propagate the outcome to callers. Make API, worksheet and log outcomes distinguish missing items from calculated zero. Effort 0.5-1 day. Dependencies. Coordinate result propagation with M24 and keep enum compatibility.

**Acceptance.** Call with nonexistent and deleted items using both fresh and prefilled result/note variables. Assert zero amount, non-OK missing status, meaningful note and no misleading Item or log write.

### P2 Operational quality and validation

#### M24 Worksheet reports attempts as updates and can apply a changed proposal

**Confirmed | Medium | P2.** Confidence high. Master provenance C F-10; D F12; A F-013.

The worksheet confirms a count and deliberately recalculates live values. It has no material-change reconfirmation. `ApplySelected` counts every selected line even if the item is missing, ineligible, unchanged or all writes are disabled. The page labels that count as updated, sends it to telemetry and deselects the attempted lines. The current EOQ column always shows Reorder Quantity even when the configured target is Order Multiple.

**Source evidence.** `GSORunAll.Codeunit.al:265-286,293-302,387-398`; `GSOPlanningWorksheet.Page.al:79-97,155-185,257-274`; `GSOPlanningProposal.Table.al:30-75`.

**Existing coverage.** Run All at 598-619 and Page tests at 323-351 cover a successful selected item. No selected-item drift, deletion, blocked/excluded transition or alternate target feedback case is present.

**Implementation.** Version or compare the proposed decision inputs, reconfirm material changes, distinguish visited/skipped/changed rows and show the configured EOQ target. Retain exceptions for review. Make planner approval and feedback reflect actual item changes. Effort 2-4 days. Dependencies. M01 scope, M08/M09 effective values and M23 explicit outcomes. Share logging with M25.

**Acceptance.** After preview delete, exclude, modify or preserve an item unchanged and disable writes for another case. Check reconfirmation, truthful counts and statuses, and correct old/new values for both EOQ targets.

#### M25 The log can omit warnings and prior planning state

**Confirmed | Medium | P2.** Confidence high. Master provenance D F14; A F-013.

Calculator reasons, stats, trend and SKU warnings are appended and clipped to 250 characters. A combined long note can lose the later warnings. EOQ assigns Previous Value only inside its write branch, yielding zero for an unwritten usable result even when the Item has a value. Policy logging retains the recommendation but no before-policy. A nonblank expiration formula drives wording that claims no stock expires without modelling shelf life.

**Source evidence.** `GSOSafetyStock.Codeunit.al:98-107,240-258`; `GSOReorderPoint.Codeunit.al:122-131`; `GSOEOQ.Codeunit.al:101-111,324-368`; `GSODemandStatistics.Codeunit.al:337-354`; `GSOPolicyAdvisor.Codeunit.al:29-32,230-283`; `GSOCalculationLog.Table.al:118-148`.

**Existing coverage.** Existing tests check individual notes and positive logged fields. They do not cover combined warnings, previous EOQ on a suppressed write, a policy before/after tuple or multilingual length.

**Implementation.** Record structured warning codes and effective/before inputs, retain the actual prior value and previous policy and qualify the shelf-life message. Keep the log readable for legacy rows. Make planning decisions and warnings auditable across languages and runs. Effort 2-4 days. Dependencies. Use outcome and run models from M10 and M24. Share zero-buffer wording with M15.

**Acceptance.** Produce combined trend, intermittent, cap and SKU warnings in all supported locales. Verify all flags survive, suppressed EOQ retains the real prior value and the auditor can reconcile policy and parameter before/after values.

#### M26 Large-volume retention, scans and planning locks need measurement

**Conditional risk | Medium risk | P2.** Confidence high for source patterns, latency and locking unmeasured. Master provenance A F-012; D R02,R05.

Retention uses Calculation DateTime, and the only key containing it has Item and Calculation Type as leading fields. ILE demand reads use an item/posting-date key with partial loading. Receipt reads request partial fields and use no explicit SetCurrentKey. Several calculators reread setup by caller/session, and dynamic log inserts occur on the native planning path. These support profiling hypotheses. ReadUncommitted can read uncommitted inventory activity.

**Source evidence.** `GSOCalculationLog.Table.al:151-161`; `GSOInstall.Codeunit.al:47-53`; `GSODemandStatistics.Codeunit.al:204-217,381-402`; `GSOPlanningProvider.Codeunit.al:85-130,250-269`; `GSORunAll.Codeunit.al:32-78,190-219`. [BC read isolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-read-isolation), [BC data access performance](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/performance/performance-developer#efficient-data-access).

**Existing coverage.** No representative SQL plan, contention, telemetry performance trace or retention run was available. The BC Code Intelligence scan is a static heuristic.

**Implementation.** Profile actual query plans, cold/warm/invalidated caches, write contention and retention before changing indexes or isolation. Compare log on/off and persist agreed performance targets. Set credible limits for planning throughput, concurrent posting and retention. Effort 3-6 days. Dependencies. Stable M04/M07/M10/M18 baselines, relevant tenant workload and a sandbox observability plan.

**Acceptance.** At 1k and 10k representative items, report elapsed time, database calls, lock waits, cache hits, log growth, retention time, failures and result consistency during concurrent posting and rollback. Agree thresholds before accepting changes.

#### M27 The test inventory is traceable, with live evidence and UI coverage gaps

**Evidence task | Low | P2.** Confidence high for static inventory and artifact, execution pending. Master provenance A F-017; D R04.

There are 236 active Test attributes in 11 test codeunits plus one helper. The coverage artifact has zero coverage rows and 237 status keys, including 14 stale keys (all status 1), 223 current matches and 13 absent current tests. The camera workaround calls calculators and related objects directly for eight surrogate tests. Current permissions and posting coverage test focused paths and omit native non-GSO and corrected receipts.

**Source evidence.** `test/src/` (12 files); `GSOPageTests.Codeunit.al:32-179,183-493`; `GSOPermissionTests.Codeunit.al:15-79`; `GSOLifecycleTests.Codeunit.al:335-395`; `GSOTestLibrary.Codeunit.al:8-23,136-171`; `test/.coverage/coverage.json`.

**Existing coverage.** A calculator suite uses standard item-journal posting. Most shared fixtures directly insert ILE/receipt rows. GitHub returned zero push workflow runs for the pinned commit. Source and artifact counts do not establish executed results.

**Implementation.** Retire stale coverage evidence, add the regressions linked to P0-P2 and restore true Item Card, native-role and posted correction scenarios in a supported runner. Produce reliable release evidence for current code, native UI and least-privilege roles. Effort 3-6 days. Dependencies. Start gate-critical tests alongside M01-M10. Pin M20 build targets and dependencies.

**Acceptance.** Run all 236 baseline tests plus any added coverage in authorized isolated BC29. Report selected suite/version, pass/fail/skip, usable coverage and new defect fixtures, and confirm all release-critical cases passed.

#### M28 Zero variance can replace a manually maintained safety buffer

**Policy decision | Design risk | P2.** Confidence high for write behavior, product rule pending. Master provenance C F-12.

Valid zero-variance inputs yield zero with OK, then the enabled apply path validates and writes zero. The current contract allows replacing values for eligible items when Apply Safety Stock is on. The global off switch and Item exclusion provide broad protection. No field identifies an intentionally maintained nonzero buffer. The domain choice is manual protection versus explicitly authorized replacement.

**Source evidence.** `GSOSafetyStock.Codeunit.al:86-107,166-172,240-245`; `GSOSetup.Table.al:76-80`; `GSOItemExt.TableExt.al:14-25`; `GSOSafetyStockROPTests.Codeunit.al:273-286`.

**Existing coverage.** The zero-variance test uses preview-like Apply = false. The normal apply tests cover positive results and general gates.

**Implementation.** Approve whether a manual buffer needs explicit ownership/protection or an override during apply. Communicate any zero replacement with clear reason and keep choice consistent across entry points. Give planners explicit control of manually maintained buffers. Effort 1-2 days. Dependencies. M08 retained buffer semantics and M15 validation. Define manual ownership policy.

**Acceptance.** With valid stable history and a preexisting manual buffer, apply and preview under each permitted setup and role combination. Verify the selected product rule and truthful outcome.

#### M29 Setup About link and provider comment are stale

**Confirmed | Low | P2.** Confidence high for current link and actual event id. Master provenance A F-016.

The About SKU-Level Planning action opens the general Inside Business Central manufacturing homepage even though its tooltip promises a SKU-level suite explanation. TestPage asserts the generic URL. The provider source comment says GSO0003, while the implementation emits INVPL-0050.

**Source evidence.** `GSOSetup.Page.al:202-215`; `GSOPlanningProvider.Codeunit.al:33-36`; `GSOTelemetry.Codeunit.al:6-12,122-126`; `GSOPageTests.Codeunit.al:473-483`. [Current Setup About destination](https://insidebusinesscentral.com/).

**Existing coverage.** URL invocation is covered through the test handler. The destination content and current event reference are not checked by that test.

**Implementation.** Point the action to the approved SKU-level resource, align caption/tooltip and record INVPL-0050 in current diagnostics. Make escalation and diagnostic navigation point to current resources. Effort 0.5 day. Dependencies. Identify the intended SKU planning page and include URL validation with M20.

**Acceptance.** Verify the allowed destination loads and explains the named capability from the Setup action. Update the URL assertion and verify the published diagnostic ID matches actual emissions.

## 4. Benchmark and provisional score

The comparison uses public product documentation accessed 5 December 2026. The target segment is planners in small and midsize Business Central Online companies who need item-level parameter calculations and approve updates in BC. Public evidence covers documented capabilities. Relative throughput, customer adoption, pricing and outcomes are open.

- **Native Business Central.** Planning uses item/SKU policies, forecasts and MPS/MRP or purchase planning. GMSOFT adds history-derived parameter suggestions and an in-BC review/apply workflow. [Native Business Central planning](https://learn.microsoft.com/en-us/dynamics365/business-central/production-planning), [BC planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters).
- **Insight Works Enhanced Planning Pack.** Its BC worksheets cover forecast review and enhanced planning. GMSOFT has a narrower item-parameter and log workflow. The P3 exception and proposal changes address an observable workflow difference. [Insight Works forecasting worksheet](https://kb.dmsiworks.com/kb/enhanced-planning-pack/enhanced-forecasting-worksheet/), [Insight Works planning worksheet](https://kb.dmsiworks.com/kb/enhanced-planning-pack/enhanced-planning-worksheet/).
- **Netstock and EazyStock.** Vendor documentation covers Dynamics/Business Central integration and broader forecasting or inventory optimization. GMSOFT's practical differentiator is free native parameter calculations. Forecast tuning and layered planning remain expansion opportunities. [Netstock Dynamics integration](https://www.netstock.com/integrations/microsoft-dynamics/), [Netstock forecasting controls](https://help.netstock.com/en/articles/12528489-understanding-forecast-adjustments-freezing), [EazyStock Business Central](https://www.eazystock.com/uk/connect/erp-integration/microsoft-business-central/), [GMSOFT product requirements](https://gmsoftdynamics.com/apps/free/inventory-planning/).
- **SAP IBP for Inventory.** The 2605 feature scope includes item/location and multi-stage target calculation with service objectives. This supports evaluating SKU scope in P4 as a business decision. [SAP IBP inventory optimization](https://help.sap.com/docs/SAP_INTEGRATED_BUSINESS_PLANNING/252c83bbf8184915a56d4cdd0917ef06/cdbbdf46dc8d4212b97d0255f0af93a9.html).
- **Oracle Fusion Cloud Replenishment Planning.** Oracle documents policy assignment by segment and replenishment simulations. These are analogous to differentiated controls and future scenario review. [Oracle policy segmentation](https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26d/faurp/segmentation-in-oracle-replenishment-planning.html), [Oracle replenishment simulations](https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26b/faurp/overview-of-simulations-for-replenishment-plans.html).
- **Dynamics 365 Supply Chain Management.** Forecast reduction and master planning use item coverage settings and forecast inputs. This supports measuring demand-forecast blends in a controlled P4 pilot. [Dynamics 365 SCM forecast planning](https://learn.microsoft.com/en-us/dynamics365/supply-chain/master-planning/planning-optimization/demand-forecast).

### Score and evidence bounds

Provisional score **50.88/100**, rubric band significant gaps. Bounds **44.23-58.07** and weighted criterion coverage **86.2%**. Each category weights its applicable criteria equally. Scores range from 0 (absent or fundamentally broken) through 5 (demonstrated excellence). The center uses observed ratings. Bounds use 0 and 5 for unknowns and do not quantify uncertainty inside a rated criterion. Category values display rounded to two places. Totals use unrounded values. The release gates determine the verdict.

| Category | Weight | Rated | Score | Bounds |
| --- | --- | --- | --- | --- |
| Technical quality | 20 | 5/6 | 11.20 | 9.33-12.67 |
| Business logic | 20 | 5/5 | 9.60 | 9.60-9.60 |
| ERP practices | 15 | 4/5 | 6.00 | 4.80-7.80 |
| Functional completeness | 10 | 4/4 | 6.50 | 6.50-6.50 |
| Competitor positioning | 10 | 3/4 | 6.00 | 4.50-7.00 |
| Tier-1 benchmarking | 10 | 3/4 | 4.67 | 3.50-6.00 |
| Usability | 5 | 4/4 | 3.25 | 3.25-3.25 |
| AppSource | 5 | 3/4 | 2.00 | 1.50-2.75 |
| Security and enterprise readiness | 5 | 3/4 | 1.67 | 1.25-2.50 |
| Total | 100 | 34/40 | 50.88 | 44.23-58.07 |

- **Technical quality.** Shared architecture and math boundaries, GSO Demand Statistics and GSO Math (4). Recoverable execution, M10 (2). Input freshness, M18 (2). Lifecycle mechanics, M21 (3). Source test design and evidence hygiene, M27 (3). Compiler and analyzer validation (unknown).
- **Business logic.** Native parameter coherence, M04 (2). Eligibility and target state, M05, M08, M09 (2). Receipt and demand population, M07 and M11-M13 (2). Constraints and setup invariants, M15-M17 (2). Normal-input formula design and math tests, GSO Math and the four calculators (4).
- **ERP practices.** Bulk authorization, M01 (1). Planner decision trail, M24 and M25 (2). Scheduled work governance, M22 (2). Native field validation and registered retention, GSO calculators and GSO Install (3). Observed recovery and concurrent operations (unknown).
- **Functional completeness.** Safety stock, ROP, EOQ and policy advisor breadth (4). Item, batch, worksheet, scheduled and opt-in native surfaces (4). Item-level scope, including supported purchase/manufacturing/assembly inputs (3). Partner integration and approval options, P3 roadmap (2).
- **Competitor positioning.** Free native BC product fit, GMSOFT and Marketplace product pages (4). Review and tuning workflow breadth, direct benchmark (3). Forward forecasting capability, direct benchmark (2). Adoption and comparative outcomes (unknown).
- **Tier-1 benchmarking.** Analogous service-level and inventory targets (3). Segmentation and differentiated policy (2). Location/network optimization and simulation (2). Comparable production scale (unknown).
- **Usability.** Localization breadth, 306 targets in each of six locale files (4). Setup/navigation discoverability, GSO Setup and page extensions (4). Operator feedback clarity, M15, M23 and M29 (2). Available product guidance, GMSOFT product page and linked docs evidence (3).
- **AppSource.** Manifest IDs and package configuration, M20 (3). Offer, assets and disclosures, M20 (2). Installed-base compatibility, M06 (1). Signed, country-specific submission and upgrade evidence (unknown).
- **Security and enterprise readiness.** Native-role boundary exposure, M02 and M14 (1). Demo posting boundary, M03 (2). Publisher telemetry data minimization, M19 (2). Effective permissions and validated publisher payload (unknown).

## 5. Coverage and evidence

### Tool execution and limitations

- **Microsoft Learn MCP.** Searched permissions, runtime and planning guidance. Fetched the selection/filter semantics, subscriber and object permissions, planning parameters and missing-SKU behavior, transaction commit, data isolation, app identity, platform runtime, submission rules and publisher telemetry. Relevant pages are cited with findings. An authoritative doc or local symbol path supports the platform conclusion.
- **BC Code Intelligence MCP.** Initialized and verified the canonical workspace, queried topics and specialists, and ran comprehensive read-only analysis with BC29 selected. It analyzed 45 AL files, returning 26 low-severity pattern observations and zero medium/high/critical ones. The tool describes source patterns. Direct source, cached Base AL and Microsoft Learn establish the finding dispositions.
- **GitHub MCP.** Verified the authenticated login and public repository/default main branch, fetched the pinned commit and manifest, searched App ID history and queried push workflow runs for the pinned SHA. The query returned zero runs. Local dirty source is authoritative for this audit. [GitHub audit commit](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/0e619d94ecba24dddf4f543b2b2465a5c0c49504), [GitHub pinned app manifest](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/blob/0e619d94ecba24dddf4f543b2b2465a5c0c49504/app/app.json), [GitHub App ID change](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/38e875837b907873f087958011dafe7b9f045c41).
- AL compiler, CodeCop, UICop, AppSourceCop, LinterCop, test execution, native roles, posting, signed/cloud deployments and performance measurements were outside the authorized static verification. The source includes fixtures and analyzer settings, without a current build/test transcript in scope. The runtime gate remains open even where the source defect is confirmed.
- Read applicable repo instructions, manifests and README, demo guidance, production rules and configuration, translations, coverage metadata and selected package metadata and native AL. AGENTS.md and APP.md were absent in applicable scope. The two tracked guides were already deleted. Public product documentation supports a BC29 claim, while the exact linked help/privacy pages and Partner Center state remain unverified.

### Source and master provenance

The master input `GMSOFT-Inventory-Planning-Master-Audit-2026-12-05.md` has SHA-256 `fdfc0de3438d3047fc1f5c651a2eaad49d2b729531c395421d310495054f44ed`. All four input Markdown hashes match its provenance ledger. A = Antigravity, C = Claude, D = Codex, P = local Copilot. The audit used the master M IDs and checked the claimed relationships against current AL and applicable platform behavior. The 230/236 discrepancy resolves to **236** distinct current tests. The master score was report-derived. This report recalculates from its own static evidence and explicit unknowns.

- A [Inventory-Planning-Product-Audit-Antigravity-2026-12-05-192746.md](Inventory-Planning-Product-Audit-Antigravity-2026-12-05-192746.md) matches `e6ad9038917cd84fd97bb0d8c0e3a05500e2f61632c491eb4b10b6296bd8e95e`.
- C [Inventory-Planning-Product-Audit-Claude-2026-12-05-162645.md](Inventory-Planning-Product-Audit-Claude-2026-12-05-162645.md) matches `fd5dd03496d69661ff5d6ef4af70af451cf098e92e8a6b5827962dca02247343`.
- D [Inventory-Planning-Product-Audit-Codex-2026-12-05-170129.md](Inventory-Planning-Product-Audit-Codex-2026-12-05-170129.md) matches `909e202a92bd9124c1b0ab4dc150a69137de83847bb9615b1b65971f6db561fb`.
- P [Inventory-Planning-Product-Audit-Copilot-2026-12-05.md](Inventory-Planning-Product-Audit-Copilot-2026-12-05.md) matches `42ffd0b6125f769189c76b50aa571502c10b88ed70a235f3849847dcfc2c48e0`.

### Verified package evidence

- `app/.alpackages/Microsoft_Base Application_29.0.54011.56136.app`. BC event signatures, normalization, receipt undo and Item validation. SHA-256 `4856a2851646f8f75cf450dea1bcd0b758c191adf61224b6147e4f3cf9d8c057`.
- `app/.appSourceCopPackages/GMSOFT Limited_Inventory Planning_1.29.1.0.app`. Old App ID and setup, Item ext, log and job IDs. SHA-256 `60eafabe129009c56c84f0efc319c15bf72821e4f0bfe1cc4ad745b5b14f302b`.
- `test/.alpackages/GMSOFT Limited_Inventory Planning_1.29.3.0.app`. Later old-ID manifest and same objects. SHA-256 `5e7e4c41524ebc4b593315e84d396a1066edb6b3be8c37b6170c68a1f13c6a6f`.
- `test/.alpackages/GMSOFT Limited_Inventory Planning_2.0.0.0.app`. New App ID and same objects. SHA-256 `1d9a63abbb74b71e2599d9789c167a89ee98ac2b27e71636a853186454ab660a`.

The production dependencies and package versions need pinning before release. Cached packages establish identity, symbols and inspected native implementation for the recorded build. The test cache also holds Permissions Mock 29.1.57326.58275, while the test dependency floor is 29.0.0.0. Package cache contents do not establish submitted or compiled artifacts for the current worktree.

### AL coverage summary

**45/45 individual files read and matched.** 28 production, 5 demo and 12 test AL files. Tests are distributed across 11 test codeunits and a helper. The ledger records every file's verified raw SHA-256, object, source review coverage and test or work-item mapping. Every test is recorded as unexecuted in this static verification.

### Production app (28 AL files)

**01** `app/src/Codeunits/GSODemandStatistics.Codeunit.al`

codeunit 73030585 "GSO Demand Statistics". Read 521 lines. M05, M07, M11-M13, M17, M18, M25, M26. Demand Stats, Calculators and Test Library.

SHA-256 `50c62e863d83fed85b4da1f6a21a28f335b3af6b99811ace8b9cc7955121e658`.

**02** `app/src/Codeunits/GSOEOQ.Codeunit.al`

codeunit 73030589 "GSO EOQ". Read 378 lines. M01, M05, M09, M10, M16, M17, M24, M25. EOQ, Run All, Calculators.

SHA-256 `58fc9b10b4d3f2503d3887a080d5e42785ff30e2bb52bed5857247a16bb3709e`.

**03** `app/src/Codeunits/GSOInstall.Codeunit.al`

codeunit 73030594 "GSO Install". Read 62 lines. M02, M06, M26. Lifecycle setup and retention.

SHA-256 `a29cfb2fd9debf6220b6d4f5b5842c500ba372b12efd84b0f51ec4f71bebbba5`.

**04** `app/src/Codeunits/GSOJobQueue.Codeunit.al`

codeunit 73030593 "GSO Job Queue". Read 52 lines. M05, M10, M19, M21, M22. Lifecycle dispatch and mode handling.

SHA-256 `583d3b78ebd57102310d97285221ccc162fe3d25361e5086501828437a0be2a7`.

**05** `app/src/Codeunits/GSOMath.Codeunit.al`

codeunit 73030586 "GSO Math". Read 65 lines. M15, M28. Math and Safety Stock/ROP.

SHA-256 `c0f310eb5f4ed2cdac427cf44d928b9086d80f70a88c6cc9f43cbdf0c88fc131`.

**06** `app/src/Codeunits/GSOPlanningProvider.Codeunit.al`

codeunit 73030592 "GSO Planning Provider". Read 271 lines. M02, M04, M05, M18, M25, M26, M29. Provider, Calculators, Permissions.

SHA-256 `9920d814cedc9c946facc55a927521e94c8aa4626776bdeeb7cc15f58cf7dd60`.

**07** `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al`

codeunit 73030590 "GSO Policy Advisor". Read 292 lines. M01, M05, M09-M11, M17, M25. Policy Advisor and Run All.

SHA-256 `2bbe8d19fbe4d23f02eaa8a9440cf86d7fa41bbe9efed5f402e1f06f66e62ff4`.

**08** `app/src/Codeunits/GSOReorderPoint.Codeunit.al`

codeunit 73030588 "GSO Reorder Point". Read 331 lines. M01, M04, M05, M08-M10, M16, M17, M23, M25. Safety Stock/ROP, Run All, Calculators.

SHA-256 `ada14719b37b9d950764d8378752d05d0432c9f41db1c470678a8bf7ca146e27`.

**09** `app/src/Codeunits/GSORunAll.Codeunit.al`

codeunit 73030591 "GSO Run All". Read 400 lines. M01, M04, M05, M08-M10, M16, M23-M26. Run All and Page tests.

SHA-256 `30527108b6ce74fd2e3b0c1bca7045f6244f9cc7b25a417a20f181a7ad57ebc1`.

**10** `app/src/Codeunits/GSOSafetyStock.Codeunit.al`

codeunit 73030587 "GSO Safety Stock". Read 297 lines. M01, M05, M08, M10, M15, M17, M23, M25, M28. Safety Stock/ROP and Math.

SHA-256 `f15975171fde1e40342110ea388a3391171b2575e478c96201cadda27a33d695`.

**11** `app/src/Codeunits/GSOTelemetry.Codeunit.al`

codeunit 73030596 "GSO Telemetry". Read 152 lines. M02, M19, M24, M29. Lifecycle dispatch and worksheet paths.

SHA-256 `6ad3a0763e36380cc17a3a533e72976d58f1acbe790d1e7f2523f643868ae3ca`.

**12** `app/src/Codeunits/GSOUpgrade.Codeunit.al`

codeunit 73030595 "GSO Upgrade". Read 128 lines. M02, M06, M21. Lifecycle helpers and tags.

SHA-256 `dea1079d07ffe8f7286785152cc3cfbd3f24ff34e09e0d5a84d4bde51a5e681b`.

**13** `app/src/Enums/GSOCalculationType.Enum.al`

enum 73030575 "GSO Calculation Type". Read 35 lines. M04, M10, M25. Log type assertions in calculator and provider tests.

SHA-256 `660a432a6e49f143e0bc190e4f746a30f30812998e5b16da385a65089a3e5c0b`.

**14** `app/src/Enums/GSOCostSource.Enum.al`

enum 73030579 "GSO Cost Source". Read 23 lines. M05, M09, M16. EOQ cost-source tests.

SHA-256 `24e7d68067c39889896ef3ab6a636f7cbb701d917c796bd028b93206ca5dfc5f`.

**15** `app/src/Enums/GSOEOQWriteTarget.Enum.al`

enum 73030578 "GSO EOQ Write Target". Read 19 lines. M04, M05, M16, M24. EOQ and provider target tests.

SHA-256 `18e2fc8438cfd184ab0d4e58864105ea8628adc99b43f1d7e5d96000cf0a832b`.

**16** `app/src/Enums/GSOPolicyRecommendation.Enum.al`

enum 73030577 "GSO Policy Recommendation". Read 31 lines. M05, M09, M11, M25. Policy Advisor and Run All.

SHA-256 `e9afa411b5d201dcf5114199a1d5ecbb86ddb8e9ed50bf3bc17af12b47c31fa6`.

**17** `app/src/Enums/GSOResultCode.Enum.al`

enum 73030576 "GSO Result Code". Read 68 lines. M05, M07, M16, M23, M24, M25. All calculation outcome suites.

SHA-256 `a0fc7e0fc992d5e66910852ee89f91e5071059cdfea62523ffc2d079c904f6c2`.

**18** `app/src/PageExtensions/GSOItemCardExt.PageExt.al`

pageextension 73030575 "GSO Item Card Ext" extends "Item Card". Read 160 lines. M05, M15, M23, M27. Page surrogate and calculator tests.

SHA-256 `f84d8708a4e136d3bf0329aa52301c4b0ed377b18038123fe0fff2221911ba8a`.

**19** `app/src/PageExtensions/GSOItemListExt.PageExt.al`

pageextension 73030576 "GSO Item List Ext" extends "Item List". Read 108 lines. M01, M10, M27. Page filter tests and marked bulk tests.

SHA-256 `4c55a40ae88d4d9cf5166baad139262fc42359308e094b7fd72c50bf64ecb7bd`.

**20** `app/src/Pages/GSOCalculationLog.Page.al`

page 73030576 "GSO Calculation Log". Read 106 lines. M24, M25. Page read-only audit log tests.

SHA-256 `4995da334222d439624b3eca380c32095065084ef00077b678a92e33ad435650`.

**21** `app/src/Pages/GSOPlanningWorksheet.Page.al`

page 73030577 "GSO Planning Worksheet". Read 308 lines. M01, M05, M24, M25, M27, M28. Page worksheet tests and Run All.

SHA-256 `38d622c136ce173232abc8f63d44687cece20954b682843b9f9e529f15e04666`.

**22** `app/src/Pages/GSOSetup.Page.al`

page 73030575 "GSO Setup". Read 250 lines. M02, M14, M17, M19, M22, M27, M29. Page and Lifecycle setup/navigation.

SHA-256 `e48f43872c823cf189fa62add25e5b40107d490b396b5dcb834bdab45f956d76`.

**23** `app/src/PermissionSets/GSO.PermissionSet.al`

permissionset 73030575 GSO. Read 16 lines. M02, M14. Lifecycle admin permission metadata.

SHA-256 `122c3d219458613f590b87187bf27a9cae4dcfc505338c0cfbbd14221acaa3ad`.

**24** `app/src/PermissionSets/GSOUser.PermissionSet.al`

permissionset 73030576 "GSO - User". Read 38 lines. M02, M14, M27. Lifecycle grant metadata and mocked planner role.

SHA-256 `16009afcc83386d6c5a7083c9c31b02f8ea79ddab57253b51216c53ff1913dfe`.

**25** `app/src/TableExtensions/GSOItemExt.TableExt.al`

tableextension 73030575 "GSO Item Ext" extends Item. Read 28 lines. M06, M15, M28. Page fields and Safety Stock/ROP.

SHA-256 `1bf11a698416a444c5cd1a1251413061e21e32267fe491e6d0edd7ae4aeb0005`.

**26** `app/src/Tables/GSOCalculationLog.Table.al`

table 73030576 "GSO Calculation Log". Read 161 lines. M02, M04, M06, M10, M19, M24-M26. Calculator logs, Lifecycle retention.

SHA-256 `260a49c796e74b481016d0cb17205c9202b788f6d87753074657cfeca26f99e7`.

**27** `app/src/Tables/GSOPlanningProposal.Table.al`

table 73030577 "GSO Planning Proposal". Read 110 lines. M01, M05, M24, M25. Run All proposals and Page tests.

SHA-256 `001d9ce585b1635095484227c6244c46ec8eb37a4bd8c9d68be416e4032c0869`.

**28** `app/src/Tables/GSOSetup.Table.al`

table 73030575 "GSO Setup". Read 191 lines. M02, M06, M08-M09, M14-M18, M21, M28. Lifecycle defaults and calculator setup cases.

SHA-256 `ce28c069a2a3cfe51242826f4ba10bf0ca951f5b06928568648880b7b7a6972e`.

### Demo app (5 AL files)

**29** `demo/src/GSODemo.PermissionSet.al`

permissionset 60200 "GSO Demo". Read 13 lines. M03. Independent demo entry authorization pending.

SHA-256 `b614732dd2e2f7dcf4ef8cef9d8145715ed36e2b1f26693ec4268d447a43f1c8`.

**30** `demo/src/GSODemoData.Codeunit.al`

codeunit 60200 "GSO Demo Data". Read 148 lines. M03. Environment denial and posting recovery pending.

SHA-256 `e4691e143764bfee71478668bd3d401062c478d8a867ce5a577b5439c422dcba`.

**31** `demo/src/GSODemoSetupExt.PageExt.al`

pageextension 60200 "GSO Demo Setup Ext" extends "GSO Setup". Read 68 lines. M03. UI confirmation and denial path review.

SHA-256 `cd6e76115dd324a5bb2aeee95a641d6a38ff3df09e6c15058af290849626cc5b`.

**32** `demo/src/GSOTestData.Codeunit.al`

codeunit 60201 "GSO Test Data". Read 412 lines. M03, M07, M13, M16. Receipt, return, constraints and SKU fixtures.

SHA-256 `35168fa2a1881a5eb395da20bd75314e686e9c3515d01c02c9c427674ce1fbab`.

**33** `demo/src/GSOTestHistoryProfile.Enum.al`

enum 60200 "GSO Test History Profile". Read 18 lines. M03, M11, M13. Deterministic demand profile fixture review.

SHA-256 `b7ff2beda5076134b7741772081302c1f0461989f72da3dea58d87a5220af0a5`.

### Test project (12 AL files)

**34** `test/src/GSOCalculatorTests.Codeunit.al`

codeunit 50201 "GSO Calculator Tests". Read 729 lines, 25 tests. M04, M07-M09, M16, M18, M27. Item-journal posting and core/integration assertions.

SHA-256 `7bdf19488a1c18a7371fad2cac7abe773cfc2c9da58d51536eceeec069496a80`.

**35** `test/src/GSODemandStatsTests.Codeunit.al`

codeunit 50203 "GSO Demand Stats Tests". Read 560 lines, 31 tests. M05, M07, M11-M13, M17-M18, M25, M27. Calendar, receipts, demand, cache and thresholds.

SHA-256 `17c09ecb65977cdb2eb17a9fc7ee730a4dfbe82c39e705681108bee69dc4f325`.

**36** `test/src/GSOEOQTests.Codeunit.al`

codeunit 50205 "GSO EOQ Tests". Read 467 lines, 22 tests. M01, M05, M09, M16, M17, M24, M25, M27. Costs, modifiers, eligibility, targets and log.

SHA-256 `3c99a6605edc7f1778a0ddcd3b9ddecd0faf668970f484a10069535002a90574`.

**37** `test/src/GSOLifecycleTests.Codeunit.al`

codeunit 50209 "GSO Lifecycle Tests". Read 411 lines, 20 tests. M02, M06, M10, M14, M19, M21, M22, M27. Dispatch, tags, registration and grants.

SHA-256 `8a6bf2790ea68790f4f7e1a6ff25934ef48f5653de0248ae33941d40df14c276`.

**38** `test/src/GSOMathTests.Codeunit.al`

codeunit 50200 "GSO Math Tests". Read 72 lines, 7 tests. M15, M28. Square root, continuous Z-score and clamp.

SHA-256 `506d7822a34614c88b6b7f61ee9436e0d51cada4eccc97f794f9257a7d09cc47`.

**39** `test/src/GSOPageTests.Codeunit.al`

codeunit 50210 "GSO Page Tests". Read 529 lines, 24 tests. M01, M14, M22, M24, M27, M29. Item List, worksheet, Setup and Item Card surrogates.

SHA-256 `3cf83737a7bc1021d63fbe8faf11cb8d691ce4e280847562dc8254513ab01ade`.

**40** `test/src/GSOPermissionTests.Codeunit.al`

codeunit 50211 "GSO Permission Tests". Read 80 lines, 2 tests. M02, M14, M27. Mocked planner Run All and direct provider.

SHA-256 `d263afe0030b1652d9da03fdc4e3c613f05cb7ddfc9d1d4708b1949f018bbb76`.

**41** `test/src/GSOPlanningProviderTests.Codeunit.al`

codeunit 50208 "GSO Planning Provider Tests". Read 369 lines, 16 tests. M02, M04, M05, M18, M27. AtSKU, native SKU, eligibility, cache and log cases.

SHA-256 `f2ec1ec52ffdd3e3e0bd2c0bcbbdd8af650cf29827842a50b3fdcb5da22e665f`.

**42** `test/src/GSOPolicyAdvisorTests.Codeunit.al`

codeunit 50206 "GSO Policy Advisor Tests". Read 520 lines, 22 tests. M05, M09, M11, M17, M25, M27. ADI/CV2, policy switches, advice results.

SHA-256 `bfd0226b1a42a0a48a729b4a104645252f22429b157e7e11eae933cfa146ff57`.

**43** `test/src/GSORunAllTests.Codeunit.al`

codeunit 50207 "GSO Run All Tests". Read 621 lines, 25 tests. M01, M04-M05, M08-M10, M16, M23-M25, M27. Marks, chain, order-up-to, previews and selection.

SHA-256 `4b7726baf3b98b2f36597e7b80bcc05ff2f4f489f1932587c9a0f93144e8d78c`.

**44** `test/src/GSOSafetyStockROPTests.Codeunit.al`

codeunit 50204 "GSO Safety Stock ROP Tests". Read 809 lines, 42 tests. M01, M05, M08, M15-M17, M23, M25, M27, M28. Buffer and ROP math, inputs, write switches and logs.

SHA-256 `762f31ce1c2f3fc711214c62c263188a55a424ec67755c98600d55adf75011f7`.

**45** `test/src/GSOTestLibrary.Codeunit.al`

codeunit 50202 "GSO Test Library". Read 224 lines, 0 tests. M01, M02, M07, M11-M13, M18, M27. Shared mocks, cache reset and log helpers.

SHA-256 `afc84322f94898e18790eada3a8b6041b1ab17362817231ef2991b7466514e0a`.

## 6. Repository integrity and delivery

**Repository root** `C:/GMSOFT/OneDrive - Gmsoft/GMSOFT-ISV/10-AppSource-Live/Free/Inventory Planning/source`.

| Baseline measure | Value |
| --- | --- |
| Baseline at | 2026-12-05T20:39:46.363Z |
| Branch and HEAD | main, `0e619d94ecba24dddf4f543b2b2465a5c0c49504` |
| Staged diff SHA-256 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (0 bytes) |
| Unstaged diff SHA-256 | `f9dadfb4b5b257fe79ea7e9aad54a7a01c6b6eedb5b3844b68281a5a2b872e99` (107,064 bytes) |
| Index file SHA-256 | `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447` |
| Git index entries SHA-256 | `9ae78f571aef4cb3ddd2ebf5b8912905e0b5c85f5f2f378ecb3cb71d528486f7` |
| Baseline working copy | 26 modified, 2 tracked deletions and 14 nonignored untracked paths. |
| Tracked/nonignored worktree entries | 89 entries. 87 regular hashes and 2 recorded pre-existing deletions. |
| Ignored scope | 18 additional hashed files (configuration and selected packages). 59 other ignored cache/build entries were inventoried by path. |
| AL gate | 45 listed and 45 found. All raw SHA-256 values matched the master before analysis. No extra AL path. |

Git ran with optional locks disabled and the repository ignore rules. The first Git status command warned about an inaccessible optional user-level ignore file. Repository-scoped status returned the same paths and conservatively includes files that a user-level rule might hide. The five inherited LF/CRLF conversion warnings were recorded. No input files were normalized. No in-scope symlinks, unreadable files or unexpected missing paths were found. Existing tracked deletions were `docs/user-guide.md` and `docs/user-test-manual.md`.

Pre-report integrity check **PASS** at 2026-12-05T20:59:39.280Z. HEAD, branch, index SHA-256 and entry state, staged and unstaged binary diff fingerprints, porcelain paths and every baseline file state matched. The 45 AL fingerprints matched independently against the master ledger.

Post-creation integrity check **PASS** at 2026-12-05T21:00:51.254Z. The final comparison found the same baseline branch, HEAD, index, diff fingerprints, status and 105 existing file hashes, including all 45 AL files. The only added paths were the two verification reports. This checkpoint was recorded in the report pair, followed by a repeat comparison of the finalized outputs.

Verification outputs are `docs/audits/Inventory-Planning-Product-Audit-Codex-Phase3-Verification-2026-12-05-205939.md` and `docs/audits/Inventory-Planning-Product-Audit-Codex-Phase3-Verification-2026-12-05-205939.pdf`. ReportLab rendered the PDF locally from the Markdown. PDF text extraction matched all report content, including the 29 findings and 45 ledger records. Poppler renders support layout inspection of every page.
