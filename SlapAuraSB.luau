if game.GameId ~= 2380077519 then
    return
end

local SR = loadstring(game:HttpGet("https://ltseverydayyou.github.io/ServiceResolver.luau"))()
local Players = SR.cs("Players", cloneref)
local Reps = SR.cs("ReplicatedStorage", cloneref)
local Run = SR.gs("RunService")
local Work = SR.gs("Workspace")
local Me = Players.LocalPlayer

local base = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"

local function loadLib(file)
    local src = game:HttpGet(base .. file)
    local fn, err = loadstring(src)
    if not fn then
        error(err)
    end
    return fn()
end

local Lib = loadLib("Library.lua")
local Themes = loadLib("addons/ThemeManager.lua")
local Saves = loadLib("addons/SaveManager.lua")

local env = type(getgenv) == "function" and getgenv() or nil
if env and type(env.SlapAuraSB) == "table" and type(env.SlapAuraSB.stop) == "function" then
    pcall(env.SlapAuraSB.stop)
end

local rt = {
    alive = true,
    cons = {},
    ball = nil,
    last = {},
    friend = {},
    pending = {},
    cycle = 0,
    nextAll = 0,
    hitCount = 0,
    swingCount = 0,
    nextSwing = 0,
    startSlaps = 0,
    lastHit = "-",
    lib = Lib
}

local cfg = {
    on = false,
    mode = "Enter",
    radius = 17.5,
    delay = 0.85,
    cap = 6,
    friends = false,
    pick = "Auto (Glove)",
    arena = true,
    dead = true,
    rag = false,
    wall = false,
    show = false,
    remote = "",
    selfArena = true
}

