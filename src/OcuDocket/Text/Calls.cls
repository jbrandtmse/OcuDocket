/// The names of the step 1 calls: the path, the parameters and the fields of the next-expiring-lot call as contract/lots.json
/// gives them, and the name of the KPI dashboard. A page that names a call reads its words here.
Class OcuDocket.Text.Calls Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "calls";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "calls.next-expiring.path": "/ocudocket/api/v1/lots/next-expiring",
        "calls.next-expiring.part": "part",
        "calls.next-expiring.as-of": "asOf",
        "calls.next-expiring.minimum-days": "minimumDays",
        "calls.next-expiring.lot": "lot",
        "calls.next-expiring.uid": "uid",
        "calls.next-expiring.units": "units",
        "calls.next-expiring.expiry": "expiry",
        "calls.next-expiring.cutoff": "cutoff",
        "calls.next-expiring.skipped": "skipped",
        "calls.next-expiring.skipped-lots": "skippedLots",
        "calls.next-expiring.reason": "reason",
        "calls.next-expiring.expired": "expired",
        "calls.next-expiring.too-soon": "tooSoon",
        "calls.next-expiring.empty": "empty",
        "calls.next-expiring.current-setting": "currentSetting",
        "calls.next-expiring.sentence": "sentence",
        "calls.dashboard.name": "OcuDocket KPIs"
    }
}

}
