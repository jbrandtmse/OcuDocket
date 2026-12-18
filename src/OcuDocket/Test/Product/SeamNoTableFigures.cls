/// A test seam, not a test: OcuDocket.Product.HumidityFigures over a table that does not exist, so that the lookup of the newest
/// readings fails and a test pins how Hold answers it. Used by OcuDocket.Test.Product.HumidityFiguresTest, directly and through
/// OcuDocket.Test.Product.SeamHoldFailsCubes.
Class OcuDocket.Test.Product.SeamNoTableFigures Extends OcuDocket.Product.HumidityFigures
{

Parameter Table = "SC_Data.OcuNoSuchReading";

}
