Include %occErrors

/// The full build of one declared cube by its logical name, for a caller that needs one cube only. Every cube that is declared
/// (OcuDocket.Ops.CubeDeclaration), loaded and not over the candidate records is built by one method,
/// OcuDocket.Flow.Recompute.BuildOwnCubes, which the recompute runs; the installer sends the recompute first after every install,
/// so a step 1 install builds each cube once. A build of the same data on the same as-of date gives the same facts, so it is safe
/// to repeat.
Class OcuDocket.BI.BuildCubes [ Abstract ]
{

/// How many times a build is tried when another process holds the cube's build lock (status code 20005, $$$NoCubeLock), and the
/// seconds between tries.
Parameter Tries = 5;

Parameter Pause = 2;

/// The full build of one cube by its logical name, tried again after a lock up to Tries times, Pause seconds apart. A lock is a
/// status that holds the error code $$$NoCubeLock (20005), found by its code, never by its text. Any other failure ends it at once. The builder is the class whose Build method does the full build, and the pause is the seconds
/// between tries, both there for a test to stand in for the product's lock; they default to the product's build and Pause.
ClassMethod Build(cubeName As %String, builder As %String = "OcuDocket.Product.Cubes", pause As %Integer = {..#Pause}) As %Status
{
    For try = 1:1:..#Tries {
        Set sc = $ClassMethod(builder, "Build", cubeName)
        If $$$ISOK(sc) || '$SYSTEM.Status.Equals(sc, $$$NoCubeLock) Quit
        If try < ..#Tries Hang pause
    }
    Quit sc
}

}
