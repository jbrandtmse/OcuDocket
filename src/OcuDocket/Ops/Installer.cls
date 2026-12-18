/// The installer, called by the package manager from module.xml. It is safe to run again: the configuration is recorded again,
/// the copies, roles and declarations are made right again. A repeat keeps the service account's password and credential when the
/// stored credential still signs in, and gives the account a new password when it is refused; under the demo setting a repeat
/// gives the shared and the image's accounts new passwords. A repeat that fails inside the caller's transaction puts sign-in.json
/// back, so that the file agrees with the accounts the rollback restores.
Class OcuDocket.Ops.Installer Extends %RegisteredObject
{

/// The resource that only the role OcuDocket_User holds. The API application names it.
Parameter ApiResource = "OcuDocket_Api";

/// The role of every account that may use the API.
Parameter UserRole = "OcuDocket_User";

/// The application role: what the API's own code needs to read and write the SC database: press records and the queue of the
/// change item.
Parameter AppRole = "OcuDocket_App";

/// The role of the anonymous screen application: the read of the SC database.
Parameter ScreenRole = "OcuDocket_Screen";

/// The product's web application that serves the portal pages, where IRIS BI is turned on.
Parameter AnalyticsApplication = "/csp/sc";

/// Every copy the package makes, as source>target pairs separated by commas. The source is relative to the module's root and
/// the target to the manager directory. module.xml's FileCopy entries are these pairs, and nothing is copied outside them.
Parameter Copies = "data/>ocudocket/data/,expected/>ocudocket/expected/,release/>ocudocket/release/,python/ocudocket/>python/ocudocket/,python/ocudocket_io/>python/ocudocket_io/,python/ocudocket_tools/>python/ocudocket_tools/,web/dist/>ocudocket/web/";

/// The start of the stop message of a plug-in that breaks its contract. The scan's own message follows it.
Parameter PluginMessage = "OcuDocket was not installed: a plug-in breaks its contract. ";

/// The stop message of the install when sign-in.json cannot be written.
Parameter SignInMessage = "OcuDocket was not installed: the sign-in file could not be written.";

/// The sentence that follows the stop of a first install that failed after it began writing to the product: what may remain and how
/// to go on. {account} is the service account's name and {objects} the custom objects of the loaded declarations (Remains).
Parameter RemainsMessage = "The install stopped after it began writing to the product, so the service account {account} and {objects} may remain. A later install that succeeds on this instance completes them; on Docker, you can instead start again on a new volume (docker compose down -v, then ./install.sh).";

/// The polls of the job on the package manager's path: one every second while the installer's process is in a transaction.
Parameter JobPolls = 1800;

/// Compile, After: the role declarations (rank 1), which create the resource and the roles. They exist before the package manager
/// creates the application that names them.
ClassMethod Roles() As %Status
{
    Quit ##class(OcuDocket.Core.Declaration).Run(1, 1)
}

/// Activate, After. A process that loaded Python package files other than the ones now on disk is refused by the bridge, which says
/// the instance must be restarted (Bridge.Invoke, passed through by CheckPlugins and Figures without a plug-in named), and a repeat
/// over the same files is not refused. The instant the install started is recorded first (Config.RecordInstallStarted), which the wait for the head objects reads to judge only the rows written since. Then the configuration is recorded (Config.Record: the as-of date, dataset, steps, demo setting, restore
/// intervals and weather values), so that every later step reads what this run configures and not what an earlier run recorded.
/// Then the dataset gate by reading only, which writes nothing but the dataset's fetched files under ocudocket/fetched/
/// (Dataset.FetchFolder, which a refused first install removes with every copy): the dataset's plan decision, and, when the plan
/// loads anything, the fetch of its files and their rows against the manifest (Dataset.Decide). The instance held data when no
/// earlier install has ended and some table of the manifest has a row (Held). Under the demo setting the password rule is lifted
/// next (DemoSetting.LiftRule) and the shared account is made with a new password (DemoSetting.EnsureShared). The bytes of
/// sign-in.json are read before the removal of the copied files that the package no longer holds, which takes the file away;
/// WriteSignIn writes it again at once (its demo form when the shared account was made). Then come the plug-in scan, which records the plug-in features the status call reads, and the gate
/// of the reference figures (Figures.CheckFigures: an instance that held data and has no figure to be compared with stops here, before the
/// dataset is loaded), the local account (only when the demo setting is off), IRIS BI for the product's web application, every
/// declaration (RunDeclarations, which gives the service account a new password only on a first install or when its stored
/// credential is refused), the External Language Server step (LanguageServer.Ready: when the plan loads anything, it makes sure the
/// server the product's loader uses answers, writes its STEP line, and stops the install with a named message when the server never
/// answers, on the Docker path and the package manager's path alike), the dataset load with its row-count checks (LanguageServer.Named
/// names the files whose LOAD DATA got SQLCODE -219 in a failure of the load) and the comparison of the reference figures
/// (Figures.CompareFigures). Under the demo setting DemoSetting.Secure follows: the other
/// accounts' random passwords, the wrong-password limit and, last, the password rule. Then the step after the install is
/// scheduled, and the record that the installer has ended is the last step: a later step goes before it.
/// On any error, when no earlier install has ended, the installer removes the service account, the shared account and every copy,
/// and clears the password rule. When an earlier install has ended and the run lifted a password rule that was on, the rule is set
/// again, and when the call ran inside a transaction (as the package manager's load does) the bytes of sign-in.json that were read
/// are written back, because the caller's rollback takes the shared account's new password back and the file has to agree with it.
/// The service account's password and credential are not changed by a repeat whose stored credential signs in, so a failed repeat
/// leaves them as they were. Without a transaction the shared account keeps its new password, so the new file stands. All of this is best effort: its own errors
/// never replace the error of the step. A refusal after the declarations began can still leave what the product wrote from its
/// own process: the custom objects and their records (the limit of E-107). A first install that fails once the declarations began,
/// while the service account is OcuDocket's, ends its stop message with the sentence of RemainsMessage, which says what may remain
/// and that a later install that succeeds completes it; a refusal before the declarations and a repeat keep their message.
ClassMethod Install() As %Status
{
    Set sc = $$$OK, demo = 0, lifted = 0, name = "", password = "", held = 0, saved = "", hadFile = 0, declared = 0, mark = "", line = ""
    Set earlier = (##class(OcuDocket.Core.Config).InstallEnded() '= "")
    Set inTransaction = ($TLevel > 0)
    Try {
        Do ##class(OcuDocket.Core.Config).RecordInstallStarted()
        Set sc = ##class(OcuDocket.Core.Config).Record()
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Dataset).Decide(##class(OcuDocket.Core.Config).Dataset(), .manifest, .counts, .plan)
        If $$$ISOK(sc) Set held = ..Held(earlier, .counts)
        If $$$ISOK(sc) Set demo = ##class(OcuDocket.Core.Config).Demo()
        If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).LiftRule(.lifted)
        If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).EnsureShared(.name, .password)
        If $$$ISOK(sc) Set hadFile = ..ReadSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ "web/", .saved)
        If $$$ISOK(sc) Set sc = ..RemoveStale()
        If $$$ISOK(sc) Set sc = ..WriteSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ "web/", name, password)
        If $$$ISOK(sc) Set sc = ..CheckPlugins()
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Figures).CheckFigures(held)
        If $$$ISOK(sc) && 'demo Set sc = ..EnsureUser(##class(OcuDocket.Core.Config).UserName(), ##class(OcuDocket.Core.Config).Password())
        If $$$ISOK(sc) Set sc = ..EnableAnalytics()
        If $$$ISOK(sc) Set declared = 1
        If $$$ISOK(sc) Set sc = ..RunDeclarations()
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)
        If $$$ISOK(sc) && (line '= "") Write !, line
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Dataset).Load(##class(OcuDocket.Core.Config).Dataset())
        Set sc = ##class(OcuDocket.Ops.LanguageServer).Named(sc, mark)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Figures).CompareFigures()
        If $$$ISOK(sc) && demo Set sc = ##class(OcuDocket.Ops.DemoSetting).Secure()
        If $$$ISOK(sc) Set sc = ..ScheduleAfterInstall()
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Core.Config).RecordInstallEnded()
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISERR(sc) && declared && 'earlier Set sc = ..WithRemains(sc)
    If $$$ISERR(sc) && 'earlier {
        Do ##class(OcuDocket.Ops.ServiceAccount).Remove()
        If demo {
            Do ##class(OcuDocket.Ops.DemoSetting).Remove()
            Try {
                Do ##class(OcuDocket.Ops.DemoSetting).LiftRule(.cleared)
            } Catch {
            }
        }
        Do ..RemoveCopies()
    }
    If $$$ISERR(sc) && lifted && earlier {
        Try {
            Do ##class(OcuDocket.Ops.DemoSetting).SetRule(##class(OcuDocket.Ops.DemoSetting).Listed())
        } Catch {
        }
    }
    If $$$ISERR(sc) && earlier && inTransaction && hadFile {
        Try {
            Do ..PutSignIn(##class(OcuDocket.Core.Config).PackageFolder() _ "web/", saved)
        } Catch {
        }
    }
    Quit sc
}

