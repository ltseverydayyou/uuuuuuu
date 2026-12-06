if game.GameId ~= 10768160184 and game.PlaceId ~= 99478661441431 then
    error("This script supports A Rhythm Game.")
end

local SR = loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau"))()
local function svc(name)
    return assert(SR.cs(name, SR.cr), "Unable to resolve " .. name)
end

local Players = svc("Players")
local Run = svc("RunService")
local Input = svc("UserInputService")
local Core = svc("CoreGui")
local Rep = svc("ReplicatedStorage")
local Plr = Players.LocalPlayer
local Pg = Plr:WaitForChild("PlayerGui")
local Root = type(gethui) == "function" and gethui() or Core
local Name = "ARG_Autoplayer"
local Prev = Root:FindFirstChild(Name)

if Prev and Prev:IsA("BindableFunction") then
    pcall(function()
        Prev:Invoke("unload")
    end)
end

local Url = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local function fetch(path)
    local ok, val = pcall(function()
        local fn, err = loadstring(game:HttpGet(Url .. path))
        assert(fn, err)
        return fn()
    end)
    assert(ok, "Could not load Obsidian " .. path .. ": " .. tostring(val))
    return val
end

local Lib = fetch("Library.lua")
local Theme = fetch("addons/ThemeManager.lua")
local Save = fetch("addons/SaveManager.lua")
local Opt = Lib.Options
local Tog = Lib.Toggles

local Vim
do
    local ok, val = pcall(svc, "VirtualInputManager")
    if ok then
        Vim = val
    end
end

local Mobile = Input.TouchEnabled and not Input.KeyboardEnabled
local Methods = Vim and {"Virtual Input", "firesignal"} or {"firesignal"}
local Default = (Mobile or not Vim) and "firesignal" or "Virtual Input"

local Cfg = {
    enabled = false,
    method = Default,
    preset = "Perfect",
    offset = 0,
    jitter = 8,
    miss = 0,
    great = 12,
    good = 3,
    bad = 0,
    tails = 0,
    tapMs = 12,
    taps = true,
    holds = true,
    focus = false,
    typing = true,
    lanes = {true, true, true, true},
    shifts = {0, 0, 0, 0}
}

local Live = {
    dead = false,
    active = false,
    observe = false,
    gui = nil,
    field = nil,
    lanes = {},
    seqs = {},
    list = {},
    held = {},
    hits = 0,
    tails = 0,
    skipped = 0,
    avg = 0,
    count = 0,
    error = "",
    uiError = "",
    inputRoute = "-",
    timeRoute = "Visual estimate",
    chart = {},
    fault = false,
    faultAt = nil,
    status = "Connecting",
    uiAt = 0,
    serial = 0
}

local Cons, GuiCons = {}, {}
local Focus
local Rng = Random.new()
local Route
local Bridge
local Api
local function clock()
    return Api and Api.getSongTime()
end
local Mark = Instance.new("BindableFunction")
Mark.Name = Name
Mark.Parent = Root

local function cancel(seq, key)
    local job = seq[key]
    seq[key] = nil
    if job then
        pcall(task.cancel, job)
    end
end

local function keyFor(lane)
    local keys = string.split(Plr:GetAttribute("Keybinds") or "D,F,J,K", ",")
    local raw = keys[lane] or ""
    raw = raw:match("^%s*(.-)%s*$")
    local ok, key = pcall(function()
        return Enum.KeyCode[raw]
    end)
    if ok and key and key ~= Enum.KeyCode.Unknown then
        return key
    end
    error("Invalid keybind for lane " .. lane)
end

