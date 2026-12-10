# Inventory Planning

**Independent product audit**

GMSOFT Limited · Business Central extension · 2.0.0.0

**Release verdict · FAIL**

**Provisional score · 51.2 / 100**

Evidence bounds 42.25-59.75 · 82.5% of weighted criteria evidenced

**Source coverage · 45 / 45 AL files · 10,651 lines · 236 test procedures reviewed**

Codex · bc-product-auditor v1.1 · 5 December 2026 · Europe/London

Branch main · 0e619d94ecba24dddf4f543b2b2465a5c0c49504 · audited working tree

## Contents

1. [Executive summary](#1-executive-summary)
2. [Architecture and workflows](#2-architecture-and-workflows)
3. [Findings](#3-findings)
4. [Product, engineering and validation assessment](#4-product-engineering-and-validation-assessment)
5. [Market and Tier-1 benchmarking](#5-market-and-tier-1-benchmarking)
6. [Weighted score and release gates](#6-weighted-score-and-release-gates)
7. [Prioritized roadmap](#7-prioritized-roadmap)
8. [Evidence and AL coverage ledger](#8-evidence-and-al-coverage-ledger)
9. [Source integrity and report delivery](#9-source-integrity-and-report-delivery)

## 1. Executive summary

**Release gate failed on bulk authorization.** An Item List user can confirm a run for the visible filtered set, after which the calculators replace filters on Item Type, Blocked and Exclude from Planning. Depending on the filter, the run can apply planning changes across substantially more items than the user confirmed. The code commits each 100 items. The same filter replacement affects the bulk advisor and worksheet-load scope. See F01.

An existing Marketplace offer and the cached 1.29.1.0 package identify an installed app with a different app ID from 2.0.0.0. The repository records an intentional new submission identity. Serving existing customers requires an explicit same-ID update or a validated transition, including setup, log history, item extension values, dependent apps, permission assignments and jobs. See F02. [Current Marketplace offer](https://marketplace.microsoft.com/en-us/product/PUBID.gmsoftlimited1760036575353%7CAID.inventory-planning%7CPAPPID.16b338f4-22c0-4426-8d1b-946290d76d30) · [Microsoft Marketplace app identity FAQ](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission-app-identity)

The product has a clear entry-level use case. It turns known, posted item demand into explainable, editable planning parameters inside Business Central. The shared engine, native fields, per-item exclusion, opt-in policy writes, temporary worksheet and tiered permission sets are strengths. Several paths need stronger protections before unattended writes or planning-time overrides can be relied on. The highest-priority cases are standard planning for users who lack GSO permissions, reorder point when safety stock is protected, invalid policy transitions, make-to-order EOQ and planning-time Maximum Qty. handling.

The audit reviewed the complete current app, demo and test AL source, including untracked changes. It confirmed findings through source traces, current Microsoft documentation and cached Business Central 29.0.54011.56136 source and symbols. The audit used static verification. AL compilation, Business Central test execution, integration runs, upgrade execution, production telemetry and performance measurements remain open evidence gates. The score reflects this scope and the rubric in section 6.

## 2. Architecture and workflows

### Product boundary and operating assumptions

The audited app is GMSOFT Limited Inventory Planning, version 2.0.0.0, app ID 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5. The production and demo manifests require platform and application 29.0.0.0. All three projects target AL runtime 18.0. Production has no explicit ISV dependencies. The demo depends on Inventory Planning 2.0.0.0. Tests depend on it plus Microsoft Library Assert, Any, Permissions Mock and Application Test Library. The test manifest uses platform 1.0.0.0 with application 29.0.0.0. The publisher positions this as a free cloud add-on for Business Central distributors, purchasers and manufacturers. The published site documents item-level scope. The manifest declares en-US, en-GB, de-DE, el-GR, es-ES, fr-FR and it-IT. Sales geographies and the new Marketplace offer's availability were unverified. [GMSOFT product page](https://gmsoftdynamics.com/apps/free/inventory-planning/) · [Microsoft AL runtime matrix](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-choosing-runtime)

An Item Ledger Entry quantity is in base units. Calculations aggregate by item across locations and variants and use posting dates and the session Work Date. Same-day positive sales entries offset outbound sales. Optional manufacturing and assembly consumption are treated as demand. The mean and sample deviation include calendar days with zero demand. ADI is the number of calendar days per positive-demand day. CV² uses positive-demand quantities. Purchase lead time comes from receipt lines in a two-year window or from the Item Lead Time Calculation and setup fallback. Manufactured and assembled items use formula or fallback. Work Date can differ from today, including in evaluation companies and manually dated sessions.

### Planning calculation and write paths

| Workflow | Entry and data flow | Persistent effect and controls |
| --- | --- | --- |
| Initialize and configure | GSO Install creates one setup per company, registers retention and Manual Setup, and seeds upgrade tags. GSO Setup exposes business switches. | Defaults enable writing safety stock, reorder point, EOQ and maximum inventory. Automatic policy update and dynamic supply start off. Log History starts on. |
| Calculate a single item | Item Card calls GSO Safety Stock, GSO Reorder Point, GSO EOQ, GSO Policy Advisor or GSO Run All. Demand Statistics and Math support calculations. | Validated Item changes and per-attempt log rows, subject to flags. GSO Run All advises, calculates safety stock, calculates EOQ, then calculates reorder point and conditionally writes maximum inventory. |
| Apply to a batch | Item List scope comes from marks or filters. GSO Run All and the bulk calculators traverse eligible items. | Interactive Run All confirms an item count. Bulk code commits every 100 visited items. Advisor can update policy when enabled. F01 and F11 qualify the scope and recovery behavior. |
| Review a worksheet | Load Items builds temporary GSO Planning Proposal rows. Calculators preview without applying or creating calculation-log rows. Apply Selected reruns the calculators. | Current/proposed columns and a reorder point variance summary. Apply updates Item records and log, rereads current columns and clears selection. Preview and committed outcomes can diverge. |
| Run a scheduled calculation | Setup creates an on-hold daily 03:00 Job Queue Entry. GSO Job Queue dispatches ALL, SAFETYSTOCK, REORDERPOINT, EOQ or ADVISOR. | Standard Job Queue owns activation and recurrence. Blank selects ALL. Unknown values error before calculator dispatch. No persistent application run ID or restart checkpoint. |
| Supply at planning time | BC 29 Planning-Get Parameters 99000855 raises OnAtSKUOnAfterCopyFromItem on its Item fallback path. GSO Planning Provider calculates or returns a session cache hit. | The subscriber assigns safety stock, reorder point and some reorder quantities to a buffer, with no Item/SKU write. Base BC may overwrite or normalize the buffer. A fresh computation can log a Dynamic Supply row. |
| Maintain and upgrade | Calculation Log is a read-only history page. GSO Upgrade uses company-scoped tags and routines for defaults and older job IDs. | Admins can maintain log data. Retention must be configured. The new App ID creates a separate lifecycle. |
| Seed demo or test data | Optional demo project adds actions for seven GSODEMO items and a second deterministic T-* fixture set. | Uses BC posting APIs for journals and purchase receipts. Commits at item boundaries and uses item existence for reruns. Separate AL test project also has direct fixture inserts and standard posting tests. |

### Planning invariants

Safety stock uses a continuous inverse-normal Z-score and the square root of lead-time-weighted demand variance plus squared demand times lead-time variance. Reorder point is demand during lead time plus the selected buffer, subject to cap handling. EOQ annualizes mean daily demand over 365 days and applies Wilson's formula, a months cap, rounding and selected Item order modifiers. The advisor derives a demand pattern from ADI and CV². The target reordering policy determines which standard fields affect BC planning. The key controls to preserve are a confirmed item set, the actual retained or supplied buffer, valid and coherent policy parameters, and reproducible records of applied changes. [Business Central planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters) · [BC planning functionality and Missing SKU Planning Policy](https://learn.microsoft.com/en-us/dynamics365/business-central/production-about-planning-functionality)

## 3. Findings

**17 confirmed static findings · 1 Critical · 7 High · 8 Medium · 1 Low.** Confidence describes the strength of the evidence for the stated behavior. Runtime outcomes, impacts requiring specific tenant settings and validation prerequisites are identified where they matter.

| ID | Severity | Area | Short title |
| --- | --- | --- | --- |
| F01 | Critical | Scope authorization | Bulk writes can escape the confirmed item filter |
| F02 | High | Upgrade | A new app ID breaks in-place continuity for existing installations |
| F03 | High | Permissions | Standard BC event execution can fail without GSO permission |
| F04 | High | Planning correctness | Run All uses an unwritten safety stock for reorder point |
| F05 | High | Planning control | Policy changes can commit before policy parameters are ready |
| F06 | High | Item eligibility | EOQ bypasses Skip Make-to-Order |
| F07 | High | Native planning integration | Dynamic supply can yield a different effective plan than it logs |
| F08 | High | Demo isolation | Demo actions can post to a production company |
| F09 | Medium | Lead time | Undone receipt lines contaminate lead-time history |
| F10 | Medium | Lot sizing | EOQ reports an infeasible order quantity as usable |
| F11 | Medium | Scheduled operations | Batch failures leave committed work with no app-level resume |
| F12 | Medium | Worksheet controls | Apply Selected counts attempts as updates |
| F13 | Medium | Telemetry privacy | Failed-job telemetry forwards free-form parameter text |
| F14 | Medium | Explainability | Fixed-length notes lose warnings or imply unsupported certainty |
| F15 | Medium | Configuration | A valid setup combination can disable all demand calculations |
| F16 | Medium | Deployment guidance | The BC 28 requirement is stale for this candidate |
| F17 | Low | Upgrade verification | The job migration matches and assigns the same object ID |

### F01 · Bulk writes can escape the confirmed item filter

**Critical · High confidence · Confirmed from app source, standard Item List and documented AL filter semantics.**

**Evidence and impact.** GSO Item List Ext GetScope uses SetSelectionFilter and falls back to CopyFilters for the single-row or filter-mode path. GSORunAllBulk counts that record and asks for confirmation. GSO Run All RunBulk copies the view, then replaces same-group Type, Blocked and Exclude filters with eligible values. The standard Item List uses Item and has no fixed SourceTableView that would prevent the conflicting user filter. For a list filtered to Blocked = Yes, Run All can show the blocked-item count in the prompt and write to unblocked inventory across the remaining filter, including an entire catalog when there is no other filter. The run can commit those changes in chunks. GSO Policy Advisor AdviseBulk uses the same scope logic and the Item List invokes it without confirmation, with writes possible if automatic policy updates are on. All three calculator bulk APIs and BuildProposals repeat the filter replacement. True multi-selection preserves the marks, limiting that particular path.

**Locations.** app/src/PageExtensions/GSOItemListExt.PageExt.al:32-78,100-106. App/src/Codeunits/GSORunAll.Codeunit.al:190-216,226-254. App/src/Codeunits/GSOPolicyAdvisor.Codeunit.al:163-191. App/src/Codeunits/GSOSafetyStock.Codeunit.al:185-214. App/src/Codeunits/GSOReorderPoint.Codeunit.al:234-263. App/src/Codeunits/GSOEOQ.Codeunit.al:212-241. BC29 ItemList.Page.al:57. [Record filter replacement](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-setcurrentkey-setrange-setfilter-getrangemin-and-getrangemax-methods) · [User filter group](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-filtergroup-method)

**Proposed fix.** Build an eligible intersection of the original effective view and the app eligibility rules without replacing user filters. Use the same item identities for count, confirmation and execution, and recheck eligibility before writes.

**Acceptance.** Filter to a blocked record, a Service record and an excluded record in separate cases, with eligible items in the same unrestricted category. Confirm each action. Expect zero out-of-scope writes and logs. Then test an ordinary filtered set, marked non-adjacent rows, zero results, cancel and more than 100 rows. Verify confirmed and attempted IDs. Existing GSO Page Tests exercise No. filters and decline, and GSO Run All Tests exercise marks and eligible exclusion. The conflicting eligibility-field filter is uncovered.

### F02 · A new app ID breaks in-place continuity for existing installations

**High · High confidence · Confirmed identity change and platform behavior. Customer transition is unverified.**

**Evidence and impact.** The public Inventory Planning listing and cached 1.29.1.0 manifest both use 16b338f4-22c0-4426-8d1b-946290d76d30. Current source and cached 2.0.0.0 use 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5. Git commit 38e8758 describes a new Marketplace submission. BC uses the app ID to identify global app versions and dependencies. The current ID has its own install and upgrade path. The documented migration covers four standalone calculators. It leaves existing unified-app setup, log, item extension data, dependencies and job/role transition unspecified. Previous and current packages share the same GSO object names and IDs. Coexistence and data transfer therefore require deployment evidence.

**Locations.** app/app.json:2-5; README.md migration section. App/AppSourceCop.json:5-7. App/src/Codeunits/GSOInstall.Codeunit.al:22-33. App/src/Codeunits/GSOUpgrade.Codeunit.al:17-21. [Current Marketplace offer](https://marketplace.microsoft.com/en-us/product/PUBID.gmsoftlimited1760036575353%7CAID.inventory-planning%7CPAPPID.16b338f4-22c0-4426-8d1b-946290d76d30) · [Marketplace identity and SaaS data moves](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission-app-identity)

**Proposed fix.** For an installed-base release, retain the published identity or specify a supported replacement path with export, reconcile, import, job retirement and a rollback checkpoint. Align the analyzer baseline and Marketplace listing with the chosen offer.

**Acceptance.** In a disposable BC cloud sandbox, start with the published identity in two companies with customized setup, log rows, item exclusions, service levels, enabled jobs and a dependent extension. Demonstrate the chosen rollout and reconcile records, jobs, permissions, dependency bindings and expected planning results. Verify the new-offer clean install separately when applicable.

### F03 · Standard BC event execution can fail without GSO permission

**High · High confidence · Conditional platform failure confirmed by subscriber attributes. Affected tenant roles require execution verification.**

**Evidence and impact.** Planning-Get Parameters invokes the automatic subscriber on its Item fallback path. GSO Planning Provider sets SkipOnMissingPermission to false. BC checks execution permission before entering the subscriber, where the setup switch is checked. A standard planning session that can reach this event but lacks execute permission on the provider can therefore error even while the provider is off. GSO Install uses the same flags on Manual Setup and retention refresh. GSO Telemetry subscribes to the shared Job Queue Error Handler with them. The BC29 error handler raises its event before finalizing the failed job and committing. A permission error there can interfere with error recovery for unrelated jobs. GSO roles cover the subscriber objects. Customers can also run standard BC workflows with roles that omit these objects.

**Locations.** app/src/Codeunits/GSOPlanningProvider.Codeunit.al:59-71,85-98. App/src/Codeunits/GSOInstall.Codeunit.al:41-60. App/src/Codeunits/GSOTelemetry.Codeunit.al:133-145. App/src/PermissionSets/GSOUser.PermissionSet.al:23-34. BC29 PlanningGetParameters.Codeunit.al:39-45 and JobQueueErrorHandler.Codeunit.al:60-63. [EventSubscriber permission semantics](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-eventsubscriber-attribute)

**Proposed fix.** Make optional cross-app subscribers safe for users without extension privileges. Document the least-privilege roles for planners, admins and scheduler identities. Preserve an explicit diagnostic path for opted-in users when dynamic values are unavailable.

**Acceptance.** With native BC rights and no GSO role, run standard planning on an item with no real SKU with the provider on and off. Open Manual Setup, refresh retention permissions and exercise an unrelated Job Queue error. Verify base behavior completes. With the intended GSO role, verify the opted-in integration, logging and setup registrations. Existing permission tests assign a full base role plus GSO and call the provider directly.

### F04 · Run All uses an unwritten safety stock for reorder point

**High · High confidence · Confirmed by tracing setup flags and the BC29 Item fields.**

**Evidence and impact.** Safety Stock computes and returns OK even when Write Safety Stock to Item is off. Run All passes that computed number as a reorder point override and the worksheet follows the same logic. For steady demand of 10 per day, 7-day lead time and a retained manual buffer of 100, the app can write reorder point 70 because the computed buffer is zero. The intended planning input with the retained buffer is 170. BC29 Item validation does not enforce that relationship. AtSKU can normalize the invalid pair by increasing the reorder point to 100, still below 170. Replenishment can trigger late. The reverse mismatch can cause excess when a larger computed buffer is never written.

**Locations.** app/src/Codeunits/GSORunAll.Codeunit.al:56-77,271-284,305-314. App/src/Codeunits/GSOSafetyStock.Codeunit.al:86-108,166-173. App/src/Codeunits/GSOReorderPoint.Codeunit.al:110-132,186-192. BC29 Item.Table.al:497-503 and PlanningGetParameters.Codeunit.al:260-286.

**Proposed fix.** Calculate and show planned writes against the buffer the selected entry point will actually retain or supply. Validate the final safety stock, reorder point and maximum inventory together.

**Acceptance.** Exercise Apply Safety Stock on and off with held values above and below the calculated result, zero valid safety stock and Include Safety Stock off. Assert preview, persisted pair, Run All log component and actual planning buffer.

### F05 · Policy changes can commit before policy parameters are ready

**High · High confidence · Confirmed state transition. BC29 requires policy-dependent fields to drive the expected replenishment.**

**Evidence and impact.** Policy Advisor writes a recommendation after demand classification. It never requires a complete parameter set for the target policy. Run All calls it before SS, EOQ and ROP, and a business skip returns normally. A perishable, frequent-demand item on Lot-for-Lot with Maximum Inventory 0 can move to Maximum Qty. even when EOQ cannot calculate because unit cost is zero. Run All then leaves the maximum at zero. Standalone Advise, including scheduled ADVISOR, can perform that policy-only transition even with adequate demand. The setup permits opt-in and the log records the recommendation and Applied flag, with no prior policy or Include Inventory value. BC's Reordering Policy validation also changes Include Inventory.

**Locations.** app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al:82-98,141-156,230-250,259-282. App/src/Codeunits/GSORunAll.Codeunit.al:56-77,98-145. App/src/Codeunits/GSOEOQ.Codeunit.al:147-185. BC29 Item.Table.al:1608-1623. [BC reordering policy requirements](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters)

**Proposed fix.** Check the complete desired state before changing policy. Keep advice available when application is unsafe and capture prior plus final planning fields for each applied change.

**Acceptance.** Exercise Maximum Qty. and Fixed Reorder Qty. transitions with missing cost, missing lead time, write switches off and existing manual controls. A transition applies only when the intended final policy can actually drive planning. Confirm the prior state is recoverable from audit evidence.

### F06 · EOQ bypasses Skip Make-to-Order

**High · High confidence · Confirmed branch omission in the enabled persistent path.**

**Evidence and impact.** Setup describes Skip Make-to-Order as shared. Safety stock, reorder point, policy advice and the dynamic provider use the shared classifier for Manufacturing Policy = Make-to-Order or Reordering Policy = Order. GSO EOQ checks inventory type, Blocked and Exclude only. With cost and demand, EOQ can write Reorder Quantity or overwrite Order Multiple on protected items from Item Card, Run All, the worksheet or the EOQ schedule. The Order Multiple target can change an independently controlled order modifier even where fixed reorder quantity is irrelevant.

**Locations.** app/src/Pages/GSOSetup.Page.al:46-49. App/src/Codeunits/GSODemandStatistics.Codeunit.al:242-254. App/src/Codeunits/GSOEOQ.Codeunit.al:63-106,119-141,324-341. App/src/Codeunits/GSORunAll.Codeunit.al:62-77,274-286. App/src/Codeunits/GSOJobQueue.Codeunit.al:35-45.

**Proposed fix.** Make EOQ honor the same eligibility rule, or explicitly scope the option and clearly protect modifier writes for those items. Reuse the shared classifier and result code.

**Acceptance.** For both make-to-order markers, assert the documented outcome with the switch on and off across preview, Item Card, Run All, EOQ job and both write targets. With the guard on, verify no planning field changes and the skip appears in the log when enabled.

### F07 · Dynamic supply can yield a different effective plan than it logs

**High · High confidence · Confirmed using BC29 AtSKU source and GSO output/log fields. Requisition-line outcomes remain unexecuted.**

**Evidence and impact.** GSO writes a fresh safety stock and capped reorder point but leaves Maximum Inventory unchanged. With Maximum Qty., a stored maximum of 50 and computed safety stock of 80, GSO can supply and log reorder point 50. AtSKU then raises the reorder point to 80 and resets Maximum Inventory to zero. When base BC selects its missing-SKU Lot-for-Lot fallback, the base code can clear all three supplied fields after this event. GSO meanwhile logs pre-normalization values as supplied. Run All can compute a new order-up-to level. The two methods have distinct behavior for identical history and item settings.

**Locations.** app/src/Codeunits/GSOPlanningProvider.Codeunit.al:59-77,112-130,226-236,250-269. App/src/Codeunits/GSOReorderPoint.Codeunit.al:199-210. App/src/Codeunits/GSORunAll.Codeunit.al:70-77,98-120. BC29 PlanningGetParameters.Codeunit.al:44-70,88-91,221-257,260-286. [Missing SKU Planning Policy](https://learn.microsoft.com/en-us/dynamics365/business-central/production-about-planning-functionality)

**Proposed fix.** Apply policy-aware parameter sets with a coherent Maximum Qty. limit or use the stored settings when a coherent set is unavailable. Trace final effective values or document and clearly label the logged values as pre-normalization.

**Acceptance.** Run real planning for fixed quantity, Maximum Qty. with a low stored cap, Lot-for-Lot, missing-SKU fallback and a real SKU. Verify effective buffer and replenishment quantity, preserve real SKU data, and reconcile the log to what BC used. Current tests call AtSKU for fixed-quantity items and verify real SKU preservation.

### F08 · Demo actions can post to a production company

**High · High confidence · Confirmed for the separately installed demo project.**

**Evidence and impact.** The demo UI uses a confirmation and the demo permission set grants codeunit execution. Neither codeunit enforces a sandbox or demonstration-company boundary before inserting items and posting. With BC posting permissions, a production installation can create purchase and sales history, stock, a location and a SKU. Early items commit before later items, and T-RCPT invokes standard purchase posting. Deactivation or uninstall cannot remove posted ledger effects.

**Locations.** demo/src/GSODemoSetupExt.PageExt.al:15-58. Demo/src/GSODemo.PermissionSet.al:7-12. Demo/src/GSODemoData.Codeunit.al:30-44,70-92,133-146. Demo/src/GSOTestData.Codeunit.al:34-54,174-188,209-239,368-410.

**Proposed fix.** Enforce an eligible sandbox or approved disposable company in the codeunits before the first write. Keep demo deliverables out of the Marketplace app and track completion for the multi-step receipt fixture.

**Acceptance.** Verify denial before any Item, journal or document write in a disallowed environment. In a disposable sandbox, interrupt receipt creation and confirm rerun recovers or diagnoses partial fixtures without duplicate postings.

### F09 · Undone receipt lines contaminate lead-time history

**Medium · High confidence · Confirmed against the BC29 undo-receipt path.**

**Evidence and impact.** ComputePurchaseLeadTime samples every matching Item-type receipt line with a valid order/posting pair. It omits Correction, quantity, vendor and location criteria. The standard Undo Purchase Receipt Line routine copies dates to a negative correction line and marks the original corrected. The app can count both as observations. Canceled receipts and split receipts distort the mean and deviation used by safety stock and reorder point. Cross-vendor pooling and single-line samples reduce confidence.

**Locations.** app/src/Codeunits/GSODemandStatistics.Codeunit.al:154-175,184-225,469-475. Test/src/GSOTestLibrary.Codeunit.al:157-171. BC29 PurchRcptLine.Table.al:685-710 and UndoPurchaseReceiptLine.Codeunit.al:126-145,420-438.

**Proposed fix.** Define an eligible observation, with correction, quantity, sample-count and partial-receipt rules. Use fallback with a confidence note when usable data is sparse.

**Acceptance.** Compare 5-, 7- and 9-day receipts with a corrected receipt, an undo row, a zero line, a split order and an out-of-range posting. Assert eligible samples and logged source, with at least one posted case. Current mocks omit quantity and correction state.

### F10 · EOQ reports an infeasible order quantity as usable

**Medium · High confidence · Confirmed from modifier sequence and BC29 Item fields.**

**Evidence and impact.** ApplyOrderModifiers raises to minimum, rounds up to a multiple and rounds down from maximum to a multiple. It never rechecks the minimum. With minimum 55, maximum 60 and multiple 25, the result can be 50 with Cap Applied. The app can write that value or use it in the order-up-to calculation. BC29 stores the order modifiers independently. The months cap can also be exceeded by rounding or a higher minimum. Current tests explicitly preserve rounding and minimum precedence, which should be clear in setup guidance.

**Locations.** app/src/Codeunits/GSOEOQ.Codeunit.al:87-112,192-205,273-294. App/src/Pages/GSOSetup.Page.al:102-108. BC29 Item.Table.al:1459-1493.

**Proposed fix.** Check the feasible interval and configured step before returning a usable value. Surface an incompatible-modifiers outcome and define the precedence of the demand cap.

**Acceptance.** Verify a feasible combination, the 55/60/25 conflict, maximum below one multiple and a fractional case with both rounding modes. Infeasible cases preserve planning values and explain the conflicting fields.

### F11 · Batch failures leave committed work with no app-level resume

**Medium · High confidence · Confirmed transaction boundaries. Actual retry timing depends on Job Queue configuration.**

**Evidence and impact.** Every batch commits at 100 visited records. An error after a checkpoint can leave earlier planning changes and calculation rows committed while the job reports failure. Retry starts from the set again. Setup can create another recurring entry each time and assigns no job category to serialize overlapping planning writes. The calculation log has no job or run ID. A planner may struggle to reconcile a partial execution or identify duplicates.

**Locations.** app/src/Codeunits/GSORunAll.Codeunit.al:190-219. App/src/Codeunits/GSOSafetyStock.Codeunit.al:185-217. App/src/Codeunits/GSOReorderPoint.Codeunit.al:234-267. App/src/Codeunits/GSOEOQ.Codeunit.al:212-244. App/src/Codeunits/GSOPolicyAdvisor.Codeunit.al:163-195. App/src/Codeunits/GSOJobQueue.Codeunit.al:19-51. App/src/Pages/GSOSetup.Page.al:154-182. App/src/Tables/GSOCalculationLog.Table.al:15-149.

**Proposed fix.** Add run identity, applied/attempted/skipped counts and a recoverable checkpoint. Serialize conflicting jobs or detect conflicts and make schedule creation idempotent for the intended scope.

**Acceptance.** Fail item 101, inspect results and retry. Reconcile both attempts and prove no duplicate business changes. Test overlapping schedules and concurrent planner edits.

### F12 · Apply Selected counts attempts as updates

**Medium · High confidence · Confirmed from worksheet apply and refresh flow.**

**Evidence and impact.** ApplySelected increments Applied for each selected line even when the item was deleted, became excluded, all write switches are off or no calculation produced an applicable value. The page announces the count as updates and clears selection. Rerunning also applies the current setup and data without comparing materially changed results with the preview. When EOQ writes Order Multiple, the worksheet still displays current Reorder Quantity beside proposed EOQ. This can hide a skipped item or an unintended field change.

**Locations.** app/src/Codeunits/GSORunAll.Codeunit.al:32-54,265-303,387-399. App/src/Pages/GSOPlanningWorksheet.Page.al:79-88,155-185,253-274. App/src/Codeunits/GSOEOQ.Codeunit.al:324-341.

**Proposed fix.** Return item and field outcomes, explicit targets and actionable skip/conflict reasons. Refresh and reconfirm material differences before writing.

**Acceptance.** Change setup, modify, delete and exclude items between preview and apply in separate cases. Verify the counts, refresh or review behavior, and field comparisons for both EOQ targets. Existing tests prove the successful selected-line path.

### F13 · Failed-job telemetry forwards free-form parameter text

**Medium · High confidence · Confirmed payload path. Sensitive real-world values were unverified.**

**Evidence and impact.** Unknown modes error before calculator dispatch. The failure subscriber sends the parameter string after trim and uppercase as mode, regardless of whether dispatch accepted it. Session.LogMessage sends it to the extension publisher as SystemMetadata. A pasted reference or other sensitive text could leave the company through the expected error path.

**Locations.** app/src/Codeunits/GSOJobQueue.Codeunit.al:31-47. App/src/Codeunits/GSOTelemetry.Codeunit.al:129-150. App/app.json applicationInsightsConnectionString. [AppSourceCop AS0092](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0092) · [GMSOFT EULA telemetry clause](https://gmsoftdynamics.com/eula/)

**Proposed fix.** Emit allow-listed identifiers and a constant invalid-mode code. Validate publisher disclosures and retention against the actual telemetry schema.

**Acceptance.** Trigger an invalid mode with a unique synthetic string in an isolated test. Check that INVPL-0021 carries only the safe category. Verify expected mode codes for known values.

### F14 · Fixed-length notes lose warnings or imply unsupported certainty

**Medium · High confidence · Confirmed from note construction and calculator inputs.**

**Evidence and impact.** Safety stock and reorder point append explanations, trend text and the SKU notice, then truncate to 250 characters. A case with intermittent demand, trend and a SKU can lose later warnings. The worksheet stores the advisor note plus calculator result codes. The advisor says Maximum Qty. prevents expiry based solely on a nonblank Expiration Calculation. The order-up-to formula ignores remaining shelf life. A zero safety-stock explanation also claims perfect stability when an override at or below 50 gives Z = 0 under volatile demand.

**Locations.** app/src/Codeunits/GSOSafetyStock.Codeunit.al:91-105,240-258. App/src/Codeunits/GSOReorderPoint.Codeunit.al:122-129. App/src/Codeunits/GSODemandStatistics.Codeunit.al:58-61,337-354. App/src/Codeunits/GSOPolicyAdvisor.Codeunit.al:28-32,230-256. App/src/Codeunits/GSOMath.Codeunit.al:33-42. App/src/Tables/GSOCalculationLog.Table.al:145-148. App/src/Pages/GSOPlanningWorksheet.Page.al:99-117.

**Proposed fix.** Carry warnings as structured flags and show them in the worksheet and log. Describe shelf life as an input to the advice. Distinguish zero Z-score from stable demand.

**Acceptance.** Combine SKU, trend, cap and intermittent cases in each locale and check that all relevant warnings survive. Test volatile demand with a 50% override and verify a truthful explanation. Test the shelf-life wording against a short-dated stock example.

### F15 · A valid setup combination can disable all demand calculations

**Medium · High confidence · Confirmed settings and observation cardinality.**

**Evidence and impact.** History Window accepts 30-1,095 days. Min Demand Observations has a minimum of 3 and no cross-field maximum. A 30-day window with a minimum of 31 is accepted. Each day contributes at most one observation, so each demand-based calculator skips even for daily demand. This can leave a nightly job reporting completion with no useful updates.

**Locations.** app/src/Tables/GSOSetup.Table.al:21-33. App/src/Pages/GSOSetup.Page.al:26-33. App/src/Codeunits/GSODemandStatistics.Codeunit.al:101-119. App/src/Codeunits/GSOSafetyStock.Codeunit.al:148-156. App/src/Codeunits/GSOReorderPoint.Codeunit.al:160-171. App/src/Codeunits/GSOEOQ.Codeunit.al:147-158. App/src/Codeunits/GSOPolicyAdvisor.Codeunit.al:82-89.

**Proposed fix.** Validate the two fields together and diagnose pre-existing invalid settings before a write run.

**Acceptance.** Set 31 observations against a 30-day window in either edit order and with inherited data. Verify an actionable error. Verify that the 30-observation boundary works with daily demand.

### F16 · The BC 28 requirement is stale for this candidate

**Medium · High confidence · Confirmed by manifest and runtime documentation.**

**Evidence and impact.** README states BC 28 or later and suggests turning off dynamic planning for older environments. The manifest requires application and platform 29.0.0.0 and runtime 18.0. The product site and existing Marketplace listing say BC 29. The setting cannot change install requirements. Two tracked guides referenced by README and demo instructions were already deleted. The declared help endpoint and GitHub EULA URL remained unverified via public fetch.

**Locations.** README.md Requirements and Repository Layout. App/app.json help, platform, application and runtime fields. Demo/app.json and test/app.json. [Microsoft AL runtime matrix](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-choosing-runtime) · [Publisher’s BC 29 requirement](https://gmsoftdynamics.com/apps/free/inventory-planning/)

**Proposed fix.** Align source documentation, onboarding and submission metadata to the manifest. Restore or relink the acceptance and context-sensitive help guidance.

**Acceptance.** Verify a BC 29 install and the manifest's help routes in target locales. Verify a BC 28 prospect can identify the requirement from the current source documentation and listing.

### F17 · The job migration matches and assigns the same object ID

**Low · High confidence · Confirmed for the cached predecessor and current source.**

**Evidence and impact.** OldJobQueueCodeunitId returns 73030593, the current GSO Job Queue ID. The cached 1.29.1.0 predecessor uses 73030593 too. The tagged step performs ModifyAll from that ID to itself. The test uses that same starting ID and tests equality with the current one, so it succeeds without proving a move. Other historical versions and cross-identity continuity need separate evidence.

**Locations.** app/src/Codeunits/GSOUpgrade.Codeunit.al:49-72,116-126. App/src/Codeunits/GSOJobQueue.Codeunit.al:12-14. Test/src/GSOLifecycleTests.Codeunit.al:180-199. Cached 1.29.1.0 SymbolReference.json.

**Proposed fix.** Verify the historical ID map. Document stable identity and make any actual future migration test assert distinct old and new values.

**Acceptance.** Verify an existing 73030593 job keeps the correct target, parameters and recurrence. If a supported version used a different ID, prove conversion from that ID and preserve unrelated jobs.

### Hypotheses and missing evidence

| ID | Status | Observation and way to resolve it |
| --- | --- | --- |
| R01 | Cache design confirmed. Operational impact unmeasured | Demand Statistics and Planning Provider are SingleInstance with independent five-minute cache clocks. New demand and receipts may leave a value or miss stale while date and stamps hold. Direct ComputePurchaseLeadTime checks work date and cached keys without its own TTL check. Cache writes precede dynamic log insertion. Test two runs in one session after posting, after rollback and after TTL expiry, plus company switching. |
| R02 | Static performance risk | Item-at-a-time ILE, receipt, SKU and setup reads, temporary proposals, log volume and linear CachedMiss.Contains calls scale with breadth. Cached purchase-receipt keys lack a leading item/type/date combination. The log key starts with item/type before date. Benchmark cold and warm runs and retention with representative volumes. |
| R03 | Classification calibration gap | A steady weekday-only item with 261 positive days in 365 has ADI about 1.40, above 1.32, and is advised Lot-for-Lot. Thresholds are configurable. Establish calendar-aware guidance and backtest before enabling automatic policy writes. [Demand-pattern research](https://doi.org/10.1057/palgrave.jors.2601841) |
| R04 | Release evidence missing | No current-worktree analyzer transcript, signed submission validation, new-ID offer record, end-to-end SaaS upgrade, publisher telemetry validation or performance result was available. Source and symbols establish static behavior. |
| R05 | Concurrency evidence missing | Calculator paths reread and write Item inside the batch. An app-level version check does not bind the reviewed proposal to the final write. The company setup fallback handles insert races by rereading. Verify overlap with planner edits, multiple schedules, company setup creation and rollback in a disposable tenant. |

### Optional enhancements

A filtered exception worklist with before/after detail, a per-run audit export, per-location opt-in with SKU ownership, and seasonal or ABC-based parameter recommendations are candidates. Standard Business Central owns planning execution and purchasing, production and assembly documents. Functional completeness is scored for the item-level free offer.

## 4. Product, engineering and validation assessment

### Business controls and integrity

The app calls Validate and Modify(true) for normal Item writes, uses a temporary proposal table, authorizes setup and calculation-log changes through separate roles, and normally writes business changes and related log rows in the same AL transaction. Per-item exclusion is checked in the calculators and before dynamic cache hits. Current log rows show item, user, timestamp, outcome and selected inputs. Absence of prior policy, final effective dynamic values, run identity and restart state limits reconciliation and reversal. Master data writes occur even if the app is uninstalled later. Native BC planning actions and posted ledgers stay within standard BC in the production app. The separately installed demo app does post inventory and receipt history.

For quantities, history and consumption are pooled in base units. The product uses item fields and assumes linear daily demand and independent demand/lead-time variability. Item-card default values can be overridden by existing SKUs or by base BC’s location fallback. Cost sources are standard item cost fields and ordering cost is configured in local currency. UOM/base-unit constraints, counter-sign corrections, receipt-date validity and policy-specific fields deserve regression coverage. Dimensions, tax, financial close and lot costing are outside the production calculation workflow.

### Security, privacy and isolation

GSO - User provides direct setup/log read and indirect inserts, plus execute access. GSO adds administrative table-data permissions. Item modification still relies on BC rights. Real SKU lookups use the standard composite key. The broad planner role combines calculation, apply and log access. The code provides no separate read-only reviewer, delegated apply or service-specific scheduling role. The permission tests use D365 BUS FULL ACCESS plus GSO when mocking a planner. They provide positive-path evidence at source level. They do not test restricted native BC users, missing extension privileges or narrow scheduler credentials.

Log User ID is classified EndUserIdentifiableInformation, and retention integration exists. The admin can modify and delete log rows. Standard BC retention can be configured per company. No automatic retention schedule is created. Publisher telemetry mainly uses flags, numbers, counts and enums, with the exception in F13. No custom outbound API client was found in the app. The Item Setup page contains an explicit information hyperlink. Permission and telemetry evidence is limited to code, metadata and public documentation. [EventSubscriber attribute](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-eventsubscriber-attribute) · [Business Central technical validation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission)

### Performance and extensibility

Demand statistics reuse the same per-item scan across calculators in a session. The ILE read uses an item/posting-date key and SetLoadFields. Lead-time receipt history is bounded at two years. Bulk paths limit the size of the write transaction by committing every 100 visited items. No runtime benchmark was available for SQL reads, locks, cache memory, temporary worksheet size, job duration or log growth. A 10,000-item run may generate multiple rows per item depending on selected calculators. Validate actual retention workloads and large-catalog response times before promising unattended use at scale. There is no measured result to attribute to the code-intelligence analyzer.

The app exposes public AL procedures and three extensible enums with limited external customization beyond standard BC. Internal upgrade routines are exposed to the test module. No production API page, obsolescence of stored fields or intentional schema removal was observed in the audited source. Public procedure and extension points need a stable contract if third-party apps depend on these calculations. Microsoft’s standard planning and AppSource upgrade APIs remain the primary integration points.

### UX, localization and documentation

Users can discover setup under Manual Setup, launch actions from Item List and Item Card, and open the worksheet and calculation log through search or linked actions. Captions, labels, tooltips and help identifiers are present. The worksheet’s strongest control is side-by-side comparison, although review accuracy and outcome feedback need the F12 improvements. Default on-hold scheduling reduces accidental activation. UI usability, keyboard behavior, translation meaning and help navigation require live checks.

The generated XLIFF has 306 trans-units. Each of six target files (de-DE, el-GR, en-GB, es-ES, fr-FR, it-IT) matches the generated IDs and source text. Local XML checks found zero missing, orphaned or duplicate units, zero empty or review-state targets and zero numbered-placeholder or explicit line-break mismatches. This compares the checked-in catalogs. A current compiler-generated XLIFF comparison and live-language review remain open. README and the demo refer to the two missing local guides. The public product page and existing Marketplace offer were reachable. The declared help root, standalone UK privacy URL and GitHub EULA subpath did not return verifiable content through the public fetch. Privacy and help checks remain open.

### AppSource and upgrade readiness

All 28 production object IDs fall in the manifest’s declared range 73030575-73030604. The GSO mandatory affix, namespaces, logo, resource exposure restrictions, manifest metadata and publisher telemetry field are present. The untracked app/.objidconfig advertises different shared ID ranges and should be aligned or documented for the developer tooling that consumes it. The app ruleset disables AS0081 for the friend test module and LC0092 for legacy naming. This is a configuration observation, and the acceptance of the exact submission and suppressions remains open. Test and demo objects use separate ranges and manifests. The prior package identity in the AppSourceCop cache makes it evidence for legacy comparison and requires separate confirmation as a baseline for a new Marketplace offer.

Cached app packages let the audit verify app identities and object names/IDs. A cached package cannot establish exact source correspondence to this dirty worktree or current signing and validation. The tracked test manifest is 2.0.0.0 with BC application 29.0.0.0. Cached dependencies include a 29.1 Permissions Mock symbol and multiple GMSOFT app versions. Pin the actual build dependency set in release evidence. Microsoft’s current Marketplace validation checks install/upgrade and technical requirements across applicable releases and countries. The existing offer shows screenshots. Submission fields for the new identity and approval status were unavailable. [Microsoft Marketplace technical validation checklist](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-checklist-submission) · [AppSourceCop rule AS0081](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0081) · [Mandatory affixes](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0011)

### Test strength and gaps

The source contains 236 Test procedures in 11 test codeunits plus one fixture library. Tests cover numeric checks, day and date boundaries, demand and lead-time semantics, exclusion, EOQ order modifiers, previews, policy recommendations, worksheet UI, direct AtSKU, setup, lifecycle and permission mock positives. GSO Calculator Tests posts constructed journal history through Microsoft test libraries. Other fixtures directly insert ILE and posted receipt rows. Current permission-mock and TestPage traces were inspected as code. The existing coverage JSON has schema 1 with 237 test-status keys and a file timestamp of 29 October 2026. It predates this working tree and lacks a current-source execution binding in the audit evidence. No pass rate or line coverage is attributed to it.

| Risk | Existing source coverage | Required verification for this release |
| --- | --- | --- |
| Scope and consent | Page Tests No. filter and declined prompt; Run All Tests marks, eligibility and apply selection | F01 eligibility-field filters and confirmed ID set; F12 changed/deleted/re-excluded selections; 101+ item failure |
| Model inputs and consistency | Demand Stats, Safety Stock ROP, EOQ, Math, Policy Advisor and Calculator Tests | F04/05 protected buffer and policy transitions; F06 MTO EOQ; F09 real undo receipts; F10 combined incompatible lot constraints; F14/15 boundary guidance |
| Planning integration | Planning Provider Tests AtSKU, fixed quantity, real SKU, disabled mode, Work Date and cache changes | Full requisition output with Maximum Qty., base fallback and real SKU. Two-session reads/retries; F03 least-privilege negative scenarios |
| Persistence and rollout | Lifecycle defaults, upgrade helper routines/tags, retention, Manual Setup, five job modes; Permission Tests positive access | F02 published-identity migration or supported replacement; F11 batch recovery and overlap; F13 actual telemetry; F17 upgrade migration under the released app |
| Deployment evidence | AL fixtures and local symbol packages | Rebuild and run approved CodeCop, UICop, AppSourceCop and applicable validation in isolation. Execute current suite in a disposable BC 29 cloud sandbox |

## 5. Market and Tier-1 benchmarking

Public sources were checked on 5 December 2026. The closest use case is a BC planner who wants item-level replenishment parameters with an understandable setup and minimal deployment effort. Evidence is based on public vendor documentation or listings and local product source. Performance, commercial total cost, implementation effort, market adoption and vendor internal controls remain unknown.

### Business Central and direct alternatives

| Product and edition | Comparable workflow and scope | Trade-off or unknown |
| --- | --- | --- |
| Standard Business Central online, BC 29 | Native item and SKU parameters, replenishment policies, planning and requisition worksheets, purchase/manufacturing integration and forecast inputs. | Standard engine remains authoritative. GMSOFT adds history-based calculation, policy advice and its calculation log. The official BC planning documentation does not establish an equivalent bundled Wilson EOQ workflow. [Planning parameters](https://learn.microsoft.com/en-us/dynamics365/business-central/design-details-planning-parameters) |
| Insight Works Enhanced Forecasting Worksheet, BC Marketplace add-on | Native BC worksheet using BC Sales and Inventory Forecast and Microsoft Azure AI. Documented formulas and update paths for forecasting and item/SKU parameters including safety stock, reorder point, maximum inventory and reorder quantity. | Closest comparable in-BC review experience. Vendor advertises a free single-user license. Forecast setup and expressions add configuration. Exact EOQ method, policy advice, audit-log parity and equivalent runtime override were unverified. [Marketplace listing](https://marketplace.microsoft.com/en-us/product/pubid.insight-works%7Caid.97e74e31-5361-40d4-af71-58c140d057b4%7Cpappid.97e74e31-5361-40d4-af71-58c140d057b4) · [Worksheet documentation](https://kb.dmsiworks.com/kb/enhanced-planning-pack/enhanced-forecasting-worksheet/) |
| EazyStock, cloud subscription plus BC connector | Vendor documents forecasting, dynamic reorder points and safety stock, purchase suggestions, and inventory policy controls. Connector exchanges sales, stock and orders with BC and can return purchase proposals. | Broader optimization and procurement flow, with data integration and a separate subscription. Performance, pricing, approval and audit depth were unverified. [Microsoft Marketplace connector](https://marketplace.microsoft.com/en-us/product/dynamics-365-business-central/PUBID.eazystock%7CAID.eazystock_integration%7CPAPPID.5a2564a8-a6b2-417b-bd10-08b1897f9f67?tab=Overview) · [EazyStock BC integration](https://www.eazystock.com/connect/erp-integration/microsoft-business-central/) · [Inventory policies](https://www.eazystock.com/uk/optimise/inventory-policy/) |

GMSOFT’s free positioning, explicit Wilson quantity, per-item override and reuse of BC planning fields make it attractive for straightforward purchasing. The product competes on low setup effort and traceable changes. Insight Works increases the value of a dependable preview and SKU scope. Connected suites increase the value of exceptions, calibrated forecasts and location-level ownership. Price and measured outcomes cannot be ranked from this evidence.

### Tier-1 analogues

| Suite and evidence | Native/configured comparable capability | Relevant practice and scope limit |
| --- | --- | --- |
| SAP S/4HANA on-premises consumption-based planning. PP/DS reorder point method is a distinct capability. | Manual or automatic reorder points with forecast, service level and replenishment lead time. SAP documents automatic safety stock and transfer to the material master. PP/DS exposes location and lot-sizing controls. | Define demand buckets, ownership and lot-size constraints explicitly. Equivalent workflow audit and EOQ in the exact same module were unverified. [Reorder point planning](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/af9ef57f504840d2b81be8667206d485/5697b6535fe6b74ce10000000a174cb4.html) · [PP/DS reorder point methods](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/f899ce30af9044299d573ea30b533f1c/3030c95360267614e10000000a174cb4.html) |
| Oracle Fusion Cloud SCM Replenishment Planning 26D, plus separately documented 26C Inventory Optimization integration. | Static policy calculation including safety stock, min/max, reorder point and EOQ. Item-location segmentation, multi-echelon replenishment, simulation and buyer handling. Inventory Optimization can feed safety stock to the planning policy as configured. | Buyer review, simulation and stable item-location ownership are relevant. Multi-echelon balancing and suite-wide model configuration exceed the free add-on scope. [26D replenishment overview](https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26d/faurp/overview-of-oracle-replenishment-planning.html) · [26C integration](https://docs.oracle.com/en/cloud/saas/readiness/scm/26c/demand26c/26C-demand-wn-f45792.htm) |
| Dynamics 365 Supply Chain Management, Planning Optimization and safety stock journal. | Item coverage by dimensions, Min/Max and other policies, seasonal minimum keys and planned replenishment. Safety stock journal provides historical proposals, inventory-value effects, planner review and a controlled posting step. | Apply preview, estimate value impact and explain exception outcomes are useful analogues. A comparable Wilson EOQ calculator and cost at like-for-like deployment were unverified. [Coverage settings](https://learn.microsoft.com/en-us/dynamics365/supply-chain/master-planning/coverage-settings) · [Safety stock journal](https://learn.microsoft.com/en-us/dynamics365/supply-chain/master-planning/safety-stock-journal) · [Safety stock fulfillment](https://learn.microsoft.com/en-us/dynamics365/supply-chain/master-planning/safety-stock-replenishment) |

## 6. Weighted score and release gates

Four criteria carry equal weight in each category. Scores are on a 0-5 scale. Zero represents absence or fundamental failure. One represents severe gaps. Two represents substantial gaps. Three is adequate. Four is strong. Five requires demonstrated excellence. Unknowns contribute a 0-to-5 bound. Scope excludes unconstrained enterprise-suite capabilities and standalone production order execution. We attribute the bulk scope defect to ERP controls, calculation invariants to business logic, and permission/publisher risks to security. Competitive and Tier-1 scores assess the documented comparable outcomes.

| Category and weight | Four criteria, ratings and evidence | Points low-high | Evidence |
| --- | --- | --- | --- |
| Technical quality · 20 | Modular math and shared code 4 (architecture). Fault/recovery design 2 (F11, R01). Regression design 3 (11 test codeunits). Measured performance unknown (R02). | 9.00-14.00 | 75% |
| Business logic · 20 | Demand and receipt inputs 3 (F09, inclusive window). Persisted planning invariants 1 (F04-F05); EOQ eligibility and modifiers 2 (F06, F10). Effective dynamic values 2 (F07). | 8.00-8.00 | 100% |
| ERP practices · 15 | Confirmed scope and consent 1 (F01). Auditability and restore detail 2 (log schema). Policy governance and exception ownership 2 (F05, F12). Concurrency operation unknown (R05). | 3.75-7.50 | 75% |
| Functional completeness · 10 | Item-level calculation breadth 4. Delivery modes and access points 4. Operator exception/workflow depth 3. Setup and onboarding coverage 3 (working features and F15-F16). | 7.00-7.00 | 100% |
| Competitor positioning · 10 | Fit for routine BC replenishment 4. Free native calculation differentiation 4. Forecast and connected-workflow breadth 2. Independent adoption and cost evidence unknown. | 5.00-7.50 | 75% |
| Tier-1 benchmarking · 10 | Comparable item parameter outcomes 4. Native dimensional and time-phased controls 2. Scenario and release controls 2. Comparative scale unknown. | 4.00-6.50 | 75% |
| UX · 5 | Action discoverability 4. Trustworthy feedback 2 (F12, F14). Localization structure 3 (XLIFF check). Live usability and translation meaning unknown. | 2.25-3.50 | 75% |
| AppSource · 5 | Manifest and affix structure 4. Public rollout and support material 2 (F02, F16). Exact signed-package validation unknown. Countries and new-offer status unknown. | 1.50-4.00 | 50% |
| Security and enterprise readiness · 5 | Role design 3. Optional subscriber isolation 1 (F03). Telemetry privacy 2 (F13). Production prevention in demo project 1 (F08). | 1.75-1.75 | 100% |
| **Overall · 100** | **Known-weight normalized score 51.2 / 100.** 42.25 attained points over 82.50 evidenced maximum points. | **42.25-59.75** | **82.5%** |

**Rubric band for the provisional point estimate · Significant gaps.** The bounds span the Not Ready and Significant Gaps bands. Additional evidence could change the estimate. The release decision is separate.

| Release gate | Status | Basis |
| --- | --- | --- |
| Authorized bulk changes and data integrity | **FAIL** | Confirmed Critical F01 can write beyond consent and commit multiple batches. |
| Core planning and standard-planning isolation | **HOLD** | F03-F07 and current SaaS end-to-end evidence are open. |
| Existing customer continuity and AppSource | **HOLD** | F02, F16, current signed app validation, supported-country confirmation and verified transition evidence. |
| Demo package production isolation | **FAIL for demo deployment** | F08 is confirmed for the optional demo project. |
| Source integrity and audit coverage | **PASS** | See section 9. |

## 7. Prioritized roadmap

Efforts are indicative engineering days for implementation and local testing. Marketplace review, translations, tenant provisioning and rollout effort are additional and unestimated.

| Priority and value | Work and affected objects | Complexity and effort | Dependency and acceptance |
| --- | --- | --- | --- |
| P0 · Protect approved scope | F01. GSO Item List Ext, GSO Run All, Advisor, Safety Stock, Reorder Point and EOQ bulk paths. | Medium · 2-4 days | Agree selection and filter semantics. Count and execution share exact IDs. No late broadening, including blocking/exclusion changes. |
| P1 · Keep BC native use operable | F03, F07. GSO Planning Provider, GSO Install, GSO Telemetry and GSO permission sets. | High · 4-8 days | BC 29 sandbox and native/GSO roles. Standard planning works without GSO, final planning output reconciles to the correct audit values, and actual SKUs stay intact. |
| P1 · Protect master planning values | F04-F06, F10, F15. GSO Run All, Policy Advisor, Safety Stock, Reorder Point, EOQ and Setup. | High · 5-10 days | Combine persistent and preview intent with policy validation. Pass mixed apply flags, MTO, missing inputs, contradictory lot modifiers and impossible settings. |
| P1 · Define rollout and demo boundaries | F02, F08, F16-F17, R04. Production/demo manifests, GSO Install/Upgrade, demo codeunits, docs and submission baseline. | High · 4-10 days | Decide published-ID update or supported replacement. Reconcile two-company migration, qualify offer and validate demo denial before posting. |
| P1 · Make audit evidence actionable | F11-F14. GSO Job Queue, worksheet, Calculation Log, GSO Telemetry and result codes. | Medium-High · 5-10 days | Define run/field outcomes, retention and privacy. Verify resumability, conflict review, changed fields, warning visibility and safe failure telemetry. |
| P2 · Improve measured reliability | F09, R01-R02 and R05. Demand Statistics, Planning Provider and Calculation Log retention. | High · 5-12 days | Representative sandbox, receipt correction fixtures and scale targets. Prove sampling and cache freshness, then measure throughput, lock time and history growth. |
| P3 · Differentiate review and planning | Persistent exception review with value impact, per-run exports and opt-in SKU ownership. | High · 10-20 days | P0/P1 gates and permissions design. Review and reconcile cases by location and protect manual settings. |
| P4 · Validate new methods | Pilot calendar-aware segmentation, seasonality or conservative intermittent-demand approaches. | High · 10-20 days for a pilot | P2 telemetry and data readiness. Backtest against the existing method before adoption and retain explainable thresholds. |

## 8. Evidence and AL coverage ledger

### Tools, revision and review limits

PowerShell and Git captured raw status, file and index hashes and diff fingerprints. Each AL file was individually read with line numbers and checked against its baseline SHA-256. The records below count 28 production, 5 demo and 12 test files. There are 43 tracked AL files and two nonignored untracked demo AL files. No in-scope AL file was unread. The review includes 4,601 production lines, 659 demo lines and 5,391 test lines.

- BC Code Intelligence set_workspace_info and get_workspace_info verified the local root. list_specialists reported 17 available specialists. find_bc_knowledge returned general material. analyze_al_code ran in read-only analyze mode on GSO Run All, GSO Planning Provider and GSO Demand Statistics, returning four low-severity pattern results. It supplied context. Source traces supplied the findings.
- Microsoft Learn MCP search identified current platform validation and event/filter rules. Fetch confirmed the AL filter and subscriber semantics. GitHub identity and repository metadata tools confirmed read access to the configured origin and a main default branch. Local working-tree contents took precedence over repository metadata.
- Locally read NAVX package manifests, symbol references and selected Base Application AL. The cached Base Application 29.0.54011.56136 verified Planning-Get Parameters 99000855, its event signature and normalization, Item field validation and Item List view, the SKU key, purchase undo paths and the shared Job Queue Error Handler. The cached 1.29.1.0 package verified the public app ID and object IDs. The cached 2.0.0.0 package corroborated the current identity. Package hashes are recorded below.
- The AL Language installation advertises compiler version family 18.1.2842859 and has alc.exe. Existing AL editor caches provided no usable diagnostic output for the audited working tree. No compiler or BC test execution was authorized. No tenant was accessed. The static XML catalog check and artifact validation were executed locally.
- The audit read README, app manifests, rules, workspace configuration and demo guidance. AGENTS.md and APP.md were absent in the applicable repository scope. The tracked docs/user-guide.md and docs/user-test-manual.md were already absent at baseline. The commercial comparisons use public sources and exclude pricing commitments, customer data and throughput claims.
- Scope exclusions include generated .app outputs, third-party symbol caches as product source, VS Code caches and environment-specific test-runner state. The three named symbol packages serve as supporting evidence only. The audit excludes production tenant settings, permissions, customer data, live telemetry and signing credentials.

### Production AL (28 files)

| Path | Object | Review and lines | SHA-256 | Evidence or test mapping |
| --- | --- | --- | --- | --- |
| app/src/Codeunits/GSODemandStatistics.Codeunit.al | codeunit 73030585 "GSO Demand Statistics" | Read, 521 | 50c62e863d83fed85b4da1f6a21a28f335b3af6b99811ace8b9cc7955121e658 | F04, F09, F14, F15, R01-R03. Demand Stats and Calculator tests. |
| app/src/Codeunits/GSOEOQ.Codeunit.al | codeunit 73030589 "GSO EOQ" | Read, 378 | 58fc9b10b4d3f2503d3887a080d5e42785ff30e2bb52bed5857247a16bb3709e | F01, F06, F10-F11. EOQ, Calculator and Run All tests. |
| app/src/Codeunits/GSOInstall.Codeunit.al | codeunit 73030594 "GSO Install" | Read, 62 | a29cfb2fd9debf6220b6d4f5b5842c500ba372b12efd84b0f51ec4f71bebbba5 | F02-F03. Lifecycle registrations and fresh-install tags. |
| app/src/Codeunits/GSOJobQueue.Codeunit.al | codeunit 73030593 "GSO Job Queue" | Read, 52 | 583d3b78ebd57102310d97285221ccc162fe3d25361e5086501828437a0be2a7 | F06, F11, F13, F17. Lifecycle five modes, invalid mode and normalization. |
| app/src/Codeunits/GSOMath.Codeunit.al | codeunit 73030586 "GSO Math" | Read, 65 | c0f310eb5f4ed2cdac427cf44d928b9086d80f70a88c6cc9f43cbdf0c88fc131 | F14. Math tests and safety stock formula fixture. |
| app/src/Codeunits/GSOPlanningProvider.Codeunit.al | codeunit 73030592 "GSO Planning Provider" | Read, 271 | 9920d814cedc9c946facc55a927521e94c8aa4626776bdeeb7cc15f58cf7dd60 | F03, F07, R01-R02. Provider AtSKU, Calculation and Permission tests. |
| app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al | codeunit 73030590 "GSO Policy Advisor" | Read, 292 | 2bbe8d19fbe4d23f02eaa8a9440cf86d7fa41bbe9efed5f402e1f06f66e62ff4 | F01, F05, F11, F14-F15, R03. Advisor, Run All and Page tests. |
| app/src/Codeunits/GSOReorderPoint.Codeunit.al | codeunit 73030588 "GSO Reorder Point" | Read, 331 | ada14719b37b9d950764d8378752d05d0432c9f41db1c470678a8bf7ca146e27 | F01, F04, F07, F11, F14-F15. Safety Stock ROP, Calculator and Run All tests. |
| app/src/Codeunits/GSORunAll.Codeunit.al | codeunit 73030591 "GSO Run All" | Read, 400 | 30527108b6ce74fd2e3b0c1bca7045f6244f9cc7b25a417a20f181a7ad57ebc1 | F01, F04-F07, F11-F12. Run All, Page, Lifecycle and Permission tests. |
| app/src/Codeunits/GSOSafetyStock.Codeunit.al | codeunit 73030587 "GSO Safety Stock" | Read, 297 | f15975171fde1e40342110ea388a3391171b2575e478c96201cadda27a33d695 | F01, F04, F11, F14-F15. Safety Stock ROP and Calculator tests. |
| app/src/Codeunits/GSOTelemetry.Codeunit.al | codeunit 73030596 "GSO Telemetry" | Read, 152 | 6ad3a0763e36380cc17a3a533e72976d58f1acbe790d1e7f2523f643868ae3ca | F03, F13. Lifecycle job modes. Publisher payload evidence is open. |
| app/src/Codeunits/GSOUpgrade.Codeunit.al | codeunit 73030595 "GSO Upgrade" | Read, 128 | dea1079d07ffe8f7286785152cc3cfbd3f24ff34e09e0d5a84d4bde51a5e681b | F02, F17. Lifecycle tags and upgrade helper tests. |
| app/src/Enums/GSOCalculationType.Enum.al | enum 73030575 "GSO Calculation Type" | Read, 35 | 660a432a6e49f143e0bc190e4f746a30f30812998e5b16da385a65089a3e5c0b | F07, F11. Log assertions across calculator, provider and Run All tests. |
| app/src/Enums/GSOCostSource.Enum.al | enum 73030579 "GSO Cost Source" | Read, 23 | 24e7d68067c39889896ef3ab6a636f7cbb701d917c796bd028b93206ca5dfc5f | F05, F10. EOQ cost-source and zero-cost tests. |
| app/src/Enums/GSOEOQWriteTarget.Enum.al | enum 73030578 "GSO EOQ Write Target" | Read, 19 | 18e2fc8438cfd184ab0d4e58864105ea8628adc99b43f1d7e5d96000cf0a832b | F06, F10, F12. EOQ and Provider target tests. |
| app/src/Enums/GSOPolicyRecommendation.Enum.al | enum 73030577 "GSO Policy Recommendation" | Read, 31 | e9afa411b5d201dcf5114199a1d5ecbb86ddb8e9ed50bf3bc17af12b47c31fa6 | F05, F14, R03. Advisor, Run All and Page tests. |
| app/src/Enums/GSOResultCode.Enum.al | enum 73030576 "GSO Result Code" | Read, 68 | a0fc7e0fc992d5e66910852ee89f91e5071059cdfea62523ffc2d079c904f6c2 | F06, F10, F12, F14-F15. EOQ, Advisor, Safety Stock ROP and Calculator tests. |
| app/src/PageExtensions/GSOItemCardExt.PageExt.al | page extension 73030575 "GSO Item Card Ext" extends "Item Card" | Read, 160 | f84d8708a4e136d3bf0329aa52301c4b0ed377b18038123fe0fff2221911ba8a | F06, F14. Page Tests exercise underlying calculator actions. |
| app/src/PageExtensions/GSOItemListExt.PageExt.al | page extension 73030576 "GSO Item List Ext" extends "Item List" | Read, 108 | 4c55a40ae88d4d9cf5166baad139262fc42359308e094b7fd72c50bf64ecb7bd | F01, F11. Page Tests filtered scope and cancellation. |
| app/src/Pages/GSOCalculationLog.Page.al | page 73030576 "GSO Calculation Log" | Read, 106 | 4995da334222d439624b3eca380c32095065084ef00077b678a92e33ad435650 | F05, F07, F11, F14. Page Tests read-only and item filter. |
| app/src/Pages/GSOPlanningWorksheet.Page.al | page 73030577 "GSO Planning Worksheet" | Read, 308 | 38d622c136ce173232abc8f63d44687cece20954b682843b9f9e529f15e04666 | F12, F14. Page and Run All tests for preview, selection and successful apply. |
| app/src/Pages/GSOSetup.Page.al | page 73030575 "GSO Setup" | Read, 250 | e48f43872c823cf189fa62add25e5b40107d490b396b5dcb834bdab45f956d76 | F06, F10-F11, F15-F16. Page Tests save/open and create on hold. |
| app/src/PermissionSets/GSO.PermissionSet.al | permission set 73030575 GSO | Read, 16 | 122c3d219458613f590b87187bf27a9cae4dcfc505338c0cfbbd14221acaa3ad | F03. Lifecycle admin role assertions. |
| app/src/PermissionSets/GSOUser.PermissionSet.al | permission set 73030576 "GSO - User" | Read, 38 | 16009afcc83386d6c5a7083c9c31b02f8ea79ddab57253b51216c53ff1913dfe | F03, R05. Lifecycle grants and Permission positive tests. |
| app/src/TableExtensions/GSOItemExt.TableExt.al | table extension 73030575 "GSO Item Ext" extends Item | Read, 28 | 1bf11a698416a444c5cd1a1251413061e21e32267fe491e6d0edd7ae4aeb0005 | F02, F04, F06, F14. Provider, Page and calculator pin/exclusion cases. |
| app/src/Tables/GSOCalculationLog.Table.al | table 73030576 "GSO Calculation Log" | Read, 161 | 260a49c796e74b481016d0cb17205c9202b788f6d87753074657cfeca26f99e7 | F05, F07, F11, F14, R02. Log assertions and Lifecycle retention. |
| app/src/Tables/GSOPlanningProposal.Table.al | table 73030577 "GSO Planning Proposal" | Read, 110 | 001d9ce585b1635095484227c6244c46ec8eb37a4bd8c9d68be416e4032c0869 | F12, F14. Run All and Page tests for temporary rows. |
| app/src/Tables/GSOSetup.Table.al | table 73030575 "GSO Setup" | Read, 191 | ce28c069a2a3cfe51242826f4ba10bf0ca951f5b06928568648880b7b7a6972e | F02, F04, F06, F15, R05. Lifecycle defaults/singleton and flag tests. |

### Demo AL (5 files)

| Path | Object | Review and lines | SHA-256 | Evidence or test mapping |
| --- | --- | --- | --- | --- |
| demo/src/GSODemo.PermissionSet.al | permission set 60200 "GSO Demo" | Read, 13 | b614732dd2e2f7dcf4ef8cef9d8145715ed36e2b1f26693ec4268d447a43f1c8 | F08. Demo-specific grants. No dedicated AL test located. |
| demo/src/GSODemoData.Codeunit.al | codeunit 60200 "GSO Demo Data" | Read, 148 | e4691e143764bfee71478668bd3d401062c478d8a867ce5a577b5439c422dcba | F08. Posting, sample history and repeat-by-item review. No dedicated AL test. |
| demo/src/GSODemoSetupExt.PageExt.al | page extension 60200 "GSO Demo Setup Ext" extends "GSO Setup" | Read, 68 | cd6e76115dd324a5bb2aeee95a641d6a38ff3df09e6c15058af290849626cc5b | F08, F16. Confirm and entry points. No dedicated AL test. |
| demo/src/GSOTestData.Codeunit.al | codeunit 60201 "GSO Test Data" | Read, 412 | 35168fa2a1881a5eb395da20bd75314e686e9c3515d01c02c9c427674ce1fbab | Untracked. F08-F09, F16. Manual receipt and posting fixtures. |
| demo/src/GSOTestHistoryProfile.Enum.al | enum 60200 "GSO Test History Profile" | Read, 18 | b7ff2beda5076134b7741772081302c1f0461989f72da3dea58d87a5220af0a5 | Untracked. F08. Consumed by the manual T-* fixture. |

### Test AL (12 files)

| Path | Object | Review and lines | SHA-256 | Evidence or test mapping |
| --- | --- | --- | --- | --- |
| test/src/GSOCalculatorTests.Codeunit.al | codeunit 50201 "GSO Calculator Tests" | Read, 729 | 7bdf19488a1c18a7371fad2cac7abe773cfc2c9da58d51536eceeec069496a80 | 25 procedures inspected. Posted-history formulas, cap, Work Date, policy and provider. F04, F06-F07, F10. Several paths call helpers. |
| test/src/GSODemandStatsTests.Codeunit.al | codeunit 50203 "GSO Demand Stats Tests" | Read, 560 | 17c09ecb65977cdb2eb17a9fc7ee730a4dfbe82c39e705681108bee69dc4f325 | 31 procedures inspected. Netting, consumption, formula, cache and receipt dates. F09, F14, R01-R03. |
| test/src/GSOEOQTests.Codeunit.al | codeunit 50205 "GSO EOQ Tests" | Read, 467 | 3c99a6605edc7f1778a0ddcd3b9ddecd0faf668970f484a10069535002a90574 | 22 procedures inspected. Wilson, individual lot modifiers and write modes. F06, F10, F12 gaps. |
| test/src/GSOLifecycleTests.Codeunit.al | codeunit 50209 "GSO Lifecycle Tests" | Read, 411 | 8a6bf2790ea68790f4f7e1a6ff25934ef48f5653de0248ae33941d40df14c276 | 20 procedures inspected. Modes, setup, permissions, retention and upgrade tags. F02-F03, F11, F13, F17. |
| test/src/GSOMathTests.Codeunit.al | codeunit 50200 "GSO Math Tests" | Read, 72 | 506d7822a34614c88b6b7f61ee9436e0d51cada4eccc97f794f9257a7d09cc47 | 7 procedures inspected. Square-root range, Z-score accuracy, continuity and <=50 behavior. F14. |
| test/src/GSOPageTests.Codeunit.al | codeunit 50210 "GSO Page Tests" | Read, 529 | 3cf83737a7bc1021d63fbe8faf11cb8d691ce4e280847562dc8254513ab01ade | 24 procedures inspected. No. filters, decline, worksheet selection, setup and log. F01, F12, F16. |
| test/src/GSOPermissionTests.Codeunit.al | codeunit 50211 "GSO Permission Tests" | Read, 80 | d263afe0030b1652d9da03fdc4e3c613f05cb7ddfc9d1d4708b1949f018bbb76 | 2 procedures inspected. Two positive tests with full BC base role plus GSO. F03. |
| test/src/GSOPlanningProviderTests.Codeunit.al | codeunit 50208 "GSO Planning Provider Tests" | Read, 369 | f2ec1ec52ffdd3e3e0bd2c0bcbbdd8af650cf29827842a50b3fdcb5da22e665f | 16 procedures inspected. AtSKU fixed quantity, real SKU, cache stamps, misses and logging. F03, F07, R01. |
| test/src/GSOPolicyAdvisorTests.Codeunit.al | codeunit 50206 "GSO Policy Advisor Tests" | Read, 520 | bfd0226b1a42a0a48a729b4a104645252f22429b157e7e11eae933cfa146ff57 | 22 procedures inspected. Patterns, configured thresholds, shelf life, update and audit results. F05, F14, R03. |
| test/src/GSORunAllTests.Codeunit.al | codeunit 50207 "GSO Run All Tests" | Read, 621 | 4b7726baf3b98b2f36597e7b80bcc05ff2f4f489f1932587c9a0f93144e8d78c | 25 procedures inspected. Scope marks, normal chain, preview/apply and Maximum Qty. F01, F04-F07, F12. |
| test/src/GSOSafetyStockROPTests.Codeunit.al | codeunit 50204 "GSO Safety Stock ROP Tests" | Read, 809 | 762f31ce1c2f3fc711214c62c263188a55a424ec67755c98600d55adf75011f7 | 42 procedures inspected. Write flags, MTO, note, cap, lead time and logs. F04, F09, F14-F15. |
| test/src/GSOTestLibrary.Codeunit.al | codeunit 50202 "GSO Test Library" | Read, 224 | afc84322f94898e18790eada3a8b6041b1ab17362817231ef2991b7466514e0a | Fixture library. Direct ILE/receipt inserts, cache resets and log assertions. F09, R01, R05. |


## 9. Source integrity and report delivery

### Source comparison

**PASS** · Baseline captured 2026-12-05 16:37:03 GMT before source and audit tooling. Pre-write check at 17:08:21 GMT and post-write check at 17:08:22 GMT both passed. The only additions were the two audit reports.

| Integrity item | Baseline and verified result |
| --- | --- |
| Root and revision | C:/GMSOFT/OneDrive - Gmsoft/GMSOFT-ISV/10-AppSource-Live/Free/Inventory Planning/source · main · 0e619d94ecba24dddf4f543b2b2465a5c0c49504 |
| Baseline Git status | 36 entries with 26 modified, 2 already absent and 8 nonignored untracked. Staged changes at baseline were empty. |
| Staged diff SHA-256 | e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 |
| Unstaged diff SHA-256 | f9dadfb4b5b257fe79ea7e9aad54a7a01c6b6eedb5b3844b68281a5a2b872e99 |
| Index entries SHA-256 | 9ae78f571aef4cb3ddd2ebf5b8912905e0b5c85f5f2f378ecb3cb71d528486f7 |
| Index flags SHA-256 | 3a2f9afe8dbdc4844705052735faade31570a3d1b3e19050a964fa124abd0f70 |
| Raw index SHA-256 | 6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447 |
| Baseline manifest SHA-256 | 4dcd955f76a95228f70b562e51c10f6679d0715a7633961e38b29dd903f535a6 |
| AL manifest SHA-256 | 8cb7c8142006a5467d863034ddbbd9e4a6aba5eeadc8eb036af10ddfb697f7b8 |
| Tracked and nonignored untracked paths | 83 paths. 81 regular files hashed, including pre-existing audit artifacts via opaque hashes. Two tracked paths were absent at baseline and stayed absent. |
| Ignored configuration | Six AL launch/RAD files hashed in app, demo and test .vscode folders. Configuration contents were excluded from the audit evidence. |
| Link and path checks | Zero unreadable or link-excluded files in the checked scope. Git’s per-user ignore file was inaccessible. Enumeration uses patterns visible to Git in this workspace. |
| Ignored exclusions | 71 other ignored paths identify generated packages, editor caches and runner state. A separate hash comparison covers the three packages used as evidence. |
| Report changes | The Markdown and PDF named below are the only added paths. Git HEAD, branch, index and source hashes matched baseline. |

The private temporary integrity records capture HEAD, branch, porcelain status, staged and unstaged binary diff fingerprints, index bytes, staged entries and flags, SHA-256 of every regular scoped file, and baseline absence where applicable. They also inventory ignored in-scope AL configurations. Existing audit reports were excluded from the review and included only in opaque integrity hashing. The working-tree trace and both delivered reports describe the audited state.

### Supporting package fingerprints

| Local evidence | SHA-256 |
| --- | --- |
| Microsoft Base Application 29.0.54011.56136 · app/.alpackages | 4856a2851646f8f75cf450dea1bcd0b758c191adf61224b6147e4f3cf9d8c057 |
| GMSOFT Inventory Planning 1.29.1.0 · app/.appSourceCopPackages | 60eafabe129009c56c84f0efc319c15bf72821e4f0bfe1cc4ad745b5b14f302b |
| GMSOFT Inventory Planning 2.0.0.0 · app output cache | 1d9a63abbb74b71e2599d9789c167a89ee98ac2b27e71636a853186454ab660a |

### Deliverables

- docs/audits/Inventory-Planning-Product-Audit-Codex-2026-12-05-170129.md
- docs/audits/Inventory-Planning-Product-Audit-Codex-2026-12-05-170129.pdf

The PDF has 25 numbered pages, a linked contents page and searchable text. Windows Data PDF rendered every page. PDF.js verified the page text and 53 link annotations. The score, 17 findings, 45 AL paths and 55 distinct SHA-256 entries matched the canonical Markdown and its rendered layout.
