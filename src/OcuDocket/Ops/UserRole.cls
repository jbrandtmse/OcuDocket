/// The role of every account that may use the API. It holds the resource that the API's application names, and the portal
/// resource, so that an OcuDocket account opens the dashboards' pages and nothing else of the portal.
Class OcuDocket.Ops.UserRole Extends OcuDocket.Ops.RoleDeclaration
{

Parameter Step = "0";

Parameter RoleName = "OcuDocket_User";

Parameter Description = "OcuDocket: may use the API";

Parameter Resources = "OcuDocket_Api:U,%Ens_Portal:U";

Parameter ResourceName = "OcuDocket_Api";

Parameter ResourceDescription = "OcuDocket API: held only by OcuDocket_User";

}
