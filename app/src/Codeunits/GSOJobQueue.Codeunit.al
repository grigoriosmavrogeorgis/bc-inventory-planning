namespace GMSoft.InventoryPlanning;

using Microsoft.Inventory.Item;
using System.Threading;

/// <summary>
/// Job Queue entry point for scheduled recalculation. The Parameter String on
/// the Job Queue Entry selects what runs: SAFETYSTOCK, REORDERPOINT, EOQ,
/// ADVISOR, or ALL (also when empty). Any other value is an error, so a typo
/// never widens a scheduled job into a full run. Results are applied and logged.
/// </summary>
codeunit 73569817 "GSO Job Queue"
{
    TableNo = "Job Queue Entry";

    var
        UnknownParameterErr: Label 'The Parameter String "%1" is not valid for the Inventory Planning job. Use SAFETYSTOCK, REORDERPOINT, EOQ, ADVISOR or ALL (or leave it empty for ALL).', Comment = '%1 = the parameter string on the job queue entry';

    trigger OnRun()
    var
        Item: Record Item;
        SafetyStockCalc: Codeunit "GSO Safety Stock";
        ReorderPointCalc: Codeunit "GSO Reorder Point";
        EOQCalc: Codeunit "GSO EOQ";
        PolicyAdvisor: Codeunit "GSO Policy Advisor";
        RunAll: Codeunit "GSO Run All";
        Telemetry: Codeunit "GSO Telemetry";
        Param: Text;
        Processed: Integer;
        StartTime: DateTime;
    begin
        StartTime := CurrentDateTime();
        Param := UpperCase(DelChr(Rec."Parameter String", '<>', ' '));

        case Param of
            'SAFETYSTOCK':
                Processed := SafetyStockCalc.CalculateBulk(Item, 0, true);
            'REORDERPOINT':
                Processed := ReorderPointCalc.CalculateBulk(Item, true);
            'EOQ':
                Processed := EOQCalc.CalculateBulk(Item, true);
            'ADVISOR':
                Processed := PolicyAdvisor.AdviseBulk(Item, true);
            '', 'ALL':
                Processed := RunAll.RunBulk(Item, true);
            else
                Error(UnknownParameterErr, Rec."Parameter String");
        end;

        Telemetry.LogScheduledRun(Param, Processed, CurrentDateTime() - StartTime);
    end;
}
