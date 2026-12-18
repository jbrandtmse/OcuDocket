/// Pins the soft goods categories setting (OcuDocket.Ops.SoftGoodsCategoriesSetting) on an installed instance of a stack: with the
/// step soft-goods on, the installer's settings rank (Core.Declaration.Run(7, 7)) creates the record soft-goods-categories with the
/// declaration's Default, a repeat leaves a changed value and makes no second record, and the settings area lists the row (name,
/// value as Shown, not changeable); with the step off the setting is not declared, the declaration is not loaded and the rank
/// creates no record; and exactly one compiled setting declaration holds the key. The names of the value are split and joined by
/// Names and Joined. It changes the install's record of the steps and the setting's record for the length of each test and puts both
/// back, deleting the other setting records a test's settings rank created, so it runs on the stacks of the install tier and never on
/// a development slot.
Class OcuDocket.Test.Ops.SoftGoodsSettingTest Extends %UnitTest.TestCase
{

Parameter Setting = "OcuDocket.Ops.SoftGoodsCategoriesSetting";

/// The steps that switch the setting on, and the steps without it. Step 2a is the settings area's and step 1 holds the words
/// that Shown uses.
Parameter StepsOn = "0 1 2a soft-goods";

Parameter StepsOff = "0 1 2a";

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||SoftGoodsSettingConfig, ^||SoftGoodsSettingRecord, ^||SoftGoodsSettingUids
    Merge ^||SoftGoodsSettingConfig = ^OcuDocket.Config
    Set value = ..Value()
    If $Extract(value) '= "<" Set ^||SoftGoodsSettingRecord = value
    If ..Uids(.uids) {
        Merge ^||SoftGoodsSettingUids = uids
        Set ^||SoftGoodsSettingUids = 1
    }
    Quit $$$OK
}

/// Puts back the install's record of the steps and the setting's record, then deletes every other setting record the test's
/// settings rank created (the records of the other settings its steps declare), when both listings of the records could be read.
Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||SoftGoodsSettingConfig
    If $Data(^||SoftGoodsSettingRecord) {
        If ..Value() '= ^||SoftGoodsSettingRecord Do ..Put(^||SoftGoodsSettingRecord)
    } Else {
        Do ..Clear()
    }
    If $Get(^||SoftGoodsSettingUids) && ..Uids(.uids) {
        Set uid = ""
        For {
            Set uid = $Order(uids(uid))
            Quit:uid=""
            If '$Data(^||SoftGoodsSettingUids(uid)) Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), uid)
        }
    }
    Kill ^||SoftGoodsSettingConfig, ^||SoftGoodsSettingRecord, ^||SoftGoodsSettingUids
    Quit $$$OK
}

/// The uids of the setting records, as the subscripts of uids; 0 when the records cannot be listed.
ClassMethod Uids(Output uids) As %Boolean
{
    Kill uids
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.OcuSetting")
    If result.%SQLCODE < 0 Quit 0
    While result.%Next() {
        If result.uid '= "" Set uids(result.uid) = ""
    }
    Quit 1
}

ClassMethod Key() As %String
{
    Quit $Parameter(..#Setting, "Key")
}

ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
}

/// The record's value, or <code> when there is no record.
ClassMethod Value() As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..Path(), ..Key(), .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

/// Removes the record, whatever its state.
ClassMethod Clear()
{
    Do ##class(OcuDocket.Product.DataApi).Delete(..Path(), ..Key())
}

/// Sets the record's value, creating the record when there is none.
ClassMethod Put(value As %String)
{
    If $Extract(..Value()) = "<" {
        Do ##class(OcuDocket.Product.DataApi).Create(..Path(), {"uid":(..Key()), "settingValue":(value)}, .reply)
    } Else {
        Do ##class(OcuDocket.Product.DataApi).Update(..Path(), ..Key(), {"settingValue":(value)})
    }
}

/// How many records hold the key.
ClassMethod Count() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting WHERE uid = ?", ..Key())
    Do result.%Next()
    Quit +result.n
}

/// 1 when the class is among the loaded setting declarations (those whose step is on).
ClassMethod IsLoaded() As %Boolean
{
    Set found = 0
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.SettingDeclaration")
    Set iterator = loaded.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If class = ..#Setting Set found = 1
    }
    Quit found
}

/// An install has ended on the instance, so that the data API answers.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance")
}

Method TestAMissingRecordIsCreatedByTheSettingsRankWithTheDefault()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = ..#StepsOn
    Do ..Clear()
    Do $$$AssertEquals(..Value(), "<not-found>", "there is no record to begin with")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(7, 7), "the settings rank runs")
    Do $$$AssertEquals(..Value(), $Parameter(..#Setting, "Default"), "the record is read back with the declaration's Default")
    Do $$$AssertEquals(..Count(), 1, "and there is one record")
}

Method TestAChangedValueSurvivesASecondRunAndThereIsOneRecord()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = ..#StepsOn
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(7, 7), "the first run applies")
    Do ..Put("Pasta")
    Do $$$AssertEquals(..Value(), "Pasta", "the value is changed")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(7, 7), "a repeat applies")
    Do $$$AssertEquals(..Value(), "Pasta", "the changed value stays")
    Do $$$AssertEquals(..Count(), 1, "and there is one record")
}

