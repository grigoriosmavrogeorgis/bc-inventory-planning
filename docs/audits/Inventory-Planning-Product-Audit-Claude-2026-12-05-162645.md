# Inventory Planning: Independent Product Audit

**Product:** Inventory Planning (GMSOFT Limited), app ID 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5, version 2.0.0.0

**Auditor:** Claude (GMSOFT product auditor v1.1), independent audit. The earlier Copilot report in this folder was not read.

**Date:** 2026-12-05, report basename timestamp 16:26:45, time zone GMT Standard Time (UTC+00:00)

**Repository:** `10-AppSource-Live/Free/Inventory Planning/source`, branch main, HEAD 0e619d94ecba24dddf4f543b2b2465a5c0c49504, dirty worktree (see section 9)

**Method:** static reading of all 45 AL files and the manifests, Base Application 29.0 symbol and source inspection, Microsoft Learn and web research. No compile, no test run, no install: these were not authorized for this audit.

## 1. Executive summary

Inventory Planning is a free, native Business Central extension. It calculates safety stock (Z-score with demand and lead-time variability), reorder point, EOQ (Wilson, with order modifiers) and Maximum Inventory from posted history. It also recommends a reordering policy (ADI/CV² classification), offers a review worksheet and a nightly job, and can optionally supply live values to standard planning through an event subscriber. The code is careful and well commented. Every calculation writes an explained log entry. There are 236 automated tests, retention policy registration, telemetry, and translations into six languages.

The audit found one suspected critical risk, two high findings and several medium ones:

- **F-01 (suspected critical, needs a runtime test):** the planning-provider subscriber reads GSO Setup before it checks whether the feature is on. It fires in 14 Base Application flows (planning, reservation, requisition, item and others) for every item without a stockkeeping unit. The only access path is the codeunit Permissions property, which needs indirect permission. Users without a GSO permission set may therefore get permission errors in standard flows as soon as the app is installed, even with the feature turned off.
- **F-02 (high, confirmed by trace):** intermittency (ADI) is measured in calendar-day buckets against the 1.32 threshold. An item sold every working day (5 of 7 days) gets ADI 1.40 and is classified intermittent. The advisor then recommends Lot-for-Lot, which with Auto-Update on rewrites the policy, and Run All withholds its policy default.
- **F-03 (high, impact depends on the installed base):** version 2.0.0.0 is a new app ID that reuses every object ID, object name and Item field ID of the released 1.29.x app (ID 16b338f4). The two cannot coexist, and there is no data migration.

**Weighted score:** 62.5 / 100, bounds 52.0 to 72.5, **provisional** (nothing was compiled or executed). Band: needs improvement (60 to 69).

**Release verdict: HOLD.** There is an unresolved, credible critical risk (F-01). Resolve or disprove F-01 with a lower-permission runtime test, fix F-02, and decide the migration story for F-03 before submission.

## 2. Architecture and process map

**Objects (app, range 73030575 to 73030604):**

- Tables: GSO Setup (73030575), GSO Calculation Log (73030576), GSO Planning Proposal (73030577, temporary). Item table extension (fields 73030575 GSO Exclude From Planning, 73030576 GSO Service Level %).
- Codeunits: Demand Statistics (single statistics engine, SingleInstance cache with 5-minute TTL), Math (Acklam inverse normal), Safety Stock, Reorder Point, EOQ, Policy Advisor, Run All (orchestrator, bulk, preview, apply), Planning Provider (event subscriber), Job Queue, Install, Upgrade, Telemetry.
- Pages: GSO Setup, GSO Calculation Log, GSO Planning Worksheet, plus Item Card and Item List extensions.
- Permission sets: GSO (admin, includes GSO - User), GSO - User.
- Enums: Calculation Type, Result Code, Policy Recommendation, EOQ Write Target, Cost Source.

**Companion apps:** demo app (60200 to 60299: demo and test data generators) and test app (50200 to 50299: 12 codeunits, 236 test procedures).

**Process flow (Run All for one item):**

1. Policy Advisor classifies demand (ADI and CV² from daily buckets) and recommends a policy. It writes the policy only when Auto-Update Policy is on.
2. Safety Stock: SS = Z × √(LT × σD² + D² × σLT²). Demand comes from Sale item ledger entries (plus Consumption and Assembly Consumption when that option is on) over the history window, netted per day. Lead time comes from purchase receipt lines (Order Date to Posting Date, 2 years), with a fallback to Lead Time Calculation.
3. EOQ: √(2 × annual demand × ordering cost / (unit cost × holding rate)), capped at Max EOQ Months and adjusted by the order modifiers.
4. Reorder Point: D × LT + SS, capped at Maximum Inventory unless Run All rewrites Maximum Inventory.
5. Maximum Inventory = ROP + EOQ, when the policy is Maximum Qty.
6. Each step validates and modifies the Item (Validate + Modify(true)) and writes a log entry with a result code and an explanation.

**Entry points:** Item Card actions, Item List bulk actions (multi-selection, or the list filter when one row or none is selected), Planning Worksheet (load with FilterPageBuilder, preview, Apply Selected), Job Queue (parameter ALL, SAFETYSTOCK, REORDERPOINT, EOQ or ADVISOR), and the dynamic provider (subscriber to Planning-Get Parameters OnAtSKUOnAfterCopyFromItem, active only for items without a stockkeeping unit).

**Transaction boundaries:** the bulk runs commit every 100 items. Single-item actions run in one transaction. The worksheet's Apply Selected re-runs Run All per item inside one transaction.

## 3. Findings

Severity scale: Critical, High, Medium, Low. Status: Confirmed (static trace with source evidence), Suspected (credible, needs runtime proof), Decision risk (consequence of a deliberate choice).

