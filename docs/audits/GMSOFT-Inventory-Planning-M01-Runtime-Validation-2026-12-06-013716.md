# GMSOFT Inventory Planning M01 runtime validation

**Phase 5.3 automated regression · Inventory Planning 2.0.0.0 · 6 December 2026**

**Verdict — FAIL.** The automated suite ran all 271 reviewed procedures. It returned 252 passes and 19 failures. Seventeen page tests failed at confirmation text assertions, one calculator test returned safety stock for an item created without history, and one Job Queue test lost access to its item fixture before the no-write assertions.

## Results at a glance

| Measure | Count |
| --- | ---: |
| Compiled test procedures discovered | 271 |
| Executed | 271 |
| Passed | 252 |
| Failed | 19 |
| Skipped | 0 |
| Not executed | 0 |

The test catalog came from the AL sources embedded in the hash-verified test binary and matched all 271 compiled procedure symbols in 11 test codeunits. Matching by codeunit ID and procedure gave 271 unique xUnit rows and 271 unique JUnit rows. Both files agreed on every result and duration. There were zero duplicates, missing procedures, or extra procedures. The runner returned `False` for the completed suite and recorded no run-level exception.

## Execution configuration

| Field | Observed value |
| --- | --- |
| Target | `gso-m01-bc29`, healthy before and after |
| Full Docker ID | `92ffd31621955cd309c41fdadd46d8c6b8a98a22df280681bd7778a121a61459` |
| BC build | 29.1.57326.58275 GB, platform 29.0.58113.0, runtime 18.0 |
| Isolation | Local Hyper-V Windows container, 8 GiB configured, local SQL Express, zero published host ports |
| Tenant and company | `default` on `localhost\SQLEXPRESS`, tested in **CRONUS UK Ltd.**. The disposable login authenticated to both CRONUS UK Ltd. and My Company before dispatch. |
| Test tool | Microsoft Command Line Test Tool page 130455, BcContainerHelper 6.1.20, `en-US`, task scheduler disabled |
| Selection | Inventory Planning Tests app ID `372ec610-8920-4fd0-9532-82a542268c45`, full extension suite |
| Runner | `50199` GSO M01 Function Runner 1.0.0.0, compiled with `Subtype = TestRunner` and `TestIsolation = Function` |
| Run start and finish | 01:35:13.469 to 01:37:16.697 UTC |
| Wall time | 123.226 s (2m 03.226s) from dispatch through runner return |
| Sum of individual durations | 80.518 s, from the xUnit procedure records |

All three binary SHA-256 checks matched. The installed tenant-scoped app and package IDs matched the reviewed binaries, and all required Microsoft toolkit components were installed and synced. Codeunit 50199 was selected explicitly and appears in all 19 failure stacks.

| App | Installed version | Installed package ID | Verified SHA-256 |
| --- | --- | --- | --- |
| Inventory Planning | 2.0.0.0 | `c1409f5b-0ae2-4460-8551-db21bd54839a` | `83165932876462619E23CAD75A43D7EA7837802F44F39FE923B68BB88F713A27` |
| Inventory Planning Tests | 2.0.0.0 | `f1887367-e7de-4fb4-ab00-a4d8a874c95e` | `81A221160098F29C1D87CDA2B97D8F49E496984F555EBCD2A720CC12984B7FE3` |
| GSO M01 Function Runner | 1.0.0.0 | `6f976161-babe-41f4-bf1d-2665c427ce46` | `A5AD19F8DA7B64C09E04E3C9684795D911949A55AB3DBB962C4B308F05A457E0` |

## Results by codeunit

| ID | Codeunit | Tests | Pass | Fail | Skip | Test sum (s) |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 50200 | GSO Math Tests | 7 | 7 | 0 | 0 | 0.470 |
| 50201 | GSO Calculator Tests | 25 | 24 | 1 | 0 | 38.341 |
| 50203 | GSO Demand Stats Tests | 31 | 31 | 0 | 0 | 1.761 |
| 50204 | GSO Safety Stock ROP Tests | 42 | 42 | 0 | 0 | 3.501 |
| 50205 | GSO EOQ Tests | 22 | 22 | 0 | 0 | 1.875 |
| 50206 | GSO Policy Advisor Tests | 22 | 22 | 0 | 0 | 1.867 |
| 50207 | GSO Run All Tests | 42 | 42 | 0 | 0 | 8.890 |
| 50208 | GSO Planning Provider Tests | 16 | 16 | 0 | 0 | 1.201 |
| 50209 | GSO Lifecycle Tests | 22 | 21 | 1 | 0 | 3.477 |
| 50210 | GSO Page Tests | 40 | 23 | 17 | 0 | 18.504 |
| 50211 | GSO Permission Tests | 2 | 2 | 0 | 0 | 0.631 |
| | **Total** | **271** | **252** | **19** | **0** | **80.518** |

## M01-specific regression evidence

