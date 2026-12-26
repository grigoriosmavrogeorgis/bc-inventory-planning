---
title: "Inventory Planning"
subtitle: "4. Technical Reference"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: Technical Reference

For developers and partners. It describes the app as built from the `main` branch of `grigoriosmavrogeorgis/bc-inventory-planning` at version 2.0.0.0.

## 1. App identity

| Property | Value |
|---|---|
| App ID | `96f4c43f-99dc-4728-9595-b316806bd05d` |
| Name | Inventory Planning |
| Publisher | GMSOFT Limited |
| Version | 2.0.0.0 |
| Platform / Application | 29.0.0.0 |
| Runtime | 18.0 |
| Object IDs | 73569801-73569825 (uses 73569801-73569820, per object type) |
| Namespace | `GMSoft.InventoryPlanning` |
| Affix | `GSO ` (mandatory affix in `AppSourceCop.json`) |
| Features | `NoImplicitWith`, `TranslationFile` |
| Locales | en-US (source), en-GB, de-DE, el-GR, es-ES, fr-FR, it-IT, nl-NL |
| Dependencies | None |
| Resource exposure | Debugging, source download and source in symbols all disallowed |
| Internals visible to | Inventory Planning Tests (`372ec610-8920-4fd0-9532-82a542268c45`) |
| Entitlements | None (free app) |
| Telemetry | `applicationInsightsConnectionString` set in `app.json`; events are publisher-scope |
| Supported countries | 72, listed in `AppSourceCop.json` |

Companion apps in the same repository:

| App | ID | Version | Object IDs |
|---|---|---|---|
| Inventory Planning Tests | `372ec610-8920-4fd0-9532-82a542268c45` | 2.0.0.0 | 50200-50299 |
| Inventory Planning Demo Data | `171e8ba7-e71a-4e2f-af2f-8710ccb3bc39` | 2.0.0.0 | 60200-60299 |

Inventory Health Check 2.0.0.0 declares the same ID block. IDs were picked per object type so that no ID is used by both apps; check both before adding an object. The mapping from earlier IDs is in `app/OBJECT-IDS.md`.

## 2. Repository layout

```
source/
  app/        the AppSource app (src/, Translations/, logo/, app.json, AppSourceCop.json, app.ruleset.json)
  test/       automated tests (src/)
  demo/       demo and test data (src/)
  docs/       this documentation set; docs/audits holds the product audits
  tools/translation/   XLIFF scripts and glossaries
app/src/
  Tables/ TableExtensions/ Pages/ PageExtensions/ Codeunits/ Enums/ PermissionSets/
```

## 3. Architecture

```
Item Ledger Entries (Sale; Consumption and Assembly Consumption if enabled)
   |
   v
GSO Demand Statistics  (one pass per item, cached 5 min)  <-- Purch. Rcpt. Line, Item.Lead Time Calculation
   |
   +--> GSO Safety Stock --+
   +--> GSO EOQ -----------+--> GSO Run All (order: advisor, safety stock, EOQ, reorder point, maximum inventory)
   +--> GSO Reorder Point -+        |
   +--> GSO Policy Advisor          +--> Item fields (standard) + GSO Calculation Log
                                    +--> GSO Planning Worksheet (temporary GSO Planning Proposal)
GSO Planning Provider --> Planning-Get Parameters.OnAtSKUOnAfterCopyFromItem
GSO Job Queue --> Run All or one calculator
```

All calculators read demand and lead time through `GSO Demand Statistics`, so they share one definition of demand.

## 4. Business rules enforced in code

