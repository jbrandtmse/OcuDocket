/// The one transport to the product's REST APIs: every call goes to the instance itself, over the loopback address, as the
/// service account whose user and password are in the interoperability credential CredentialsId. A 2xx answer returns its
/// parsed JSON. A 404 returns a status that carries the code not-found, and any other answer or a failure to send returns
/// one that carries internal (OcuDocket.Api.CodedError). The product's own message is never part of a returned status.
Class OcuDocket.Product.Client Extends %RegisteredObject
{

/// The id of the credential that holds the service account's user name and password.
Parameter CredentialsId = "OcuDocket Service";

/// The seconds a call may take.
Parameter Timeout = 30;

/// The path every product API call starts with, below the server's address.
Parameter Root = "/api/SC/";

/// Sends one call. The method is GET, POST, PUT, PATCH or DELETE, and the path is relative to the product's API root (for example
/// scdata/v1/productinventories). The body is a %DynamicObject or %DynamicArray, or empty. The parsed JSON answer of a 2xx call
/// is in reply (empty when the answer has no JSON body). httpCode is the HTTP code of the answer, 0 when none came.
ClassMethod Send(method As %String, path As %String, body As %DynamicAbstractObject = "", Output reply As %DynamicAbstractObject, Output httpCode As %Integer) As %Status
{
    Set reply = "", httpCode = 0
    Set sc = $$$OK
    Try {
        Set sc = ..Credentials(.user, .password)
        If $$$ISOK(sc) Set sc = ..Port(.port)
        If $$$ISOK(sc) {
            Set request = ##class(%Net.HttpRequest).%New()
            Set request.Server = "127.0.0.1"
            Set request.Port = port
            Set request.Timeout = ..#Timeout
            Set request.ContentType = "application/json"
            Do request.SetHeader("Authorization", "Basic " _ $SYSTEM.Encryption.Base64Encode(user _ ":" _ password))
            If $IsObject(body) Do request.EntityBody.Write($ZConvert(body.%ToJSON(), "O", "UTF8"))
            Set sendStatus = request.Send(method, ..#Root _ path)
            If $$$ISERR(sendStatus) {
                Set sc = ..Failure("internal")
            } Else {
                Set httpCode = request.HttpResponse.StatusCode
                If (httpCode >= 200) && (httpCode < 300) {
                    Set reply = ..Parse(request.HttpResponse.Data)
                } ElseIf httpCode = 404 {
                    Set sc = ..Failure("not-found")
                } Else {
                    Set sc = ..Failure("internal")
                }
            }
        }
    } Catch exception {
        Set sc = ..Failure("internal")
    }
    Quit sc
}

/// The credential's user and password. A missing credential is an internal failure.
ClassMethod Credentials(Output user As %String, Output password As %String) As %Status
{
    Set user = "", password = ""
    Set credential = ##class(Ens.Config.Credentials).%OpenId(..#CredentialsId)
    If '$IsObject(credential) Quit ..Failure("internal")
    Set user = credential.Username
    Set password = credential.Password
    Quit $Select((user = "") || (password = ""): ..Failure("internal"), 1: $$$OK)
}

/// The port of the instance's own web server, read from the instance's startup configuration in %SYS.
ClassMethod Port(Output port As %Integer) As %Status
{
    New $Namespace
    Set port = 0
    Set $Namespace = "%SYS"
    Set sc = ##class(Config.Startup).Get(.properties)
    If $$$ISERR(sc) Quit ..Failure("internal")
    Set port = +$Get(properties("WebServerPort"))
    Quit $Select(port > 0: $$$OK, 1: ..Failure("internal"))
}

/// The JSON of a response body, or empty when the body is empty or is not JSON.
ClassMethod Parse(data As %Stream.Object) As %DynamicAbstractObject
{
    Set parsed = ""
    Try {
        If $IsObject(data) && (data.Size > 0) Set parsed = {}.%FromJSON(data)
    } Catch {
        Set parsed = ""
    }
    Quit parsed
}

/// The status that carries a code of contract/codes.json.
ClassMethod Failure(code As %String) As %Status
{
    Quit ##class(OcuDocket.Api.CodedError).%New(code).AsStatus()
}

}
