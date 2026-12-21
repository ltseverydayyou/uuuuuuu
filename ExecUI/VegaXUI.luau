local iconCache = {}
local iconSrv = true
local function assetImg(raw)
    local id = type(raw) == "string" and raw:match("^rbxassetid://(%d+)$")
    if not id then return raw end
    local cached = iconCache[id]
    if cached then return cached end
    if type(getcustomasset) ~= "function" or type(isfile) ~= "function" then
        iconCache[id] = raw
        return raw
    end
    local path = "ExecIcons/" .. id .. ".png"
    local ok, exists = pcall(isfile, path)
    if (not ok or not exists) and iconSrv and type(writefile) == "function" and type(makefolder) == "function" then
        local got, data = pcall(game.HttpGet, game, "https://ltseverydayyou.github.io/uuuuuuu/ExecUI/ExecIcons/" .. id .. ".png")
        if got and type(data) == "string" and data:sub(1, 4) == "\137PNG" then
            pcall(function()
                if type(isfolder) == "function" and not isfolder("ExecIcons") then
                    makefolder("ExecIcons")
                end
                writefile(path, data)
            end)
        else
            iconSrv = false
        end
    end
    local yes, img = pcall(getcustomasset, path)
    if yes and type(img) == "string" and img ~= "" then
        iconCache[id] = img
    else
        iconCache[id] = raw
    end
    return iconCache[id]
end

