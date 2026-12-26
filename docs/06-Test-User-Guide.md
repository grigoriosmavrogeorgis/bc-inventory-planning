---
title: "Inventory Planning"
subtitle: "6. Test User Guide"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: Test User Guide

This guide is for developers, QA and key users. Part A explains the automated test app. Part B is the user acceptance test (UAT) checklist to run before go-live or before an AppSource submission.

# Part A: Automated tests

## A1. The test app

| Property | Value |
|---|---|
| Name | Inventory Planning Tests |
| ID | `372ec610-8920-4fd0-9532-82a542268c45` |
| Version | 2.0.0.0, depends on Inventory Planning 2.0.0.0 |
| Object IDs | 50200-50299 |
| Folder | `source/test` |
| Dependencies | Inventory Planning; Microsoft test libraries Library Assert, Any, Permissions Mock and Application Test Library (29.0.0.0) |

The tests are in a separate app, so the AppSource package contains no test code. The app declares `internalsVisibleTo` for the test app, which lets the tests call the internal procedures and the upgrade steps without their tags. All test codeunits run with `TestPermissions = Disabled`, except the math tests, which need no data.

The shared builder codeunit `GSO Test Library` (50202) writes demand and receipt history as ledger rows directly, instead of posting documents, because the calculators read only Item No., Posting Date, Entry Type and Quantity from the Item Ledger and Order Date and Posting Date from receipt lines.

## A2. Test codeunits

| ID | Codeunit | Tests | Covers |
|---|---|---|---|
| 50200 | GSO Math Tests | 7 | Square root and Z-score: the numeric core |
| 50201 | GSO Calculator Tests | 27 | End-to-end calculators on crafted demand history and their guard rails |
| 50203 | GSO Demand Stats Tests | 31 | Netting, demand definition, statistics, caching, lead time resolution, trend and advisory text |
| 50204 | GSO Safety Stock ROP Tests | 42 | Safety stock and reorder point: service level priority, setup switches, skip rules, explanations, logging, bulk runs |
| 50205 | GSO EOQ Tests | 22 | Wilson value, caps, order modifiers, cost sources, write targets, skip rules, logging, bulk runs |
| 50206 | GSO Policy Advisor Tests | 22 | Every demand pattern and recommendation, auto-update, thresholds, logging, bulk runs |
| 50207 | GSO Run All Tests | 42 | Run All, bulk runs, worksheet proposals, Apply Selected |
| 50208 | GSO Planning Provider Tests | 16 | The dynamic provider, called through Planning-Get Parameters |
| 50209 | GSO Lifecycle Tests | 22 | Scheduled job and its parameter, upgrade steps, install registrations, setup defaults, permission sets |
| 50210 | GSO Page Tests | 40 | Item Card and Item List actions, worksheet, setup page, log page |
| 50211 | GSO Permission Tests | 2 | A planner can run Run All and the dynamic provider with the User permission set |

Codeunit 50202 is the shared library and holds no tests. Total: **273 tests** (counted from the `[Test]` procedures).

## A3. Running the tests

### In VS Code

1. Open the workspace `bc-inventory-planning.code-workspace`.
2. Download symbols for `app`, `test` and `demo` (AL: Download Symbols). Copy the built Inventory Planning `.app` into the `.alpackages` of the test and demo folders.
3. Publish Inventory Planning, then the test app, to a sandbox of version 29.
4. Run with the AL Test Runner extension, or open page **130451 AL Test Tool** in Business Central, choose **Get Test Codeunits > Select Test Codeunits**, select 50200-50211 and choose **Run**.

Apps in the 70M object ID range cannot be installed as per-tenant extensions. In a cloud sandbox, install Inventory Planning from AppSource or publish it as a dev extension, then publish the test app (IDs 50200-50299) from VS Code.

### In a pipeline

Use BcContainerHelper or AL-Go with the test app folder `test`, Business Central 29 artifacts and Inventory Planning as a dependency. Pass the ALCops analyzers (`ALCops.Common.dll`, `ALCops.LinterCop.dll`) with CodeCop, AppSourceCop and UICop when compiling the app.

### Expected result

All 273 tests pass. A failure names the test procedure, for example `JobQueue_UnknownParameter_ErrorsAndWritesNothing`; the name states the scenario and the expected outcome.

## A4. Writing new tests

