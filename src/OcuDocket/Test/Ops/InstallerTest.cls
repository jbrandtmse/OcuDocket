/// Pins the names that OcuDocket.Ops.Installer shares with module.xml, the README and the role declarations, the order of
/// Install()'s steps (the record of the as-of date, dataset and steps, the dataset gate, under the demo setting the lift of the
/// password rule and the shared account, the read of the sign-in file, the removal of stale files, the sign-in file, the plug-in
/// scan, the gate of the reference figures, the local account when the demo setting is off, IRIS BI, the declarations, the External Language Server step, the dataset load, the comparison
/// of the reference figures, under the demo setting the securing of the other accounts, the record of the end), that the record
/// of the end is the last step, that the service account keeps a working password on a repeat and gives its third role
/// back even when a declaration fails, the texts and the pure parts of the two figure steps, that a copy's stale files are pruned
/// and nothing else, what WriteSignIn writes, and how Remains lists the loaded custom objects. It runs no installer step against
/// the instance: those create roles and accounts, and run only in the install tier's throwaway instance. Prune and WriteSignIn work
/// on folders this test makes under the temporary folder; Remains reads two probe custom-object declarations that the test
/// compiles, never applies, and removes.
/// The figure steps are in OcuDocket.Ops.Figures and the step after the install is OcuDocket.Ops.AfterInstall.Run: this test reads their
/// source and their texts there.
Class OcuDocket.Test.Ops.InstallerTest Extends %UnitTest.TestCase
{

/// The source text of a method of the installer, or of another class when the class is named.
ClassMethod Source(method As %String, class As %String = "OcuDocket.Ops.Installer") As %String
{
    Set text = ""
    Set stream = ##class(%Dictionary.MethodDefinition).%OpenId(class _ "||" _ method).Implementation
    While 'stream.AtEnd { Set text = text _ stream.ReadLine() _ $Char(10) }
    Quit text
}

Method TestSharedNames()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Installer", "ApiResource"), "OcuDocket_Api", "the API's resource")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Installer", "UserRole"), "OcuDocket_User", "the role of every account that may use the API")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Installer", "AppRole"), "OcuDocket_App", "the application role")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Installer", "ScreenRole"), "OcuDocket_Screen", "the role of the anonymous screen application")
}

Method TestTheRoleDeclarationsNameWhatTheInstallerShares()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.UserRole", "RoleName"), $Parameter("OcuDocket.Ops.Installer", "UserRole"), "the user role declaration names the installer's user role")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.UserRole", "ResourceName"), $Parameter("OcuDocket.Ops.Installer", "ApiResource"), "and creates the API's resource")
    Do $$$AssertTrue(("," _ $Parameter("OcuDocket.Ops.UserRole", "Resources") _ ",") [ ("," _ $Parameter("OcuDocket.Ops.Installer", "ApiResource") _ ":U,"), "the user role holds that resource")
    Do $$$AssertTrue(("," _ $Parameter("OcuDocket.Ops.UserRole", "Resources") _ ",") [ ",%Ens_Portal:U,", "and the portal resource, which the dashboards' pages need")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.AppRole", "RoleName"), $Parameter("OcuDocket.Ops.Installer", "AppRole"), "the app role declaration names the installer's app role")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.AppRole", "Resources"), "%DB_SC:RW", "and holds the read and the write of the SC database: the API writes press records and sends commands")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.ScreenRole", "RoleName"), $Parameter("OcuDocket.Ops.Installer", "ScreenRole"), "the screen role declaration names the installer's screen role")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.ScreenRole", "Resources"), "%DB_SC:R", "and holds the read of the SC database, nothing that writes")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.ScreenRole", "Rank"), 1, "it is a role declaration, so it runs first")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.UserRole", "Resources"), "OcuDocket_Api:U,%Ens_Portal:U", "the user role holds exactly the API's resource and the portal's")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.UserRole", "Rank"), 1, "role declarations run first")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.UserRole", "Step") _ $Parameter("OcuDocket.Ops.AppRole", "Step") _ $Parameter("OcuDocket.Ops.ScreenRole", "Step"), "000", "all three are step 0")
    Set roles = $Find(..Source("Roles"), "OcuDocket.Core.Declaration).Run(1, 1)")
    Do $$$AssertTrue(roles > 0, "Roles() runs the role declarations, and only them")
}

