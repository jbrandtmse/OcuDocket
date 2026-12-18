/// Pins OcuDocket.Api.ScreenFiles against a temporary folder that each test makes and removes (through the double
/// OcuDocket.Test.Api.ScreenFilesFolder): the content type and the cache header of every extension of the table, nosniff, the three security headers on every answer, HEAD,
/// a deep path and a folder answering index.html, a missing file (a last segment with a dot) answering 404 with no body, a path
/// that tries to leave the folder never reading outside it, the containment check on a sibling folder, an answer of 503 with no index.html, 405 for every other method, a failure
/// after a file's headers answering 500 with no-store alone (through OcuDocket.Test.Api.ScreenFilesFailing), and that the class
/// opens no session, allows no CORS, holds no route and is not an area.
Class OcuDocket.Test.Api.ScreenFilesTest Extends %UnitTest.TestCase
{

/// The temporary folder that holds web/ (the served folder), a file outside it and a sibling folder whose name starts with web.
Property Base As %String;

Property Web As %String;

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Base = ##class(%File).NormalizeDirectory(file)
    Set ..Web = ..Base _ "web/"
    Do ##class(%File).CreateDirectoryChain(..Web)
    Do ##class(%File).CreateDirectoryChain(..Base _ "webevil/")
    Set ^||OcuDocketTest("folder") = ..Web
    Do ..Put(..Base _ "secret.txt", "OUTSIDE-SECRET")
    Do ..Put(..Base _ "webevil/x.txt", "SIBLING-SECRET")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("folder")
    Do ##class(%File).RemoveDirectoryTree(..Base)
    Quit $$$OK
}

/// Writes the text to the file, making its folder.
Method Put(path As %String, text As %String)
{
    Do ##class(%File).CreateDirectoryChain(##class(%File).GetDirectory(path))
    Set stream = ##class(%Stream.FileBinary).%New()
    Do stream.LinkToFile(path)
    Do stream.Write(text)
    $$$ThrowOnError(stream.%Save())
}

/// The body of a request to the double, with the status, the content type and the headers it answered.
Method Get(url As %String, method As %String = "GET", Output status As %String, Output type As %String, Output headers As %String) As %String
{
    Quit ##class(OcuDocket.Test.Api.Capture).CallWithHeaders("OcuDocket.Test.Api.ScreenFilesFolder", "DispatchRequest", .status, .type, .headers, url, method)
}

/// The three security headers an answer carries, at their exact values. The label names the answer.
Method AssertSecurityHeaders(ByRef headers As %String, label As %String)
{
    Do $$$AssertEquals($Get(headers("Content-Security-Policy")), "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'none'; frame-ancestors 'none'", label _ ": the content security policy")
    Do $$$AssertEquals($Get(headers("X-Frame-Options")), "DENY", label _ ": no framing")
    Do $$$AssertEquals($Get(headers("Referrer-Policy")), "no-referrer", label _ ": no referrer")
}

Method TestEveryExtensionOfTheTableHasItsTypeAndItsCacheHeader()
{
    Set hashed = "public, max-age=31536000, immutable"
    Set rows($Increment(rows)) = "index.html|text/html; charset=utf-8|no-cache"
    Set rows($Increment(rows)) = "main-ABCD1234.js|text/javascript; charset=utf-8|" _ hashed
    Set rows($Increment(rows)) = "chunk-0Z9Y8X7W.mjs|text/javascript; charset=utf-8|" _ hashed
    Set rows($Increment(rows)) = "styles-ABCD1234.css|text/css; charset=utf-8|" _ hashed
    Set rows($Increment(rows)) = "data.json|application/json|no-cache"
    Set rows($Increment(rows)) = "main-ABCD1234.js.map|application/json|no-cache"
    Set rows($Increment(rows)) = "3rdpartylicenses.txt|text/plain; charset=utf-8|no-cache"
    Set rows($Increment(rows)) = "mark.svg|image/svg+xml|no-cache"
    Set rows($Increment(rows)) = "mark.png|image/png|no-cache"
    Set rows($Increment(rows)) = "photo.jpg|image/jpeg|no-cache"
    Set rows($Increment(rows)) = "photo.jpeg|image/jpeg|no-cache"
    Set rows($Increment(rows)) = "favicon.ico|image/x-icon|no-cache"
    Set rows($Increment(rows)) = "inter-ABCD1234.woff2|font/woff2|" _ hashed
    Set rows($Increment(rows)) = "inter.woff|font/woff|no-cache"
    Set rows($Increment(rows)) = "inter.ttf|font/ttf|no-cache"
    Set rows($Increment(rows)) = "inter.otf|font/otf|no-cache"
    Set rows($Increment(rows)) = "blob.bin|application/octet-stream|no-cache"
    Set rows($Increment(rows)) = "noextension|application/octet-stream|no-cache"
    Set rows($Increment(rows)) = "UPPER.HTML|text/html; charset=utf-8|no-cache"
    Set rows($Increment(rows)) = "name-ABCD123.js|text/javascript; charset=utf-8|no-cache"
    Set rows($Increment(rows)) = "name-abcd1234.js|text/javascript; charset=utf-8|no-cache"
    For i = 1:1:rows {
        Set row = rows(i)
        Set name = $Piece(row, "|", 1), want = $Piece(row, "|", 2), cache = $Piece(row, "|", 3)
        If name '= "index.html" Do ..Put(..Web _ name, "bytes of " _ name)
        If name = "index.html" Do ..Put(..Web _ name, "<html>INDEX</html>")
        Set body = ..Get("/" _ name, "GET", .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "200", name _ ": 200")
        Do $$$AssertEquals(type, want, name _ ": the type")
        Do $$$AssertEquals($Get(headers("Cache-Control")), cache, name _ ": the cache header")
        Do $$$AssertEquals($Get(headers("X-Content-Type-Options")), "nosniff", name _ ": nosniff")
        Do ..AssertSecurityHeaders(.headers, name)
        Do $$$AssertEquals(body, $Select(name = "index.html": "<html>INDEX</html>", 1: "bytes of " _ name), name _ ": the file's bytes")
    }
}

