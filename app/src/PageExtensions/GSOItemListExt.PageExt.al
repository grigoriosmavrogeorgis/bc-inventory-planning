namespace GMSoft.InventoryPlanning;

using Microsoft.Inventory.Item;

/// <summary>
/// Adds bulk calculation actions and the Planning Worksheet to the Item List.
/// Bulk actions use the marked rows or the current list view with its filters.
/// </summary>
pageextension 73030576 "GSO Item List Ext" extends "Item List"
{
    ContextSensitiveHelpPage = 'running-the-calculators';

    actions
    {
        addlast(processing)
        {
            group(GSOPlanning)
            {
                Caption = 'Inventory Planning';
                Image = Planning;

                action(GSOWorksheet)
                {
                    ApplicationArea = All;
                    Caption = 'Planning Worksheet';
                    Image = Worksheet;
                    RunObject = page "GSO Planning Worksheet";
                    ToolTip = 'Open the planning worksheet to preview and selectively apply calculated values for a set of items.';
                }
                action(GSORunAllBulk)
                {
                    ApplicationArea = All;
                    Caption = 'Calculate All (Selected/Filtered Items)';
                    Image = Calculate;
                    ToolTip = 'Run policy advice, safety stock, reorder point and EOQ for the selected rows, or for every inventory item in the current filter when no multi-selection is made, and apply the results (subject to setup).';

                    trigger OnAction()
                    var
                        Item: Record Item;
                        RunAll: Codeunit "GSO Run All";
                        Telemetry: Codeunit "GSO Telemetry";
                        ConfirmQst: Label 'Calculate and apply planning values for %1 item(s)?', Comment = '%1 = number of items in scope';
                        DoneMsg: Label '%1 item(s) processed. See the calculation log for details.', Comment = '%1 = number of items processed';
                        ItemIds: List of [Guid];
                        Processed: Integer;
                        InScope: Integer;
                    begin
                        GetScope(Item);
                        ItemIds := RunAll.CollectBulkItemIds(Item);
                        InScope := ItemIds.Count();
                        if InScope = 0 then begin
                            Message(NoEligibleItemsMsg);
                            exit;
                        end;
                        if not Confirm(StrSubstNo(ConfirmQst, InScope), false) then
                            exit;
                        Processed := RunAll.RunBulkForItems(ItemIds, true);
                        Telemetry.LogBulkRun('ALL', InScope, Processed);
                        Message(DoneMsg, Processed);
                    end;
                }
                action(GSOAdviseBulk)
                {
                    ApplicationArea = All;
                    Caption = 'Advise Policy (Selected/Filtered Items)';
                    Image = SuggestItemPrice;
                    ToolTip = 'Classify demand and log a policy recommendation for the selected rows, or for every inventory item in the current filter when no multi-selection is made. Policies are written only if auto-update is enabled in setup.';

                    trigger OnAction()
                    var
                        Item: Record Item;
                        PolicyAdvisor: Codeunit "GSO Policy Advisor";
                        RunAll: Codeunit "GSO Run All";
                        Telemetry: Codeunit "GSO Telemetry";
                        ConfirmQst: Label 'Advise on and apply reordering policies for %1 eligible item(s)?', Comment = '%1 = number of eligible items';
                        ConfirmApplyAndLogQst: Label 'Advise on and apply reordering policies for %1 eligible item(s) and log the recommendations?', Comment = '%1 = number of eligible items';
                        ConfirmLogOnlyQst: Label 'Log reordering policy recommendations for %1 eligible item(s)?', Comment = '%1 = number of eligible items';
                        ConfirmReadOnlyQst: Label 'Calculate reordering policy recommendations for %1 eligible item(s) in read-only mode?', Comment = '%1 = number of eligible items';
                        DoneMsg: Label '%1 item(s) advised. See the calculation log for recommendations.', Comment = '%1 = number of items processed';
                        DoneApplyMsg: Label '%1 item(s) advised. %2 item policy update(s) made.', Comment = '%1 = number of items processed, %2 = number of policies updated';
                        DoneApplyAndLogMsg: Label '%1 item(s) advised. %2 item policy update(s) made. See the calculation log for recommendations.', Comment = '%1 = number of items processed, %2 = number of policies updated';
                        DoneReadOnlyMsg: Label '%1 item(s) advised in read-only mode.', Comment = '%1 = number of items processed';
                        ItemIds: List of [Guid];
                        Processed: Integer;
                        InScope: Integer;
                        PoliciesApplied: Integer;
                        Apply: Boolean;
                        LogHistory: Boolean;
                        Question: Text;
                        Completion: Text;
                    begin
                        GetScope(Item);
                        ItemIds := RunAll.CollectBulkItemIds(Item);
                        InScope := ItemIds.Count();
                        if InScope = 0 then begin
                            Message(NoEligibleItemsMsg);
                            exit;
                        end;

                        PolicyAdvisor.GetWriteSettings(Apply, LogHistory);
                        case true of
                            Apply and LogHistory:
                                begin
                                    Question := ConfirmApplyAndLogQst;
                                    Completion := DoneApplyAndLogMsg;
                                end;
                            Apply:
                                begin
                                    Question := ConfirmQst;
                                    Completion := DoneApplyMsg;
                                end;
                            LogHistory:
                                begin
                                    Question := ConfirmLogOnlyQst;
                                    Completion := DoneMsg;
                                end;
                            else
                                begin
                                    Question := ConfirmReadOnlyQst;
                                    Completion := DoneReadOnlyMsg;
                                end;
                        end;
                        if not Confirm(StrSubstNo(Question, InScope), false) then
                            exit;

                        Processed := PolicyAdvisor.AdviseBulkForItems(ItemIds, Apply, PoliciesApplied);
                        Telemetry.LogBulkRun('ADVISOR', InScope, Processed);
                        ShowAdviceResult(Completion, Processed, PoliciesApplied, Apply);
                    end;
                }
            }
        }
        addlast(Promoted)
        {
            group(Category_GSO)
            {
                Caption = 'Inventory Planning';
                actionref(GSOWorksheet_Promoted; GSOWorksheet) { }
                actionref(GSORunAllBulk_Promoted; GSORunAllBulk) { }
                actionref(GSOAdviseBulk_Promoted; GSOAdviseBulk) { }
            }
        }
    }

    var
        NoEligibleItemsMsg: Label 'There are no eligible items in the current selection or filter.';

    local procedure ShowAdviceResult(Completion: Text; Processed: Integer; PoliciesApplied: Integer; Apply: Boolean)
    var
        NoApprovedItemsMsg: Label 'The approved items are unavailable or ineligible for policy advice.';
    begin
        if Processed = 0 then begin
            Message(NoApprovedItemsMsg);
            exit;
        end;
        if Apply then
            Message(Completion, Processed, PoliciesApplied)
        else
            Message(Completion, Processed);
    end;

    local procedure GetScope(var Item: Record Item)
    begin
        CurrPage.SetSelectionFilter(Item);
        // The actions use the complete filtered view when there is only a
        // cursor or the client selects all visible rows without using marks.
        if not Item.MarkedOnly() then
            Item.Copy(Rec);
    end;
}
