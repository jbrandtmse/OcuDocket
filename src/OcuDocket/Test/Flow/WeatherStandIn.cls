/// A test helper, not a test: the stand-in of the National Weather Service for the weather service's tests. It is an HTTP server of
/// the Python standard library on a free loopback port, held in the XData Server, written to a scratch folder and started by
/// $ZF(-100, "/ASYNC") with the instance's own irispython. It reads its mode and its answers from files in that folder at each
/// request, and records each request (path, User-Agent, Accept) as a line of requests.log, so a test sets the mode (SetMode), the
/// bodies (SetBody) and reads the requests (Requests, Count). A request for a named body (forecast, stations or obs-<station>)
/// follows the mode of that name (SetPathMode) when one is set, else the global mode, so one station can fail while the others
/// answer; Start gives each run its own empty folder, and ClearPathModes forgets every per-name mode. The modes are good (the bodies), hold (accepts and never answers),
/// unreadable (200 with a body that is not JSON), 403, 429, 503, 503-then-good (each path answers 503 for its first request, then
/// the bodies) and 404. The bodies are forecast, stations and an observation for each station (SetBody("obs-KCXY", ...)). It
/// stops when Stop writes its stop file, and in any case after 6000 waits of 0.2 seconds (about 20 minutes; it reads no clock),
/// and a held request ends the same way. STACK ONLY, NEVER A DEVELOPMENT SLOT: it starts a
/// process. A request to a refused connection is the address Refused (nothing listens on port 9).
Class OcuDocket.Test.Flow.WeatherStandIn Extends %RegisteredObject
{

/// The address of a port nothing listens on.
Parameter Refused = "http://127.0.0.1:9";

XData Server [ MimeType = text/plain ]
{
import http.server
import json
import os
import sys
import threading
import time

folder = sys.argv[1]
POLLS = 6000


def read(name, default=""):
    try:
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            return handle.read()
    except OSError:
        return default


def body_name(path):
    if path == "/gridpoints/CTP/109,38":
        return "forecast"
    if path == "/gridpoints/CTP/109,38/stations":
        return "stations"
    parts = path.split("/")
    if len(parts) == 5 and parts[1] == "stations" and parts[3] == "observations" and parts[4] == "latest":
        return "obs-" + parts[2]
    return None


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        log = os.path.join(folder, "requests.log")
        before = [json.loads(line)["path"] for line in read("requests.log").split("\n") if line]
        with open(log, "a", encoding="utf-8") as handle:
            handle.write(json.dumps({"path": self.path, "agent": self.headers.get("User-Agent", ""), "accept": self.headers.get("Accept", "")}) + "\n")
        name = body_name(self.path)
        mode = read("mode-" + name, "").strip() if name else ""
        if not mode:
            mode = read("mode", "good").strip()
        first = self.path not in before
        if mode == "hold":
            for _ in range(POLLS):
                if os.path.exists(os.path.join(folder, "stop")):
                    break
                time.sleep(0.2)
            return
        if mode in ("403", "429", "503") or (mode == "503-then-good" and first):
            self.send_response(int(mode[:3]))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if mode == "404":
            self.send_response(404)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        text = "this is not json" if mode == "unreadable" else (read("body-" + name, None) if name else None)
        if text is None:
            self.send_response(404)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        data = text.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/geo+json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
server.daemon_threads = True
with open(os.path.join(folder, "port.part"), "w", encoding="utf-8") as handle:
    handle.write(str(server.server_address[1]))
os.replace(os.path.join(folder, "port.part"), os.path.join(folder, "port"))


def watch():
    for _ in range(POLLS):
        if os.path.exists(os.path.join(folder, "stop")):
            break
        time.sleep(0.2)
    server.shutdown()


threading.Thread(target=watch, daemon=True).start()
server.serve_forever()
}

/// Starts the stand-in in a new scratch folder (named by the job and a GUID, so no earlier run's files are in it) and waits up to
/// 15 seconds for its port. The mode starts as good, with no bodies.
ClassMethod Start() As %Status
{
    Do ..Stop()
    Set folder = ##class(%File).NormalizeDirectory("/tmp/ocd-weather-standin-" _ $Job _ "-" _ $Extract($Translate($System.Util.CreateGUID(), "-"), 1, 12))
    Do ##class(%File).CreateDirectoryChain(folder)
    For name = "port", "port.part", "stop", "requests.log", "mode" {
        Do ##class(%File).Delete(folder _ name)
    }
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Server").Data
    Do ..Write(folder _ "server.py", stream.Read(stream.Size))
    Set ^||OcuDocketStandIn = folder
    Set python = $System.Util.BinaryDirectory() _ "irispython"
    Set started = $ZF(-100, "/ASYNC", python, folder _ "server.py", folder)
    If started '= 0 Quit $$$ERROR($$$GeneralError, "The stand-in did not start: " _ started)
    For tries = 1:1:75 {
        If ##class(%File).Exists(folder _ "port") Quit
        Hang 0.2
    }
    If '##class(%File).Exists(folder _ "port") Quit $$$ERROR($$$GeneralError, "The stand-in did not answer with its port within 15 seconds.")
    Quit $$$OK
}

/// The address of the running stand-in, http://127.0.0.1:<port>, or empty when none runs.
ClassMethod Address() As %String
{
    Set folder = $Get(^||OcuDocketStandIn)
    If (folder = "") || '##class(%File).Exists(folder _ "port") Quit ""
    Quit "http://127.0.0.1:" _ $ZStrip(..Read(folder _ "port"), "<>W")
}

/// Sets the mode of the stand-in.
ClassMethod SetMode(mode As %String)
{
    Do ..Write($Get(^||OcuDocketStandIn) _ "mode", mode)
}

/// Sets the mode of the stand-in for one named body (forecast, stations or obs-<station>), read before the global mode. An empty
/// mode takes the per-name mode away.
ClassMethod SetPathMode(name As %String, mode As %String)
{
    Do ..Write($Get(^||OcuDocketStandIn) _ "mode-" _ name, mode)
}

/// Forgets every per-name mode.
ClassMethod ClearPathModes()
{
    Set folder = $Get(^||OcuDocketStandIn)
    If folder = "" Quit
    Set files = ##class(%ResultSet).%New("%File:FileSet")
    Do files.Execute(folder, "mode-*")
    While files.Next() {
        Do ##class(%File).Delete(files.Get("Name"))
    }
}

/// Sets the body the stand-in serves for the name: forecast, stations, or obs-<station>.
ClassMethod SetBody(name As %String, text As %String)
{
    Do ..Write($Get(^||OcuDocketStandIn) _ "body-" _ name, text)
}

/// Forgets the requests recorded so far.
ClassMethod Forget()
{
    Do ..Write($Get(^||OcuDocketStandIn) _ "requests.log", "")
}

/// The requests recorded, in order, as an array of {path, agent, accept}.
ClassMethod Requests() As %DynamicArray
{
    Set found = []
    Set text = ..Read($Get(^||OcuDocketStandIn) _ "requests.log")
    For i = 1:1:$Length(text, $Char(10)) {
        Set line = $Piece(text, $Char(10), i)
        If line '= "" Do found.%Push({}.%FromJSON(line))
    }
    Quit found
}

/// How many requests for the path were recorded.
ClassMethod Count(path As %String) As %Integer
{
    Set count = 0
    Set iterator = ..Requests().%GetIterator()
    While iterator.%GetNext(.index, .request) {
        If request.path = path Set count = count + 1
    }
    Quit count
}

/// Asks the stand-in to stop by writing its stop file, waits one second, and forgets its folder. Nothing happens when none runs.
ClassMethod Stop()
{
    Set folder = $Get(^||OcuDocketStandIn)
    If folder = "" Quit
    Do ..Write(folder _ "stop", "stop")
    Hang 1
    Kill ^||OcuDocketStandIn
}

/// The text of the file, empty when it does not exist.
ClassMethod Read(file As %String) As %String [ Private ]
{
    If '##class(%File).Exists(file) Quit ""
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set stream.Filename = file
    Quit stream.Read(stream.Size)
}

/// Writes the text to the file, replacing it.
ClassMethod Write(file As %String, text As %String) [ Private ]
{
    Do ##class(%File).Delete(file)
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set stream.Filename = file
    Do stream.Write(text)
    Do stream.%Save()
}

}
