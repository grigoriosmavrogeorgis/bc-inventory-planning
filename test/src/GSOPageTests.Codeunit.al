namespace GMSoft.InventoryPlanning.Test;

using GMSoft.InventoryPlanning;
using Microsoft.Inventory.Item;
using System.TestLibraries.Utilities;
using System.Threading;

/// <summary>
/// The user interface: Item Card and Item List actions, the planning
/// worksheet, the setup page and the calculation log page, driven through
/// test pages with the dialogs answered by handlers. The Item Card actions
/// are tested through the calls they make (see the note above them).
/// </summary>
codeunit 50210 "GSO Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        TestLib: Codeunit "GSO Test Library";
        ItemNoFilter: Text;
        LastMessage: Text;
        LastQuestion: Text;
        ConfirmReply: Boolean;
        BlockOnConfirmation: Code[20];
        UnblockOnConfirmation: Code[20];
        DeleteOnAdviceConfirmation: Code[20];
        ChangeTypeOnAdviceConfirmation: Code[20];
        ExcludeOnAdviceConfirmation: Code[20];
        ReplacementVersion: BigInteger;
        ServiceVersion: BigInteger;
        ExcludedVersion: BigInteger;
        ConfirmItemApplyAndLogLbl: Label 'Advise on and apply the reordering policy for item %1 and log the recommendation?', Locked = true;
        ConfirmItemLogOnlyLbl: Label 'Log the reordering policy recommendation for item %1?', Locked = true;
        ConfirmItemReadOnlyLbl: Label 'Calculate the reordering policy recommendation for item %1 in read-only mode?', Locked = true;

    local procedure CreateSmoothItem(var Item: Record Item)
    begin
        TestLib.CreateItem(Item);
        TestLib.AddSales(Item."No.", 0, 89, 1, 9, 11);
    end;

    // The Item Card cannot be opened as a test page in an online sandbox: its
    // Item Picture FactBox asks the client for a camera on open, and a test
    // session has no client, so the platform throws a NullReferenceException.
    // These tests make the same calls as the Item Card actions instead.

    [Test]
    procedure ItemCardAction_CalculateSafetyStock()
    var
        Item: Record Item;
        SafetyStockCalc: Codeunit "GSO Safety Stock";
        ResultCode: Enum "GSO Result Code";
        Note: Text[250];
        Result: Decimal;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        Result := SafetyStockCalc.CalculateForItem(Item."No.", 0, true, ResultCode, Note);

        Item.Get(Item."No.");
        Assert.IsTrue(Result > 0, 'Safety stock calculated');
        Assert.AreEqual(Result, Item."Safety Stock Quantity", 'Safety stock written');
    end;

    [Test]
    procedure ItemCardAction_CalculateReorderPoint()
    var
        Item: Record Item;
        ReorderPointCalc: Codeunit "GSO Reorder Point";
        ResultCode: Enum "GSO Result Code";
        Note: Text[250];
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        ReorderPointCalc.CalculateForItem(Item."No.", true, -1, ResultCode, Note);

        Item.Get(Item."No.");
        Assert.AreEqual(70, Item."Reorder Point", 'Reorder point written');
    end;

    [Test]
    procedure ItemCardAction_CalculateEOQ()
    var
        Item: Record Item;
        EOQCalc: Codeunit "GSO EOQ";
        ResultCode: Enum "GSO Result Code";
        AppliedQty: Decimal;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        Assert.IsTrue(EOQCalc.Calculate(Item, true, ResultCode, AppliedQty), 'EOQ calculated');

        Item.Get(Item."No.");
        Assert.IsTrue(Item."Reorder Quantity" > 0, 'EOQ written');
        Assert.AreEqual(AppliedQty, Item."Reorder Quantity", 'The quantity shown is the one written');
    end;

    [Test]
    procedure ItemCardAction_CalculateEOQ_ExplainsSkip()
    var
        Item: Record Item;
        EOQCalc: Codeunit "GSO EOQ";
        ResultCode: Enum "GSO Result Code";
        AppliedQty: Decimal;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Item."Last Direct Cost" := 0;
        Item.Modify(false);

        Assert.IsFalse(EOQCalc.Calculate(Item, true, ResultCode, AppliedQty), 'EOQ skipped');

        Assert.AreEqual(ResultCode::"Zero Unit Cost", ResultCode, 'The skip reason is returned for the message');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemCardAction_AdvisePolicy_AppliesAndLogsAfterConfirmation()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        ConfirmReply := true;

        Assert.IsTrue(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'Advice completed after approval');

        Assert.AreEqual(StrSubstNo(ConfirmItemApplyAndLogLbl, Item."No."), LastQuestion, 'The question names the approved item and both write effects');
        Assert.AreEqual('Smooth', Pattern, 'Demand pattern returned for the message');
        Assert.AreEqual(Recommendation::"Fixed Reorder Qty.", Recommendation, 'The recommended policy is returned for the message');
        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::"Fixed Reorder Qty.", Item."Reordering Policy", 'The policy was applied');
        Assert.AreEqual(1, TestLib.CountLog(Item."No."), 'One log entry was created');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", LogEntry."Calculation Type"::"Policy Advice", LogEntry), 'Policy advice was logged');
        Assert.IsTrue(LogEntry.Applied, 'The log records the policy write');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemCardAction_AdvisePolicy_DeclinedDoesNotWrite()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
        ItemVersion: BigInteger;
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        LogsBefore := LogEntry.Count();
        ConfirmReply := false;

        Assert.IsFalse(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'Declining prevents advice');

        Assert.AreEqual(StrSubstNo(ConfirmItemApplyAndLogLbl, Item."No."), LastQuestion, 'The user was asked to approve both effects');
        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'Declining did not modify the Item');
        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'Declining created no calculation log entries');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemCardAction_AdvisePolicy_LogOnlyAfterConfirmation()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
        ItemVersion: BigInteger;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        ConfirmReply := true;

        Assert.IsTrue(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'The log-only advice completed');

        Assert.AreEqual(StrSubstNo(ConfirmItemLogOnlyLbl, Item."No."), LastQuestion, 'The question describes log-only advice');
        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'The Item was not modified');
        Assert.AreEqual(1, TestLib.CountLog(Item."No."), 'One log entry was created');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", LogEntry."Calculation Type"::"Policy Advice", LogEntry), 'Policy advice was logged');
        Assert.IsFalse(LogEntry.Applied, 'The recommendation was not applied');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemCardAction_AdvisePolicy_ReadOnlyAfterConfirmation()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
        ItemVersion: BigInteger;
    begin
        TestLib.InitSetup();
        Setup.Get();
        Setup."Log History" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        ConfirmReply := true;

        Assert.IsTrue(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'Read-only advice completed after approval');

        Assert.AreEqual(StrSubstNo(ConfirmItemReadOnlyLbl, Item."No."), LastQuestion, 'The question describes read-only advice');
        Assert.AreEqual(Recommendation::"Fixed Reorder Qty.", Recommendation, 'The recommendation is still available to display');
        Assert.AreEqual('Smooth', Pattern, 'The existing recommendation details are returned');
        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'The Item was not modified');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'No advice was logged');
    end;

    [Test]
    [HandlerFunctions('ReplaceCardItemConfirmHandler,MessageHandler')]
    procedure ItemCardAction_AdvisePolicy_SkipsReplacementWithSameNumber()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
        ApprovedId: Guid;
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        ApprovedId := Item.SystemId;
        DeleteOnAdviceConfirmation := Item."No.";
        LogsBefore := LogEntry.Count();

        Assert.IsFalse(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'The approved identity no longer exists');

        Assert.AreEqual(StrSubstNo(ConfirmItemApplyAndLogLbl, Item."No."), LastQuestion, 'The original Item number was shown');
        Assert.AreEqual('The approved item is unavailable or ineligible for policy advice.', LastMessage, 'A skipped item is explained');
        Item.Get(DeleteOnAdviceConfirmation);
        Assert.AreNotEqual(ApprovedId, Item.SystemId, 'The number now identifies a different Item');
        Assert.AreEqual(ReplacementVersion, Item.SystemRowVersion, 'The replacement Item was not modified');
        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'No advice was logged under the reused number');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemCardAction_AdvisePolicy_RechecksBlockedItem()
    var
        Item: Record Item;
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        Recommendation: Enum "GSO Policy Recommendation";
        Pattern: Text[30];
        Note: Text[250];
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        BlockOnConfirmation := Item."No.";
        ConfirmReply := true;

        Assert.IsFalse(PolicyAdvisor.AdviseItemInteractively(Item, Recommendation, Pattern, Note), 'The approved item became ineligible');

        Assert.AreEqual('The approved item is unavailable or ineligible for policy advice.', LastMessage, 'A skipped item is explained');
        Item.Get(Item."No.");
        Assert.IsTrue(Item.Blocked, 'The same Item was blocked during confirmation');
        Assert.AreEqual(Item."Reordering Policy"::" ", Item."Reordering Policy", 'The blocked Item policy was not changed');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'The blocked Item produced no advice log');
    end;

    [Test]
    procedure ItemCardAction_RunAll()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);

        RunAll.RunForItem(Item."No.", true);

        Item.Get(Item."No.");
        Assert.AreEqual(70 + Item."Safety Stock Quantity", Item."Reorder Point", 'All values written');
        Assert.IsTrue(Item."Reorder Quantity" > 0, 'EOQ written');
    end;

    [Test]
    procedure ItemCardAction_ViewLog_FilteredToItem()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        SafetyStockCalc: Codeunit "GSO Safety Stock";
        LogPage: TestPage "GSO Calculation Log";
        ResultCode: Enum "GSO Result Code";
        Note: Text[250];
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        SafetyStockCalc.CalculateForItem(Item."No.", 95, false, ResultCode, Note);

        LogEntry.SetRange("Item No.", Item."No.");
        LogPage.Trap();
        Page.Run(Page::"GSO Calculation Log", LogEntry);

        Assert.AreEqual(Item."No.", LogPage.Filter.GetFilter("Item No."), 'The log opens filtered to the item');
        Assert.IsTrue(LogPage.First(), 'The item''s entry is shown');
        LogPage.Close();
    end;

    [Test]
    procedure ItemCardFields_PlanningFields_Saved()
    var
        Item: Record Item;
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(Item);

        Item.Validate("GSO Service Level %", 99);
        Item.Validate("GSO IP Exclude From Planning", true);
        Item.Modify(true);

        Item.Get(Item."No.");
        Assert.AreEqual(99, Item."GSO Service Level %", 'Service level saved');
        Assert.IsTrue(Item."GSO IP Exclude From Planning", 'Exclusion saved');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_CalculateAll_UsesListFilter()
    var
        Item1, Item2, BlockedItem, OutsideItem : Record Item;
        ItemList: TestPage "Item List";
        OutsideVersion: BigInteger;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        TestLib.CreateItem(BlockedItem);
        SetItemBlocked(BlockedItem."No.", true);
        CreateSmoothItem(OutsideItem);
        OutsideItem.Get(OutsideItem."No.");
        OutsideVersion := OutsideItem.SystemRowVersion;
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", StrSubstNo('%1|%2|%3', Item1."No.", Item2."No.", BlockedItem."No."));
        ItemList.GoToRecord(Item1);

        ItemList.GSORunAllBulk.Invoke();

        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        OutsideItem.Get(OutsideItem."No.");
        Assert.AreEqual('Calculate and apply planning values for 2 item(s)?', LastQuestion, 'One cursor uses the eligible rows in the filtered list');
        Assert.IsTrue(Item1."Reorder Point" > 0, 'The cursor item was written');
        Assert.IsTrue(Item2."Reorder Point" > 0, 'The other eligible visible item was written');
        Assert.AreEqual(0, TestLib.CountLog(BlockedItem."No."), 'The ineligible visible item was not logged');
        Assert.AreEqual(OutsideVersion, OutsideItem.SystemRowVersion, 'Item outside the list view was not modified');
        Assert.AreEqual(0, TestLib.CountLog(OutsideItem."No."), 'Item outside the list view was not logged');
        Assert.IsTrue(StrPos(LastMessage, '2 item(s) processed') = 1, 'Processed count reported');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure ItemList_CalculateAll_BlockedViewHasNoEligibleItems()
    var
        BlockedItem, OutsideItem : Record Item;
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        TestLib.CreateItem(BlockedItem);
        SetItemBlocked(BlockedItem."No.", true);
        CreateSmoothItem(OutsideItem);
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", StrSubstNo('%1|%2', BlockedItem."No.", OutsideItem."No."));
        ItemList.Filter.SetFilter(Blocked, Format(true));

        ItemList.GSORunAllBulk.Invoke();

        Assert.AreEqual('There are no eligible items in the current selection or filter.', LastMessage, 'The view contains no eligible items');
        OutsideItem.Get(OutsideItem."No.");
        Assert.AreEqual(0, OutsideItem."Reorder Point", 'The unblocked item was outside the view');
        Assert.AreEqual(0, TestLib.CountLog(OutsideItem."No."), 'The unblocked item was not logged');
        Assert.AreEqual(0, TestLib.CountLog(BlockedItem."No."), 'The blocked item was not logged');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_CalculateAll_AppliesOnlyEnabledValues()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        SafetyStockLog, ReorderPointLog, EOQLog, AdviceLog: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        Setup.Get();
        Setup."Apply Safety Stock" := false;
        Setup."Apply EOQ" := false;
        Setup."Apply Maximum Inventory" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSORunAllBulk.Invoke();

        Item.Get(Item."No.");
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", SafetyStockLog."Calculation Type"::"Safety Stock", SafetyStockLog), 'Safety stock was calculated and logged');
        Assert.IsTrue(SafetyStockLog.Result > 0, 'Safety stock produced a usable result');
        Assert.IsFalse(SafetyStockLog.Applied, 'Safety stock updates were disabled');
        Assert.AreEqual(0, Item."Safety Stock Quantity", 'Safety stock stayed at its stored value');
        Assert.AreEqual(70 + SafetyStockLog.Result, Item."Reorder Point", 'Reorder point was applied using the calculated safety stock');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", ReorderPointLog."Calculation Type"::"Reorder Point", ReorderPointLog), 'Reorder point was logged');
        Assert.IsTrue(ReorderPointLog.Applied, 'Reorder point updates were enabled');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", EOQLog."Calculation Type"::EOQ, EOQLog), 'EOQ was calculated and logged');
        Assert.IsFalse(EOQLog.Applied, 'EOQ updates were disabled');
        Assert.AreEqual(0, Item."Reorder Quantity", 'Reorder quantity stayed at its stored value');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", AdviceLog."Calculation Type"::"Policy Advice", AdviceLog), 'Policy advice was calculated and logged');
        Assert.IsFalse(AdviceLog.Applied, 'Advisor updates were disabled');
        Assert.AreEqual(4, TestLib.CountLog(Item."No."), 'Each calculator logged once');
        ItemList.Close();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_CalculateAll_FreezesScopeAcrossCheckpoint()
    var
        Item, TailItem : Record Item;
        LogEntry: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
        Prefix: Code[14];
        NewlyEligibleNo: Code[20];
        NewlyBlockedNo: Code[20];
        ProcessedItemNos: List of [Code[20]];
        Index: Integer;
        LastLogEntryNo: Integer;
    begin
        TestLib.InitSetup();
        Prefix := CopyStr('M01' + DelChr(Format(CreateGuid()), '=', '{}-'), 1, MaxStrLen(Prefix));
        for Index := 1 to 99 do begin
            InsertScopeItem(Item, CopyStr(Prefix + 'A' + Format(Index), 1, MaxStrLen(Item."No.")), false);
            ProcessedItemNos.Add(Item."No.");
        end;
        NewlyEligibleNo := Prefix + 'B';
        InsertScopeItem(Item, NewlyEligibleNo, true);
        TestLib.AddSales(NewlyEligibleNo, 1, 10, 1, 9, 11);
        NewlyBlockedNo := Prefix + 'C';
        InsertScopeItem(Item, NewlyBlockedNo, false);
        TestLib.CreateItem(TailItem);
        TailItem.Rename(Prefix + 'Z');
        TestLib.AddSales(TailItem."No.", 0, 89, 1, 9, 11);
        ProcessedItemNos.Add(TailItem."No.");
        if LogEntry.FindLast() then
            LastLogEntryNo := LogEntry."Entry No.";
        BlockOnConfirmation := NewlyBlockedNo;
        UnblockOnConfirmation := NewlyEligibleNo;
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Prefix + '*');
        ItemList.GoToKey(Prefix + 'A1');

        ItemList.GSORunAllBulk.Invoke();

        Assert.AreEqual('Calculate and apply planning values for 101 item(s)?', LastQuestion, 'The question counts the frozen eligible identities');
        Assert.IsTrue(StrPos(LastMessage, '100 item(s) processed') = 1, 'The item at the checkpoint became ineligible and was skipped');
        TailItem.Get(TailItem."No.");
        Assert.IsTrue(TailItem."Reorder Point" > 0, 'The item after the checkpoint was written');
        LogEntry.SetFilter("Entry No.", '>%1', LastLogEntryNo);
        Assert.IsTrue(LogEntry.FindSet(), 'The batch logged calculations');
        repeat
            Assert.IsTrue(ProcessedItemNos.Contains(LogEntry."Item No."), 'Each new calculation log entry belongs to an eligible approved Item');
        until LogEntry.Next() = 0;
        LogEntry.SetRange("Item No.", TailItem."No.");
        LogEntry.SetRange("Calculation Type", LogEntry."Calculation Type"::"Reorder Point");
        Assert.IsTrue(LogEntry.FindFirst(), 'The item after the checkpoint has a reorder point log entry');
        Assert.IsTrue(LogEntry.Applied, 'The reorder point log records the write to the item after the checkpoint');
        Item.Get(NewlyEligibleNo);
        Assert.AreEqual(0, Item."Reorder Point", 'The item that became eligible was not written');
        Item.Get(NewlyBlockedNo);
        Assert.AreEqual(0, Item."Reorder Point", 'The item that became blocked was not written');
        ItemList.Close();
    end;

    local procedure InsertScopeItem(var Item: Record Item; ItemNo: Code[20]; Blocked: Boolean)
    begin
        Item.Init();
        Item."No." := ItemNo;
        Item.Type := Item.Type::Inventory;
        Item.Blocked := Blocked;
        Item.Insert(false);
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemList_CalculateAll_Declined_WritesNothing()
    var
        Item: Record Item;
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        ConfirmReply := false;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSORunAllBulk.Invoke();

        Item.Get(Item."No.");
        Assert.AreEqual('Calculate and apply planning values for 1 item(s)?', LastQuestion, 'The question states the approved count');
        Assert.AreEqual(0, Item."Reorder Point", 'Declining the confirmation writes nothing');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'Declining the confirmation logs nothing');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_UsesListFilter()
    var
        Item, OutsideItem : Record Item;
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        CreateSmoothItem(OutsideItem);
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Item.Get(Item."No.");
        OutsideItem.Get(OutsideItem."No.");
        Assert.AreEqual('Advise on and apply reordering policies for 1 eligible item(s) and log the recommendations?', LastQuestion, 'The question describes the two write effects');
        Assert.AreEqual(Item."Reordering Policy"::"Fixed Reorder Qty.", Item."Reordering Policy", 'Advice applied after confirmation');
        Assert.AreEqual(Item."Reordering Policy"::" ", OutsideItem."Reordering Policy", 'Policy outside the approved scope was not written');
        Assert.AreEqual(0, TestLib.CountLog(OutsideItem."No."), 'Item outside the approved scope was not advised');
        Assert.AreEqual('1 item(s) advised. 1 item policy update(s) made. See the calculation log for recommendations.', LastMessage, 'The outcome reports the update and log');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemList_AdvisePolicy_AutoUpdateDeclined()
    var
        Item: Record Item;
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(Item);
        ConfirmReply := false;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Item.Get(Item."No.");
        Assert.AreEqual('Advise on and apply reordering policies for 1 eligible item(s) and log the recommendations?', LastQuestion, 'The question states the eligible count');
        Assert.AreEqual(Item."Reordering Policy"::" ", Item."Reordering Policy", 'Declining does not change policy');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'Declining does not log advice');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_LogOnlyConfirmed()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
        ItemVersion: BigInteger;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Log reordering policy recommendations for 1 eligible item(s)?', LastQuestion, 'The log-only question states the eligible count');
        Assert.AreEqual('1 item(s) advised. See the calculation log for recommendations.', LastMessage, 'Log-only advice points to the recommendation log');
        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::" ", Item."Reordering Policy", 'The Item policy is unchanged');
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'The Item was not modified');
        LogEntry.SetRange("Item No.", Item."No.");
        Assert.AreEqual(1, LogEntry.Count(), 'A single recommendation was logged');
        LogEntry.FindFirst();
        Assert.AreEqual(LogEntry."Calculation Type"::"Policy Advice", LogEntry."Calculation Type", 'The log is for policy advice');
        Assert.AreEqual(LogEntry."Recommended Policy"::"Fixed Reorder Qty.", LogEntry."Recommended Policy", 'The expected recommendation was logged');
        Assert.AreEqual(LogEntry."Result Code"::OK, LogEntry."Result Code", 'Advice completed successfully');
        Assert.IsFalse(LogEntry.Applied, 'The recommendation was not applied');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure ItemList_AdvisePolicy_LogOnlyDeclined()
    var
        Item: Record Item;
        LogEntry: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
        ItemVersion: BigInteger;
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        LogsBefore := LogEntry.Count();
        ConfirmReply := false;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Log reordering policy recommendations for 1 eligible item(s)?', LastQuestion, 'The log-only question states the eligible count');
        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'Declining leaves the Item unchanged');
        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'Declining creates no calculation log entries');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_ApplyOnlyReportsUpdates()
    var
        Item, InsufficientItem: Record Item;
        Setup: Record "GSO Setup";
        ItemList: TestPage "Item List";
        InsufficientVersion: BigInteger;
    begin
        TestLib.InitSetup();
        Setup.Get();
        Setup."Auto-Update Policy" := true;
        Setup."Log History" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        TestLib.CreateItem(InsufficientItem);
        InsufficientItem.Get(InsufficientItem."No.");
        InsufficientVersion := InsufficientItem.SystemRowVersion;
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", StrSubstNo('%1|%2', Item."No.", InsufficientItem."No."));

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Advise on and apply reordering policies for 2 eligible item(s)?', LastQuestion, 'The question states the count and the enabled write effect');
        Assert.AreEqual('2 item(s) advised. 1 item policy update(s) made.', LastMessage, 'The outcome distinguishes advice from actual writes');
        Item.Get(Item."No.");
        Assert.AreEqual(Item."Reordering Policy"::"Fixed Reorder Qty.", Item."Reordering Policy", 'The recommendation was applied');
        InsufficientItem.Get(InsufficientItem."No.");
        Assert.AreEqual(InsufficientVersion, InsufficientItem.SystemRowVersion, 'Insufficient data produced no policy update');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'Logging was disabled');
        Assert.AreEqual(0, TestLib.CountLog(InsufficientItem."No."), 'Logging was disabled for the skipped recommendation');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('EnableWritesDuringAdviceConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_ReadOnlyKeepsApprovedMode()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        LogEntry: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
        ItemVersion: BigInteger;
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        Setup.Get();
        Setup."Log History" := false;
        Setup.Modify(false);
        CreateSmoothItem(Item);
        Item.Get(Item."No.");
        ItemVersion := Item.SystemRowVersion;
        LogsBefore := LogEntry.Count();
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Calculate reordering policy recommendations for 1 eligible item(s) in read-only mode?', LastQuestion, 'The question describes the approved read-only mode');
        Assert.AreEqual('1 item(s) advised in read-only mode.', LastMessage, 'The outcome reports read-only advice');
        Setup.Get();
        Assert.IsTrue(Setup."Auto-Update Policy" and Setup."Log History", 'The settings changed while approval was pending');
        Item.Get(Item."No.");
        Assert.AreEqual(ItemVersion, Item.SystemRowVersion, 'The Item was not modified');
        Assert.AreEqual(LogsBefore, LogEntry.Count(), 'The approved run did not log');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_AllApprovedItemsBecameIneligible()
    var
        Item: Record Item;
        ItemList: TestPage "Item List";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        BlockOnConfirmation := Item."No.";
        ConfirmReply := true;
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", Item."No.");

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Log reordering policy recommendations for 1 eligible item(s)?', LastQuestion, 'The question uses the approved scope');
        Assert.AreEqual('The approved items are unavailable or ineligible for policy advice.', LastMessage, 'The outcome explains the empty result');
        Assert.AreEqual(0, TestLib.CountLog(Item."No."), 'The now-ineligible Item produced no log entries');
        ItemList.Close();
    end;

    [Test]
    [HandlerFunctions('ChangeAdviceScopeConfirmHandler,MessageHandler')]
    procedure ItemList_AdvisePolicy_SkipsDeletedNonInventoryAndExcludedItems()
    var
        ApprovedItem, DeletedItem, ServiceItem, ExcludedItem, OutsideItem: Record Item;
        LogEntry: Record "GSO Calculation Log";
        ItemList: TestPage "Item List";
        DeletedId: Guid;
        OutsideVersion: BigInteger;
        LogsBefore: Integer;
    begin
        TestLib.InitSetup();
        EnableAutomaticPolicyUpdates();
        CreateSmoothItem(ApprovedItem);
        TestLib.CreateItem(DeletedItem);
        TestLib.CreateItem(ServiceItem);
        TestLib.CreateItem(ExcludedItem);
        CreateSmoothItem(OutsideItem);
        OutsideItem.Get(OutsideItem."No.");
        OutsideVersion := OutsideItem.SystemRowVersion;
        DeletedId := DeletedItem.SystemId;
        DeleteOnAdviceConfirmation := DeletedItem."No.";
        ChangeTypeOnAdviceConfirmation := ServiceItem."No.";
        ExcludeOnAdviceConfirmation := ExcludedItem."No.";
        LogsBefore := LogEntry.Count();
        ItemList.OpenView();
        ItemList.Filter.SetFilter("No.", StrSubstNo('%1|%2|%3|%4', ApprovedItem."No.", DeletedItem."No.", ServiceItem."No.", ExcludedItem."No."));
        ItemList.GoToRecord(ApprovedItem);

        ItemList.GSOAdviseBulk.Invoke();

        Assert.AreEqual('Advise on and apply reordering policies for 4 eligible item(s) and log the recommendations?', LastQuestion, 'The question counts the four eligible identities before approval');
        Assert.AreEqual('1 item(s) advised. 1 item policy update(s) made. See the calculation log for recommendations.', LastMessage, 'Only the eligible item was advised and updated');
        ApprovedItem.Get(ApprovedItem."No.");
        Assert.AreEqual(ApprovedItem."Reordering Policy"::"Fixed Reorder Qty.", ApprovedItem."Reordering Policy", 'The eligible approved Item was updated');
        Assert.AreEqual(1, TestLib.CountLog(ApprovedItem."No."), 'Advice was logged for the eligible approved Item');
        Assert.AreEqual(LogsBefore + 1, LogEntry.Count(), 'Only the eligible approved identity produced a log entry');
        Assert.IsFalse(DeletedItem.GetBySystemId(DeletedId), 'The deleted identity no longer exists');
        DeletedItem.Get(DeleteOnAdviceConfirmation);
        Assert.AreNotEqual(DeletedId, DeletedItem.SystemId, 'The same Item number now has a different identity');
        Assert.AreEqual(ReplacementVersion, DeletedItem.SystemRowVersion, 'The replacement Item was not written');
        ServiceItem.Get(ServiceItem."No.");
        Assert.AreEqual(ServiceItem.Type::Service, ServiceItem.Type, 'The Item became non-inventory');
        Assert.AreEqual(ServiceVersion, ServiceItem.SystemRowVersion, 'The Service Item was not written by advice');
        ExcludedItem.Get(ExcludedItem."No.");
        Assert.IsTrue(ExcludedItem."GSO IP Exclude From Planning", 'The Item was excluded during confirmation');
        Assert.AreEqual(ExcludedVersion, ExcludedItem.SystemRowVersion, 'The excluded Item was not written by advice');
        OutsideItem.Get(OutsideItem."No.");
        Assert.AreEqual(OutsideVersion, OutsideItem.SystemRowVersion, 'The Item outside the approved scope was not written');
        ItemList.Close();
    end;

    local procedure EnableAutomaticPolicyUpdates()
    var
        Setup: Record "GSO Setup";
    begin
        Setup.GetSetup();
        Setup."Auto-Update Policy" := true;
        Setup.Modify(false);
    end;

    [Test]
    procedure ItemList_OpensWorksheet()
    var
        ItemList: TestPage "Item List";
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        ItemList.OpenView();
        Worksheet.Trap();

        ItemList.GSOWorksheet.Invoke();

        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('ItemFilterHandler,MessageHandler')]
    procedure Worksheet_LoadItems_OneLinePerItem()
    var
        Item1, Item2 : Record Item;
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        ItemNoFilter := StrSubstNo('%1|%2', Item1."No.", Item2."No.");
        Worksheet.OpenEdit();

        Worksheet.LoadItems.Invoke();

        Assert.IsTrue(Worksheet.GoToKey(Item1."No."), 'Line for the first item');
        Assert.IsTrue(Worksheet."Proposed Reorder Point".AsDecimal() > 0, 'Proposal calculated');
        Assert.IsTrue(Worksheet.Selected.AsBoolean(), 'Pre-selected');
        Assert.IsTrue(Worksheet.GoToKey(Item2."No."), 'Line for the second item');
        Assert.IsTrue(StrPos(LastMessage, '2 of 2 line(s)') = 1, 'Variance summary shown');
        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('CancelFilterHandler')]
    procedure Worksheet_LoadItems_Cancelled_NoLines()
    var
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        Worksheet.OpenEdit();

        Worksheet.LoadItems.Invoke();

        Assert.IsFalse(Worksheet.First(), 'Cancelling the filter loads nothing');
        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('ItemFilterHandler,MessageHandler')]
    procedure Worksheet_SelectAllAndClearSelection()
    var
        Item: Record Item;
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        ItemNoFilter := Item."No.";
        Worksheet.OpenEdit();
        Worksheet.LoadItems.Invoke();

        Worksheet.ClearSelection.Invoke();
        Worksheet.GoToKey(Item."No.");
        Assert.IsFalse(Worksheet.Selected.AsBoolean(), 'Clear Selection deselects');

        Worksheet.SelectAll.Invoke();
        Worksheet.GoToKey(Item."No.");
        Assert.IsTrue(Worksheet.Selected.AsBoolean(), 'Select All selects');
        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('ItemFilterHandler,MessageHandler,ConfirmHandler')]
    procedure Worksheet_ApplySelected_OnlySelectedAndRefreshed()
    var
        Item1, Item2 : Record Item;
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        ItemNoFilter := StrSubstNo('%1|%2', Item1."No.", Item2."No.");
        ConfirmReply := true;
        Worksheet.OpenEdit();
        Worksheet.LoadItems.Invoke();
        Worksheet.ClearSelection.Invoke();
        Worksheet.GoToKey(Item1."No.");
        Worksheet.Selected.SetValue(true);

        Worksheet.ApplySelected.Invoke();

        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        Assert.IsTrue(Item1."Reorder Point" > 0, 'Selected item written');
        Assert.AreEqual(0, Item2."Reorder Point", 'Unselected item untouched');
        Assert.IsTrue(StrPos(LastMessage, '1 item(s) updated') = 1, 'Count reported');
        Worksheet.GoToKey(Item1."No.");
        Assert.AreEqual(Item1."Reorder Point", Worksheet."Current Reorder Point".AsDecimal(), 'Current column refreshed');
        Assert.IsFalse(Worksheet.Selected.AsBoolean(), 'Applied line deselected');
        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('ItemFilterHandler,MessageHandler,ConfirmHandler')]
    procedure Worksheet_ApplySelected_SkipsItemBlockedAfterConfirmation()
    var
        Item1, Item2 : Record Item;
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item1);
        CreateSmoothItem(Item2);
        ItemNoFilter := StrSubstNo('%1|%2', Item1."No.", Item2."No.");
        ConfirmReply := true;
        BlockOnConfirmation := Item2."No.";
        Worksheet.OpenEdit();
        Worksheet.LoadItems.Invoke();

        Worksheet.ApplySelected.Invoke();

        Assert.AreEqual('Apply calculated planning values to 2 selected item(s)?', LastQuestion, 'The question counts both eligible selected identities');
        Item1.Get(Item1."No.");
        Item2.Get(Item2."No.");
        Assert.IsTrue(Item1."Reorder Point" > 0, 'The item still eligible was written');
        Assert.AreEqual(0, Item2."Reorder Point", 'The item blocked during approval was not written');
        Assert.AreEqual(0, TestLib.CountLog(Item2."No."), 'The item blocked during approval was not logged');
        Worksheet.Close();
    end;

    [Test]
    [HandlerFunctions('ItemFilterHandler,MessageHandler')]
    procedure Worksheet_ApplySelected_NothingSelected_NoQuestion()
    var
        Item: Record Item;
        Worksheet: TestPage "GSO Planning Worksheet";
    begin
        TestLib.InitSetup();
        CreateSmoothItem(Item);
        ItemNoFilter := Item."No.";
        Worksheet.OpenEdit();
        Worksheet.LoadItems.Invoke();
        Worksheet.ClearSelection.Invoke();

        Worksheet.ApplySelected.Invoke(); // no ConfirmHandler: a question would fail the test

        Item.Get(Item."No.");
        Assert.AreEqual(0, Item."Reorder Point", 'Nothing applied');
        Worksheet.Close();
    end;

    [Test]
    procedure Worksheet_OpensLogAndSetup()
    var
        Worksheet: TestPage "GSO Planning Worksheet";
        LogPage: TestPage "GSO Calculation Log";
        SetupPage: TestPage "GSO Setup";
    begin
        TestLib.InitSetup();
        Worksheet.OpenEdit();

        LogPage.Trap();
        Worksheet.OpenLog.Invoke();
        LogPage.Close();

        SetupPage.Trap();
        Worksheet.OpenSetup.Invoke();
        SetupPage.Close();
        Worksheet.Close();
    end;

    [Test]
    procedure Setup_ChangesSaved()
    var
        Setup: Record "GSO Setup";
        SetupPage: TestPage "GSO Setup";
    begin
        TestLib.InitSetup();
        SetupPage.OpenEdit();

        SetupPage."Ordering Cost".SetValue(80);
        SetupPage."Dynamic Provider Enabled".SetValue(true);
        SetupPage.Close();

        Setup.Get();
        Assert.AreEqual(80, Setup."Ordering Cost", 'Ordering cost saved');
        Assert.IsTrue(Setup."Dynamic Provider Enabled", 'Provider switch saved');
    end;

    [Test]
    procedure Setup_OpensWithoutRecord_CreatesIt()
    var
        Setup: Record "GSO Setup";
        SetupPage: TestPage "GSO Setup";
    begin
        Setup.DeleteAll(false);

        SetupPage.OpenView();

        Assert.AreEqual(365, SetupPage."History Window (Days)".AsInteger(), 'Defaults shown');
        SetupPage.Close();
        Assert.IsFalse(Setup.IsEmpty(), 'Opening the page creates the setup record');
    end;

    [Test]
    procedure Setup_CreateJobQueueEntry_OnHoldNightlyAll()
    var
        JobQueueEntry: Record "Job Queue Entry";
        SetupPage: TestPage "GSO Setup";
        JobQueueCard: TestPage "Job Queue Entry Card";
        CountBefore: Integer;
    begin
        TestLib.InitSetup();
        JobQueueEntry.SetRange("Object Type to Run", JobQueueEntry."Object Type to Run"::Codeunit);
        JobQueueEntry.SetRange("Object ID to Run", Codeunit::"GSO Job Queue");
        CountBefore := JobQueueEntry.Count();
        SetupPage.OpenView();

        JobQueueCard.Trap();
        SetupPage.CreateJobQueueEntry.Invoke();

        Assert.AreEqual(CountBefore + 1, JobQueueEntry.Count(), 'One entry created');
        JobQueueEntry.SetRange("Parameter String", 'ALL');
        JobQueueEntry.SetRange(Status, JobQueueEntry.Status::"On Hold");
        JobQueueEntry.SetRange("Recurring Job", true);
        JobQueueEntry.SetRange("Starting Time", 030000T);
        Assert.IsFalse(JobQueueEntry.IsEmpty(), 'Runs everything nightly at 03:00, created on hold for review');
    end;

    [Test]
    procedure Setup_OpensWorksheetAndLog()
    var
        SetupPage: TestPage "GSO Setup";
        Worksheet: TestPage "GSO Planning Worksheet";
        LogPage: TestPage "GSO Calculation Log";
    begin
        TestLib.InitSetup();
        SetupPage.OpenView();

        Worksheet.Trap();
        SetupPage.OpenWorksheet.Invoke();
        Worksheet.Close();

        LogPage.Trap();
        SetupPage.OpenLog.Invoke();
        LogPage.Close();
        SetupPage.Close();
    end;

    [Test]
    [HandlerFunctions('HyperlinkHandler')]
    procedure Setup_AboutLinkOpensWebsite()
    var
        SetupPage: TestPage "GSO Setup";
    begin
        TestLib.InitSetup();
        SetupPage.OpenView();

        SetupPage.GMSoftSuite.Invoke();

        Assert.AreEqual('https://insidebusinesscentral.com/', LastMessage, 'Opens the GMSoft site');
        SetupPage.Close();
    end;

    [Test]
    procedure CalculationLog_IsReadOnly()
    var
        LogPage: TestPage "GSO Calculation Log";
    begin
        LogPage.OpenView();

        Assert.IsFalse(LogPage.Editable(), 'The audit log cannot be edited');
        LogPage.Close();
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        LastMessage := Message;
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        LastQuestion := Question;
        Reply := ConfirmReply;
        if Reply then begin
            SetItemBlocked(BlockOnConfirmation, true);
            SetItemBlocked(UnblockOnConfirmation, false);
            Clear(BlockOnConfirmation);
            Clear(UnblockOnConfirmation);
        end;
    end;

    [ConfirmHandler]
    procedure ReplaceCardItemConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        LastQuestion := Question;
        Reply := true;
        ReplaceItemByNumber();
    end;

    [ConfirmHandler]
    procedure EnableWritesDuringAdviceConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    var
        Setup: Record "GSO Setup";
    begin
        LastQuestion := Question;
        Reply := true;
        Setup.Get();
        Setup."Auto-Update Policy" := true;
        Setup."Log History" := true;
        Setup.Modify(false);
    end;

    local procedure ReplaceItemByNumber()
    var
        Item, Replacement: Record Item;
    begin
        Item.Get(DeleteOnAdviceConfirmation);
        Item.Delete(false);
        InsertScopeItem(Replacement, DeleteOnAdviceConfirmation, false);
        Replacement.Get(DeleteOnAdviceConfirmation);
        ReplacementVersion := Replacement.SystemRowVersion;
    end;

    [ConfirmHandler]
    procedure ChangeAdviceScopeConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    var
        Item: Record Item;
    begin
        LastQuestion := Question;
        Reply := true;
        ReplaceItemByNumber();
        Item.Get(ChangeTypeOnAdviceConfirmation);
        Item.Type := Item.Type::Service;
        Item.Modify(false);
        Item.Get(ChangeTypeOnAdviceConfirmation);
        ServiceVersion := Item.SystemRowVersion;

        Item.Get(ExcludeOnAdviceConfirmation);
        Item."GSO IP Exclude From Planning" := true;
        Item.Modify(false);
        Item.Get(ExcludeOnAdviceConfirmation);
        ExcludedVersion := Item.SystemRowVersion;
    end;

    local procedure SetItemBlocked(ItemNo: Code[20]; Blocked: Boolean)
    var
        Item: Record Item;
    begin
        if ItemNo = '' then
            exit;
        Item.Get(ItemNo);
        Item.Blocked := Blocked;
        Item.Modify(false);
    end;

    [FilterPageHandler]
    procedure ItemFilterHandler(var ItemRecordRef: RecordRef): Boolean
    var
        Item: Record Item;
    begin
        ItemRecordRef.Field(Item.FieldNo("No.")).SetFilter(ItemNoFilter);
        exit(true);
    end;

    [FilterPageHandler]
    procedure CancelFilterHandler(var ItemRecordRef: RecordRef): Boolean
    begin
        exit(false);
    end;

    [HyperlinkHandler]
    procedure HyperlinkHandler(Message: Text[1024])
    begin
        LastMessage := Message;
    end;
}