- Add the test to the codeunit of its area, or a new codeunit in 50212-50299.
- Name it `Area_Situation_ExpectedResult`.
- Build data with `GSO Test Library`; give every test its own items so tests do not depend on each other.
- Statistics are cached: clear the cache (`GSO Demand Statistics`.`ClearCache`) between scenarios that change history for the same item.
- Test the codeunits, not the pages, unless the logic is on the page.

# Part B: User acceptance test checklist

Run the checklist in a sandbox with Inventory Planning 2.0.0.0 and the Inventory Planning Demo Data app, with:

- one planner with the permission set **Inventory Planning - User** (and permission to modify items),
- one administrator with **Inventory Planning - Admin** and **Inventory Planning Demo Data**,
- the test data created with **Create Test Data** on the setup page (26 `T-*` items) on a fixed work date W. Do not change the work date afterwards; the 90 days of history are counted back from W.

Record Pass or Fail and evidence for each case.

## B1. Baseline setup

Unless a case says otherwise, set Inventory Planning Setup to the values below before the calculation cases, and restore them after any case that changes them. Sign out and in after posting data or changing setup, so the five-minute statistics cache is empty.

| Field | Baseline |
|---|---|
| Demand History Window (Days) | **90** (the install default is 365) |
| Min Demand Observations | 20 |
| Count Consumption as Demand | No |
| Trend Warning Threshold % | 30 |
| Round Up Results to Whole Units | Yes |
| Skip Make-to-Order Items | Yes |
| Fallback Lead Time (Days) | 7 |
| Log Calculation History | Yes |
| Default Service Level % | 95 |
| Write Safety Stock to Item, Add Safety Stock to Reorder Point, Write Reorder Point to Item | Yes |
| Set Policy to Fixed Reorder Qty. when None | Yes |
| Write Maximum Inventory (ROP + EOQ) for Maximum Qty. Items | Yes |
| Ordering Cost (S) | 50 |
| Holding Rate | 0.25 |
| Maximum EOQ (Months of Demand) | 6 |
| EOQ Write Target | Reorder Quantity |
| Unit Cost Source | Last Direct Cost |
| Write EOQ to Item | Yes |
| Intermittent ADI Threshold / Erratic CV-Squared Threshold | 1.32 / 0.49 |
| Treat Shelf Life as Maximum Qty. | Yes |
| Auto-Update Item Reordering Policy | No |
| Supply Values at Planning Time (Dynamic) | No |

## B2. Test items

All `T-*` items are purchased items with Last Direct Cost 20 and Lead Time Calculation 7D. Sales are posted on days 1 to 90 (day 1 = W-89, day 90 = W), after an opening positive adjustment on W-90.

| Profile | Sales | Days with demand |
|---|---|---|
| ALT (T-ALT and most others) | Every day, 8 on odd days, 12 on even days | 90 |
| STEADY | Every day, 10 | 90 |
| ERRATIC | Every day, 2 on odd days, 18 on even days | 90 |
| INTERMIT | Every third day (days 3, 6, ... 90), 30 | 30 |
| LUMPY | Every third day, alternating 5 and 55, starting with 5 | 30 |
| RAMP | Days 1-60: 5; days 61-90: 20 | 90 |
| SPARSE | Days 81-90: 10 | 10 |

## B3. Expected values (baseline setup)

Lead time 7 days unless stated. Run **Calculate All Planning Values** on the item. Rounded values must match exactly; small differences in the fourth or fifth decimal of unrounded values are acceptable. The EOQ for every one of these items is 271 (annual demand 3,650, holding cost 5, ordering cost 50; the cap of 1,825 is not reached).

| Item | Avg demand per day | Obs. | ADI | CV2 | Pattern | Safety stock | Reorder point | EOQ | Advice |
|---|---|---|---|---|---|---|---|---|---|
| T-ALT | 10 | 90 | 1.00 | 0.04 | Smooth | 9 | 79 | 271 | Fixed Reorder Qty. |
| T-ALT99 (service level 99) | 10 | 90 | 1.00 | 0.04 | Smooth | 13 | 83 | 271 | Fixed Reorder Qty. |
| T-STEADY | 10 | 90 | 1.00 | 0 | Smooth | 0 (note: no buffer needed) | 70 | 271 | Fixed Reorder Qty. |
| T-ERRATIC | 10 | 90 | 1.00 | 0.64 | Erratic | 36 | 106 | 271 | Fixed Reorder Qty. |
| T-INTERMIT | 10 | 30 | 3.00 | 0 | Intermittent | 62 | 132 | 271 | Lot-for-Lot |
| T-LUMPY | 10 | 30 | 3.00 | 0.6944 | Lumpy | 89 | 159 | 271 | Lot-for-Lot |
| T-RAMP | 10 | 90 | 1.00 | 0.50 | Erratic | 31 | 101 | 271 | Fixed Reorder Qty., with a trend warning |
| T-RCPT (receipts 5, 7, 9 days; lead time 7, deviation 2) | 10 | 90 | 1.00 | 0.04 | Smooth | 35 | 105 | 271 | Fixed Reorder Qty. |
| T-PROD (produced, lead time 10) | 10 | 90 | 1.00 | 0.04 | Smooth | 11 | 111 | 271 | Fixed Reorder Qty. |