local rt = (function(tag)
    local clock = task
    local api = Instance
    local function svc(n)
        return cloneref and cloneref(game:GetService(n)) or game:GetService(n)
    end
    local hs = svc("HttpService")
    local plrs = svc("Players")
    local ts = svc("TweenService")
    local ui = svc("UserInputService")
    local pg = plrs.LocalPlayer:WaitForChild("PlayerGui")
    local par = pg
    if gethui then
        local ok, val = pcall(gethui)
        if ok and typeof(val) == "Instance" then par = val end
    else
        local ok, val = pcall(function()
            local obj = api.new("Folder")
            obj.Parent = svc("CoreGui")
            obj:Destroy()
            return svc("CoreGui")
        end)
        if ok then par = val end
    end
    local key = "ExecUI_" .. tag
    local old = par:FindFirstChild(key)
    if old then
        local exit = old:FindFirstChild("Close")
        if exit and exit:IsA("BindableEvent") then exit:Fire() end
        old:Destroy()
    end
    local root = api.new("Folder")
    root.Name = key
    root:SetAttribute("Alive", true)
    root.Parent = par
    local close = api.new("BindableEvent")
    close.Name = "Close"
    close.Parent = root
    local links, jobs, hooks, mem = {}, {}, {}, {}
    jobs[coroutine.running()] = true
    local r = {root = root, alive = true, hs = hs, ui = ui, ts = ts, svc = svc}
    local count = 0
    function r.keep(conn)
        count += 1
        if count % 32 == 0 then
            for c in links do
                local ok, live = pcall(function() return c.Connected end)
                if ok and live == false then links[c] = nil end
            end
        end
        links[conn] = true
        return conn
    end
    function r.clean(fn)
        hooks[#hooks + 1] = fn
        return fn
    end
    function r.done()
        jobs[coroutine.running()] = nil
    end
    function r.stop()
        if not r.alive then return end
        r.alive = false
        root:SetAttribute("Alive", false)
        for _, fn in hooks do pcall(fn) end
        for c in links do pcall(function() c:Disconnect() end) end
        local cur = coroutine.running()
        for th in jobs do
            if th ~= cur then pcall(clock.cancel, th) end
        end
        table.clear(links)
        table.clear(jobs)
        root:Destroy()
    end
    close.Event:Connect(r.stop)
    root.Destroying:Connect(r.stop)
    local function launch(kind, n, fn, ...)
        if not r.alive then return end
        if type(fn) == "thread" then return clock[kind](fn, ...) end
        local args = table.pack(...)
        local th
        th = coroutine.create(function()
            local ok, err = xpcall(function() fn(table.unpack(args, 1, args.n)) end, debug.traceback)
            jobs[coroutine.running()] = nil
            if not ok and r.alive then r.note(err) end
        end)
        jobs[th] = true
        if kind == "delay" then clock.delay(n, th) else clock[kind](th) end
        return th
    end
    r.task = {
        spawn = function(fn, ...) return launch("spawn", 0, fn, ...) end,
        defer = function(fn, ...) return launch("defer", 0, fn, ...) end,
        delay = function(n, fn, ...) return launch("delay", n, fn, ...) end,
        wait = clock.wait,
        cancel = function(th) jobs[th] = nil return clock.cancel(th) end
    }
    local toast, stamp = nil, 0
    function r.note(msg)
        if not r.alive then return end
        msg = tostring(msg)
        local valid, size = pcall(utf8.len, msg)
        if not valid or not size then msg = msg:gsub("[^ -~\n]", "?") end
        warn("[" .. tag .. "] " .. msg)
        if not toast then
            local sg = api.new("ScreenGui")
            sg.Name = "Status"
            sg.ResetOnSpawn = false
            sg.DisplayOrder = 1000000010
            sg.Parent = root
            toast = api.new("TextLabel")
            toast.AnchorPoint = Vector2.new(0.5, 1)
            toast.Position = UDim2.new(0.5, 0, 1, -12)
            toast.Size = UDim2.new(0.7, 0, 0, 56)
            toast.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
            toast.BackgroundTransparency = 0.05
            toast.TextColor3 = Color3.new(1, 1, 1)
            toast.Font = Enum.Font.Gotham
            toast.TextSize = 14
            toast.TextWrapped = true
            toast.Parent = sg
            local corner = api.new("UICorner")
            corner.CornerRadius = UDim.new(0, 6)
            corner.Parent = toast
        end
        stamp += 1
        local cur = stamp
        toast.Text = msg:sub(1, 400)
        toast.Visible = true
        r.task.delay(5, function() if stamp == cur then toast.Visible = false end end)
    end
    function r.bind(sig, fn)
        return r.keep(sig:Connect(function(...)
            if not r.alive then return end
            local th = coroutine.running()
            jobs[th] = true
            local ok, err = xpcall(fn, debug.traceback, ...)
            jobs[th] = nil
            if not ok and r.alive then r.note(err) end
        end))
    end
    function r.drop(conn)
        links[conn] = nil
        if conn then conn:Disconnect() end
    end
    function r.new(class, props, kids)
        local obj = api.new(class)
        for k, v in props or {} do
            if k ~= "Parent" then obj[k] = v end
        end
        for _, kid in kids or {} do kid.Parent = obj end
        obj.Parent = props and props.Parent
        return obj
    end
    function r.tween(obj, n, props)
        local tw = ts:Create(obj, TweenInfo.new(n, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
        tw:Play()
        return tw
    end
    local folder = "ExecUIData/" .. tag
    if makefolder then
        pcall(makefolder, "ExecUIData")
        pcall(makefolder, folder)
    end
    local warned = false
    function r.has(n)
        if mem[n] ~= nil then return true end
        if not isfile then return false end
        local ok, val = pcall(isfile, folder .. "/" .. n)
        return ok and val == true
    end
    function r.read(n)
        if mem[n] ~= nil then return mem[n] end
        if readfile then
            local ok, val = pcall(readfile, folder .. "/" .. n)
            if ok and type(val) == "string" then return val end
        end
        return ""
    end
    function r.write(n, val)
        mem[n] = val
        if writefile then
            local ok = pcall(writefile, folder .. "/" .. n, val)
            if ok then return true end
        end
        if not warned then warned = true r.note("File saving is unavailable. Changes will last for this session.") end
        return false
    end
    function r.delete(n)
        mem[n] = nil
        if delfile then pcall(delfile, folder .. "/" .. n) end
    end
    function r.load(n, fallback)
        local ok, data = pcall(hs.JSONDecode, hs, r.read(n))
        return ok and type(data) == "table" and data or fallback
    end
    function r.save(n, data)
        local ok, val = pcall(hs.JSONEncode, hs, data)
        if ok then return r.write(n, val) end
        r.note("Unable to save: " .. tostring(val))
        return false
    end
    function r.run(src)
        if type(src) ~= "string" or src:match("^%s*$") then r.note("Enter a script first.") return false end
        if not loadstring then r.note("This executor does not provide loadstring.") return false end
        local ok, fn, err = pcall(loadstring, src, "=" .. tag .. " Editor")
        if not ok or type(fn) ~= "function" then r.note("Syntax error: " .. tostring(err or fn)) return false end
        clock.spawn(function()
            local pass, msg = xpcall(fn, debug.traceback)
            if not pass and r.alive then r.note("Script error: " .. tostring(msg)) end
        end)
        return true
    end
    function r.clip()
        local get = getclipboard or (clipboard and clipboard.get)
        if type(get) == "function" then
            local ok, val = pcall(get)
            if ok and type(val) == "string" then return val end
        end
        local done = api.new("BindableEvent")
        local sg = r.new("ScreenGui", {Name = "Paste", DisplayOrder = 1000000020, ResetOnSpawn = false, Parent = root})
        local box = r.new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.65), BackgroundColor3 = Color3.fromRGB(28, 28, 34), Parent = sg})
        r.new("UICorner", {CornerRadius = UDim.new(0, 6), Parent = box})
        r.new("TextLabel", {Text = "Paste your script here, then tap Done", BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 16, Size = UDim2.new(1, 0, 0, 40), Parent = box})
        local text = r.new("TextBox", {Name = "Code", Text = "", PlaceholderText = "Long press to paste", MultiLine = true, ClearTextOnFocus = false, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Code, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, BackgroundColor3 = Color3.fromRGB(18, 18, 24), Position = UDim2.new(0, 10, 0, 42), Size = UDim2.new(1, -20, 1, -94), Parent = box})
        local yes = r.new("TextButton", {Text = "Done", Size = UDim2.new(0.45, 0, 0, 36), Position = UDim2.new(0.025, 0, 1, -44), BackgroundColor3 = Color3.fromRGB(60, 100, 180), TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Parent = box})
        local no = yes:Clone()
        no.Text = "Cancel"
        no.Position = UDim2.new(0.525, 0, 1, -44)
        no.Parent = box
        r.bind(yes.Activated, function() done:Fire(text.Text) end)
        r.bind(no.Activated, function() done:Fire("") end)
        text:CaptureFocus()
        local val = done.Event:Wait()
        sg:Destroy()
        done:Destroy()
        return val
    end
    local req = request or http_request or (syn and syn.request)
    function r.http(url, method, heads, body)
        if req then
            local ok, res = pcall(req, {Url = url, Method = method or "GET", Headers = heads or {}, Body = body, Timeout = 12})
            if ok and type(res) == "table" and tonumber(res.StatusCode) and res.StatusCode >= 200 and res.StatusCode < 300 then return res.Body end
        end
        if method == nil or method == "GET" then
            local ok, val = pcall(function() return game:HttpGet(url) end)
            if ok and type(val) == "string" then return val end
        end
        return false
    end
    function r.search(q, page)
        local url = "https://scriptblox.com/api/script/search?mode=free&max=20&q=" .. hs:UrlEncode(q ~= "" and q or "Hub") .. "&page=" .. tostring(page or 1)
        local raw = r.http(url)
        local ok, val = pcall(hs.JSONDecode, hs, raw or "")
        if not ok or type(val) ~= "table" or type(val.result) ~= "table" or type(val.result.scripts) ~= "table" then
            return nil, "ScriptBlox could not be reached. Try again shortly."
        end
        local items = {}
        for _, item in val.result.scripts do
            if type(item) == "table" and #items < 20 then
                item.title = type(item.title) == "string" and item.title or "Untitled"
                item.game = type(item.game) == "table" and item.game or {}
                item.game.name = type(item.game.name) == "string" and item.game.name or "Universal"
                item.game.gameId = tonumber(item.game.gameId) or 0
                item.views = tonumber(item.views) or 0
                items[#items + 1] = item
            end
        end
        return items, tonumber(val.result.totalPages) or 1
    end
    function r.code(item)
        if type(item.script) == "string" and #item.script > 0 then return item.script end
        local id = item.slug or item._id
        if not id then return nil end
        local raw = r.http("https://scriptblox.com/api/script/" .. hs:UrlEncode(tostring(id)))
        local ok, val = pcall(hs.JSONDecode, hs, raw or "")
        if ok and type(val) == "table" and type(val.script) == "table" and type(val.script.script) == "string" then
            item.script = val.script.script
            return item.script
        end
        r.note("This script is unavailable. Try another result.")
    end
    function r.fps(val)
        val = tonumber(val)
        if not val or val ~= val then r.note("Enter a valid FPS value.") return false end
        if not setfpscap then r.note("FPS control is unavailable in this executor.") return false end
        local ok, err = pcall(setfpscap, math.clamp(val, 1, 999))
        if not ok then r.note(err) end
        return ok
    end
    function r.drag(handle, frame)
        local ptr, start, pos, moved
        r.bind(handle.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                ptr, start, pos, moved = input, input.Position, frame.Position, false
            end
        end)
        r.bind(ui.InputChanged, function(input)
            if ptr and (input == ptr or input.UserInputType == Enum.UserInputType.MouseMovement) then
                local d = input.Position - start
                if d.Magnitude > 7 then moved = true end
                if moved then frame.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y) end
            end
        end)
        r.bind(ui.InputEnded, function(input) if input == ptr then ptr = nil end end)
        return function() return moved end
    end
    function r.link(code, onState)
        if r.devjob then
            pcall(clock.cancel, r.devjob)
            jobs[r.devjob] = nil
            r.devjob = nil
            if onState then onState(false) end
            return false
        end
        code = tostring(code):match("^%s*(.-)%s*$")
        if not code:match("^https?://") and not code:match("^[%d%.]+:%d+$") then
            local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            local bits, len, vals = 0, 0, {}
            for i = 1, #code do
                local p = chars:find(code:sub(i,i), 1, true)
                if p then
                    bits = bits * 64 + p - 1
                    len += 6
                    if len >= 8 then
                        len -= 8
                        vals[#vals + 1] = string.char(math.floor(bits / 2^len) % 256)
                        bits %= 2^len
                    end
                end
            end
            code = table.concat(vals)
        end
        if not code:match("^https?://") then
            if not code:match("^[%w%.%-]+:?%d*$") or code == "" then r.note("Enter a desktop server URL or its connection code.") return false end
            code = "http://" .. code .. (code:find(":",1,true) and "" or ":2023")
        end
        code = code:gsub("/+$", "")
        local th
        th = r.task.defer(function()
            local last, fails = "", 0
            while r.alive do
                local src = r.http(code .. "/readcontent")
                if not src then
                    fails += 1
                    if fails >= 3 then r.note("Desktop server did not respond. Check its address and connection.") break end
                else
                    fails = 0
                    if src ~= "No_Data_Set_Here" and src ~= "" and src ~= last then
                        last = src
                        r.run(src)
                        if r.http(code .. "/clear") then last = "" end
                    end
                end
                clock.wait(0.5)
            end
            r.devjob = nil
            if r.alive and onState then onState(false) end
        end)
        r.devjob = th
        if onState then onState(true) end
        return true
    end
    r.clean(function() toast = nil end)
    return r
end)("VegaX")
local task = rt.task
local wait = task.wait
local gethui = function() return rt.root end
local isfile, readfile, writefile, delfile = rt.has, rt.read, rt.write, rt.delete
local executecode, runcode, getclipboard = rt.run, rt.run, rt.clip
local executeclipboard = function() return rt.run(rt.clip()) end

local ok, err = xpcall(function()
local v = {}

v.VegaXAndroidUI = Instance.new("ScreenGui")
v.SettingsWindow = Instance.new("Frame")
v.WindowMainTitle = Instance.new("TextLabel")
v.CloseB = Instance.new("ImageButton")
v.ScrollingFrame = Instance.new("ScrollingFrame")
v.UIListLayout = Instance.new("UIListLayout")
v.S0 = Instance.new("Frame")
v.Title = Instance.new("TextLabel")
v.SubTitle = Instance.new("TextLabel")
v.UICorner = Instance.new("UICorner")
v.UIGradient = Instance.new("UIGradient")
v.VegaXLogo = Instance.new("ImageLabel")
v.S2 = Instance.new("Frame")
v.Title_2 = Instance.new("TextLabel")
v.SubTitle_2 = Instance.new("TextLabel")
v.UICorner_2 = Instance.new("UICorner")
v.SubmitFPS = Instance.new("ImageButton")
v.UICorner_3 = Instance.new("UICorner")
v.FPSTextBox = Instance.new("TextBox")
v.UICorner_4 = Instance.new("UICorner")
v.ResetFPS = Instance.new("ImageButton")
v.UICorner_5 = Instance.new("UICorner")
v.S3 = Instance.new("Frame")
v.Title_3 = Instance.new("TextLabel")
v.SubTitle_3 = Instance.new("TextLabel")
v.UICorner_6 = Instance.new("UICorner")
v.SubmitCode = Instance.new("ImageButton")
v.UICorner_7 = Instance.new("UICorner")
v.InjectCodeTextbox = Instance.new("TextBox")
v.UICorner_8 = Instance.new("UICorner")
v.ResetCode = Instance.new("ImageButton")
v.UICorner_9 = Instance.new("UICorner")
v.S1 = Instance.new("Frame")
v.Title_4 = Instance.new("TextLabel")
v.SubTitle_4 = Instance.new("TextLabel")
v.UICorner_10 = Instance.new("UICorner")
v.AccentColorPreview = Instance.new("Frame")
v.UICorner_11 = Instance.new("UICorner")
v.SubmitAccent = Instance.new("ImageButton")
v.UICorner_12 = Instance.new("UICorner")
v.AccentTextBox = Instance.new("TextBox")
v.UICorner_13 = Instance.new("UICorner")
v.S4 = Instance.new("Frame")
v.Title_5 = Instance.new("TextLabel")
v.SubTitle_5 = Instance.new("TextLabel")
v.UICorner_14 = Instance.new("UICorner")
v.ToggleBTN = Instance.new("TextButton")
v.UICorner_15 = Instance.new("UICorner")
v.ScriptHubWindow = Instance.new("Frame")
v.WindowMainTitle_2 = Instance.new("TextLabel")
v.CloseB_2 = Instance.new("ImageButton")
v.ScrollingFrame_2 = Instance.new("ScrollingFrame")
v.S1_2 = Instance.new("Frame")
v.Execute = Instance.new("ImageButton")
v.UICorner_16 = Instance.new("UICorner")
v.UICorner_17 = Instance.new("UICorner")
v.ImageLabel = Instance.new("ImageLabel")
v.UICorner_18 = Instance.new("UICorner")
v.SubTitle_6 = Instance.new("TextLabel")
v.Title_6 = Instance.new("TextLabel")
v.UIListLayout_2 = Instance.new("UIListLayout")
v.SearchBox = Instance.new("TextBox")
v.UICorner_19 = Instance.new("UICorner")
v.SearchButton = Instance.new("ImageButton")
v.WindowSubTitle = Instance.new("TextLabel")
v.PaginationFrame = Instance.new("Frame")
v.UICorner_20 = Instance.new("UICorner")
v.LeftPage = Instance.new("ImageButton")
v.RightPage = Instance.new("ImageButton")
v.PageLabel = Instance.new("TextLabel")
v.ExecutorWindow = Instance.new("Frame")
v.ExecuteB = Instance.new("TextButton")
v.UICorner_21 = Instance.new("UICorner")
v.PasteandExecuteB = Instance.new("TextButton")
v.UICorner_22 = Instance.new("UICorner")
v.CloseB_3 = Instance.new("ImageButton")
v.ScrollingBox = Instance.new("ScrollingFrame")
v.TextBox = Instance.new("TextBox")
v.Line = Instance.new("TextLabel")
v.UICorner_23 = Instance.new("UICorner")
v.TabbingSystem = Instance.new("Frame")
v.ScriptPage = Instance.new("TextLabel")
v.NextPage = Instance.new("TextButton")
v.LastPage = Instance.new("TextButton")
v.UICorner_24 = Instance.new("UICorner")
v.EditTabName = Instance.new("ImageButton")
v.EditTabBox = Instance.new("TextBox")
v.WindowMainTitle_3 = Instance.new("TextLabel")
v.ClearB = Instance.new("TextButton")
v.UICorner_25 = Instance.new("UICorner")
v.DevModeB = Instance.new("TextButton")
v.UICorner_26 = Instance.new("UICorner")
v.SidebarFrame = Instance.new("Frame")
v.Banner = Instance.new("Frame")
v.HappyGuy = Instance.new("ImageLabel")
v.VegaXLogo_2 = Instance.new("ImageLabel")
v.TitleLabel = Instance.new("TextLabel")
v.ScrollingFrame_3 = Instance.new("ScrollingFrame")
v.UIListLayout_3 = Instance.new("UIListLayout")
v.UsernamePlace = Instance.new("Frame")
v.Title_7 = Instance.new("TextLabel")
v.Icon = Instance.new("Frame")
v.UICorner_27 = Instance.new("UICorner")
v.ProfileImage = Instance.new("ImageLabel")
v.UICorner_28 = Instance.new("UICorner")
v.Choice1 = Instance.new("Frame")
v.Title_8 = Instance.new("TextLabel")
v.C1EB = Instance.new("TextButton")
v.UICorner_29 = Instance.new("UICorner")
v.Icon_2 = Instance.new("Frame")
v.UICorner_30 = Instance.new("UICorner")
v.ImageLabel_2 = Instance.new("ImageLabel")
v.Choice2 = Instance.new("Frame")
v.Title_9 = Instance.new("TextLabel")
v.C2EB = Instance.new("TextButton")
v.UICorner_31 = Instance.new("UICorner")
v.Icon_3 = Instance.new("Frame")
v.UICorner_32 = Instance.new("UICorner")
v.ImageLabel_3 = Instance.new("ImageLabel")
v.Choice3 = Instance.new("Frame")
v.Title_10 = Instance.new("TextLabel")
v.C3EB = Instance.new("TextButton")
v.UICorner_33 = Instance.new("UICorner")
v.Icon_4 = Instance.new("Frame")
v.UICorner_34 = Instance.new("UICorner")
v.ImageLabel_4 = Instance.new("ImageLabel")
v.VegaXMenuToggleFrame = Instance.new("Frame")
v.UICorner_35 = Instance.new("UICorner")
v.VegaXMenuToggle = Instance.new("TextButton")
v.UICorner_36 = Instance.new("UICorner")
v.ImageLabel_5 = Instance.new("ImageLabel")
v.DragTouch = Instance.new("ImageLabel")
v.IntroFrame = Instance.new("Frame")
v.BackgroundFrame = Instance.new("Frame")
v.R1 = Instance.new("Frame")
v.R2 = Instance.new("Frame")
v.R3 = Instance.new("Frame")
v.R4 = Instance.new("Frame")
v.R5 = Instance.new("Frame")
v.R6 = Instance.new("Frame")
v.R7 = Instance.new("Frame")
v.R8 = Instance.new("Frame")
v.R9 = Instance.new("Frame")
v.R10 = Instance.new("Frame")
v.R11 = Instance.new("Frame")
v.R12 = Instance.new("Frame")
v.R13 = Instance.new("Frame")
v.R14 = Instance.new("Frame")
v.R15 = Instance.new("Frame")
v.R16 = Instance.new("Frame")
v.R17 = Instance.new("Frame")
v.R18 = Instance.new("Frame")
v.R19 = Instance.new("Frame")
v.R20 = Instance.new("Frame")
v.VegaXLogo_4 = Instance.new("ImageLabel")
v.ScriptListWindow = Instance.new("Frame")
v.WindowMainTitle_4 = Instance.new("TextLabel")
v.CloseB_5 = Instance.new("ImageButton")
v.ScriptListFrame = Instance.new("ScrollingFrame")
v.S1_3 = Instance.new("Frame")
v.Trash = Instance.new("ImageButton")
v.UICorner_45 = Instance.new("UICorner")
v.UICorner_46 = Instance.new("UICorner")
v.Title_11 = Instance.new("TextLabel")
v.Execute_2 = Instance.new("ImageButton")
v.UICorner_47 = Instance.new("UICorner")
v.UIListLayout_4 = Instance.new("UIListLayout")
v.WindowSubTitle_2 = Instance.new("TextLabel")

v.VegaXAndroidUI.Name = "VegaXAndroidUI"
v.VegaXAndroidUI.Parent = gethui()

v.SettingsWindow.Name = "SettingsWindow"
v.SettingsWindow.Parent = v.VegaXAndroidUI
v.SettingsWindow.AnchorPoint = Vector2.new(0, 0.5)
v.SettingsWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
v.SettingsWindow.BorderColor3 = Color3.fromRGB(30, 30, 30)
v.SettingsWindow.BorderSizePixel = 0
v.SettingsWindow.Position = UDim2.new(1, 200, 0.5, -20)
v.SettingsWindow.Size = UDim2.new(1, -200, 1, 40)

v.WindowMainTitle.Name = "WindowMainTitle"
v.WindowMainTitle.Parent = v.SettingsWindow
v.WindowMainTitle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle.BackgroundTransparency = 1.000
v.WindowMainTitle.BorderSizePixel = 0
v.WindowMainTitle.Position = UDim2.new(0, 7, 0, 52)
v.WindowMainTitle.Size = UDim2.new(0, 200, 0, 21)
v.WindowMainTitle.Font = Enum.Font.GothamBold
v.WindowMainTitle.Text = "Settings"
v.WindowMainTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle.TextSize = 18.000
v.WindowMainTitle.TextXAlignment = Enum.TextXAlignment.Left
v.WindowMainTitle.TextYAlignment = Enum.TextYAlignment.Top

v.CloseB.Name = "CloseB"
v.CloseB.Parent = v.SettingsWindow
v.CloseB.AnchorPoint = Vector2.new(1, 0)
v.CloseB.BackgroundTransparency = 1.000
v.CloseB.BorderSizePixel = 0
v.CloseB.LayoutOrder = 6
v.CloseB.Position = UDim2.new(1, -5, 0, 45)
v.CloseB.Size = UDim2.new(0, 25, 0, 25)
v.CloseB.ZIndex = 2
v.CloseB.Image = assetImg("rbxassetid://3926307971")
v.CloseB.ImageRectOffset = Vector2.new(884, 284)
v.CloseB.ImageRectSize = Vector2.new(36, 36)

v.ScrollingFrame.Parent = v.SettingsWindow
v.ScrollingFrame.Active = true
v.ScrollingFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ScrollingFrame.BackgroundTransparency = 1.000
v.ScrollingFrame.BorderSizePixel = 0
v.ScrollingFrame.Position = UDim2.new(0, 0, 0, 78)
v.ScrollingFrame.Size = UDim2.new(1, 0, 1, -78)
v.ScrollingFrame.CanvasSize = UDim2.new(0, 0, 1.5, 0)
v.ScrollingFrame.ScrollBarThickness = 0

v.UIListLayout.Parent = v.ScrollingFrame
v.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
v.UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
v.UIListLayout.Padding = UDim.new(0, 5)

v.S0.Name = "S0"
v.S0.Parent = v.ScrollingFrame
v.S0.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.S0.BorderSizePixel = 0
v.S0.Size = UDim2.new(1, -10, 0, 75)

v.Title.Name = "Title"
v.Title.Parent = v.S0
v.Title.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title.BackgroundTransparency = 1.000
v.Title.BorderSizePixel = 0
v.Title.Position = UDim2.new(0, 87, 0, 0)
v.Title.Size = UDim2.new(0.5, 0, 0.5, 0)
v.Title.Font = Enum.Font.GothamBold
v.Title.Text = "Vega X 4.0"
v.Title.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title.TextSize = 19.000
v.Title.TextXAlignment = Enum.TextXAlignment.Left
v.Title.TextYAlignment = Enum.TextYAlignment.Bottom

v.SubTitle.Name = "SubTitle"
v.SubTitle.Parent = v.S0
v.SubTitle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle.BackgroundTransparency = 1.000
v.SubTitle.BorderSizePixel = 0
v.SubTitle.Position = UDim2.new(0, 87, 0.5, 0)
v.SubTitle.Size = UDim2.new(0.5, 0, 0.5, 0)
v.SubTitle.Font = Enum.Font.Gotham
v.SubTitle.Text = "Developed by 1 F0 & Rudy"
v.SubTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle.TextSize = 14.000
v.SubTitle.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner.CornerRadius = UDim.new(0, 10)
v.UICorner.Parent = v.S0

v.UIGradient.Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(195, 57, 57)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 85, 88))}
v.UIGradient.Parent = v.S0

v.VegaXLogo.Name = "VegaXLogo"
v.VegaXLogo.Parent = v.S0
v.VegaXLogo.AnchorPoint = Vector2.new(0, 0.5)
v.VegaXLogo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.VegaXLogo.BackgroundTransparency = 1.000
v.VegaXLogo.BorderSizePixel = 0
v.VegaXLogo.Position = UDim2.new(0, 25, 0.5, 0)
v.VegaXLogo.Size = UDim2.new(0, 52, 0, 52)
v.VegaXLogo.ZIndex = 21
v.VegaXLogo.Image = assetImg("rbxassetid://15861930865")

