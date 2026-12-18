/// The analysis item OcuDocket Analysis: the business process the product's issue analysis starts for an issue of an issue KPI
/// of OcuDocket (OcuDocket.Ops.IssueKpiDeclaration). It reads the issue and the record by SQL and refuses an issue whose impacted
/// type is not a loaded head object. It writes the analysis's root cause text, <kind>.issue.text in the record form with the
/// attributes of the issue's record as its parameters, cut to 512 characters, and copies the issue's own severity onto the analysis.
/// When the kind's declaration (OcuDocket.Ops.IssueKpiDeclaration) names a record that this one replaces (Replaced, such as the
/// start of the storm warning that a newer forecast moved), the text says so: the label reaches the issue list in the analysis
/// text, where the issue's name and description, which every issue of the KPI shares, cannot carry it.
///
/// A warning's or a job's analysis ends there: it adds no option, starts no workflow and calls no product task or service, and the
/// product's own minute task ends the analysis (its status becomes completed).
///
/// A decision's analysis (a record of OcuCandidate whose detail group is kinds) goes on, in this order (AD-9, AD-8 as amended by
/// owner ruling U-103):
///   1. It writes one option (ActionScenario) for each option of the decision, with the texts OcuDocket.Flow.Shape.RecordTexts
///      gives (name 64, description 512, one recommended), and the number of the recommended option as the recommendation.
///   2. It keeps what it needs after the wait in its own properties: the issue uid, the candidate uid, the object name and the
///      option ids by number. After the wait it reads the product only by SQL, and no object of the product's issue is opened or
///      loaded between the arrival of the choice and the report of its result; OcuDocket's own press records are read through the
///      press store (NamedPress, step 4).
///   3. It sends one task to the item OcuDocket Workflow and waits. The product's analysis task sees the task and puts the issue
///      and the analysis in the status workflow.
///   4. When the product resumes it with the option's number (the product's call that takes a decision, Issues.Complete), it
///      applies the choice only by sending the Approve command to the change item OcuDocket Changes, carrying the id of the press
///      record that the press made for it (NamedPress: the call of this issue names it, AD-10). With no such record, or more than
///      one, the command carries none, and the change item refuses it not-open. A re-run of the analysis, or a close of the
///      issue, resumes it with Cancelled: it then stops, applies nothing and reports nothing.
///   5. It waits, by SQL, while the issue reads workflow, for TriggeredWithin seconds at most, and reports the result of the choice
///      to the product (the one product call that has no REST call) once the issue reads workflow action triggered. Any other
///      status ends the wait at once and nothing is reported (as when the product's minute task or the reconcile closed the issue). The
///      status of the report is kept, checked (Checked) and returned: an error is written to the event log and is the error of the
///      process, never discarded.
Class OcuDocket.Product.Analysis Extends Ens.BusinessProcess [ ClassType = persistent ]
{

/// The refusal of an issue the analysis cannot read.
Parameter NoIssueMessage = "The issue {uid} cannot be read.";

/// The refusal of an impacted type that is not a loaded head object.
Parameter NotHeadMessage = "The impacted type {type} of the issue {uid} is not a loaded head object.";

/// The refusal of an impacted record the analysis cannot read.
Parameter NoRecordMessage = "The record {record} of {type} cannot be read.";

/// The seconds the report waits, while the issue reads workflow, for it to read workflow action triggered. The wait is counted in
/// polls of a tenth of a second and reads no clock. The product showed the status about 5 seconds after the choice. An issue that
/// reads any other status ends the wait at once.
Parameter TriggeredWithin = 30;

/// The uid of the issue the process analyzes, kept across the wait for the choice.
Property IssueUid As %String(MAXLEN = 256);

/// The uid of the decision's record and the name of its object, kept across the wait.
Property CandidateUid As %String(MAXLEN = 256);

Property ObjectName As %String(MAXLEN = 64);

/// The ids of the decision's options by product number, as JSON text: {"1": "cancel", ...}.
Property Options As %String(MAXLEN = 4000);

Method OnRequest(request As SC.Core.BP.Message.IssueAnalysisRequest, Output response As Ens.Response) As %Status
{
    Set response = ""
    Set sc = $$$OK
    Try {
        Set analysis = ##class(SC.Core.Data.Internal.IssueAnalysis).%OpenId(request.issueAnalysisId, , .opened)
        If '$IsObject(analysis) {
            $$$ThrowStatus(opened)
        }
        Set issue = ..ReadIssue(request.issueId)
        Set kind = ..KindOf(issue, .params)
        Set replaced = ..ReplacedOf(kind, params)
        If replaced '= "" Do params.%Set("replaced", replaced)
        Set analysis.rootCauseAnalysis = ##class(OcuDocket.Ops.IssueKpiDeclaration).Text(kind, params)
        Set analysis.severity = issue.severity
        Set detail = ..DecisionDetail(params)
        If $IsObject(detail) {
            Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts({"uid":(issue.record), "kind":(kind), "detail":(params.%Get("detail"))})
            Set options = {}, numbers = ""
            Set iterator = detail.%Get("options").%GetIterator()
            While iterator.%GetNext(.index, .option) {
                Set text = texts.options.%Get(index)
                Set number = text.%Get("productNumber") _ ""
                Set scenario = ##class(SC.Core.Data.Internal.ActionScenario).%New()
                Set scenario.optionNumber = number
                Set scenario.optionName = text.%Get("name")
                Set scenario.description = text.%Get("description")
                Set scenario.recommended = +text.%Get("recommended")
                $$$ThrowOnError(analysis.addScenario(scenario))
                If scenario.recommended Set analysis.recommendation = number
                Do options.%Set(number, option.%Get("id"), "string")
                Set numbers = numbers _ $Select(numbers = "": "", 1: ",") _ number
            }
            $$$ThrowOnError(analysis.%Save())
            Set ..IssueUid = issue.uid, ..CandidateUid = issue.record, ..ObjectName = issue.type, ..Options = options.%ToJSON()
            Set rootCause = analysis.rootCauseAnalysis
            Set analysis = ""
            Set task = ##class(EnsLib.Workflow.TaskRequest).%New()
            Set task.%Actions = numbers, task.%Subject = texts.title, task.%Message = rootCause
            $$$ThrowOnError(..SendRequestAsync($Parameter("OcuDocket.Ops.WorkflowItem", "ItemName"), task, 1, "decision"))
        } Else {
            $$$ThrowOnError(analysis.%Save())
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The answers the process waits for. The key decision is the task's answer: the number of the option the person chose, or
/// Cancelled when a re-run of the analysis or a close of the issue ended the task. The key approve is the change item's answer to the Approve command.
/// Nothing here opens an object of the product: the process holds what it needs, and the status of the issue is read by SQL.
Method OnResponse(request As Ens.Request, ByRef response As Ens.Response, callrequest As Ens.Request, callresponse As Ens.Response, pCompletionKey As %String) As %Status
{
    If pCompletionKey = "decision" Quit ..Decided(callresponse.%Action)
    If pCompletionKey = "approve" Quit ..Approved(callresponse)
    Quit $$$OK
}

/// The press record that the call of the issue names, for an Approve of the candidate: the targets of the CompleteCall commands of
/// the issue (OcuDocket_Flow.CompleteCall, read unordered; a target that several rows name counts once) that Store.Press.Pending
/// accepts for the Approve command and the candidate. The count of those records is returned, and id is the record only when the
/// count is 1, else empty. latest is the latest PressedAt of the records counted (instants in the form of Clock.Now() compare as
/// text), empty when none was counted. A record that no call named is never counted, whatever it holds. A read that fails is
/// written to the event log as a warning and counts 0.
ClassMethod NamedPress(issueUid As %String, candidateUid As %String, Output id As %String, Output latest As %String) As %Integer
{
    Set id = "", latest = ""
    Set count = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Target FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", issueUid)
    If result.%SQLCODE < 0 {
        $$$LOGWARNING("The press records of the issue " _ issueUid _ " could not be read from its calls: SQLCODE " _ result.%SQLCODE _ " " _ result.%Message)
        Quit 0
    }
    While result.%Next() {
        Set target = result.%GetData(1)
        If (target = "") || $Data(seen(target)) Continue
        Set seen(target) = ""
        If ##class(OcuDocket.Store.Press).Pending("OcuDocket.Flow.Approve", candidateUid, target, .pressedAt) {
            Set count = count + 1
            Set id = target
            If pressedAt ] latest Set latest = pressedAt
        }
    }
    If count '= 1 Set id = ""
    Quit count
}

/// The choice of the option with the number: it stops on Cancelled, with no Approve and no report. An unknown number sends no
/// Approve and reports an error. Otherwise it sends the Approve command to the change item and waits for its outcome. The command
/// carries the press record that NamedPress finds (its PressId). When the calls of the issue name more than one pending record, one
/// warning names the issue and the count, and the command goes with no PressId, so that the change item refuses it not-open; with
/// none, nothing is written here, and the change item's refusal is the warning.
Method Decided(action As %String) As %Status
{
    If action = "Cancelled" {
        $$$LOGINFO("The task of the issue " _ ..IssueUid _ " was cancelled while its decision waited (the analysis was run again or the issue was closed), so it stops and applies nothing.")
        Quit $$$OK
    }
    Set optionId = ""
    Try {
        Set optionId = {}.%FromJSON(..Options).%Get(action) _ ""
    } Catch {
        Set optionId = ""
    }
    If optionId = "" {
        Set text = "The option number " _ action _ " is not one of the options of the decision " _ ..CandidateUid _ ", so nothing was applied."
        $$$LOGWARNING(text)
        Quit ..Report(0, text)
    }
    Set command = ##class(OcuDocket.Flow.Approve).%New()
    Set command.CandidateUid = ..CandidateUid, command.OptionId = optionId
    Set named = ..NamedPress(..IssueUid, ..CandidateUid, .pressId)
    Set command.PressId = pressId
    If named > 1 $$$LOGWARNING("The calls of the issue " _ ..IssueUid _ " name " _ named _ " open press records of the decision " _ ..CandidateUid _ ", so the Approve carries none of them.")
    Set sc = ..SendRequestAsync($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), command, 1, "approve")
    If $$$ISOK(sc) Quit $$$OK
    Set text = "The Approve of the decision " _ ..CandidateUid _ " could not be sent: " _ ..PlainText(sc)
    $$$LOGWARNING(text)
    Quit ..Report(0, text)
}

