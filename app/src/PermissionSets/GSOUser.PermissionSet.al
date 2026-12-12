namespace GMSoft.InventoryPlanning;

/// <summary>
/// Planner access: run the calculators, use the worksheet, read the log and
/// setup. A codeunit's Permissions property only raises an indirect
/// permission the user already has, so the planner gets indirect Insert on
/// the log (every logged calculation inserts a row) and on setup (GetSetup
/// creates the record when it is missing). Direct writes stay with the admin
/// set. Item writes rely on the user's standard Business Central permissions.
/// </summary>
permissionset 73569804 "GSO - User"
{
    Caption = 'Inventory Planning - User';
    Assignable = true;

    Permissions =
        tabledata "GSO Setup" = Ri,
        tabledata "GSO Calculation Log" = Ri,
        tabledata "GSO Planning Proposal" = RIMD,
        table "GSO Setup" = X,
        table "GSO Calculation Log" = X,
        table "GSO Planning Proposal" = X,
        codeunit "GSO Demand Statistics" = X,
        codeunit "GSO Math" = X,
        codeunit "GSO Safety Stock" = X,
        codeunit "GSO Reorder Point" = X,
        codeunit "GSO EOQ" = X,
        codeunit "GSO Policy Advisor" = X,
        codeunit "GSO Run All" = X,
        codeunit "GSO Planning Provider" = X,
        codeunit "GSO Job Queue" = X,
        codeunit "GSO Install" = X,
        codeunit "GSO Upgrade" = X,
        codeunit "GSO Telemetry" = X,
        page "GSO Setup" = X,
        page "GSO Calculation Log" = X,
        page "GSO Planning Worksheet" = X;
}
