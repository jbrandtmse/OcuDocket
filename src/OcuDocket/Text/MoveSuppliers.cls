/// The sentences of the move suppliers decision (kind move-suppliers, step 3, AD-28: a kind story's catalog; OcuDocket.Flow.Shape,
/// OcuDocket.Product.Analysis and OcuDocket.Ops.CandidateKpiDeclaration look up <kind>.* here). It holds the decision's title, the
/// words of its rows link, its three facts (each unreliable supplier's on-time count, the lines on order with them, and the
/// supplier the moved lines go to) with the three notes of the second and the shorter risk note that stands in for the third when
/// the lateness probe finds a new short part, the three options (move-short, move-all and keep, each with its name, agree and
/// progress texts, record text and note, the note stating the expected-late count out of all the decision's lines; the two move
/// options also hold their result, the sentence that the answer to an Approve says; move-short also holds its short form and its
/// reason, which the recommended option serves, and keep holds the same two for the case where it is the recommended one), the parts of the two reasons that hold only
/// when the lateness probe finds no new short part (reason.short-only, a sentence with its trailing space, and reason.no-new-short, a
/// clause; each reaches a reason as a key parameter, and reason.none, the empty entry, stands in for it otherwise; reason.newly-short
/// is the premise of move-short instead when the probe finds a part that is not short now but would become short, and its
/// placeholders newUnits, newPart and newDay are filled by OcuDocket.Flow.Shape from the option's own parameters), the effect
/// line, the column headings and the words of the lines and units, and the three keys of the product's issue (issue.name, issue.counted, issue.text). A supplier
/// reaches a sentence as a key parameter (AD-15): each supplier of the supplied dataset holds <supplier>.name, and subject.fallback
/// is the name of a supplier with no words. A part reaches a sentence as a key parameter too: each of the 16 parts of the supplied
/// dataset holds <part>.one and <part>.many, each the product table's name, and a part with no words takes unit.one or unit.many. The three setting keys (setting.name, setting.affects, setting.value) are the words of
/// the setting OcuDocket.Ops.UnreliableShareSetting, which names them through its CatalogKeys.
Class OcuDocket.Text.MoveSuppliers Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "move-suppliers";

Parameter Step = "3";

