/// Pins the transport switch of the web-job recycle (BridgeTest.RecycleWebJobs, through BridgeTest.CloseOn): a gateway manager
/// object sends its commands over the older transport (a plain HTTP request, an answer in a millisecond) when its Version names a
/// build below 1352, and over the newer one (an answer of #7913 after 5 seconds per attempt, which a gateway that holds many web jobs
/// gives) otherwise. CloseOn sets the Version to BridgeTest's Transport parameter, so the recycle takes the older transport. The test
/// takes the registry's first manager object (it is never saved, so changing it changes nothing on the instance), aims it at a port
/// where nothing listens so that no gateway is closed, and compares the answers: the newer transport's, the older transport's
/// (Version 0.0.0), and CloseOn's on a manager whose Version names the newer one. CloseOn without its Version assignment answers as
/// the newer transport (red), and a build whose transport no longer follows the Version answers the same for both (red). The newer
/// transport's two attempts take 10 seconds, so the class takes about 10 seconds. The recycle itself is pinned by
/// its source (TestTheWebJobRecycleClosesEachGatewayThroughCloseOn). STACK ONLY: it needs a web gateway in the registry, as a
/// stack's instance has.
Class OcuDocket.Test.Rules.RecycleTransportTest Extends %UnitTest.TestCase
{

/// A Version above the newer transport's first build.
Parameter NewerBuild = "0.0.9999";

/// A port where nothing listens.
Parameter ClosedPort = 1;

/// The error text of a status, or OK for an OK status.
ClassMethod TextOf(status As %Status) As %String
{
    Quit $Select($$$ISOK(status): "OK", 1: $System.Status.GetErrorText(status))
}

Method TestTheRecycleSendsItsCommandOverTheOlderTransport()
{
    Set managers = $SYSTEM.CSP.GetGatewayRegistry().GetGatewayMgrs("b")
    Do $$$AssertTrue(managers.Count() > 0, "the registry lists a web gateway")
    If managers.Count() = 0 Quit
    Set manager = managers.GetAt(1)
    Set manager.Server = "127.0.0.1", manager.IPAddress = "127.0.0.1", manager.Port = ..#ClosedPort
    Set manager.Version = "0.0.0"
    Set older = ..TextOf(manager.CloseConnections("*"))
    Do $$$AssertNotEquals(older, "OK", "nothing listens on the port, so the older transport answers an error")
    Set manager.Version = ..#NewerBuild
    Set newer = ..TextOf(manager.CloseConnections("*"))
    Do $$$AssertNotEquals(newer, older, "the newer transport answers differently from the older one: the Version decides the transport")
    Set manager.Version = ..#NewerBuild
    Set start = ##class(OcuDocket.Core.Clock).Ticks()
    Set recycle = ..TextOf(##class(OcuDocket.Test.Rules.BridgeTest).CloseOn(manager))
    Set elapsed = ##class(OcuDocket.Core.Clock).Ticks() - start
    Do $$$AssertEquals(recycle, older, "CloseOn answers as the older transport does, though the manager's Version named the newer one")
    Do $$$AssertTrue(elapsed < 5, "and answers at once, not after the newer transport's 5 seconds per attempt: " _ $FNumber(elapsed, "", 3) _ " s")
}

/// RecycleWebJobs closes each gateway through CloseOn and through nothing else, so that the Version switch applies to every close it
/// sends. It cannot be aimed at a closed port (the registry hands it its own manager objects), so its source is read, as
/// InstallerTest reads the source of StartItem.
Method TestTheWebJobRecycleClosesEachGatewayThroughCloseOn()
{
    Set stream = ##class(%Dictionary.MethodDefinition).%OpenId("OcuDocket.Test.Rules.BridgeTest||RecycleWebJobs").Implementation
    Set text = stream.Read(32000)
    Do $$$AssertTrue($Find(text, "..CloseOn(managers.GetAt(index))") > 0, "RecycleWebJobs closes each registry entry through CloseOn")
    Do $$$AssertEquals($Find(text, "CloseConnections("), 0, "and sends no close of its own, which would skip the Version switch")
}

}
