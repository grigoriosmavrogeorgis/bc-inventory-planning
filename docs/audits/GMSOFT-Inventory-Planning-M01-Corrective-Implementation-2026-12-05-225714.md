# GMSOFT Inventory Planning — M01 corrective implementation

Phase 4.3 · Inventory Planning 2.0.0.0 · 2026-12-05 22:57:14 UTC

**CONDITIONAL PASS.** RC-1 and RC-2 are implemented, and the authorized RC-4 fixtures compile. Both projects build against the pinned BC29 dependencies with zero errors, zero warnings, and the same informational diagnostics as M01. **255 tests** are compiled and **0 runtime tests** were executed. Runtime acceptance and independent Claude review are pending.

## Root causes and corrections

**RC-1 — Item locking and checkpoints.** The M01 bulk loops requested an Item update lock unconditionally and advanced the commit counter only for items dispatched to a calculator. Read-only Item runs therefore held update locks, and an ineligible item at a checkpoint could extend the transaction. All five loops now pass `Apply` to `GetEligibleBulkItem`. An Item-writing run rechecks eligibility with `UpdLock`. A log-only run or calculation without Item writes rechecks with `ReadCommitted`. The public advisor batch derives its effective `Apply` from both the caller request and the Auto-Update Policy setting, including when the Job Queue invokes it. [Microsoft Learn record isolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-read-isolation)

Execution still iterates the frozen Item `SystemId` list and rechecks existence, Inventory type, Blocked, and Exclude From Planning. Bulk calculations use the resolved Item record for log-only work, so a second lookup by Item No. cannot substitute a replacement record. Run All refreshes the Item after potential writes where the next calculator needs the saved fields. The existing filters, marks, current-company boundary, and public return counts are preserved. [Microsoft Learn GetBySystemId](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-getbysystemid-method)

| Path | Item recheck | Explicit checkpoint |
| --- | --- | --- |
| Five bulk loops with effective `Apply = true` | `UpdLock` | After every 100 visited identities, including skipped or missing identities. |
| Five bulk loops with `Apply = false` and calculation logging enabled | `ReadCommitted` | After every 100 visited identities. These calls can insert log rows under the existing Log History setting. |
| Five bulk loops with `Apply = false` and calculation logging disabled | `ReadCommitted` | None. |
| Worksheet preview | `ReadCommitted` | None. |
| Worksheet Apply Selected | `UpdLock` | The worksheet continues in one transaction. Worksheet checkpoint design remains deferred to M10. |

`Visited` drives progress and checkpoint placement. The processed count increments only when an eligible record reaches its calculator. At ordinal 100, the checkpoint is evaluated even if that identity is skipped. [Microsoft Learn Database.Commit](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/database/database-commit-method)

**RC-2 — Interactive Advise Policy approval.** M01 asked for approval only when Auto-Update Policy was enabled, so the log-only Item List action could insert records without consent. For every nonempty eligible Item List scope, including one eligible Item, the action now asks a mode-specific question with the frozen count and defaults to **No**. The apply question explicitly authorizes applying reordering policies. The log-only question explicitly authorizes logging recommendations. On acceptance, the action passes the same frozen list and captured mode to execution. Declining exits before calculator dispatch and produces zero Item changes and zero calculation-log entries. The empty-scope message covers zero eligible Items, and the public batch methods and Job Queue continue to run unattended. The action still uses the existing setup read, which initializes the setup row if it is absent. [Microsoft Learn Dialog.Confirm](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-confirm-method)

## Changed files and procedures

| File | Correction |
| --- | --- |
| `app/src/Codeunits/GSORunAll.Codeunit.al` | `RunBulkForItems` uses the checked record, Apply isolation, and visited checkpoint. `RunForItem` delegates to `RunItem` for record-based calculation. |
| `app/src/Codeunits/GSOSafetyStock.Codeunit.al` | `CalculateBulk` uses Apply isolation and visited checkpoints. `RunCalc` and `CalculateItem` share the per-item calculation. |
| `app/src/Codeunits/GSOReorderPoint.Codeunit.al` | `CalculateBulk`, `RunCalc`, and `CalculateItem` use the same pattern for reorder point. |
| `app/src/Codeunits/GSOEOQ.Codeunit.al` | `CalculateBulk` uses Apply isolation and visited checkpoints. |
| `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al` | `AdviseBulk` derives the effective apply mode. `AdviseBulkForItems` uses that mode for locking and visited checkpoints. `RunAdvice` and `AdviseItem` share the advice logic. |
| `app/src/PageExtensions/GSOItemListExt.PageExt.al` | `GSOAdviseBulk.OnAction` chooses the confirmation text and executes the approved list. |
| `app/Translations/Inventory Planning.*.xlf` | Added `ConfirmLogOnlyQst` to the compiler catalogue and six maintained locale files. |
| `test/src/GSOPageTests.Codeunit.al` | Updated log-only, eligibility-change, and checkpoint coverage. Added `ChangeAdviceScopeConfirmHandler`. |
| `test/src/GSORunAllTests.Codeunit.al` | Added cross-company, non-writing, checkpoint, and duplicate-proposal coverage. |

