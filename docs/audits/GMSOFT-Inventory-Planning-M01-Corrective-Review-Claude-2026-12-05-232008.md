# GMSOFT Inventory Planning: Independent M01 Corrective Implementation Review

Phase 4.4 · Inventory Planning 2.0.0.0 · Claude, GMSOFT product auditor v1.1 (read-only) · 2026-12-05 23:20:08 UTC

## Executive summary

**Verdict: CONDITIONAL PASS.** The RC-1, RC-2 and RC-4 corrections pass static code acceptance. Runtime acceptance is still open: none of the 255 tests has been executed, and no runtime result is claimed in this review.

- **RC-1 (Item locking and checkpoints) passes static acceptance.** All five bulk loops now take an Item update lock only when the run is an apply run. Every bulk loop counts visited identities, including skipped and missing ones, towards the 100-item checkpoint. Runs that cannot write (`Apply = false` with Log History off) never call `Commit`. The worksheet preview reads with `ReadCommitted` and never commits. Worksheet Apply Selected keeps its update lock.
- **RC-2 (Advise Policy approval) passes static acceptance.** The Item List action Advise Policy now asks before every run with one or more eligible items, in both modes and for a single eligible item. The question defaults to No, states the frozen eligible count and names the mode (apply, or log only). Declining exits before any calculator runs, so it writes no Item changes and no calculation-log entries.
- **RC-4 (regression tests):** 7 tests were added, 1 was removed and 1 was updated. A static count of `[Test]` attributes confirms the reported total of **255**. Two of the new tests fail against the M01 code and pass against the corrected code. They are the strongest evidence for RC-1.
- **Translations:** all six locales carry the new log-only question, with the placeholder kept and wording consistent with the existing apply question. Every file has 309 units with unique IDs and source-string parity with the generated catalogue.
- **Scope:** only the 15 files named in the Codex report changed since the M01 review. No public procedure signature changed. RC-3, RC-5 and M02 to M29 were not implemented.
- **No further source correction is required before runtime validation.** This review found four new low or informational items (N-01 to N-04). None blocks progress. I recommend **proceeding to isolated BC29 runtime validation** of the validated packages.

## Scope, inputs and method

**Inputs read:**

- the master audit (`GMSOFT-Inventory-Planning-Master-Audit-2026-12-05.md`)
- the Codex M01 implementation report (`...-M01-Implementation-2026-12-05-214145.md`)
- my M01 independent review (`...-M01-Independent-Review-Claude-2026-12-05-215501.md`)
- the Codex corrective implementation report (`...-M01-Corrective-Implementation-2026-12-05-225714.md`)

**How the corrective changes were isolated.** At the end of the M01 review I saved the full unstaged diff (174,799 bytes) and a hash of every file. For this review I applied that diff to `git archive HEAD` to rebuild the M01 tree that I had reviewed. All 15 rebuilt files match the saved M01 hashes. 13 match byte for byte. The 2 LF-only files (Policy Advisor and Run All) match once line endings are normalised. The corrective delta below is the difference between the rebuilt M01 tree and the current worktree. It is 761 diff lines, 431 of them changed lines.

**How each change was reviewed.** I read every changed procedure in full, together with its callers:

- the Item List and Item Card extensions
- the worksheet procedures
- the Job Queue entry points
- the calculators' per-item overloads and log writers
- the setup loader

I compared argument flags line by line to confirm that the refactored record-based paths behave the same as the old number-based paths. Microsoft Learn was used for:

- record isolation levels
- the `CommitBehavior` and `TransactionModel` attributes
- `Dialog.Confirm`

BC Code Intelligence was queried and returned no topic specific to this question. GitHub MCP confirmed the pinned commit `0e619d94` read-only. No build was run, no test was executed and no environment was touched.

**Static versus runtime.** "Static acceptance" in this report means the code, read against the documented platform semantics, meets the criterion. "Runtime acceptance" means an executed test or observation in an isolated BC29 environment. Only static acceptance is granted here.

## Changed object review

