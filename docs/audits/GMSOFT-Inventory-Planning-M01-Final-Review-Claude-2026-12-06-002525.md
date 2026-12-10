# GMSOFT Inventory Planning: Final Independent M01 Review

Phase 4.6 · Inventory Planning 2.0.0.0 · Claude, GMSOFT product auditor v1.1 (read-only) · 2026-12-06 00:25:25 UTC

## Executive summary

**Static code acceptance: PASS.** I found no blocking source defect in the Phase 4.5 refinements. N-01, N-02 and N-04 are implemented as described, and the M01, RC-1 and RC-2 behaviour accepted earlier is preserved.

**Overall M01 acceptance: CONDITIONAL PASS.** The condition is runtime acceptance. **None of the 271 tests has been executed**, and this review claims no test result. Native client behaviour, lock behaviour across two sessions and durable checkpoint timing have not been observed.

- **N-01 (effective Item locking):** accepted.
  - Safety Stock, Reorder Point, EOQ and the advisor combine the requested `Apply` with their own setup flag before the eligibility recheck.
  - Run All locks only when at least one of its five update flags is on.
  - The Maximum Inventory write keeps the update lock.
  - Runs that only log commit only when log rows are pending. Runs that write nothing never commit.
- **N-02 (accurate advice messages):** accepted.
  - The Item List has four distinct questions and four completion messages, one for each Auto-Update Policy and Log History combination.
  - The apply messages report actual policy writes separately from the advised count.
- **N-04 (Item Card confirmation):** accepted.
  - The Item Card action now asks before advice, defaults to No and names the item and the effect.
  - It rechecks the approved SystemId and writes nothing when declined.
- **Tests:** 16 new tests bring the static count to **271**, which I confirmed by counting `[Test]` attributes.
- **Translations:** all six locales hold 320 units with exact source parity and matching placeholders. All 309 earlier units are byte-unchanged.
- **Scope:** exactly 17 existing files changed, plus one new Codex report. No public procedure signature changed, and nothing from M02 to M29 was implemented.

**Recommendation: proceed to isolated BC29 runtime validation.** The five non-blocking observations and the optional enhancements below do not justify another implementation cycle.

## Scope, inputs and method

**Inputs read:**

- my Phase 4.4 corrective review
- the Codex Phase 4.5 final refinements report

**How the Phase 4.5 changes were isolated.** The baseline is the full-diff snapshot I saved when I finished Phase 4.4 (unstaged diff SHA-256 `146920509cd4cec6…`). I applied that diff to `git archive HEAD` and rebuilt the 17 files that changed since then. 14 match my Phase 4.4 hashes byte for byte. The other 3 are LF-only files (Policy Advisor, Run All and Lifecycle Tests) and match once line endings are normalised. The Phase 4.5 delta is 1,885 diff lines, 1,147 of them changed lines.

I read every changed procedure in full, together with:

- every Item write site in the app (six `Item.Modify` calls)
- every use of `Apply` inside the four calculators
- the Job Queue dispatch
- the Item Card and Item List actions
- the new and changed tests and handlers

Microsoft Learn (record isolation, `Dialog.Confirm`, `TransactionModel`, `CommitBehavior` and `Modify`/`OnModify` semantics) was used read-only. BC Code Intelligence returned no topic relevant to these questions. GitHub MCP confirmed that `main` is still the pinned commit `0e619d94`. No build, test or deployment was run.

## N-01 acceptance verification: effective Item locking

| Path | Effective update mode | Lock on recheck | Checkpoint | Result |
| --- | --- | --- | --- | --- |
| Safety Stock `CalculateBulk` | `Apply and Setup."Apply Safety Stock"` | `UpdLock` only when effective | `CommitBulkCheckpoint(Visited, Apply, LogsPending)` | Accepted |
| Reorder Point `CalculateBulk` | `Apply and Setup."Apply Reorder Point"` | Same | Same | Accepted |
| EOQ `CalculateBulk` | `Apply and Setup."Apply EOQ"` | Same | Same | Accepted |
| Advisor `AdviseBulkForItems` (and public `AdviseBulk`) | `Apply and Setup."Auto-Update Policy"` | Same | Same | Accepted |
| Run All `RunBulkForItems` (Calculate All, Job Queue `ALL`) | `Apply and CanUpdateItem()`, where `CanUpdateItem` is any of the five update flags | Same | Same | Accepted |
| Item Card advice `AdviseItemInteractively` | `Setup."Auto-Update Policy"` | `UpdLock` only when effective | None (one item, ends with the action) | Accepted |

