/// The storm warning's humidity threshold: the relative humidity, in percent, at which an hour is humid.
/// The value is whole percent, set at install and changed by no command.
Class OcuDocket.Ops.HumidityThresholdSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "1";

Parameter Key = "humidity-threshold";

Parameter Default = 90;

Parameter Place = 3;

/// The value as shown: the percent, with "relative humidity".
ClassMethod Shown(value As %String) As %String
{
    Quit ..Say(".value", {"value": (##class(OcuDocket.Text.Formatter).Humidity(value))})
}

}
