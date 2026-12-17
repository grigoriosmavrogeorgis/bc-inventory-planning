namespace GMSoft.InventoryPlanning;

using Microsoft.Inventory.Item;

/// <summary>
/// Recommends a reordering policy from the Syntetos-Boylan-Croston demand
/// classification (ADI vs CV²): Lot-for-Lot for intermittent/lumpy demand,
/// Maximum Qty. when there is a reason to cap inventory (shelf life or an
/// existing Maximum Inventory), otherwise Fixed Reorder Qty. Make-to-order
/// items are recommended Order and never auto-flipped.
/// Port of the standalone BC Replenishment Policy Advisor onto the shared engine.
/// </summary>
codeunit 73569814 "GSO Policy Advisor"
{
    Permissions = tabledata Item = rm,
                  tabledata "GSO Setup" = ri,
                  tabledata "GSO Calculation Log" = ri;

    var
        Setup: Record "GSO Setup";
        DemandStats: Codeunit "GSO Demand Statistics";
        SetupLoaded: Boolean;
        ItemNotFoundLbl: Label 'Item not found.';
        NotInventoryLbl: Label 'Not an inventory item: a reordering policy does not apply.';
        ItemBlockedLbl: Label 'Item is blocked.';
        ExcludedLbl: Label 'Item is excluded from inventory planning.';
        MTOLbl: Label 'Make-to-order: keep Reordering Policy = Order so each supply pegs to one demand. Its components are make-to-stock and should be advised individually.';
        InsufficientLbl: Label 'Only %1 day(s) with demand (minimum %2). Not enough sales history to classify the demand pattern.', Comment = '%1 = demand days found, %2 = minimum required';
        LumpyLbl: Label '%1 demand: stock turns over infrequently (ADI %2 >= %3). Lot-for-Lot orders to each demand and holds no standing stock.', Comment = '%1 = pattern, %2 = ADI, %3 = threshold';
        PerishableLbl: Label '%1 demand with a shelf life set. Maximum Qty. caps standing stock so nothing expires. Set Reorder Point and Maximum Inventory.', Comment = '%1 = pattern';
        MaxInvLbl: Label '%1 demand with a Maximum Inventory cap already set. Maximum Qty. refills up to that ceiling at the reorder point.', Comment = '%1 = pattern';
        FixedLbl: Label '%1 demand, no inventory cap. Fixed Reorder Qty. orders a fixed economic quantity (EOQ) at the reorder point. Set Reorder Point and Reorder Quantity.', Comment = '%1 = pattern';
        SmoothTxt: Label 'Smooth';
        ErraticTxt: Label 'Erratic';
        IntermittentTxt: Label 'Intermittent';
        LumpyTxt: Label 'Lumpy';
        UnknownTxt: Label 'Unknown';
        ProgressLbl: Label 'Advising replenishment policy...\#1######### / #2#########', Comment = '#1 = current item counter, #2 = total items';
        ConfirmItemApplyQst: Label 'Advise on and apply the reordering policy for item %1?', Comment = '%1 = item number';
        ConfirmItemApplyAndLogQst: Label 'Advise on and apply the reordering policy for item %1 and log the recommendation?', Comment = '%1 = item number';
        ConfirmItemLogOnlyQst: Label 'Log the reordering policy recommendation for item %1?', Comment = '%1 = item number';
        ConfirmItemReadOnlyQst: Label 'Calculate the reordering policy recommendation for item %1 in read-only mode?', Comment = '%1 = item number';
        ItemUnavailableMsg: Label 'The approved item is unavailable or ineligible for policy advice.';

    /// <summary>
    /// Advises a policy for one item; optionally writes it back (subject to setup).
    /// </summary>
    procedure AdviseForItem(ItemNo: Code[20]; Apply: Boolean; var Pattern: Text[30]; var Note: Text[250]): Enum "GSO Policy Recommendation"
    begin
        exit(RunAdvice(ItemNo, Apply, true, Pattern, Note));
    end;

    /// <summary>
    /// Preview: advises without applying and without logging.
    /// </summary>
    procedure AdvisePreview(ItemNo: Code[20]; var Pattern: Text[30]; var Note: Text[250]): Enum "GSO Policy Recommendation"
    begin
        exit(RunAdvice(ItemNo, false, false, Pattern, Note));
    end;

    local procedure RunAdvice(ItemNo: Code[20]; Apply: Boolean; DoLog: Boolean; var Pattern: Text[30]; var Note: Text[250]): Enum "GSO Policy Recommendation"
    var
        Item: Record Item;
    begin
        EnsureSetup();
        if not Item.Get(ItemNo) then begin
            Pattern := '';
            Note := ItemNotFoundLbl;
            exit(Enum::"GSO Policy Recommendation"::"Insufficient Data");
        end;
        exit(AdviseItem(Item, Apply, DoLog, Pattern, Note));
    end;

    internal procedure AdviseItem(Item: Record Item; Apply: Boolean; DoLog: Boolean; var Pattern: Text[30]; var Note: Text[250]): Enum "GSO Policy Recommendation"
    var
        Applied: Boolean;
    begin
        exit(AdviseItem(Item, Apply, DoLog, Pattern, Note, Applied));
    end;

    local procedure AdviseItem(Item: Record Item; Apply: Boolean; DoLog: Boolean; var Pattern: Text[30]; var Note: Text[250]; var Applied: Boolean): Enum "GSO Policy Recommendation"
    var
        Recommendation: Enum "GSO Policy Recommendation";
        AvgDemand: Decimal;
        StdDev: Decimal;
        Observations: Integer;
        ADI: Decimal;
        CV2: Decimal;
        ResultCode: Enum "GSO Result Code";
    begin
        EnsureSetup();
        Applied := false;
        Pattern := '';
        Note := '';

        if not CheckEligible(Item, Recommendation, ResultCode, Note) then begin
            LogAdvice(Item, 0, 0, 0, 0, 0, Pattern, Recommendation, false, DoLog, ResultCode, Note);
            exit(Recommendation);
        end;

        DemandStats.ComputeDemandStats(Item."No.", Setup."History Window (Days)", AvgDemand, StdDev, Observations, ADI, CV2);

        if Observations < Setup."Min Demand Observations" then begin
            Recommendation := Recommendation::"Insufficient Data";
            Pattern := UnknownTxt;
            Note := CopyStr(StrSubstNo(InsufficientLbl, Observations, Setup."Min Demand Observations"), 1, MaxStrLen(Note));
            LogAdvice(Item, AvgDemand, Observations, ADI, CV2, 0, Pattern, Recommendation, false, DoLog, ResultCode::"Insufficient Demand Data", Note);
            exit(Recommendation);
        end;

        Pattern := ClassifyPattern(ADI, CV2);
        Recommendation := Recommend(Item, ADI, Pattern, Note);

        Applied := ApplyPolicy(Item, Recommendation, Apply);

        LogAdvice(Item, AvgDemand, Observations, ADI, CV2, StdDev, Pattern, Recommendation, Applied, DoLog, ResultCode::OK, Note);
        exit(Recommendation);
    end;

    /// <summary>
    /// False, with the recommendation, result code and note set, when the item
    /// gets no demand-based advice. The result code is logged, so the log tells
    /// skipped items apart from real advice.
    /// </summary>
    local procedure CheckEligible(Item: Record Item; var Recommendation: Enum "GSO Policy Recommendation"; var ResultCode: Enum "GSO Result Code"; var Note: Text[250]): Boolean
    begin
        Recommendation := Recommendation::"Insufficient Data";
        case true of
            Item.Type <> Item.Type::Inventory:
                begin
                    ResultCode := ResultCode::"Not an Inventory Item";
                    Note := NotInventoryLbl;
                end;
            Item.Blocked:
                begin
                    ResultCode := ResultCode::"Item Blocked";
                    Note := ItemBlockedLbl;
                end;
            Item."GSO IP Exclude From Planning":
                begin
                    ResultCode := ResultCode::Excluded;
                    Note := ExcludedLbl;
                end;
            Setup."Skip Make-to-Order" and DemandStats.IsMakeToOrder(Item):
                begin
                    Recommendation := Recommendation::Order;
                    ResultCode := ResultCode::"Make-to-Order Skipped";
                    Note := MTOLbl;
                end;
            else
                exit(true);
        end;
        exit(false);
    end;

    /// <summary>
    /// Writes the recommended policy to the item when setup allows it. Applies
    /// only the three make-to-stock policies; never auto-flips to Order.
    /// </summary>
    local procedure ApplyPolicy(var Item: Record Item; Recommendation: Enum "GSO Policy Recommendation"; Apply: Boolean): Boolean
    begin
        if not (Apply and Setup."Auto-Update Policy") then
            exit(false);
        case Recommendation of
            Recommendation::"Fixed Reorder Qty.":
                Item.Validate("Reordering Policy", Item."Reordering Policy"::"Fixed Reorder Qty.");
            Recommendation::"Maximum Qty.":
                Item.Validate("Reordering Policy", Item."Reordering Policy"::"Maximum Qty.");
            Recommendation::"Lot-for-Lot":
                Item.Validate("Reordering Policy", Item."Reordering Policy"::"Lot-for-Lot");
            else
                exit(false);
        end;
        Item.Modify(true);
        exit(true);
    end;

    internal procedure GetWriteSettings(var Apply: Boolean; var LogHistory: Boolean)
    begin
        EnsureSetup();
        Apply := Setup."Auto-Update Policy";
        LogHistory := Setup."Log History";
    end;

    internal procedure AdviseItemInteractively(ItemToAdvise: Record Item; var Recommendation: Enum "GSO Policy Recommendation"; var Pattern: Text[30]; var Note: Text[250]): Boolean
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
        Apply: Boolean;
        LogHistory: Boolean;
        Question: Text;
    begin
        GetWriteSettings(Apply, LogHistory);
        case true of
            Apply and LogHistory:
                Question := ConfirmItemApplyAndLogQst;
            Apply:
                Question := ConfirmItemApplyQst;
            LogHistory:
                Question := ConfirmItemLogOnlyQst;
            else
                Question := ConfirmItemReadOnlyQst;
        end;
        if not Confirm(StrSubstNo(Question, ItemToAdvise."No."), false) then
            exit(false);

        if not RunAll.GetEligibleBulkItem(ItemToAdvise.SystemId, Item, Apply) then begin
            Message(ItemUnavailableMsg);
            exit(false);
        end;

        Recommendation := AdviseItem(Item, Apply, LogHistory, Pattern, Note);
        exit(true);
    end;

    /// <summary>
    /// Bulk advice for the items filtered on the record passed in.
    /// Write-capable runs commit after every 100 visited identities, including skips.
    /// </summary>
    procedure AdviseBulk(var ItemFilter: Record Item; Apply: Boolean): Integer
    var
        RunAll: Codeunit "GSO Run All";
        PoliciesApplied: Integer;
    begin
        exit(AdviseBulkForItems(RunAll.CollectBulkItemIds(ItemFilter), Apply, PoliciesApplied));
    end;

    internal procedure AdviseBulkForItems(ItemIds: List of [Guid]; Apply: Boolean; var PoliciesApplied: Integer): Integer
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
        Pattern: Text[30];
        Note: Text[250];
        ProgressDialog: Dialog;
        ItemId: Guid;
        Visited: Integer;
        Done: Integer;
        Applied: Boolean;
        LogsPending: Boolean;
    begin
        EnsureSetup();
        PoliciesApplied := 0;
        if ItemIds.Count() = 0 then
            exit(0);

        Apply := Apply and Setup."Auto-Update Policy";
        OpenProgress(ProgressDialog, ItemIds.Count());

        foreach ItemId in ItemIds do begin
            Visited += 1;
            UpdateProgress(ProgressDialog, Visited);
            if RunAll.GetEligibleBulkItem(ItemId, Item, Apply) then begin
                AdviseItem(Item, Apply, true, Pattern, Note, Applied);
                if Applied then
                    PoliciesApplied += 1;
                Done += 1;
                LogsPending := Setup."Log History";
            end;
            RunAll.CommitBulkCheckpoint(Visited, Apply, LogsPending);
        end;

        CloseProgress(ProgressDialog);
        exit(Done);
    end;

    local procedure OpenProgress(var ProgressDialog: Dialog; Total: Integer)
    begin
        if not GuiAllowed() then
            exit;
        ProgressDialog.Open(ProgressLbl);
        ProgressDialog.Update(2, Format(Total));
    end;

    local procedure UpdateProgress(var ProgressDialog: Dialog; Done: Integer)
    begin
        if GuiAllowed() then
            ProgressDialog.Update(1, Format(Done));
    end;

    local procedure CloseProgress(var ProgressDialog: Dialog)
    begin
        if GuiAllowed() then
            ProgressDialog.Close();
    end;

    local procedure ClassifyPattern(ADI: Decimal; CV2: Decimal): Text[30]
    begin
        if ADI < Setup."Lumpy ADI Threshold" then begin
            if CV2 < Setup."Erratic CV2 Threshold" then
                exit(SmoothTxt);
            exit(ErraticTxt);
        end;
        if CV2 < Setup."Erratic CV2 Threshold" then
            exit(IntermittentTxt);
        exit(LumpyTxt);
    end;

    local procedure Recommend(Item: Record Item; ADI: Decimal; Pattern: Text[30]; var Note: Text[250]): Enum "GSO Policy Recommendation"
    var
        Recommendation: Enum "GSO Policy Recommendation";
    begin
        if ADI >= Setup."Lumpy ADI Threshold" then begin
            Note := CopyStr(StrSubstNo(LumpyLbl, Pattern, Format(Round(ADI, 0.01), 0, 9), Format(Setup."Lumpy ADI Threshold", 0, 9)), 1, MaxStrLen(Note));
            exit(Recommendation::"Lot-for-Lot");
        end;

        if Setup."Perishable Means Max Qty." and HasShelfLife(Item) then begin
            Note := CopyStr(StrSubstNo(PerishableLbl, Pattern), 1, MaxStrLen(Note));
            exit(Recommendation::"Maximum Qty.");
        end;

        if Item."Maximum Inventory" > 0 then begin
            Note := CopyStr(StrSubstNo(MaxInvLbl, Pattern), 1, MaxStrLen(Note));
            exit(Recommendation::"Maximum Qty.");
        end;

        Note := CopyStr(StrSubstNo(FixedLbl, Pattern), 1, MaxStrLen(Note));
        exit(Recommendation::"Fixed Reorder Qty.");
    end;

    local procedure HasShelfLife(Item: Record Item): Boolean
    begin
        // Standard proxy for shelf life: the Expiration Calculation date formula.
        exit(Format(Item."Expiration Calculation") <> '');
    end;

    local procedure LogAdvice(Item: Record Item; AvgD: Decimal; Obs: Integer; ADI: Decimal; CV2: Decimal; StdDev: Decimal; Pattern: Text[30]; Recommendation: Enum "GSO Policy Recommendation"; Applied: Boolean; DoLog: Boolean; ResultCode: Enum "GSO Result Code"; Note: Text[250])
    var
        LogEntry: Record "GSO Calculation Log";
    begin
        if not DoLog then
            exit;
        if not Setup."Log History" then
            exit;
        LogEntry.Init();
        LogEntry."Calculation Type" := LogEntry."Calculation Type"::"Policy Advice";
        LogEntry."Item No." := Item."No.";
        LogEntry."Calculation DateTime" := CurrentDateTime();
        LogEntry."User ID" := CopyStr(UserId(), 1, MaxStrLen(LogEntry."User ID"));
        LogEntry."Avg Daily Demand" := AvgD;
        LogEntry."Demand Std Dev" := StdDev;
        LogEntry."Demand Observations" := Obs;
        LogEntry."Avg Demand Interval (ADI)" := ADI;
        LogEntry."Demand CV Squared" := CV2;
        LogEntry."Demand Pattern" := Pattern;
        LogEntry."Recommended Policy" := Recommendation;
        LogEntry.Applied := Applied;
        LogEntry."Result Code" := ResultCode;
        LogEntry.Note := Note;
        LogEntry.Insert(true);
    end;

    internal procedure UseSetup(RunSetup: Record "GSO Setup")
    begin
        Setup := RunSetup;
        SetupLoaded := true;
    end;

    local procedure EnsureSetup()
    begin
        if not SetupLoaded then begin
            Setup.GetSetup();
            SetupLoaded := true;
        end;
    end;
}