Method TestWithTheStepOffTheSettingIsNotDeclaredAndNoRecordIsCreated()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = ..#StepsOff
    Do ..Clear()
    Do $$$AssertEquals(##class(OcuDocket.Ops.SettingDeclaration).Defaults().%IsDefined(..Key()), 0, "the declared defaults lack the key")
    Do $$$AssertEquals(..IsLoaded(), 0, "the declaration is not loaded")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(7, 7), "the settings rank runs")
    Do $$$AssertEquals(..Value(), "<not-found>", "and creates no record")
    Do $$$AssertEquals(..Count(), 0, "not one")
    Set ^OcuDocket.Config("steps") = ..#StepsOn
    Do $$$AssertEquals(##class(OcuDocket.Ops.SettingDeclaration).Defaults().%Get(..Key()), $Parameter(..#Setting, "Default"), "with the step on the defaults hold the key with its Default")
    Do $$$AssertEquals(..IsLoaded(), 1, "and the declaration is loaded")
}

Method TestExactlyOneCompiledDeclarationHoldsTheKeyAndItsStepIsSoftGoods()
{
    Set found = ""
    Set rs = ##class(%ResultSet).%New("%Dictionary.ClassDefinitionQuery:SubclassOf")
    Do $$$AssertStatusOK(rs.Execute("OcuDocket.Ops.SettingDeclaration"), "the subclasses are listed")
    While rs.Next() {
        Set name = rs.Get("Name")
        If $Parameter(name, "Key") = ..Key() Set found = found _ $Select(found = "": "", 1: " ") _ name
    }
    Do $$$AssertEquals(found, ..#Setting, "one compiled declaration has the key")
    Do $$$AssertEquals($Parameter(..#Setting, "Step"), "soft-goods", "and its step is soft-goods")
}

Method TestTheSettingsAreaListsTheRowNotChangeableAndOnlyWithTheStepOn()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = ..#StepsOn
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(7, 7), "the settings rank runs")
    Set row = ..RowOf()
    If '$$$AssertTrue($IsObject(row), "the settings area lists the setting") Quit
    Do $$$AssertEquals(row.name, ##class(OcuDocket.Text.Renderer).Render("soft-goods.categories.name"), "its name is the catalog's")
    Do $$$AssertEquals(row.name, "Soft goods categories", "Soft goods categories")
    Do $$$AssertEquals(row.value, $ClassMethod(..#Setting, "Shown", $Parameter(..#Setting, "Default")), "its value is Shown of the Default")
    Do $$$AssertEquals(row.affects, ##class(OcuDocket.Text.Renderer).Render("soft-goods.categories.affects"), "its line is the catalog's")
    Do $$$AssertEquals(row.changeable, 0, "it is not changeable")
    Set ^OcuDocket.Config("steps") = ..#StepsOff
    Set off = ..RowOf(.httpStatus)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "with the step off the settings list answers")
    Do $$$AssertEquals($IsObject(off), 0, "and does not list the setting")
}

/// The row of the setting in the settings area's list, or an empty string; httpStatus is the status the list answered with.
ClassMethod RowOf(Output httpStatus As %String) As %DynamicObject
{
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/settings", "GET", .httpStatus, .contentType, "", "screen")
    Set found = ""
    If $Extract(httpStatus, 1, 3) '= "200" Quit found
    Set iterator = {}.%FromJSON(text).data.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.id = ..Key() Set found = row
    }
    Quit found
}

Method TestNamesSplitTheValueAndJoinedWritesThemAsASentencePart()
{
    Set ^OcuDocket.Config("steps") = ..#StepsOn
    Set and = ##class(OcuDocket.Text.Renderer).Render("humidity.task.and")
    Set names = $ClassMethod(..#Setting, "Names", "Cookies, Candy ,Hard Candy")
    Do $$$AssertEquals(names.%ToJSON(), "[""Cookies"",""Candy"",""Hard Candy""]", "the pieces between commas are stripped of spaces and keep their own")
    Do $$$AssertEquals($ClassMethod(..#Setting, "Joined", ["Cookies"]), "Cookies", "one name stands alone")
    Do $$$AssertEquals($ClassMethod(..#Setting, "Joined", ["Cookies", "Candy"]), "Cookies " _ and _ " Candy", "two are joined with and")
    Do $$$AssertEquals($ClassMethod(..#Setting, "Joined", ["A", "B", "C"]), "A, B " _ and _ " C", "three have a comma and and before the last")
    Do $$$AssertEquals($ClassMethod(..#Setting, "Shown", "Cookies,Candy"), "Cookies " _ and _ " Candy", "Shown is the names joined")
}

}