/// Install() ends with RecordInstallEnded(): the source says so, so no step can be added after it unnoticed. The record comes
/// before the dataset gate, so the gate reads what this run configures. Under the demo setting the rule is lifted and the shared
/// account exists before the stale files are removed, the sign-in file is read before that removal and follows it directly, the
/// failure path puts the file back only for a repeat inside a transaction, and the other accounts are secured after the dataset
/// load.
Method TestInstallRecordsItsEndLast()
{
    Set text = ..Source("Install")
    Set check = $Find(text, "OcuDocket.Product.Dataset).Decide(")
    Set record = $Find(text, "Config).Record()")
    Set started = $Find(text, "Config).RecordInstallStarted()")
    Set snapshot = $Find(text, "..ReadSignIn(")
    Set lift = $Find(text, "DemoSetting).LiftRule(")
    Set shared = $Find(text, "DemoSetting).EnsureShared(")
    Set stale = $Find(text, "..RemoveStale()")
    Set scan = $Find(text, "..CheckPlugins()")
    Set figures = $Find(text, "##class(OcuDocket.Ops.Figures).CheckFigures(held)")
    Set held = $Find(text, "..Held(earlier, .counts)")
    Set user = $Find(text, "'demo Set sc = ..EnsureUser(")
    Set analytics = $Find(text, "..EnableAnalytics()")
    Set declarations = $Find(text, "..RunDeclarations()")
    Set load = $Find(text, "OcuDocket.Product.Dataset).Load(")
    Set ready = $Find(text, "LanguageServer).Ready(plan, .mark, .line)")
    Set named = $Find(text, "LanguageServer).Named(sc, mark)")
    Set compare = $Find(text, "##class(OcuDocket.Ops.Figures).CompareFigures()")
    Set secure = $Find(text, "DemoSetting).Secure()")
    Set schedule = $Find(text, "..ScheduleAfterInstall()")
    Set signin = $Find(text, "..WriteSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ ""web/"", name, password)")
    Set ended = $Find(text, "Config).RecordInstallEnded()")
    Do $$$AssertEquals($Find(text, "RecordPythonStamp"), 0, "Install() records no Python stamp: the bridge reads the package files at each call")
    Do $$$AssertTrue(started > 0, "Install() records the instant it started")
    Set head = $Extract(text, $Find(text, "Try {"), started)
    Do $$$AssertEquals($Length(head, "##class("), 2, "and it is the first step of the install (the first call in its Try block), so the wait judges only the rows written since")
    Do $$$AssertEquals($Find(head, ".."), 0, "with no call of the class before it")
    Do $$$AssertTrue(record > started, "Install() records the instant it started before the as-of date, dataset and steps")
    Do $$$AssertTrue(record > 0, "Install() records the as-of date, dataset and steps")
    Do $$$AssertTrue(check > record, "Install() gates the dataset after the record, by reading only, so the gate reads the dataset this run configures")
    Do $$$AssertTrue(lift > check, "Install() lifts the password rule after the gate and the record, which holds the demo setting")
    Do $$$AssertTrue(shared > lift, "Install() makes the shared account after the lift")
    Do $$$AssertTrue(snapshot > check, "Install() reads sign-in.json after the gate")
    Do $$$AssertTrue(snapshot > shared, "Install() reads sign-in.json after the shared account is made")
    Do $$$AssertTrue(stale > snapshot, "Install() removes stale copied files after it has read sign-in.json, which the removal takes away")
    Do $$$AssertTrue(signin > stale, "Install() writes sign-in.json into the served folder right after the removal, which takes it away")
    Set between = $Extract(text, stale, $Find(text, "..WriteSignIn(") - 15)
    Do $$$AssertEquals($Find(between, "##class("), 0, "no other step stands between the removal and the sign-in file")
    Do $$$AssertEquals($Find(between, ".."), 0, "no call at all stands between them")
    Do $$$AssertTrue(scan > signin, "Install() scans the plug-ins after the sign-in file, so a refused re-run leaves the file in place")
    Do $$$AssertTrue(held > check, "Install() decides what the instance held from the counts of the dataset gate")
    Do $$$AssertTrue(figures > scan, "Install() gates the reference figures right after the plug-in scan, before the dataset is loaded")
    Do $$$AssertTrue(figures > held, "Install() decides what the instance held before the figure gate reads it")
    Set between = $Extract(text, scan, figures - $Length("##class(OcuDocket.Ops.Figures).CheckFigures(held)") - 1)
    Do $$$AssertEquals($Find(between, "##class("), 0, "no other step stands between the plug-in scan and the figure gate")
    Do $$$AssertEquals($Find(between, ".."), 0, "no call at all stands between them")
    Do $$$AssertTrue(user > figures, "Install() makes the local account after the three gates, and only when the demo setting is off")
    Do $$$AssertTrue(analytics > user, "Install() turns IRIS BI on after the account")
    Do $$$AssertTrue(declarations > analytics, "Install() runs the declarations after the account and IRIS BI")
    Do $$$AssertTrue(load > declarations, "Install() loads and checks the dataset after the declarations")
    Do $$$AssertTrue(ready > declarations, "Install() makes sure the External Language Server answers after the declarations")
    Do $$$AssertTrue(load > ready, "the server answers before the load")
    Do $$$AssertTrue(named > load, "Install() names the files with SQLCODE -219 right after the load")
    Do $$$AssertTrue($Find(text, "Set sc = ##class(OcuDocket.Ops.LanguageServer).Named(sc, mark)") > 0, "the named status replaces the load's status")
    Do $$$AssertTrue($Find(text, "Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)") > 0, "the probe's status is the install's status")
    Do $$$AssertTrue($Find(text, "&& (line '= """") Write !, line") > 0, "the step line is written when the server answered")
    Set write = $Find(text, "Write !, line")
    Do $$$AssertTrue((write > ready) && (write < load), "the step line is written after the probe and before the load, so it comes before the first CHECK line")
    Do $$$AssertEquals($Find(text, "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.LanguageServer).Named("), 0, "the naming runs whatever the load's status, so a failed load is named")
    Do $$$AssertTrue(compare > named, "and compares the reference figures after that")
    Do $$$AssertTrue(compare > load, "Install() compares the reference figures after the dataset load")
    Do $$$AssertTrue(secure > compare, "Install() secures the other accounts after the comparison, before the capture")
    Do $$$AssertTrue(schedule > secure, "Install() schedules the step after the install after the securing")
    Do $$$AssertTrue(ended > schedule, "Install() records the end of the install just after it schedules the step after the install")
    Do $$$AssertTrue($Find(text, "Set sc = ##class(OcuDocket.Core.Config).Record()") < $Find(text, "If $$$ISOK(sc)"), "the record is the first step, and no step runs before it")
    Do $$$AssertTrue($Find(text, "Set inTransaction = ($TLevel > 0)") > 0, "whether the caller is in a transaction is read")
    Do $$$AssertTrue($Find(text, "Set inTransaction = ($TLevel > 0)") < $Find(text, "Try {"), "whether the caller is in a transaction is read at entry, before any step")
    For step = "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Dataset).Decide(", "If $$$ISOK(sc) Set held = ..Held(earlier, .counts)", "If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).LiftRule(.lifted)", "If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).EnsureShared(.name, .password)", "If $$$ISOK(sc) Set hadFile = ..ReadSignIn(", "If $$$ISOK(sc) Set sc = ..RemoveStale()", "If $$$ISOK(sc) Set sc = ..WriteSignIn(", "If $$$ISOK(sc) Set sc = ..CheckPlugins()", "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Figures).CheckFigures(held)", "If $$$ISOK(sc) && 'demo Set sc = ..EnsureUser(", "If $$$ISOK(sc) Set sc = ..EnableAnalytics()", "If $$$ISOK(sc) Set sc = ..RunDeclarations()", "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)", "If $$$ISOK(sc) && (line '= """") Write !, line", "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Dataset).Load(", "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Figures).CompareFigures()", "If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).Secure()", "If $$$ISOK(sc) Set sc = ..ScheduleAfterInstall()", "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Core.Config).RecordInstallEnded()" {
        Do $$$AssertTrue($Find(text, step) > 0, "runs only after every step before it succeeded: " _ step)
    }
    Set tail = $Extract(text, ended, *)
    Set remains = $Find(tail, "If $$$ISERR(sc) && declared && 'earlier Set sc = ..WithRemains(sc)")
    Do $$$AssertTrue(remains > 0, "a first install that failed once the declarations began gets the remains sentence")
    Do $$$AssertTrue(remains < $Find(tail, "##class(OcuDocket.Ops.ServiceAccount).Remove()"), "before the clean-up removes the service account the sentence is about")
    Set flag = $Find(text, "If $$$ISOK(sc) Set declared = 1")
    Do $$$AssertTrue(flag > 0, "the flag is set when the declaration step is reached")
    Do $$$AssertTrue(flag < $Find(text, "If $$$ISOK(sc) Set sc = ..RunDeclarations()"), "before the declaration step runs")
    Do $$$AssertTrue(flag > analytics, "and after the gates, the local account and IRIS BI, so a refusal before the declarations never sets it")
    Set tail = $Replace(tail, "If $$$ISERR(sc) && declared && 'earlier Set sc = ..WithRemains(sc)", "")
    Do $$$AssertTrue($Find(tail, "'earlier {") > 0, "an error with no earlier install ended cleans up")
    Do $$$AssertTrue($Find(tail, "##class(OcuDocket.Ops.ServiceAccount).Remove()") > 0, "and removes the service account")
    Do $$$AssertTrue($Find(tail, "##class(OcuDocket.Ops.DemoSetting).Remove()") > $Find(tail, "ServiceAccount).Remove()"), "and then the shared account")
    Do $$$AssertTrue($Find(tail, "##class(OcuDocket.Ops.DemoSetting).LiftRule(.cleared)") > $Find(tail, "##class(OcuDocket.Ops.DemoSetting).Remove()"), "and clears the password rule, so a first install that fails leaves no rule")
    Do $$$AssertTrue($Find(tail, "##class(OcuDocket.Ops.DemoSetting).LiftRule(.cleared)") < $Find(tail, "..RemoveCopies()"), "inside the cleanup of a first install")
    Do $$$AssertTrue($Find(tail, "&& lifted && earlier {") > $Find(tail, "..RemoveCopies()"), "an error after a lift that found the rule on sets the rule again, after the removals, only when an earlier install ended")
    Do $$$AssertTrue($Find(tail, "DemoSetting).SetRule(") > $Find(tail, "&& lifted && earlier {"), "by SetRule")
    Set restore = $Find(tail, "If $$$ISERR(sc) && earlier && inTransaction && hadFile {")
    Do $$$AssertTrue(restore > $Find(tail, "DemoSetting).SetRule("), "only on an error, a repeat puts sign-in.json back, after the rule's return")
    Do $$$AssertTrue($Find(tail, "..PutSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ ""web/"", saved)") > restore, "with the bytes that were read, by the helper that WriteSignIn writes with")
    Do $$$AssertEquals($Find($Extract(tail, 1, restore), "..PutSignIn("), 0, "and only under the repeat, the transaction and a file that was read")
    Set tail = $Replace($Replace($Replace($Replace($Replace(tail, "##class(OcuDocket.Ops.ServiceAccount).Remove()", ""), "##class(OcuDocket.Ops.DemoSetting).Remove()", ""), "##class(OcuDocket.Ops.DemoSetting).LiftRule(.cleared)", ""), "..RemoveCopies()", ""), "##class(OcuDocket.Ops.DemoSetting).SetRule(##class(OcuDocket.Ops.DemoSetting).Listed())", "")
    Set tail = $Replace(tail, "..PutSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ ""web/"", saved)", "")
    Do $$$AssertEquals($Find(tail, "##class("), 0, "no installer step follows the record of the end, but the removal of the accounts and the rule's clearing or return")
    Do $$$AssertEquals($Find(tail, ".."), 0, "and the removal of the copies and the return of the sign-in file")
    Do $$$AssertTrue($Find(..Source("Install"), "ServiceAccount).Remove()") < $Find(..Source("Install"), "..RemoveCopies()"), "the account goes before the copies")
}

/// Held is true only when no earlier install has ended and some table of the manifest has a row: the counts decide, not the
/// plan's name.
Method TestHeldIsTrueOnlyForAFirstInstallThatHoldsData()
{
    Kill none
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(0, .none), 0, "a first install with no counts held nothing")
    Kill zeros
    Set zeros("SC_Data.A") = 0, zeros("SC_Data.B") = 0, zeros("SC_Data.BOM") = 0
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(0, .zeros), 0, "a first install whose tables are all empty held nothing")
    Kill one
    Set one("SC_Data.A") = 0, one("SC_Data.B") = 3, one("SC_Data.BOM") = 0
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(0, .one), 1, "a first install with one table above zero held data")
    Kill last
    Set last("SC_Data.A") = 0, last("SC_Data.BOM") = 1
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(0, .last), 1, "a count above zero in the last table counts too")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(1, .one), 0, "an earlier install ended: nothing is held, whatever the counts")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Installer).Held(1, .zeros), 0, "an earlier install ended and every table is empty: nothing is held")
}

