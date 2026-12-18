/// A test seam, not a test: OcuDocket.Product.FeedRetention with a batch of two rows, so that a test pins the cap on what one
/// prune removes with a few rows (the product's batch is 500). Used by OcuDocket.Test.BI.FeedHealthTest.
Class OcuDocket.Test.Product.SeamSmallBatchRetention Extends OcuDocket.Product.FeedRetention
{

Parameter Batch = 2;

}