| ID | Severity | Category | Location | Confidence | Status |
|---|---|---|---|---|---|
| F-01 | Critical (suspected) | Security, permissions | app/src/Codeunits/GSOPlanningProvider.Codeunit.al:96 | Medium | Suspected |
| F-02 | High | Business logic | app/src/Codeunits/GSODemandStatistics.Codeunit.al:117 | High | Confirmed |
| F-03 | High | Upgrade, lifecycle | app/app.json (id, idRanges) | High | Decision risk |
| F-04 | Medium | ERP practice, transactions | app/src/Codeunits/GSORunAll.Codeunit.al:190 | High | Confirmed |
| F-05 | Medium | Business logic | app/src/Codeunits/GSODemandStatistics.Codeunit.al:376 | High | Confirmed |
| F-06 | Medium | Business logic | app/src/Codeunits/GSODemandStatistics.Codeunit.al:203 | High | Confirmed |
| F-07 | Medium | Business logic, multi-location | app/src/Codeunits/GSOPlanningProvider.Codeunit.al:60 | Medium | Confirmed |
| F-08 | Medium | Control, UX | app/src/PageExtensions/GSOItemListExt.PageExt.al:58 | High | Confirmed |
| F-09 | Medium | AppSource readiness | README.md, app/app.json, docs/ | High | Confirmed |
| F-10 | Low | Control | app/src/Codeunits/GSORunAll.Codeunit.al:387 | High | Confirmed |
| F-11 | Low | Data quality | app/src/Codeunits/GSOSafetyStock.Codeunit.al:71 | High | Confirmed |
| F-12 | Low | Business logic | app/src/Codeunits/GSOSafetyStock.Codeunit.al:29 | Medium | Confirmed |
| F-13 | Low | UX | app/src/Pages/GSOSetup.Page.al:154 | High | Confirmed |
| F-14 | Low | ID governance | app/.objidconfig | High | Confirmed |
| F-15 | Low | Tooling | app/app.ruleset.json | High | Confirmed |
| F-16 | Low | Upgrade, code hygiene | app/src/Codeunits/GSOUpgrade.Codeunit.al:124 | High | Confirmed |
| F-17 | Low | AppSource tooling | app/AppSourceCop.json | High | Confirmed |

### F-01: Planning provider reads GSO Setup in standard flows before checking that it is enabled

- **Severity:** Critical (suspected). **Category:** Security, permissions. **Confidence:** Medium. **Verification:** static only; not executed.
- **Evidence:** the subscriber SupplyCalculatedParametersOnAtSKU (GSOPlanningProvider.Codeunit.al:59 to 78) calls TryGetPlanningValues, which runs Setup.GetSetup() at line 96 before the Dynamic Provider Enabled check at line 97. GetSetup (GSOSetup.Table.al:183 to 190) reads and, if no record exists, inserts. The codeunit grants tabledata GSO Setup = ri and GSO Calculation Log = ri through its Permissions property (lines 42 to 45). That works only when the user holds at least indirect permission. No InherentPermissions, InherentEntitlements or permission set extension exists anywhere in the app (grep of app/src). In Base Application 29.0, Planning-Get Parameters AtSKU raises OnAtSKUOnAfterCopyFromItem whenever no stockkeeping unit exists. AtSKU has 14 callers, including the Item table, Reservation Management, Lead-Time Management, Requisition Line, Planning Component, Calculate Prod. Order, Prod. Order Component, Item Vendor and the Inventory reorder report. No test runs these flows as a user without a GSO permission set (GSOPermissionTests uses D365 BUS FULL ACCESS plus GSO - USER).
- **Failure scenario:** a tenant installs the app. A purchaser who has D365 BUS FULL ACCESS but no GSO or GSO - User set runs Calculate Regenerative Plan, or validates a requisition line, for an item without a stockkeeping unit. The read on GSO Setup fails with a permission error. The Dynamic Provider is off by default, so the user has not opted into anything.
- **Impact:** standard planning, ordering and reservation flows could break for every user who was not assigned the app's permission set.
- **Fix:** read GSO Setup only through an object with inherent permissions. For example, set InherentEntitlements and InherentPermissions on GSO Setup (and on the log, for the Dynamic Supply insert), or guard the subscriber with a cached, permission-safe enabled flag (if not Setup.ReadPermission() then exit) before any other work. Keep the fail-open behaviour.
- **Acceptance test:** a test that switches to a user with only D365 BUS FULL ACCESS (Permissions Mock or Library - Lower Permissions), with and without the provider enabled, then runs requisition line validation and Calculate Plan for an item without a stockkeeping unit. No error, and stored values stand when the provider is off.

### F-02: Intermittency is measured per calendar day, so working-day sellers look intermittent

- **Severity:** High. **Category:** Business logic. **Confidence:** High. **Verification:** confirmed by static trace and arithmetic; not executed.
- **Evidence:** GSODemandStatistics.Codeunit.al:104 sets CalendarDays to the window length, and line 117 sets ADI := CalendarDays / SellingDays. GSOPolicyAdvisor.Codeunit.al:234 to 236 recommends Lot-for-Lot when ADI is at or above the Lumpy ADI Threshold (default 1.32, the Syntetos-Boylan cut-off, which assumes demand buckets such as weeks or months). The demo data comment states the assumption ("demand on 90%+ of days"), and the tests use daily sales for the smooth pattern (GSOPolicyAdvisorTests) while GSOCalculatorTests notes that 30 sales in 90 days is ADI 3, intermittent.
- **Failure scenario:** a B2B distributor ships every working day, Monday to Friday, over a 365-day window: ADI = 365 / 261 = 1.40, which is at or above 1.32. The item is classified intermittent or lumpy, and the advisor recommends Lot-for-Lot. An item sold three days a week gets ADI 2.3.
- **Impact:** wrong policy advice for most items in businesses that do not trade at weekends. With Auto-Update Policy on, policies are rewritten to Lot-for-Lot and reorder-point planning is abandoned. Run All also withholds its Fixed Reorder Qty. default (GSORunAll.Codeunit.al:60), and the safety-stock note warns of intermittent demand.
- **Fix:** measure ADI in weekly buckets (or a configurable period) before comparing with 1.32, or count only working days from the company base calendar. Recompute CV² on the same buckets.
- **Acceptance test:** an item with equal sales on every Monday to Friday for 52 weeks is classified smooth, not intermittent. An item with sales in 1 week out of 4 is classified intermittent.

