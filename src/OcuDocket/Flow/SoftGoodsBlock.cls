/// The provider of the storm warning's soft goods block (the seam of OcuDocket.Flow.SoftGoods), on with the step soft-goods. The
/// block is the shippable stock of the soft goods categories on the as-of date, worked by the one engine function behind
/// ocudocket_io.soft_goods:block. The words and the figures are rendered here (OcuDocket.Text), from what the engine answers:
/// units as whole numbers and money as decimal strings. The categories are the setting soft-goods-categories of the context, or
/// the declaration's Default when the context holds none. The engine's refusal of the data gives no block (an empty string) and
/// never a failed warning; a failure of the call itself, such as two engine modules of the step, is thrown and fails the warning.
Class OcuDocket.Flow.SoftGoodsBlock Extends OcuDocket.Flow.SoftGoods
{

Parameter Step = "soft-goods";

/// The block of the storm warning (the head object OcuHumidPeriod), an object of sentence, units, value and groups as the
/// contract's SoftGoods; an empty string for any other object and when the engine gives none.
ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    If objectName '= ##class(OcuDocket.Ops.OcuHumidPeriodObject).#ObjectName Quit ""
    If '$IsObject(context) {
        Set sc = ##class(OcuDocket.Core.Context).Load(.context)
        If $$$ISERR(sc) Throw ##class(%Exception.StatusException).CreateFromStatus(sc)
    }
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Do args.%Push(..Plain(context))
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.soft_goods:block", args, .answer)
    If $$$ISERR(sc) Throw ##class(%Exception.StatusException).CreateFromStatus(sc)
    If '$IsObject(answer) Quit ""
    Quit ..Shape(answer)
}

/// The plain context of the call: the context's four fields, with the categories setting filled from the declaration's Default
/// when the settings lack it or hold it empty. The context's own settings are left as they were.
ClassMethod Plain(context As OcuDocket.Core.Context) As %DynamicObject [ Private ]
{
    Set plain = context.Plain()
    Set key = ##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).#Key
    Set settings = {}
    Set iterator = plain.settings.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        Do settings.%Set(name, value)
    }
    If settings.%Get(key) = "" Do settings.%Set(key, ##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).#Default, "string")
    Do plain.%Set("settings", settings)
    Quit plain
}

/// The contract's SoftGoods of the engine's answer {units, value, groups: [{name, units, value}]}.
ClassMethod Shape(answer As %DynamicObject) As %DynamicObject [ Private ]
{
    Set units = ..UnitsFigure(answer.units)
    Set value = ##class(OcuDocket.Text.Formatter).MoneyFigure(answer.value)
    Set groups = []
    Set names = []
    Set iterator = answer.groups.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        Do names.%Push(group.name)
        Do groups.%Push({"name":(group.name), "units":(..UnitsFigure(group.units)), "value":(##class(OcuDocket.Text.Formatter).MoneyFigure(group.value))})
    }
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("soft-goods.block.sentence", {"units":(units.text), "groups":(##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Joined(names)), "value":(value.text)})
    Quit {"sentence":(sentence), "units":(units), "value":(value), "groups":(groups)}
}

/// A count of units as a figure: "1,234 units" with the value "1234".
ClassMethod UnitsFigure(count As %String) As %DynamicObject [ Private ]
{
    Set count = count _ ""
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Count(count, ##class(OcuDocket.Text.Renderer).Render("humidity.task.unit"), ##class(OcuDocket.Text.Renderer).Render("humidity.task.units")), count)
}

}
