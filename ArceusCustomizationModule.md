# Arceus appearance

Run `ArceusCustomizationModule.luau` in Arceus X. Press the labeled **Customize** button in the executor title bar, or **Customize** in the floating icon's button wheel. You can also use **Settings → Customize → Open**, or **Right Shift** on a keyboard.

The wheel entry follows Arceus's button positions as the wheel moves or rearranges, and uses a free spot beside the native buttons.

Tested on Arceus X 2.3.8 for Android. Arceus updates that replace its UI may need a compatibility update.

- **Icon:** custom image, size in pixels, corner radius, image fit, padding, tint, opacity, border, rainbow border, and saved position.
- **Window:** background image, image opacity and tint, panel transparency, window opacity, window size, corners, and title.
- **Colors:** accent, panel, text, image, and border colors. Click a color to open its wheel, HSV/RGB sliders, and hex input. Changes preview live; **Cancel** restores the previous color and **Default** restores its default.
- **Profiles:** save, load, and delete named appearances; reload images; reconnect to a reloaded Arceus UI; reset; or unload.

Use an asset ID, an `rbxassetid://` image, a direct PNG/JPG/WebP URL, or an image file in the executor workspace. Press **Set** after entering an image. Failed downloads keep the previous image. Each image has its own **Default / Custom** switch. Switching to Default keeps the saved custom image, so you can switch back at any time. The choice is saved in profiles and across runs. Blank image fields clear the saved image.

Drag the sliders to adjust size, opacity, corners, padding, and border settings. You can also enter a number. **Reset** restores that control's default.

**Show icon** hides the floating icon's image, background, and border when switched off. Its click area stays active, so tapping or holding the same spot still works and the button wheel stays usable.

The **Window → Interface** section has an **Animations** switch and a **"Script executed!" toast** switch. Animations include opening and closing transitions, page transitions, color-picker transitions, and button feedback. Execution toasts are off by default; other notifications are left alone. Enabling the switch allows future execution toasts.

For a clearer background image, raise **Panel transparency**. **Image opacity** controls the image itself. A white tint preserves its original colors. There is no extra dimming overlay.

Changes save automatically in `ArceusCustom/Settings.json`. Named profiles are in `ArceusCustom/Profiles`. Existing settings are migrated once, with the old file kept as `Settings.legacy.json`.

**Hide** closes the panel. **Reset all** restores the native appearance and clears the saved customization. **Unload** restores the properties changed by the module, removes its UI and connections, and keeps the saved appearance for the next run. Running the script again replaces the previous copy.

```luau
local ACX = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/ArceusCustomizationModule.luau"))()

ACX.set("iconPixels", 64)
ACX.set("iconRadius", 6)
ACX.set("accentColor", "#AD8CFF")
ACX.set("panelFade", 0.5)
ACX.set("iconMode", "Default")
ACX.set("windowMode", "Custom")
```

The returned module also provides `color(key)`, `get()`, `open()`, `close()`, `toggle()`, `save()`, `savePreset(name)`, `loadPreset(name)`, `deletePreset(name)`, `listPresets()`, `reloadImages()`, `refresh()`, `status()`, `reset()`, and `unload()`. Image loading is asynchronous. `set()` returns `false, reason` for an invalid setting; image-loading errors appear in the panel. `animations`, `execNotify`, and `iconVisible` are saved Boolean settings.