### F-03: New app ID reuses every object ID and name of the released 1.29.x app

- **Severity:** High (if any tenant has 1.29.x installed). **Category:** Upgrade, lifecycle. **Confidence:** High on the facts. **Verification:** confirmed from manifests.
- **Evidence:** app/app.json declares ID 1847f862-8f8f-41bf-9bc1-e3093dc9c5b5, version 2.0.0.0, range 73030575 to 73030604. The NavxManifest of test/.alpackages "GMSOFT Limited_Inventory Planning_1.29.3.0.app" declares ID 16b338f4-22c0-4426-8d1b-946290d76d30 with the same range 73030575 to 73030604, and the same object names (for example table GSO Setup) and Item extension fields. README.md has no migration section for 1.x users. The upgrade codeunit cannot run for them (see F-16).
- **Failure scenario:** a customer on 1.29.3.0 installs 2.0.0.0. Installation conflicts on object IDs and names. The customer has to uninstall 1.x first, and the new app starts with empty setup and log. The Item flags GSO Exclude From Planning and GSO Service Level % are lost.
- **Impact:** existing customers lose their configuration and per-item settings, and may be stranded on 1.x.
- **Fix:** this is a recorded business decision (submit as a new app). Publish a migration path: for example, a final 1.x release that exports setup and item flags, and an import action in 2.0, or a configuration package with instructions. Document it in the README and the AppSource listing. Alternatively, keep the old app ID if an in-place upgrade matters more.
- **Acceptance test:** on a sandbox with 1.29.3.0 and data, follow the documented path. Setup values and per-item flags are present in 2.0.0.0 afterwards.

### F-04: Bulk and job-queue runs have no per-item error isolation

- **Severity:** Medium. **Category:** ERP practice, transactions. **Confidence:** High. **Verification:** confirmed by static trace.
- **Evidence:** RunBulk (GSORunAll.Codeunit.al:190 to 219) calls RunForItem directly and commits every 100 items. GSOSafetyStock CalculateBulk (line 185 onward) and the other bulk routines follow the same pattern. The calculators use Item.Validate and Modify(true), which can raise errors. The Result Code enum has an Error value that is never used.
- **Failure scenario:** item 1,250 in a nightly run raises a validation error (for example from an order-modifier or policy validation, or a record locked by another session). The job stops. Items 1,201 to 1,249 roll back, and items after 1,250 are not processed. The job queue shows one error.
- **Impact:** partial, unpredictable nightly results and silent staleness of parameters.
- **Fix:** run each item through Codeunit.Run (or a TryFunction-free wrapper codeunit), log failures with Result Code Error and the error text, and continue. Commit per item or per small batch.
- **Acceptance test:** a bulk run over three items where the middle one forces a validation error: items 1 and 3 are updated, item 2 has an Error log entry, and the run reports 2 of 3.

### F-05: Drop-shipment sales are counted as stocked demand

- **Severity:** Medium. **Category:** Business logic. **Confidence:** High. **Verification:** confirmed by static trace; field existence checked in Base Application symbols.
- **Evidence:** CollectDailyDemand (GSODemandStatistics.Codeunit.al:376 to 400) filters Item Ledger Entry by item, date and entry type only. Item Ledger Entry has field 47 Drop Shipment (Base Application 29.0 source).
- **Failure scenario:** an item ships 1,000 units a year by drop shipment and 100 from stock. Safety stock and reorder point are sized for 1,100 units.
- **Impact:** inflated stock and working capital for items that are partly drop-shipped.
- **Fix:** add SetRange("Drop Shipment", false) to the demand query, and do the same for lead time (see F-06).
- **Acceptance test:** an item with only drop-shipment sales has zero recorded demand, and a mixed item counts only stocked sales.

### F-06: Lead-time statistics include receipt corrections and drop-shipment receipts

- **Severity:** Medium. **Category:** Business logic. **Confidence:** High. **Verification:** confirmed by static trace; the Correction field was checked in Base Application symbols.
- **Evidence:** ComputePurchaseLeadTime (GSODemandStatistics.Codeunit.al:184 to 215) filters Purch. Rcpt. Line by No., Type and Posting Date only. TryGetReceiptLeadTime (line 471 to 473) uses Posting Date minus Order Date. Purch. Rcpt. Line has field 5817 Correction. Undo Receipt creates a correction line with the original Order Date and a later Posting Date.
- **Failure scenario:** a receipt posted 10 days after ordering is undone 30 days after ordering and received again. The history now holds three observations (10, 30, 30) instead of one (30).
- **Impact:** a distorted mean and standard deviation of lead time, which feeds safety stock directly through the D² × σLT² term.
- **Fix:** filter Correction = false and Quantity > 0, and exclude drop-shipment receipts.
- **Acceptance test:** an item with one receipt, undone and re-posted, yields exactly one lead-time observation.

### F-07: Company-wide values are supplied to every location without a stockkeeping unit

- **Severity:** Medium. **Category:** Business logic, multi-location. **Confidence:** Medium. **Verification:** confirmed by static trace and Base Application source.
- **Evidence:** the subscriber (GSOPlanningProvider.Codeunit.al:60 to 78) supplies the same item-level SS and ROP for any LocationCode and VariantCode without a stockkeeping unit. Demand statistics are company-wide (no location or variant filter in CollectDailyDemand). Standard BC already copies item-level values to each location, so this inherits standard behaviour, but the values themselves are computed from total demand.
- **Failure scenario:** a company with three locations and no stockkeeping units enables the provider. Planning holds the company-wide safety stock at each location: three times the intended buffer.
- **Impact:** over-stocking in multi-location companies, and no way to compute per-location parameters.
- **Fix:** document the limitation clearly in setup. In a later version, calculate per location or variant (demand filtered by location) and write to stockkeeping units.
- **Acceptance test:** with two locations and no stockkeeping units, the setup page warns, or per-location calculation produces values that sum to the company-wide requirement.

