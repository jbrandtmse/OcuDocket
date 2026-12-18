/// What the installer does under the demo setting (Config.Demo()). The steps run in this order, and each runs its security calls
/// in %SYS: the password rule is lifted first (LiftRule), the shared account is made with a new password (EnsureShared), and,
/// after the dataset load, every other account the instance holds apart from the web gateway's, the shared account, the
/// service account and the BI reader's account gets a random password that is kept nowhere (Secure, Covered), the
/// wrong-password limit is set to 0, and the
/// password rule is set last (SetRule). Under the demo setting no local account is made, so Secure and Listed leave no local
/// account out: an account of the local name, whether the image ships it or a local install left it, is covered like the rest.
/// The shared password is the installer's alone: it goes into sign-in.json and nowhere else.
Class OcuDocket.Ops.DemoSetting Extends %RegisteredObject
{

/// The shared account's name.
Parameter Name = "demo";

/// The catalog entry that holds the shared account's full name, so that the screen and the account cannot differ.
Parameter FullNameKey = "shell.demo.visitor-name";

/// The web gateway's account: its password stays as it is, and the rule lists it.
Parameter WebGatewayAccount = "CSPSystem";

/// The routine that holds the password rule, in %SYS.
Parameter RuleRoutine = "OcuDocket.PasswordRule";

/// The reference the instance's security settings name for the rule.
Parameter RuleCall = "Check^OcuDocket.PasswordRule";

/// What the rule answers for a password change it refuses.
Parameter RuleRefusal = "The password of this account cannot be changed.";

/// The advice added to the stop message when an account named demo exists that is not OcuDocket's.
Parameter ConflictAdvice = "Remove or rename that account, and install again.";

/// The wrong-password limit while the demo setting is on: 0 is no limit.
Parameter LoginLimit = 0;

/// The text of the routine, a line each. {refusal} is replaced by the refusal text.
XData Rule [ MimeType = text/plain ]
{
#include %occInclude
Check(Username,Password) PUBLIC
 If $Data(^OcuDocket.PasswordRule("refuse",Username)) Quit $$$ERROR($$$GeneralError,"{refusal}")
 Quit $$$OK
}

/// Clears the instance's password rule when it names this rule. wasOn says whether it did.
ClassMethod LiftRule(Output wasOn As %Boolean) As %Status
{
    Set wasOn = 0
    Quit ..LiftRuleIn(..#RuleCall, .wasOn)
}

/// The security calls of LiftRule, in %SYS.
ClassMethod LiftRuleIn(call As %String, Output wasOn As %Boolean) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set wasOn = 0
    Set sc = ##class(Security.System).Get(, .properties)
    If $$$ISERR(sc) Quit sc
    If $Get(properties("PasswordValidationRoutine")) '= call Quit $$$OK
    Set wasOn = 1
    Kill properties
    Set properties("PasswordValidationRoutine") = ""
    Quit ##class(Security.System).Modify(, .properties)
}

/// The shared account: made, or changed when it holds only OcuDocket_User, with a new password and the full name of the
/// catalog. The name and the password are returned for sign-in.json, and never kept anywhere else.
ClassMethod EnsureShared(Output name As %String, Output password As %String) As %Status
{
    Set name = ..#Name
    Set password = ##class(OcuDocket.Ops.ServiceAccount).NewPassword()
    Set fullName = ##class(OcuDocket.Text.Renderer).Render(..#FullNameKey)
    Set role = $Parameter("OcuDocket.Ops.Installer", "UserRole")
    Quit ##class(OcuDocket.Ops.Installer).EnsureAccount(name, password, role, fullName, role, ..#ConflictAdvice)
}

/// Every covered account is given a new random password that nothing keeps (the platform keeps the stored password of _Ensemble
/// and irisowner), the wrong-password limit becomes LoginLimit, and the password rule is set last. The BI reader's account is
/// OcuDocket's own and keeps the password the install gave it, which Superset connects with.
ClassMethod Secure() As %Status
{
    Set sc = ..Accounts(.accounts)
    If $$$ISOK(sc) {
        Do ..Covered(accounts, "", .randomize, .listed)
        Set pointer = 0
        While $$$ISOK(sc) && $ListNext(randomize, pointer, account) {
            Set sc = ..ChangePassword(account, ##class(OcuDocket.Ops.ServiceAccount).NewPassword())
        }
    }
    If $$$ISOK(sc) Set sc = ..SetLimit(..#LoginLimit)
    If $$$ISOK(sc) Set sc = ..SetRule(listed)
    Quit sc
}

/// The accounts the rule lists now, as Secure would list them, as a list of names.
ClassMethod Listed() As %List
{
    Set listed = ""
    If $$$ISOK(..Accounts(.accounts)) Do ..Covered(accounts, "", .randomize, .listed)
    Quit listed
}

/// Which of the accounts are covered. The accounts are a list of names. local is the name of an account to leave out, or empty
/// for none, which is what Secure and Listed pass. randomize is every account but the web gateway's, the shared account, the
/// service account, the BI reader's account and the one named by local; listed is randomize, the web gateway's account and the
/// shared account. The service account and the BI reader's account are in neither list. Both lists are in the order of the
/// accounts, with the names as they are. Names are compared without regard to case. It touches no instance.
ClassMethod Covered(accounts As %List, local As %String, Output randomize As %List, Output listed As %List)
{
    Set randomize = "", listed = ""
    Set pointer = 0
    While $ListNext(accounts, pointer, account) {
        Set lower = $ZConvert(account, "L")
        If lower = $ZConvert(..#Name, "L") Set listed = listed _ $ListBuild(account) Continue
        If lower = $ZConvert(..#WebGatewayAccount, "L") Set listed = listed _ $ListBuild(account) Continue
        If lower = $ZConvert($Parameter("OcuDocket.Ops.ServiceAccount", "Name"), "L") Continue
        If lower = $ZConvert($Parameter("OcuDocket.Ops.BiReaderRole", "AccountName"), "L") Continue
        If (local '= "") && (lower = $ZConvert(local, "L")) Continue
        Set randomize = randomize _ $ListBuild(account)
        Set listed = listed _ $ListBuild(account)
    }
}

/// The names of every account of the instance, as a list.
ClassMethod Accounts(Output accounts As %List) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set accounts = ""
    Set result = ##class(%ResultSet).%New("Security.Users:List")
    Set sc = result.Execute("*")
    While $$$ISOK(sc) && result.Next() {
        Set accounts = accounts _ $ListBuild(result.Get("Name"))
    }
    Do result.Close()
    Kill result
    Quit sc
}

/// A new password for one account; nothing else of it changes.
ClassMethod ChangePassword(name As %String, password As %String) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("Password") = password
    Quit ##class(Security.Users).Modify(name, .properties)
}

/// The wrong-password limit of the instance.
ClassMethod SetLimit(limit As %Integer) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("InvalidLoginLimit") = limit
    Quit ##class(Security.System).Modify(, .properties)
}

/// Writes and compiles the rule's routine in %SYS, writes its list of refused names (the given list of names, in lower case) and
/// sets the instance's password rule to it, in that order.
ClassMethod SetRule(names As %List) As %Status
{
    Set sc = $$$OK
    Try {
        Set lines = ""
        Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Rule").Data
        While 'stream.AtEnd {
            Set lines = lines _ $ListBuild($Replace(stream.ReadLine(), "{refusal}", ..#RuleRefusal))
        }
        Set refused = ""
        Set pointer = 0
        While $ListNext(names, pointer, name) {
            Set refused = refused _ $ListBuild($ZConvert(name, "L"))
        }
        Set sc = ..WriteRule(..#RuleRoutine, lines, refused, ..#RuleCall)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The security calls of SetRule, in %SYS.
ClassMethod WriteRule(routine As %String, lines As %List, refused As %List, call As %String) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set sc = $$$OK
    Try {
        Set file = routine _ ".MAC"
        $$$ThrowOnError(##class(%Routine).Delete(file))
        Set object = ##class(%Routine).%New(file)
        Set pointer = 0
        While $ListNext(lines, pointer, line) {
            $$$ThrowOnError(object.WriteLine(line))
        }
        $$$ThrowOnError(object.Save())
        $$$ThrowOnError(object.Compile("/nodisplay"))
        Kill ^OcuDocket.PasswordRule
        Set pointer = 0
        While $ListNext(refused, pointer, name) {
            Set ^OcuDocket.PasswordRule("refuse", name) = ""
        }
        Set properties("PasswordValidationRoutine") = call
        $$$ThrowOnError(##class(Security.System).Modify(, .properties))
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Removes the shared account when it holds exactly OcuDocket_User, and the full name recorded for it. Nothing else.
ClassMethod Remove()
{
    Try {
        Set role = $Parameter("OcuDocket.Ops.Installer", "UserRole")
        Set held = ##class(OcuDocket.Ops.ServiceAccount).RolesHeld(..#Name)
        If (held '= "") && ##class(OcuDocket.Ops.Installer).HoldsOnly(held, role) Do ##class(OcuDocket.Ops.ServiceAccount).DeleteAccount(..#Name)
    } Catch {
    }
    Do ##class(OcuDocket.Core.Config).RecordFullName(..#Name, "")
}

}
