---
title: "Inventory Planning"
subtitle: "3. Admin Guide"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: Admin Guide

This guide is for the Business Central administrator or partner who installs and configures Inventory Planning. Day-to-day use is in the User Guide.

## 1. Requirements

| Item | Requirement |
|---|---|
| Business Central | Online, version 29.0 (2026 release wave 2) or later |
| Dependencies | None |
| Data | Posted sales in the Item Ledger; for purchased items, posted purchase receipts with order dates make the lead time more accurate |
| Licence | None. The app is free; there are no plans or entitlements. |

## 2. Installation

1. In Business Central open **Extension Marketplace** (or AppSource) and find **Inventory Planning** by GMSOFT Limited.
2. Choose **Get it now** and install it in the environment.
3. On install, in every company, the app creates the setup record with default values, registers the Calculation Log with the Retention Policy module, and lists **Inventory Planning Setup** under **Manual Setup** (category Inventory). It logs telemetry event INVPL-0001 when it creates the setup record.
4. Assign permission sets (section 3).
5. Open **Inventory Planning Setup** and review the fields (section 4).

## 3. Permission sets

| Permission set | ID | Assignable | Gives |
|---|---|---|---|
| Inventory Planning - Admin (`GSO`) | 73569803 | Yes | Everything in the User set, plus read, insert, modify and delete on the setup and the Calculation Log |
| Inventory Planning - User (`GSO - User`) | 73569804 | Yes | Run the calculators, use the worksheet, read the setup and the log |

The User set gives planners the rights to run every codeunit and page of the app. Writing to the log and creating the setup record happen through indirect permissions, so planners need no direct write rights on those tables. Writes to Item are not granted by the app: the user needs the standard Business Central permission to modify items. Users who run standard planning with the dynamic provider on need at least the User set.

## 4. Inventory Planning Setup

Open the page by searching for **Inventory Planning Setup** or from Manual Setup. The record is created automatically. Changing a field and closing the page sends telemetry event INVPL-0010 with the new option values.

### 4.1 General

| Field | Default | Description |
|---|---|---|
| Demand History Window (Days) | 365 | Calendar days of history ending on the work date. Allowed 30 to 1095. |
| Min Demand Observations | 20 | Days with demand needed before a value is trusted. Minimum 3. Items below it are skipped. |
| Count Consumption as Demand | No | Counts production and assembly consumption as demand alongside sales. Switch on in manufacturing companies so purchased components are planned from real usage. |
| Trend Warning Threshold % (0 = off) | 30 | Deviation of the last quarter of the window (at least 30 days) from the window average that triggers a warning in the note. |
| Round Up Results to Whole Units | Yes | Rounds calculated quantities up. |
| Skip Make-to-Order Items | Yes | Skips items with the Make-to-Order manufacturing policy or the Order reordering policy (safety stock, reorder point, advice). EOQ is not skipped for them. |
| Fallback Lead Time (Days) | 7 | Used when an item has no receipt history and no Lead Time Calculation. |
| Log Calculation History | Yes | Writes every calculation attempt, skips and dynamic supplies included, to the log. |

### 4.2 Safety Stock

| Field | Default | Description |
|---|---|---|
| Default Service Level % | 95 | Target cycle service level. Allowed 70 to 99.99. An item can override it. |
| Write Safety Stock to Item | Yes | Whether an applied calculation writes Safety Stock Quantity. |

### 4.3 Reorder Point

| Field | Default | Description |
|---|---|---|
| Add Safety Stock to Reorder Point | Yes | Adds safety stock on top of demand during lead time. |
| Write Reorder Point to Item | Yes | Whether an applied calculation writes Reorder Point. |
| Set Policy to Fixed Reorder Qty. when None | Yes | When a value is written to an item with a blank Reordering Policy, sets the policy to Fixed Reorder Qty. In Run All this is suppressed when the advisor recommends another policy. |
| Write Maximum Inventory (ROP + EOQ) for Maximum Qty. Items | Yes | Run All writes Maximum Inventory (reorder point plus EOQ) for items on the Maximum Qty. policy. |

