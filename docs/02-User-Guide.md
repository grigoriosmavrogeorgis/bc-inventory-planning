---
title: "Inventory Planning"
subtitle: "2. User Guide"
version: "2.0.0.0"
date: "2026-12-14"
---

# Inventory Planning: User Guide

This guide is for planners, buyers and inventory managers. Installation and setup fields are in the Admin Guide.

## 1. What the app does for you

Business Central's planning engine uses four numbers on each Item Card: Safety Stock Quantity, Reorder Point, Reorder Quantity and (for the Maximum Qty. policy) Maximum Inventory. Inventory Planning calculates them from your posted sales history and writes them to those standard fields. It also recommends a Reordering Policy.

Nothing is guessed: each calculation is logged with its inputs, so you can show anyone how a number was reached.

## 2. Finding your way

| Where | What you find |
|---|---|
| Item Card, Planning tab | Two fields: **Exclude from Inventory Planning** and **Planning Service Level % (0 = default)** |
| Item Card, Actions > **Inventory Planning** | Calculate All Planning Values, Calculate Safety Stock, Calculate Reorder Point, Calculate EOQ, Advise Reordering Policy, Calculation Log |
| Item List, Actions > **Inventory Planning** | Planning Worksheet, Calculate All (Selected/Filtered Items), Advise Policy (Selected/Filtered Items) |
| Search (Alt+Q) | **Inventory Planning Worksheet**, **Inventory Planning Calculation Log**, **Inventory Planning Setup** |

You need the permission set Inventory Planning - User. Your administrator sets the defaults on the setup page; see the Admin Guide.

## 3. Calculating one item

Open the Item Card and choose **Actions > Inventory Planning > Calculate All Planning Values**. The app runs, in this order:

1. Policy advice (logged; written to the item only if auto-update is on in setup).
2. Safety stock.
3. EOQ.
4. Reorder point, built on the safety stock just calculated.
5. Maximum Inventory (reorder point plus EOQ), only for items on the Maximum Qty. policy.

A message says the planning values were calculated. Open **Calculation Log** to see what each calculator did. Which results are written to the item depends on the setup: each calculator has its own switch (for example **Write Safety Stock to Item**).

To run only one calculator, use its own action:

| Action | Result |
|---|---|
| Calculate Safety Stock | A message with the safety stock and its explanation. Written to the item if allowed by setup. |
| Calculate Reorder Point | A message with the reorder point and its explanation. It adds the safety stock that is stored on the item, so calculate safety stock first. |
| Calculate EOQ | A message "EOQ: n", or "EOQ not calculated" with the reason. |
| Advise Reordering Policy | Asks for confirmation, then shows the recommended policy, the demand pattern and the reasoning. |

## 4. How a result is built

| Value | Formula |
|---|---|
| Safety stock | Z x square root of (average lead time x demand variance + average daily demand squared x lead-time variance). Z comes from the service level. |
| Reorder point | Average daily demand x lead time + safety stock. If the item has a Maximum Inventory and the result is higher, it is capped at Maximum Inventory and the result code is Cap Applied. |
| EOQ | Square root of (2 x annual demand x ordering cost / holding cost per unit). Holding cost = unit cost x holding rate. Capped at the Maximum EOQ months of demand, then adjusted for Minimum Order Quantity, Order Multiple and Maximum Order Quantity when it is written to Reorder Quantity. |
| Maximum inventory | Reorder point + EOQ. |

Demand is the average per calendar day over the history window, using posted sales netted against same-day returns (and consumption, if your administrator switched that on). Days with no demand count as zero.

**Service level.** The item's own **Planning Service Level %** is used if it is above 0; otherwise the default from setup. 95 percent means a stockout on about one replenishment cycle in twenty.

**Lead time.** For purchased items: the average of order-to-receipt days on posted purchase receipts of the last two years, with their variation. If there are none, or the item is produced or assembled, the item's Lead Time Calculation. If that is empty, the fallback lead time in setup.

## 5. Demand patterns and policy advice

The advisor classifies demand with two measures: the average demand interval (ADI, calendar days per day with demand) and the squared coefficient of variation of the demand sizes (CV2).

| ADI | CV2 | Pattern |
|---|---|---|
| Below the threshold (default 1.32) | Below the threshold (default 0.49) | Smooth |
| Below | At or above | Erratic |
| At or above | Below | Intermittent |
| At or above | At or above | Lumpy |

| Recommendation | When |
|---|---|
| Lot-for-Lot | ADI at or above the intermittent threshold: demand is too infrequent to hold standing stock. |
| Maximum Qty. | Shelf life is set on the item (Expiration Calculation) and setup treats shelf life as Maximum Qty., or the item already has a Maximum Inventory. |
| Fixed Reorder Qty. | All other items with enough history. |
| Order | Make-to-order items (shown as the recommendation when the item is skipped). |
| Insufficient Data | Not enough days with demand, or the item is blocked, excluded or not an inventory item. |

The recommendation is always logged. It is written to the item's Reordering Policy only when **Auto-Update Item Reordering Policy** is on in setup, and the app never changes a policy to Order. The app always asks for confirmation before advising, even when it only logs.

