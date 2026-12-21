local isV5
do
    local identify = identifyexecutor or identityexecutor or getexecutorname
    if type(identify) ~= "function" then return end
    local ok, name = pcall(identify)
    if not ok or (name ~= "Arceus X" and name ~= "Arceus X v5") then return end
    isV5 = name == "Arceus X v5"
end

local function loadHelper(name)
    local ok, mod = pcall(function()
        return loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/" .. name))()
    end)
    if ok and type(mod) == "table" then return mod end
    warn("[Arceus Customizer] " .. name .. " unavailable: " .. tostring(mod))
end

local SR = loadHelper("ServiceResolver.luau")
local UIP = loadHelper("UIprotector.luau")

local function svc(name)
    if SR and type(SR.cs) == "function" then
        local ok, service = pcall(SR.cs, name, cloneref)
        if ok and typeof(service) == "Instance" then return service end
    end
    local ok, service = pcall(function()
        return type(cloneref) == "function" and cloneref(game:GetService(name)) or game:GetService(name)
    end)
    if ok and typeof(service) == "Instance" then return service end
    return game:GetService(name)
end

local Core = svc("CoreGui")
local Http = svc("HttpService")
local Run = svc("RunService")
local Input = svc("UserInputService")
local Content = svc("ContentProvider")
local Tween = svc("TweenService")

local function uiRoot()
    if UIP and type(UIP.parent) == "function" then
        local ok, root = pcall(UIP.parent)
        if ok and typeof(root) == "Instance" then return root end
    end
    if type(gethui) == "function" then
        local ok, root = pcall(gethui)
        if ok and typeof(root) == "Instance" then return root end
    end
    return Core
end

local home = uiRoot()
local old = home:FindFirstChild("ACX_Customizer")
if not old then
    local function find(root, depth)
        if depth > 3 then return nil end
        for _, child in root:GetChildren() do
            if child.Name == "ACX_Customizer" then return child end
            if child:IsA("Folder") or child:IsA("ScreenGui") then
                local found = find(child, depth + 1)
                if found then return found end
            end
        end
    end
    old = find(Core, 0)
end
if not old then
    for _, child in Core:GetDescendants() do
        if child.Name == "ACX_Customizer" then old = child; break end
    end
end
if old then
    local stop = old:FindFirstChild("Runtime")
    if stop and stop:IsA("BindableFunction") then
        pcall(function() stop:Invoke("unload") end)
    end
    old:Destroy()
end

local dir = "ArceusCustom"
local path = dir .. "/Settings.json"
local defs = {
    schema = 1,
    uiScale = 1,
    windowTransparency = -1,
    cornerRadius = -1,
    windowColor = "",
    panelFade = 0,
    accentColor = "",
    textColor = "",
    customTitle = "",
    backgroundSource = "",
    windowMode = "Default",
    backgroundTransparency = 0.15,
    backgroundFit = "Crop",
    backgroundTint = "#FFFFFF",
    iconPixels = 0,
    iconRadius = -1,
    iconTransparency = -1,
    iconColor = "",
    iconRotate = 0,
    customIconSource = "",
    iconMode = "Default",
    iconFit = "Fit",
    iconPad = 0,
    iconTint = "#FFFFFF",
    iconVisible = true,
    iconBorder = false,
    iconBorderColor = "#4FA4F2",
    iconBorderWidth = 1.5,
    rgbIcon = false,
    rgbSpeed = 0.2,
    saveIconPosition = false,
    iconPosition = false,
    animations = true,
    execNotify = false,
    fpsOn = false,
    fpsCap = 144,
    idleOn = false,
    idleFps = 30,
    animSpeed = 1,
    menuFont = "Default",
    scrollWidth = -1,
    windowBorder = false,
    borderWidth = 1,
    borderColor = "#4FA4F2",
    tileSize = 128,
}
local limits = {
    uiScale = {0.5, 1.6}, windowTransparency = {-1, 1}, cornerRadius = {-1, 40},
    panelFade = {0, 1}, backgroundTransparency = {0, 1}, iconPixels = {0, 180},
    iconRadius = {-1, 90}, iconTransparency = {-1, 1}, iconPad = {0, 0.35},
    iconBorderWidth = {0.5, 6}, rgbSpeed = {0.05, 1.5},
    fpsCap = {20, 999}, idleFps = {20, 120}, animSpeed = {0.25, 2},
    scrollWidth = {-1, 10}, borderWidth = {0.5, 6}, tileSize = {16, 512}, iconRotate = {-180, 180},
}
local colors = {windowColor = true, accentColor = true, textColor = true,
    backgroundTint = true, iconTint = true, iconBorderColor = true, iconColor = true, borderColor = true}
local sources = {backgroundSource = true, customIconSource = true}
local cfg = table.clone(defs)
local state = {alive = true, conns = {}, binds = {}, owned = {}, refs = {},
    orig = {}, nodes = {}, seen = {}, cache = {}, assets = {}, loads = {},
    saveId = 0, attachId = 0, busy = false, error = "", rgb = nil, tweens = {}, notices = {}}
state.uiTexts = {}
state.uiScrolls = {}
state.focused = true
local api = {}
local screen, panel, notice, redraw, apply, attach, fitPanel, openColor, stopDrag, closeColor
local showPanel, hidePanel
local watchPerf
local fpsSet = type(setfpscap) == "function" and setfpscap or nil
local fpsGet = type(getfpscap) == "function" and getfpscap or nil
local fpsKeys = {fpsOn = true, fpsCap = true, idleOn = true, idleFps = true}

local function trim(v)
    return v:match("^%s*(.-)%s*$")
end

