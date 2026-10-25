stop skidding my shit kthxbye

## Contents

- [Topbar Icon Loader](#topbar-icon-loader)
  - [Loading and requirements](#loading-and-requirements)
  - [Quick Start](#quick-start)
  - [Icon Lifecycle](#icon-lifecycle)
  - [States and Events](#states-and-events)
  - [Layout, Alignment, and Overflow](#layout-alignment-and-overflow)
  - [Text, Images, and Visuals](#text-images-and-visuals)
  - [Themes](#themes)
  - [Menus and Dropdowns](#menus-and-dropdowns)
  - [Notices, Captions, and Indicators](#notices-captions-and-indicators)
  - [Input and Toggle Helpers](#input-and-toggle-helpers)
  - [Custom UI and Toggle Panels](#custom-ui-and-toggle-panels)
  - [Cleanup and Respawning](#cleanup-and-respawning)
  - [Advanced Instance Access](#advanced-instance-access)
  - [Complete Method Reference](#complete-method-reference)
  - [Complete Event Reference](#complete-event-reference)
  - [Useful Properties](#useful-properties)
  - [Complete Example](#complete-example)
  - [Troubleshooting](#troubleshooting)
- [ErrorPrompter (TrollErrorPrompt)](#errorprompter-trollerrorprompt)
  - [What it is](#what-it-is)
  - [Quick Start](#quick-start-1)
  - [Buttons](#buttons)
  - [API](#api)
  - [Notes](#notes)

---

## Topbar Icon Loader

Create topbar buttons, toggles, menus, dropdowns, and small panels from Luau. Buttons support mouse, touch, keyboard shortcuts, and gamepad selection.

### Loading and requirements

Load the root `Icon.luau` file once in your script:

```luau
local Icon = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/Icon.luau"))()
```

This fork is for executors that support `loadstring` and HTTP downloads. ServiceResolver handles service references, and UIprotector handles the topbar's UI parenting automatically.

If the raw GitLab entry URL is blocked, use its API URL:

```luau
local url = "https://gitlab.com/api/v4/projects/ltseverydayyou%2Fuuuuuuu/repository/files/Icon.luau/raw?ref=main"
local Icon = loadstring(game:HttpGet(url))()
```

Later examples assume `Icon` has already been loaded. Variables such as `btn`, `main`, and `child` refer to icons created in that example.

Loading the library again reuses its cached modules. Calling `Icon.new()` still creates another button, so give your buttons names and remove an existing copy when rerunning your script. Startup credit messages and update checks are disabled in this fork.

### Quick Start

A complete toggle button. Clicking it changes its label, and rerunning the script replaces the old button.

```luau
local Icon = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/Icon.luau"))()

local old = Icon.getIcon("Demo")
if old then
	old:destroy()
end

local btn = Icon.new()
	:setName("Demo")
	:setLabel("Toggle: OFF")
	:setImage(6031763426)
	:setCaption("Click to toggle")
	:setCornerRadius(UDim.new(0, 6))
	:align("Right")

btn:bindEvent("toggled", function(self, on)
	self:setLabel(on and "Toggle: ON" or "Toggle: OFF")
end)
```

Use `Icon.new()` with a dot to create an icon. Use a colon for its methods, such as `btn:setLabel("Tools")`. Most setters return the icon so they can be chained; the [method reference](#complete-method-reference) lists the exceptions.

### Icon Lifecycle

Each icon starts visible, aligned left, deselected, and ready to accept input. Its defaults include:

| Setting | Default |
| --- | --- |
| `isEnabled` | `true` |
| `isSelected` / `isViewing` | `false` |
| `activeState` | `"Deselected"` |
| `deselectWhenOtherIconSelected` | `true` |
| `closeOnOutsideClick` | `true` |
| `destroyOnRespawn` | `true`, for the calling-ScreenGui behavior described below |
| `totalNotices` | `0` |

```luau
local btn = Icon.new():setName("Inventory"):setLabel("Inventory")

btn:setEnabled(false)
btn:setEnabled(true)

btn:select()
btn:deselect()

btn:destroy()
```

`setName` gives the icon a lookup name. `setLabel` changes the text people see. Use unique names if you want to find and replace a specific button.

`destroy()` removes the icon and its registered connections, UI, and cleanup items. `Destroy()` is an alias. Create a new icon to use it again after destruction.

To find an existing icon:

```luau
local btn = Icon.getIcon("Inventory")
if btn then
	btn:setLabel("Items")
end
```

`Icon.getIconByUID(uid)` looks up a UID directly. `Icon.getIcons()` returns a dictionary of `UID → icon`:

```luau
for uid, btn in Icon.getIcons() do
	if btn.name == "Inventory" then
		btn:setEnabled(true)
	end
end
```

The icon dictionary also contains automatically created overflow icons. Keep your own names or list when removing your buttons.

### States and Events

| State | Meaning |
| --- | --- |
| `"Deselected"` | The button is off or its menu is closed. |
| `"Selected"` | The button is on or its menu is open. |
| `"Viewing"` | The button is being hovered or focused. This can coexist with `isSelected = true`. |

Use `select()` and `deselect()` for normal toggles. `setState` is available when you need to set the visual state directly:

```luau
btn:select()
btn:deselect()

btn:setState("Viewing")
btn:setState()
```

Calling `setState()` without a state restores the selected or deselected appearance from `isSelected`. It does not return the icon.

For a normal toggle callback:

```luau
btn:bindEvent("toggled", function(self, on, from, src)
	self:setLabel(on and "Enabled" or "Disabled")
end)
```

There are two ways to connect events:

| Connection | Callback arguments | Repeating the call |
| --- | --- | --- |
| `btn:bindEvent("selected", callback)` | `self, from, src` | Replaces the previous `bindEvent` binding for that event. |
| `btn.selected:Connect(callback)` | `from, src` | Adds another connection. |

`bindEvent` supplies the icon as the first argument. A direct signal connection does not:

```luau
btn:bindEvent("selected", function(self)
	self:setLabel("Open")
end)

btn:unbindEvent("selected")
```

```luau
local conn = btn.selected:Connect(function(from, src)
	btn:setLabel("Open")
end)

conn:Disconnect()
```

Signals also support `Once(callback)` and `Wait()`. `Wait()` yields the current thread until the event fires. Optional `from` and `src` arguments may be `nil` for changes made by your script.

### Layout, Alignment, and Overflow

```luau
btn:align("Left")
btn:align("Center")
btn:align("Right")

btn:setLeft()
btn:setMid()
btn:setRight()
```

`setAlignment` is an alias of `align`. `"Mid"` and `"Centre"` are accepted as center alignment.

Set the order of buttons in the same group:

```luau
local one = Icon.new():setLabel("One"):setOrder(1)
local two = Icon.new():setLabel("Two"):setOrder(2)
local three = Icon.new():setLabel("Three"):setOrder(3)
```

Lower orders appear first. Use distinct orders when their relative placement matters.

```luau
btn:setWidth(140)
```

`setWidth` sets a desired minimum width in pixels. Text, images, custom content, and the theme's `MinimumWidth` can make the button wider.

When space runs out, the library moves icons into overflow menus. This also responds to changes in screen size and the space used by the health bar.

```luau
Icon.closeableOverflowMenus = true
```

The default is `false`. Enabling it gives overflow menus a visible control for closing them.

For the whole library:

```luau
Icon.setTopbarEnabled(false)
Icon.setTopbarEnabled(true)
Icon.setDisplayOrder(50)
```

`setTopbarEnabled` controls the library's ScreenGuis. `setEnabled` controls one button. Hiding UI does not remove its bindings; use `lock()` if you also need to block the button's input.

### Text, Images, and Visuals

Most appearance setters accept an optional final state. Leave it out to apply the value across the icon's states.

```luau
btn:setLabel("Tools")
btn:setLabel("Close", "Selected")
btn:setLabel("Open tools", "Viewing")

btn:setImage(6031763426)
btn:setImage("rbxassetid://6031075930", "Selected")
```

Use `btn:setImage("")` to clear an image and `btn:setLabel("")` to clear a label.

```luau
btn:setImageScale(0.6)
btn:setImageRatio(1)
btn:setTextSize(16)
btn:setTextColor(Color3.fromRGB(240, 240, 245))
btn:setCornerRadius(UDim.new(0, 6))
```

`setImageScale` controls the image's scale inside the icon. `setImageRatio` sets its width-to-height ratio.

Fonts can be a font family name, a family URL, a font asset ID, or an `Enum.Font` value:

```luau
btn:setTextFont("BuilderSans", Enum.FontWeight.Bold)
btn:setTextFont("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
btn:setTextFont(Enum.Font.GothamBold)
```

To style a font for one state, pass the state as the fourth argument:

```luau
btn:setTextFont("BuilderSans", Enum.FontWeight.Bold, Enum.FontStyle.Normal, "Selected")
```

Disable or restore the hover overlay:

```luau
btn:disableOverlay(true)
btn:disableOverlay(false)
```

`disableStateOverlay` is an alias. Movement animations respect the player's Reduce Motion setting.

### Themes

Use themes for properties that do not have a dedicated setter. A modification contains a target name, a property or attribute, a value, and an optional state:

```luau
local mod = { "IconLabel", "TextSize", 18, "Selected" }
```

Pass one modification or a list. Valid states are `"Deselected"`, `"Selected"`, and `"Viewing"`. Omitting the state applies the modification to all three.

```luau
btn:modifyTheme({
	{ "IconButton", "BackgroundColor3", Color3.fromRGB(25, 25, 30) },
	{ "IconLabel", "TextColor3", Color3.fromRGB(255, 220, 120), "Selected" },
	{ "Widget", "MinimumWidth", 100 },
})
```

`modifyTheme` returns `icon, uid`. Keep that UID to remove the change later:

```luau
local _, tag = btn:modifyTheme({ "IconLabel", "TextSize", 20, "Selected" })

btn:removeModification(tag)
```

You can supply your own UID, or remove matching target/property entries:

```luau
btn:modifyTheme({ "IconLabel", "TextColor3", Color3.fromRGB(100, 200, 255) }, "Accent")
btn:removeModification("Accent")
btn:removeModificationWith("IconLabel", "TextColor3", "Selected")
```

Use `setTheme` to replace an icon's chosen theme while retaining the library's base defaults:

```luau
btn:setTheme({
	{ "IconButton", "BackgroundColor3", Color3.fromRGB(28, 28, 34) },
	{ "IconCorners", "CornerRadius", UDim.new(0, 6) },
})

btn:setTheme(Icon.Themes.Classic)
btn:setTheme(Icon.Themes.Default)
```

The supplied theme references work directly with `setTheme`.

Change existing entries in the shared base theme for every icon:

```luau
Icon.modifyBaseTheme({
	{ "IconCorners", "CornerRadius", UDim.new(0, 6) },
	{ "IconButton", "BackgroundTransparency", 0.15, "Deselected" },
})
```

Use `modifyTheme` for per-icon entries and custom targets. `modifyBaseTheme` updates entries already present in the shared base theme.

Style the current and future children of a menu or dropdown:

```luau
main:modifyChildTheme({
	{ "Widget", "MinimumWidth", 150 },
	{ "IconLabel", "TextSize", 15 },
}, "ChildStyle")
```

Common theme targets:

| Target | Common properties or attributes |
| --- | --- |
| `Widget` | `DesiredWidth`, `MinimumWidth`, `MinimumHeight`, `BorderSize` |
| `IconButton` | `BackgroundColor3`, `BackgroundTransparency` |
| `IconSpot` | `Visible`, `BackgroundColor3`, `BackgroundTransparency` |
| `IconOverlay` | `BackgroundTransparency` |
| `IconLabel` | `Text`, `TextColor3`, `TextSize`, `FontFace` |
| `IconImage` | `Image`, `ImageColor3`, `ImageTransparency` |
| `IconImageScale` | `Value` |
| `IconImageRatio` | `AspectRatio` |
| `IconCorners` | `CornerRadius` for the grouped corners |
| `IconImageCorner` | `CornerRadius` for the image |
| `Menu` | `MaxIcons`, `MaxWidth` |
| `Dropdown` | `MaxIcons`, `BackgroundColor3`, `BackgroundTransparency` |
| `Notice` / `NoticeLabel` | Badge size, position, colors, and text styling |
| `PaddingLeft` / `PaddingRight` | `Size` |
| `Selection` / `SelectionGradient` | Gamepad highlight styling and `RotationSpeed` |

`MaxIcons` and the widget sizing settings are attributes, so they belong in theme modifications or `SetAttribute` calls.

For a value transform, use `setBehaviour`. The callback receives `value, instance, property` and returns the value to apply. Returning `nil` keeps the incoming value.

```luau
btn:setBehaviour("IconButton", "BackgroundTransparency", function(value)
	return math.clamp(value, 0, 0.5)
end, true)
```

The last `true` refreshes the target immediately. `setBehaviour` does not return the icon.

### Menus and Dropdowns

A menu expands horizontally. A dropdown opens a vertical list. Their entries are ordinary icons, so they support the same labels, themes, callbacks, and shortcuts.

#### Horizontal menu

```luau
local main = Icon.new():setName("Tools"):setLabel("Tools")
local one = Icon.new():setName("ToolOne"):setLabel("One")
local two = Icon.new():setName("ToolTwo"):setLabel("Two")

main:setMenu({ one, two })
main:addToJanitor(one)
main:addToJanitor(two)
```

Click the main button to open or close it. The cleanup registrations also remove these child icons when `main` is destroyed.

The custom `addMenu` builder creates and joins children for you:

```luau
local menu = main:addMenu()
local on = false

local btn = menu:new():setName("Visuals"):setLabel("Visuals: OFF")

btn:oneClick(function()
	on = not on
	btn:setLabel(on and "Visuals: ON" or "Visuals: OFF")
end)

main:addToJanitor(btn)
```

`addMenu()` returns a builder with `menu:new()`. It is separate from `setMenu`, which takes an array of existing icons. Reuse the same builder when adding several entries to its group.

#### Vertical dropdown

```luau
local main = Icon.new():setName("Settings"):setLabel("Settings")
local audio = Icon.new():setName("Audio"):setLabel("Audio")
local video = Icon.new():setName("Video"):setLabel("Video")

main:setDropdown({ audio, video })
main:addToJanitor(audio)
main:addToJanitor(video)

main:modifyTheme({ "Dropdown", "MaxIcons", 5 })
main:modifyChildTheme({ "Widget", "MinimumWidth", 160 })
```

`MaxIcons` controls the visible row budget before scrolling. Fractional values can leave a partial row visible as a scroll hint; the default is `4.5`.

Dropdowns close on outside clicks and taps by default:

```luau
main:setCloseOnOutsideClick(false)
main:setCloseOnOutsideClick(true)
```

This setting applies to dropdowns. To close the parent after a child action, call `main:deselect()` from that action.

`setMenu` and `setDropdown` replace their respective child lists. Pass `{}` to empty a list. Children removed from a list are detached rather than destroyed.

#### Join, leave, and resize

```luau
child:joinMenu(main)
child:joinDropdown(main)
child:leave()
```

An icon can be joined to one parent feature at a time. Joining it again leaves its previous group. `leave()` detaches it; it does not destroy it. A parent with no remaining children is automatically hidden, so use `main:setEnabled(true)` if you want to reuse it as a normal button.

You can also get the generated dropdown directly:

```luau
local drop = main:getDropdown()
drop:SetAttribute("MaxIcons", 4)

local menu = main:getInstance("Menu")
menu:SetAttribute("MaxIcons", 3)
menu:SetAttribute("MaxWidth", 300)
```

`getDropdown()` creates the dropdown if it does not exist yet. These examples configure each feature independently.

#### Fixed menu

A fixed menu stays expanded and hides the main button's spot:

```luau
main:setFixedMenu({ one, two })
```

`setFrozenMenu` is an alias. Use `main:freezeMenu()` to keep an existing menu expanded. These methods do not return the icon.

To return a fixed menu to normal toggling:

```luau
main:unbindEvent("deselected")
main:modifyTheme({ "IconSpot", "Visible", true })
main:deselect()
```

`freezeMenu` uses the `"deselected"` binding to reopen the menu, so replacing or removing that binding changes the fixed-menu behavior.

### Notices, Captions, and Indicators

#### Notice badges

```luau
btn:notify()
btn:clearNotices()
```

Each `notify` call adds one notice. Without a custom clear signal, that notice clears when the icon is deselected. `clearNotices()` clears every notice on the icon.

Use a custom signal when the notice should last until something else happens:

```luau
local clear = Instance.new("BindableEvent")
btn:addToJanitor(clear)
btn:notify(clear.Event, "MessageOne")

clear:Fire()
```

Use a unique ID for each live notice. Reusing an ID does not deduplicate calls.

Show custom badge text instead of the count:

```luau
btn:setNoticeLabel("!")
btn:notify()

btn:setNoticeLabel(nil)
```

`setNoticeLabel` changes the text; `notify` supplies the notice that makes the badge appear. Counts over 99 display as `99+` unless custom text is set. Child notices can also contribute to their parent's badge.

#### Captions and hints

```luau
btn:setCaption("Open inventory")
btn:setCaption("")
```

Captions show while hovering or focusing the button. Empty text or `nil` removes the caption.

```luau
btn:bindToggleKey(Enum.KeyCode.G)
btn:setCaptionHint(Enum.KeyCode.G)
```

`bindToggleKey` binds an actual shortcut and adds its hint. `setCaptionHint` only changes the displayed hint. An existing custom caption is kept when a key hint is added.

#### Gamepad indicators

Gamepad selection uses `DPadUp` by default. Set `Icon.highlightKey` to choose another selection key.

```luau
Icon.highlightKey = Enum.KeyCode.DPadUp

btn:setIndicator(Enum.KeyCode.ButtonA)
btn:setIndicator(nil)
```

`setIndicator` shows or clears a controller key image. It does not bind an action and does not return the icon. The library also manages these indicators during gamepad navigation.

### Input and Toggle Helpers

#### Shortcuts

```luau
btn:bindToggleKey(Enum.KeyCode.G)
btn:unbindToggleKey(Enum.KeyCode.G)
```

A shortcut toggles selection when the button is unlocked and the input has not already been handled by the game or another UI.

#### One-click actions

Use `oneClick` when a button should run an action and return to its deselected state:

```luau
local btn = Icon.new():setName("Refresh"):setLabel("Refresh")

btn:oneClick(function()
	btn:setLabel("Refreshed")
end)
```

This fork supports both forms:

| Call | Result |
| --- | --- |
| `btn:oneClick()` or `btn:oneClick(true)` | Automatically deselects after selection. Add your action through an event. |
| `btn:oneClick(callback)` | Calls the callback, then deselects. |
| `btn:oneClick(false)` | Removes the existing one-click behavior. |

The direct callback receives `from, src`, without the icon as its first argument. Capture `btn` in the callback or use `bindEvent` if you want a `self` argument.

```luau
btn:oneClick()
btn:bindEvent("selected", function(self)
	self:setLabel("Done")
end)
```

#### Selection and locking

Normally, selecting another auto-deselecting icon turns the previous one off. Both icons must allow auto-deselect for this to happen.

```luau
btn:autoDeselect(false)
btn:autoDeselect(true)

btn:lock()
btn:unlock()
btn:debounce(0.5)
```

Joining children disables auto-deselect on their parent so you can interact with the group. `lock` blocks user clicks and shortcut toggles; programmatic `select()` and `deselect()` remain available. `debounce` locks, waits for the supplied seconds, then unlocks; it yields the calling thread.

### Custom UI and Toggle Panels

Use `addInstance` to put a custom `GuiObject` inside the icon's contents:

```luau
local badge = Instance.new("TextLabel")
badge.Name = "ExtraText"
badge.Size = UDim2.fromOffset(24, 20)
badge.BackgroundTransparency = 1
badge.Text = "NEW"
badge.TextSize = 12
badge.TextColor3 = Color3.fromRGB(255, 220, 120)

btn:addInstance(badge, "Right")
```

The side is `"Left"` or `"Right"`, with `"Right"` as the default. Give the object an offset width or an automatic width so the button can size around it. The icon owns the object and destroys it during cleanup.

Use `bindToggleItem` to show a separate `GuiObject` or `LayerCollector` while an icon is selected. Set its initial visibility yourself before binding.

This creates a small panel inside the library's ScreenGui:

```luau
local btn = Icon.new():setName("Panel"):setLabel("Panel"):align("Right")

local pane = Instance.new("Frame")
pane.Name = "ExamplePanel"
pane.Size = UDim2.fromOffset(260, 180)
pane.Position = UDim2.new(0.5, -130, 0, 80)
pane.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
pane.BorderSizePixel = 0
pane.Visible = false
pane.Parent = Icon.container.TopbarCentered

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = pane

btn:bindToggleItem(pane)
btn:addToJanitor(pane)
```

```luau
btn:unbindToggleItem(pane)
```

Unbinding stops future visibility updates and leaves the current visibility unchanged. Binding does not transfer ownership; `addToJanitor` in the example supplies the panel's cleanup.

### Cleanup and Respawning

Register anything your button creates, including external connections:

```luau
local part = Instance.new("Part")
local live = true

btn:addToJanitor(part)
btn:addToJanitor(function()
	live = false
end, true, "State")
```

`addToJanitor(item, method, key)` supports:

| Item | Default cleanup |
| --- | --- |
| `Instance` or an object with `Destroy` | Calls `Destroy`. |
| `RBXScriptConnection` | Calls `Disconnect`. |
| Function | Calls the function. |

The optional `method` chooses another cleanup method. A function uses `true`. Reusing a `key` cleans up the previous item registered under that key.

For a service connection, keep using ServiceResolver:

```luau
local SR = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/ltseverydayyou.gitlab.io/-/raw/main/ServiceResolver.luau"))()
local input = SR.cs("UserInputService", cloneref)

btn:addToJanitor(input.InputBegan:Connect(function(key, used)
	if not used and key.KeyCode == Enum.KeyCode.H then
		btn:setLabel("H pressed")
	end
end))
```

If the script that creates an icon belongs to a `ScreenGui` with `ResetOnSpawn = true`, the library can destroy that icon when the character is removed.

```luau
btn:setDestroyOnRespawn(false)
btn:setDestroyOnRespawn(true)
```

This setting controls that automatic calling-ScreenGui behavior. It is not a save system, and it does not recreate icons after a rejoin. Destroy and recreate your named icons when rerunning a script to avoid duplicates.

### Advanced Instance Access

Use the library's accessors to find its generated UI, including UI inside protected containers:

```luau
local label = btn:getInstance("IconLabel")
local spot = btn:getInstance("IconSpot")
local corners = btn:getCollective("IconCorners")

for _, corner in corners do
	corner.CornerRadius = UDim.new(0, 6)
end
```

`getInstance` returns the named instance or `nil`. `getCollective` returns a list of instances sharing a collective name. `getInstanceOrCollective` returns a list for either kind of target.

```luau
for _, item in btn:getInstanceOrCollective("IconCorners") do
	item.CornerRadius = UDim.new(0, 6)
end
```

Theme refreshes can overwrite direct property edits. Use `modifyTheme` for changes that should survive state changes.

```luau
btn:refreshAppearance(btn:getInstance("IconButton"), "BackgroundTransparency")
btn:refresh()
btn:updateParent()
```

`refresh` reapplies appearance and requests a size update. `updateParent` asks the parent group to resize. `getStateGroup(state)` exposes an appearance group for advanced inspection; prefer theme methods when editing appearance.

#### UI outside the button's bounds

`clipOutside` lets a popup render beyond the icon's clipped area:

```luau
local popup = Instance.new("Frame")
popup.Name = "ExtraPopup"
popup.Size = UDim2.fromOffset(180, 100)
popup.Position = UDim2.new(0, 0, 1, 8)
popup.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
popup.Visible = false
popup.Parent = btn.widget

local _, slot = btn:clipOutside(popup)
btn:bindToggleItem(popup)
```

It returns `icon, placeholder`. The original UI is moved into the library's clipped container; the placeholder keeps its layout position. Cleanup is registered by `clipOutside`.

#### Number spinner

`convertLabelToNumberSpinner` adapts a compatible existing spinner object. A spinner is not included with this repository. It must supply the `Frame` and formatting/value properties that this adapter uses.

```luau
btn:convertLabelToNumberSpinner(spin, function()
	spin.Prefix = ""
	spin.Decimals = 0
	spin.Value = 25
end)
```

Pass your spinner as `spin`. The callback runs without arguments after setup. Configure it there: setup initially assigns a `"$"` prefix, commas, zero decimals, a duration of `0.25`, and a value of `10`. The method returns the icon immediately and finishes setup asynchronously.

#### Asynchronous calls

```luau
btn:call(function(self, text)
	self:setLabel(text)
end, "Ready")
```

`call` runs a function in a spawned thread, supplying the icon first and your additional arguments afterward.

### Complete Method Reference

`arg?` means optional. `icon` in the return column means the call can be chained. Methods listed without a return value do not return the icon.

#### Static methods

| Method | Purpose | Returns |
| --- | --- | --- |
| `Icon.new()` | Create an icon. | Icon |
| `Icon.getIcons()` | Get the live `UID → icon` dictionary. | Table |
| `Icon.getIcon(nameOrUID)` | Find by UID, then by name. | Icon or `nil` |
| `Icon.getIconByUID(uid)` | Find a UID directly. | Icon or `nil` |
| `Icon.setTopbarEnabled(on)` | Show or hide the library's ScreenGuis. | — |
| `Icon.modifyBaseTheme(mods)` | Update matching shared base-theme entries. | — |
| `Icon.setDisplayOrder(order)` | Set the library's ScreenGui display order. | — |

#### Lifecycle, state, and input

| Method | Purpose | Returns |
| --- | --- | --- |
| `setName(name)` | Set the lookup name and widget name. | icon |
| `setEnabled(on)` | Show or hide the widget. | icon |
| `select(from?, src?)` | Select the icon. | icon |
| `deselect(from?, src?)` | Deselect the icon. | icon |
| `setState(state?, from?, src?)` | Set a visual state, or restore it from selection. | — |
| `bindEvent(name, callback)` | Bind an event with `self` first; replace its previous named binding. | icon |
| `unbindEvent(name)` | Remove the `bindEvent` binding for an event. | icon |
| `bindToggleKey(key)` | Bind a `KeyCode` to toggle selection. | icon |
| `unbindToggleKey(key)` | Remove that shortcut. | icon |
| `autoDeselect(on?)` | Allow another compatible icon to deselect this one; default `true`. | icon |
| `oneClick(onOrCallback?)` | Run an action and/or deselect after selection. | icon |
| `lock()` / `unlock()` | Block or restore user toggling. | icon |
| `debounce(seconds)` | Lock, wait, and unlock. | icon |
| `setCloseOnOutsideClick(on?)` | Enable dropdown outside-click closing; default `true`. | icon |
| `setDestroyOnRespawn(on?)` | Enable automatic origin-ScreenGui respawn cleanup; default `true`. | icon |
| `bindToggleItem(gui)` | Bind an object's `Visible` or `Enabled` to selection. | icon |
| `unbindToggleItem(gui)` | Stop controlling that object's visibility. | icon |
| `addToJanitor(item, method?, key?)` | Register owned resources or cleanup work. | icon |
| `call(callback, ...)` | Spawn a callback with the icon and extra arguments. | icon |
| `destroy()` / `Destroy()` | Remove the icon and registered resources. | — |

#### Appearance and themes

| Method | Purpose | Returns |
| --- | --- | --- |
| `setLabel(text, state?)` | Set visible text. | icon |
| `setImage(image, state?)` | Set an asset ID, URL, or supported `Content` value. | icon |
| `setImageScale(scale, state?)` | Set image scale. | icon |
| `setImageRatio(ratio, state?)` | Set image aspect ratio. | icon |
| `setTextSize(size, state?)` | Set label size. | icon |
| `setTextColor(color, state?)` | Set a `Color3` label color. | icon |
| `setTextFont(font, weight?, style?, state?)` | Set the label's font family and style. | icon |
| `setCornerRadius(radius, state?)` | Set an `UDim` corner radius. | icon |
| `setWidth(pixels, state?)` | Set the desired minimum button width. | icon |
| `setOrder(order, state?)` | Set the button's order. | icon |
| `align(side)` / `setAlignment(side)` | Align `"Left"`, `"Center"`, or `"Right"`. | icon |
| `setLeft()` / `setMid()` / `setRight()` | Alignment shortcuts. | icon |
| `disableOverlay(on)` / `disableStateOverlay(on)` | Disable or restore the hover overlay. | icon |
| `setTheme(theme)` | Select a theme table or supplied theme reference. | icon |
| `modifyTheme(mods, uid?)` | Add or replace appearance entries. | icon, UID |
| `modifyChildTheme(mods, uid?)` | Style current and future children. | icon |
| `removeModification(uid)` | Remove entries with that UID. | icon |
| `removeModificationWith(target, property, state?)` | Remove entries matching the supplied fields. | icon |
| `setBehaviour(target, property, callback, refresh?)` | Transform a value before it is applied. | — |
| `refreshAppearance(instance, property?)` | Reapply the target's appearance. | icon |
| `refresh()` | Refresh appearance and sizing. | icon |
| `updateParent()` | Request parent-group sizing. | — |

#### Groups, notices, and custom UI

| Method | Purpose | Returns |
| --- | --- | --- |
| `setMenu(children)` | Replace the horizontal menu's child list. | icon |
| `addMenu()` | Get the custom builder that provides `menu:new()`. | Builder |
| `joinMenu(parent)` | Join an existing parent's horizontal menu. | icon |
| `setFixedMenu(children)` / `setFrozenMenu(children)` | Populate a fixed, expanded menu. | — |
| `freezeMenu()` | Keep the existing menu expanded. | — |
| `setDropdown(children)` | Replace the vertical dropdown's child list. | icon |
| `joinDropdown(parent)` | Join an existing parent's dropdown. | icon |
| `getDropdown()` | Create or get its dropdown UI. | GuiObject |
| `leave()` | Detach from the current parent feature. | icon |
| `notify(clearSignal?, id?)` | Add a notice and its clear condition. | icon |
| `clearNotices()` | Clear all notices on this icon. | icon |
| `setNoticeLabel(text?)` | Use custom badge text, or restore the count with `nil`. | icon |
| `setCaption(text?)` | Set or remove the hover caption. | icon |
| `setCaptionHint(key)` | Set a displayed key hint without binding the key. | icon |
| `setIndicator(key?)` | Show a controller key image, or hide it with `nil`. | — |
| `addInstance(gui, side?)` | Add owned custom content on `"Left"` or `"Right"`. | icon |
| `getInstance(name)` | Find one generated UI instance. | Instance or `nil` |
| `getCollective(name)` | Get a named collective's instances. | Array |
| `getInstanceOrCollective(name)` | Get either target kind as a list. | Array |
| `getStateGroup(state?)` | Get an appearance state group. | Table |
| `clipOutside(gui)` | Move UI outside clipping while keeping a layout placeholder. | icon, placeholder |
| `convertLabelToNumberSpinner(spin, callback?)` | Adapt an existing compatible number spinner asynchronously. | icon |

### Complete Event Reference

All events below are signals. Direct connections receive the listed arguments. `bindEvent` adds `self` before them.

#### Icon events

| Signal | Direct callback arguments | Fires when |
| --- | --- | --- |
| `selected` | `from?, src?` | The icon becomes selected. |
| `deselected` | `from?, src?` | The icon becomes deselected. |
| `toggled` | `on, from?, src?` | Selection changes. |
| `stateChanged` | `state, from?, src?` | The visual state changes or its initial state is refreshed. |
| `viewingStarted` | A boolean flag | Hover or focus starts. |
| `viewingEnded` | A boolean flag | Hover or focus ends. |
| `notified` | `id` | A notice is added. |
| `noticeChanged` | `count` | The notice display or count is refreshed. |
| `alignmentChanged` | `side` | Alignment is updated. |
| `joinedParent` | `parent` | The icon joins a parent feature. |
| `menuChildAdded` | `child` | A child joins this icon's menu. |
| `dropdownChildAdded` | `child` | A child joins this icon's dropdown. |
| `toggleKeyAdded` | `key` | A shortcut is bound. |
| `fakeToggleKeyChanged` | `key` | A caption-only key hint is changed. |
| `resizingComplete` | None | The current widget resizing work settles. |

Use `noticeChanged` for the current count; `notified` fires before its new notice is added to the count. The viewing events currently pass `true` for their flag; use the event name to tell the transition.

#### Feature and layout signals

These are mostly useful for advanced integrations. Let the public methods trigger them.

| Signal | Arguments | Purpose |
| --- | --- | --- |
| `noticeStarted` | `clearSignal?, id?` | Starts notice creation through `notify`. |
| `endNotices` | None | Clears notices through `clearNotices`. |
| `updateSize` | None | Requests icon sizing. |
| `menuSet` | `children` | Applies a menu child list. |
| `dropdownSet` | `children` | Applies a dropdown child list. |
| `updateMenu` | None | Updates the menu layout. |
| `startMenuUpdate` | None | Requests the next menu-size calculation. |
| `childThemeModified` | None | Refreshes inherited child styling. |
| `indicatorSet` | `key?` | Updates the controller key indicator. |

#### Library events

| Signal | Arguments | Purpose |
| --- | --- | --- |
| `Icon.iconAdded` | `icon` | A newly constructed icon is registered. |
| `Icon.iconRemoved` | `icon` | An icon is destroyed. |
| `Icon.iconChanged` | `icon` | Alignment or widget layout is updated. |
| `Icon.baseDisplayOrderChanged` | `order` | The shared display order changes. |
| `Icon.insetHeightChanged` | `height` | The topbar inset height changes. |

External library-event connections should be registered with your owner's janitor:

```luau
btn:addToJanitor(Icon.iconAdded:Connect(function(item)
	if item.name == "Inventory" then
		item:setOrder(1)
	end
end))
```

### Useful Properties

Read these to inspect state. Prefer the public setters when changing behavior or appearance.

| Property | Contains |
| --- | --- |
| `btn.UID` / `btn.name` | Unique ID and your lookup name. |
| `btn.isEnabled` / `btn.enabled` | Widget visibility state; `enabled` is the compatibility alias. |
| `btn.isSelected` / `btn.isViewing` / `btn.activeState` | Selection, viewing, and visual state. |
| `btn.isDestroyed` | Whether cleanup has run. |
| `btn.alignment` / `btn.originalAlignment` | Current alignment and the requested standalone alignment. |
| `btn.parentIconUID` | Parent icon UID when joined, otherwise `false`. |
| `btn.menuIcons` / `btn.dropdownIcons` | Arrays of child UIDs. Resolve them with `Icon.getIconByUID`. |
| `btn.childIconsDict` | A set of joined child UIDs. |
| `btn.totalNotices` | Current notice count. |
| `btn.widget` / `btn.screenGui` | Generated widget and its ScreenGui. |
| `btn.caption` / `btn.dropdown` / `btn.notice` / `btn.indicator` | Feature UI once that feature has been created. |
| `Icon.topbarEnabled` | Library-wide visibility setting. |
| `Icon.baseDisplayOrder` / `Icon.baseTheme` | Shared display order and base appearance. |
| `Icon.closeableOverflowMenus` / `Icon.highlightKey` | Overflow-control setting and gamepad selection key. |
| `Icon.isOldTopbar` | Whether the old topbar layout was detected. |
| `Icon.iconsDictionary` | The same live dictionary returned by `getIcons`. |
| `Icon.container` | `TopbarStandard`, `TopbarCentered`, and their clipped ScreenGuis. |
| `Icon.Themes` / `Icon.Features` | Supplied theme and loader feature references. |

### Complete Example

A settings dropdown with an on/off action, a panel toggle, and a refresh action. Each child is registered for cleanup with the parent. Rerunning replaces the previous copy.

```luau
local Icon = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/Icon.luau"))()

local old = Icon.getIcon("SettingsDemo")
if old then
	old:destroy()
end

local main = Icon.new()
	:setName("SettingsDemo")
	:setLabel("Settings")
	:setImage(6031280882)
	:setCaption("Open settings")
	:setCornerRadius(UDim.new(0, 6))
	:align("Right")

local on = false
local flag = Icon.new():setName("DemoFlag"):setLabel("Feature: OFF")
local panel = Icon.new():setName("DemoPanel"):setLabel("Panel")
local fresh = Icon.new():setName("DemoFresh"):setLabel("Refresh")

main:setDropdown({ flag, panel, fresh })
main:modifyTheme({ "Dropdown", "MaxIcons", 3 })
main:modifyChildTheme({
	{ "Widget", "MinimumWidth", 170 },
	{ "IconCorners", "CornerRadius", UDim.new(0, 6) },
})

for _, btn in { flag, panel, fresh } do
	main:addToJanitor(btn)
end

flag:oneClick(function()
	on = not on
	flag:setLabel(on and "Feature: ON" or "Feature: OFF")
end)

local pane = Instance.new("Frame")
pane.Name = "DemoPane"
pane.Size = UDim2.fromOffset(280, 160)
pane.Position = UDim2.new(0.5, -140, 0, 90)
pane.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
pane.BorderSizePixel = 0
pane.Visible = false
pane.Parent = Icon.container.TopbarCentered

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = pane

local text = Instance.new("TextLabel")
text.Size = UDim2.fromScale(1, 1)
text.BackgroundTransparency = 1
text.Text = "Your panel content goes here"
text.TextColor3 = Color3.fromRGB(240, 240, 245)
text.TextSize = 16
text.Parent = pane

panel:bindToggleItem(pane)
panel:addToJanitor(pane)

fresh:oneClick(function()
	fresh:setLabel("Refreshed")
	main:deselect()
end)
```

### Troubleshooting

| Problem | Check |
| --- | --- |
| Nothing appears | Load the root `Icon.luau` entrypoint, confirm HTTP and `loadstring` support, and check the console for a download error. Try the API entry URL if the raw URL is blocked. |
| Duplicate buttons after rerunning | Loading is cached, but `Icon.new()` creates a new button each time. Destroy your existing named parent before recreating it, and register its children for cleanup. |
| A callback receives the wrong first argument | `bindEvent` supplies `self`. Direct `Connect` and `oneClick(callback)` do not. |
| A chained call errors | Check the return column. `setState`, `setBehaviour`, `setIndicator`, `updateParent`, `setFixedMenu`, and `freezeMenu` do not return an icon. |
| A key does nothing | Check `lock()` state and whether another UI or the game already handled the input. `setCaptionHint` does not bind a shortcut. |
| A hidden button still responds to a shortcut | `setEnabled(false)` hides it. Use `lock()` or remove the key binding as well. |
| A dropdown stays open | Use `setCloseOnOutsideClick(true)` for outside clicks, or call `main:deselect()` after a child action. |
| A badge is not visible | Call `notify()` as well as setting custom text. An open parent menu/dropdown hides its own badge; child badges are hidden while their parent is closed. |
| A theme edit disappears | Apply it through `modifyTheme` instead of changing generated UI properties directly. Check the target name, value type, and optional state. |
| A parent disappears after its last child leaves | Empty parents are hidden automatically. Use `setEnabled(true)` when reusing it. |
| A width will not shrink further | Check `MinimumWidth`, text size, images, and custom content. `setWidth` supplies a desired minimum. |
| An icon disappears on respawn | Check the calling ScreenGui's reset behavior and `setDestroyOnRespawn(false)`. That option does not persist anything across rejoins. |

Includes code from [TopbarPlus](https://github.com/1ForeverHD/TopbarPlus) by ForeverHD and HD Admin, under [MPL-2.0](https://github.com/1ForeverHD/TopbarPlus/blob/39610ec4ad0e2c790f1ef8067229c3cb00da26e6/LICENSE).

---

## ErrorPrompter (TrollErrorPrompt)

### What it is

A simple, gamepad-friendly error prompt UI (title + message + buttons) with optional open/close animation, auto sizing, and input-sink while open.

### Quick Start

```lua
local Players = game:GetService("Players")

local TrollErrorPrompt = loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/ErrorPrompter.lua"))()

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local prompt = TrollErrorPrompt.new("Default", {
	PlayAnimation = true,
	HideErrorCode = false,
	MessageTextScaled = false,
})

prompt:setParent(pg)
prompt:setErrorTitle("Catastrophic Troll Failure")

prompt:updateButtons({
	{
		Text = "Retry",
		Primary = true,
		LayoutOrder = 1,
		Callback = function()
			prompt:onErrorChanged("Retry failed spectacularly. Try crying.", 420, "Channel: Troll-01")
		end,
	},
	{
		Text = "Ignore",
		Primary = false,
		LayoutOrder = 2,
		Callback = function()
			prompt:onErrorChanged("Ignoring made it worse. Nice job.", 666, "Channel: Troll-02")
		end,
	},
	{
		Text = "OK I Give Up",
		Primary = false,
		LayoutOrder = 3,
		Callback = function()
			prompt:onErrorChanged("", nil, "")
		end,
	},
})

task.wait(3)
prompt:onErrorChanged("Roblox has detected extreme levels of skill issue.", 1337, "Channel: SkillIssue")
```

### Buttons

`updateButtons()` takes an array of button entries:

* `Text` (string) — label text
* `Primary` (boolean) — styles it as the primary action
* `LayoutOrder` (number) — left-to-right order
* `Callback` (function) — runs on click/tap/gamepad activate

Example (single OK button):

```lua
prompt:updateButtons({
	{
		Text = "OK",
		Primary = true,
		LayoutOrder = 1,
		Callback = function()
			prompt:onErrorChanged("")
		end,
	},
})
```

### API

**Constructor**

* `TrollErrorPrompt.new(styleName, options)`

  * `styleName`: currently `"Default"` (placeholder for future templates)
  * `options`:

    * `PlayAnimation` (bool)
    * `HideErrorCode` (bool)
    * `MenuIsOpenKey` (string)
    * `MessageTextScaled` (bool)

**Attach**

* `prompt:setParent(parent)`

  * `PlayerGui` recommended (auto creates internal `ScreenGui`)
  * also supports `GuiBase2d` or direct instance parenting

**Content**

* `prompt:setErrorTitle(titleText)`
* `prompt:setErrorText(message, errorCode, extra)`
* `prompt:updateButtons(buttonList)`

**Open/Close**

* `prompt:onErrorChanged(message, errorCode, extra)`

  * if `message` is `""` or nil => closes
  * otherwise => opens/updates prompt

**Cleanup**

* `prompt:Destroy()`

### Notes

* While open, input is sunk (gamepad A/B/Start) so it behaves like a real modal.
* It auto resizes height to fit text; call `prompt:resizeWidthAndHeight()` if you change parent size dynamically.
* If you call `updateButtons()` with multiple buttons, widths are auto-split across the row.
