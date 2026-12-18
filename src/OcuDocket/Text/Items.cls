/// The sentences of step 2a that every decision and job shares: the sentence under the title of a decision or a job that failed,
/// one for each cause (the action failed after the press, or the product did not make the issue ready), and the sentence that
/// answers a Confirm of a job whose kind supplies no <kind>.job.result. Each of the four failure sentences has a form for an install with no saved
/// copy (an IPM install, which has no reset), the key with "-no-reset" added: it says the record cannot be used again and names no
/// reset. The sentences of one kind are in the catalog of that kind.
Class OcuDocket.Text.Items Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "items";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "items.confirmed.job": "You confirmed \"{title}\".",
        "items.failed.decision-action": "This decision failed when it was approved. It cannot be approved again before the next reset.",
        "items.failed.decision-product": "This decision could not be made ready. It cannot be approved before the next reset.",
        "items.failed.job-action": "This job failed when it was confirmed. It cannot be confirmed again before the next reset.",
        "items.failed.job-product": "This job could not be made ready. It cannot be confirmed before the next reset.",
        "items.failed.decision-action-no-reset": "This decision failed when it was approved. It cannot be approved again.",
        "items.failed.decision-product-no-reset": "This decision could not be made ready. It cannot be approved.",
        "items.failed.job-action-no-reset": "This job failed when it was confirmed. It cannot be confirmed again.",
        "items.failed.job-product-no-reset": "This job could not be made ready. It cannot be confirmed."
    }
}

}
