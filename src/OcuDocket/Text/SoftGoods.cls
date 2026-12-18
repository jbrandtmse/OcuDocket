/// The words of the soft goods step: the "Soft goods categories" setting's name and its line on what it affects (the settings area
/// shows them), and the sentence of the storm warning's soft goods block, which OcuDocket.Flow.SoftGoodsBlock renders from the
/// block's figures. The unit words and the word "and" of the block are those of task check 3 (humidity.task.unit, .units and .and).
/// The catalog is on with the step soft-goods.
Class OcuDocket.Text.SoftGoods Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "soft-goods";

Parameter Step = "soft-goods";

XData Entries [ MimeType = application/json ]
{
    {
        "soft-goods.categories.name": "Soft goods categories",
        "soft-goods.categories.affects": "The soft goods a storm warning counts",
        "soft-goods.block.sentence": "{units} of {groups} worth {value} are exposed."
    }
}

}
