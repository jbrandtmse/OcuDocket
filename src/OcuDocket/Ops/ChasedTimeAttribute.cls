/// The attribute that marks a supplier shipment as chased: ocuChasedTime on the product's SupplyShipment, the instant (UTC) at which
/// a plan set it (the Approve of a short today decision, or a chase job's). The shipment is the product's own object, so this
/// declaration only adds the attribute (it creates no object). After the install only the executor writes it, with the plan's @now;
/// the readers give it as ChasedTime.
/// AttributeName is the one name that ObjectScript code uses; the constant SQL statements and the Python readers hold the literal.
Class OcuDocket.Ops.ChasedTimeAttribute Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "0";

Parameter ObjectName = "SupplyShipment";

Parameter Description = "The shipments of suppliers, which the product holds";

/// The attribute's name: its declared name in the XData.
Parameter AttributeName = "ocuChasedTime";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "ocuChasedTime", "dataType": "String", "maxLength": 20, "required": 0, "description": "The time the shipment was marked chased, an instant in UTC"}
]
}

}
