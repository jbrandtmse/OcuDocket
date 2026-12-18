/// The on-time share, in whole percent, below which a supplier is unreliable: a supplier whose on-time deliveries over its
/// delivered shipments are below this share has its lines on order named by the move suppliers decision. The value is set at install
/// and changed by no command. The kind (python/ocudocket/kinds/move_suppliers.py) reads it from the context's settings, so a value
/// set at install changes the decision. The words of the row are the catalog entries move-suppliers.setting.name, .affects and
/// .value of OcuDocket.Text.MoveSuppliers, through CatalogKeys. With the step 3 off the setting is not declared and no record is
/// created.
Class OcuDocket.Ops.UnreliableShareSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "3";

Parameter Key = "unreliable-share";

Parameter Default = 75;

Parameter Place = 7;

Parameter CatalogKeys = "move-suppliers.setting";

}
