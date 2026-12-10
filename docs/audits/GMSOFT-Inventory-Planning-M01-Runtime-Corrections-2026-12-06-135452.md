# GMSOFT Inventory Planning M01 runtime corrections

**Phase 5.3.2 · Inventory Planning 2.0.0.0 · 6 December 2026, 13:54:52 UTC**

**Verdict — CONDITIONAL PASS.** All 19 original failures passed their focused rerun first. The updated suite then passed all 273 compiled procedures, including two new Safety Stock regressions. Native client verification and independent Claude review remain open. [Phase 5.3.1 investigation](GMSOFT-Inventory-Planning-M01-Runtime-Failure-Investigation-2026-12-06-131355.md)

| Run | Discovered or selected | Executed | Passed | Failed | Skipped | Not executed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Phase 5.3 original baseline | 271 | 271 | 252 | 19 | 0 | 0 |
| Phase 5.3.2 focused rerun | 19 | 19 | 19 | 0 | 0 | 0 |
| Phase 5.3.2 complete suite | 273 | 273 | 273 | 0 | 0 | 0 |

## Root-cause verification and corrections

### Confirmation text

The original BC29 run supplied literal `%1` to the AL test handlers at four calls. A `ConfirmHandler` substitutes for the UI and receives a question and reply variable. The revised call sites use `StrSubstNo` on the original translated label and then pass the complete question to `Confirm` with `false` as the default reply. The Item List uses the same captured eligible counts, Item Card uses the same approved item number, and the worksheet uses the same eligible selection count. The confirmation and post-approval checks stay in their original positions. This follows the cached BC29 Base Application pattern at `eServices/EDocument/IncomingDocument.Table.al:1012`. [Dialog.Confirm](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-confirm-method) · [ConfirmHandler](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-confirmhandler-attribute) · [Text.StrSubstNo](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/text/text-strsubstno-method)

All 17 page procedures passed the original exact-text comparisons. Their original result-message, filter, frozen-scope, replacement, blocked-item, decline and write-effect assertions were retained. The assembled question was verified at the BC29 automation boundary. Native client rendering still needs its own smoke check.

### Safety Stock cache and item identity

The original no-history case followed a 90-day demand calculation for an item with 30 selling days of 10 units each. Those values give a sample variance of `2000/89`, which yields 21 after rounding at 95% service and seven days of lead time. The cached BC29 test library allocates items through the transactional Normal `GLOBAL` number series, whose `Last No. Used` row rolls back with the test. The same-session `SingleInstance` codeunit keeps cached values in memory and originally keyed them only by item number. The Calculator tests now clear the demand cache at the start of each method. [SingleInstance](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-singleinstance-property) · [TestIsolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property)

Production can reach the same identity collision without test rollback. Renaming an item frees its former number, and an insert can associate that number with a different immutable `SystemId`. The cached GB Base Application's `Inventory/Item/Item.Table.al:2653` implements the Item rename and `Inventory/Ledger/ItemLedgerEntry.Table.al:44–49` binds ledger entries to Item. The new committed-rename regression exercised number reuse in the disposable BC29 environment. The original run did not log an internal cache hit for the two Calculator methods. The new regressions verify the same-number, different-ID condition directly. [SystemId](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-system-fields#systemid-field)

`GSO Demand Statistics` now resolves the current Item `SystemId` before using a number-keyed cached value. On an identity change it clears the cached demand, trend, purchase lead-time and SKU values together. The existing cache expiry, work-date, window and consumption checks still apply. The identity lookup uses a partial Item record and the existing calculation signatures and ledger filters are preserved. The two new cases first obtain 21 from the original item, then verify the replacement has no ledger rows, returns zero and `Insufficient Demand Data`, and retains its safety stock field. One case rolls back the original item and its number allocation. The other commits, renames, and deliberately reuses the former number. Both passed. This covers same-company, same-session reuse. Cross-session and performance behavior were outside this run.

### Job Queue fixture rollback

The original case reached `Item.Get` after `Assert.ExpectedError` accepted the invalid `EOQQ` diagnostic. The application raises that error before any calculation or telemetry dispatch. The fixture's uncommitted writes rolled back with the expected AL error. The test now uses `TransactionModel::AutoCommit` and commits the fixture before `asserterror`. It asserts that the reloaded item has the original `SystemId` and retains all three zero planning-field assertions and the zero-log assertion. The Function runner rolls back the explicitly committed fixture at method end. The production Job Queue code has zero changes. [TransactionModel](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-transactionmodel-attribute) · [Function rollback](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property)

