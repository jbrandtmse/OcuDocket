/// Pins OcuDocket.Ops.SeedDeclaration on an installed instance of the install tier: a seed declaration whose object holds some
/// rows that are not the file's records stops with a message naming the object, its count and the file's, and creates nothing; an
/// object that holds some of the file's records with the file's values gets only the missing ones; a held record with another
/// value than the file's stops it and creates nothing; a read that fails while the rows are compared stops it with that read's
/// error and creates nothing; numbers that differ only in form (21 and 21.0) agree. The first probe declaration is made at run time over the product's Carrier
/// table, which the installed dataset fills; the others over OcuSetting, whose rows the probe's file holds with its values, plus
/// new zz-seed- records that each test removes. The last probes expose the two private steps of the comparison, Holds and Inspect, so
/// that every branch of them runs: a key the stored record lacks, an object or an array as a value, numbers and strings, a uid the
/// data API does not find, a read that fails, and a table that cannot be read. They only read. Every probe is removed again.
Class OcuDocket.Test.Product.SeedDeclarationTest Extends %UnitTest.TestCase
{

XData SeedSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "Carrier";
    Parameter File = "zz/none.json";
    ClassMethod Records() As %DynamicArray
    {
        Set records = []
        For index = 1:1:(..Count() + 1) {
            Do records.%Push({"uid": ("zz-seed-" _ index)})
        }
        Quit records
    }
    }
}

/// The file holds every row OcuSetting has, as it is, and two records that are missing.
XData CompleteSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "OcuSetting";
    Parameter File = "zz/complete.json";
    ClassMethod Records() As %DynamicArray
    {
        Set records = []
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting WHERE uid NOT LIKE 'zz-seed-%'")
        While result.%Next() {
            Do records.%Push({"uid": (result.uid), "settingValue": (result.settingValue)})
        }
        Do records.%Push({"uid": "zz-seed-1", "settingValue": "5"})
        Do records.%Push({"uid": "zz-seed-2", "settingValue": "6"})
        Quit records
    }
    }
}

/// The file holds one record that OcuSetting has with another value, and one record that is missing.
XData ChangedSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "OcuSetting";
    Parameter File = "zz/changed.json";
    ClassMethod Records() As %DynamicArray
    {
        Set records = []
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting WHERE uid NOT LIKE 'zz-seed-%'")
        While result.%Next() {
            Do records.%Push({"uid": (result.uid), "settingValue": (result.settingValue _ $Select(records.%Size() = 0: "-changed", 1: ""))})
        }
        Do records.%Push({"uid": "zz-seed-1", "settingValue": "5"})
        Quit records
    }
    }
}

/// The file holds every row OcuSetting has with each numeric value written in another form (21 as 21.0), and one record that is missing.
XData NumericSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "OcuSetting";
    Parameter File = "zz/numeric.json";
    ClassMethod Records() As %DynamicArray
    {
        Set records = []
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting WHERE uid NOT LIKE 'zz-seed-%'")
        While result.%Next() {
            Do records.%Push({"uid": (result.uid), "settingValue": (result.settingValue _ $Select($IsValidNum(result.settingValue) && (result.settingValue '[ "."): ".0", 1: ""))})
        }
        Do records.%Push({"uid": "zz-seed-1", "settingValue": "5"})
        Quit records
    }
    }
}

/// The file holds every row OcuSetting has and one record that is missing; its comparison step marks the first row held and then
/// fails, as a read through the data API that fails does.
XData FailedReadSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "OcuSetting";
    Parameter File = "zz/failed-read.json";
    ClassMethod Records() As %DynamicArray
    {
        Set records = []
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting WHERE uid NOT LIKE 'zz-seed-%'")
        While result.%Next() {
            Do records.%Push({"uid": (result.uid), "settingValue": (result.settingValue)})
        }
        Do records.%Push({"uid": "zz-seed-1", "settingValue": "5"})
        Quit records
    }
    ClassMethod Inspect(records As %DynamicArray, path As %String, Output held, Output complete As %Boolean) As %Status [ Private ]
    {
        Kill held
        Set held(records.%Get(0).uid) = "", complete = 1
        Quit $$$ERROR($$$GeneralError, "zz: a read of the data API failed.")
    }
    }
}

/// Exposes the private comparison steps of the seed type. The object is the one in @PREFIX@.
XData HoldsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SeedDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "@PREFIX@";
    Parameter File = "zz/holds.json";
    ClassMethod Agree(stored As %DynamicObject, wanted As %DynamicObject) As %Boolean
    {
        Quit ..Holds(stored, wanted)
    }
    ClassMethod Look(records As %DynamicArray, path As %String, Output held, Output complete As %Boolean) As %Status
    {
        Quit ..Inspect(records, path, .held, .complete)
    }
    }
}