local function resolveInput()
    local ctrl = Live.gui and Live.gui:FindFirstChild("GameplayController")
    if Route and Route.ctrl == ctrl and (Route.ready or os.clock() - Route.at < 10) then
        return Route
    end

    local route = {ctrl = ctrl, at = os.clock()}
    Route = route
    if not ctrl then
        return route
    end

    local env
    if type(getsenv) == "function" then
        local ok, val = pcall(getsenv, ctrl)
        if ok and type(val) == "table" then
            env = val
        end
    end

    local function scan(fn)
        if type(fn) ~= "function" or type(debug.getconstants) ~= "function" then
            return
        end
        local ok, fenv = pcall(getfenv, fn)
        if not ok or type(fenv) ~= "table" or (fenv ~= env and rawget(fenv, "script") ~= ctrl) then
            return
        end
        local good, keys = pcall(debug.getconstants, fn)
        if not good or type(keys) ~= "table" then
            return
        end
        local has = {}
        for _, key in keys do
            if type(key) == "string" then
                has[key] = true
            end
        end
        if not has.laneDown or not has.KeyCode then
            return
        end
        if has.Backquote and has.emitNoteEvent then
            route.down = fn
        elseif not has.emitNoteEvent and not has.Backquote then
            route.up = fn
        end
    end

    local function connections(sig)
        if type(getconnections) ~= "function" then
            return
        end
        local ok, cons = pcall(getconnections, sig)
        if not ok or type(cons) ~= "table" then
            return
        end
        for _, con in cons do
            local good, fn = pcall(function()
                if con.Enabled ~= false then
                    return con.Function
                end
            end)
            if good and type(fn) == "function" then
                scan(fn)
            end
        end
    end

    connections(Input.InputBegan)
    connections(Input.InputEnded)

    if (not route.down or not route.up) and env and type(filtergc) == "function" then
        local ok, list = pcall(filtergc, "function", {Constants = {"laneDown", "KeyCode"}, Environment = env}, false)
        if ok and type(list) == "table" then
            for _, fn in list do
                scan(fn)
            end
        end
    end

    if (not route.down or not route.up) and env and type(getgc) == "function" then
        local ok, list = pcall(getgc, false)
        if ok and type(list) == "table" then
            for _, fn in list do
                if type(fn) == "function" then
                    scan(fn)
                    if route.down and route.up then
                        break
                    end
                end
            end
        end
    end

    route.ready = route.down ~= nil and route.up ~= nil
    if route.down and type(debug.getupvalues) == "function" and type(debug.getupvalue) == "function" then
        local ok, ups = pcall(debug.getupvalues, route.down)
        if ok then
            for _, fn in ups do
                if type(fn) == "function" then
                    local good, keys = pcall(debug.getconstants, fn)
                    if good and type(keys) == "table" then
                        local has = {}
                        for _, key in keys do
                            if type(key) == "string" then
                                has[key] = true
                            end
                        end
                        if has.headTier and has.time and has.PERFECT and has.emitNoteEvent then
                            route.hit = fn
                            break
                        end
                    end
                end
            end
        end
    end
    return route
end

local function validNote(note)
    return type(note) == "table" and type(rawget(note, "time")) == "number"
        and type(rawget(note, "lane")) == "number" and typeof(rawget(note, "frame")) == "Instance"
end

local function updateChart()
    table.clear(Live.chart)
    Live.timeRoute = "Visual estimate"
    local route = resolveInput()
    if not route.hit then
        return
    end
    if not route.noteIdx then
        local ok, ups = pcall(debug.getupvalues, route.hit)
        if ok then
            for i, val in ups do
                if type(val) == "table" and validNote(rawget(val, 1)) then
                    route.noteIdx = i
                    break
                end
            end
        end
    end
    if not route.noteIdx then
        return
    end
    local ok, notes = pcall(debug.getupvalue, route.hit, route.noteIdx)
    if not ok or type(notes) ~= "table" then
        route.noteIdx = nil
        return
    end
    Live.timeRoute = "Exact chart time"
    for _, note in notes do
        if validNote(note) then
            Live.chart[note.frame] = note
        end
    end
end

local function send(seq, down)
    if type(setthreadidentity) == "function" then
        setthreadidentity(8)
    end
    if seq.method ~= "firesignal" then
        assert(Vim, "Virtual Input is unavailable")
        Live.inputRoute = "Virtual Input"
        Vim:SendKeyEvent(down, seq.key, false, game)
        return
    end

    if down then
        local route = resolveInput()
        local field = Live.field
        local zones = field and field:FindFirstChild("TouchLanes")
        local zone = zones and zones:FindFirstChild("TouchLane" .. seq.lane)
        seq.route = route
        if route.ready then
            seq.mode = "callback"
        elseif Mobile and zone then
            seq.mode = "touch"
            seq.zone = zone
        else
            seq.mode = "keyboard"
        end
        local touch = seq.mode == "touch"
        local pos = Vector3.zero
        if touch then
            local mid = zone.AbsolutePosition + zone.AbsoluteSize * 0.5
            pos = Vector3.new(mid.X, mid.Y, 0)
        end
        seq.input = {
            KeyCode = touch and Enum.KeyCode.Unknown or seq.key,
            UserInputType = touch and Enum.UserInputType.Touch or Enum.UserInputType.Keyboard,
            UserInputState = Enum.UserInputState.Begin,
            Position = pos,
            Delta = Vector3.zero
        }
    end

    local obj = assert(seq.input, "Missing input state")
    obj.UserInputState = down and Enum.UserInputState.Begin or Enum.UserInputState.End
    if seq.mode == "callback" then
        Live.inputRoute = "Gameplay callback"
        local fn = down and seq.route.down or seq.route.up
        fn(obj, false)
    elseif seq.mode == "touch" then
        Live.inputRoute = "Touch signal (unverified)"
        assert(type(firesignal) == "function", "firesignal is unavailable")
        firesignal(down and seq.zone.InputBegan or seq.zone.InputEnded, obj)
    else
        Live.inputRoute = "Keyboard signal (unverified)"
        assert(type(firesignal) == "function", "firesignal is unavailable")
        firesignal(down and Input.InputBegan or Input.InputEnded, obj, false)
    end
    if not down then
        seq.input, seq.route, seq.zone = nil, nil, nil
    end
