/// The dispatch class of the /ocudocket application: the screen's bundle, served as files from the folder Folder() names.
/// GET and HEAD answer the file the path names when it is a regular file inside that folder. A path that names no such file and
/// whose last segment holds a dot (a missing file such as /x.js, or a path that tries to leave the folder to reach a file) answers
/// 404 with an empty body, so a script or a style that is gone is never answered with the page. Any other path (a route of the
/// screen, which are hash routes, or a folder path whose last segment holds no dot or that ends in /) answers index.html. Every other method answers 405 with an empty body, and
/// a folder with no index.html answers 503 with an empty body. A hashed file name is cached for a year; everything else is
/// not cached. Every answer carries the three security headers of SecurityHeaders(). Nothing of the request is written into an
/// answer, no session is opened, and a static file takes no license unit.
Class OcuDocket.Api.ScreenFiles Extends %CSP.REST
{

Parameter UseSession = 0;

Parameter HandleCorsRequest = 0;

/// The file that answers the application's root, every folder path and every path that names no file.
Parameter IndexFile = "index.html";

/// The characters a file is read and written in at a time.
Parameter ChunkSize = 32000;

/// The methods the application answers.
Parameter Allowed = "GET, HEAD";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
</Routes>
}

/// The folder the bundle is served from: web/ in the package's folder of the manager directory, one of the installer's copies.
ClassMethod Folder() As %String
{
    Quit ##class(%File).NormalizeDirectory(##class(OcuDocket.Core.Config).PackageFolder() _ "web/")
}

