/// The type base of the setting declarations (rank 7): one record of OcuSetting, whose uid is the key. A record that exists is
/// left as it is, so a value that was changed since the install stays. A key is shorter than 50 characters, the length of a
/// custom object's uid.
///
/// The settings area (OcuDocket.Api.Settings) lists the declarations whose step is on, in ascending order of Place and then by
/// class name. A row's name and its line on what it affects are the catalog entries <stem>.name and <stem>.affects, where the stem
/// is CatalogKeys (settings.<Key> when it is empty), and its value is Shown of the stored value. A later step's setting is listed
/// by declaring its own Place, catalog keys and Shown.
Class OcuDocket.Ops.SettingDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 7;

Parameter TypeName = "setting";

/// The setting's key, which is its record's uid.
Parameter Key;

/// The value the record gets when there is none, as text.
Parameter Default;

/// The place of the setting in the list, a whole number: the PRD's order of the settings, 1 to 7. A setting that declares none is
/// listed after those that do.
Parameter Place As INTEGER = 99;

/// The stem of the setting's catalog keys: <catalog prefix>.<name>. Empty means settings.<Key>.
Parameter CatalogKeys;

/// The declared defaults of the settings whose step is on: an object of each key to its Default, as text. It reads the
/// declarations, never the records, so a value changed since the install is not in it.
ClassMethod Defaults() As %DynamicObject
{
    Set result = {}
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.SettingDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Do result.%Set($Parameter(class, "Key"), $Parameter(class, "Default"), "string")
    }
    Quit result
}

/// Creates the record with the default value when the data API does not find it. Any other error stops the install.
ClassMethod Apply() As %Status
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
    Set sc = ##class(OcuDocket.Product.DataApi).Get(path, ..#Key, .record)
    If $$$ISOK(sc) Quit $$$OK
    If ##class(OcuDocket.Api.CodedError).CodeOf(sc) '= "not-found" Quit sc
    Set record = {}
    Do record.%Set("uid", ..#Key, "string")
    Do record.%Set("settingValue", ..#Default, "string")
    Quit ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
}

/// The stem of the setting's catalog keys.
ClassMethod CatalogKeysOf() As %String
{
    Quit $Select(..#CatalogKeys '= "": ..#CatalogKeys, 1: "settings." _ ..#Key)
}

/// The text of the catalog entry <stem><suffix>, with the parameters when there are any.
ClassMethod Say(suffix As %String, params As %DynamicObject = "") As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(..CatalogKeysOf() _ suffix, params)
}

/// The value as shown: the catalog's <stem>.value with the value written as a whole number with thousands separators. A setting
/// whose value is of another shape overrides it.
ClassMethod Shown(value As %String) As %String
{
    Quit ..Say(".value", {"value": (##class(OcuDocket.Text.Formatter).Number(value))})
}

/// A count of days or hours with its noun, from the unit words of the settings catalog: noun is day or hour.
ClassMethod Counted(value As %String, noun As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Count(value, ##class(OcuDocket.Text.Renderer).Render("settings.unit." _ noun), ##class(OcuDocket.Text.Renderer).Render("settings.unit." _ noun _ "s"))
}

}
