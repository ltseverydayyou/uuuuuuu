local Core = cloneref and cloneref(game:GetService("CoreGui")) or game:GetService("CoreGui")
local Http = cloneref and cloneref(game:GetService("HttpService")) or game:GetService("HttpService")
local Run = cloneref and cloneref(game:GetService("RunService")) or game:GetService("RunService")
local Input = cloneref and cloneref(game:GetService("UserInputService")) or game:GetService("UserInputService")
local Content = cloneref and cloneref(game:GetService("ContentProvider")) or game:GetService("ContentProvider")
local home = type(gethui) == "function" and gethui() or Core
local old = home:FindFirstChild("ACX_Customizer")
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
    backgroundTransparency = 0.15,
    backgroundFit = "Crop",
    backgroundTint = "#FFFFFF",
    iconPixels = 0,
    iconRadius = -1,
    iconTransparency = -1,
    customIconSource = "",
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
    shortcut = true,
}
local limits = {
    uiScale = {0.5, 1.6}, windowTransparency = {-1, 1}, cornerRadius = {-1, 40},
    panelFade = {0, 1}, backgroundTransparency = {0, 1}, iconPixels = {0, 180},
    iconRadius = {-1, 90}, iconTransparency = {-1, 1}, iconPad = {0, 0.35},
    iconBorderWidth = {0.5, 6}, rgbSpeed = {0.05, 1.5},
}
local colors = {windowColor = true, accentColor = true, textColor = true,
    backgroundTint = true, iconTint = true, iconBorderColor = true}
local sources = {backgroundSource = true, customIconSource = true}
local cfg = table.clone(defs)
local state = {alive = true, conns = {}, binds = {}, owned = {}, refs = {},
    orig = {}, nodes = {}, seen = {}, cache = {}, assets = {}, loads = {},
    saveId = 0, attachId = 0, busy = false, error = "", rgb = nil}
local api = {}
local screen, panel, notice, launch, redraw, apply, attach, fitPanel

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
        if v == "" and (k == "windowColor" or k == "accentColor" or k == "textColor") then return "" end
        if not hex(v) then return nil, "Use a six-digit color, such as #4FA4F2." end
        return "#" .. trim(v):gsub("^#", ""):upper()
    end
    if k == "backgroundFit" or k == "iconFit" then
        if not table.find({"Crop", "Fit", "Stretch", "Tile"}, v) then return nil, "Invalid image fit." end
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

local function own(o)
    state.owned[#state.owned + 1] = o
    return o
end

local function set(o, k, v)
    if not o or not o.Parent then return end
    if o[k] == v then return end
    local props = state.orig[o]
    if not props then props = {}; state.orig[o] = props end
    if not props[k] then props[k] = {o[k]} end
    o[k] = v
end

local function restore(o, k)
    local props = o and state.orig[o]
    if props and props[k] and o.Parent and o[k] ~= props[k][1] then o[k] = props[k][1] end
end

local function clearNative()
    disconnect(state.binds)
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

local function blue(c)
    local h, s, v = c:ToHSV()
    return h > 0.48 and h < 0.66 and s > 0.35 and v > 0.5
end

local function scanNode(o)
    if state.seen[o] or o:GetAttribute("ACX_Owned") then return end
    state.seen[o] = true
    local n = {obj = o, accents = {}}
    if o:IsA("GuiObject") then
        local c = o.BackgroundColor3
        local gray = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) < 0.035
        if o:IsA("Frame") and gray and c.R < 0.3 and o.BackgroundTransparency < 1 then
            n.fade = o.BackgroundTransparency
            n.bg = c
        end
        if blue(c) then n.accents.BackgroundColor3 = c end
        if o:IsA("TextLabel") or o:IsA("TextButton") then
            if blue(o.TextColor3) then n.accents.TextColor3 = o.TextColor3
            elseif o.TextColor3.R > 0.6 and o.TextColor3.G > 0.6 and o.TextColor3.B > 0.6 then
                n.text = o.TextColor3
            end
        end
        if o:IsA("ImageLabel") or o:IsA("ImageButton") then
            if blue(o.ImageColor3) then n.accents.ImageColor3 = o.ImageColor3 end
        elseif o:IsA("ScrollingFrame") and blue(o.ScrollBarImageColor3) then
            n.accents.ScrollBarImageColor3 = o.ScrollBarImageColor3
        end
    elseif o:IsA("UIStroke") and blue(o.Color) then
        n.accents.Color = o.Color
    elseif o:IsA("UIGradient") then
        for _, p in o.Color.Keypoints do
            if blue(p.Value) then n.grad = o.Color; break end
        end
    end
    if n.fade or n.text or n.grad or next(n.accents) then state.nodes[o] = n end
