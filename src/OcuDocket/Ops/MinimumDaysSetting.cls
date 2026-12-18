/// The minimum number of days, whole days: the setting the screen's Settings view changes. The first value is 21.
Class OcuDocket.Ops.MinimumDaysSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "0";

Parameter Key = "minimum-days";

Parameter Default = 21;

Parameter Place = 1;

/// The value as shown: the days, and for 0 the days with "pack until expiry".
ClassMethod Shown(value As %String) As %String
{
    Set counted = ..Counted(value, "day")
    If +value = 0 Quit ..Say(".until-expiry", {"days": (counted)})
    Quit counted
}

}