**Why this is behaviour-preserving.** I checked every use of `Apply` inside the calculators. Each Item write is already guarded by the same setup flag:

- Safety Stock line 173
- Reorder Point line 220
- EOQ line 103
- Advisor line 162
- Maximum Inventory `CanApplyMaxInventory`

Folding the flag into `Apply` earlier therefore changes only the lock and the checkpoint. It does not change which values are calculated, written or logged. All six `Item.Modify` sites in the app sit behind one of the five flags that `CanUpdateItem` checks, so no Item write path can run under `ReadCommitted`.

**Maximum Inventory write path.** With only `Apply Maximum Inventory` enabled, `CanUpdateItem` is true, so the recheck takes `UpdLock`. `TryApplyMaxInventory` then reloads the Item by number while that lock is held, so it resolves to the same row. It builds the value from the stored reorder point (`ReorderPointKept`) and the calculated EOQ. Locking is appropriate. `RunBulk_MaximumInventoryCanBeOnlyItemWrite` covers this case.

**Mixed setup flags.** Run All gives one setup snapshot (`UseSetup`) to all four calculators for the bulk run. The flags that decide the lock, the checkpoint, the writes and the logging therefore cannot drift apart during a batch. Each calculator still gates its own write, so with mixed flags only the enabled values are written. Reorder point still uses the calculated safety stock when saving safety stock is off. `ItemList_CalculateAll_AppliesOnlyEnabledValues` and `JobQueue_All_UsesEnabledUpdatesWithLoggingOff` cover this.

**Checkpoints and non-writing runs.** `CommitBulkCheckpoint` commits at each 100th visited identity:

- always, when the effective mode writes Items, which releases update locks even if items in the span were skipped;
- otherwise only when calculation-log rows were written since the last commit (`LogsPending`).

Each processed identity sets `LogsPending` to the snapshot's `Log History`, and every processed identity writes exactly one log row per calculator when logging is on, so the flag is accurate. Runs that write nothing never commit. Neither does a span that only logs but where every identity was skipped. The worksheet preview still has no commit. The five `Commit` calls the app had before Phase 4.5 were replaced by this single helper.

**Frozen identities and rechecks.** These are unchanged. `CollectBulkItemIds` freezes the scope, and every loop rechecks with `GetBySystemId` followed by `IsBulkEligible`. `Done` counts only identities that reached a calculator. The worksheet's Apply Selected still rechecks with `UpdLock` in one transaction, deferred to M10 as before.

## N-02 and N-04 acceptance verification: confirmations and completion messages

**Item List, Advise Policy (Selected/Filtered Items):**

| Auto-Update | Log History | Question (default No) | Completion |
| --- | --- | --- | --- |
| On | On | "Advise on and apply reordering policies for %1 eligible item(s) and log the recommendations?" | "%1 item(s) advised. %2 item policy update(s) made. See the calculation log for recommendations." |
| On | Off | "Advise on and apply reordering policies for %1 eligible item(s)?" | "%1 item(s) advised. %2 item policy update(s) made." |
| Off | On | "Log reordering policy recommendations for %1 eligible item(s)?" | "%1 item(s) advised. See the calculation log for recommendations." |
| Off | Off | "Calculate reordering policy recommendations for %1 eligible item(s) in read-only mode?" | "%1 item(s) advised in read-only mode." |

If every approved item fails the recheck, the action shows "The approved items are unavailable or ineligible for policy advice." `%2` counts policies actually written (`PoliciesApplied`), not advised items. The mode is read once by `GetWriteSettings` on the same advisor instance that runs the batch, so a setup change while the question is open does not change the approved mode. `ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode` proves this.

**Item Card, Advise Reordering Policy:**

- `AdviseItemInteractively` uses the same four-way choice with item-specific questions naming `%1 = item number`.
- It calls `Confirm(Question, false, …)`, so No is the default (Microsoft Learn: `false` selects No).
- Declining returns `false` before any read for update, calculation, Item write or log write.
- On approval it rechecks the card record's SystemId with `GetEligibleBulkItem` under the effective isolation level. A deleted item, or a replacement created under the same number, cannot be advised.
- Logging follows the approved `Log History` value.
- The card then refreshes and shows the recommendation, pattern and reason as before.