| Area | Result | Evidence |
| --- | --- | --- |
| N-01 effective write gates and checkpoints | 8 passed, 0 failed | The focused cases passed for no-write modes, logging with updates disabled, maximum-inventory-only updates, all-skipped spans, and the 100th-visit checkpoints. All 42 Run All codeunit tests passed. |
| N-02 Item List policy advice | 0 passed, 8 failed | Every advice case failed its confirmation assertion because the captured question retained %1. Later assertions in those methods were not reached. |
| N-04 Item Card policy advice | 1 passed, 5 failed | `ItemCardAction_AdvisePolicy_RechecksBlockedItem` passed. Five other Item Card cases failed at the captured question. |
| Item List Calculate All | 2 passed, 3 failed | The list-filter, frozen-scope and decline cases failed at the captured question. The mixed-flags case `ItemList_CalculateAll_AppliesOnlyEnabledValues` passed. |
| Job Queue | 2 passed, 1 failed | The Advisor write-disabled and ALL mixed-enabled cases passed. The unknown-parameter case failed to reload its item after the expected-error check. |
| Company boundary | 1 passed, 0 failed | `Bulk_ChangeCompanyScopeIsEmpty` passed with CRONUS UK Ltd. and My Company available. |

The expected-error assertions passed in `RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity` and `RunBulkForItems_LogOnlyReachesCheckpoint`. `Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit` and `Bulk_ApplyRequestedWithAllWritesDisabledDoesNotWriteOrCommit` passed under the function-isolated runner. Native client, cross-session and performance checks remain outside this automated acceptance step.

## Failure classification

**Confirmation handler text mismatch — 17 failures.** The test handlers recorded a literal `%1`, while the assertions expected a formatted item number or count. Five failures were on Item Card advice, eleven were on Item List actions, and one was on worksheet Apply Selected. The application calls `Confirm` with a template and its argument separately, and the test captures the handler's `Question`. This establishes the automated handler failure. Native-client rendering remains unverified. [ConfirmHandler attribute](https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/attributes/devenv-confirmhandler-attribute) · [Dialog Confirm](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/dialog/dialog-confirm-method)

**Safety-stock calculation assertion — 1 failure.** `SafetyStock_InsufficientHistory_SkipsWithResultCode` expected zero and received 21. The preceding case primes the single-instance demand cache with sales history. The failing case creates an item and does not clear that cache. Carry-over of demand statistics across test rollback is a plausible explanation. The run did not establish the cause or reach the later result-code and no-write assertions.

**Job Queue fixture lookup — 1 failure.** `JobQueue_UnknownParameter_ErrorsAndWritesNothing` reached `Item.Get` after checking the expected error for `EOQQ`. The item `GL00000000` was missing at that point, so the no-write assertions were not reached. The observed failure is consistent with rollback of uncommitted fixture data. Exact rollback causality remains unconfirmed.

### Individual failure diagnostics

**`SafetyStock_InsufficientHistory_SkipsWithResultCode`** · Codeunit 50201 · 0.070 s

> Assert.AreEqual failed. Expected:&lt;0&gt; (Integer). Actual:&lt;21&gt; (Decimal). No history must yield zero.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Calculator Tests(CodeUnit 50201).SafetyStock_InsufficientHistory_SkipsWithResultCode line 13`

**`JobQueue_UnknownParameter_ErrorsAndWritesNothing`** · Codeunit 50209 · 0.207 s

> The Item does not exist. Identification fields and values: No.='GL00000000'

Origin in the recorded stack `GSO Lifecycle Tests(CodeUnit 50209).JobQueue_UnknownParameter_ErrorsAndWritesNothing line 9` · `GSO M01 Function Runner(CodeUnit 50199).OnRun(Trigger) line 4`

**`ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation`** · Codeunit 50210 · 0.183 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply the reordering policy for item GL00000000 and log the recommendation?&gt; (Text). Actual:&lt;Advise on and apply the reordering policy for item %1 and log the recommendation?&gt; (Text). The question names the approved item and both write effects.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation line 16`

**`ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite`** · Codeunit 50210 · 0.133 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply the reordering policy for item GL00000000 and log the recommendation?&gt; (Text). Actual:&lt;Advise on and apply the reordering policy for item %1 and log the recommendation?&gt; (Text). The user was asked to approve both effects.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite line 21`

**`ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation`** · Codeunit 50210 · 0.133 s

> Assert.AreEqual failed. Expected:&lt;Log the reordering policy recommendation for item GL00000000?&gt; (Text). Actual:&lt;Log the reordering policy recommendation for item %1?&gt; (Text). The question describes log-only advice.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation line 18`

**`ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation`** · Codeunit 50210 · 0.130 s

> Assert.AreEqual failed. Expected:&lt;Calculate the reordering policy recommendation for item GL00000000 in read-only mode?&gt; (Text). Actual:&lt;Calculate the reordering policy recommendation for item %1 in read-only mode?&gt; (Text). The question describes read-only advice.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation line 21`

**`ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber`** · Codeunit 50210 · 0.136 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply the reordering policy for item GL00000000 and log the recommendation?&gt; (Text). Actual:&lt;Advise on and apply the reordering policy for item %1 and log the recommendation?&gt; (Text). The original Item number was shown.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber line 20`

**`ItemList_CalculateAll_UsesListFilter`** · Codeunit 50210 · 2.810 s

> Assert.AreEqual failed. Expected:&lt;Calculate and apply planning values for 2 item(s)?&gt; (Text). Actual:&lt;Calculate and apply planning values for %1 item(s)?&gt; (Text). One cursor uses the eligible rows in the filtered list.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_CalculateAll_UsesListFilter line 24`

**`ItemList_CalculateAll_FreezesScopeAcrossCheckpoint`** · Codeunit 50210 · 4.236 s

> Assert.AreEqual failed. Expected:&lt;Calculate and apply planning values for 101 item(s)?&gt; (Text). Actual:&lt;Calculate and apply planning values for %1 item(s)?&gt; (Text). The question counts the frozen eligible identities.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_CalculateAll_FreezesScopeAcrossCheckpoint line 38`

