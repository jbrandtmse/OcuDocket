/// The storm warning's look ahead: the hours of the forecast the warning reads.
/// The value is whole hours, set at install and changed by no command.
Class OcuDocket.Ops.StormLookAheadSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "1";

Parameter Key = "storm-look-ahead";

Parameter Default = 48;

Parameter Place = 5;

/// The value as shown: the hours.
ClassMethod Shown(value As %String) As %String
{
    Quit ..Counted(value, "hour")
}

}