### 4.4 EOQ

| Field | Default | Description |
|---|---|---|
| Ordering Cost (S) | 50 | Fixed cost of one order, in local currency. |
| Holding Rate (fraction of unit cost/year) | 0.25 | Allowed 0 to 1. |
| Maximum EOQ (Months of Demand) | 6 | Cap on the EOQ. Minimum 0.5. |
| EOQ Write Target | Reorder Quantity | Item field that receives the EOQ: Reorder Quantity or Order Multiple. Item order modifiers are applied only for Reorder Quantity. |
| Unit Cost Source | Last Direct Cost | Item cost field for holding cost: Last Direct Cost, Standard Cost or Unit Cost. |
| Write EOQ to Item | Yes | Whether an applied calculation writes the EOQ. |

### 4.5 Policy Advisor

| Field | Default | Description |
|---|---|---|
| Intermittent ADI Threshold | 1.32 | Average demand interval at or above which demand is intermittent or lumpy. |
| Erratic CV-Squared Threshold | 0.49 | Squared coefficient of variation at or above which demand sizes are erratic or lumpy. |
| Treat Shelf Life as Maximum Qty. | Yes | Items with an Expiration Calculation are steered to the Maximum Qty. policy. |
| Auto-Update Item Reordering Policy | No | Writes the recommended policy to the item. Never writes Order. Recommendations are logged either way. |

### 4.6 Planning Engine Integration

| Field | Default | Description |
|---|---|---|
| Supply Values at Planning Time (Dynamic) | No | The provider supplies calculated values to the planning engine at planning time (section 6). |

### 4.7 What "apply" means

The calculators write to items only when a run applies results and the matching switch is on: Write Safety Stock to Item, Write Reorder Point to Item, Write EOQ to Item, Write Maximum Inventory, Auto-Update Item Reordering Policy. The scheduled job and the bulk actions on the Item List only update items if at least one of these switches is on. With all of them off, the app still logs what it would calculate.

### 4.8 Actions on the setup page

| Action | Description |
|---|---|
| Create Job Queue Entry | Creates a recurring Job Queue Entry for the GSO Job Queue codeunit, parameter ALL, every day of the week at 03:00, status On Hold, and opens it. |
| Planning Worksheet | Opens the worksheet. |
| Calculation Log | Opens the log. |
| About SKU-Level Planning | Opens https://insidebusinesscentral.com/ in a browser. |

## 5. Scheduled recalculation

1. On the setup page choose **Create Job Queue Entry**.
2. Review the schedule on the Job Queue Entry Card. Set **Parameter String** to one of:

| Parameter String | Runs |
|---|---|
| ALL (or empty) | Policy advice, safety stock, EOQ, reorder point and maximum inventory for every eligible item |
| SAFETYSTOCK | Safety stock only |
| REORDERPOINT | Reorder point only |
| EOQ | EOQ only |
| ADVISOR | Policy advice only |

The value is not case-sensitive and spaces are trimmed. Any other value makes the job fail with the error "The Parameter String "x" is not valid for the Inventory Planning job", so a typo never widens a scheduled job into a full run.

3. Set the entry to **Ready**. It runs as the user who set it Ready, who needs the Inventory Planning - User permission set and permission to modify items.

Scheduled runs apply results and log them. Items that are blocked, not inventory items or excluded are skipped. A run sends telemetry INVPL-0020; a failed run sends INVPL-0021 with the error code only. Large runs commit after every 100 items, so a failure leaves the items already processed in their new state.

## 6. Planning-time values (dynamic provider)

When **Supply Values at Planning Time (Dynamic)** is on, the app subscribes to the event OnAtSKUOnAfterCopyFromItem of codeunit 99000855 Planning-Get Parameters. For each item the planning engine plans, it fills the safety stock and reorder point (and the reorder quantity, if EOQ writes Reorder Quantity) from a fresh calculation.

