/// What an installer step declares: a role, a custom object, a seed file, a production item, a cube, a KPI or a setting. A
/// declaration is a concrete subclass of one of the seven abstract type bases in OcuDocket.Ops. It sets its own Step and its
/// own data, and the installer finds it by the subclass query (Subclasses.Loaded), so no list of declarations or of types is
/// kept anywhere. The declarations whose step is on run by the Rank their type base sets, then by class name.
Class OcuDocket.Core.Declaration Extends %RegisteredObject [ Abstract ]
{

/// The step that switches the declaration on. A concrete declaration must set it; an empty Step is off.
Parameter Step;

/// The place of the declaration's type in the run order. The type base sets it.
Parameter Rank;

/// The name of the declaration's type, for messages. The type base sets it.
Parameter TypeName;

/// The start of the stop message of a declaration that fails. The class and the failure's text follow it.
Parameter FailedMessage = "OcuDocket was not installed: the declaration {class} failed. {text}";

/// Applies the declaration. A repeated call changes nothing that is already right. The type base implements it.
ClassMethod Apply() As %Status [ Abstract ]
{
}

/// The class names, in run order, of the loaded declarations (step on) whose rank is first to last: by rank, then by class name.
ClassMethod Ordered(first As %Integer, last As %Integer) As %DynamicArray
{
    Kill byRank
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Core.Declaration")
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        Set rank = +$Parameter(name, "Rank")
        If (rank >= first) && (rank <= last) Set byRank(rank, name) = ""
    }
    Set result = []
    Set rank = ""
    For {
        Set rank = $Order(byRank(rank))
        Quit:rank=""
        Set name = ""
        For {
            Set name = $Order(byRank(rank, name))
            Quit:name=""
            Do result.%Push(name)
        }
    }
    Quit result
}

/// Applies the declarations of ranks first to last in run order, and stops at the first error. The error names the class. It
/// writes nothing to the terminal.
ClassMethod Run(first As %Integer, last As %Integer) As %Status
{
    Set sc = $$$OK
    Try {
        Set names = ..Ordered(first, last)
        Set iterator = names.%GetIterator()
        While $$$ISOK(sc) && iterator.%GetNext(.index, .name) {
            Set sc = ..ApplyOne(name)
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Applies one declaration. Any failure, an exception included, is the stop message that names the class. The stop message says
/// once that OcuDocket was not installed: a failure's text that starts the same way follows it without that start.
ClassMethod ApplyOne(name As %String) As %Status [ Private ]
{
    Set sc = $$$OK
    Try {
        Set sc = $ClassMethod(name, "Apply")
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISOK(sc) Quit sc
    Set text = $SYSTEM.Status.GetOneStatusText(sc), start = $Piece(..#FailedMessage, ":", 1) _ ": "
    If $Extract(text, 1, $Length(start)) = start Set text = $Extract(text, $Length(start) + 1, *)
    Quit $$$ERROR($$$GeneralError, $Replace($Replace(..#FailedMessage, "{class}", name), "{text}", text))
}

}
