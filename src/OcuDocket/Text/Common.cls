/// The sentences every area shares: the answer to each code of the error list, as contract/codes.json lists them, and the one
/// other answer for changes-stopped, common.stopped.no-reset, which an instance with no saved copy (an IPM install, which has no
/// reset) gets in place of common.error.changes-stopped. common.error.not-ready is the answer to a press while the instance is not ready
/// (OcuDocket.Core.SavedCopy, IsReady): it says that nothing was applied, to wait, and to press again.
Class OcuDocket.Text.Common Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "common";

Parameter Step = "0";

XData Entries [ MimeType = application/json ]
{
    {
        "common.error.not-found": "OcuDocket has no such call or item.",
        "common.error.not-open": "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now.",
        "common.error.not-ready": "Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again.",
        "common.error.changes-stopped": "Changes stopped. An action could not be completed or put back. A reset starts changes again.",
        "common.error.unknown-part": "There is no part with that identifier.",
        "common.error.invalid-date": "That is not a date. Give the date as YYYY-MM-DD.",
        "common.error.invalid-minimum-days": "Those minimum days cannot be used. The minimum days setting takes 21, 14, 7 or 0. The next-expiring lot call takes any whole number of 0 or more.",
        "common.error.not-built": "OcuDocket does not answer this call yet.",
        "common.error.internal": "OcuDocket could not load or do that.",
        "common.error.no-outcome": "Not known yet. The action has not finished, and it may still be applied.",
        "common.error.invalid-request": "OcuDocket cannot read that request. Its fields do not match the published contract.",
        "common.stopped.no-reset": "Changes stopped. An action could not be completed or put back. This install has no reset: to make changes again, install OcuDocket again on a clean instance."
    }
}

}
