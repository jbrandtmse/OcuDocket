/// The envelope that every API answer carrying figures is wrapped in.
Class OcuDocket.Api.Envelope Extends %RegisteredObject
{

/// The envelope {asOf, asOfText, dataset, stateVersion, data} around a payload (a %DynamicObject or %DynamicArray). The as-of
/// date, the dataset and the state version are the context's: the version the context was made with, so that an answer says the
/// version from before its route ran. A context that holds no state version falls back to the current one.
ClassMethod Wrap(data As %DynamicAbstractObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set envelope = {}
    Set envelope.asOf = context.AsOf
    Set envelope.asOfText = ##class(OcuDocket.Text.Formatter).Date(context.AsOf)
    Set envelope.dataset = context.Dataset
    Set envelope.stateVersion = $Select(context.StateVersion '= "": context.StateVersion, 1: ##class(OcuDocket.Core.StateVersion).Current())
    Set envelope.data = data
    Quit envelope
}

}
