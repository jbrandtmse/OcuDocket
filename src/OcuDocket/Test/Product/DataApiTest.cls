/// Pins OcuDocket.Product.DataApi on an installed instance of the install tier: a lot by uid, the answer for an unknown uid, a
/// product refusal that never shows the product's message, the path of an object (PathOf), the create, change and delete of a
/// record of OcuSetting, and three callers that take no more license units than the instance held before them (after the baseline
/// has settled and a positive control has been seen by the same reading). The units are the active ones, the sum of LU over the rows
/// of the license user list whose Type is not Grace: a signed-out session keeps its unit in Grace and gives it back on its own
/// clock, so the total of LUConsumed rises and falls with no call of the test. While the callers run, a unit in Grace of a holder
/// the baseline did not hold counts too: a session of theirs that has ended still holds it. One test pins these rules on canned
/// rows. Every record it makes it removes.
Class OcuDocket.Test.Product.DataApiTest Extends %UnitTest.TestCase
{

Parameter Probe = "zz-probe-record";

Parameter Readers = 3;

Parameter Reads = 100;

/// The identity the positive control logs in with.
Parameter Control = "ocudocket-control";

/// The readings the baseline may take to settle, 0.5 seconds apart.
Parameter SettleTries = 40;

/// The polls, 0.1 seconds apart, that the control's job waits for its release.
Parameter HoldPolls = 600;

/// The text of a status after the prefix of a coded error: the code alone when nothing else was said.
ClassMethod Said(sc As %Status) As %String
{
    Quit $Piece($SYSTEM.Status.GetOneStatusText(sc), "OcuDocket coded error: ", 2)
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe)
    Quit $$$OK
}

ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf("OcuSetting")
}

/// The record that the probe tests write.
ClassMethod Record(value As %String) As %DynamicObject
{
    Set record = {}
    Do record.%Set("uid", ..#Probe, "string")
    Do record.%Set("settingValue", value, "string")
    Quit record
}

Method TestALotIsReadByUid()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid, quantity FROM SC_Data.ProductInventory ORDER BY uid")
    Do result.%Next()
    Set uid = result.uid, quantity = result.quantity
    Do $$$AssertTrue(uid '= "", "the instance holds a lot")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get("productinventories", uid, .record), "Get finds the lot by its uid")
    Do $$$AssertEquals(record.uid, uid, "the record has that uid")
    Do $$$AssertEquals(+record.quantity, +quantity, "and the quantity SQL holds")
}

Method TestAnUnknownUidIsNotFoundWithNoProductMessage()
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get("productinventories", "zz-none", .record)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "an unknown uid is not-found")
    Do $$$AssertEquals(..Said(sc), "not-found", "and the status says nothing but the code")
}

Method TestAProductRefusalIsInternalWithNoProductMessage()
{
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe)
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(..Path(), ..Record("1"), .reply), "the record is created")
    Set sc = ##class(OcuDocket.Product.DataApi).Create(..Path(), ..Record("2"), .reply)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "a create with an existing uid is refused as internal")
    Do $$$AssertEquals(..Said(sc), "internal", "and the status says nothing but the code")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe), "the record is deleted")
}

Method TestARecordIsCreatedChangedAndDeletedByUid()
{
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe)
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(..Path(), ..Record("1"), .reply), "Create makes the record")
    Do $$$AssertEquals(reply.uid, ..#Probe, "and answers it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), ..#Probe, {"settingValue": "2"}), "Update changes it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(..Path(), ..#Probe, .record), "Get reads it")
    Do $$$AssertEquals(record.settingValue, "2", "with the new value")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe), "Delete removes it")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Product.DataApi).Get(..Path(), ..#Probe, .record)), "not-found", "and it is gone")
}