end

local function fail(err, phase)
    if not Live.fault then
        Live.error = phase .. ": " .. tostring(err)
        Live.faultAt = os.clock()
    end
    Live.fault = true
    Live.active = false
    Live.observe = false
end

local function release(seq, tail)
    cancel(seq, "relJob")
    if Live.held[seq.lane] ~= seq then
        return
    end
    local ok, err = pcall(send, seq, false)
    if ok then
        Live.held[seq.lane] = nil
        if tail and seq.hold then
            Live.tails += 1
        end
    else
        fail(err, seq.method .. " release / lane " .. seq.lane)
    end
end

local function flush()
    for _, seq in Live.list do
        cancel(seq, "job")
    end
    for _, seq in table.clone(Live.held) do
        release(seq, false)
    end
end

local function drop(seq)
    if seq.dead then
        return
    end
    seq.dead = true
    seq.done = true
    seq.prev = nil
    cancel(seq, "job")
    release(seq, seq.hold and seq.tailNear == true)
    if Live.seqs[seq.note] == seq then
        Live.seqs[seq.note] = nil
    end
    local lane = Live.lanes[seq.lane]
    if lane and lane.last == seq then
        lane.last = nil
    end
end

local function reset()
    Live.active = false
    Live.observe = false
    Live.songTime, Live.renderTime, Live.sampleAt = nil, nil, nil
    for _, con in GuiCons do
        con:Disconnect()
    end
    table.clear(GuiCons)
    for _, seq in Live.list do
        drop(seq)
    end
    flush()
    table.clear(Live.seqs)
    table.clear(Live.list)
    table.clear(Live.lanes)
    Live.field = nil
    Route = nil
    Live.inputRoute = "-"
    Live.timeRoute = "Visual estimate"
    table.clear(Live.chart)
end

local function bias(lane)
    local delay = 0
    if Cfg.preset == "Natural" then
        local roll = Rng:NextNumber(0, 100)
        delay = roll < 3 and -0.115 or (roll < 15 and -0.06 or 0)
        delay += Rng:NextNumber(-0.009, 0.009)
    elseif Cfg.preset == "Great" then
        delay = -0.06
    elseif Cfg.preset == "Good" then
        delay = -0.115
    elseif Cfg.preset == "Custom" then
        local roll = Rng:NextNumber(0, math.max(100, Cfg.bad + Cfg.good + Cfg.great))
        if roll < Cfg.bad then
            delay = -0.165
        elseif roll < Cfg.bad + Cfg.good then
            delay = -0.115
        elseif roll < Cfg.bad + Cfg.good + Cfg.great then
            delay = -0.065
        end
        delay += Rng:NextNumber(-Cfg.jitter, Cfg.jitter) / 1000
    end
    return math.clamp(delay + (Cfg.offset + Cfg.shifts[lane]) / 1000, -0.185, 0.18)
end

local function track(note, lane)
    if note.Name ~= "Note" or not note:IsA("GuiObject") then
        return
    end
    if Live.seqs[note] then
        return
    end
    local info = Live.lanes[lane]
    Live.serial += 1
    local seq = {
        note = note,
        lane = lane,
        serial = Live.serial,
        prev = info.last,
        done = false,
        dead = false
    }
    info.last = seq
    Live.seqs[note] = seq
    table.insert(Live.list, seq)
end

local function bind(gui, field)
    reset()
    Live.gui, Live.field = gui, field
    for i = 1, 4 do
        local lane = field:FindFirstChild("Lane" .. i)
        local rec = lane and lane:FindFirstChild("Receptor" .. i)
        if not rec then
            reset()
            return false
        end
        Live.lanes[i] = {obj = lane, rec = rec}
        table.insert(GuiCons, lane.ChildAdded:Connect(function(note)
            track(note, i)
        end))
        table.insert(GuiCons, lane.ChildRemoved:Connect(function(note)
            local seq = Live.seqs[note]
            if seq then
                drop(seq)
            end
        end))
        for _, note in lane:GetChildren() do
            track(note, i)
        end
    end
    return true
end

local function canPlay(seq)
    if Live.dead or Live.fault or not Live.active or not Cfg.enabled or seq.dead or seq.done then
        return false
    end
    local lane = Live.lanes[seq.lane]
    if not lane or seq.note.Parent ~= lane.obj or not seq.note.Visible or not Cfg.lanes[seq.lane] then
        return false
    end
    if seq.prev and not seq.prev.done and not seq.prev.dead then
        return false
    end
    return true
