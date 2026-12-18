/// Pins the path check of OcuDocket.Ops.CustomObjectDeclaration: the data API client works out an object's path from its name,
/// and a create whose answer lists another path for the object (or none) stops the install and names both. It builds the
/// product's answer itself and calls nothing of the product, so it runs on a development slot and in the install tier.
Class OcuDocket.Test.Ops.CustomObjectDeclarationTest Extends %UnitTest.TestCase
{

Parameter Declaration = "OcuDocket.Ops.OcuSettingObject";

/// The product's answer to a create: the custom objects it lists, each with its name and path.
ClassMethod Answer(entries As %DynamicArray) As %DynamicObject
{
    Quit {"Status": "Success", "Custom Objects:": (entries)}
}

Method TestTheObjectsOwnPathPasses()
{
    Set reply = ..Answer([{"objName": "Carrier", "APIPath": "carriers"}, {"objName": "OcuSetting", "APIPath": "ocusettings"}])
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "CheckPath", reply), "the answer's path for the object is the one the client works out")
}

Method TestAnotherPathStopsAndNamesBoth()
{
    Set reply = ..Answer([{"objName": "OcuSetting", "APIPath": "ocusettingz"}])
    Set sc = $ClassMethod(..#Declaration, "CheckPath", reply)
    Do $$$AssertStatusNotOK(sc, "another path stops the install")
    Set text = $SYSTEM.Status.GetErrorText(sc)
    Do $$$AssertTrue($Find(text, "the product answered the path ocusettingz for OcuSetting, and OcuDocket works out ocusettings."), "the message names the object and both paths")
}

Method TestNoEntryForTheObjectStops()
{
    Set reply = ..Answer([{"objName": "Carrier", "APIPath": "carriers"}])
    Do $$$AssertStatusNotOK($ClassMethod(..#Declaration, "CheckPath", reply), "an answer that does not list the object stops the install")
    Do $$$AssertStatusNotOK($ClassMethod(..#Declaration, "CheckPath", ""), "and so does an empty answer")
}

}
