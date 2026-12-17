namespace GMSoft.InventoryPlanning.Demo;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Planning;
using Microsoft.Inventory.Posting;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.Posting;
using Microsoft.Purchases.Vendor;

/// <summary>
/// Creates the T-* items of the test manual's Track B (section 4.2), with the
/// exact history its expected values are calculated from. Dates are relative
/// to the work date W. Each item is committed on its own, and items that
/// already exist are skipped, so an interrupted run can simply be repeated.
/// </summary>
codeunit 60201 "GSO Test Data"
{
    var
        SourceItem: Record Item;
        DocumentNoTxt: Label 'GSOTEST', Locked = true;
        LocationCodeTxt: Label 'GSOTEST', Locked = true;
        LocationNameTxt: Label 'Inventory Planning test location', Locked = true;
        DaysFormulaTxt: Label '<%1D>', Locked = true, Comment = '%1 = number of days';
        NoSourceItemErr: Label 'The test data copies posting groups from an existing inventory item, but this company has none. Create one inventory item with an inventory posting group and a general product posting group, then try again.';
        NoVendorErr: Label 'The test data receives purchase orders for T-RCPT, but this company has no vendor that can be used. Create a vendor with posting groups, then try again.';

    /// <summary>
    /// Creates the test items and posts their history. Returns the number of
    /// items created; existing items are left as they are.
    /// </summary>
    procedure CreateTestData() Created: Integer
    var
        Profile: Enum "GSO Test History Profile";
    begin
        FindSourceItem();
        Created += CreatePlainItem('T-ALT', 'Test: alternating demand', Profile::Alt);
        Created += CreatePlainItem('T-STEADY', 'Test: steady demand', Profile::Steady);
        Created += CreatePlainItem('T-ERRATIC', 'Test: erratic demand', Profile::Erratic);
        Created += CreatePlainItem('T-INTERMIT', 'Test: intermittent demand', Profile::Intermittent);
        Created += CreatePlainItem('T-LUMPY', 'Test: lumpy demand', Profile::Lumpy);
        Created += CreatePlainItem('T-RAMP', 'Test: demand ramping up', Profile::Ramp);
        Created += CreatePlainItem('T-SPARSE', 'Test: sparse demand', Profile::Sparse);
        Created += CreatePlainItem('T-NOHIST', 'Test: no history', Profile::None);
        Created += CreateItemsWithPlanningSettings();
        Created += CreateItemsWithOrderSettings();
        Created += CreateItemsChangedAfterPosting();
        Created += CreateServiceItem();
        Created += CreateReceiptItem();
        Created += CreateReturnItem();
        Created += CreateSkuItem();
    end;

    local procedure CreatePlainItem(ItemNo: Code[20]; Description: Text[100]; Profile: Enum "GSO Test History Profile"): Integer
    var
        Item: Record Item;
    begin
        if not StartItem(ItemNo, Description, Item) then
            exit(0);
        PostHistory(ItemNo, Profile);
        Commit();
        exit(1);
    end;

    local procedure CreateItemsWithPlanningSettings() Created: Integer
    var
        Item: Record Item;
        Profile: Enum "GSO Test History Profile";
    begin
        if StartItem('T-ALT99', 'Test: 99% service level', Item) then begin
            Item.Validate("GSO Service Level %", 99);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-EXCL', 'Test: excluded from planning', Item) then begin
            Item."Safety Stock Quantity" := 5;
            Item."Reorder Point" := 5;
            Item."Reorder Quantity" := 5;
            Item.Validate("GSO IP Exclude From Planning", true);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-MTO', 'Test: Order policy', Item) then begin
            Item.Validate("Reordering Policy", Item."Reordering Policy"::Order);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-MAXINV', 'Test: Fixed policy, maximum 50', Item) then begin
            Item.Validate("Reordering Policy", Item."Reordering Policy"::"Fixed Reorder Qty.");
            Item."Maximum Inventory" := 50;
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-MAXQTY', 'Test: Maximum Qty. policy, maximum 50', Item) then begin
            Item.Validate("Reordering Policy", Item."Reordering Policy"::"Maximum Qty.");
            Item."Maximum Inventory" := 50;
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-PERISH', 'Test: 30-day shelf life', Item) then begin
            Evaluate(Item."Expiration Calculation", StrSubstNo(DaysFormulaTxt, 30));
            Created += FinishItem(Item, Profile::Alt);
        end;
    end;

    local procedure CreateItemsWithOrderSettings() Created: Integer
    var
        Item: Record Item;
        Profile: Enum "GSO Test History Profile";
    begin
        if StartItem('T-MOQ', 'Test: minimum order quantity 500', Item) then begin
            Item.Validate("Minimum Order Quantity", 500);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-MULT', 'Test: order multiple 100', Item) then begin
            Item.Validate("Order Multiple", 100);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-MAXOQ', 'Test: multiple 100, maximum order 250', Item) then begin
            Item.Validate("Order Multiple", 100);
            Item.Validate("Maximum Order Quantity", 250);
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-NOLT', 'Test: no lead time', Item) then begin
            Clear(Item."Lead Time Calculation");
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-PROD', 'Test: produced, 10-day lead time', Item) then begin
            Item.Validate("Replenishment System", Item."Replenishment System"::"Prod. Order");
            Evaluate(Item."Lead Time Calculation", StrSubstNo(DaysFormulaTxt, 10));
            Created += FinishItem(Item, Profile::Alt);
        end;
        if StartItem('T-DYN', 'Test: dynamic provider', Item) then begin
            Item.Validate("Reordering Policy", Item."Reordering Policy"::"Fixed Reorder Qty.");
            Created += FinishItem(Item, Profile::Alt);
        end;
    end;

    /// <summary>
    /// T-BLOCKED and T-NOCOST: a blocked item can't be posted to, so these
    /// settings go on after the history.
    /// </summary>
    local procedure CreateItemsChangedAfterPosting() Created: Integer
    var
        Item: Record Item;
        Profile: Enum "GSO Test History Profile";
    begin
        if StartItem('T-NOCOST', 'Test: zero unit cost', Item) then begin
            PostHistory(Item."No.", Profile::Alt);
            Item.Get(Item."No.");
            Item.Validate("Last Direct Cost", 0);
            Created += FinishItem(Item, Profile::None);
        end;
        if StartItem('T-BLOCKED', 'Test: blocked', Item) then begin
            PostHistory(Item."No.", Profile::Alt);
            Item.Get(Item."No.");
            Item.Validate(Blocked, true);
            Created += FinishItem(Item, Profile::None);
        end;
    end;

    local procedure CreateServiceItem(): Integer
    var
        Item: Record Item;
    begin
        if Item.Get('T-SERVICE') then
            exit(0);
        InsertItem('T-SERVICE', 'Test: service item', Item.Type::Service, Item);
        Commit();
        exit(1);
    end;

    /// <summary>
    /// T-RCPT: three received purchase orders, 5, 7 and 9 days from order to
    /// receipt (mean 7, standard deviation 2).
    /// </summary>
    local procedure CreateReceiptItem(): Integer
    var
        Item: Record Item;
        Vendor: Record Vendor;
        Profile: Enum "GSO Test History Profile";
    begin
        if not StartItem('T-RCPT', 'Test: purchase receipt history', Item) then
            exit(0);
        FindVendor(Vendor);
        PostHistory(Item."No.", Profile::Alt);
        ReceivePurchaseOrder(Vendor."No.", Item."No.", WorkDate() - 60, WorkDate() - 55);
        ReceivePurchaseOrder(Vendor."No.", Item."No.", WorkDate() - 40, WorkDate() - 33);
        ReceivePurchaseOrder(Vendor."No.", Item."No.", WorkDate() - 20, WorkDate() - 11);
        Commit();
        exit(1);
    end;

    /// <summary>
    /// T-RETURN: returns net the last two days to no demand, leaving 88 demand
    /// days.
    /// </summary>
    local procedure CreateReturnItem(): Integer
    var
        Item: Record Item;
        Profile: Enum "GSO Test History Profile";
    begin
        if not StartItem('T-RETURN', 'Test: sales returns', Item) then
            exit(0);
        PostHistory(Item."No.", Profile::Alt);
        PostItemJnlLine(Item."No.", "Item Ledger Entry Type"::Sale, WorkDate(), -12);
        PostItemJnlLine(Item."No.", "Item Ledger Entry Type"::Sale, WorkDate() - 1, -20);
        Commit();
        exit(1);
    end;

    local procedure CreateSkuItem(): Integer
    var
        Item: Record Item;
        StockkeepingUnit: Record "Stockkeeping Unit";
        Profile: Enum "GSO Test History Profile";
    begin
        if not StartItem('T-SKU', 'Test: stockkeeping unit', Item) then
            exit(0);
        PostHistory(Item."No.", Profile::Alt);
        StockkeepingUnit.Init();
        StockkeepingUnit."Item No." := Item."No.";
        StockkeepingUnit."Location Code" := GetTestLocation();
        StockkeepingUnit.Insert(true);
        StockkeepingUnit."Safety Stock Quantity" := 1;
        StockkeepingUnit."Reorder Point" := 1;
        StockkeepingUnit.Modify(true);
        Commit();
        exit(1);
    end;

    local procedure GetTestLocation(): Code[10]
    var
        Location: Record Location;
    begin
        if not Location.Get(LocationCodeTxt) then begin
            Location.Init();
            Location.Code := LocationCodeTxt;
            Location.Name := LocationNameTxt;
            Location.Insert(true);
        end;
        exit(Location.Code);
    end;

    local procedure FindSourceItem()
    begin
        SourceItem.SetRange(Type, SourceItem.Type::Inventory);
        SourceItem.SetFilter("Inventory Posting Group", '<>%1', '');
        SourceItem.SetFilter("Gen. Prod. Posting Group", '<>%1', '');
        SourceItem.SetFilter("Base Unit of Measure", '<>%1', '');
        SourceItem.SetFilter("No.", '<>%1&<>%2', 'T-*', '*GSODEMO-*');
        if not SourceItem.FindFirst() then
            Error(NoSourceItemErr);
    end;

    local procedure FindVendor(var Vendor: Record Vendor)
    begin
        Vendor.SetRange(Blocked, Vendor.Blocked::" ");
        Vendor.SetFilter("Gen. Bus. Posting Group", '<>%1', '');
        Vendor.SetFilter("Vendor Posting Group", '<>%1', '');
        if not Vendor.FindFirst() then
            Error(NoVendorErr);
    end;

    /// <summary>
    /// Inserts the manual's standard item; false when it already exists.
    /// </summary>
    local procedure StartItem(ItemNo: Code[20]; Description: Text[100]; var Item: Record Item): Boolean
    begin
        Clear(Item);
        if Item.Get(ItemNo) then
            exit(false);
        InsertItem(ItemNo, Description, Item.Type::Inventory, Item);
        exit(true);
    end;

    local procedure FinishItem(var Item: Record Item; Profile: Enum "GSO Test History Profile"): Integer
    begin
        Item.Modify(true);
        PostHistory(Item."No.", Profile);
        Commit();
        exit(1);
    end;

    local procedure InsertItem(ItemNo: Code[20]; Description: Text[100]; ItemType: Enum "Item Type"; var Item: Record Item)
    begin
        Item.Init();
        Item."No." := ItemNo;
        Item.Insert(true);
        Item.Validate(Description, Description);
        Item.Validate(Type, ItemType);
        Item.Validate("Base Unit of Measure", SourceItem."Base Unit of Measure");
        if ItemType = ItemType::Inventory then
            Item.Validate("Inventory Posting Group", SourceItem."Inventory Posting Group");
        Item.Validate("Gen. Prod. Posting Group", SourceItem."Gen. Prod. Posting Group");
        Item.Validate("VAT Prod. Posting Group", SourceItem."VAT Prod. Posting Group");
        Item.Validate("Last Direct Cost", 20);
        Item.Validate("Replenishment System", Item."Replenishment System"::Purchase);
        Evaluate(Item."Lead Time Calculation", StrSubstNo(DaysFormulaTxt, 7));
        Item.Modify(true);
    end;

    /// <summary>
    /// Opening stock on W-90 for the profile total, then sales on days 1 to 90
    /// (day 1 = W-89, day 90 = W), so stock ends at 0.
    /// </summary>
    local procedure PostHistory(ItemNo: Code[20]; Profile: Enum "GSO Test History Profile")
    var
        Total: Decimal;
        Day: Integer;
    begin
        for Day := 1 to 90 do
            Total += QtyOnDay(Profile, Day);
        if Total = 0 then
            exit;
        PostItemJnlLine(ItemNo, "Item Ledger Entry Type"::"Positive Adjmt.", WorkDate() - 90, Total);
        for Day := 1 to 90 do
            if QtyOnDay(Profile, Day) <> 0 then
                PostItemJnlLine(ItemNo, "Item Ledger Entry Type"::Sale, WorkDate() - 90 + Day, QtyOnDay(Profile, Day));
    end;

    local procedure QtyOnDay(Profile: Enum "GSO Test History Profile"; Day: Integer): Decimal
    begin
        case Profile of
            Profile::Alt, Profile::Steady, Profile::Erratic:
                exit(EveryDayQty(Profile, Day));
            Profile::Intermittent:
                exit(EveryThirdDayQty(Day, 30, 30));
            Profile::Lumpy:
                exit(EveryThirdDayQty(Day, 5, 55));
            Profile::Ramp:
                exit(QtyFromDay(Day, 61, 5, 20));
            Profile::Sparse:
                exit(QtyFromDay(Day, 81, 0, 10));
        end;
        exit(0);
    end;

    local procedure EveryDayQty(Profile: Enum "GSO Test History Profile"; Day: Integer): Decimal
    begin
        case Profile of
            Profile::Alt:
                exit(OddOrEven(Day, 8, 12));
            Profile::Erratic:
                exit(OddOrEven(Day, 2, 18));
        end;
        exit(10);
    end;

    local procedure EveryThirdDayQty(Day: Integer; OddQty: Decimal; EvenQty: Decimal): Decimal
    begin
        if Day mod 3 = 0 then
            exit(OddOrEven(Day, OddQty, EvenQty));
        exit(0);
    end;

    local procedure QtyFromDay(Day: Integer; FromDay: Integer; QtyBefore: Decimal; QtyFrom: Decimal): Decimal
    begin
        if Day < FromDay then
            exit(QtyBefore);
        exit(QtyFrom);
    end;

    local procedure OddOrEven(Day: Integer; OddQty: Decimal; EvenQty: Decimal): Decimal
    begin
        if Day mod 2 = 1 then
            exit(OddQty);
        exit(EvenQty);
    end;

    local procedure ReceivePurchaseOrder(VendorNo: Code[20]; ItemNo: Code[20]; OrderDate: Date; ReceiptDate: Date)
    var
        PurchaseHeader: Record "Purchase Header";
        PurchaseLine: Record "Purchase Line";
    begin
        PurchaseHeader.Init();
        PurchaseHeader."Document Type" := PurchaseHeader."Document Type"::Order;
        PurchaseHeader.Insert(true);
        PurchaseHeader.Validate("Buy-from Vendor No.", VendorNo);
        PurchaseHeader.Validate("Order Date", OrderDate);
        PurchaseHeader.Validate("Posting Date", ReceiptDate);
        PurchaseHeader.Modify(true);

        PurchaseLine.Init();
        PurchaseLine."Document Type" := PurchaseHeader."Document Type";
        PurchaseLine."Document No." := PurchaseHeader."No.";
        PurchaseLine."Line No." := 10000;
        PurchaseLine.Validate(Type, PurchaseLine.Type::Item);
        PurchaseLine.Validate("No.", ItemNo);
        PurchaseLine.Validate(Quantity, 1);
        PurchaseLine.Validate("Direct Unit Cost", 20);
        PurchaseLine.Validate("Order Date", OrderDate);
        PurchaseLine.Insert(true);

        PurchaseHeader.Receive := true;
        PurchaseHeader.Invoice := false;
        PurchaseHeader.Modify(false);
        Codeunit.Run(Codeunit::"Purch.-Post", PurchaseHeader);
    end;

    local procedure PostItemJnlLine(ItemNo: Code[20]; EntryType: Enum "Item Ledger Entry Type"; PostingDate: Date; Qty: Decimal)
    var
        ItemJnlLine: Record "Item Journal Line";
        ItemJnlPostLine: Codeunit "Item Jnl.-Post Line";
    begin
        ItemJnlLine.Init();
        ItemJnlLine.Validate("Posting Date", PostingDate);
        ItemJnlLine."Document Date" := PostingDate;
        ItemJnlLine."Document No." := DocumentNoTxt;
        ItemJnlLine.Validate("Entry Type", EntryType);
        ItemJnlLine.Validate("Item No.", ItemNo);
        ItemJnlLine.Validate(Quantity, Qty);
        ItemJnlPostLine.RunWithCheck(ItemJnlLine);
    end;
}
