# GMSOFT Inventory Planning | M01 implementation

**Phase 4.1 · P0 Critical · 2026-12-05T21:41:45Z**

**CONDITIONAL PASS.** M01 is implemented and both projects build against the captured BC29 dependencies. The analyzer comparison found zero new diagnostics. Runtime acceptance remains pending execution in an explicitly authorized isolated BC29 environment and independent review.

## Root cause and correction

The Item List counted its selected or filtered rows before prompting for approval. The five bulk methods and the proposal builder then called `SetRange` for Type, Blocked, and GSO Exclude From Planning in the caller's active filter group. Each call could replace a filter on the same field. A view filtered to blocked items could therefore produce a count of blocked items and process unblocked items. Bulk policy advice could apply automatic policy changes without an approval prompt.

The Item List takes the native marked selection when `SetSelectionFilter` supplies marks. An unmarked cursor continues to use the complete filtered view, as does the client's all-visible selection when it supplies no marks. `CollectBulkItemIds` copies the caller record with its filter groups, sort order, and marks. It evaluates inventory type, unblocked status, and planning exclusion on each record in that view, preserving same-field filters and the cross-column OR in filter group `-1`. The result is an ordered list of immutable Item `SystemId` values. The bulk methods use the session company's Item and planning data. A view explicitly bound to another company resolves to an empty scope.

The Item List calculates the confirmation count from that list and passes the same list to execution after approval. Automatic policy updates require a default-No confirmation for the frozen eligible count. With automatic updates off, advice logs recommendations with `Apply = false`. Empty scopes exit before a confirmation or calculation. Declining confirmation exits before the calculated Item or log paths.

The five bulk processors iterate only the frozen identities. Immediately before a calculation can write to Item or the calculation log, `GetEligibleBulkItem` reloads the Item by `SystemId` using `IsolationLevel::UpdLock` and checks all three bulk eligibility fields. Missing and newly ineligible Items are skipped before dispatch. This read protects the checked Item within the calculation transaction, including the existing per-item lookups by number. Each bulk loop continues its frozen list after the existing 100-processed-item checkpoint. Worksheet preview uses the same identity and eligibility rules with a committed read. It records each Item `SystemId` in the temporary proposal so reuse of an Item No. cannot redirect Apply Selected to a replacement. The worksheet freezes its eligible selected identities before its apply confirmation and rechecks each on apply. The public `ApplySelected` procedure still accepts caller-created proposal rows identified by Item No. and resolves those rows to current-company identities before applying them.

| Case | Before M01 | With M01 |
| --- | --- | --- |
| Filters on Type, Blocked, or Exclude | Bulk eligibility replaced filters in the active group. | Eligibility intersects the original view and its marks. |
| Selected, filtered, or all-visible Item List rows | The prompt counted the live view. The bulk method queried the view again after approval. | The prompt and execution use a single eligible identity list. Marks bound explicit selections, and an unmarked cursor uses the filtered view. |
| Empty or declined run | A count could describe ineligible records. Apply could subsequently target an eligible record outside the view. | Empty scopes report zero eligibility. Declined approvals produce zero Item or calculation-log writes. |
| Eligibility changes around confirmation or a checkpoint | Iteration depended on a live filtered record set. | Later additions and newly eligible records cannot enter the frozen list. Missing and newly ineligible identities are skipped at execution. |
| Bulk policy auto-update | The Item List could write policies when auto-update was enabled without asking. | The Item List requests explicit approval before auto-update. Log-only advice uses the same scope. |
| Worksheet proposals and apply | Preview repeated the filter replacement and Apply Selected resolved rows by Item No. | Preview uses the shared scope. Selected proposals are bound to Item `SystemId` through confirmation and apply. |

## BC29 evidence