/// Answers every request, so no route of this class is ever run.
ClassMethod OnPreDispatch(pUrl As %String, pMethod As %String, ByRef pContinue As %Boolean) As %Status
{
    Set pContinue = 0
    Try {
        If (pMethod = "GET") || (pMethod = "HEAD") {
            Do ..Serve(pUrl, (pMethod = "HEAD"))
        } Else {
            Do ..Answer(..#HTTP405METHODNOTALLOWED, "", ..#Allowed)
        }
    } Catch exception {
        Do ..Answer(..#HTTP500INTERNALSERVERERROR, "no-store")
    }
    Quit $$$OK
}

/// Sends the file the path names; 404 with an empty body when it names no file and its last segment holds a dot; else index.html.
/// The headers only when head is true.
ClassMethod Serve(url As %String, head As %Boolean)
{
    Set folder = ..Folder()
    Set index = folder _ ..#IndexFile
    If '..IsFile(index) {
        Do ..Answer("503 Service Unavailable", "no-store")
        Quit
    }
    Set file = ..Resolve(folder, url)
    If (file = "") && ($Find($Piece(url, "/", $Length(url, "/")), ".") > 0) {
        Do ..Answer("404 Not Found", "no-store")
        Quit
    }
    If file = "" Set file = index
    Set type = ..ContentType(file)
    Set %response.Status = ..#HTTP200OK
    Set %response.ContentType = type
    Set %response.NoCharSetConvert = 1
    Do %response.SetHeader("Cache-Control", ..CacheControl(file))
    Do %response.SetHeader("X-Content-Type-Options", "nosniff")
    Do ..SecurityHeaders()
    If head Quit
    Set stream = $Select(..IsJson(type): ##class(%Stream.FileCharacter).%New(), 1: ##class(%Stream.FileBinary).%New())
    If ..IsJson(type) Set stream.TranslateTable = "UTF8"
    $$$ThrowOnError(stream.LinkToFile(file))
    While 'stream.AtEnd {
        Set length = ..#ChunkSize
        $$$ThrowOnError(stream.OutputToDevice(.length))
        If length <= 0 Quit
    }
}

/// An answer with a status and no body. It replaces the headers a file's answer set before it (SetHeader appends to a header
/// that is already there), so a failed answer never keeps a file's cache header.
ClassMethod Answer(status As %String, cacheControl As %String = "", allow As %String = "")
{
    Set %response.Status = status
    Set %response.ContentType = ""
    For name = "Cache-Control", "Allow", "X-Content-Type-Options", "Content-Security-Policy", "X-Frame-Options", "Referrer-Policy" {
        Do %response.DeleteHeader(name)
    }
    If cacheControl '= "" Do %response.SetHeader("Cache-Control", cacheControl)
    If allow '= "" Do %response.SetHeader("Allow", allow)
    Do %response.SetHeader("X-Content-Type-Options", "nosniff")
    Do ..SecurityHeaders()
}

/// The three headers every answer carries: the screen loads only its own files and may not be framed, and no address is sent as a
/// referrer. The policy allows no inline script, so the tokens the screen keeps in the tab's sessionStorage are reached only by
/// the screen's own files. Styles may also be inline, because the framework puts each component's styles into the page as style
/// elements at run time; the base element of index.html is allowed for the same origin.
ClassMethod SecurityHeaders()
{
    Do %response.SetHeader("Content-Security-Policy", "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'none'; frame-ancestors 'none'")
    Do %response.SetHeader("X-Frame-Options", "DENY")
    Do %response.SetHeader("Referrer-Policy", "no-referrer")
}

/// The regular file inside the folder that the request path names, or "" when the path names none: an empty path, a folder, a
/// path with a dot-dot segment (decoded or not), a percent sign, a backslash, a colon or a control character, a path that
/// leaves the folder, and a path that names no regular file.
ClassMethod Resolve(folder As %String, url As %String) As %String
{
    Set relative = url
    While $Extract(relative, 1) = "/" {
        Set relative = $Extract(relative, 2, *)
    }
    If (relative = "") || ($Extract(relative, *) = "/") Quit ""
    If (relative [ "..") || (relative [ "%") || (relative [ "\") || (relative [ ":") Quit ""
    Set control = 0
    For i = 1:1:$Length(relative) {
        If $Ascii(relative, i) < 32 {
            Set control = 1
            Quit
        }
    }
    If control Quit ""
    Set normalized = ##class(%File).NormalizeDirectory(folder)
    Set candidate = ##class(%File).NormalizeFilename(normalized _ relative)
    If (candidate = "") || '..Inside(normalized, candidate) Quit ""
    Quit $Select(..IsFile(candidate): candidate, 1: "")
}

/// Whether the candidate path lies inside the folder. The comparison keeps the folder's trailing separator, so a sibling folder
/// whose name starts with the folder's name is outside.
ClassMethod Inside(folder As %String, candidate As %String) As %Boolean
{
    Set normalized = ##class(%File).NormalizeDirectory(folder)
    If normalized = "" Quit 0
    Quit ($Extract(candidate, 1, $Length(normalized)) = normalized)
}

/// Whether the path is a regular file.
ClassMethod IsFile(path As %String) As %Boolean
{
    Quit ##class(%File).Exists(path) && '##class(%File).DirectoryExists(path)
}

/// The Content-Type of the file, from a closed table by extension. An extension the table does not hold is
/// application/octet-stream, which the nosniff header keeps the browser from guessing at.
ClassMethod ContentType(file As %String) As %String
{
    Set name = $Piece(file, "/", *)
    Set extension = $Select(name [ ".": $ZConvert($Piece(name, ".", *), "L"), 1: "")
    Quit $Case(extension,
        "html": "text/html; charset=utf-8",
        "js": "text/javascript; charset=utf-8",
        "mjs": "text/javascript; charset=utf-8",
        "css": "text/css; charset=utf-8",
        "json": "application/json",
        "map": "application/json",
        "txt": "text/plain; charset=utf-8",
        "svg": "image/svg+xml",
        "png": "image/png",
        "jpg": "image/jpeg",
        "jpeg": "image/jpeg",
        "ico": "image/x-icon",
        "woff2": "font/woff2",
        "woff": "font/woff",
        "ttf": "font/ttf",
        "otf": "font/otf",
        : "application/octet-stream")
}

/// Whether the type is JSON, which the platform writes through a UTF-8 translation: such a file is read as UTF-8 characters so
/// that its bytes come out as they went in.
ClassMethod IsJson(type As %String) As %Boolean
{
    Quit (type = "application/json")
}

/// A name that carries the build's hash (a dash, eight capital letters or digits, a dot and an extension) never changes its
/// bytes, so it is cached for a year; any other name is revalidated on every use.
ClassMethod CacheControl(file As %String) As %String
{
    Set name = $Piece(file, "/", *)
    Quit $Select($Match(name, ".+-[A-Z0-9]{8}\.[A-Za-z0-9]+"): "public, max-age=31536000, immutable", 1: "no-cache")
}

/// A status the platform reports for this class is answered with the status and no body.
ClassMethod ReportHttpStatusCode(pHttpStatus, pSC As %Status = {$$$OK}) As %Status
{
    Do ..Answer(pHttpStatus)
    Quit $$$OK
}

ClassMethod Http405(pSupportedVerbs As %String = "") As %Status
{
    Do ..Answer(..#HTTP405METHODNOTALLOWED, "", ..#Allowed)
    Quit $$$OK
}

}