**Cancellation.** On both pages a decline exits before the calculator runs. The tests that prove zero Item changes (unchanged `SystemRowVersion`) and zero new log entries are:

- `ItemList_AdvisePolicy_LogOnlyDeclined`
- `ItemList_AdvisePolicy_AutoUpdateDeclined`
- `ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite`

**Default No** is confirmed statically on both pages. A test confirm handler cannot observe the default button, so a native client check remains.

## Regression test quality assessment

**Count.** The static `[Test]` count is 271 in 11 test codeunits plus the library:

- Calculator 25
- Demand Stats 31
- EOQ 22
- Lifecycle 22
- Math 7
- Page 40
- Permission 2
- Planning Provider 16
- Policy Advisor 22
- Run All 42
- Safety Stock/ROP 42

Compared with Phase 4.4:

- Page Tests +9: 10 added and `ItemCardAction_AdvisePolicy` replaced.
- Run All Tests +5.
- Lifecycle Tests +2.

That makes 16 new tests. This is a count, not an execution result.

| Test | Proves | Fails on the Phase 4.4 code | Assessment |
| --- | --- | --- | --- |
| `Bulk_ApplyRequestedWithAllWritesDisabledDoesNotWriteOrCommit` | All five paths with `Apply = true` and every flag off: 100 items, no commit, no Item change, no log. | Yes (Phase 4.4 committed at 100 when `Apply` was requested). | Strong evidence for N-01. |
| `Bulk_ApplyRequestedWithUpdatesDisabledStillLogs` | Each path logs exactly once per calculator, nothing is marked applied and the Item row version is unchanged. | No. | Good: exact log counts. |
| `RunBulk_MaximumInventoryCanBeOnlyItemWrite` | Maximum Inventory = stored ROP + calculated EOQ. All other fields unchanged, no logs. | No. | Good. The lock itself is not observable here. |
| `RunBulkForItems_LogOnlyReachesCheckpoint` | A run that only logs commits at the 100th visit. | No (Phase 4.4 also committed). | Good regression guard. It matches "commit" in the error text. |
| `RunBulkForItems_LogOnlyAllSkippedDoesNotWriteOrCommit` | A span of 100 skipped items that would only log produces no commit and no log. | Yes. | Strong evidence for `LogsPending`. |
| `ItemList_CalculateAll_AppliesOnlyEnabledValues` | Mixed flags: only the reorder point is written, built on the calculated safety stock. 4 logs, with only the ROP log marked applied. | No. | Good: exact values and counts. |
| `ItemList_AdvisePolicy_ApplyOnlyReportsUpdates` | Apply without logging: 2 advised, 1 update (insufficient data is not counted), no logs. | Yes (the message is new). | Strong evidence for N-02. |
| `ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode` | Setup switched to write-enabled during the question: the read-only approval still writes nothing. | Yes. | Strong. |
| `ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible` | All approved items became ineligible: the specific message is shown and nothing is logged. | Yes. | Good. |
| `ItemCardAction_AdvisePolicy_*` (6 tests) | Apply and log, log-only, read-only, decline, replacement under the same number, and an item blocked during the question. Each checks the exact question, row versions and log counts. | Yes. | Strong on logic. They call `AdviseItemInteractively` directly rather than the Item Card TestPage, so `CurrPage.Update` and the message on the page are untested (Codex cites a client-dependent FactBox issue). |
| `JobQueue_Advisor_LogsWhenAutoUpdateIsDisabled`, `JobQueue_All_UsesEnabledUpdatesWithLoggingOff` | Unattended `ADVISOR` logs without writing. `ALL` writes only the enabled safety stock and respects logging off. | No. | Good compatibility guards. |

Four existing Item List advice tests were tightened to exact question and completion text, and the Apply-false bulk test was refactored into a shared read-only helper. The earlier RC-2 tests still assert the same no-write behaviour.

**Gaps.** These remain runtime-only:

- lock type and release across two sessions
- the default button in the native client
- the Item Card page action itself
- durable commit timing

No test drives an Item Card setup change while the question is open. The single advisor instance makes this safe by construction.

## Translation verification

**Generated catalogue:** 320 units, up from 309. 11 new, none removed, and none of the 309 earlier units changed.

