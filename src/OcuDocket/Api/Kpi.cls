/// The KPIs area (contract/kpis.json): GET /v1/kpis serves one Kpi for each loaded KPI declaration (OcuDocket.Ops.KpiDeclaration),
/// in the order of the declarations' GridPlace and then of their class names, and GET /v1/kpis/task-checks serves the check of each
/// task that a declaration names, its rows marked by OcuDocket.Api.Marks, each row's README answer built by the declaration's
/// ExpectedOf. The area holds no KPI of its own: it reads each
/// declaration's raw values, in one call, through the KPI gate (OcuDocket.Product.KpiGate), and each declaration builds its own answer.
Class OcuDocket.Api.Kpi Extends OcuDocket.Api.Area
{

Parameter Prefix = "kpis";

Parameter Step = "1";

/// The place of a declaration that names none: after every declaration that does.
Parameter LastPlace = 1000000;

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="List"/>
  <Route Url="/task-checks" Method="GET" Call="TaskChecks"/>
</Routes>
}

/// The Kpi of every loaded KPI declaration.
ClassMethod List() As %Status
{
    Set context = ..Context()
    Set declarations = ..Declarations(0)
    Do ..Gather(declarations, .values)
    Set data = []
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Do data.%Push($ClassMethod(class, "Answer", values, context))
    }
    Quit ..Reply(data)
}

/// The TaskCheck of every task that a loaded KPI declaration names, in ascending order of the task.
ClassMethod TaskChecks() As %Status
{
    Set context = ..Context()
    Set declarations = ..Declarations(1)
    Do ..Gather(declarations, .values)
    Set compared = ##class(OcuDocket.Api.Marks).Compared(context)
    Set expected = {}
    If compared {
        Set owners = []
        Kill seen
        Set iterator = declarations.%GetIterator()
        While iterator.%GetNext(.index, .class) {
            Set owner = $Parameter(class, "ExpectedOwner")
            If (owner '= "") && '$Data(seen(owner)) Set seen(owner) = "" Do owners.%Push(owner)
        }
        Set expected = ##class(OcuDocket.Api.Marks).Expected(owners, context)
    }
    Kill byTask
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set task = +$Parameter(class, "Task")
        If '$Data(byTask(task)) Set byTask(task) = []
        Set figures = expected.%Get($Parameter(class, "ExpectedOwner"))
        Set rows = $ClassMethod(class, "CheckRows", values, context)
        Set rowIterator = rows.%GetIterator()
        While rowIterator.%GetNext(.rowIndex, .row) {
            Set out = {"checked":(row.checked), "now":(row.now)}
            If compared {
                Set answer = $ClassMethod(class, "ExpectedOf", figures, row.expectedKey)
                If $IsObject(answer) Do out.%Set("expected", answer)
            }
            Do byTask(task).%Push(out)
        }
    }
    Set data = []
    Set task = ""
    For {
        Set task = $Order(byTask(task))
        Quit:task=""
        Do data.%Push(##class(OcuDocket.Api.Marks).Check(+task, byTask(task), context))
    }
    Quit ..Reply(data)
}

/// The class names of the loaded KPI declarations that have a KPI name, in the order of their GridPlace and then by class name.
/// With onlyTasks, only those that name a task.
ClassMethod Declarations(onlyTasks As %Boolean) As %DynamicArray
{
    Kill byPlace
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.KpiDeclaration")
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If $Parameter(class, "KpiName") '= "" {
            If 'onlyTasks || ($Parameter(class, "Task") '= "") {
                Set place = $Parameter(class, "GridPlace")
                Set byPlace($Select(place = "": ..#LastPlace, 1: +place), class) = ""
            }
        }
    }
    Set result = []
    Set place = ""
    For {
        Set place = $Order(byPlace(place))
        Quit:place=""
        Set class = ""
        For {
            Set class = $Order(byPlace(place, class))
            Quit:class=""
            Do result.%Push(class)
        }
    }
    Quit result
}

/// The raw values that the declarations need, read in one call. Nothing is sent when they need none. A read that fails answers
/// internal.
ClassMethod Gather(declarations As %DynamicArray, Output values As %DynamicObject)
{
    Set values = {}
    Set reads = []
    Kill seen
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set wanted = $ClassMethod(class, "Reads").%GetIterator()
        While wanted.%GetNext(.wantedIndex, .read) {
            Set key = read.name _ "|" _ read.dimension
            If '$Data(seen(key)) Set seen(key) = "" Do reads.%Push(read)
        }
    }
    If reads.%Size() = 0 Quit
    Set sc = ##class(OcuDocket.Product.KpiGate).Read(reads, .values)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
}

}
