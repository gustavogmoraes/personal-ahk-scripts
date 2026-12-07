#Requires AutoHotkey v2.0

class JsonBool {
    __New(value) {
        this.Value := !!value
    }
}

JsonIsTrue(value) {
    return value is JsonBool && value.Value
}

JsonParse(text) {
    parser := JsonParser(text)
    return parser.Parse()
}

JsonStringify(value, depth := 0) {
    if value is JsonNull
        return "null"
    if value is JsonBool
        return value.Value ? "true" : "false"
    if value is String
        return JsonQuote(value)
    if value is Integer
        return String(value)
    if value is Float
        return String(value)
    pad := ""
    loop depth
        pad .= "  "
    inner := pad "  "
    if value is Array {
        if (value.Length = 0)
            return "[]"
        lines := []
        for item in value
            lines.Push(inner JsonStringify(item, depth + 1))
        return "[`n" JsonJoin(lines, ",`n") "`n" pad "]"
    }
    if value is Map {
        if (value.Count = 0)
            return "{}"
        lines := []
        for key, item in value
            lines.Push(inner JsonQuote(String(key)) ": " JsonStringify(item, depth + 1))
        return "{`n" JsonJoin(lines, ",`n") "`n" pad "}"
    }
    throw Error("Cannot write an unsupported JSON value.")
}

JsonJoin(lines, separator) {
    text := ""
    for index, line in lines
        text .= (index = 1 ? "" : separator) line
    return text
}

JsonQuote(value) {
    out := '"'
    loop parse value {
        char := A_LoopField
        code := Ord(char)
        if (char = '"')
            out .= '\"'
        else if (char = "\")
            out .= "\\"
        else if (char = "`b")
            out .= "\b"
        else if (char = "`f")
            out .= "\f"
        else if (char = "`n")
            out .= "\n"
        else if (char = "`r")
            out .= "\r"
        else if (char = "`t")
            out .= "\t"
        else if (code < 32)
            out .= Format("\u{:04X}", code)
        else
            out .= char
    }
    return out '"'
}

class JsonParser {
    __New(text) {
        this.text := text
        this.pos := 1
        this.len := StrLen(text)
    }

    Parse() {
        this.Skip()
        value := this.ReadValue()
        this.Skip()
        if (this.pos <= this.len)
            throw Error("Unexpected text after the JSON value.")
        return value
    }

    ReadValue() {
        if (this.pos > this.len)
            throw Error("Unexpected end of JSON.")
        char := this.Peek()
        if (char = "{")
            return this.ReadObject()
        if (char = "[")
            return this.ReadArray()
        if (char = '"')
            return this.ReadString()
        if (char = "t")
            return this.ReadLiteral("true", JsonBool(true))
        if (char = "f")
            return this.ReadLiteral("false", JsonBool(false))
        if (char = "n")
            return this.ReadLiteral("null", JsonNull())
        if (char = "-" || (Ord(char) >= 48 && Ord(char) <= 57))
            return this.ReadNumber()
        throw Error("Unexpected JSON at position " this.pos ".")
    }

    ReadObject() {
        this.Expect("{")
        obj := Map()
        this.Skip()
        if (this.Peek() = "}") {
            this.pos++
            return obj
        }
        loop {
            this.Skip()
            if (this.Peek() != '"')
                throw Error("JSON object key must be a string.")
            key := this.ReadString()
            this.Skip()
            this.Expect(":")
            this.Skip()
            obj[key] := this.ReadValue()
            this.Skip()
            if (this.Peek() = ",") {
                this.pos++
                continue
            }
            this.Expect("}")
            break
        }
        return obj
    }

    ReadArray() {
        this.Expect("[")
        arr := []
        this.Skip()
        if (this.Peek() = "]") {
            this.pos++
            return arr
        }
        loop {
            this.Skip()
            arr.Push(this.ReadValue())
            this.Skip()
            if (this.Peek() = ",") {
                this.pos++
                continue
            }
            this.Expect("]")
            break
        }
        return arr
    }

    ReadString() {
        this.Expect('"')
        out := ""
        while (this.pos <= this.len) {
            char := this.Peek()
            this.pos++
            if (char = '"')
                return out
            if (char != "\") {
                out .= char
                continue
            }
            if (this.pos > this.len)
                throw Error("Unfinished JSON string escape.")
            esc := this.Peek()
            this.pos++
            if (esc = '"')
                out .= '"'
            else if (esc = "\")
                out .= "\"
            else if (esc = "/")
                out .= "/"
            else if (esc = "b")
                out .= "`b"
            else if (esc = "f")
                out .= "`f"
            else if (esc = "n")
                out .= "`n"
            else if (esc = "r")
                out .= "`r"
            else if (esc = "t")
                out .= "`t"
            else if (esc = "u") {
                hex := SubStr(this.text, this.pos, 4)
                if (StrLen(hex) != 4 || !RegExMatch(hex, "^[0-9A-Fa-f]{4}$"))
                    throw Error("Invalid JSON unicode escape.")
                out .= Chr(Number("0x" hex))
                this.pos += 4
            } else
                throw Error("Invalid JSON string escape.")
        }
        throw Error("Unfinished JSON string.")
    }

    ReadNumber() {
        start := this.pos
        if (this.Peek() = "-")
            this.pos++
        this.ReadDigits()
        dotted := false
        if (this.pos <= this.len && this.Peek() = ".") {
            dotted := true
            this.pos++
            this.ReadDigits()
        }
        if (this.pos <= this.len && (this.Peek() = "e" || this.Peek() = "E")) {
            dotted := true
            this.pos++
            if (this.pos <= this.len && (this.Peek() = "+" || this.Peek() = "-"))
                this.pos++
            this.ReadDigits()
        }
        token := SubStr(this.text, start, this.pos - start)
        return Number(token)
    }

    ReadDigits() {
        start := this.pos
        while (this.pos <= this.len) {
            char := this.Peek()
            code := Ord(char)
            if (code < 48 || code > 57)
                break
            this.pos++
        }
        if (this.pos = start)
            throw Error("Expected a number.")
    }

    ReadLiteral(word, value) {
        if (SubStr(this.text, this.pos, StrLen(word)) != word)
            throw Error("Invalid JSON value.")
        this.pos += StrLen(word)
        return value
    }

    Expect(char) {
        if (this.pos > this.len || this.Peek() != char)
            throw Error("Expected " char " at position " this.pos ".")
        this.pos++
    }

    Peek() {
        return SubStr(this.text, this.pos, 1)
    }

    Skip() {
        while (this.pos <= this.len) {
            char := this.Peek()
            if (char != " " && char != "`t" && char != "`n" && char != "`r")
                break
            this.pos++
        }
    }
}

class JsonNull {
}