Parameter Declaration = "OcuDocket.Test.Product.ZzSeedOtherState";

Parameter CompleteProbe = "OcuDocket.Test.Product.ZzSeedComplete";

Parameter ChangedProbe = "OcuDocket.Test.Product.ZzSeedChanged";

Parameter NumericProbe = "OcuDocket.Test.Product.ZzSeedNumeric";

Parameter FailedReadProbe = "OcuDocket.Test.Product.ZzSeedFailedRead";

Parameter HoldsProbe = "OcuDocket.Test.Product.ZzSeedHolds";

Parameter NoTableProbe = "OcuDocket.Test.Product.ZzSeedNoTable";

Method OnBeforeAllTests() As %Status
{
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "SeedSource", ..#Declaration, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Declaration, text), "the probe declaration compiles")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "CompleteSource", ..#CompleteProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#CompleteProbe, text), "so does the probe over OcuSetting that completes")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ChangedSource", ..#ChangedProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#ChangedProbe, text), "and so does the probe whose file holds another value")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "NumericSource", ..#NumericProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#NumericProbe, text), "and so does the probe whose file writes numbers in another form")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "FailedReadSource", ..#FailedReadProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#FailedReadProbe, text), "and so does the probe whose comparison fails a read")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "HoldsSource", ..#HoldsProbe, "OcuSetting", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#HoldsProbe, text), "and so does the probe that exposes the comparison")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "HoldsSource", ..#NoTableProbe, "ZzNoSuchObject", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#NoTableProbe, text), "and the one over an object whose table does not exist")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..Clear()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Declaration)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#CompleteProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ChangedProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#NumericProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#FailedReadProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#HoldsProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#NoTableProbe)
    Quit $$$OK
}

ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf("OcuSetting")
}

/// Removes the records the probes create, whatever their state.
ClassMethod Clear()
{
    For index = 1, 2 {
        Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), "zz-seed-" _ index)
    }
}

ClassMethod Value(uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..Path(), uid, .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

ClassMethod RowCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting")
    Do result.%Next()
    Quit +result.n
}