local function bind(con)
    rt.cons[#rt.cons + 1] = con
    return con
end

local function destroyBall()
    if rt.ball then
        rt.ball:Destroy()
        rt.ball = nil
    end
end

function rt.stop()
    if not rt.alive then
        return
    end
    rt.alive = false
    cfg.on = false
    for _, con in rt.cons do
        pcall(function()
            con:Disconnect()
        end)
    end
    table.clear(rt.cons)
    destroyBall()
    if env and env.SlapAuraSB == rt then
        env.SlapAuraSB = nil
    end
    if rt.lib and not rt.lib.Unloaded then
        pcall(function()
            rt.lib:Unload()
        end)
    end
end

if env then
    env.SlapAuraSB = rt
end

local function notify(msg)
    if rt.alive and not Lib.Unloaded then
        Lib:Notify({ Title = "Slap Aura", Description = msg, Time = 3 })
    end
end

local function root(ch)
    return ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso"))
end

local function arenaFlag(ch)
    if not ch then
        return false
    end
    local f = ch:FindFirstChild("isInArena") or ch:FindFirstChild("IsInDefaultArena")
    return f and f:IsA("BoolValue") and f.Value or false
end

local function isRagdolled(ch)
    local f = ch:FindFirstChild("Ragdolled") or ch:FindFirstChild("ragdoll")
    if f and f:IsA("BoolValue") then
        return f.Value
    end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    return hum and hum.PlatformStand or false
end

local function friendCheck(p)
    local uid = p.UserId
    if rt.friend[uid] ~= nil then
        return rt.friend[uid]
    end
    if not rt.pending[uid] then
        rt.pending[uid] = true
        task.spawn(function()
            local ok, val = pcall(function()
                return Me:IsFriendsWith(uid)
            end)
            if rt.alive then
                rt.friend[uid] = ok and val or false
                rt.pending[uid] = nil
            end
        end)
    end
    return true
end

local legacyMode = "All Detected (Legacy)"
local autoMode = "Auto (Glove)"
local swingMode = "Native Swing"
local cfgModes = { autoMode, swingMode, legacyMode }

local found = {}
local paths = {}
local hitList = {}
local picker
local dirty = false
local lastSync = 0

local function remotePath(obj)
    local parts = { obj.Name }
    local parent = obj.Parent
    while parent and not parent:IsA("ReplicatedStorage") do
        table.insert(parts, 1, parent.Name)
        parent = parent.Parent
    end
    return table.concat(parts, ".")
end

local function isHit(obj)
    if not obj:IsA("RemoteEvent") then
        return false
    end
    local name = obj.Name:lower()
    return name:find("hit", 1, true) ~= nil or name == "disarmh" or name == "b" or name == "htstun"
end

local function addRemote(obj)
    if not obj:IsA("RemoteEvent") then
        return
    end
    local path = remotePath(obj)
    if found[path] ~= obj then
        found[path] = obj
        dirty = true
    end
end

local function dropRemote(obj)
    for path, remote in found do
        if remote == obj then
            found[path] = nil
            dirty = true
        end
    end
end

local function refreshRemotes()
    table.clear(found)
    for _, obj in SR.cm("ReplicatedStorage", "GetDescendants") or Reps:GetDescendants() do
        addRemote(obj)
    end
    dirty = true
end

local function syncRemotes()
    if not dirty then
        return
    end
    dirty = false
    table.clear(paths)
    table.clear(hitList)
    for path, remote in found do
        if remote.Parent then
            paths[#paths + 1] = path
            if isHit(remote) then
                hitList[#hitList + 1] = remote
            end
        else
            found[path] = nil
        end
    end
    table.sort(paths)
    table.sort(hitList, function(a, b)
        return remotePath(a) < remotePath(b)
    end)
    if picker then
        local values = { autoMode, swingMode, legacyMode }
        for _, path in paths do
            values[#values + 1] = path
        end
        local old = picker.Value
        picker:SetValues(values)
        if old and table.find(values, old) then
            if picker.Value ~= old then
                picker:SetValue(old)
            end
        elseif old then
            picker:SetValue(legacyMode)
        end
    end
end

local function getRemote(path)
    if type(path) ~= "string" or path == "" then
        return nil
    end
    local rem = found[path]
    if rem and rem.Parent then
        return rem
    end
    local node = Reps
    local name = path:gsub("^ReplicatedStorage%.", "")
    for part in name:gmatch("[^.]+") do
        node = node and node:FindFirstChild(part)
    end
    if node and node:IsA("RemoteEvent") then
        return node
    end
    return nil
end

local function gloveName()
    local stats = Me:FindFirstChild("leaderstats")
    local glove = stats and stats:FindFirstChild("Glove")
    return glove and tostring(glove.Value) or "Default"
end

local function equipped()
    local ch = Me.Character
    if ch then
        for _, item in ch:GetChildren() do
            if item:IsA("Tool") then
                return item
            end
        end
    end
    return nil
end

local function hitRemotes(tool)
    if cfg.remote ~= "" then
        local rem = getRemote(cfg.remote)
        return rem and { rem } or {}
    end
    if cfg.pick == swingMode then
        return {}
    end
    if cfg.pick == legacyMode then
        return hitList
    end
    if cfg.pick ~= autoMode then
        local rem = getRemote(cfg.pick)
        return rem and { rem } or {}
    end
    if tool and tool:FindFirstChild("Cooldowns") and getRemote("Remotes.OnSwing") then
        return {}
    end
    local glove = ((tool and tool.Name) or gloveName()):lower():gsub("[^%w]", "")
    local chosen = {}
    local general
    for _, rem in hitList do
        local name = rem.Name:lower():gsub("[^%w]", "")
        if name == glove .. "hit" or name == "hit" .. glove then
            chosen[#chosen + 1] = rem
        end
        if name == "generalhit" then
            general = rem
        end
    end
    if #chosen == 0 and general then
        chosen[1] = general
    end
    return chosen
end

refreshRemotes()
syncRemotes()
bind(Reps.DescendantAdded:Connect(addRemote))
bind(Reps.DescendantRemoving:Connect(dropRemote))

local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Exclude
cast.IgnoreWater = true

local function visible(from, to, ch)
    if not cfg.wall then
        return true
    end
    local res = Work:Raycast(from.Position, to.Position - from.Position, cast)
    return not res or res.Instance:IsDescendantOf(ch)
end

local function findTargets()
    local ch = Me.Character
    local r = root(ch)
    if not r then
        return {}, nil
    end
    if cfg.selfArena and not arenaFlag(ch) then
        return {}, r
    end
    if cfg.wall then
        cast.FilterDescendantsInstances = { ch }
    end
    local found = {}
    local maxSq = cfg.radius * cfg.radius
    for _, p in Players:GetPlayers() do
        if p ~= Me then
            local other = p.Character
            local rp = root(other)
            if rp then
                local offset = rp.Position - r.Position
                local dist = offset:Dot(offset)
                if dist <= maxSq and (not cfg.arena or arenaFlag(other)) then
                    local hum = other:FindFirstChildOfClass("Humanoid")
                    local alive = not cfg.dead or (hum and hum.Health > 0)
                    if alive and (not cfg.rag or not isRagdolled(other)) then
                        if (not cfg.friends or not friendCheck(p)) and visible(r, rp, other) then
                            found[#found + 1] = { player = p, part = rp, dist = dist }
                        end
                    end
                end
            end
        end
    end
    table.sort(found, function(a, b)
        if a.dist == b.dist then
            return a.player.UserId < b.player.UserId
        end
        return a.dist < b.dist
    end)
    return found, r
end

local function sendHit(remotes, target)
    if not rt.alive or not cfg.on or not target.part.Parent then
        return false
    end
    local sent = 0
    for _, remote in remotes do
        if remote.Parent then
            local ok = pcall(remote.FireServer, remote, target.part)
            if ok then
                sent += 1
            end
        end
    end
    if sent > 0 then
        rt.hitCount += sent
        rt.lastHit = target.player.Name
        return true
    end
    return false
end

local anti = {
    on = false,
    active = false,
    untilTime = 0,
    blocks = 0,
    forces = 0
}
rt.anti = anti

local function antiStep(ch)
    if not rt.alive or not anti.on then
        return
    end
    ch = ch or Me.Character
    if not ch then
        return
    end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local rp = root(ch)
    if not hum or hum.Health <= 0 or not rp then
        anti.active = false
        return
    end

    local now = os.clock()
    local rag = ch:FindFirstChild("Ragdolled")
    local down = rag and rag:IsA("BoolValue") and rag.Value or false
    local active = down or now < anti.untilTime
    local velocity = rp.AssemblyLinearVelocity

    if down then
        anti.untilTime = now + 0.35
    elseif not active then
        local horizontal = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
        if horizontal > 80 or velocity.Y > 85 then
            active = true
        else
            for _, part in ch:GetChildren() do
                if part:IsA("BasePart") then
                    for _, obj in part:GetChildren() do
                        if obj:IsA("LinearVelocity") or obj:IsA("AngularVelocity") or obj:IsA("BodyVelocity") or obj:IsA("BodyAngularVelocity") then
                            active = true
                            break
                        end
                    end
                    if active then
                        break
                    end
                end
            end
        end
        if active then
            anti.untilTime = now + 0.5
        end
    end
    anti.active = active
    if not active then
        return
    end

    for _, part in ch:GetChildren() do
        if part:IsA("BasePart") then
            for _, obj in part:GetChildren() do
                if obj:IsA("LinearVelocity") then
                    if obj.Enabled then
                        obj.Enabled = false
                        anti.forces += 1
                    end
                elseif obj:IsA("AngularVelocity") then
                    if obj.Enabled then
                        obj.Enabled = false
                        anti.forces += 1
                    end
                elseif obj:IsA("BodyVelocity") then
                    if obj.MaxForce ~= Vector3.zero then
                        obj.MaxForce = Vector3.zero
                        obj.Velocity = Vector3.zero
                        anti.forces += 1
                    end
                elseif obj:IsA("BodyAngularVelocity") then
                    if obj.MaxTorque ~= Vector3.zero then
                        obj.MaxTorque = Vector3.zero
                        obj.AngularVelocity = Vector3.zero
                        anti.forces += 1
                    end
                elseif obj:IsA("VectorForce") then
                    if obj.Force ~= Vector3.zero then
                        obj.Force = Vector3.zero
                        anti.forces += 1
                    end
                elseif obj:IsA("BodyForce") then
                    if obj.Force ~= Vector3.zero then
                        obj.Force = Vector3.zero
                        anti.forces += 1
                    end
                end
            end

            if not part.Anchored then
                local v = part.AssemblyLinearVelocity
                local nextV = Vector3.new(0, math.min(v.Y, 0), 0)
                if (v - nextV).Magnitude > 0.01 then
                    part.AssemblyLinearVelocity = nextV
                    anti.blocks += 1
                end
                if part.AssemblyAngularVelocity.Magnitude > 0.01 then
                    part.AssemblyAngularVelocity = Vector3.zero
                end
            end
        end
    end
end

bind(Run.PreSimulation:Connect(function()
    antiStep()
end))

local function updateBall(r)
    if not cfg.show or not cfg.on or not r then
        destroyBall()
        return
    end
    local b = rt.ball
    if not b then
        b = Instance.new("Part")
        b.Name = "SlapAuraRange"
        b.Shape = Enum.PartType.Ball
        b.Anchored = true
        b.CanCollide = false
        b.CanTouch = false
        b.CanQuery = false
        b.CastShadow = false
        b.Material = Enum.Material.ForceField
        b.Transparency = 0.82
        b.Color = Color3.fromRGB(102, 145, 255)
        b.Parent = Work
        rt.ball = b
    end
    local size = Vector3.new(cfg.radius * 2, cfg.radius * 2, cfg.radius * 2)
    if b.Size ~= size then
        b.Size = size
    end
    b.CFrame = r.CFrame
end

bind(Players.PlayerRemoving:Connect(function(p)
    rt.last[p.UserId] = nil
    rt.friend[p.UserId] = nil
    rt.pending[p.UserId] = nil
end))

bind(Me.CharacterRemoving:Connect(function()
    table.clear(rt.last)
    destroyBall()
    rt.nextAll = 0
    rt.nextSwing = 0
end))

local win = Lib:CreateWindow({
    Title = "Slap Aura | Slap Battles",
    Footer = "Obsidian Edition",
    Size = UDim2.fromOffset(610, 460),
    Center = true,
    AutoShow = true,
    ShowMobileButtons = true,
    CornerRadius = 6,
    EnableCompacting = true,
    EnableSidebarResize = true,
    Animations = {
        ToggleWindow = true,
        TabSwitch = true,
        Groupbox = true,
        Dropdown = true
    }
})

local tabs = {
    Combat = win:AddTab("Combat", "swords"),
    Targets = win:AddTab("Targets", "crosshair"),
    Utility = win:AddTab("Utility", "wrench"),
    Settings = win:AddTab("UI Settings", "settings")
}

local main = tabs.Combat:AddGroupbox({ Side = "Left", Name = "Auto Slap", IconName = "hand" })
local timing = tabs.Combat:AddGroupbox({ Side = "Right", Name = "Timing & Range", IconName = "sliders-horizontal" })
local filters = tabs.Targets:AddGroupbox({ Side = "Left", Name = "Target Filters", IconName = "shield-check" })
local network = tabs.Targets:AddGroupbox({ Side = "Right", Name = "Hit Remote", IconName = "network" })
local utils = tabs.Utility:AddGroupbox({ Side = "Left", Name = "Abilities", IconName = "zap" })
local physics = tabs.Utility:AddGroupbox({ Side = "Left", Name = "Anti-Fling", IconName = "shield" })
local info = tabs.Utility:AddGroupbox({ Side = "Right", Name = "Session", IconName = "activity" })
local menu = tabs.Settings:AddGroupbox({ Side = "Left", Name = "Window", IconName = "settings" })

main:AddToggle("AuraOn", {
    Text = "Auto Slap",
    Default = false,
    Callback = function(value)
        cfg.on = value
        table.clear(rt.last)
        rt.nextAll = 0
        rt.nextSwing = 0
        if not value then
            destroyBall()
        end
    end
})

main:AddDropdown("AuraMode", {
    Text = "Slap Mode",
    Values = { "Enter", "All", "Nearest", "Cycle" },
    Default = 1,
    Callback = function(value)
        cfg.mode = value
        table.clear(rt.last)
        rt.nextAll = 0
        rt.cycle = 0
    end
})

main:AddLabel("Enter: independent cooldown per player.")
main:AddLabel("All: hit nearby targets in a batch.")
main:AddLabel("Nearest: focus the closest target.")
main:AddLabel("Cycle: rotate through nearby targets.")

timing:AddSlider("AuraRadius", {
    Text = "Radius",
    Min = 1,
    Max = 35,
    Default = cfg.radius,
    Rounding = 1,
    Suffix = " studs",
    Compact = true,
    Callback = function(value)
        cfg.radius = value
    end
})

timing:AddSlider("AuraDelay", {
    Text = "Hit Interval",
    Min = 0.08,
    Max = 3,
    Default = cfg.delay,
    Rounding = 2,
    Suffix = " sec",
    Compact = true,
    Callback = function(value)
        cfg.delay = math.max(0.08, value)
    end
})

timing:AddSlider("AuraCap", {
    Text = "Max Hits Per Cycle",
    Min = 1,
    Max = 16,
    Default = cfg.cap,
    Rounding = 0,
    Compact = true,
    Callback = function(value)
        cfg.cap = value
    end
})

timing:AddToggle("AuraShow", {
    Text = "Show Range Sphere",
    Default = false,
    Callback = function(value)
        cfg.show = value
        if not value then
            destroyBall()
        end
    end
})

filters:AddToggle("AuraFriends", {
    Text = "Ignore Friends",
    Default = false,
    Callback = function(value)
        cfg.friends = value
    end
})

filters:AddToggle("AuraArena", {
    Text = "Targets Must Be In Arena",
    Default = true,
    Callback = function(value)
        cfg.arena = value
    end
})

filters:AddToggle("AuraSelfArena", {
    Text = "Only Slap While In Arena",
    Default = true,
    Callback = function(value)
        cfg.selfArena = value
    end
})

filters:AddToggle("AuraDead", {
    Text = "Skip Dead Players",
    Default = true,
    Callback = function(value)
        cfg.dead = value
    end
})

filters:AddToggle("AuraRag", {
    Text = "Skip Ragdolled Players",
    Default = false,
    Callback = function(value)
        cfg.rag = value
    end
})

filters:AddToggle("AuraWall", {
    Text = "Require Line of Sight",
    Default = false,
    Callback = function(value)
        cfg.wall = value
    end
})

network:AddLabel("Auto activates your glove, then uses its hit remote.")
network:AddLabel("Native Swing uses the glove's normal attack only.")
network:AddLabel("All ReplicatedStorage remotes stay searchable.")
network:AddDropdown("AuraPick", {
    Text = "Hit Remote / Strategy",
    Values = cfgModes,
    Default = autoMode,
    Searchable = true,
    MaxVisibleDropdownItems = 12,
    Callback = function(value)
        cfg.pick = value
        table.clear(rt.last)
        rt.nextAll = 0
    end
})
picker = Lib.Options.AuraPick
dirty = true
syncRemotes()

network:AddButton("Refresh Remote List", function()
    refreshRemotes()
    syncRemotes()
    notify("Found " .. tostring(#paths) .. " remotes (" .. tostring(#hitList) .. " hit candidates).")
end)

network:AddLabel("Manual override takes priority over the dropdown.")
network:AddInput("AuraRemote", {
    Text = "Manual Remote",
    Default = "",
    Placeholder = "Auto (e.g. GeneralHit)",
    Finished = true,
    ClearTextOnFocus = false,
    Callback = function(value)
        cfg.remote = tostring(value or ""):match("^%s*(.-)%s*$")
        rt.nextAll = 0
        if cfg.remote ~= "" and not getRemote(cfg.remote) then
            notify("Remote not found: " .. cfg.remote)
        end
    end
})

network:AddButton("Clear Manual Override", function()
    Lib.Options.AuraRemote:SetValue("")
end)

local status = network:AddLabel("Selected remote: checking...", true)
local rcount = network:AddLabel("Remotes: " .. tostring(#paths) .. " | Hit candidates: " .. tostring(#hitList), true)
physics:AddToggle("AuraAntiFling", {
    Text = "Anti-Fling (Keep Ragdoll)",
    Default = false,
    Callback = function(value)
        anti.on = value
        if not value then
            anti.active = false
            anti.untilTime = 0
        end
    end
})
physics:AddLabel("Stops knockback launches while keeping ragdoll.")
physics:AddLabel("May not block server-controlled movement.")
local antiStatus = physics:AddLabel("Protection: OFF", true)

local counter = info:AddLabel("Remote requests: 0", true)
local swings = info:AddLabel("Glove activations: 0", true)
local actual = info:AddLabel("Slaps gained this session: 0", true)
local last = info:AddLabel("Last target: -", true)
local tracked = info:AddLabel("Targets in radius: 0", true)

utils:AddButton("Ghost Invisibility", function()
    local stats = Me:FindFirstChild("leaderstats")
    local slap = stats and stats:FindFirstChild("Slaps")
    if not slap or tonumber(slap.Value) < 666 then
        notify("Ghost requires 666 slaps.")
        return
    end
    local ghost = Work:FindFirstChild("Lobby")
    ghost = ghost and ghost:FindFirstChild("Ghost")
    local cd = ghost and ghost:FindFirstChildOfClass("ClickDetector")
    if cd and type(fireclickdetector) == "function" then
        pcall(fireclickdetector, cd)
    end
    local remote = getRemote("Ghostinvisibilityactivated")
    if remote then
        pcall(function()
            remote:FireServer()
        end)
        notify("Ghost activation sent.")
    else
        notify("Ghost remote is unavailable.")
    end
end)

utils:AddButton("Disable Ghost Invisibility", function()
    local remote = getRemote("Ghostinvisibilitydeactivated")
    if remote then
        pcall(function()
            remote:FireServer()
        end)
        notify("Ghost deactivation sent.")
    else
        notify("Ghost remote is unavailable.")
    end
end)

menu:AddButton("Unload Slap Aura", function()
    rt.stop()
end)

Lib:OnUnload(function()
    rt.stop()
end)

Themes:SetLibrary(Lib)
Saves:SetLibrary(Lib)
Saves:IgnoreThemeSettings()
Themes:SetFolder("SlapAuraSB")
Saves:SetFolder("SlapAuraSB/SlapBattles")
Saves:BuildConfigSection(tabs.Settings)
Themes:ApplyToTab(tabs.Settings)
Themes:LoadDefault()
Saves:LoadAutoloadConfig()
if picker.Value == legacyMode then
    picker:SetValue(autoMode)
    notify("Switched from Legacy to Auto. Legacy remains selectable.")
end
local stats = Me:FindFirstChild("leaderstats")
local slap = stats and stats:FindFirstChild("Slaps")
rt.startSlaps = slap and tonumber(slap.Value) or 0

local scan = 0
local uiClock = 0

bind(Run.Heartbeat:Connect(function(dt)
    if not rt.alive then
        return
    end
    antiStep()
    scan += dt
    uiClock += dt
    local char = Me.Character
    local meRoot = root(char)
    if cfg.show and cfg.on then
        updateBall(meRoot)
    elseif rt.ball then
        destroyBall()
    end

    if scan < 0.07 then
        return
    end
    scan = 0

    local targets = {}
    local tool = equipped()
    if cfg.on and meRoot and tool and (not cfg.selfArena or arenaFlag(char)) then
        targets = findTargets()
        local remotes = hitRemotes(tool)
        local now = os.clock()
        local count = #targets
        local swung = false

        local function attack(target)
            if not target.part.Parent then
                return false
            end
            if not swung then
                if now < rt.nextSwing then
                    return false
                end
                local ok = pcall(tool.Activate, tool)
                if not ok then
                    return false
                end
                swung = true
                rt.swingCount += 1
                rt.nextSwing = now + math.max(cfg.delay, 0.15)
            end
            if #remotes == 0 then
                rt.lastHit = target.player.Name
                return true
            end
            return sendHit(remotes, target)
        end

        if cfg.mode == "Enter" then
            local inside = {}
            local fired = 0
            for _, target in targets do
                local uid = target.player.UserId
                inside[uid] = true
                if fired < cfg.cap and now >= (rt.last[uid] or 0) then
                    if attack(target) then
                        rt.last[uid] = now + cfg.delay
                        fired += 1
                    end
                end
            end
            for uid in rt.last do
                if not inside[uid] then
                    rt.last[uid] = nil
                end
            end
        elseif now >= rt.nextAll and now >= rt.nextSwing then
            rt.nextAll = now + cfg.delay
            if count > 0 then
                if cfg.mode == "Nearest" then
                    attack(targets[1])
                elseif cfg.mode == "Cycle" then
                    rt.cycle = (rt.cycle % count) + 1
                    attack(targets[rt.cycle])
                else
                    for i = 1, math.min(count, cfg.cap) do
                        attack(targets[i])
                    end
                end
            end
        end
    else
        table.clear(rt.last)
    end

    if dirty and os.clock() - lastSync >= 0.5 then
        lastSync = os.clock()
        syncRemotes()
    end

    if uiClock >= 0.75 then
        uiClock = 0
        if anti.on then
            antiStatus:SetText("Protection: " .. (anti.active and "BLOCKING" or "Monitoring") .. " | Forces: " .. tostring(anti.forces))
        else
            antiStatus:SetText("Protection: OFF")
        end
        local selected = cfg.remote ~= "" and cfg.remote or cfg.pick
        local remotes = hitRemotes(tool)
        local route = tool and tool.Name or "No equipped glove"
        status:SetText(tostring(selected) .. " | " .. route .. " | " .. tostring(#remotes) .. " remote(s)")
        rcount:SetText("Remotes: " .. tostring(#paths) .. " | Hit candidates: " .. tostring(#hitList))
        counter:SetText("Remote calls sent: " .. tostring(rt.hitCount))
        swings:SetText("Glove activations: " .. tostring(rt.swingCount))
        local st = Me:FindFirstChild("leaderstats")
        local sv = st and st:FindFirstChild("Slaps")
        actual:SetText("Slap stat change: " .. tostring(sv and tonumber(sv.Value) - rt.startSlaps or 0))
        last:SetText("Last target: " .. rt.lastHit)
        tracked:SetText("Targets in radius: " .. tostring(#targets))
    end
end))

notify("Slap Aura loaded. Your saved settings are ready.")