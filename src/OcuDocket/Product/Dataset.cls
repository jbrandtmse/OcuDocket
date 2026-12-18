/// The dataset load: the one place that calls the product's data loader. Load() reads data/<id>/manifest.json from the
/// folder the package copied into the manager directory, decides from the tables' row counts what to load, gets the dataset's
/// files into ocudocket/fetched/<id>/load/ (Fetch), loads them with the product's loader, and checks every table against the
/// manifest. Plan() and FirstDifference() are pure, so they are tested with an in-memory manifest and count arrays.
/// A sourced manifest is a JSON object: name, snapshotDate, horizon, source and files, where files is an ordered list of
/// {file, table, rows, loader, path, sha256}; its CSV files are not part of the package, and the fetch gets them from the pinned
/// upstream commit. A generated manifest (the dataset generator's, such as data/second) has generator in place of source and
/// file entries {file, table, rows, loader}; its CSV files are part of the package, in data/<id>/, and the fetch copies them; a copy that cannot be written stops the install with
/// CopyFailedMessage, which names the path and no network address.
/// loader is LoadData or LoadBOM, and the order of files is the order of the checks.
Class OcuDocket.Product.Dataset Extends %RegisteredObject
{

/// The stop message for an instance that holds other data. It is the text the README quotes. Load() adds the first table that
/// does not match (OtherStateTable).
Parameter OtherStateMessage = "This instance already holds data other than the supplied dataset, so OcuDocket was not installed. Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3.";

/// Added to OtherStateMessage: the first table, in manifest order, that does not match.
Parameter OtherStateTable = "The first table that does not match is {table}.";

/// The stop message for a table that differs from the manifest after the load.
Parameter CheckFailedMessage = "OcuDocket was not installed: {table} ({file}) holds {found} rows after the load, and the dataset's manifest says {rows}.";

/// The stop message for a dataset whose manifest is missing or unreadable.
Parameter NoDatasetMessage = "OcuDocket was not installed: the dataset {id} has no readable manifest.json in its folder.";

/// The stop message for a data file whose rows differ from the manifest, found before anything is written.
Parameter FileRowsMessage = "OcuDocket was not installed: {table} ({file}) has {found} data rows in its file, and the dataset's manifest says {rows}.";

/// The stop message for a dataset file that could not be fetched from its pinned upstream address.
Parameter FetchFailedMessage = "OcuDocket was not installed: the dataset file {path} could not be fetched from {url}. The install needs internet access to github.com.";

/// The stop message for a generated dataset's file that could not be written into load/ (or a stale file that could not be removed
/// from it) while the install copied the files from the dataset's own folder. It names no network.
Parameter CopyFailedMessage = "OcuDocket was not installed: the install could not write {path} while it copied the dataset's files from the dataset's own folder.";

/// The stop message for a fetched dataset file whose SHA-256 is not the one the manifest names.
Parameter HashMessage = "OcuDocket was not installed: the dataset file {path} fetched from {url} is not the file the dataset's manifest names (its SHA-256 differs), so nothing was loaded.";

/// One passed check, as written to the terminal and the install's log. The line starts with CHECK.
Parameter CheckLine = "CHECK {table} holds {rows} rows, as {file} says";

/// The folder of the copied package files: the manager directory plus ocudocket/ (Config.PackageFolder).
ClassMethod Root() As %String
{
    Quit ##class(OcuDocket.Core.Config).PackageFolder()
}

/// The folder of one dataset: the manager directory + ocudocket/data/<id>/.
ClassMethod Folder(id As %String) As %String
{
    Quit ##class(%File).NormalizeDirectory(..Root() _ "data/" _ id)
}

/// The folder the dataset's files are fetched into: the manager directory + ocudocket/fetched/<id>/. It holds upstream/ (the
/// verified upstream bytes) and load/ (what the product's loader reads). Nothing else of the package is written there.
ClassMethod FetchFolder(id As %String) As %String
{
    Quit ##class(%File).NormalizeDirectory(..Root() _ "fetched/" _ id)
}

/// The folder of the files the product's loader reads: load/ in FetchFolder.
ClassMethod FilesFolder(id As %String) As %String
{
    Quit ##class(%File).NormalizeDirectory(..FetchFolder(id) _ "load")
}

/// Reads and checks the dataset's manifest. An id that is not a plain name, a missing or unreadable file, or a manifest
/// without a files list of {file, table, rows, loader} (the table a product table) is the no-dataset message.
ClassMethod Manifest(id As %String, Output manifest As %DynamicObject) As %Status
{
    Set manifest = ""
    Set ok = 0
    Try {
        Set file = ..Folder(id) _ "manifest.json"
        If ..IsPlainId(id) && ##class(%File).Exists(file) {
            Set stream = ##class(%Stream.FileCharacter).%New()
            Set sc = stream.LinkToFile(file)
            If $$$ISOK(sc) {
                Set manifest = {}.%FromJSON(stream)
                Set ok = ..IsManifest(manifest)
            }
        }
    } Catch {
        Set ok = 0
    }
    If ok Quit $$$OK
    Set manifest = ""
    Quit $$$ERROR($$$GeneralError, $Replace(..#NoDatasetMessage, "{id}", id))
}

/// Whether a dataset id is a plain name: a letter or digit first, then letters, digits, hyphens and underscores. It names a
/// folder, so a path is never an id.
ClassMethod IsPlainId(id As %String) As %Boolean
{
    Quit (id ? 1AN.(1AN,1"-",1"_"))
}

/// Whether the object is a manifest this class can use: a non-empty files list whose entries each have a file name, a table
/// of the form SC_Data.<name>, a rows number and a loader of LoadData or LoadBOM.
ClassMethod IsManifest(manifest As %DynamicObject) As %Boolean
{
    If '$IsObject(manifest) Quit 0
    If manifest.%GetTypeOf("files") '= "array" Quit 0
    Set files = manifest.files
    Set valid = (files.%Size() > 0)
    For i = 0:1:files.%Size() - 1 {
        If '..IsEntry(files.%Get(i)) Set valid = 0
    }
    Quit valid
}

/// Whether one entry of the files list is complete: the file and table are text, the table is SC_Data. and an ASCII letter and then
/// ASCII letters or digits, the rows are a JSON integer of 0 or more as the manifest wrote it (digits only, or -0: true, text, a
/// negative number, a fraction, 3.0 and 1e2 are refused), and the loader is LoadData or LoadBOM. It follows ocudocket_io.manifest.is_entry,
/// and both are tested on the one table ManifestEntryCases of OcuDocket.Test.Product.DatasetTest.
ClassMethod IsEntry(entry As %DynamicObject) As %Boolean
{
    If '$IsObject(entry) Quit 0
    If (entry.%GetTypeOf("file") '= "string") || (entry.%GetTypeOf("rows") '= "number") Quit 0
    If entry.%GetTypeOf("table") '= "string" Quit 0
    If '$Match(entry.table, "SC_Data\.[A-Za-z][A-Za-z0-9]*") Quit 0
    Set rows = entry.%Get("rows", , "json")
    If (rows '? 1.N) && (rows '= "-0") Quit 0
    Quit (entry.loader = "LoadData") || (entry.loader = "LoadBOM")
}

/// The row count of one table, by SQL.
ClassMethod Count(table As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table)
    If result.%SQLCODE < 0 $$$ThrowStatus($$$ERROR($$$GeneralError, "The table " _ table _ " could not be counted."))
    Do result.%Next()
    Quit +result.n
}

/// The row count of every table in the manifest, in counts(<table>).
ClassMethod Counts(manifest As %DynamicObject, ByRef counts) As %Status
{
    Kill counts
    Set sc = $$$OK
    Try {
        Set files = manifest.files
        For i = 0:1:files.%Size() - 1 {
            Set table = files.%Get(i).table
            Set counts(table) = ..Count(table)
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// What to load, decided from the counts alone. The main tables are every table whose loader is LoadData.
///   all            every main table is empty and the bill of materials table is empty: LoadData, then LoadBOM
///   main           every main table is empty and the bill of materials is at its count: LoadData only
///   bom            every main table is at its count and the bill of materials is empty: LoadBOM only
///   none           every table is at its count: nothing is loaded
///   refuse:<table> any other state: nothing is loaded; <table> is the first table, in manifest order, that does not match
ClassMethod Plan(manifest As %DynamicObject, ByRef counts) As %String
{
    Set mainEmpty = 1, mainFull = 1, reference = "", firstOff = "", bomTable = "", bomRows = 0
    Set files = manifest.files
    For i = 0:1:files.%Size() - 1 {
        Set entry = files.%Get(i)
        Set table = entry.table
        Set found = +$Get(counts(table))
        If entry.loader = "LoadBOM" {
            Set bomTable = table, bomRows = entry.rows
            Continue
        }
        If found '= 0 Set mainEmpty = 0
        If found '= entry.rows Set mainFull = 0
        If reference = "" Set reference = $Select(found = 0: "empty", 1: "full")
        If (firstOff = "") && (found '= $Select(reference = "empty": 0, 1: entry.rows)) Set firstOff = table
    }
    Set bomEmpty = 0, bomFull = 1
    If bomTable '= "" {
        Set bomFound = +$Get(counts(bomTable))
        Set bomEmpty = (bomFound = 0), bomFull = (bomFound = bomRows)
    }
    If ('mainEmpty) && ('mainFull) Quit "refuse:" _ firstOff
    If ('bomEmpty) && ('bomFull) Quit "refuse:" _ bomTable
    If mainEmpty Quit $Select(bomEmpty: "all", 1: "main")
    Quit $Select(bomEmpty: "bom", 1: "none")
}

/// The checks in manifest order: passed is the number of tables that match the manifest, and passed(<n>) is the table of the
/// n-th check. The value is the first table whose count differs, or empty when every table matches. No check after the first
/// difference is made.
ClassMethod FirstDifference(manifest As %DynamicObject, ByRef counts, Output passed) As %String
{
    Kill passed
    Set passed = 0
    Set files = manifest.files
    For i = 0:1:files.%Size() - 1 {
        Set entry = files.%Get(i)
        If +$Get(counts(entry.table)) '= entry.rows Quit
        Set passed = passed + 1
        Set passed(passed) = entry.table
    }
    If passed = files.%Size() Quit ""
    Quit files.%Get(passed).table
}

/// The entry of the files list for a table, or empty when there is none.
ClassMethod EntryOf(manifest As %DynamicObject, table As %String) As %DynamicObject
{
    Set files = manifest.files, found = ""
    For i = 0:1:files.%Size() - 1 {
        If files.%Get(i).table = table Set found = files.%Get(i) Quit
    }
    Quit found
}

/// A message text with {file}, {table}, {rows}, {path}, {url}, {found} and {id} filled in. rows is the manifest's count, found
/// the count in the table; path and url are the entry's, or the fetch's problem (an object with file, path and url).
ClassMethod Fill(text As %String, entry As %DynamicObject, found As %Integer = "", id As %String = "") As %String
{
    Set text = $Replace(text, "{id}", id)
    If $IsObject(entry) {
        Set text = $Replace(text, "{file}", entry.file)
        Set text = $Replace(text, "{table}", entry.table)
        Set text = $Replace(text, "{rows}", entry.rows)
        Set text = $Replace(text, "{path}", entry.path)
        Set text = $Replace(text, "{url}", entry.url)
    }
    Quit $Replace(text, "{found}", found)
}

/// Removes the package's copied folder: the manager directory's ocudocket/. It removes nothing else.
ClassMethod RemoveRoot()
{
    Set root = ..Root()
    Set slashed = $Translate(root, "\", "/")
    If ($Piece(slashed, "/", $Length(slashed, "/") - 1) = "ocudocket") && ##class(%File).DirectoryExists(root) {
        Do ##class(%File).RemoveDirectoryTree(root)
    }
}

/// The gate of the install: the manifest is readable, the tables' counts are a state that Plan accepts, and (when something is to
/// be loaded) the files are fetched and each holds the rows the manifest says. It declares and loads nothing, calls no loader, and
/// writes only under FetchFolder. The error is the one Load gives for the same state. plan is the plan that Plan decided (empty
/// when the gate stops before it).
ClassMethod Check(id As %String, Output plan As %String) As %Status
{
    Quit ..Decide(id, .manifest, .counts, .plan)
}

/// The data rows of a text stream of CSV records: the records minus the header. A record ends at a line end outside double quotes,
/// so a quoted field may hold line ends, and a line with nothing but white space is no record. The stream is rewound first.
ClassMethod Records(stream As %Stream.Object) As %Integer
{
    Do stream.Rewind()
    Set stream.LineTerminator = $Char(10)
    Set records = 0, inside = 0, filled = 0
    While 'stream.AtEnd {
        Set length = 32000
        Set chunk = stream.ReadLine(.length, .sc, .ended)
        If $$$ISERR(sc) $$$ThrowStatus(sc)
        If (($Length(chunk, """") - 1) # 2) Set inside = 'inside
        If $ZStrip(chunk, "*WC") '= "" Set filled = 1
        If ended && 'inside {
            If filled Set records = records + 1
            Set filled = 0
        }
    }
    If filled Set records = records + 1
    Quit $Select(records > 0: records - 1, 1: 0)
}

/// The data rows of a CSV file: Records of its content. A file that does not exist holds none.
ClassMethod FileRows(path As %String) As %Integer
{
    If '##class(%File).Exists(path) Quit 0
    Set stream = ##class(%Stream.FileCharacter).%New()
    $$$ThrowOnError(stream.LinkToFile(path))
    Quit ..Records(stream)
}

/// The first file of the manifest, in manifest order, whose data rows differ from the manifest's count, as the entry; empty when
/// every file matches. found is the file's rows. It reads the files in the folder (FilesFolder in the install) and writes nothing.
ClassMethod FirstFileMismatch(manifest As %DynamicObject, folder As %String, Output found As %Integer) As %DynamicObject
{
    Set found = 0, mismatch = "", files = manifest.files
    For i = 0:1:files.%Size() - 1 {
        Set entry = files.%Get(i)
        Set rows = ..FileRows(##class(%File).NormalizeFilename(entry.file, folder))
        If rows '= entry.rows Set found = rows, mismatch = entry Quit
    }
    Quit mismatch
}

/// Fetches the dataset's files into FetchFolder(id): one Bridge.Call of ocudocket_io.dataset_fetch:fetch with the manifest's folder
/// and the target. A file already fetched whose SHA-256 matches is not requested again. The first file that cannot be fetched
/// (FetchFailedMessage) or whose bytes differ from the manifest's sha256 (HashMessage) is the error, naming its path and URL, and
/// load/ is then not written. A generated dataset's file or stale file that cannot be written to or removed from load/ is the error
/// CopyFailedMessage (ProblemText). A manifest the fetch refuses (an unsafe source or path) is the bridge's plain text as it is. A
/// generated dataset's listed files are copied from its own folder with no request; a listed file that is missing or unreadable
/// is the bridge's plain text too.
ClassMethod Fetch(id As %String) As %Status
{
    Set sc = $$$OK
    Try {
        Set args = []
        Do args.%Push(..Folder(id))
        Do args.%Push(..FetchFolder(id))
        Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.dataset_fetch:fetch", args, .problem)
        If $$$ISOK(sc), $IsObject(problem) {
            Set sc = $$$ERROR($$$GeneralError, ..ProblemText(problem))
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The stop text of a problem that dataset_fetch:fetch answered ({file, path, url, problem}), with the problem's path and URL
/// filled in: HashMessage for "hash", CopyFailedMessage for "copy" (a generated dataset's files copied into load/), else
/// FetchFailedMessage.
ClassMethod ProblemText(problem As %DynamicObject) As %String
{
    Set text = $Select(problem.problem = "hash": ..#HashMessage, problem.problem = "copy": ..#CopyFailedMessage, 1: ..#FetchFailedMessage)
    Quit ..Fill(text, problem)
}

/// The manifest, the counts and the plan of the dataset, by reading only, and, when the plan loads anything, the fetch of the
/// files (the only writes are under FetchFolder). A manifest that cannot be read, a state that is not clean, a fetch that fails
/// and a data file in FilesFolder whose rows differ from the manifest are the errors Load stops with. A plan of none fetches
/// nothing and reads no file.
ClassMethod Decide(id As %String, Output manifest As %DynamicObject, Output counts, Output plan As %String) As %Status
{
    Set plan = ""
    Set sc = ..Manifest(id, .manifest)
    Try {
        If $$$ISOK(sc) Set sc = ..Counts(manifest, .counts)
        If $$$ISOK(sc) {
            Set plan = ..Plan(manifest, .counts)
            If $Piece(plan, ":") = "refuse" {
                Set entry = ..EntryOf(manifest, $Piece(plan, ":", 2))
                Set sc = $$$ERROR($$$GeneralError, ..#OtherStateMessage _ " " _ ..Fill(..#OtherStateTable, entry))
            } ElseIf plan '= "none" {
                Set sc = ..Fetch(id)
                If $$$ISOK(sc) {
                    Set entry = ..FirstFileMismatch(manifest, ..FilesFolder(id), .found)
                    If $IsObject(entry) Set sc = $$$ERROR($$$GeneralError, ..Fill(..#FileRowsMessage, entry, found))
                }
            }
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Loads the dataset (the files of FilesFolder, fetched by Decide) with the product's loader as the counts say, and checks every table against the manifest. It writes one
/// CHECK line to the terminal for each passed check, in manifest order, and stops at the first difference with a plain error.
/// A state that is not clean (OtherStateMessage) and a manifest that cannot be read call no loader. A table that differs after
/// the load leaves the rows the loader wrote to the caller's transaction: IPM's load rolls them back (E-90). It deletes no
/// product row. On any error it removes the package's copied folder, unless an earlier install on this instance has ended:
/// that install stays after IPM's rollback, and keeps its folder.
/// This is the only method that calls the loader, and it calls only LoadData and LoadBOM.
ClassMethod Load(id As %String) As %Status
{
    Set earlier = (##class(OcuDocket.Core.Config).InstallEnded() '= "")
    Set sc = ..Decide(id, .manifest, .counts, .plan)
    Try {
        If $$$ISOK(sc), (plan = "all") || (plan = "main") {
            Set sc = ##class(SC.Core.Util.DataLoader).LoadData(..FilesFolder(id))
        }
        If $$$ISOK(sc), (plan = "all") || (plan = "bom") {
            Set sc = ..Counts(manifest, .counts)
            If $$$ISOK(sc), ..BomCount(manifest, .counts) = 0 Set sc = ##class(SC.Core.Util.DataLoader).LoadBOM(..FilesFolder(id))
        }
        If $$$ISOK(sc) {
            Set sc = ..Counts(manifest, .counts)
            If $$$ISOK(sc) {
                Set bad = ..FirstDifference(manifest, .counts, .passed)
                For i = 1:1:passed {
                    Write !, ..Fill(..#CheckLine, ..EntryOf(manifest, passed(i)))
                }
                If bad '= "" {
                    Set entry = ..EntryOf(manifest, bad)
                    Set sc = $$$ERROR($$$GeneralError, ..Fill(..#CheckFailedMessage, entry, +$Get(counts(bad))))
                }
            }
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISERR(sc) && 'earlier Do ..RemoveRoot()
    Quit sc
}

/// The count of the bill of materials table (the table whose loader is LoadBOM): -1 when the manifest has none.
ClassMethod BomCount(manifest As %DynamicObject, ByRef counts) As %Integer
{
    Set files = manifest.files, count = -1
    For i = 0:1:files.%Size() - 1 {
        If files.%Get(i).loader = "LoadBOM" Set count = +$Get(counts(files.%Get(i).table)) Quit
    }
    Quit count
}

}