Method TestAnObjectHoldingOtherThanNoneOrTheFilesRecordsStops()
{
    Set before = $ClassMethod(..#Declaration, "Count")
    Do $$$AssertTrue(before > 0, "the installed dataset fills the Carrier table")
    If before = 0 Quit
    Set sc = $ClassMethod(..#Declaration, "Apply")
    Do $$$AssertTrue($$$ISERR(sc), "the declaration stops")
    Set text = $SYSTEM.Status.GetErrorText(sc)
    Do $$$AssertTrue($Find(text, "OcuDocket was not installed: Carrier holds " _ before _ " records, and zz/none.json holds " _ (before + 1) _ "."), "the message names the object, its count and the file's")
    Do $$$AssertEquals($ClassMethod(..#Declaration, "Count"), before, "it created no record")
}

Method TestTheMissingRecordsOfAPartlyWrittenSeedAreCreated()
{
    Do ..Clear()
    Set before = ..RowCount()
    Do $$$AssertTrue(before > 0, "the installed instance holds settings")
    Try {
        Do $$$AssertStatusOK($ClassMethod(..#CompleteProbe, "Apply"), "the declaration completes the seed")
        Do $$$AssertEquals(..RowCount(), before + 2, "the two missing records are created and no other row is made")
        Do $$$AssertEquals(..Value("zz-seed-1"), "5", "the first holds the file's value")
        Do $$$AssertEquals(..Value("zz-seed-2"), "6", "the second holds the file's value")
        Do $$$AssertStatusOK($ClassMethod(..#CompleteProbe, "Apply"), "a repeat applies")
        Do $$$AssertEquals(..RowCount(), before + 2, "a repeat makes no record")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran to its end")
    }
    Do ..Clear()
}

Method TestAHeldRecordWithAnotherValueStopsAndCreatesNothing()
{
    Do ..Clear()
    Set before = ..RowCount()
    Do $$$AssertTrue(before > 0, "the installed instance holds settings")
    Try {
        Set sc = $ClassMethod(..#ChangedProbe, "Apply")
        Do $$$AssertTrue($$$ISERR(sc), "the declaration stops")
        Set text = $SYSTEM.Status.GetErrorText(sc)
        Do $$$AssertTrue($Find(text, "OcuDocket was not installed: OcuSetting holds " _ before _ " records, and zz/changed.json holds " _ (before + 1) _ "."), "the message names the object, its count and the file's")
        Do $$$AssertTrue($Find(text, "with the file's values."), "it says when a later install adds the missing records")
        Do $$$AssertEquals(..RowCount(), before, "it created no record")
        Do $$$AssertEquals(..Value("zz-seed-1"), "<not-found>", "the missing record was not created")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran to its end")
    }
    Do ..Clear()
}

Method TestNumbersAgreeAsNumbersWhateverTheirForm()
{
    Do ..Clear()
    Set before = ..RowCount()
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting")
    Set numbers = 0
    While result.%Next() {
        If $IsValidNum(result.settingValue) && (result.settingValue '[ ".") Set numbers = numbers + 1
    }
    Do $$$AssertTrue(numbers > 0, "the installed instance holds a whole-number setting, which the probe's file writes as 21.0")
    Try {
        Do $$$AssertStatusOK($ClassMethod(..#NumericProbe, "Apply"), "the held numbers agree with the file's, so the seed is completed")
        Do $$$AssertEquals(..RowCount(), before + 1, "the one missing record is created")
        Do $$$AssertEquals(..Value("zz-seed-1"), "5", "it holds the file's value")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran to its end")
    }
    Do ..Clear()
}

Method TestAFailedReadStopsTheSeedAndCreatesNothing()
{
    Do ..Clear()
    Set before = ..RowCount()
    Do $$$AssertTrue(before > 0, "the installed instance holds settings")
    Try {
        Set sc = $ClassMethod(..#FailedReadProbe, "Apply")
        Do $$$AssertStatusNotOK(sc, "a read that fails while the rows are compared stops the declaration")
        Do $$$AssertTrue($Find($SYSTEM.Status.GetErrorText(sc), "zz: a read of the data API failed."), "with the read's own error")
        Do $$$AssertEquals(..RowCount(), before, "it created no record")
        Do $$$AssertEquals(..Value("zz-seed-1"), "<not-found>", "the missing record was not created")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran to its end")
    }
    Do ..Clear()
}

/// 1 when the probe finds the stored record to hold the wanted one's values.
ClassMethod Agrees(stored As %DynamicObject, wanted As %DynamicObject) As %Boolean
{
    Quit +$ClassMethod(..#HoldsProbe, "Agree", stored, wanted)
}

/// Every row OcuSetting holds, as the file's records (its uid and its value).
ClassMethod FileRows() As %DynamicArray
{
    Set records = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting")
    While result.%Next() {
        Do records.%Push({"uid": (result.uid), "settingValue": (result.settingValue)})
    }
    Quit records
}

Method TestHoldsComparesEveryKeyOfTheFilesRecord()
{
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "1"}, {"uid": "a", "x": "1"}), 1, "a record with the file's values agrees")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "1", "recordCreatedTime": "t"}, {"uid": "a", "x": "1"}), 1, "a key that only the stored record has is not compared")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "1"}, {"uid": "a", "x": "1", "y": "2"}), 0, "a key of the file's record that the stored record lacks is a difference")
    Do $$$AssertEquals(..Agrees({"uid": "a"}, {"uid": "a", "y": ""}), 0, "an empty value in the file is not the same as a key the stored record lacks")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "1"}, {"uid": "b", "x": "1"}), 0, "the uid is compared too")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "abc"}, {"uid": "a", "x": "abd"}), 0, "two other strings differ")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "abc"}, {"uid": "a", "x": "ABC"}), 0, "strings compare by case")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "90"}, {"uid": "a", "x": "90.00"}), 1, "the texts 90 and 90.00 agree as numbers")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": 90}, {"uid": "a", "x": "90.0"}), 1, "a number and a text of its value agree")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": 90}, {"uid": "a", "x": "91.0"}), 0, "two other numbers differ")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "9a"}, {"uid": "a", "x": "9"}), 0, "a text that is not a number compares as a text")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": {"p": 1, "q": "z"}}, {"uid": "a", "x": {"p": 1, "q": "z"}}), 1, "an object agrees as its JSON text")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": {"p": 1}}, {"uid": "a", "x": {"p": 2}}), 0, "an object with another member differs")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": [1, 2]}, {"uid": "a", "x": [1, 2]}), 1, "an array agrees as its JSON text")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": [1, 2]}, {"uid": "a", "x": [2, 1]}), 0, "an array in another order differs")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": "1"}, {"uid": "a", "x": [1]}), 0, "an array in the file against a text held differs")
    Do $$$AssertEquals(..Agrees({"uid": "a", "x": {"p": 1}}, {"uid": "a", "x": "1"}), 0, "a text in the file against an object held differs")
}

