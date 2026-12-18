/// The seam of the soft goods block of a warning (AD-28). Shape asks the one loaded subclass of this class for the block of a
/// warning that is not failed, and serves what it answers as the warning's softGoods. A later story adds one subclass as a new
/// file, with its Step, that answers the contract's SoftGoods (humidity.json); it edits no file of this class or of Shape. The
/// storm warning's block comes from the engine function of step soft-goods behind that subclass. Two loaded subclasses are an
/// error that Shape raises, naming both.
Class OcuDocket.Flow.SoftGoods Extends %RegisteredObject [ Abstract ]
{

/// The step the subclass belongs to; empty here, so that this class is never loaded itself.
Parameter Step As STRING;

/// The block of the warning, an object shaped as the contract's SoftGoods (sentence, units, value and groups), or an empty
/// string when the warning has none. The row holds the head, cause, source and dataTime of the record and the columns of its
/// facts (Shape's WarningFacts), by name, as stored text. A Block that throws fails the whole warning: Shape.Warning answers
/// internal with the thrown text, so a subclass answers an empty string for a warning it cannot size.
ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Quit ""
}

}