| Object | Corrective change | Review result |
| --- | --- | --- |
| `GSORunAll.Codeunit.al` | `RunBulkForItems` passes `Apply` as `ForUpdate`, keeps processing the eligible record and commits on `Visited mod 100` when `Apply or Log History`. `RunForItem` now delegates to a new local `RunItem(Item, Apply)`. | Correct. `RunItem` reloads the Item after the advisor and after safety stock only in apply mode. In non-apply mode nothing is written, so skipping the reload changes no value. Apply-mode reorder point still reloads by number under the held update lock. |
| `GSOPolicyAdvisor.Codeunit.al` | New internal `AdviseItem(Item, ...)`. `RunAdvice` keeps the not-found handling. `AdviseBulk` passes `Apply and AutoUpdateEnabled()`. The bulk loop uses the effective mode for locking and checkpoints. | Correct. `ApplyPolicy` still requires `Apply and Setup."Auto-Update Policy"`. `LogAdvice` still requires `DoLog` and `Log History`. |
| `GSOSafetyStock.Codeunit.al`, `GSOReorderPoint.Codeunit.al` | New internal `CalculateItem(Item, ...)`. `RunCalc` keeps `Item.Get`. The bulk loops use Apply isolation and visited checkpoints. | Correct. The bulk calls pass `DoLog = true` and, for reorder point, `AllowPolicyDefault = true`. These are the same flags the old `CalculateForItem` overloads passed. |
| `GSOEOQ.Codeunit.al` | The bulk loop uses Apply isolation and visited checkpoints. | Correct. The calculation call is unchanged. |
| `GSOItemListExt.PageExt.al` | New `ConfirmLogOnlyQst` label. The confirmation is now unconditional, with a mode-specific question. | Correct. See RC-2. |
| `Inventory Planning.*.xlf` (7 files) | One new unit, `ConfirmLogOnlyQst`. | Correct. See Translation verification. |
| `GSOPageTests.Codeunit.al`, `GSORunAllTests.Codeunit.al` | 7 added, 1 removed and 1 updated test, plus new handler and fixture helpers. | Assessed under RC-4. |

**Signatures.** Comparing every `procedure` line in the five codeunits shows only additions: `AdviseItem` (internal), two `CalculateItem` procedures (internal) and `RunItem` (local). No public signature was added, removed or changed, so AppSource backward compatibility is not affected. `git diff --check` reports no whitespace errors.

## RC-1 acceptance criteria verification

| Criterion | Evidence | Static result |
| --- | --- | --- |
| Unnecessary Item update locks eliminated | All five loops call `GetEligibleBulkItem(ItemId, Item, Apply)`. With `Apply = false` the recheck uses `ReadCommitted`. The advisor batch passes `Apply and AutoUpdateEnabled()`, so log-only advice, including from the Job Queue, no longer locks. Worksheet preview uses `ForUpdate = false`. | Met, for the requested apply mode. See N-01 for the remaining calculator-level case. |
| Actual Item modifications keep appropriate locking | Apply runs recheck with `UpdLock` on `GetBySystemId`. The lock is held until the transaction ends, so a reload by number in `RunItem` or in `ReorderPoint.CalculateForItem` resolves to the same row. Worksheet Apply Selected still uses `ForUpdate = true`. | Met. |
| Skipped identities count towards the 100-item checkpoint | All five loops increment `Visited` before the eligibility check and test `Visited mod 100` outside the eligible branch. `Done` counts only identities that reached a calculator. | Met. Proven by the unit test `RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity`, which fails on the M01 `Done mod 100` code. |
| Non-writing previews add no unintended commit | Worksheet `BuildProposals` has no `Commit`. The only five `Commit` calls in the app are the bulk checkpoints, each guarded by `Apply or Setup."Log History"`. Every calculator log writer exits when `Log History` is off. The planning provider's log writer is not on these paths and is also guarded. | Met. Proven by `Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit` under `AutoRollback`, where any commit raises an error. That test fails on the M01 code. |
| Frozen SystemId scope and rechecks | Unchanged from M01: `CollectBulkItemIds` freezes the list, and execution uses `GetBySystemId` followed by `IsBulkEligible`. The calculators now receive the resolved record, so in log-only work a second lookup by number can no longer pick up a replacement Item. | Met. |
| Worksheet apply transaction | Apply Selected still holds update locks for the whole selection with no checkpoint. Codex deferred this to M10, and it was outside the RC-1 text. | Unchanged, by design. |

**Checkpoint guard detail.** In `RunBulkForItems` the guard reads `Setup."Log History"`, but the setup record is loaded only once the first item reaches `RunItem`. If the first 100 visited identities are all skipped in a non-apply run, the guard sees `false` and does not commit. Nothing has been written at that point, so this is correct. It is recorded only for completeness.

