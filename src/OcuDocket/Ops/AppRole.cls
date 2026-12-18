/// The application role: what the API's own code needs to read and write the SC database: press records and the queue of the change item.
Class OcuDocket.Ops.AppRole Extends OcuDocket.Ops.RoleDeclaration
{

Parameter Step = "0";

Parameter RoleName = "OcuDocket_App";

Parameter Description = "OcuDocket: what the API's code reads and writes";

Parameter Resources = "%DB_SC:RW";

}