For T-ALT with **Round Up Results** off: safety stock 8.75254, reorder point 78.75254, EOQ 270.18512.

## B4. Installation and setup

| ID | Case | Expected result | Result |
|---|---|---|---|
| A1 | Open Inventory Planning Setup after install | Record exists with the install defaults (365 days, 20 observations, 95 percent, ordering cost 50, holding rate 0.25) | |
| A2 | Open Manual Setup | An entry "Inventory Planning" (category Inventory) opens the setup page | |
| A3 | Enter 20 in Demand History Window (Days) | Error: below the minimum of 30 | |
| A4 | Enter 60 in Default Service Level % | Error: below the minimum of 70 | |
| A5 | Planner opens the setup page and edits a field | The change is refused (the User set has read access only) | |
| A6 | Administrator edits a field and closes the page | Saved | |
| A7 | Open Retention Policies, new policy | The table Inventory Planning Calculation Log can be chosen | |

## B5. Single-item calculations

| ID | Case | Expected result | Result |
|---|---|---|---|
| C1 | Calculate All on T-ALT | Item shows safety stock 9, reorder point 79, reorder quantity 271, policy Fixed Reorder Qty.; message "Planning values calculated" | |
| C2 | Calculation Log of T-ALT | Rows for Policy Advice, Safety Stock, EOQ and Reorder Point, result OK, Applied for the three values, notes show the inputs | |
| C3 | Calculate All on T-ALT99 | Safety stock 13, reorder point 83 | |
| C4 | Set Planning Service Level % to 99 on T-ALT and calculate safety stock | Safety stock 13. Set the field back to 0 afterwards | |
| C5 | Calculate All on T-STEADY | Safety stock 0, note "No buffer needed"; reorder point 70 | |
| C6 | Calculate All on T-RCPT | Safety stock 35, reorder point 105, lead time source "Purchase receipt history" | |
| C7 | Calculate All on T-PROD | Lead time source "Item Lead Time Calculation (manufacturing)"; safety stock 11, reorder point 111 | |
| C8 | Set Safety Stock Quantity on T-ALT to 20 by hand, then run Calculate Reorder Point alone | Reorder point 90 (70 + the stored safety stock of 20) | |
| C9 | Calculate All on T-ALT with Round Up Results off | Safety stock 8.75254, reorder point 78.75254 (decimals shown), EOQ 270.18512 | |
| C10 | Calculate All on T-RAMP | Note includes the warning that trailing demand runs above the full-window average | |

## B6. Guard rails

| ID | Case | Expected result | Result |
|---|---|---|---|
| D1 | Calculate All on T-SPARSE and T-NOHIST | Insufficient Demand Data (10 and 0 observations); nothing written | |
| D2 | Calculate All on T-EXCL | Result code Excluded; its values (5, 5, 5) unchanged | |
| D3 | Calculate All on T-MTO | Safety stock and reorder point: Make-to-Order Skipped; policy advice recommends Order | |
| D4 | Calculate All on T-BLOCKED | Item Blocked; nothing written | |
| D5 | Open the Item Card of T-SERVICE and run Calculate EOQ | "EOQ not calculated" with Not an Inventory Item | |
| D6 | Calculate EOQ on T-NOCOST | Zero Unit Cost | |
| D7 | Set Fallback Lead Time (Days) to 0, calculate safety stock on T-NOLT | No Lead Time Data. Restore 7 afterwards | |
| D8 | Set Ordering Cost to 0, calculate EOQ on T-ALT | Zero Ordering Cost. Restore 50 afterwards | |
| D9 | Calculate All on T-SKU | Notes state that a stockkeeping unit exists for the item | |
| D10 | Calculate All on T-RETURN | 88 observations (same-day returns net the last two days to no demand) | |

## B7. EOQ details and Maximum Inventory

