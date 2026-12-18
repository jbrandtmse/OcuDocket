/// The type base of the cube declarations (rank 5): a cube class of ours. The installer lets the service account read the
/// cube's listing table. It builds nothing: the one build method, Product.Cubes.Build, is called by the change item.
///
/// A declaration that sets HeadObject (the class of a custom object declaration) has the installer generate the cube class over
/// that object's records from its Template (Product.Cubes.MakeCube), with no source file of it. A head cube declaration (the
/// default template) also sets OverCandidates 1, so only the reconcile builds it; one with OverCandidates 0 is built by every
/// recompute.
Class OcuDocket.Ops.CubeDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 5;

Parameter TypeName = "cube";

/// The cube's class name.
Parameter CubeClass;

/// Whether the cube is built over the candidate records, and so only by the reconcile. The change item's recompute builds every
/// loaded cube declaration with 0 (Product.Cubes.Build) and never one with 1.
Parameter OverCandidates As BOOLEAN = 0;

/// The class of the custom object declaration whose records the generated cube is over: the object the cube class is made for.
/// Empty for a cube with a class of its own.
Parameter HeadObject;

/// The XData block of OcuDocket.Product.Cubes that the generated cube class is made from: the head cube by default.
Parameter Template = "HeadCubeSource";

/// Makes the cube class when HeadObject is set, from the Template over the object of HeadObject, and lets the service account
/// select from the cube's listing table.
ClassMethod Apply() As %Status
{
    If ..#HeadObject '= "" {
        Set sc = ##class(OcuDocket.Product.Cubes).MakeCube(..#CubeClass, ..#Template, $Parameter(..#HeadObject, "ObjectName"))
        If $$$ISERR(sc) Quit sc
    }
    Quit ##class(OcuDocket.Product.Cubes).GrantListing(..#CubeClass)
}

}
