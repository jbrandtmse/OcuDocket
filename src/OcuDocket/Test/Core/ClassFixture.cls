/// A test helper, not a test: makes a class from the source text held in an XData of a test class, and removes it again.
/// The XData is plain text with every line indented by four spaces, which are taken off; @NAME@, @PREFIX@ and @STEP@ (the
/// step, "0" unless another is given) in it are replaced.
Class OcuDocket.Test.Core.ClassFixture Extends %RegisteredObject
{

/// The source text of the XData of the owner class, with the placeholders replaced.
ClassMethod Source(owner As %String, xdata As %String, name As %String, prefix As %String, step As %String = "0") As %String
{
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId(owner _ "||" _ xdata).Data
    Set raw = stream.Read(stream.Size)
    Set text = ""
    For i = 1:1:$Length(raw, $Char(10)) {
        Set line = $Translate($Piece(raw, $Char(10), i), $Char(13))
        If $Extract(line, 1, 4) = "    " Set line = $Extract(line, 5, *)
        Set text = text _ line _ $Char(10)
    }
    Set text = $Replace(text, "@NAME@", name)
    Set text = $Replace(text, "@STEP@", step)
    Quit $Replace(text, "@PREFIX@", prefix)
}

/// Defines and compiles the class named by name from the source text. Any class of that name is removed first.
ClassMethod Create(name As %String, text As %String) As %Status
{
    Do ..Remove(name)
    Set status = ##class(%Compiler.UDL.TextServices).SetTextFromString($Namespace, name, text, $Char(10))
    If $$$ISERR(status) Quit status
    Quit $System.OBJ.Compile(name, "ck-d")
}

/// Deletes the class when it exists.
ClassMethod Remove(name As %String)
{
    If ##class(%Dictionary.ClassDefinition).%ExistsId(name) {
        Do $System.OBJ.Delete(name, "-d")
    }
}

}