### F-08: Bulk Advise Policy has no confirmation and widens one selected row to the whole filter

- **Severity:** Medium. **Category:** Control, UX. **Confidence:** High. **Verification:** confirmed by static trace.
- **Evidence:** the GSOAdviseBulk action (GSOItemListExt.PageExt.al:58 to 79) calls AdviseBulk without a Confirm. GetScope (lines 100 to 107) treats a selection of one row as "no selection" and uses the list filter. The tooltip states this. Policies are written when Auto-Update Policy is on.
- **Failure scenario:** with Auto-Update on, a planner selects one item on an unfiltered Item List and clicks Advise Policy. Reordering policies are rewritten for every inventory item.
- **Impact:** mass change of master data without a prompt.
- **Fix:** confirm with the item count whenever Auto-Update Policy is on, and treat an explicit single-row selection as that row (offer "all filtered items" as a separate action).
- **Acceptance test:** with Auto-Update on, clicking the action shows a confirmation that names the count, and cancelling changes nothing.

### F-09: AppSource listing and documentation assets are incomplete or inconsistent

- **Severity:** Medium. **Category:** AppSource readiness. **Confidence:** High. **Verification:** confirmed from the files.
- **Evidence:** README.md states the requirement "BC 2026 wave 1 (v28)", while app.json targets platform and application 29.0. The README links docs/user-guide.md and docs/user-test-manual.md, which are deleted in the worktree. app.json has "screenshots": []. The README lists the screenshots and the telemetry privacy disclosure as outstanding work. test/app.json privacy, help and url fields point to insidebusinesscentral.com, unlike the main app.
- **Failure scenario:** a submission as a new app goes out with a wrong version requirement, broken documentation links and no screenshots.
- **Impact:** certification rework, and customer confusion.
- **Fix:** align the version statements, restore or re-link the documentation, add screenshots, publish the telemetry disclosure, and align the test app links.
- **Acceptance test:** a checklist review of the listing, README links resolving, and AppSourceCop clean.

### F-10: Apply Selected recomputes instead of applying the reviewed values

- **Severity:** Low. **Category:** Control. **Confidence:** High. **Verification:** confirmed by static trace (by design, per the code comment).
- **Evidence:** ApplySelected (GSORunAll.Codeunit.al:387 to 399) calls RunForItem(..., true) for each selected proposal and does not compare the result with the previewed values.
- **Failure scenario:** sales post between preview and apply. The applied reorder point differs from the one the planner approved, without notice.
- **Impact:** weaker review control.
- **Fix:** keep the recompute, but flag or skip lines whose result differs from the preview beyond a tolerance, and report them.
- **Acceptance test:** change history between preview and apply. The changed line is reported, not applied silently.

### F-11: A missing item returns zero with result code OK

- **Severity:** Low. **Category:** Data quality. **Confidence:** High. **Verification:** confirmed by static trace.
- **Evidence:** RunCalc (GSOSafetyStock.Codeunit.al:71 to 72) exits with 0 when Item.Get fails, without setting ResultCode, so callers see their default (OK). GSOReorderPoint follows the same pattern.
- **Failure scenario:** an item deleted between list load and calculation is reported as OK with value 0.
- **Impact:** misleading results in previews and telemetry.
- **Fix:** set a "not found" or Error result code and a note.
- **Acceptance test:** calling CalculateForItem with an unknown item number returns a non-OK result code.

### F-12: Zero variance overwrites an existing safety stock with 0

- **Severity:** Low. **Category:** Business logic. **Confidence:** Medium. **Verification:** confirmed by static trace.
- **Evidence:** the No buffer needed path (label at GSOSafetyStock.Codeunit.al:29) computes 0 and applies it like any other result.
- **Failure scenario:** a slow but perfectly regular item, with a manually set buffer for supplier risk, has its safety stock set to 0.
- **Impact:** loss of a deliberate manual buffer.
- **Fix:** offer a minimum safety stock (days of cover or quantity) or skip writing when the result is 0 and a manual value exists, with a log note.
- **Acceptance test:** with the new option on, a zero-variance item keeps its existing safety stock.

### F-13: Create Job Queue Entry creates a duplicate on every click

- **Severity:** Low. **Category:** UX. **Confidence:** High. **Verification:** confirmed by static trace.
- **Evidence:** the CreateJobQueueEntry action (GSOSetup.Page.al:154 to 183) inserts a new entry without checking for one that runs GSO Job Queue.
- **Failure scenario:** two clicks give two nightly runs.
- **Impact:** double processing and lock contention.
- **Fix:** open the existing entry if there is one.
- **Acceptance test:** a second click opens the existing entry.

### F-14: The Object ID Ninja configuration points at other partners' ranges

- **Severity:** Low. **Category:** ID governance. **Confidence:** High. **Verification:** confirmed from the file.
- **Evidence:** app/.objidconfig (untracked) declares 73032000 to 73032299 and 73569815 to 73569874. app.json declares only 73030575 to 73030604. The 73032000 range belongs to other partners per the GMSOFT ID registry notes.
- **Failure scenario:** a developer allocates a new ID from the tool and gets one outside the app's range.
- **Impact:** an ID collision or AppSource rejection.
- **Fix:** set the tool ranges to 73030575 to 73030604, and check the IDs used by the other apps per object type.
- **Acceptance test:** the tool proposes only IDs inside the app.json range.

### F-15: The ruleset uses a legacy LinterCop rule ID

- **Severity:** Low. **Category:** Tooling. **Confidence:** High. **Verification:** confirmed from the file.
- **Evidence:** app/app.ruleset.json suppresses LC0092. The project uses ALCops, where many LinterCop IDs were renamed.
- **Failure scenario:** the suppression no longer applies, or applies to the wrong rule.
- **Impact:** noise or a hidden diagnostic.
- **Fix:** map LC0092 using the ALCops migration table (alcops.dev/docs/lintercop-migration) and update the ruleset.
- **Acceptance test:** a build with ALCops shows the intended suppression and no unknown-rule warning.

