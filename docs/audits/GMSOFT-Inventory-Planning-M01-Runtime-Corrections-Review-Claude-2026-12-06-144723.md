# GMSOFT Inventory Planning M01 runtime corrections: independent review

**Phase 5.3.3 · Inventory Planning 2.0.0.0 · 6 December 2026, 14:47:23 (system clock GMT+00:00)**

Reviewer: Claude (Opus 5.5), skill `bc-product-auditor-medium` v1.2, Medium reasoning, no subagents. Scope: a scoped review of the Phase 5.3.2 corrections and the code they touch. This is not a full product audit.

## Verdicts

| Question | Verdict |
| --- | --- |
| Source correctness | **PASS.** No blocking defect was found. |
| Automated runtime acceptance | **PASS.** 19/19 focused and 273/273 full, both independently reconciled from the retained hash-verified results. |
| Overall M01 status | **CONDITIONAL PASS.** Native-client, real Job Queue, concurrency and performance acceptance are still open (section 7). |
| Readiness for Phase 5.4 | **READY.** M01 can proceed to final runtime acceptance, provided Phase 5.4 covers the items in section 7. No further correction cycle is needed. |

**Blocking findings: 0. Non-blocking findings: 7** (section 6).

## 1. Evidence and method

Read in full: the Phase 5.3.1 investigation and the Phase 5.3.2 corrections report. Read the header, results and configuration of the Phase 5.3 validation report.

Inspected source (working tree, independently):

- `app/src/PageExtensions/GSOItemListExt.PageExt.al`: Calculate All (line 55) and Advise Policy (line 123)
- `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al`: `AdviseItemInteractively` (line 204)
- `app/src/Pages/GSOPlanningWorksheet.Page.al`: Apply Selected (line 178)
- `app/src/Codeunits/GSODemandStatistics.Codeunit.al`: `EnsureItemCacheIdentity`, `ClearCache`, `EnsureCacheValid`, `ComputeDemandStats`, `ComputePurchaseLeadTime`, `GetSKUCount`, `ComputeTrendPct`, `BuildAdvisoryText`
- `app/src/Codeunits/GSOJobQueue.Codeunit.al` and `GSORunAll.CommitBulkCheckpoint`
- `test/src/GSOCalculatorTests.Codeunit.al`: `Initialize` and both new regressions
- `test/src/GSOLifecycleTests.Codeunit.al`: `JobQueue_UnknownParameter_ErrorsAndWritesNothing`
- `test/src/GSOPageTests.Codeunit.al`: the confirmation handlers and the exact-text assertions
- All seven XLIFF catalogues

Independent checks run in this review:

| Check | Result |
| --- | --- |
| SHA-256 of the two deployed `.app` files in the Phase 5.3.2 evidence folder | Match the corrections report: app `893B3086…2924`, tests `A3F56913…748C` |
| Embedded AL source in both deployed packages compared with the working tree (BOM and line endings normalised) | 28/28 app files and 12/12 test files are identical. Nothing is missing and nothing differs. |
| SHA-256 of the full-run `results.xunit.xml`, `results.junit.xml`, `resources.ndjson` and `runner-transcript.txt` | All four match the corrections report |
| Full-run JUnit and xUnit reconciliation | 273 unique test cases, 273 passed, 0 failed, 0 skipped, 0 duplicates. xUnit: 273 `Pass`. |
| Focused run (19 per-case JUnit files) | 19 cases, 19 passed |
| `[Test]` procedures in the test sources | 273, matching the per-codeunit table in the corrections report |
| XLIFF integrity | Each of the six targets has 320 units and 320 targets, 0 `needs-translation` or `new`, and 0 placeholder mismatches between source and target. `g.xlf` has 320 units. |
| `git diff --check` | Clean |
| Production `Commit()` calls in `app/src` | One: `GSORunAll.CommitBulkCheckpoint` (see 2.7) |

Not re-run in this review, because the review is read-only and no build or test was authorised: compilation, analyzers, and the test suite itself. For these, the review relies on the corrections report, the hash-verified artifacts and the source-to-package match. The Docker engine was not reachable from this session, so the container state was not re-inspected (non-blocking finding N7).

## 2. Required verification

### 2.1 Placeholder substitution and exact-text assertions — **Verified**

All four call sites now call `Confirm(StrSubstNo(<label or Text>, <value>), false)`:

| Site | Value substituted |
| --- | --- |
| Item List Calculate All | `InScope` = `ItemIds.Count()` from the frozen identity list |
| Item List Advise Policy | `InScope`, with the question chosen from the snapshot of the write settings |
| Item Card, `AdviseItemInteractively` | `ItemToAdvise."No."` |
| Worksheet Apply Selected | `SelectedCount` from `CollectSelectedProposalItemIds` |

