/// The cube of the weather feed's events: one cube over the records of OcuDocket.Ops.OcuFeedEventObject, with one fact for each
/// attempt and the dimension Outcome. It is generated at the install with no source file from the feed health template, has no
/// as-of level and calls no rules, and is built by every recompute (OverCandidates 0), a feed command's included. It is on only
/// with the step health-view, which needs step 1 (the feed events are step 1's).
Class OcuDocket.Ops.FeedHealthCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "health-view";

Parameter CubeClass = "OcuDocket.BI.OcuDocketFeedHealth";

Parameter OverCandidates As BOOLEAN = 0;

Parameter HeadObject = "OcuDocket.Ops.OcuFeedEventObject";

Parameter Template = "FeedHealthCubeSource";

}
