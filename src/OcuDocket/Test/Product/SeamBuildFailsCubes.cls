/// A test seam, not a test: OcuDocket.Product.Cubes whose hold works and whose build fails (OcuDocket.Test.Product.SeamUnbuildableFigures),
/// so that a test pins that a failed build still releases what was held. Used by OcuDocket.Test.Product.HumidityFiguresTest.
Class OcuDocket.Test.Product.SeamBuildFailsCubes Extends OcuDocket.Product.Cubes
{

Parameter Figures = "OcuDocket.Test.Product.SeamUnbuildableFigures";

}