### F-16: The upgrade step is a no-op and unreachable

- **Severity:** Low. **Category:** Upgrade, code hygiene. **Confidence:** High. **Verification:** confirmed by static trace.
- **Evidence:** OldJobQueueCodeunitId (GSOUpgrade.Codeunit.al:124 to 126) returns 73030593, which is the current ID of GSO Job Queue (GSOJobQueue.Codeunit.al:12). Under the new app ID there is no upgrade path from 1.x.
- **Failure scenario:** none at runtime. Maintainers may rely on it for migration.
- **Impact:** false assurance and dead code.
- **Fix:** remove it, or replace it with the migration chosen for F-03.
- **Acceptance test:** the upgrade codeunit contains only reachable steps that have tests.

### F-17: No AppSourceCop baseline for the new app ID

- **Severity:** Low. **Category:** AppSource tooling. **Confidence:** High. **Verification:** confirmed from the configuration and the global ID notes.
- **Evidence:** app/AppSourceCop.json sets baselinePackageCachePath, but no 2.0.0.0 baseline exists for app ID 1847f862.
- **Failure scenario:** after release, a breaking change in 2.x is not detected.
- **Impact:** upgrade breakage for 2.x customers.
- **Fix:** store the released 2.0.0.0 package as the baseline right after publication.
- **Acceptance test:** AppSourceCop runs breaking-change checks against 2.0.0.0.

### Strengths observed

- One statistics engine with a clear cache and invalidation rule (TTL, work date, window, consumption flag).
- An explanation and diagnostics in every log entry, with result codes.
- Validate + Modify(true) on Item fields, so standard validation runs.
- Retention policy registration, Guided Experience setup, upgrade tags, telemetry with an extension-publisher scope, EUII classification of User ID.
- A fail-open provider that never touches real stockkeeping units.
- Bulk actions that keep multi-selection marks (Copy, not CopyFilters).
- 236 test procedures across 12 codeunits, plus demo and test data generators.
- Translations in six languages with no untranslated units.

## 4. Gaps

These are missing capabilities or missing evidence, not defects.

- **Not executed:** no compile, test run or install in this audit. The coverage file test/.coverage/coverage.json is untracked and dated 29 Oct 2026. It records 237 test statuses (223 passed, 14 failed) and does not include GSO Permission Tests.
- **Missing inputs:** no AGENTS.md or APP.md. docs/user-guide.md and docs/user-test-manual.md are deleted in the worktree.
- **Test gaps:** working-day-only demand, drop shipments, receipt corrections, multi-location without stockkeeping units, bulk error isolation, a lower-permission user in standard planning flows, and an end-to-end planning worksheet run.
- **Functional gaps against the market:** no forecasting or seasonality (history-only averages), no location or variant level calculation, no forecast-error-based safety stock, no Poisson or other non-normal model for intermittent demand, no ABC/XYZ segmentation of service levels, no supplier lead-time reliability scoring, no what-if on inventory value before apply.
- **Unknown:** the size of the 1.x installed base, and actual runtime behaviour of F-01 in SaaS.

## 5. Competitor and Tier-1 benchmark

Sources were accessed on 2026-12-05. "Unknown" means no evidence was found, not that the feature is absent. Competitor descriptions come from vendor listings and search summaries, not hands-on testing.

| Capability | GMSOFT Inventory Planning | Insight Works (Enhanced Forecasting Worksheet, Item Planning Review) | EazyStock | Netstock | GMDH Streamline |
|---|---|---|---|---|---|
| Statistical safety stock by service level | Yes (Z-score, demand and lead-time variance) | Formula-based, user-defined | Yes | Yes (demand variability, lead time, service level) | Yes |
| Lead-time variability or supplier performance | Lead-time variance from receipts | Unknown | Unknown | Yes (monitors lead-time accuracy) | Unknown |
| Forecasting | No | Yes (Azure AI forecasts) | Yes | Yes | Yes (seasonality, trend) |
| Intermittent demand handling | ADI/CV² classification (see F-02) | Unknown | Unknown | Unknown | Unknown |
| Location or SKU level | No (company-wide) | Unknown | Unknown | Unknown | Unknown |
| Native in Business Central | Yes | Yes | Connector to external SaaS | Connector to external SaaS | Integration to external tool |
| Writes parameters to items | Yes, with preview worksheet | Yes (Planning FastTab) | Yes (per listing) | Unknown | Unknown |
| Price | Free | Free or subscription (check listing) | Subscription | Subscription | Subscription |

| Capability | Business Central standard | D365 Supply Chain Management | SAP S/4HANA | Oracle Fusion Cloud SCM |
|---|---|---|---|---|
| Automatic safety stock | No (manual fields) | Safety stock journal: proposal from historical issues, optional service level and lead-time margin | Automatic safety stock from service level, forecast accuracy (MAD) and replenishment lead time | Statistical safety stock from forecasts and forecast error (MAD, MAPE, intermittent); days of cover |
| Reorder point | Manual | Min/max coverage | Automatic reorder point = safety stock + daily requirement × lead time (MRP types VM, V2) | Days of cover and service-level methods |
| Review before apply | Not applicable | Journal: calculate, edit, post; shows inventory value impact | Planning run results | Plan review |
| Intermittent demand | Not applicable | Unknown | Unknown | Poisson for intermittent demand (Replenishment Planning) |
| Location level | Stockkeeping units | Coverage dimensions (site, warehouse) | Plant level | Organization level |

**Position:** Inventory Planning brings the Tier-1 "calculate a proposal, review, apply" pattern (as in the D365 SCM safety stock journal) natively into Business Central for free, which no evidence shows standard BC doing. It trails paid tools on forecasting, location granularity and supplier analytics, and it trails Tier-1 on forecast-error-based safety stock and intermittent-demand models.

**Citations:**

