/// The categories of soft goods that the storm warning counts: the names of the product categories joined by commas, in the order
/// the warning states them (a name may hold spaces, never a comma). The value is set at install and changed by no command; the
/// engine (python/ocudocket/engine/soft_goods.py) reads it from the context's settings, so a value set at install changes the
/// figure. With the step soft-goods off the setting is not declared and no record is created.
Class OcuDocket.Ops.SoftGoodsCategoriesSetting Extends OcuDocket.Ops.SettingDeclaration
{

Parameter Step = "soft-goods";

Parameter Key = "soft-goods-categories";

Parameter Default = "Cookies,Candy";

Parameter Place = 2;

Parameter CatalogKeys = "soft-goods.categories";

/// The category names of the stored value, as an array of text: the pieces between commas, each stripped of its spaces.
ClassMethod Names(value As %String) As %DynamicArray
{
    Set names = []
    For i = 1:1:$Length(value, ",") {
        Do names.%Push($ZStrip($Piece(value, ",", i), "<>W"))
    }
    Quit names
}

/// The names written as a sentence part: "A", "A and B" and "A, B and C", with the word of humidity.task.and.
ClassMethod Joined(names As %DynamicArray) As %String
{
    Set joined = ""
    Set size = names.%Size()
    For i = 0:1:size - 1 {
        Set joined = joined _ $Select(i = 0: "", i = (size - 1): " " _ ##class(OcuDocket.Text.Renderer).Render("humidity.task.and") _ " ", 1: ", ") _ names.%Get(i)
    }
    Quit joined
}

/// The value as shown: the names joined, "Cookies and Candy".
ClassMethod Shown(value As %String) As %String
{
    Quit ..Joined(..Names(value))
}

}