/// Every variant of the figure stop starts with the shared sentence and ends with the sentence about a clean instance.
Method TestFigureStopStartsAndEndsTheSameInEveryVariant()
{
    Set first = "OcuDocket was not installed: the reference figures do not match this instance. "
    Set last = " Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3."
    Set dataset = "supplied", asOf = "2026-12-11"
    Set variants(1) = $Replace($Replace($Replace($Replace($Parameter("OcuDocket.Ops.Figures", "DifferDetail"), "{figure}", "zz/a"), "{worked}", "21"), "{file}", "expected/f.json"), "{expected}", "22")
    Set variants(2) = $Replace($Replace($Replace($Parameter("OcuDocket.Ops.Figures", "NotWorkedDetail"), "{figure}", "zz/a"), "{file}", "expected/f.json"), "{expected}", "22")
    Set variants(3) = $Replace($Replace($Parameter("OcuDocket.Ops.Figures", "NoFiguresDetail"), "{dataset}", dataset), "{asOf}", asOf)
    For i = 1:1:3 {
        Set text = $SYSTEM.Status.GetOneStatusText(##class(OcuDocket.Ops.Figures).FigureStop(variants(i)))
        Do $$$AssertEquals($Extract(text, 1, $Length(first)), first, "variant " _ i _ " starts with the shared sentence")
        Set from = $Length(text) - $Length(last) + 1
        Do $$$AssertEquals($Extract(text, from, $Length(text)), last, "variant " _ i _ " ends with the clean-instance sentence")
        Do $$$AssertTrue($Find(text, variants(i)) > 0, "variant " _ i _ " holds its detail")
        Do $$$AssertEquals($Find(text, "{"), 0, "variant " _ i _ " has no slot left")
    }
    Do $$$AssertEquals(variants(1), "The first figure that differs is zz/a: the install works out 21, and expected/f.json says 22.", "the detail of a figure that differs")
    Do $$$AssertEquals(variants(2), "The first figure that differs is zz/a: the install does not work it out, and expected/f.json says 22.", "the detail of a figure that is not worked out")
    Do $$$AssertEquals(variants(3), "The instance held data before the install, and there are no reference figures for the dataset supplied on 2026-12-11 to compare it with.", "the detail of held data with nothing to compare")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Figures", "FigureLine"), "CHECK {figure} is {value}, as {file} says", "the line of a figure that matches starts with CHECK")
}

/// The gate runs before the dataset is loaded and the comparison after the load; the gate stops only a held instance. A bridge
/// error stops both with the installer's plug-in stop, except the bridge's restart refusal, which passes alone (Bridge.Stale).
Method TestTheFigureStepsStopWhatTheyShould()
{
    Set gate = ..Source("CheckFigures", "OcuDocket.Ops.Figures")
    Do $$$AssertTrue($Find(gate, "ocudocket_io.expected:owners") > 0, "the gate takes the owners from the plug-ins and the steps that are on through the bridge")
    Do $$$AssertTrue($Find(gate, "StepList()") > 0, "the steps it gives are the steps that are on")
    Do $$$AssertTrue($Find(gate, "ocudocket_io.expected:read") > $Find(gate, "expected:owners"), "then reads the files of those owners through the bridge")
    Do $$$AssertTrue($Find(gate, "held && (found.%Size() = 0)") > $Find(gate, "expected:read"), "and stops a held instance that has no figure")
    Do $$$AssertEquals($Find(gate, "ocudocket_io.expected:compare"), 0, "without working out a figure")
    Do $$$AssertNotEquals($Parameter("OcuDocket.Ops.Installer", "PluginMessage"), "", "the plug-in stop of both figure steps is a parameter the installer declares")
    Do $$$AssertTrue($Find(gate, "Parameter(""OcuDocket.Ops.Installer"", ""PluginMessage"")") > 0, "the gate's plug-in stop is the installer's")
    Set compare = ..Source("CompareFigures", "OcuDocket.Ops.Figures")
    Do $$$AssertTrue($Find(compare, "Parameter(""OcuDocket.Ops.Installer"", ""PluginMessage"")") > 0, "and so is the comparison's")
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale($$$ERROR($$$GeneralError, ##class(OcuDocket.Rules.Bridge).#RestartMessage)), "the bridge's restart refusal passes the plug-in stop by (Bridge.Stale)")
    Do $$$AssertNotTrue(##class(OcuDocket.Rules.Bridge).Stale($$$ERROR($$$GeneralError, "ocudocket.plugins:scan failed: ValueError: zz")), "any other bridge error keeps the plug-in stop")
    Do $$$AssertNotTrue(##class(OcuDocket.Rules.Bridge).Stale($$$OK), "and success is no refusal")
    Do $$$AssertTrue($Find(compare, "Context).Load(") > 0, "the comparison loads the context")
    Do $$$AssertTrue($Find(compare, "SettingDeclaration).Defaults()") > $Find(compare, "Context).Load("), "it works the figures with the declared default settings, set after the load")
    Do $$$AssertTrue($Find(compare, "ocudocket_io.expected:compare_steps") > $Find(compare, "SettingDeclaration).Defaults()"), "then compares through the bridge, the engine owner of each step that is on included")
    Do $$$AssertTrue($Find(compare, "StepList()") > 0, "it hands the steps that are on to the comparison")
    Do $$$AssertTrue($Find(compare, "DifferenceDetail(") > 0, "it takes the detail of the first difference from DifferenceDetail")
    Do $$$AssertTrue($Find(compare, "Write !") > 0, "it writes a line for each figure that matches")
    Do $$$AssertTrue($Find(compare, "Write !") < $Find(compare, "FigureStop("), "and writes the lines of the matches before it stops")
}

/// The detail of the first difference names the figure, the file, the value worked out and the expected value; a figure the
/// install does not work out (worked is null, as expected.compare answers it) has its own wording.
Method TestTheDetailOfTheFirstDifferenceSaysWhatWasWorkedOut()
{
    Set differs = {}.%FromJSON("{""figure"":""zz-figures/minimum-days"",""file"":""expected/supplied/2026-12-11/zz-figures.json"",""expected"":""22"",""worked"":""21""}")
    Set text = ##class(OcuDocket.Ops.Figures).DifferenceDetail(differs)
    Do $$$AssertEquals(text, "The first figure that differs is zz-figures/minimum-days: the install works out 21, and expected/supplied/2026-12-11/zz-figures.json says 22.", "a figure that is worked out to another value")
    Set missing = {}.%FromJSON("{""figure"":""zz-figures/minimum-days"",""file"":""expected/supplied/2026-12-11/zz-figures.json"",""expected"":""22"",""worked"":null}")
    Set text = ##class(OcuDocket.Ops.Figures).DifferenceDetail(missing)
    Do $$$AssertEquals(text, "The first figure that differs is zz-figures/minimum-days: the install does not work it out, and expected/supplied/2026-12-11/zz-figures.json says 22.", "a figure that is not worked out")
}

/// The change item's start waits ChangesWait seconds, counted by the clock, not a literal, so that install.sh's ceiling can be
/// derived from it.
Method TestTheChangeItemWaitsForTheParameter()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.AfterInstall", "ChangesWait"), 60, "the start of the change item waits 60 seconds")
    Set text = ..Source("StartItem", "OcuDocket.Ops.AfterInstall")
    Do $$$AssertTrue($Find(text, ">= ..#ChangesWait Quit") > 0, "and the loop of the one helper is bounded by the parameter")
    Do $$$AssertTrue($Find(..Source("StartChanges", "OcuDocket.Ops.AfterInstall"), "..StartItem(") > 0, "which the change item's start uses")
    Do $$$AssertTrue($Find(..Source("StartKpiReader", "OcuDocket.Ops.AfterInstall"), "..StartItem(") > 0, "and so does the KPI reader's")
}

/// AfterInstall.Run refuses first, then starts the change item, the KPI reader item, the analysis item and the reconciler item,
/// updates the production, sends the install-time commands, waits for the candidates, starts the weather item, and records its
/// outcome last.
/// Installer.AfterInstall() only calls it, and Install() runs none of it itself: it only schedules it.
Method TestAfterInstallRunsItsPartsInOrder()
{
    Set text = ..Source("Run", "OcuDocket.Ops.AfterInstall")
    Set transaction = $Find(text, "$TLevel > 0")
    Set ended = $Find(text, "Config).InstallEnded()")
    Set running = $Find(text, "Production).IsRunning()")
    Set start = $Find(text, "..StartChanges(.report)")
    Set reader = $Find(text, "..StartKpiReader(.report)")
    Set analysis = $Find(text, "..StartAnalysis(.report)")
    Set reconciler = $Find(text, "..StartReconciler(.report)")
    Set update = $Find(text, "..UpdateProduction(.report)")
    Set send = $Find(text, "..SendInstallCommands(.report)")
    Set wait = $Find(text, "..WaitListed(")
    Set weather = $Find(text, "..StartWeather(.report)")
    Set record = $Find(text, "..RecordAfterInstall(")
    Do $$$AssertTrue(transaction > 0, "a transaction is refused")
    Do $$$AssertTrue(ended > transaction, "an install that has not ended is refused")
    Do $$$AssertTrue(running > ended, "a production that does not run is refused after both")
    Do $$$AssertTrue(start > running, "the change item starts after the refusals")
    Do $$$AssertTrue(reader > start, "the KPI reader item starts after the change item")
    Do $$$AssertTrue(analysis > reader, "the analysis item starts after the KPI reader item")
    Do $$$AssertTrue(reconciler > analysis, "the reconciler item starts after the analysis item")
    Do $$$AssertTrue(update > reconciler, "the production is updated after the items start")
    Do $$$AssertTrue(send > update, "the install-time commands are sent after the update")
    Do $$$AssertTrue(wait > send, "the wait for the candidates follows the commands")
    Do $$$AssertTrue(weather > wait, "the weather item starts after the wait for the candidates, so no live reading is stored before it ends")
    Do $$$AssertTrue(record > weather, "the outcome is recorded last")
    Do $$$AssertTrue($Find(..Source("AfterInstall"), "AfterInstall).Run()") > 0, "Installer.AfterInstall() runs the step of OcuDocket.Ops.AfterInstall")
    Do $$$AssertEquals($Find(..Source("Install"), "..AfterInstall()"), 0, "Install() never runs the step itself")
    Do $$$AssertEquals($Find(..Source("Install"), "Installer).AfterInstall("), 0, "nor through the class name")
    Do $$$AssertEquals($Find(..Source("Install"), "OcuDocket.Ops.AfterInstall)"), 0, "nor calls any part of OcuDocket.Ops.AfterInstall")
    Set job = ..Source("ScheduleAfterInstall")
    Set level = $Find(job, "$TLevel = 0"), folder = $Find(job, "DirectoryExists(folder)"), start = $Find(job, "Job ")
    Do $$$AssertTrue((level > 0) && (level < start), "the job starts only inside a transaction")
    Do $$$AssertTrue((folder > 0) && (folder < start), "and only where there is no sibling folder")
    Set poll = ..Source("AfterInstallJob")
    Do $$$AssertTrue($Find(poll, "InTransaction") > 0, "the job waits on the installer's process being in a transaction")
    Do $$$AssertTrue($Find(poll, "AfterInstall()") > $Find(poll, "InTransaction"), "and runs the step after the wait")
}

/// A name the installer made is recorded with its full name after the security call, in SC.
Method TestEnsureAccountRecordsTheFullNameAfterTheSecurityCall()
{
    Set text = ..Source("EnsureAccount")
    Do $$$AssertTrue($Find(text, "..SetAccount(") > 0, "the security calls run in their own method, in %SYS")
    Do $$$AssertTrue($Find(text, "Config).RecordFullName(name, fullName)") > $Find(text, "..SetAccount("), "the full name is recorded after them")
    Do $$$AssertTrue($Find(text, "If $$$ISOK(sc) Do ##class(OcuDocket.Core.Config).RecordFullName") > 0, "only when they succeeded")
}

/// WriteSignIn writes exactly {"demo":false}, replaces an earlier file and makes a missing folder.
Method TestWriteSignInWritesDemoFalse()
{
    Set temporary = ##class(%File).TempFilename("tmp")
    Set folder = ##class(%File).GetDirectory(temporary)
    Do ##class(%File).Delete(temporary)
    Set base = ##class(%File).NormalizeDirectory(folder _ "ocd-signin-" _ $Job _ "-" _ $SYSTEM.Util.CreateGUID())
    Set web = base _ "ocudocket/web/"
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(web), "the folder does not exist yet")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).WriteSignIn(web), "the call succeeds and makes the folder")
    Do $$$AssertTrue(##class(%File).DirectoryExists(web), "the folder is made")
    Set file = web _ "sign-in.json"
    Do $$$AssertEquals(..ReadBytes(file), "{""demo"":false}", "the file holds exactly the local form")
    Set stream = ##class(%Stream.FileBinary).%New()
    Do stream.LinkToFile(file)
    Do stream.Rewind()
    Do stream.Write("a longer file than the one the installer writes, with a second line" _ $Char(10) _ "{""demo"":true}")
    Do stream.%Save()
    Kill stream
    Do $$$AssertNotEquals(..ReadBytes(file), "{""demo"":false}", "a different file stands there")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).WriteSignIn(web), "a second call succeeds")
    Do $$$AssertEquals(..ReadBytes(file), "{""demo"":false}", "and replaces the file with exactly the local form")
    Do ##class(%File).RemoveDirectoryTree(base)
}

