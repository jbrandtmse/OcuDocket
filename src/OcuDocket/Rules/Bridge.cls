/// The one place where ObjectScript calls the Python packages. It runs a function of ocudocket or ocudocket_io, runs a named
/// tool of ocudocket_tools, and scans the plug-ins that are on. Every answer is plain data: what the Python side returns passes
/// ocudocket.plain.to_plain, so money is a decimal string, a float is refused, and nothing but strings, numbers, booleans, null,
/// lists and objects arrives. A Python error is a %Status with its plain text.
Class OcuDocket.Rules.Bridge Extends %RegisteredObject
{

/// The target of Call: module:function, the module inside ocudocket or ocudocket_io.
Parameter TargetPattern = "(ocudocket|ocudocket_io)(\.[a-z][a-z0-9_]*)+:[A-Za-z][A-Za-z0-9_]*";

/// The name of a tool of ocudocket_tools.
Parameter ToolPattern = "[a-z][a-z0-9_]*";

/// The refusal of a process that loaded other package files than the ones on disk. The text is word for word what a caller shows.
Parameter RestartMessage = "The Python packages were copied after this process loaded them, so the instance must be restarted before they can run.";

/// The step that makes soft-goods a feature of its own: when a plug-in names it, or a provider of the soft goods block
/// (a loaded subclass of OcuDocket.Flow.SoftGoods) is loaded.
Parameter SoftGoodsStep = "soft-goods";

/// Calls the function the target names (module:function), with the arguments (a list), and returns its plain result: a
/// %DynamicObject or %DynamicArray, the value itself when the function returns a string, a number or a boolean, and empty
/// when it returns None.
ClassMethod Call(target As %String, args As %DynamicArray = "", Output result As %DynamicAbstractObject) As %Status
{
    Set result = ""
    If '$Match(target, ..#TargetPattern) {
        Quit $$$ERROR($$$GeneralError, "The bridge calls only a function of ocudocket or ocudocket_io, written module:function. It was asked for " _ target _ ".")
    }
    Quit ..Run("call", target, ..ArgumentsJson(args), "[]", .result)
}

/// Runs ocudocket_tools.<name>.main(args) with the arguments (a list of strings) and returns its plain result, as Call does.
ClassMethod Tool(name As %String, args As %DynamicArray = "", Output result As %DynamicAbstractObject) As %Status
{
    Set result = ""
    If '$Match(name, ..#ToolPattern) {
        Quit $$$ERROR($$$GeneralError, "A tool name is lowercase letters, digits and underscores, and starts with a letter. It was asked for " _ name _ ".")
    }
    Quit ..Run("tool", name, ..ArgumentsJson(args), "[]", .result)
}