end

local function themeNode(n)
    local o = n.obj
    if not o.Parent then state.nodes[o] = nil; state.seen[o] = nil; return end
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
                points[#points + 1] = ColorSequenceKeypoint.new(p.Time, blue(p.Value) and accent or p.Value)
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
    if type(gethui) == "function" then local ok, r = pcall(gethui); if ok then add(r) end end
    add(home)
    add(Core)
    return out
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
    return nil, "Arceus X UI was not found. Open Arceus and press Reconnect."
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
        status(src == "" and "Original image restored." or "Image applied.")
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

local function clampObj(o, gui)
    if not o or not o.Parent or not gui then return end
    local size, pos, area, start = o.AbsoluteSize, o.AbsolutePosition, gui.AbsoluteSize, gui.AbsolutePosition
    if area.X < 40 or area.Y < 40 or size.X < 1 then return end
    local x = math.clamp(pos.X - start.X, 6, math.max(6, area.X - size.X - 6))
    local y = math.clamp(pos.Y - start.Y, 6, math.max(6, area.Y - size.Y - 6))
    local dx, dy = x - (pos.X - start.X), y - (pos.Y - start.Y)
    if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
        local p = o.Position
        set(o, "Position", UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy))
    end
end

local function rgb()
    local refs = state.refs
    if cfg.rgbIcon and refs.stroke and not state.rgb then
        local elapsed = 0
        state.rgb = Run.Heartbeat:Connect(function(dt)
            elapsed += dt
            if elapsed < 1 / 30 then return end
            elapsed = 0
            if refs.stroke.Parent and refs.icon.Visible then
                refs.stroke.Color = Color3.fromHSV((os.clock() * cfg.rgbSpeed) % 1, 0.8, 1)
            end
        end)
    elseif not cfg.rgbIcon and state.rgb then state.rgb:Disconnect(); state.rgb = nil end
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
        if cfg.windowTransparency >= 0 then set(r.main, "BackgroundTransparency", cfg.windowTransparency)
        else restore(r.main, "BackgroundTransparency") end
        if cfg.windowColor ~= "" then set(r.main, "BackgroundColor3", hex(cfg.windowColor))
        else restore(r.main, "BackgroundColor3") end
        if cfg.cornerRadius >= 0 then set(r.corner, "CornerRadius", UDim.new(0, cfg.cornerRadius))
        else restore(r.corner, "CornerRadius") end
        if cfg.customTitle ~= "" then set(r.title, "Text", cfg.customTitle) else restore(r.title, "Text") end
        for _, n in state.nodes do themeNode(n) end
        local ico = r.icon
        set(ico, "Visible", cfg.iconVisible)
        if cfg.iconPixels > 0 then set(ico, "Size", UDim2.fromOffset(cfg.iconPixels, cfg.iconPixels))
        else restore(ico, "Size") end
        if cfg.iconRadius >= 0 then set(r.icoCorner, "CornerRadius", UDim.new(0, cfg.iconRadius))
        else restore(r.icoCorner, "CornerRadius") end
        if cfg.iconTransparency >= 0 then set(ico, "BackgroundTransparency", cfg.iconTransparency)
        else restore(ico, "BackgroundTransparency") end
        local art, asset = r.art, state.assets.customIconSource
        if asset and asset ~= "" then
            set(art, "Image", asset)
            set(art, "ImageColor3", hex(cfg.iconTint))
            set(art, "ImageTransparency", 0)
            set(art, "ImageRectOffset", Vector2.zero)
            set(art, "ImageRectSize", Vector2.zero)
            set(art, "ScaleType", Enum.ScaleType[cfg.iconFit])
            set(art, "Size", UDim2.fromScale(1 - cfg.iconPad * 2, 1 - cfg.iconPad * 2))
            set(art, "Position", UDim2.fromScale(0.5, 0.5))
            set(art, "AnchorPoint", Vector2.new(0.5, 0.5))
        else
            for _, k in {"Image", "ImageColor3", "ImageTransparency", "ImageRectOffset", "ImageRectSize", "ScaleType", "Size", "Position", "AnchorPoint"} do restore(art, k) end
        end
        if asset and asset ~= "" then set(r.artCorner, "CornerRadius", r.icoCorner.CornerRadius)
        else restore(r.artCorner, "CornerRadius") end
        r.stroke.Enabled = cfg.iconBorder or cfg.rgbIcon
        r.stroke.Thickness = cfg.iconBorderWidth
        if not cfg.rgbIcon then r.stroke.Color = hex(cfg.iconBorderColor) end
        local bg = r.bg
        bg.Image = state.assets.backgroundSource or ""
        bg.Visible = bg.Image ~= ""
        bg.ImageTransparency = cfg.backgroundTransparency
        bg.ImageColor3 = hex(cfg.backgroundTint)
        bg.ScaleType = Enum.ScaleType[cfg.backgroundFit]
        r.bgCorner.CornerRadius = r.corner.CornerRadius
        local pad = r.main:FindFirstChildWhichIsA("UIPadding")
        local width = r.main.AbsoluteSize.X / math.max(r.scale.Scale, 0.01)
        local height = r.main.AbsoluteSize.Y / math.max(r.scale.Scale, 0.01)
        local l = pad and (pad.PaddingLeft.Scale * width + pad.PaddingLeft.Offset) or 0
        local t = pad and (pad.PaddingTop.Scale * height + pad.PaddingTop.Offset) or 0
        local rr = pad and (pad.PaddingRight.Scale * width + pad.PaddingRight.Offset) or 0
        local b = pad and (pad.PaddingBottom.Scale * height + pad.PaddingBottom.Offset) or 0
        bg.Position = UDim2.fromOffset(-l, -t)
        bg.Size = UDim2.new(1, l + rr, 1, t + b)
        rgb()
        if launch then launch.Visible = cfg.shortcut or not cfg.iconVisible end
    end)
    state.busy = false
    if not ok then status("Could not apply customization: " .. tostring(err), true) end
    task.defer(function()
        if state.alive and state.refs == r then clampObj(r.icon, r.gui); clampObj(r.main, r.gui) end
    end)
