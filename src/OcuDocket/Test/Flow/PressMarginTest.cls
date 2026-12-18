/// Pins the margin of a press's answer under the web gateway's timeout, the one the Deadline of OcuDocket.Flow.Press has to leave
/// once the parts outside the Deadline are counted. The gateway counts from the arrival of the request, so the latest answer of Run
/// comes BeforeWrite + Deadline + RunOvershoot seconds after it. RunOvershoot is the 2 seconds that Run may exceed its Deadline by
/// (ChangesTest asserts it with a deadline of 3 and an answer within 5). BeforeWrite is the time from the arrival of the request to
/// the press record's write, 1 second: the longest measured is about 0.3 s, on a hosted runner (an Approve queued behind the slowest
/// reconcile answered 41.709 s after it was sent, against 41.412 s from the record's write to the outcome, a difference that also
/// holds the tail after the outcome). The 10 seconds that PressTest keeps between the Deadline and the timeout is the margin of the
/// Deadline itself; this class pins the margin of the answer. It needs an instance whose web gateway keeps its CSP.ini under the
/// install directory (csp/bin), as a stack's does, and nothing else.
Class OcuDocket.Test.Flow.PressMarginTest Extends %UnitTest.TestCase
{

/// The seconds from the arrival of a request to the press record's write that the margin allows for.
Parameter BeforeWrite = 1;

/// The seconds by which Run may exceed its Deadline.
Parameter RunOvershoot = 2;

Method TestTheLatestAnswerOfARunIsUnderTheWebGatewaysTimeout()
{
    Set timeout = ##class(OcuDocket.Test.Flow.PressTest).GatewayTimeout()
    Do $$$AssertTrue(timeout > 0, "the gateway's CSP.ini holds a Server_Response_Timeout")
    Set deadline = $Parameter("OcuDocket.Flow.Press", "Deadline")
    Set latest = ..#BeforeWrite + deadline + ..#RunOvershoot
    Do $$$AssertTrue(latest < timeout, "the latest answer, " _ ..#BeforeWrite _ " + " _ deadline _ " + " _ ..#RunOvershoot _ " = " _ latest _ " seconds after the request arrived, is under the gateway's " _ timeout)
}

}