- Items that are not of type Inventory, are blocked, or have `GSO IP Exclude From Planning` are skipped by every calculator, bulk run and the provider; the log records the result code.
- With `Skip Make-to-Order`, items with Manufacturing Policy Make-to-Order or Reordering Policy Order are skipped by safety stock, reorder point and the advisor (the advisor recommends Order). EOQ does not check this.
- Demand is `-Quantity` of Item Ledger Entries with Entry Type Sale (plus Consumption and Assembly Consumption when `Include Consumption Demand`), netted per posting date. A day with net demand of zero or less is not a demand day.
- Mean and sample variance (n-1) are taken over all calendar days of the window; ADI is calendar days / demand days; CV2 is the squared coefficient of variation of the per-day demand sizes.
- Z-score uses the Acklam inverse normal approximation; service levels at or below 50 percent give 0, input is clamped at 99.999 percent.
- Safety stock = Z x sqrt(LT x demand variance + average demand^2 x LT variance). Lead time variance is only available from purchase receipts.
- Reorder point = average demand x lead time + safety stock (safety stock is 0 if `Include Safety Stock` is off); capped at Maximum Inventory unless the run will rewrite Maximum Inventory.
- EOQ = sqrt(2 x annual demand x ordering cost / (unit cost x holding rate)), annual demand = average daily demand x 365. Capped at `Max EOQ Months` of demand. When the target is Reorder Quantity: raised to Minimum Order Quantity, rounded up to the Order Multiple, reduced to Maximum Order Quantity (rounded down to the multiple).
- Maximum Inventory is written only for items whose Reordering Policy is Maximum Qty., when ROP and EOQ are usable and `Apply Maximum Inventory` is on.
- A zero EOQ is logged as Zero Result and not written.
- In Run All the default policy Fixed Reorder Qty. is stamped on blank-policy items only when the advisor recommends Fixed Reorder Qty. or has insufficient data.
- Bulk runs commit every 100 visited items and take update locks on the items they write.
- The provider fails open: when an item cannot be calculated, the stored values stand.

## 5. Tables

| ID | Table | Purpose |
|---|---|---|
| 73569804 | GSO Setup | Single-record setup (key `Primary Key`) |
| 73569805 | GSO Calculation Log | One row per calculation attempt (keys: `Entry No.`; `Item No.`, `Calculation Type`, `Calculation DateTime`) |
| 73569806 | GSO Planning Proposal | Worksheet buffer; used as a temporary table |
| 73569801 | GSO Item Ext (table extension of Item) | Per-item controls |

### 5.1 Key fields

**GSO Setup**: History Window (Days) (30-1095), Min Demand Observations, Round Up Results, Log History, Skip Make-to-Order, Default Lead Time (Days), Include Consumption Demand, Trend Warning Threshold %, Default Service Level % (70-99.99), Apply Safety Stock, Include Safety Stock, Apply Reorder Point, Set Policy When None, Apply Maximum Inventory, Ordering Cost, Holding Rate, Max EOQ Months, EOQ Write Target, Cost Source, Apply EOQ, Lumpy ADI Threshold, Erratic CV2 Threshold, Perishable Means Max Qty., Auto-Update Policy, Dynamic Provider Enabled. `GetSetup()` creates the record when it is missing and survives a lost insert race.

**GSO Calculation Log**: Entry No. (AutoIncrement), Calculation Type, Item No., Calculation DateTime, User ID, Avg Daily Demand, Demand Std Dev, Demand Observations, Avg Demand Interval (ADI), Demand CV Squared, Demand Pattern, Lead Time (Days), Lead Time Std Dev, Lead Time Source, Service Level %, Z Score, Annual Demand, Unit Cost, Holding Cost, Ordering Cost, Raw Result, Result, Previous Value, Applied, Result Code, Recommended Policy, Note (250).

**GSO Planning Proposal**: Item No., Description, Selected, Item SystemId, current values (Safety Stock, Reorder Point, Reorder Quantity, Policy, Maximum Inventory), proposed values (Safety Stock, Reorder Point, EOQ, Maximum Inventory), Recommended Policy, Demand Pattern, SS / ROP / EOQ Result Code, Note.

**Item (table extension)**: field 73569801 `GSO IP Exclude From Planning` (Boolean), field 73569802 `GSO Service Level %` (Decimal 0-99.99, 0 = use setup).

## 6. Enums

| ID | Enum | Extensible | Values |
|---|---|---|---|
| 73569805 | GSO Calculation Type | Yes | Safety Stock, Reorder Point, EOQ, Policy Advice, Dynamic Supply, Maximum Inventory |
| 73569806 | GSO Result Code | Yes | OK (0), Insufficient Demand Data, No Lead Time Data, Item Blocked, Make-to-Order Skipped, Zero Demand, Zero Unit Cost, Zero Ordering Cost, Cap Applied, Not an Inventory Item, Excluded, Zero Result, Zero Holding Rate, Error (99) |
| 73569807 | GSO Policy Recommendation | Yes | Insufficient Data, Order, Lot-for-Lot, Fixed Reorder Qty., Maximum Qty. |
| 73569808 | GSO EOQ Write Target | No | Reorder Quantity, Order Multiple |
| 73569809 | GSO Cost Source | No | Last Direct Cost, Standard Cost, Unit Cost |

## 7. Codeunits