**Platform semantics (Microsoft Learn).**

- `UpdLock` "reads for update, disallowing others to read with the same intent".
- `ReadCommitted` reads only committed data but does not keep rows stable for the transaction.
- `AutoRollback` raises an error on `Commit`.
- `CommitBehavior` applies to methods, which include test methods.

## RC-2 acceptance criteria verification

| Criterion | Evidence | Static result |
| --- | --- | --- |
| Always asks, including log-only | `Question := ConfirmLogOnlyQst; if Apply then Question := ConfirmQst; if not Confirm(Question, false, InScope) then exit;` | Met. |
| Single-item operations | One eligible item in the Item List scope gives `InScope = 1` and still asks. Tests `LogOnlyConfirmed` and `LogOnlyDeclined` use a one-item filter. | Met for the Item List. The Item Card action is out of scope, see N-04. |
| Defaults to No | `Confirm(..., false, ...)`. Microsoft Learn: `false` makes No the default button. | Met (static only: a test confirm handler cannot observe the default). |
| Accurately describes the operation | Apply mode: "Advise on and apply reordering policies for %1 eligible item(s)?". Log-only mode: "Log reordering policy recommendations for %1 eligible item(s)?". Both show the frozen count. | Met when Log History is on. When it is off, see N-02. |
| Cancellation writes nothing | Declining exits before `AdviseBulkForItems`. The mode and the cached setup are captured on the same advisor instance before the question, so the approved mode is the one executed. | Met. Proven by `LogOnlyDeclined` (Item row version and company log count unchanged) and by the M01 test `AutoUpdateDeclined`. |
| Empty scope | Zero eligible items shows `NoEligibleItemsMsg` and asks nothing. | Met. |
| Unattended paths | The Job Queue and the public `AdviseBulk` never ask a question. | Met, as intended. |

The implementation matches the product decision recorded on 2026-12-05: always confirm, even in log-only mode, and decline writes zero log entries.

## RC-4 regression test assessment

**Count.** Counting `[Test]` attributes per codeunit gives:

- Calculator 25
- Demand Stats 31
- EOQ 22
- Lifecycle 20
- Math 7
- Page 31
- Permission 2
- Planning Provider 16
- Policy Advisor 22
- Run All 37
- Safety Stock/ROP 42

That is **255** in 11 test codeunits, plus the test library. The M01 tree had 249. Page Tests went from 29 to 31 and Run All Tests from 33 to 37. This is a static count. It is not an execution result.

| Test | What it proves | Discriminates M01 from corrected code | Assessment |
| --- | --- | --- | --- |
| `RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity` | With 99 identities no commit is attempted. With a skipped 100th identity a commit is attempted. | Yes. The M01 code counted processed items, so it raised no commit error and the `asserterror` fails. | Strong. It asserts only that the error text contains "commit". Runtime must confirm the actual message. |
| `Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit` | All five paths process 100 items with no commit, no Item change and no log entry. | Yes. M01 committed at item 100. | Strong. It also covers `AdviseBulk(false)` with Auto-Update on. |
| `ItemList_AdvisePolicy_LogOnlyConfirmed` | Asks the log-only question for 1 item. One Policy Advice log with OK, `Applied = false`, and the Item row version unchanged. | Yes. M01 asked nothing. | Strong. It replaces the old `LogOnlyDoesNotConfirm`. |
| `ItemList_AdvisePolicy_LogOnlyDeclined` | Declining keeps the Item row version and the company log count. | Yes. | Strong. |
| `ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems` | Eligibility changed inside the confirm handler: delete and reuse the number, switch to Service, exclude. Only the still-eligible approved Item is written and logged. | Partly. M01 also used frozen IDs, but it now covers the advisor path in apply mode. | Strong. It checks row versions of the replacement, Service, excluded and out-of-scope Items. |
| `Bulk_ChangeCompanyScopeIsEmpty` | A filter bound to another company gives an empty scope on all five paths and the worksheet, with no effect in either company. | Codifies M01 behaviour. | Adequate, but depends on the environment (see N-03). |
| `ApplySelected_DuplicateIdentitiesCountAndApplyOnce` | A SystemId row and a number-only row for the same Item apply once and log one advice entry. | Codifies M01 de-duplication. | Strong. |
| `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` (updated) | 101 frozen IDs with the 100th blocked during confirmation. 100 processed, the tail Item is written, and every new log entry belongs to an approved Item. | No, M01 gives the same result. The commit timing is proven by the unit test above. | Adequate. Dropping the exact log count (previously +404) makes it blind to duplicate logging. |