v.S2.Name = "S2"
v.S2.Parent = v.ScrollingFrame
v.S2.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S2.BorderSizePixel = 0
v.S2.Size = UDim2.new(1, -10, 0, 75)

v.Title_2.Name = "Title"
v.Title_2.Parent = v.S2
v.Title_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_2.BackgroundTransparency = 1.000
v.Title_2.BorderSizePixel = 0
v.Title_2.Position = UDim2.new(0, 25, 0, 0)
v.Title_2.Size = UDim2.new(0.5, 0, 0.5, 0)
v.Title_2.Font = Enum.Font.GothamBold
v.Title_2.Text = "FPS Limit"
v.Title_2.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_2.TextSize = 19.000
v.Title_2.TextXAlignment = Enum.TextXAlignment.Left
v.Title_2.TextYAlignment = Enum.TextYAlignment.Bottom

v.SubTitle_2.Name = "SubTitle"
v.SubTitle_2.Parent = v.S2
v.SubTitle_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_2.BackgroundTransparency = 1.000
v.SubTitle_2.BorderSizePixel = 0
v.SubTitle_2.Position = UDim2.new(0, 25, 0.5, 0)
v.SubTitle_2.Size = UDim2.new(0.5, 0, 0.5, 0)
v.SubTitle_2.Font = Enum.Font.Gotham
v.SubTitle_2.Text = "Set Max FPS for the Game."
v.SubTitle_2.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_2.TextSize = 14.000
v.SubTitle_2.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle_2.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner_2.CornerRadius = UDim.new(0, 10)
v.UICorner_2.Parent = v.S2

v.SubmitFPS.Name = "SubmitFPS"
v.SubmitFPS.Parent = v.S2
v.SubmitFPS.AnchorPoint = Vector2.new(1, 0.5)
v.SubmitFPS.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.SubmitFPS.BorderSizePixel = 0
v.SubmitFPS.LayoutOrder = 10
v.SubmitFPS.Position = UDim2.new(1, -59, 0.5, 0)
v.SubmitFPS.Size = UDim2.new(0, 34, 0, 34)
v.SubmitFPS.ZIndex = 2
v.SubmitFPS.Image = assetImg("rbxassetid://3926305904")
v.SubmitFPS.ImageRectOffset = Vector2.new(124, 924)
v.SubmitFPS.ImageRectSize = Vector2.new(36, 36)

v.UICorner_3.CornerRadius = UDim.new(0, 10)
v.UICorner_3.Parent = v.SubmitFPS

v.FPSTextBox.Name = "FPSTextBox"
v.FPSTextBox.Parent = v.S2
v.FPSTextBox.AnchorPoint = Vector2.new(1, 0.5)
v.FPSTextBox.BackgroundColor3 = Color3.fromRGB(89, 89, 89)
v.FPSTextBox.BackgroundTransparency = 0.200
v.FPSTextBox.BorderSizePixel = 0
v.FPSTextBox.Position = UDim2.new(1, -98, 0.5, 0)
v.FPSTextBox.Size = UDim2.new(0.200000003, 0, 0, 34)
v.FPSTextBox.ClearTextOnFocus = false
v.FPSTextBox.Font = Enum.Font.Gotham
v.FPSTextBox.MultiLine = true
v.FPSTextBox.PlaceholderText = "Max FPS"
v.FPSTextBox.Text = ""
v.FPSTextBox.TextColor3 = Color3.fromRGB(220, 220, 220)
v.FPSTextBox.TextSize = 16.000

v.UICorner_4.CornerRadius = UDim.new(0, 10)
v.UICorner_4.Parent = v.FPSTextBox

v.ResetFPS.Name = "ResetFPS"
v.ResetFPS.Parent = v.S2
v.ResetFPS.AnchorPoint = Vector2.new(1, 0.5)
v.ResetFPS.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.ResetFPS.BorderSizePixel = 0
v.ResetFPS.LayoutOrder = 10
v.ResetFPS.Position = UDim2.new(1, -20, 0.5, 0)
v.ResetFPS.Size = UDim2.new(0, 34, 0, 34)
v.ResetFPS.ZIndex = 2
v.ResetFPS.Image = assetImg("rbxassetid://3926307971")
v.ResetFPS.ImageRectOffset = Vector2.new(404, 84)
v.ResetFPS.ImageRectSize = Vector2.new(36, 36)

v.UICorner_5.CornerRadius = UDim.new(0, 10)
v.UICorner_5.Parent = v.ResetFPS

v.S3.Name = "S3"
v.S3.Parent = v.ScrollingFrame
v.S3.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S3.BorderSizePixel = 0
v.S3.Size = UDim2.new(1, -10, 0, 75)

v.Title_3.Name = "Title"
v.Title_3.Parent = v.S3
v.Title_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_3.BackgroundTransparency = 1.000
v.Title_3.BorderSizePixel = 0
v.Title_3.Position = UDim2.new(0, 25, 0, 0)
v.Title_3.Size = UDim2.new(0.5, 0, 0.5, 0)
v.Title_3.Font = Enum.Font.GothamBold
v.Title_3.Text = "Dev Mode"
v.Title_3.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_3.TextSize = 19.000
v.Title_3.TextXAlignment = Enum.TextXAlignment.Left
v.Title_3.TextYAlignment = Enum.TextYAlignment.Bottom

v.SubTitle_3.Name = "SubTitle"
v.SubTitle_3.Parent = v.S3
v.SubTitle_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_3.BackgroundTransparency = 1.000
v.SubTitle_3.BorderSizePixel = 0
v.SubTitle_3.Position = UDim2.new(0, 25, 0.5, 0)
v.SubTitle_3.Size = UDim2.new(0.5, 0, 0.5, 0)
v.SubTitle_3.Font = Enum.Font.Gotham
v.SubTitle_3.Text = "Allow Vega X Cross Platform Connection with the Windows UI."
v.SubTitle_3.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_3.TextSize = 14.000
v.SubTitle_3.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle_3.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner_6.CornerRadius = UDim.new(0, 10)
v.UICorner_6.Parent = v.S3

v.SubmitCode.Name = "SubmitCode"
v.SubmitCode.Parent = v.S3
v.SubmitCode.AnchorPoint = Vector2.new(1, 0.5)
v.SubmitCode.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.SubmitCode.BorderSizePixel = 0
v.SubmitCode.LayoutOrder = 10
v.SubmitCode.Position = UDim2.new(1, -59, 0.5, 0)
v.SubmitCode.Size = UDim2.new(0, 34, 0, 34)
v.SubmitCode.ZIndex = 2
v.SubmitCode.Image = assetImg("rbxassetid://3926305904")
v.SubmitCode.ImageRectOffset = Vector2.new(124, 924)
v.SubmitCode.ImageRectSize = Vector2.new(36, 36)

v.UICorner_7.CornerRadius = UDim.new(0, 10)
v.UICorner_7.Parent = v.SubmitCode

v.InjectCodeTextbox.Name = "InjectCodeTextbox"
v.InjectCodeTextbox.Parent = v.S3
v.InjectCodeTextbox.AnchorPoint = Vector2.new(1, 0.5)
v.InjectCodeTextbox.BackgroundColor3 = Color3.fromRGB(89, 89, 89)
v.InjectCodeTextbox.BackgroundTransparency = 0.200
v.InjectCodeTextbox.BorderSizePixel = 0
v.InjectCodeTextbox.Position = UDim2.new(1, -98, 0.5, 0)
v.InjectCodeTextbox.Size = UDim2.new(0.200000003, 0, 0, 34)
v.InjectCodeTextbox.ClearTextOnFocus = false
v.InjectCodeTextbox.Font = Enum.Font.Gotham
v.InjectCodeTextbox.MultiLine = true
v.InjectCodeTextbox.PlaceholderText = "Inject Code"
v.InjectCodeTextbox.Text = ""
v.InjectCodeTextbox.TextColor3 = Color3.fromRGB(220, 220, 220)
v.InjectCodeTextbox.TextSize = 16.000

v.UICorner_8.CornerRadius = UDim.new(0, 10)
v.UICorner_8.Parent = v.InjectCodeTextbox

v.ResetCode.Name = "ResetCode"
v.ResetCode.Parent = v.S3
v.ResetCode.AnchorPoint = Vector2.new(1, 0.5)
v.ResetCode.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.ResetCode.BorderSizePixel = 0
v.ResetCode.LayoutOrder = 10
v.ResetCode.Position = UDim2.new(1, -20, 0.5, 0)
v.ResetCode.Size = UDim2.new(0, 34, 0, 34)
v.ResetCode.ZIndex = 2
v.ResetCode.Image = assetImg("rbxassetid://3926305904")
v.ResetCode.ImageRectOffset = Vector2.new(644, 724)
v.ResetCode.ImageRectSize = Vector2.new(36, 36)

v.UICorner_9.CornerRadius = UDim.new(0, 10)
v.UICorner_9.Parent = v.ResetCode

v.S1.Name = "S1"
v.S1.Parent = v.ScrollingFrame
v.S1.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S1.BorderSizePixel = 0
v.S1.Size = UDim2.new(1, -10, 0, 75)

v.Title_4.Name = "Title"
v.Title_4.Parent = v.S1
v.Title_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_4.BackgroundTransparency = 1.000
v.Title_4.BorderSizePixel = 0
v.Title_4.Position = UDim2.new(0, 25, 0, 0)
v.Title_4.Size = UDim2.new(0.5, 0, 0.5, 0)
v.Title_4.Font = Enum.Font.GothamBold
v.Title_4.Text = "Change UI Accent Color"
v.Title_4.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_4.TextSize = 19.000
v.Title_4.TextXAlignment = Enum.TextXAlignment.Left
v.Title_4.TextYAlignment = Enum.TextYAlignment.Bottom

v.SubTitle_4.Name = "SubTitle"
v.SubTitle_4.Parent = v.S1
v.SubTitle_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_4.BackgroundTransparency = 1.000
v.SubTitle_4.BorderSizePixel = 0
v.SubTitle_4.Position = UDim2.new(0, 25, 0.5, 0)
v.SubTitle_4.Size = UDim2.new(0.5, 0, 0.5, 0)
v.SubTitle_4.Font = Enum.Font.Gotham
v.SubTitle_4.Text = "Change Vega X  Button Colors."
v.SubTitle_4.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_4.TextSize = 14.000
v.SubTitle_4.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle_4.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner_10.CornerRadius = UDim.new(0, 10)
v.UICorner_10.Parent = v.S1

v.AccentColorPreview.Name = "AccentColorPreview"
v.AccentColorPreview.Parent = v.S1
v.AccentColorPreview.AnchorPoint = Vector2.new(1, 0.5)
v.AccentColorPreview.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.AccentColorPreview.Position = UDim2.new(1, -20, 0.5, 0)
v.AccentColorPreview.Size = UDim2.new(0, 34, 0, 34)

v.UICorner_11.CornerRadius = UDim.new(0, 10)
v.UICorner_11.Parent = v.AccentColorPreview

v.SubmitAccent.Name = "SubmitAccent"
v.SubmitAccent.Parent = v.S1
v.SubmitAccent.AnchorPoint = Vector2.new(1, 0.5)
v.SubmitAccent.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.SubmitAccent.BorderSizePixel = 0
v.SubmitAccent.LayoutOrder = 10
v.SubmitAccent.Position = UDim2.new(1, -59, 0.5, 0)
v.SubmitAccent.Size = UDim2.new(0, 34, 0, 34)
v.SubmitAccent.ZIndex = 2
v.SubmitAccent.Image = assetImg("rbxassetid://3926305904")
v.SubmitAccent.ImageRectOffset = Vector2.new(124, 924)
v.SubmitAccent.ImageRectSize = Vector2.new(36, 36)

v.UICorner_12.CornerRadius = UDim.new(0, 10)
v.UICorner_12.Parent = v.SubmitAccent

v.AccentTextBox.Name = "AccentTextBox"
v.AccentTextBox.Parent = v.S1
v.AccentTextBox.AnchorPoint = Vector2.new(1, 0.5)
v.AccentTextBox.BackgroundColor3 = Color3.fromRGB(89, 89, 89)
v.AccentTextBox.BackgroundTransparency = 0.200
v.AccentTextBox.BorderSizePixel = 0
v.AccentTextBox.Position = UDim2.new(1, -98, 0.5, 0)
v.AccentTextBox.Size = UDim2.new(0.200000003, 0, 0, 34)
v.AccentTextBox.ClearTextOnFocus = false
v.AccentTextBox.Font = Enum.Font.Gotham
v.AccentTextBox.MultiLine = true
v.AccentTextBox.PlaceholderText = "Hex Value"
v.AccentTextBox.Text = ""
v.AccentTextBox.TextColor3 = Color3.fromRGB(220, 220, 220)
v.AccentTextBox.TextSize = 16.000

v.UICorner_13.CornerRadius = UDim.new(0, 10)
v.UICorner_13.Parent = v.AccentTextBox

v.S4.Name = "S4"
v.S4.Parent = v.ScrollingFrame
v.S4.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S4.BorderSizePixel = 0
v.S4.Size = UDim2.new(1, -10, 0, 75)
v.S4.Visible = false

v.Title_5.Name = "Title"
v.Title_5.Parent = v.S4
v.Title_5.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_5.BackgroundTransparency = 1.000
v.Title_5.BorderSizePixel = 0
v.Title_5.Position = UDim2.new(0, 25, 0, 0)
v.Title_5.Size = UDim2.new(0.5, 0, 0.5, 0)
v.Title_5.Font = Enum.Font.GothamBold
v.Title_5.Text = "禁用介绍动画"
v.Title_5.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_5.TextSize = 19.000
v.Title_5.TextXAlignment = Enum.TextXAlignment.Left
v.Title_5.TextYAlignment = Enum.TextYAlignment.Bottom

v.SubTitle_5.Name = "SubTitle"
v.SubTitle_5.Parent = v.S4
v.SubTitle_5.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_5.BackgroundTransparency = 1.000
v.SubTitle_5.BorderSizePixel = 0
v.SubTitle_5.Position = UDim2.new(0, 25, 0.5, 0)
v.SubTitle_5.Size = UDim2.new(0.5, 0, 0.5, 0)
v.SubTitle_5.Font = Enum.Font.Gotham
v.SubTitle_5.Text = "立即跳转到 Vega X"
v.SubTitle_5.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_5.TextSize = 14.000
v.SubTitle_5.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle_5.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner_14.CornerRadius = UDim.new(0, 10)
v.UICorner_14.Parent = v.S4

