#Requires AutoHotkey v2.0
#Include %A_LineFile%\..\Json.ahk

LayoutConfigPath() {
    return A_AppData "\PersonalAhkScripts\WindowLayoutLauncher\layouts.json"
}

LayoutDefaultsPath() {
    return A_ScriptDir "\..\defaults\layouts.json"
}

LoadLayoutFile(path) {
    if !FileExist(path)
        return {ok: true, missing: true, data: Map()}
    try {
        text := FileRead(path, "UTF-8")
        if (SubStr(text, 1, 1) = Chr(0xFEFF))
            text := SubStr(text, 2)
        data := JsonParse(text)
    } catch as err {
        return {ok: false, missing: false, error: "Could not read layouts.json. The file was kept. " err.Message, data: Map()}
    }
    if !(data is Map) || (data.Has("layouts") && !(data["layouts"] is Array))
        return {ok: false, missing: false, error: "layouts.json has an unexpected shape. The file was kept.", data: Map()}
    return {ok: true, missing: false, data: data}
}

CustomExactLayouts(data) {
    found := []
    if !(data is Map) || !data.Has("layouts") || !(data["layouts"] is Array)
        return found
    for item in data["layouts"] {
        if !(item is Map) || !JsonIsTrue(item.Has("custom") ? item["custom"] : false)
            continue
        if !item.Has("kind") || item["kind"] != "exact"
            continue
        if !item.Has("id") || !item.Has("label") || !(item["label"] is String) || Trim(item["label"]) = ""
            continue
        if !item.Has("width") || !item.Has("height") || !(item["width"] is Integer) || !(item["height"] is Integer)
            continue
        if (item["width"] < 1 || item["height"] < 1)
            continue
        found.Push({id: item["id"], label: item["label"], width: item["width"], height: item["height"]})
    }
    return found
}

ParseExactSize(text) {
    text := Trim(text)
    if !RegExMatch(text, "^(\d+)\s*(?:[xX×*,]|\s)\s*(\d+)$", &match)
        return {ok: false, error: "Use width x height, for example 1280x720."}
    width := Number(match[1])
    height := Number(match[2])
    if !(width is Integer) || !(height is Integer) || width < 1 || height < 1
        return {ok: false, error: "Width and height must be whole numbers greater than zero."}
    return {ok: true, width: width, height: height}
}

SaveCustomExact(path, defaultsPath, label, width, height) {
    if !(width is Integer) || !(height is Integer) || width < 1 || height < 1
        return "The captured window has no size to save."
    label := Trim(label)
    if (label = "")
        return "The size needs a name."
    if !FileExist(path) {
        if !FileExist(defaultsPath)
            return "The default layout file is missing."
        SplitPath path, , &directory
        DirCreate directory
        FileCopy defaultsPath, path, 0
    }
    before := FileRead(path, "UTF-8")
    loaded := LoadLayoutFile(path)
    if !loaded.ok
        return loaded.error
    data := loaded.data
    if !data.Has("schemaVersion")
        data["schemaVersion"] := 1
    if !data.Has("settings")
        data["settings"] := Map("openMenuHotkey", "^#z", "showTrayNotifications", JsonBool(true))
    if !data.Has("layouts")
        data["layouts"] := []
    for item in CustomExactLayouts(data) {
        if (item.label = label)
            return "That name is already used."
    }
    entry := Map()
    entry["id"] := "custom-" A_Now "-" A_TickCount
    entry["label"] := label
    entry["group"] := "Exact sizes"
    entry["kind"] := "exact"
    entry["width"] := width
    entry["height"] := height
    entry["custom"] := JsonBool(true)
    data["layouts"].Push(entry)
    written := WriteLayoutFile(path, data)
    if (written != "") {
        try {
            restored := FileOpen(path, "w", "UTF-8-RAW")
            restored.Write(before)
            restored.Close()
        }
        return written
    }
    return ""
}

DeleteCustomExact(path, id) {
    if !FileExist(path)
        return "There is no custom size file to edit."
    before := FileRead(path, "UTF-8")
    loaded := LoadLayoutFile(path)
    if !loaded.ok
        return loaded.error
    layouts := loaded.data["layouts"]
    removed := false
    index := layouts.Length
    while (index >= 1) {
        item := layouts[index]
        if (item is Map && item.Has("id") && item["id"] = id && JsonIsTrue(item.Has("custom") ? item["custom"] : false)) {
            layouts.RemoveAt(index)
            removed := true
        }
        index--
    }
    if !removed
        return "That custom size is no longer in the file."
    written := WriteLayoutFile(path, loaded.data)
    if (written != "") {
        try {
            restored := FileOpen(path, "w", "UTF-8-RAW")
            restored.Write(before)
            restored.Close()
        }
        return written
    }
    return ""
}

WriteLayoutFile(path, data) {
    temp := path ".tmp"
    try {
        output := FileOpen(temp, "w", "UTF-8-RAW")
        if !output
            throw Error("Could not write a temporary layout file.")
        output.Write(JsonStringify(data) "`n")
        output.Close()
        FileMove temp, path, 1
    } catch as err {
        try FileDelete temp
        return "Could not save layouts.json. The previous file was kept. " err.Message
    }
    return ""
}
