/// The custom object that holds the humid periods of step 1: one record for each storm warning candidate, and the head of a
/// candidate list (uid, kind, subject, state, issueUid, listedAt), so the installer waits until every candidate is listed
/// (CarriesHead). The writer builds the uid, at most 50 characters: the kind, two underscores, then the subject, so a
/// subject is compact (storm-warning__weather-source_20261211T0900Z is 44). The state is open, settled, confirmed,
/// withdrawn or failed, and the cause of a failure is action or product. Every instant (listedAt, start, dataTime) is text in
/// the form OcuDocket.Core.Clock.Now() gives, YYYY-MM-DDTHH:MM:SSZ. The storm warning's optional soft goods block is not
/// stored here: it is worked when the warning is read, from the engine function of step soft-goods when the scan finds it, so
/// that step adds no attribute to this object. Whether a period is under way is worked on read too. The object is permanent on
/// an instance.
Class OcuDocket.Ops.OcuHumidPeriodObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "1";

Parameter ObjectName = "OcuHumidPeriod";

Parameter Description = "OcuDocket humid periods, one record for each storm warning candidate, with the head of a candidate list";

Parameter CarriesHead As BOOLEAN = 1;

/// The candidates of the warnings plug-ins are its records.
Parameter CandidateGroups = "warnings";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "kind", "dataType": "String", "maxLength": 32, "required": 1, "description": "The kind of the candidate"},
  {"name": "subject", "dataType": "String", "maxLength": 48, "required": 1, "description": "The subject of the candidate, the source and the start of the humid period"},
  {"name": "state", "dataType": "String", "maxLength": 16, "required": 1, "description": "The state of the candidate, open, settled, confirmed, withdrawn or failed"},
  {"name": "issueUid", "dataType": "String", "maxLength": 64, "required": 0, "description": "The uid of the issue the product raised for the candidate"},
  {"name": "listedAt", "dataType": "String", "maxLength": 20, "required": 0, "description": "When the candidate was listed, as an ISO 8601 instant in UTC"},
  {"name": "cause", "dataType": "String", "maxLength": 16, "required": 0, "description": "The cause of a failure, action or product"},
  {"name": "source", "dataType": "String", "maxLength": 16, "required": 1, "description": "The source of the readings the period was worked from"},
  {"name": "start", "dataType": "String", "maxLength": 20, "required": 1, "description": "The first hour of the humid period, as an ISO 8601 instant in UTC"},
  {"name": "hours", "dataType": "Integer", "required": 1, "description": "The length of the humid period in hours"},
  {"name": "highest", "dataType": "Numeric", "required": 1, "description": "The highest relative humidity of the humid period, in percent"},
  {"name": "dataTime", "dataType": "String", "maxLength": 20, "required": 1, "description": "The time of the data the period was worked from, as an ISO 8601 instant in UTC"}
]
}

}
