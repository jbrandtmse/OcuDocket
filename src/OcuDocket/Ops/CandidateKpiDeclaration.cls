/// The issue KPI of one kind or job of step 2a: the raw KPI that raises the product's issue for each open or confirmed record of the
/// kind in OcuCandidate (the one head cube OcuDocket.BI.OcuCandidateHeads, filtered by the kind). A kind or a job subclasses it and
/// sets only Step and KindId; the head object, the cube, the filter, the KPI name and the issue fields are IssueKpiDeclaration's rules,
/// and the HeadObject is fixed here. The subclass is a new file, found by the subclass query, so no list is edited.
///
/// The catalog of the kind (its Prefix is the kind id) supplies the keys of the issue:
///   <kind>.issue.name       the KPI's label, in the record form cut to 128 characters
///   <kind>.issue.counted    the title of every issue of the KPI, cut to 128 characters
///   <kind>.issue.text       the text of an issue's analysis, cut to 512 characters; its parameters are the record's attributes
/// and OcuDocket.Flow.Shape renders the keys of the served item from the same catalog, each <kind>.<thing>.<part> (AD-15):
///   <kind>.decision.title, <kind>.rows.label; for each option <kind>.option.<id>.name, .agree, .progress and .record, and for the
///   recommended one .short and .reason; <kind>.weeks.label when the decision has weeks; for a job <kind>.job.title,
///   <kind>.job.figures, <kind>.job.sentence (optional: served only when the item's params hold each of its placeholders, and
///   null otherwise), <kind>.job.agree and <kind>.job.progress, and for a job with a plan
///   <kind>.job.confirmed (the log entry's choice of a Confirm) and <kind>.job.result (optional: the answer's sentence); the keys
///   the facts, effects (an option's or a job's), columns and notes of the item name; and for a count the words <unit>.one and
///   <unit>.many of its unit.
/// Every issue KPI label and description is at most 128 characters.
Class OcuDocket.Ops.CandidateKpiDeclaration Extends OcuDocket.Ops.IssueKpiDeclaration [ Abstract ]
{

Parameter HeadObject = "OcuDocket.Ops.OcuCandidateObject";

}