local function hex(v)
    if type(v) ~= "string" then return nil end
    local s = trim(v):gsub("^#", "")
    if s:match("^%x%x%x%x%x%x$") then
        return Color3.fromRGB(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
    end
end

local function valid(k, v)
    if defs[k] == nil or k == "schema" then return nil, "Unknown setting: " .. tostring(k) end
    if limits[k] then
        if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then
            return nil, "Enter a number."
        end
        if (k == "windowTransparency" or k == "iconTransparency") and v < 0 then return -1 end
        if (k == "iconRadius" or k == "cornerRadius") and v < 0 then return -1 end
        if k == "iconPixels" and v > 0 then v = math.max(24, v) end
        if k == "fpsCap" or k == "idleFps" or k == "tileSize" or k == "scrollWidth" then v = math.floor(v + 0.5) end
        if k == "scrollWidth" and v < 0 then return -1 end
        return math.clamp(v, limits[k][1], limits[k][2])
    end
    if k == "iconPosition" then
        if v == false then return false end
        if type(v) ~= "table" then return nil, "Invalid icon position." end
        local pos = {}
        for _, n in {"xScale", "xOffset", "yScale", "yOffset"} do
            local x = v[n]
            if type(x) ~= "number" or x ~= x or math.abs(x) > 100000 then return nil, "Invalid icon position." end
            pos[n] = x
        end
        return pos
    end
    if type(v) ~= type(defs[k]) then return nil, "Invalid value for " .. k end
    if colors[k] then
        if v == "" and (k == "windowColor" or k == "accentColor" or k == "textColor" or k == "iconColor") then return "" end
        if not hex(v) then return nil, "Use a six-digit color, such as #4FA4F2." end
        return "#" .. trim(v):gsub("^#", ""):upper()
    end
    if k == "backgroundFit" or k == "iconFit" then
        if not table.find({"Crop", "Fit", "Stretch", "Tile"}, v) then return nil, "Invalid image fit." end
    end
    if (k == "iconMode" or k == "windowMode") and v ~= "Default" and v ~= "Custom" then
        return nil, "Choose Default or Custom."
    end
    if k == "menuFont" and not table.find({"Default", "Gotham", "BuilderSans", "SourceSans", "Roboto", "Code"}, v) then
        return nil, "Choose a font from the list."
    end
    if sources[k] then
        v = trim(v)
        if #v > 2048 then return nil, "That image path is too long." end
    elseif k == "customTitle" then
        v = v:gsub("[%z\1-\31]", ""):sub(1, 48)
    end
    return v
end

local function clean(data)
    local out = table.clone(defs)
    if type(data) ~= "table" then return out end
    for k, v in data do
        if defs[k] ~= nil and k ~= "schema" then
            local value = valid(k, v)
            if value ~= nil then out[k] = value end
        end
    end
    if data.iconMode == nil and out.customIconSource ~= "" then out.iconMode = "Custom" end
    if data.windowMode == nil and out.backgroundSource ~= "" then out.windowMode = "Custom" end
    return out
end

local function folder(p)
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
    local ok, exists = pcall(isfolder, p)
    return ok and exists or pcall(makefolder, p)
end

local function readJson(p)
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end
    local ok, data = pcall(function()
        if not isfile(p) then return nil end
        return Http:JSONDecode(readfile(p))
    end)
    return ok and type(data) == "table" and data or nil
end

local function writeJson(p, data)
    if type(writefile) ~= "function" then return false, "File saving is unavailable." end
    local ok, err = pcall(function() writefile(p, Http:JSONEncode(data)) end)
    return ok, ok and nil or tostring(err)
end

folder(dir)
folder(dir .. "/Assets")
folder(dir .. "/Profiles")
local loaded = readJson(path)
if loaded then cfg = clean(loaded) end

local function status(msg, bad)
    if not state.alive then return end
    state.error = bad and msg or ""
    if notice then
        notice.Text = msg
        notice.TextColor3 = bad and Color3.fromRGB(255, 142, 148) or Color3.fromRGB(156, 188, 207)
    end
end

local function readFps()
    if not fpsGet then return nil end
    local ok, value = pcall(fpsGet)
    if ok and type(value) == "number" and value == value and value >= 0 and value < math.huge then return value end
end

state.fpsBase = readFps()
if not loaded or loaded.fpsCap == nil then
    if state.fpsBase and state.fpsBase > 0 then cfg.fpsCap = math.clamp(math.floor(state.fpsBase + 0.5), 20, 999) end
end

local function syncFps(target, release)
    local r = state.refs
    local b = r.fpsBox
    if not b or not b.Parent or type(firesignal) ~= "function" then return true end
    local ok, err = pcall(function()
        if r.fpsLast ~= target then
            b.Text = tostring(target)
            firesignal(b.FocusLost, true)
            if r.fpsPages then
                local page = target > 0 and b.Parent or r.fpsInfinite
                if page and r.fpsPages.CurrentPage ~= page then r.fpsPages:JumpTo(page) end
            end
            r.fpsLast, r.fpsLinked = target, true
        end
        if release and r.fpsLinked then
            if b.Text ~= r.fpsText then b.Text = r.fpsText end
            if r.fpsPages and r.fpsPage and r.fpsPages.CurrentPage ~= r.fpsPage then r.fpsPages:JumpTo(r.fpsPage) end
            r.fpsLast, r.fpsLinked = nil, false
        end
    end)
    return ok, ok and nil or tostring(err)
end

local function applyFps()
    local on = cfg.fpsOn or (cfg.idleOn and not state.focused)
    if not on and not state.fpsTouched then return true end
    if not fpsSet or not fpsGet or state.fpsBase == nil then
        if cfg.fpsOn or cfg.idleOn then return false, "FPS control is unavailable in this executor." end
        return true
    end
    if isV5 then
        local ctl = state.fpsCtl
        if on and not ctl then
            ctl = type(shared) == "table" and rawget(shared, "__lt_arceus_fps")
            if not ctl then ctl = loadHelper("uuuuuuu/ArceusFPS.luau") end
            if not state.alive then return false, "The customizer was unloaded." end
            if not ctl then return false, "Could not load Arceus V5 FPS control." end
            state.fpsCtl = ctl
            on = cfg.fpsOn or (cfg.idleOn and not state.focused)
        end
        if not ctl then return true end
        local target = cfg.fpsOn and cfg.fpsCap or ctl.native()
        if cfg.idleOn and not state.focused then
            target = target and target > 0 and math.min(target, cfg.idleFps) or cfg.idleFps
        end
        local ok, err = ctl.set("Customizer", on and target or nil)
        if ok then state.fpsTouched = on end
        return ok, err
    end

    local target = cfg.fpsOn and cfg.fpsCap or state.fpsBase
    if cfg.idleOn and not state.focused then
        target = target > 0 and math.min(target, cfg.idleFps) or cfg.idleFps
    end
    local ok, err = syncFps(target, not on)
    if not ok then return false, err end
    if readFps() ~= target then
        ok, err = pcall(fpsSet, target)
        if not ok then return false, tostring(err) end
    end
    state.fpsTouched = on
    return true
end

local function applyUi()
    local font
    if cfg.menuFont ~= "Default" then font = Enum.Font[cfg.menuFont] end
    for o, entry in state.uiTexts do
        if not o.Parent then state.uiTexts[o] = nil
        else
            if not entry.ready then entry.font = o.Font; entry.ready = true end
            if o.Text ~= utf8.char(0x2699) then
                local want = font or entry.font
                if o.Font ~= want then o.Font = want end
            end
        end
    end
    for o, entry in state.uiScrolls do
        if not o.Parent then state.uiScrolls[o] = nil
        else
            if not entry.ready then entry.width = o.ScrollBarThickness; entry.ready = true end
            local width = cfg.scrollWidth >= 0 and cfg.scrollWidth or entry.width
            if o.ScrollBarThickness ~= width then o.ScrollBarThickness = width end
        end
    end
end

local function save()
    if not state.alive then return false end
    local ok, err = writeJson(path, cfg)
    if not ok then status("Settings could not be saved: " .. tostring(err), true) end
    return ok, err
end

local function laterSave()
    state.saveId += 1
    local ticket = state.saveId
    task.delay(0.4, function()
        if state.alive and ticket == state.saveId then save() end
    end)
end

local function connect(sig, fn, native)
    local c = sig:Connect(fn)
    local list = native and state.binds or state.conns
    list[#list + 1] = c
    return c
end

local function disconnect(list)
    for _, c in list do c:Disconnect() end
    table.clear(list)
end

local function cancelAnim(o, finish)
    local item = state.tweens[o]
    if not item then return end
    state.tweens[o] = nil
    item.conn:Disconnect()
    item.tween:Cancel()
    item.tween:Destroy()
    if finish and o.Parent then
        for k, v in item.goal do if o[k] ~= v then o[k] = v end end
        if item.done and state.alive then item.done() end
    end
end

local function stopAnims(finish, nativeOnly)
    local list = {}
    for o in state.tweens do
        if not nativeOnly or (state.refs.gui and o:IsDescendantOf(state.refs.gui)
            and (not screen or not o:IsDescendantOf(screen))) then list[#list + 1] = o end
    end
    for _, o in list do cancelAnim(o, finish) end
end

local function animate(o, time, goal, style, done)
    cancelAnim(o)
    if not state.alive or not o.Parent then return end
    if not cfg.animations or time <= 0 then
        for k, v in goal do if o[k] ~= v then o[k] = v end end
        if done then done() end
        return
    end
    local tw = Tween:Create(o, TweenInfo.new(time / cfg.animSpeed, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
    local item = {tween = tw, goal = goal, done = done}
    item.conn = tw.Completed:Connect(function(result)
        if state.tweens[o] ~= item then return end
        state.tweens[o] = nil
        item.conn:Disconnect()
        tw:Destroy()
        if state.alive and result == Enum.PlaybackState.Completed and done then done() end
    end)
    state.tweens[o] = item
    tw:Play()
end

local function own(o)
    state.owned[#state.owned + 1] = o
    return o
end

local function remember(o, k)
    local props = state.orig[o]
    if not props then props = {}; state.orig[o] = props end
    if not props[k] then props[k] = {o[k]} end
end

local function set(o, k, v)
    if not o or not o.Parent then return end
    if o[k] == v then return end
    remember(o, k)
    o[k] = v
end

local function restore(o, k)
    local props = o and state.orig[o]
    if props and props[k] and o.Parent and o[k] ~= props[k][1] then o[k] = props[k][1] end
end

local function clearNative()
    stopAnims(false, true)
    disconnect(state.binds)
    local notices = {}
    for _, item in state.notices do notices[#notices + 1] = item end
    for _, item in notices do item.close() end
    local r = state.refs
    if r.fpsLinked and state.fpsBase ~= nil then syncFps(state.fpsBase, true) end
    if r.releaseWheel then r.releaseWheel() end
    if state.rgb then state.rgb:Disconnect(); state.rgb = nil end
    for _, o in state.owned do pcall(function() o:Destroy() end) end
    for o, props in state.orig do
        if o.Parent then
            for k, v in props do pcall(function() if o[k] ~= v[1] then o[k] = v[1] end end) end
        end
    end
    table.clear(state.orig)
    table.clear(state.owned)
    table.clear(state.nodes)
    table.clear(state.seen)
    state.refs = {}
end

local function isAccent(c)
    local r = state.refs
    if r.v5 or r.neo then return c == r.accent end
    local h, s, v = c:ToHSV()
    return h > 0.48 and h < 0.66 and s > 0.35 and v > 0.5
end

local function scanNode(o)
    if state.seen[o] or o:GetAttribute("ACX_Owned") then return end
    state.seen[o] = true
    local n = {obj = o, accents = {}}
    if o:IsA("GuiObject") then
        if o:IsA("ScrollingFrame") then n.scroll = o.ScrollBarThickness end
        local c = o.BackgroundColor3
        local gray = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) < 0.035
        if o:IsA("Frame") and gray and c.R < 0.3 and o.BackgroundTransparency < 1 then
            n.fade = o.BackgroundTransparency
            n.bg = c
        end
        if isAccent(c) then n.accents.BackgroundColor3 = c end
        if o:IsA("TextLabel") or o:IsA("TextButton") then
            if isAccent(o.TextColor3) then n.accents.TextColor3 = o.TextColor3
            elseif o.TextColor3.R > 0.6 and o.TextColor3.G > 0.6 and o.TextColor3.B > 0.6 then
                n.text = o.TextColor3
            end
        end
        if o:IsA("ImageLabel") or o:IsA("ImageButton") then
            if isAccent(o.ImageColor3) then n.accents.ImageColor3 = o.ImageColor3 end
        elseif o:IsA("ScrollingFrame") and isAccent(o.ScrollBarImageColor3) then
            n.accents.ScrollBarImageColor3 = o.ScrollBarImageColor3
        end
    elseif o:IsA("UIStroke") and isAccent(o.Color) then
        n.accents.Color = o.Color
    elseif o:IsA("UIGradient") then
        for _, p in o.Color.Keypoints do
            if isAccent(p.Value) then n.grad = o.Color; break end
        end
    end
    if n.fade or n.text or n.grad or n.scroll ~= nil or next(n.accents) then state.nodes[o] = n end
end

local function themeNode(n)
    local o = n.obj
    if not o.Parent then state.nodes[o] = nil; state.seen[o] = nil; return end
    if n.scroll ~= nil then
        if cfg.scrollWidth >= 0 then set(o, "ScrollBarThickness", cfg.scrollWidth) else restore(o, "ScrollBarThickness") end
    end
    if n.fade and o ~= state.refs.main then
        if cfg.panelFade > 0 then set(o, "BackgroundTransparency", n.fade + (1 - n.fade) * cfg.panelFade)
        else restore(o, "BackgroundTransparency") end
        if cfg.windowColor ~= "" then set(o, "BackgroundColor3", hex(cfg.windowColor))
        else restore(o, "BackgroundColor3") end
    end
    if n.text then
        if cfg.textColor ~= "" then set(o, "TextColor3", hex(cfg.textColor))
        else restore(o, "TextColor3") end
    end
    local accent = hex(cfg.accentColor)
    for k in n.accents do
        if accent then set(o, k, accent) else restore(o, k) end
    end
    if n.grad then
        if accent then
            local points = {}
            for _, p in n.grad.Keypoints do
                points[#points + 1] = ColorSequenceKeypoint.new(p.Time, isAccent(p.Value) and accent or p.Value)
            end
            set(o, "Color", ColorSequence.new(points))
        else restore(o, "Color") end
    end
end

local function roots()
    local out, seen = {}, {}
    local function add(r)
        if typeof(r) == "Instance" and not seen[r] then seen[r] = true; out[#out + 1] = r end
    end
    add(uiRoot())
    if UIP and type(UIP.rawHuiGrabber) == "function" then
        local ok, root = pcall(UIP.rawHuiGrabber)
        if ok then add(root) end
    end
    add(home)
    add(Core)
    return out
end

local function locateV5(gui)
    local main = gui:FindFirstChildOfClass("CanvasGroup")
    local icon = gui:FindFirstChildOfClass("ImageButton")
    if not main or not icon or not main:FindFirstChildOfClass("UIAspectRatioConstraint")
        or not icon:FindFirstChildOfClass("UIAspectRatioConstraint") or not icon:FindFirstChildOfClass("ImageButton") then return end
    local art = icon:FindFirstChildOfClass("ImageLabel")
    local surface = main:FindFirstChildOfClass("ImageLabel")
    local nativeBg = surface and surface:FindFirstChildOfClass("ImageLabel")
    if not art or not nativeBg then return end

    local titleArt, pages, accent
    for _, child in main:GetChildren() do
        if child:IsA("ImageButton") and child.Position.X.Scale > 0.95 then
            accent = child.ImageColor3
        elseif child:IsA("Frame") then
            local logo = child:FindFirstChildOfClass("ImageLabel")
            if logo then
                for _, body in child:GetChildren() do
                    if body:IsA("Frame") and body:FindFirstChildOfClass("UIPageLayout") then
                        titleArt, pages = logo, body
                        break
                    end
                end
            end
        end
    end
    if not titleArt or not accent then return end

    local settings
    for _, page in pages:GetChildren() do
        if page:IsA("Frame") and page.LayoutOrder == 6 then
            local scroll = page:FindFirstChildOfClass("ScrollingFrame")
            if scroll and scroll:FindFirstChildOfClass("UIListLayout") then
                for _, child in scroll:GetChildren() do
                    if child:IsA("Frame") and child.LayoutOrder == 1 and child:FindFirstChildOfClass("TextLabel") then
                        settings = child
                        break
                    end
                end
            end
            break
        end
    end
    return {v5 = true, gui = gui, main = main, icon = icon, art = art, surface = surface,
        nativeBg = nativeBg, titleArt = titleArt, settings = settings, accent = accent, list = gui:GetDescendants()}
end

local function locateNeo(gui)
    local main = gui:FindFirstChildOfClass("CanvasGroup")
    local icon = gui:FindFirstChildOfClass("ImageButton")
    if not main or not icon or not main:FindFirstChildOfClass("UIAspectRatioConstraint")
        or not icon:FindFirstChildOfClass("UIAspectRatioConstraint") then return end

    local surface = main:FindFirstChildOfClass("ImageLabel")
    local art = icon:FindFirstChildOfClass("ImageLabel")
    local iconBg = icon:FindFirstChildOfClass("Frame")
    if not surface or not art or not iconBg then return end

    local title
    for _, frame in main:GetChildren() do
        if not frame:IsA("Frame") then continue end
        local label = frame:FindFirstChildOfClass("TextLabel")
        if label and trim(label.Text):upper() == "NEO" then
            title = label
            break
        end
    end
    if not title then return end

    local scroll
    for _, pages in title.Parent:GetChildren() do
        if not pages:IsA("Frame") or not pages:FindFirstChildOfClass("UIPageLayout") then continue end
        for _, page in pages:GetChildren() do
            if page:IsA("Frame") and page.LayoutOrder == 6 then
                scroll = page:FindFirstChildOfClass("ScrollingFrame")
                break
            end
        end
        break
    end

    local icoStroke = iconBg:FindFirstChildOfClass("UIStroke")
    return {neo = true, gui = gui, main = main, icon = icon, art = art, title = title,
        iconBg = iconBg, icoStroke = icoStroke, accent = icoStroke and icoStroke.Color,
        surface = surface, winGrad = surface:FindFirstChildOfClass("UIGradient"),
        winStroke = main:FindFirstChildOfClass("UIStroke"), nativeBg = surface:FindFirstChildOfClass("ImageLabel"),
        scroll = scroll, list = gui:GetDescendants()}
end

local function locate()
    local guis, seen = {}, {}
    local function walk(r, depth)
        if seen[r] then return end
        seen[r] = true
        if r:IsA("ScreenGui") then
            if r ~= screen then guis[#guis + 1] = r end
            return
        end
        if depth > 2 then return end
        for _, c in r:GetChildren() do
            if c:IsA("ScreenGui") or c:IsA("Folder") then walk(c, depth + 1) end
        end
    end
    for _, r in roots() do walk(r, 0) end
    for _, gui in guis do
        if isV5 then
            local r = locateV5(gui)
            if r then return r end
            continue
        end
        local neo = locateNeo(gui)
        if neo then return neo end

        local icon
        for _, o in gui:GetChildren() do
            if o:IsA("ImageButton") and o:FindFirstChildWhichIsA("UIAspectRatioConstraint")
                and o:FindFirstChildWhichIsA("ImageLabel") then icon = o; break end
        end
        if icon then
            local list, texts = gui:GetDescendants(), {}
            for _, o in list do
                if o:IsA("TextLabel") or o:IsA("TextButton") then
                    local t = trim(o.Text):lower()
                    if t == "arceus x" or t == "startup page" or t == "personalization" or t == "execute clipboard" then
                        texts[t] = o
                    end
                end
            end
            if texts["arceus x"] and texts["startup page"] and texts.personalization and texts["execute clipboard"] then
                local main = texts["arceus x"]
                while main.Parent ~= gui do main = main.Parent end
                local scroll = texts["startup page"]:FindFirstAncestorWhichIsA("ScrollingFrame")
                local art
                for _, o in icon:GetChildren() do
                    if o:IsA("ImageLabel") and o.Image ~= "" then art = o; break end
                end
                if main:IsA("Frame") and scroll and art then
                    return {gui = gui, main = main, icon = icon, art = art, scroll = scroll,
                        title = texts["arceus x"], list = list}
                end
            end
        end
    end
    local name = isV5 and "Arceus X v5" or "Arceus X"
    return nil, name .. " UI was not found. Open Arceus and press Reconnect."
end

local function hash(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return string.format("%08x", h)
end

local function imageExt(body)
    if body:sub(1, 8) == "\137PNG\r\n\26\n" then return "png" end
    if body:sub(1, 3) == "\255\216\255" then return "jpg" end
    if body:sub(1, 4) == "RIFF" and body:sub(9, 12) == "WEBP" then return "webp" end
end

local function resolve(src, force)
    if src == "" then return "" end
    if not force and state.cache[src] then return state.cache[src] end
    local id = src:match("^%d+$") or src:match("^https?://[%w%.]*roblox%.com/.*[?&]id=(%d+)")
    if id then return "rbxassetid://" .. id end
    if src:match("^rbxassetid://%d+$") or src:match("^rbxasset://") or src:match("^rbxthumb://") then return src end
    local asset = getcustomasset or getsynasset
    assert(type(asset) == "function", "This executor cannot load local image files.")
    if not src:match("^https?://") then
        assert(type(isfile) == "function" and isfile(src), "That image file does not exist.")
        local result = asset(src)
        assert(type(result) == "string" and result ~= "", "The image file could not be loaded.")
        state.cache[src] = result
        return result
    end
    assert(type(writefile) == "function" and type(readfile) == "function", "Image URLs need file access.")
    local key = dir .. "/Assets/" .. hash(src)
    if not force then
        local cached = readJson(key .. ".json")
        if cached and cached.source == src and type(cached.path) == "string"
            and cached.path:sub(1, #dir + 8) == dir .. "/Assets/" and isfile(cached.path) then
            local ok, result = pcall(asset, cached.path)
            if ok and type(result) == "string" and result ~= "" then state.cache[src] = result; return result end
        end
    end
    local req = request or http_request or (syn and syn.request)
    local body
    if type(req) == "function" then
        local res = req({Url = src, Method = "GET", Headers = {Accept = "image/png,image/jpeg,image/webp"}})
        assert(type(res) == "table", "The image server returned no response.")
        local code = tonumber(res.StatusCode or res.Status or res.status_code) or 0
        assert(code >= 200 and code < 300 and res.Success ~= false, "Image download failed (HTTP " .. code .. ").")
        body = res.Body or res.body
    else body = game:HttpGet(src) end
    assert(type(body) == "string" and #body > 0, "The image download was empty.")
    assert(#body <= 10 * 1024 * 1024, "Use an image smaller than 10 MB.")
    local ext = imageExt(body)
    assert(ext, "Use a direct PNG, JPG, or WebP image link.")
    local file = key .. "-" .. hash(body) .. "." .. ext
    writefile(file, body)
    local result = asset(file)
    assert(type(result) == "string" and result ~= "", "The downloaded image could not be loaded.")
    writeJson(key .. ".json", {source = src, path = file})
    state.cache[src] = result
    return result
end

local function source(k, src, persist, force)
    state.loads[k] = (state.loads[k] or 0) + 1
    local ticket = state.loads[k]
    local function finish(asset)
        if not state.alive or state.loads[k] ~= ticket then return end
        local first = cfg[k] == "" and src ~= "" and k == "backgroundSource"
        cfg[k], state.assets[k] = src, asset
        if first and cfg.panelFade == 0 then cfg.panelFade = 0.5 end
        apply()
        if redraw then redraw() end
        if persist then laterSave() end
        status(src == "" and "Default image" or "Image loaded")
    end
    if src == "" then finish(""); return end
    status("Loading image...")
    task.spawn(function()
        local ok, asset = pcall(function()
            local asset = resolve(src, force)
            if not state.alive or state.loads[k] ~= ticket then return asset end
            local probe = Instance.new("ImageLabel")
            probe.Image = asset
            local passed = false
            local good, err = pcall(function()
                Content:PreloadAsync({probe}, function(_, result)
                    if result == Enum.AssetFetchStatus.Success then passed = true end
                end)
            end)
            passed = passed or probe.IsLoaded
            probe:Destroy()
            assert(good and passed, good and "Roblox could not load that image. Check its ID, format, or permissions." or tostring(err))
            return asset
        end)
        if not state.alive or state.loads[k] ~= ticket then return end
        if ok then finish(asset) else status(tostring(asset):gsub("^.-:%d+: ", ""), true) end
    end)
end

local function clampObj(o, gui, half)
    if not o or not o.Parent or not gui then return end
    local size, pos, area, start = o.AbsoluteSize, o.AbsolutePosition, gui.AbsoluteSize, gui.AbsolutePosition
    if area.X < 40 or area.Y < 40 or size.X < 1 or size.Y < 1 then return end
    local x, y = pos.X - start.X, pos.Y - start.Y
    local mx = half and -size.X * 0.5 or 6
    local my = half and -size.Y * 0.5 or 6
    local dx = math.clamp(x, mx, math.max(mx, area.X - size.X - mx)) - x
    local dy = math.clamp(y, my, math.max(my, area.Y - size.Y - my)) - y
    if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
        local p = o.Position
        set(o, "Position", UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy))
    end
end

local function clampIcon(r)
    clampObj(r.icon, r.gui, true)
end

local function rgb()
    local refs = state.refs
    if cfg.rgbIcon and cfg.iconVisible and refs.stroke and not state.rgb then
        local elapsed = 0
        state.rgb = Run.Heartbeat:Connect(function(dt)
            elapsed += dt
            if elapsed < 1 / 30 then return end
            elapsed = 0
            if refs.stroke.Parent and cfg.iconVisible and refs.icon.Visible then
                refs.stroke.Color = Color3.fromHSV((os.clock() * cfg.rgbSpeed) % 1, 0.8, 1)
            end
        end)
    elseif (not cfg.rgbIcon or not cfg.iconVisible) and state.rgb then state.rgb:Disconnect(); state.rgb = nil end
end

local function styleV5Window(r)
    local color = hex(cfg.windowColor)
    local alpha = cfg.windowTransparency
    if color then
        set(r.surface, "BackgroundColor3", color)
        set(r.surface, "BackgroundTransparency", math.max(0, alpha))
        set(r.surface, "ImageTransparency", 1)
    else
        restore(r.surface, "BackgroundColor3")
        restore(r.surface, "BackgroundTransparency")
        if alpha >= 0 then set(r.surface, "ImageTransparency", alpha) else restore(r.surface, "ImageTransparency") end
    end

    local titled = cfg.customTitle ~= ""
    r.title.Visible = titled
    r.title.Text = cfg.customTitle
    r.title.TextColor3 = hex(cfg.textColor) or Color3.new(1, 1, 1)
    if titled then set(r.titleArt, "ImageTransparency", 1) else restore(r.titleArt, "ImageTransparency") end
end

local function fadeV5Shape(r)
    local native = r.icon.ImageTransparency
    local alpha = native + (1 - native) * math.max(0, cfg.iconTransparency)
    if r.icoShape.BackgroundTransparency ~= alpha then r.icoShape.BackgroundTransparency = alpha end
end

local function styleV5Icon(r, area)
    local ico = r.icon
    if cfg.iconPixels == 0 then
        set(r.icoScale, "Scale", 1)
    elseif ico.Visible and not r.main.Visible then
        local s = ico.Size
        local size = math.min(area.X * s.X.Scale + s.X.Offset, area.Y * s.Y.Scale + s.Y.Offset)
        if size > 1 then set(r.icoScale, "Scale", cfg.iconPixels / size) end
    end

    local shaped = cfg.iconRadius >= 0
    local fade = (shaped or not cfg.iconVisible) and 1 or math.max(0, cfg.iconTransparency)
    if r.icoFade.Transparency.Keypoints[1].Value ~= fade then r.icoFade.Transparency = NumberSequence.new(fade) end
    r.icoFade.Enabled = fade > 0
    r.icoShape.Visible = shaped and cfg.iconVisible
    local color = hex(cfg.iconColor)
    if r.icoShape.Visible then
        r.icoShape.BackgroundColor3 = color or Color3.fromRGB(32, 32, 36)
        fadeV5Shape(r)
    end
    if color and not shaped then set(ico, "ImageColor3", color) else restore(ico, "ImageColor3") end
end

local function styleNeoWindow(r)
    local surface = r.surface
    if cfg.windowTransparency >= 0 then set(surface, "BackgroundTransparency", cfg.windowTransparency)
    else restore(surface, "BackgroundTransparency") end

    local color = hex(cfg.windowColor)
    if color then
        set(surface, "BackgroundColor3", color)
        set(r.winGrad, "Enabled", false)
    else
        restore(surface, "BackgroundColor3")
        restore(r.winGrad, "Enabled")
    end

    local title = r.title
    if cfg.customTitle ~= "" then
        local size = title.Size
        set(title, "Size", UDim2.new(0.145, 0, size.Y.Scale, size.Y.Offset))
        set(title, "Text", cfg.customTitle)
    else
        restore(title, "Size")
        restore(title, "Text")
    end
end

local function styleNeoIcon(r, area)
    local bg = r.iconBg
    if cfg.iconPixels > 0 then
        local size = r.icon.Size
        local px = math.min(area.X * size.X.Scale + size.X.Offset, area.Y * size.Y.Scale + size.Y.Offset)
        local width = px * bg.Size.X.Scale + bg.Size.X.Offset
        if width > 1 then set(r.icoScale, "Scale", cfg.iconPixels / width) end
    else
        restore(r.icoScale, "Scale")
    end

    if cfg.iconVisible then restore(bg, "Visible") else set(bg, "Visible", false) end
    if cfg.iconTransparency >= 0 then set(bg, "BackgroundTransparency", cfg.iconTransparency)
    else restore(bg, "BackgroundTransparency") end
    local color = hex(cfg.iconColor)
    if color then set(bg, "BackgroundColor3", color) else restore(bg, "BackgroundColor3") end
end

apply = function()
    if not state.alive or state.busy then return end
    local r = state.refs
    if not r.main or not r.main.Parent then return end
    state.busy = true
    local ok, err = pcall(function()
        local size = r.measure.AbsoluteSize * r.scaleBase
        if size.X < 1 or size.Y < 1 then size = r.baseSize end
        local area = r.gui.AbsoluteSize
        local fit = math.min((area.X - 20) / math.max(size.X, 1), (area.Y - 20) / math.max(size.Y, 1))
        set(r.scale, "Scale", r.scaleBase * math.min(cfg.uiScale, math.max(0.3, fit)))
        if r.v5 then
            styleV5Window(r)
        elseif r.neo then
            styleNeoWindow(r)
        else
            if cfg.windowTransparency >= 0 then set(r.main, "BackgroundTransparency", cfg.windowTransparency)
            else restore(r.main, "BackgroundTransparency") end
            if cfg.windowColor ~= "" then set(r.main, "BackgroundColor3", hex(cfg.windowColor))
            else restore(r.main, "BackgroundColor3") end
            if cfg.customTitle ~= "" then set(r.title, "Text", cfg.customTitle) else restore(r.title, "Text") end
        end
        if cfg.cornerRadius >= 0 then set(r.corner, "CornerRadius", UDim.new(0, cfg.cornerRadius))
        else restore(r.corner, "CornerRadius") end
        for _, n in state.nodes do themeNode(n) end
        local ico = r.icon
        if r.v5 then
            styleV5Icon(r, area)
        elseif r.neo then
            styleNeoIcon(r, area)
        else
            set(ico, "Visible", true)
            restore(ico, "ImageTransparency")
            restore(ico, "AutoButtonColor")
            restore(ico, "Active")
            if cfg.iconPixels > 0 then set(ico, "Size", UDim2.fromOffset(cfg.iconPixels, cfg.iconPixels))
            else restore(ico, "Size") end
            if cfg.iconTransparency >= 0 then set(ico, "BackgroundTransparency", cfg.iconTransparency)
            else restore(ico, "BackgroundTransparency") end
            if cfg.iconColor ~= "" then set(ico, "BackgroundColor3", hex(cfg.iconColor)) else restore(ico, "BackgroundColor3") end
        end
        if cfg.iconRadius >= 0 then set(r.icoCorner, "CornerRadius", UDim.new(0, cfg.iconRadius))
        else restore(r.icoCorner, "CornerRadius") end
        local art = r.art
        local asset = cfg.iconMode == "Custom" and state.assets.customIconSource or nil
        local custom = asset ~= nil and asset ~= ""
        if r.v5 or r.neo then
            art.Visible = custom and cfg.iconVisible
            r.artFade.Enabled = custom or not cfg.iconVisible
        end
        if custom then
            set(art, "Image", asset)
            set(art, "ImageColor3", hex(cfg.iconTint))
            set(art, "ImageTransparency", cfg.iconVisible and 0 or 1)
            set(art, "ImageRectOffset", Vector2.zero)
            set(art, "ImageRectSize", Vector2.zero)
            set(art, "ScaleType", Enum.ScaleType[cfg.iconFit])
            local bounds = r.neo and r.iconBg.Size or UDim2.fromScale(1, 1)
            local pad = 1 - cfg.iconPad * 2
            set(art, "Size", UDim2.new(bounds.X.Scale * pad, bounds.X.Offset * pad, bounds.Y.Scale * pad, bounds.Y.Offset * pad))
            set(art, "Position", UDim2.fromScale(0.5, 0.5))
            set(art, "AnchorPoint", Vector2.new(0.5, 0.5))
            set(art, "Rotation", cfg.iconRotate)
        else
            for _, k in {"Image", "ImageColor3", "ImageRectOffset", "ImageRectSize", "ScaleType", "Size", "Position", "AnchorPoint", "Rotation"} do restore(art, k) end
            if cfg.iconVisible then restore(art, "ImageTransparency") end
        end
        if custom then set(r.artCorner, "CornerRadius", r.icoCorner.CornerRadius)
        else restore(r.artCorner, "CornerRadius") end
        r.stroke.Enabled = cfg.iconVisible and (cfg.iconBorder or cfg.rgbIcon)
        if r.neo then
            if r.stroke.Enabled then set(r.icoStroke, "Enabled", false) else restore(r.icoStroke, "Enabled") end
        end
        r.stroke.Thickness = cfg.iconBorderWidth
        if not cfg.rgbIcon then r.stroke.Color = hex(cfg.iconBorderColor) end
        if not cfg.iconVisible then
            if not r.v5 and not r.neo then
                set(ico, "BackgroundTransparency", 1)
                set(ico, "ImageTransparency", 1)
                set(ico, "AutoButtonColor", false)
                set(ico, "Active", true)
            end
            set(art, "ImageTransparency", 1)
        end
        local accent = hex(cfg.accentColor) or r.accent or Color3.fromRGB(50, 164, 242)
        if r.openButton then r.openButton.BackgroundColor3 = accent end
        if r.settingsButton then r.settingsButton.BackgroundColor3 = accent end
        if r.wheelButton then r.wheelButton.BackgroundColor3 = accent end
        r.border.Enabled = cfg.windowBorder
        if r.neo then
            if cfg.windowBorder then set(r.winStroke, "Enabled", false) else restore(r.winStroke, "Enabled") end
        end
        r.border.Thickness = cfg.borderWidth
        r.border.Color = hex(cfg.borderColor)
        local bg = r.bg
        bg.Image = state.assets.backgroundSource or ""
        bg.Visible = cfg.windowMode == "Custom" and bg.Image ~= ""
        bg.ImageTransparency = cfg.backgroundTransparency
        bg.ImageColor3 = hex(cfg.backgroundTint)
        bg.ScaleType = Enum.ScaleType[cfg.backgroundFit]
        bg.TileSize = UDim2.fromOffset(cfg.tileSize, cfg.tileSize)
        r.bgCorner.CornerRadius = r.corner.CornerRadius
        if r.nativeBg then
            if bg.Visible then set(r.nativeBg, "ImageTransparency", 1) else restore(r.nativeBg, "ImageTransparency") end
        elseif not r.surface then
            local pad = r.main:FindFirstChildWhichIsA("UIPadding")
            local width = r.main.AbsoluteSize.X / math.max(r.scale.Scale, 0.01)
            local height = r.main.AbsoluteSize.Y / math.max(r.scale.Scale, 0.01)
            local l = pad and (pad.PaddingLeft.Scale * width + pad.PaddingLeft.Offset) or 0
            local t = pad and (pad.PaddingTop.Scale * height + pad.PaddingTop.Offset) or 0
            local rr = pad and (pad.PaddingRight.Scale * width + pad.PaddingRight.Offset) or 0
            local b = pad and (pad.PaddingBottom.Scale * height + pad.PaddingBottom.Offset) or 0
            bg.Position = UDim2.fromOffset(-l, -t)
            bg.Size = UDim2.new(1, l + rr, 1, t + b)
        end
        for _, item in state.notices do item.check() end
        applyUi()
        rgb()
    end)
    state.busy = false
    if not ok then status("Could not apply customization: " .. tostring(err), true) end
    task.defer(function()
        if not state.alive or state.refs ~= r then return end
        clampIcon(r)
        if not r.neo then clampObj(r.main, r.gui) end
    end)
end

function api.set(k, v)
    if not state.alive then return false, "Customization has been unloaded." end
    local value, err = valid(k, v)
    if value == nil then status(err, true); return false, err end
    if sources[k] then
        cfg[k == "customIconSource" and "iconMode" or "windowMode"] = value ~= "" and "Custom" or "Default"
        source(k, value, true)
        if redraw then redraw() end
        return true
    end
    local old, capOn, idleOn = cfg[k], cfg.fpsOn, cfg.idleOn
    cfg[k] = value
    if k == "fpsCap" then cfg.fpsOn = true elseif k == "idleFps" then cfg.idleOn = true end
    if fpsKeys[k] then
        local ok, why = applyFps()
        if not ok then
            cfg[k], cfg.fpsOn, cfg.idleOn = old, capOn, idleOn
            status(why, true)
            return false, why
        end
    end
    if k == "animations" and not value then stopAnims(true) end
    if (k == "iconMode" or k == "windowMode") and value == "Custom" then
        local key = k == "iconMode" and "customIconSource" or "backgroundSource"
        if cfg[key] ~= "" and not state.assets[key] then source(key, cfg[key], false) end
    end
    if k == "saveIconPosition" and value and state.refs.icon then
        local p = state.refs.icon.Position
        cfg.iconPosition = {xScale = p.X.Scale, xOffset = p.X.Offset, yScale = p.Y.Scale, yOffset = p.Y.Offset}
    end
    apply()
    if redraw then redraw() end
    laterSave()
    status("Saved")
    return true
end

function api.get()
    local copy = table.clone(cfg)
    if type(copy.iconPosition) == "table" then copy.iconPosition = table.clone(copy.iconPosition) end
    return copy
end

function api.save()
    return save()
end

function api.reset()
    if not state.alive then return end
    if closeColor then closeColor() end
    for k in sources do state.loads[k] = (state.loads[k] or 0) + 1 end
    cfg = table.clone(defs)
    applyFps()
    table.clear(state.assets)
    local r = state.refs
    if r.icon then restore(r.icon, "Position") end
    apply()
    if redraw then redraw() end
    save()
    status("Original Arceus appearance restored.")
end

function api.unload()
    if not state.alive then return end
    if closeColor then closeColor() end
    if stopDrag then stopDrag() end
    save()
    state.alive = false
    state.saveId += 1
    state.attachId += 1
    stopAnims(false)
    disconnect(state.conns)
    if state.perfConn then state.perfConn:Disconnect(); state.perfConn = nil end
    if state.fpsCtl then
        state.fpsCtl.set("Customizer", nil)
    elseif state.fpsTouched and fpsSet and state.fpsBase ~= nil then
        syncFps(state.fpsBase, true)
        pcall(fpsSet, state.fpsBase)
    end
    clearNative()
    table.clear(state.cache)
    if screen then
        if UIP and type(UIP.cleanup) == "function" then pcall(UIP.cleanup, screen) end
        screen:Destroy()
    end
    table.clear(state.uiTexts)
    table.clear(state.uiScrolls)
end

function api.open()
    if showPanel then showPanel() elseif panel then panel.Visible = true; fitPanel() end
end

function api.close()
    if closeColor then closeColor() end
    if stopDrag then stopDrag() end
    if hidePanel then hidePanel() elseif panel then panel.Visible = false end
end

function api.toggle()
    if panel and panel.Visible and not state.panelClosing then api.close() else api.open() end
end

function api.status()
    local n = 0
    for _ in state.nodes do n += 1 end
    local extra, count, tweens = 0, 0, 0
    for _, item in state.notices do
        count += 1
        extra += #item.conns
        for _, conns in item.labels do extra += #conns end
    end
    for _, conns in state.refs.wheelConns or {} do extra += #conns end
    for _ in state.tweens do tweens += 1 end
    return {alive = state.alive, attached = state.refs.main ~= nil,
        connections = #state.conns + #state.binds + extra + (state.rgb and 1 or 0) + (state.perfConn and 1 or 0),
        fpsCap = readFps(), fpsBase = state.fpsBase, fpsReady = fpsSet ~= nil and state.fpsBase ~= nil,
        focused = state.focused, notices = count, tweens = tweens, styled = n, error = state.error, version = "1.3.0"}
end

local function profilePath(name)
    if type(name) ~= "string" then return nil end
    name = trim(name)
    if name == "" or #name > 40 or name:find("[^%w _%-]") then return nil end
    return dir .. "/Profiles/" .. name .. ".json"
end

function api.savePreset(name)
    local p = profilePath(name)
    if not p then status("Use 1-40 letters, numbers, spaces, dashes or underscores.", true); return false end
    local ok, err = writeJson(p, cfg)
    status(ok and ("Saved preset: " .. name) or ("Could not save preset: " .. tostring(err)), not ok)
    return ok
end

function api.loadPreset(name)
    local p = profilePath(name)
    local data = p and readJson(p)
    if not data then status("That preset could not be read.", true); return false end
    if closeColor then closeColor() end
    for k in sources do state.loads[k] = (state.loads[k] or 0) + 1 end
    cfg = clean(data)
    local fpsOk, fpsErr = applyFps()
    table.clear(state.assets)
    apply()
    for k in sources do
        if cfg[k == "customIconSource" and "iconMode" or "windowMode"] == "Custom" then source(k, cfg[k], false) end
    end
    if cfg.saveIconPosition and type(cfg.iconPosition) == "table" and state.refs.icon then
        local p2 = cfg.iconPosition
        set(state.refs.icon, "Position", UDim2.new(p2.xScale, p2.xOffset, p2.yScale, p2.yOffset))
    end
    if redraw then redraw() end
    laterSave()
    status(fpsOk and ("Loaded preset: " .. name) or fpsErr, not fpsOk)
    return true
end

function api.deletePreset(name)
    local p = profilePath(name)
    if not p or type(delfile) ~= "function" then status("Preset deletion is unavailable.", true); return false end
    local ok = pcall(delfile, p)
    status(ok and ("Deleted preset: " .. name) or "Could not delete that preset.", not ok)
    return ok
end

function api.listPresets()
    local out = {}
    if type(listfiles) ~= "function" then return out end
    local ok, files = pcall(listfiles, dir .. "/Profiles")
    if ok and type(files) == "table" then
        for _, file in files do
            local name = file:gsub("\\", "/"):match("/([%w _%-]+)%.json$")
            if name then out[#out + 1] = name end
        end
    end
    table.sort(out)
    return out
end

function api.reloadImages()
    for k in sources do source(k, cfg[k], false, true) end
end

local C = {bg = Color3.fromRGB(25, 25, 27), row = Color3.fromRGB(31, 31, 34),
    input = Color3.fromRGB(43, 43, 47), text = Color3.fromRGB(235, 235, 238),
    muted = Color3.fromRGB(150, 150, 158), accent = Color3.fromRGB(50, 164, 242)}
local draws = {}
local uiOrder = 0
local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in props do o[k] = v end
    if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then state.uiTexts[o] = {font = o.Font} end
    if o:IsA("ScrollingFrame") then state.uiScrolls[o] = {width = o.ScrollBarThickness} end
    o.Parent = parent
    return o
end

local function corner(o, radius)
    return make("UICorner", {CornerRadius = UDim.new(0, radius or 4)}, o)
end

local function label(parent, text, size)
    return make("TextLabel", {BackgroundTransparency = 1, Text = text, TextSize = size or 12,
        Font = Enum.Font.Gotham, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1)}, parent)
end

local function button(parent, text, fn, native)
    local o = make("TextButton", {BackgroundColor3 = C.input, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, Text = text, TextSize = 11, TextColor3 = C.text,
        AutoButtonColor = true, Size = UDim2.fromOffset(62, 24)}, parent)
    corner(o)
    connect(o.Activated, fn, native)
    local scale = make("UIScale", {Scale = 1}, o)
    local hover = false
    connect(o.MouseEnter, function()
        hover = true
        animate(scale, 0.2, {Scale = 1.025}, Enum.EasingStyle.Quart)
    end, native)
    connect(o.MouseLeave, function()
        hover = false
        animate(scale, 0.2, {Scale = 1}, Enum.EasingStyle.Quart)
    end, native)
    connect(o.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            animate(scale, 0.09, {Scale = 0.95}, Enum.EasingStyle.Quad)
        end
    end, native)
    connect(o.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            animate(scale, 0.22, {Scale = hover and 1.025 or 1}, Enum.EasingStyle.Back)
        end
    end, native)
    return o
end

local function box(parent, text)
    local o = make("TextBox", {BackgroundColor3 = C.input, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, Text = text or "", TextSize = 11, TextColor3 = C.text,
        PlaceholderColor3 = C.muted, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.fromOffset(100, 24)}, parent)
    corner(o)
    make("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, o)
    return o
end

screen = make("ScreenGui", {Name = "ACX_Customizer", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100000}, home)
local gate = make("BindableFunction", {Name = "Runtime"}, screen)
gate.OnInvoke = function(cmd, ...)
    if cmd == "api" then return api end
    if type(api[cmd]) == "function" then return api[cmd](...) end
end

panel = make("CanvasGroup", {Name = "Panel", BackgroundColor3 = C.bg, BorderSizePixel = 0,
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(366, 432), Active = true, Visible = false}, screen)
corner(panel, 6)
local panelScale = make("UIScale", {Scale = 1}, panel)
make("UIStroke", {Color = Color3.fromRGB(65, 65, 70), Thickness = 1}, panel)
local head = make("Frame", {Name = "Header", BackgroundTransparency = 1,
    Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 0), Active = true}, panel)
local title = label(head, "Customize", 14)
title.Font = Enum.Font.GothamMedium
title.Size = UDim2.new(1, -74, 1, 0)
local close = button(head, "X", api.close)
close.Size = UDim2.fromOffset(24, 22)
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, 0, 0.5, 0)
local preview = button(head, "Hide", api.close)
preview.Size = UDim2.fromOffset(36, 22)
preview.AnchorPoint = Vector2.new(1, 0.5)
preview.Position = UDim2.new(1, -28, 0.5, 0)
notice = label(panel, "", 10)
notice.Name = "Status"
notice.Position = UDim2.new(0, 10, 1, -26)
notice.Size = UDim2.new(1, -20, 0, 21)
notice.TextColor3 = C.muted

fitPanel = function()
    if not state.alive or not screen.Parent then return end
    local area = screen.AbsoluteSize
    if area.X < 1 or area.Y < 1 then return end
    panel.Size = UDim2.fromOffset(math.max(220, math.min(366, area.X - 16)), math.min(452, area.Y - 18))
    local p, size = panel.AbsolutePosition - screen.AbsolutePosition, panel.AbsoluteSize
    local x = math.clamp(p.X, 8, math.max(8, area.X - size.X - 8))
    local y = math.clamp(p.Y, 8, math.max(8, area.Y - size.Y - 8))
    if math.abs(p.X - x) > 0.5 or math.abs(p.Y - y) > 0.5 then
        panel.Position = UDim2.fromOffset(x + size.X, y + size.Y * 0.5)
    end
end

showPanel = function()
    if not state.alive then return end
    if panel.Visible and not state.panelClosing then return end
    cancelAnim(panel)
    cancelAnim(panelScale)
    if state.panelClosing and state.panelTo then panel.Position = state.panelTo end
    state.panelClosing = false
    panelScale.Scale = 1
    fitPanel()
    local target = panel.Position
    state.panelTo = target
    panel.Position = target + UDim2.fromOffset(0, 14)
    panel.GroupTransparency = 1
    panelScale.Scale = 0.96
    panel.Visible = true
    panel.Interactable = true
    if watchPerf then watchPerf() end
    animate(panel, 0.32, {Position = target, GroupTransparency = 0})
    animate(panelScale, 0.36, {Scale = 1}, Enum.EasingStyle.Back)
end

hidePanel = function()
    if not panel.Visible or state.panelClosing then return end
    state.panelClosing = true
    panel.Interactable = false
    if watchPerf then watchPerf() end
    local target = state.panelTo or panel.Position
    state.panelTo = target
    animate(panelScale, 0.17, {Scale = 0.97}, Enum.EasingStyle.Quad)
    animate(panel, 0.17, {Position = target + UDim2.fromOffset(0, 10), GroupTransparency = 1}, Enum.EasingStyle.Quad, function()
        if state.panelClosing then
            panel.Visible = false
            panel.Position = target
            panelScale.Scale = 1
            state.panelClosing = false
        end
    end)
end

local drag, sliding
stopDrag = function()
    if sliding then
        local old = sliding
        sliding = nil
        if old.scroll and old.scroll.Parent then old.scroll.ScrollingEnabled = old.scrollOn end
        if old.finish then old.finish() end
    end
    drag = nil
end

local function bindDrag(o, move, finish)
    connect(o.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        stopDrag()
        local scroll = o:FindFirstAncestorWhichIsA("ScrollingFrame")
        sliding = {input = input, move = move, finish = finish, scroll = scroll, scrollOn = scroll and scroll.ScrollingEnabled}
        if scroll then scroll.ScrollingEnabled = false end
        move(input.Position)
    end)
end

connect(head.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        if Input:GetFocusedTextBox() then return end
        cancelAnim(panel)
        cancelAnim(panelScale)
        panelScale.Scale = 1
        panel.GroupTransparency = 0
        drag = {input = input, start = input.Position, pos = panel.Position}
    end
end)
connect(Input.InputChanged, function(input)
    if sliding and (input == sliding.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
        sliding.move(input.Position)
    elseif drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local d, p = input.Position - drag.start, drag.pos
        panel.Position = UDim2.new(p.X.Scale, p.X.Offset + d.X, p.Y.Scale, p.Y.Offset + d.Y)
        fitPanel()
        state.panelTo = panel.Position
    end
end)
connect(Input.InputEnded, function(input)
    if sliding and (input == sliding.input or input.UserInputType == Enum.UserInputType.MouseButton1) then stopDrag() end
    if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then drag = nil end
end)
connect(screen:GetPropertyChangedSignal("AbsoluteSize"), fitPanel)

local tabHost = make("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 35),
    Size = UDim2.new(1, -20, 0, 27)}, panel)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, tabHost)
local pages, tabs, pageFx = {}, {}, {}
local active = "Icon"
local function selectTab(name)
    stopDrag()
    if name == active then return end
    active = name
    if watchPerf then watchPerf() end
    for key, group in pageFx do
        if key == name then
            cancelAnim(group)
            group.Visible = true
            group.Interactable = true
            group.Position = UDim2.fromOffset(18, 69)
            group.GroupTransparency = 1
            animate(group, 0.23, {Position = UDim2.fromOffset(10, 69), GroupTransparency = 0})
        elseif group.Visible then
            group.Interactable = false
            animate(group, 0.12, {GroupTransparency = 1}, Enum.EasingStyle.Quad, function()
                if active ~= key then group.Visible = false end
            end)
        end
    end
    for key, tab in tabs do
        local chosen = key == name
        tab.TextColor3 = chosen and C.text or C.muted
        tab.Line.Visible = chosen
        tab.Line.BackgroundColor3 = hex(cfg.accentColor) or C.accent
        if chosen then
            tab.Line.Size = UDim2.new(0, 0, 0, 2)
            animate(tab.Line, 0.24, {Size = UDim2.new(1, -12, 0, 2)})
        end
    end
end
for i, name in {"Icon", "Window", "Colors", "Client", "Profiles"} do
    local group = make("CanvasGroup", {Name = name .. "Page", BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 69), Size = UDim2.new(1, -20, 1, -98),
        Visible = i == 1, GroupTransparency = i == 1 and 0 or 1}, panel)
    pageFx[name] = group
    local page = make("ScrollingFrame", {Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = C.muted,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = true}, group)
    make("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    make("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 4)}, page)
    pages[name] = page
    local tab = button(tabHost, name, function() selectTab(name) end)
    tab.BackgroundTransparency = 1
    tab.Size = UDim2.new(0.2, 0, 1, 0)
    tab.LayoutOrder = i
    make("Frame", {Name = "Line", BackgroundColor3 = C.accent, BorderSizePixel = 0,
        Position = UDim2.new(0, 6, 1, -2), Size = UDim2.new(1, -12, 0, 2)}, tab)
    tabs[name] = tab
end

local function row(page, text, height)
    uiOrder += 1
    local r = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = uiOrder,
        Size = UDim2.new(1, 0, 0, height or 30)}, pages[page])
    local l = label(r, text, 11)
    l.Position = UDim2.fromOffset(2, 0)
    l.Size = UDim2.new(0.54, -4, 1, 0)
    return r, l
end

local function section(page, text)
    local r, l = row(page, text, 25)
    l.TextColor3 = C.muted
    l.Size = UDim2.new(1, 0, 1, 0)
    l.TextSize = 10
    make("Frame", {BackgroundColor3 = C.input, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1)}, r)
end

local function toggle(page, text, key)
    local r = row(page, text)
    local b = button(r, "", function() api.set(key, not cfg[key]) end)
    b.Name = key
    b.Size = UDim2.fromOffset(46, 20)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, -1, 0.5, 0)
    draws[#draws + 1] = function()
        b.Text = cfg[key] and "On" or "Off"
        b.BackgroundColor3 = cfg[key] and (hex(cfg.accentColor) or C.accent) or C.input
    end
end

local function rail(parent, name, y, change)
    local zone = make("TextButton", {Name = name, Text = "", BackgroundTransparency = 1,
        BorderSizePixel = 0, Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -8, 0, 20),
        AutoButtonColor = false}, parent)
    local bar = make("Frame", {BackgroundColor3 = Color3.fromRGB(60, 60, 65), BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0.5, -2), Size = UDim2.new(1, 0, 0, 4)}, zone)
    corner(bar, 2)
    local fill = make("Frame", {Name = "Fill", BackgroundColor3 = C.accent, BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0)}, bar)
    corner(fill, 2)
    local knob = make("Frame", {Name = "Knob", BackgroundColor3 = C.text, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(9, 9)}, bar)
    corner(knob, 5)
    bindDrag(zone, function(pos)
        if zone.AbsoluteSize.X > 0 then change(math.clamp((pos.X - zone.AbsolutePosition.X) / zone.AbsoluteSize.X, 0, 1)) end
    end)
    return function(t, color)
        t = math.clamp(t, 0, 1)
        fill.Size = UDim2.new(t, 0, 1, 0)
        knob.Position = UDim2.fromScale(t, 0.5)
        if color then fill.BackgroundColor3 = color end
    end, bar
end

local function number(page, text, key, step, pct, reverse)
    local r, l = row(page, text, 45)
    l.Size = UDim2.new(1, -114, 0, 23)
    local value = box(r)
    value.Name = key .. "Value"
    value.TextXAlignment = Enum.TextXAlignment.Center
    value.AnchorPoint = Vector2.new(1, 0)
    value.Position = UDim2.new(1, -42, 0, 1)
    value.Size = UDim2.fromOffset(63, 21)
    local reset = button(r, "Reset", function() api.set(key, defs[key]) end)
    reset.Size = UDim2.fromOffset(38, 21)
    reset.AnchorPoint = Vector2.new(1, 0)
    reset.Position = UDim2.new(1, 0, 0, 1)
    local min, max = limits[key][1], limits[key][2]
    if defs[key] < 0 then min = 0 end
    if key == "iconPixels" then min = 24 end
    local drawRail = rail(r, key .. "Slider", 24, function(t)
        if reverse then t = 1 - t end
        local v = min + (max - min) * t
        v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        api.set(key, v)
    end)
    local function draw()
        local v = cfg[key]
        local t = (math.clamp(v, min, max) - min) / (max - min)
        drawRail(reverse and 1 - t or t, hex(cfg.accentColor) or C.accent)
        if value:IsFocused() then return end
        if (defs[key] < 0 and v < 0) or (key == "iconPixels" and v == 0) then value.Text = "Default"
        else
            if reverse then v = 1 - v end
            if pct then v *= 100 end
            value.Text = string.format(v % 1 == 0 and "%d" or "%.1f", v) .. (pct and "%" or "")
        end
    end
    draws[#draws + 1] = draw
    connect(value.FocusLost, function()
        local raw = trim(value.Text):gsub("%%", "")
        local v = tonumber(raw)
        if raw == "" or raw:lower() == "default" or raw:lower() == "native" then v = defs[key]
        elseif v then if pct then v /= 100 end; if reverse then v = 1 - v end end
        if v then api.set(key, v) else status("Enter a number", true) end
        draw()
    end)
end

local function field(page, text, key, hint)
    local r, l = row(page, text, 53)
    l.Size = UDim2.new(1, -4, 0, 23)
    local value = box(r, cfg[key])
    value.Name = key
    value.PlaceholderText = hint or ""
    value.Position = UDim2.fromOffset(1, 25)
    value.Size = UDim2.new(1, -48, 0, 24)
    local function commit() api.set(key, value.Text) end
    local b = button(r, "Set", commit)
    b.Size = UDim2.fromOffset(42, 24)
    b.AnchorPoint = Vector2.new(1, 0)
    b.Position = UDim2.new(1, 0, 0, 25)
    connect(value.FocusLost, function(enter) if enter then commit() end end)
    draws[#draws + 1] = function() if not value:IsFocused() then value.Text = cfg[key] end end
end

local function cycle(page, text, key, values)
    local r = row(page, text)
    local b = button(r, "", function()
        local i = table.find(values, cfg[key]) or 0
        api.set(key, values[i % #values + 1])
    end)
    b.Size = UDim2.new(0.44, 0, 0, 21)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, 0, 0.5, 0)
    draws[#draws + 1] = function() b.Text = cfg[key] end
end

local function action(page, text, caption, fn)
    local r = row(page, text)
    local b = button(r, caption, fn)
    b.Size = UDim2.new(0.44, 0, 0, 21)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, 0, 0.5, 0)
    return b
end

local function imageMode(page, key)
    local r = row(page, "Image", 29)
    for i, name in {"Default", "Custom"} do
        local b = button(r, name, function() api.set(key, name) end)
        b.Name = key .. name
        b.AnchorPoint = Vector2.new(1, 0.5)
        b.Position = UDim2.new(1, i == 1 and -75 or 0, 0.5, 0)
        b.Size = UDim2.fromOffset(71, 22)
        draws[#draws + 1] = function()
            b.BackgroundColor3 = cfg[key] == name and (hex(cfg.accentColor) or C.accent) or C.input
        end
    end
end

local function colorRow(page, text, key)
    local r = row(page, text)
    local b = button(r, "", function() openColor(key, text) end)
    b.Name = key .. "Picker"
    b.Size = UDim2.new(0.44, 0, 0, 21)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, 0, 0.5, 0)
    local chip = make("Frame", {Name = "Swatch", BackgroundColor3 = C.accent, BorderSizePixel = 0,
        Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(13, 13)}, b)
    corner(chip, 3)
    local value = label(b, "", 10)
    value.Position = UDim2.fromOffset(22, 0)
    value.Size = UDim2.new(1, -25, 1, 0)
    draws[#draws + 1] = function()
        value.Text = cfg[key] == "" and "Default" or cfg[key]
        chip.BackgroundColor3 = hex(cfg[key]) or C.accent
    end
end

imageMode("Icon", "iconMode")
field("Icon", "Image ID, URL or file", "customIconSource", "Saved custom image")
number("Icon", "Size", "iconPixels", 1)
number("Icon", "Corners", "iconRadius", 1)
cycle("Icon", "Image fit", "iconFit", {"Fit", "Crop", "Stretch"})
number("Icon", "Padding", "iconPad", 0.01, true)
number("Icon", "Image rotation", "iconRotate", 1)
number("Icon", "Opacity", "iconTransparency", 0.01, true, true)
colorRow("Icon", "Image color", "iconTint")
colorRow("Icon", "Button color", "iconColor")
section("Icon", "Border")
toggle("Icon", "Border", "iconBorder")
colorRow("Icon", "Color", "iconBorderColor")
number("Icon", "Width", "iconBorderWidth", 0.1)
toggle("Icon", "Rainbow", "rgbIcon")
number("Icon", "Speed", "rgbSpeed", 0.01)
section("Icon", "Position")
toggle("Icon", "Show icon", "iconVisible")
toggle("Icon", "Save position", "saveIconPosition")
action("Icon", "Position", "Center", function()
    if state.refs.icon then set(state.refs.icon, "Position", UDim2.fromScale(0.5, 0.25)) end
end)

section("Window", "Interface")
toggle("Window", "Animations", "animations")
number("Window", "Animation speed", "animSpeed", 0.05, true)
cycle("Window", "Menu font", "menuFont", {"Default", "Gotham", "BuilderSans", "SourceSans", "Roboto", "Code"})
number("Window", "Scrollbar width", "scrollWidth", 1)
toggle("Window", '"Script executed!" toast', "execNotify")
section("Window", "Background")
imageMode("Window", "windowMode")
field("Window", "Background ID, URL or file", "backgroundSource", "Saved custom background")
number("Window", "Image opacity", "backgroundTransparency", 0.01, true, true)
cycle("Window", "Image fit", "backgroundFit", {"Crop", "Fit", "Stretch", "Tile"})
number("Window", "Tile size", "tileSize", 1)
colorRow("Window", "Image color", "backgroundTint")
section("Window", "Window")
number("Window", "Panel transparency", "panelFade", 0.01, true)
number("Window", "Opacity", "windowTransparency", 0.01, true, true)
number("Window", "Size", "uiScale", 0.01, true)
number("Window", "Corners", "cornerRadius", 1)
toggle("Window", "Border", "windowBorder")
colorRow("Window", "Border color", "borderColor")
number("Window", "Border width", "borderWidth", 0.1)
field("Window", "Title", "customTitle", isV5 and "Arceus X v5" or "Arceus X")
action("Window", "Position", "Center", function()
    if state.refs.main then set(state.refs.main, "Position", UDim2.fromScale(0.5, 0.5)); apply() end
end)

colorRow("Colors", "Accent", "accentColor")
colorRow("Colors", "Window", "windowColor")
colorRow("Colors", "Text", "textColor")
colorRow("Colors", "Background image", "backgroundTint")
colorRow("Colors", "Icon image", "iconTint")
colorRow("Colors", "Icon button", "iconColor")
colorRow("Colors", "Icon border", "iconBorderColor")
colorRow("Colors", "Window border", "borderColor")

section("Client", "Frame rate")
toggle("Client", "Custom FPS cap", "fpsOn")
number("Client", "FPS cap (20-999)", "fpsCap", 1)
local statRow, statTitle = row("Client", "Live FPS")
statTitle.Size = UDim2.new(0.3, 0, 1, 0)
local statText = label(statRow, "--", 11)
statText.Name = "FpsStats"
statText.TextColor3 = C.muted
statText.TextXAlignment = Enum.TextXAlignment.Right
statText.Position = UDim2.fromScale(0.3, 0)
statText.Size = UDim2.fromScale(0.7, 1)
local function drawPerf(fps)
    local cap = readFps()
    local free = cap == 0 or (isV5 and cap == 1000)
    local ctl = state.fpsCtl or (type(shared) == "table" and rawget(shared, "__lt_arceus_fps"))
    local owner = isV5 and ctl and ctl.owner() == "NA" and " (NA)" or ""
    statText.Text = (fps and tostring(math.floor(fps + 0.5)) or "--") .. " FPS  /  Cap " .. (free and "Unlimited" or cap and tostring(cap) or "--") .. owner
end
watchPerf = function()
    local on = state.alive and state.focused and panel.Visible and not state.panelClosing and active == "Client"
    if not on then
        if state.perfConn then state.perfConn:Disconnect(); state.perfConn = nil end
        return
    end
    if state.perfConn then return end
    local elapsed, frames = 0, 0
    drawPerf()
    state.perfConn = Run.RenderStepped:Connect(function(dt)
        elapsed += dt
        frames += 1
        if elapsed >= 0.35 then
            drawPerf(frames / elapsed)
            elapsed, frames = 0, 0
        end
    end)
end
section("Client", "Background")
toggle("Client", "Lower FPS when unfocused", "idleOn")
number("Client", "Background cap", "idleFps", 1)
local help, helpText = row("Client", "Applies while Roblox reports it is unfocused. Your foreground cap returns when you come back.", 43)
helpText.Size = UDim2.new(1, -4, 1, 0)
helpText.TextColor3 = C.muted
helpText.TextSize = 10
action("Client", "Original FPS settings", "Restore", function()
    api.set("fpsOn", false)
    api.set("idleOn", false)
end)
if not fpsSet or state.fpsBase == nil then
    local r, l = row("Client", "FPS control is unavailable in this executor.", 34)
    l.Size = UDim2.new(1, -4, 1, 0)
    l.TextColor3 = C.muted
end
connect(Input.WindowFocusReleased, function()
    state.focused = false
    local ok, err = applyFps()
    if not ok then status(err, true) end
    watchPerf()
end)
connect(Input.WindowFocused, function()
    state.focused = true
    local ok, err = applyFps()
    if not ok then status(err, true) end
    watchPerf()
end)

local pr, pl = row("Profiles", "Name", 53)
pl.Size = UDim2.new(1, -4, 0, 23)
local nameBox = box(pr, "Default")
nameBox.Name = "PresetName"
nameBox.Position = UDim2.fromOffset(1, 25)
nameBox.Size = UDim2.new(1, -1, 0, 24)
action("Profiles", "Saved profiles", "Browse", function()
    local list = api.listPresets()
    if #list == 0 then status("No saved profiles"); return end
    local i = table.find(list, nameBox.Text) or 0
    nameBox.Text = list[i % #list + 1]
end)
action("Profiles", "Save current settings", "Save", function() api.savePreset(nameBox.Text) end)
action("Profiles", "Load settings", "Load", function() api.loadPreset(nameBox.Text) end)
action("Profiles", "Delete profile", "Delete", function() api.deletePreset(nameBox.Text) end)
section("Profiles", "Other")
action("Profiles", "Refresh images", "Reload", api.reloadImages)
action("Profiles", "Find Arceus UI", "Reconnect", function() api.refresh() end)
action("Profiles", "Copy settings", "Copy", function()
    if type(setclipboard) == "function" then setclipboard(Http:JSONEncode(cfg)); status("Copied") end
end)
action("Profiles", "Default settings", "Reset all", api.reset)
action("Profiles", "Remove customization", "Unload", function() task.defer(api.unload) end)

local picker = {h = 0, s = 1, v = 1, key = nil, token = 0, pending = false}
local pop = make("CanvasGroup", {Name = "ColorPicker", BackgroundColor3 = C.bg, BorderSizePixel = 0,
    Size = UDim2.fromOffset(300, 414), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = 20, Active = true}, screen)
corner(pop, 6)
local popScale = make("UIScale", {Scale = 1}, pop)
make("UIStroke", {Color = Color3.fromRGB(82, 82, 88), Thickness = 1}, pop)
local pickName = label(pop, "Color", 13)
pickName.Font = Enum.Font.GothamMedium
pickName.Position = UDim2.fromOffset(10, 0)
pickName.Size = UDim2.new(1, -42, 0, 30)
local body = make("ScrollingFrame", {Name = "Controls", BackgroundTransparency = 1, BorderSizePixel = 0,
    Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 1, -70), ScrollBarThickness = 2,
    CanvasSize = UDim2.fromOffset(0, 334), ScrollingDirection = Enum.ScrollingDirection.Y}, pop)
local wheel = make("Frame", {Name = "Wheel", BackgroundTransparency = 1, BorderSizePixel = 0,
    Position = UDim2.fromOffset(2, 1), Size = UDim2.fromOffset(136, 136)}, body)
for i = 0, 127 do
    local y = (i + 0.5) / 64 - 1
    local edge = math.sqrt(math.max(0, 1 - y * y))
    local points = {}
    for j = 0, 14 do
        local t = j / 14
        local x = (t * 2 - 1) * edge
        local h = (math.atan2(-y, x) / (math.pi * 2)) % 1
        points[#points + 1] = ColorSequenceKeypoint.new(t, Color3.fromHSV(h, math.min(1, math.sqrt(x * x + y * y)), 1))
    end
    local line = make("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        Position = UDim2.fromScale((1 - edge) * 0.5, i / 128), Size = UDim2.fromScale(edge, 1 / 128)}, wheel)
    make("UIGradient", {Color = ColorSequence.new(points)}, line)
end
local shade = make("Frame", {BackgroundColor3 = Color3.new(), BackgroundTransparency = 1,
    BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2}, wheel)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, shade)
local cursor = make("Frame", {Name = "Cursor", BackgroundTransparency = 1, BorderSizePixel = 0,
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(9, 9), ZIndex = 3}, wheel)
make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, cursor)
make("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2}, cursor)
local hit = make("TextButton", {Name = "WheelInput", Text = "", BackgroundTransparency = 1,
    BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4}, wheel)
local swatch = make("Frame", {Name = "Preview", BackgroundColor3 = C.accent, BorderSizePixel = 0,
    Position = UDim2.fromOffset(154, 4), Size = UDim2.fromOffset(110, 40)}, body)
corner(swatch, 4)
local hexBox = box(body)
hexBox.Name = "Hex"
hexBox.Position = UDim2.fromOffset(154, 52)
hexBox.Size = UDim2.fromOffset(110, 25)
local changeColor, drawColor, endColor
local defaults = button(body, "Default", function()
    local key = picker.key
    endColor()
    if key then api.set(key, defs[key]) end
end)
defaults.Position = UDim2.fromOffset(154, 85)
defaults.Size = UDim2.fromOffset(110, 24)
local valLabel = label(body, "RGB / HSV", 10)
valLabel.TextColor3 = C.muted
valLabel.Position = UDim2.fromOffset(154, 114)
valLabel.Size = UDim2.fromOffset(110, 20)

local channels = {}
for i, name in {"H", "S", "V", "R", "G", "B"} do
    local y = 143 + (i - 1) * 31
    local r = make("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, -5, 0, 30),
        Position = UDim2.fromOffset(0, y)}, body)
    local l = label(r, name, 10)
    l.Size = UDim2.fromOffset(15, 15)
    local val = box(r)
    val.Name = name .. "Value"
    val.Position = UDim2.new(1, -49, 0, 0)
    val.Size = UDim2.fromOffset(45, 18)
    val.TextXAlignment = Enum.TextXAlignment.Center
    local drawRail, colorBar = rail(r, name .. "Slider", 9, function(t)
        if name == "H" then picker.h = t == 1 and 0.999999 or t
        elseif name == "S" then picker.s = t
        elseif name == "V" then picker.v = t
        else
            local c = Color3.fromHSV(picker.h, picker.s, picker.v)
            local rgb2 = {R = c.R, G = c.G, B = c.B}
            rgb2[name] = t
            picker.h, picker.s, picker.v = Color3.new(rgb2.R, rgb2.G, rgb2.B):ToHSV()
        end
        changeColor()
    end)
    colorBar.BackgroundColor3 = Color3.new(1, 1, 1)
    colorBar.Fill.Visible = false
    local grad = make("UIGradient", {}, colorBar)
    r[name .. "Slider"].Position = UDim2.fromOffset(20, 10)
    r[name .. "Slider"].Size = UDim2.new(1, -78, 0, 20)
    connect(val.FocusLost, function()
        local n = tonumber(val.Text)
        if not n or n ~= n or math.abs(n) == math.huge then drawColor(); return end
        local max = name == "H" and 360 or ((name == "S" or name == "V") and 100 or 255)
        local t = math.clamp(n / max, 0, 1)
        if name == "H" then picker.h = t % 1
        elseif name == "S" then picker.s = t
        elseif name == "V" then picker.v = t
        else
            local c = Color3.fromHSV(picker.h, picker.s, picker.v)
            local rgb2 = {R = c.R, G = c.G, B = c.B}
            rgb2[name] = t
            picker.h, picker.s, picker.v = Color3.new(rgb2.R, rgb2.G, rgb2.B):ToHSV()
        end
        changeColor()
    end)
    channels[name] = {draw = drawRail, val = val, grad = grad}
end

local function flushColor()
    if picker.key and state.alive then api.set(picker.key, "#" .. Color3.fromHSV(picker.h, picker.s, picker.v):ToHex():upper()) end
end
drawColor = function()
    local c = Color3.fromHSV(picker.h, picker.s, picker.v)
    swatch.BackgroundColor3 = c
    shade.BackgroundTransparency = picker.v
    local angle = picker.h * (math.pi * 2)
    cursor.Position = UDim2.fromScale(0.5 + math.cos(angle) * picker.s * 0.5, 0.5 - math.sin(angle) * picker.s * 0.5)
    if not hexBox:IsFocused() then hexBox.Text = "#" .. c:ToHex():upper() end
    local values = {H = picker.h, S = picker.s, V = picker.v, R = c.R, G = c.G, B = c.B}
    for name, ch in channels do
        ch.draw(values[name], name == "R" and Color3.fromRGB(235, 85, 85)
            or name == "G" and Color3.fromRGB(85, 210, 110) or name == "B" and Color3.fromRGB(85, 145, 235) or C.accent)
        if name == "H" then
            local points = {}
            for i = 0, 6 do points[#points + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
            ch.grad.Color = ColorSequence.new(points)
        elseif name == "S" then ch.grad.Color = ColorSequence.new(Color3.fromHSV(picker.h, 0, picker.v), Color3.fromHSV(picker.h, 1, picker.v))
        elseif name == "V" then ch.grad.Color = ColorSequence.new(Color3.new(), Color3.fromHSV(picker.h, picker.s, 1))
        else
            local a, b = {R = c.R, G = c.G, B = c.B}, {R = c.R, G = c.G, B = c.B}
            a[name], b[name] = 0, 1
            ch.grad.Color = ColorSequence.new(Color3.new(a.R, a.G, a.B), Color3.new(b.R, b.G, b.B))
        end
        if not ch.val:IsFocused() then
            local max = name == "H" and 360 or ((name == "S" or name == "V") and 100 or 255)
            ch.val.Text = tostring(math.floor(values[name] * max + 0.5))
        end
    end
end
changeColor = function()
    drawColor()
    if picker.pending then return end
    picker.pending = true
    local token = picker.token
    task.delay(1 / 30, function()
        if token ~= picker.token then return end
        picker.pending = false
        if state.alive then flushColor() end
    end)
end
endColor = function()
    stopDrag()
    if picker.pending then flushColor() end
    picker.token += 1
    picker.pending = false
    picker.key = nil
    if not pop.Visible then return end
    pop.Interactable = false
    animate(popScale, 0.16, {Scale = 0.96}, Enum.EasingStyle.Quad)
    animate(pop, 0.16, {GroupTransparency = 1}, Enum.EasingStyle.Quad, function()
        if not picker.key then pop.Visible = false end
    end)
end
closeColor = endColor
bindDrag(hit, function(pos)
    local d = Vector2.new(pos.X - hit.AbsolutePosition.X, pos.Y - hit.AbsolutePosition.Y) - hit.AbsoluteSize * 0.5
    picker.h = (math.atan2(-d.Y, d.X) / (math.pi * 2)) % 1
    picker.s = math.clamp(d.Magnitude / (hit.AbsoluteSize.X * 0.5), 0, 1)
    changeColor()
end, flushColor)
connect(hexBox.FocusLost, function()
    local c = hex(hexBox.Text)
    if c then picker.h, picker.s, picker.v = c:ToHSV(); changeColor()
    else drawColor() end
end)
local done = button(pop, "Done", function() flushColor(); endColor() end)
done.Name = "Done"
done.Size = UDim2.fromOffset(75, 24)
done.AnchorPoint = Vector2.new(1, 1)
done.Position = UDim2.new(1, -10, 1, -8)
local cancel = button(pop, "Cancel", function()
    local key, before = picker.key, picker.before
    endColor()
    if key then api.set(key, before) end
end)
cancel.Size = UDim2.fromOffset(75, 24)
cancel.AnchorPoint = Vector2.new(1, 1)
cancel.Position = UDim2.new(1, -91, 1, -8)
local pickClose = button(pop, "X", function() flushColor(); endColor() end)
pickClose.Size = UDim2.fromOffset(22, 21)
pickClose.AnchorPoint = Vector2.new(1, 0)
pickClose.Position = UDim2.new(1, -8, 0, 5)
openColor = function(key, text)
    endColor()
    picker.key, picker.before = key, cfg[key]
    local color = hex(cfg[key])
    if not color then
        if key == "windowColor" and state.refs.main then color = state.refs.main.BackgroundColor3
        elseif key == "iconColor" and state.refs.icon then color = state.refs.icon.BackgroundColor3
        elseif key == "textColor" then color = C.text
        else color = C.accent end
    end
    picker.h, picker.s, picker.v = color:ToHSV()
    pickName.Text = text or "Color"
    local area = screen.AbsoluteSize
    pop.Size = UDim2.fromOffset(math.min(300, area.X - 16), math.min(414, area.Y - 16))
    cancelAnim(pop)
    cancelAnim(popScale)
    pop.Position = UDim2.new(0.5, 0, 0.5, 10)
    pop.GroupTransparency = 1
    popScale.Scale = 0.95
    pop.Visible = true
    pop.Interactable = true
    drawColor()
    animate(pop, 0.26, {Position = UDim2.fromScale(0.5, 0.5), GroupTransparency = 0})
    animate(popScale, 0.32, {Scale = 1}, Enum.EasingStyle.Back)
end
function api.color(key)
    if not colors[key] then return false, "Unknown color" end
    local names = {accentColor = "Accent", windowColor = "Window", textColor = "Text",
        backgroundTint = "Background image", iconTint = "Icon image", iconBorderColor = "Icon border",
        iconColor = "Icon button", borderColor = "Window border"}
    openColor(key, names[key])
    return true
end

redraw = function()
    for _, draw in draws do draw() end
    applyUi()
    for key, tab in tabs do
        tab.Line.BackgroundColor3 = hex(cfg.accentColor) or C.accent
        tab.Line.Visible = key == active
        tab.TextColor3 = key == active and C.text or C.muted
    end
end

local pending = false
local function queueApply()
    if pending or state.busy or not state.alive then return end
    pending = true
    task.defer(function()
        pending = false
        if state.alive then apply() end
    end)
end

local function owned(o)
    while o and o ~= state.refs.gui do
        if o:GetAttribute("ACX_Owned") then return true end
        o = o.Parent
    end
    return false
end

local function watchNotice(o)
    local r = state.refs
    if not o:IsA("TextLabel") and not o:IsA("TextButton") then return end
    local root = o.Parent
    if not root or root.Parent ~= r.gui or not root:IsA("GuiObject")
        or root == r.main or root == r.icon or owned(o) then return end
    local item = state.notices[root]
    if not item then
        item = {root = root, labels = {}, conns = {}, hidden = false, wanted = false}
        state.notices[root] = item
        item.close = function()
            if item.closed then return end
            item.closed = true
            state.notices[root] = nil
            disconnect(item.conns)
            for _, conns in item.labels do disconnect(conns) end
            table.clear(item.labels)
        end
        item.check = function()
            if not state.alive or item.closed or root.Parent ~= state.refs.gui then return end
            local match = false
            for label in item.labels do
                if label.Parent == root then
                    local text = trim(label.Text:gsub("<[^>]->", "")):lower()
                    if text == "script executed!" or text == "script executed" or text == "script executed." then match = true; break end
                end
            end
            if not cfg.execNotify and match then
                if root.Visible then
                    item.wanted, item.hidden = true, true
                    if root.Visible then root.Visible = false end
                end
            elseif not match and item.hidden and item.wanted then
                item.hidden = false
                if not root.Visible then root.Visible = true end
            elseif cfg.execNotify then item.hidden = false end
        end
        item.conns[1] = root:GetPropertyChangedSignal("Visible"):Connect(item.check)
        item.conns[2] = root.Destroying:Connect(item.close)
    end
    if not item.labels[o] then
        local conns = {}
        item.labels[o] = conns
        conns[1] = o:GetPropertyChangedSignal("Text"):Connect(item.check)
        conns[2] = o.Destroying:Connect(function()
            item.labels[o] = nil
            disconnect(conns)
            if not next(item.labels) then item.close() end
        end)
    end
    item.check()
end

local function bindWheel(r)
    local wrapper = own(make("Frame", {Name = "ACX_WheelEntry", BackgroundTransparency = 1,
        BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(32, 32),
        Visible = false, ZIndex = r.icon.ZIndex + 1}, r.gui))
    wrapper:SetAttribute("ACX_Owned", true)
    local b = button(wrapper, utf8.char(0x2699), api.toggle, true)
    r.wheelButton = b
    b.Name = "ACX_WheelCustomize"
    b.Size = UDim2.fromScale(1, 1)
    b.AnchorPoint = Vector2.new(0.5, 0.5)
    b.Position = UDim2.fromScale(0.5, 0.5)
    b.BackgroundColor3 = hex(cfg.accentColor) or C.accent
    b.TextSize = 24
    b.Font = Enum.Font.SourceSansBold
    local caption = label(b, "Customize", 9)
    caption.TextXAlignment = Enum.TextXAlignment.Center
    caption.AnchorPoint = Vector2.new(0.5, 0)
    caption.Position = UDim2.new(0.5, 0, 1, 2)
    caption.Size = UDim2.fromOffset(64, 15)
    caption.TextTransparency = 1
    local records = {}
    r.wheelConns = records
    local queued, alive, offset = false, true, nil
    local update, queue
    update = function()
        queued = false
        if not alive or not state.alive or state.refs ~= r or not wrapper.Parent then return end
        local rects, sum, template = {}, Vector2.zero, nil
        for v in records do
            if v.Parent == r.icon and v.Visible and v.AbsoluteSize.X > 1 then
                local p, s = v.AbsolutePosition, v.AbsoluteSize
                rects[#rects + 1] = {x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y, center = p + s * 0.5}
                sum += p + s * 0.5
                template = template or v
            end
        end
        local open = #rects > 0 and r.icon.Visible and r.gui.Enabled
        if not open then
            if r.wheelOpen then
                r.wheelOpen = false
                b.Interactable = false
                animate(caption, 0.15, {TextTransparency = 1}, Enum.EasingStyle.Quad)
                animate(b, 0.16, {BackgroundTransparency = 1, TextTransparency = 1}, Enum.EasingStyle.Quad, function()
                    if not r.wheelOpen then wrapper.Visible = false end
                end)
            end
            offset = nil
            return
        end
        local center = sum / #rects
        local bw, bh = template.AbsoluteSize.X, template.AbsoluteSize.Y
        local corner = template:FindFirstChildWhichIsA("UICorner")
        if corner then b.UICorner.CornerRadius = corner.CornerRadius end
        local radius = 0
        for _, rect in rects do radius += (rect.center - center).Magnitude end
        radius = math.max(radius / #rects, math.max(bw, bh) * 0.95)
        local ip, size = r.icon.AbsolutePosition, r.icon.AbsoluteSize
        rects[#rects + 1] = {x0 = ip.X, y0 = ip.Y, x1 = ip.X + size.X, y1 = ip.Y + size.Y}
        local start, area = r.gui.AbsolutePosition, r.gui.AbsoluteSize
        if area.X < 40 or area.Y < 40 then return end
        local captionWidth = math.min(64, math.max(36, caption.TextBounds.X))
        local width = math.max(bw, captionWidth)
        local minX, maxX = start.X + width * 0.5 + 6, start.X + area.X - width * 0.5 - 6
        local minY, maxY = start.Y + bh * 0.5 + 6, start.Y + area.Y - bh * 0.5 - 23
        maxX, maxY = math.max(minX, maxX), math.max(minY, maxY)
        local previous = center + (offset or Vector2.new(0, -radius * 1.6))
        local best, cost
        local function consider(point)
            local x, y = math.clamp(point.X, minX, maxX), math.clamp(point.Y, minY, maxY)
            local x0, x1, y0, y1 = x - bw * 0.5 - 4, x + bw * 0.5 + 4, y - bh * 0.5 - 4, y + bh * 0.5 + 4
            local overlap = 0
            for _, rect in rects do
                local dx = math.max(0, math.min(x1, rect.x1 + 4) - math.max(x0, rect.x0 - 4))
                local dy = math.max(0, math.min(y1, rect.y1 + 4) - math.max(y0, rect.y0 - 4))
                local tx = math.max(0, math.min(x + captionWidth * 0.5 + 3, rect.x1 + 4) - math.max(x - captionWidth * 0.5 - 3, rect.x0 - 4))
                local ty = math.max(0, math.min(y + bh * 0.5 + 19, rect.y1 + 4) - math.max(y + bh * 0.5, rect.y0 - 4))
                overlap += dx * dy + tx * ty
            end
            local point2 = Vector2.new(x, y)
            local dist, movement = (point2 - center).Magnitude, (point2 - previous).Magnitude
            local score = dist * dist + movement * movement * 0.08
            if overlap > 0 then score += 1e12 + overlap * 1e6 end
            if not cost or score < cost then best, cost = point2, score end
        end
        consider(previous)
        for _, scale in {0.9, 1.25, 1.6, 2.1} do
            for i = 0, 23 do
                local angle = i * (math.pi / 12)
                consider(center + Vector2.new(math.cos(angle), math.sin(angle)) * (radius * scale))
            end
        end
        offset = best - center
        local pos = UDim2.fromScale((best.X - start.X) / area.X, (best.Y - start.Y) / area.Y)
        local targetSize = UDim2.fromScale(bw / area.X, bh / area.Y)
        if wrapper.Position ~= pos then wrapper.Position = pos end
        if wrapper.Size ~= targetSize then wrapper.Size = targetSize end
        if wrapper.ZIndex ~= r.icon.ZIndex + 1 then wrapper.ZIndex = r.icon.ZIndex + 1 end
        if not r.wheelOpen then
            r.wheelOpen = true
            b.Interactable = true
            wrapper.Visible = true
            b.BackgroundTransparency, b.TextTransparency = 1, 1
            animate(b, 0.18, {BackgroundTransparency = 0.12, TextTransparency = 0})
            animate(caption, 0.18, {TextTransparency = 0})
        end
    end
    queue = function()
        if queued or not alive then return end
        queued = true
        task.defer(update)
    end
    local function unwatch(v)
        local conns = records[v]
        if not conns then return end
        records[v] = nil
        disconnect(conns)
        queue()
    end
    local function watch(v)
        if records[v] or not v:IsA((r.v5 or r.neo) and "ImageButton" or "TextButton") then return end
        local image = v:FindFirstChildWhichIsA("ImageLabel")
        if not image or (not r.v5 and not r.neo and image.Image == r.art.Image) then return end
        records[v] = {
            v:GetPropertyChangedSignal("Position"):Connect(queue),
            v:GetPropertyChangedSignal("Visible"):Connect(queue),
            v:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue),
        }
        queue()
    end
    r.releaseWheel = function()
        alive = false
        for _, conns in records do disconnect(conns) end
        table.clear(records)
    end
    connect(r.icon.ChildAdded, watch, true)
    connect(r.icon.ChildRemoved, unwatch, true)
    connect(r.icon.DescendantAdded, function(v)
        if v:IsA("ImageLabel") and v.Parent and v.Parent.Parent == r.icon then watch(v.Parent) end
    end, true)
    connect(r.icon:GetPropertyChangedSignal("Position"), queue, true)
    connect(r.icon:GetPropertyChangedSignal("AbsoluteSize"), queue, true)
    connect(r.icon:GetPropertyChangedSignal("Visible"), queue, true)
    connect(r.gui:GetPropertyChangedSignal("AbsoluteSize"), queue, true)
    connect(r.gui:GetPropertyChangedSignal("Enabled"), queue, true)
    for _, v in r.icon:GetChildren() do watch(v) end
    update()
end

local function migrate(r)
    if not loaded or loaded.schema == 1 then return end
    local px = r.icon.AbsoluteSize.X
    if r.v5 and px < 1 and (type(loaded.iconSize) == "number" or loaded.iconShape == "Circle") then return end
    if type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" then
        pcall(function()
            if not isfile(dir .. "/Settings.legacy.json") then writefile(dir .. "/Settings.legacy.json", readfile(path)) end
        end)
    end
    if type(loaded.iconSize) == "number" then
        cfg.iconPixels = math.clamp(math.floor(px * loaded.iconSize + 0.5), 24, 180)
    end
    if loaded.iconShape == "Rounded" then cfg.iconRadius = 6
    elseif loaded.iconShape == "Square" then cfg.iconRadius = 0
    elseif loaded.iconShape == "Circle" then cfg.iconRadius = (cfg.iconPixels > 0 and cfg.iconPixels or px) * 0.5 end
    loaded = nil
    laterSave()
end

local function bindArt(r)
    r.nativeArt = r.art
    r.artFade = own(make("UIGradient", {Name = "ACX_ArtFade", Enabled = false, Transparency = NumberSequence.new(1)}, r.nativeArt))
    r.art = own(make("ImageLabel", {Name = "ACX_IconImage", BackgroundTransparency = 1,
        ZIndex = r.nativeArt.ZIndex, Visible = false}, r.icon))
    r.art:SetAttribute("ACX_Owned", true)
end

local function bindV5(r)
    r.icoScale = own(make("UIScale", {Name = "ACX_IconScale", Scale = 1}, r.icon))
    r.icoFade = own(make("UIGradient", {Name = "ACX_IconFade", Enabled = false}, r.icon))
    r.icoShape = own(make("Frame", {Name = "ACX_IconShape", BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1), ZIndex = 0, BorderSizePixel = 0, Visible = false}, r.icon))
    r.icoShape:SetAttribute("ACX_Owned", true)
    bindArt(r)

    r.title = own(make("TextLabel", {Name = "ACX_Title", BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1), Text = "", Font = Enum.Font.GothamMedium, TextScaled = true,
        Visible = false}, r.titleArt))
    r.title:SetAttribute("ACX_Owned", true)
    make("UITextSizeConstraint", {MaxTextSize = 22}, r.title)

    local function opener(parent, name, x, y, height)
        local open = own(button(parent, "Customize", api.toggle, true))
        open.Name = name
        open:SetAttribute("ACX_Owned", true)
        open.Font = Enum.Font.GothamMedium
        open.TextScaled = true
        open.AnchorPoint = Vector2.new(0.5, 0.5)
        open.Position = UDim2.fromScale(x, y)
        open.Size = UDim2.fromScale(0.14, height)
        open.ZIndex = 501
        make("UITextSizeConstraint", {MaxTextSize = 13}, open)
        return open
    end

    r.openButton = opener(r.main, "ACX_Open", 0.79, 0.065, 0.065)
    if r.settings then r.settingsButton = opener(r.settings, "ACX_SettingsEntry", 0.5, 0.5, 0.62) end
    set(screen, "DisplayOrder", math.max(screen.DisplayOrder, math.min(2147483647, r.gui.DisplayOrder + 1)))
end

local function bindNeo(r)
    local brand = r.title.Parent
    local header = brand.Parent
    local controls, info
    for _, group in header:GetChildren() do
        if group:IsA("GuiObject") and group ~= brand then
            local buttons = 0
            for _, c in group:GetChildren() do if c:IsA("ImageButton") then buttons += 1 end end
            if buttons >= 3 then controls = group else info = group end
        end
    end
    if controls and info then
        local layout = header:FindFirstChildWhichIsA("UIListLayout")
        if layout then set(layout, "SortOrder", Enum.SortOrder.LayoutOrder) end
        set(brand, "LayoutOrder", 0)
        set(info, "LayoutOrder", 1)
        set(controls, "LayoutOrder", 3)
        set(brand, "Size", UDim2.fromScale(0.3, 1))
        set(info, "Size", UDim2.fromScale(0.325, 1))
        local slot = own(make("Frame", {Name = "ACX_HeaderSlot", BackgroundTransparency = 1,
            Size = UDim2.fromScale(0.145, 1), LayoutOrder = 2}, header))
        slot:SetAttribute("ACX_Owned", true)
        local open = button(slot, "Customize", api.toggle, true)
        r.openButton = open
        open.Name = "ACX_Open"
        open.Font = Enum.Font.GothamMedium
        open.TextSize = 10
        open.BackgroundColor3 = hex(cfg.accentColor) or C.accent
        open.AnchorPoint = Vector2.new(0.5, 0.5)
        open.Position = UDim2.fromScale(0.5, 0.5)
        open.Size = UDim2.fromScale(0.94, 0.8)
    end
    local entry = own(make("Frame", {Name = "ACX_SettingsEntry", BackgroundColor3 = C.row,
        BorderSizePixel = 0, Size = UDim2.new(0.986, 0, 0, 36), LayoutOrder = -100}, nil))
    entry:SetAttribute("ACX_Owned", true)
    corner(entry)
    local l = label(entry, "Customize", 12)
    l.Position = UDim2.fromOffset(9, 0)
    l.Size = UDim2.new(1, -94, 1, 0)
    local open = make("TextButton", {Name = "Open", BackgroundColor3 = C.accent, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, Text = "Open", TextSize = 11, TextColor3 = C.text,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(64, 24)}, entry)
    corner(open)
    connect(open.Activated, api.open, true)
    entry.Parent = r.scroll
    set(r.scroll, "AutomaticCanvasSize", Enum.AutomaticSize.Y)
    set(r.scroll, "CanvasSize", UDim2.new())
end

local function bindNewNeo(r)
    r.icoScale = r.icon:FindFirstChildOfClass("UIScale")
        or own(make("UIScale", {Name = "ACX_IconScale", Scale = 1}, r.icon))
    bindArt(r)

    local open = own(button(r.title.Parent, "Customize", api.toggle, true))
    open.Name = "ACX_Open"
    open:SetAttribute("ACX_Owned", true)
    open.AnchorPoint = Vector2.new(0.5, 0.5)
    open.Position = UDim2.fromScale(0.325, r.title.Position.Y.Scale)
    open.Size = UDim2.fromScale(0.155, 0.07)
    open.ZIndex = r.title.ZIndex + 1
    open.TextScaled = true
    make("UITextSizeConstraint", {MaxTextSize = 13}, open)
    r.openButton = open

    local scroll = r.scroll
    if scroll and scroll:FindFirstChildOfClass("UIListLayout") then
        local entry = own(button(scroll, "Customize", api.open, true))
        entry.Name = "ACX_SettingsEntry"
        entry:SetAttribute("ACX_Owned", true)
        entry.Size = UDim2.new(1, 0, 0, 30)
        entry.LayoutOrder = 0
        set(scroll, "AutomaticCanvasSize", Enum.AutomaticSize.Y)
        r.settingsButton = entry
    end

    set(screen, "DisplayOrder", math.max(screen.DisplayOrder, math.min(2147483647, r.gui.DisplayOrder + 1)))
end

local reconnect
attach = function()
    if not state.alive then return false end
    local r, err = locate()
    if not r then status(err, true); return false end
    state.refs = r
    for _, o in r.list do
        if o:IsA("TextLabel") and trim(o.Text):lower() == "set fps cap" then
            local row = o.Parent and o.Parent.Parent
            if row then
                r.fpsBox = row:FindFirstChildWhichIsA("TextBox", true)
                r.fpsPages = row:FindFirstChildWhichIsA("UIPageLayout", true)
                if r.fpsBox then r.fpsText = r.fpsBox.Text end
                if r.fpsPages then
                    r.fpsPage = r.fpsPages.CurrentPage
                    for _, c in r.fpsPages.Parent:GetChildren() do
                        local l = c:IsA("Frame") and c:FindFirstChildWhichIsA("TextLabel")
                        if l and trim(l.Text):lower() == "infinite" then r.fpsInfinite = c; break end
                    end
                end
            end
        end
        if o == r.main or o:IsDescendantOf(r.main) or o == r.icon or o == r.art then scanNode(o) end
        watchNotice(o)
    end
    r.list = nil
    r.scale = r.main:FindFirstChildWhichIsA("UIScale")
    if not r.scale then r.scale = own(make("UIScale", {Name = "ACX_WindowScale", Scale = 1}, r.main)) end
    r.scaleBase = r.scale.Scale
    r.baseSize = r.main.AbsoluteSize
    r.measure = own(make("Frame", {Name = "ACX_Measure", Visible = false,
        BackgroundTransparency = 1, Size = r.main.Size, SizeConstraint = r.main.SizeConstraint}, r.gui))
    r.measure:SetAttribute("ACX_Owned", true)
    for _, c in r.main:GetChildren() do
        local props
        if c:IsA("UIAspectRatioConstraint") then props = {"AspectRatio", "AspectType", "DominantAxis"}
        elseif c:IsA("UISizeConstraint") then props = {"MinSize", "MaxSize"} end
        if props then
            local copy = c:Clone()
            copy.Name = "ACX_MeasureConstraint"
            copy.Parent = r.measure
            connect(c.Changed, function()
                for _, key in props do if copy[key] ~= c[key] then copy[key] = c[key] end end
                queueApply()
            end, true)
        end
    end
    r.corner = r.main:FindFirstChildWhichIsA("UICorner")
        or own(make("UICorner", {CornerRadius = UDim.new()}, r.main))
    if r.v5 then bindV5(r) elseif r.neo then bindNewNeo(r) end
    local icoBg = r.icoShape or r.iconBg or r.icon
    r.icoCorner = icoBg:FindFirstChildWhichIsA("UICorner")
        or own(make("UICorner", {CornerRadius = UDim.new()}, icoBg))
    r.artCorner = r.art:FindFirstChildWhichIsA("UICorner")
        or own(make("UICorner", {CornerRadius = UDim.new()}, r.art))
    r.stroke = own(make("UIStroke", {Name = "ACX_IconBorder", Enabled = false,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.accent, Thickness = 1.5}, r.iconBg or r.icon))
    r.border = own(make("UIStroke", {Name = "ACX_WindowBorder", Enabled = false,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.accent, Thickness = 1}, r.main))
    r.bg = own(make("ImageLabel", {Name = "ACX_Background", BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Image = "", Active = false,
        Visible = false, ZIndex = r.nativeBg and r.nativeBg.ZIndex + 1 or -100,
        ScaleType = Enum.ScaleType.Crop}, r.surface or r.main))
    r.bg:SetAttribute("ACX_Owned", true)
    r.bgCorner = corner(r.bg, 0)
    migrate(r)
    if not r.v5 and not r.neo then bindNeo(r) end
    bindWheel(r)
    connect(r.main:GetPropertyChangedSignal("Visible"), function()
        if r.v5 and not r.main.Visible then migrate(r) end
        queueApply()
    end, true)
    connect(r.main:GetPropertyChangedSignal("Size"), function()
        if r.measure.Size ~= r.main.Size then r.measure.Size = r.main.Size end
        queueApply()
    end, true)
    connect(r.main:GetPropertyChangedSignal("SizeConstraint"), function()
        if r.measure.SizeConstraint ~= r.main.SizeConstraint then r.measure.SizeConstraint = r.main.SizeConstraint end
        queueApply()
    end, true)
    connect(r.measure:GetPropertyChangedSignal("AbsoluteSize"), queueApply, true)
    connect(r.main:GetPropertyChangedSignal("AbsoluteSize"), queueApply, true)
    connect(r.gui:GetPropertyChangedSignal("AbsoluteSize"), queueApply, true)
    if r.v5 then
        connect(r.icon:GetPropertyChangedSignal("Size"), function()
            if cfg.iconPixels > 0 and r.icon.Visible and not r.main.Visible then queueApply() end
        end, true)
        connect(r.icon:GetPropertyChangedSignal("ImageTransparency"), function()
            if r.icoShape.Visible then fadeV5Shape(r) end
        end, true)
    elseif r.neo then
        connect(r.icon:GetPropertyChangedSignal("Size"), function()
            if cfg.iconPixels > 0 then queueApply() end
        end, true)
        connect(r.iconBg:GetPropertyChangedSignal("Visible"), function()
            if not cfg.iconVisible and r.iconBg.Visible then queueApply() end
        end, true)
    else
        connect(r.icon:GetPropertyChangedSignal("Size"), function()
            if cfg.iconPixels > 0 and r.icon.Size ~= UDim2.fromOffset(cfg.iconPixels, cfg.iconPixels) then queueApply() end
        end, true)
        connect(r.icon:GetPropertyChangedSignal("Visible"), function()
            if not r.icon.Visible then queueApply() end
        end, true)
        connect(r.icon:GetPropertyChangedSignal("BackgroundTransparency"), function()
            if not cfg.iconVisible and r.icon.BackgroundTransparency ~= 1 then queueApply() end
        end, true)
    end
    connect(r.art:GetPropertyChangedSignal("ImageTransparency"), function()
        if not cfg.iconVisible and r.art.ImageTransparency ~= 1 then queueApply() end
    end, true)
    connect(r.art:GetPropertyChangedSignal("Image"), function()
        local asset = state.assets.customIconSource
        if cfg.iconMode == "Custom" and asset and asset ~= "" and r.art.Image ~= asset then queueApply() end
    end, true)
    connect(r.icon:GetPropertyChangedSignal("AbsoluteSize"), function()
        clampIcon(r)
    end, true)
    local posPending = false
    connect(r.icon:GetPropertyChangedSignal("Position"), function()
        if state.busy or posPending then return end
        posPending = true
        task.delay(0.2, function()
            posPending = false
            if not state.alive or state.refs ~= r or not r.icon.Parent then return end
            clampIcon(r)
            if cfg.saveIconPosition then
                local p = r.icon.Position
                cfg.iconPosition = {xScale = p.X.Scale, xOffset = p.X.Offset, yScale = p.Y.Scale, yOffset = p.Y.Offset}
                laterSave()
            end
        end)
    end, true)
    connect(r.gui.DescendantAdded, function(o)
        watchNotice(o)
        if owned(o) or not o:IsDescendantOf(r.main) then return end
        scanNode(o)
        local n = state.nodes[o]
        if n then themeNode(n) end
    end, true)
    connect(r.gui.DescendantRemoving, function(o)
        state.uiTexts[o], state.uiScrolls[o] = nil, nil
        local item = state.notices[o]
        if item then item.close() end
        local props = state.orig[o]
        if props and o.Parent then
            for k, v in props do pcall(function() if o[k] ~= v[1] then o[k] = v[1] end end) end
        end
        state.orig[o], state.nodes[o], state.seen[o] = nil, nil, nil
        if (r.v5 or r.neo) and (o == r.icon or o == r.nativeArt or o == r.surface or o == r.titleArt
            or (r.neo and (o == r.title or o == r.iconBg or o == r.scroll))) then reconnect() end
    end, true)
    connect(r.main.Destroying, function() if state.alive then reconnect() end end, true)
    connect(r.gui.Destroying, function() if state.alive then reconnect() end end, true)
    if cfg.saveIconPosition and type(cfg.iconPosition) == "table" then
        local p = cfg.iconPosition
        set(r.icon, "Position", UDim2.new(p.xScale, p.xOffset, p.yScale, p.yOffset))
    end
    apply()
    redraw()
    status("")
    local fpsOk, fpsErr = applyFps()
    if not fpsOk then status(fpsErr, true) end
    return true
end

function api.refresh()
    if not state.alive then return false end
    state.attachId += 1
    clearNative()
    return attach()
end

reconnect = function()
    state.attachId += 1
    local ticket = state.attachId
    local function attempt(n)
        if not state.alive or ticket ~= state.attachId then return end
        clearNative()
        if attach() or n >= 20 then return end
        task.delay(0.5, function() attempt(n + 1) end)
    end
    task.delay(0.25, function() attempt(1) end)
end

if UIP and type(UIP.protectUI) == "function" then
    local ok, result = pcall(UIP.protectUI, screen, {
        name = "ACX_Customizer",
        keepName = true,
        harden = true,
        deep = false,
        watch = false,
        rename = false,
    })
    if ok and result == screen then
        if screen.ZIndexBehavior ~= Enum.ZIndexBehavior.Sibling then
            screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        end
        if screen.DisplayOrder ~= 100000 then screen.DisplayOrder = 100000 end
    else
        warn("[Arceus Customizer] UI protection unavailable: " .. tostring(result))
        if screen.Parent ~= home then screen.Parent = home end
    end
end

local watched = {}
local function watchRoot(root, depth)
    if watched[root] or depth > 2 then return end
    watched[root] = true
    connect(root.ChildAdded, function(o)
        if not state.alive or o == screen then return end
        if o:IsA("Folder") then watchRoot(o, depth + 1) end
        if not state.refs.main and (o:IsA("ScreenGui") or o:IsA("Folder")) then reconnect() end
    end)
    for _, o in root:GetChildren() do if o:IsA("Folder") then watchRoot(o, depth + 1) end end
end
for _, root in roots() do watchRoot(root, 0) end

redraw()
fitPanel()
task.defer(fitPanel)
if not attach() then reconnect() end
local fpsOk, fpsErr = applyFps()
if not fpsOk then status(fpsErr, true) end
for k in sources do
    if cfg[k] ~= "" and cfg[k == "customIconSource" and "iconMode" or "windowMode"] == "Custom" then source(k, cfg[k], false) end
end
return api
