/// The custom object that holds the weather readings of step 1: one record for each current reading or forecast hour of a
/// source. The source is weather-source or recorded-sample, and the reading type is current or forecast. Every instant
/// (readingHour, dataTime) is text in the form OcuDocket.Core.Clock.Now() gives, YYYY-MM-DDTHH:MM:SSZ, so the recorded
/// sample's file and its table agree. The humidity is a percent, whole or decimal, kept to two decimals (a Numeric of scale 2
/// rounds 93.456 to 93.46), so a value with more decimals reads back rounded. The object is permanent on an instance.
Class OcuDocket.Ops.OcuHumidityReadingObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "1";

Parameter ObjectName = "OcuHumidityReading";

Parameter Description = "OcuDocket humidity readings, one record for each current reading or forecast hour of a source";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "source", "dataType": "String", "maxLength": 16, "required": 1, "description": "The source of the reading, the weather source or the recorded sample"},
  {"name": "readingHour", "dataType": "String", "maxLength": 20, "required": 1, "description": "The hour the reading describes, as an ISO 8601 instant in UTC"},
  {"name": "humidity", "dataType": "Numeric", "required": 1, "description": "The relative humidity of that hour, in percent"},
  {"name": "readingType", "dataType": "String", "maxLength": 16, "required": 1, "description": "Whether it is a current reading or a forecast hour"},
  {"name": "dataTime", "dataType": "String", "maxLength": 20, "required": 1, "description": "The time of the data, the fetch time or the recorded time of the sample, as an ISO 8601 instant in UTC"}
]
}

}
