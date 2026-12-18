/// The weather item: OcuDocket Weather, the 5-second timer that makes an attempt at the weather source when one is due
/// (OcuDocket.Flow.Weather). It is declared disabled, and the installer starts it (OcuDocket.Ops.AfterInstall).
Class OcuDocket.Ops.WeatherItem Extends OcuDocket.Ops.ProductionItemDeclaration
{

Parameter Step = "1";

Parameter ItemName = "OcuDocket Weather";

Parameter ItemClass = "OcuDocket.Flow.Weather";

Parameter PoolSize = 1;

Parameter Enabled = 0;

XData Settings [ MimeType = application/json ]
{
[{"target":"Adapter","name":"CallInterval","value":"5"}]
}

}