Method TestAValueOutsideAsciiTravelsBothWays()
{
    Set value = "caf" _ $Char(233) _ " " _ $Char(8364)
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe)
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(..Path(), ..Record(value), .reply), "Create sends a value with characters beyond ASCII")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(..Path(), ..#Probe, .record), "Get reads it")
    Do $$$AssertEquals(record.settingValue, value, "and it comes back as it was sent")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(..Path(), ..#Probe), "the record is deleted")
}

Method TestThePathIsTheLowerCaseNameAndS()
{
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("OcuSetting"), "ocusettings", "the path of OcuSetting")
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("OcuZzProbe"), "ocuzzprobes", "and of a probe object")
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder"), "purchaseorders", "and of PurchaseOrder")
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine"), "purchaseorderlines", "and of PurchaseOrderLine")
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("ProductInventory"), "productinventories", "a name that ends in a consonant and y ends in ies: ProductInventory")
    Do $$$AssertEquals(##class(OcuDocket.Product.DataApi).PathOf("OcuKey"), "ocukeys", "a name that ends in a vowel and y keeps y and s")
}

/// One reader job: reads the lot Reads times and counts the answers that were fine.
ClassMethod Reader(slot As %Integer, uid As %String)
{
    Set good = 0
    For i = 1:1:..#Reads {
        If $$$ISOK(##class(OcuDocket.Product.DataApi).Get("productinventories", uid, .record)) Set good = good + 1
    }
    Set ^IRIS.TempOcuDocketTest(slot) = good
}

/// One read of the license user list: the active license units of its rows (Active), or -1 when the query fails or returns no row.
/// The holders are every row as text, <UserId> <LU> <Type>, joined by "; ".
ClassMethod Sample(Output holders As %String) As %Integer
{
    Set holders = "", rows = 0
    Set result = ##class(%ResultSet).%New("%SYSTEM.License:UserList")
    If $$$ISERR(result.Execute()) Quit -1
    While result.Next() {
        Set rows = rows + 1, type = result.Get("Type")
        Set holders = holders _ $Select(holders = "": "", 1: "; ") _ result.Get("UserId") _ " " _ result.Get("LU") _ " " _ $Select(type = "": "-", 1: type)
    }
    Quit $Select(rows = 0: -1, 1: ..Active(holders))
}

/// The holders of the license units now: each user id with its units and type, as text (Sample).
ClassMethod Holders() As %String
{
    Do ..Sample(.holders)
    Quit holders
}

/// The rows of a holders text (Sample) by id: rows("i" _ <UserId>) = $ListBuild(<LU>, <Type>).
ClassMethod Rows(holders As %String, Output rows)
{
    Kill rows
    For i = 1:1:$Length(holders, "; ") {
        Set row = $Piece(holders, "; ", i), n = $Length(row, " ")
        If row '= "" Set rows("i" _ $Piece(row, " ", 1, n - 2)) = $ListBuild(+$Piece(row, " ", n - 1), $Piece(row, " ", n))
    }
}

/// The active license units of a holders text (Sample): the sum of LU over the rows whose Type is not Grace. A signed-out session
/// keeps its unit in Grace and gives it back on its own clock, so the active units leave it out.
ClassMethod Active(holders As %String) As %Integer
{
    Do ..Rows(holders, .rows)
    Set active = 0, key = ""
    For {
        Set key = $Order(rows(key))
        Quit:(key = "")
        If $List(rows(key), 2) '= "Grace" Set active = active + $List(rows(key), 1)
    }
    Quit active
}

