# GMSOFT Inventory Planning M01 runtime failure investigation

**Phase 5.3.1 · Inventory Planning 2.0.0.0 · 6 December 2026, 13:13:55 UTC**

**Automated verdict remains FAIL.** Phase 5.3 ran all 271 compiled procedures. It recorded 252 passes, 19 failures and zero skips or missing procedures. The investigation accounts for every failure with three causes. [Phase 5.3 runtime validation and individual diagnostics](GMSOFT-Inventory-Planning-M01-Runtime-Validation-2026-12-06-013716.md)

| Cause | Failures | Classification | Evidence |
| --- | ---: | --- | --- |
| Confirmation questions reached the test handlers with a literal `%1` | 17 | M01 test compatibility defect at the confirmation boundary | All 17 stacks identify exact-text assertions. The four AL calls pass a template and a separate argument. Native client rendering remains unverified. |
| Demand statistics survived database rollback and were reused for a new no-history fixture | 1 | Pre-existing test fixture isolation defect | The observed result of 21 is exactly reconstructed from the immediately preceding case. BC29 source shows transactional number reuse and a session cache keyed by item number. |
| Rejection of an invalid Job Queue parameter rolled back the uncommitted test fixture | 1 | Pre-existing test fixture transaction defect | The expected error check returned successfully. The next statement failed while reloading the fixture. |
| **Total** | **19** | | |

The classification found zero environment defects and no independently established production defects. Safety Stock exposed an application cache identity risk when an item number is reused in the same session while cached statistics remain valid. The failure by itself establishes the test fixture problem. “Pre-existing” refers to source present at the pre-M01 Git baseline, without an earlier runtime result for either procedure.

## Evidence and provenance

