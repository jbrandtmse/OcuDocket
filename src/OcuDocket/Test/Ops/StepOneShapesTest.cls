/// Pins the six declarations of step 1 (the custom objects OcuHumidityReading, OcuHumidPeriod and OcuFeedEvent, and the storm
/// warning's three settings) by reading their source, and pins Mismatch, the comparison of a declaration with the definition the
/// product answers. It builds the product's answer itself and calls nothing of the product, creates nothing and writes nothing,
/// so it runs on a development slot and in the install tier.
Class OcuDocket.Test.Ops.StepOneShapesTest Extends %UnitTest.TestCase
{

Parameter Reading = "OcuDocket.Ops.OcuHumidityReadingObject";

Parameter Period = "OcuDocket.Ops.OcuHumidPeriodObject";

Parameter Feed = "OcuDocket.Ops.OcuFeedEventObject";

/// An attribute is name:type:maxLength:required, with - for the maxLength of a type that has none.
Parameter ReadingShape = "source:String:16:1 readingHour:String:20:1 humidity:Numeric:-:1 readingType:String:16:1 dataTime:String:20:1";

Parameter PeriodShape = "kind:String:32:1 subject:String:48:1 state:String:16:1 issueUid:String:64:0 listedAt:String:20:0 cause:String:16:0 source:String:16:1 start:String:20:1 hours:Integer:-:1 highest:Numeric:-:1 dataTime:String:20:1";

Parameter FeedShape = "attemptedAt:String:20:1 outcome:String:32:1";

/// The value codes, as the declarations' class comments state them, separated by spaces: the sources and the reading types
/// of a reading, and the outcomes of a feed event.
Parameter SourceCodes = "weather-source recorded-sample";

Parameter TypeCodes = "current forecast";

Parameter OutcomeCodes = "good no-answer refused-connection unreadable-answer";

Parameter SoftGoodsSentence = "The storm warning's optional soft goods block is not stored here: it is worked when the warning is read, from the engine function of step soft-goods when the scan finds it, so that step adds no attribute to this object.";

/// The three object declarations, as a list.
ClassMethod Objects() As %List
{
    Quit $ListBuild(..#Reading, ..#Period, ..#Feed)
}

/// The shape of a declaration, in the form of the Shape parameters, from its XData.
ClassMethod Shape(class As %String) As %String
{
    Set shape = ""
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set max = $Select(attribute.dataType = "String": attribute.maxLength, 1: "-")
        Set shape = shape _ $Select(shape = "": "", 1: " ") _ attribute.name _ ":" _ attribute.dataType _ ":" _ max _ ":" _ +attribute.required
    }
    Quit shape
}

/// The names of the XData's attributes, in order, separated by spaces.
ClassMethod Names(class As %String) As %String
{
    Set names = ""
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set names = names _ $Select(names = "": "", 1: " ") _ attribute.name
    }
    Quit names
}

/// What the product answers for the declaration: the custom attributes alphabetically, then uid, recordCreatedTime and
/// lastUpdatedTime, each with its type, its maxLength as a number (0 for a type that has none) and its required as a boolean.
ClassMethod Answer(class As %String) As %DynamicObject
{
    Kill byName
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set byName(attribute.name) = attribute
    }
    Set name = $Parameter(class, "ObjectName")
    Set answer = {"objectName": (name), "className": ("SC.Data." _ name), "description": ($Parameter(class, "Description")), "attributes": []}
    Set key = ""
    For {
        Set key = $Order(byName(key))
        Quit:key=""
        Set declared = byName(key)
        Set entry = {"name": (key), "description": (declared.description), "dataType": (declared.dataType)}
        Do entry.%Set("maxLength", +declared.maxLength, "number")
        Do entry.%Set("required", +declared.required, "boolean")
        Do entry.%Set("isCustom", 1, "boolean")
        Do answer.attributes.%Push(entry)
    }
    For key = "uid", "recordCreatedTime", "lastUpdatedTime" {
        Set entry = {"name": (key), "description": (""), "dataType": "String"}
        Do entry.%Set("maxLength", 50, "number")
        Do entry.%Set("required", 0, "boolean")
        Do entry.%Set("isCustom", 0, "boolean")
        Do answer.attributes.%Push(entry)
    }
    Quit answer
}