/// WriteSignIn with a name writes the demo form, the keys in the order demo, name, password, and a call with no name writes the
/// local form again over it.
Method TestWriteSignInWritesTheDemoForm()
{
    Set temporary = ##class(%File).TempFilename("tmp")
    Set folder = ##class(%File).GetDirectory(temporary)
    Do ##class(%File).Delete(temporary)
    Set base = ##class(%File).NormalizeDirectory(folder _ "ocd-signin-demo-" _ $Job _ "-" _ $SYSTEM.Util.CreateGUID())
    Set web = base _ "ocudocket/web/"
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).WriteSignIn(web, "n", "p"), "the call with a name succeeds")
    Set file = web _ "sign-in.json"
    Do $$$AssertEquals(..ReadBytes(file), "{""demo"":true,""name"":""n"",""password"":""p""}", "the file holds exactly the demo form")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).WriteSignIn(web), "a call with no name succeeds")
    Do $$$AssertEquals(..ReadBytes(file), "{""demo"":false}", "and writes the local form again")
    Do ##class(%File).RemoveDirectoryTree(base)
}

/// A folder that cannot be made (it lies below a regular file) makes WriteSignIn return the installer's stop message, which
/// Install() passes on instead of recording its end.
Method TestWriteSignInFailsWhenTheFolderCannotBeMade()
{
    Set file = ##class(%File).TempFilename("tmp")
    Do $$$AssertTrue(##class(%File).Exists(file), "a regular file stands where a folder would have to be")
    Set sc = ##class(OcuDocket.Ops.Installer).WriteSignIn(file _ "/ocudocket/web/")
    Do $$$AssertStatusNotOK(sc, "the call fails")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ##class(OcuDocket.Ops.Installer).#SignInMessage, "with the stop message of the install")
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(file _ "/ocudocket/web/"), "and no folder was made")
    Do ##class(%File).Delete(file)
}