**Per locale** (de-DE, el-GR, en-GB, es-ES, fr-FR, it-IT):

- 320 units, with the same ID set as the generated file
- 0 source mismatches and 0 missing targets
- 0 placeholder mismatches, with `%1`/`%2` compared positionally
- 0 changes to earlier units

**Terminology** stays consistent within each file:

| Locale | Policy term | Calculation log term |
| --- | --- | --- |
| de-DE | Wiederbeschaffungsverfahren | Berechnungsprotokoll |
| el-GR | πολιτική αναπαραγγελίας | αρχείο καταγραφής υπολογισμών |
| es-ES | método de reaprovisionamiento | registro de cálculos |
| fr-FR | méthode de réapprovisionnement | journal des calculs |
| it-IT | metodo di riordino | registro calcoli |

The new completion messages extend the existing log-only completion in each language. These checks were done with a Python XML parse, not with the repository's `xlf-check.pl`. No native speaker reviewed the wording.

## Remaining defects and risks

**Blocking defects: none.**

**Non-blocking observations:**

| ID | Observation | Impact |
| --- | --- | --- |
| O-01 | On the Item Card, an item that is already blocked, excluded or non-inventory now gets the generic "unavailable or ineligible" message after approval, with no log entry. Before, the advisor showed and logged the specific reason (Item Blocked, Excluded, Not an Inventory Item), which commit `0e619d94` had just introduced. The public `AdviseForItem` still logs these result codes. | UX and audit detail on the card only. Low. |
| O-02 | The Item Card asks before it checks eligibility, so the user can approve advice for an item that is already ineligible and only then be told it was skipped. | UX. Low. |
| O-03 | "%2 item policy update(s) made" counts every `Validate` plus `Modify(true)` in `ApplyPolicy`, even when the item already had the recommended policy. The row is genuinely modified (the OnModify trigger runs), so the count is accurate as writes but may read as changes. This behaviour predates Phase 4.5. | Wording. Low. |
| O-04 | The Item List action Calculate All still asks "Calculate and apply planning values…" and points to the calculation log even when no update flag or logging is on. That run now locks and commits nothing. N-02 covered only the advice action. | Wording. Low. |
| O-05 | `Bulk_ChangeCompanyScopeIsEmpty` is unchanged and still needs a second company the test runner can access. It fails rather than skips without one. No test or demo object creates that company. | Environment prerequisite for the runtime run. |

**Carried forward, outside M01:**

- RC-3: the worksheet hides skipped lines.
- RC-5: a record from another company gives a silent empty scope.
- R-04: `ReadCommitted` reads can wait on rows another session is writing.
- R-05: one selected row means the whole filtered list.
- Worksheet Apply Selected holds update locks for the whole selection (M10).
- The other single-item Item Card actions (Calculate All, Safety Stock, Reorder Point, EOQ) still run without confirmation, as before M01.

**Optional future enhancements.** None of these is a reason for another cycle:

- Recheck eligibility before asking on the Item Card, and show the specific reason (O-01, O-02).
- Count only real policy changes (O-03).
- Make the Calculate All wording mode-specific (O-04).
- Have `Bulk_ChangeCompanyScopeIsEmpty` skip clearly when no second company exists (O-05).

**Nit:** three changed files are LF-only while the rest are CRLF. Git normalises this on commit.

## Complete BC29 runtime validation checklist

Run only in an explicitly authorized, isolated BC29 environment, never production. Use the packages Codex validated:

- Inventory Planning `83165932…`
- Tests `81a22116…`

Run the tests with English as the UI language, because the message assertions compare exact text.

1. **Prerequisites.**
   - Import the pinned symbols.
   - Use a test runner with function-level isolation.
   - Create a second company the test user can access (O-05).
   - Record the environment and build versions.
2. **Automated suite.**
   - Run all 271 tests and record pass, fail and skip per test.
   - Confirm that the two checkpoint tests (`CheckpointIncludesIneligibleHundredthIdentity` and `LogOnlyReachesCheckpoint`) fail inside `asserterror` with a commit-related message.
   - Confirm that the `AutoRollback` read-only tests pass without a commit error.