end

local function press(seq, now)
    if not canPlay(seq) then
        return
    end
    local old = Live.held[seq.lane]
    if old then
        if old.hold and not old.dead and not old.tailNear then
            return
        end
        release(old, old.hold)
        if Live.held[seq.lane] then
            return
        end
    end
    seq.method = Cfg.method
    local ok, err = pcall(function()
        seq.key = keyFor(seq.lane)
        send(seq, true)
    end)
    if not ok then
        fail(err, seq.method .. " press / lane " .. seq.lane)
        seq.done = true
        seq.prev = nil
        return
    end
    seq.done = true
    seq.prev = nil
    seq.pressed = true
    seq.at = now
    Live.held[seq.lane] = seq
    Live.hits += 1
    Live.count += 1
    local errMs = ((clock() or Live.songTime) - seq.cross) * 1000
    Live.avg += (errMs - Live.avg) / Live.count
    if not seq.hold then
        seq.relJob = task.delay(Cfg.tapMs / 1000, function()
            seq.relJob = nil
            release(seq, false)
        end)
    end
end

local function arm(seq, due, now, dt)
    local song = clock() or Live.songTime
    local rate = Live.rate or 1
    local lead = math.clamp(dt * rate * 0.5, 0.001, 0.018)
    if Cfg.method == "Virtual Input" then
        lead = math.clamp(dt * rate * 1.25, 0.004, 0.028)
    end
    if seq.exact then
        cancel(seq, "job")
        if song >= due - lead then
            press(seq, now)
        end
        return
    end
    local wait = (due - song - lead) / rate
    if wait <= 0 then
        cancel(seq, "job")
        press(seq, now)
        return
    end
    if wait > 0.045 then
        cancel(seq, "job")
        return
    end
    if seq.job and math.abs(seq.jobAt - due) < 0.002 then
        return
    end
    cancel(seq, "job")
    seq.jobAt = due
    seq.job = task.delay(wait, function()
        seq.job = nil
        if canPlay(seq) and seq.cross then
            local at = clock()
            if at and at >= seq.cross + seq.bias - math.max(lead, 0.002) then
                press(seq, os.clock())
            end
        end
    end)
end

