/// The fixed sentences of the "Other views" area of the home view: the heading over the entries and the words that follow the name
/// of an entry that opens in a new browser tab. They are screen side only.
Class OcuDocket.Text.Views Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "views";

Parameter Step = "0";

XData Entries [ MimeType = application/json ]
{
    {
        "views.list.heading": "Other views",
        "views.entry.new-tab": "Opens in a new tab."
    }
}

}