- The cached Microsoft Base Application `29.0.54011.56136` contains page 31 **Item List** on the non-temporary Item table and uses native `CurrPage.SetSelectionFilter`. Table 27 has `"No."` as its primary key. Inspection covered the relevant planning-field validation and Item modify path. The native record metadata and signatures were also checked by compiling with the cached symbols. [Microsoft Learn on page selection](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-setselectionfilter-method)
- Microsoft Learn documents the cursor's primary-key filter in group 0, copied filter groups and marks for multi-selection, and the all-selected case without marks. It also documents `Record.Copy`, filter-group intersection, and the OR behavior in group `-1`. [Record.Copy](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copy-method?wt.mc_id=DX-MVP-5004336) · [Record.FilterGroup](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-filtergroup-method)
- `SystemId` provides immutable record identity. Execution uses `GetBySystemId` and record-instance read isolation. The code rechecks eligibility after the lookup because resolving an identity does not apply the original view's filters. [Item identity and system fields](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-system-fields#systemid) · [Get and GetBySystemId](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-get-find-and-next-methods) · [Record-instance isolation](https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-read-isolation)
- The three requested MCP services were used for read-only evidence. Microsoft Learn supplied platform documentation, BC Code Intelligence supplied workspace-scoped expert and topic lookups, and GitHub supplied the pinned commit plus the original Item List extension. The local worktree and locally cached BC29 package supplied the implementation baseline. [Pinned GitHub commit](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/commit/0e619d94ecba24dddf4f543b2b2465a5c0c49504) · [Original Item List extension](https://github.com/grigoriosmavrogeorgis/bc-inventory-planning/blob/0e619d94ecba24dddf4f543b2b2465a5c0c49504/app/src/PageExtensions/GSOItemListExt.PageExt.al)

## Changed files and procedures

| File | M01 change |
| --- | --- |
| `app/src/Codeunits/GSORunAll.Codeunit.al` | `RunBulk`, `RunBulkForItems`, `CollectBulkItemIds`, `GetEligibleBulkItem`, and `IsBulkEligible` define and execute the shared scope. `BuildProposals` and `InitProposal` carry the Item identity. `ApplySelected`, `CollectSelectedProposalItemIds`, and `ApplySelectedItems` freeze and execute the worksheet scope. |
| `app/src/Codeunits/GSOSafetyStock.Codeunit.al` | `CalculateBulk` iterates and rechecks the captured scope. |
| `app/src/Codeunits/GSOReorderPoint.Codeunit.al` | `CalculateBulk` iterates and rechecks the captured scope. |
| `app/src/Codeunits/GSOEOQ.Codeunit.al` | `CalculateBulk` iterates and rechecks the captured scope. |
| `app/src/Codeunits/GSOPolicyAdvisor.Codeunit.al` | `AdviseBulk` and `AdviseBulkForItems` use the captured scope. `AutoUpdateEnabled` supplies the Item List's apply decision. |
| `app/src/PageExtensions/GSOItemListExt.PageExt.al` | `GetScope` preserves the native marked selection or filtered list view. `GSORunAllBulk.OnAction` and `GSOAdviseBulk.OnAction` capture the eligible count before their approval paths. |
| `app/src/Pages/GSOPlanningWorksheet.Page.al` | `ApplySelected.OnAction` confirms the frozen eligible selection. `RefreshCurrentValues` refreshes using the Item identity. |
| `app/src/Tables/GSOPlanningProposal.Table.al` | Added `"Item SystemId"` to the existing temporary buffer. |
| `app/Translations/Inventory Planning.*.xlf` | Added the policy confirmation and empty-scope messages to the generated catalogue and the six maintained locales. |
| `test/src/GSOPageTests.Codeunit.al` | Added five tests and strengthened the existing filtered Run All, cancellation, and policy auto-update tests. |
| `test/src/GSORunAllTests.Codeunit.al` | Added eight tests for collisions, filter groups, temporary filter carriers, marks, and worksheet identity compatibility. |

## Regression coverage

The test project contains **249** test procedures, including **13 added**. The assertions below describe the compiled fixtures. They are awaiting BC29 execution.

| Required case | Fixture and asserted result |
| --- | --- |
| Type filter collision | `Bulk_TypeFilterDoesNotSelectInventory` uses a Service-only view. Each of the five bulk paths returns zero, previews return zero rows, and the eligible outsider's row version and log count are preserved. |
| Blocked filter collision | `Bulk_BlockedFilterDoesNotSelectUnblocked` checks the five bulk paths and previews with Blocked = true. `ItemList_CalculateAll_BlockedViewHasNoEligibleItems` exercises the page's empty-scope behavior. |
| Exclude filter collision | `Bulk_ExcludeFilterDoesNotSelectIncluded` checks the five bulk paths and previews with GSO Exclude From Planning = true. |
| Single cursor | `ItemList_CalculateAll_UsesListFilter` positions the cursor on one row and asserts the count and writes for the two eligible rows in the filtered view. |
| Explicit multiple selection | Existing `Bulk_MultiSelection_ProcessesOnlySelectedItems`, `AdviseBulk_MultiSelection_ProcessesOnlySelectedItems`, and `CalculatorBulks_MultiSelection_ProcessOnlySelectedItems` cover the native marked-record representation for all five paths. New `Bulk_MarkedScopeWithOnlyOneEligibleItem` also verifies proposal building and preservation of the marks when only one marked identity qualifies. |
| All visible records | `ItemList_CalculateAll_UsesListFilter` exercises the full-view branch, including a visible ineligible record and an outsider. The real BC29 client select-all gesture still requires a runtime check. |
| Cancelled confirmation | `ItemList_CalculateAll_Declined_WritesNothing` and `ItemList_AdvisePolicy_AutoUpdateDeclined` assert the count and zero calculation-log or planning changes when the prompt is declined. |
| More than 100 items across a checkpoint | `ItemList_CalculateAll_FreezesScopeAcrossCheckpoint` approves 102 eligible identities, changes two Items in the confirmation handler, and asserts 101 processed plus a write and four log entries for the tail Item after the first checkpoint. |
| Item becoming ineligible after confirmation | The checkpoint fixture blocks one approved Item and unblocks an Item outside the frozen scope in the confirmation handler. `Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation` covers the same recheck on the worksheet. |
| No Item or calculation-log writes outside approved identities | The collision fixtures assert an unchanged outsider row version and zero new log entries. The checkpoint fixture asserts 404 entries for the 101 processed identities and zero entries for the two eligibility changes. `ApplySelected_ReusedItemNumberDoesNotApproveReplacement` verifies zero writes and logs against a replacement with the original Item No. |
| Policy advisor automatic update confirmation | `ItemList_AdvisePolicy_UsesListFilter` confirms and applies one policy. `ItemList_AdvisePolicy_AutoUpdateDeclined` checks cancellation. `ItemList_AdvisePolicy_LogOnlyDoesNotConfirm` checks the recommendation-only path. |
| Legitimate filtered batches | `Bulk_PreservesCrossColumnOrAndOtherFilterGroups` checks an Item No. filter in group 0 together with the Description-or-Type filter in group `-1`. `Bulk_TemporaryRecordCanSupplyTheCallerFilter` checks a same-company temporary filter carrier. `ApplySelected_NumberOnlyProposalIsSupported` checks a legacy programmatic worksheet caller. The existing eligible filtered and worksheet apply tests are included in the build. |

## Compilation, analyzers, and test execution

Compiler `18.1.43.24897` ran from the local AL Language extension. Each build used a private temporary copy of the project and package cache. The final test package compiled against the production package built from the same M01 source. The final compiler inputs were verified by SHA-256 for all 28 production and 12 test AL files.

| Project | Baseline | M01 result | Analyzers |
| --- | --- | --- | --- |
| Inventory Planning | Exit 0. 0 errors, 0 warnings, 9 informational diagnostics. | Exit 0. Identical diagnostics. | CodeCop, UICop, AppSourceCop with the repository rule set and cached baseline, ALCops LinterCop. |
| Inventory Planning Tests | Exit 0. 0 errors, 0 warnings, 1 informational diagnostic. | Exit 0. Identical diagnostics. | CodeCop, UICop, ALCops LinterCop. |

Inherited informational diagnostics were `LC0098` (6 event subscriber names), `LC0099` (3 unused event parameters), and `LC0088` (1 option-type usage in tests). The repository XLIFF check passed for all six locale files with 308 units each, zero missing targets, and zero malformed translations.

The production BC29 symbols were Application and Business Foundation `29.0.54011.55407`, Base Application `29.0.54011.56136`, System Application `29.0.54011.55588`, and System `29.0.55857.0`. The test build used Any, Application Test Library, Library Assert, and the transitive Business Foundation Test Libraries and Library Variable Storage at `29.0.54011.55407`. The locally cached **Permissions Mock `29.1.57326.58275`** supplied the test dependency declared with a minimum of `29.0.0.0`. These versions were used in both builds.

| Final package | SHA-256 |
| --- | --- |
| Inventory Planning 2.0.0.0 | `76c741e818f391687924196caf422d642b3445586b4c8c5b87040d26f6955710` |
| Inventory Planning Tests 2.0.0.0 | `af040b014c0028ef6114cdbe12425a2fe3f96fdaa81e60694c128f905a876afd` |

**Zero runtime tests executed.** An explicitly authorized isolated BC29 test environment was unavailable for this task. All 249 compiled tests remain outstanding. Runtime acceptance also requires the native client gestures for nonadjacent marks and all-visible selection, plus cross-session eligibility changes around the transaction checkpoint. The checkpoint regression declares `TransactionModel::AutoCommit` and should run with function isolation to roll back test data, or in a disposable test company. Build logs and binary packages are in the local scratch directory `%TEMP%\${tmp}\build-validated`.

## Remaining risks and dependencies

- Runtime acceptance requires the authorized BC29 runner and real client checks. In particular, verify the interaction of `UpdLock`, eligibility edits from a second session, and the commit boundary on a representative planner workload.
- M10 can use the ordered identity list as the input to a durable run and checkpoint. A separate invocation currently evaluates its supplied scope again.
- M24 can add material-change review and distinguish items visited from actual field changes. The worksheet already carries the item identity and continues to calculate live values when applying an approved proposal.
- The permissions mock version above is the dependency used by the local test build. Independent validation should use the corresponding test-library packages in the target BC29 environment.

## Repository verification

The workspace resolved to `C:/GMSOFT/OneDrive - Gmsoft/GMSOFT-ISV/10-AppSource-Live/Free/Inventory Planning/source`. The baseline snapshot at **2026-12-05T21:20:27.348Z** captured the index, binary staged and unstaged diffs, porcelain status, and raw SHA-256 for **166** existing files, including ignored package and cache files. All **45 of 45** AL fingerprints matched both audit ledgers before edits.

| Measure | SHA-256 or Git object ID |
| --- | --- |
| Branch and HEAD | `main` · `0e619d94ecba24dddf4f543b2b2465a5c0c49504` |
| Git index file | `6dc651814aaf762cb463112c63cb0b09e2901e3d71734254c7b7fd92c91b7447` |
| Git index entries | `9ae78f571aef4cb3ddd2ebf5b8912905e0b5c85f5f2f378ecb3cb71d528486f7` |
| Staged diff at baseline and delivery | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` · 0 bytes |
| Unstaged baseline diff | `f9dadfb4b5b257fe79ea7e9aad54a7a01c6b6eedb5b3844b68281a5a2b872e99` · 107,064 bytes |
| Unstaged implementation diff | `989d331bffb67de8c20051202183797621882567180be78312928221efd3184e` · 174,799 bytes |
| Baseline porcelain status | `3e066bc1e31571ee093e275902b3bdd70ad92d0cdcba920d68ec6e85092cccfa` |
| M01 porcelain status before the report | `1364ac138c3c1708428f3f1afb0de83d04bc73bd754be752d884931109bc9224` |

The pre-delivery comparison verified the same branch, HEAD, index and staged diff. The working-tree delta comprises ten AL files and seven XLIFF files. The other **149** original files are byte-identical, including **35** original AL files and all existing audits. The two baseline tracked deletions and 16 existing untracked files are preserved. The added XLIFF units were stripped in memory to verify the remaining bytes against the original fingerprints. Object declarations and existing public procedure signatures in the modified AL matched the baseline. `git diff --check` passed. The final workspace adds this single report alongside the M01 changes.

The master input hash was `fdfc0de3438d3047fc1f5c651a2eaad49d2b729531c395421d310495054f44ed`. The Phase 3 verification input hash was `69e20be4943abc23d4305bb680f27935b0b8f97a70e62714bdf02af9dc18966e`. [Master audit](GMSOFT-Inventory-Planning-Master-Audit-2026-12-05.md) · [Phase 3 source verification](Inventory-Planning-Product-Audit-Codex-Phase3-Verification-2026-12-05-205939.md)

## Acceptance checklist

- [x] Workspace, HEAD, index, Git status, pre-existing changes and file fingerprints captured. All 45 AL hashes match Phase 3 and the master ledger before implementation.
- [x] Item List and caller filters and marks are carried into a shared eligible Item snapshot. The approval count uses the frozen identities.
- [x] All five bulk paths and worksheet build and apply use that identity scope. Item eligibility is rechecked before write-capable execution.
- [x] Interactive bulk policy writes require confirmation. Source and test review covers cancelled runs and excluded identities.
- [x] Existing object declarations, manifests, dependencies, and public signatures verified against the captured baseline.
- [x] Production and affected tests compile with the configured analyzers. Regression coverage is present for each requested case.
- [ ] Run the compiled tests and verify native client selection and concurrent eligibility changes in an explicitly authorized isolated BC29 environment.
- [ ] Independent review of M01.

**M01 verdict: CONDITIONAL PASS.** The submitted change set is ready for independent source review. Runtime acceptance is open.