local function playSeq(seq, now, dt)
    if seq.dead then
        return
    end
    local lane = Live.lanes[seq.lane]
    local note = seq.note
    if not lane or note.Parent ~= lane.obj then
        drop(seq)
        return
    end
    if not Live.observe then
        cancel(seq, "job")
        seq.lastD, seq.lastAt, seq.cross, seq.speed = nil, nil, nil, nil
        seq.tailAt, seq.tailLen, seq.tailSpd, seq.endDue = nil, nil, nil, nil
        seq.samples, seq.prevDist = nil, nil
        return
    end
    if not note.Visible then
        return
    end
    local height = lane.obj.AbsoluteSize.Y
    if height <= 0 then
        return
    end
    local pos = note.Position.Y
    local rec = lane.rec.Position.Y
    local target = rec.Scale + rec.Offset / height
    local y = pos.Scale + pos.Offset / height
    local dir = Live.dir or (target >= 0.5 and 1 or -1)
    local dist = (target - y) * dir
    local speed = Live.speed
    local render = Live.renderTime
    local song = Live.songTime
    local body = note:FindFirstChild("HoldBody")
    local data = Live.chart[note]
    if data then
        seq.cross = data.time
        seq.exact = true
        seq.endDue = data.time + (data.duration or 0)
    end
    if seq.hold == nil then
        seq.hold = data and data.isHold == true or body ~= nil
        seq.bias = bias(seq.lane)
        seq.skip = Rng:NextNumber(0, 100) < Cfg.miss
    end
    if Live.held[seq.lane] == seq and seq.hold then
        if seq.exact and seq.endDue then
            local ending = seq.endDue + Cfg.tails / 1000
            seq.tailNear = song >= ending - 0.008
            if song >= ending then
                release(seq, true)
            end
            return
        end
        if not body then
            release(seq, true)
            return
        end
        local len = body.AbsoluteSize.Y / height
        if len <= 0 then
            seq.tailNear = true
            release(seq, true)
            return
        end
        if seq.tailAt and render > seq.tailAt and seq.tailLen and len < seq.tailLen then
            local v = (seq.tailLen - len) / (render - seq.tailAt)
            if v > 0.01 then
                seq.tailSpd = seq.tailSpd and seq.tailSpd * 0.75 + v * 0.25 or v
            end
        end
        if not seq.tailLen or len ~= seq.tailLen then
            seq.tailAt, seq.tailLen = render, len
        end
        local v = seq.tailSpd or speed
        if v and v > 0.01 then
            local ending = render + len / v + Cfg.tails / 1000
            seq.tailNear = song >= ending - 0.008
            if Cfg.tails < 0 and song >= ending then
                release(seq, true)
            elseif seq.tailNear and song >= ending + 0.015 then
                release(seq, true)
            end
        end
        return
    end
    if seq.done then
        return
    end
    if Live.active and (seq.skip or (seq.hold and not Cfg.holds) or (not seq.hold and not Cfg.taps) or not Cfg.lanes[seq.lane]) then
        seq.done = true
        seq.prev = nil
        if seq.skip then
            Live.skipped += 1
        end
        return
    end
    if not seq.exact and speed and speed > 0 and render and dist >= 0 and dist < Live.range - 0.0001 then
        if seq.prevDist ~= dist then
            local estimate = render + dist / speed
            local samples = seq.samples or {}
            seq.samples = samples
            samples[#samples + 1] = estimate
            if #samples > 5 then
                table.remove(samples, 1)
            end
            local sorted = table.clone(samples)
            table.sort(sorted)
            seq.cross = sorted[math.ceil(#sorted / 2)]
            seq.prevDist = dist
        end
    end
    if not seq.cross then
        if dist <= 0 and dist >= -0.035 and speed then
            seq.cross = render + dist / speed
        elseif dist < -0.035 and Live.active then
            seq.done = true
            seq.prev = nil
        end
        if not seq.cross then
            return
        end
    end
    if Live.active and song - seq.cross > 0.19 then
        seq.done = true
        seq.prev = nil
        cancel(seq, "job")
        return
    end
    if Live.active and canPlay(seq) then
        arm(seq, seq.cross + seq.bias, now, dt)
    end
end

local function visible(gui, name)
    local obj = gui:FindFirstChild(name)
    return obj and obj:IsA("GuiObject") and obj.Visible
end

local function focused()
    if type(isrbxactive) == "function" then
        local ok, val = pcall(isrbxactive)
        if ok then
            return val
        end
    end
    return Focus ~= false
end

local function tick(dt)
    local gui = Pg:FindFirstChild("GameplayGui")
    local field = gui and gui:FindFirstChild("Playfield")
    if not gui or not field then
        if Live.field then
            reset()
        end
        Live.gui = gui
        Live.status = "Waiting for gameplay GUI"
        return
    end
    if Live.gui ~= gui or Live.field ~= field then
        if not bind(gui, field) then
            Live.status = "Waiting for lane receptors"
            return
        end
    end
    local playing = gui.Enabled and field.Visible and not visible(gui, "CompleteOverlay") and not visible(gui, "FailOverlay")
    local countdown = playing and visible(gui, "CountdownOverlay")
    local pause = playing and visible(gui, "PauseFrame")
    local paused = countdown or pause
    local active = false
    local observe = false
    if Live.fault then
        Live.status = "Paused after error (reconnect to reset)"
        if not Live.flushed then
            Live.flushed = true
            flush()
        end
    elseif not Cfg.enabled then
        Live.status = "Disabled"
    elseif not playing then
        Live.status = "Waiting for song"
    elseif paused then
        Live.status = countdown and "Preparing countdown" or "Song paused"
        observe = countdown and not pause
    elseif Cfg.focus and not focused() then
        Live.status = "Waiting for Roblox focus"
    elseif Cfg.typing and Input:GetFocusedTextBox() then
        Live.status = "Paused while typing"
    else
        active = true
        observe = true
        Live.status = "Playing"
    end
    if Live.active and not active then
        for _, seq in Live.list do
            cancel(seq, "job")
        end
        if not paused or not Cfg.enabled then
            flush()
        end
    end
    if observe then
        if not Bridge then
            local mod = Rep:FindFirstChild("DuelBridge")
            if mod then
                local ok, val = pcall(require, mod)
                if ok then
                    Bridge = val
                end
            end
        end
        Api = Bridge and Bridge.gameplay
        if not Api or type(Api.getSongTime) ~= "function" or type(Api.getRenderTime) ~= "function" then
            active = false
            observe = false
            Live.status = "Waiting for timing interface"
        else
            local k = Api.getConstants()
            local mult = math.clamp(math.floor((tonumber(Plr:GetAttribute("NoteScrollSpeed")) or 1) * 10 + 0.5) / 10, 0.1, 5)
            Live.range = math.abs(k.RECEPTOR_Y - k.NOTE_START_Y)
            Live.dir = k.TRAVEL_SIGN
            Live.speed = Live.range * mult / math.max(k.SCROLL_SPEED, 0.01)
            Live.rate = math.max(tonumber(Plr:GetAttribute("SongRate")) or 1, 0.1)
            local render = Api.getRenderTime()
            local song = Api.getSongTime()
            if type(render) ~= "number" or type(song) ~= "number" or render ~= render or song ~= song then
                active, observe = false, false
                Live.status = "Waiting for valid song clock"
            else
                local last = Live.renderTime
                if last and (render < last - 0.025 or render - last > math.max(dt * Live.rate * 5, 0.15)) then
                    for _, seq in Live.list do
                        cancel(seq, "job")
                        seq.samples, seq.prevDist, seq.cross = nil, nil, nil
                    end
                end
                Live.renderTime, Live.songTime = render, song
                updateChart()
                if countdown and type(Api.isClockLive) == "function" and not Api.isClockLive() then
                    observe = false
                end
            end
        end
    end
    Live.active = active
    Live.observe = observe
    local now = os.clock()
    local i = 1
    while i <= #Live.list do
        local seq = Live.list[i]
        if seq.dead then
            table.remove(Live.list, i)
        else
            playSeq(seq, now, dt)
            i += 1
        end
    end
end

local Win = Lib:CreateWindow({
    EnableSidebarResize = true,
    EnableCompacting = true,
    AlwaysOnTop = false,
    Title = "A Rhythm Game",
    Footer = "Autoplayer | ltseverydayyou",
    Center = true,
    AutoShow = true,
    Resizable = true,
    Size = UDim2.fromOffset(650, 540),
    CornerRadius = 6,
    ShowCustomCursor = false,
    ShowMobileButtons = true,
    MobileButtonsSide = "Right",
    NotifySide = "Right"
})
local Main = Win:AddTab("Main", "music")
local Tune = Win:AddTab("Timing", "sliders-horizontal")
local Sets = Win:AddTab("Settings", "settings")
local Play = Main:AddLeftGroupbox("Autoplayer", "play")
local Info = Main:AddRightGroupbox("Live session", "activity")
local Lanes = Main:AddRightGroupbox("Lanes", "columns-4")
local Timing = Tune:AddLeftGroupbox("Timing", "timer")
local Rates = Tune:AddRightGroupbox("Custom accuracy", "chart-no-axes-combined")
local Shift = Tune:AddRightGroupbox("Lane offsets", "move-horizontal")
local Menu = Sets:AddLeftGroupbox("Menu", "panel-top")

Play:AddToggle("Enabled", {Text = "Autoplayer", Default = false})
    :AddKeyPicker("PlayKey", {Default = "F6", SyncToggleState = true, Mode = "Toggle", Text = "Autoplayer"})
Play:AddDropdown("Method", {
    Text = "Input method",
    Values = Methods,
    Default = Default,
    Tooltip = "Virtual Input sends keyboard events. firesignal uses matching controller callbacks when available, otherwise gameplay signals."
})
Play:AddDropdown("Preset", {
    Text = "Accuracy preset",
    Values = {"Perfect", "Natural", "Great", "Good", "Custom"},
    Default = "Perfect",
    Tooltip = "Natural mixes Perfect, Great and Good. Custom uses the weights on the Timing tab."
})
Play:AddToggle("Taps", {Text = "Play tap notes", Default = true})
Play:AddToggle("Holds", {Text = "Play hold notes", Default = true})
Play:AddToggle("Focus", {Text = "Pause when unfocused", Default = false})
Play:AddToggle("Typing", {Text = "Pause while typing", Default = true})
Play:AddButton("Release all keys", function()
    flush()
end)
Play:AddButton("Reconnect to game", function()
    reset()
    Live.gui = nil
    Live.fault, Live.flushed, Live.faultAt = false, false, nil
    Live.error = ""
end)

local Status = Info:AddLabel("Status: Connecting", true)
local Song = Info:AddLabel("Song: -", true)
local Stats = Info:AddLabel("Perfect 0 | Great 0\nGood 0 | Bad 0 | Miss 0", true)
local Counts = Info:AddLabel("Pressed 0 | Holds 0\nSkipped 0 | Mean timing 0 ms", true)
local Err = Info:AddLabel("", true)

Info:AddButton("Reset session counters", function()
    Live.hits, Live.tails, Live.skipped, Live.avg, Live.count = 0, 0, 0, 0, 0
end)

for lane = 1, 4 do
    Lanes:AddToggle("Lane" .. lane, {Text = "Lane " .. lane, Default = true})
    Shift:AddSlider("Shift" .. lane, {Text = "Lane " .. lane .. " offset (ms)", Default = 0, Min = -100, Max = 100, Rounding = 0})
end

Timing:AddSlider("Offset", {Text = "Global hit offset (ms)", Default = 0, Min = -150, Max = 150, Rounding = 0})
Timing:AddLabel("Negative hits early; positive hits late.", true)
Timing:AddSlider("Jitter", {Text = "Custom timing variation (ms)", Default = 8, Min = 0, Max = 30, Rounding = 0})
Timing:AddSlider("Tail", {Text = "Hold release offset (ms)", Default = 0, Min = -150, Max = 100, Rounding = 0})
Timing:AddLabel("Hold release follows the visible shrinking hold body.", true)
Timing:AddSlider("TapMs", {Text = "Tap key duration (ms)", Default = 12, Min = 1, Max = 100, Rounding = 0})
Timing:AddSlider("Miss", {Text = "Intentional miss chance (%)", Default = 0, Min = 0, Max = 50, Rounding = 1})
Timing:AddButton("Reset timing", function()
    for key, value in {Offset = 0, Jitter = 8, Tail = 0, TapMs = 12, Miss = 0, Great = 12, Good = 3, Bad = 0} do
        Opt[key]:SetValue(value)
    end
    for lane = 1, 4 do
        Opt["Shift" .. lane]:SetValue(0)
    end
    Opt.Preset:SetValue("Perfect")
end)

Rates:AddLabel("Used by the Custom preset. The remaining percentage is Perfect.", true)
Rates:AddSlider("Great", {Text = "Great weight (%)", Default = 12, Min = 0, Max = 100, Rounding = 0})
Rates:AddSlider("Good", {Text = "Good weight (%)", Default = 3, Min = 0, Max = 100, Rounding = 0})
Rates:AddSlider("Bad", {Text = "Bad weight (%)", Default = 0, Min = 0, Max = 100, Rounding = 0})
Rates:AddLabel("Exact chart timing when available; rendered notes are the fallback.", true)

Menu:AddLabel("Menu key"):AddKeyPicker("MenuKey", {Default = "RightShift", NoUI = true, Text = "Menu key"})
Menu:AddToggle("KeyMenu", {Text = "Show keybind list", Default = false})
Menu:AddToggle("CustomPtr", {Text = "Custom cursor", Default = false})
Menu:AddToggle("KeyVis", {Text = "Keybind visibility controls", Default = false})
Menu:AddToggle("Top", {Text = "Always on top", Default = false})
Menu:AddToggle("Compact", {Text = "Compact sidebar", Default = false})
Menu:AddDropdown("Dpi", {Text = "UI scale", Values = {"50%", "75%", "85%", "100%", "115%", "125%", "150%", "175%", "200%"}, Default = "100%"})
Menu:AddSlider("Corners", {Text = "Corner radius", Default = 6, Min = 0, Max = 12, Rounding = 0})
Menu:AddButton("Unload", function()
    Lib:Unload()
end)
Lib.ToggleKeybind = Opt.MenuKey
Lib.KeybindFrame.Visible = false



local Step = Name .. "_Render"

local function clean()
    if Live.dead then
        return
    end
    Live.dead = true
    Run:UnbindFromRenderStep(Step)
    Cfg.enabled = false
    reset()
    for _, con in Cons do
        con:Disconnect()
    end
    table.clear(Cons)
    if Mark.Parent then
        Mark:Destroy()
    end
end

Lib:OnUnload(clean)

local function changed(key, field, toggle)
    local ctrl = toggle and Tog[key] or Opt[key]
    ctrl:OnChanged(function(value)
        Cfg[field] = value
        if key == "Enabled" then
            if value then
                Live.fault, Live.flushed, Live.faultAt = false, false, nil
                Live.error = ""
            else
                Live.active = false
                flush()
            end
        elseif key == "Method" then
            flush()
        end
    end)
end

for key, field in {Enabled = "enabled", Taps = "taps", Holds = "holds", Focus = "focus", Typing = "typing"} do
    changed(key, field, true)
end
for key, field in {Method = "method", Preset = "preset", Offset = "offset", Jitter = "jitter", Tail = "tails", TapMs = "tapMs", Miss = "miss", Great = "great", Good = "good", Bad = "bad"} do
    changed(key, field, false)
end

for lane = 1, 4 do
    Tog["Lane" .. lane]:OnChanged(function(value)
        Cfg.lanes[lane] = value
        if not value and Live.held[lane] then
            release(Live.held[lane], false)
        end
    end)
    Opt["Shift" .. lane]:OnChanged(function(value)
        Cfg.shifts[lane] = value
    end)
end

Tog.KeyMenu:OnChanged(function(value)
    Lib.KeybindFrame.Visible = value
end)
Tog.KeyVis:OnChanged(function(value)
    Lib.KeybindMenu:SetVisibilityControl(value)
end)
Tog.CustomPtr:OnChanged(function(value)
    Lib.ShowCustomCursor = value
end)
Tog.Top:OnChanged(function(value)
    Win:SetAlwaysOnTop(value)
end)
Tog.Compact:OnChanged(function(value)
    Win:SetCompact(value)
end)
Opt.Dpi:OnChanged(function(value)
    local dpi = tonumber((value:gsub("%%", "")))
    if dpi then
        Lib:SetDPIScale(dpi)
    end
end)
Opt.Corners:OnChanged(function(value)
    Win:SetCornerRadius(value)
end)

local function label(root, name)
    local obj = root and root:FindFirstChild(name, true)
    return obj and obj:IsA("TextLabel") and obj.Text or ""
end

local function snapshot()
    local hud = Live.gui and Live.gui:FindFirstChild("HUD")
    local judges = {}
    for _, name in {"PERFECT", "GREAT", "GOOD", "BAD", "MISS"} do
        local raw = label(hud, name .. "Count")
        judges[name] = tonumber((raw:gsub(",", "")):match("%d+")) or 0
    end
    local held = 0
    for _ in Live.held do
        held += 1
    end
    local main = Pg:FindFirstChild("MainMenu")
    local info = main and main:FindFirstChild("SongInfoPanel", true)
    return {
        enabled = Cfg.enabled,
        status = Live.status,
        error = Live.error,
        uiError = Live.uiError,
        fault = Live.fault,
        method = Cfg.method,
        inputRoute = Live.inputRoute,
        timeRoute = Live.timeRoute,
        preset = Cfg.preset,
        played = Live.hits,
        holds = Live.tails,
        skipped = Live.skipped,
        mean = Live.avg,
        held = held,
        tracked = #Live.list,
        judges = judges,
        song = label(info, "SongName"),
        difficulty = label(info, "Difficulty"),
        timer = label(hud, "TimerLabel"),
        dpi = Lib.DPIScale,
        clockDelta = Live.renderTime and (Live.renderTime - Live.songTime) * 1000 or 0,
        songRate = Live.rate
    }
end

Mark.OnInvoke = function(cmd, key, value)
    if cmd == "unload" then
        Lib:Unload()
        return true
    elseif cmd == "menu" then
        Win:Toggle(key)
        return true
    elseif cmd == "set" then
        local ctrl = Tog[key] or Opt[key]
        if ctrl then
            ctrl:SetValue(value)
            return true
        end
        return false
    end
    return snapshot()
end

local function refresh()
    local s = snapshot()
    Status:SetText("Status: " .. s.status .. " | " .. s.method .. "\nInput: " .. s.inputRoute .. "\nTiming: " .. s.timeRoute)
    local song = s.song ~= "" and s.song or "-"
    Song:SetText("Song: " .. song .. (s.difficulty ~= "" and " | " .. s.difficulty or ""))
    local j = s.judges
    Stats:SetText(string.format("Perfect %d | Great %d\nGood %d | Bad %d | Miss %d", j.PERFECT, j.GREAT, j.GOOD, j.BAD, j.MISS))
    Counts:SetText(string.format("Pressed %d | Holds %d\nSkipped %d | Mean timing %.1f ms\nTracking %d | Keys held %d", s.played, s.holds, s.skipped, s.mean, s.tracked, s.held))
    local msg = s.error ~= "" and s.error or s.uiError
    Err:SetText(msg == "" and "" or ("Last error: " .. msg))
end

Theme:SetLibrary(Lib)
Save:SetLibrary(Lib)
Theme:SetFolder("Vyperia/ARhythmGame")
Save:SetFolder("Vyperia/ARhythmGame")
Save:SetIgnoreIndexes({"MenuKey", "PlayKey", "Enabled", "Method"})
Save:IgnoreThemeSettings()
Save:BuildConfigSection(Sets)
Theme:ApplyToTab(Sets)
Save:LoadAutoloadConfig()
Tog.Enabled:SetValue(false)

table.insert(Cons, Input.WindowFocused:Connect(function()
    Focus = true
end))
table.insert(Cons, Input.WindowFocusReleased:Connect(function()
    Focus = false
    if Cfg.focus then
        Live.active = false
        flush()
    end
end))

Run:BindToRenderStep(Step, Enum.RenderPriority.Last.Value + 1, function(dt)
    if type(setthreadidentity) == "function" then
        setthreadidentity(8)
    end
    if Live.dead then
        return
    end
    local ok, err = pcall(tick, dt)
    if not ok then
        fail(err, "Scheduler")
        if not Live.flushed then
            Live.flushed = true
            flush()
        end
        Live.status = "Paused after error (reconnect to reset)"
    end
    if os.clock() >= Live.uiAt then
        Live.uiAt = os.clock() + 0.25
        if type(setthreadidentity) == "function" then
            setthreadidentity(8)
        end
        local good, why = pcall(refresh)
        if not good then
            Live.uiError = "UI: " .. tostring(why)
        else
            Live.uiError = ""
        end
    end
end)

Lib:Notify({Title = "A Rhythm Game", Description = Mobile and "Use the mobile menu to toggle autoplay." or "F6 toggles autoplay. Right Shift opens the menu.", Time = 5})

return {Unload = function() Lib:Unload() end, Status = snapshot}