v.ToggleBTN.Name = "ToggleBTN"
v.ToggleBTN.Parent = v.S4
v.ToggleBTN.AnchorPoint = Vector2.new(1, 0.5)
v.ToggleBTN.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.ToggleBTN.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.ToggleBTN.BorderSizePixel = 0
v.ToggleBTN.Position = UDim2.new(1, -20, 0.5, 0)
v.ToggleBTN.Size = UDim2.new(0, 34, 0, 34)
v.ToggleBTN.Font = Enum.Font.SourceSans
v.ToggleBTN.Text = ""
v.ToggleBTN.TextColor3 = Color3.fromRGB(0, 0, 0)
v.ToggleBTN.TextSize = 14.000

v.UICorner_15.CornerRadius = UDim.new(0, 10)
v.UICorner_15.Parent = v.ToggleBTN

v.ScriptHubWindow.Name = "ScriptHubWindow"
v.ScriptHubWindow.Parent = v.VegaXAndroidUI
v.ScriptHubWindow.AnchorPoint = Vector2.new(0, 0.5)
v.ScriptHubWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
v.ScriptHubWindow.BorderColor3 = Color3.fromRGB(30, 30, 30)
v.ScriptHubWindow.BorderSizePixel = 0
v.ScriptHubWindow.Position = UDim2.new(1, 200, 0.5, -20)
v.ScriptHubWindow.Size = UDim2.new(1, -200, 1, 40)

v.WindowMainTitle_2.Name = "WindowMainTitle"
v.WindowMainTitle_2.Parent = v.ScriptHubWindow
v.WindowMainTitle_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_2.BackgroundTransparency = 1.000
v.WindowMainTitle_2.BorderSizePixel = 0
v.WindowMainTitle_2.Position = UDim2.new(0, 7, 0, 52)
v.WindowMainTitle_2.Size = UDim2.new(0, 309, 0, 21)
v.WindowMainTitle_2.Font = Enum.Font.GothamBold
v.WindowMainTitle_2.Text = "Script Hub"
v.WindowMainTitle_2.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_2.TextSize = 18.000
v.WindowMainTitle_2.TextXAlignment = Enum.TextXAlignment.Left
v.WindowMainTitle_2.TextYAlignment = Enum.TextYAlignment.Top

v.CloseB_2.Name = "CloseB"
v.CloseB_2.Parent = v.ScriptHubWindow
v.CloseB_2.AnchorPoint = Vector2.new(1, 0)
v.CloseB_2.BackgroundTransparency = 1.000
v.CloseB_2.BorderSizePixel = 0
v.CloseB_2.LayoutOrder = 6
v.CloseB_2.Position = UDim2.new(1, -5, 0, 45)
v.CloseB_2.Size = UDim2.new(0, 25, 0, 25)
v.CloseB_2.ZIndex = 2
v.CloseB_2.Image = assetImg("rbxassetid://3926307971")
v.CloseB_2.ImageRectOffset = Vector2.new(884, 284)
v.CloseB_2.ImageRectSize = Vector2.new(36, 36)

v.ScrollingFrame_2.Parent = v.ScriptHubWindow
v.ScrollingFrame_2.Active = true
v.ScrollingFrame_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ScrollingFrame_2.BackgroundTransparency = 1.000
v.ScrollingFrame_2.BorderSizePixel = 0
v.ScrollingFrame_2.Position = UDim2.new(0, 0, 0, 136)
v.ScrollingFrame_2.Size = UDim2.new(1, 0, 1, -126)
v.ScrollingFrame_2.CanvasSize = UDim2.new(0, 0, 1, 0)
v.ScrollingFrame_2.ScrollBarThickness = 0

v.S1_2.Name = "S1"
v.S1_2.Parent = v.ScrollingFrame_2
v.S1_2.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S1_2.BorderSizePixel = 0
v.S1_2.Size = UDim2.new(1, -10, 0, 80)
v.S1_2.Visible = false

v.Execute.Name = "Execute"
v.Execute.Parent = v.S1_2
v.Execute.AnchorPoint = Vector2.new(1, 0.5)
v.Execute.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.Execute.BackgroundTransparency = 0.400
v.Execute.BorderSizePixel = 0
v.Execute.LayoutOrder = 10
v.Execute.Position = UDim2.new(1, -23, 0.5, 0)
v.Execute.Size = UDim2.new(0, 34, 0, 34)
v.Execute.ZIndex = 2
v.Execute.Image = assetImg("rbxassetid://3926307971")
v.Execute.ImageRectOffset = Vector2.new(764, 244)
v.Execute.ImageRectSize = Vector2.new(36, 36)

v.UICorner_16.CornerRadius = UDim.new(0, 10)
v.UICorner_16.Parent = v.Execute

v.UICorner_17.CornerRadius = UDim.new(0, 10)
v.UICorner_17.Parent = v.S1_2

v.ImageLabel.Parent = v.S1_2
v.ImageLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ImageLabel.BackgroundTransparency = 1.000
v.ImageLabel.BorderSizePixel = 0
v.ImageLabel.Size = UDim2.new(1, 0, 1, 0)
v.ImageLabel.Image = assetImg("rbxassetid://11716682263")
v.ImageLabel.ScaleType = Enum.ScaleType.Crop

v.UICorner_18.CornerRadius = UDim.new(0, 10)
v.UICorner_18.Parent = v.ImageLabel

v.SubTitle_6.Name = "SubTitle"
v.SubTitle_6.Parent = v.S1_2
v.SubTitle_6.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_6.BackgroundTransparency = 1.000
v.SubTitle_6.BorderSizePixel = 0
v.SubTitle_6.Position = UDim2.new(0, 25, 0.5, 0)
v.SubTitle_6.Size = UDim2.new(1, -93, 0.5, 0)
v.SubTitle_6.Font = Enum.Font.Gotham
v.SubTitle_6.Text = "MM2 Aim Trainer 🎯 "
v.SubTitle_6.TextColor3 = Color3.fromRGB(255, 255, 255)
v.SubTitle_6.TextSize = 14.000
v.SubTitle_6.TextXAlignment = Enum.TextXAlignment.Left
v.SubTitle_6.TextYAlignment = Enum.TextYAlignment.Top

v.Title_6.Name = "Title"
v.Title_6.Parent = v.S1_2
v.Title_6.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_6.BackgroundTransparency = 1.000
v.Title_6.BorderSizePixel = 0
v.Title_6.Position = UDim2.new(0, 25, 0, 0)
v.Title_6.Size = UDim2.new(1, -93, 0.5, 0)
v.Title_6.Font = Enum.Font.GothamBold
v.Title_6.Text = "Silent"
v.Title_6.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_6.TextSize = 19.000
v.Title_6.TextXAlignment = Enum.TextXAlignment.Left
v.Title_6.TextYAlignment = Enum.TextYAlignment.Bottom

v.UIListLayout_2.Parent = v.ScrollingFrame_2
v.UIListLayout_2.HorizontalAlignment = Enum.HorizontalAlignment.Center
v.UIListLayout_2.SortOrder = Enum.SortOrder.LayoutOrder
v.UIListLayout_2.Padding = UDim.new(0, 5)

v.SearchBox.Name = "SearchBox"
v.SearchBox.Parent = v.ScriptHubWindow
v.SearchBox.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.SearchBox.BorderSizePixel = 0
v.SearchBox.Position = UDim2.new(0, 5, 0, 91)
v.SearchBox.Size = UDim2.new(1, -115, 0, 40)
v.SearchBox.Font = Enum.Font.Gotham
v.SearchBox.PlaceholderText = "Search for a Script Here"
v.SearchBox.Text = ""
v.SearchBox.TextColor3 = Color3.fromRGB(220, 220, 220)
v.SearchBox.TextSize = 14.000
v.SearchBox.TextXAlignment = Enum.TextXAlignment.Left

v.UICorner_19.CornerRadius = UDim.new(0, 10)
v.UICorner_19.Parent = v.SearchBox

v.SearchButton.Name = "SearchButton"
v.SearchButton.Parent = v.ScriptHubWindow
v.SearchButton.AnchorPoint = Vector2.new(1, 0)
v.SearchButton.BackgroundTransparency = 1.000
v.SearchButton.LayoutOrder = 1
v.SearchButton.Position = UDim2.new(1, -115, 0, 99)
v.SearchButton.Size = UDim2.new(0, 25, 0, 25)
v.SearchButton.ZIndex = 2
v.SearchButton.AutoButtonColor = false
v.SearchButton.Image = assetImg("rbxassetid://3926305904")
v.SearchButton.ImageRectOffset = Vector2.new(964, 324)
v.SearchButton.ImageRectSize = Vector2.new(36, 36)

v.WindowSubTitle.Name = "WindowSubTitle"
v.WindowSubTitle.Parent = v.ScriptHubWindow
v.WindowSubTitle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowSubTitle.BackgroundTransparency = 1.000
v.WindowSubTitle.BorderSizePixel = 0
v.WindowSubTitle.Position = UDim2.new(0, 7, 0, 72)
v.WindowSubTitle.Size = UDim2.new(0, 309, 0, 14)
v.WindowSubTitle.Font = Enum.Font.Gotham
v.WindowSubTitle.Text = "Powered by ScriptBlox, Aggregation System by Zyrex, Modified by Rudy."
v.WindowSubTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowSubTitle.TextSize = 12.000
v.WindowSubTitle.TextXAlignment = Enum.TextXAlignment.Left
v.WindowSubTitle.TextYAlignment = Enum.TextYAlignment.Top

v.PaginationFrame.Name = "PaginationFrame"
v.PaginationFrame.Parent = v.ScriptHubWindow
v.PaginationFrame.AnchorPoint = Vector2.new(1, 0)
v.PaginationFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.PaginationFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.PaginationFrame.BorderSizePixel = 0
v.PaginationFrame.Position = UDim2.new(1, -5, 0, 91)
v.PaginationFrame.Size = UDim2.new(0, 100, 0, 40)

v.UICorner_20.CornerRadius = UDim.new(0, 10)
v.UICorner_20.Parent = v.PaginationFrame

v.LeftPage.Name = "LeftPage"
v.LeftPage.Parent = v.PaginationFrame
v.LeftPage.BackgroundTransparency = 1.000
v.LeftPage.LayoutOrder = 5
v.LeftPage.Rotation = 180.000
v.LeftPage.Size = UDim2.new(0, 25, 1, 0)
v.LeftPage.ZIndex = 2
v.LeftPage.Image = assetImg("rbxassetid://3926307971")
v.LeftPage.ImageRectOffset = Vector2.new(764, 244)
v.LeftPage.ImageRectSize = Vector2.new(36, 36)
v.LeftPage.ScaleType = Enum.ScaleType.Fit

v.RightPage.Name = "RightPage"
v.RightPage.Parent = v.PaginationFrame
v.RightPage.AnchorPoint = Vector2.new(1, 0)
v.RightPage.BackgroundTransparency = 1.000
v.RightPage.LayoutOrder = 5
v.RightPage.Position = UDim2.new(1, 0, 0, 0)
v.RightPage.Size = UDim2.new(0, 25, 1, 0)
v.RightPage.ZIndex = 2
v.RightPage.Image = assetImg("rbxassetid://3926307971")
v.RightPage.ImageRectOffset = Vector2.new(764, 244)
v.RightPage.ImageRectSize = Vector2.new(36, 36)
v.RightPage.ScaleType = Enum.ScaleType.Fit

v.PageLabel.Name = "PageLabel"
v.PageLabel.Parent = v.PaginationFrame
v.PageLabel.AnchorPoint = Vector2.new(0.5, 0)
v.PageLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.PageLabel.BackgroundTransparency = 1.000
v.PageLabel.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.PageLabel.BorderSizePixel = 0
v.PageLabel.Position = UDim2.new(0.5, 0, 0, 0)
v.PageLabel.Size = UDim2.new(1, -50, 1, 0)
v.PageLabel.Font = Enum.Font.Gotham
v.PageLabel.Text = "1"
v.PageLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
v.PageLabel.TextSize = 14.000

v.ExecutorWindow.Name = "ExecutorWindow"
v.ExecutorWindow.Parent = v.VegaXAndroidUI
v.ExecutorWindow.AnchorPoint = Vector2.new(0, 0.5)
v.ExecutorWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
v.ExecutorWindow.BackgroundTransparency = 0.400
v.ExecutorWindow.BorderColor3 = Color3.fromRGB(30, 30, 30)
v.ExecutorWindow.BorderSizePixel = 0
v.ExecutorWindow.Position = UDim2.new(1, 200, 0.5, -20)
v.ExecutorWindow.Size = UDim2.new(1, -200, 1, 40)

v.ExecuteB.Name = "ExecuteB"
v.ExecuteB.Parent = v.ExecutorWindow
v.ExecuteB.Active = false
v.ExecuteB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.ExecuteB.BorderSizePixel = 0
v.ExecuteB.Position = UDim2.new(0, 5, 0, 78)
v.ExecuteB.Size = UDim2.new(0, 80, 0, 30)
v.ExecuteB.Font = Enum.Font.GothamBold
v.ExecuteB.Text = "Execute"
v.ExecuteB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.ExecuteB.TextSize = 14.000

v.UICorner_21.CornerRadius = UDim.new(0, 4)
v.UICorner_21.Parent = v.ExecuteB

v.PasteandExecuteB.Name = "PasteandExecuteB"
v.PasteandExecuteB.Parent = v.ExecutorWindow
v.PasteandExecuteB.Active = false
v.PasteandExecuteB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.PasteandExecuteB.BackgroundTransparency = 0.300
v.PasteandExecuteB.BorderSizePixel = 0
v.PasteandExecuteB.Position = UDim2.new(0, 90, 0, 78)
v.PasteandExecuteB.Size = UDim2.new(0, 140, 0, 30)
v.PasteandExecuteB.Font = Enum.Font.GothamBold
v.PasteandExecuteB.Text = "Paste and Execute"
v.PasteandExecuteB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.PasteandExecuteB.TextSize = 14.000

v.UICorner_22.CornerRadius = UDim.new(0, 4)
v.UICorner_22.Parent = v.PasteandExecuteB

v.CloseB_3.Name = "CloseB"
v.CloseB_3.Parent = v.ExecutorWindow
v.CloseB_3.AnchorPoint = Vector2.new(1, 0)
v.CloseB_3.BackgroundTransparency = 1.000
v.CloseB_3.BorderSizePixel = 0
v.CloseB_3.LayoutOrder = 6
v.CloseB_3.Position = UDim2.new(1, -5, 0, 45)
v.CloseB_3.Size = UDim2.new(0, 25, 0, 25)
v.CloseB_3.ZIndex = 2
v.CloseB_3.Image = assetImg("rbxassetid://3926307971")
v.CloseB_3.ImageRectOffset = Vector2.new(884, 284)
v.CloseB_3.ImageRectSize = Vector2.new(36, 36)

