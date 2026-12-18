/// A test seam, not a test: OcuDocket.Product.Cubes whose humidity lookup fails (OcuDocket.Test.Product.SeamNoTableFigures), so
/// that a test pins that a failed hold answers the error and builds nothing. Used by OcuDocket.Test.Product.HumidityFiguresTest.
Class OcuDocket.Test.Product.SeamHoldFailsCubes Extends OcuDocket.Product.Cubes
{

Parameter Figures = "OcuDocket.Test.Product.SeamNoTableFigures";

}
