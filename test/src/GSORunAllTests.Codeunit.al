namespace GMSoft.InventoryPlanning.Test;

using GMSoft.InventoryPlanning;
using Microsoft.Inventory.Item;
using System.Environment;
using System.TestLibraries.Utilities;

/// <summary>
/// Run All, bulk runs, worksheet proposals and Apply Selected.
/// The smooth item sells 9 and 11 units on alternate days for the whole
/// 90-day window: average exactly 10 a day, so demand during the 7-day
/// fallback lead time is exactly 70 and the advisor classifies it Smooth.
/// </summary>
codeunit 50207 "GSO Run All Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        TestLib: Codeunit "GSO Test Library";

    local procedure CreateSmoothItem(var Item: Record Item)
    begin
        TestLib.CreateItem(Item);
        TestLib.AddSales(Item."No.", 0, 89, 1, 9, 11);
    end;

    local procedure SetMaximumQtyPolicy(var Item: Record Item; MaximumInventory: Decimal)
    begin
        Item."Reordering Policy" := Item."Reordering Policy"::"Maximum Qty.";
        Item."Maximum Inventory" := MaximumInventory;
        Item.Modify(false);
    end;

    /// <summary>
    /// Three items in the filter with the first and last marked, the way the
    /// Item List hands over a multi-selection of rows that are not next to
    /// each other: marks plus MarkedOnly. The middle item must stay untouched.
    /// </summary>
    local procedure SelectFirstAndLast(var ItemFilter: Record Item; var Item1: Record Item; var Item2: Record Item; var Item3: Record Item)
    begin
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        CreateSmoothItem(Item3);
        ItemFilter.SetFilter("No.", '%1|%2|%3', Item1."No.", Item2."No.", Item3."No.");
        ItemFilter.Get(Item1."No.");
        ItemFilter.Mark(true);
        ItemFilter.Get(Item3."No.");
        ItemFilter.Mark(true);
        ItemFilter.MarkedOnly(true);
    end;

    local procedure SetReorderPointWrite(WriteReorderPoint: Boolean)
    var
        Setup: Record "GSO Setup";
    begin
        Setup.GetSetup();
        Setup."Apply Reorder Point" := WriteReorderPoint;
        Setup.Modify(false);
    end;

    local procedure CountMaxInventoryLogs(ItemNo: Code[20]): Integer
    var
        LogEntry: Record "GSO Calculation Log";
    begin
        LogEntry.SetRange("Item No.", ItemNo);
        LogEntry.SetRange("Calculation Type", LogEntry."Calculation Type"::"Maximum Inventory");
        exit(LogEntry.Count());
    end;

    [Test]
    procedure RunForItem_WritesConsistentChain()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.IsTrue(Item."Safety Stock Quantity" > 0, 'Safety stock written');
        Assert.AreEqual(70 + Item."Safety Stock Quantity", Item."Reorder Point", 'ROP = demand during lead time + the safety stock written in the same run');
        Assert.IsTrue(Item."Reorder Quantity" > 0, 'EOQ written');
        Assert.AreEqual(Item."Reordering Policy"::"Fixed Reorder Qty.", Item."Reordering Policy", 'Smooth advice allows the Fixed Reorder Qty. default');
        Assert.AreEqual(0, Item."Maximum Inventory", 'No Maximum Inventory for Fixed Reorder Qty.');
    end;

    [Test]
    procedure RunForItem_LotForLotAdvice_BlocksPolicyDefault()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        TestLib.CreateItemWithDailySales(Item); // ADI 3: Intermittent, Lot-for-Lot advice

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::" ", Item."Reordering Policy", 'ROP/EOQ must not stamp a policy the advisor contradicts');
        Assert.IsTrue(Item."Reorder Point" > 0, 'The reorder point is still written');
    end;

    [Test]
    procedure RunForItem_AutoUpdate_WritesAdvisedPolicy()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Auto-Update Policy" := true;
        Setup.Modify(false);
        TestLib.CreateItemWithDailySales(Item);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::"Lot-for-Lot", Item."Reordering Policy", 'The advised policy is written');
    end;

    [Test]
    procedure RunForItem_ApplyFalse_WritesNothing()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        RunAll.RunForItem(Item."No.", false);

        Item.Get(Item."No.");
        Assert.AreEqual(0, Item."Safety Stock Quantity", 'No safety stock');
        Assert.AreEqual(0, Item."Reorder Point", 'No reorder point');
        Assert.AreEqual(0, Item."Reorder Quantity", 'No EOQ');
    end;

    [Test]
    procedure RunForItem_UnknownItem_NoError()
    var
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();

        RunAll.RunForItem('GSO-NO-SUCH-ITEM', true);
    end;

    [Test]
    procedure MaximumInventory_WrittenAndLogged()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reorder Point" + Item."Reorder Quantity", Item."Maximum Inventory", 'Order-up-to level');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", LogEntry."Calculation Type"::"Maximum Inventory", LogEntry), 'Logged');
        Assert.AreEqual(Item."Reorder Point", LogEntry."Raw Result", 'Raw Result holds the ROP component');
        Assert.AreEqual(Item."Maximum Inventory", LogEntry.Result, 'Result');
        Assert.AreEqual(0, LogEntry."Previous Value", 'Previous value');
    end;

    [Test]
    procedure MaximumInventory_Unchanged_NotRewritten()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);

        RunAll.RunForItem(Item."No.", true);
        RunAll.RunForItem(Item."No.", true);

        Assert.AreEqual(1, CountMaxInventoryLogs(Item."No."), 'A second run with the same values writes and logs nothing new');
    end;

    [Test]
    procedure MaximumInventory_SettingOff_NotWritten()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Apply Maximum Inventory" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(0, Item."Maximum Inventory", 'Apply Maximum Inventory off must not write');
    end;

    [Test]
    procedure MaximumInventory_SettingOff_KeepsCap()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Apply Maximum Inventory" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 50);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(50, Item."Reorder Point", 'When the run does not rewrite the maximum, the cap at the existing one still holds');
        Assert.AreEqual(50, Item."Maximum Inventory", 'Maximum untouched');
    end;

    [Test]
    procedure MaximumInventory_ReorderPointWriteOff_BuiltOnStoredReorderPoint()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        SetReorderPointWrite(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);
        Item."Reorder Point" := 500;
        Item.Modify(false);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(500, Item."Reorder Point", 'The reorder point is not written');
        Assert.IsTrue(Item."Reorder Quantity" > 0, 'EOQ written');
        Assert.AreEqual(500 + Item."Reorder Quantity", Item."Maximum Inventory", 'Maximum Inventory sits on the stored reorder point, not the unwritten calculated one');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", LogEntry."Calculation Type"::"Maximum Inventory", LogEntry), 'Logged');
        Assert.AreEqual(500, LogEntry."Raw Result", 'The log shows the reorder point actually used');
    end;

    [Test]
    procedure MaximumInventory_EOQWriteOff_UsesCalculatedEOQ()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        EOQCalc: Codeunit "GSO EOQ";
        RunAll: Codeunit "GSO Run All";
        ResultCode: Enum "GSO Result Code";
        ExpectedEOQ: Decimal;
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Apply EOQ" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);
        EOQCalc.CalculatePreview(Item, ResultCode, ExpectedEOQ);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(0, Item."Reorder Quantity", 'The EOQ is not written');
        Assert.IsTrue(Item."Reorder Point" > 0, 'The reorder point is written');
        Assert.AreEqual(Item."Reorder Point" + ExpectedEOQ, Item."Maximum Inventory", 'The order-up-to level still uses the calculated EOQ as the order size');
    end;

    [Test]
    procedure Proposals_ReorderPointWriteOff_MaximumBuiltOnStoredReorderPoint()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        SetReorderPointWrite(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);
        Item."Reorder Point" := 500;
        Item.Modify(false);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        TempProposal.FindFirst();
        Assert.AreNotEqual(500, TempProposal."Proposed Reorder Point", 'The calculated reorder point differs from the stored one');
        Assert.AreEqual(500 + TempProposal."Proposed EOQ", TempProposal."Proposed Maximum Inventory", 'The preview builds the maximum on the reorder point that stays stored');

        RunAll.ApplySelected(TempProposal);

        Item.Get(Item."No.");
        Assert.AreEqual(TempProposal."Proposed Maximum Inventory", Item."Maximum Inventory", 'Apply writes the maximum the worksheet showed');
    end;

    [Test]
    procedure Bulk_MultiSelection_ProcessesOnlySelectedItems()
    var
        Item1, Item2, Item3 : Record Item;
        ItemFilter: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        SelectFirstAndLast(ItemFilter, Item1, Item2, Item3);

        Assert.AreEqual(2, RunAll.RunBulk(ItemFilter, true), 'Only the two selected items');

        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        Item3.Get(Item3."No.");
        Assert.IsTrue(Item1."Reorder Point" > 0, 'First selected item written');
        Assert.IsTrue(Item3."Reorder Point" > 0, 'Second selected item written');
        Assert.AreEqual(0, Item2."Reorder Point", 'The unselected item in between is untouched');
        Assert.AreEqual(0, TestLib.CountLog(Item2."No."), 'Nor logged');
    end;

    [Test]
    procedure AdviseBulk_MultiSelection_ProcessesOnlySelectedItems()
    var
        Item1, Item2, Item3 : Record Item;
        ItemFilter: Record Item;
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
    begin
        TestLib.InitSetup();
        SelectFirstAndLast(ItemFilter, Item1, Item2, Item3);

        Assert.AreEqual(2, PolicyAdvisor.AdviseBulk(ItemFilter, true), 'Only the two selected items');
        Assert.AreEqual(0, TestLib.CountLog(Item2."No."), 'The unselected item in between is not advised');
    end;

    [Test]
    procedure CalculatorBulks_MultiSelection_ProcessOnlySelectedItems()
    var
        Item1, Item2, Item3 : Record Item;
        ItemFilter: Record Item;
        SafetyStockCalc: Codeunit "GSO Safety Stock";
        ReorderPointCalc: Codeunit "GSO Reorder Point";
        EOQCalc: Codeunit "GSO EOQ";
    begin
        TestLib.InitSetup();
        SelectFirstAndLast(ItemFilter, Item1, Item2, Item3);

        Assert.AreEqual(2, SafetyStockCalc.CalculateBulk(ItemFilter, 0, true), 'Safety stock: only the two selected items');
        Assert.AreEqual(2, ReorderPointCalc.CalculateBulk(ItemFilter, true), 'Reorder point: only the two selected items');
        Assert.AreEqual(2, EOQCalc.CalculateBulk(ItemFilter, true), 'EOQ: only the two selected items');

        Item2.Get(Item2."No.");
        Assert.AreEqual(0, Item2."Safety Stock Quantity", 'Unselected item: no safety stock');
        Assert.AreEqual(0, Item2."Reorder Point", 'Unselected item: no reorder point');
        Assert.AreEqual(0, Item2."Reorder Quantity", 'Unselected item: no EOQ');
    end;

    [Test]
    procedure Bulk_ProcessesFilteredEligibleItems()
    var
        Item1, Item2, Blocked : Record Item;
        ItemFilter: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        CreateSmoothItem(Blocked);
        Blocked.Blocked := true;
        Blocked.Modify(false);
        ItemFilter.SetFilter("No.", '%1|%2|%3', Item1."No.", Item2."No.", Blocked."No.");

        Assert.AreEqual(2, RunAll.RunBulk(ItemFilter, true), 'Blocked items are left out');

        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        Assert.IsTrue(Item1."Reorder Point" > 0, 'First item written');
        Assert.IsTrue(Item2."Reorder Point" > 0, 'Second item written');
    end;

    [Test]
    procedure Bulk_TypeFilterDoesNotSelectInventory()
    var
        ItemFilter, ServiceItem, InventoryItem : Record Item;
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(ServiceItem);
        ServiceItem.Type := ServiceItem.Type::Service;
        ServiceItem.Modify(false);
        CreateSmoothItem(InventoryItem);
        ItemFilter.SetFilter("No.", '%1|%2', ServiceItem."No.", InventoryItem."No.");
        ItemFilter.SetRange(Type, ItemFilter.Type::Service);

        AssertBulkScopeIsEmpty(ItemFilter, InventoryItem);
    end;

    [Test]
    procedure Bulk_BlockedFilterDoesNotSelectUnblocked()
    var
        ItemFilter, BlockedItem, UnblockedItem : Record Item;
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(BlockedItem);
        BlockedItem.Blocked := true;
        BlockedItem.Modify(false);
        CreateSmoothItem(UnblockedItem);
        ItemFilter.SetFilter("No.", '%1|%2', BlockedItem."No.", UnblockedItem."No.");
        ItemFilter.SetRange(Blocked, true);

        AssertBulkScopeIsEmpty(ItemFilter, UnblockedItem);
    end;

    [Test]
    procedure Bulk_ExcludeFilterDoesNotSelectIncluded()
    var
        ItemFilter, ExcludedItem, IncludedItem : Record Item;
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(ExcludedItem);
        ExcludedItem."GSO IP Exclude From Planning" := true;
        ExcludedItem.Modify(false);
        CreateSmoothItem(IncludedItem);
        ItemFilter.SetFilter("No.", '%1|%2', ExcludedItem."No.", IncludedItem."No.");
        ItemFilter.SetRange("GSO IP Exclude From Planning", true);

        AssertBulkScopeIsEmpty(ItemFilter, IncludedItem);
    end;

    [Test]
    procedure Bulk_ChangeCompanyScopeIsEmpty()
    var
        Item, ForeignItem: Record Item;
        Company: Record Company;
        ForeignLog: Record "GSO Calculation Log";
        RunAll: Codeunit "GSO Run All";
        ItemIds: List of [Guid];
        ForeignVersion: BigInteger;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Company.SetFilter(Name, '<>%1', CompanyName());
        Assert.IsTrue(Company.FindFirst(), 'The isolated test environment needs a second company for this test');
        Assert.IsTrue(ForeignItem.ChangeCompany(Company.Name), 'The fixture can access the second company');
        ForeignItem.Init();
        ForeignItem."No." := Item."No.";
        ForeignItem.Type := ForeignItem.Type::Inventory;
        ForeignItem.Insert(false);
        ForeignItem.Get(Item."No.");
        ForeignVersion := ForeignItem.SystemRowVersion;
        ForeignItem.SetRange("No.", Item."No.");

        ItemIds := RunAll.CollectBulkItemIds(ForeignItem);
        Assert.AreEqual(0, ItemIds.Count(), 'No identities are collected from the other company');
        AssertBulkScopeIsEmpty(ForeignItem, Item);

        Assert.AreEqual(Company.Name, ForeignItem.CurrentCompany(), 'The caller remains bound to its company');
        ForeignItem.Get(Item."No.");
        Assert.AreEqual(ForeignVersion, ForeignItem.SystemRowVersion, 'The foreign Item was not modified');
        ForeignLog.ChangeCompany(Company.Name);
        ForeignLog.SetRange("Item No.", Item."No.");
        Assert.IsTrue(ForeignLog.IsEmpty(), 'The foreign Item was not logged');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Bulk_ApplyFalseWithLoggingOffDoesNotWriteOrCommit()
    var
        Setup: Record "GSO Setup";
    begin
        TestLib.InitSetup();
        Setup.Get();
        Setup."Log History" := false;
        Setup."Auto-Update Policy" := true;
        Setup.Modify(false);

        AssertBulkOperationsAreReadOnly(false);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Bulk_ApplyRequestedWithAllWritesDisabledDoesNotWriteOrCommit()
    begin
        TestLib.InitSetup();
        DisableBulkUpdates(false);

        AssertBulkOperationsAreReadOnly(true);
    end;

    local procedure AssertBulkOperationsAreReadOnly(Apply: Boolean)
    var
        ItemFilter: Record Item;
        LogEntry: Record "GSO Calculation Log";
        SafetyStock: Codeunit "GSO Safety Stock";
        ReorderPoint: Codeunit "GSO Reorder Point";
        EOQ: Codeunit "GSO EOQ";
        Advisor: Codeunit "GSO Policy Advisor";
        RunAll: Codeunit "GSO Run All";
        ItemVersions: Dictionary of [Guid, BigInteger];
        LogsBefore: Integer;
    begin
        CreateBulkScope(ItemFilter, 100);
        ItemFilter.FindFirst();
        ItemFilter."Last Direct Cost" := 20;
        ItemFilter.Modify(false);
        TestLib.AddSales(ItemFilter."No.", 0, 89, 1, 9, 11);
        ItemFilter.FindSet();
        repeat
            ItemVersions.Add(ItemFilter.SystemId, ItemFilter.SystemRowVersion);
        until ItemFilter.Next() = 0;
        LogsBefore := LogEntry.Count();

        Assert.AreEqual(100, SafetyStock.CalculateBulk(ItemFilter, 0, Apply), 'Safety Stock processes the full batch');
        Assert.AreEqual(100, ReorderPoint.CalculateBulk(ItemFilter, Apply), 'Reorder Point processes the full batch');
        Assert.AreEqual(100, EOQ.CalculateBulk(ItemFilter, Apply), 'EOQ processes the full batch');
        Assert.AreEqual(100, Advisor.AdviseBulk(ItemFilter, Apply), 'Advisor processes the full batch');
        Assert.AreEqual(100, RunAll.RunBulk(ItemFilter, Apply), 'Run All processes the full batch');

        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'Logging disabled produces no log entries');
        ItemFilter.FindSet();
        repeat
            Assert.AreEqual(ItemVersions.Get(ItemFilter.SystemId), ItemFilter.SystemRowVersion, 'The Item was not modified');
        until ItemFilter.Next() = 0;
    end;

    [Test]
    procedure Bulk_ApplyRequestedWithUpdatesDisabledStillLogs()
    var
        Item, ItemFilter: Record Item;
        LogEntry: Record "GSO Calculation Log";
        SafetyStock: Codeunit "GSO Safety Stock";
        ReorderPoint: Codeunit "GSO Reorder Point";
        EOQ: Codeunit "GSO EOQ";
        Advisor: Codeunit "GSO Policy Advisor";
        RunAll: Codeunit "GSO Run All";
        ItemVersion: BigInteger;
    begin
        TestLib.InitSetup();
        DisableBulkUpdates(true);
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        ItemFilter.SetRange("No.", Item."No.");

        Assert.AreEqual(1, SafetyStock.CalculateBulk(ItemFilter, 0, true), 'Safety Stock processed the Item');
        Assert.AreEqual(1, TestLib.CountLog(Item."No."), 'Safety Stock logged once');
        Assert.AreEqual(1, ReorderPoint.CalculateBulk(ItemFilter, true), 'Reorder Point processed the Item');
        Assert.AreEqual(2, TestLib.CountLog(Item."No."), 'Reorder Point logged once');
        Assert.AreEqual(1, EOQ.CalculateBulk(ItemFilter, true), 'EOQ processed the Item');
        Assert.AreEqual(3, TestLib.CountLog(Item."No."), 'EOQ logged once');
        Assert.AreEqual(1, Advisor.AdviseBulk(ItemFilter, true), 'Advisor processed the Item');
        Assert.AreEqual(4, TestLib.CountLog(Item."No."), 'Advisor logged once');
        Assert.AreEqual(1, RunAll.RunBulk(ItemFilter, true), 'Run All processed the Item');
        Assert.AreEqual(8, TestLib.CountLog(Item."No."), 'Run All logged one result per calculator');

        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'No Item writes were enabled');
        LogEntry.SetRange("Item No.", Item."No.");
        LogEntry.SetRange(Applied, true);
        Assert.IsTrue(LogEntry.IsEmpty(), 'No log entry is marked as applied');
    end;

    [Test]
    procedure RunBulk_MaximumInventoryCanBeOnlyItemWrite()
    var
        Item, ItemFilter: Record Item;
        Setup: Record "GSO Setup";
        EOQCalc: Codeunit "GSO EOQ";
        RunAll: Codeunit "GSO Run All";
        ResultCode: Enum "GSO Result Code";
        ExpectedEOQ: Decimal;
    begin
        TestLib.InitSetup();
        DisableBulkUpdates(false);
        Setup.Get();
        Setup."Apply Maximum Inventory" := true;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 0);
        Item."Reorder Point" := 500;
        Item.Modify(false);
        Assert.IsTrue(EOQCalc.CalculatePreview(Item, ResultCode, ExpectedEOQ), 'EOQ can be calculated for the order-up-to level');
        ItemFilter.SetRange("No.", Item."No.");

        Assert.AreEqual(1, RunAll.RunBulk(ItemFilter, true), 'The Item was processed');

        Item.Get(Item."No.");
        Assert.AreEqual(500 + ExpectedEOQ, Item."Maximum Inventory", 'The maximum used stored reorder point and calculated EOQ');
        Assert.AreEqual(500, Item."Reorder Point", 'The reorder point stayed at its stored value');
        Assert.AreEqual(0, Item."Reorder Quantity", 'The EOQ was not applied');
        Assert.AreEqual(0, Item."Safety Stock Quantity", 'The safety stock was not applied');
        Assert.AreEqual(Item."Reordering Policy"::"Maximum Qty.", Item."Reordering Policy", 'The policy stayed at its stored value');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'Logging was disabled');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [CommitBehavior(CommitBehavior::Error)]
    procedure RunBulkForItems_LogOnlyReachesCheckpoint()
    var
        ItemFilter: Record Item;
        RunAll: Codeunit "GSO Run All";
        ItemIds: List of [Guid];
        LastId: Guid;
    begin
        TestLib.InitSetup();
        DisableBulkUpdates(true);
        CreateBulkScope(ItemFilter, 100);
        ItemIds := RunAll.CollectBulkItemIds(ItemFilter);
        LastId := ItemIds.Get(100);
        ItemIds.RemoveAt(100);
        Assert.AreEqual(99, RunAll.RunBulkForItems(ItemIds, true), 'Log-only advice processes 99 identities before its first checkpoint');

        ItemIds.Add(LastId);
        asserterror RunAll.RunBulkForItems(ItemIds, true);

        Assert.IsTrue(StrPos(LowerCase(GetLastErrorText()), 'commit') > 0, 'Logging still reaches the checkpoint on the hundredth visit');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RunBulkForItems_LogOnlyAllSkippedDoesNotWriteOrCommit()
    var
        ItemFilter: Record Item;
        LogEntry: Record "GSO Calculation Log";
        RunAll: Codeunit "GSO Run All";
        ItemIds: List of [Guid];
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        DisableBulkUpdates(true);
        CreateBulkScope(ItemFilter, 100);
        ItemIds := RunAll.CollectBulkItemIds(ItemFilter);
        Assert.AreEqual(100, ItemIds.Count(), 'The approval includes a full checkpoint span');
        ItemFilter.ModifyAll(Blocked, true, false);
        LogsBefore := LogEntry.Count();

        Assert.AreEqual(0, RunAll.RunBulkForItems(ItemIds, true), 'All approved Items became ineligible');

        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'The empty batch produced no log entries');
    end;

    local procedure DisableBulkUpdates(LogHistory: Boolean)
    var
        Setup: Record "GSO Setup";
    begin
        Setup.Get();
        Setup."Apply Safety Stock" := false;
        Setup."Apply Reorder Point" := false;
        Setup."Apply EOQ" := false;
        Setup."Apply Maximum Inventory" := false;
        Setup."Auto-Update Policy" := false;
        Setup."Log History" := LogHistory;
        Setup.Modify(false);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [CommitBehavior(CommitBehavior::Error)]
    procedure RunBulkForItems_CheckpointIncludesIneligibleHundredthIdentity()
    var
        Item, ItemFilter: Record Item;
        RunAll: Codeunit "GSO Run All";
        ItemIds: List of [Guid];
        LastId: Guid;
    begin
        TestLib.InitSetup();
        CreateBulkScope(ItemFilter, 100);
        ItemIds := RunAll.CollectBulkItemIds(ItemFilter);
        Assert.AreEqual(100, ItemIds.Count(), 'All Item identities were initially eligible');
        LastId := ItemIds.Get(100);
        Item.GetBySystemId(LastId);
        Item.Blocked := true;
        Item.Modify(false);
        ItemIds.RemoveAt(100);
        Assert.AreEqual(99, RunAll.RunBulkForItems(ItemIds, true), 'The batch processes 99 identities before its first checkpoint');

        ItemIds.Add(LastId);
        asserterror RunAll.RunBulkForItems(ItemIds, true);

        Assert.IsTrue(StrPos(LowerCase(GetLastErrorText()), 'commit') > 0, 'The visit to the now-ineligible hundredth identity reached the checkpoint');
    end;

    local procedure CreateBulkScope(var ItemFilter: Record Item; ItemCount: Integer)
    var
        Item: Record Item;
        Prefix: Code[14];
        Index: Integer;
    begin
        Prefix := CopyStr('M01' + DelChr(Format(CreateGuid()), '=', '{}-'), 1, MaxStrLen(Prefix));
        for Index := 1 to ItemCount do begin
            Item.Init();
            Item."No." := CopyStr(Prefix + Format(Index), 1, MaxStrLen(Item."No."));
            Item.Type := Item.Type::Inventory;
            Item.Insert(false);
        end;
        ItemFilter.SetFilter("No.", Prefix + '*');
    end;

    local procedure AssertBulkScopeIsEmpty(var ItemFilter: Record Item; OutsideItem: Record Item)
    var
        TempProposal: Record "GSO Planning Proposal" temporary;
        LogEntry: Record "GSO Calculation Log";
        SafetyStock: Codeunit "GSO Safety Stock";
        ReorderPoint: Codeunit "GSO Reorder Point";
        EOQ: Codeunit "GSO EOQ";
        Advisor: Codeunit "GSO Policy Advisor";
        RunAll: Codeunit "GSO Run All";
        OutsideVersion: BigInteger;
        LogsBefore: Integer;
        CallerView: Text;
    begin
        OutsideItem.Get(OutsideItem."No.");
        OutsideVersion := OutsideItem.SystemRowVersion;
        LogsBefore := LogEntry.Count();
        CallerView := ItemFilter.GetView(false);
        Assert.AreEqual(1, ItemFilter.Count(), 'The caller filter matches one record');

        Assert.AreEqual(0, SafetyStock.CalculateBulk(ItemFilter, 0, true), 'Safety Stock scope is empty');
        Assert.AreEqual(0, ReorderPoint.CalculateBulk(ItemFilter, true), 'Reorder Point scope is empty');
        Assert.AreEqual(0, EOQ.CalculateBulk(ItemFilter, true), 'EOQ scope is empty');
        Assert.AreEqual(0, Advisor.AdviseBulk(ItemFilter, true), 'Advisor scope is empty');
        Assert.AreEqual(0, RunAll.RunBulk(ItemFilter, true), 'Run All scope is empty');
        RunAll.BuildProposals(TempProposal, ItemFilter);

        Assert.AreEqual(0, TempProposal.Count(), 'The proposal scope is empty');
        Assert.AreEqual(CallerView, ItemFilter.GetView(false), 'The caller filter was kept');
        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'No calculation logs were written');
        OutsideItem.Get(OutsideItem."No.");
        Assert.AreEqual(OutsideVersion, OutsideItem.SystemRowVersion, 'The eligible item outside the filter was not modified');
    end;

    [Test]
    procedure Bulk_PreservesCrossColumnOrAndOtherFilterGroups()
    var
        ItemFilter, MatchingItem, OutsideItem, ServiceItem : Record Item;
        RunAll: Codeunit "GSO Run All";
        ItemIds: List of [Guid];
        CallerView: Text;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(MatchingItem);
        MatchingItem.Description := CopyStr(Format(CreateGuid()), 1, MaxStrLen(MatchingItem.Description));
        MatchingItem.Modify(false);
        CreateSmoothItem(OutsideItem);
        TestLib.CreateItem(ServiceItem);
        ServiceItem.Type := ServiceItem.Type::Service;
        ServiceItem.Modify(false);
        ItemFilter.SetFilter("No.", '%1|%2|%3', MatchingItem."No.", OutsideItem."No.", ServiceItem."No.");
        ItemFilter.FilterGroup(-1);
        ItemFilter.SetRange(Description, MatchingItem.Description);
        ItemFilter.SetRange(Type, ItemFilter.Type::Service);
        CallerView := ItemFilter.GetView(false);

        ItemIds := RunAll.CollectBulkItemIds(ItemFilter);
        Assert.AreEqual(1, ItemIds.Count(), 'One item satisfies both the caller view and eligibility');
        Assert.IsTrue(ItemIds.Contains(MatchingItem.SystemId), 'The snapshot contains the matching inventory identity');
        Assert.AreEqual(1, RunAll.RunBulk(ItemFilter, true), 'The supported filtered batch processes the matching item');
        Assert.AreEqual(-1, ItemFilter.FilterGroup(), 'The caller filter group was kept');
        Assert.AreEqual(CallerView, ItemFilter.GetView(false), 'The cross-column OR was kept');
        Assert.AreEqual(0, TestLib.CountLog(OutsideItem."No."), 'The other inventory item was not logged');
        Assert.AreEqual(0, TestLib.CountLog(ServiceItem."No."), 'The visible service item was not logged');
    end;

    [Test]
    procedure Bulk_TemporaryRecordCanSupplyTheCallerFilter()
    var
        Item, OutsideItem : Record Item;
        TempItemFilter: Record Item temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        CreateSmoothItem(OutsideItem);
        TempItemFilter.SetRange("No.", Item."No.");

        Assert.AreEqual(1, RunAll.RunBulk(TempItemFilter, true), 'The batch accepts a temporary record carrying a real Item filter');

        Item.Get(Item."No.");
        Assert.IsTrue(Item."Reorder Point" > 0, 'The filter was applied to the company Item table');
        Assert.AreEqual(0, TestLib.CountLog(OutsideItem."No."), 'The other item was outside the filter');
    end;

    [Test]
    procedure Bulk_MarkedScopeWithOnlyOneEligibleItem()
    var
        Item1, Item2, Item3, ItemFilter : Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        SelectFirstAndLast(ItemFilter, Item1, Item2, Item3);
        Item3.Blocked := true;
        Item3.Modify(false);

        RunAll.BuildProposals(TempProposal, ItemFilter);
        Assert.AreEqual(1, TempProposal.Count(), 'The proposal scope contains the eligible marked item');
        TempProposal.FindFirst();
        Assert.AreEqual(Item1.SystemId, TempProposal."Item SystemId", 'The proposal retains the approved identity');
        Assert.AreEqual(1, RunAll.RunBulk(ItemFilter, true), 'The batch processes the eligible marked item');

        Assert.IsTrue(ItemFilter.MarkedOnly(), 'The caller marks still define the selection');
        Assert.AreEqual(2, ItemFilter.Count(), 'Both original marks were kept');
        Assert.AreEqual(0, TestLib.CountLog(Item2."No."), 'The unmarked item was not logged');
        Assert.AreEqual(0, TestLib.CountLog(Item3."No."), 'The ineligible marked item was not logged');
    end;

    [Test]
    procedure Proposals_CarryCurrentAndProposedValues()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        SafetyStockCalc: Codeunit "GSO Safety Stock";
        EOQCalc: Codeunit "GSO EOQ";
        RunAll: Codeunit "GSO Run All";
        ResultCode: Enum "GSO Result Code";
        Note: Text[250];
        ExpectedSS: Decimal;
        ExpectedEOQ: Decimal;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Item."Safety Stock Quantity" := 3;
        Item."Reorder Point" := 4;
        Item."Reorder Quantity" := 5;
        Item.Modify(false);
        ExpectedSS := SafetyStockCalc.CalculatePreview(Item."No.", ResultCode, Note);
        EOQCalc.CalculatePreview(Item, ResultCode, ExpectedEOQ);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        Assert.AreEqual(1, TempProposal.Count(), 'One line');
        TempProposal.FindFirst();
        Assert.AreEqual(Item.Description, TempProposal.Description, 'Description');
        Assert.AreEqual(3, TempProposal."Current Safety Stock", 'Current safety stock');
        Assert.AreEqual(4, TempProposal."Current Reorder Point", 'Current reorder point');
        Assert.AreEqual(5, TempProposal."Current Reorder Quantity", 'Current reorder quantity');
        Assert.AreEqual(ExpectedSS, TempProposal."Proposed Safety Stock", 'Proposed safety stock');
        Assert.AreEqual(70 + ExpectedSS, TempProposal."Proposed Reorder Point", 'Proposed ROP builds on the proposed safety stock, not the stored 3');
        Assert.AreEqual(ExpectedEOQ, TempProposal."Proposed EOQ", 'Proposed EOQ');
        Assert.AreEqual('Smooth', TempProposal."Demand Pattern", 'Pattern');
        Assert.AreEqual(TempProposal."Recommended Policy"::"Fixed Reorder Qty.", TempProposal."Recommended Policy", 'Recommendation');
        Assert.AreEqual(TempProposal."SS Result Code"::OK, TempProposal."SS Result Code", 'SS result');
        Assert.AreEqual(TempProposal."ROP Result Code"::OK, TempProposal."ROP Result Code", 'ROP result');
        Assert.AreEqual(TempProposal."EOQ Result Code"::OK, TempProposal."EOQ Result Code", 'EOQ result');
        Assert.AreEqual(0, TempProposal."Proposed Maximum Inventory", 'No order-up-to level for Fixed Reorder Qty.');
        Assert.IsTrue(TempProposal.Selected, 'A calculable line is pre-selected');
    end;

    [Test]
    procedure Proposals_WriteAndLogNothing()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        Item.Get(Item."No.");
        Assert.AreEqual(0, Item."Reorder Point", 'Nothing written');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'Nothing logged');
    end;

    [Test]
    procedure Proposals_UncalculableItem_NotSelected()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(Item);
        TestLib.AddSales(Item."No.", 1, 3, 1, 10, 10);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        TempProposal.FindFirst();
        Assert.IsFalse(TempProposal.Selected, 'Nothing usable: not selected');
        Assert.AreEqual(TempProposal."SS Result Code"::"Insufficient Demand Data", TempProposal."SS Result Code", 'Reason shown');
    end;

    [Test]
    procedure Proposals_MaximumQty_OrderUpToLevelNotCappedByOldMaximum()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        SetMaximumQtyPolicy(Item, 1);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        TempProposal.FindFirst();
        Assert.AreEqual(70 + TempProposal."Proposed Safety Stock", TempProposal."Proposed Reorder Point", 'The old maximum of 1 must not cap the proposed ROP');
        Assert.AreEqual(TempProposal."Proposed Reorder Point" + TempProposal."Proposed EOQ", TempProposal."Proposed Maximum Inventory", 'Order-up-to level = ROP + EOQ');
    end;

    [Test]
    procedure Proposals_AdvisedMaximumQty_AutoUpdateOff_MatchApply()
    var
        Item: Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup(); // Auto-Update Policy off
        CreateSmoothItem(Item);
        Item."Reordering Policy" := Item."Reordering Policy"::"Fixed Reorder Qty.";
        Item."Maximum Inventory" := 50;
        Item.Modify(false);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        TempProposal.FindFirst();
        Assert.AreEqual(TempProposal."Recommended Policy"::"Maximum Qty.", TempProposal."Recommended Policy", 'An existing cap makes the advisor recommend Maximum Qty.');
        Assert.AreEqual(50, TempProposal."Proposed Reorder Point", 'The policy is not changed, so the existing cap still holds');
        Assert.AreEqual(0, TempProposal."Proposed Maximum Inventory", 'No new maximum while the item stays on Fixed Reorder Qty.');

        RunAll.ApplySelected(TempProposal);

        Item.Get(Item."No.");
        Assert.AreEqual(TempProposal."Proposed Reorder Point", Item."Reorder Point", 'Apply writes the reorder point the worksheet showed');
        Assert.AreEqual(50, Item."Maximum Inventory", 'Maximum untouched');
    end;

    [Test]
    procedure Proposals_AutoUpdateOn_AdvisedAwayFromMaximumQty_MatchApply()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Auto-Update Policy" := true;
        Setup.Modify(false);
        TestLib.CreateItemWithDailySales(Item); // ADI 3: Intermittent, Lot-for-Lot advice
        SetMaximumQtyPolicy(Item, 1);
        ItemFilter.SetRange("No.", Item."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        TempProposal.FindFirst();
        Assert.AreEqual(TempProposal."Recommended Policy"::"Lot-for-Lot", TempProposal."Recommended Policy", 'Lot-for-Lot advice');
        Assert.AreEqual(1, TempProposal."Proposed Reorder Point", 'Applying moves the item off Maximum Qty., so the existing cap holds');
        Assert.AreEqual(0, TempProposal."Proposed Maximum Inventory", 'No order-up-to level for Lot-for-Lot');

        RunAll.ApplySelected(TempProposal);

        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::"Lot-for-Lot", Item."Reordering Policy", 'The advised policy is written');
        Assert.AreEqual(TempProposal."Proposed Reorder Point", Item."Reorder Point", 'Apply writes the reorder point the worksheet showed');
        Assert.AreEqual(1, Item."Maximum Inventory", 'Maximum untouched');
    end;

    [Test]
    procedure Proposals_LeaveOutIneligibleItems()
    var
        Item, Blocked, Excluded : Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        CreateSmoothItem(Blocked);
        Blocked.Blocked := true;
        Blocked.Modify(false);
        CreateSmoothItem(Excluded);
        Excluded."GSO IP Exclude From Planning" := true;
        Excluded.Modify(false);
        ItemFilter.SetFilter("No.", '%1|%2|%3', Item."No.", Blocked."No.", Excluded."No.");

        RunAll.BuildProposals(TempProposal, ItemFilter);

        Assert.AreEqual(1, TempProposal.Count(), 'Only the eligible item gets a line');
    end;

    [Test]
    procedure Proposals_RebuildReplacesLines()
    var
        Item1, Item2 : Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        ItemFilter.SetRange("No.", Item1."No.");
        RunAll.BuildProposals(TempProposal, ItemFilter);

        ItemFilter.SetRange("No.", Item2."No.");
        RunAll.BuildProposals(TempProposal, ItemFilter);

        Assert.AreEqual(1, TempProposal.Count(), 'Old lines are cleared');
        TempProposal.FindFirst();
        Assert.AreEqual(Item2."No.", TempProposal."Item No.", 'Only the new item');
    end;

    [Test]
    procedure ApplySelected_AppliesOnlySelectedLines()
    var
        Item1, Item2 : Record Item;
        ItemFilter: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        ItemFilter.SetFilter("No.", '%1|%2', Item1."No.", Item2."No.");
        RunAll.BuildProposals(TempProposal, ItemFilter);
        TempProposal.Get(Item2."No.");
        TempProposal.Selected := false;
        TempProposal.Modify(false);

        Assert.AreEqual(1, RunAll.ApplySelected(TempProposal), 'One line applied');

        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        Assert.IsTrue(Item1."Reorder Point" > 0, 'Selected item written');
        Assert.AreEqual(0, Item2."Reorder Point", 'Unselected item untouched');
    end;

    [Test]
    procedure ApplySelected_ReusedItemNumberDoesNotApproveReplacement()
    var
        OriginalItem, ReplacementItem, ItemFilter : Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
        OriginalId: Guid;
        ReplacementVersion: BigInteger;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(OriginalItem);
        OriginalId := OriginalItem.SystemId;
        ItemFilter.SetRange("No.", OriginalItem."No.");
        RunAll.BuildProposals(TempProposal, ItemFilter);
        TempProposal.Get(OriginalItem."No.");
        Assert.AreEqual(OriginalId, TempProposal."Item SystemId", 'The proposal is bound to the original item');
        Assert.IsTrue(TempProposal.Selected, 'The original item was selected');
        ReplacementItem := OriginalItem;
        OriginalItem.Delete(false);
        ReplacementItem.SystemId := CreateGuid();
        ReplacementItem.Insert(false, true);
        ReplacementItem.Get(ReplacementItem."No.");
        ReplacementVersion := ReplacementItem.SystemRowVersion;

        Assert.AreEqual(0, RunAll.ApplySelected(TempProposal), 'A second item with the same number was not approved');

        ReplacementItem.Get(ReplacementItem."No.");
        Assert.AreEqual(ReplacementVersion, ReplacementItem.SystemRowVersion, 'The replacement item was not modified');
        Assert.AreEqual(0, TestLib.CountLog(ReplacementItem."No."), 'The replacement item was not logged');
    end;

    [Test]
    procedure ApplySelected_DuplicateIdentitiesCountAndApplyOnce()
    var
        Item: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        LogEntry: Record "GSO Calculation Log";
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(Item);
        // The SystemId row represents a proposal created under an earlier Item number.
        TempProposal."Item No." := CopyStr('M01-OLD-' + DelChr(Format(CreateGuid()), '=', '{}-'), 1, MaxStrLen(Item."No."));
        TempProposal."Item SystemId" := Item.SystemId;
        TempProposal.Selected := true;
        TempProposal.Insert(false);

        TestLib.AddSales(Item."No.", 0, 89, 1, 9, 11);
        TempProposal.Init();
        TempProposal."Item No." := Item."No.";
        TempProposal.Selected := true;
        TempProposal.Insert(false);

        Assert.AreEqual(1, RunAll.ApplySelected(TempProposal), 'Both selected proposal rows resolve to one Item');
        Item.Get(Item."No.");
        Assert.IsTrue(Item."Reorder Point" > 0, 'The duplicate selection still applies the calculation');
        LogEntry.SetRange("Item No.", Item."No.");
        LogEntry.SetRange("Calculation Type", LogEntry."Calculation Type"::"Policy Advice");
        Assert.AreEqual(1, LogEntry.Count(), 'The common identity was advised only once');
    end;

    [Test]
    procedure ApplySelected_NumberOnlyProposalIsSupported()
    var
        Item: Record Item;
        TempProposal: Record "GSO Planning Proposal" temporary;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        TempProposal.Init();
        TempProposal."Item No." := Item."No.";
        TempProposal.Selected := true;
        TempProposal.Insert(false);

        Assert.AreEqual(1, RunAll.ApplySelected(TempProposal), 'A caller-created proposal with only Item No. was applied');

        Item.Get(Item."No.");
        Assert.IsTrue(Item."Reorder Point" > 0, 'The resolved item was written');
    end;
}
