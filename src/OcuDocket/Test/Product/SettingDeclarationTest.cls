/// Pins OcuDocket.Ops.SettingDeclaration on an installed instance of the install tier: a setting whose record is missing is
/// created with its default, a record that exists is left as it is (a value changed since the install stays), a repeat makes no
/// second record, and a refusal by the product stops the declaration and leaves no record. The probe declarations are made at
/// run time and removed again, and so is the record of each. Step 0 is always on, so the probes are the only declarations
/// these tests apply.
Class OcuDocket.Test.Product.SettingDeclarationTest Extends %UnitTest.TestCase
{

XData SettingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SettingDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter Key = "zz-setting-probe";
    Parameter Default = "7";
    }
}

/// A key of 60 characters: the product refuses a record whose uid is longer than 50 (a custom object's uid).
XData LongKeySource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SettingDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter Key = "kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk";
    Parameter Default = "7";
    }
}

/// A setting at a step that is off.
XData OffSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SettingDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter Key = "zz-setting-off";
    Parameter Default = "5";
    }
}

Parameter Probe = "OcuDocket.Test.Product.ZzSetting";

Parameter OffProbe = "OcuDocket.Test.Product.ZzSettingOff";

Parameter LongProbe = "OcuDocket.Test.Product.ZzSettingLong";

Method OnBeforeAllTests() As %Status
{
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "SettingSource", ..#Probe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Probe, text), "the probe declaration compiles")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "LongKeySource", ..#LongProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#LongProbe, text), "so does the probe with a key that is too long")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "OffSource", ..#OffProbe, "", "99")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#OffProbe, text), "and so does the probe at a step that is off")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..Clear()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#LongProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#OffProbe)
    Quit $$$OK
}

ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
}

/// Removes the probe's record, whatever its state.
ClassMethod Clear()
{
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), $Parameter(..#Probe, "Key"))
}

ClassMethod Value() As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..Path(), $Parameter(..#Probe, "Key"), .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

Method TestAMissingRecordIsCreatedWithTheDefault()
{
    Do ..Clear()
    Do $$$AssertEquals(..Value(), "<not-found>", "there is no record to begin with")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "the declaration applies")
    Do $$$AssertEquals(..Value(), "7", "the record holds the default")
    Do ..Clear()
}

Method TestARecordThatExistsIsLeftAsItIsAndNoSecondOneIsMade()
{
    Do ..Clear()
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "the first run applies")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), $Parameter(..#Probe, "Key"), {"settingValue": "9"}), "the value is changed")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "a repeat applies")
    Do $$$AssertEquals(..Value(), "9", "the changed value stays")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting WHERE uid = ?", $Parameter(..#Probe, "Key"))
    Do result.%Next()
    Do $$$AssertEquals(result.n, 1, "and there is one record of that key")
    Do ..Clear()
}

/// The defaults are the declared values as text, of the steps that are on only, and a declaration is listed whether or not it has
/// a record. That a record whose value was changed does not show is pinned by the repeat install of ci/install-tier.sh --ipm loaded.
Method TestDefaultsAreTheDeclaredValuesOfTheStepsThatAreOn()
{
    Set defaults = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Do $$$AssertEquals(defaults.%Get("minimum-days"), $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default") _ "", "minimum-days gives its Default as text")
    Do $$$AssertEquals(defaults.%GetTypeOf("minimum-days"), "string", "typed as a string")
    Do $$$AssertEquals(defaults.%Get($Parameter(..#Probe, "Key")), "7", "the probe's key appears with its default")
    Do $$$AssertEquals(defaults.%IsDefined($Parameter(..#OffProbe, "Key")), 0, "a probe at a step that is off does not")
    Do $$$AssertEquals(defaults.%IsDefined($Parameter(..#LongProbe, "Key")), 1, "a probe is listed whatever its record")
}

Method TestARefusalByTheProductStopsTheDeclarationAndLeavesNoRecord()
{
    Set sc = $ClassMethod(..#LongProbe, "Apply")
    Do $$$AssertStatusNotOK(sc, "the declaration stops when the product refuses the create")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "with the internal code")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting WHERE uid = ?", $Parameter(..#LongProbe, "Key"))
    Do result.%Next()
    Do $$$AssertEquals(result.n, 0, "and no record of that key exists")
}

}
