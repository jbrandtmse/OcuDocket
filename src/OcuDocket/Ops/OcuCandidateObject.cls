/// The custom object that holds the decisions and jobs of step 2a: one record for each candidate of a kinds or jobs plug-in, and
/// the head of a candidate list (uid, kind, subject, state, issueUid, listedAt), so the installer waits until every candidate is
/// listed (CarriesHead). The head and the cause are the six attributes of OcuHumidPeriodObject, written out here because a
/// permanent shape is declared literally. The writer builds the uid, at most 50 characters: the kind, two underscores, then the
/// subject (a decision's subject is all, the uid of a part, or another subject its kind gives). The state is open, settled,
/// confirmed, withdrawn or failed, and the cause of a failure is action or product. Every instant (listedAt) is text in the form
/// OcuDocket.Core.Clock.Now() gives, YYYY-MM-DDTHH:MM:SSZ.
///
/// The one attribute detail holds everything else that the record needs to be served as it stood: the facts, options and figures of
/// the candidate as message keys and typed numbers in one canonical JSON text (ocudocket.items:fields makes it, and
/// OcuDocket.Flow.Shape reads it). Rows are never stored: they are worked again when read (AD-27), and the text of a sentence is
/// rendered from its key when the record is served. So a kind or a job adds no attribute to this object. The object is permanent
/// on an instance.
Class OcuDocket.Ops.OcuCandidateObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "2a";

Parameter ObjectName = "OcuCandidate";

Parameter Description = "OcuDocket decisions and jobs, one record for each candidate, with the head of a candidate list";

Parameter CarriesHead As BOOLEAN = 1;

/// The candidates of the kinds and jobs plug-ins are its records.
Parameter CandidateGroups = "kinds jobs";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "kind", "dataType": "String", "maxLength": 32, "required": 1, "description": "The kind of the candidate"},
  {"name": "subject", "dataType": "String", "maxLength": 48, "required": 1, "description": "The subject of the candidate, all, the uid of a part, or another subject its kind gives"},
  {"name": "state", "dataType": "String", "maxLength": 16, "required": 1, "description": "The state of the candidate, open, settled, confirmed, withdrawn or failed"},
  {"name": "issueUid", "dataType": "String", "maxLength": 64, "required": 0, "description": "The uid of the issue the product raised for the candidate"},
  {"name": "listedAt", "dataType": "String", "maxLength": 20, "required": 0, "description": "When the candidate was listed, as an ISO 8601 instant in UTC"},
  {"name": "cause", "dataType": "String", "maxLength": 16, "required": 0, "description": "The cause of a failure, action or product"},
  {"name": "detail", "dataType": "String", "maxLength": 32000, "required": 1, "description": "The facts, options and figures of the candidate as message keys and numbers, in JSON"}
]
}

}