| ID | Case | Expected result | Result |
|---|---|---|---|
| E1 | Calculate EOQ on T-MOQ (minimum order quantity 500) | Reorder quantity 500, result Cap Applied, note names the minimum | |
| E2 | Calculate EOQ on T-MULT (order multiple 100) | 300 | |
| E3 | Calculate EOQ on T-MAXOQ (multiple 100, maximum order quantity 250) | 200, Cap Applied | |
| E4 | Set Maximum EOQ (Months of Demand) to 0.5, calculate EOQ on T-ALT | EOQ capped at 153 (3,650 x 0.5 / 12 = 152.08, rounded up); Cap Applied. Restore 6 | |
| E5 | Set EOQ Write Target to Order Multiple, calculate EOQ on T-ALT | Order Multiple 271; order modifiers not applied. Restore Reorder Quantity and clear Order Multiple on T-ALT | |
| E6 | Calculate All on T-MAXINV (Fixed policy, maximum 50) | Reorder point capped at 50, result Cap Applied, note names the cap | |
| E7 | Calculate All on T-MAXQTY (Maximum Qty. policy, maximum 50) | Reorder point 79, Maximum Inventory 350 (79 + 271), a Maximum Inventory row in the log | |

## B8. Policy advisor

| ID | Case | Expected result | Result |
|---|---|---|---|
| F1 | Advise Reordering Policy on T-INTERMIT | Confirmation first; then Lot-for-Lot, Intermittent; policy unchanged | |
| F2 | Same on T-PERISH | Maximum Qty. (shelf life) | |
| F3 | Switch on Auto-Update Item Reordering Policy, advise on T-INTERMIT | Policy becomes Lot-for-Lot. Switch off afterwards | |
| F4 | Calculate All on T-INTERMIT with the policy blank (reset it to blank first if F3 was run) | Reorder point written; policy stays blank (default Fixed Reorder Qty. is suppressed because the advisor recommends Lot-for-Lot) | |
| F5 | Decline the confirmation | Nothing written or logged | |

## B9. Item List and Planning Worksheet

| ID | Case | Expected result | Result |
|---|---|---|---|
| G1 | Item List filtered on T-*, no selection: Calculate All | Confirmation names the number of eligible items (blocked, excluded and service items are not counted); values written; message with the processed count | |
| G2 | Select three rows: Calculate All | Only the three are processed | |
| G3 | Worksheet: Load Items with Item No. filter T-* | One line per eligible item, current and proposed values; nothing written to items | |
| G4 | Worksheet: if lines change the reorder point by more than 25 percent | A message reports how many of how many lines | |
| G5 | Clear Selection, tick two lines, Apply Selected | Confirmation names 2; only those items change; the lines show the new current values and are cleared | |
| G6 | Apply Selected with nothing selected | No question, nothing happens | |
| G7 | Open Calculation Log and Setup from the worksheet | Both open | |

## B10. Scheduling, provider, log

| ID | Case | Expected result | Result |
|---|---|---|---|
| H1 | Setup: Create Job Queue Entry | Entry on hold, recurring daily at 03:00, parameter string ALL, codeunit GSO Job Queue; the card opens | |
| H2 | Set the parameter string to SAFETYSTOCK, run the entry once (Run Once on the Job Queue Entry Card) | Only Safety Stock log rows are added | |
| H3 | Set the parameter string to FOO and run | Error: parameter string is not valid; nothing written | |
| H4 | Switch on Supply Values at Planning Time (Dynamic); run Calculate Regenerative Plan in the standard Planning Worksheet for T-DYN | Requisition line uses the calculated reorder values; log has a Dynamic Supply entry. Switch off afterwards | |
| H5 | Open the Calculation Log | Read-only, newest first; Recommended Policy shown only on Policy Advice rows | |
| H6 | Set Log Calculation History off, calculate T-ALT | No new log rows; values still written | |

## B11. Permissions and languages

| ID | Case | Expected result | Result |
|---|---|---|---|
| I1 | Planner with only the User permission set runs Calculate All on T-ALT | Succeeds | |
| I2 | A user with no Inventory Planning permission set opens the setup page | Access refused | |
| I3 | Switch the web client to German, Greek, French, Spanish, Italian, Dutch | Captions and tooltips on the setup, worksheet, log and Item Card actions are translated | |

## B12. Exit criteria

- All cases in B5, B6 and B7 pass.
- No open Critical or High defects.
- The business owner accepts any open Medium or Low defect with a fix date.

| Role | Name | Accept / Reject | Date |
|---|---|---|---|
| Business owner | | | |
| QA lead | | | |
| Administrator | | | |
