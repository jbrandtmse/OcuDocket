/// The product's minute task (SC.Tasks.MasterTask, in the task manager of %SYS), held and released on demand, so that a test can
/// show that what it waits for does not depend on the minute task running on time. Id finds the task, Hold suspends it, Release
/// resumes it, Held says whether it is suspended and State says it in a word (running, suspended or not found). The sibling
/// ProductTasks runs single steps of the task; this class stops and starts the task as a whole. Each method answers without
/// raising: the namespace is put back in every path. A test that holds the task releases it in every path, and its class's
/// OnAfterOneTest releases it when it is still held. STACK ONLY, NEVER A DEVELOPMENT SLOT: the product stops moving its analyses
/// while the task is held.
Class OcuDocket.Test.Product.MinuteTask Extends %RegisteredObject
{

/// The class of the product's minute task, as the task manager holds it (data here: AD-1 keeps the product's classes in the Product
/// layer and this package's fixtures).
Parameter TaskClass = "SC.Tasks.MasterTask";

/// The id of the minute task in the task manager, or an empty string when there is none or the task manager cannot be read.
ClassMethod Id() As %String
{
    New $NAMESPACE
    Set original = $NAMESPACE, id = ""
    Try {
        Set $NAMESPACE = "%SYS"
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 ID FROM %SYS.Task WHERE TaskClass = ?", ..#TaskClass)
        If result.%Next() Set id = result.%GetData(1)
    } Catch exception {
        Set $NAMESPACE = original
        Set id = ""
    }
    Quit id
}

/// Suspends the minute task. The status is an error when the task is not found, or the task manager refuses.
ClassMethod Hold() As %Status
{
    Quit ..Switch(1)
}

/// Resumes the minute task. The status is an error when the task is not found, or the task manager refuses.
ClassMethod Release() As %Status
{
    Quit ..Switch(0)
}

/// The state of the minute task in a word: not found when Id finds none, suspended when Held, else running. It names what a
/// failure report needs to tell the product's scheduler from a test's own wait.
ClassMethod State() As %String
{
    If ..Id() = "" Quit "not found"
    Quit $Select(..Held(): "suspended", 1: "running")
}

/// Whether the minute task is suspended (Suspended above 0). A task that is not found or cannot be read is not held.
ClassMethod Held() As %Boolean
{
    New $NAMESPACE
    Set original = $NAMESPACE, held = 0
    Try {
        Set id = ..Id()
        If id '= "" {
            Set $NAMESPACE = "%SYS"
            Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Suspended FROM %SYS.Task WHERE ID = ?", id)
            If result.%Next() Set held = (+result.%GetData(1) > 0)
        }
    } Catch exception {
        Set $NAMESPACE = original
        Set held = 0
    }
    Quit held
}

/// Suspends the task (suspend 1) or resumes it (suspend 0) in %SYS, and puts the namespace back.
ClassMethod Switch(suspend As %Boolean) As %Status
{
    New $NAMESPACE
    Set original = $NAMESPACE, sc = $$$OK
    Try {
        Set id = ..Id()
        If id = "" {
            Set sc = $$$ERROR($$$GeneralError, "The task manager holds no task of the class " _ ..#TaskClass _ ".")
        } Else {
            Set $NAMESPACE = "%SYS"
            If suspend {
                Set sc = ##class(%SYS.Task).Suspend(id)
            } Else {
                Set sc = ##class(%SYS.Task).Resume(id)
            }
            Set $NAMESPACE = original
        }
    } Catch exception {
        Set $NAMESPACE = original
        Set sc = exception.AsStatus()
    }
    Quit sc
}

}