end

function api.set(k, v)
    if not state.alive then return false, "Customization has been unloaded." end
    local value, err = valid(k, v)
    if value == nil then status(err, true); return false, err end
    if sources[k] then source(k, value, true); return true end
    cfg[k] = value
    if k == "saveIconPosition" and value and state.refs.icon then
        local p = state.refs.icon.Position
        cfg.iconPosition = {xScale = p.X.Scale, xOffset = p.X.Offset, yScale = p.Y.Scale, yOffset = p.Y.Offset}
    end
    apply()
    if redraw then redraw() end
    laterSave()
    status("Changes saved automatically.")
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
    for k in sources do state.loads[k] = (state.loads[k] or 0) + 1 end
    cfg = table.clone(defs)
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
    save()
    state.alive = false
    state.saveId += 1
    state.attachId += 1
    disconnect(state.conns)
    clearNative()
    table.clear(state.cache)
    if screen then screen:Destroy() end
end

function api.open()
    if panel then panel.Visible = true; fitPanel() end
end

function api.close()
    if panel then panel.Visible = false end
end

function api.status()
    local n = 0
    for _ in state.nodes do n += 1 end
    return {alive = state.alive, attached = state.refs.main ~= nil,
        connections = #state.conns + #state.binds + (state.rgb and 1 or 0),
        styled = n, error = state.error, version = "1.0.0"}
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
    for k in sources do state.loads[k] = (state.loads[k] or 0) + 1 end
    cfg = clean(data)
    table.clear(state.assets)
    apply()
    for k in sources do source(k, cfg[k], false) end
    if cfg.saveIconPosition and type(cfg.iconPosition) == "table" and state.refs.icon then
        local p2 = cfg.iconPosition
        set(state.refs.icon, "Position", UDim2.new(p2.xScale, p2.xOffset, p2.yScale, p2.yOffset))
    end
    if redraw then redraw() end
    laterSave()
    status("Loaded preset: " .. name)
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

