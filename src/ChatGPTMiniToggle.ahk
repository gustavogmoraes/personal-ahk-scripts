#Requires AutoHotkey v2.0 64-bit
#SingleInstance Force
#Include %A_LineFile%\..\Json.ahk

if A_LineFile = A_ScriptFullPath {
    home := EnvGet("CODEX_HOME")
    if !home
        home := EnvGet("USERPROFILE") "\.codex"
    shortcut := MiniShortcut(home "\keybindings.json", (*) => VisibleMini(), HideMini)
    shortcut.Refresh()
    SetTimer(ObjBindMethod(shortcut, "Refresh"), 500)
}

class MiniShortcut {
    __New(path, context, handler) {
        this.path := path
        this.context := context
        this.handler := handler
        this.binding := ""
    }

    Refresh() {
        try text := FileRead(this.path, "UTF-8")
        catch OSError as err
            text := (err.Number = 2 || err.Number = 3) ? "[]" : "invalid"
        if this.HasOwnProp("previous") && this.previous == text
            return
        this.previous := text
        binding := ""
        json := Trim(text, " `t`r`n" Chr(0xFEFF))
        try binding := MiniBinding(JsonParse(json = "" ? "[]" : json))
        if binding = this.binding
            return
        HotIf(this.context)
        try {
            if this.binding
                Hotkey("$" this.binding, "Off")
            this.binding := ""
            if binding {
                Hotkey("$" binding, this.handler.Bind(RegExReplace(binding, "^[#^!+]+")), "On")
                this.binding := binding
            }
        } catch ValueError {
            ; An accelerator that this AutoHotkey runtime cannot register stays inactive.
        } finally {
            HotIf()
        }
    }
}

MiniBinding(entries) {
    ; Codex registers the first global accelerator. A null entry clears the command.
    if !(entries is Array)
        return ""
    current := [], legacy := []
    fallback := MiniChord("Super+Alt+P") ; Windows default when Show Mini has no override.
    for entry in entries {
        if !(entry is Map) || !entry.Has("command") || !entry.Has("key")
            return ""
        key := entry["key"]
        switch entry["command"] {
            case "openAvatarOverlay": current.Push(key)
            case "focusQuickChat": legacy.Push(key)
            default:
                if key is String && MiniChord(key) = fallback
                    fallback := ""
        }
    }
    keys := current.Length ? current : legacy
    if !keys.Length
        return fallback
    for key in keys
        if !(key is String)
            return ""
    return MiniChord(keys[1])
}

MiniChord(accelerator) {
    static modifiers := Map("ctrl", "^", "control", "^", "cmdorctrl", "^", "commandorcontrol", "^",
        "alt", "!", "option", "!", "shift", "+", "super", "#", "command", "#", "cmd", "#", "meta", "#", "win", "#")
    static aliases := Map("pageup", "PgUp", "pagedown", "PgDn", "return", "Enter", "escape", "Esc",
        "numadd", "NumpadAdd", "numsub", "NumpadSub", "nummult", "NumpadMult",
        "numdiv", "NumpadDiv", "numdec", "NumpadDot", "plus", "+", "volumeup", "Volume_Up",
        "volumedown", "Volume_Down", "volumemute", "Volume_Mute", "mediaplaypause", "Media_Play_Pause",
        "medianexttrack", "Media_Next", "mediaprevioustrack", "Media_Prev", "mediastop", "Media_Stop",
        "printscreen", "PrintScreen", "mouseback", "XButton1", "mouseforward", "XButton2")
    parts := StrSplit(StrLower(Trim(accelerator)), "+")
    mods := "", key := ""
    for part in parts {
        if modifiers.Has(part) {
            mods .= modifiers[part]
            continue
        }
        if key || !part || RegExMatch(part, "\s")
            return ""
        key := aliases.Get(part, part)
    }
    if !key
        return ""
    if RegExMatch(key, "^num([0-9])$", &digit)
        key := "Numpad" digit[1]
    if StrLen(key) = 1 && !RegExMatch(key, "^[a-z0-9]$") {
        scan := DllCall("VkKeyScanW", "ushort", Ord(key), "short")
        if scan = -1
            return ""
        mods .= (scan & 0x100 ? "+" : "") (scan & 0x200 ? "^" : "") (scan & 0x400 ? "!" : "")
        key := Format("vk{:02X}", scan & 0xff)
    }
    if !RegExMatch(key, "i)^[a-z0-9_]+$") || !GetKeyVK(key)
        return ""
    prefix := ""
    for mod in ["^", "!", "+", "#"]
        if InStr(mods, mod)
            prefix .= mod
    return prefix key
}

HideMini(key, *) {
    if hwnd := VisibleMini()
        WinHide("ahk_id " hwnd)
    KeyWait(key)
}

VisibleMini() {
    for hwnd in WinGetList("ahk_class Chrome_WidgetWin_1 ahk_exe ChatGPT.exe") {
        try {
            ; Mini is a topmost tool window. Other overlays can share these styles.
            style := WinGetExStyle("ahk_id " hwnd)
            if (style & 0x88) = 0x88 && !DllCall("IsIconic", "ptr", hwnd)
                && IsMiniDocument(hwnd)
                return hwnd
        }
    }
    return 0
}

IsMiniDocument(hwnd) {
    ; Windows UI Automation exposes the actual Electron document URL.
    static automation := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}",
        "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
    static document := DocumentCondition(automation)
    root := 0, element := 0
    value := Buffer(24, 0)
    try {
        ComCall(6, automation, "ptr", hwnd, "ptr*", &root) ; ElementFromHandle
        ComCall(5, root, "int", 4, "ptr", document, "ptr*", &element) ; FindFirst descendant
        if !element
            return false
        ComCall(10, element, "int", 30045, "ptr", value) ; UIA_ValueValuePropertyId
        if NumGet(value, 0, "ushort") != 8 ; VT_BSTR
            return false
        url := StrGet(NumGet(value, 8, "ptr"), "UTF-16")
        return IsMiniUrl(url)
    } finally {
        DllCall("oleaut32\VariantClear", "ptr", value)
        if element
            ObjRelease(element)
        if root
            ObjRelease(root)
    }
}

IsMiniUrl(url) {
    return RegExMatch(url, "^app://-/index\.html\?(?:[^#&]*&)*initialRoute=(?:/|%2[Ff])avatar-overlay(?:[&#]|$)")
}

DocumentCondition(automation) {
    type := Buffer(24, 0)
    NumPut("ushort", 3, type) ; VT_I4
    NumPut("int", 50030, type, 8) ; UIA_DocumentControlTypeId
    condition := 0
    ComCall(23, automation, "int", 30003, "ptr", type, "ptr*", &condition)
    return ComValue(13, condition, 1)
}
