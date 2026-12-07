# Personal AHK Scripts

Open-source, source-first AutoHotkey v2 utilities for this Windows desktop.

## Window Layout Launcher

The first utility is a safe Sizer-style layout launcher. Press `Ctrl + Win + Z`
to open one popup menu for the window that was active at that moment. It will
offer exact outer-window sizes and monitor-relative layouts without injecting a
DLL or installing per-layout global shortcuts. Under Exact sizes, the first line shows the captured window size. Place at
chooses where the next exact size lands. Center is the default. Choosing a
place does not move a window, and the size menu stays open. New size asks for
a width and height. Save current size stores the captured outer size. Both go
into layouts.json. Delete custom size is on the tray icon.
Saving or deleting a size does not move a window. If layouts.json cannot be
read, it is left in place and the built-in sizes stay available.

Run the launcher with:

```powershell
.\Run-WindowLayoutLauncher.ps1
```

Run geometry tests with:

```powershell
& "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut .\tests\LayoutGeometry.Tests.ahk
```

Create a source package with:

```powershell
.\Package-Source.ps1
```

## ChatGPT Mini toggle

Run `src/ChatGPTMiniToggle.ahk` with 64-bit AutoHotkey v2, then use the
shortcut shown under **Keyboard shortcuts → Show Mini**. While Mini is visible,
the shortcut hides its window, including when another app has focus. When Mini
is hidden, ChatGPT handles the shortcut and focuses the composer.

The helper checks `keybindings.json` in `CODEX_HOME` (normally `~/.codex`)
every half second. Changing **Show Mini** releases the old binding. Clearing it
turns off the helper’s hotkey. Resetting it uses the app’s Windows default,
`Win+Alt+P`, when available.

The helper identifies the Mini document through Windows UI Automation. If an
app update changes the route or window styles, the shortcut falls back to
ChatGPT. To stop the helper, select **Exit** from its AutoHotkey tray menu.

Run `tests/ChatGPTMiniToggle.Tests.ahk` with the same interpreter to check
window matching and live shortcut edits. Pass `/probe` to print the visible Mini window handle,
or zero, without changing focus.
