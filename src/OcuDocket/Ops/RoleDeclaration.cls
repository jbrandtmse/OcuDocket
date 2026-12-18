/// The type base of the role declarations (rank 1): a role with the resources it holds, and, when the declaration names one, the
/// resource the role holds first. A role exists before the application that names it, so the installer runs this type at
/// Compile, After, and again with the other declarations.
Class OcuDocket.Ops.RoleDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 1;

Parameter TypeName = "role";

/// The role's name.
Parameter RoleName;

/// What the role is for.
Parameter Description;

/// The resources the role holds, written Name:Permission and separated by commas.
Parameter Resources;

/// A resource the declaration creates, with no public permission. Empty when it creates none.
Parameter ResourceName;

/// What the resource is for.
Parameter ResourceDescription;

/// Makes the resource, when there is one, and then the role with exactly its resources.
ClassMethod Apply() As %Status
{
    Set sc = $$$OK
    If ..#ResourceName '= "" Set sc = ##class(OcuDocket.Ops.Installer).EnsureResource(..#ResourceName, ..#ResourceDescription)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Installer).EnsureRole(..#RoleName, ..#Description, ..#Resources)
    Quit sc
}

}
