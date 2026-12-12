# GMSOFT Inventory Planning: Independent M01 Implementation Review

Phase 4.2. Reviewer: Claude, using GMSOFT product auditor v1.1 in strict read-only mode. Date: 2026-12-05 21:55:01 UTC. Revision: main at 0e619d94ecba with uncommitted changes. Product: Inventory Planning 2.0.0.0.

**Verdict: CONDITIONAL PASS.** M01 fixes the bulk-scope defect in source. The original defect was that eligibility filters replaced the user's own filters, so the count approved could differ from the items written. Two corrections are required before release. Runtime execution and native client checks are also still outstanding.

## 1. Executive summary

M01 replaces the five `SetRange` eligibility overrides with one shared predicate, `GSO Run All.CollectBulkItemIds`. It copies the caller's record, keeping its filter groups, sort order and marks. It then tests Type, Blocked and GSO Exclude From Planning on each record, so a caller filter on those fields is never replaced. The result is a list of Item `SystemId` values. The Item List counts that list for its question and runs that same list after approval. Every bulk loop re-reads each identity just before calculating and skips identities that are missing or have become ineligible. The worksheet carries the identity in its proposal buffer and applies the frozen, rechecked identities.

I confirmed independently that the M01 change set is exactly 10 AL files and 7 XLIFF files. All other files, including every uncommitted change made before M01, are byte-identical to my own pre-M01 baseline from 16:31 UTC. I reviewed every changed line and the surrounding code. In source, all five bulk paths, the policy advisor and the worksheet apply path now write only to identities in the frozen list, and each is rechecked before it is written. Public procedure signatures and object declarations are unchanged.

Two problems remain:

- **Lock footprint.** Every bulk loop re-reads each item with `IsolationLevel::UpdLock`, including runs that write nothing. That covers previews passed `Apply = false`, log-only policy advice and items skipped as ineligible. The update lock is held until the next checkpoint, and the worksheet apply path has no checkpoint at all. Before M01, only rows actually modified were locked. This blocks other sessions that update Item rows during a large run, without improving correctness for runs that write nothing. (R-01, Medium, correction required.)
- **Log-only advice without approval.** With auto-update off, Advise Policy writes a calculation-log entry for every eligible item in scope without any confirmation. A single cursor resolves to the whole filtered list, so this can be thousands of log rows, written with intermediate commits. M01's own implementation note in Phase 3 asks to "restrict Item and log writes to approved records". This path does not meet that statement. (R-02, Medium, decision and correction required.)

I found no defect that lets a write reach an identity outside the frozen eligible scope. The 13 new tests are meaningful and target the right failure modes. Several of them depend on runtime behaviour that has not been observed, and none exercises a second session. No test, build or install was run in this review. Successful compilation, as reported by Codex, is not evidence of correct runtime behaviour.

| Area | Result |
| --- | --- |
| Scope correctness (filters, marks, groups) | Pass in source |
| Frozen identity count and execution | Pass in source |
| Eligibility recheck before writes | Pass in source |
| Writes limited to approved identities | Pass for Item writes; gap for log-only advice (R-02) |
| Concurrency and locking | Correction required (R-01) |
| Backward compatibility | Pass, with documented behaviour changes |
| Regression tests | Adequate in design; runtime outcome unknown |
| Runtime evidence | None (0 of 249 tests executed by anyone) |

## 2. Changed object review

### Separating M01 from earlier uncommitted changes

The worktree already held 34 uncommitted entries before M01: translations, 12 codeunits, pages, demo files, two deleted guides and two test codeunits. My own audit at 16:31 UTC captured the full unstaged diff text (107,064 bytes, SHA-256 f9dadfb4…, identical to the Codex baseline) and a hash of every file. I rebuilt the pre-M01 tree in my scratchpad by applying that diff to `git archive HEAD`. The M01 delta below is the difference between that rebuilt tree and the current worktree, ignoring line endings.

