---
title: "Inventory Planning"
subtitle: "5. Demo User Guide"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: Demo User Guide

This guide is for consultants, sales engineers and trial users who want to show or try Inventory Planning. It explains how to create demo data and gives a 20-minute demo script.

## 1. Where to run the demo

- A Business Central **sandbox** or trial company, version 29.0 or later, with Inventory Planning installed from AppSource (it is free).
- The demo data posts a year of sales to the Item Ledger, so use a sandbox or demo company only, never a live one. The **CRONUS** demo company works; any company that has at least one inventory item with an Inventory Posting Group, a Gen. Prod. Posting Group and a base unit of measure works too.
- The Demo Data app (**Inventory Planning Demo Data**, folder `demo` in the source repository) must be installed in the same sandbox. It is a separate app from the AppSource app; publish it from VS Code or ask GMSOFT for the package.
- Your user needs the permission set **Inventory Planning - Admin** and the permission set **Inventory Planning Demo Data** (`GSO Demo`), plus the right to create items and post item journals (SUPER in a sandbox).
- Set the **work date** to today (or any date). The demo history is created backwards from the work date, and the calculators also count back from the work date.

## 2. Demo data

### 2.1 What the Demo Data app adds

| Source | What it creates |
|---|---|
| Inventory Planning Setup > **Create Demo Data** | Seven items `GSODEMO-*`, each with a year of sales history |
| Inventory Planning Setup > **Create Test Data** | The 26 deterministic `T-*` items for QA (see the Test User Guide); not needed for a demo |

### 2.2 The seven demo items

Create them once per company: open **Inventory Planning Setup**, choose **Create Demo Data** (under Actions) and confirm. The app posts, for each item, one purchase for opening stock and then one sale per demand day. When it finishes it says how many items were created and opens the Item List filtered on GSODEMO-*. Items that already exist are skipped, so running it again is safe.

| Item | Built to show | History | Starting policy |
|---|---|---|---|
| GSODEMO-SMOOTH | Smooth demand: sells nearly every day, similar sizes | 365 days | Fixed Reorder Qty. |
| GSODEMO-ERRATIC | Erratic demand: sells nearly every day, sizes from very small to very large | 365 days | blank |
| GSODEMO-INTERMIT | Intermittent demand: sells on fewer than one day in five, similar sizes | 365 days | blank |
| GSODEMO-LUMPY | Lumpy demand: sells on about one day in seven, sizes from very small to very large | 365 days | blank |
| GSODEMO-PERISH | Perishable item, 30-day shelf life (Expiration Calculation 30D) | 365 days | Maximum Qty. |
| GSODEMO-RAMP | Demand ramping up over the year | 365 days | Fixed Reorder Qty. |
| GSODEMO-NEW | A new item with too little history | 20 days | blank |

All seven are purchased items with a Last Direct Cost, a Lead Time Calculation (3 to 21 days) and a sales price. The default setup (365-day window, 20 minimum observations) is right for them: no setup change is needed. The quantities are generated with a fixed seed, so they should be the same for every demo, but this guide gives no exact values for them: read them on screen.

## 3. Demo script (about 20 minutes)

Before you start, open **Inventory Planning Setup** and check the defaults (365 days, 20 observations, 95 percent service level). Leave **Auto-Update Item Reordering Policy**, **Supply Values at Planning Time (Dynamic)** and **Count Consumption as Demand** off for now.

