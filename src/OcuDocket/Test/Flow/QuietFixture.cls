/// Keeps a real decision of the product from being raised by a recompute of a test class. Quiet writes a withdrawn record of the
/// decision's uid with the empty shell of a decision, and the candidate writer writes nothing for a withdrawn record (AD-27), so
/// the product raises no issue for it and starts no analysis that a test would leave waiting. The shell is written here and not by
/// the rules core, so that no Python runs in the process before a test copies its plug-in files (the bridge refuses a copy after
/// the process loaded the package). The record is never read as a decision. This class is the home of the shell for
/// StopBuyingPlanTest and PackFirstListTest, which quiet the shipping rule decision with it; CandidateKpiFixture.QuietKinds keeps
/// its own copy for stop buying. Unquiet takes the record away. Test code only: it writes the OcuCandidate object through the
/// data API, so it runs on a stack, never a development slot.
///
/// QuietStepThree keeps the step 3 decisions and jobs that a test class does not assert on from being raised by its recompute
/// (StepThreeUids: short today's part, order short parts, move suppliers and the chase job). It does nothing unless step 3 is among
/// the steps the class runs with, quiets every uid of the list whose kind is not one of the kinds the class leaves open, reads each
/// record back as withdrawn, and answers the uids it quieted, which UnquietAll takes away after the test. StepThreeCase and
/// DecisionPlanCase call it before each test, so that a step 3 kind added to the list is quiet in every class that extends either base.
Class OcuDocket.Test.Flow.QuietFixture Extends %RegisteredObject
{

/// The object the decision's records are kept in.
Parameter Object = "OcuCandidate";

/// The uids of the step 3 decisions and jobs that one recompute at step 3 may raise, each as the kind, two underscores and the
/// subject. Short today's subject is its one part short today (step-3-engine's short-today.parts), the others' subject is all.
Parameter StepThreeUids = "short-today__PART001 order-short-parts__all move-suppliers__all chase-overdue-shipments__all";

/// Deletes any record of the uid, then writes the withdrawn record of the kind with the empty shell of a decision, and returns the
/// data API's status.
ClassMethod Quiet(uid As %String, kind As %String) As %Status
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Do ..Unquiet(uid)
    Set record = {"uid": (uid), "kind": (kind), "subject": "all", "state": "withdrawn"}
    Do record.%Set("detail", {"acts": false, "deadline": "2026-12-11", "facts": [], "group": "kinds", "moneyAtRisk": "0.00", "options": [], "params": {}}.%ToJSON(), "string")
    Quit ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
}

/// Deletes the record of the uid. Nothing happens when there is none.
ClassMethod Unquiet(uid As %String)
{
    Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid)
}

/// When step 3 is among the space-separated steps, quiets (Quiet) every uid of StepThreeUids whose kind is not among the
/// space-separated kinds in open, then reads each one back as withdrawn. quieted is the quieted uids joined by a space, which
/// UnquietAll takes away after the test. On an error it takes away the records it wrote itself (UnquietAll) and quieted is empty,
/// since %UnitTest runs no OnAfterOneTest after a failed OnBeforeOneTest. The status is the first error, or an error naming a
/// record that does not read withdrawn.
ClassMethod QuietStepThree(steps As %String, open As %String = "", Output quieted As %String) As %Status
{
    Set quieted = ""
    If (" " _ steps _ " ") '[ " 3 " Quit $$$OK
    Set sc = $$$OK
    For place = 1:1:$Length(..#StepThreeUids, " ") {
        Set uid = $Piece(..#StepThreeUids, " ", place)
        Set kind = $Piece(uid, "__", 1)
        If (" " _ open _ " ") [ (" " _ kind _ " ") Continue
        Set quieted = quieted _ $Select(quieted = "": "", 1: " ") _ uid
        Set sc = ..Quiet(uid, kind)
        If $$$ISERR(sc) Quit
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT state FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
        If (result.%SQLCODE < 0) || 'result.%Next() || (result.%GetData(1) '= "withdrawn") {
            Set sc = $$$ERROR($$$GeneralError, "The record " _ uid _ " does not read withdrawn after it was quieted.")
            Quit
        }
    }
    If $$$ISERR(sc) {
        Do ..UnquietAll(quieted)
        Set quieted = ""
    }
    Quit sc
}

/// Takes away the records of the uids (joined by a space) that QuietStepThree quieted, then reads each back. The status is OK, or
/// an error naming the first record that is still there. An empty text does nothing.
ClassMethod UnquietAll(quieted As %String) As %Status
{
    Set sc = $$$OK
    For place = 1:1:$Length(quieted, " ") {
        Set uid = $Piece(quieted, " ", place)
        If uid = "" Continue
        Do ..Unquiet(uid)
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
        If (result.%SQLCODE < 0) || 'result.%Next() || (+result.%GetData(1) '= 0) {
            If $$$ISOK(sc) Set sc = $$$ERROR($$$GeneralError, "The record " _ uid _ " is still there after it was taken away.")
        }
    }
    Quit sc
}

}
