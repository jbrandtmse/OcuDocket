/// The reference figures of an install: the gate before the dataset is loaded and the comparison after it. Called by
/// OcuDocket.Ops.Installer.Install.
Class OcuDocket.Ops.Figures Extends %RegisteredObject
{

/// The stop message when the reference figures do not match, or an instance that held data has none to be compared with. The
/// detail (DifferDetail, NotWorkedDetail or NoFiguresDetail) fills {detail}; the sentence about a clean instance ends it.
Parameter FigureMessage = "OcuDocket was not installed: the reference figures do not match this instance. {detail} Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3.";

/// The detail of the first figure that differs: the install works out another value.
Parameter DifferDetail = "The first figure that differs is {figure}: the install works out {worked}, and {file} says {expected}.";

/// The detail of the first figure that differs: the install does not work it out.
Parameter NotWorkedDetail = "The first figure that differs is {figure}: the install does not work it out, and {file} says {expected}.";

/// The detail of an instance that held data before the install and has no reference figure to be compared with.
Parameter NoFiguresDetail = "The instance held data before the install, and there are no reference figures for the dataset {dataset} on {asOf} to compare it with.";

/// The start of the stop message when the reference figures cannot be read. The plain text follows it.
Parameter ExpectedMessage = "OcuDocket was not installed: the reference figures could not be read. ";

/// The start of the stop message when the reference figures cannot be worked out. The plain text follows it.
Parameter WorkedMessage = "OcuDocket was not installed: the reference figures could not be worked out. ";

/// One figure that matched, as written to the terminal and the install's log. The line starts with CHECK.
Parameter FigureLine = "CHECK {figure} is {value}, as {file} says";

/// The one line that says the figure comparison did not run, because the package has no expected/ folder for the dataset and its
/// as-of date. It starts with SKIP, the prefix of a check that did not run: the install's log keeps it, and the terminal shows it
/// without the prefix, beside the CHECK lines of the checks that passed.
Parameter SkippedLine = "SKIP The figure comparison is skipped: the dataset {dataset} has no expected/ folder for {asOf}.";

/// The stop of the figure steps as an error status: the shared sentence with the detail in it, ending with the sentence about a
/// clean instance.
ClassMethod FigureStop(detail As %String) As %Status
{
    Quit $$$ERROR($$$GeneralError, $Replace(..#FigureMessage, "{detail}", detail))
}

/// The gate of the reference figures, before the dataset is loaded: one Bridge.Call of ocudocket_io.expected:owners for the plug-ins
/// that are on and the engine owner of each step that is on, then one of ocudocket_io.expected:read for those owners, the dataset
/// and the as-of date that were recorded. A file that cannot be read stops the install (ExpectedMessage).
/// An instance that held data (held) and has no figure to be compared with stops with NoFiguresDetail. Nothing is stopped when the
/// instance was clean or an earlier install ended. A Plugins error stops it with the installer's PluginMessage, except the bridge's
/// restart refusal (Bridge.Stale), which is passed on as it is.
ClassMethod CheckFigures(held As %Boolean) As %Status
{
    Set sc = ##class(OcuDocket.Rules.Bridge).Plugins(.list)
    If ##class(OcuDocket.Rules.Bridge).Stale(sc) Quit sc
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, $Parameter("OcuDocket.Ops.Installer", "PluginMessage") _ $SYSTEM.Status.GetOneStatusText(sc))
    Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    Set asOf = ##class(OcuDocket.Core.Config).AsOf()
    Set args = []
    Do args.%Push(list)
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:owners", args, .owners)
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, ..#ExpectedMessage _ $SYSTEM.Status.GetOneStatusText(sc))
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(dataset)
    Do args.%Push(asOf)
    Do args.%Push(owners)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, ..#ExpectedMessage _ $SYSTEM.Status.GetOneStatusText(sc))
    If held && (found.%Size() = 0) {
        Quit ..FigureStop($Replace($Replace(..#NoFiguresDetail, "{dataset}", dataset), "{asOf}", asOf))
    }
    Quit $$$OK
}

/// The comparison of the reference figures, after the dataset load: the context is loaded and its settings are replaced by the
/// declared defaults of the settings that are on (SettingDeclaration.Defaults), because the files hold the answers for the default
/// settings and a repeat install must not stop on a setting that was changed since. One Bridge.Call of
/// ocudocket_io.expected:compare_steps works out every figure of the plug-ins that are on and of the engine owner of each step that
/// is on (step-<n>-engine), and compares it with its file. It writes one
/// FigureLine to the terminal for each figure that matches, in owner and file order, and stops at the first that differs with
/// DifferDetail, or NotWorkedDetail when the install does not work the figure out. With no figure to compare it reads no table of the
/// dataset, and it writes nothing, except the one SkippedLine that SkipLine gives: a generated dataset that the package holds no
/// expected/<dataset>/<asOf>/ folder for. A sourced dataset (the supplied one) writes nothing about figures, as before. The context,
/// with its settings, is loaded all the same. A Plugins error stops it as in CheckFigures.
ClassMethod CompareFigures() As %Status
{
    Set sc = ##class(OcuDocket.Rules.Bridge).Plugins(.list)
    If ##class(OcuDocket.Rules.Bridge).Stale(sc) Quit sc
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, $Parameter("OcuDocket.Ops.Installer", "PluginMessage") _ $SYSTEM.Status.GetOneStatusText(sc))
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, ..#WorkedMessage _ $SYSTEM.Status.GetOneStatusText(sc))
    Set context.Settings = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(context.Dataset)
    Do args.%Push(context.AsOf)
    Do args.%Push(list)
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Do args.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:compare_steps", args, .result)
    If $$$ISERR(sc) Quit $$$ERROR($$$GeneralError, ..#WorkedMessage _ $SYSTEM.Status.GetOneStatusText(sc))
    Set iterator = result.compared.%GetIterator()
    While iterator.%GetNext(.index, .passed) {
        Write !, $Replace($Replace($Replace(..#FigureLine, "{figure}", passed.figure), "{value}", passed.value), "{file}", passed.file)
    }
    If '$IsObject(result.difference) {
        If result.compared.%Size() = 0 {
            Set line = ..SkipLine(context.Dataset, context.AsOf)
            If line '= "" Write !, line
        }
        Quit $$$OK
    }
    Quit ..FigureStop(..DifferenceDetail(result.difference))
}

/// The SkippedLine filled with the dataset and the as-of date, only when both hold: the dataset's manifest is a generated dataset's
/// (one Bridge.Call of ocudocket_io.dataset_fetch:generated on the manifest Dataset.Manifest reads), and the package has no
/// expected/<dataset>/<asOf>/ folder. Else empty, and a manifest that cannot be read or a bridge error also gives empty: a sourced
/// dataset stays silent about figures as it did before the second dataset.
ClassMethod SkipLine(dataset As %String, asOf As %String) As %String
{
    Set line = ""
    Try {
        Set sc = ##class(OcuDocket.Product.Dataset).Manifest(dataset, .manifest)
        If $$$ISOK(sc) {
            Set args = []
            Do args.%Push(manifest)
            Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.dataset_fetch:generated", args, .generated)
            If $$$ISOK(sc) && (generated = 1) && '##class(%File).DirectoryExists(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/" _ dataset _ "/" _ asOf) {
                Set line = $Replace($Replace(..#SkippedLine, "{dataset}", dataset), "{asOf}", asOf)
            }
        }
    } Catch {
        Set line = ""
    }
    Quit line
}

/// The detail of the first figure that differs, from the difference that expected.compare_steps answered ({figure, file, expected,
/// worked}): DifferDetail with the value that was worked out, or NotWorkedDetail when worked is null.
ClassMethod DifferenceDetail(difference As %DynamicObject) As %String
{
    Set detail = $Select(difference.%GetTypeOf("worked") = "null": ..#NotWorkedDetail, 1: ..#DifferDetail)
    Set detail = $Replace($Replace($Replace(detail, "{figure}", difference.figure), "{file}", difference.file), "{expected}", difference.expected)
    Quit $Replace(detail, "{worked}", difference.%Get("worked"))
}

}
