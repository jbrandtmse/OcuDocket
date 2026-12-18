/// The large amount, in dollars with two places: an option or a job whose amount is at or above it asks first (Approve and Confirm
/// open a second step), unless it is a leave-as-is option. OcuDocket.Flow.Shape reads it from the context's settings and falls back
/// to this default. The first value is 10000.00. The text is a string on purpose: a number would lose its cents.
Class OcuDocket.Ops.LargeAmountSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "2a";

Parameter Key = "large-amount";

Parameter Default = "10000.00";

Parameter Place = 6;

/// The value as shown: dollars with cents.
ClassMethod Shown(value As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Money(value)
}

}