/// True when the holders hold a row that is not in Grace, whose id starts with the prefix, with at least one unit, and whose id the
/// baseline holders hold in no row that is not in Grace (a holder that was in Grace and is active again is new, as lu_rise in
/// ci/install-tier/license.sh reads it). Ids are compared, not units. Both texts are those of Sample.
ClassMethod NewHolder(baseline As %String, holders As %String, prefix As %String) As %Boolean
{
    Do ..Rows(baseline, .known)
    Do ..Rows(holders, .rows)
    Set found = 0, key = ""
    For {
        Set key = $Order(rows(key))
        Quit:(key = "")
        Set id = $Extract(key, 2, *), lu = $List(rows(key), 1), type = $List(rows(key), 2)
        If ($Extract(id, 1, $Length(prefix)) = prefix) && (lu '< 1) && (type '= "Grace") && ('$Data(known(key)) || ($List(known(key), 2) = "Grace")) Set found = 1
    }
    Quit found
}

/// The license units in Grace of the holders whose id the baseline holders do not hold in any row: a session that began after the
/// baseline and has ended keeps its unit in Grace, where Active does not count it. Both texts are those of Sample.
ClassMethod NewGrace(baseline As %String, holders As %String) As %Integer
{
    Do ..Rows(baseline, .known)
    Do ..Rows(holders, .rows)
    Set units = 0, key = ""
    For {
        Set key = $Order(rows(key))
        Quit:(key = "")
        If ($List(rows(key), 2) = "Grace") && '$Data(known(key)) Set units = units + $List(rows(key), 1)
    }
    Quit units
}

/// True when a sample sees the positive control's unit: its active units are at least the baseline's plus 1, and its holders hold a
/// new holder of the control's identity (NewHolder). Both texts are those of Sample.
ClassMethod ControlSeen(before As %Integer, baseline As %String, holders As %String) As %Boolean
{
    Quit (..Active(holders) '< (before + 1)) && ..NewHolder(baseline, holders, ..#Control)
}

/// The active license units (Sample) once three readings, 0.5 seconds apart, are equal; -1 when they do not settle within SettleTries
/// readings. The holders are those of the last reading.
ClassMethod Settle(Output holders As %String) As %Integer
{
    Set last = -1, equal = 0, holders = ""
    For tries = 1:1:..#SettleTries {
        Set now = ..Sample(.holders)
        If now = last {
            Set equal = equal + 1
        } Else {
            Set equal = 1, last = now
        }
        If equal = 3 Quit
        Hang 0.5
    }
    Quit $Select(equal = 3: last, 1: -1)
}

/// The positive control's job: it takes one license unit under the control's identity, says so, and holds the unit until it is
/// released (an iteration count bounds the wait).
ClassMethod Hold(identity As %String)
{
    Set ^IRIS.TempOcuDocketTest("held") = +$SYSTEM.License.Login(identity)
    For i = 1:1:..#HoldPolls {
        If $Get(^IRIS.TempOcuDocketTest("release")) Quit
        Hang 0.1
    }
    Set ^IRIS.TempOcuDocketTest("ended") = 1
}

/// Pins the counting rules of the license rows on canned holders texts: a unit in Grace is not active; the control is seen only as
/// a new holder that is not in Grace, with the active units at the baseline plus 1 or more, so another holder beside it does not
/// hide it; and a unit in Grace of a holder the baseline did not hold counts for the readers.
Method TestTheLicenseRowsAreCountedByTypeAndHolder()
{
    Set base = "00 1 User", control = "ocudocket-control@00 1 User", other = "ocudocket-other@00 1 User"
    Do $$$AssertEquals(..Active("00 1 User; sam@10.0.0.1 1 Grace; ocdcontrol@10.0.0.1 2 CSP; zz 1 Mixed"), 4, "a unit in Grace is not an active unit; User, CSP and Mixed units are")
    Do $$$AssertEquals(..Active(""), 0, "no row holds no active unit")
    Do $$$AssertTrue(..ControlSeen(1, base, base _ "; " _ control), "the control is seen as the baseline plus 1, held by a new holder")
    Do $$$AssertTrue(..ControlSeen(1, base, base _ "; " _ control _ "; " _ other), "another new holder in the window does not hide the control")
    Do $$$AssertNotTrue(..ControlSeen(1, base, base _ "; " _ other), "another holder alone is not the control")
    Do $$$AssertNotTrue(..ControlSeen(2, base, base _ "; " _ control), "the control is not seen while the active units are under the baseline plus 1")
    Do $$$AssertNotTrue(..ControlSeen(1, base, base _ "; ocudocket-control@00 1 Grace; " _ other), "a control row in Grace is not the control's unit")
    Do $$$AssertNotTrue(..ControlSeen(2, base _ "; " _ control, base _ "; " _ control _ "; " _ other), "a control the baseline held is not new")
    Do $$$AssertTrue(..ControlSeen(1, base _ "; ocudocket-control@00 1 Grace", base _ "; " _ control), "a control in Grace in the baseline that is active again is new")
    Do $$$AssertEquals(..NewGrace(base, base _ "; reader@127.0.0.1 1 Grace"), 1, "a unit in Grace of a holder the baseline did not hold counts for the readers")
    Do $$$AssertEquals(..NewGrace(base _ "; sam@10.0.0.1 1 CSP", base _ "; sam@10.0.0.1 1 Grace"), 0, "a baseline holder that signed out into Grace is not new")
    Do $$$AssertEquals(..NewGrace(base, base _ "; reader@127.0.0.1 1 CSP"), 0, "an active new holder is counted by Active, not here")
}