/// The change item's outcome for the Approve command: applied means the choice was applied. Any other outcome is written to the
/// event log as a warning with its code and is reported as an error, so the product reads workflow action error.
Method Approved(outcome As OcuDocket.Flow.Outcome) As %Status
{
    Set applied = $IsObject(outcome) && (outcome.Outcome = "applied")
    If applied Quit ..Report(1)
    Set text = "The Approve of the decision " _ ..CandidateUid _ " was not applied: " _ $Select($IsObject(outcome): outcome.Outcome _ $Select(outcome.Code '= "": " (" _ outcome.Code _ ")", 1: ""), 1: "no outcome") _ "."
    $$$LOGWARNING(text)
    Quit ..Report(0, text)
}

/// Reports the result of the choice to the product, once the issue reads workflow action triggered: success when ok is 1, else an
/// error with the reason, which the product shows as workflow action error. The issue is read by SQL, once in each poll of a
/// tenth of a second, and the wait goes on only while it reads workflow, for TriggeredWithin seconds at most. Any other status ends
/// the wait at the first read that shows it: the product's minute task and the reconcile can close the issue straight from the
/// workflow, and then it never reads triggered. An issue that does not read triggered gets no report, and the error is written to
/// the event log once here and returned (in a production the engine logs the returned error again as it ends the process): it
/// names the status the issue reads (no status for an issue the product does not hold) when
/// that ended the wait, and the seconds when the issue read workflow throughout. A status read that throws is written to the event
/// log as an error naming the issue and returned, and nothing is reported. The status of the report is checked and returned.
Method Report(ok As %Boolean, reason As %String = "") As %Status [ Private ]
{
    Set triggered = ##class(OcuDocket.Product.Issues).#Triggered
    Set inWorkflow = ##class(OcuDocket.Product.Issues).#InWorkflow
    Set status = ""
    Try {
        For tries = 1:1:(..#TriggeredWithin * 10) {
            Set status = ..IssueStatus(..IssueUid)
            If status '= inWorkflow Quit
            Hang 0.1
        }
    } Catch exception {
        Set text = "The status of the issue " _ ..IssueUid _ " could not be read, so the result of its workflow action was not reported: " _ ..PlainText(exception.AsStatus())
        $$$LOGERROR(text)
        Return $$$ERROR($$$GeneralError, text)
    }
    If status = inWorkflow {
        Set text = "The issue " _ ..IssueUid _ " did not read " _ triggered _ " within " _ ..#TriggeredWithin _ " seconds, so the result of its workflow action was not reported."
        $$$LOGERROR(text)
        Quit $$$ERROR($$$GeneralError, text)
    }
    If status '= triggered {
        Set text = "The issue " _ ..IssueUid _ " did not read " _ triggered _ ": it reads " _ $Select(status = "": "no status", 1: status) _ ", so the result of its workflow action was not reported."
        $$$LOGERROR(text)
        Quit $$$ERROR($$$GeneralError, text)
    }
    $$$LOGINFO("The issue " _ ..IssueUid _ " read " _ triggered _ " after " _ (tries - 1) _ " polls of a tenth of a second, so its result is reported as " _ $Select(ok: "success", 1: "failure") _ ".")
    Set runStatus = $Select(ok: $$$OK, 1: $$$ERROR($$$GeneralError, reason))
    Set sc = ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(..IssueUid, runStatus)
    Quit ..Checked(sc, ..IssueUid)
}

/// The product's status of the issue with the uid (Issues.StatusOf, by SQL). Report reads it only through this method, so that a
/// test can make the read fail.
Method IssueStatus(uid As %String) As %String [ Private ]
{
    Quit ##class(OcuDocket.Product.Issues).StatusOf(uid)
}

/// The status the product's report call returned: an error is written to the event log, naming the issue, and is returned; an OK
/// status writes nothing.
ClassMethod Checked(sc As %Status, issueUid As %String) As %Status
{
    If $$$ISOK(sc) Quit sc
    $$$LOGERROR("The workflow action result of the issue " _ issueUid _ " was not recorded: " _ ..PlainText(sc))
    Quit sc
}

/// The text of the status without its ERROR prefix (ERROR #5001: or ERROR <Ens>ErrGeneral:, for example).
ClassMethod PlainText(sc As %Status) As %String [ Private ]
{
    Set text = $System.Status.GetErrorText(sc)
    If ($Extract(text, 1, 6) = "ERROR ") && (text [ ": ") Set text = $Piece(text, ": ", 2, *)
    Quit text
}

/// The parsed detail of the record when it is a decision (its group is kinds), else an empty string. A warning's record has no
/// detail attribute.
ClassMethod DecisionDetail(params As %DynamicObject) As %DynamicObject [ Private ]
{
    Set detail = ""
    Set text = params.%Get("detail")
    If text = "" Quit ""
    Set parsed = {}.%FromJSON(text)
    If parsed.%Get("group") = "kinds" Set detail = parsed
    Quit detail
}

/// The issue with the uid, as {type, record, severity}.
ClassMethod ReadIssue(uid As %String) As %DynamicObject [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT impactedObjectType, impactedObjectId, severity FROM SC_Data.Issue WHERE uid = ?", uid)
    If (result.%SQLCODE < 0) || 'result.%Next() {
        $$$ThrowStatus($$$ERROR($$$GeneralError, $Replace(..#NoIssueMessage, "{uid}", uid)))
    }
    Quit {"uid":(uid), "type":(result.%GetData(1)), "record":(result.%GetData(2)), "severity":(result.%GetData(3))}
}

/// The kind of the issue's record, and its attributes as text in params. The record's table is the head object that the issue's
/// impacted type names.
ClassMethod KindOf(issue As %DynamicObject, Output params As %DynamicObject) As %String [ Private ]
{
    Set params = {}
    Set class = ..HeadClass(issue.type)
    If class = "" {
        $$$ThrowStatus($$$ERROR($$$GeneralError, $Replace($Replace(..#NotHeadMessage, "{type}", issue.type), "{uid}", issue.uid)))
    }
    Set attributes = $ClassMethod(class, "Attributes")
    If issue.type = "OcuCandidate" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuCandidate WHERE uid = ?", issue.record)
    } ElseIf issue.type = "OcuHumidPeriod" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuHumidPeriod WHERE uid = ?", issue.record)
    } Else {
        $$$ThrowStatus($$$ERROR($$$GeneralError, $Replace($Replace(..#NoRecordMessage, "{record}", issue.record), "{type}", issue.type)))
    }
    If (result.%SQLCODE < 0) || 'result.%Next() {
        $$$ThrowStatus($$$ERROR($$$GeneralError, $Replace($Replace(..#NoRecordMessage, "{record}", issue.record), "{type}", issue.type)))
    }
    Set iterator = attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Do params.%Set(attribute.name, result.%Get(attribute.name) _ "")
    }
    Quit params.%Get("kind")
}

/// What the record replaces, by the declaration of the kind: the loaded issue KPI declaration whose KindId is the kind answers
/// Replaced(params), and no declaration of the kind gives empty.
ClassMethod ReplacedOf(kind As %String, params As %DynamicObject) As %String [ Private ]
{
    Set found = ""
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If (kind '= "") && ($Parameter(class, "KindId") = kind) Set found = class
    }
    If found = "" Quit ""
    Quit $ClassMethod(found, "Replaced", params)
}

/// The class of the loaded custom object that carries a candidate list and has the object name, else empty.
ClassMethod HeadClass(objectName As %String) As %String [ Private ]
{
    Set found = ""
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If +$Parameter(class, "CarriesHead") && ($Parameter(class, "ObjectName") = objectName) Set found = class
    }
    Quit found
}

}
