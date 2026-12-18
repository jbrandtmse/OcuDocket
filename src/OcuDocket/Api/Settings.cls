Include Ensemble

/// The settings area (contract/settings.json). GET /v1/settings serves every setting that is on (listSettings): the loaded setting
/// declarations (OcuDocket.Ops.SettingDeclaration) in ascending order of their Place and then by class name, each as {id, name,
/// value, affects, changeable}. The name and the line on what it affects are the catalog's (CatalogKeys of the declaration), the
/// value is the declaration's Shown of the stored value (its Default while there is none), and only the minimum days is
/// changeable. The minimum days also carry its four choices, in the order 21, 14, 7 and 0: each with what it saves against 21 and
/// the shelf life it leaves for stores, which the step 2a engine works (ocudocket_io.minimum_days:instance_choices) and the
/// server writes. A setting whose step is off is not listed, and a later step's setting is listed with no edit here.
///
/// PUT /v1/settings/minimum-days (changeMinimumDays) takes a press of the minimum days, which asks nothing (AD-10). It refuses
/// before any press record, in this order: changes stopped (changes-stopped), an instance that is not ready (not-ready; Area.NotReady), a body that is not exactly an oldValue and a
/// newValue that are JSON numbers (invalid-request), a value that is not 21, 14, 7 or 0, that the engine's cutoff cannot take or
/// that is a number too large to read, such as 1E400 (invalid-minimum-days; OcuDocket.Flow.MinimumDays.Valid) and a newValue
/// equal to the oldValue (invalid-request). It then writes the press record through the press helper (OcuDocket.Flow.Press: who,
/// the channel, the command, the old value it rests on and the effect it states) and sends OcuDocket.Flow.MinimumDays through the
/// gate to the change item for the time left of the press deadline. The command checks that the old value is the current one (not-open), and the area holds no lock: the change item
/// runs one command at a time. The area writes no outcome. It answers from the press record only: applied or failed as the
/// contract's PressAnswer, a refusal as its code, and no outcome by the deadline as no-outcome.
Class OcuDocket.Api.Settings Extends OcuDocket.Api.Area
{

Parameter Prefix = "settings";

Parameter Step = "2a";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="List"/>
  <Route Url="/minimum-days" Method="PUT" Call="ChangeMinimumDays"/>
</Routes>
}

/// The call: the settings that are on, replied in the envelope.
ClassMethod List() As %Status
{
    Set context = ..Context()
    Set rows = []
    Set keyOfMinimum = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Key")
    Set iterator = ..Declarations().%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set key = $Parameter(class, "Key")
        Set value = $Select($IsObject(context.Settings): context.Settings.%Get(key), 1: "")
        If value = "" Set value = $Parameter(class, "Default")
        Set row = {"id": (key), "name": ($ClassMethod(class, "Say", ".name")), "value": ($ClassMethod(class, "Shown", value)), "affects": ($ClassMethod(class, "Say", ".affects"))}
        Do row.%Set("changeable", (key = keyOfMinimum), "boolean")
        If key = keyOfMinimum Do row.%Set("choices", ..Choices(context, value))
        Do rows.%Push(row)
    }
    Quit ..Reply(rows)
}

