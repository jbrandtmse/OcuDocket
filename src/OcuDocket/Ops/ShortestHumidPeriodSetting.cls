/// The storm warning's shortest humid period: the fewest hours in a row that make a humid period.
/// The value is whole hours, set at install and changed by no command.
Class OcuDocket.Ops.ShortestHumidPeriodSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "1";

Parameter Key = "shortest-humid-period";

Parameter Default = 12;

Parameter Place = 4;

/// The value as shown: the hours, with "in a row".
ClassMethod Shown(value As %String) As %String
{
    Quit ..Say(".value", {"value": (..Counted(value, "hour"))})
}

}
