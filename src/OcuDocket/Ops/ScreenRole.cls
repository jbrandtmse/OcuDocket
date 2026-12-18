/// The role of the anonymous screen application: the read of the SC database, and nothing that writes.
Class OcuDocket.Ops.ScreenRole Extends OcuDocket.Ops.RoleDeclaration
{

Parameter Step = "0";

Parameter RoleName = "OcuDocket_Screen";

Parameter Description = "OcuDocket: what the screen's files are served with";

Parameter Resources = "%DB_SC:R";

}
