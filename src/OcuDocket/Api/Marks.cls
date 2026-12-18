/// The marks of a task check: the one class that the Kpi, Lots and Humidity areas call to compare the rows of a task with the
/// README's answers (expected/) and to mark each row. The comparison is worked by ocudocket.marks through the bridge. A task is
/// compared only on the supplied dataset at the default as-of date; on any other data nothing is compared and no row has an
/// expected value or a mark.
Class OcuDocket.Api.Marks Extends %RegisteredObject
{

/// Whether a check on this context compares: the dataset is the supplied default and the as-of date is the default.
ClassMethod Compared(context As OcuDocket.Core.Context) As %Boolean
{
    Quit (context.Dataset = ##class(OcuDocket.Core.Config).#DefaultDataset) && (context.AsOf = ##class(OcuDocket.Core.Config).#DefaultAsOf)
}

/// The TaskCheck of one task (contract/kpis.json). Each row of rows is {checked: <text>, now: <Figure or Instant>, expected:
/// <Figure or Instant, left out when the README has no answer for the row>}. The answer has {task, compared, rows}: on a context
/// that compares, each row carries its mark (matches, changed or differs); on any other data it carries notCompared, the
/// catalog's sentence, and its rows carry no expected value and no mark.
ClassMethod Check(task As %Integer, rows As %DynamicArray, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set compared = ..Compared(context)
    Set check = {"task":(task)}
    Do check.%Set("compared", compared, "boolean")
    Do check.%Set("rows", [])
    If 'compared {
        Do check.%Set("notCompared", ##class(OcuDocket.Text.Renderer).Render("checks.task.other-data", {"date":(##class(OcuDocket.Text.Formatter).Date(##class(OcuDocket.Core.Config).#DefaultAsOf))}))
        Set iterator = rows.%GetIterator()
        While iterator.%GetNext(.index, .row) {
            Do check.rows.%Push({"checked":(row.checked), "now":(row.now)})
        }
        Quit check
    }
    Set pairs = []
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set pair = {"now":(..ValueOf(row.now))}
        If row.%IsDefined("expected") {
            Do pair.%Set("expected", ..ValueOf(row.expected))
        } Else {
            Do pair.%Set("expected", "", "null")
        }
        Do pairs.%Push(pair)
    }
    Set args = []
    Do args.%Push(pairs)
    Do args.%Push(1, "boolean")
    Do args.%Push(##class(OcuDocket.Store.State).ActionApplied(), "boolean")
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.marks:mark_rows", args, .marked)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set out = {"checked":(row.checked)}
        If row.%IsDefined("expected") Do out.%Set("expected", row.expected)
        Do out.%Set("now", row.now)
        Do out.%Set("mark", marked.marks.%Get(index))
        Do check.rows.%Push(out)
    }
    Quit check
}

/// The text that a row compares: the raw value of a figure, or the instant itself.
ClassMethod ValueOf(value) As %String [ Private ]
{
    Quit $Select($IsObject(value): value.value, 1: value)
}

/// The figures of the README's files for the owners, on the context's dataset and as-of date: an object of owner to an object of
/// figure name to value. An owner with no file is left out. A file that cannot be read answers internal. Reads the same files, by
/// the same call, as the install's reference figures (OcuDocket.Ops.Figures).
ClassMethod Expected(owners As %DynamicArray, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set result = {}
    If owners.%Size() = 0 Quit result
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(context.Dataset)
    Do args.%Push(context.AsOf)
    Do args.%Push(owners)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set iterator = found.%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        Do result.%Set(entry.owner, entry.figures)
    }
    Quit result
}

}
