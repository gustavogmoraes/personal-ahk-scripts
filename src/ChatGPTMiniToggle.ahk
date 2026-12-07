#Requires AutoHotkey v2.0 64-bit
#SingleInstance Force

if A_LineFile = A_ScriptFullPath {
    HotIf((*) => VisibleMini())
    Hotkey("$^Home", HideMini)
    HotIf()
}

HideMini(*) {
    if hwnd := VisibleMini()
        WinHide("ahk_id " hwnd)
    KeyWait("Home")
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