| ID | Codeunit | Responsibility |
|---|---|---|
| 73569809 | GSO Demand Statistics | Demand statistics, lead time resolution, trend and SKU advisory text. SingleInstance with a 5-minute per-item cache. Public: `ComputeDemandStats`, `ComputeLeadTime`, `ComputePurchaseLeadTime`, `DaysFromDateFormula`, `IsMakeToOrder`, `ClearCache`, `RecentWindowDays`, `ComputeTrendPct`, `GetSKUCount`, `BuildAdvisoryText` |
| 73569810 | GSO Math | `Sqrt`, `ZScore` |
| 73569811 | GSO Safety Stock | `CalculateForItem(ItemNo, ServiceLevelPct, Apply, ResultCode, Note)`, `CalculatePreview`, `CalculateBulk` |
| 73569812 | GSO Reorder Point | `CalculateForItem` (two overloads), `CalculatePreview` (two overloads), `SetIgnoreMaxInventoryCap`, `CalculateBulk` |
| 73569813 | GSO EOQ | `Calculate` (two overloads), `CalculatePreview`, `CalculateBulk` |
| 73569814 | GSO Policy Advisor | `AdviseForItem`, `AdvisePreview`, `AdviseBulk` |
| 73569815 | GSO Run All | `RunForItem`, `RunBulk`, `BuildProposals`, `ApplySelected`; internal helpers collect eligible item IDs |
| 73569816 | GSO Planning Provider | Subscriber for planning-time values; `TryGetPlanningValues`, `ClearCache`. SingleInstance |
| 73569817 | GSO Job Queue | Job Queue entry point (`TableNo = Job Queue Entry`); parameter ALL, SAFETYSTOCK, REORDERPOINT, EOQ, ADVISOR |
| 73569818 | GSO Install | Install codeunit: setup record, upgrade tags, Retention Policy registration, Manual Setup entry |
| 73569819 | GSO Upgrade | Upgrade codeunit with tagged steps |
| 73569820 | GSO Telemetry | Application Insights events |

The `GSO Setup` page, the Item pages and the Job Queue are the supported entry points. The calculators have public procedures, but the app publishes no integration events and does not document them as an extension API. Procedures marked `internal` are visible to the test app only.

## 8. Pages and page extensions

| ID | Object | Type | Notes |
|---|---|---|---|
| 73569804 | GSO Setup ("Inventory Planning Setup") | Card, UsageCategory Administration | Actions: Create Job Queue Entry, Planning Worksheet, Calculation Log, About SKU-Level Planning. Help page `inventory-planning-setup` |
| 73569805 | GSO Calculation Log ("Inventory Planning Calculation Log") | List, History, read-only, newest first | Help page `inventory-planning-log` |
| 73569806 | GSO Planning Worksheet ("Inventory Planning Worksheet") | Worksheet on a temporary table, Tasks | Actions: Load Items, Apply Selected, Select All, Clear Selection, Calculation Log, Setup. Help page `inventory-planning-worksheet` |
| 73569801 | GSO Item Card Ext (extends Item Card) | Page extension | Two fields in the Planning group; actions group "Inventory Planning" with Calculate All Planning Values, Calculate Safety Stock, Calculate Reorder Point, Calculate EOQ, Advise Reordering Policy, Calculation Log. Help page `inventory-planning-item-fields` |
| 73569802 | GSO Item List Ext (extends Item List) | Page extension | Actions Planning Worksheet, Calculate All (Selected/Filtered Items), Advise Policy (Selected/Filtered Items), promoted. Help page `running-the-calculators` |

`contextSensitiveHelpUrl` in `app.json` is `https://gmsoftdynamics.com/apps/free/inventory-planning/docs/`.

## 9. Events

The app publishes no events. It subscribes to:

| Publisher | Event | Subscriber |
|---|---|---|
| Planning-Get Parameters (99000855) | OnAtSKUOnAfterCopyFromItem | GSO Planning Provider: sets Safety Stock Quantity, Reorder Point and (if > 0) Reorder Quantity on the SKU buffer when the provider is enabled, no real SKU exists and the item can be calculated |
| Reten. Pol. Allowed Tables | OnRefreshAllowedTables | GSO Install: registers GSO Calculation Log with `Calculation DateTime` |
| Guided Experience | OnRegisterManualSetup | GSO Install: Manual Setup entry for GSO Setup, category Inventory |
| Job Queue Error Handler | OnAfterLogError | GSO Telemetry: INVPL-0021 for failed GSO Job Queue runs |
| Upgrade Tag | OnGetPerCompanyUpgradeTags, OnGetPerDatabaseUpgradeTags | GSO Upgrade: registers tags (no per-database steps yet) |