- Insight Works Enhanced Forecasting Worksheet listing: https://appsource.microsoft.com/en-us/product/dynamics-365-business-central/PUBID.insight-works%7CAID.97e74e31-5361-40d4-af71-58c140d057b4%7CPAPPID.97e74e31-5361-40d4-af71-58c140d057b4 (accessed 2026-12-05)
- Insight Works Item Planning Review listing: https://appsource.microsoft.com/en-nz/product/dynamics-365-business-central/PUBID.insight-works%7CAID.2825c318-9ffb-4119-abca-603fc85abd77%7CPAPPID.2825c318-9ffb-4119-abca-603fc85abd77 (accessed 2026-12-05)
- Insight Works article on custom reorder control: https://dmsiworks.com/blog/business-central-forecasting-fixed-stop-stockouts-with-custom-reorder-control (accessed 2026-12-05)
- EazyStock Business Central integration listing: https://appsource.microsoft.com/en-us/product/dynamics-365-business-central/PUBID.eazystock%7CAID.eazystock_integration%7CPAPPID.5a2564a8-a6b2-417b-bd10-08b1897f9f67 (accessed 2026-12-05)
- EazyStock review of BC reordering policies: https://www.eazystock.com/blog/a-review-of-business-centrals-inventory-planning-and-reordering-policies/ (accessed 2026-12-05)
- Netstock offer: https://appsource.microsoft.com/es-es/product/saas/netstockoperationsltd1666871281459.netstock_offer3 (accessed 2026-12-05)
- Netstock safety stock article: https://www.netstock.com/blog/safety-stock-meaning-formula-how-to-calc (accessed 2026-12-05)
- GMDH Streamline profile: https://www.sourceforge.net/software/product/GMDH-Streamline (accessed 2026-12-05)
- Powerblox Stock Control listing: https://appsource.microsoft.com/en-us/product/DynamicsBC/PUBID.powerblox1677140592963%7CAID.pbl-stock-control%7CPAPPID.dc7262cd-21e2-4e91-bb23-afba0a916d38 (accessed 2026-12-05)
- Websan Auto Item Forecast listing: https://appsource.microsoft.com/en-us/product/dynamics-365-business-central/PUBID.websan-solutions-inc%7CAID.dynamics-365-auto-item-forecast-001%7CPAPPID.759eb928-6b01-4581-841c-f6180f81b9a2 (accessed 2026-12-05)
- Business Central planning parameters: https://learn.microsoft.com/dynamics365/business-central/design-details-planning-parameters (accessed 2026-12-05)
- D365 SCM safety stock journal: https://learn.microsoft.com/dynamics365/supply-chain/master-planning/safety-stock-journal (accessed 2026-12-05)
- SAP automatic reorder point blog: https://blogs.sap.com/2023/02/15/automatic-reorder-point-mrp-type-v2-or-vm-planning-part-1/ (accessed 2026-12-05)
- SAP Help, safety stock calculation: https://help.sap.com/saphelp_46C/helpdata/EN/7d/c27a2e454011d182b40000e829fbfe/content.htm (accessed 2026-12-05; older release documentation)
- Oracle safety stock planning methods: https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26b/faspf/safety-stock-planning-methods.html (accessed 2026-12-05)
- Oracle Replenishment Planning safety stock: https://docs.oracle.com/en/cloud/saas/supply-chain-and-manufacturing/26b/faurp/how-safety-stock-is-calculated-in-oracle-replenishment-planning.html (accessed 2026-12-05)
- Microsoft Learn, inherent permissions and AppSourceCop permission rules (AS0110 to AS0113): https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0112 (accessed 2026-12-05)

## 6. Weighted score

Each criterion is rated 0 to 5. Points = weight × rating / 5. Lower and upper bounds reflect what is unknown (nothing executed, F-01 unverified, installed base unknown).

| Criterion | Weight | Rating | Points | Lower | Upper | Basis |
|---|---|---|---|---|---|---|
| Technical quality | 20 | 3.5 | 14.0 | 12.0 | 16.0 | Clean structure, caching, 236 tests; no error isolation; not compiled here |
| Business logic | 20 | 3.0 | 12.0 | 10.0 | 14.0 | Sound formulas; F-02, F-05, F-06, F-07 |
| ERP practices | 15 | 3.5 | 10.5 | 9.0 | 12.0 | Validate and Modify(true), retention, job queue; F-04, F-10 |
| Functional completeness | 10 | 3.0 | 6.0 | 5.0 | 7.0 | Four calculators, advisor, worksheet, provider; no forecast or location level |
| Competitor positioning | 10 | 3.0 | 6.0 | 5.0 | 7.0 | Free and native, behind paid tools on forecasting |
| Tier-1 benchmarking | 10 | 2.5 | 5.0 | 4.0 | 6.0 | Proposal pattern matches D365 SCM; no forecast-error or Poisson models |
| UX | 5 | 3.5 | 3.5 | 3.0 | 4.0 | Worksheet, explanations, item actions; F-08, F-13 |
| AppSource readiness | 5 | 2.5 | 2.5 | 2.0 | 3.0 | F-09, F-17; translations complete |
| Security and enterprise readiness | 5 | 3.0 | 3.0 | 2.0 | 3.5 | Permission sets, telemetry, EUII; F-01 |
| **Total** | **100** | | **62.5** | **52.0** | **72.5** | Provisional |

**Band:** 60 to 69, needs improvement. The score is provisional because no build or test ran in this audit and F-01 is unverified.

**Release gates:** no confirmed critical defect, so not FAIL. There is an unresolved, credible critical risk (F-01), so the verdict is **HOLD**.

## 7. Roadmap