v.ScrollingBox.Name = "ScrollingBox"
v.ScrollingBox.Parent = v.ExecutorWindow
v.ScrollingBox.Active = true
v.ScrollingBox.AnchorPoint = Vector2.new(0.5, 1)
v.ScrollingBox.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
v.ScrollingBox.BackgroundTransparency = 0.200
v.ScrollingBox.BorderSizePixel = 0
v.ScrollingBox.Position = UDim2.new(0.5, 0, 1, -5)
v.ScrollingBox.Size = UDim2.new(1, -10, 1, -153)
v.ScrollingBox.CanvasSize = UDim2.new(0, 0, 0, 0)
v.ScrollingBox.ScrollBarThickness = 2

v.TextBox.Parent = v.ScrollingBox
v.TextBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.TextBox.BackgroundTransparency = 1.000
v.TextBox.Position = UDim2.new(0, 30, 0, 0)
v.TextBox.Size = UDim2.new(1, -30, 1, 0)
v.TextBox.ZIndex = 4
v.TextBox.ClearTextOnFocus = false
v.TextBox.Font = Enum.Font.Code
v.TextBox.MultiLine = true
v.TextBox.Text = ""
v.TextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
v.TextBox.TextSize = 16.000
v.TextBox.TextWrapped = true
v.TextBox.TextXAlignment = Enum.TextXAlignment.Left
v.TextBox.TextYAlignment = Enum.TextYAlignment.Top

v.Line.Name = "Line"
v.Line.Parent = v.ScrollingBox
v.Line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Line.BackgroundTransparency = 1.000
v.Line.BorderColor3 = Color3.fromRGB(27, 42, 53)
v.Line.BorderSizePixel = 0
v.Line.Size = UDim2.new(0, 27, 1, 0)
v.Line.ZIndex = 4
v.Line.Font = Enum.Font.Code
v.Line.Text = "1  "
v.Line.TextColor3 = Color3.fromRGB(203, 203, 203)
v.Line.TextSize = 16.000
v.Line.TextWrapped = true
v.Line.TextYAlignment = Enum.TextYAlignment.Top

v.UICorner_23.CornerRadius = UDim.new(0, 5)
v.UICorner_23.Parent = v.ScrollingBox

v.TabbingSystem.Name = "TabbingSystem"
v.TabbingSystem.Parent = v.ExecutorWindow
v.TabbingSystem.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.TabbingSystem.Position = UDim2.new(0, 5, 0, 113)
v.TabbingSystem.Size = UDim2.new(0, 224, 0, 30)

v.ScriptPage.Name = "ScriptPage"
v.ScriptPage.Parent = v.TabbingSystem
v.ScriptPage.BackgroundColor3 = Color3.fromRGB(24, 144, 255)
v.ScriptPage.BackgroundTransparency = 1.000
v.ScriptPage.BorderSizePixel = 0
v.ScriptPage.Position = UDim2.new(0, 5, 0, 0)
v.ScriptPage.Size = UDim2.new(1, -70, 1, 0)
v.ScriptPage.Font = Enum.Font.Gotham
v.ScriptPage.Text = "Script 1"
v.ScriptPage.TextColor3 = Color3.fromRGB(255, 255, 255)
v.ScriptPage.TextSize = 14.000
v.ScriptPage.TextWrapped = true
v.ScriptPage.TextXAlignment = Enum.TextXAlignment.Left

v.NextPage.Name = "NextPage"
v.NextPage.Parent = v.TabbingSystem
v.NextPage.Active = false
v.NextPage.AnchorPoint = Vector2.new(1, 0)
v.NextPage.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.NextPage.BackgroundTransparency = 1.000
v.NextPage.BorderSizePixel = 0
v.NextPage.Position = UDim2.new(1, 0, 0, 0)
v.NextPage.Size = UDim2.new(0, 20, 0, 30)
v.NextPage.Font = Enum.Font.GothamBold
v.NextPage.Text = ">"
v.NextPage.TextColor3 = Color3.fromRGB(255, 255, 255)
v.NextPage.TextSize = 14.000

v.LastPage.Name = "LastPage"
v.LastPage.Parent = v.TabbingSystem
v.LastPage.Active = false
v.LastPage.AnchorPoint = Vector2.new(1, 0)
v.LastPage.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.LastPage.BackgroundTransparency = 1.000
v.LastPage.BorderSizePixel = 0
v.LastPage.Position = UDim2.new(1, -20, 0, 0)
v.LastPage.Size = UDim2.new(0, 20, 0, 30)
v.LastPage.Font = Enum.Font.GothamBold
v.LastPage.Text = "<"
v.LastPage.TextColor3 = Color3.fromRGB(255, 255, 255)
v.LastPage.TextSize = 14.000

v.UICorner_24.CornerRadius = UDim.new(0, 4)
v.UICorner_24.Parent = v.TabbingSystem

v.EditTabName.Name = "EditTabName"
v.EditTabName.Parent = v.TabbingSystem
v.EditTabName.AnchorPoint = Vector2.new(1, 0)
v.EditTabName.BackgroundTransparency = 1.000
v.EditTabName.Position = UDim2.new(1, -40, 0, 0)
v.EditTabName.Size = UDim2.new(0, 20, 0, 30)
v.EditTabName.ZIndex = 2
v.EditTabName.Image = assetImg("rbxassetid://3926305904")
v.EditTabName.ImageRectOffset = Vector2.new(924, 364)
v.EditTabName.ImageRectSize = Vector2.new(36, 36)
v.EditTabName.ScaleType = Enum.ScaleType.Fit

v.EditTabBox.Name = "EditTabBox"
v.EditTabBox.Parent = v.TabbingSystem
v.EditTabBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.EditTabBox.BackgroundTransparency = 1.000
v.EditTabBox.BorderSizePixel = 0
v.EditTabBox.Position = UDim2.new(0, 5, 0, 0)
v.EditTabBox.Size = UDim2.new(1, -70, 1, 0)
v.EditTabBox.Visible = false
v.EditTabBox.Font = Enum.Font.Gotham
v.EditTabBox.PlaceholderColor3 = Color3.fromRGB(230, 230, 230)
v.EditTabBox.PlaceholderText = "Place New Name Here"
v.EditTabBox.Text = ""
v.EditTabBox.TextColor3 = Color3.fromRGB(255, 255, 255)
v.EditTabBox.TextSize = 14.000
v.EditTabBox.TextWrapped = true
v.EditTabBox.TextXAlignment = Enum.TextXAlignment.Left

v.WindowMainTitle_3.Name = "WindowMainTitle"
v.WindowMainTitle_3.Parent = v.ExecutorWindow
v.WindowMainTitle_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_3.BackgroundTransparency = 1.000
v.WindowMainTitle_3.BorderSizePixel = 0
v.WindowMainTitle_3.Position = UDim2.new(0, 7, 0, 52)
v.WindowMainTitle_3.Size = UDim2.new(0, 200, 0, 21)
v.WindowMainTitle_3.Font = Enum.Font.GothamBold
v.WindowMainTitle_3.Text = "Executor"
v.WindowMainTitle_3.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_3.TextSize = 18.000
v.WindowMainTitle_3.TextXAlignment = Enum.TextXAlignment.Left
v.WindowMainTitle_3.TextYAlignment = Enum.TextYAlignment.Top

v.ClearB.Name = "ClearB"
v.ClearB.Parent = v.ExecutorWindow
v.ClearB.Active = false
v.ClearB.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.ClearB.BorderSizePixel = 0
v.ClearB.Position = UDim2.new(0, 325, 0, 78)
v.ClearB.Size = UDim2.new(0, 50, 0, 30)
v.ClearB.Font = Enum.Font.GothamBold
v.ClearB.Text = "Clear"
v.ClearB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.ClearB.TextSize = 14.000

v.UICorner_25.CornerRadius = UDim.new(0, 4)
v.UICorner_25.Parent = v.ClearB

v.DevModeB.Name = "DevModeB"
v.DevModeB.Parent = v.ExecutorWindow
v.DevModeB.Active = false
v.DevModeB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.DevModeB.BackgroundTransparency = 0.300
v.DevModeB.BorderSizePixel = 0
v.DevModeB.Position = UDim2.new(0, 235, 0, 78)
v.DevModeB.Size = UDim2.new(0, 85, 0, 30)
v.DevModeB.Font = Enum.Font.GothamBold
v.DevModeB.Text = "Dev Mode"
v.DevModeB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.DevModeB.TextSize = 14.000

v.UICorner_26.CornerRadius = UDim.new(0, 4)
v.UICorner_26.Parent = v.DevModeB

v.SidebarFrame.Name = "SidebarFrame"
v.SidebarFrame.Parent = v.VegaXAndroidUI
v.SidebarFrame.AnchorPoint = Vector2.new(0, 0.5)
v.SidebarFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
v.SidebarFrame.BorderSizePixel = 0
v.SidebarFrame.Position = UDim2.new(0, -200, 0.5, 0)
v.SidebarFrame.Size = UDim2.new(0, 200, 1, 0)

v.Banner.Name = "Banner"
v.Banner.Parent = v.SidebarFrame
v.Banner.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.Banner.BorderSizePixel = 0
v.Banner.Position = UDim2.new(0, 0, 0, -40)
v.Banner.Size = UDim2.new(1, 0, 0, 190)

v.HappyGuy.Name = "HappyGuy"
v.HappyGuy.Parent = v.Banner
v.HappyGuy.AnchorPoint = Vector2.new(0.5, 1)
v.HappyGuy.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.HappyGuy.BackgroundTransparency = 1.000
v.HappyGuy.BorderSizePixel = 0
v.HappyGuy.Position = UDim2.new(0.5, 0, 1, 0)
v.HappyGuy.Size = UDim2.new(1, 0, 1, -90)
v.HappyGuy.Image = assetImg("rbxassetid://13329667664")
v.HappyGuy.ImageTransparency = 0.500
v.HappyGuy.ScaleType = Enum.ScaleType.Fit

v.VegaXLogo_2.Name = "VegaXLogo"
v.VegaXLogo_2.Parent = v.Banner
v.VegaXLogo_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.VegaXLogo_2.BackgroundTransparency = 1.000
v.VegaXLogo_2.BorderSizePixel = 0
v.VegaXLogo_2.Position = UDim2.new(0, 10, 0, 50)
v.VegaXLogo_2.Size = UDim2.new(0, 25, 0, 25)
v.VegaXLogo_2.Image = assetImg("rbxassetid://15861930865")

v.TitleLabel.Name = "TitleLabel"
v.TitleLabel.Parent = v.Banner
v.TitleLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.TitleLabel.BackgroundTransparency = 1.000
v.TitleLabel.BorderSizePixel = 0
v.TitleLabel.Position = UDim2.new(0, 40, 0, 50)
v.TitleLabel.Size = UDim2.new(0, 150, 0, 25)
v.TitleLabel.Font = Enum.Font.GothamBold
v.TitleLabel.Text = "Vega X 4.0.6"
v.TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
v.TitleLabel.TextSize = 12.000
v.TitleLabel.TextXAlignment = Enum.TextXAlignment.Left

v.ScrollingFrame_3.Parent = v.SidebarFrame
v.ScrollingFrame_3.Active = true
v.ScrollingFrame_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ScrollingFrame_3.BackgroundTransparency = 1.000
v.ScrollingFrame_3.BorderSizePixel = 0
v.ScrollingFrame_3.Position = UDim2.new(0, 0, 0, 150)
v.ScrollingFrame_3.Size = UDim2.new(1, 0, 1, -150)
v.ScrollingFrame_3.CanvasSize = UDim2.new(0, 0, 1.5, 0)
v.ScrollingFrame_3.ScrollBarThickness = 0

v.UIListLayout_3.Parent = v.ScrollingFrame_3
v.UIListLayout_3.HorizontalAlignment = Enum.HorizontalAlignment.Center
v.UIListLayout_3.SortOrder = Enum.SortOrder.LayoutOrder
v.UIListLayout_3.Padding = UDim.new(0, 2)

v.UsernamePlace.Name = "UsernamePlace"
v.UsernamePlace.Parent = v.ScrollingFrame_3
v.UsernamePlace.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.UsernamePlace.BorderSizePixel = 0
v.UsernamePlace.Position = UDim2.new(0, 0, 1, -10)
v.UsernamePlace.Size = UDim2.new(1, 0, 0, 62)

v.Title_7.Name = "Title"
v.Title_7.Parent = v.UsernamePlace
v.Title_7.AnchorPoint = Vector2.new(0, 0.5)
v.Title_7.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_7.BackgroundTransparency = 1.000
v.Title_7.BorderSizePixel = 0
v.Title_7.Position = UDim2.new(0, 62, 0.5, 0)
v.Title_7.Size = UDim2.new(0.639999986, 0, 1, -20)
v.Title_7.Font = Enum.Font.Gotham
v.Title_7.Text = "Hello!"
v.Title_7.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_7.TextSize = 14.000
v.Title_7.TextWrapped = true
v.Title_7.TextXAlignment = Enum.TextXAlignment.Left

v.Icon.Name = "Icon"
v.Icon.Parent = v.UsernamePlace
v.Icon.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.Icon.BorderSizePixel = 0
v.Icon.Position = UDim2.new(0, 10, 0, 10)
v.Icon.Size = UDim2.new(0, 42, 0, 42)

v.UICorner_27.CornerRadius = UDim.new(0, 10)
v.UICorner_27.Parent = v.Icon

v.ProfileImage.Name = "ProfileImage"
v.ProfileImage.Parent = v.Icon
v.ProfileImage.AnchorPoint = Vector2.new(0.5, 0.5)
v.ProfileImage.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ProfileImage.BackgroundTransparency = 1.000
v.ProfileImage.BorderSizePixel = 0
v.ProfileImage.Position = UDim2.new(0.5, 0, 0.5, 0)
v.ProfileImage.Size = UDim2.new(1, 0, 1, 0)

v.UICorner_28.CornerRadius = UDim.new(0, 10)
v.UICorner_28.Parent = v.ProfileImage

v.Choice1.Name = "Choice1"
v.Choice1.Parent = v.ScrollingFrame_3
v.Choice1.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.Choice1.BorderSizePixel = 0
v.Choice1.Size = UDim2.new(1, 0, 0, 100)

