/// A test helper, not a test: calls a class method with a %request and a %response of its own and its output going to a
/// temporary file, and returns what was written. It restores the device and closes the file, even when the call throws.
Class OcuDocket.Test.Api.Capture Extends %RegisteredObject
{

/// The text the call to target.method(args) wrote. The HTTP status and the content type it left on the response are
/// returned in httpStatus and contentType. An exception the call throws is thrown again after the device is restored.
ClassMethod Call(target As %String, method As %String, Output httpStatus As %String, Output contentType As %String, args...) As %String
{
    Quit ..CallWithHeaders(target, method, .httpStatus, .contentType, .headers, args...)
}

/// Call, and the headers the call set on the response, in headers(<name as set>) = value.
ClassMethod CallWithHeaders(target As %String, method As %String, Output httpStatus As %String, Output contentType As %String, Output headers As %String, args...) As %String
{
    New %request, %response
    Kill headers
    Set %request = ##class(%CSP.Request).%New()
    Set %response = ##class(%CSP.Response).%New()
    Set path = ##class(%File).TempFilename("json")
    Set old = $IO
    Open path:"NWS":5
    If '$Test {
        Do ##class(%File).Delete(path)
        Throw ##class(%Exception.General).%New("OcuDocket.Test.Api.Capture", 5001, , "the capture file did not open")
    }
    Set thrown = ""
    Use path
    Try {
        Do $ClassMethod(target, method, args...)
    } Catch exception {
        Set thrown = exception
    }
    Use old
    Close path
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(path)
    Set body = $Select(stream.Size > 0: stream.Read(stream.Size), 1: "")
    Kill stream
    Do ##class(%File).Delete(path)
    Set httpStatus = %response.Status
    Set contentType = %response.ContentType
    Set key = ""
    For {
        Set key = $Order(%response.Headers(key))
        If key = "" Quit
        Set name = $Get(%response.Headers(key, 0), key)
        Set headers(name) = %response.Headers(key)
    }
    If $IsObject(thrown) Throw thrown
    Quit body
}

/// The text a dispatch of the call through the router wrote: the body, with the HTTP status and content type. A request body (the
/// text of a JSON document, sent as UTF-8) and the value of the X-OcuDocket-Channel header are optional.
ClassMethod Dispatch(url As %String, method As %String, Output httpStatus As %String, Output contentType As %String, requestBody As %String = "", channel As %String = "") As %String
{
    Quit ..Call("OcuDocket.Test.Api.Capture", "Request", .httpStatus, .contentType, url, method, requestBody, channel)
}

/// The dispatch of the call with the request body and the channel header set on the request that Call made. Only Dispatch calls it.
ClassMethod Request(url As %String, method As %String, requestBody As %String, channel As %String)
{
    If requestBody '= "" {
        Set stream = ##class(%CSP.BinaryStream).%New()
        Do stream.Write($ZConvert(requestBody, "O", "UTF8"))
        Do stream.Rewind()
        Set %request.Content = stream
    }
    If channel '= "" Do %request.InsertCgiEnv(##class(OcuDocket.Flow.Press).#ChannelHeader, channel)
    Do ##class(OcuDocket.Api.Router).DispatchRequest(url, method)
}

}
