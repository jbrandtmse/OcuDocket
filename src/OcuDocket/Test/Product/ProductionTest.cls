/// Pins OcuDocket.Product.Production and OcuDocket.Ops.ProductionItemDeclaration on an installed instance of the install tier: a
/// probe item (disabled, a pass-through file operation), declared at run time and applied twice, is in the production's
/// configuration exactly once, while the product's production class, its definition and its time of change stay as they were. The
/// probe item and the probe declaration are removed again.
Class OcuDocket.Test.Product.ProductionTest Extends %UnitTest.TestCase
{

XData ItemSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.ProductionItemDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ItemName = "OcuDocket ZzProbe";
    Parameter ItemClass = "EnsLib.File.PassthroughOperation";
    Parameter Enabled = 0;
    XData Settings [ MimeType = application/json ]
    {
    [
      {"target": "Adapter", "name": "FilePath", "value": "/tmp/ocdzzprobe/"}
    ]
    }
    }
}

Parameter Declaration = "OcuDocket.Test.Product.ZzItem";

Parameter Item = "OcuDocket ZzProbe";

Method OnBeforeAllTests() As %Status
{
    Do ..RemoveItem()
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ItemSource", ..#Declaration, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Declaration, text), "the probe declaration compiles")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ..RemoveItem()
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..RemoveItem()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Declaration)
    Quit $$$OK
}

/// Takes the item of the name (the probe item by default) out of the configuration, as often as it is there.
ClassMethod RemoveItem(name As %String = {..#Item})
{
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    If '$IsObject(production) Quit
    For i = production.Items.Count():-1:1 {
        If production.Items.GetAt(i).Name = name Do production.RemoveItem(production.Items.GetAt(i))
    }
    Do production.%Save()
}

/// How many items of the probe's name the configuration holds.
ClassMethod Count() As %Integer
{
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    Set count = 0
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = ..#Item Set count = count + 1
    }
    Quit count
}

/// The product's production class as the dictionary holds it: the definition XData's text and the class's time of change.
ClassMethod ClassState() As %String
{
    Set stream = ##class(%Dictionary.XDataDefinition).%OpenId("SC.Core.BP.SCDefaultProduction||ProductionDefinition").Data
    Set text = stream.Read(stream.Size)
    Set changed = ##class(%Dictionary.ClassDefinition).%OpenId("SC.Core.BP.SCDefaultProduction").TimeChanged
    Quit $System.Encryption.Base64Encode($System.Encryption.SHA1Hash(text)) _ "|" _ $Length(text) _ "|" _ changed
}

Method TestAProbeItemIsAddedOnceToTheConfigurationAndTheClassIsNotChanged()
{
    Set before = ..ClassState()
    Do $$$AssertEquals(..Count(), 0, "the probe item is not there")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies")
    Do $$$AssertEquals(..Count(), 1, "the item is in the configuration")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "a second run passes")
    Do $$$AssertEquals(..Count(), 1, "and adds no second item")
    Do $$$AssertEquals(..ClassState(), before, "the product's production class, its definition and its time of change are unchanged")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).HasItem(..#Item), "HasItem finds it")
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = ..#Item Set item = production.Items.GetAt(i)
    }
    Do $$$AssertEquals(item.Enabled, 0, "the item is disabled")
    Do $$$AssertEquals(item.PoolSize, 1, "with one job")
    Do $$$AssertEquals(item.ClassName, "EnsLib.File.PassthroughOperation", "of the declared class")
    Do $$$AssertEquals(item.Settings.Count(), 1, "and its declared setting")
    Do $$$AssertEquals(item.Settings.GetAt(1).Name _ "=" _ item.Settings.GetAt(1).Value, "FilePath=/tmp/ocdzzprobe/", "which is the declared one")
}

Method TestAnItemAddedBeforeIsLeftAsItIs()
{
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies")
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = ..#Item Set production.Items.GetAt(i).PoolSize = 2
    }
    Do production.%Save()
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "a run over the changed item passes")
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = ..#Item Set pool = production.Items.GetAt(i).PoolSize
    }
    Do $$$AssertEquals(pool, 2, "the item keeps what was changed")
    Do $$$AssertEquals(..Count(), 1, "and there is still one")
}

Method TestItemSettingsAreSetOnAnItemTheConfigurationHoldsAndNotOtherwise()
{
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration adds the probe item")
    Set before = ..ClassState()
    Set sc = ##class(OcuDocket.Product.Production).SetItemSettings(..#Item, [{"target":"Adapter", "name":"FilePath", "value":"/tmp/ocdzzchanged/"}])
    Do $$$AssertStatusOK(sc, "a value is set")
    Do $$$AssertEquals(..SettingValue("FilePath"), "/tmp/ocdzzchanged/", "the value changed")
    Do $$$AssertEquals(..SettingCount(), 1, "and the item still holds one setting")
    Set sc = ##class(OcuDocket.Product.Production).SetItemSettings(..#Item, [{"target":"Adapter", "name":"FilePath", "value":"/tmp/ocdzzchanged/"}])
    Do $$$AssertStatusOK(sc, "a repeat passes")
    Do $$$AssertEquals(..SettingValue("FilePath"), "/tmp/ocdzzchanged/", "and leaves the value")
    Do $$$AssertEquals(..SettingCount(), 1, "and adds no second setting")
    Set sc = ##class(OcuDocket.Product.Production).SetItemSettings(..#Item, [{"target":"Adapter", "name":"FileSpec", "value":"*.zz"}])
    Do $$$AssertStatusOK(sc, "a setting the item lacks is added")
    Do $$$AssertEquals(..SettingValue("FileSpec"), "*.zz", "with its value")
    Do $$$AssertEquals(..SettingValue("FilePath"), "/tmp/ocdzzchanged/", "and the other setting stays")
    Do $$$AssertEquals(..SettingCount(), 2, "so the item holds two")
    Set sc = ##class(OcuDocket.Product.Production).SetItemSettings("OcuDocket ZzNoSuchItem", [{"target":"Adapter", "name":"FilePath", "value":"x"}])
    Do $$$AssertStatusNotOK(sc, "an item the configuration does not hold is refused")
    Do $$$AssertEquals(..Count(), 1, "and the probe item is still there once")
    Do $$$AssertEquals(..ClassState(), before, "the product's production class is unchanged by the settings written")
}

/// How many settings the probe item holds.
ClassMethod SettingCount() As %Integer
{
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    Set count = 0
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = ..#Item Set count = production.Items.GetAt(i).Settings.Count()
    }
    Quit count
}

/// The value of a setting of the probe item, empty when it holds none.
ClassMethod SettingValue(name As %String) As %String
{
    Set production = ##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction")
    Set value = ""
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name '= ..#Item Continue
        Set item = production.Items.GetAt(i)
        For j = 1:1:item.Settings.Count() {
            If item.Settings.GetAt(j).Name = name Set value = item.Settings.GetAt(j).Value
        }
    }
    Quit value
}

Method TestAnItemTheConfigurationDoesNotHoldIsNeitherStoppedNorRestarted()
{
    Set before = ..ClassState()
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Production).StopItem("OcuDocket ZzNoSuchItem", 1), "stopping an item the configuration does not hold is refused")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Production).RestartItem("OcuDocket ZzNoSuchItem", 1), "and so is restarting it")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).HasItem("OcuDocket ZzNoSuchItem"), "the item is not added by either")
    Do $$$AssertEquals(..ClassState(), before, "and the product's production class is unchanged")
}

}