**`ItemList_CalculateAll_Declined_WritesNothing`** · Codeunit 50210 · 0.560 s

> Assert.AreEqual failed. Expected:&lt;Calculate and apply planning values for 1 item(s)?&gt; (Text). Actual:&lt;Calculate and apply planning values for %1 item(s)?&gt; (Text). The question states the approved count.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_CalculateAll_Declined_WritesNothing line 14`

**`ItemList_AdvisePolicy_UsesListFilter`** · Codeunit 50210 · 0.830 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply reordering policies for 1 eligible item(s) and log the recommendations?&gt; (Text). Actual:&lt;Advise on and apply reordering policies for %1 eligible item(s) and log the recommendations?&gt; (Text). The question describes the two write effects.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_UsesListFilter line 17`

**`ItemList_AdvisePolicy_AutoUpdateDeclined`** · Codeunit 50210 · 0.713 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply reordering policies for 1 eligible item(s) and log the recommendations?&gt; (Text). Actual:&lt;Advise on and apply reordering policies for %1 eligible item(s) and log the recommendations?&gt; (Text). The question states the eligible count.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_AutoUpdateDeclined line 15`

**`ItemList_AdvisePolicy_LogOnlyConfirmed`** · Codeunit 50210 · 0.584 s

> Assert.AreEqual failed. Expected:&lt;Log reordering policy recommendations for 1 eligible item(s)?&gt; (Text). Actual:&lt;Log reordering policy recommendations for %1 eligible item(s)?&gt; (Text). The log-only question states the eligible count.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_LogOnlyConfirmed line 17`

**`ItemList_AdvisePolicy_LogOnlyDeclined`** · Codeunit 50210 · 0.553 s

> Assert.AreEqual failed. Expected:&lt;Log reordering policy recommendations for 1 eligible item(s)?&gt; (Text). Actual:&lt;Log reordering policy recommendations for %1 eligible item(s)?&gt; (Text). The log-only question states the eligible count.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_LogOnlyDeclined line 19`

**`ItemList_AdvisePolicy_ApplyOnlyReportsUpdates`** · Codeunit 50210 · 0.630 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply reordering policies for 2 eligible item(s)?&gt; (Text). Actual:&lt;Advise on and apply reordering policies for %1 eligible item(s)?&gt; (Text). The question states the count and the enabled write effect.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_ApplyOnlyReportsUpdates line 22`

**`ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode`** · Codeunit 50210 · 0.650 s

> Assert.AreEqual failed. Expected:&lt;Calculate reordering policy recommendations for 1 eligible item(s) in read-only mode?&gt; (Text). Actual:&lt;Calculate reordering policy recommendations for %1 eligible item(s) in read-only mode?&gt; (Text). The question describes the approved read-only mode.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode line 22`

**`ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible`** · Codeunit 50210 · 0.603 s

> Assert.AreEqual failed. Expected:&lt;Log reordering policy recommendations for 1 eligible item(s)?&gt; (Text). Actual:&lt;Log reordering policy recommendations for %1 eligible item(s)?&gt; (Text). The question uses the approved scope.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible line 14`

**`ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems`** · Codeunit 50210 · 0.704 s