| Priority | Item | Findings | Effort | Dependencies | Affected objects | Acceptance criteria |
|---|---|---|---|---|---|---|
| P0 critical | Prove or fix the permission path of the planning provider | F-01 | 0.5 to 1 day | Lower-permission test library | GSO Planning Provider, GSO Setup, GSO Calculation Log, tests | Standard planning and requisition flows run without error for a user with no GSO permission set, provider on and off |
| P1 essential | Weekly (or configurable) buckets for ADI and CV² | F-02 | 1 to 2 days | None | GSO Demand Statistics, GSO Policy Advisor, tests, demo data | Working-day seller classified smooth; intermittent pattern still detected |
| P1 essential | Migration path from 1.29.x and README section | F-03, F-16 | 2 to 4 days | Decision on migration approach | GSO Upgrade or a new import codeunit, README | Documented path preserves setup and item flags in a sandbox |
| P1 essential | Per-item error isolation in bulk and job queue | F-04, F-11 | 1 to 2 days | None | GSO Run All, calculators, GSO Job Queue, Result Code | A failing item is logged with Error and the run continues |
| P1 essential | Exclude drop shipments and receipt corrections | F-05, F-06 | 0.5 day | None | GSO Demand Statistics, tests | Drop-ship-only item has no demand; undone receipt counted once |
| P1 essential | Listing and documentation clean-up | F-09, F-14, F-15, F-17 | 1 to 2 days | Screenshots, privacy text | README, app.json, test/app.json, .objidconfig, ruleset, AppSourceCop.json | Links resolve; versions agree; tool ranges inside app range |
| P2 competitive | Confirmations and safer scope for bulk advise; single job queue entry; preview variance check | F-08, F-10, F-13 | 1 to 2 days | None | Item List extension, GSO Setup page, GSO Run All | Confirm shows count; duplicates prevented; changed lines flagged |
| P2 competitive | Location and variant level calculation written to stockkeeping units | F-07 | 5 to 10 days | Design of SKU write-back | Demand Statistics, calculators, provider, worksheet | Per-location values sum to company requirement |
| P2 competitive | Minimum safety stock option (days of cover) | F-12 | 0.5 to 1 day | None | GSO Setup, GSO Safety Stock | Zero-variance item keeps a configured minimum |
| P3 differentiation | ABC/XYZ segmentation driving service levels; inventory value impact in the worksheet | Gaps | 5 to 8 days | None | Setup, worksheet, new segmentation codeunit | Worksheet shows value change per line and per class |
| P3 differentiation | Intermittent-demand safety stock (for example Poisson or bootstrap) | Gaps | 3 to 5 days | P1 ADI fix | GSO Safety Stock, GSO Math | Lumpy items get a non-normal buffer with a logged method |
| P4 innovation | Forecast-based demand (BC demand forecast or Azure ML) and forecast-error safety stock | Gaps | 10 to 20 days | Forecast source decision | Demand Statistics, setup | Safety stock uses forecast error when a forecast exists |

## 8. Coverage ledger

All 45 AL files were read individually in full (status: Read). Git status: M = modified, ?? = untracked, blank = unchanged.

| File | Lines | Object | Git | Findings |
|---|---|---|---|---|
| app/src/Codeunits/GSODemandStatistics.Codeunit.al | 521 | codeunit 73030585 GSO Demand Statistics | M | F-02, F-05, F-06 |
| app/src/Codeunits/GSOEOQ.Codeunit.al | 378 | codeunit 73030589 GSO EOQ | M | F-04 |
| app/src/Codeunits/GSOInstall.Codeunit.al | 62 | codeunit 73030594 GSO Install | M | None |
| app/src/Codeunits/GSOJobQueue.Codeunit.al | 52 | codeunit 73030593 GSO Job Queue | M | F-04, F-16 |
| app/src/Codeunits/GSOMath.Codeunit.al | 65 | codeunit 73030586 GSO Math | M | None |
| app/src/Codeunits/GSOPlanningProvider.Codeunit.al | 271 | codeunit 73030592 GSO Planning Provider | M | F-01, F-07 |
| app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al | 292 | codeunit 73030590 GSO Policy Advisor | M | F-02, F-08 |
| app/src/Codeunits/GSOReorderPoint.Codeunit.al | 331 | codeunit 73030588 GSO Reorder Point | M | F-11 |
| app/src/Codeunits/GSORunAll.Codeunit.al | 400 | codeunit 73030591 GSO Run All | M | F-02, F-04, F-10 |
| app/src/Codeunits/GSOSafetyStock.Codeunit.al | 297 | codeunit 73030587 GSO Safety Stock | M | F-04, F-11, F-12 |
| app/src/Codeunits/GSOTelemetry.Codeunit.al | 152 | codeunit 73030596 GSO Telemetry | M | None |
| app/src/Codeunits/GSOUpgrade.Codeunit.al | 128 | codeunit 73030595 GSO Upgrade | M | F-16 |
| app/src/Enums/GSOCalculationType.Enum.al | 35 | enum 73030575 GSO Calculation Type | | None |
| app/src/Enums/GSOCostSource.Enum.al | 23 | enum 73030579 GSO Cost Source | | None |
| app/src/Enums/GSOEOQWriteTarget.Enum.al | 19 | enum 73030578 GSO EOQ Write Target | | None |
| app/src/Enums/GSOPolicyRecommendation.Enum.al | 31 | enum 73030577 GSO Policy Recommendation | | None |
| app/src/Enums/GSOResultCode.Enum.al | 68 | enum 73030576 GSO Result Code | | F-04 |
| app/src/PageExtensions/GSOItemCardExt.PageExt.al | 160 | pageextension 73030575 GSO Item Card Ext | | None |
| app/src/PageExtensions/GSOItemListExt.PageExt.al | 108 | pageextension 73030576 GSO Item List Ext | | F-08 |
| app/src/Pages/GSOCalculationLog.Page.al | 106 | page 73030576 GSO Calculation Log | M | None |
| app/src/Pages/GSOPlanningWorksheet.Page.al | 308 | page 73030577 GSO Planning Worksheet | | F-10 |
| app/src/Pages/GSOSetup.Page.al | 250 | page 73030575 GSO Setup | | F-13 |
| app/src/PermissionSets/GSO.PermissionSet.al | 16 | permissionset 73030575 GSO | | F-01 |
| app/src/PermissionSets/GSOUser.PermissionSet.al | 38 | permissionset 73030576 GSO - User | | F-01 |
| app/src/TableExtensions/GSOItemExt.TableExt.al | 28 | tableextension 73030575 GSO Item Ext | | F-03 |
| app/src/Tables/GSOCalculationLog.Table.al | 161 | table 73030576 GSO Calculation Log | | None |
| app/src/Tables/GSOPlanningProposal.Table.al | 110 | table 73030577 GSO Planning Proposal | | None |
| app/src/Tables/GSOSetup.Table.al | 191 | table 73030575 GSO Setup | | F-01 |
| demo/src/GSODemo.PermissionSet.al | 13 | permissionset 60200 GSO Demo | M | None |
| demo/src/GSODemoData.Codeunit.al | 148 | codeunit 60200 GSO Demo Data | M | F-02 (evidence) |
| demo/src/GSODemoSetupExt.PageExt.al | 68 | pageextension 60200 GSO Demo Setup Ext | M | None |
| demo/src/GSOTestData.Codeunit.al | 412 | codeunit 60201 GSO Test Data | ?? | None |
| demo/src/GSOTestHistoryProfile.Enum.al | 18 | enum 60200 GSO Test History Profile | ?? | None |
| test/src/GSOCalculatorTests.Codeunit.al | 729 | codeunit 50201 GSO Calculator Tests | | F-02 (evidence) |
| test/src/GSODemandStatsTests.Codeunit.al | 560 | codeunit 50203 GSO Demand Stats Tests | | Gaps |
| test/src/GSOEOQTests.Codeunit.al | 467 | codeunit 50205 GSO EOQ Tests | | None |
| test/src/GSOLifecycleTests.Codeunit.al | 411 | codeunit 50209 GSO Lifecycle Tests | | F-16 |
| test/src/GSOMathTests.Codeunit.al | 72 | codeunit 50200 GSO Math Tests | | None |
| test/src/GSOPageTests.Codeunit.al | 529 | codeunit 50210 GSO Page Tests | | None |
| test/src/GSOPermissionTests.Codeunit.al | 80 | codeunit 50211 GSO Permission Tests | | F-01 |
| test/src/GSOPlanningProviderTests.Codeunit.al | 369 | codeunit 50208 GSO Planning Provider Tests | | F-01, F-07 |
| test/src/GSOPolicyAdvisorTests.Codeunit.al | 520 | codeunit 50206 GSO Policy Advisor Tests | | F-02 (evidence) |
| test/src/GSORunAllTests.Codeunit.al | 621 | codeunit 50207 GSO Run All Tests | | F-02 (evidence) |
| test/src/GSOSafetyStockROPTests.Codeunit.al | 809 | codeunit 50204 GSO Safety Stock ROP Tests | | None |
| test/src/GSOTestLibrary.Codeunit.al | 224 | codeunit 50202 GSO Test Library | | None |