local C = {bg = Color3.fromRGB(22, 25, 31), row = Color3.fromRGB(32, 36, 44),
    input = Color3.fromRGB(43, 48, 58), text = Color3.fromRGB(237, 242, 247),
    muted = Color3.fromRGB(149, 161, 178), accent = Color3.fromRGB(79, 164, 242)}
local draws = {}
local uiOrder = 0

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in props do o[k] = v end
    o.Parent = parent
    return o
end

local function corner(o, radius)
    return make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, o)
end

local function label(parent, text, size)
    return make("TextLabel", {BackgroundTransparency = 1, Text = text, TextSize = size or 13,
        Font = Enum.Font.GothamMedium, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1)}, parent)
end

local function button(parent, text, fn)
    local o = make("TextButton", {BackgroundColor3 = C.input, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, Text = text, TextSize = 12, TextColor3 = C.text,
        AutoButtonColor = true, Size = UDim2.fromOffset(68, 28)}, parent)
    corner(o)
    connect(o.Activated, fn)
    return o
end

local function box(parent, text)
    local o = make("TextBox", {BackgroundColor3 = C.input, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, Text = text or "", TextSize = 12, TextColor3 = C.text,
        PlaceholderColor3 = C.muted, PlaceholderText = "Native", ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(150, 28)}, parent)
    corner(o)
    make("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, o)
    return o
end

screen = make("ScreenGui", {Name = "ACX_Customizer", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100000}, home)
local gate = make("BindableFunction", {Name = "Runtime"}, screen)
gate.OnInvoke = function(cmd, ...)
    if cmd == "api" then return api end
    if type(api[cmd]) == "function" then return api[cmd](...) end
end

panel = make("Frame", {Name = "Panel", BackgroundColor3 = C.bg, BorderSizePixel = 0,
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(392, 440), Active = true}, screen)
corner(panel, 8)
make("UIStroke", {Color = Color3.fromRGB(66, 78, 94), Thickness = 1, Transparency = 0.2}, panel)
local head = make("Frame", {Name = "Header", BackgroundTransparency = 1,
    Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 0), Active = true}, panel)
local title = label(head, "Arceus appearance", 16)
title.Size = UDim2.new(1, -124, 1, 0)
local show = button(head, "Preview", api.close)
show.Size = UDim2.fromOffset(68, 28)
show.AnchorPoint = Vector2.new(1, 0.5)
show.Position = UDim2.new(1, -34, 0.5, 0)
local close = button(head, "X", api.close)
close.Size = UDim2.fromOffset(28, 28)
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, 0, 0.5, 0)
launch = button(screen, "Style", function() panel.Visible = not panel.Visible; fitPanel() end)
launch.Name = "Shortcut"
launch.Size = UDim2.fromOffset(52, 28)
launch.AnchorPoint = Vector2.new(1, 0)
launch.Position = UDim2.new(1, -12, 0, 110)
notice = label(panel, "Changes save automatically.", 11)
notice.Name = "Status"
notice.Position = UDim2.new(0, 12, 1, -42)
notice.Size = UDim2.new(1, -24, 0, 34)
notice.TextColor3 = C.muted

fitPanel = function()
    if not state.alive or not screen.Parent then return end
    local area = screen.AbsoluteSize
    if area.X < 1 or area.Y < 1 then return end
    panel.Size = UDim2.fromOffset(math.min(392, area.X - 16), math.min(480, area.Y - 18))
    local p, size = panel.AbsolutePosition - screen.AbsolutePosition, panel.AbsoluteSize
    local x = math.clamp(p.X, 8, math.max(8, area.X - size.X - 8))
    local y = math.clamp(p.Y, 8, math.max(8, area.Y - size.Y - 8))
    if math.abs(p.X - x) > 0.5 or math.abs(p.Y - y) > 0.5 then
        panel.Position = UDim2.fromOffset(x + size.X, y + size.Y * 0.5)
    end