/// The plug-ins that are on, as a list of {group, id, step}: the scan of the steps Config.Steps() names. A plug-in that breaks
/// its contract is an error that names its module.
ClassMethod Plugins(Output list As %DynamicAbstractObject) As %Status
{
    Set list = ""
    Quit ..Run("plugins", "", "[]", ##class(OcuDocket.Core.Config).StepList().%ToJSON(), .list)
}

/// The features the plug-ins add to the status call, as the last passing scan recorded them (RecordFeatures, which the install
/// and a reload run): their ids, and soft-goods once when a plug-in names that step or a soft goods provider is loaded. It reads the record only, so it never scans
/// Python and never throws, and the status call does not depend on the plug-in files being readable.
ClassMethod Features() As %DynamicArray
{
    Quit ##class(OcuDocket.Core.Config).PluginFeatures()
}

/// Scans the plug-ins that are on (Plugins) and records their features (Config.RecordPluginFeatures): the ids, and soft-goods
/// once when a plug-in names that step or a soft goods provider is loaded. A scan error, which names its module, is the error
/// status, and the record stays as it was.
ClassMethod RecordFeatures() As %Status
{
    Set sc = ..Plugins(.list)
    If $$$ISERR(sc) Quit sc
    Set features = []
    Set soft = 0
    Set iterator = list.%GetIterator()
    While iterator.%GetNext(.index, .plugin) {
        Do features.%Push(plugin.id)
        If plugin.step = ..#SoftGoodsStep Set soft = 1
    }
    If ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Flow.SoftGoods").%Size() > 0 Set soft = 1
    If soft Do features.%Push(..#SoftGoodsStep)
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(features)
    Quit $$$OK
}

/// The arguments as JSON text: a list, or an empty list when none is given.
ClassMethod ArgumentsJson(args As %DynamicArray) As %String [ Private ]
{
    If '$IsObject(args) Quit "[]"
    Quit args.%ToJSON()
}

/// Runs the Python side and turns its answer into a %Status and a plain result.
ClassMethod Run(mode As %String, target As %String, argsJson As %String, stepsJson As %String, Output result As %DynamicAbstractObject) As %Status [ Private ]
{
    Set result = ""
    Set sc = $$$OK
    Try {
        Set answer = {}.%FromJSON(..Invoke(mode, target, argsJson, stepsJson, ..#RestartMessage))
        If answer.ok {
            Set result = answer.%Get("result")
        } Else {
            Set sc = $$$ERROR($$$GeneralError, answer.error)
        }
    } Catch exception {
        Set sc = $$$ERROR($$$GeneralError, "The Python side did not answer: " _ exception.DisplayString())
    }
    Quit sc
}

/// 1 when the status is the refusal of a process that loaded other package files than the ones on disk (RestartMessage), else 0.
/// The installer's plug-in scan and the two figure steps, which wrap a Plugins error in the installer's PluginMessage, pass this one
/// through unchanged, so the restart text names no plug-in.
ClassMethod Stale(sc As %Status) As %Boolean
{
    If $$$ISOK(sc) Quit 0
    Quit ($SYSTEM.Status.GetOneStatusText(sc) = ..#RestartMessage)
}

/// The Python side. Before any import it drops the None entries of the importer cache and invalidates the finders' caches, because
/// the process may have started Python before the folder of the copied packages existed. It then computes the digest of the files
/// of the three copied package folders (ocudocket, ocudocket_io and ocudocket_tools, found next to the ocudocket package the process
/// imports): the sorted relative paths and the bytes of every regular file, __pycache__ skipped, never a time stamp (each file's length only frames its bytes). The first
/// call in a process imports the ocudocket package and keeps that digest on it (bridge_digest). A later call refuses, with the
/// message it was given, when the package is loaded and holds no digest, or holds another one than the files on disk now give:
/// the process loaded other files, and only a restart of the instance runs the new ones (nothing is reloaded or evicted). Files
/// copied again with the same bytes change nothing. It answers JSON text: {"ok": true, "result": <plain data>} or {"ok": false,
/// "error": <plain text>}. mode is call, tool or plugins. The errors of the scan, the boundary conversion, the manifest and the
/// reference figures carry their own plain text; any other error names the function it came from.
ClassMethod Invoke(mode As %String, target As %String, argsJson As %String, stepsJson As %String, message As %String) As %String [ Language = python, Private ]
{
    import hashlib
    import importlib
    import importlib.util
    import json
    import os
    import sys

    def package_digest():
        spec = importlib.util.find_spec("ocudocket")
        if spec is None or not spec.submodule_search_locations:
            return None
        base = os.path.dirname(list(spec.submodule_search_locations)[0])
        digest = hashlib.sha256()
        for name in ("ocudocket", "ocudocket_io", "ocudocket_tools"):
            top = os.path.join(base, name)
            for folder, folders, files in os.walk(top):
                folders[:] = sorted(d for d in folders if d != "__pycache__")
                for file in sorted(files):
                    path = os.path.join(folder, file)
                    if not os.path.isfile(path):
                        continue
                    with open(path, "rb") as handle:
                        data = handle.read()
                    relative = os.path.relpath(path, base).replace(os.sep, "/")
                    digest.update(relative.encode("utf-8") + b"\0" + str(len(data)).encode("ascii") + b"\0" + data)
        return digest.hexdigest()

    where = {"plugins": "ocudocket.plugins:scan", "tool": "ocudocket_tools." + target + ":main"}.get(mode, target)
    try:
        for key in [k for k, v in sys.path_importer_cache.items() if v is None]:
            del sys.path_importer_cache[key]
        importlib.invalidate_caches()
        digest = package_digest()
        package = sys.modules.get("ocudocket")
        if package is None:
            package = importlib.import_module("ocudocket")
            package.bridge_digest = digest
        elif digest is None or getattr(package, "bridge_digest", None) != digest:
            return json.dumps({"ok": False, "error": message})
        if mode == "plugins":
            from ocudocket import plugins
            value = plugins.scan(json.loads(stepsJson))
        elif mode == "tool":
            value = importlib.import_module("ocudocket_tools." + target).main(json.loads(argsJson))
        else:
            module_name, _, function = target.partition(":")
            value = getattr(importlib.import_module(module_name), function)(*json.loads(argsJson))
        from ocudocket.plain import to_plain
        return json.dumps({"ok": True, "result": to_plain(value, where)})
    except Exception as error:
        if type(error).__module__ in ("ocudocket.plugins", "ocudocket.plain", "ocudocket_io.manifest", "ocudocket_io.expected"):
            text = str(error)
        else:
            text = "%s failed: %s: %s" % (where, type(error).__name__, error)
        return json.dumps({"ok": False, "error": text})
}

}
