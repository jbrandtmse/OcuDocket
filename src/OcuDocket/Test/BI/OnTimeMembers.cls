/// The rows that the on-time members are pinned with (not a test): two extra suppliers, zz-ontime-a, which has the name of the
/// supplier SUP-0002, and zz-ontime-b, each with two delivered shipments. Both of zz-ontime-a's shipments are delivered, one on
/// the requested day and one a day late; both of zz-ontime-b's are late. Make writes them through the product's data API and sends
/// one Recompute through the gate, so the cube is built by the production path; Remove deletes every zz-ontime- row and sends one
/// Recompute. Each is safe to repeat, and each needs step 1 on to rebuild the on-time cube (the caller sets the step list).
Class OcuDocket.Test.BI.OnTimeMembers Extends %RegisteredObject
{

/// The start of every uid the helper makes.
Parameter Prefix = "zz-ontime-";

/// The uid of the supplier whose name zz-ontime-a takes.
Parameter SharedUid = "SUP-0002";

/// The uids of the two extra suppliers, in uid order.
ClassMethod Uids() As %DynamicArray
{
    Quit [(..#Prefix _ "a"), (..#Prefix _ "b")]
}

/// Removes any rows left by an earlier run, creates the suppliers and their four shipments and sends one Recompute. An error
/// status names the step that failed.
ClassMethod Make() As %Status
{
    Set sc = ..Delete()
    If $$$ISERR(sc) Quit sc
    Set name = ##class(OcuDocket.BI.OnTime).SupplierName(..#SharedUid)
    Set sc = ..Create("Supplier", {"uid":(..#Prefix _ "a"), "name":(name)})
    If $$$ISOK(sc) Set sc = ..Create("Supplier", {"uid":(..#Prefix _ "b"), "name":"Zz On-time Bakery"})
    If $$$ISOK(sc) Set sc = ..Shipment("a1", "a", "2026-12-10T09:00:00Z", "2026-12-10T08:00:00Z")
    If $$$ISOK(sc) Set sc = ..Shipment("a2", "a", "2026-12-12T09:00:00Z", "2026-12-11T08:00:00Z")
    If $$$ISOK(sc) Set sc = ..Shipment("b1", "b", "2026-12-12T09:00:00Z", "2026-12-11T08:00:00Z")
    If $$$ISOK(sc) Set sc = ..Shipment("b2", "b", "2026-12-14T09:00:00Z", "2026-12-11T08:00:00Z")
    If $$$ISOK(sc) Set sc = ..Recompute()
    Quit sc
}

/// Deletes every zz-ontime- shipment and supplier, then sends one Recompute.
ClassMethod Remove() As %Status
{
    Set sc = ..Delete()
    Set again = ..Recompute()
    Quit $Select($$$ISERR(sc): sc, 1: again)
}

/// A delivered shipment of the supplier (a or b): its uid is the prefix and the suffix.
ClassMethod Shipment(suffix As %String, supplier As %String, arrival As %String, requested As %String) As %Status [ Private ]
{
    Quit ..Create("SupplyShipment", {"uid":(..#Prefix _ suffix), "supplierId":(..#Prefix _ supplier), "actualTimeOfArrival":(arrival), "requestedTimeOfArrival":(requested)})
}

/// Creates one row through the data API.
ClassMethod Create(object As %String, record As %DynamicObject) As %Status [ Private ]
{
    Set sc = ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(object), record, .reply)
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, "The " _ object _ " " _ record.uid _ " could not be made: " _ $Piece($System.Status.GetErrorText(sc), ": ", 2, *))
    Quit $$$OK
}

/// Deletes every zz-ontime- row, the shipments first, through the data API; the first failure is the status.
ClassMethod Delete() As %Status [ Private ]
{
    Set failed = $$$OK
    For object = "SupplyShipment", "Supplier" {
        Kill ids
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ object _ " WHERE uid %STARTSWITH ?", ..#Prefix)
        If result.%SQLCODE < 0 Return $$$ERROR($$$GeneralError, "The " _ object _ " rows could not be listed: " _ result.%Message)
        While result.%Next() {
            Set ids($Increment(ids)) = result.%GetData(1)
        }
        For index = 1:1:+$Get(ids) {
            Set sc = ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(object), ids(index))
            If $$$ISERR(sc) && $$$ISOK(failed) Set failed = sc
        }
    }
    Quit failed
}

/// Sends one Recompute through the gate; the status is an error when the gate does not answer or the outcome is not applied.
ClassMethod Recompute() As %Status [ Private ]
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    If $$$ISERR(sc) Quit sc
    If '$IsObject($Get(outcome)) || (outcome.Outcome '= "applied") Quit $$$ERROR($$$GeneralError, "The recompute did not end applied.")
    Quit $$$OK
}

}