The tests compare `LastQuestion` with fully rendered literal strings, for example `'Calculate and apply planning values for 101 item(s)?'` at `GSOPageTests:489`, or with `StrSubstNo` on test-local `Locked` copies of the labels. These are independent of the application's labels, so they would catch drift in the label text. The three test-local copies match the application labels exactly. The handlers record the question they receive, so the assertions now prove that the question delivered to the UI boundary is fully rendered.

### 2.2 Default No and translation integrity — **Verified (automation boundary)**

`false` stays the default reply at all four sites. The label declarations and their `Comment` text are unchanged. `StrSubstNo` on a translatable label resolves the translated text at runtime, so substitution still works in every locale. All six target catalogues are complete, and each target keeps the same `%n` placeholders as its source. The rendering in a translated locale and the visible default button in the client have not been observed (section 7).

### 2.3 Approved item identities and bulk boundaries — **Verified**

The count in each question comes from the same `List of [Guid]` that is then passed unchanged to `RunBulkForItems`, `AdviseBulkForItems` or `ApplySelectedItems`. Nothing is re-collected between the question and the action. The Item Card re-resolves the item by `SystemId` through `RunAll.GetEligibleBulkItem` after approval, and `ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber` proves that a replacement record with the same number is rejected. The re-checks after approval (blocked, deleted, non-inventory, excluded, frozen write flags, 101-item checkpoint) were left where they were, and all 17 page cases and 42 Run All cases passed.

### 2.4 Safety Stock cache identity and lifecycle — **Verified**

`EnsureItemCacheIdentity` runs before any read of the number-keyed cache in `ComputeDemandStats`, `ComputePurchaseLeadTime` and `GetSKUCount`. `ComputeTrendPct` and `BuildAdvisoryText` only reach the cache through those procedures. On a mismatch between the cached `SystemId` and the current one (a null GUID when the item does not exist), the whole cache is cleared and the new identity is recorded.

| Scenario | Behaviour |
| --- | --- |
| Rollback, then the number is reused | The rolled-back number now resolves to a different `SystemId` or to none, so the cache is cleared. Covered by `SafetyStock_ReusedNumberAfterRollback_DoesNotInheritDemand`. |
| Rename A→B, then a new item takes A | A resolves to the new `SystemId`, so the cache is cleared. Covered by `SafetyStock_ReusedNumberAfterRename_DoesNotInheritDemand`. |
| The renamed item under its new number B | B is not in the cache, so it is recalculated from the ledger entries, which follow the rename. Correct, though no test asserts it. |
| Item deleted, number stays unused | `Get` fails and the null GUID differs from the cached one, so the cache is cleared. |
| Stats calculated for a missing number, then an item is created with it | The cached null GUID differs from the new `SystemId`, so the cache is cleared. |

Both new regressions are real negative tests. Without the application fix, the warm cache would return 21 and the assertion that the result is 0 would fail. They prime the cache through the production `CalculateForItem` path and confirm that no ledger entries exist before asserting. The `ClearStatsCache()` call added to `Initialize` restores test isolation and does not hide the defect, because the two new tests prime the cache themselves after `Initialize`.

### 2.5 Stale-cache risk in production — **Risk reduced; residual risks are non-blocking**

The identity defect is fixed. The remaining staleness, all within one session and within the 5-minute TTL, is by design and predates M01:

- Demand posted after the cache was built, or SKUs created after it, is invisible until TTL expiry, a work-date change or `ClearCache` (N1).
- `ComputePurchaseLeadTime` checks only the work date, not the TTL, so its expiry depends on `ComputeDemandStats` being called. Every calculator calls it first (N2).
- Because `SingleInstance` state is per session, other sessions never see this cache. The identity check reads the database, so renames and reuses made in another session are still detected. The behaviour across sessions has not been executed (section 7).

### 2.6 Job Queue invalid parameter — **Verified; production unchanged in this phase**

`GSOJobQueue` raises `UnknownParameterErr` in the `else` branch before any calculator, write or telemetry call. Its only difference from HEAD is the object ID (73030588→73030593), part of the renumbering that was already uncommitted before M01 and predates this phase. The test now commits its fixture under `AutoCommit`, keeps the `ExpectedError` text check, re-reads the item, asserts the same `SystemId`, and keeps all four no-write assertions (Safety Stock, Reorder Point, Reorder Quantity, log count). The guarantee is structural; the limits of the assertion are recorded as N3.