**Coverage:** 45 of 45 AL files read (100 percent), 10,651 lines.

**Other files read:** app/app.json, demo/app.json, test/app.json, app/AppSourceCop.json, app/app.ruleset.json, app/.vscode/settings.json, app/.objidconfig, README.md, .gitignore, bc-inventory-planning.code-workspace, .altestrunner/config.json, the seven translation files (trans-unit counts and states), test/.coverage/coverage.json, the git log (67 commits).

**Symbols inspected:** Base Application 29.0.54011.56136 from app/.alpackages (Planning-Get Parameters AtSKU and its callers, Item Ledger Entry keys and fields, Purch. Rcpt. Line fields). The NavxManifest of Inventory Planning 1.29.3.0 from test/.alpackages.

**Exclusions:** .alpackages packages (vendor symbols; only inspected as listed), generated translation content beyond counts and states, docs/audits (the existing Copilot report was not read, to keep this audit independent).

**Tools:** Microsoft Learn search, bc-code-intel workspace initialization, web search. No compiler, test runner or Business Central instance was used.

## 9. Source integrity and delivery verification

**Baseline:** captured on 2026-12-05 at 16:16:17 (GMT Standard Time) before any audit tool ran, and stored outside the repository in the session scratchpad. It holds HEAD and branch, git status (porcelain, all untracked files), SHA-256 of the unstaged and staged diffs, and SHA-256 of every tracked and untracked, non-ignored file (81 entries, of which 2 are deleted files recorded as missing).

**Baseline state:** HEAD 0e619d94ecba24dddf4f543b2b2465a5c0c49504 on main. 26 modified tracked files, 2 deleted (docs/user-guide.md, docs/user-test-manual.md), untracked files app/.objidconfig, demo/src/GSOTestData.Codeunit.al, demo/src/GSOTestHistoryProfile.Enum.al, test/.coverage/coverage.json and the existing Copilot report pair in docs/audits. Unstaged diff SHA-256 f9dadfb4b5b257fe79ea7e9aad54a7a01c6b6eedb5b3844b68281a5a2b872e99. Staged diff empty (e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855).

**Pre-write check (16:26, before creating these reports):** HEAD, branch, status, both diff hashes and all 81 file hashes identical to the baseline.

**Post-write check:** After both reports were written, HEAD, branch, the unstaged and staged diff hashes and all 81 baseline file hashes (including the 2 missing deleted files) were identical to the baseline. The only differences were two new untracked paths, the report pair named below. No source, configuration, test or other file was created, modified or deleted. The check is run again after this text is final, and the result is given in the chat summary.

**Deliverables:**

- docs/audits/Inventory-Planning-Product-Audit-Claude-2026-12-05-162645.md
- docs/audits/Inventory-Planning-Product-Audit-Claude-2026-12-05-162645.pdf

**PDF verification:** The PDF was rendered locally with reportlab (Arial fonts) from this Markdown, with a GMSOFT cover, a contents page and Page N of M numbering. Verification used PyMuPDF: every page rasterizes and none is blank, and every Markdown text unit (773 headings, paragraphs, list items and table cells) is found in the extracted PDF text after whitespace and running footers are removed.

**Limitations:** static audit only. The score is provisional. F-01 needs a runtime test. Competitor facts come from public listings and search summaries.
