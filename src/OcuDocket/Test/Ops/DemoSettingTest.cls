/// Pins what OcuDocket.Ops.DemoSetting decides without touching an instance: which accounts are covered, the shared account's
/// full name, the text of the rule's routine, and the order of Secure's steps. It calls no security method, so it is safe
/// anywhere; the steps themselves run only in the install tier's demo run, on a stack of its own.
Class OcuDocket.Test.Ops.DemoSettingTest Extends %UnitTest.TestCase
{

/// The accounts a clean container of the image holds.
ClassMethod Image() As %List
{
    Quit $ListBuild("Admin", "CSPSystem", "IAM", "SuperUser", "UnknownUser", "_Ensemble", "_PUBLIC", "_SYSTEM", "irisowner")
}

/// The source text of a method of DemoSetting.
ClassMethod Source(method As %String) As %String
{
    Set text = ""
    Set stream = ##class(%Dictionary.MethodDefinition).%OpenId("OcuDocket.Ops.DemoSetting||" _ method).Implementation
    While 'stream.AtEnd { Set text = text _ stream.ReadLine() _ $Char(10) }
    Quit text
}

/// The text of the rule's routine.
ClassMethod RuleText() As %String
{
    Set text = ""
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId("OcuDocket.Ops.DemoSetting||Rule").Data
    While 'stream.AtEnd { Set text = text _ stream.ReadLine() _ $Char(10) }
    Quit text
}

Method TestCoveredOnTheImagesAccounts()
{
    Set accounts = ..Image() _ $ListBuild("demo", "ocudocket_service", "ocudocket_bi", "sam")
    Do ##class(OcuDocket.Ops.DemoSetting).Covered(accounts, "sam", .randomize, .listed)
    Do $$$AssertEquals($ListToString(randomize), "Admin,IAM,SuperUser,UnknownUser,_Ensemble,_PUBLIC,_SYSTEM,irisowner", "every account but the web gateway's, the shared account, the service account, the BI reader's account and the local account gets a new password")
    Do $$$AssertEquals($ListLength(randomize), 8, "eight of the image's nine")
    Do $$$AssertEquals($ListToString(listed), "Admin,CSPSystem,IAM,SuperUser,UnknownUser,_Ensemble,_PUBLIC,_SYSTEM,irisowner,demo", "the rule lists those, the web gateway's account and the shared account")
}

Method TestCoveredLeavesNoAccountOutAndNeverTheServiceAccount()
{
    Do ##class(OcuDocket.Ops.DemoSetting).Covered(..Image(), "sam", .randomize, .listed)
    Do $$$AssertEquals($ListLength(listed), 9, "with only the image's accounts the rule lists all nine")
    Do $$$AssertEquals($ListFind(randomize, "CSPSystem"), 0, "the web gateway's account keeps its password")
    Do $$$AssertTrue($ListFind(listed, "CSPSystem") > 0, "and is listed")
    Do ##class(OcuDocket.Ops.DemoSetting).Covered($ListBuild("A", "ocudocket_service", "OCUDOCKET_SERVICE", "demo", "DEMO", "cspsystem", "Pat", "PAT"), "pat", .randomize, .listed)
    Do $$$AssertEquals($ListToString(randomize), "A", "names are compared without regard to case: the service, shared, web gateway and local accounts are left out")
    Do $$$AssertEquals($ListToString(listed), "A,demo,DEMO,cspsystem", "the rule lists the covered account, the shared account and the web gateway's account")
    Do ##class(OcuDocket.Ops.DemoSetting).Covered($ListBuild("A", "ocudocket_bi", "OCUDOCKET_BI", "Ocudocket_Bi", "B"), "", .randomize, .listed)
    Do $$$AssertEquals($ListToString(randomize), "A,B", "the BI reader's account is left out of the new passwords, in any letter case")
    Do $$$AssertEquals($ListToString(listed), "A,B", "and out of the rule's list")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.BiReaderRole", "AccountName"), "ocudocket_bi", "it is the account that the BI role's install makes")
    Do ##class(OcuDocket.Ops.DemoSetting).Covered("", "sam", .randomize, .listed)
    Do $$$AssertEquals($ListLength(randomize) + $ListLength(listed), 0, "no accounts, nothing covered")
}

Method TestTheSharedAccountIsNotOneOfTheImagesAccounts()
{
    Do $$$AssertEquals($ListFind(..Image(), $Parameter("OcuDocket.Ops.DemoSetting", "Name")), 0, "the shared account's name is not an account of the image")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.DemoSetting", "Name"), "demo", "it is demo")
    Do $$$AssertTrue($ListFind(..Image(), $Parameter("OcuDocket.Ops.DemoSetting", "WebGatewayAccount")) > 0, "the web gateway's account is one of the image's")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.DemoSetting", "LoginLimit"), 0, "the wrong-password limit is 0")
}

Method TestTheFullNameIsTheCatalogsDemoVisitor()
{
    Set key = $Parameter("OcuDocket.Ops.DemoSetting", "FullNameKey")
    Do $$$AssertEquals(key, "shell.demo.visitor-name", "the key is the screen's")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render(key), "Demo visitor", "the full name is Demo visitor")
}