## Translation verification

The generated source catalogue and each locale contain **309 units**. The repository `xlf-check.pl` reported zero missing and zero broken targets in each locale. XML checks confirmed unique IDs, exact source-string parity with the generated catalogue, and translated targets. The new prompt preserves `%1` in all six locales. Each XLIFF matches its baseline byte for byte after removal of the one new unit.

| Locale | Log-only confirmation |
| --- | --- |
| de-DE | Empfehlungen zum Wiederbeschaffungsverfahren für %1 geeignete Artikel protokollieren? |
| el-GR | Να καταγραφούν οι προτάσεις πολιτικής αναπαραγγελίας για %1 επιλέξιμα είδη; |
| en-GB | Log reordering policy recommendations for %1 eligible item(s)? |
| es-ES | ¿Registrar las recomendaciones sobre métodos de reaprovisionamiento para %1 productos aptos? |
| fr-FR | Consigner les méthodes de réapprovisionnement recommandées pour %1 articles éligibles ? |
| it-IT | Registrare i metodi di riordino consigliati per %1 articoli idonei? |

## Regression tests

| Fixture | Compiled assertions |
| --- | --- |
| `ItemList_AdvisePolicy_LogOnlyConfirmed` | Approves a one-Item count. Confirms one Policy Advice entry, the expected Fixed Reorder Qty. recommendation, result OK, `Applied = false`, and the same Item policy and row version. |
| `ItemList_AdvisePolicy_LogOnlyDeclined` | Declines a one-Item count and asserts the Item row version and company log count are preserved. These two tests replace `ItemList_AdvisePolicy_LogOnlyDoesNotConfirm`. |
| `ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems` | Changes eligibility in the confirmation handler. Deletes one approved Item and reuses its number, changes another to Service, and excludes a third. Asserts only the still-eligible approved Item writes and logs. Checks row versions for the replacement, Service, excluded, and out-of-scope Items. |
| `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` | Freezes 101 eligible IDs, blocks the 100th identity in the ordered fixture, and unblocks an identity outside the frozen list. Checks 100 processed and an applied reorder-point log for the tail Item. It checks membership of every new log entry and does not assume how many entries each calculator writes. |
| `RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity` | Uses a commit-prohibited test scope. The requested assertions distinguish a 99-visit batch from the explicit checkpoint triggered on the 100th visit, where the identity has become ineligible. |
| `Bulk_ChangeCompanyScopeIsEmpty` | Supplies a filter bound to a second company with a matching Item No. It checks empty results from all five bulk paths and worksheet preview, preserved company binding, and zero Item or log effects in both companies. |
| `Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit` | Runs all five public bulk paths with 100 eligible Items, logging off, and `Apply = false`. Under `AutoRollback`, an explicit commit fails the test. Asserts full processed counts, unchanged Item row versions, and zero new log rows. |
| `ApplySelected_DuplicateIdentitiesCountAndApplyOnce` | A historical Item-number row with a SystemId and a number-only row resolve to the same Item. Asserts one apply and one Policy Advice log entry. |

The `[Test]` count rose from **249 to 255** across 11 test codeunits, plus one fixture library. Page Tests increased from 29 to 31 and Run All Tests from 33 to 37. Seven procedures were added, and the superseded log-only procedure was removed. The existing checkpoint test was updated in place.

## Compilation and analyzers

AL compiler **18.1.43.24897** built isolated copies of production and tests. SHA-256 checks matched all 28 production and 12 test AL inputs to the worktree. The test package used the production package from the same validated build.

| Project | Compiler result | Analyzers |
| --- | --- | --- |
| Inventory Planning | Exit 0 · 0 errors · 0 warnings · 9 baseline infos | CodeCop, UICop, AppSourceCop with the repository rule set and cached 1.29.1.0 baseline, ALCops LinterCop |
| Inventory Planning Tests | Exit 0 · 0 errors · 0 warnings · 1 baseline info | CodeCop, UICop, ALCops LinterCop |

The structured diagnostic comparison matched the M01 build, including rule, severity, message, and source location. Production reported six `LC0098` and three `LC0099` messages. Tests reported one `LC0088` message.

Production symbols were Application and Business Foundation **29.0.54011.55407**, Base Application **29.0.54011.56136**, System Application **29.0.54011.55588**, and System **29.0.55857.0**. Test symbols were Any, Application Test Library, Library Assert, Business Foundation Test Libraries, and Library Variable Storage at **29.0.54011.55407**, plus the previously pinned **Permissions Mock 29.1.57326.58275**. Package fingerprints were checked against the existing local cache.

| Validated package | SHA-256 |
| --- | --- |
| Inventory Planning 2.0.0.0 | `90e8c1bbad5029b91b71a5ae2a0062e1116685b6e6179136fabaa0b091971c56` |
| Inventory Planning Tests 2.0.0.0 | `d682ede011e5b4a72cc9c9460b7ee5ba4b3452da22b93e3ff004142d1a5cc787` |