- 7 of the 10 changed AL files rebuilt byte-exact or matched once line endings were normalized. The other 3 (EOQ, Reorder Point, Safety Stock) match in text but not in bytes, because the pre-M01 files had mixed line endings that a text diff cannot preserve.
- Comparing hashes at 16:31 and at 21:47 UTC, the only changed files are these 10 AL files, 7 XLIFF files and 6 new audit reports. No other source file changed between my audit and this review.
- The pre-M01 hashes of all 10 AL files equal the master audit ledger, so the ledger describes exactly the code that M01 started from.

| File | Lines +/− (M01 only) | Change |
| --- | --- | --- |
| app/src/Codeunits/GSORunAll.Codeunit.al | +139 / −62 | New `RunBulkForItems`, `CollectBulkItemIds`, `GetEligibleBulkItem`, `IsBulkEligible`, `CollectSelectedProposalItemIds`, `ApplySelectedItems` (all `internal`). `RunBulk`, `BuildProposals` and `ApplySelected` now call them. |
| app/src/PageExtensions/GSOItemListExt.PageExt.al | +33 / −16 | `GetScope` uses marks or the full view. Both actions count frozen identities, report an empty scope and run the same list. Advise asks for confirmation only when auto-update is on. |
| app/src/Codeunits/GSOSafetyStock.Codeunit.al | +18 / −18 | `CalculateBulk` iterates the frozen list and rechecks each item. |
| app/src/Codeunits/GSOReorderPoint.Codeunit.al | +18 / −18 | Same pattern. |
| app/src/Codeunits/GSOEOQ.Codeunit.al | +18 / −18 | Same pattern. `Calculate` receives the record that was rechecked. |
| app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al | +29 / −18 | New internal `AutoUpdateEnabled` and `AdviseBulkForItems`. `AdviseBulk` delegates to them. |
| app/src/Pages/GSOPlanningWorksheet.Page.al | +5 / −5 | Apply Selected confirms the frozen identity count. `RefreshCurrentValues` reads by `SystemId`. |
| app/src/Tables/GSOPlanningProposal.Table.al | +5 / −0 | Field 4 `"Item SystemId"` (Guid) on a table with `TableType = Temporary`, so no schema change. |
| test/src/GSOPageTests.Codeunit.al | +217 / −12 | 5 new tests and 3 strengthened ones. |
| test/src/GSORunAllTests.Codeunit.al | +207 / −0 | 8 new tests. |
| 7 XLIFF files | +10 to +12 each | 2 new units (empty-scope message and the advise question). All 6 locale files have `state="translated"` targets. |

### Object-by-object findings