Method TestInspectMarksEveryRowThatHoldsTheFilesValues()
{
    Set records = ..FileRows()
    Do $$$AssertTrue(records.%Size() > 0, "the installed instance holds settings")
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuSetting")
    Set sc = $ClassMethod(..#HoldsProbe, "Look", records, path, .held, .complete)
    Do $$$AssertStatusOK(sc, "the rows are read")
    Do $$$AssertEquals(complete, 1, "every row is the file's")
    Set count = 0, uid = ""
    For {
        Set uid = $Order(held(uid))
        If uid = "" Quit
        Set count = count + 1
    }
    Do $$$AssertEquals(count, records.%Size(), "each is marked held")
}

Method TestInspectDoesNotCompleteWhenARowIsNotTheFilesOrIsNotFound()
{
    Set records = ..FileRows()
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuSetting")
    Set size = records.%Size()
    Do $$$AssertTrue(size > 0, "the installed instance holds settings")
    If size = 0 Quit
    // A uid that the data API does not find: the same rows read through a path that holds none of them.
    Set sc = $ClassMethod(..#HoldsProbe, "Look", records, "zznosuchobjects", .held, .complete)
    Do $$$AssertStatusOK(sc, "a uid the data API does not find is not a failed read")
    Do $$$AssertEquals(complete, 0, "the seed is not complete")
    Do $$$AssertEquals($Data(held), 0, "no row is held")
    // A row that is not in the file.
    Set other = []
    Do other.%Push({"uid": "zz-seed-not-a-row", "settingValue": "x"})
    Set sc = $ClassMethod(..#HoldsProbe, "Look", other, path, .held, .complete)
    Do $$$AssertStatusOK(sc, "a row that is not the file's is not an error")
    Do $$$AssertEquals(complete, 0, "the seed is not complete")
    Do $$$AssertEquals($Data(held), 0, "no row is held")
    // A row held with another value than the file's.
    Set changed = ..FileRows()
    Do changed.%Set(0, {"uid": (records.%Get(0).uid), "settingValue": (records.%Get(0).settingValue _ "-zz")})
    Set sc = $ClassMethod(..#HoldsProbe, "Look", changed, path, .held, .complete)
    Do $$$AssertStatusOK(sc, "a row with another value is not an error")
    Do $$$AssertEquals(complete, 0, "the seed is not complete")
    Do $$$AssertEquals($Data(held(records.%Get(0).uid)), 0, "that row is not marked held")
}

Method TestInspectStopsOnAReadThatFailsOrATableThatCannotBeRead()
{
    Set records = ..FileRows()
    Do $$$AssertTrue(records.%Size() > 0, "the installed instance holds settings")
    If records.%Size() = 0 Quit
    // The data API refuses the address (a space in the path is a bad request, not a missing record): another failed read.
    Set sc = $ClassMethod(..#HoldsProbe, "Look", records, "zz bad path", .held, .complete)
    Do $$$AssertStatusNotOK(sc, "a read that fails stops the inspection")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "with the read's own error, not not-found")
    // A table that does not exist.
    Set sc = $ClassMethod(..#NoTableProbe, "Look", records, "zznosuchobjects", .held, .complete)
    Do $$$AssertStatusNotOK(sc, "a table that cannot be read stops the inspection")
    Do $$$AssertTrue($Find($SYSTEM.Status.GetErrorText(sc), "The table of ZzNoSuchObject could not be read."), "and says which")
}

}