v.Title_8.Name = "Title"
v.Title_8.Parent = v.Choice1
v.Title_8.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_8.BackgroundTransparency = 1.000
v.Title_8.BorderSizePixel = 0
v.Title_8.Position = UDim2.new(0, 62, 0, 10)
v.Title_8.Size = UDim2.new(0.529999971, 0, 0.209999993, 20)
v.Title_8.Font = Enum.Font.Gotham
v.Title_8.Text = "Executor"
v.Title_8.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_8.TextSize = 14.000
v.Title_8.TextWrapped = true
v.Title_8.TextXAlignment = Enum.TextXAlignment.Left

v.C1EB.Name = "C1EB"
v.C1EB.Parent = v.Choice1
v.C1EB.AnchorPoint = Vector2.new(0.5, 1)
v.C1EB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.C1EB.BorderSizePixel = 0
v.C1EB.Position = UDim2.new(0.5, 0, 1, -10)
v.C1EB.Size = UDim2.new(1, -20, 0, 30)
v.C1EB.Font = Enum.Font.GothamBold
v.C1EB.Text = "Open"
v.C1EB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.C1EB.TextSize = 14.000

v.UICorner_29.CornerRadius = UDim.new(0, 4)
v.UICorner_29.Parent = v.C1EB

v.Icon_2.Name = "Icon"
v.Icon_2.Parent = v.Choice1
v.Icon_2.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.Icon_2.BorderSizePixel = 0
v.Icon_2.Position = UDim2.new(0, 10, 0, 10)
v.Icon_2.Size = UDim2.new(0, 42, 0, 42)

v.UICorner_30.CornerRadius = UDim.new(0, 10)
v.UICorner_30.Parent = v.Icon_2

v.ImageLabel_2.Parent = v.Icon_2
v.ImageLabel_2.AnchorPoint = Vector2.new(0.5, 0.5)
v.ImageLabel_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ImageLabel_2.BackgroundTransparency = 1.000
v.ImageLabel_2.BorderSizePixel = 0
v.ImageLabel_2.Position = UDim2.new(0.5, 0, 0.5, 0)
v.ImageLabel_2.Size = UDim2.new(0.800000012, 0, 0.800000012, 0)
v.ImageLabel_2.Image = assetImg("rbxassetid://3926307971")
v.ImageLabel_2.ImageRectOffset = Vector2.new(764, 244)
v.ImageLabel_2.ImageRectSize = Vector2.new(36, 36)

v.Choice2.Name = "Choice2"
v.Choice2.Parent = v.ScrollingFrame_3
v.Choice2.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.Choice2.BorderSizePixel = 0
v.Choice2.Size = UDim2.new(1, 0, 0, 100)

v.Title_9.Name = "Title"
v.Title_9.Parent = v.Choice2
v.Title_9.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_9.BackgroundTransparency = 1.000
v.Title_9.BorderSizePixel = 0
v.Title_9.Position = UDim2.new(0, 62, 0, 10)
v.Title_9.Size = UDim2.new(0.529999971, 0, 0.209999993, 20)
v.Title_9.Font = Enum.Font.Gotham
v.Title_9.Text = "Script Hub"
v.Title_9.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_9.TextSize = 14.000
v.Title_9.TextWrapped = true
v.Title_9.TextXAlignment = Enum.TextXAlignment.Left

v.C2EB.Name = "C2EB"
v.C2EB.Parent = v.Choice2
v.C2EB.AnchorPoint = Vector2.new(0.5, 1)
v.C2EB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.C2EB.BorderSizePixel = 0
v.C2EB.Position = UDim2.new(0.5, 0, 1, -10)
v.C2EB.Size = UDim2.new(1, -20, 0, 30)
v.C2EB.Font = Enum.Font.GothamBold
v.C2EB.Text = "Open"
v.C2EB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.C2EB.TextSize = 14.000

v.UICorner_31.CornerRadius = UDim.new(0, 4)
v.UICorner_31.Parent = v.C2EB

v.Icon_3.Name = "Icon"
v.Icon_3.Parent = v.Choice2
v.Icon_3.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.Icon_3.BorderSizePixel = 0
v.Icon_3.Position = UDim2.new(0, 10, 0, 10)
v.Icon_3.Size = UDim2.new(0, 42, 0, 42)

v.UICorner_32.CornerRadius = UDim.new(0, 10)
v.UICorner_32.Parent = v.Icon_3

v.ImageLabel_3.Parent = v.Icon_3
v.ImageLabel_3.AnchorPoint = Vector2.new(0.5, 0.5)
v.ImageLabel_3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ImageLabel_3.BackgroundTransparency = 1.000
v.ImageLabel_3.BorderSizePixel = 0
v.ImageLabel_3.Position = UDim2.new(0.5, 0, 0.5, 0)
v.ImageLabel_3.Size = UDim2.new(0.800000012, 0, 0.800000012, 0)
v.ImageLabel_3.Image = assetImg("rbxassetid://3926307971")
v.ImageLabel_3.ImageRectOffset = Vector2.new(804, 404)
v.ImageLabel_3.ImageRectSize = Vector2.new(36, 36)

v.Choice3.Name = "Choice3"
v.Choice3.Parent = v.ScrollingFrame_3
v.Choice3.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.Choice3.BorderSizePixel = 0
v.Choice3.Size = UDim2.new(1, 0, 0, 100)

v.Title_10.Name = "Title"
v.Title_10.Parent = v.Choice3
v.Title_10.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_10.BackgroundTransparency = 1.000
v.Title_10.BorderSizePixel = 0
v.Title_10.Position = UDim2.new(0, 62, 0, 10)
v.Title_10.Size = UDim2.new(0.529999971, 0, 0.209999993, 20)
v.Title_10.Font = Enum.Font.Gotham
v.Title_10.Text = "Settings"
v.Title_10.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_10.TextSize = 14.000
v.Title_10.TextWrapped = true
v.Title_10.TextXAlignment = Enum.TextXAlignment.Left

v.C3EB.Name = "C3EB"
v.C3EB.Parent = v.Choice3
v.C3EB.AnchorPoint = Vector2.new(0.5, 1)
v.C3EB.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.C3EB.BorderSizePixel = 0
v.C3EB.Position = UDim2.new(0.5, 0, 1, -10)
v.C3EB.Size = UDim2.new(1, -20, 0, 30)
v.C3EB.Font = Enum.Font.GothamBold
v.C3EB.Text = "Open"
v.C3EB.TextColor3 = Color3.fromRGB(255, 255, 255)
v.C3EB.TextSize = 14.000

v.UICorner_33.CornerRadius = UDim.new(0, 4)
v.UICorner_33.Parent = v.C3EB

v.Icon_4.Name = "Icon"
v.Icon_4.Parent = v.Choice3
v.Icon_4.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.Icon_4.BorderSizePixel = 0
v.Icon_4.Position = UDim2.new(0, 10, 0, 10)
v.Icon_4.Size = UDim2.new(0, 42, 0, 42)

v.UICorner_34.CornerRadius = UDim.new(0, 10)
v.UICorner_34.Parent = v.Icon_4

v.ImageLabel_4.Parent = v.Icon_4
v.ImageLabel_4.AnchorPoint = Vector2.new(0.5, 0.5)
v.ImageLabel_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ImageLabel_4.BackgroundTransparency = 1.000
v.ImageLabel_4.BorderSizePixel = 0
v.ImageLabel_4.Position = UDim2.new(0.5, 0, 0.5, 0)
v.ImageLabel_4.Size = UDim2.new(0.800000012, 0, 0.800000012, 0)
v.ImageLabel_4.Image = assetImg("rbxassetid://3926307971")
v.ImageLabel_4.ImageRectOffset = Vector2.new(324, 124)
v.ImageLabel_4.ImageRectSize = Vector2.new(36, 36)

v.VegaXMenuToggleFrame.Name = "VegaXMenuToggleFrame"
v.VegaXMenuToggleFrame.Parent = v.VegaXAndroidUI
v.VegaXMenuToggleFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
v.VegaXMenuToggleFrame.BackgroundTransparency = 0.500
v.VegaXMenuToggleFrame.BorderSizePixel = 0
v.VegaXMenuToggleFrame.ClipsDescendants = true
v.VegaXMenuToggleFrame.Position = UDim2.new(0, 104, 0, -32)
v.VegaXMenuToggleFrame.Size = UDim2.new(0, 64, 0, 32)
v.VegaXMenuToggleFrame.Visible = true
v.VegaXMenuToggleFrame.ZIndex = 10

v.UICorner_35.CornerRadius = UDim.new(0, 10)
v.UICorner_35.Parent = v.VegaXMenuToggleFrame

v.VegaXMenuToggle.Name = "VegaXMenuToggle"
v.VegaXMenuToggle.Parent = v.VegaXMenuToggleFrame
v.VegaXMenuToggle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
v.VegaXMenuToggle.BackgroundTransparency = 1.000
v.VegaXMenuToggle.BorderSizePixel = 0
v.VegaXMenuToggle.Size = UDim2.new(0, 32, 0, 32)
v.VegaXMenuToggle.ZIndex = 11
v.VegaXMenuToggle.Font = Enum.Font.SourceSans
v.VegaXMenuToggle.Text = ""
v.VegaXMenuToggle.TextColor3 = Color3.fromRGB(0, 0, 0)
v.VegaXMenuToggle.TextSize = 14.000

v.UICorner_36.CornerRadius = UDim.new(0, 10)
v.UICorner_36.Parent = v.VegaXMenuToggle

v.ImageLabel_5.Parent = v.VegaXMenuToggle
v.ImageLabel_5.AnchorPoint = Vector2.new(0.5, 0.5)
v.ImageLabel_5.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ImageLabel_5.BackgroundTransparency = 1.000
v.ImageLabel_5.BorderSizePixel = 0
v.ImageLabel_5.Position = UDim2.new(0.5, 0, 0.5, 0)
v.ImageLabel_5.Size = UDim2.new(0.699999988, 0, 0.699999988, 0)
v.ImageLabel_5.ZIndex = 11
v.ImageLabel_5.Image = assetImg("rbxassetid://15861930865")

v.DragTouch.Name = "DragTouch"
v.DragTouch.Parent = v.VegaXMenuToggleFrame
v.DragTouch.AnchorPoint = Vector2.new(1, 0)
v.DragTouch.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.DragTouch.BackgroundTransparency = 1.000
v.DragTouch.BorderSizePixel = 0
v.DragTouch.Position = UDim2.new(1, 0, 0, 0)
v.DragTouch.Size = UDim2.new(0, 32, 0, 32)
v.DragTouch.ZIndex = 11
v.DragTouch.Image = assetImg("rbxassetid://3926307971")
v.DragTouch.ImageRectOffset = Vector2.new(564, 364)
v.DragTouch.ImageRectSize = Vector2.new(36, 36)

v.IntroFrame.Name = "IntroFrame"
v.IntroFrame.Parent = v.VegaXAndroidUI
v.IntroFrame.AnchorPoint = Vector2.new(0.5, 0.5)
v.IntroFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.IntroFrame.BackgroundTransparency = 1.000
v.IntroFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.IntroFrame.BorderSizePixel = 0
v.IntroFrame.ClipsDescendants = true
v.IntroFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
v.IntroFrame.Size = UDim2.new(1, 0, 1, 0)

v.BackgroundFrame.Name = "BackgroundFrame"
v.BackgroundFrame.Parent = v.IntroFrame
v.BackgroundFrame.AnchorPoint = Vector2.new(0.5, 0.5)
v.BackgroundFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.BackgroundFrame.BackgroundTransparency = 1.000
v.BackgroundFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.BackgroundFrame.BorderSizePixel = 0
v.BackgroundFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
v.BackgroundFrame.Rotation = 45.000
v.BackgroundFrame.Size = UDim2.new(1.29999995, 0, 3, 0)

v.R1.Name = "R1"
v.R1.Parent = v.BackgroundFrame
v.R1.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
v.R1.BackgroundTransparency = 1.000
v.R1.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R1.BorderSizePixel = 0
v.R1.Size = UDim2.new(0.075000003, 0, 0, 0)

v.R2.Name = "R2"
v.R2.Parent = v.BackgroundFrame
v.R2.BackgroundColor3 = Color3.fromRGB(19, 6, 6)
v.R2.BackgroundTransparency = 1.000
v.R2.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R2.BorderSizePixel = 0
v.R2.Position = UDim2.new(0.0500000007, 0, 0, 0)
v.R2.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R2.ZIndex = 2

v.R3.Name = "R3"
v.R3.Parent = v.BackgroundFrame
v.R3.BackgroundColor3 = Color3.fromRGB(39, 11, 11)
v.R3.BackgroundTransparency = 1.000
v.R3.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R3.BorderSizePixel = 0
v.R3.Position = UDim2.new(0.100000001, 0, 0, 0)
v.R3.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R3.ZIndex = 3

v.R4.Name = "R4"
v.R4.Parent = v.BackgroundFrame
v.R4.BackgroundColor3 = Color3.fromRGB(58, 17, 17)
v.R4.BackgroundTransparency = 1.000
v.R4.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R4.BorderSizePixel = 0
v.R4.Position = UDim2.new(0.150000006, 0, 0, 0)
v.R4.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R4.ZIndex = 4

v.R5.Name = "R5"
v.R5.Parent = v.BackgroundFrame
v.R5.BackgroundColor3 = Color3.fromRGB(78, 23, 23)
v.R5.BackgroundTransparency = 1.000
v.R5.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R5.BorderSizePixel = 0
v.R5.Position = UDim2.new(0.200000003, 0, 0, 0)
v.R5.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R5.ZIndex = 5

v.R6.Name = "R6"
v.R6.Parent = v.BackgroundFrame
v.R6.BackgroundColor3 = Color3.fromRGB(117, 34, 34)
v.R6.BackgroundTransparency = 1.000
v.R6.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R6.BorderSizePixel = 0
v.R6.Position = UDim2.new(0.25, 0, 0, 0)
v.R6.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R6.ZIndex = 6

v.R7.Name = "R7"
v.R7.Parent = v.BackgroundFrame
v.R7.BackgroundColor3 = Color3.fromRGB(137, 40, 40)
v.R7.BackgroundTransparency = 1.000
v.R7.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R7.BorderSizePixel = 0
v.R7.Position = UDim2.new(0.300000012, 0, 0, 0)
v.R7.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R7.ZIndex = 7

v.R8.Name = "R8"
v.R8.Parent = v.BackgroundFrame
v.R8.BackgroundColor3 = Color3.fromRGB(156, 46, 46)
v.R8.BackgroundTransparency = 1.000
v.R8.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R8.BorderSizePixel = 0
v.R8.Position = UDim2.new(0.349999994, 0, 0, 0)
v.R8.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R8.ZIndex = 8