## 10. Telemetry

`Session.LogMessage` with `TelemetryScope::ExtensionPublisher`, data classification SystemMetadata, verbosity Normal.

| Event ID | Meaning | Custom dimensions |
|---|---|---|
| INVPL-0001 | Setup record created on install | none |
| INVPL-0010 | Setup page closed after a change | historyWindowDays, minDemandObservations, includeConsumption, serviceLevelPct, applySafetyStock, applyReorderPoint, applyMaxInventory, applyEOQ, eoqWriteTarget, costSource, autoUpdatePolicy, dynamicProvider, logHistory |
| INVPL-0020 | Scheduled run completed | mode, itemsProcessed, durationMs |
| INVPL-0021 | Scheduled run failed | mode, errorCode |
| INVPL-0030 | Bulk run from the Item List completed | calcType (ALL or ADVISOR), itemsInScope, itemsProcessed |
| INVPL-0040 | Worksheet Apply Selected | itemsSelected, itemsApplied |
| INVPL-0050 | Dynamic provider computed values for an item | none |

The IDs GSO0001-GSO0003 of version 1.0.0.0 are retired and must not be reused. Item numbers, quantities, costs and error text are not sent.

## 11. Install and upgrade

- `GSO Install` (Subtype Install, per company): creates the setup record, calls `RegisterFreshInstallTags`, registers the log for retention policies.
- `GSO Upgrade` (Subtype Upgrade, per company) steps, each guarded by an upgrade tag:

| Tag | Step |
|---|---|
| `GSO-UPG-MaxInvTrend-20260810` | Sets Trend Warning Threshold % to 30 where it was 0 and Apply Maximum Inventory to true. The tag predates the naming pattern and must never be renamed. |
| `GSO-INVPL-JobQueueCodeunitId-1.29.2.0` | Repoints Job Queue Entries of codeunit 73030593 to GSO Job Queue. |

New tags use `GSO-INVPL-<Step>-<version>`. Every new setup field needs a defaulting step, because `InitValue` does not apply to existing records.

## 12. Permissions

- `GSO` (73569803, caption "Inventory Planning - Admin"): includes `GSO - User`, adds `tabledata "GSO Setup"` and `"GSO Calculation Log"` = RIMD.
- `GSO - User` (73569804, caption "Inventory Planning - User"): `GSO Setup` and `GSO Calculation Log` = Ri, `GSO Planning Proposal` = RIMD, execute on the tables, all codeunits and the three pages.
- Codeunits declare their own `Permissions` for the tables they write (Item rm, GSO Setup ri, GSO Calculation Log ri, Stockkeeping Unit r, Job Queue Entry rm in the upgrade codeunit). A codeunit's Permissions property only raises an indirect permission the user already has, which is why the User set holds Ri on setup and log.
- Item writes rely on the user's standard Business Central permissions.
- `User ID` on the log is `EndUserIdentifiableInformation`; other log and setup fields are `CustomerContent`.

## 13. Build and release

- Compiler: AL Language 18 (`alc`) with CodeCop, AppSourceCop, UICop and ALCops (`ALCops.Common.dll`, `ALCops.LinterCop.dll`). The build must be clean. Rule changes are in `app/app.ruleset.json` (AS0081 and LC0092 are switched off with a written justification).
- Symbols: Microsoft Application 29.0 in `.alpackages`. The test and demo apps also need the built `.app` of Inventory Planning in their `.alpackages`.
- Signing: `GMSOFT-ISV\90-Shared\scripts\signing\sign.ps1 -App <app folder>` (Azure Artifact Signing, profile `gmsoft-public-trust`). Output in `releases\Signed`.
- Translations: `app/Translations/Inventory Planning.<locale>.xlf` and `.g.xlf`; scripts and glossaries in `tools/translation`. New captions go into `g.xlf` and every locale file.
- Apps in the 73M ID range cannot be sideloaded as per-tenant extensions; cloud sandboxes install through AppSource or as a dev extension.

## 14. Extending the app

- The enums Calculation Type, Result Code and Policy Recommendation are extensible; Cost Source and EOQ Write Target are not.
- The calculators write to Item with `Validate` and `Modify(true)`, so standard Item triggers run.
- Never reuse or rename released tags, field IDs or telemetry event IDs.
