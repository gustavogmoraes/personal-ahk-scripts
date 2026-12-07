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
