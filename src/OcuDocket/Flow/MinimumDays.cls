Include Ensemble

/// The command that changes the minimum days (AD-10, AD-11), sent by the settings area (OcuDocket.Api.Settings) through the press
/// helper (OcuDocket.Flow.Press.Run) to the change item OcuDocket Changes. It asks nothing, whatever the change moves: there is no
/// large-amount step and no agreement. The steps it shares with Approve and Confirm are in OcuDocket.Flow.Action; it has no
/// candidate, so its failed path (Fail) is the three calls of Action.Failed that do not touch one.
///
/// Run, in order:
///   1. It finds its press record (PressOf), then refuses changes-stopped when changes are stopped, and invalid-minimum-days when
///      NewValue is not a value Valid accepts (one of 21, 14, 7 and 0, whose cutoff the engine can work with), and not-open when
///      the minimum days of the context are not OldValue. Nothing is written by a refusal.
///   2. It reads the KPI figures through the KPI gate, works the texts and the entry, and checks the entry (Action.Check) before it
///      applies anything. A refused entry takes the failed path.
///   3. It applies a one-row set plan of the setting minimum-days through the executor (Action.Execute). When changes were stopped
///      meanwhile the executor refuses and nothing is written. Any other result than done takes the failed path.
///   4. Done: it reloads the context, so that it holds the new value (AD-3); a reload that fails, or a value read back that is not
///      the new one, is logged and the command goes on. It recomputes once through Action.RecomputeAfter (which builds the own
///      cubes and queues a reconcile), and reads the KPI figures again only when RecomputeAfter answers OK. An error from it (the
///      recompute failed, or the reconcile could not be queued; Action logs either) skips that read, because the error does not say
///      that the figures follow the change. It writes the log entry and fills the press record with the entry id, the sentence and
///      the figures that moved. The change stays applied. The change item then moves the state version and ends the record.
///
/// The sentence of an applied change is the entry's effect: the minimum days from the old value to the new one, then the shippable
/// stock before and after (log.setting.effect, each pair written by Formatter.Change), or the minimum days alone when a read lacked
/// the shippable stock or the read after the change was skipped. The failed path writes the failed or not-put-back entry with no
/// figures, fills the record with the failure sentence and answers changed 1 with an error that has no code, so the outcome is
/// failed and the state version moves.
Class OcuDocket.Flow.MinimumDays Extends OcuDocket.Flow.Action
{

Parameter Step = "2a";

/// The key of the setting, which is its record's uid.
Parameter Uid = "minimum-days";

/// The id of the shippable-stock KPI, whose figure the entry states.
Parameter StockKpi = "OcuShippableUnits";

/// The four values of the setting, in the order of the engine's figures_2a.MINIMUM_DAYS (the choices GET /v1/settings serves). A
/// test pins the two equal.
Parameter Values = "21,14,7,0";

/// The latest day of a calendar date (9999-12-31) as a day number of $ZDateH.
Parameter LastDay = 2980013;

/// The minimum days the reader saw.
Property OldValue As %Integer;

/// The minimum days to change to.
Property NewValue As %Integer;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set sc = ..PressOf(..#Uid, .press)
    If $$$ISERR(sc) Quit sc
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ..Refuse("changes-stopped")
    If '..Valid(..NewValue, context) Quit ..Refuse("invalid-minimum-days")
    If ..Current(context) '= ..OldValue Quit ..Refuse("not-open")
    Set at = ##class(OcuDocket.Core.Clock).Now()
    Set before = ""
    Set read = ..Figures(context, .before)
    If $$$ISERR(read) $$$LOGERROR("The KPI figures before the change of the minimum days could not be read: " _ $System.Status.GetErrorText(read))
    Set reason = ""
    Set title = "", choice = ""
    Try {
        Set title = ##class(OcuDocket.Text.Renderer).Render("log.setting.title")
        Set choice = ##class(OcuDocket.Text.Renderer).Render("log.setting.choice", {"days": (##class(OcuDocket.Text.Formatter).Number(..NewValue))})
        Set lines = ..StatedLines(press)
        Set stock = ..StockLine(before, before)
        If $IsObject(stock) Do lines.%Push(stock)
        Set entry = ..EntryOf(press, at, "done", "", title, choice, ..EffectOf(before, before), lines)
        If '..Check(entry, context, .cause) Set reason = "the log entry would be refused: " _ cause
    } Catch exception {
        Set reason = "the texts cannot be worked: " _ exception.DisplayString()
    }
    If reason '= "" Quit ..Fail(context, press, at, "failed", title, choice, reason, .changed)
    Set plan = {"operations": [{"op": "set", "object": "OcuSetting", "uid": (..#Uid), "values": {"settingValue": (..NewValue _ "")}}]}
    Set sc = ..Execute(plan, at, .result, .cause)
    If result = "refused" Quit sc
    If result '= "done" Quit ..Fail(context, press, at, result, title, choice, "the executor ended " _ result _ ": " _ cause, .changed)
    Set changed = 1
    Set reloaded = context.Reload()
    If $$$ISERR(reloaded) {
        $$$LOGERROR("The context could not be loaded again after the minimum days were set: " _ $System.Status.GetErrorText(reloaded))
    } ElseIf ..Current(context) '= ..NewValue {
        $$$LOGERROR("The minimum days read " _ ..Current(context) _ " after they were set to " _ ..NewValue _ ".")
    }
    Set recomputed = ..RecomputeAfter(context)
    Set after = ""
    Set moved = []
    If $$$ISOK(read) && $$$ISOK(recomputed) {
        Set read = ..Figures(context, .after)
        If $$$ISOK(read) {
            Set moved = ..MovedOf(before, after)
        } Else {
            $$$LOGERROR("The KPI figures after the change of the minimum days could not be read: " _ $System.Status.GetErrorText(read))
        }
    }
    Set effect = ..EffectOf(before, after)
    Set lines = ..StatedLines(press)
    Set stock = ..StockLine(before, after)
    If $IsObject(stock) Do lines.%Push(stock)
    Set entry = ..EntryOf(press, at, "done", "", title, choice, effect, lines)
    Do ..Log(entry, context, .logId)
    Do ..Fill(press, logId, effect, moved)
    Quit $$$OK
}

/// Whether the value is minimum days the engine can work with: one of 21, 14, 7 and 0 (Values), written as a whole number, and the
/// later of the context's as-of date and its horizon plus the value is no later than the last calendar date (9999-12-31), the
/// limit of the stock cutoff.
ClassMethod Valid(value As %String, context As OcuDocket.Core.Context) As %Boolean
{
    If '$Match(value _ "", "(0|[1-9][0-9]{0,6})") Quit 0
    If ("," _ ..#Values _ ",") '[ ("," _ (value + 0) _ ",") Quit 0
    Set valid = 0
    Try {
        Set day = $ZDateH(context.AsOf, 3)
        If context.Horizon '= "" Set day = $Select($ZDateH(context.Horizon, 3) > day: $ZDateH(context.Horizon, 3), 1: day)
        Set valid = ((day + value) <= ..#LastDay)
    } Catch {
        Set valid = 0
    }
    Quit valid
}

/// The minimum days of the context as a number: the stored value, else the setting's default.
ClassMethod Current(context As OcuDocket.Core.Context) As %Integer
{
    Set text = $Select($IsObject(context.Settings): context.Settings.%Get(..#Uid), 1: "")
    If text = "" Set text = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default")
    Quit +text
}

/// The text of the shippable stock in a read of the KPI figures: its figure's text, a space and the unit word, or an empty string
/// when the read has none.
ClassMethod StockText(figures As %DynamicObject) As %String [ Private ]
{
    If '$IsObject(figures) || 'figures.%IsDefined(..#StockKpi) Quit ""
    Quit figures.%Get(..#StockKpi).%Get("text") _ " " _ ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.units")
}

/// The entry's line of the shippable stock, an EffectLine from the two reads, or an empty string when either lacks the KPI.
ClassMethod StockLine(before As %DynamicObject, after As %DynamicObject) As %DynamicObject [ Private ]
{
    If (..StockText(before) = "") || (..StockText(after) = "") Quit ""
    Set name = ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.name")
    Quit {"name": (name), "before": {"text": (..StockText(before)), "value": (before.%Get(..#StockKpi).%Get("value"))}, "after": {"text": (..StockText(after)), "value": (after.%Get(..#StockKpi).%Get("value"))}}
}

/// The entry's effect, which is also the answer's sentence: the minimum days before and after, then the shippable stock before
/// and after (log.setting.effect), or the minimum days alone (log.effect.line) when either read lacks the shippable stock. The
/// minimum days of the change are OldValue and NewValue.
Method EffectOf(before As %DynamicObject, after As %DynamicObject) As %String [ Private ]
{
    Set formatter = "OcuDocket.Text.Formatter"
    Set days = $ClassMethod(formatter, "Change", $ClassMethod(formatter, "Number", ..OldValue), $ClassMethod(formatter, "Number", ..NewValue))
    If (..StockText(before) = "") || (..StockText(after) = "") {
        Quit ##class(OcuDocket.Text.Renderer).Render("log.effect.line", {"name": (##class(OcuDocket.Text.Renderer).Render("log.setting.title")), "change": (days)})
    }
    Quit ##class(OcuDocket.Text.Renderer).Render("log.setting.effect", {"days": (days), "stock": ($ClassMethod(formatter, "Change", ..StockText(before), ..StockText(after)))})
}

/// The failed path: the command has decided to write and cannot finish. result is failed or not-put-back, the result of the entry.
/// It writes the failed entry (after the executor returned, never inside a transaction) with no figures, fills the press record
/// with the sentence of the entry's effect and no figures moved, and queues nothing: no candidate was touched. The status is an
/// error with no code, and changed is 1, so the outcome is failed and the state version moves.
Method Fail(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, title As %String, choice As %String, reason As %String, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Set key = "log.failed." _ $Select(result = "not-put-back": "not-put-back", 1: "nothing-changed")
    Set sentence = ##class(OcuDocket.Text.Renderer).Render(key)
    Set entry = ..EntryOf(press, at, result, "", title, choice, sentence, [])
    Do ..Log(entry, context, .logId)
    Do ..Fill(press, logId, sentence, [])
    Quit $$$ERROR($$$GeneralError, "The command " _ $ClassName() _ " failed: " _ reason)
}

}
