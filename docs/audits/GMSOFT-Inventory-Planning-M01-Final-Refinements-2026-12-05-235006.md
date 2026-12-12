# GMSOFT Inventory Planning — Final M01 refinements

Phase 4.5 · Inventory Planning 2.0.0.0 · 2026-12-05 23:50:06 UTC

**CONDITIONAL PASS.** N-01, N-02 and N-04 are implemented. The production and test projects compiled against the pinned BC29 dependencies with zero errors and zero warnings. All six locale catalogues passed validation. The suite contains **271 compiled tests**. **Runtime tests executed: 0.** Isolated BC29 runtime validation and independent review remain open.

## Baseline and scope

The implementation uses the Phase 4.3 corrective delivery and Claude’s Phase 4.4 review. The reported N-03 issue is an environment prerequisite. The acceptance scope covers the three authorized findings and their regressions. [Corrective implementation](GMSOFT-Inventory-Planning-M01-Corrective-Implementation-2026-12-05-225714.md) · [Claude’s corrective review](GMSOFT-Inventory-Planning-M01-Corrective-Review-Claude-2026-12-05-232008.md)

## N-01 — Effective calculator update mode

Safety Stock, Reorder Point and EOQ combine the requested Apply value with their respective setup flag before rechecking Item eligibility. Policy Advisor uses Auto-Update Policy. Run All allows Item updates when Apply is requested and at least one of those four flags or Apply Maximum Inventory is enabled. Maximum Inventory can be the sole Item write and still uses the calculated EOQ and the reorder point the Item will keep.

Run All takes one setup snapshot for the bulk run and gives it to the downstream calculators. The same values govern locking, permitted Item changes, and logging throughout the batch. Calculate All on the Item List and the existing Job Queue dispatch inherit the effective mode through their bulk entry points. Each eligible Item still reaches all four calculators in Run All. For example, Reorder Point can use the computed Safety Stock even when saving Safety Stock is disabled.

| Effective operation | Item eligibility read | Explicit checkpoint |
| --- | --- | --- |
| Any Item update path enabled | `UpdLock` | Every 100 visited identities. This releases update locks even if a calculation skipped its write. |
| Item updates disabled and logging enabled | `ReadCommitted` | At a multiple of 100 visits when the current transaction has pending calculation-log rows. |
| Item updates and logging disabled | `ReadCommitted` | None. A fully skipped log-only span also has no checkpoint commit. |

Bulk paths visit the frozen SystemIds and recheck existence, Inventory type, Blocked and Exclude From Planning. Visited identities, including skipped and missing ones, determine checkpoint placement. Returned processed counts include only identities that reach a calculator. Worksheet preview continues to use `ReadCommitted` and Apply Selected continues to hold update locks in its existing single transaction. [Record instance isolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-read-isolation) · [GetBySystemId](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-getbysystemid-method) · [Database.Commit](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/database/database-commit-method)

## N-02 and N-04 — Interactive policy advice

The Item List freezes the eligible Item count and SystemIds before prompting. The Item Card names the Item number and retains the approved record’s SystemId. Both use the advisor instance that read the settings before confirmation. Both pass `false` to Confirm so **No** is the default, and a decline exits before the calculation or any Item or calculation-log write. [Dialog.Confirm](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-confirm-method)

| Auto-Update Policy | Log History | Confirmation describes | Item List completion |
| --- | --- | --- | --- |
| On | On | Apply the recommended policies and log the recommendations | Reports the advised count and policy updates made, and points to the calculation log. |
| On | Off | Apply the recommended policies | Reports the advised count and policy updates made. |
| Off | On | Log recommendations | Reports the advised count and points to the calculation log. |
| Off | Off | Calculate recommendations in read-only mode | Reports the count advised in read-only mode. |

The Item List displays an unavailable or ineligible result if all approved Items fail rechecks. Apply-mode completion counts successful policy writes, so an Item with insufficient demand can count as advised without inflating the update count. The Item Card always asks before advice, rechecks the approved SystemId under the effective isolation level and skips a missing or ineligible Item. A replacement under the same Item number cannot take its place. Successful single-Item advice still displays the recommendation, demand pattern and reason. Public batch methods and scheduled jobs follow their unattended entry points.

## Changed files and procedures