v.R9.Name = "R9"
v.R9.Parent = v.BackgroundFrame
v.R9.BackgroundColor3 = Color3.fromRGB(176, 51, 51)
v.R9.BackgroundTransparency = 1.000
v.R9.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R9.BorderSizePixel = 0
v.R9.Position = UDim2.new(0.400000006, 0, 0, 0)
v.R9.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R9.ZIndex = 9

v.R10.Name = "R10"
v.R10.Parent = v.BackgroundFrame
v.R10.BackgroundColor3 = Color3.fromRGB(195, 57, 57)
v.R10.BackgroundTransparency = 1.000
v.R10.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R10.BorderSizePixel = 0
v.R10.Position = UDim2.new(0.449999988, 0, 0, 0)
v.R10.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R10.ZIndex = 10

v.R11.Name = "R11"
v.R11.Parent = v.BackgroundFrame
v.R11.BackgroundColor3 = Color3.fromRGB(176, 51, 51)
v.R11.BackgroundTransparency = 1.000
v.R11.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R11.BorderSizePixel = 0
v.R11.Position = UDim2.new(0.5, 0, 0, 0)
v.R11.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R11.ZIndex = 11

v.R12.Name = "R12"
v.R12.Parent = v.BackgroundFrame
v.R12.BackgroundColor3 = Color3.fromRGB(156, 46, 46)
v.R12.BackgroundTransparency = 1.000
v.R12.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R12.BorderSizePixel = 0
v.R12.Position = UDim2.new(0.550000012, 0, 0, 0)
v.R12.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R12.ZIndex = 12

v.R13.Name = "R13"
v.R13.Parent = v.BackgroundFrame
v.R13.BackgroundColor3 = Color3.fromRGB(137, 40, 40)
v.R13.BackgroundTransparency = 1.000
v.R13.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R13.BorderSizePixel = 0
v.R13.Position = UDim2.new(0.600000024, 0, 0, 0)
v.R13.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R13.ZIndex = 13

v.R14.Name = "R14"
v.R14.Parent = v.BackgroundFrame
v.R14.BackgroundColor3 = Color3.fromRGB(117, 34, 34)
v.R14.BackgroundTransparency = 1.000
v.R14.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R14.BorderSizePixel = 0
v.R14.Position = UDim2.new(0.649999976, 0, 0, 0)
v.R14.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R14.ZIndex = 14

v.R15.Name = "R15"
v.R15.Parent = v.BackgroundFrame
v.R15.BackgroundColor3 = Color3.fromRGB(98, 29, 29)
v.R15.BackgroundTransparency = 1.000
v.R15.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R15.BorderSizePixel = 0
v.R15.Position = UDim2.new(0.699999988, 0, 0, 0)
v.R15.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R15.ZIndex = 15

v.R16.Name = "R16"
v.R16.Parent = v.BackgroundFrame
v.R16.BackgroundColor3 = Color3.fromRGB(78, 23, 23)
v.R16.BackgroundTransparency = 1.000
v.R16.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R16.BorderSizePixel = 0
v.R16.Position = UDim2.new(0.75, 0, 0, 0)
v.R16.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R16.ZIndex = 16

v.R17.Name = "R17"
v.R17.Parent = v.BackgroundFrame
v.R17.BackgroundColor3 = Color3.fromRGB(58, 17, 17)
v.R17.BackgroundTransparency = 1.000
v.R17.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R17.BorderSizePixel = 0
v.R17.Position = UDim2.new(0.800000012, 0, 0, 0)
v.R17.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R17.ZIndex = 17

v.R18.Name = "R18"
v.R18.Parent = v.BackgroundFrame
v.R18.BackgroundColor3 = Color3.fromRGB(39, 11, 11)
v.R18.BackgroundTransparency = 1.000
v.R18.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R18.BorderSizePixel = 0
v.R18.Position = UDim2.new(0.850000024, 0, 0, 0)
v.R18.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R18.ZIndex = 18

v.R19.Name = "R19"
v.R19.Parent = v.BackgroundFrame
v.R19.BackgroundColor3 = Color3.fromRGB(19, 6, 6)
v.R19.BackgroundTransparency = 1.000
v.R19.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R19.BorderSizePixel = 0
v.R19.Position = UDim2.new(0.899999976, 0, 0, 0)
v.R19.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R19.ZIndex = 19

v.R20.Name = "R20"
v.R20.Parent = v.BackgroundFrame
v.R20.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
v.R20.BackgroundTransparency = 1.000
v.R20.BorderColor3 = Color3.fromRGB(0, 0, 0)
v.R20.BorderSizePixel = 0
v.R20.Position = UDim2.new(0.949999988, 0, 0, 0)
v.R20.Size = UDim2.new(0.075000003, 0, 0, 0)
v.R20.ZIndex = 20

v.VegaXLogo_4.Name = "VegaXLogo"
v.VegaXLogo_4.Parent = v.IntroFrame
v.VegaXLogo_4.AnchorPoint = Vector2.new(0.5, 0.5)
v.VegaXLogo_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.VegaXLogo_4.BackgroundTransparency = 1.000
v.VegaXLogo_4.BorderSizePixel = 0
v.VegaXLogo_4.Position = UDim2.new(0.5, 0, 0.699999988, 0)
v.VegaXLogo_4.Size = UDim2.new(0, 100, 0, 100)
v.VegaXLogo_4.ZIndex = 21
v.VegaXLogo_4.Image = assetImg("rbxassetid://15861930865")
v.VegaXLogo_4.ImageTransparency = 1.000

v.ScriptListWindow.Name = "ScriptListWindow"
v.ScriptListWindow.Parent = v.VegaXAndroidUI
v.ScriptListWindow.AnchorPoint = Vector2.new(0, 0.5)
v.ScriptListWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
v.ScriptListWindow.BorderColor3 = Color3.fromRGB(30, 30, 30)
v.ScriptListWindow.BorderSizePixel = 0
v.ScriptListWindow.Position = UDim2.new(0, 200, 0.5, -20)
v.ScriptListWindow.Size = UDim2.new(1, -200, 1, 40)
v.ScriptListWindow.Visible = false

v.WindowMainTitle_4.Name = "WindowMainTitle"
v.WindowMainTitle_4.Parent = v.ScriptListWindow
v.WindowMainTitle_4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_4.BackgroundTransparency = 1.000
v.WindowMainTitle_4.BorderSizePixel = 0
v.WindowMainTitle_4.Position = UDim2.new(0, 7, 0, 52)
v.WindowMainTitle_4.Size = UDim2.new(0, 309, 0, 21)
v.WindowMainTitle_4.Font = Enum.Font.GothamBold
v.WindowMainTitle_4.Text = "Script List"
v.WindowMainTitle_4.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowMainTitle_4.TextSize = 18.000
v.WindowMainTitle_4.TextXAlignment = Enum.TextXAlignment.Left
v.WindowMainTitle_4.TextYAlignment = Enum.TextYAlignment.Top

v.CloseB_5.Name = "CloseB"
v.CloseB_5.Parent = v.ScriptListWindow
v.CloseB_5.AnchorPoint = Vector2.new(1, 0)
v.CloseB_5.BackgroundTransparency = 1.000
v.CloseB_5.BorderSizePixel = 0
v.CloseB_5.LayoutOrder = 6
v.CloseB_5.Position = UDim2.new(1, -5, 0, 45)
v.CloseB_5.Size = UDim2.new(0, 25, 0, 25)
v.CloseB_5.ZIndex = 2
v.CloseB_5.Image = assetImg("rbxassetid://3926307971")
v.CloseB_5.ImageRectOffset = Vector2.new(884, 284)
v.CloseB_5.ImageRectSize = Vector2.new(36, 36)

v.ScriptListFrame.Name = "ScriptListFrame"
v.ScriptListFrame.Parent = v.ScriptListWindow
v.ScriptListFrame.Active = true
v.ScriptListFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.ScriptListFrame.BackgroundTransparency = 1.000
v.ScriptListFrame.BorderSizePixel = 0
v.ScriptListFrame.Position = UDim2.new(0, 0, 0, 91)
v.ScriptListFrame.Size = UDim2.new(1, 0, 1, -91)
v.ScriptListFrame.CanvasSize = UDim2.new(0, 0, 1, 0)
v.ScriptListFrame.ScrollBarThickness = 0

v.S1_3.Name = "S1"
v.S1_3.Parent = v.ScriptListFrame
v.S1_3.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
v.S1_3.BorderSizePixel = 0
v.S1_3.Size = UDim2.new(1, -10, 0, 60)

v.Trash.Name = "Trash"
v.Trash.Parent = v.S1_3
v.Trash.AnchorPoint = Vector2.new(1, 0.5)
v.Trash.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.Trash.BackgroundTransparency = 0.400
v.Trash.BorderSizePixel = 0
v.Trash.LayoutOrder = 10
v.Trash.Position = UDim2.new(1, -23, 0.5, 0)
v.Trash.Size = UDim2.new(0, 34, 0, 34)
v.Trash.ZIndex = 2
v.Trash.Image = assetImg("rbxassetid://3926305904")
v.Trash.ImageRectOffset = Vector2.new(644, 724)
v.Trash.ImageRectSize = Vector2.new(36, 36)

v.UICorner_45.CornerRadius = UDim.new(0, 10)
v.UICorner_45.Parent = v.Trash

v.UICorner_46.CornerRadius = UDim.new(0, 10)
v.UICorner_46.Parent = v.S1_3

v.Title_11.Name = "Title"
v.Title_11.Parent = v.S1_3
v.Title_11.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.Title_11.BackgroundTransparency = 1.000
v.Title_11.BorderSizePixel = 0
v.Title_11.Position = UDim2.new(0, 25, 0, 0)
v.Title_11.Size = UDim2.new(1, -93, 1, 0)
v.Title_11.Font = Enum.Font.GothamBold
v.Title_11.Text = "somethingnice.txt"
v.Title_11.TextColor3 = Color3.fromRGB(255, 255, 255)
v.Title_11.TextSize = 19.000
v.Title_11.TextXAlignment = Enum.TextXAlignment.Left

v.Execute_2.Name = "Execute"
v.Execute_2.Parent = v.S1_3
v.Execute_2.AnchorPoint = Vector2.new(1, 0.5)
v.Execute_2.BackgroundColor3 = Color3.fromRGB(67, 67, 67)
v.Execute_2.BackgroundTransparency = 0.400
v.Execute_2.BorderSizePixel = 0
v.Execute_2.LayoutOrder = 10
v.Execute_2.Position = UDim2.new(1, -62, 0.5, 0)
v.Execute_2.Size = UDim2.new(0, 34, 0, 34)
v.Execute_2.ZIndex = 2
v.Execute_2.Image = assetImg("rbxassetid://3926307971")
v.Execute_2.ImageRectOffset = Vector2.new(764, 244)
v.Execute_2.ImageRectSize = Vector2.new(36, 36)

v.UICorner_47.CornerRadius = UDim.new(0, 10)
v.UICorner_47.Parent = v.Execute_2

v.UIListLayout_4.Parent = v.ScriptListFrame
v.UIListLayout_4.HorizontalAlignment = Enum.HorizontalAlignment.Center
v.UIListLayout_4.SortOrder = Enum.SortOrder.LayoutOrder
v.UIListLayout_4.Padding = UDim.new(0, 5)

v.WindowSubTitle_2.Name = "WindowSubTitle"
v.WindowSubTitle_2.Parent = v.ScriptListWindow
v.WindowSubTitle_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
v.WindowSubTitle_2.BackgroundTransparency = 1.000
v.WindowSubTitle_2.BorderSizePixel = 0
v.WindowSubTitle_2.Position = UDim2.new(0, 7, 0, 72)
v.WindowSubTitle_2.Size = UDim2.new(0, 309, 0, 14)
v.WindowSubTitle_2.Font = Enum.Font.Gotham
v.WindowSubTitle_2.Text = "I cum making this. - Rudy"
v.WindowSubTitle_2.TextColor3 = Color3.fromRGB(255, 255, 255)
v.WindowSubTitle_2.TextSize = 12.000
v.WindowSubTitle_2.TextXAlignment = Enum.TextXAlignment.Left
v.WindowSubTitle_2.TextYAlignment = Enum.TextYAlignment.Top

local g = v.VegaXAndroidUI
g.ResetOnSpawn = false
g.IgnoreGuiInset = true
g.DisplayOrder = 900000
g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local state = rt.load("settings.json", {accent = "#C33939", fps = 60, skip = false, dev = ""})
local data = rt.load("tabs.json", {sel = 1, tabs = {{name = "Script 1", code = ""}}})
if type(data.tabs) ~= "table" then data.tabs = {} end
local tabs = {}
for _, tab in data.tabs do
    if type(tab) == "table" and type(tab.name) == "string" and type(tab.code) == "string" and #tabs < 128 then tabs[#tabs + 1] = tab end
end
if #tabs == 0 then tabs[1] = {name = "Script 1", code = ""} end
local sel = math.clamp(tonumber(data.sel) or 1, 1, #tabs)
local saves = rt.load("scripts.json", {})
local editor = v.TextBox
v.ScriptPage.TextWrapped = false
v.ScriptPage.TextTruncate = Enum.TextTruncate.AtEnd
local switch = false
local windows = {v.ExecutorWindow, v.ScriptHubWindow, v.SettingsWindow, v.ScriptListWindow}
local active, opened, side = nil, true, 200
local function store()
    tabs[sel].code = editor.Text
    rt.save("tabs.json", {sel = sel, tabs = tabs})
    rt.save("settings.json", state)
end
local tick = 0
local function queue()
    tick += 1
    local cur = tick
    task.delay(0.4, function() if cur == tick then store() end end)
end
rt.clean(store)
local function selectTab(n)
    tabs[sel].code = editor.Text
    sel = n
    switch = true
    editor.Text = tabs[sel].code
    v.ScriptPage.Text = tabs[sel].name
    v.WindowMainTitle_3.Text = "Executor"
    switch = false
    queue()
end
local function show(win)
    active = active == win and nil or win
    for _, obj in windows do rt.tween(obj, 0.65, {Position = UDim2.new(opened and obj == active and 0 or 1, side, 0.5, -20)}) end
end
local function resize()
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(960, 540)
    side = math.min(200, math.max(112, math.floor(vp.X * 0.28)))
    v.SidebarFrame.Size = UDim2.new(0, side, 1, 0)
    v.SidebarFrame.Position = UDim2.new(0, opened and 0 or -side, 0.5, 0)
    for _, obj in windows do
        obj.Size = UDim2.new(1, -side, 1, 40)
        obj.Position = UDim2.new(opened and obj == active and 0 or 1, side, 0.5, -20)
    end
end
local camcon
local function camera()
    if camcon then camcon:Disconnect() end
    if workspace.CurrentCamera then camcon = rt.bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), resize) end
    resize()
