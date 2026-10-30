# Arceus appearance

Run `ArceusCustomizationModule.luau` in Arceus X. Open the panel with **Style**, **Settings → Appearance → Customize**, or **Right Shift** on a keyboard.

Tested on Arceus X 2.3.8 for Android. Arceus updates that replace its UI may need a compatibility update.

- **Icon:** custom image, size in pixels, corner radius, image fit, padding, tint, opacity, border, rainbow border, and saved position.
- **Window:** background image, image opacity and tint, panel transparency, window opacity, window size, corners, and title.
- **Colors:** accent, panel, and text colors, with quick accent presets.
- **Presets:** save, load, and delete named appearances; reload images; reconnect to a reloaded Arceus UI; reset; or unload.

Use an asset ID, an `rbxassetid://` image, a direct PNG/JPG/WebP URL, or an image file in the executor workspace. Press **Apply** after entering an image. Failed downloads keep the previous image. Blank image fields restore the original. **R** restores an individual numeric control. Blank color fields use native colors.

For a clearer background image, raise **Panel transparency**. **Image opacity** controls the image itself. A white tint preserves its original colors. There is no extra dimming overlay.

Changes save automatically in `ArceusCustom/Settings.json`. Named presets are in `ArceusCustom/Profiles`. Existing settings are migrated once, with the old file kept as `Settings.legacy.json`. If you hide the native icon, the Style shortcut stays available.

**Preview** hides the panel. **Reset all** restores the native appearance and clears the saved customization. **Unload** restores the properties changed by the module, removes its UI and connections, and keeps the saved appearance for the next run. Running the script again replaces the previous copy.

```luau
local ACX = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/ArceusCustomizationModule.luau"))()

ACX.set("iconPixels", 64)
ACX.set("iconRadius", 6)
ACX.set("accentColor", "#AD8CFF")
ACX.set("panelFade", 0.5)
```

The returned module also provides `get()`, `open()`, `close()`, `save()`, `savePreset(name)`, `loadPreset(name)`, `deletePreset(name)`, `listPresets()`, `reloadImages()`, `refresh()`, `status()`, `reset()`, and `unload()`. Image loading is asynchronous. `set()` returns `false, reason` for an invalid setting; image-loading errors appear in the panel.