/// Empty when the definition the product answers (an object with objectName, className and attributes) is the declaration's
/// object: the objectName is the declaration's ObjectName, the className is SC.Data. and that name, every attribute of the XData
/// is there with the same dataType, the same maxLength for a String and the same required, uid is there and is not custom, and
/// no custom attribute is undeclared. Otherwise text that names the object, the attribute and what differs. The comparison is
/// by name, never by position.
ClassMethod Mismatch(declaration As %String, definition As %DynamicObject) As %String
{
    Set name = $Parameter(declaration, "ObjectName")
    If definition.objectName '= name Quit name _ ": the objectName is " _ definition.objectName
    If definition.className '= ("SC.Data." _ name) Quit name _ ": the className is " _ definition.className
    Kill found, declared
    Set iterator = definition.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set found(attribute.name) = attribute
    }
    Set text = ""
    Set iterator = $ClassMethod(declaration, "Attributes").%GetIterator()
    While (text = "") && iterator.%GetNext(.index, .attribute) {
        Set declared(attribute.name) = ""
        If '$Data(found(attribute.name)) {
            Set text = name _ ": " _ attribute.name _ " is missing"
        } Else {
            Set held = found(attribute.name)
            If held.dataType '= attribute.dataType {
                Set text = name _ ": " _ attribute.name _ " has the type " _ held.dataType _ ", not " _ attribute.dataType
            } ElseIf (attribute.dataType = "String") && (+held.maxLength '= +attribute.maxLength) {
                Set text = name _ ": " _ attribute.name _ " has the maxLength " _ +held.maxLength _ ", not " _ +attribute.maxLength
            } ElseIf +held.required '= +attribute.required {
                Set text = name _ ": " _ attribute.name _ " has the required " _ +held.required _ ", not " _ +attribute.required
            }
        }
    }
    If text '= "" Quit text
    If '$Data(found("uid")) Quit name _ ": uid is missing"
    Set uid = found("uid")
    If +uid.isCustom Quit name _ ": uid is custom"
    Set key = ""
    For {
        Set key = $Order(found(key))
        Quit:key=""
        Set held = found(key)
        If +held.isCustom && '$Data(declared(key)) Quit
    }
    If key '= "" Quit name _ ": " _ key _ " is not declared"
    Quit ""
}

