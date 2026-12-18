/// A test helper, not a test: the edge rows of the Tableau views (OcuDocket.BI.Tableau), written into the product's tables by SQL.
/// The caller opens a transaction before Insert and rolls it back after its reads, so that the rows never stay (a test of
/// OcuDocket.Test.BI.TableauViewsTest). STACK ONLY, NEVER A DEVELOPMENT SLOT.
///
/// Everything is for one supplier, ZZ-EDGE-SUP, whose name is empty (its view name is its uid):
/// <ul>
/// <li>Shipments: ZZ-SH-ON arrives on its requested date at another time of day (on time); ZZ-SH-LATE arrives the day after
/// (late, one day); ZZ-SH-NONE has no arrival (not late); ZZ-SH-NULLREQ arrives with no requested arrival (late, with no due date and no days late). Each
/// has one line for the part ZZ-PART-A. (A %DateTime column refuses an empty string by SQL, so NULL is the way a date is missing.)</li>
/// <li>Bill of materials: the part sits in the basket ZZ-BASKET-STD by a row that is not alternate (the flag is empty) and in the
/// basket ZZ-BASKET-ALT by an alternate row.</li>
/// <li>Orders, all requested to ship on the due date of ZZ-SH-LATE: ZZ-SO-STD (Open), ZZ-SO-ZERO (PartialShip, whose only
/// shipment line has quantity 0), ZZ-SO-ALT (Open, for the alternate basket), ZZ-SO-SHIPPED (Open, shipped), ZZ-SO-CLOSED
/// (status Closed), ZZ-SO-LOWER (status open, in lower case: the status is compared exactly), ZZ-SO-EARLY (Open, requested the
/// day before the due date) and ZZ-SO-ARRIVAL (Open, requested on the day the shipment arrived). Only ZZ-SO-STD and ZZ-SO-ZERO
/// are at stake. Each order is for the customer ZZ-CUSTOMER.</li>
/// </ul>
/// One more shipment, ZZ-SH-NOROW, is of the supplier ZZ-EDGE-NOROW, which has no row in the supplier table (the product does not
/// check that key): it arrives two days late and has no line, so its view name is its uid and it holds up nothing.
Class OcuDocket.Test.Product.TableauEdgeFixture Extends %RegisteredObject
{

/// The supplier of the edge rows.
Parameter Supplier = "ZZ-EDGE-SUP";

/// The orders at stake of the edge rows, in uid order, separated by spaces.
Parameter OrdersAtStake = "ZZ-SO-STD ZZ-SO-ZERO";

/// The supplier of ZZ-SH-NOROW, which has no row in the supplier table.
Parameter NoRowSupplier = "ZZ-EDGE-NOROW";

/// Writes the rows. Stops at the first statement that fails.
ClassMethod Insert() As %Status
{
    Set supplier = ..#Supplier
    Set sc = ..Run("INSERT INTO SC_Data.Supplier (uid, name) VALUES (?, '')", supplier)
    If $$$ISERR(sc) Quit sc
    For row = $ListBuild("ZZ-SH-ON", "2026-12-01 08:00:00", "2026-12-01 17:30:00"), $ListBuild("ZZ-SH-LATE", "2026-12-02 08:00:00", "2026-12-03 06:00:00"), $ListBuild("ZZ-SH-NONE", "2026-12-04 08:00:00", "") {
        If $List(row, 3) = "" {
            Set sc = ..Run("INSERT INTO SC_Data.SupplyShipment (uid, supplierId, requestedTimeOfArrival) VALUES (?, ?, ?)", $List(row, 1), supplier, $List(row, 2))
        } Else {
            Set sc = ..Run("INSERT INTO SC_Data.SupplyShipment (uid, supplierId, requestedTimeOfArrival, actualTimeOfArrival) VALUES (?, ?, ?, ?)", $List(row, 1), supplier, $List(row, 2), $List(row, 3))
        }
        If $$$ISERR(sc) Quit
    }
    If $$$ISERR(sc) Quit sc
    Set sc = ..Run("INSERT INTO SC_Data.SupplyShipment (uid, supplierId, requestedTimeOfArrival, actualTimeOfArrival) VALUES (?, ?, NULL, ?)", "ZZ-SH-NULLREQ", supplier, "2026-12-05 10:00:00")
    If $$$ISERR(sc) Quit sc
    Set sc = ..Run("INSERT INTO SC_Data.SupplyShipment (uid, supplierId, requestedTimeOfArrival, actualTimeOfArrival) VALUES (?, ?, ?, ?)", "ZZ-SH-NOROW", ..#NoRowSupplier, "2026-12-02 08:00:00", "2026-12-04 08:00:00")
    If $$$ISERR(sc) Quit sc
    For shipment = "ZZ-SH-ON", "ZZ-SH-LATE", "ZZ-SH-NONE", "ZZ-SH-NULLREQ" {
        Set sc = ..Run("INSERT INTO SC_Data.SupplyShipmentLine (uid, lineNumber, supplyShipmentId, productId) VALUES (?, 1, ?, ?)", shipment _ "-L", shipment, "ZZ-PART-A")
        If $$$ISERR(sc) Quit
    }
    If $$$ISERR(sc) Quit sc
    Set sc = ..Run("INSERT INTO SC_Data.BOM (uid, productId, itemId, isAlternate) VALUES (?, ?, ?, NULL)", "ZZ-BOM-STD", "ZZ-BASKET-STD", "ZZ-PART-A")
    If $$$ISERR(sc) Quit sc
    Set sc = ..Run("INSERT INTO SC_Data.BOM (uid, productId, itemId, isAlternate) VALUES (?, ?, ?, 1)", "ZZ-BOM-ALT", "ZZ-BASKET-ALT", "ZZ-PART-A")
    If $$$ISERR(sc) Quit sc
    For row = $ListBuild("ZZ-SO-STD", "Open", "2026-12-02 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-ZERO", "PartialShip", "2026-12-02 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-ALT", "Open", "2026-12-02 09:00:00", "ZZ-BASKET-ALT"), $ListBuild("ZZ-SO-SHIPPED", "Open", "2026-12-02 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-CLOSED", "Closed", "2026-12-02 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-LOWER", "open", "2026-12-02 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-EARLY", "Open", "2026-12-01 09:00:00", "ZZ-BASKET-STD"), $ListBuild("ZZ-SO-ARRIVAL", "Open", "2026-12-03 09:00:00", "ZZ-BASKET-STD") {
        Set sc = ..Run("INSERT INTO SC_Data.SalesOrder (uid, customerId, orderStatus, requestedShipDate) VALUES (?, ?, ?, ?)", $List(row, 1), "ZZ-CUSTOMER", $List(row, 2), $List(row, 3))
        If $$$ISERR(sc) Quit
        Set sc = ..Run("INSERT INTO SC_Data.SalesOrderLine (uid, lineNumber, salesOrderId, productId) VALUES (?, 1, ?, ?)", $List(row, 1) _ "-L", $List(row, 1), $List(row, 4))
        If $$$ISERR(sc) Quit
    }
    If $$$ISERR(sc) Quit sc
    Set sc = ..Run("INSERT INTO SC_Data.SalesShipmentLine (uid, lineNumber, salesOrderLineId, quantityShipped) VALUES (?, 1, ?, 0)", "ZZ-SSL-ZERO", "ZZ-SO-ZERO-L")
    If $$$ISERR(sc) Quit sc
    Quit ..Run("INSERT INTO SC_Data.SalesShipmentLine (uid, lineNumber, salesOrderLineId, quantityShipped) VALUES (?, 1, ?, 5)", "ZZ-SSL-SHIPPED", "ZZ-SO-SHIPPED-L")
}

/// Runs one statement of constant text with its values bound, and gives its SQLCODE as a status (the code only).
ClassMethod Run(statement As %String, values...) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, statement, values...)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The edge row of " _ $Piece(statement, "(", 1) _ " cannot be written: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

}