end
rt.bind(workspace:GetPropertyChangedSignal("CurrentCamera"), camera)
camera()
v.VegaXMenuToggleFrame.Position = UDim2.fromOffset(216, 8)
rt.drag(v.DragTouch, v.VegaXMenuToggleFrame)
rt.bind(v.VegaXMenuToggle.Activated, function()
    opened = not opened
    rt.tween(v.SidebarFrame, 0.65, {Position = UDim2.new(0, opened and 0 or -side, 0.5, 0)})
    for _, obj in windows do rt.tween(obj, 0.65, {Position = UDim2.new(opened and obj == active and 0 or 1, side, 0.5, -20)}) end
end)
rt.bind(v.C1EB.Activated, function() show(v.ExecutorWindow) end)
rt.bind(v.C2EB.Activated, function() show(v.ScriptHubWindow) end)
rt.bind(v.C3EB.Activated, function() show(v.SettingsWindow) end)
for _, obj in windows do rt.bind(obj.CloseB.Activated, function() active = obj show(obj) end) end
for _, obj in {v.ScrollingFrame, v.ScrollingFrame_2, v.ScrollingFrame_3, v.ScriptListFrame} do
    obj.AutomaticCanvasSize = Enum.AutomaticSize.Y
    obj.CanvasSize = UDim2.new()
    obj.ScrollBarThickness = 3
end
v.S1_2.Visible = false
v.S1_3.Visible = false
v.WindowSubTitle_2.Text = "Tap a name to load it in the editor."
local choice = v.Choice3:Clone()
choice.Name = "Choice4"
choice.Title.Text = "Saved Scripts"
choice.LayoutOrder = 4
choice.Parent = v.ScrollingFrame_3
v.Choice1.LayoutOrder = 1
v.Choice2.LayoutOrder = 2
v.Choice3.LayoutOrder = 3
rt.bind(choice.C3EB.Activated, function() show(v.ScriptListWindow) end)
local actions = rt.new("ScrollingFrame", {Name = "Actions", Position = UDim2.fromOffset(5, 78), Size = UDim2.new(1, -10, 0, 32), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = v.ExecutorWindow})
rt.new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = actions})
for i, obj in {v.ExecuteB, v.PasteandExecuteB, v.ClearB, v.DevModeB} do obj.LayoutOrder = i obj.Parent = actions obj.Active = true end
local save = v.ExecuteB:Clone()
save.Name = "SaveB"
save.Text = "Save"
save.LayoutOrder = 5
save.Parent = actions
local paste = save:Clone()
paste.Name = "PasteB"
paste.Text = "Paste"
paste.LayoutOrder = 6
paste.Parent = actions
local close = save:Clone()
close.Name = "CloseTab"
close.Text = "Close Tab"
close.LayoutOrder = 7
close.Parent = actions
local rows = {}
local accent = Color3.fromRGB(195, 57, 57)
local function paint()
    local ok, color = pcall(Color3.fromHex, tostring(state.accent))
    if not ok then color = Color3.fromRGB(195, 57, 57) state.accent = "#C33939" end
    accent = color
    v.AccentColorPreview.BackgroundColor3 = color
    v.AccentTextBox.Text = state.accent
    for _, obj in {v.ExecuteB, v.PasteandExecuteB, v.ClearB, v.DevModeB, v.TabbingSystem, save, paste, close, v.C1EB, v.C2EB, v.C3EB, choice.C3EB, v.SubmitAccent, v.SubmitFPS, v.ResetFPS, v.SubmitCode, v.ResetCode} do obj.BackgroundColor3 = color end
    for _, row in rows do if row.Parent then row.Execute.BackgroundColor3 = color end end
end
local function drawSaves()
    for _, row in v.ScriptListFrame:GetChildren() do if row:IsA("Frame") and row ~= v.S1_3 then row:Destroy() end end
    for i, item in saves do
        if type(item) ~= "table" or type(item.name) ~= "string" or type(item.code) ~= "string" then continue end
        local row = v.S1_3:Clone()
        row.Name = "Saved" .. i
        row.LayoutOrder = i
        row.Title.Text = item.name
        row.Title.Size = UDim2.new(1, -135, 1, 0)
        row.Visible = true
        row.Parent = v.ScriptListFrame
        local load = rt.new("TextButton", {Name = "Load", Text = "", BackgroundTransparency = 1, Size = row.Title.Size, Position = row.Title.Position, Parent = row})
        local auto = row.Execute:Clone()
        auto.Name = "Auto"
        auto.Image = assetImg("rbxassetid://3926307971")
        auto.ImageRectOffset = Vector2.new(764, 44)
        auto.Position = UDim2.new(1, -101, 0.5, 0)
        auto.BackgroundColor3 = item.auto and accent or Color3.fromRGB(67, 67, 67)
        auto.Parent = row
        rt.bind(load.Activated, function()
            tabs[#tabs + 1] = {name = item.name, code = item.code}
            selectTab(#tabs)
            if active == v.ExecutorWindow then active = nil end
            show(v.ExecutorWindow)
        end)
        rt.bind(row.Execute.Activated, function() rt.run(item.code) end)
        rt.bind(auto.Activated, function()
            item.auto = not item.auto
            auto.BackgroundColor3 = item.auto and accent or Color3.fromRGB(67, 67, 67)
            rt.save("scripts.json", saves)
        end)
        rt.bind(row.Trash.Activated, function() table.remove(saves, i) rt.save("scripts.json", saves) drawSaves() end)
    end
end
rt.bind(save.Activated, function()
    tabs[sel].code = editor.Text
    local found = false
    for _, item in saves do if item.name == tabs[sel].name then item.code = editor.Text found = true break end end
    if not found then saves[#saves + 1] = {name = tabs[sel].name, code = editor.Text, auto = false} end
    rt.save("scripts.json", saves)
    drawSaves()
    rt.note("Saved " .. tabs[sel].name)
end)
rt.bind(paste.Activated, function() editor.Text = rt.clip() end)
rt.bind(v.ExecuteB.Activated, function() rt.run(editor.Text) end)
rt.bind(v.PasteandExecuteB.Activated, function() rt.run(rt.clip()) end)
rt.bind(v.ClearB.Activated, function() editor.Text = "" end)
rt.bind(v.DevModeB.Activated, function()
    rt.link(state.dev or "", function(on) v.DevModeB.BackgroundColor3 = on and Color3.fromRGB(57, 195, 57) or accent end)
end)
rt.bind(v.LastPage.Activated, function() if sel > 1 then selectTab(sel - 1) end end)
rt.bind(v.NextPage.Activated, function()
    if sel == #tabs then
        if #tabs >= 128 then rt.note("Close a tab before creating another.") return end
        tabs[#tabs + 1] = {name = "Script " .. (#tabs + 1), code = ""}
    end
    selectTab(sel + 1)
end)
rt.bind(close.Activated, function()
    table.remove(tabs, sel)
    if #tabs == 0 then tabs[1] = {name = "Script 1", code = ""} end
    sel = math.min(sel, #tabs)
    editor.Text = tabs[sel].code
    v.ScriptPage.Text = tabs[sel].name
    store()
end)
rt.bind(v.EditTabName.Activated, function()
    v.ScriptPage.Visible = false
    v.EditTabBox.Visible = true
    v.EditTabBox.Text = tabs[sel].name
    v.EditTabBox:CaptureFocus()
end)
rt.bind(v.EditTabBox.FocusLost, function()
    local name = v.EditTabBox.Text:match("^%s*(.-)%s*$")
    if name ~= "" then tabs[sel].name = name:sub(1, 80) end
    v.ScriptPage.Text = tabs[sel].name
    v.ScriptPage.Visible = true
    v.EditTabBox.Visible = false
    queue()
end)
editor.TextWrapped = false
v.Line.TextXAlignment = Enum.TextXAlignment.Right
local function lines()
    local list, nums, max = string.split(editor.Text, "\n"), {}, 0
    for i, line in list do nums[i] = tostring(i) max = math.max(max, #line) end
    v.Line.Text = table.concat(nums, "\n")
    local height = math.max(v.ScrollingBox.AbsoluteSize.Y, #list * 16 + 24)
    local width = math.max(v.ScrollingBox.AbsoluteSize.X - 30, max * 8 + 32)
    editor.Size = UDim2.fromOffset(width, height)
    v.Line.Size = UDim2.fromOffset(27, height)
    v.ScrollingBox.CanvasSize = UDim2.fromOffset(width + 30, height)
    if not switch then tabs[sel].code = editor.Text queue() end
end
rt.bind(editor:GetPropertyChangedSignal("Text"), lines)
rt.bind(v.ScrollingBox:GetPropertyChangedSignal("AbsoluteSize"), lines)
editor.Text = tabs[sel].code
v.ScriptPage.Text = tabs[sel].name
v.EditTabBox.Visible = false
lines()
v.Title_5.Text = "Skip Intro Animation"
v.SubTitle_5.Text = "Open Vega X immediately next time."
local function toggle()
    v.ToggleBTN.Text = state.skip and "ON" or "OFF"
    v.ToggleBTN.TextColor3 = Color3.new(1, 1, 1)
    v.ToggleBTN.BackgroundColor3 = state.skip and accent or Color3.fromRGB(67, 67, 67)
end
rt.bind(v.ToggleBTN.Activated, function() state.skip = not state.skip toggle() queue() end)
rt.bind(v.SubmitAccent.Activated, function()
    local text = v.AccentTextBox.Text:gsub("#", "")
    if not text:match("^%x%x%x%x%x%x$") then rt.note("Use a six digit hex color, for example #C33939.") return end
    state.accent = "#" .. text:upper()
    paint()
    toggle()
    queue()
end)
rt.bind(v.SubmitFPS.Activated, function() if rt.fps(v.FPSTextBox.Text) then state.fps = tonumber(v.FPSTextBox.Text) queue() end end)
rt.bind(v.ResetFPS.Activated, function() state.fps = 60 v.FPSTextBox.Text = "60" rt.fps(60) queue() end)
rt.bind(v.SubmitCode.Activated, function() state.dev = v.InjectCodeTextbox.Text queue() rt.note("Desktop connection saved. Use Dev Mode to connect.") end)
rt.bind(v.ResetCode.Activated, function() state.dev = "" v.InjectCodeTextbox.Text = "" if rt.devjob then rt.link("") end queue() end)
v.InjectCodeTextbox.PlaceholderText = "Server URL or connection code"
v.InjectCodeTextbox.Text = type(state.dev) == "string" and state.dev or ""
v.FPSTextBox.Text = tostring(state.fps or 60)
paint()
toggle()
drawSaves()
local page, maxpage, serial = 1, 1, 0
local function hub(q, n)
    serial += 1
    local cur = serial
    v.WindowSubTitle.Text = "Loading scripts..."
    local list, total = rt.search(q, n)
    if not rt.alive or serial ~= cur then return end
    if not list then v.WindowSubTitle.Text = total rt.note(total) return end
    page, maxpage = n, total
    v.PageLabel.Text = tostring(page) .. " / " .. tostring(total)
    for _, row in rows do row:Destroy() end
    table.clear(rows)
    for i, item in list do
        local row = v.S1_2:Clone()
        row.Name = "Result" .. i
        row.LayoutOrder = i
        row.Title.Text = item.title or "Untitled"
        row.SubTitle.Text = item.game and item.game.name or "Universal"
        row.ImageLabel.Image = "rbxthumb://type=Asset&id=" .. tostring(item.game and item.game.gameId or 0) .. "&w=420&h=420"
        row.Execute.BackgroundColor3 = accent
        row.Visible = true
        row.Parent = v.ScrollingFrame_2
        rows[#rows + 1] = row
        rt.bind(row.Execute.Activated, function() rt.run(rt.code(item)) end)
        local load = rt.new("TextButton", {Name = "Load", BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, -64, 1, 0), Parent = row})
        rt.bind(load.Activated, function()
            local code = rt.code(item)
            if not code then return end
            tabs[#tabs + 1] = {name = item.title or "Script", code = code}
            selectTab(#tabs)
            if active == v.ExecutorWindow then active = nil end
            show(v.ExecutorWindow)
        end)
    end
    v.WindowSubTitle.Text = #list > 0 and "Powered by ScriptBlox. Tap a title to load, or the play button to run." or "No scripts found. Try another search."
end
rt.bind(v.SearchBox.FocusLost, function() task.spawn(hub, v.SearchBox.Text, 1) end)
rt.bind(v.SearchButton.Activated, function() task.spawn(hub, v.SearchBox.Text, 1) end)
rt.bind(v.LeftPage.Activated, function() if page > 1 then task.spawn(hub, v.SearchBox.Text, page - 1) end end)
rt.bind(v.RightPage.Activated, function() if page < maxpage then task.spawn(hub, v.SearchBox.Text, page + 1) end end)
v.Title_7.Text = "Hello!\n" .. rt.svc("Players").LocalPlayer.Name
task.spawn(function()
    local ok, img = pcall(function() return rt.svc("Players"):GetUserThumbnailAsync(rt.svc("Players").LocalPlayer.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size48x48) end)
    if ok then v.ProfileImage.Image = img end
end)
task.spawn(hub, "Hub", 1)
task.spawn(function()
    if not state.skip then
        for _, bar in v.BackgroundFrame:GetChildren() do
            if bar:IsA("Frame") then rt.tween(bar, 0.4, {BackgroundTransparency = 0, Size = UDim2.new(0.075, 0, 1, 0)}) task.wait(0.05) end
        end
        rt.tween(v.VegaXLogo_4, 1, {ImageTransparency = 0, Position = UDim2.fromScale(0.5, 0.5)})
        task.wait(1.5)
        rt.tween(v.VegaXLogo_4, 1, {ImageTransparency = 1, Position = UDim2.fromScale(0.5, 0.3)})
        for _, bar in v.BackgroundFrame:GetChildren() do
            if bar:IsA("Frame") then rt.tween(bar, 0.4, {BackgroundTransparency = 1, Size = UDim2.new(0.075, 0, 0, 0)}) task.wait(0.05) end
        end
        task.wait(0.6)
    end
    v.IntroFrame:Destroy()
    rt.root:SetAttribute("Ready", true)
    for _, item in saves do if type(item) == "table" and item.auto then rt.run(item.code) end end
end)

end, debug.traceback)
if not ok then
    rt.root:SetAttribute("LastError", tostring(err):gsub("[^ -~]", "?"))
    rt.note(err)
end
rt.done()