Method TestHeadSendsTheHeadersAndNoBody()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    Do ..Put(..Web _ "main-ABCD1234.js", "console")
    Set body = ..Get("/main-ABCD1234.js", "HEAD", .status, .type, .headers)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "200")
    Do $$$AssertEquals(body, "", "no body")
    Do $$$AssertEquals(type, "text/javascript; charset=utf-8", "the type of a GET")
    Do $$$AssertEquals($Get(headers("Cache-Control")), "public, max-age=31536000, immutable", "the cache header of a GET")
    Do $$$AssertEquals($Get(headers("X-Content-Type-Options")), "nosniff", "nosniff")
    Do ..AssertSecurityHeaders(.headers, "HEAD")
}

Method TestADeepPathAndAFolderAnswerTheIndex()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    Do ##class(%File).CreateDirectoryChain(..Web _ "sub/")
    For url = "/", "/a/b/c", "/sub/", "/sub", "/a/b.html/", "/a.b/", "" {
        Set body = ..Get(url, "GET", .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "200", "'" _ url _ "': 200")
        Do $$$AssertEquals(body, "<html>INDEX</html>", "'" _ url _ "': the index")
        Do $$$AssertEquals(type, "text/html; charset=utf-8", "'" _ url _ "': HTML")
        Do $$$AssertEquals($Get(headers("Cache-Control")), "no-cache", "'" _ url _ "': not cached")
        Do ..AssertSecurityHeaders(.headers, "'" _ url _ "'")
    }
}

/// A file that is not there, however the path is written, is 404 with an empty body, the no-store header, nosniff and the three
/// security headers, and a path whose last segment holds no dot is a route of the screen and answers the index.
Method TestAMissingFileAnswers404WithNoBody()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    For url = "/sign-in.json", "/x.js", "/old-ABCDEFGH.js", "/a/b/missing.css", "/../secret.txt" {
        Set body = ..Get(url, "GET", .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "404", url _ ": 404: " _ status)
        Do $$$AssertEquals(body, "", url _ ": an empty body")
        Do $$$AssertEquals($Get(headers("Cache-Control")), "no-store", url _ ": no-store")
        Do $$$AssertEquals($Get(headers("X-Content-Type-Options")), "nosniff", url _ ": nosniff")
        Do ..AssertSecurityHeaders(.headers, url _ " (404)")
    }
    Set body = ..Get("/x.js", "HEAD", .status, .type, .headers)
    Do $$$AssertEquals($Extract(status, 1, 3), "404", "HEAD: 404")
    Do ..AssertSecurityHeaders(.headers, "HEAD (404)")
    Do ..Put(..Web _ "x.js", "present")
    Set body = ..Get("/x.js", "GET", .status, .type, .headers)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the same name with the file there is 200")
    Do $$$AssertEquals(body, "present", "with the file's bytes")
}

Method TestAPathThatLeavesTheFolderNeverReadsOutsideIt()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    Set marker = "MARKER-" _ $Job
    For url = "/../secret.txt", "/%2e%2e/secret.txt", "/%2E%2E/secret.txt", "/a/../../secret.txt", "/..\secret.txt", "/../webevil/x.txt", "/./../secret.txt", "//..//secret.txt", "/" _ ..Base _ "secret.txt" {
        Set body = ..Get(url, "GET", .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "404", url _ ": 404, as for any file that is not there")
        Do $$$AssertEquals(body, "", url _ ": no body, so no file outside")
    }
    For url = "/../" _ marker, "/../" _ marker _ "/" {
        Set body = ..Get(url, "GET", .status, .type, .headers)
        Do $$$AssertEquals(body, "<html>INDEX</html>", url _ ": the index, not the file outside")
        Do $$$AssertTrue(body '[ marker, url _ ": the request is not reflected")
    }
}