## Changed files and procedures

| File and location | Changed behavior |
| --- | --- |
| [GSOItemListExt.PageExt.al](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L55) | Calculate All and Advise Reordering Policy supply formatted eligibility counts at lines 55 and 123. |
| [GSOPolicyAdvisor.Codeunit.al](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `AdviseItemInteractively` supplies the formatted Item Card question. |
| [GSOPlanningWorksheet.Page.al](../../app/src/Pages/GSOPlanningWorksheet.Page.al#L178) | Apply Selected supplies the formatted eligible selection count. |
| [GSODemandStatistics.Codeunit.al](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al#L493) | `EnsureItemCacheIdentity` protects `ComputeDemandStats`, `ComputePurchaseLeadTime` and `GetSKUCount`. `ClearCache` clears the recorded identities. |
| [GSOCalculatorTests.Codeunit.al](../../test/src/GSOCalculatorTests.Codeunit.al#L168) | `Initialize` resets the cache. Two tests cover reused numbers after rollback and rename. They share fixture and exact no-history assertions. |
| [GSOLifecycleTests.Codeunit.al](../../test/src/GSOLifecycleTests.Codeunit.al#L201) | `JobQueue_UnknownParameter_ErrorsAndWritesNothing` commits its fixture and verifies the same row after the expected error. |

## Build, analyzers and translation validation

AL compiler **18.1.43.24897** built isolated copies of the 28 application and 12 test AL files. The test build used the new application package as its dependency. The Microsoft symbol fingerprints and the AppSourceCop 1.29.1.0 baseline matched the reviewed Phase 4.5 pins. Production symbols were Application and Business Foundation **29.0.54011.55407**, Base Application **29.0.54011.56136**, System Application **29.0.54011.55588** and System **29.0.55857.0**. The pinned Microsoft test libraries were **29.0.54011.55407** with Permissions Mock **29.1.57326.58275**. [Phase 4.5 symbol and analyzer baseline](GMSOFT-Inventory-Planning-M01-Final-Refinements-2026-12-05-235006.md#compilation-and-analyzers)

| Project | Configured analyzers | Final diagnostics |
| --- | --- | --- |
| Inventory Planning | CodeCop, UICop, AppSourceCop with repository ruleset and pinned baseline, ALCops Common and LinterCop | Exit 0, 0 errors, 0 warnings, 9 baseline informational diagnostics |
| Inventory Planning Tests | CodeCop, UICop, ALCops Common and LinterCop | Exit 0, 0 errors, 0 warnings, 1 baseline informational diagnostic |

BC Code Intelligence inspected the six changed files and reported seven low-severity pattern observations and zero medium, high or critical findings. Cached BC29 sources and Microsoft Learn supplied the confirmation, item identity and transaction evidence above. The final build added no new analyzer diagnostics.

All six target catalogues **de-DE, el-GR, en-GB, es-ES, fr-FR and it-IT** passed the repository `xlf-check.pl` and an independent XML comparison. Each contains 320 unique units, 46 with positional placeholders, with zero missing, broken or untranslated units. The generated English source IDs and strings match the previous catalogue. All six target files and the repository source catalogue are byte-identical to their starting versions.

## Installed packages and runtime identity

Deployment targeted only `gso-m01-bc29` (Docker ID `92ffd31621955cd309c41fdadd46d8c6b8a98a22df280681bd7778a121a61459`), a local Hyper-V container with **8 GiB** configured RAM, Business Central **29.1.57326.58275 GB**, platform **29.0.58113.0**, and local SQL Express. The previous two tenant packages were replaced in dependency order with data retained. The application schema synced with mode Add. Signature verification bypass applied only to publishing the two local development binaries in this tenant. Toolkit apps and the temporary runner were retained.

| Binary | Installed package ID | SHA-256 |
| --- | --- | --- |
| Inventory Planning 2.0.0.0 | `c73ae33b-9e23-48a4-9f5a-c10fca4fce8e` | `893B30869BBB7D3B6F561B3122726733FFA3252F620201D587C714E267D92924` |
| Inventory Planning Tests 2.0.0.0 | `84626f6a-5211-44c3-bb04-ae3684edffb3` | `A3F569139F361B8E12F0AAB6B3C6AFC7179FF653BE1FF6A487B8C198DE06748C` |
| GSO M01 Function Runner 1.0.0.0 | `6f976161-babe-41f4-bf1d-2665c427ce46` | `A5AD19F8DA7B64C09E04E3C9684795D911949A55AB3DBB962C4B308F05A457E0` |

The host build output, staged files and guest-visible files had matching SHA-256 digests. Tenant-scoped installation and sync matched the verified application and test package IDs before testing and in the final inspection. Microsoft Command Line Test Tool page 130455 used BcContainerHelper 6.1.20, runner **50199** with `TestIsolation = Function`, tenant `default`, company **CRONUS UK Ltd.**, and culture `en-US`. **My Company** was present throughout. `Bulk_ChangeCompanyScopeIsEmpty` passed in **0.363 s**.

## Automated regression evidence

The focus run explicitly selected the 19 original failures by codeunit and method. Its elapsed harness time was **398.073 s** (23.590 s summed individual methods). The full run took **150.925 s** (120.230 s summed individual methods). Harness time includes prechecks, runner dispatch and sampling cleanup. xUnit and JUnit agreed on the exact selected method keys, outcomes and durations. In the complete run all 271 original keys and both new methods matched the 273 AL test procedures and symbol records, with zero duplicate, extra or missing rows. The runner returned success in both stages.

### Focused rerun in execution order

| Codeunit | Procedure | Result | Seconds |
| ---: | --- | --- | ---: |
| 50201 | `SafetyStock_InsufficientHistory_SkipsWithResultCode` | Pass | 1.194 |
| 50209 | `JobQueue_UnknownParameter_ErrorsAndWritesNothing` | Pass | 0.636 |
| 50210 | `ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation` | Pass | 0.320 |
| 50210 | `ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite` | Pass | 0.247 |
| 50210 | `ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation` | Pass | 0.660 |
| 50210 | `ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation` | Pass | 0.243 |
| 50210 | `ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber` | Pass | 0.383 |
| 50210 | `ItemList_CalculateAll_UsesListFilter` | Pass | 2.476 |
| 50210 | `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` | Pass | 4.780 |
| 50210 | `ItemList_CalculateAll_Declined_WritesNothing` | Pass | 1.100 |
| 50210 | `ItemList_AdvisePolicy_UsesListFilter` | Pass | 1.410 |
| 50210 | `ItemList_AdvisePolicy_AutoUpdateDeclined` | Pass | 2.250 |
| 50210 | `ItemList_AdvisePolicy_LogOnlyConfirmed` | Pass | 1.346 |
| 50210 | `ItemList_AdvisePolicy_LogOnlyDeclined` | Pass | 0.950 |
| 50210 | `ItemList_AdvisePolicy_ApplyOnlyReportsUpdates` | Pass | 1.667 |
| 50210 | `ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode` | Pass | 0.914 |
| 50210 | `ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible` | Pass | 1.460 |
| 50210 | `ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems` | Pass | 1.017 |
| 50210 | `Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation` | Pass | 0.537 |

### Complete suite

| Codeunit | Tests | Pass | Fail | Skip | Method sum (s) |
| --- | ---: | ---: | ---: | ---: | ---: |
| 50200 GSO Math Tests | 7 | 7 | 0 | 0 | 0.109 |
| 50201 GSO Calculator Tests | 27 | 27 | 0 | 0 | 61.344 |
| 50203 GSO Demand Stats Tests | 31 | 31 | 0 | 0 | 3.361 |
| 50204 GSO Safety Stock ROP Tests | 42 | 42 | 0 | 0 | 6.379 |
| 50205 GSO EOQ Tests | 22 | 22 | 0 | 0 | 3.275 |
| 50206 GSO Policy Advisor Tests | 22 | 22 | 0 | 0 | 3.066 |
| 50207 GSO Run All Tests | 42 | 42 | 0 | 0 | 15.460 |
| 50208 GSO Planning Provider Tests | 16 | 16 | 0 | 0 | 2.130 |
| 50209 GSO Lifecycle Tests | 22 | 22 | 0 | 0 | 4.267 |
| 50210 GSO Page Tests | 40 | 40 | 0 | 0 | 20.132 |
| 50211 GSO Permission Tests | 2 | 2 | 0 | 0 | 0.707 |
| **Total** | **273** | **273** | **0** | **0** | **120.230** |

| Additional regression evidence | Outcome |
| --- | --- |
| `SafetyStock_ReusedNumberAfterRollback_DoesNotInheritDemand` | Pass, 0.243 s |
| `SafetyStock_ReusedNumberAfterRename_DoesNotInheritDemand` | Pass, 0.643 s |
| M01 N-01 update gates and checkpoints | All 42 Run All tests passed, including the 100th-visit and no-write cases |
| M01 N-02 Item List advice and N-04 Item Card advice | All eight Item List advice and all six Item Card advice cases passed |
| Job Queue | Invalid parameter, Advisor write-disabled and ALL mixed-enabled cases passed |
| Company boundary | The cross-company scope case passed |

### Resources and retained diagnostics

| Measurement | Focus | Complete suite |
| --- | ---: | ---: |
| Host and guest samples | 48 | 18 |
| Available host RAM, GiB | 8.325 to 9.624 | 8.337 to 9.089 |
| Available guest RAM, GiB | 2.392 to 2.718 | 2.388 to 2.588 |
| Free host disk, GiB | 628.727 to 628.751 | 628.741 to 628.755 |
| Docker-reported target memory, GiB | 1.923 to 2.843 | 2.846 to 3.024 |
| Docker-reported target CPU | 1.11% to 11.59% | 6.40% to 11.76% |

The host evidence directory is `C:\ProgramData\BcContainerHelper\Extensions\gso-m01-bc29\gso-m01-phase532-20261206-132346-85f797`. `focus-134252` contains 19 xUnit/JUnit result pairs, and `full-135000` contains the complete run. Each directory includes test dispatch timings, a runner transcript and resource samples.

| Full-run artifact | Verified SHA-256 |
| --- | --- |
| `results.xunit.xml` | `3150C33BC83417C4389F6546FB38CA036761A584BBD1EB907FF699A5F8F4F4F5` |
| `results.junit.xml` | `42EA7A3C7509B69D8153743A4293799151774BB3BD55876458C7313AE60E8440` |
| `resources.ndjson` | `C637D5E2F1819276BA37BEEFD773DEB6E4AA3F9E876199FE67CCB8AA564BA316` |
| `runner-transcript.txt` | `BFE7971A8E9691F8D63E1A757DCA6B29C9982244D8F1407FACFB8BC39DE67584` |

## Repository and container integrity

Git stayed on `main` at `0e619d94ecba24dddf4f543b2b2465a5c0c49504`. The raw index SHA-256 `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447` and staged diff matched the pre-implementation snapshot. Each of the six corrected files was diffed against a byte-for-byte starting copy, with its line-ending convention preserved. The other **95** readable starting files matched exactly, including the Page test codeunit and all translation files. The only additions are this report and its PDF. The two pre-existing tracked documentation absences, `docs/user-guide.md` and `docs/user-test-manual.md`, matched the baseline. `git diff --check` passed.

The disposable container was healthy after the suite with both corrected packages installed and synced. The two existing containers matched their before and after identity, image, start time, restart count, configuration and mount fingerprints.

| Existing container | Final state | Restart count | Before and after fingerprint |
| --- | --- | ---: | --- |
| `bcsandbox` | Running, healthy | 0 | `89C68A757C7732810D3D753521A60D524AF8A3E9F94E219194AAD808F4B0EA02` |
| `ctl29` | Running, healthy | 0 | `02EF6C9197C6FCC51F916567173ACE2B9EBEE6EE25D2D2BB38AE54C89DE6FA38` |

## Remaining native client validation

On an authorized disposable BC29 web client, open all four changed actions and verify the full question, selected button default of No, cancellation, translated substitution and approved operation scope. Use English and a translated locale, and check text at both one item and multiple items where applicable. Exercise eligible and ineligible selections, and confirm the expected item changes and logs on Yes and the absence of writes on No. The automated result is for the AL handler boundary.

## Acceptance checklist

- [x] All three causes addressed with targeted changes and preserved strict assertions.
- [x] Exact question text and approved effects verified in all 17 automation cases.
- [x] No-history zero result and both item identity regressions verified.
- [x] Job Queue rejected the invalid value and preserved the no-write assertions.
- [x] Pinned builds, configured analyzers, six catalogues and package fingerprints verified.
- [x] Focused 19 passed before the complete 273. Both run result files reconcile.
- [x] Corrected packages deployed only in the authorized disposable environment. Shared container and repository integrity verified.
- [ ] Native BC29 client smoke verification.
- [ ] Independent Claude review.