| File | Phase 4.5 changes |
| --- | --- |
| `app/src/Codeunits/GSOSafetyStock.Codeunit.al` | `CalculateBulk` derives the effective Apply mode and tracks pending log rows. `UseSetup` accepts the Run All snapshot. |
| `app/src/Codeunits/GSOReorderPoint.Codeunit.al` | `CalculateBulk` and `UseSetup` implement the same behavior for Reorder Point. |
| `app/src/Codeunits/GSOEOQ.Codeunit.al` | `CalculateBulk` and `UseSetup` implement the same behavior for EOQ. |
| `app/src/Codeunits/GSORunAll.Codeunit.al` | `RunBulkForItems`, `CanUpdateItem`, `RunItem` and `CommitBulkCheckpoint` govern effective Item updates, the shared setup and checkpoints. `RunForItem` selects the existing single-Item setup path. |
| `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al` | `GetWriteSettings`, `AdviseItemInteractively`, `AdviseBulk`, `AdviseBulkForItems`, the internal `AdviseItem` implementation and `UseSetup` handle approved settings, single-Item eligibility and actual policy update counts. |
| `app/src/PageExtensions/GSOItemListExt.PageExt.al` | `GSOAdviseBulk.OnAction` and `ShowAdviceResult` show the mode-specific confirmation and result. |
| `app/src/PageExtensions/GSOItemCardExt.PageExt.al` | `GSOAdvisePolicy.OnAction` delegates the confirmation and frozen-identity execution before refreshing the card and displaying the recommendation. |
| `app/Translations/Inventory Planning.*.xlf` | Added eleven compiler-issued units to the source catalogue and each of the six locales. |
| `test/src/GSOPageTests.Codeunit.al` | Added Item List mode, completion and mixed-setup tests and Item Card action-workflow tests. Strengthened existing approval and result assertions. |
| `test/src/GSORunAllTests.Codeunit.al` | Added effective Apply, log-only, independent Maximum Inventory and checkpoint tests. |
| `test/src/GSOLifecycleTests.Codeunit.al` | Added unattended ADVISOR log-only and ALL mixed-settings tests. |

## Regression test changes

| Test group | Compiled coverage |
| --- | --- |
| Bulk calculator modes | All five bulk entry points with requested Apply and update flags disabled. Logging-off runs visit a full 100-Item batch under AutoRollback, compare Item row versions and log counts, and would fail on an explicit commit. Logging-on runs assert the expected log counts and no applied entries. The existing Apply-false fixture retains its assertions. |
| Calculate All and checkpoints | Item List Calculate All applies Reorder Point using calculated Safety Stock while Safety Stock and EOQ writes are disabled. A separate Run All fixture makes Maximum Inventory the sole write. Tests cover log-only checkpoint execution, a fully skipped log-only span with no commit, and the existing skipped hundredth identity fixture. |
| Item List policy advice | Exact prompt and completion text for apply with logs, apply without logs, log-only and read-only. The tests verify actual policy-write counts, zero writes on decline, frozen setup during confirmation, a fully ineligible approved scope, and rechecks after deletion, replacement, type change and exclusion. |
| Item Card policy advice | Approval with apply and logs, approval with logging only, read-only approval, decline with unchanged Item row version and company log count, replacement under the same Item number, and an Item blocked during confirmation. The tests call the workflow invoked by the action through the existing Item Card fixture approach. Native UI verification remains pending because the baseline fixture documents a client-dependent Item Picture FactBox when opening the Card as a TestPage. |
| Job Queue | ADVISOR logs a recommendation when Auto-Update Policy is off. ALL applies an enabled calculator with logging off. Existing parameter and dispatch coverage remains in the suite. |
| Company boundary | `Bulk_ChangeCompanyScopeIsEmpty` retains its original test body and assertions. Its runtime fixture requires a second accessible company. |

The static count is **271** across 11 test codeunits and one fixture library, up **16** from 255. Page Tests rose from 31 to 40, Run All Tests from 37 to 42, and Lifecycle Tests from 20 to 22. The test build compiled all 12 AL source files. The AutoRollback and CommitBehavior assertions will exercise explicit commit calls when run. [TransactionModel](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-transactionmodel-attribute) · [CommitBehavior](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-commitbehavior-attribute) · [ConfirmHandler](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-confirmhandler-attribute)

## Translations

The generated catalogue has **320 units**. The repository `xlf-check.pl` reported **320 units, zero missing and zero broken** in each of de-DE, el-GR, en-GB, es-ES, fr-FR and it-IT. XML checks verified unique IDs, exact compiler source parity, translated targets and positional placeholder parity. All 309 previous units retain their IDs and content, including the prior Item List confirmation, log-only completion and Item Card recommendation strings. The new targets follow each catalogue’s existing terminology.

## Compilation and analyzers

AL compiler **18.1.43.24897** built isolated copies of both projects. SHA-256 matched 74 copied inputs to the verified worktree, including all 40 AL files and the cached AppSourceCop baseline. The production package from this build was the dependency used by the test build.

| Project | Compiler and analyzer result | Analyzers |
| --- | --- | --- |
| Inventory Planning | Exit 0 · 0 errors · 0 warnings · 9 baseline infos | CodeCop, UICop, AppSourceCop with the repository ruleset and cached 1.29.1.0 baseline, ALCops LinterCop |
| Inventory Planning Tests | Exit 0 · 0 errors · 0 warnings · 1 baseline info | CodeCop, UICop, ALCops LinterCop |

Production reports six `LC0098` and three `LC0099` messages with the same text and locations as Phase 4.3. The test `LC0088` message has the same text and column, with its line shifted by the new Lifecycle tests.

Pinned production symbols were Application and Business Foundation **29.0.54011.55407**, Base Application **29.0.54011.56136**, System Application **29.0.54011.55588**, and System **29.0.55857.0**. The test symbols were Any, Application Test Library, Library Assert, Business Foundation Test Libraries, and Library Variable Storage at **29.0.54011.55407**, and the previously pinned Permissions Mock **29.1.57326.58275**. All package hashes matched the Phase 4.3 symbol manifest.