## 6. Many items: the Planning Worksheet

1. On the Item List choose **Actions > Inventory Planning > Planning Worksheet** (or search for it).
2. Choose **Load Items**, set a filter (item number, item category or vendor) and choose OK. The app calculates a proposal for every inventory item in the filter. Nothing is written yet.
3. Review the lines. Each shows the demand pattern, the current and recommended policy, current and proposed safety stock, reorder point, EOQ and maximum inventory, the outcome of each calculation and the advisor's reasoning. If some lines would change the reorder point by more than 25 percent, a message tells you how many of the loaded lines they are.
4. Lines where at least one calculation has a usable result start selected. Tick or clear **Selected** per line, or use **Select All** and **Clear Selection**.
5. Choose **Apply Selected** and confirm. The app recalculates each selected item and writes the values that setup allows, then refreshes the current values on the line. It does not copy the preview, so what is written is always logged.

## 7. Many items: the Item List actions

Select rows (or leave the list filtered) and choose:

- **Calculate All (Selected/Filtered Items)**: the full Run All for each item, after a confirmation that names the number of items.
- **Advise Policy (Selected/Filtered Items)**: policy advice for each item. The confirmation says whether the run will apply policies, log recommendations, both, or neither.

If you select rows, only those are used. If you select none, every inventory item in the current filter is used. Blocked items, non-inventory items and items excluded from planning are left out.

## 8. Keeping control of an item

- Set **Exclude from Inventory Planning** on the Item Card to protect values you maintain by hand. Every calculator skips the item and the log records "Item is excluded from inventory planning."
- Set **Planning Service Level %** to give an item a higher or lower target than the default.
- Make-to-order items (Make-to-Order manufacturing policy, or Order reordering policy) are skipped when setup says so, because supply is created per demand and there is no stock level to defend.

## 9. The Calculation Log

Choose **Calculation Log** on the Item Card (filtered to that item) or search for **Inventory Planning Calculation Log**. The page is read-only and shows the newest entry first.

| Column | Meaning |
|---|---|
| Calculation Type | Safety Stock, Reorder Point, EOQ, Policy Advice, Dynamic Supply or Maximum Inventory |
| Result Code | OK, or the reason nothing was produced (see section 10) |
| Result, Previous Value, Applied | The calculated value, the value on the item before, and whether it was written |
| Recommended Policy | For Policy Advice entries |
| Demand Pattern, Avg Daily Demand, Demand Observations | Demand statistics used |
| Lead Time (Days), Lead Time Source | The lead time and where it came from: purchase receipt history, the item's Lead Time Calculation, or the setup fallback |
| Service Level % | Safety stock entries |
| Note | The inputs of the formula, or why the item was skipped |
| User ID | Who ran it |

## 10. Result codes and common messages

| Result code or message | What it means and what to do |
|---|---|
| Insufficient Demand Data: "Only n demand observations found (minimum m)" | Fewer days with demand than the minimum. Observations are days with demand, not ledger lines: 200 sales lines on 12 days are 12 observations. Wait for more history, or ask your administrator to lengthen the window or lower the minimum. |
| No Lead Time Data | No receipt history, no Lead Time Calculation on the item, and the setup fallback is 0. Enter a lead time. |
| Item Blocked, Not an Inventory Item | The item cannot be planned. |
| Excluded | The item has **Exclude from Inventory Planning** switched on. |
| Make-to-Order Skipped | The item is make-to-order and setup skips those. |
| Zero Demand, Zero Unit Cost, Zero Holding Rate, Zero Ordering Cost | An EOQ input is missing. Check the item's cost field named by the setup (Last Direct Cost by default) and the ordering cost and holding rate in setup. |
| Zero Result: "Calculated EOQ is zero after capping and rounding. Nothing was written." | The existing value on the item stays; a real value is never replaced by nothing. |
| Cap Applied | The reorder point was capped at Maximum Inventory, or the EOQ was capped or adjusted by an order modifier. The note says which. |
| "Warning: trailing n-day demand runs x% above/below the full-window average" | Demand has changed recently. Values built from history lag a ramp-up (they come out too low) and overstate a phase-out. |
| "Note: n stockkeeping unit(s) exist for this item..." | Standard planning reads the Stockkeeping Unit values at those locations, not the Item Card. The app calculates at item level. |
| "Warning: intermittent demand (ADI x)..." | Added to a safety stock note when the item's ADI is at or above the intermittent threshold. The Z-score method assumes roughly normal demand and may be unreliable for this item. |
| "There are no eligible items in the current selection or filter." | Every item in scope is blocked, excluded or not an inventory item. |

## 11. Tips

- Calculate safety stock before the reorder point, or use Calculate All Planning Values, which does it in order.
- The statistics for an item are cached for five minutes. After posting new sales, wait or sign out and in before recalculating.
- The history window ends on the **work date**, not today. In a demo company, set the work date to the period where sales exist.
- If standard planning seems to ignore a calculated value, check whether the item has Stockkeeping Units.