3. **Item List, Advise Policy: four setup combinations.**
   - Check each question, that No is the default button and each completion text.
   - Declining must leave Item row versions and log counts unchanged.
   - Approving must write only approved identities.
   - Repeat with a single cursor, marked rows, select all and a filtered search.
   - Make an approved item ineligible during the question and confirm it is skipped.
4. **Item Card, Advise Reordering Policy: four setup combinations.**
   - Check the item-specific question, the default No, and that a decline writes nothing.
   - Check that the recommendation message still appears and the card refreshes.
   - Delete the item and recreate the same number during the question: the replacement must be skipped.
   - Record O-01 and O-02 behaviour for the product owner.
5. **Calculate All with mixed flags.**
   - Run each single flag, all flags off, and Maximum Inventory only, with logging on and off.
   - Reconcile written fields and log entries.
6. **Locks across two sessions.**
   - Writing Items in session B must not be blocked while session A runs a log-only or read-only bulk run.
   - With an effective apply run in A, the current item must stay blocked until the next checkpoint, and locks must be released at each 100 visited identities, including spans with skipped items.
   - Repeat for Maximum Inventory only.
7. **Checkpoint timing.**
   - Run 1,000- and 10,000-item batches in each mode.
   - Measure duration and commit points, including a batch whose 100th identity is ineligible.
8. **Job Queue.**
   - Run `SAFETYSTOCK`, `REORDERPOINT`, `EOQ`, `ADVISOR` and `ALL` with Auto-Update and Log History toggled and with mixed calculator flags.
   - Confirm unattended completion, processed counts, Item writes and log rows.
   - Confirm that an unknown parameter still errors and writes nothing.
9. **Sign-off.** Attach the results to the release record. Treat any failure as a blocking defect for M01 acceptance.

## Repository integrity verification

**Baseline (2026-12-06T00:21:23Z):**

- branch `main`, HEAD `0e619d94ecba24dddf4f543b2b2465a5c0c49504`
- staged diff empty
- unstaged diff SHA-256 `0a4bf2e61757b867…` (307,429 bytes), which matches the value in the Codex report
- 40 porcelain status lines and 96 hashed files

**Changes since my Phase 4.4 snapshot:**

- 17 changed files: 7 XLIFF files, 5 codeunits, 2 page extensions and 3 test codeunits.
- 1 new file: the Codex Phase 4.5 report.
- Every earlier audit report is byte-identical, including both of my previous reviews.

**Signatures.** No public procedure signature changed. The changes are:

- new internal `UseSetup` (four codeunits), `GetWriteSettings`, `AdviseItemInteractively` and `CommitBulkCheckpoint`
- new local `CanUpdateItem` and a local `AdviseItem` overload
- a changed internal `AdviseBulkForItems` signature
- the removed internal `AutoUpdateEnabled`, which has no remaining references

`git diff --check` passes.

**Writes by this review:** only this Markdown file and its PDF companion, both new under `docs/audits/`. Nothing else was written, committed, pushed, reset, stashed, reverted or deployed.

**Integrity after writing:** checked at 00:26:59 UTC, after this Markdown file was written. HEAD, branch, the staged diff, the unstaged diff and the porcelain status are byte-identical to the baseline. Of the hashed files, the only difference is the addition of this Markdown file. The same check is repeated after the PDF is written.

**PDF:** rendered from this Markdown with reportlab (A4, cover page, contents, numbered pages). A trial rendering in the scratchpad had 9 pages, none blank, and every one of the 292 Markdown text units was found in the extracted PDF text with PyMuPDF. Every page rasterised. The cover, the contents and the 'Page n of N' footers were present. The published PDF is rendered from the final Markdown and checked the same way.

## Static code acceptance verdict

**PASS.** N-01, N-02 and N-04 meet their acceptance criteria in the code. No blocking source defect remains. The M01, RC-1 and RC-2 behaviour is preserved: frozen identities, rechecks, checkpoints on visited identities, default-No confirmation, and zero writes on decline. No unauthorized change or M02 to M29 work was introduced.

## Overall M01 acceptance verdict

**CONDITIONAL PASS.** All static evidence supports acceptance. Runtime acceptance is still required: the 271 tests have not been executed and the native checks have not been done. M01 becomes fully accepted only when the runtime checklist above completes without a blocking failure.

**Recommendation:** proceed to isolated BC29 runtime validation now. Do not start another implementation cycle for O-01 to O-05 or the optional enhancements. This review stops here and does not start M02.