### 2.7 No production COMMIT added for tests — **Verified**

The application has exactly one `Commit()`: `GSORunAll.CommitBulkCheckpoint`, which commits every 100 visited identities when writes or logs are pending. It was approved in Phase 4.5 (M01 Final Review). The three new `Commit()` calls are all in test code (`GSOCalculatorTests` lines 176, 199, 203 and `GSOLifecycleTests` line 209), each under `TransactionModel::AutoCommit`, and runner 50199 uses `TestIsolation = Function` to roll them back.

### 2.8 Evidence for the 19 targeted cases and 273/273 — **Verified**

The 19 targeted failures passed the focused run. The full run reconciles to 273 passing tests: the original 271 plus the two new regressions. Artifact hashes, method counts and the absence of duplicate rows were checked independently (section 1).

### 2.9 Compilation, analyzers, translations, deployed packages — **Partly verified independently**

- Deployed packages: verified independently, by hash and by embedded source identical to the working tree.
- Translations: verified independently (section 1).
- Compilation and analyzers: the reported results are not contradicted. The deployed packages contain the current source, which proves it compiled. The analyzer result (0 errors, 0 warnings, baseline informational diagnostics only) was not re-run (N7).

### 2.10 Repository integrity — **Verified**

| Item | Value |
| --- | --- |
| Branch and HEAD | `main` at `0e619d94ecba24dddf4f543b2b2465a5c0c49504` |
| Index SHA-256 | `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447`, identical to the value recorded in Phases 5.3.1 and 5.3.2 |
| Unstaged diff SHA-256 | `b299988c5c0bca21b074c9af0d9ba00340910c5cbb6c8a3405fd1a1b34a632dd` |
| Staged diff | Empty |
| Status entries at baseline | 66 |
| Hashed tracked and unignored untracked files at baseline | 103 |
| Tracked deletions present before this review | `docs/user-guide.md`, `docs/user-test-manual.md` |

The baseline and the pre-report snapshot were byte-identical. Existing uncommitted work, including the M01 changes, the codeunit renumbering and the untracked demo files, is preserved. Line endings in the corrected files are consistently CRLF. Git's LF→CRLF warnings come from the attribute settings, not from mixed content. The final check after writing the reports is in section 8.

### 2.11 Outstanding acceptance — see section 7

## 3. Corrections assessed

| # | Correction | Assessment |
| --- | --- | --- |
| C1 | Four confirmation sites use `StrSubstNo` with a default of No | Correct. Minimal, the scope is preserved, follows the BC29 Base Application pattern. |
| C2 | `EnsureItemCacheIdentity` together with clearing the identities in `ClearCache` | Correct. Fixes a real production defect: a renamed item's number reused within the TTL inherited the old item's demand. |
| C3 | Calculator `Initialize` clears the cache, plus two regressions | Correct and sufficient test coverage of C2. |
| C4 | Job Queue test uses `AutoCommit` with a fixture commit | Correct. Fixes only the test transaction. The no-write assertions now run. |

## 4. Changed-file ledger (this review)

| File | Read | Relevant finding |
| --- | --- | --- |
| `app/src/PageExtensions/GSOItemListExt.PageExt.al` | Actions and helpers | C1 ✓ |
| `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al` | Lines 185–240 | C1 ✓ |
| `app/src/Pages/GSOPlanningWorksheet.Page.al` | Lines 160–215 | C1 ✓ |
| `app/src/Codeunits/GSODemandStatistics.Codeunit.al` | Cache paths in full | C2 ✓, N1, N2, N4 |
| `app/src/Codeunits/GSOJobQueue.Codeunit.al` | Trigger in full | Unchanged in this phase, N3 |
| `app/src/Codeunits/GSORunAll.Codeunit.al` | Checkpoint helper | 2.7 ✓ |
| `test/src/GSOCalculatorTests.Codeunit.al` | Lines 1–80 and 140–260 | C3 ✓ |
| `test/src/GSOLifecycleTests.Codeunit.al` | Fixture helpers and the Job Queue cases | C4 ✓, N3 |
| `test/src/GSOPageTests.Codeunit.al` | Handlers and exact-text assertions | 2.1 ✓ |
| `app/Translations/*.xlf` (7) | Parsed completely | 2.2 ✓ |
| `app/.objidconfig` (untracked) | In full | N6 |

The other AL files were not read individually in this phase. They are unchanged since the Phase 4.5 review, which is shown by the package and source match and the baseline hashes.

## 5. Findings summary

