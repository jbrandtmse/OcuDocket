/// A command of the press helper: reads the full name of an account from the security tables, which only the change item's job
/// can read, and puts it on the press record, so the record shows who pressed. It changes nothing a reader sees.
Class OcuDocket.Flow.FullNameLookup Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

/// The name of the account.
Property Account As %String;

/// The id of the press record that shows the full name.
Property Target As %String;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set fullName = ..FullNameOf(..Account)
    If fullName = "" Quit $$$OK
    Quit ##class(OcuDocket.Store.Press).SetWho(..Target, fullName)
}

/// The full name of the account in the security tables, empty when the account has none or does not exist.
ClassMethod FullNameOf(account As %String) As %String
{
    New $Namespace
    If account = "" Quit ""
    Set $Namespace = "%SYS"
    If '##class(Security.Users).Exists(account) Quit ""
    Set sc = ##class(Security.Users).Get(account, .properties)
    If $$$ISERR(sc) Quit ""
    Quit $Get(properties("FullName"))
}

}