| Step | Do | Say / show |
|---|---|---|
| 1. The problem (2 min) | Open the Item Card of GSODEMO-SMOOTH, Planning tab. Show that Safety Stock Quantity, Reorder Point and Reorder Quantity are empty. | The planning engine uses exactly what is on this card. Normally these numbers are typed in at go-live and never revisited. |
| 2. One item (3 min) | Choose **Actions > Inventory Planning > Calculate All Planning Values**. Close the message. | The three fields are now filled and the item has a policy. |
| 3. Show the working (3 min) | Choose **Inventory Planning > Calculation Log**. Open the Safety Stock row. | Each row has the demand per day, the lead time and where it came from, the service level, the previous value and a note with the inputs of the formula. Any number can be defended later. |
| 4. Demand patterns (4 min) | Back on the Item List (filter GSODEMO-*), select GSODEMO-ERRATIC, GSODEMO-INTERMIT and GSODEMO-LUMPY. Choose **Inventory Planning > Advise Policy (Selected/Filtered Items)**. Confirm. Open the Calculation Log and filter on Calculation Type Policy Advice. | The advisor classifies demand by how often it occurs and how much the sizes vary. Intermittent and lumpy items (ADI above 1.32) get Lot-for-Lot: holding stock for them makes no sense. The erratic item, which sells almost daily, gets Fixed Reorder Qty. The recommendation is logged but not written, because auto-update is off. |
| 5. Shelf life (1 min) | Advise on GSODEMO-PERISH. | The item has a shelf life, so the advisor recommends Maximum Qty. to cap standing stock. |
| 6. Many items (4 min) | On the Item List choose **Inventory Planning > Planning Worksheet**, **Load Items**, filter Item No. on GSODEMO-*, OK. Show current against proposed values. Note that GSODEMO-NEW is not selected, because nothing usable was calculated for it. Choose **Apply Selected** and confirm. | The worksheet previews and writes nothing until you apply. Applying recalculates through the same path, so every change is logged. If the worksheet reports lines whose reorder point changes by more than 25 percent, point that out. |
| 7. Honest diagnostics (2 min) | Open the log entries of GSODEMO-RAMP and GSODEMO-NEW. | GSODEMO-NEW has too few days with demand, so the result code is Insufficient Demand Data and nothing is written: the app does not produce a number the data cannot support. GSODEMO-RAMP is built to show a trend: its note should carry the warning that recent demand runs above the full-window average, so history-based values lag. If it does not, lower **Trend Warning Threshold %** in setup and recalculate. |
| 8. Control (1 min) | On GSODEMO-SMOOTH set **Exclude from Inventory Planning** and run Calculate All Planning Values again. | The log says the item is excluded. Planners keep control of values they maintain by hand. Clear the field again. |
| 9. Scheduling (optional, 1 min) | On the setup page choose **Create Job Queue Entry**. Do not set it to Ready in a demo. | A nightly entry is created on hold; the parameter string ALL runs everything, or choose SAFETYSTOCK, REORDERPOINT, EOQ or ADVISOR. |

### 3.1 Things to try if time allows

- **Service level per item**: set **Planning Service Level %** on GSODEMO-ERRATIC to 99, recalculate safety stock and compare with the previous log row.
- **Setup effects**: change **EOQ Write Target** to Order Multiple, or **Unit Cost Source** to Unit Cost, and recalculate EOQ on one item.
- **Auto-update**: switch on **Auto-Update Item Reordering Policy**, advise on GSODEMO-INTERMIT and show that the policy is now Lot-for-Lot. Switch it off again.
- **Planning-time values** (sandbox only): switch on **Supply Values at Planning Time (Dynamic)**, run **Calculate Regenerative Plan** for one item in the standard Planning Worksheet, and show the Dynamic Supply entry in the log.

## 4. Why a CRONUS item shows nothing

On CRONUS the standard items have far fewer posting days than 20. If you demonstrate the app on them instead of the demo items, every item reports **Insufficient Demand Data**. This is expected. Open **Inventory Planning Setup** and set **Demand History Window (Days)** to 1095 and **Min Demand Observations** to 3, and make sure the work date is in the period where the company has posted sales.

## 5. Resetting after a demo

- The demo items cannot be deleted: they have ledger entries. To demo again in the same company, clear Safety Stock Quantity, Reorder Point, Reorder Quantity and Maximum Inventory on the items, set the Reordering Policy back to its starting value (table in section 2.2), clear **Exclude from Inventory Planning** and **Planning Service Level %**, and put the setup back to its defaults (section 4 of the Admin Guide).
- The Calculation Log is read-only. Old entries stay until a Retention Policy removes them. They do no harm; show the newest first.
- For a completely clean start, use a new sandbox.
- If you created a Job Queue Entry, delete it.

## 6. Tips

- Run **Create Demo Data** the day before a demo: it posts several hundred journal lines per item and takes a while.
- Statistics are cached for five minutes. If you change setup or sales between runs, wait or sign out and in.
- Show the Item Card and the Planning Worksheet in the same session: the worksheet is the planner's daily tool, the card is the quick check.
- The app does not call external services; say so when asked about data leaving the tenant.