- If a real Stockkeeping Unit exists for the item, location and variant, its values stand and the provider does nothing.
- If the item cannot be calculated (blocked, excluded, make-to-order, not enough data, no lead time), the stored values on the item are used.
- The provider never touches Minimum Order Quantity, Maximum Order Quantity or Order Multiple.
- Results are cached for five minutes per item; the cache is also dropped when the setup is saved, the work date changes or the item is modified.
- Each fresh computation is logged as a Dynamic Supply entry (if Log Calculation History is on) and sends telemetry INVPL-0050.

Test it first in a sandbox: run a regenerative plan for one item and confirm that the requisition line reflects the calculated values and that the log has a Dynamic Supply entry.

## 7. Calculation Log retention

The log gets one row per item per calculator per run, so it grows. The app registers it with the Retention Policy module, using Calculation Date/Time as the date field. Open **Retention Policies**, create a policy for the table **Inventory Planning Calculation Log** and set a period (90 days is a reasonable start). Without a policy nothing is deleted.

## 8. Data and privacy

| Topic | Behaviour |
|---|---|
| Reads | Item Ledger Entries, posted purchase receipt lines, Stockkeeping Units, Items |
| Writes | Standard Item planning fields; the app's setup, log and the two Item fields |
| External calls | None |
| Telemetry | INVPL events to the publisher's Application Insights: setup options, counts, durations, run mode and error codes. No item numbers, quantities, costs or customer data. |

The User ID on log entries is classified as end-user identifiable information; the rest is customer content.

## 9. Upgrades and migration

- The app has upgrade steps with tags that run once per company: one fills the Trend Warning Threshold % and Apply Maximum Inventory defaults for setup records created before those fields existed, and one repoints Job Queue Entries that still run the old codeunit ID 73030593 to the current GSO Job Queue. On a fresh install every step is marked done.
- 2.0.0.0 has its own app ID for AppSource. The app does not read or move data from other apps' tables, including earlier GMSOFT planning apps; copy setup values by hand and recreate Job Queue Entries.
- Calculation values differ slightly from the standalone calculators in a few documented ways: the EOQ minimum observation test counts days with demand (not ledger rows), same-day returns net against demand, Z-scores are continuous, EOQ honours Round Up Results and the item's order quantity limits, the reorder point is capped at Maximum Inventory, and history windows end on the work date.

## 10. Uninstall

Uninstalling does not reset the standard planning fields: values already written to Safety Stock Quantity, Reorder Point, Reorder Quantity, Maximum Inventory and Reordering Policy stay on the items. Remove the Inventory Planning Job Queue Entries first.

## 11. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Every item reports Insufficient Demand Data | Fewer days with demand than Min Demand Observations in the window. In a demo company such as CRONUS set Demand History Window (Days) to 1095 and Min Demand Observations to 3, and set the work date to the period that has sales. |
| Nothing is written to the items | The matching Write switch is off, or the item is blocked, excluded, make-to-order or not an inventory item. Open the Calculation Log and read the result code and note. |
| A calculated value has no effect on planning | The item has Stockkeeping Units; standard planning reads those. The note says so. |
| Reordering Policy not changed after advice | Auto-Update Item Reordering Policy is off (the default). The advice is in the log. |
| Planner gets a permission error | Assign Inventory Planning - User, and check that the user may modify items. |
| New sales are not reflected | Statistics are cached for five minutes. Wait or sign out and in. |
| Job Queue Entry fails with "Parameter String is not valid" | Use ALL, SAFETYSTOCK, REORDERPOINT, EOQ or ADVISOR. |
| Job Queue Entry from an older version does nothing | It still points at a codeunit ID that no longer exists. The upgrade step repoints entries that use 73030593; otherwise recreate the entry. |
| EOQ reports Zero Unit Cost | The cost field chosen as Unit Cost Source is 0 on the item. |
| Planning-time values do not appear | Provider switched off, a Stockkeeping Unit exists for the item and location, or the item cannot be calculated. |
