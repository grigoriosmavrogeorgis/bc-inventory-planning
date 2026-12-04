namespace GMSoft.InventoryPlanning.Test;

using GMSoft.InventoryPlanning;
using Microsoft.Inventory.Item;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Calculations run as a planner: the "GSO - User" set on top of standard
/// Business Central access to items and ledgers, with Log History on. The
/// other test codeunits run with permissions disabled, so they cannot catch a
/// permission set that is missing what the calculators write.
/// Test data is created before the permissions are lowered.
/// </summary>
codeunit 50211 "GSO Permission Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        TestLib: Codeunit "GSO Test Library";
        PermissionsMock: Codeunit "Permissions Mock";
        BaseAppRoleTxt: Label 'D365 BUS FULL ACCESS', Locked = true;
        PlannerRoleTxt: Label 'GSO - USER', Locked = true;

    local procedure CreateSmoothItem(var Item: Record Item)
    begin
        TestLib.CreateItem(Item);
        TestLib.AddSales(Item."No.", 0, 89, 1, 9, 11);
    end;

    local procedure ActAsPlanner()
    begin
        PermissionsMock.Set(BaseAppRoleTxt);
        PermissionsMock.Assign(PlannerRoleTxt);
    end;

    [Test]
    procedure Planner_RunAll_WritesAndLogs()
    var
        Item: Record Item;
        RunAll: Codeunit "GSO Run All";
    begin
        TestLib.InitSetup(); // Log History on
        CreateSmoothItem(Item);

        ActAsPlanner();
        RunAll.RunForItem(Item."No.", true);
        PermissionsMock.Stop();

        Item.Get(Item."No.");
        Assert.IsTrue(Item."Reorder Point" > 0, 'The planner''s run writes the item');
        Assert.IsTrue(TestLib.CountLog(Item."No.") >= 4, 'And logs every calculator: the planner may insert log entries through the app');
    end;

    [Test]
    procedure Planner_DynamicProvider_Logs()
    var
        Item: Record Item;
        Setup: Record "GSO Setup";
        LogEntry: Record "GSO Calculation Log";
        Provider: Codeunit "GSO Planning Provider";
        SS, ROP, RQ : Decimal;
        Served: Boolean;
    begin
        TestLib.InitSetup();
        Setup.GetSetup();
        Setup."Dynamic Provider Enabled" := true;
        Setup.Modify(false);
        CreateSmoothItem(Item);

        ActAsPlanner();
        Served := Provider.TryGetPlanningValues(Item."No.", SS, ROP, RQ);
        PermissionsMock.Stop();

        Assert.IsTrue(Served, 'A planner''s planning run gets calculated values');
        Assert.IsTrue(TestLib.FindLastLog(Item."No.", LogEntry."Calculation Type"::"Dynamic Supply", LogEntry), 'And the dynamic supply is logged');
    end;
}