**Gaps that a single-session test cannot close.** These remain runtime items:

- whether a lock is actually taken or released under `UpdLock` or `ReadCommitted`
- blocking between two sessions
- durable commit timing under `AutoCommit`
- the default button of a confirm dialog

No test covers `AdviseBulk(true)` with Auto-Update off and Log History on, the Job Queue log-only case. Static reading shows it takes no lock and commits per 100 visited identities.

## Translation verification

| Locale | New log-only question | Consistent with the existing apply question |
| --- | --- | --- |
| de-DE | Empfehlungen zum Wiederbeschaffungsverfahren für %1 geeignete Artikel protokollieren? | Yes ("Wiederbeschaffungsverfahren", "geeignete Artikel") |
| el-GR | Να καταγραφούν οι προτάσεις πολιτικής αναπαραγγελίας για %1 επιλέξιμα είδη; | Yes ("πολιτικ… αναπαραγγελίας", "επιλέξιμα είδη") |
| en-GB | Log reordering policy recommendations for %1 eligible item(s)? | Yes (identical to source) |
| es-ES | ¿Registrar las recomendaciones sobre métodos de reaprovisionamiento para %1 productos aptos? | Yes ("métodos de reaprovisionamiento", "productos aptos") |
| fr-FR | Consigner les méthodes de réapprovisionnement recommandées pour %1 articles éligibles ? | Yes ("méthodes de réapprovisionnement", "articles éligibles") |
| it-IT | Registrare i metodi di riordino consigliati per %1 articoli idonei? | Yes ("metodi di riordino", "articoli idonei") |