- **GSO Run All, `CollectBulkItemIds` (lines 224–246).** `Item.Copy(ItemFilter)` copies filters in all groups, the sort order, marks and the read behaviour (Microsoft Learn, Record.Copy). Eligibility is checked as a predicate on each record, so a group-0 filter on Blocked, Type or Exclude is intersected rather than replaced. A cross-column OR in group −1 is also preserved. Copying from a temporary record to a non-temporary one is documented as supported, so a temporary filter carrier works. If the record was switched to another company, the result is an empty list, silently. The collection read uses `ReadCommitted`.
- **GSO Run All, `GetEligibleBulkItem` (lines 248–261).** Reads by `SystemId` and checks all three eligibility fields. With `ForUpdate = true` it uses `UpdLock`, which holds an update lock until the transaction ends (Microsoft Learn, record instance isolation). This does protect the item during its own calculation, but see R-01.
- **GSO Run All, `RunBulkForItems` (lines 195–222) and the four calculator `CalculateBulk` loops.** Each loop visits the frozen list, rechecks, calls the existing per-item routine with the item number from the locked read, and commits every 100 *processed* items. Skipped items do not advance the checkpoint counter.
- **GSO Run All, `BuildProposals` (lines 272–333).** Uses the same scope with `ReadCommitted` rechecks and stores `Item SystemId` in each proposal. No Item or log writes.
- **GSO Run All, `CollectSelectedProposalItemIds` and `ApplySelectedItems` (lines 435–476).** Selected rows resolve by `SystemId`, or by Item No. when a programmatic caller left `Item SystemId` blank. They are checked for eligibility, de-duplicated with a `Dictionary`, and rechecked with `UpdLock` before `RunForItem`. There is no checkpoint, so the whole apply is one transaction. That was already the case before M01.
- **GSO Item List Ext, `GetScope` (lines 117–124).** Microsoft Learn states that `SetSelectionFilter` uses marks when more than one record is selected. A single current record gets a primary-key filter in group 0 and no marks, and selecting all records uses no marks. M01 uses marks when present and otherwise `Copy(Rec)`, the full page view. This matches the documented behaviour and the action tooltips. A user who explicitly selects one row still gets the whole filtered list, as before M01, but the question now shows the exact count (R-05).
- **GSO Item List Ext, actions (lines 37–98).** The count comes from the same frozen list that is executed. An empty scope shows a message before any question or write. Calculate All always asks for confirmation, with default No. Advise asks only when `AutoUpdateEnabled()` returns true and then passes `Apply` = that setting. Log-only advice runs without asking (R-02). `AutoUpdateEnabled` calls `Setup.GetSetup()`, which can insert the GSO Setup row before any confirmation. That is not an Item or log write, and Advise already did this before M01.
- **GSO Planning Worksheet, Apply Selected (lines 162–185).** The question counts eligible, de-duplicated identities, which can be fewer than the visible selected lines, with no explanation. If every selected line has become ineligible, the action exits silently. After applying, `RefreshCurrentValues` deselects every originally selected line, including skipped ones, while the message reports only the applied count (R-03).

## 3. Acceptance criteria verification

Status is from static source review against BC29 documentation. "Runtime open" means it needs execution in an isolated BC29 environment.

| # | Criterion | Evidence | Status |
| --- | --- | --- | --- |
| 1 | Filter on Type cannot select Inventory items | Predicate in `IsBulkEligible`; test `Bulk_TypeFilterDoesNotSelectInventory` (all 5 paths and preview) | Pass in source; runtime open |
| 2 | Filter Blocked = Yes cannot select unblocked items | Same; `Bulk_BlockedFilterDoesNotSelectUnblocked`, `ItemList_CalculateAll_BlockedViewHasNoEligibleItems` | Pass in source; runtime open |
| 3 | Filter Exclude = Yes cannot select included items | Same; `Bulk_ExcludeFilterDoesNotSelectIncluded` | Pass in source; runtime open |
| 4 | Single cursor uses the filtered view | `GetScope`; `ItemList_CalculateAll_UsesListFilter` positions the cursor with `GoToRecord` | Pass in source; runtime open |
| 5 | Explicit multi-selection bounded by marks | `Copy` keeps marks; existing marked tests plus `Bulk_MarkedScopeWithOnlyOneEligibleItem` | Pass in source; the native client gesture is not testable with TestPage (manual) |
| 6 | All visible rows | Microsoft Learn: selecting all uses no marks, so the code uses `Copy(Rec)` | Pass in source; manual client check required |
| 7 | Count equals the frozen identities | `InScope := ItemIds.Count()`, and the same list is executed | Pass |
| 8 | Cancel writes nothing | Exit before `RunBulkForItems` / `AdviseBulkForItems`; two decline tests | Pass in source; runtime open |
| 9 | More than 100 items across a checkpoint | Iteration is over a list, so it is unaffected by `Commit`; `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` | Pass in source; the test cannot prove a real commit happened (see section 4) |
| 10 | Item made ineligible after consent is skipped | Locked recheck before each item; checkpoint and worksheet tests, same session only | Pass in source; cross-session check open |
| 11 | No Item write outside approved identities | Every write path starts from a frozen, rechecked identity | Pass in source |
| 12 | No log write outside approved identities | Log-only advice writes logs with no approval | **Gap (R-02)** |
| 13 | Interactive policy writes require confirmation | Confirmation when auto-update is on; `ItemList_AdvisePolicy_*` tests | Pass in source; runtime open |
| 14 | Filter groups and same-field filters preserved | `Bulk_PreservesCrossColumnOrAndOtherFilterGroups` | Pass in source; runtime open |
| 15 | Worksheet apply bound to identity | `ApplySelected_ReusedItemNumberDoesNotApproveReplacement` | Pass in source; runtime open |
| 16 | Backward compatibility of public API | No public procedure or object declaration removed or changed; new procedures are `internal`; temporary-table field | Pass, with the behaviour changes in section 5 |
| 17 | Concurrency and transaction checkpoints | Update locks on reads that write nothing; counter counts processed items only; worksheet apply has no checkpoint | **Correction required (R-01)** |
| 18 | Permissions | No change to Permissions properties. The new reads happen inside `GSO Run All` (Item rm indirect). No new table access. | Pass in source; native role test open (M02/M14) |
| 19 | Performance | One extra `GetBySystemId` round trip per item and a full eligibility scan up front. Small next to the demand statistics per item, but not measured. `ReadCommitted` reads can wait on rows that another session has locked for writing, where default reads would not. | Measurement required (R-04) |