Method TestThreeCallersTakeNoMoreLicenseUnits()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.ProductInventory ORDER BY uid")
    Do result.%Next()
    Set uid = result.uid
    Kill ^IRIS.TempOcuDocketTest
    Set before = ..Settle(.baseline)
    Do $$$AssertTrue(before '< 0, "the baseline settled at " _ before _ " active units; holders: " _ baseline)
    If before < 0 Quit
    Job ..Hold(..#Control)
    Set seen = 0, active = -1, holders = ""
    For tries = 1:1:..#SettleTries {
        If $Get(^IRIS.TempOcuDocketTest("held")) {
            Set active = ..Sample(.holders)
            If ..ControlSeen(before, baseline, holders) Set seen = 1
        }
        Quit:seen
        Hang 0.2
    }
    Set ^IRIS.TempOcuDocketTest("release") = 1
    If holders = "" Set holders = ..Holders()
    Do $$$AssertTrue(seen, "the sampler saw the control's unit, " _ before _ " active units plus 1 (read " _ active _ ") and a new holder " _ ..#Control _ "; holders: " _ holders)
    For tries = 1:1:..#SettleTries {
        Quit:$Get(^IRIS.TempOcuDocketTest("ended"))
        Hang 0.2
    }
    Kill ^IRIS.TempOcuDocketTest
    Set before = ..Settle(.baseline)
    Do $$$AssertTrue(before '< 0, "the baseline settled again at " _ before _ " active units after the control; holders: " _ baseline)
    If before < 0 Quit
    Set highest = before, peakText = baseline, reads = 0
    For slot = 1:1:..#Readers {
        Job ..Reader(slot, uid)
    }
    Set tries = 0
    For {
        Set now = ..Sample(.peakHolders)
        If now '< 0 Set reads = reads + 1, now = now + ..NewGrace(baseline, peakHolders)
        If now > highest Set highest = now, peakText = peakHolders
        Set done = 0
        For slot = 1:1:..#Readers {
            If $Data(^IRIS.TempOcuDocketTest(slot)) Set done = done + 1
        }
        Quit:(done = ..#Readers)
        Set tries = tries + 1
        Quit:(tries > 1200)
        Hang 0.2
    }
    Do $$$AssertEquals(done, ..#Readers, "the three jobs ended")
    For slot = 1:1:..#Readers {
        Do $$$AssertEquals($Get(^IRIS.TempOcuDocketTest(slot)), ..#Reads, "job " _ slot _ " read the lot " _ ..#Reads _ " times")
    }
    Do $$$AssertTrue(reads > 0, "the license user list was read while the jobs ran: " _ reads _ " readings")
    Do $$$AssertTrue(highest '> before, "the license units in use (the active ones, and those in Grace of a holder the baseline did not hold) never went above " _ before _ ": " _ highest _ "; holders at the peak: " _ peakText)
    Kill ^IRIS.TempOcuDocketTest
}

}