end

local drag
connect(head.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = {input = input, start = input.Position, pos = panel.Position}
    end
end)
connect(Input.InputChanged, function(input)
    if not drag then return end
    if input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement then
        local d, p = input.Position - drag.start, drag.pos
        panel.Position = UDim2.new(p.X.Scale, p.X.Offset + d.X, p.Y.Scale, p.Y.Offset + d.Y)
        fitPanel()
    end
end)
connect(Input.InputEnded, function(input)
    if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then drag = nil end
end)
connect(Input.InputBegan, function(input, used)
    if not used and input.KeyCode == Enum.KeyCode.RightShift then panel.Visible = not panel.Visible; fitPanel() end
end)
connect(screen:GetPropertyChangedSignal("AbsoluteSize"), fitPanel)

local tabHost = make("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 44),
    Size = UDim2.new(1, -20, 0, 31)}, panel)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder}, tabHost)
local pages, tabs = {}, {}
local active = "Icon"
local function selectTab(name)
    active = name
    for key, page in pages do page.Visible = key == name end
    for key, tab in tabs do tab.BackgroundColor3 = key == name and (hex(cfg.accentColor) or C.accent) or C.input end
end
for i, name in {"Icon", "Window", "Colors", "Presets"} do
    local page = make("ScrollingFrame", {Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 82), Size = UDim2.new(1, -20, 1, -130),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = i == 1}, panel)
    make("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    make("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 5)}, page)
    pages[name] = page
    local tab = button(tabHost, name, function() selectTab(name) end)
    tab.Size = UDim2.new(0.25, -3, 1, 0)
    tab.LayoutOrder = i
    tabs[name] = tab
end

local function row(page, text, height)
    uiOrder += 1
    local r = make("Frame", {BackgroundColor3 = C.row, BorderSizePixel = 0, LayoutOrder = uiOrder,
        Size = UDim2.new(1, 0, 0, height or 38)}, pages[page])
    corner(r)
    local l = label(r, text, 12)
    l.Position = UDim2.fromOffset(9, 0)
    l.Size = UDim2.new(0.48, -12, 1, 0)
    return r, l
end

local function toggle(page, text, key)
    local r = row(page, text)
    local b = button(r, "", function() api.set(key, not cfg[key]) end)
    b.Size = UDim2.fromOffset(72, 26)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, -7, 0.5, 0)
    draws[#draws + 1] = function()
        b.Text = cfg[key] and "On" or "Off"
        b.BackgroundColor3 = cfg[key] and (hex(cfg.accentColor) or C.accent) or C.input
    end
end

local function number(page, text, key, step, pct, reverse)
    local r = row(page, text)
    local ctrl = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0.52, 0, 0, 26)}, r)
    local function adjust(dir2)
        local v = cfg[key]
        if v < 0 then v = (key == "cornerRadius" or key == "iconRadius") and 6 or 0 end
        if key == "iconPixels" and v == 0 then v = 64 end
        api.set(key, math.floor((v + step * dir2 * (reverse and -1 or 1)) * 10000 + 0.5) / 10000)
    end
    local minus = button(ctrl, "-", function() adjust(-1) end)
    minus.Size = UDim2.new(0.18, -2, 1, 0)
    local value = box(ctrl)
    value.TextXAlignment = Enum.TextXAlignment.Center
    value.Position = UDim2.new(0.18, 0, 0, 0)
    value.Size = UDim2.new(0.46, -3, 1, 0)
    local plus = button(ctrl, "+", function() adjust(1) end)
    plus.Position = UDim2.new(0.64, 0, 0, 0)
    plus.Size = UDim2.new(0.18, -2, 1, 0)
    local reset = button(ctrl, "R", function() api.set(key, defs[key]) end)
    reset.Position = UDim2.new(0.82, 0, 0, 0)
    reset.Size = UDim2.new(0.18, 0, 1, 0)
    local function draw()
        if value:IsFocused() then return end
        local v = cfg[key]
        if v < 0 or (key == "iconPixels" and v == 0) then value.Text = "Native"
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
        if raw == "" or raw:lower() == "native" then v = defs[key]
        elseif v then if pct then v /= 100 end; if reverse then v = 1 - v end end
        if v then api.set(key, v) else status("Enter a number or Native.", true) end
        draw()
    end)