| Validated package | SHA-256 |
| --- | --- |
| Inventory Planning 2.0.0.0 | `83165932876462619e23cad75a43d7ea7837802f44f39fe923b68bb88f713a27` |
| Inventory Planning Tests 2.0.0.0 | `81a221160098f29c1d87cda2b97d8f49e496984f555ebcd2a720cc12984b7fe3` |

Microsoft Learn provided the AL transaction, isolation, confirmation and testing semantics. BC Code Intelligence verified the workspace and ran a read-only pattern analysis of Run All, Policy Advisor and both page extensions. GitHub MCP confirmed the pinned commit. [Pinned GitHub commit](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/0e619d94ecba24dddf4f543b2b2465a5c0c49504)

## Repository integrity

Verified the canonical local workspace `C:/GMSOFT/OneDrive - Gmsoft/GMSOFT-ISV/10-AppSource-Live/Free/Inventory Planning/source`. The pre-edit capture at **2026-12-05T23:30:44.9606602Z** matched Claude’s final review snapshot on all **95 file fingerprints**, all **38 default porcelain status lines**, and both binary diffs. The wider capture recorded **172 files**, including ignored workspace files covered by the prior delivery. The Phase 4.3 delivery’s 170 captured files matched byte for byte, with the two additional paths being the Claude review Markdown and PDF.

| Git measure | Phase 4.5 baseline | Pre-report implementation |
| --- | --- | --- |
| Branch and HEAD | `main` · `0e619d94ecba24dddf4f543b2b2465a5c0c49504` | Same |
| Raw index SHA-256 | `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447` | Same |
| Index entries SHA-256 | `9ae78f571aef4cb3ddd2ebf5b8912905e0b5c85f5f2f378ecb3cb71d528486f7` | Same |
| Staged binary diff SHA-256 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (0 bytes) | Same |
| Unstaged binary diff SHA-256 | `146920509cd4cec6b5eab656da250acdbc9bd9fb9df575671f99b1d8c6bef075` (204,015 bytes) | `0a4bf2e61757b867a1ea08d11b92fb3cf625cef5aa8ecb6b887c96dcd1321543` (307,429 bytes) |
| Porcelain v2 status SHA-256, including every untracked file | `e4c8d243dfc5da1ecc965073ba0895180095b3a1d8538aa4919e6760a843e39b` | `88e99515c465cc5d5c47c9f328994e54a3a73fb929f2f26394bd9d48fe7f311c` |

The implementation changed the **17 scoped existing files** listed above. The other **155 existing files** match their baseline hashes, including the earlier audit reports, application manifests and package caches. The two pre-existing tracked deletions remain recorded. Production public procedure signatures, object IDs, worksheet procedures and the read-only auditor skill fingerprint matched baseline. `git diff --check` passed. The final delivery adds this report as the sole new workspace file. Captures, diagnostic logs, translation validation and compiled packages are under `%TEMP%\gms-inventory-m01-phase45-20261205-233033`. Git state and deployment remained outside the implementation actions.

## Outstanding runtime requirements

1. Use an explicitly authorized isolated BC29 environment with the validated packages and a test runner using function isolation. Provide a second company accessible to the runner for `Bulk_ChangeCompanyScopeIsEmpty`, and use English for the exact message assertions. Record pass, fail and skip results for all 271 tests. [TestIsolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property)
2. Verify the native Item List and Item Card in the four setup combinations. Check default No in the real client, decline with unchanged Item row versions and log counts, and approve after an Item becomes ineligible. Exercise Item List cursor, marked rows, select all and filtered views. For the Card, check that the original recommendation still displays and see that a replacement Item at the same number is skipped.
3. Use two sessions in the isolated environment to observe lock compatibility, durable 100-visit checkpoints and lock release. Compare all update flags disabled with mixed enabled flags and the Maximum Inventory-only case. Include logging on and off and a skipped hundredth identity. Use representative 1,000- and 10,000-Item batches for timing.
4. Verify the five scheduled calculation types in the Job Queue, including the advisor with Auto-Update Policy and Log History toggled. Capture unattended run behavior, counts and write effects. Submit the implementation and this evidence for independent review.

## Acceptance checklist

- [x] Canonical repository, Claude baseline and pre-existing changes reconciled.
- [x] Effective setup flags drive bulk Item locking. Frozen identities, rechecks and visited checkpoints are preserved.
- [x] Item List advisor confirms and reports the approved write mode. The Item Card confirms before execution with the same default and terminology.
- [x] Regression coverage added and compiled. Company-boundary coverage retained.
- [x] All six locale catalogues validated. Existing translation IDs and placeholders preserved.
- [x] Pinned BC29 production and test builds and applicable analyzers completed.
- [x] Repository integrity verified for the scoped implementation and new report.
- [ ] Runtime tests and native-client checks in an explicitly authorized isolated BC29 environment.
- [ ] Independent review of Phase 4.5.

**Verdict — CONDITIONAL PASS.** The implementation, static verification and compilation are complete. Runtime acceptance and independent review are pending.
