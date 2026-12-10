namespace GMSoft.InventoryPlanning.Demo;

/// <summary>
/// The 90-day sales patterns of the test manual's Track B items (section 4.2.2).
/// </summary>
enum 60200 "GSO Test History Profile"
{
    Extensible = false;

    value(0; None) { Caption = 'None'; }
    value(1; Alt) { Caption = 'Alternating'; }
    value(2; Steady) { Caption = 'Steady'; }
    value(3; Erratic) { Caption = 'Erratic'; }
    value(4; Intermittent) { Caption = 'Intermittent'; }
    value(5; Lumpy) { Caption = 'Lumpy'; }
    value(6; Ramp) { Caption = 'Ramp'; }
    value(7; Sparse) { Caption = 'Sparse'; }
}