**Structural checks** (Python XML parse; this is not the repository's `xlf-check.pl`):

- Every locale has 309 units, up from 308 at M01, all with unique IDs and a target.
- The ID sets and source strings of every locale exactly match `Inventory Planning.g.xlf`.
- No unit has a `%1` placeholder mismatch between source and target.
- The diff of each file against the M01 state is exactly the one new unit: 5 lines in the generated file and 6 lines in each locale.

Translation quality was judged for terminology consistency within each file. It was not reviewed by a native speaker.

## Confirmed defects and remaining risks

No confirmed defect was found in the corrective change set. The following new items are non-blocking.

| ID | Severity | Confidence | Finding | Proposed handling |
| --- | --- | --- | --- | --- |
| N-01 | Low | High | Safety Stock, Reorder Point, EOQ and Run All lock with the requested `Apply`, not the effective apply that setup allows (`Apply Safety Stock`, `Apply Reorder Point`, `Apply EOQ`, `Auto-Update Policy`). The Job Queue and Calculate All always pass `Apply = true`, so with a calculator's apply flag off they still take update locks and commit, although only log rows are written. Only the advisor batch derives an effective mode. | Optional. Derive an effective mode per calculator in the bulk entry points, as `AdviseBulk` does. Not needed for M01 acceptance. |
| N-02 | Low | High | When Auto-Update Policy and Log History are both off, the log-only question still says "Log reordering policy recommendations…" and the result message points to the calculation log. Nothing is written, so the wording is inaccurate but harmless. | Product decision: show a "nothing will be recorded" message in that setup, or accept as is. It fits with RC-5's wording work. |
| N-03 | Low | High | Test quality: `Bulk_ChangeCompanyScopeIsEmpty` fails rather than skips when the environment has only one company. It also fixes the silent empty scope, which RC-5 proposed to change into an error. The updated checkpoint page test no longer asserts exact log counts. | Provide a second company in the runtime environment. If RC-5 is later approved, update this test with it. Optionally restore an exact per-item log count. |
| N-04 | Info | High | The Item Card action "Advise Reordering Policy" (`GSOItemCardExt.PageExt.al`, `AdviseForItem(Rec."No.", true, …)`) runs for the open item with no confirmation and logs, or applies if Auto-Update is on. It was not changed by M01 or by this correction. The recorded decision names the Item List bulk action. | The product owner should confirm whether "always confirm" also covers this single-item Item Card action. If it does, it is a separate change. |

**Earlier findings still open, outside this scope:**

- R-03: worksheet apply hides skipped lines (RC-3).
- R-04: `ReadCommitted` reads can wait on rows that another session is writing.
- R-05: one selected row means the whole filtered list.
- R-06: a record from another company gives a silent empty scope (RC-5).
- The worksheet Apply Selected update lock that is held for the whole selection, deferred to M10.

**Nit:** `GSOPolicyAdvisor.Codeunit.al` and `GSORunAll.Codeunit.al` are LF-only, while the other changed files are CRLF. This was already the case at M01. Git normalises the line endings on commit.

**Scope check:** RC-3 (worksheet skipped-line reporting) and RC-5 (wording and the error for a record from another company) were not implemented. Apart from the 15 corrective files, no file differs from the M01 state, so M02 to M29 are untouched.

## Required corrections

None is required before runtime validation. N-01 and N-02 are optional improvements. N-03 needs an environment arrangement, not a code change, unless RC-5 is approved. N-04 needs a product decision.

## Runtime validation requirements

Use an explicitly authorized, isolated BC29 environment, never production. Use the packages Codex validated:

- Inventory Planning `90e8c1bb…`
- Tests `d682ede0…`

1. Run all 255 tests with a test runner using function isolation, and provide a second accessible company. Record pass, fail and skip per test. Confirm that the checkpoint unit test fails with a commit-related error message.
2. In the native Item List, check Advise Policy in both modes with these scopes: one cursor, marked rows, select all, and a filtered search. In each case confirm the count, that No is the default button, that Yes writes only approved identities, and that No writes nothing (Item row versions and calculation log).
3. Repeat the log-only run with Log History off and record the user-facing result (N-02).
4. In a disposable company with a second session:
   - Log-only advice and `Apply = false` runs must not block Item updates in the other session.
   - Apply runs must block the item being processed until the next checkpoint.
   - Items made ineligible after confirmation must be skipped.
5. Measure checkpoint timing and duration with 1,000 and 10,000 items, including a batch where the 100th identity is ineligible.
6. Run the Job Queue for all five calculation types, with the advisor in both Auto-Update states and Log History on and off. Confirm the processed counts, commit behaviour and log rows.

## Source integrity verification

**Baseline before review (2026-12-05T23:14:11Z):**

- Branch `main`, HEAD `0e619d94ecba24dddf4f543b2b2465a5c0c49504`.
- The staged diff is empty (SHA-256 `e3b0c442…`).
- The unstaged diff SHA-256 is `146920509cd4cec6…`. It matches the "verified corrective delivery" value in the Codex report.
- 38 porcelain status lines. 93 hashed files, tracked and untracked.

**Changes since my M01 review snapshot:**

- Exactly 15 changed files: the 7 XLIFF files, the 5 codeunits, the Item List extension and the 2 test codeunits.
- One new file: the Codex corrective report.
- Every existing audit report is byte-identical, including my M01 review Markdown and PDF.

**Writes by this review:** only this Markdown file and its PDF companion, both new under `docs/audits/`. No source, test, existing report, index or Git reference was modified. Nothing was committed, pushed, reset, stashed, reverted or deployed.

**Integrity after writing:** checked at 23:21:37 UTC, after this Markdown file was written. HEAD, branch, the staged diff, the unstaged diff and the porcelain status are byte-identical to the baseline. Of the hashed files, the only difference is the addition of this Markdown file. The same check is repeated after the PDF is written.

**PDF:** rendered from this Markdown with reportlab (A4, cover page, contents, numbered pages). A trial rendering in the scratchpad had 9 pages, none blank, and every one of the 260 Markdown text units was found in the extracted PDF text with PyMuPDF. Every page rasterised. The cover, the contents and the 'Page n of N' footers were present. The published PDF is rendered from the final Markdown and checked the same way.

## Verdict

**CONDITIONAL PASS.**

- **Static code acceptance:** passed for RC-1, RC-2 and RC-4.
- **Runtime acceptance:** not yet given. All 255 tests are compiled (according to Codex's build, which I did not rerun) and none has been executed.
- **Condition:** the six runtime checks above.

No further source correction is required. **Recommendation: proceed to isolated BC29 runtime validation.** Decide N-04 and optionally N-01 and N-02 alongside it. This review stops here and does not start M02.