XData Entries [ MimeType = application/json ]
{
    {
        "move-suppliers.issue.name": {"text": "Move suppliers decision issues: one for the open move suppliers decision.", "allow": ["issue"]},
        "move-suppliers.issue.counted": "Decision: move purchase order lines away from unreliable suppliers.",
        "move-suppliers.issue.text": "Purchase order lines on order sit with suppliers whose on-time share is below the set share. Moving them to the supplier most often on time cuts the risk of late deliveries.",
        "move-suppliers.decision.title": "Move orders away from unreliable suppliers",
        "move-suppliers.rows.label": "See the lines on order",
        "move-suppliers.rows.hide": "Hide the lines",
        "move-suppliers.fact.supplier": "{supplier}: on time for {onTime} of {delivered} deliveries.",
        "move-suppliers.fact.on-order": "On order with these suppliers: {lines}, {units}, {value}. {past} past the requested ship date.",
        "move-suppliers.fact.to": "{to} is most often on time, for {toOnTime} of {toDelivered} deliveries. The moved lines go there.",
        "move-suppliers.note.price": "Price and parts are identical across suppliers in the data.",
        "move-suppliers.note.can-move": "Nothing in the data says an order can be moved.",
        "move-suppliers.note.risk": "The move only reduces a risk and closes no shortfall: even without the move, the worst lateness on record creates no new short part.",
        "move-suppliers.note.risk-only": "The move only reduces a risk and closes no shortfall.",
        "move-suppliers.note.move-short": "{to} gets {lines} ({units}, {value}). About {late} of all {allLines} expected late.",
        "move-suppliers.note.move-all": "{to} gets {lines} ({units}, {value}). About {late} of all {allLines} expected late.",
        "move-suppliers.note.keep": "Nothing moves. About {late} of all {allLines} expected late.",
        "move-suppliers.option.move-short.name": "Move the lines for short parts and parts short today",
        "move-suppliers.option.move-short.agree": "Agree to move {value}",
        "move-suppliers.option.move-short.progress": "Recording your choice\u2026",
        "move-suppliers.option.move-short.record": "Move {lines} ({units}, {value}) to {to}.",
        "move-suppliers.option.move-short.short": "Move {lines}: {value}",
        "move-suppliers.option.move-short.result": "You moved {lines}: {units}, {value}. {to} is now the supplier.",
        "move-suppliers.option.move-short.reason": "{premise}Moving all lines leaves fewer lines late (about {allLate} against about {late}), but the other {otherLines} lines are for parts that are not short{lateness}. This option moves {value} of orders, against {allValue} for all lines.",
        "move-suppliers.option.move-all.name": "Move all lines",
        "move-suppliers.option.move-all.agree": "Agree to move {value}",
        "move-suppliers.option.move-all.progress": "Recording your choice\u2026",
        "move-suppliers.option.move-all.record": "Move {lines} ({units}, {value}) to {to}.",
        "move-suppliers.option.move-all.result": "You moved {lines}: {units}, {value}. {to} is now the supplier.",
        "move-suppliers.option.keep.name": "Leave as is",
        "move-suppliers.option.keep.agree": "Approve",
        "move-suppliers.option.keep.progress": "Recording your choice\u2026",
        "move-suppliers.option.keep.record": "Leave the lines with their suppliers.",
        "move-suppliers.option.keep.short": "Leave the lines with their suppliers",
        "move-suppliers.option.keep.reason": "{premise}None of these lines is for a short part or a part short today.",
        "move-suppliers.reason.short-only": "Only the lines for short parts and parts short today can add to a shortfall. ",
        "move-suppliers.reason.no-new-short": ", so their lateness creates no short part",
        "move-suppliers.reason.newly-short": "If these suppliers deliver as late as the worst lateness on record, the need runs short by {newUnits} {newPart} on {newDay}, though that part is not short now, so its lines move too. ",
        "move-suppliers.reason.none": "",
        "move-suppliers.effect.on-order": "Value on order with unreliable suppliers",
        "move-suppliers.col.part": "Part",
        "move-suppliers.col.supplier": "Supplier",
        "move-suppliers.col.ship": "Requested ship date",
        "move-suppliers.col.units": "Units",
        "move-suppliers.col.value": "Value",
        "move-suppliers.line.one": "line",
        "move-suppliers.line.many": "lines",
        "move-suppliers.unit.one": "unit",
        "move-suppliers.unit.many": "units",
        "move-suppliers.subject.fallback": "A supplier",
        "move-suppliers.sup-0001.name": "North Pole Confections",
        "move-suppliers.sup-0002.name": "Golden Oven Bakery",
        "move-suppliers.sup-0003.name": "Cocoa Ridge Chocolatiers",
        "move-suppliers.sup-0004.name": "Harvest Hollow Nut Co.",
        "move-suppliers.sup-0005.name": "Prairie Crunch Snacks",
        "move-suppliers.sup-0006.name": "Ribbon & Box Packaging",
        "move-suppliers.part001.one": "Candy Canes (12 ct)",
        "move-suppliers.part001.many": "Candy Canes (12 ct)",
        "move-suppliers.part002.one": "Peppermint Bark (8 oz)",
        "move-suppliers.part002.many": "Peppermint Bark (8 oz)",
        "move-suppliers.part003.one": "Butter Sugar Cookies (12 ct)",
        "move-suppliers.part003.many": "Butter Sugar Cookies (12 ct)",
        "move-suppliers.part004.one": "Gingerbread Cookies (10 ct)",
        "move-suppliers.part004.many": "Gingerbread Cookies (10 ct)",
        "move-suppliers.part005.one": "Gingerbread House Kit",
        "move-suppliers.part005.many": "Gingerbread House Kit",
        "move-suppliers.part006.one": "Shortbread Tin",
        "move-suppliers.part006.many": "Shortbread Tin",
        "move-suppliers.part007.one": "Milk Chocolate Truffles (12 ct)",
        "move-suppliers.part007.many": "Milk Chocolate Truffles (12 ct)",
        "move-suppliers.part008.one": "Dark Chocolate Santas",
        "move-suppliers.part008.many": "Dark Chocolate Santas",
        "move-suppliers.part009.one": "Hot Cocoa Mix (6 pk)",
        "move-suppliers.part009.many": "Hot Cocoa Mix (6 pk)",
        "move-suppliers.part010.one": "Roasted Cinnamon Almonds (8 oz)",
        "move-suppliers.part010.many": "Roasted Cinnamon Almonds (8 oz)",
        "move-suppliers.part011.one": "Honey Roasted Cashews (8 oz)",
        "move-suppliers.part011.many": "Honey Roasted Cashews (8 oz)",
        "move-suppliers.part012.one": "Mixed Holiday Nuts (16 oz)",
        "move-suppliers.part012.many": "Mixed Holiday Nuts (16 oz)",
        "move-suppliers.part013.one": "Caramel Popcorn Tin",
        "move-suppliers.part013.many": "Caramel Popcorn Tin",
        "move-suppliers.part014.one": "Cranberry Granola Bars (6 ct)",
        "move-suppliers.part014.many": "Cranberry Granola Bars (6 ct)",
        "move-suppliers.part015.one": "Chocolate Covered Pretzels (8 oz)",
        "move-suppliers.part015.many": "Chocolate Covered Pretzels (8 oz)",
        "move-suppliers.part016.one": "Gift Basket & Wrap Set",
        "move-suppliers.part016.many": "Gift Basket & Wrap Set",
        "move-suppliers.setting.name": "On-time share below which a supplier is unreliable",
        "move-suppliers.setting.affects": "The suppliers that count as unreliable",
        "move-suppliers.setting.value": "{value}%"
    }
}

}