> Assert.AreEqual failed. Expected:&lt;Advise on and apply reordering policies for 4 eligible item(s) and log the recommendations?&gt; (Text). Actual:&lt;Advise on and apply reordering policies for %1 eligible item(s) and log the recommendations?&gt; (Text). The question counts the four eligible identities before approval.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems line 29`

**`Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation`** · Codeunit 50210 · 0.257 s

> Assert.AreEqual failed. Expected:&lt;Apply calculated planning values to 2 selected item(s)?&gt; (Text). Actual:&lt;Apply calculated planning values to %1 selected item(s)?&gt; (Text). The question counts both eligible selected identities.

Origin in the recorded stack `Library Assert(CodeUnit 130002).AreEqual line 3` · `GSO Page Tests(CodeUnit 50210).Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation line 16`

All 19 full call stacks are in `results.xunit.xml` and `runner-transcript.txt`. The common caller chain includes Test Runner - Mgt, GSO M01 Function Runner 50199, Test Suite Mgt., and Command Line Test Tool 130455.

## Resource consumption

The dispatch check observed 4.545 GiB host RAM available and 3.234 GiB guest RAM available, with 629.272 GiB free on the host and 119.953 GiB free inside the container. The host CPU sample was 8%. The resource check supported running the suite in the already provisioned container.

| Metric | During the run |
| --- | --- |
| Monitor coverage | 18 host and Docker samples, 9 guest RAM samples |
| Host available RAM | 4.197 to 4.806 GiB |
| Guest available RAM | 2.510 to 3.253 GiB |
| Host CPU | 7% to 24% sampled |
| Host page reads | 0 to 46 per second sampled |
| Docker test-container CPU | 6.33% to 11.99% sampled |
| Docker reported test-container memory | 8.505 GiB sampled throughout |
| Host free disk | 629.086 to 629.275 GiB |

The target remained healthy after execution. The test runner recorded no resource or connection interruption.

## Integrity and evidence

Before report creation, the repository was still on `main` at `0e619d94ecba24dddf4f543b2b2465a5c0c49504`. All 98 readable baseline files, the raw Git index, tracked diffs and porcelain status matched their pre-run values. The two pre-existing tracked documentation absences were recorded in both snapshots. The binary unstaged diff SHA-256 was `0a4bf2e61757b867a1ea08d11b92fb3cf625cef5aa8ecb6b887c96dcd1321543` before and after testing.

`bcsandbox` and `ctl29` were both running and healthy at the start and end. Their full Docker IDs, start timestamps, restart counts, images, and configuration fingerprints matched. The test command targeted only the named disposable container.

| Existing container | Start time UTC | Restart count | Configuration SHA-256 |
| --- | --- | ---: | --- |
| `bcsandbox` | 2026-12-05 13:43:10 | 0 | `05340B1107615EC296736D6609437E5B6257476E0E9BC923C1140E753D2EFE82` |
| `ctl29` | 2026-12-05 13:43:10 | 0 | `838FE468A49D885A7F0C77A3631FE272E59A3B4BDAD65B87EACC2D2A27AFAE30` |

Raw run evidence is retained in `C:\ProgramData\BcContainerHelper\Extensions\gso-m01-bc29\gso-m01-phase53-20261206-013129-6bf0f1`. The xUnit and JUnit files preserve the individual timings and diagnostic text independently of this report.

| Evidence file | SHA-256 |
| --- | --- |
| `results.xunit.xml` | `A694279F985A8D9D72A95F89D3FDA333383330CA32DDC5B31553024A317D7471` |
| `results.junit.xml` | `0814A7688EC6D70442E9685B184A546CC9AD2864003B484BF432659D62589C40` |
| `runner-transcript.txt` | `07738DDF12BECB308CE118D81FCF90DD17F4C9E278DC40D18B0C04F0484A4907` |
| `resources.ndjson` | `F4C64BCB204E250BF005DB77C70F446743A3D4A2370F0309E3E263E6A8FEB5AA` |
| `run-summary.json` | `90E69876FA4ABFB4076611B174C1BC7B541C72358F22B4BC5B5B220836F4D9FC` |

Sources for scenario selection and binary fingerprints are the [M01 final review](GMSOFT-Inventory-Planning-M01-Final-Review-Claude-2026-12-06-002525.md) and the [Phase 4.5 build record](GMSOFT-Inventory-Planning-M01-Final-Refinements-2026-12-05-235006.md). Microsoft documents the runner rollback settings in [TestIsolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-testisolation-property).

## Individual results

Results are listed in runner order within each codeunit. Durations are the individual values recorded in xUnit and JUnit.

### 50200 GSO Math Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `Sqrt_PerfectSquare_ReturnsExactRoot` | Pass | 0.403 |
| `Sqrt_NonSquare_MatchesPower` | Pass | 0.010 |
| `Sqrt_LargeValue_StaysAccurate` | Pass | 0.010 |
| `Sqrt_ZeroAndNegative_ReturnZero` | Pass | 0.013 |
| `ZScore_StandardLevels_MatchNormalTable` | Pass | 0.014 |
| `ZScore_BetweenTableValues_IsContinuous` | Pass | 0.010 |
| `ZScore_AtOrBelowFiftyPercent_ReturnsZero` | Pass | 0.010 |

### 50201 GSO Calculator Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `DemandStats_SteadyDailySales_YieldsExpectedAverage` | Pass | 8.297 |
| `SafetyStock_SteadyDemandKnownLeadTime_MatchesFormula` | Pass | 1.940 |
| `SafetyStock_InsufficientHistory_SkipsWithResultCode` | Fail | 0.070 |
| `SafetyStock_BlockedItem_SkipsWithResultCode` | Pass | 0.057 |
| `SafetyStock_ExcludedItem_SkipsAndLeavesItemUntouched` | Pass | 1.333 |
| `SafetyStock_NonInventoryItem_SkipsWithResultCode` | Pass | 0.246 |
| `ReorderPoint_MakeToOrderItem_Skipped` | Pass | 0.656 |
| `ReorderPoint_WithHistory_AppliesToItem` | Pass | 1.176 |
| `ReorderPoint_ExceedsMaximumInventory_IsCapped` | Pass | 1.150 |
| `EOQ_ZeroOrderingCost_SkipsWithResultCode` | Pass | 0.963 |
| `EOQ_ZeroHoldingRate_SkipsWithResultCode` | Pass | 0.623 |
| `EOQ_WithCostAndDemand_ProducesWilsonQuantity` | Pass | 1.717 |
| `EOQ_TinyDemandWithRoundUp_NeverWritesZero` | Pass | 0.613 |
| `EOQ_BelowMinimumOrderQty_IsRaisedToMinimum` | Pass | 1.697 |
| `RunAll_MaximumQtyItem_WritesMaxInventoryAsROPPlusEOQ` | Pass | 2.140 |
| `RunAll_StaleMaximumInventory_NotCarriedIntoReorderPoint` | Pass | 1.620 |
| `DemandStats_RecentOnlyDemand_TrendsUp` | Pass | 1.136 |
| `DemandStats_OldOnlyDemand_TrendsDown` | Pass | 1.110 |
| `DemandStats_Window_CoversExactlyConfiguredDays` | Pass | 0.433 |
| `PolicyAdvisor_SmoothDemand_RecommendsFixedReorderQty` | Pass | 1.656 |
| `PlanningProvider_Disabled_ReturnsFalse` | Pass | 1.636 |
| `PlanningProvider_Enabled_ServesAndCaches` | Pass | 1.810 |
| `PlanningProvider_ReorderPoint_IncludesSuppliedSafetyStock` | Pass | 1.913 |
| `PlanningProvider_ItemExcludedAfterCaching_StopsServing` | Pass | 2.246 |
| `PlanningProvider_ExcludedItem_FailsOpen` | Pass | 2.103 |

### 50203 GSO Demand Stats Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `SameDayReturn_NetsAgainstSales` | Pass | 0.090 |
| `ReturnsExceedingSales_CountAsZeroDemandDay` | Pass | 0.043 |
| `Consumption_IgnoredByDefault` | Pass | 0.057 |
| `Consumption_CountedWhenEnabled` | Pass | 0.064 |
| `OtherEntryTypes_NeverDemand` | Pass | 0.067 |
| `CV2_FromDemandSizes` | Pass | 0.050 |
| `StdDev_SampleOverAllCalendarDays` | Pass | 0.047 |
| `ADI_CalendarDaysPerDemandDay` | Pass | 0.060 |
| `NoHistory_AllZero` | Pass | 0.043 |
| `Cache_ServesUntilCleared` | Pass | 0.080 |
| `Cache_WindowChangeRecomputes` | Pass | 0.046 |
| `Cache_DemandDefinitionChangeRecomputes` | Pass | 0.053 |
| `RecentWindowDays_QuarterBoundedBy30AndWindow` | Pass | 0.007 |
| `DaysFromDateFormula_EvaluatesFromWorkDate` | Pass | 0.010 |
| `IsMakeToOrder_PolicyOrManufacturingPolicy` | Pass | 0.043 |
| `LeadTime_FromPurchaseReceipts` | Pass | 0.080 |
| `LeadTime_ReceiptsAfterWorkDateIgnored` | Pass | 0.050 |
| `LeadTime_WorkDateMovedBack_CacheNotReused` | Pass | 0.054 |
| `LeadTime_SingleReceipt_NoSpread` | Pass | 0.047 |
| `LeadTime_UnusableReceiptsIgnored` | Pass | 0.047 |
| `LeadTime_ReceiptsBeatItemFormula` | Pass | 0.054 |
| `LeadTime_ProducedItem_UsesFormula` | Pass | 0.053 |
| `LeadTime_AssembledItem_UsesFormula` | Pass | 0.047 |
| `LeadTime_NothingKnown_SetupFallback` | Pass | 0.047 |
| `TrendPct_RecentOnlyDemand_Is200` | Pass | 0.064 |
| `TrendPct_NoHistory_Zero` | Pass | 0.046 |
| `Advisory_UpwardTrend_Warns` | Pass | 0.070 |
| `Advisory_DownwardTrend_Warns` | Pass | 0.063 |
| `Advisory_SteadyDemand_Silent` | Pass | 0.160 |
| `Advisory_ThresholdZero_DisablesTrend` | Pass | 0.066 |
| `Advisory_StockkeepingUnits_Noted` | Pass | 0.053 |

### 50204 GSO Safety Stock ROP Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `SafetyStock_MatchesFormula` | Pass | 0.067 |
| `SafetyStock_ItemServiceLevel_UsedWhenNoneGiven` | Pass | 0.104 |
| `SafetyStock_ExplicitServiceLevel_BeatsItem` | Pass | 0.077 |
| `SafetyStock_InvalidServiceLevel_FallsBackToSetup` | Pass | 0.087 |
| `SafetyStock_ApplyOffInSetup_NotWritten` | Pass | 0.080 |
| `SafetyStock_ApplyFalse_NotWritten` | Pass | 0.074 |
| `SafetyStock_Apply_WritesItem` | Pass | 0.077 |
| `SafetyStock_MakeToOrder_Skipped` | Pass | 0.077 |
| `SafetyStock_MakeToOrder_CalculatedWhenSkipOff` | Pass | 0.077 |
| `SafetyStock_NoLeadTime_SkipsWithResultCode` | Pass | 0.120 |
| `SafetyStock_Note_BothVary` | Pass | 0.083 |
| `SafetyStock_Note_DemandVaries` | Pass | 0.074 |
| `SafetyStock_Note_LeadTimeVaries` | Pass | 0.137 |
| `SafetyStock_NoVariability_NoBuffer` | Pass | 0.143 |
| `SafetyStock_IntermittentDemand_Warns` | Pass | 0.056 |
| `SafetyStock_Preview_NoWriteNoLog` | Pass | 0.080 |
| `SafetyStock_Log_RecordsCalculation` | Pass | 0.080 |
| `SafetyStock_LogHistoryOff_NoLog` | Pass | 0.110 |
| `SafetyStock_SkippedItem_Logged` | Pass | 0.053 |
| `SafetyStock_RoundUpOff_KeepsFraction` | Pass | 0.077 |
| `SafetyStock_Bulk_ProcessesFilteredEligibleItems` | Pass | 0.180 |
| `SafetyStock_Bulk_EmptyFilter_ReturnsZero` | Pass | 0.014 |
| `ReorderPoint_MatchesFormula` | Pass | 0.086 |
| `ReorderPoint_AddsStoredSafetyStock` | Pass | 0.093 |
| `ReorderPoint_OverrideBeatsStoredSafetyStock` | Pass | 0.084 |
| `ReorderPoint_IncludeSafetyStockOff_IgnoresIt` | Pass | 0.077 |
| `ReorderPoint_BlankPolicy_StampedFixedReorderQty` | Pass | 0.073 |
| `ReorderPoint_PolicyDefaultNotAllowed_StaysBlank` | Pass | 0.076 |
| `ReorderPoint_SetPolicyWhenNoneOff_StaysBlank` | Pass | 0.076 |
| `ReorderPoint_ExistingPolicy_Kept` | Pass | 0.113 |
| `ReorderPoint_ApplyOffInSetup_NotWritten` | Pass | 0.080 |
| `ReorderPoint_NoLeadTime_SkipsWithResultCode` | Pass | 0.080 |
| `ReorderPoint_InsufficientHistory_SkipsWithResultCode` | Pass | 0.050 |
| `ReorderPoint_BlockedItem_Skipped` | Pass | 0.080 |
| `ReorderPoint_ExcludedItem_Skipped` | Pass | 0.076 |
| `ReorderPoint_NonInventoryItem_Skipped` | Pass | 0.080 |
| `ReorderPoint_UnknownItem_ReturnsZero` | Pass | 0.010 |
| `ReorderPoint_Cap_ExplainedInNote` | Pass | 0.080 |
| `ReorderPoint_IgnoreMaxInventoryCap_NotCapped` | Pass | 0.080 |
| `ReorderPoint_PreviewWithOverride_NoWriteNoLog` | Pass | 0.080 |
| `ReorderPoint_Log_RecordsSafetyStockComponent` | Pass | 0.080 |
| `ReorderPoint_Bulk_ProcessesFilteredItems` | Pass | 0.120 |

### 50205 GSO EOQ Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `EOQ_WilsonValue` | Pass | 0.116 |
| `EOQ_MonthsCap_LimitsQuantity` | Pass | 0.080 |
| `EOQ_RoundUpOff_KeepsFiveDecimals` | Pass | 0.077 |
| `EOQ_OrderMultiple_RoundsUp` | Pass | 0.077 |
| `EOQ_MaximumOrderQty_Reduces` | Pass | 0.080 |
| `EOQ_MaximumOrderQtyWithMultiple_StaysOrderable` | Pass | 0.084 |
| `EOQ_MinimumOrderQty_Raises` | Pass | 0.083 |
| `EOQ_CostSource_StandardCost` | Pass | 0.123 |
| `EOQ_CostSource_UnitCost` | Pass | 0.107 |
| `EOQ_ZeroUnitCost_SkipsWithResultCode` | Pass | 0.073 |
| `EOQ_ZeroDemand_SkipsWithResultCode` | Pass | 0.044 |
| `EOQ_InsufficientHistory_SkipsWithResultCode` | Pass | 0.046 |
| `EOQ_BlockedItem_Skipped` | Pass | 0.084 |
| `EOQ_ExcludedItem_Skipped` | Pass | 0.080 |
| `EOQ_NonInventoryItem_Skipped` | Pass | 0.077 |
| `EOQ_Apply_WritesReorderQuantity` | Pass | 0.107 |
| `EOQ_PolicyDefaultNotAllowed_StaysBlank` | Pass | 0.076 |
| `EOQ_WriteTargetOrderMultiple_NoModifiers` | Pass | 0.080 |
| `EOQ_ApplyOffInSetup_NotWritten` | Pass | 0.080 |
| `EOQ_Preview_NoWriteNoLog` | Pass | 0.074 |
| `EOQ_Log_RecordsCalculation` | Pass | 0.090 |
| `EOQ_Bulk_ProcessesFilteredItems` | Pass | 0.137 |

### 50206 GSO Policy Advisor Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `Erratic_RecommendsFixedReorderQty` | Pass | 0.080 |
| `Intermittent_RecommendsLotForLot` | Pass | 0.070 |
| `Lumpy_RecommendsLotForLot` | Pass | 0.057 |
| `ShelfLife_RecommendsMaximumQty` | Pass | 0.077 |
| `ShelfLife_SettingOff_RecommendsFixedReorderQty` | Pass | 0.080 |
| `MaximumInventorySet_RecommendsMaximumQty` | Pass | 0.107 |
| `MakeToOrder_RecommendsOrder` | Pass | 0.087 |
| `InsufficientHistory_UnknownPattern` | Pass | 0.053 |
| `UnknownItem_InsufficientData` | Pass | 0.010 |
| `IneligibleItems_InsufficientData` | Pass | 0.137 |
| `AutoUpdateOff_PolicyNotWritten` | Pass | 0.067 |
| `AutoUpdateOn_WritesLotForLot` | Pass | 0.073 |
| `AutoUpdateOn_WritesMaximumQty` | Pass | 0.077 |
| `AutoUpdateOn_WritesFixedReorderQty` | Pass | 0.077 |
| `AutoUpdateOn_NeverFlipsToOrder` | Pass | 0.100 |
| `AutoUpdateOn_ApplyFalse_NotWritten` | Pass | 0.080 |
| `Thresholds_AreConfigurable` | Pass | 0.067 |
| `Preview_NoWriteNoLog` | Pass | 0.064 |
| `Log_RecordsAdvice` | Pass | 0.063 |
| `Log_ResultCodes_TellSkipsFromAdvice` | Pass | 0.210 |
| `Log_MakeToOrder_ResultCode` | Pass | 0.077 |
| `Bulk_AdvisesFilteredItems` | Pass | 0.154 |

### 50207 GSO Run All Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `RunForItem_WritesConsistentChain` | Pass | 0.143 |
| `RunForItem_LotForLotAdvice_BlocksPolicyDefault` | Pass | 0.097 |
| `RunForItem_AutoUpdate_WritesAdvisedPolicy` | Pass | 0.077 |
| `RunForItem_ApplyFalse_WritesNothing` | Pass | 0.130 |
| `RunForItem_UnknownItem_NoError` | Pass | 0.010 |
| `MaximumInventory_WrittenAndLogged` | Pass | 0.146 |
| `MaximumInventory_Unchanged_NotRewritten` | Pass | 0.176 |
| `MaximumInventory_SettingOff_NotWritten` | Pass | 0.143 |
| `MaximumInventory_SettingOff_KeepsCap` | Pass | 0.147 |
| `MaximumInventory_ReorderPointWriteOff_BuiltOnStoredReorderPoint` | Pass | 0.144 |
| `MaximumInventory_EOQWriteOff_UsesCalculatedEOQ` | Pass | 0.173 |
| `Proposals_ReorderPointWriteOff_MaximumBuiltOnStoredReorderPoint` | Pass | 0.176 |
| `Bulk_MultiSelection_ProcessesOnlySelectedItems` | Pass | 0.340 |
| `AdviseBulk_MultiSelection_ProcessesOnlySelectedItems` | Pass | 0.340 |
| `CalculatorBulks_MultiSelection_ProcessOnlySelectedItems` | Pass | 0.340 |
| `Bulk_ProcessesFilteredEligibleItems` | Pass | 0.390 |
| `Bulk_TypeFilterDoesNotSelectInventory` | Pass | 0.190 |
| `Bulk_BlockedFilterDoesNotSelectUnblocked` | Pass | 0.144 |
| `Bulk_ExcludeFilterDoesNotSelectIncluded` | Pass | 0.153 |
| `Bulk_ChangeCompanyScopeIsEmpty` | Pass | 0.163 |
| `Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit` | Pass | 0.387 |
| `Bulk_ApplyRequestedWithAllWritesDisabledDoesNotWriteOrCommit` | Pass | 0.293 |
| `Bulk_ApplyRequestedWithUpdatesDisabledStillLogs` | Pass | 0.160 |
| `RunBulk_MaximumInventoryCanBeOnlyItemWrite` | Pass | 0.147 |
| `RunBulkForItems_LogOnlyReachesCheckpoint` | Pass | 0.463 |
| `RunBulkForItems_LogOnlyAllSkippedDoesNotWriteOrCommit` | Pass | 0.160 |
| `RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity` | Pass | 0.510 |
| `Bulk_PreservesCrossColumnOrAndOtherFilterGroups` | Pass | 0.294 |
| `Bulk_TemporaryRecordCanSupplyTheCallerFilter` | Pass | 0.233 |
| `Bulk_MarkedScopeWithOnlyOneEligibleItem` | Pass | 0.360 |
| `Proposals_CarryCurrentAndProposedValues` | Pass | 0.153 |
| `Proposals_WriteAndLogNothing` | Pass | 0.140 |
| `Proposals_UncalculableItem_NotSelected` | Pass | 0.046 |
| `Proposals_MaximumQty_OrderUpToLevelNotCappedByOldMaximum` | Pass | 0.190 |
| `Proposals_AdvisedMaximumQty_AutoUpdateOff_MatchApply` | Pass | 0.153 |
| `Proposals_AutoUpdateOn_AdvisedAwayFromMaximumQty_MatchApply` | Pass | 0.096 |
| `Proposals_LeaveOutIneligibleItems` | Pass | 0.350 |
| `Proposals_RebuildReplacesLines` | Pass | 0.280 |
| `ApplySelected_AppliesOnlySelectedLines` | Pass | 0.270 |
| `ApplySelected_ReusedItemNumberDoesNotApproveReplacement` | Pass | 0.243 |
| `ApplySelected_DuplicateIdentitiesCountAndApplyOnce` | Pass | 0.200 |
| `ApplySelected_NumberOnlyProposalIsSupported` | Pass | 0.140 |

### 50208 GSO Planning Provider Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `AtSKU_NoRealSKU_SuppliesCalculatedValues` | Pass | 0.077 |
| `AtSKU_RealSKU_LeftAlone` | Pass | 0.080 |
| `AtSKU_ProviderDisabled_ItemValues` | Pass | 0.077 |
| `AtSKU_UncalculableItem_FailsOpen` | Pass | 0.056 |
| `ReorderQty_OrderMultipleTarget_NotSupplied` | Pass | 0.076 |
| `Miss_RememberedUntilCacheCleared` | Pass | 0.073 |
| `SetupSaved_CachedValuesDropped` | Pass | 0.080 |
| `WorkDateMoved_CachedValuesDropped` | Pass | 0.080 |
| `ItemModified_CachedValuesDropped` | Pass | 0.113 |
| `ItemNoLongerExcluded_MissForgotten` | Pass | 0.083 |
| `MakeToOrderItem_FailsOpen` | Pass | 0.080 |
| `BlockedItem_FailsOpen` | Pass | 0.080 |
| `UnknownItem_FailsOpen` | Pass | 0.010 |
| `Log_OneEntryPerFreshComputation` | Pass | 0.083 |
| `Log_HistoryOff_NoLog` | Pass | 0.073 |
| `SuppliedValues_NeverWrittenToItem` | Pass | 0.080 |

### 50209 GSO Lifecycle Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `JobQueue_SafetyStock_RunsOnlySafetyStock` | Pass | 0.197 |
| `JobQueue_ReorderPoint_RunsOnlyReorderPoint` | Pass | 0.184 |
| `JobQueue_EOQ_RunsOnlyEOQ` | Pass | 0.230 |
| `JobQueue_Advisor_RunsOnlyAdvisor` | Pass | 0.180 |
| `JobQueue_Advisor_LogsWhenAutoUpdateIsDisabled` | Pass | 0.177 |
| `JobQueue_BlankParameter_RunsAll` | Pass | 0.187 |
| `JobQueue_AllParameter_RunsAll` | Pass | 0.240 |
| `JobQueue_All_UsesEnabledUpdatesWithLoggingOff` | Pass | 0.270 |
| `JobQueue_UnknownParameter_ErrorsAndWritesNothing` | Fail | 0.207 |
| `JobQueue_Parameter_TrimmedAndCaseInsensitive` | Pass | 0.187 |
| `Upgrade_MovesJobQueueEntriesToNewCodeunitId` | Pass | 0.187 |
| `Upgrade_MaxInvTrendDefaults_FillsBlanks` | Pass | 0.020 |
| `Upgrade_MaxInvTrendDefaults_KeepsChosenThreshold` | Pass | 0.013 |
| `Upgrade_MaxInvTrendDefaults_NoSetup_CreatesNothing` | Pass | 0.014 |
| `FreshInstall_MarksEveryUpgradeStepDone` | Pass | 0.013 |
| `Install_LogAllowedForRetentionPolicies` | Pass | 0.017 |
| `Install_SetupListedUnderManualSetup` | Pass | 1.080 |
| `Setup_GetSetup_CreatesDefaults` | Pass | 0.010 |
| `Setup_GetSetup_KeepsOneRecord` | Pass | 0.010 |
| `Permissions_UserCanRunEveryCodeunitAndPage` | Pass | 0.034 |
| `Permissions_UserReadsSetupAndLogOnly` | Pass | 0.010 |
| `Permissions_AdminManagesSetupAndLog` | Pass | 0.010 |

### 50210 GSO Page Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `ItemCardAction_CalculateSafetyStock` | Pass | 0.166 |
| `ItemCardAction_CalculateReorderPoint` | Pass | 0.140 |
| `ItemCardAction_CalculateEOQ` | Pass | 0.137 |
| `ItemCardAction_CalculateEOQ_ExplainsSkip` | Pass | 0.137 |
| `ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation` | Fail | 0.183 |
| `ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite` | Fail | 0.133 |
| `ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation` | Fail | 0.133 |
| `ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation` | Fail | 0.130 |
| `ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber` | Fail | 0.136 |
| `ItemCardAction_AdvisePolicy_RechecksBlockedItem` | Pass | 0.140 |
| `ItemCardAction_RunAll` | Pass | 0.170 |
| `ItemCardAction_ViewLog_FilteredToItem` | Pass | 0.243 |
| `ItemCardFields_PlanningFields_Saved` | Pass | 0.050 |
| `ItemList_CalculateAll_UsesListFilter` | Fail | 2.810 |
| `ItemList_CalculateAll_BlockedViewHasNoEligibleItems` | Pass | 0.687 |
| `ItemList_CalculateAll_AppliesOnlyEnabledValues` | Pass | 0.696 |
| `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` | Fail | 4.236 |
| `ItemList_CalculateAll_Declined_WritesNothing` | Fail | 0.560 |
| `ItemList_AdvisePolicy_UsesListFilter` | Fail | 0.830 |
| `ItemList_AdvisePolicy_AutoUpdateDeclined` | Fail | 0.713 |
| `ItemList_AdvisePolicy_LogOnlyConfirmed` | Fail | 0.584 |
| `ItemList_AdvisePolicy_LogOnlyDeclined` | Fail | 0.553 |
| `ItemList_AdvisePolicy_ApplyOnlyReportsUpdates` | Fail | 0.630 |
| `ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode` | Fail | 0.650 |
| `ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible` | Fail | 0.603 |
| `ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems` | Fail | 0.704 |
| `ItemList_OpensWorksheet` | Pass | 0.397 |
| `Worksheet_LoadItems_OneLinePerItem` | Pass | 0.310 |
| `Worksheet_LoadItems_Cancelled_NoLines` | Pass | 0.050 |
| `Worksheet_SelectAllAndClearSelection` | Pass | 0.183 |
| `Worksheet_ApplySelected_OnlySelectedAndRefreshed` | Pass | 0.350 |
| `Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation` | Fail | 0.257 |
| `Worksheet_ApplySelected_NothingSelected_NoQuestion` | Pass | 0.177 |
| `Worksheet_OpensLogAndSetup` | Pass | 0.100 |
| `Setup_ChangesSaved` | Pass | 0.070 |
| `Setup_OpensWithoutRecord_CreatesIt` | Pass | 0.050 |
| `Setup_CreateJobQueueEntry_OnHoldNightlyAll` | Pass | 0.186 |
| `Setup_OpensWorksheetAndLog` | Pass | 0.100 |
| `Setup_AboutLinkOpensWebsite` | Pass | 0.063 |
| `CalculationLog_IsReadOnly` | Pass | 0.057 |

### 50211 GSO Permission Tests

| Compiled procedure | Result | Seconds |
| --- | --- | ---: |
| `Planner_RunAll_WritesAndLogs` | Pass | 0.474 |
| `Planner_DynamicProvider_Logs` | Pass | 0.157 |

**End of Phase 5.3 automated regression report.**