- The source run used disposable `gso-m01-bc29`, Business Central **29.1.57326.58275 GB**, platform **29.0.58113.0**, `en-US`, and codeunit **50199**, a test runner compiled with `TestIsolation = Function`. The run operated in CRONUS UK Ltd. with My Company available. Both companies were accessible before dispatch and the company-boundary test passed. The prior host and guest monitoring showed at least 4.197 GiB and 2.510 GiB available RAM respectively. The container stayed healthy and the runner reported no run-level exception.
- Re-read the retained xUnit and JUnit outputs and verified the raw evidence hashes. Each file contained 271 results, with all 19 failures accounted for below. Each failing xUnit stack contained runner 50199. The prior report records the compiled procedure reconciliation, installation identities, time of execution and both companies. [Phase 5.3 run configuration](GMSOFT-Inventory-Planning-M01-Runtime-Validation-2026-12-06-013716.md#execution-configuration)
- Compared 14 relevant working-tree AL files with their source embedded in the reviewed application and test binaries. All 14 matched after normalizing only line endings and the byte-order mark. Compared test lineage with Git HEAD `0e619d94ecba24dddf4f543b2b2465a5c0c49504`. [M01 final review](GMSOFT-Inventory-Planning-M01-Final-Review-Claude-2026-12-06-002525.md)
- Read the cached BC29 GB Base Application sources and Microsoft toolkit and Business Foundation package sources. The fixture library, Business Foundation number-series implementation, Library Assert and Test Runner were traced to packages of the run's build. Package IDs cited below are embedded IDs. Used Microsoft Learn for the AL contracts and BC Code Intelligence for Business Central test guidance and pattern analysis of the Page, Calculator, Lifecycle and Demand Statistics codeunits. The failure findings use the actual source paths and retained runtime diagnostics.

| Reviewed binary | Installed package ID in source run | SHA-256 |
| --- | --- | --- |
| Inventory Planning 2.0.0.0 | `c1409f5b-0ae2-4460-8551-db21bd54839a` | `83165932876462619E23CAD75A43D7EA7837802F44F39FE923B68BB88F713A27` |
| Inventory Planning Tests 2.0.0.0 | `f1887367-e7de-4fb4-ab00-a4d8a874c95e` | `81A221160098F29C1D87CDA2B97D8F49E496984F555EBCD2A720CC12984B7FE3` |

The captured files are under `C:\ProgramData\BcContainerHelper\Extensions\gso-m01-bc29\gso-m01-phase53-20261206-013129-6bf0f1`.

| Evidence file | Rechecked SHA-256 |
| --- | --- |
| `results.xunit.xml` | `A694279F985A8D9D72A95F89D3FDA333383330CA32DDC5B31553024A317D7471` |
| `results.junit.xml` | `0814A7688EC6D70442E9685B184A546CC9AD2864003B484BF432659D62589C40` |
| `runner-transcript.txt` | `07738DDF12BECB308CE118D81FCF90DD17F4C9E278DC40D18B0C04F0484A4907` |
| `resources.ndjson` | `F4C64BCB204E250BF005DB77C70F446743A3D4A2370F0309E3E263E6A8FEB5AA` |
| `run-summary.json` | `90E69876FA4ABFB4076611B174C1BC7B541C72358F22B4BC5B5B220836F4D9FC` |

## 1. Confirmation handler captured the question template

On this BC29 run, `ConfirmHandler` received the original question with `%1` when AL called `Confirm(Template, false, Value)`. The handlers stored their `Question` argument directly in `LastQuestion`. The failing assertions expected the rendered text with the approved item number or count. The four handlers that capture the text are at lines 1091, 1104, 1114 and 1138. The Item Card action calls the Advisor's interactive procedure. [Page test handlers](../../test/src/GSOPageTests.Codeunit.al#L1088) · [Item Card action](../../app/src/PageExtensions/GSOItemCardExt.PageExt.al#L135)

Microsoft Learn documents the placeholder argument for the client dialog. The handler contract supplies `Question` and a reply variable and leaves placeholder substitution timing unspecified. Local BC29 sources already format the text before passing it to `Confirm`, including `eServices/EDocument/IncomingDocument.Table.al:1012` and `Foundation/Reporting/ReportLayoutsImpl.codeunit.al:476` in the GB Base Application. The System Application's `ConfirmManagementImpl.Codeunit.al:15–26` similarly passes its received question text directly to `Confirm`. The recorded mismatch therefore establishes a test boundary defect. The retained run has no native-dialog observation. [Dialog.Confirm](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-confirm-method) · [ConfirmHandler](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-confirmhandler-attribute) · [Text.StrSubstNo](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/text/text-strsubstno-method)

### Affected procedures

All rows are in codeunit **50210 GSO Page Tests**. Every `Actual` string had a literal `%1` at the position shown in the expected text. Three named cases already existed at HEAD and gained the exact question assertion in M01. Fourteen cases were added in M01.

| Procedure | Failed assertion line | Confirmation call | Expected value at `%1` | M01 lineage |
| --- | ---: | --- | --- | --- |
| `ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation` | [139](../../test/src/GSOPageTests.Codeunit.al#L139) | [Card 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `GL00000000` | New case |
| `ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite` | [172](../../test/src/GSOPageTests.Codeunit.al#L172) | [Card 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `GL00000000` | New case |
| `ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation` | [198](../../test/src/GSOPageTests.Codeunit.al#L198) | [Card 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `GL00000000` | New case |
| `ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation` | [229](../../test/src/GSOPageTests.Codeunit.al#L229) | [Card 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `GL00000000` | New case |
| `ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber` | [259](../../test/src/GSOPageTests.Codeunit.al#L259) | [Card 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `GL00000000` | New case |
| `ItemList_CalculateAll_UsesListFilter` | [374](../../test/src/GSOPageTests.Codeunit.al#L374) | [Calculate 55](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L55) | `2` | New assertion in existing case (HEAD L183) |
| `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` | [489](../../test/src/GSOPageTests.Codeunit.al#L489) | [Calculate 55](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L55) | `101` | New case |
| `ItemList_CalculateAll_Declined_WritesNothing` | [534](../../test/src/GSOPageTests.Codeunit.al#L534) | [Calculate 55](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L55) | `1` | New assertion in existing case (HEAD L206) |
| `ItemList_AdvisePolicy_UsesListFilter` | [559](../../test/src/GSOPageTests.Codeunit.al#L559) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New assertion in existing case (HEAD L225) |
| `ItemList_AdvisePolicy_AutoUpdateDeclined` | [584](../../test/src/GSOPageTests.Codeunit.al#L584) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New case |
| `ItemList_AdvisePolicy_LogOnlyConfirmed` | [609](../../test/src/GSOPageTests.Codeunit.al#L609) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New case |
| `ItemList_AdvisePolicy_LogOnlyDeclined` | [645](../../test/src/GSOPageTests.Codeunit.al#L645) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New case |
| `ItemList_AdvisePolicy_ApplyOnlyReportsUpdates` | [676](../../test/src/GSOPageTests.Codeunit.al#L676) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `2` | New case |
| `ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode` | [711](../../test/src/GSOPageTests.Codeunit.al#L711) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New case |
| `ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible` | [737](../../test/src/GSOPageTests.Codeunit.al#L737) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `1` | New case |
| `ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems` | [774](../../test/src/GSOPageTests.Codeunit.al#L774) | [Advice 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `4` | New case |
| `Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation` | [928](../../test/src/GSOPageTests.Codeunit.al#L928) | [Worksheet 178](../../app/src/Pages/GSOPlanningWorksheet.Page.al#L178) | `2` | New case |

### Proposed correction and acceptance

Build the final translated question with `StrSubstNo` before sending it to `Confirm` at these four sites. Keep the existing labels and their translation comments, current argument and default reply `false`, the approved scope and all post-approval rechecks.

| Site | Proposed question call |
| --- | --- |
| [Item List Calculate All, line 55](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L55) | `Confirm(StrSubstNo(ConfirmQst, InScope), false)` |
| [Item List Advise Policy, line 123](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L123) | `Confirm(StrSubstNo(Question, InScope), false)` |
| [Item Card interactive advice, Advisor line 204](../../app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al#L204) | `Confirm(StrSubstNo(Question, ItemToAdvise."No."), false)` |
| [Worksheet Apply Selected, line 178](../../app/src/Pages/GSOPlanningWorksheet.Page.al#L178) | `Confirm(StrSubstNo(ConfirmQst, SelectedCount), false)` |

- All 17 methods pass their original exact-string equality and reach the downstream assertions. Check the exact formatted counts and item ID with the existing action text. Preserve the default-No behavior and verify decline leaves the intended item fields and logs unchanged.
- Exercise apply-and-log, log-only, apply-only and read-only modes where supported. Check the approved scope, filter and selection handling, the 101-item checkpoint case, the excluded, non-inventory, deleted, blocked and replacement cases, and frozen write flags. The passing Item Card blocked-item case remains a regression check.
- Confirm that result messages and final write counts pass the original assertions as execution reaches them, including list advice results emitted at lines 148–159. The initial failure at the question provided no evidence about those later message assertions. Any native-client rendering check belongs to a separately authorized validation step. [Result message source](../../app/src/PageExtensions/GSOItemListExt.PageExt.al#L148)

## 2. Safety Stock received demand from the previous fixture

**Affected procedure** `SafetyStock_InsufficientHistory_SkipsWithResultCode` in **50201 GSO Calculator Tests** failed after **0.070 s** at line **156**. The method created an item with no entries and the first assertion saw `0` expected, `21` actual. The result-code and persisted-field assertions at lines 157–159 were still pending at that point. The source at HEAD has the same method and omits a cache reset between fixtures. [Failing test](../../test/src/GSOCalculatorTests.Codeunit.al#L143)

1. The immediately preceding `SafetyStock_SteadyDemandKnownLeadTime_MatchesFormula` passed in **1.940 s**. It posts sales on 30 days at 10 units per day, sets a seven-day lead time, clears demand statistics, and populates the cache for a 90-day work-date window. The next case runs the same `Initialize()` configuration, uses the same inventory fixture library and does not clear the cache. Minimum observations are five, consumption is disabled and results round upward. [Calculator initializer](../../test/src/GSOCalculatorTests.Codeunit.al#L22) · [Sales fixture](../../test/src/GSOCalculatorTests.Codeunit.al#L41) · [Preceding method](../../test/src/GSOCalculatorTests.Codeunit.al#L104)
2. Both methods allocate through the same Normal `GLOBAL` number series in the cached BC29 fixture. `Library - Inventory` calls `ItemNoSeriesSetup` and `Item.Insert(true)`. Its setup switches `Inventory Setup."Item Nos."` to `GLOBAL`. `Library - Utility` sets that series to start at `GL00000000` and advance by one. The Base Application Item insert trigger obtains the number from the Business Foundation implementation, which updates `"Last No. Used"` on the transactional series line. Function isolation rolls back the previous method's item, entries and allocator row, including commits made within the test. Returning the allocator to the same state allows the next fixture to take the same number.
3. The Microsoft runner executes the test codeunit in a single `Codeunit.Run` and records results per method. The cached runner hooks perform test/result bookkeeping. `GSO Demand Statistics` is `SingleInstance` and its in-memory cache belongs to the active company session. Cache entries use `ItemNo` and remain valid for five minutes on matching work date, window and consumption option. The second method can therefore read the first item's 30 cached observations before any ledger scan. Those observations satisfy the minimum and the calculator follows the normal safety-stock formula. [Session lifetime](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-singleinstance-property) · [Function rollback](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property) · [Cache lookup](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al#L93) · [Cache key](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al#L360) · [Cache lifetime](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al#L498) · [Minimum-observations check](../../app/src/Codeunits/GSOSafetyStock.Codeunit.al#L153)
4. The previous fixture explains **21** quantitatively. Across all 90 days the sample variance is `(30 × 10² − (30 × 10)² / 90) / 89 = 2000 / 89`. With a 95% service level, seven-day lead time and zero lead-time variance, `Z(95) × sqrt(7 × 2000 / 89) ≈ 20.63`. The upward rounding yields `21`. The independent demand-statistics no-history test passed after its shared setup cleared the cache. [Daily variance](../../app/src/Codeunits/GSODemandStatistics.Codeunit.al#L106) · [Safety-stock calculation](../../app/src/Codeunits/GSOSafetyStock.Codeunit.al#L86) · [No-history control](../../test/src/GSODemandStatsTests.Codeunit.al#L183) · [Control's cache reset](../../test/src/GSOTestLibrary.Codeunit.al#L66)

| Cached BC29 source | Relevant location |
| --- | --- |
| Microsoft Application Test Library, package `3e3426d9-5b43-4ec0-9c79-dcda72be08c4` | `src/LibraryInventory.Codeunit.al:228–273,1265–1275` and `src/LibraryUtility.Codeunit.al:238–251` |
| Microsoft Business Foundation Test Libraries, package `048587a2-c913-4ef5-afd9-e173e18ad164` | `src/NoSeries/src/LibraryNoSeries.Codeunit.al:28–45,63–80` selects the Normal series implementation |
| Microsoft GB Base Application | `Original-29.1.57326.58275-GB-al/Inventory/Item/Item.Table.al:2601–2622` |
| Microsoft Business Foundation, package `f72fb7a9-5965-4aa4-a1bd-d19fcb98a67d` | `src/NoSeries/src/Single/NoSeriesImpl.Codeunit.al:80–102` and `src/NoSeries/src/Single/NoSeriesStatelessImpl.Codeunit.al:39–61` |
| Microsoft Test Runner, package `b6520e0e-9808-460c-a7b6-0f4208ea71f9` | `src/src/TestRunnerMgt.Codeunit.al:25–58,83–144` |

The original diagnostics record method order and result, rather than the internal cache hit or the item numbers for this exact pair. Reused `GL00000000` is visible in other cases using the same fixture. The identified mechanism is supported by the cached source and the exact numerical match. An instrumented check of the two item identities and cache state would directly confirm it in a later authorized validation.

### Proposed correction and acceptance

- Call the existing `ClearStatsCache()` from the Calculator test codeunit's per-test `Initialize()` after setting up the configuration. Explicit caching exercises can still warm and inspect the cache within their own methods. Keep the test's call to `CalculateForItem` and all three assertions. [Calculator initializer](../../test/src/GSOCalculatorTests.Codeunit.al#L22) · [Existing helper](../../test/src/GSOCalculatorTests.Codeunit.al#L72)
- With runner 50199, validate the no-history case immediately after the warm-case predecessor and independently with a cold cache. Verify the no-history fixture has no ledger entries, returns exactly `0` and `Insufficient Demand Data`, and retains its unchanged `Safety Stock Quantity`. The warm fixture must still calculate the expected value and write it when asked. Confirm the shared cache test coverage still passes.
- Track the application identity risk separately. The cache can treat two records with the same item number as one during its validity window. This investigation has fixture evidence for rollback-driven reuse. Production delete/recreate or rename behavior requires its own reproduction before deciding on a cache-key or invalidation change.

## 3. Job Queue expected-error boundary removed the fixture

**Affected procedure** `JobQueue_UnknownParameter_ErrorsAndWritesNothing` in **50209 GSO Lifecycle Tests** failed after **0.207 s** at line **209**. The xUnit stack points to the test's relative line 9 and the message is `The Item does not exist. Identification fields and values: No.='GL00000000'`. The expected error check at line 208 had already completed. The same setup, expected-error pattern and lookup are present at HEAD, where the method begins at line 150. [Failing test](../../test/src/GSOLifecycleTests.Codeunit.al#L200)

- `PrepareScheduledItem` creates the item and sales, changes setup and excludes the other items. There is no commit before line 206. The Job Queue record for the call is built in memory and the test calls `Codeunit.Run` without using the Boolean return. The application normalizes the input and rejects `EOQQ` in its `else` branch at line 47, before any calculation or logging. The failing stack occurs after this error was handled by `asserterror`. [Job fixture and dispatch](../../test/src/GSOLifecycleTests.Codeunit.al#L32) · [Job Queue parameter branch](../../app/src/Codeunits/GSOJobQueue.Codeunit.al#L30) · [AL asserterror](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-simple-statements#asserterror-statements) · [Codeunit.Run](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/codeunit/codeunit-run-method)
- The cached `Library Assert` package `3e78795e-a4bc-4371-b073-d567a7deb1c3` implements `ExpectedError` in `src/src/LibraryAssert.Codeunit.al:289–297`. It only matches the text in `GetLastErrorText()` and raises an assertion error on mismatch. Since `Item.Get` ran, it accepted the intended error. The AL error rolled back the write transaction holding the fixture before control resumed at the next assertion, so `Item.Get` searched for a row from the rolled-back transaction. Function isolation performs its separate test cleanup at the end of the method. The original run supplied the exception and stack. It did not collect a SQL transaction trace. [AppSourceCop AS0058](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/analyzers/appsourcecop-as0058) · [Database.Commit](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/database/database-commit-method) · [Published AL transaction reproduction, addendum](https://github.com/StefanMaron/BusinessCentral.AL.Runner/issues/2402)
- The checks for zero safety stock, reorder point, reorder quantity and log count were unreached. The other two Job Queue cases passed, including Advisor with writes disabled and ALL with mixed write flags. [No-write assertions](../../test/src/GSOLifecycleTests.Codeunit.al#L210) · [Phase 5.3 Job Queue results](GMSOFT-Inventory-Planning-M01-Runtime-Validation-2026-12-06-013716.md#m01-specific-regression-evidence)

### Proposed correction and acceptance

- Apply `[TransactionModel(TransactionModel::AutoCommit)]` to this one test and call `Commit()` immediately after `PrepareScheduledItem(Item)`, before `asserterror`. The default `AutoRollback` transaction model disallows an explicit commit. With runner 50199 using `TestIsolation = Function`, the fixture survives the expected error and the runner still rolls back the committed fixture and setup changes when the test ends. [TransactionModel](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/attributes/devenv-transactionmodel-attribute) · [TestIsolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property)
- Verify that `"EOQQ" is not valid` is still required, `Item.Get` reloads the same fixture, all three planning fields are zero and the item has zero calculation logs. Verify cleanup of the seeded item, entries and setup after the method, then check both valid-parameter Job Queue controls. The correction is scoped to the test transaction.

## Regression gate after separate authorization

1. Review and fingerprint the rebuilt app and test packages, verify the runner separately, and use only the authorized disposable BC29 environment under codeunit 50199 with Function isolation.
2. Run the 19 focused cases and the named controls with the original assertions. Confirm all previously unreached assertions execute. Retain the precise runner diagnostics, including the relevant Safety Stock cache and Job Queue transaction checks when verifying the mechanisms.
3. Reconcile the full suite by compiled codeunit and method. The original **271** procedures must pass, with **zero failures, skips or missing procedures**. Preserve the M01 N-01 checkpoint and write-gate passes, N-02 and N-04 behavior, company boundary pass, and working-tree and container integrity. If focused diagnostics add procedures, reconcile them separately so they cannot obscure the original counts.

## Repository integrity

The before and pre-write snapshots matched. The post-write comparison verified the same `main` branch and HEAD `0e619d94ecba24dddf4f543b2b2465a5c0c49504`, raw index SHA-256 `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447`, staged diff, unstaged binary diff SHA-256 `0a4bf2e61757b867a1ea08d11b92fb3cf625cef5aa8ecb6b887c96dcd1321543`, and SHA-256 of all 100 readable baseline files. The only porcelain status addition is this Markdown report (62 to 63 entries). The pre-existing tracked absences of `docs/user-guide.md` and `docs/user-test-manual.md` matched both snapshots.

This phase used retained evidence and local source reads. The investigation made no changes to AL code, assertions, binaries or containers and executed no tests. Corrections, validation runs and M02 await authorization.