Method TestTheContainmentCheckKeepsTheTrailingSeparator()
{
    Set folder = ..Web
    Do $$$AssertTrue(##class(OcuDocket.Api.ScreenFiles).Inside(folder, folder _ "a/b.js"), "a file in the folder is inside")
    Do $$$AssertNotTrue(##class(OcuDocket.Api.ScreenFiles).Inside(folder, ..Base _ "secret.txt"), "a file next to the folder is outside")
    Do $$$AssertNotTrue(##class(OcuDocket.Api.ScreenFiles).Inside(folder, ..Base _ "webevil/x.txt"), "a file in a sibling folder whose name starts with the folder's name is outside")
    Do $$$AssertEquals(##class(OcuDocket.Api.ScreenFiles).Resolve(folder, "/../webevil/x.txt"), "", "and a path to it resolves to no file")
}

Method TestAStatusThePlatformReportsAndAnyOtherMethodAreAnsweredWithNoBody()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).CallWithHeaders("OcuDocket.Api.ScreenFiles", "ReportHttpStatusCode", .status, .type, .headers, "404 Not Found")
    Do $$$AssertEquals($Extract(status, 1, 3), "404", "the reported status is answered")
    Do $$$AssertEquals(body, "", "with no body")
    Do ..AssertSecurityHeaders(.headers, "the reported status")
    Set body = ##class(OcuDocket.Test.Api.Capture).CallWithHeaders("OcuDocket.Api.ScreenFiles", "Http405", .status, .type, .headers)
    Do $$$AssertEquals($Extract(status, 1, 3), "405", "a refused method is 405")
    Do $$$AssertEquals(body, "", "with no body")
    Do $$$AssertEquals($Get(headers("Allow")), "GET, HEAD", "and names the methods it answers")
    Do ..AssertSecurityHeaders(.headers, "Http405")
}

Method TestNoIndexAnswers503WithNoBody()
{
    Do ..Put(..Web _ "main-ABCD1234.js", "console")
    For url = "/", "/main-ABCD1234.js", "/a/b" {
        Set body = ..Get(url, "GET", .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "503", url _ ": 503")
        Do $$$AssertEquals(body, "", url _ ": no body")
        Do $$$AssertEquals($Get(headers("Cache-Control")), "no-store", url _ ": no-store")
        Do ..AssertSecurityHeaders(.headers, url _ " (503)")
    }
    Set body = ..Get("/", "HEAD", .status, .type, .headers)
    Do $$$AssertEquals($Extract(status, 1, 3), "503", "HEAD: 503")
    Do ..AssertSecurityHeaders(.headers, "HEAD (503)")
}

Method TestAFailureAfterTheHeadersAnswers500WithNoStoreOnly()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    Do ..Put(..Web _ "main-ABCD1234.js", "console")
    Set body = ##class(OcuDocket.Test.Api.Capture).CallWithHeaders("OcuDocket.Test.Api.ScreenFilesFailing", "DispatchRequest", .status, .type, .headers, "/main-ABCD1234.js", "GET")
    Do $$$AssertEquals($Extract(status, 1, 3), "500", "500")
    Do $$$AssertEquals(body, "", "no body")
    Do $$$AssertEquals($Get(headers("Cache-Control")), "no-store", "no-store alone, not the file's year-long cache header")
    Do $$$AssertEquals($Get(headers("X-Content-Type-Options")), "nosniff", "nosniff once")
    Do ..AssertSecurityHeaders(.headers, "500")
}

Method TestEveryOtherMethodAnswers405WithNoBody()
{
    Do ..Put(..Web _ "index.html", "<html>INDEX</html>")
    For method = "POST", "PUT", "DELETE", "OPTIONS", "PATCH" {
        Set body = ..Get("/", method, .status, .type, .headers)
        Do $$$AssertEquals($Extract(status, 1, 3), "405", method _ ": 405")
        Do $$$AssertEquals(body, "", method _ ": no body")
        Do $$$AssertEquals($Get(headers("Allow")), "GET, HEAD", method _ ": the methods allowed")
        Do ..AssertSecurityHeaders(.headers, method)
    }
}

Method TestTheClassOpensNoSessionAllowsNoCorsHoldsNoRouteAndIsNoArea()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Api.ScreenFiles", "UseSession"), 0, "no server session")
    Do $$$AssertEquals($Parameter("OcuDocket.Api.ScreenFiles", "HandleCorsRequest"), 0, "no CORS")
    Set stream = ##class(%Dictionary.XDataDefinition).%OpenId("OcuDocket.Api.ScreenFiles||UrlMap").Data
    Set text = stream.Read(stream.Size)
    Do $$$AssertEquals($Length(text, "<Route "), 1, "no route: every request is answered before the map")
    Do $$$AssertNotTrue(##class(OcuDocket.Api.ScreenFiles).%Extends("OcuDocket.Api.Area"), "the router's area query cannot find it")
    Do $$$AssertEquals(##class(OcuDocket.Api.ScreenFiles).Folder(), ##class(OcuDocket.Core.Config).PackageFolder() _ "web/", "the folder is web/ in the package's folder")
}

}