/// The failed status with the sentence of RemainsMessage after its text, one space between, when the service account exists and is
/// OcuDocket's (ServiceAccount.IsOurs); the status as it is otherwise, or when the check itself fails. It reads the account, so
/// it runs before the clean-up that removes it.
ClassMethod WithRemains(sc As %Status) As %Status
{
    Set result = sc
    Try {
        If ##class(OcuDocket.Ops.ServiceAccount).IsOurs() {
            Set result = $$$ERROR($$$GeneralError, $SYSTEM.Status.GetOneStatusText(sc) _ " " _ ..Remains())
        }
    } Catch {
    }
    Quit result
}

/// The sentence of RemainsMessage with the service account's name and the custom objects of the loaded declarations whose names
/// start with Ocu (a declaration that adds attributes to a product object is left out), in class-name order: "the custom object A
/// with its records" for one, "the custom objects A, B and C with their records" for several.
ClassMethod Remains() As %String
{
    Set names = ""
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If $Extract($Parameter(class, "ObjectName"), 1, 3) = "Ocu" Set names = names _ $ListBuild($Parameter(class, "ObjectName"))
    }
    Set count = $ListLength(names), list = ""
    For index = 1:1:count {
        Set list = list _ $Select(index = 1: "", index = count: " and ", 1: ", ") _ $List(names, index)
    }
    Set objects = $Select(count = 1: "the custom object " _ list _ " with its records", 1: "the custom objects " _ list _ " with their records")
    Quit $Replace($Replace(..#RemainsMessage, "{account}", ##class(OcuDocket.Ops.ServiceAccount).#Name), "{objects}", objects)
}

/// Writes sign-in.json into the folder the screen is served from, as UTF-8 with no line break, replacing any file that is there
/// and making the folder when it is missing: {"demo":false} when no name is given, else {"demo":true,"name":...,"password":...}
/// (the shared account's name and password; the file is public, and the screen reads it before it shows the sign-in).
ClassMethod WriteSignIn(folder As %String, name As %String = "", password As %String = "") As %Status
{
    Set object = ##class(%DynamicObject).%New()
    Do object.%Set("demo", (name '= ""), "boolean")
    If name '= "" {
        Do object.%Set("name", name, "string")
        Do object.%Set("password", password, "string")
    }
    Quit ..PutSignIn(folder, object.%ToJSON())
}

/// The file write of WriteSignIn: the text as UTF-8 in sign-in.json of the folder, replacing any file that is there and making
/// the folder when it is missing. The stop message of the install is the error.
ClassMethod PutSignIn(folder As %String, text As %String) As %Status [ Private ]
{
    Set sc = $$$OK
    Try {
        Set directory = ##class(%File).NormalizeDirectory(folder)
        Set file = directory _ "sign-in.json"
        Set ready = ##class(%File).DirectoryExists(directory) || ##class(%File).CreateDirectoryChain(directory)
        If ready && ##class(%File).Exists(file) Set ready = ##class(%File).Delete(file)
        If ready {
            Set stream = ##class(%Stream.FileCharacter).%New()
            Set stream.TranslateTable = "UTF8"
            $$$ThrowOnError(stream.LinkToFile(file))
            $$$ThrowOnError(stream.Write(text))
            $$$ThrowOnError(stream.%Save())
        } Else {
            Set sc = $$$ERROR($$$GeneralError, ..#SignInMessage)
        }
    } Catch exception {
        Set sc = $$$ERROR($$$GeneralError, ..#SignInMessage)
    }
    Quit sc
}

/// The text of sign-in.json in the folder, read as UTF-8, in text. Whether the file existed and was read is the answer; a file
/// that cannot be read answers 0, with no text. It writes nothing.
ClassMethod ReadSignIn(folder As %String, Output text As %String) As %Boolean [ Private ]
{
    Set text = "", read = 0
    Try {
        Set file = ##class(%File).NormalizeDirectory(folder) _ "sign-in.json"
        If ##class(%File).Exists(file) {
            Set stream = ##class(%Stream.FileCharacter).%New()
            Set stream.TranslateTable = "UTF8"
            $$$ThrowOnError(stream.LinkToFile(file))
            While 'stream.AtEnd {
                Set text = text _ stream.Read(4000)
            }
            Set read = 1
        }
    } Catch {
        Set text = "", read = 0
    }
    Quit read
}

/// The service account takes its third role, every declaration of every type runs in order, and the account gives the third
/// role back. The account keeps its password and credential when an earlier install has ended and the stored credential still
/// signs in (ServiceAccount.Works, Keep); on a first install, or when the credential is refused, it gets a new password
/// (ServiceAccount.Raise). The account gives the role back whatever happens once it has been raised: an error of the
/// declarations is returned after it.
ClassMethod RunDeclarations() As %Status
{
    Set earlier = (##class(OcuDocket.Core.Config).InstallEnded() '= "")
    If earlier && ##class(OcuDocket.Ops.ServiceAccount).Works() {
        Set sc = ##class(OcuDocket.Ops.ServiceAccount).Keep()
    } Else {
        Set sc = ##class(OcuDocket.Ops.ServiceAccount).Raise()
    }
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Core.Declaration).Run(1, 7)
    Set lowered = ##class(OcuDocket.Ops.ServiceAccount).Lower()
    Quit $Select($$$ISERR(sc): sc, 1: lowered)
}

/// IRIS BI is turned on for the product's web application /csp/sc, the one shipped setting this installer changes. Nothing else
/// of the application is touched, and nothing is written when BI is on already.
ClassMethod EnableAnalytics() As %Status
{
    New $Namespace
    Set $Namespace = "%SYS"
    Set sc = ##class(Security.Applications).Get(..#AnalyticsApplication, .properties)
    If $$$ISERR(sc) Quit sc
    If +$Get(properties("DeepSeeEnabled")) Quit $$$OK
    Kill properties
    Set properties("DeepSeeEnabled") = 1
    Quit ##class(Security.Applications).Modify(..#AnalyticsApplication, .properties)
}

/// The folder the package was loaded from: the root of the module ocudocket. IPM is not a dependency of this class, so the
/// module is opened with $ClassMethod. Empty when the module or its root cannot be found.
ClassMethod SourceRoot() As %String
{
    Set root = ""
    Try {
        Set module = $ClassMethod("%IPM.Storage.Module", "NameOpen", "ocudocket")
        If $IsObject(module) Set root = module.Root
    } Catch {
        Set root = ""
    }
    Quit $Select(root = "": "", 1: ##class(%File).NormalizeDirectory(root))
}

/// The files and folders that a copy left in a target and that the module's source no longer holds are removed, so that a file
/// deleted from the source is gone from the instance after a reload. Only the targets of Copies are looked at, and a pair with
/// an empty source or target is skipped, so the manager directory itself is never a target. Nothing is removed when the
/// module's root is not known.
ClassMethod RemoveStale() As %Status
{
    Set sc = $$$OK
    Try {
        Set root = ..SourceRoot()
        If root '= "" {
            Set manager = ##class(%File).NormalizeDirectory($SYSTEM.Util.ManagerDirectory())
            For i = 1:1:$Length(..#Copies, ",") {
                Set pair = $Piece(..#Copies, ",", i)
                If ($Piece(pair, ">", 1) = "") || ($Piece(pair, ">", 2) = "") Continue
                Do ..Prune(##class(%File).NormalizeDirectory(root _ $Piece(pair, ">", 1)), ##class(%File).NormalizeDirectory(manager _ $Piece(pair, ">", 2)))
            }
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Removes from the target folder every file and folder that has no counterpart of the same kind in the source folder. A target
/// that does not exist is left alone, and so is a target whose source folder does not exist.
ClassMethod Prune(source As %String, target As %String)
{
    If '##class(%File).DirectoryExists(source) || '##class(%File).DirectoryExists(target) Quit
    Set rs = ##class(%ResultSet).%New("%File:FileSet")
    $$$ThrowOnError(rs.Execute(target, "*", "Name", 1))
    Kill entries, count
    While rs.Next() {
        Set count = $Get(count) + 1
        Set entries(count) = $ListBuild(rs.Get("Name"), rs.Get("Type"), rs.Get("ItemName"))
    }
    For i = 1:1:+$Get(count) {
        Set path = $List(entries(i), 1), isDirectory = ($List(entries(i), 2) = "D")
        Set counterpart = source _ $List(entries(i), 3)
        If isDirectory {
            If ##class(%File).DirectoryExists(counterpart) {
                Do ..Prune(##class(%File).NormalizeDirectory(counterpart), ##class(%File).NormalizeDirectory(path))
            } Else {
                Do ##class(%File).RemoveDirectoryTree(path)
            }
        } ElseIf '##class(%File).Exists(counterpart) || ##class(%File).DirectoryExists(counterpart) {
            Do ##class(%File).Delete(path)
        }
    }
}

/// The plug-in scan, so that a module that breaks its contract stops the install and names itself. The scan runs on the steps
/// the install recorded, and when it passes the plug-in features are recorded (Bridge.RecordFeatures), which is what the status
/// call reads. A scan error stops the install with PluginMessage before it, except the bridge's restart refusal (Bridge.Stale),
/// which is passed on as it is.
ClassMethod CheckPlugins() As %Status
{
    Set sc = ##class(OcuDocket.Rules.Bridge).RecordFeatures()
    If ##class(OcuDocket.Rules.Bridge).Stale(sc) Quit sc
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, ..#PluginMessage _ $SYSTEM.Status.GetOneStatusText(sc))
    Quit $$$OK
}

/// Whether the instance held data before this install: no earlier install has ended, and some table of the dataset's manifest
/// has a row (counts(<table>) is above 0). The counts, not the plan's name, decide: an instance with no bill-of-materials entry
/// in the manifest has the plan main and holds nothing when every count is 0.
ClassMethod Held(earlier As %Boolean, ByRef counts) As %Boolean
{
    If earlier Quit 0
    Set held = 0, table = ""
    For {
        Set table = $Order(counts(table))
        If table = "" Quit
        If +counts(table) > 0 Set held = 1 Quit
    }
    Quit held
}

/// Removes every copy the package made: each target of Copies, and the package's folder in the manager directory. Nothing else.
ClassMethod RemoveCopies()
{
    Set manager = ##class(%File).NormalizeDirectory($SYSTEM.Util.ManagerDirectory())
    For i = 1:1:$Length(..#Copies, ",") {
        Set target = $Piece($Piece(..#Copies, ",", i), ">", 2)
        If target '= "" Do ##class(%File).RemoveDirectoryTree(##class(%File).NormalizeDirectory(manager _ target))
    }
    Do ##class(OcuDocket.Product.Dataset).RemoveRoot()
}

/// The local account, with the one role OcuDocket_User and no forced password change. An existing account is changed only
/// when it already holds exactly that one role; any other existing account is an error.
ClassMethod EnsureUser(name As %String, password As %String) As %Status
{
    Quit ..EnsureAccount(name, password, ..#UserRole, "Sam", ..#UserRole, "Set OCUDOCKET_USER to another name.")
}

/// An account in the namespace SC with the given roles (comma separated), the full name and no forced password change. An
/// existing account is changed only when it holds at least one role and every role it holds is one of the owned roles
/// (comma separated); any other existing account is an error, and the advice is added to its message. An empty password
/// leaves an existing account's password as it is. The security calls run in %SYS, where no OcuDocket class exists, so the
/// caller passes the values. When the account is made or changed, the full name is recorded in SC (Config.RecordFullName), so
/// that a press can show it.
ClassMethod EnsureAccount(name As %String, password As %String, roles As %String, fullName As %String, owned As %String, advice As %String = "") As %Status
{
    Set sc = ..SetAccount(name, password, roles, fullName, owned, advice)
    If $$$ISOK(sc) Do ##class(OcuDocket.Core.Config).RecordFullName(name, fullName)
    Quit sc
}

/// The security calls of EnsureAccount, in %SYS.
ClassMethod SetAccount(name As %String, password As %String, roles As %String, fullName As %String, owned As %String, advice As %String) As %Status [ Private ]
{
    New $Namespace
    Set $Namespace = "%SYS"
    If ##class(Security.Users).Exists(name) {
        Set sc = ##class(Security.Users).Get(name, .existing)
        If $$$ISERR(sc) Quit sc
        If '..HoldsOnly($Get(existing("Roles")), owned) {
            Quit $$$ERROR($$$GeneralError, "The account " _ name _ " already exists and is not an OcuDocket account." _ $Select(advice = "": "", 1: " " _ advice))
        }
        Set properties("Roles") = roles
        If password '= "" Set properties("Password") = password
        Set properties("FullName") = fullName
        Set properties("Enabled") = 1
        Set properties("ChangePassword") = 0
        Quit ##class(Security.Users).Modify(name, .properties)
    }
    Quit ##class(Security.Users).Create(name, roles, password, fullName, "SC", , , 0, 1)
}

/// Whether the comma separated roles hold at least one role and every one of them is in the comma separated owned roles.
ClassMethod HoldsOnly(held As %String, owned As %String) As %Boolean
{
    If held = "" Quit 0
    Set only = 1
    For i = 1:1:$Length(held, ",") {
        If (","_owned_",") '[ (","_$Piece(held, ",", i)_",") Set only = 0
    }
    Quit only
}

/// A resource with no public permission. It switches to %SYS itself.
ClassMethod EnsureResource(name As %String, description As %String) As %Status
{
    New $Namespace
    Set $Namespace = "%SYS"
    If ##class(Security.Resources).Exists(name) {
        Set properties("Description") = description
        Set properties("PublicPermission") = ""
        Quit ##class(Security.Resources).Modify(name, .properties)
    }
    Quit ##class(Security.Resources).Create(name, description, "")
}

/// A role holding exactly the given resources, written Name:Permission. It switches to %SYS itself.
ClassMethod EnsureRole(name As %String, description As %String, resources As %String) As %Status
{
    New $Namespace
    Set $Namespace = "%SYS"
    If ##class(Security.Roles).Exists(name) {
        Set properties("Description") = description
        Set properties("Resources") = resources
        Quit ##class(Security.Roles).Modify(name, .properties)
    }
    Quit ##class(Security.Roles).Create(name, description, resources)
}

/// The step after the install, run once the package manager's transaction has ended: OcuDocket.Ops.AfterInstall.Run does the
/// work. The after-start command of the Docker path and AfterInstallJob call this method.
ClassMethod AfterInstall() As %Status
{
    Quit ##class(OcuDocket.Ops.AfterInstall).Run()
}

/// The step of Install() that makes sure AfterInstall runs: on the package manager's path (no sibling folder) inside its
/// transaction, it starts a job that waits until the installer's process has left the transaction and then calls AfterInstall.
/// With the sibling folder (Docker) the after-start command calls AfterInstall itself, and nothing is started. Outside a
/// transaction nothing is started either: the caller runs AfterInstall.
ClassMethod ScheduleAfterInstall() As %Status
{
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    If (folder '= "") && ##class(%File).DirectoryExists(folder) Quit $$$OK
    If $TLevel = 0 Quit $$$OK
    Job ##class(OcuDocket.Ops.Installer).AfterInstallJob($Job)
    Quit $$$OK
}

/// The job of the package manager's path: polls once a second (at most limit times, JobPolls unless the caller names another
/// number) while the installer's process is in a transaction (each poll opens the process again: an object that is still held
/// keeps the value it was read with), then, when the process has left the transaction and the install has ended, runs
/// AfterInstall and records how many times it polled. When the polls run out with the process still in the transaction, or the
/// install has not ended, it writes nothing.
ClassMethod AfterInstallJob(installer As %Integer, limit As %Integer = {..#JobPolls})
{
    Set polls = 0, left = 0
    For tries = 1:1:limit {
        Kill process
        Set process = ##class(%SYS.ProcessQuery).%OpenId(installer)
        If '$IsObject(process) || 'process.InTransaction Set left = 1 Quit
        Set polls = polls + 1
        Hang 1
    }
    If 'left Quit
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded()
    If ended = "" Quit
    Do ..AfterInstall()
    If $Get(^OcuDocket.Config("afterInstall", "for")) = ended Set ^OcuDocket.Config("afterInstall", "polls") = polls
}

}