## 4. Regression test quality assessment

I counted 249 `[Test]` procedures now and 236 in the rebuilt pre-M01 tree, so 13 were added: 5 in GSO Page Tests and 8 in GSO Run All Tests. That matches the M01 report.

| Test | What it proves | Assessment |
| --- | --- | --- |
| Bulk_TypeFilterDoesNotSelectInventory | All 5 public bulk paths plus preview return 0. Checks the outsider's row version, log count and the unchanged caller view. | Strong. Uses only the public API. Does not check the row version of the ineligible item inside the view. |
| Bulk_BlockedFilterDoesNotSelectUnblocked | Same, for Blocked | Strong |
| Bulk_ExcludeFilterDoesNotSelectIncluded | Same, for GSO Exclude From Planning | Strong |
| Bulk_PreservesCrossColumnOrAndOtherFilterGroups | Group-0 No. filter plus group −1 Description-or-Type OR gives exactly 1 identity. Caller filter group and view unchanged. | Strong. Asserts list contents and processing. |
| Bulk_TemporaryRecordCanSupplyTheCallerFilter | A temporary Item carrying a filter drives the real table | Valid, because Microsoft Learn documents Copy from temporary to non-temporary. Runtime open. |
| Bulk_MarkedScopeWithOnlyOneEligibleItem | Marks survive, an ineligible marked item is skipped, and the proposal carries the SystemId | Strong |
| ApplySelected_ReusedItemNumberDoesNotApproveReplacement | Delete, then reinsert with the same number and a new SystemId, gives 0 applied, no row change and no log | Strong. Directly targets identity substitution. |
| ApplySelected_NumberOnlyProposalIsSupported | Old-style programmatic rows still apply | Adequate. A compatibility guard. |
| ItemList_CalculateAll_BlockedViewHasNoEligibleItems | Empty-scope message; no confirmation, because only MessageHandler is registered; no logs | Strong |
| ItemList_CalculateAll_FreezesScopeAcrossCheckpoint | 102 counted, 101 processed, 404 logs, the tail item after the 100th processed, newly blocked skipped, newly eligible ignored | Good intent. Limits below. |
| ItemList_AdvisePolicy_AutoUpdateDeclined | Question text, no policy change, no logs | Strong |
| ItemList_AdvisePolicy_LogOnlyDoesNotConfirm | No confirmation, 1 log, policy unchanged | Adequate. Does not assert `Applied = false` on the log entry. It also enshrines the R-02 behaviour. |
| Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation | Question counts 2; the item blocked during confirmation is not written or logged | Good. Same session only. |

Limits of the checkpoint test:

- **The exact log count is fragile.** The 404-entry assertion assumes each of the 100 bare items gets exactly 4 log entries, even though they are inserted without a unit of measure, cost or history. Any calculator that logs a skip differently changes the count. This is plausible but unobserved.
- **The eligibility changes come from the same session.** They are made inside the confirm handler in the same session and transaction, so they show the recheck but not the effect of `UpdLock` against a second session.
- **It cannot show that a commit happened.** `TransactionModel::AutoCommit` lets `Commit` run. Under `TestIsolation = Codeunit` or `Function`, Microsoft Learn states that committed changes are rolled back too. So the test proves that iteration continues past the 100th processed item, not that a durable commit boundary exists. Without runner isolation it leaves 103 items and their log entries in the test company.

Missing tests (should be added; none blocks the source verdict on its own):

1. Item deleted, switched to a non-inventory type or excluded after confirmation, on the Item List path. Only Blocked is exercised there.
2. A caller record switched with `ChangeCompany`, which should give an empty scope. That branch is untested and silent.
3. Duplicate proposal rows for the same item (one with a SystemId, one number-only). The de-duplication is untested.
4. Bulk runs with `Apply = false` write nothing (public `CalculateBulk`, `AdviseBulk`, `RunBulk`).
5. Log-only advice writes entries with `Applied = false`, and, after R-02, the chosen confirmation behaviour.
6. Worksheet: all selected lines ineligible at apply time; skipped lines are reported (after R-03).
7. Cross-session eligibility change and lock blocking (manual or a multi-session harness).
8. Native client gestures: one explicitly selected row, contiguous and non-contiguous multi-selection, select all.

## 5. Confirmed defects and remaining risks

None of the items below lets a write reach an identity outside the frozen eligible scope.

### R-01 | Medium | Update locks taken on runs that write nothing and held across up to 100 calculations

Confirmed in source (confidence high on the mechanism, medium on the impact).

- **What happens.** `GetEligibleBulkItem(..., true)` reads with `IsolationLevel::UpdLock` in all five bulk loops and in `ApplySelectedItems`, whatever the value of `Apply`. The lock lasts until the transaction ends, which is the next checkpoint at every 100 processed items, or the end of a worksheet apply.
- **What it covers.** Items skipped as ineligible, runs that write nothing (`CalculateBulk(..., false)`, `AdviseBulk(..., false)`, `RunBulk(..., false)`) and Item List log-only advice.
- **Before M01.** Only rows actually modified were locked.
- **Impact.** During a large Item List run or the nightly job, other sessions that modify the same Item rows wait for up to 100 calculations. Examples are purchase posting updating Last Direct Cost, cost adjustment and Item Card edits. This adds to the existing M26 locking risk.
- **Evidence.** `GSORunAll.Codeunit.al:211,248-261,471`; `GSOSafetyStock.Codeunit.al:207,213`; `GSOReorderPoint.Codeunit.al:256,262`; `GSOEOQ.Codeunit.al:234,240`; `GSOPolicyAdvisor.Codeunit.al:196,202`. Microsoft Learn, record instance isolation: UpdLock "reads for update", and a raised isolation level "persists for the entirety of the transaction".

### R-02 | Medium | Log-only bulk advice writes calculation-log entries without any approval

Confirmed in source (confidence high).

- **What happens.** With Auto-Update Policy off, `GSOAdviseBulk` skips the question and calls `AdviseBulkForItems(ItemIds, false)`. That writes one log entry per eligible identity, with commits every 100.
- **How large it can get.** A single cursor resolves to the whole filtered list, so one click on one visible item can log every eligible item in the view.
- **Against the stated aim.** Phase 3 M01 says to "restrict Item and log writes to approved records". This review's requirement 6 covers log writes too.
- **Status.** The behaviour was the same before M01, and Codex kept it deliberately: test `ItemList_AdvisePolicy_LogOnlyDoesNotConfirm` asserts it. It is therefore an unresolved gap, not a regression.
- **Evidence.** `GSOItemListExt.PageExt.al:82-97`; `GSOPolicyAdvisor.Codeunit.al:176-206`.

### R-03 | Low | Worksheet apply hides skipped lines

