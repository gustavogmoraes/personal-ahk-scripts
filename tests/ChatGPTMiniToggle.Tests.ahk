#Requires AutoHotkey v2.0 64-bit
#Include ../src/ChatGPTMiniToggle.ahk

if A_Args.Length && A_Args[1] = "/probe" {
    FileAppend(VisibleMini() "`n", "*")
    ExitApp()
}

for url, expected in Map(
    "app://-/index.html?initialRoute=/avatar-overlay", true,
    "app://-/index.html?theme=dark&initialRoute=%2Favatar-overlay&v=1", true,
    "app://-/index.html?initialRoute=/settings", false,
    "app://-/index.html?initialRoute=/avatar-overlay-other", false,
    "app://-/index.html?route=/thread#initialRoute=/avatar-overlay", false,
    "app://-/index.html?text=initialRoute=/avatar-overlay", false,
    "https://example.com/?initialRoute=/avatar-overlay", false
) {
    if !!IsMiniUrl(url) != expected
        throw Error("Incorrect Mini route match: " url)
}
FileAppend("Mini route checks passed.`n", "*")

; Exercise one running binding manager across successive file saves.
fixture := A_Temp "\mini-bindings-" DllCall("GetCurrentProcessId") ".json"
watcher := MiniShortcut(fixture, (*) => false, (*) => 0)
CheckBinding(text, expected) {
    global fixture, watcher
    file := FileOpen(fixture, "w", "UTF-8-RAW")
    file.Write(text)
    file.Close()
    watcher.Refresh()
    if watcher.binding != expected
        throw Error("Expected [" expected "], got [" watcher.binding "] for " text)
}

try {
    CheckBinding('[{"command":"openAvatarOverlay","key":"Ctrl+Home"}]', "^home")
    CheckBinding('[{"command":"openAvatarOverlay","key":"CmdOrCtrl+Shift+F8"}]', "^+f8")
    CheckBinding('[{"command":"openAvatarOverlay","key":"Alt+PageDown"}]', "!PgDn")
    CheckBinding('[{"command":"openAvatarOverlay","key":"Alt+F8"},{"command":"openAvatarOverlay","key":"Alt+F9"}]', "!f8")
    CheckBinding('[{"command":"focusQuickChat","key":"Alt+F8"},{"command":"openAvatarOverlay","key":null}]', "")
    CheckBinding('[{"command":"focusQuickChat","key":"Alt+F8"}]', "!f8")
    CheckBinding('[{"command":"openAvatarOverlay","key":"Ctrl+K Ctrl+M"}]', "")
    CheckBinding('[{"command":"openAvatarOverlay","key":"Ctrl+J"},{"command":"openAvatarOverlay","key":null}]', "")
    CheckBinding("[]", "!#p")
    CheckBinding('[{"command":"newTask","key":"Option+Super+P"}]', "")
    CheckBinding("{", "")
    CheckBinding('[{"command":"openAvatarOverlay","key":"Shift+Insert"}]', "+insert")
    FileDelete(fixture)
    watcher.Refresh()
    if watcher.binding != "!#p"
        throw Error("Missing keymap should restore the Windows default.")
} finally {
    if FileExist(fixture)
        FileDelete(fixture)
}
FileAppend("Live binding replacement, clear, reset and recovery checks passed.`n", "*")
ExitApp()