/// The bytes of a file as a string.
ClassMethod ReadBytes(file As %String) As %String
{
    Set stream = ##class(%Stream.FileBinary).%New()
    Do stream.LinkToFile(file)
    Quit $Select(stream.Size > 0: stream.Read(stream.Size), 1: "")
}

/// RunDeclarations() keeps the service account's password when an earlier install has ended and the stored credential signs in,
/// and raises the account with a new password otherwise; it runs the declarations of all seven ranks, and always lowers the
/// account again.
Method TestRunDeclarationsLowersTheAccountWhateverHappens()
{
    Set text = ..Source("RunDeclarations")
    Set earlier = $Find(text, "Set earlier = (##class(OcuDocket.Core.Config).InstallEnded() '= """")")
    Set works = $Find(text, "If earlier && ##class(OcuDocket.Ops.ServiceAccount).Works() {")
    Set keep = $Find(text, "Set sc = ##class(OcuDocket.Ops.ServiceAccount).Keep()")
    Set raise = $Find(text, "ServiceAccount).Raise()")
    Set run = $Find(text, "OcuDocket.Core.Declaration).Run(1, 7)")
    Set lower = $Find(text, "Set lowered = ##class(OcuDocket.Ops.ServiceAccount).Lower()")
    Do $$$AssertTrue(earlier > 0, "whether an install has ended is read first")
    Do $$$AssertTrue(works > earlier, "a working stored credential is looked for only after that, and only for a repeat")
    Do $$$AssertTrue(keep > works, "a repeat whose credential works keeps the password")
    Do $$$AssertTrue(raise > keep, "any other run raises the account with a new password")
    Do $$$AssertEquals($Find($Extract(text, 1, works - 1), "Raise()"), 0, "nothing raises the account before the credential has been looked at")
    Do $$$AssertEquals($Length(text, "ServiceAccount).Raise()") - 1, 1, "and Raise is called in one place only")
    Do $$$AssertTrue(run > raise, "the declarations of ranks 1 to 7 run after it")
    Do $$$AssertTrue(lower > run, "the account is lowered after them")
    Do $$$AssertEquals($Find(text, "If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.ServiceAccount).Lower()"), 0, "the lowering does not depend on the declarations having succeeded")
    Do $$$AssertEquals($Find($Extract(text, 1, lower - 1), "Quit"), 0, "nothing returns before the lowering")
}

Method TestCopiesListEveryCopyAsSourceAndTarget()
{
    Set copies = $Parameter("OcuDocket.Ops.Installer", "Copies")
    Do $$$AssertEquals($Length(copies, ","), 7, "seven copies")
    For i = 1:1:$Length(copies, ",") {
        Do $$$AssertEquals($Length($Piece(copies, ",", i), ">"), 2, "copy " _ i _ " is source>target")
    }
    Do $$$AssertTrue(copies [ "python/ocudocket/>python/ocudocket/", "the Python package is copied to the manager directory's python folder")
    Do $$$AssertTrue(("," _ copies) '[ ",python/>", "the whole python folder is never copied")
    Do $$$AssertTrue(copies [ "web/dist/>ocudocket/web/", "the screen's bundle is copied to the folder the dispatch class serves")
    Do $$$AssertEquals($Piece($Piece(copies, ",", 7), ">", 2), "ocudocket/web/", "it is the last copy")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PackageFolder() _ "web/", ##class(OcuDocket.Api.ScreenFiles).Folder(), "and the dispatch class serves the target of that pair")
}

/// A target holds a file, a folder and a stale file and folder; the source holds the first two. Prune removes only the stale ones.
Method TestPruneRemovesOnlyWhatTheSourceNoLongerHolds()
{
    Set temporary = ##class(%File).TempFilename("tmp")
    Set folder = ##class(%File).GetDirectory(temporary)
    Do ##class(%File).Delete(temporary)
    Set base = ##class(%File).NormalizeDirectory(folder _ "ocd-prune-" _ $Job _ "-" _ $SYSTEM.Util.CreateGUID())
    Set source = base _ "source/", target = base _ "target/", outside = base _ "outside.txt"
    For path = "source/keep/", "target/keep/", "target/stale/", "target/keep/inner/" {
        Do ##class(%File).CreateDirectoryChain(base _ path)
    }
    For path = "source/a.py", "source/keep/b.py", "target/a.py", "target/keep/b.py", "target/stale.py", "target/stale/c.py", "target/keep/stale.py", "target/keep/inner/d.py", "outside.txt" {
        Set stream = ##class(%Stream.FileCharacter).%New()
        Do stream.LinkToFile(base _ path)
        Do stream.Write("x")
        Do stream.%Save()
    }
    Do ##class(OcuDocket.Ops.Installer).Prune(source, target)
    Do $$$AssertTrue(##class(%File).Exists(target _ "a.py"), "a file the source holds stays")
    Do $$$AssertTrue(##class(%File).Exists(target _ "keep/b.py"), "so does a file in a folder it holds")
    Do $$$AssertNotTrue(##class(%File).Exists(target _ "stale.py"), "a stale file is removed")
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(target _ "stale/"), "a stale folder is removed with its files")
    Do $$$AssertNotTrue(##class(%File).Exists(target _ "keep/stale.py"), "a stale file inside a folder the source holds is removed")
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(target _ "keep/inner/"), "and so is a stale folder inside it")
    Do $$$AssertTrue(##class(%File).Exists(source _ "a.py") && ##class(%File).Exists(source _ "keep/b.py"), "the source is untouched")
    Do $$$AssertTrue(##class(%File).Exists(outside), "nothing outside the target is touched")
    Do ##class(OcuDocket.Ops.Installer).Prune(base _ "no-source/", base _ "target/keep/")
    Do $$$AssertTrue(##class(%File).Exists(target _ "keep/b.py"), "a target whose source folder does not exist is left alone")
    Do ##class(%File).RemoveDirectoryTree(base)
}

/// A custom-object declaration of step 0 that is never applied: Remains reads only its Step and ObjectName.
XData RemainsProbe [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CustomObjectDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "@PREFIX@";
    Parameter Description = "A probe of the install test";
    }
}

Method TestRemainsListsEveryLoadedCustomObject()
{
    Set first = "OcuDocket.Test.Ops.ZzRemainsA", second = "OcuDocket.Test.Ops.ZzRemainsB"
    Try {
        Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "RemainsProbe", first, "OcuZzRemainsA", "0")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(first, text), "the first probe declaration compiles")
        Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "RemainsProbe", second, "OcuZzRemainsB", "0")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(second, text), "and so does the second")
        Set sentence = ##class(OcuDocket.Ops.Installer).Remains()
        Do $$$AssertTrue($Find(sentence, "the service account ocudocket_service and the custom objects "), "several objects are named in the plural: " _ sentence)
        Do $$$AssertTrue($Find(sentence, "OcuSetting, OcuZzRemainsA and OcuZzRemainsB with their records may remain."), "in class-name order, with commas and then and before the last: " _ sentence)
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran to its end")
    }
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(first)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(second)
}

}
