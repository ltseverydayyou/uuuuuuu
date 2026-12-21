# ExecUI

Standalone Android executor interfaces and recovered UI scripts. Execute a complete `.luau` file with your Android Roblox executor. Interface code is bundled into each file; optional images can be downloaded separately.

## Files

| File | Interface |
| --- | --- |
| `CodexUI.luau` | Original animated sidebar, highlighted editor, tabs, local library, saved scripts, script hub and settings. |
| `TrigonUI.luau` | Original loading animation, topbar button, bottom navigation, editor, tabs, script hub, saved scripts, console and player controls. |
| `VegaXUI.luau` | Original striped intro, sidebar, editor, tab arrows and renaming, script hub, saved scripts, accent and FPS settings. |
| `FluxusX.luau` | Recovered Fluxus X with Main and Coral modes, in-session switching, safe-area positioning and language options. |
| `DeltaUI.luau` | Delta public-source snapshot with compatibility fallbacks for executors lacking Delta-native services. |

The obsolete interface key/whitelist services and Trigon's old startup request have been removed. Loading an interface does not erase or overwrite host executor globals.

## Image assets

Codex, Trigon, Vega X and Fluxus X use `assetImg()` for their numeric Roblox image IDs. They prefer local `getcustomasset("ExecIcons/<asset-id>.png")`. Missing files are fetched from:

https://ltseverydayyou.github.io/uuuuuuu/ExecUI/ExecIcons/<asset-id>.png

The script saves the PNG to the executor's `ExecIcons` folder before using it. If filesystem access, downloading or custom asset loading fails, the original `rbxassetid://` URI is used.

The `ExecIcons/` directory holds 56 images and `asset_index.json`. Images are Roblox public thumbnail PNGs, not guaranteed original-resolution assets. `ExecIcons/InstallIcons.luau` can cache and test the entire icon set in an executor. No localhost server is required.

## Controls

- **Codex:** drag the left handle to reveal the sidebar. Editor buttons create a tab, save the current tab, execute clipboard contents, clear the editor and execute code. Saved scripts support running, loading, deleting and auto execution.
- **Trigon:** the topbar logo reopens the interface. The bottom right logo saves the current editor script; Home's Add Script imports clipboard contents. The editor's `+` creates tabs and `x` closes them. Script hub results load into the editor. Settings contains the player sliders, FPS limit, tab saving and optional desktop connection. The console keeps 200 messages and supports its original filters.
- **Vega X:** the floating logo hides/reopens the menu; its dotted handle can be dragged. The next tab arrow creates a tab when at the end. The pencil renames it. Save uses the current tab's name. Saved Scripts in the sidebar provides run, load, auto execution and delete controls. Hub titles load scripts into the editor; their play buttons execute them.

Clipboard buttons use the executor API when available. If it fails, a paste dialog lets you long press to paste and then tap Done. Syntax and runtime errors appear in a temporary notification.

Settings, tabs and scripts are stored using the host executor's filesystem in `ExecUIData/Codex`, `ExecUIData/Trigon` and `ExecUIData/VegaX`. File support is optional; a notification explains when saving is limited to the current session.

Optional desktop connections accept an HTTP(S) base URL or the original Base64 connection code. A compatible server exposes `GET /readcontent` and `GET /clear`, returning `No_Data_Set_Here` when idle. Connect/Dev Mode toggles the connection. It does not connect automatically on load.

## Compatibility

Execution, clipboard, FPS, HTTP and persistence depend on the host executor's available APIs. Third-party scripts can have their own compatibility, availability and key requirements.

Codex's V-Sync option uses an available maximum-FPS API or a 60 FPS fallback; it does not add native display synchronization.

## Credits

Original interface uploads by AlysseTeam. Vega X's original in-interface development credits to 1 F0 and Rudy were preserved. Trigon's bundled lexer credits stevedonovan, ryanjmulder, mpeterv, Tieske, boatbomber, Sleitnick and howmanysmall, and derives from https://github.com/stevedonovan/Penlight. Its original slider implementation was replaced.