Microsoft Learn supplied the isolation, transaction, confirmation, identity, and test-runner references. BC Code Intelligence verified the canonical workspace and returned read-only specialist and topic results. GitHub MCP confirmed the pinned commit. Source and package validation used the local workspace and cache. [Pinned GitHub commit](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/0e619d94ecba24dddf4f543b2b2465a5c0c49504)

## Remaining runtime validation

1. In an explicitly authorized isolated BC29 environment, use the validated packages and a test runner with function isolation. Provide an accessible second test company for the ChangeCompany fixture. Execute all 255 tests and record pass, fail, and skip results. [Microsoft Learn TransactionModel](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-transactionmodel-attribute) · [Microsoft Learn TestIsolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property)
2. Use the native Item List to verify the eligible count, default No, approve and decline in both modes, and scope with a single cursor, marked selections, select all, and a filtered search. Reconcile Item row versions and calculation logs with the approved identities.
3. Observe actual checkpoint timing and lock release in a disposable company with a second session. Check that log-only advice allows concurrent Item updates, that Apply protects the current Item through its calculation transaction, and that items made ineligible ahead of execution are skipped. The commit-prohibited test probes the explicit call. Durable commit timing, concurrent blocking, and representative 1,000- and 10,000-item workload measurements require the isolated environment. [Microsoft Learn CommitBehavior](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-commitbehavior-attribute)
4. Verify unattended Job Queue execution in both advisor configurations and complete the independent Claude review of this corrective revision.

## Repository integrity

Verified workspace `C:/GMSOFT/OneDrive - Gmsoft/GMSOFT-ISV/10-AppSource-Live/Free/Inventory Planning/source`. The initial capture at **2026-12-05T22:17:07.684Z** matched the M01 delivery for HEAD, raw index and entries, staged and unstaged diffs, and all 167 files in the saved delivery snapshot. The two added files were the expected Claude review Markdown and PDF. The 45 pre-M01 AL hashes reconcile with both the master and Phase 3 ledgers. [Master audit](GMSOFT-Inventory-Planning-Master-Audit-2026-12-05.md) · [Phase 3 verification](Inventory-Planning-Product-Audit-Codex-Phase3-Verification-2026-12-05-205939.md) · [M01 implementation](GMSOFT-Inventory-Planning-M01-Implementation-2026-12-05-214145.md) · [Independent review](GMSOFT-Inventory-Planning-M01-Independent-Review-Claude-2026-12-05-215501.md)

| Git measure | Phase 4.3 baseline | Verified corrective delivery |
| --- | --- | --- |
| Branch and HEAD | `main` · `0e619d94ecba24dddf4f543b2b2465a5c0c49504` | Same |
| Raw index SHA-256 | `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447` | Same |
| Index entries SHA-256 | `9ae78f571aef4cb3ddd2ebf5b8912905e0b5c85f5f2f378ecb3cb71d528486f7` | Same |
| Staged binary diff SHA-256 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (0 bytes) | Same |
| Unstaged binary diff SHA-256 | `989d331bffb67de8c20051202183797621882567180be78312928221efd3184e` (174,799 bytes) | `146920509cd4cec6b5eab656da250acdbc9bd9fb9df575671f99b1d8c6bef075` (204,015 bytes) |
| Porcelain v2 status SHA-256 before report | `e9d0857ac2272d262eb866d5f0f7a65a219afeaee661b7def0941d80845a338b` | Same before report. Final status adds this Markdown report. |

The worktree comparison accounts for **15 changed existing files**, **154 byte-identical baseline files**, and **one new report**. Both pre-existing tracked deletions, every existing audit, package caches, app manifests, object declarations, and public production procedure signatures were verified. `git diff --check` passed. The raw Git captures, per-file fingerprints, corrective diff, logs, and packages are recorded under `%TEMP%\gms-inventory-m01-rc-CLXNmF`. The auditor skill was used for verification guidance.

## Acceptance checklist

- [x] Reconciled workspace, Git baseline, and pre-existing changes with the M01 and Claude evidence.
- [x] Passed Apply to all five bulk rechecks and retained worksheet Apply Selected update locking.
- [x] Counted skipped identities at 100 visits, preserved processed counts, and kept non-writing bulk paths free of explicit commits.
- [x] Required default-No interactive consent for each nonempty frozen Advise Policy scope in both modes.
- [x] Compiled regressions for approval, decline, eligibility changes, company isolation, duplicate identities, non-writing runs, and checkpoint scope.
- [x] Verified six locale files, pinned BC29 builds, baseline analyzer parity, and final repository integrity.
- [ ] Execute runtime validation in an explicitly authorized isolated BC29 environment.
- [ ] Complete independent Claude review.

**Phase 4.3 verdict — CONDITIONAL PASS.** The corrective change set is ready for independent review.
