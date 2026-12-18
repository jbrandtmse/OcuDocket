/// The fixed words of the rows block that opens in place: the "Left out" pill of a row that a rule leaves out of the total, and the
/// "chased" pill that stands before the time a shipment was chased. The link words, the as-of line, the column headings, every cell,
/// the row notes and the week names are the API's own words, or the shell's, and are not here.
Class OcuDocket.Text.FigureRows Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "figure-rows";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "figure-rows.row.left-out": "Left out",
        "figure-rows.row.chased": "chased"
    }
}

}
