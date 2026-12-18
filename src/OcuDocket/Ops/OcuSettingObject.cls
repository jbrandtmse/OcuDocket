/// The custom object that holds OcuDocket's settings: one record for each setting, whose uid is the setting's key. The value is
/// text in its type's one form: whole numbers for days and hours, a whole percent, money as a decimal string, a list as JSON.
/// The object is permanent on an instance.
Class OcuDocket.Ops.OcuSettingObject Extends OcuDocket.Ops.CustomObjectDeclaration
{

Parameter Step = "0";

Parameter ObjectName = "OcuSetting";

Parameter Description = "OcuDocket settings, one record for each setting, keyed by its uid";

XData Attributes [ MimeType = application/json ]
{
[
  {"name": "settingValue", "dataType": "String", "maxLength": 512, "required": 1, "description": "The value of the setting, as text"}
]
}

}