Confirmed in source. The question counts eligible, de-duplicated identities without saying that some selected lines were dropped. If nothing is eligible, the action exits with no message. After applying, every originally selected line is deselected and refreshed, so a skipped line looks the same as an applied one. Only the total count differs. This overlaps M24 (`GSOPlanningWorksheet.Page.al:173-184,257-275`).

### R-04 | Low | Collection and preview reads can wait on locked rows

Risk, not yet observed. `CollectBulkItemIds`, preview rechecks and the worksheet selection use `ReadCommitted`. Under SQL READ COMMITTED, these reads wait for rows that another session holds an exclusive lock on, whereas default BC reads outside a write transaction do not. The effect needs measurement under concurrent posting before it is called a defect.

### R-05 | Low | One explicitly selected row still means the whole filtered list

This was the behaviour before M01 and is documented in the tooltip. The question text "Calculate and apply planning values for %1 item(s)?" does not say that the scope is the full filtered list. The default-No question and the exact count reduce the risk.

### R-06 | Low | Silent empty scope for a record from another company

`CollectBulkItemIds` returns an empty list for a `ChangeCompany` record. Public callers then get 0 with no error, where an error would expose the misuse.

### Intended behaviour changes (not defects)

These should be recorded in release notes:

- Public `RunBulk`, `CalculateBulk` (three calculators) and `AdviseBulk` now honour caller filters on Type, Blocked and Exclude, and can return 0 where they previously processed other items.
- The scope is frozen when the call starts. Items inserted or made eligible during a run are not processed.
- Worksheet apply is bound to the item's SystemId. A renamed item still applies. A deleted and recreated number does not.

## 6. Required corrections

Not implemented here. Corrections are outside this review's mandate.

| ID | Priority | Correction | Acceptance |
| --- | --- | --- | --- |
| RC-1 (R-01) | Required before release | Use `UpdLock` in `GetEligibleBulkItem` only when the caller will write: pass `ForUpdate = Apply` from the five bulk loops, and keep `true` in `ApplySelectedItems`. Count the checkpoint on visited identities, or commit after skipped runs. Consider a checkpoint in `ApplySelectedItems` for large selections, coordinated with M10. | With Apply = false, a second session can modify an in-scope Item during the run without waiting. With Apply = true, an item being processed cannot be blocked by another session until its calculation commits. |
| RC-2 (R-02) | Required before release (product decision) | Decide whether log-only advice is a write that needs approval. Recommended: ask the same default-No question with the eligible count when the count is above 1, or always. Alternatively, document that log-only advice is exempt and update requirement 6 to match. | Declining writes zero log entries. The test for the chosen behaviour replaces `ItemList_AdvisePolicy_LogOnlyDoesNotConfirm`. |
| RC-3 (R-03) | Should, with M24 | Report skipped selected lines: keep them selected or mark them, and say how many were skipped and why. Show a message when nothing is eligible. | A blocked or deleted selected line is visibly reported, and the counts reconcile. |
| RC-4 (tests) | Should | Add missing tests 1–6 from section 4. Assert `Applied = false` for log-only advice. Make the checkpoint test independent of per-calculator log counts, or document that dependency. | All new tests pass in the isolated BC29 run. |
| RC-5 (R-05, R-06) | Could | Put "all N items in the current filter" in the question when no marks are used. Raise an error for a record from another company. | Message text verified in all six locales. |

## 7. Runtime validation requirements

All of these must run in an explicitly authorized, isolated BC29 sandbox or a disposable test company, never in production.

