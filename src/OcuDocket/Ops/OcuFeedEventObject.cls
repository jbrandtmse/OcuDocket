/// The custom object that holds the weather feed's events of step 1: one record for each attempt of the weather service. The
/// outcome is good, no-answer, refused-connection or unreadable-answer. The instant (attemptedAt) is text in the form
/// OcuDocket.Core.Clock.Now() gives, YYYY-MM-DDTHH:MM:SSZ. The object is permanent on an instance.
Class OcuDocket.Ops.OcuFeedEventObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "1";

Parameter ObjectName = "OcuFeedEvent";

Parameter Description = "OcuDocket weather feed events, one record for each attempt of the weather service";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "attemptedAt", "dataType": "String", "maxLength": 20, "required": 1, "description": "The time of the attempt, as an ISO 8601 instant in UTC"},
  {"name": "outcome", "dataType": "String", "maxLength": 32, "required": 1, "description": "The outcome of the attempt, good, no answer, refused connection or an unreadable answer"}
]
}

}
