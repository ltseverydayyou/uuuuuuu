# Arceus appearance

Run `ArceusCustomizationModule.luau` in Arceus X. Tap the labeled **Customize** button in the executor title bar, or **Customize** in the floating icon's button wheel. You can also use **Settings → Customize → Open**. All controls support touch; there are no keyboard shortcuts.

The wheel entry follows Arceus's button positions as the wheel moves or rearranges, and uses a free spot beside the native buttons.

Tested on Arceus X 2.3.8 for Android. Arceus updates that replace its UI may need a compatibility update.

- **Icon:** custom image, size in pixels, corner radius, image fit, padding, rotation, image and button colors, opacity, border, rainbow border, and saved position.
- **Window:** background image, image opacity and tint, tile size, panel transparency, window opacity, window size, corners, border color and width, and title. Interface settings include animation speed, customization-menu font, and scrollbar width.
- **Colors:** accent, panel, text, image, and border colors. Tap a color to open its wheel, HSV/RGB sliders, and hex input. Changes preview live; **Cancel** restores the previous color and **Default** restores its default.
- **Client:** FPS cap from 20–999 with a slider and number input, live FPS and current cap, and an optional background FPS cap from 20–120.
- **Profiles:** save, load, and delete named appearances; reload images; reconnect to a reloaded Arceus UI; reset; or unload.

Use an asset ID, an `rbxassetid://` image, a direct PNG/JPG/WebP URL, or an image file in the executor workspace. Press **Set** after entering an image. Failed downloads keep the previous image. Each image has its own **Default / Custom** switch. Switching to Default keeps the saved custom image, so you can switch back at any time. The choice is saved in profiles and across runs. Blank image fields clear the saved image.

Drag the sliders to adjust size, opacity, corners, padding, and border settings. You can also enter a number. **Reset** restores that control's default.

**Show icon** hides the floating icon's image, background, and border when switched off. Its click area stays active, so tapping or holding the same spot still works and the button wheel stays usable.

The **Window → Interface** section has an **Animations** switch, animation speed from 25–200%, menu font, scrollbar width, and a **"Script executed!" toast** switch. Animations include opening and closing transitions, page transitions, color-picker transitions, and button feedback. The font applies to the customization controls. Scrollbar width also applies inside the native executor window; zero hides the bars while retaining scrolling. Execution toasts are off by default; other notifications are left alone. Enabling the switch allows future execution toasts.

In **Client**, editing **FPS cap** enables the custom cap. Switching **Custom FPS cap** off restores the cap from before the module loaded. **Lower FPS when unfocused** is optional and uses Roblox's focus events; its cap never exceeds the foreground cap. Returning to Roblox restores the foreground cap. **Restore** disables both overrides. The requested cap is a limit, not a promise that the device will reach that frame rate. The live FPS counter runs only while this tab is visible and Roblox is focused.

On V5, the customizer holds its cap when the native **FPS Cap** presets change. The last native preset takes effect after the override is disabled. Nameless Admin’s `fpscap` command takes priority until you run `unfpscap`. On earlier Arceus builds, the customizer synchronizes the native **Set FPS cap** field and restores that field when the override is disabled. The counter displays **Unlimited** when Arceus reports an uncapped frame rate.

For a clearer background image, raise **Panel transparency**. **Image opacity** controls the image itself. A white tint preserves its original colors. There is no extra dimming overlay.

Changes save automatically in `ArceusCustom/Settings.json`. Named profiles are in `ArceusCustom/Profiles`. Existing settings are migrated once, with the old file kept as `Settings.legacy.json`.

**Hide** closes the panel. **Reset all** restores the native appearance and FPS cap and clears the saved customization. **Unload** restores the properties and FPS cap changed by the module, removes its UI and connections, and keeps the saved settings for the next run. Running the script again replaces the previous copy.

```luau
local ACX = loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/uuuuuuu/ArceusCustomizationModule.luau"))()

ACX.set("iconPixels", 64)
ACX.set("iconRadius", 6)
ACX.set("accentColor", "#AD8CFF")
ACX.set("panelFade", 0.5)
ACX.set("iconMode", "Default")
ACX.set("windowMode", "Custom")
ACX.set("fpsCap", 144)
ACX.set("animSpeed", 1.25)
```

The returned module also provides `color(key)`, `get()`, `open()`, `close()`, `toggle()`, `save()`, `savePreset(name)`, `loadPreset(name)`, `deletePreset(name)`, `listPresets()`, `reloadImages()`, `refresh()`, `status()`, `reset()`, and `unload()`. Image loading is asynchronous. `set()` returns `false, reason` for an invalid setting; image-loading errors appear in the panel. `animations`, `execNotify`, `iconVisible`, `fpsOn`, `idleOn`, and `windowBorder` are saved Boolean settings. `status()` includes the current FPS cap, the original cap, and whether FPS control is available.