1. Publish the M01 production and test packages built from the reviewed source. Record the package hashes and compare them with the M01 report (production 76c741e8…, tests af040b01…).
2. Run all 249 tests with a test runner that uses `TestIsolation = Codeunit` or `Function`. Report pass and fail for each test. Run `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` both under isolation and in a disposable company without isolation, to observe a real commit.
3. Native client checks on the Item List: one cursor, one explicitly selected row, contiguous and non-contiguous multi-selection, select all, and a filter plus a search-box filter. Record the question count and the log entries each time.
4. Cross-session check: start Calculate All for at least 250 eligible items. From a second session, block an item that has not yet been processed (expect a skip), modify an item currently being processed (expect a wait until the next commit), and post a purchase receipt for an in-scope item. Measure lock wait times before and after RC-1.
5. Large-volume check: 1,000 and 10,000 items with the nightly job (ALL) and with Advise in log-only mode. Measure duration, lock waits and log growth.
6. Low-permission user with only the GSO User set plus standard item roles runs both Item List actions and Apply Selected. Expect no permission error (links to M02 and M14).
7. After RC-1 and RC-2, re-run steps 2–5 and repeat this independent review on the changed revision.

## 8. Source integrity verification

Baseline captured before review at 2026-12-05 21:47:28 UTC, stored outside the repository in the session scratchpad.

| Measure | Value |
| --- | --- |
| Branch and HEAD | main, 0e619d94ecba24dddf4f543b2b2465a5c0c49504 |
| Staged diff | Empty, SHA-256 e3b0c442… |
| Unstaged diff at baseline | 2,953 lines, SHA-256 989d331b…, identical to the "unstaged implementation diff" in the M01 report |
| Hashed paths (tracked and untracked, not ignored) | 92 |
| Porcelain status entries | 50 |

Method: HEAD and branch, `git status --porcelain=v1 --untracked-files=all`, the staged and unstaged diffs, and SHA-256 of every tracked and untracked file, including deleted paths. These were captured before the review and again after both reports were written. The pre-M01 tree was rebuilt only in the scratchpad, from `git archive HEAD` plus my 16:31 UTC diff. No repository command that writes was run. Microsoft Learn, BC Code Intelligence and GitHub were used read-only. GitHub confirmed the pinned commit 0e619d9 on grigoriosmavrogeorgis/bc-inventory-planning, dated 2026-12-04T20:36:38Z. The BC Code Intelligence knowledge search returned nothing relevant to locking.

Post-write result: after the Markdown report was written, HEAD, branch, the staged diff (empty), the unstaged diff (989d331b…) and all 92 baseline file hashes were unchanged. The only addition was this untracked report. The final check after the PDF is recorded in the chat summary of this review.

PDF verification: a trial rendering had 10 pages, none blank, and all 321 Markdown text units (headings, paragraphs, list items and table cells) were found in the PDF text. Contents, "Page N of M" numbering and the GMSOFT cover were present. The final PDF was rendered from this file and verified the same way.

## 9. Verdict

**CONDITIONAL PASS.**

M01 achieves its central goal in source:

- The approval count and the execution share one frozen list of eligible identities.
- Caller filters, filter groups and marks are intersected, not replaced.
- Each identity is rechecked before any calculation can write.
- The worksheet is bound to Item identity.
- Item writes cannot reach an identity outside that list.

Conditions for a full PASS:

1. RC-1: limit update locks to write runs and correct the checkpoint counter.
2. RC-2: decide on log-only advice approval and implement or document that decision.
3. Run all 249 tests and the native client, cross-session and volume checks in section 7 in an isolated BC29 environment, with recorded results.
4. Repeat this review on the corrected revision.

Release gate A (bulk authorization) moves from FAIL to CONDITIONAL. The other master gates (M02 to M29) are outside M01 and unchanged. This review stops at M01 and does not start M02.

### Sources

- Page.SetSelectionFilter: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-setselectionfilter-method
- Record.Copy: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copy-method
- Record instance isolation level: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-read-isolation
- TransactionModel attribute: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-transactionmodel-attribute
- TestIsolation property: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property
- Pinned commit: https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/0e619d94ecba24dddf4f543b2b2465a5c0c49504
- Inputs read: GMSOFT-Inventory-Planning-Master-Audit-2026-12-05.md (SHA-256 fdfc0de3…), Inventory-Planning-Product-Audit-Codex-Phase3-Verification-2026-12-05-205939.md (69e20be4…), GMSOFT-Inventory-Planning-M01-Implementation-2026-12-05-214145.md (96758bef…)
