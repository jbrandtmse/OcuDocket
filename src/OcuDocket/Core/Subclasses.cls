/// Finds the plug-in classes of a base class by the prefix each one declares, or by their step alone, so that nothing keeps a
/// list of them.
Class OcuDocket.Core.Subclasses Extends %RegisteredObject
{

/// {prefix: class name} over the compiled subclasses of the base class whose Prefix parameter is not empty and whose Step
/// parameter names a step that is on (Config.IsOn: an empty Step is off), in order of prefix. A class whose step is off is
/// not seen, and does not hold its prefix. When two classes declare the same prefix, the first by class name keeps it.
ClassMethod ByPrefix(base As %String) As %DynamicObject
{
    Kill byPrefix
    Do ..Found(base, .found)
    Set name = ""
    For {
        Set name = $Order(found(name))
        Quit:name=""
        Set prefix = found(name)
        If (prefix '= "") && ('$Data(byPrefix(prefix))) Set byPrefix(prefix) = name
    }
    Set result = {}
    Set prefix = ""
    For {
        Set prefix = $Order(byPrefix(prefix))
        Quit:prefix=""
        Do result.%Set(prefix, byPrefix(prefix))
    }
    Quit result
}

/// The class names of the compiled subclasses of the base class whose Step parameter names a step that is on (Config.IsOn: an
/// empty Step is off), sorted by class name. A class whose step is off is not seen.
ClassMethod Loaded(base As %String) As %DynamicArray
{
    Do ..Found(base, .found)
    Set result = []
    Set name = ""
    For {
        Set name = $Order(found(name))
        Quit:name=""
        Do result.%Push(name)
    }
    Quit result
}

/// The one subclass query and step filter: found(<class name>) is the class's Prefix parameter (empty when it has none), for
/// every compiled subclass of the base class whose Step parameter names a step that is on.
ClassMethod Found(base As %String, Output found) [ Private ]
{
    Kill found, names
    Set steps = ##class(OcuDocket.Core.Config).Steps()
    Set rs = ##class(%ResultSet).%New("%Dictionary.ClassDefinitionQuery:SubclassOf")
    $$$ThrowOnError(rs.Execute(base))
    While rs.Next() {
        Set names(rs.Get("Name")) = ""
    }
    Set name = ""
    For {
        Set name = $Order(names(name))
        Quit:name=""
        Set prefix = "", step = ""
        Try {
            Set step = $Parameter(name, "Step")
        } Catch {
            Set step = ""
        }
        Try {
            Set prefix = $Parameter(name, "Prefix")
        } Catch {
            Set prefix = ""
        }
        If ##class(OcuDocket.Core.Config).IsOn(step, steps) Set found(name) = prefix
    }
}

}