| ID | Classification | Title |
| --- | --- | --- |
| — | Blocking | None |
| N1 | Non-blocking, pre-existing design | 5-minute TTL staleness for new postings and SKUs |
| N2 | Non-blocking, pre-existing | Lead-time cache checks only the work date, not the TTL |
| N3 | Non-blocking, test limitation | Job Queue no-write assertions detect only committed writes |
| N4 | Non-blocking, performance not measured | One extra Item read per cache access |
| N5 | Non-blocking, coverage gap | No test asserts that the renamed item (number B) recalculates correctly |
| N6 | Non-blocking, configuration | Untracked `app/.objidconfig` declares the retired shared ranges |
| N7 | Non-blocking, evidence limitation | Compile, analyzer and container state not re-run in this review |

## 6. Findings detail

**N1 — TTL staleness.** Evidence: `EnsureCacheValid`, `CacheTtlMs` = 300000 ms. Impact: a calculation in the same session within 5 minutes of a posting or SKU change may use the earlier statistics. This is documented design and predates M01. Recommendation: none for M01. Optionally have the posting subscribers or the worksheet refresh call `ClearCache`.

**N2 — Lead-time TTL.** Evidence: `ComputePurchaseLeadTime` checks `CacheWorkDate` only. Impact: low, because every calculator path calls `ComputeDemandStats` first, and that enforces the TTL. Recommendation: a later hardening could call `EnsureCacheValid`.

**N3 — Limits of the no-write assertion.** Evidence: `JobQueue_UnknownParameter_ErrorsAndWritesNothing`. The expected error rolls back every uncommitted write, so the assertions would catch a write only if a checkpoint `Commit` had run before the error. The real guarantee is that the `else` branch raises the error before anything is dispatched, and the code shows this. Acceptable. No change required.

**N4 — Read overhead.** Evidence: `EnsureItemCacheIdentity` runs `Item.Get` with `SetLoadFields("No.")` on every cached access, about 3–6 per item per Run All. Impact: these are cheap primary-key reads, but the cost has not been measured for large catalogues. Recommendation: include it in the Phase 5.4 performance measurement.

**N5 — Coverage of the renamed item.** The rename regression asserts the item that reuses the number but not the renamed item. By inspection, B is not in the cache and is recalculated from the ledger entries that follow the rename. Optional test.

**N6 — `.objidconfig`.** The untracked AL Object ID Ninja config lists `73032000-73032299` and `73569815-73569874`, while `app.json` declares only `73030575-73030604`, the one-block rule of 4 December 2026. It does not affect the build, but the tool could suggest IDs outside the app's range or in ranges assigned to other partners. Correct it before allocating any new ID. Not changed in this review.

**N7 — Evidence limitation.** Compile, analyzers and the live container were not independently re-run, because this review was read-only and the Docker engine was not reachable. The source-to-package match and the hash-verified results reduce the residual risk.

## 7. Outstanding acceptance requirements (Phase 5.4)

1. **Native client.** On the disposable BC29 web client, run all four actions in en-US and in at least one translated locale (for example el-GR or de-DE). Check the fully rendered count or item number, that No is the default (Enter and Esc must not approve), cancellation without writes, and Yes with the expected writes and logs, for one item and for several.
2. **Real Job Queue.** Run actual Job Queue Entries with the task scheduler enabled. Phase 5.3 ran with it disabled. Cover `ALL`, `ADVISOR` and an invalid parameter. Expect an Error status with the message, no writes, the retry behaviour, and telemetry only for valid runs.
3. **Concurrency and locking.** Run a bulk apply in one session while another user edits an in-scope item. Check `UpdLock` waits and timeouts, the 100-item checkpoint commits under contention, and the absence of deadlocks. Also check cache identity across sessions after a rename in the other session.
4. **Performance.** Run Run All and Advise on at least 1,000 items and on a larger catalogue. Record the elapsed time, SQL reads (including the N4 overhead), checkpoint frequency and memory of the session's cache dictionaries.
5. **Permissions.** Run the four actions as a user with only `GSO - USER`. The automated tests ran with `TestPermissions = Disabled` for the calculators.

## 8. Final integrity

The baseline snapshot was taken before any inspection. It was compared again before the reports were written (identical) and after both reports were created. Only these two new files may appear:

- `docs/audits/GMSOFT-Inventory-Planning-M01-Runtime-Corrections-Review-Claude-2026-12-06-144723.md`
- `docs/audits/GMSOFT-Inventory-Planning-M01-Runtime-Corrections-Review-Claude-2026-12-06-144723.pdf`

Nothing was committed, pushed, reset, stashed or reverted. No source, test, translation, configuration, container or package was modified. M02 was not started. The post-report result is recorded in the chat handoff for this review.
