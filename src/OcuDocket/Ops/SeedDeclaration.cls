/// The type base of the seed declarations (rank 3): the records of a data file that an object holds from the install on. The
/// file is a JSON array of records, each with its uid, under the data folder of the package's copied folder. The type acts on
/// the number of rows the object's table holds: none, and every record is created through the data API; as many as the file
/// holds, and they are left, unread; fewer, and each row's uid is a file uid whose stored record holds the file's value for every
/// key of the file's record, and only the missing records are created, in file order; any other state stops the install and
/// creates nothing.
Class OcuDocket.Ops.SeedDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 3;

Parameter TypeName = "seed";

/// The custom object whose records the file holds.
Parameter ObjectName;

/// The file's path below the package folder's data/ folder, written with forward slashes.
Parameter File;

/// The stop message for an object whose rows are not none, the file's records, or some of them with the file's values.
Parameter OtherStateMessage = "OcuDocket was not installed: {name} holds {count} records, and {file} holds {records}. A later install adds the missing records only when each record already there is one of the file's, with the file's values.";

/// The stop message for a file that cannot be read as a JSON array of records with uids.
Parameter FileMessage = "OcuDocket was not installed: the seed file {file} is not a JSON array of records that each have a uid.";

/// The stop message for an object that does not hold the file's records after they were created.
Parameter CountMessage = "OcuDocket was not installed: {name} holds {count} records after the seed, and {file} holds {records}.";

/// The error of a seed object whose table cannot be read while its rows are compared with the file.
Parameter ReadMessage = "The table of {name} could not be read.";

/// Creates the file's records when the object holds none, leaves them when it holds exactly them, creates the missing ones when it
/// holds some of them unchanged, and stops otherwise.
ClassMethod Apply() As %Status
{
    Set records = ..Records()
    If '$IsObject(records) Quit $$$ERROR($$$GeneralError, $Replace(..#FileMessage, "{file}", ..#File))
    Set wanted = records.%Size()
    Set count = ..Count()
    If count = wanted Quit $$$OK
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#ObjectName)
    Kill held
    If count '= 0 {
        If count > wanted Quit $$$ERROR($$$GeneralError, ..Fill(..#OtherStateMessage, count, wanted))
        Set sc = ..Inspect(records, path, .held, .complete)
        If $$$ISERR(sc) Quit sc
        If 'complete Quit $$$ERROR($$$GeneralError, ..Fill(..#OtherStateMessage, count, wanted))
    }
    Set sc = $$$OK
    Set iterator = records.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .record) {
        If '$Data(held(record.uid)) Set sc = ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
    }
    If $$$ISERR(sc) Quit sc
    Set count = ..Count()
    If count '= wanted Quit $$$ERROR($$$GeneralError, ..Fill(..#CountMessage, count, wanted))
    Quit $$$OK
}

/// The SQL condition (no WHERE) that selects the rows of the object's table that this declaration compares with the file in
/// Inspect. Empty means every row. A declaration whose table also holds rows of other sources overrides it, so that a row of
/// another source is neither the file's nor in the way.
ClassMethod Condition() As %String
{
    Quit ""
}

/// Whether every row the object's table holds is one of the file's records with the file's values, by the data API. held(uid) is
/// set for each such row, and complete is 1 when every row is (every row Condition selects: all of them when it is empty). A row
/// whose uid the data API does not find is not the file's; any other failed read is the status.
ClassMethod Inspect(records As %DynamicArray, path As %String, Output held, Output complete As %Boolean) As %Status [ Private ]
{
    Kill held, file
    Set complete = 1
    Set iterator = records.%GetIterator()
    While iterator.%GetNext(.index, .record) {
        Set file(record.uid) = index
    }
    Set condition = ..Condition()
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ ..#ObjectName _ $Select(condition = "": "", 1: " WHERE " _ condition))
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, ..Fill(..#ReadMessage, 0, 0))
    Set sc = $$$OK
    While $$$ISOK(sc) && complete && result.%Next() {
        Set uid = result.uid
        If '$Data(file(uid)) {
            Set complete = 0
            Quit
        }
        Set sc = ##class(OcuDocket.Product.DataApi).Get(path, uid, .stored)
        If $$$ISERR(sc) && (##class(OcuDocket.Api.CodedError).CodeOf(sc) = "not-found") {
            Set sc = $$$OK, complete = 0
            Quit
        }
        If $$$ISERR(sc) Quit
        If ..Holds(stored, records.%Get(file(uid))) {
            Set held(uid) = ""
        } Else {
            Set complete = 0
        }
    }
    Quit sc
}

/// Whether the stored record holds the file record's value for every key of the file's record. Two values that are both valid
/// numbers agree as numbers, any others as strings; an object or an array agrees as its JSON text.
ClassMethod Holds(stored As %DynamicObject, wanted As %DynamicObject) As %Boolean [ Private ]
{
    Set same = 1
    Set iterator = wanted.%GetIterator()
    While same && iterator.%GetNext(.key, .value) {
        If 'stored.%IsDefined(key) {
            Set same = 0
        } Else {
            Set other = stored.%Get(key)
            If $IsObject(value) || $IsObject(other) {
                Set same = ($IsObject(value) && $IsObject(other) && (value.%ToJSON() = other.%ToJSON()))
            } ElseIf $IsValidNum(value) && $IsValidNum(other) {
                Set same = (+value = +other)
            } Else {
                Set same = (value = other)
            }
        }
    }
    Quit same
}

/// The records of the file, as a JSON array; empty when the file is missing, is not JSON, or holds anything but records with uids.
ClassMethod Records() As %DynamicArray
{
    Set records = ""
    Try {
        Set file = ##class(OcuDocket.Core.Config).PackageFolder() _ "data/" _ ..#File
        If ##class(%File).Exists(file) {
            Set stream = ##class(%Stream.FileCharacter).%New()
            $$$ThrowOnError(stream.LinkToFile(file))
            Set parsed = {}.%FromJSON(stream)
            If $ClassName(parsed) = "%Library.DynamicArray" {
                Set records = parsed
                Set iterator = parsed.%GetIterator()
                While iterator.%GetNext(.index, .record) {
                    If '$IsObject(record) Set records = "" Quit
                    If ($ClassName(record) '= "%Library.DynamicObject") || (record.uid = "") Set records = ""
                }
            }
        }
    } Catch {
        Set records = ""
    }
    Quit records
}

/// The number of rows the object's table holds, by SQL.
ClassMethod Count() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data." _ ..#ObjectName)
    If result.%SQLCODE < 0 $$$ThrowStatus($$$ERROR($$$GeneralError, "The table of " _ ..#ObjectName _ " could not be counted."))
    Do result.%Next()
    Quit +result.n
}

/// A message text with {name}, {count}, {file} and {records} filled in.
ClassMethod Fill(text As %String, count As %Integer, records As %Integer) As %String [ Private ]
{
    Set text = $Replace(text, "{name}", ..#ObjectName)
    Set text = $Replace(text, "{count}", count)
    Set text = $Replace(text, "{file}", ..#File)
    Quit $Replace(text, "{records}", records)
}

}
