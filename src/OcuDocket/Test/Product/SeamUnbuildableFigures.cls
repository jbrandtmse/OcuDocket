/// A test seam, not a test: OcuDocket.Product.HumidityFigures for a cube that does not exist, so that the hold succeeds and the
/// build fails. Release counts its calls in ^||OcuDocket.Test.Released, then releases. Used by
/// OcuDocket.Test.Product.HumidityFiguresTest.
Class OcuDocket.Test.Product.SeamUnbuildableFigures Extends OcuDocket.Product.HumidityFigures
{

Parameter Cube = "OcuNoSuchCube";

ClassMethod Release()
{
    Set ^||OcuDocket.Test.Released = $Get(^||OcuDocket.Test.Released) + 1
    Do ##super()
}

}
