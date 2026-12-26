---
title: "Inventory Planning"
subtitle: "1. Features"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: Features

| | |
|---|---|
| Publisher | GMSOFT Limited |
| Version | 2.0.0.0 |
| Price | Free |
| Platform | Microsoft Dynamics 365 Business Central online, version 29.0 (2026 release wave 2) or later |
| Dependencies | None |
| Languages | English (US, UK), German, French, Spanish, Italian, Greek, Dutch |
| Licence | Free to use under the GMSOFT End-User Licence Agreement, https://gmsoftdynamics.com/eula/. Not open source. |

Inventory Planning calculates the planning parameters that Business Central's planning engine needs: safety stock, reorder point, economic order quantity (EOQ), maximum inventory and a recommended reordering policy. It reads the demand that is already posted in the Item Ledger, writes the results to the standard fields on the Item Card, and records how every number was reached.

The planning engine does exactly what the Item Card tells it to. On many implementations those fields are empty, or hold figures that were estimated at go-live and never revisited. This app replaces the estimates with values calculated from your own history.

The app has no data model of its own for planning: results go into the standard Item fields, so standard planning worksheets, requisition worksheets and MRP use them without further setup. It makes no calls to external services.

## 1. What it calculates

| Calculator | Method | Written to |
|---|---|---|
| Safety stock | Z-score method: Z x square root of (lead time x demand variance + average demand squared x lead-time variance) | Item field Safety Stock Quantity |
| Reorder point | Average daily demand x lead time, plus safety stock; capped at Maximum Inventory when one is set | Item field Reorder Point |
| EOQ | Wilson formula, capped at a number of months of demand, and aware of Minimum Order Quantity, Order Multiple and Maximum Order Quantity | Item field Reorder Quantity, or Order Multiple (your choice) |
| Maximum inventory | Reorder point plus EOQ (order-up-to level), for items on the Maximum Qty. policy | Item field Maximum Inventory |
| Policy advisor | Classifies demand as Smooth, Erratic, Intermittent or Lumpy (average demand interval and squared coefficient of variation) and recommends Fixed Reorder Qty., Maximum Qty. or Lot-for-Lot | Item field Reordering Policy, only if you switch auto-update on |

All four calculators use one statistics engine, so they share one definition of demand and one lead time for each item.

## 2. How the numbers are built

| Topic | Behaviour |
|---|---|
| Demand | Posted sales from the Item Ledger, netted against same-day returns. Optionally production and assembly consumption count too, so purchased components are planned from real usage. |
| History window | 30 to 1095 days, counted back from the work date (default 365). |
| Minimum observations | An item needs a set number of days with demand (default 20). Below that the app reports "Insufficient Demand Data" and writes nothing. |
| Service level | Continuous Z-score from the target service level (default 95 percent), not a bucket table. A level can be set per item. |
| Lead time | Purchased items: average and variation of order-to-receipt days from posted purchase receipts of the last two years. Otherwise the item's Lead Time Calculation. Last resort: a fallback in days from setup. Safety stock and reorder point always use the same lead time. |
| Rounding | Results can be rounded up to whole units (default on). |

## 3. It shows its working

| Feature | What it does |
|---|---|
| Calculation log | Every calculation writes an entry: demand statistics, lead time and its source, service level, Z-score, costs, previous value, result, result code and a note that states the inputs. |
| Result codes | When no value is written, the log says why: Insufficient Demand Data, No Lead Time Data, Item Blocked, Make-to-Order Skipped, Zero Demand, Zero Unit Cost, Zero Ordering Cost, Zero Holding Rate, Zero Result, Not an Inventory Item, Excluded, Cap Applied. |
| Trend warning | If demand in the last quarter of the window differs from the window average by more than a threshold (default 30 percent), the note says so: history-based values lag a ramp-up or a phase-out. |
| Stockkeeping Unit notice | If an item has Stockkeeping Units, standard planning reads their values, not the Item Card. The note says so. |
| Retention | The log is registered with the Business Central Retention Policy module, so you choose how long entries are kept. |

## 4. Working with many items

| Feature | What it does |
|---|---|
| Item Card actions | Calculate All Planning Values, Calculate Safety Stock, Calculate Reorder Point, Calculate EOQ, Advise Reordering Policy, and a Calculation Log filtered to the item. |
| Item List actions | Calculate All and Advise Policy for the selected rows, or for the whole filter when nothing is selected; confirmation first. |
| Planning Worksheet | Load a filtered set of items and see current and proposed values side by side. Nothing is written until you choose Apply Selected. Applying recalculates through the same validated, logged path. After loading, a message counts the lines whose reorder point changes by more than 25 percent. |
| Run All | The calculators in dependency order: policy advice, safety stock, EOQ, reorder point (built on the new safety stock), maximum inventory. |
| Scheduled run | A Job Queue entry (created on hold from the setup page) recalculates all items, or only one calculator, on a schedule. |

## 5. Per-item controls

| Control | What it does |
|---|---|
| Exclude from Inventory Planning | The item is skipped by every calculator, bulk run, scheduled job and the planning-time provider. Use it to protect values your planners maintain by hand. |
| Planning Service Level % | Overrides the default service level for one item (0 means use the default). |

## 6. Planning-time values (optional)

When **Supply Values at Planning Time (Dynamic)** is on, the app supplies safety stock, reorder point and (if EOQ writes Reorder Quantity) reorder quantity to the planning engine while it plans, through the Planning-Get Parameters events. A regenerative plan then uses figures computed from live history. Real Stockkeeping Units are never touched, items that cannot be calculated keep their stored values, and every computation is logged. The feature is off by default.

## 7. Security, data and telemetry

| Topic | Behaviour |
|---|---|
| Permission sets | Inventory Planning - User for planners, Inventory Planning - Admin for whoever maintains setup. |
| Data | Reads Item Ledger Entries, posted purchase receipt lines, Stockkeeping Units and Item data. Writes standard Item planning fields and its own setup and log tables. No data leaves your Business Central environment. |
| Telemetry | Events INVPL-0001 to INVPL-0050 go to the publisher's Application Insights. They carry setup options, counts, durations, run modes and error codes, never item numbers, quantities or costs. |

## 8. Licensing

Inventory Planning is free on Microsoft AppSource. There are no plans, no per-user fees and no licence check.

## What's new in 2.0.0.0

- Published under a new app ID for AppSource, with object IDs 73569801-73569825 and Business Central 29.
- The four standalone GMSOFT calculators (Safety Stock, Reorder Point, EOQ, Replenishment Policy Advisor) are consolidated into one app with one setup, one log and one prefix (GSO).
- Planning Worksheet with selective apply.
- Maximum Inventory (reorder point plus EOQ) for items on the Maximum Qty. policy.
- Optional planning-time values for the planning engine.
- Trend warning and Stockkeeping Unit notice in every calculation note.
- Per-item exclusion and service level.
- Log retention through the Retention Policy module.
- Telemetry events renamed to INVPL-0001 to INVPL-0050.