/// The classes of the loaded setting declarations, in ascending order of Place and then by class name. A declaration whose Place is
/// empty sorts at the base's Place, after every setting that declares one.
ClassMethod Declarations() As %DynamicArray
{
    Kill byPlace
    Set last = $Parameter("OcuDocket.Ops.SettingDeclaration", "Place")
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.SettingDeclaration")
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If $Parameter(class, "Key") '= "" {
            Set place = $Parameter(class, "Place")
            Set byPlace($Select(place = "": last, 1: +place), class) = ""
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

/// The four choices of the minimum days as the contract's MinimumDaysChoice, worked by the engine over the instance's tables.
/// current is the stored value as text. An engine call that fails answers internal.
ClassMethod Choices(context As OcuDocket.Core.Context, current As %String) As %DynamicArray
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.minimum_days:instance_choices", args, .answer)
    If $$$ISERR(sc) || '$IsObject(answer) || (answer.%Size() = 0) {
        If $$$ISERR(sc) $$$LOGERROR("The choices of the minimum days could not be worked: " _ $System.Status.GetErrorText(sc))
        Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    }
    Set setting = "OcuDocket.Ops.MinimumDaysSetting"
    Set formatter = "OcuDocket.Text.Formatter"
    Set choices = []
    Set iterator = answer.%GetIterator()
    While iterator.%GetNext(.index, .found) {
        Set days = found.days
        Set choice = {"days": (days), "text": ($ClassMethod(setting, "Shown", days))}
        If found.%GetTypeOf("saves") = "object" {
            Set params = {"units": ($ClassMethod(setting, "Counted", found.saves.units, "unit")), "money": ($ClassMethod(formatter, "Money", found.saves.value))}
            Do choice.%Set("saves", ##class(OcuDocket.Text.Renderer).Render("settings.choice.saves", params), "string")
        } Else {
            Do choice.%Set("saves", ##class(OcuDocket.Text.Renderer).Render("settings.choice.nothing"), "string")
        }
        If (found.%GetTypeOf("shelfLeft") '= "number") || (found.shelfLeft = 0) {
            Do choice.%Set("shelfLifeLeft", ##class(OcuDocket.Text.Renderer).Render("settings.choice.none"), "string")
        } Else {
            Do choice.%Set("shelfLifeLeft", $ClassMethod(setting, "Counted", found.shelfLeft, "day"), "string")
        }
        Do choice.%Set("current", (days = +current), "boolean")
        Do choices.%Push(choice)
    }
    Quit choices
}

/// The call: the change of the minimum days, as the class doc says.
ClassMethod ChangeMinimumDays() As %Status
{
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ##class(OcuDocket.Api.CodedError).%New("changes-stopped").AsStatus()
    Set sc = ..NotReady()
    If $$$ISERR(sc) Quit sc
    Set sc = ..Body(.body)
    If $$$ISERR(sc) Quit sc
    If (body.%Size() '= 2) || (body.%GetTypeOf("oldValue") '= "number") || (body.%GetTypeOf("newValue") '= "number") Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
    Try {
        Set old = body.%Get("oldValue"), new = body.%Get("newValue")
    } Catch {
        Set (old, new) = ""
    }
    Set context = ..Context()
    If '##class(OcuDocket.Flow.MinimumDays).Valid(old, context) || '##class(OcuDocket.Flow.MinimumDays).Valid(new, context) Quit ##class(OcuDocket.Api.CodedError).%New("invalid-minimum-days").AsStatus()
    If old = new Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
    Quit ..Pressed(old, new)
}

/// The part of the change that follows the checks: the press record, the send of the command and the answer. class is the class of
/// the command: OcuDocket.Flow.MinimumDays, or a subclass of it.
ClassMethod Pressed(old As %Integer, new As %Integer, class As %String = "OcuDocket.Flow.MinimumDays") As %Status
{
    Set setting = "OcuDocket.Ops.MinimumDaysSetting"
    Set line = {"name": ($ClassMethod(setting, "Say", ".name")), "before": {"text": ($ClassMethod(setting, "Shown", old)), "value": (old _ "")}, "after": {"text": ($ClassMethod(setting, "Shown", new)), "value": (new _ "")}}
    Set command = $ClassMethod(class, "%New")
    Set command.OldValue = old, command.NewValue = new
    Set sc = ##class(OcuDocket.Flow.Press).Run(command, {"oldValue": (old)}, [(line)].%ToJSON(), .press)
    If $IsObject(press) && ((press.Outcome = "applied") || (press.Outcome = "failed")) Quit ..Reply(..PressAnswer(press, ""))
    Quit sc
}

}