end

local function field(page, text, key, hint)
    local r, l = row(page, text, 65)
    l.Size = UDim2.new(1, -18, 0, 27)
    local value = box(r, cfg[key])
    value.Name = key
    value.PlaceholderText = hint or "Native"
    value.Position = UDim2.fromOffset(7, 29)
    value.Size = UDim2.new(1, -78, 0, 28)
    local function commit() api.set(key, value.Text) end
    local b = button(r, "Apply", commit)
    b.Size = UDim2.fromOffset(60, 28)
    b.AnchorPoint = Vector2.new(1, 0)
    b.Position = UDim2.new(1, -7, 0, 29)
    connect(value.FocusLost, function(enter) if enter then commit() end end)
    draws[#draws + 1] = function() if not value:IsFocused() then value.Text = cfg[key] end end
end

local function cycle(page, text, key, values)
    local r = row(page, text)
    local b = button(r, "", function()
        local i = table.find(values, cfg[key]) or 0
        api.set(key, values[i % #values + 1])
    end)
    b.Size = UDim2.new(0.5, -7, 0, 26)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, -7, 0.5, 0)
    draws[#draws + 1] = function() b.Text = cfg[key] end
end

local function action(page, text, caption, fn)
    local r = row(page, text)
    local b = button(r, caption, fn)
    b.Size = UDim2.new(0.5, -7, 0, 26)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, -7, 0.5, 0)
    return b
end

local help = label(pages.Icon, "R restores a control. Leave image fields blank to restore the original image.", 11)
help.Size = UDim2.new(1, -6, 0, 32)
help.TextColor3 = C.muted
help.LayoutOrder = -1
field("Icon", "Custom icon image", "customIconSource", "Asset ID, direct image URL, or local path")
number("Icon", "Icon size (pixels)", "iconPixels", 4)
number("Icon", "Corner radius", "iconRadius", 2)
cycle("Icon", "Image fit", "iconFit", {"Fit", "Crop", "Stretch"})
number("Icon", "Image padding", "iconPad", 0.02, true)
field("Icon", "Image tint", "iconTint", "#FFFFFF")
number("Icon", "Button opacity", "iconTransparency", 0.05, true, true)
toggle("Icon", "Show native icon", "iconVisible")
toggle("Icon", "Remember icon position", "saveIconPosition")
action("Icon", "Icon off-screen?", "Center icon", function()
    local r = state.refs
    if r.icon then
        set(r.icon, "Position", UDim2.fromScale(0.5, 0.25))
        status("Icon moved back into view.")
    end
end)
toggle("Icon", "Icon border", "iconBorder")
toggle("Icon", "Rainbow border", "rgbIcon")
number("Icon", "Border width", "iconBorderWidth", 0.5)
number("Icon", "Rainbow speed", "rgbSpeed", 0.05)
field("Icon", "Border color", "iconBorderColor", "#4FA4F2")

field("Window", "Background image", "backgroundSource", "Asset ID, direct image URL, or local path")
number("Window", "Image opacity", "backgroundTransparency", 0.05, true, true)
cycle("Window", "Background fit", "backgroundFit", {"Crop", "Fit", "Stretch", "Tile"})
field("Window", "Background tint", "backgroundTint", "#FFFFFF keeps the original colors")
number("Window", "Panel transparency", "panelFade", 0.05, true)
number("Window", "Window opacity", "windowTransparency", 0.05, true, true)
number("Window", "Window size", "uiScale", 0.05, true)
number("Window", "Corner radius", "cornerRadius", 2)
field("Window", "Window title", "customTitle", "Arceus X")
action("Window", "Window off-screen?", "Center window", function()
    local r = state.refs
    if r.main then set(r.main, "Position", UDim2.fromScale(0.5, 0.5)); apply() end
end)
action("Window", "Check the result", "Show Arceus", function()
    if state.refs.main then state.refs.main.Visible = true; panel.Visible = false end
end)

field("Colors", "Accent color", "accentColor", "Native, or #4FA4F2 (blank for Native)")
field("Colors", "Window and panel color", "windowColor", "Blank uses the native colors")
field("Colors", "Text color", "textColor", "Blank uses the native colors")
for _, preset in {{"Ocean", "#4FA4F2"}, {"Violet", "#AD8CFF"}, {"Rose", "#FF7AA5"}, {"Mint", "#66DDB0"}} do
    action("Colors", preset[1] .. " accent", "Use", function() api.set("accentColor", preset[2]) end)
end
action("Colors", "Native accent", "Restore", function() api.set("accentColor", "") end)

local pr, pl = row("Presets", "Preset name", 65)
pl.Size = UDim2.new(1, -18, 0, 27)
local nameBox = box(pr, "Default")
nameBox.Name = "PresetName"
nameBox.Position = UDim2.fromOffset(7, 29)
nameBox.Size = UDim2.new(1, -14, 0, 28)
action("Presets", "Browse saved presets", "Next preset", function()
    local list = api.listPresets()
    if #list == 0 then status("No presets saved yet."); return end
    local i = table.find(list, nameBox.Text) or 0
    nameBox.Text = list[i % #list + 1]
    status("Selected: " .. nameBox.Text)
end)
action("Presets", "Save current appearance", "Save preset", function() api.savePreset(nameBox.Text) end)
action("Presets", "Use saved appearance", "Load preset", function() api.loadPreset(nameBox.Text) end)
action("Presets", "Remove saved preset", "Delete preset", function() api.deletePreset(nameBox.Text) end)
toggle("Presets", "Floating Style shortcut", "shortcut")
action("Presets", "Image link changed?", "Reload images", api.reloadImages)
action("Presets", "Arceus UI reloaded?", "Reconnect", function() api.refresh() end)
action("Presets", "Copy settings as JSON", "Copy", function()
    if type(setclipboard) == "function" then setclipboard(Http:JSONEncode(cfg)); status("Settings copied.")
    else status("Clipboard access is unavailable.", true) end
end)
action("Presets", "Original appearance", "Reset all", api.reset)
action("Presets", "Restore UI and stop", "Unload", function() task.defer(api.unload) end)
local hint = label(pages.Presets, "Open this panel from Arceus Settings, the Style shortcut, or Right Shift.", 11)
hint.Size = UDim2.new(1, -6, 0, 34)
hint.TextColor3 = C.muted
hint.LayoutOrder = 999

redraw = function()
    for _, draw in draws do draw() end
    selectTab(active)
    launch.Visible = cfg.shortcut or not cfg.iconVisible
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

local reconnect
attach = function()
    if not state.alive then return false end
    local r, err = locate()
    if not r then status(err, true); return false end
    state.refs = r
    for _, o in r.list do
        if o == r.main or o:IsDescendantOf(r.main) or o == r.icon or o == r.art then scanNode(o) end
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
    r.icoCorner = r.icon:FindFirstChildWhichIsA("UICorner")
        or own(make("UICorner", {CornerRadius = UDim.new()}, r.icon))
    r.artCorner = r.art:FindFirstChildWhichIsA("UICorner")
        or own(make("UICorner", {CornerRadius = UDim.new()}, r.art))
    r.stroke = own(make("UIStroke", {Name = "ACX_IconBorder", Enabled = false,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.accent, Thickness = 1.5}, r.icon))
    r.bg = own(make("ImageLabel", {Name = "ACX_Background", BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Image = "", Active = false,
        Visible = false, ZIndex = -100, ScaleType = Enum.ScaleType.Crop}, r.main))
    r.bg:SetAttribute("ACX_Owned", true)
    r.bgCorner = corner(r.bg, 0)
    if loaded and loaded.schema ~= 1 then
        if type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" then
            pcall(function()
                if not isfile(dir .. "/Settings.legacy.json") then writefile(dir .. "/Settings.legacy.json", readfile(path)) end
            end)
        end
        if type(loaded.iconSize) == "number" then
            cfg.iconPixels = math.clamp(math.floor(r.icon.AbsoluteSize.X * loaded.iconSize + 0.5), 24, 180)
        end
        if loaded.iconShape == "Rounded" then cfg.iconRadius = 6
        elseif loaded.iconShape == "Square" then cfg.iconRadius = 0
        elseif loaded.iconShape == "Circle" then cfg.iconRadius = (cfg.iconPixels > 0 and cfg.iconPixels or r.icon.AbsoluteSize.X) * 0.5 end
        loaded = nil
        laterSave()
    end
    local entry = own(make("Frame", {Name = "ACX_SettingsEntry", BackgroundColor3 = C.row,
        BorderSizePixel = 0, Size = UDim2.new(0.986, 0, 0, 62), LayoutOrder = -100}, nil))
    entry:SetAttribute("ACX_Owned", true)
    corner(entry)
    local l = label(entry, "Appearance", 14)
    l.Position = UDim2.fromOffset(10, 5)
    l.Size = UDim2.new(1, -100, 0, 24)
    local desc = label(entry, "Icon, window, images and presets", 11)
    desc.Position = UDim2.fromOffset(10, 30)
    desc.Size = UDim2.new(1, -100, 0, 24)
    desc.TextColor3 = C.muted
    local open = make("TextButton", {Name = "Open", BackgroundColor3 = C.accent, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, Text = "Customize", TextSize = 11, TextColor3 = C.text,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(82, 30)}, entry)
    corner(open)
    connect(open.Activated, api.open, true)
    entry.Parent = r.scroll
    set(r.scroll, "AutomaticCanvasSize", Enum.AutomaticSize.Y)
    set(r.scroll, "CanvasSize", UDim2.new())
    connect(r.main:GetPropertyChangedSignal("Visible"), queueApply, true)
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
    connect(r.icon:GetPropertyChangedSignal("Size"), function()
        if cfg.iconPixels > 0 and r.icon.Size ~= UDim2.fromOffset(cfg.iconPixels, cfg.iconPixels) then queueApply() end
    end, true)
    connect(r.art:GetPropertyChangedSignal("Image"), function()
        local asset = state.assets.customIconSource
        if asset and asset ~= "" and r.art.Image ~= asset then queueApply() end
    end, true)
    local posPending = false
    connect(r.icon:GetPropertyChangedSignal("Position"), function()
        if state.busy or posPending then return end
        posPending = true
        task.delay(0.2, function()
            posPending = false
            if not state.alive or state.refs ~= r or not r.icon.Parent then return end
            clampObj(r.icon, r.gui)
            if cfg.saveIconPosition then
                local p = r.icon.Position
                cfg.iconPosition = {xScale = p.X.Scale, xOffset = p.X.Offset, yScale = p.Y.Scale, yOffset = p.Y.Offset}
                laterSave()
            end
        end)
    end, true)
    connect(r.gui.DescendantAdded, function(o)
        if owned(o) or not o:IsDescendantOf(r.main) then return end
        scanNode(o)
        local n = state.nodes[o]
        if n then themeNode(n) end
    end, true)
    connect(r.gui.DescendantRemoving, function(o)
        local props = state.orig[o]
        if props and o.Parent then
            for k, v in props do pcall(function() if o[k] ~= v[1] then o[k] = v[1] end end) end
        end
        state.orig[o], state.nodes[o], state.seen[o] = nil, nil, nil
    end, true)
    connect(r.main.Destroying, function() if state.alive then reconnect() end end, true)
    connect(r.gui.Destroying, function() if state.alive then reconnect() end end, true)
    if cfg.saveIconPosition and type(cfg.iconPosition) == "table" then
        local p = cfg.iconPosition
        set(r.icon, "Position", UDim2.new(p.xScale, p.xOffset, p.yScale, p.yOffset))
    end
    apply()
    redraw()
    status("Connected. Changes save automatically.")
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
for k in sources do if cfg[k] ~= "" then source(k, cfg[k], false) end end
return api