Method TestTheThreeObjectsHaveTheirNamesStepRankAndHead()
{
    Do $$$AssertEquals($Parameter(..#Reading, "ObjectName"), "OcuHumidityReading", "the readings object")
    Do $$$AssertEquals($Parameter(..#Period, "ObjectName"), "OcuHumidPeriod", "the periods object")
    Do $$$AssertEquals($Parameter(..#Feed, "ObjectName"), "OcuFeedEvent", "the feed events object")
    Set objects = ..Objects(), pointer = 0, heads = ""
    While $ListNext(objects, pointer, class) {
        Do $$$AssertEquals($Parameter(class, "Step"), "1", class _ " is of step 1")
        Do $$$AssertEquals($Parameter(class, "Rank"), 2, class _ " has the rank of a custom object")
        If +$Parameter(class, "CarriesHead") Set heads = heads _ $Parameter(class, "ObjectName") _ " "
    }
    Do $$$AssertEquals(heads, "OcuHumidPeriod ", "only the periods object carries the head of a candidate list")
}

Method TestTheShapesAreTheOnesOfTheDesign()
{
    Do $$$AssertEquals(..Shape(..#Reading), ..#ReadingShape, "readings: names, types, maxLength and required, in order")
    Do $$$AssertEquals(..Shape(..#Period), ..#PeriodShape, "periods: names, types, maxLength and required, in order")
    Do $$$AssertEquals(..Shape(..#Feed), ..#FeedShape, "feed events: names, types, maxLength and required, in order")
}

Method TestThePeriodListsTheHeadFirstThenTheCause()
{
    Set names = ..Names(..#Period)
    Do $$$AssertEquals($Piece(names, " ", 1, 5), "kind subject state issueUid listedAt", "the head after the uid, in order")
    Do $$$AssertEquals($Piece(names, " ", 6), "cause", "the failure cause follows")
}

Method TestEveryDescriptionHoldsOnlyLettersDigitsSpacesCommasAndPeriods()
{
    Set objects = ..Objects(), pointer = 0
    While $ListNext(objects, pointer, class) {
        Set text = $Parameter(class, "Description")
        Set ok = (text ?1.(1AN,1" ",1",",1"."))
        Do $$$AssertTrue(ok, class _ ": the object's description")
        Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
        While iterator.%GetNext(.index, .attribute) {
            Set text = attribute.description
            Set ok = (text ?1.(1AN,1" ",1",",1"."))
            Do $$$AssertTrue(ok, class _ ": the description of " _ attribute.name)
        }
    }
}

Method TestEveryAttributeNameIsAllowed()
{
    Set objects = ..Objects(), pointer = 0
    While $ListNext(objects, pointer, class) {
        Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
        While iterator.%GetNext(.index, .attribute) {
            Set name = attribute.name
            Set ok = (name ?1L.31AN)
            Do $$$AssertTrue(ok, class _ ": " _ name _ " is a lowercase letter, then letters or digits, 32 at most")
            Set reserved = (",hour,uid,recordCreatedTime,lastUpdatedTime," [ ("," _ name _ ","))
            Do $$$AssertNotTrue(reserved, class _ ": " _ name _ " is not a name the product refuses or keeps")
        }
    }
}

Method TestThePeriodDescribesWhereTheSoftGoodsBlockIsWorked()
{
    Set text = ##class(%Dictionary.CompiledClass).%OpenId(..#Period).Description
    Set text = $Replace($Translate(text, $Char(13)), $Char(10), " ")
    Do $$$AssertTrue(text [ ..#SoftGoodsSentence, "the class says the soft goods block is not stored and is worked on read")
}

Method TestTheThreeSettingsHaveTheirKeysDefaultsAndStep()
{
    Set class = "OcuDocket.Ops.HumidityThresholdSetting"
    Do $$$AssertEquals($Parameter(class, "Key"), "humidity-threshold", "the threshold's key")
    Do $$$AssertEquals($Parameter(class, "Default") _ "", "90", "the threshold's default, as text")
    Do $$$AssertEquals($Parameter(class, "Step"), "1", "the threshold is of step 1")
    Set class = "OcuDocket.Ops.ShortestHumidPeriodSetting"
    Do $$$AssertEquals($Parameter(class, "Key"), "shortest-humid-period", "the shortest period's key")
    Do $$$AssertEquals($Parameter(class, "Default") _ "", "12", "the shortest period's default, as text")
    Do $$$AssertEquals($Parameter(class, "Step"), "1", "the shortest period is of step 1")
    Set class = "OcuDocket.Ops.StormLookAheadSetting"
    Do $$$AssertEquals($Parameter(class, "Key"), "storm-look-ahead", "the look ahead's key")
    Do $$$AssertEquals($Parameter(class, "Default") _ "", "48", "the look ahead's default, as text")
    Do $$$AssertEquals($Parameter(class, "Step"), "1", "the look ahead is of step 1")
}

/// Step 1 declares no setting for the soft goods categories: no setting declaration of step 1 has such a key. Epic 27 adds that
/// setting with its own step, so the declarations of other steps are not read.
Method TestNoSettingHasASoftGoodsKey()
{
    Set rs = ##class(%ResultSet).%New("%Dictionary.ClassDefinitionQuery:SubclassOf")
    Do $$$AssertStatusOK(rs.Execute("OcuDocket.Ops.SettingDeclaration"), "the setting declarations are listed")
    Set count = 0, soft = 0
    While rs.Next() {
        Set count = count + 1
        If ($Parameter(rs.Get("Name"), "Step") = "1") && ($Parameter(rs.Get("Name"), "Key") [ "soft-goods") Set soft = soft + 1
    }
    Do $$$AssertTrue(count >= 4, "the minimum-days setting and the three of step 1 are there")
    Do $$$AssertEquals(soft, 0, "none of step 1 has a key with soft-goods in it")
}

/// The longest value a String attribute of the declaration takes, from its XData; -1 when there is no such attribute.
ClassMethod MaxLengthOf(class As %String, name As %String) As %Integer
{
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name = name Quit
    }
    Quit $Select($Get(attribute) = "": -1, attribute.name '= name: -1, 1: +attribute.maxLength)
}

/// Each code of the list (separated by spaces) fits the attribute that holds it.
Method CheckCodes(class As %String, name As %String, codes As %String)
{
    Set max = ..MaxLengthOf(class, name)
    For position = 1:1:$Length(codes, " ") {
        Set code = $Piece(codes, " ", position)
        Do $$$AssertTrue((max > 0) && ($Length(code) <= max), class _ ": " _ code _ " (" _ $Length(code) _ ") fits " _ name _ " (" _ max _ ")")
    }
}

/// The text of the class comment of the declaration, on one line.
ClassMethod Comment(class As %String) As %String
{
    Set text = ##class(%Dictionary.CompiledClass).%OpenId(class).Description
    Quit $Replace($Translate(text, $Char(13)), $Char(10), " ")
}

Method TestEveryValueCodeFitsItsAttributeAndTheClassCommentsNameThem()
{
    Set text = ..Comment(..#Reading)
    Do $$$AssertTrue(text [ "The source is weather-source or recorded-sample, and the reading type is current or forecast.", "the readings class names its source and type codes")
    Set text = ..Comment(..#Feed)
    Do $$$AssertTrue(text [ "The outcome is good, no-answer, refused-connection or unreadable-answer.", "the feed events class names its four outcome codes")
    Do ..CheckCodes(..#Reading, "source", ..#SourceCodes)
    Do ..CheckCodes(..#Reading, "readingType", ..#TypeCodes)
    Do ..CheckCodes(..#Feed, "outcome", ..#OutcomeCodes)
}

/// Step 1 declares no soft goods categories setting, and no attribute of the three objects is about soft goods categories.
Method TestNoDeclarationOfStepOneIsAboutSoftGoodsCategories()
{
    Set rs = ##class(%ResultSet).%New("%Dictionary.ClassDefinitionQuery:SubclassOf")
    Do $$$AssertStatusOK(rs.Execute("OcuDocket.Ops.SettingDeclaration"), "the setting declarations are listed")
    Set bad = ""
    While rs.Next() {
        Set class = rs.Get("Name")
        If $Parameter(class, "Step") '= "1" Continue
        Set key = $ZConvert($Parameter(class, "Key"), "L")
        If (key [ "soft") || (key [ "categor") Set bad = bad _ class _ " "
    }
    Do $$$AssertEquals(bad, "", "no setting key is about soft goods or categories")
    Set objects = ..Objects(), pointer = 0, bad = ""
    While $ListNext(objects, pointer, class) {
        Set names = $ZConvert(..Names(class), "L")
        If (names [ "soft") || (names [ "categor") Set bad = bad _ class _ " "
    }
    Do $$$AssertEquals(bad, "", "no attribute of the three objects is about soft goods or categories")
}

Method TestMismatchIsEmptyForTheAnswerOfTheProduct()
{
    Set objects = ..Objects(), pointer = 0
    While $ListNext(objects, pointer, class) {
        Do $$$AssertEquals(..Mismatch(class, ..Answer(class)), "", class _ ": the product's answer matches")
    }
}

Method TestMismatchNamesTheObjectWhenItsNameOrClassDiffers()
{
    Set answer = ..Answer(..#Feed)
    Set answer.objectName = "OcuFeedEvents"
    Do $$$AssertTrue(..Mismatch(..#Feed, answer) [ "OcuFeedEvent: the objectName is OcuFeedEvents", "another objectName")
    Set answer = ..Answer(..#Feed)
    Set answer.className = "SC.Data.Other"
    Do $$$AssertTrue(..Mismatch(..#Feed, answer) [ "the className is SC.Data.Other", "another className")
}

Method TestMismatchNamesAnAttributeWithAnotherType()
{
    Set answer = ..Answer(..#Period)
    Set iterator = answer.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name = "hours" Set attribute.dataType = "Numeric"
    }
    Set text = ..Mismatch(..#Period, answer)
    Do $$$AssertTrue(text [ "OcuHumidPeriod: hours has the type Numeric, not Integer", "the type that differs is named: " _ text)
}

Method TestMismatchNamesAMissingAttribute()
{
    Set answer = ..Answer(..#Period)
    Set kept = []
    Set iterator = answer.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name '= "listedAt" Do kept.%Push(attribute)
    }
    Set answer.attributes = kept
    Set text = ..Mismatch(..#Period, answer)
    Do $$$AssertTrue(text [ "OcuHumidPeriod: listedAt is missing", "the missing attribute is named: " _ text)
}

Method TestMismatchNamesAnAttributeWithAnotherMaxLengthOrRequired()
{
    Set answer = ..Answer(..#Reading)
    Set iterator = answer.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name = "source" Do attribute.%Set("maxLength", 17, "number")
    }
    Set text = ..Mismatch(..#Reading, answer)
    Do $$$AssertTrue(text [ "OcuHumidityReading: source has the maxLength 17, not 16", "the maxLength that differs is named: " _ text)
    Set answer = ..Answer(..#Reading)
    Set iterator = answer.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name = "humidity" Do attribute.%Set("required", 0, "boolean")
    }
    Set text = ..Mismatch(..#Reading, answer)
    Do $$$AssertTrue(text [ "OcuHumidityReading: humidity has the required 0, not 1", "the required that differs is named: " _ text)
}

Method TestMismatchNamesAnUndeclaredCustomAttribute()
{
    Set answer = ..Answer(..#Feed)
    Set extra = {"name": "extra", "description": "", "dataType": "String"}
    Do extra.%Set("maxLength", 8, "number")
    Do extra.%Set("required", 0, "boolean")
    Do extra.%Set("isCustom", 1, "boolean")
    Do answer.attributes.%Push(extra)
    Set text = ..Mismatch(..#Feed, answer)
    Do $$$AssertTrue(text [ "OcuFeedEvent: extra is not declared", "the undeclared attribute is named: " _ text)
}

Method TestMismatchNamesAMissingUid()
{
    Set answer = ..Answer(..#Feed)
    Set kept = []
    Set iterator = answer.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name '= "uid" Do kept.%Push(attribute)
    }
    Set answer.attributes = kept
    Do $$$AssertTrue(..Mismatch(..#Feed, answer) [ "OcuFeedEvent: uid is missing", "a definition without uid differs")
}

}
