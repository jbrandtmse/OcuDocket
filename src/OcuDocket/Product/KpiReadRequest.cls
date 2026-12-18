/// The request that the KPI gate sends to the KPI reader: the reads of one call, as JSON text of an array of {name, dimension}.
Class OcuDocket.Product.KpiReadRequest Extends Ens.Request
{

Parameter RESPONSECLASSNAME = "OcuDocket.Product.KpiReadReply";

Property Reads As %String(MAXLEN = "");

}