Method TestTheRuleCallNamesTheRoutine()
{
    Set routine = $Parameter("OcuDocket.Ops.DemoSetting", "RuleRoutine")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.DemoSetting", "RuleCall"), "Check^" _ routine, "the call is the Check label of the routine")
}

Method TestTheRoutineChecksTheListOfRefusedNames()
{
    Set text = ..RuleText()
    Do $$$AssertTrue($Find(text, $Char(10) _ "Check(Username,Password)") > 0, "the routine has the Check label with the two arguments")
    Do $$$AssertTrue($Find(text, "^OcuDocket.PasswordRule(""refuse"",Username)") > 0, "it looks the user name up in the list of refused names")
    Do $$$AssertTrue($Find(text, "Quit $$$ERROR(") > 0, "it refuses a listed name")
    Do $$$AssertTrue($Find(text, "Quit $$$OK") > $Find(text, "Quit $$$ERROR("), "and accepts any other")
    Do $$$AssertTrue($Find(text, "{refusal}") > 0, "the refusal text is put in from the parameter")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.DemoSetting", "RuleRefusal"), "The password of this account cannot be changed.", "the refusal text")
}

/// Secure changes the passwords, then the limit, and sets the rule last.
Method TestSecureSetsTheRuleLast()
{
    Set text = ..Source("Secure")
    Set passwords = $Find(text, "..ChangePassword(")
    Set limit = $Find(text, "..SetLimit(")
    Set rule = $Find(text, "..SetRule(listed)")
    Do $$$AssertTrue(passwords > 0, "Secure changes the passwords")
    Do $$$AssertTrue(limit > passwords, "then sets the wrong-password limit")
    Do $$$AssertTrue(rule > limit, "and sets the password rule last")
    Do $$$AssertEquals($Find($Extract(text, rule, *), "..Change"), 0, "no password change follows the rule")
    Do $$$AssertTrue($Find(text, "ServiceAccount).NewPassword()") > 0, "each password is a new one from the service account's generator")
}

/// Secure and Listed leave no local account out: an account of the local name, such as a shipped account that OCUDOCKET_USER names or
/// one a local install left, gets a random password and is listed.
Method TestSecureAndListedLeaveNoLocalAccountOut()
{
    For method = "Secure", "Listed" {
        Set text = ..Source(method)
        Do $$$AssertTrue($Find(text, "..Covered(accounts, """", .randomize, .listed)") > 0, method _ " passes an empty local name")
        Do $$$AssertEquals($Find(text, "Config).UserName()"), 0, method _ " does not read the local account's name")
    }
    Do ##class(OcuDocket.Ops.DemoSetting).Covered(..Image() _ $ListBuild("demo", "ocudocket_service", "sam"), "", .randomize, .listed)
    Do $$$AssertEquals($ListToString(randomize), "Admin,IAM,SuperUser,UnknownUser,_Ensemble,_PUBLIC,_SYSTEM,irisowner,sam", "an account of the local name is given a new password")
    Do $$$AssertTrue($ListFind(listed, "sam") > 0, "and is listed")
    Do $$$AssertTrue($ListFind(listed, "Admin") > 0, "and every shipped account, Admin among them, is listed")
    Do ##class(OcuDocket.Ops.DemoSetting).Covered(..Image() _ $ListBuild("ocudocket_bi"), "", .randomize, .listed)
    Do $$$AssertEquals($ListFind(randomize, "ocudocket_bi") _ "," _ $ListFind(listed, "ocudocket_bi"), "0,0", "Secure's own call leaves the BI reader's account out of both lists")
}

/// The shared account holds the user role and nothing else: the role is both what it gets and what it may already hold.
Method TestTheSharedAccountHoldsOnlyTheUserRole()
{
    Set text = ..Source("EnsureShared")
    Do $$$AssertTrue($Find(text, "EnsureAccount(name, password, role, fullName, role, ..#ConflictAdvice)") > 0, "the roles it gets and the roles it may already hold are the user role")
    Do $$$AssertTrue($Find(text, "Parameter(""OcuDocket.Ops.Installer"", ""UserRole"")") > 0, "the user role is the installer's")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.DemoSetting", "ConflictAdvice"), "Remove or rename that account, and install again.", "the advice of the stop message")
}

}
