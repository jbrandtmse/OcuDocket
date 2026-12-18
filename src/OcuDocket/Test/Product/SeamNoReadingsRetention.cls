/// A test seam, not a test: OcuDocket.Product.FeedRetention over a readings object that does not exist, so that its read of the
/// old readings fails and a test pins how a prune answers a failure. Used by OcuDocket.Test.BI.FeedHealthTest.
Class OcuDocket.Test.Product.SeamNoReadingsRetention Extends OcuDocket.Product.FeedRetention
{

Parameter ReadingsObject = "OcuNoSuchReading";

}
