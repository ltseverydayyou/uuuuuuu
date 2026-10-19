local Players = cloneref and cloneref(game:GetService("Players")) or game:GetService("Players")
local RS = cloneref and cloneref(game:GetService("ReplicatedStorage")) or game:GetService("ReplicatedStorage")
local Run = cloneref and cloneref(game:GetService("RunService")) or game:GetService("RunService")
local Tags = cloneref and cloneref(game:GetService("CollectionService")) or game:GetService("CollectionService")
local Input = cloneref and cloneref(game:GetService("UserInputService")) or game:GetService("UserInputService")
local Player = Players.LocalPlayer
local App = {}
local S = {
    alive = true, ready = false, cons = {}, own = {}, foes = {}, weapons = {},
    keys = {}, tokens = {}, target = nil, lastHit = 0, lastAtk = 0, nextAtk = 0,
    blockEnd = 0, busyEnd = 0, recover = 0, recoverAt = 0, stableAt = 0,
    lastDodge = 0, lastGuard = 0, lastEquip = 0, counter = nil, moving = false,
    forceDir = Vector3.zero, forceEnd = 0, moveDir = Vector3.zero,
    side = 1, sideAt = 0, mode = "Ready", stats = { attacks = 0, parries = 0, dodges = 0 },
    lastPick = 0, lastNav = 0, lastBind = 0, lastHud = 0, lastPing = 0,
    ping = 0, epoch = 0, failures = 0, los = {}, loadNext = {}, frame = 1 / 60,
    pressEnd = 0, evadeEnd = 0,
}
local C = { native = false }
local UI = {}
local Req
local Gate

function App:load(path)
    local url = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/" .. path
    local src = game:HttpGet(url)
    local fn, err = loadstring(src, "Obsidian/" .. path)
    assert(fn, err)
    return fn()
end

function App:call(fn, ...)
    local prev = getthreadidentity and getthreadidentity()
    if prev and prev ~= 2 and setthreadidentity then setthreadidentity(2) end
    local out = table.pack(pcall(fn, ...))
    if prev and prev ~= 2 and setthreadidentity then setthreadidentity(prev) end
    if not out[1] then error(out[2], 0) end
    return table.unpack(out, 2, out.n)
end

function App:require(mod)
    return pcall(self.call, self, require, mod)
end

function App:flag(key, fallback)
    local obj = UI.lib and (UI.lib.Toggles[key] or UI.lib.Options[key])
    if obj and obj.Value ~= nil then
        return obj.Value
    end
    return fallback
end

function App:note(text)
    if UI.lib and not UI.lib.Unloaded then
        if setthreadidentity then pcall(setthreadidentity, 8) end
        UI.lib:Notify({ Title = "Dueling Grounds", Description = text, Time = 4 })
    end
end

function App:link(sig, fn, list)
    if not sig or not sig.Connect then
        return
    end
    local ident = 8
    local conn = sig:Connect(function(...)
        if not S.alive then return end
        local prev = getthreadidentity and getthreadidentity()
        if ident and setthreadidentity then pcall(setthreadidentity, ident) end
        local ok, err = xpcall(fn, debug.traceback, ...)
        if not ok then self:fail(err) end
        if prev and setthreadidentity then pcall(setthreadidentity, prev) end
    end)
    table.insert(list or S.cons, conn)
    return conn
end

function App:drop(list)
    for _, conn in list do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(list)
end

function App:fail(err)
    if setthreadidentity then pcall(setthreadidentity, 8) end
    S.failures += 1
    warn("[Dueling Grounds] " .. tostring(err))
    if UI.lib and UI.lib.Toggles.Master then
        UI.lib.Toggles.Master:SetValue(false)
    end
    self:halt()
    if S.failures <= 2 then
        self:note("Combat paused after an error. Check the console, then enable it again.")
    end
end

function App:boot()
    local root = gethui and gethui() or Player:WaitForChild("PlayerGui", 10)
    assert(root, "No UI parent is available")
    local old = root:FindFirstChild("DuelingGroundsSession")
    local legacy = false
    if old and old:IsA("BindableFunction") then
        local ok, data = pcall(function() return old:Invoke("Status") end)
        legacy = ok and type(data) == "table" and data.native and not data.camera
            and (data.auto or (data.failures or 0) > 0)
        pcall(function() old:Invoke("Unload") end)
        old:Destroy()
    end
    Gate = Instance.new("BindableFunction")
    Gate.Name = "DuelingGroundsSession"
    Gate.OnInvoke = function(cmd)
        if cmd == "Unload" then
            self:unload()
            return true
        elseif cmd == "Status" then
            local count = 0
            for _ in S.foes do count += 1 end
            return { ready = S.ready, native = C.native, mode = S.mode, fighters = count,
                attacks = S.stats.attacks, parries = S.stats.parries, dodges = S.stats.dodges,
                failures = S.failures, auto = self:flag("AutoAttack", false),
                master = self:flag("Master", true), recovery = S.recover > 0, camera = 2 }
        end
    end
    Gate.Parent = root
    local rems = RS:WaitForChild("Remotes", 10)
    local folder = rems and rems:WaitForChild("PlayerCharacter", 10)
    assert(folder, "Dueling Grounds combat remotes were not found")
    Req = folder:WaitForChild("Request", 10)
    C.updates = folder:WaitForChild("Update", 10)
    assert(Req and C.updates, "Combat remotes are still loading")
    local ok = pcall(self.call, self, function()
        local mod = RS:FindFirstChild("GameManager")
        assert(mod, "GameManager is unavailable")
        local gm = require(mod)
        C.chars = gm:GetController("CharacterController")
        C.lock = gm:GetController("TargetLockController")
        C.match = gm:GetController("MatchController")
        C.ping = gm:GetController("PingController")
        local h = C.chars and C.chars:GetLocalCharacterHandler()
        assert(h, "Character is not ready")
        local stuck = legacy and h.OriginalModel:GetAttribute("InSafeZone")
            and not C.lock.ForcedPlayerLock and C.lock.ForcedTargetLock
        if stuck and C.lock.Target == stuck then
            C.lock:SetForcedTargetLock(nil)
            C.lock:SetTarget(nil)
        end
    end)
    C.native = ok
    C.desktop = Input.KeyboardEnabled and Input.MouseEnabled
    if not ok then
        C.chars, C.lock, C.match, C.ping = nil, nil, nil, nil
        pcall(function() C.input = Instance.new("VirtualInputManager") end)
    end
    UI.lib = self:load("Library.lua")
    UI.lib.ShowCustomCursor = false
    UI.lib.NotifyOnError = true
    UI.lib:OnUnload(function() self:cleanup() end)
    self:makeUI()
    self:bind()
    self:scan()
    self:link(Tags:GetInstanceAddedSignal("CustomCharacter"), function(model) self:add(model) end)
    self:link(Tags:GetInstanceRemovedSignal("CustomCharacter"), function(model) self:remove(model) end)
    self:link(Player.CharacterAdded, function() self:bind() end)
    self:link(Player.CharacterRemoving, function() self:halt() self:bind(nil, true) end)
    if C.native then
        self:link(C.lock.TargetChanged, function(root) self:syncLock(root) end)
        local action = self:input("Lock")
        if action then
            self:link(action.Pressed, function()
                S.manual = true
                S.locked = nil
            end)
        end
        self:link(C.chars.LocalCharacterLoaded, function() self:bind() end)
        self:link(C.chars.CharacterLoaded, function(h)
            if h and h.OriginalModel then self:add(h.OriginalModel) end
        end)
    end
    local impact = C.updates:FindFirstChild("RegisterImpact")
    if impact then
        self:link(impact.OnClientEvent, function(_, data) self:impact(data) end)
    end
    self:link(Run.Heartbeat, function(dt) self:step(dt) end)
    if setthreadidentity then pcall(setthreadidentity, 8) end
    self:link(UI.lib.ScreenGui.Destroying, function() self:cleanup() end)
    S.ready = true
    self:hud()
    self:note((C.native and "Native combat ready." or "Input compatibility mode ready.")
        .. " Tap the floating Auto attack button when you want to fight.")
end

function App:makeUI()
    local lib = UI.lib
    local cam = workspace.CurrentCamera
    local view = cam and cam.ViewportSize or Vector2.new(900, 600)
    UI.win = lib:CreateWindow({
        Title = "Dueling Grounds", Footer = "Combat assistant", Center = true,
        AutoShow = true, Resizable = true, ShowCustomCursor = false,
        Size = UDim2.fromOffset(math.min(720, view.X - 32), math.min(560, view.Y - 64)),
        MobileButtonsSide = "Left", CornerRadius = 6,
    })
    UI.win:SetCornerRadius(6)
    local tabs = {
        Main = UI.win:AddTab("Main", "swords"),
        Defense = UI.win:AddTab("Defense", "shield"),
        Movement = UI.win:AddTab("Movement", "move"),
        Settings = UI.win:AddTab("Settings", "settings"),
    }
    local function tog(box, key, text, value, tip)
        return box:AddToggle(key, { Text = text, Default = value, Tooltip = tip })
    end
    local function slide(box, key, text, value, low, high, digits, suffix)
        return box:AddSlider(key, { Text = text, Default = value, Min = low, Max = high,
            Rounding = digits or 0, Suffix = suffix or "" })
    end
    local function pick(box, key, text, values, value)
        return box:AddDropdown(key, { Text = text, Values = values, Default = value })
    end
    local main = tabs.Main:AddLeftGroupbox("Combat")
    tog(main, "Master", "Combat enabled", true)
    tog(main, "AutoAttack", "Auto attack", false,
        "Starts attacks and automatic movement. Defense can stay enabled while this is off.")
        :AddKeyPicker("FightKey", { Default = "G", Mode = "Toggle", SyncToggleState = true,
            Text = "Auto attack" })
    tog(main, "AutoEquip", "Equip weapon", true)
    pick(main, "AttackMode", "Attack style", { "Smart", "Light", "Heavy", "Mixed" }, "Smart")
    slide(main, "AtkRange", "Attack distance", 10, 3, 20, 1, " studs")
    slide(main, "AtkGap", "Minimum attack gap", 0.15, 0.08, 0.6, 2, " s")
    tog(main, "AutoUlt", "Use ultimate", true)
    tog(main, "AutoCrit", "Use critical strike", true)
    tog(main, "PauseSafe", "Pause in safe zones", true)
    tog(main, "PauseText", "Pause while typing", true)
    local target = tabs.Main:AddRightGroupbox("Target")
    tog(target, "AutoTarget", "Pick a target", true)
    tog(target, "LockTarget", "Lock camera to target", true,
        "Manual target changes keep camera control until you restart auto attack.")
    pick(target, "Priority", "Priority", { "Nearest", "Lowest Health", "Lowest Posture" }, "Nearest")
    slide(target, "PickRange", "Search distance", 90, 10, 180, 0, " studs")
    slide(target, "Stickiness", "Keep current target", 20, 0, 60, 0, "%")
    tog(target, "IgnoreSafe", "Skip safe zone players", true)
    tog(target, "Sight", "Check line of sight", true)
    UI.info = target:AddLabel("Target: none", true)
    UI.detail = target:AddLabel("Ready", true)
    local def = tabs.Defense:AddLeftGroupbox("Defense")
    tog(def, "AutoParry", "Parry attacks", true)
    tog(def, "AutoDodge", "Dodge attacks", true)
    pick(def, "DefMode", "Defense style", { "Hybrid", "Parry", "Dodge" }, "Hybrid")
    slide(def, "ThreatDist", "Threat distance", 18, 6, 32, 0, " studs")
    slide(def, "Lead", "Parry timing lead", 85, 20, 220, 0, " ms")
    tog(def, "PingLead", "Adjust timing for ping", true)
    slide(def, "BlockHold", "Guard duration", 0.19, 0.10, 0.4, 2, " s")
    tog(def, "Multi", "Watch nearby attackers", true)
    tog(def, "DodgeHeavy", "Dodge heavy attacks", true)
    tog(def, "DodgeUlt", "Dodge ultimates", true)
    tog(def, "Impact", "React to incoming impacts", true)
    tog(def, "Unknown", "Dodge unknown attack animations", false,
        "Optional fallback. Some non-attack animations also use Action priority.")
    local guard = tabs.Defense:AddRightGroupbox("Parry safety")
    tog(guard, "AntiParry", "Avoid enemy parries", true)
    slide(guard, "FreshGuard", "Fresh guard window", 0.28, 0.12, 0.5, 2, " s")
    tog(guard, "Adapt", "Adapt after being parried", true)
    slide(guard, "RecoverMax", "Recovery timeout", 2.5, 0.75, 5, 2, " s")
    slide(guard, "PostureMin", "Posture before attacking", 75, 30, 100, 0, "%")
    slide(guard, "Retreat", "Recovery spacing", 13, 6, 24, 0, " studs")
    tog(guard, "Counter", "Counter after a successful parry", true)
    pick(guard, "CounterAtk", "Counter attack", { "Smart", "Light", "Heavy" }, "Smart")
    slide(guard, "CounterGap", "Counter delay", 0.04, 0, 0.3, 2, " s")
    local move = tabs.Movement:AddLeftGroupbox("Footwork")
    tog(move, "Chase", "Follow target", true)
    tog(move, "Strafe", "Circle target", true)
    slide(move, "Spacing", "Preferred distance", 7, 3, 16, 1, " studs")
    slide(move, "Predict", "Movement prediction", 0.12, 0, 0.3, 2, " s")
    tog(move, "AvoidEdge", "Avoid walls and ledges", true)
    pick(move, "DodgeDir", "Dodge direction", { "Smart", "Away", "Side" }, "Smart")
    slide(move, "DodgeHold", "Dodge movement hold", 0.16, 0.08, 0.3, 2, " s")
    local status = tabs.Movement:AddRightGroupbox("Status")
    UI.counts = status:AddLabel("No actions yet", true)
    status:AddLabel("Dodges respect the game's stamina and cancel windows. Recovery stops attacks while you are stunned.", true)
    local opts = tabs.Settings:AddLeftGroupbox("Controls")
    tog(opts, "Float", "Floating attack button", true)
    tog(opts, "HUD", "Floating status", true)
    opts:AddLabel("Menu key"):AddKeyPicker("MenuKey", {
        Default = "RightControl", NoUI = true, Text = "Menu key",
    })
    lib.ToggleKeybind = lib.Options.MenuKey
    opts:AddButton("Reset floating controls", function() self:place() end)
    opts:AddButton("Refresh fighters", function() self:scan() self:note("Fighter list refreshed.") end)
    opts:AddButton("Unload", function() self:unload() end)
    opts:AddLabel(C.native and "Native controllers connected." or "Using input compatibility mode.", true)
    UI.float = lib:AddDraggableButton({ Text = "Auto attack: OFF", ExcludeScaling = true,
        Callback = function()
            if S.ready then
                lib.Toggles.AutoAttack:SetValue(not lib.Toggles.AutoAttack.Value)
            end
        end })
    UI.hud = lib:AddDraggableLabel("Ready")
    self:place()
    lib.Toggles.AutoAttack:OnChanged(function(value)
        S.manual = false
        if not value then
            self:cancel()
            self:move(Vector3.zero)
            self:setTarget(nil)
            S.counter = nil
        end
        self:hud()
    end)
    lib.Toggles.Master:OnChanged(function(value)
        if not value then self:halt() end
        self:hud()
    end)
    lib.Toggles.Float:OnChanged(function(value) UI.float.Button.Visible = value end)
    lib.Toggles.HUD:OnChanged(function(value) UI.hud:SetVisible(value) end)
    lib.Toggles.LockTarget:OnChanged(function(value)
        S.manual = false
        if not value then self:unlock() else self:lock(S.target) end
    end)
    lib.Toggles.AutoTarget:OnChanged(function()
        self:unlock()
        S.manual = false
        self:setTarget(nil)
    end)
    local ok, err = pcall(function()
        UI.theme = self:load("addons/ThemeManager.lua")
        UI.save = self:load("addons/SaveManager.lua")
        UI.theme:SetLibrary(lib)
        UI.save:SetLibrary(lib)
        UI.save:IgnoreThemeSettings()
        UI.save:SetIgnoreIndexes({ "MenuKey", "FightKey", "AutoAttack" })
        UI.theme:SetFolder("DuelingGrounds")
        UI.save:SetFolder("DuelingGrounds/Combat")
        UI.save:BuildConfigSection(tabs.Settings)
        UI.theme:ApplyToTab(tabs.Settings)
        UI.save:LoadAutoloadConfig()
    end)
    if not ok then
        warn("[Dueling Grounds] Settings: " .. tostring(err))
        opts:AddLabel("Settings could not load. Combat controls are still available.", true)
    end
    lib.Toggles.AutoAttack:SetValue(false)
end

function App:place()
    if UI.float then
        UI.float.Button.Position = UDim2.new(0, 18, 0.5, -22)
    end
    if UI.hud and UI.hud.Label then
        UI.hud.Label.Position = UDim2.fromOffset(18, 60)
    end
end

function App:visual(model)
    if model == Player.Character or model:GetAttribute("UserId") == Player.UserId then
        local cam = workspace.CurrentCamera
        local sub = cam and cam.CameraSubject
        local vis = sub and sub:FindFirstAncestorOfClass("Model")
        if vis and vis:IsDescendantOf(workspace) then return vis end
        local copy = workspace:FindFirstChild(model.Name .. "_Client")
        if copy then return copy end
    end
    return model
end

function App:handler(model)
    if not model or not model.Parent then return end
    if C.native then
        return self:call(C.chars.GetCharacterHandler, C.chars, model)
    end
    local vis = self:visual(model)
    local hum = vis and vis:FindFirstChildOfClass("Humanoid")
    return { OriginalModel = model, Root = vis and (vis:FindFirstChild("HumanoidRootPart") or vis.PrimaryPart),
        Animator = hum and hum:FindFirstChildOfClass("Animator"), Humanoid = hum,
        EquippedWeapon = model:GetAttribute("EquippedWeapon") }
end

function App:localH()
    if C.native then return self:call(C.chars.GetLocalCharacterHandler, C.chars) end
    return self:handler(Player.Character)
end

function App:dead(model)
    return not model or not model.Parent or model:GetAttribute("IsDead") == true
        or (model:GetAttribute("Health") or 1) <= 0
end

function App:paused()
    local h = S.h
    if not S.alive or not self:flag("Master", true) then return "Paused" end
    if not h or not h.Root or not h.Root.Parent or self:dead(h.OriginalModel) then return "Waiting for character" end
    if self:flag("PauseSafe", true) and (h.OriginalModel:GetAttribute("InSafeZone") or Player:GetAttribute("InSafeZone")) then
        return "Safe zone"
    end
    if self:flag("PauseText", true) and Input:GetFocusedTextBox() then return "Typing" end
    if h.OriginalModel:GetAttribute("IgnoreInput") then return "Input disabled" end
end

function App:enemy(model)
    if not model or model == Player.Character or model:GetAttribute("UserId") == Player.UserId then return false end
    if C.match then
        local ok, result = pcall(self.call, self, C.match.IsCharacterEnemyOfLocalPlayer, C.match, model)
        if ok and result ~= nil then return result == true end
    end
    local own = Player.Character
    local team = own and own:GetAttribute("TeamGroup")
    local theirs = model:GetAttribute("TeamGroup")
    return not (team and theirs and team == theirs)
end

function App:weapon(h)
    if not h then return end
    local name = h.EquippedWeapon or h.OriginalModel:GetAttribute("EquippedWeapon")
    if type(name) ~= "string" or name == "" then return end
    name = name:gsub("^%*", "")
    if S.weapons[name] then return S.weapons[name] end
    if os.clock() < (S.loadNext[name] or 0) then return end
    local defs
    if C.native and h.GetEquippedWeaponHandler then
        local ok, handler = pcall(self.call, self, h.GetEquippedWeaponHandler, h)
        if ok and handler and handler.WeaponInfo then
            defs = handler.WeaponInfo.BasicAttackTypes
        end
    end
    local complete = true
    if type(defs) ~= "table" then
        local folder = RS:FindFirstChild("WeaponModulesShared")
        local mod = folder and folder:FindFirstChild(name)
        local child = mod and mod:FindFirstChild("BasicAttackTypes")
        if not child then return end
        defs = {}
        for _, item in child:GetChildren() do
            if item:IsA("ModuleScript") then
                local ok, info = self:require(item)
                if ok and type(info) == "table" then defs[item.Name] = info
                else complete = false end
            end
        end
    end
    local data = { byId = {}, byName = {}, light = nil, heavy = nil }
    for key, info in defs do
        if type(info) == "table" and info.animation and info.impacts then
            local id = info.animation.AnimationId:match("%d+")
            local low = tostring(key):lower()
            local def = { name = tostring(key), info = info, hits = {}, heavy = low:find("heavy", 1, true) ~= nil,
                ult = low:find("ultimate", 1, true) ~= nil,
                air = low:find("jump", 1, true) ~= nil or low:find("airattack", 1, true) ~= nil }
            for _, impact in info.impacts do
                if type(impact.markerTime) == "number" then
                    table.insert(def.hits, impact)
                    local details = impact.impactInfo
                    if details and details.weight == "Heavy" then def.heavy = true end
                end
            end
            table.sort(def.hits, function(a, b) return a.markerTime < b.markerTime end)
            if id and #def.hits > 0 then
                data.byId[id] = data.byId[id] or def
                data.byName[tostring(key)] = def
                local plain = low:gsub("attack", "")
                if plain:sub(-7) == "light01" then data.light = def end
                if plain:sub(-7) == "heavy01" then data.heavy = def end
                if def.ult then data.ultimate = def end
            end
        end
    end
    if next(data.byId) and complete then
        S.weapons[name] = data
        S.loadNext[name] = nil
    else S.loadNext[name] = os.clock() + 0.5 end
    if next(data.byId) then return data end
end

function App:endRun(rec, track)
    local run = rec.runs[track]
    if not run then return end
    self:drop(run.cons)
    rec.runs[track] = nil
end

function App:startRun(rec, track, seed)
    if not track or (seed and rec.runs[track]) then return end
    local anim = track.Animation
    local id = anim and anim.AnimationId:match("%d+")
    local map = rec.weapon
    local def = id and map and map.byId[id]
    if not def then
        rec.weapon = self:weapon(rec.h) or rec.weapon
        def = id and rec.weapon and rec.weapon.byId[id]
    end
    if not def and not self:flag("Unknown", false) then return end
    if not def and track.Priority.Value < Enum.AnimationPriority.Action.Value then return end
    if not def and os.clock() - (rec.unknownAt or 0) < 0.6 then return end
    if not def then rec.unknownAt = os.clock() end
    self:endRun(rec, track)
    local now = os.clock()
    if def then
        rec.burst = now - (rec.attackAt or -math.huge) < 1.15 and (rec.burst or 1) + 1 or 1
        rec.attackAt = now
    end
    local run = { track = track, def = def, index = 1, cons = {}, born = now, due = 0 }
    rec.runs[track] = run
    self:link(track.Stopped, function()
        if rec.runs[track] == run then self:endRun(rec, track) end
    end, run.cons)
    if def and not self:paused() and self:valid(rec, self:flag("ThreatDist", 18)) then
        self:cancel()
        local hit = def.hits[1]
        local speed = math.abs(track.Speed)
        local left = hit and speed > 0.01 and (hit.markerTime - track.TimePosition) / speed
        if left and self:threatens(rec, hit.impactInfo, left, def.air) then
            self:pressure(rec, now, run, left)
            if left <= self:lead() and left >= -0.1 then
                if self:defend(rec, def.heavy, def.ult, now, left) then
                    run.acted = run.index
                    run.due = now + math.max(0.03, left + 0.03)
                else S.pending = true end
            end
        end
    end
end

function App:animator(rec)
    local h = rec.h
    local anim = h and h.Animator
    if rec.anim == anim then return end
    if rec.animCon then
        rec.animCon:Disconnect()
        local index = table.find(rec.cons, rec.animCon)
        if index then table.remove(rec.cons, index) end
        rec.animCon = nil
    end
    for track in rec.runs do self:endRun(rec, track) end
    rec.anim = anim
    if anim then
        rec.animCon = self:link(anim.AnimationPlayed, function(track) self:startRun(rec, track) end, rec.cons)
        for _, track in anim:GetPlayingAnimationTracks() do self:startRun(rec, track, true) end
    end
end

function App:guard(rec)
    local m, h = rec.model, rec.h
    local on = m:GetAttribute("IsBlocking") or m:GetAttribute("ClientIsBlocking")
        or (h and (h.IsParrying or h.IsBlocking)) or false
    if on and not rec.guarding then
        rec.guardAt = os.clock()
        rec.danger = rec.guardAt + self:flag("FreshGuard", 0.28)
        if S.target == rec and not self:paused() and self:flag("AntiParry", true) then
            self:cancel()
            local action = S.h and S.h.ActionManager and S.h.ActionManager.CurrentAction
            if action and action.ActionType == "BasicAttack" and action.CanCancel then
                self:dodge(rec, os.clock())
            end
        end
    elseif not on and rec.guarding then
        rec.openAt = os.clock()
    end
    rec.guarding = on
end

function App:add(model)
    if not S.alive or S.foes[model] or not self:enemy(model) then return end
    local h = self:handler(model)
    if not h then return end
    local rec = { model = model, h = h, cons = {}, runs = {}, guardAt = 0, danger = 0,
        openAt = 0, risk = 0, riskAt = 0, guarding = false }
    S.foes[model] = rec
    rec.weapon = self:weapon(h)
    self:animator(rec)
    self:guard(rec)
    self:link(model:GetAttributeChangedSignal("EquippedWeapon"), function()
        rec.weapon = self:weapon(rec.h)
    end, rec.cons)
    self:link(h.EquippedWeaponChanged, function()
        rec.weapon = self:weapon(rec.h)
    end, rec.cons)
    self:link(model:GetAttributeChangedSignal("IsBlocking"), function() self:guard(rec) end, rec.cons)
    self:link(model:GetAttributeChangedSignal("ClientIsBlocking"), function() self:guard(rec) end, rec.cons)
    self:link(model:GetAttributeChangedSignal("ParriedEvent"), function()
        if S.lastFoe == rec and os.clock() - S.lastAtk < 0.9 and self:dist(rec) < self:flag("AtkRange", 10) + 5 then
            self:recover(rec)
        end
    end, rec.cons)
    self:link(model.Destroying, function() self:remove(model) end, rec.cons)
end

function App:remove(model)
    local rec = S.foes[model]
    if not rec then return end
    for track in rec.runs do self:endRun(rec, track) end
    self:drop(rec.cons)
    S.foes[model] = nil
    S.los[model] = nil
    if S.target == rec then self:setTarget(nil) end
    if S.counter and S.counter.rec == rec then S.counter = nil end
    if S.recoverFoe == rec then S.recoverFoe = nil end
    if S.lastFoe == rec then S.lastFoe = nil end
    if S.pressFoe == rec then S.pressFoe, S.pressEnd = nil, 0 end
end

function App:scan()
    for _, model in Tags:GetTagged("CustomCharacter") do self:add(model) end
end

function App:bind(_, clear)
    local h = not clear and self:localH() or nil
    if h and S.h and h.OriginalModel == S.h.OriginalModel then
        if not C.native then S.h = h end
        return
    end
    self:halt()
    self:drop(S.own)
    S.h = h
    S.manual = false
    S.epoch += 1
    S.recover, S.recoverAt, S.stableAt = 0, 0, 0
    S.lastStun, S.counter, S.lastFoe, S.parryAt = nil, nil, nil, nil
    S.nextAtk, S.lastDodge, S.lastGuard = 0, 0, 0
    S.pressEnd, S.evadeEnd, S.pressFoe = 0, 0, nil
    if not h then return end
    if h.Parried then
        self:link(h.Parried, function(...)
            S.stats.parries += 1
            if not self:flag("Counter", true) then return end
            local rec = S.target
            for _, arg in { ... } do
                if typeof(arg) == "Instance" and S.foes[arg] then rec = S.foes[arg] break end
                if type(arg) == "table" and arg.OriginalModel and S.foes[arg.OriginalModel] then
                    rec = S.foes[arg.OriginalModel] break
                end
            end
            if rec then
                local now = os.clock()
                S.counter = { rec = rec, at = now + self:flag("CounterGap", 0.04), untilAt = now + 0.7, epoch = S.epoch }
            end
        end, S.own)
    end
    local am = h.ActionManager
    if am then
        self:link(am.ActionStarted, function(action)
            if self:parryStun(action) then
                S.lastStun = action
                self:recover(S.lastFoe or S.target)
            end
        end, S.own)
    end
    self:link(h.OriginalModel:GetAttributeChangedSignal("Health"), function()
        local hp = h.OriginalModel:GetAttribute("Health") or 0
        if hp < (S.health or hp) then S.lastHit = os.clock() end
        S.health = hp
    end, S.own)
    S.health = h.OriginalModel:GetAttribute("Health")
end

function App:dist(rec)
    local a, b = S.h and S.h.Root, rec and rec.h and rec.h.Root
    if not a or not b then return math.huge end
    return (a.Position - b.Position).Magnitude
end

function App:valid(rec, range)
    if not rec or not S.foes[rec.model] or self:dead(rec.model) or not self:enemy(rec.model) then return false end
    if rec.model:GetAttribute("IsUntargetable") then return false end
    if self:flag("IgnoreSafe", true) and rec.model:GetAttribute("InSafeZone") then return false end
    local root = rec.h and rec.h.Root
    if not root or not root:IsDescendantOf(workspace) then return false end
    return self:dist(rec) <= range and math.abs(root.Position.Y - S.h.Root.Position.Y) < 14
end

function App:rays()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.RespectCanCollide = true
    local list = {}
    if S.h then
        table.insert(list, S.h.OriginalModel)
        table.insert(list, S.h.Root:FindFirstAncestorOfClass("Model"))
    end
    for model, rec in S.foes do
        table.insert(list, model)
        local root = rec.h and rec.h.Root
        local vis = root and root:FindFirstAncestorOfClass("Model")
        if vis and vis ~= model then table.insert(list, vis) end
    end
    params.FilterDescendantsInstances = list
    return params
end

function App:sight(rec, now)
    if not self:flag("Sight", true) then return true end
    local old = S.los[rec.model]
    if old and now - old.at < 0.2 then return old.ok end
    local root = S.h.Root
    local dest = rec.h.Root.Position - root.Position
    local ok = workspace:Raycast(root.Position, dest, self:rays()) == nil
    S.los[rec.model] = { at = now, ok = ok }
    return ok
end

function App:pick(now)
    if not self:flag("AutoTarget", true) then
        local root = C.lock and C.lock.Target
        for _, rec in S.foes do
            if rec.h.Root == root and self:valid(rec, self:flag("PickRange", 90)) then return rec end
        end
        return
    end
    local best, value
    local mode = self:flag("Priority", "Nearest")
    local range = self:flag("PickRange", 90)
    for _, rec in S.foes do
        if self:valid(rec, range) and self:sight(rec, now) then
            local dist = self:dist(rec)
            local score = dist
            if mode == "Lowest Health" then score = (rec.model:GetAttribute("Health") or 1100) + dist * 0.1 end
            if mode == "Lowest Posture" then score = (rec.model:GetAttribute("Posture") or 125) + dist * 0.1 end
            if rec == S.target then score *= 1 - self:flag("Stickiness", 20) / 100 end
            if not value or score < value then best, value = rec, score end
        end
    end
    return best
end

function App:syncLock(root)
    if C.lock and C.lock.Target ~= root then return end
    if S.locked and root ~= S.locked then
        local prev = S.locked
        S.locked = nil
        if not root and S.target and S.target.h.Root == prev
            and not self:valid(S.target, self:flag("PickRange", 90)) then return end
        S.manual = true
    end
end

function App:unlock()
    local root = S.locked
    if not root then return end
    S.locked = nil
    if C.lock then
        if C.lock.ForcedPlayerLock or C.lock.ForcedTargetLock then return end
        if C.lock.Target == root then
            local ok, err = pcall(self.call, self, C.lock.SetTarget, C.lock, nil)
            if not ok then
                if C.lock.Target == root then S.locked = root end
                error(err, 0)
            end
        end
    else
        local remote = Req and Req:FindFirstChild("SetTargetLock")
        if remote then remote:FireServer(nil) end
    end
end

function App:lock(rec)
    if not rec or not self:flag("LockTarget", true) or not self:flag("AutoTarget", true) then
        self:unlock()
        return
    end
    local root = rec.h.Root
    if C.lock then
        self:syncLock(C.lock.Target)
        if C.lock.ForcedPlayerLock or C.lock.ForcedTargetLock then
            S.locked = nil
            return
        end
        if not S.locked and C.lock.Target then S.manual = true end
        if S.manual or root == S.locked then return end
        local prev = S.locked
        S.locked = root
        local ok, err = pcall(self.call, self, C.lock.SetTarget, C.lock, root)
        if not ok then
            pcall(self.call, self, C.lock.SetTarget, C.lock, prev)
            S.locked = prev
            error(err, 0)
        end
    else
        if root == S.locked then return end
        local remote = Req:FindFirstChild("SetTargetLock")
        if remote then remote:FireServer(root) end
        S.locked = root
    end
end

function App:setTarget(rec)
    if rec == S.target then return end
    self:cancel()
    S.target = rec
    S.counter = nil
    self:lock(rec)
end

function App:input(kind)
    local names = { Light = "LightAttackAction", Heavy = "HeavyAttackAction", Guard = "GuardAction",
        Dodge = "DodgeAction", Ultimate = "UltimateAbility", Lock = "LockToTarget" }
    local ctrls = RS:FindFirstChild("Controllers")
    local ctrl = ctrls and ctrls:FindFirstChild("PlayerInputController")
    local actions = ctrl and ctrl:FindFirstChild("InputActions")
    local ctx = actions and actions:FindFirstChild("CharacterGameplayContext")
    local eq = ctx and ctx:FindFirstChild("EquippedWeaponContext")
    local parent = kind == "Dodge" and ctx or eq
    if kind == "Lock" then parent = actions and actions:FindFirstChild("CameraGameplayContext") end
    if kind == "Ultimate" then parent = eq and eq:FindFirstChild("UltimateAvailableContext") end
    return parent and parent:FindFirstChild(names[kind])
end

function App:key(kind)
    local defaults = { Light = Enum.KeyCode.MouseLeftButton, Heavy = Enum.KeyCode.MouseRightButton,
        Guard = Enum.KeyCode.F, Dodge = Enum.KeyCode.Q, Ultimate = Enum.KeyCode.R }
    local action = self:input(kind)
    if action then
        for _, name in { "KeyboardBinding", "KeyboardBinding2" } do
            local bind = action:FindFirstChild(name)
            if bind and bind:IsA("InputBinding") then
                local key = bind:GetAttribute("CustomBoundKeyCode") or bind.KeyCode
                if typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown and key ~= Enum.KeyCode.None then
                    return key
                end
            end
        end
    end
    return defaults[kind]
end

function App:held(kind)
    local action = self:input(kind)
    if action then return action:GetState() == true end
    return Input:IsKeyDown(self:key(kind))
end

function App:send(key, down)
    if not C.input or not key then return false end
    if down and S.keys[key] then return true end
    if not down and not S.keys[key] then return true end
    local ok = pcall(function()
        if key == Enum.KeyCode.MouseLeftButton or key == Enum.KeyCode.MouseRightButton then
            local cam = workspace.CurrentCamera
            local view = cam and cam.ViewportSize or Vector2.new(800, 600)
            C.input:SendMouseButtonEvent(view.X * 0.5, view.Y * 0.5,
                key == Enum.KeyCode.MouseLeftButton and 0 or 1, down, game, 0)
        else
            C.input:SendKeyEvent(down, key, false, game)
        end
    end)
    if ok then S.keys[key] = down or nil end
    return ok
end

function App:release(kind)
    local key = self:key(kind)
    S.tokens[key] = (S.tokens[key] or 0) + 1
    self:send(key, false)
end

function App:tap(kind)
    local key = self:key(kind)
    S.tokens[key] = (S.tokens[key] or 0) + 1
    local token = S.tokens[key]
    if not self:send(key, true) then return false end
    task.delay(0.035, function()
        if S.tokens[key] == token then self:send(key, false) end
    end)
    return true
end

function App:cancel()
    local h = S.h
    if C.native then
        if not h then return end
        if S.queued then
            if S.queuedInput and h._desiredQueuedAction == S.queued then
                h._desiredQueuedAction, h._desiredQueuedActionDuration = nil, nil
            end
            local am = h.ActionManager
            if am and am._queuedActionType == "BasicAttack"
                and (not S.queueData or am._queuedActionProperties == S.queueData) then
                self:call(am._clearQueuedAction, am)
            end
        end
    else
        for _, kind in { "Light", "Heavy", "Ultimate" } do self:release(kind) end
    end
    S.queued, S.queueData, S.queuedInput = nil, nil, nil
end

function App:releaseGuard()
    if not S.guardHeld then return end
    local h = S.h
    if C.native and h then
        local queue = h._blockInputQueue
        if queue then
            for i = #queue, 1, -1 do
                local item = queue[i]
                if item == S.guardHeld then table.remove(queue, i) end
            end
        end
        local block = h.ActionManager and h.ActionManager.BlockAction
        if block and not self:held("Guard") then block._wantsToRelease = true end
    else
        self:release("Guard")
    end
    S.guardHeld, S.blockEnd = nil, 0
end

function App:parry(now)
    if not self:flag("AutoParry", true) or now - S.lastGuard < 0.18 then return false end
    local h = S.h
    if not h or not h.EquippedWeapon then return false end
    if C.native then
        local am = h.ActionManager
        if not am or am.BlockAction or not self:call(am.CanStartBlock, am) or not h._blockInputQueue then return false end
        self:cancel()
        local item = { state = true }
        table.insert(h._blockInputQueue, item)
        S.guardHeld = item
    else
        if not self:send(self:key("Guard"), true) then return false end
        S.guardHeld = true
    end
    S.lastGuard = now
    S.blockEnd = now + self:flag("BlockHold", 0.19)
    S.busyEnd = math.max(S.busyEnd, S.blockEnd + 0.05)
    return true
end

function App:flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

function App:route(want, rec, dodge)
    if want.Magnitude < 0.001 then return Vector3.zero end
    want = want.Unit
    if not self:flag("AvoidEdge", true) then return want end
    local root = S.h and S.h.Root
    if not root then return Vector3.zero end
    local params = self:rays()
    local span = dodge and 9 or 4
    local right = Vector3.new(-want.Z, 0, want.X)
    local dirs = { want, (want + right).Unit, (want - right).Unit, right, -right }
    local away = rec and rec.h.Root and self:flat(root.Position - rec.h.Root.Position)
    if away and away.Magnitude > 0.01 then away = away.Unit else away = want end
    local best, bestScore = Vector3.zero, -math.huge
    local floor = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
    for _, dir in dirs do
        local hit = workspace:Raycast(root.Position, dir * span, params)
        local reach = hit and math.max(0, hit.Distance - 1.5) or span
        local safe = true
        if floor then
            local land = root.Position + dir * span + Vector3.new(0, 2, 0)
            local ground = workspace:Raycast(land, Vector3.new(0, -15, 0), params)
            safe = ground ~= nil and ground.Normal.Y > 0.45
        end
        if safe and reach >= math.min(2.5, span) then
            local score = want:Dot(dir) * 2 + reach / span
            if dodge then score += away:Dot(dir) * 0.7 end
            if score > bestScore then best, bestScore = dir, score end
        end
    end
    return best
end

function App:away(rec)
    local root = S.h.Root
    local other = rec and rec.h and rec.h.Root
    local dir = other and self:flat(root.Position - other.Position) or -self:flat(root.CFrame.LookVector)
    return dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, 1)
end

function App:dodge(rec, now)
    if not self:flag("AutoDodge", true) or now - S.lastDodge < 0.35 then return false end
    local h = S.h
    if C.native then
        local am = h and h.ActionManager
        if not am then return false end
        if not self:call(am.CanStartDodge, am) and S.guardHeld and am.BlockAction
            and am.BlockAction.CanCancel and (am._dodgeStamina or 0) >= 1 then
            local block = am.BlockAction
            self:releaseGuard()
            if block._checkForRelease then self:call(block._checkForRelease, block) end
        end
        if not self:call(am.CanStartDodge, am) then return false end
    end
    local away = self:away(rec)
    local mode = self:flag("DodgeDir", "Smart")
    local dir = away
    if mode == "Side" then
        dir = Vector3.new(-away.Z, 0, away.X) * S.side
    elseif mode == "Smart" then
        local escape = now < S.pressEnd
        dir = (away * (escape and 1.2 or 0.65)
            + Vector3.new(-away.Z, 0, away.X) * S.side * (escape and 0.45 or 1)).Unit
    end
    dir = self:route(dir, rec, true)
    if dir.Magnitude < 0.01 then return false end
    self:cancel()
    self:releaseGuard()
    local ok
    if C.native then
        local am = h.ActionManager
        local cam = workspace.CurrentCamera
        local reverse = (h.TargetLock or h.AimingWithCamera) and cam
            and cam.CFrame:VectorToObjectSpace(dir).Z > 0.85 or false
        h._desiredDodge = nil
        local action = self:call(am.SwitchToAction, am, "Dodge", {
            direction = dir, isReverse = reverse, dodgeStamina = am._dodgeStamina,
        })
        ok = action ~= nil
    else
        self:move(dir)
        ok = self:tap("Dodge")
    end
    if ok then
        S.lastDodge = now
        S.evadeEnd = now + 0.5
        S.pressEnd = math.max(S.pressEnd, now + 0.65)
        S.pressFoe = rec or S.pressFoe
        S.forceDir, S.forceEnd = dir, now + self:flag("DodgeHold", 0.16)
        S.busyEnd = math.max(S.busyEnd, now + 0.28)
        S.stats.dodges += 1
    end
    return ok
end

function App:parryStun(action)
    if not action or action.ActionType ~= "Stagger" then return false end
    local props = action.Properties
    return props and tostring(props.staggerType):lower():find("parry", 1, true) ~= nil
end

function App:recover(rec)
    if self:paused() or not self:flag("AntiParry", true) then return end
    local now = os.clock()
    local fresh = not S.parryAt or now - S.parryAt > 0.2
    S.parryAt = now
    if S.recover == 0 then S.recoverAt = now end
    S.recover = math.max(S.recover, now + self:flag("RecoverMax", 2.5))
    S.recoverFoe, S.stableAt, S.counter = rec, 0, nil
    if rec and fresh then
        rec.risk = math.min(4, rec.risk + 1)
        rec.riskAt = now
        rec.danger = math.max(rec.danger, now + 0.45)
    end
    self:cancel()
    self:releaseGuard()
end

function App:recovery(now)
    local h = S.h
    local am = h and h.ActionManager
    local action = am and am.CurrentAction
    if self:parryStun(action) and action ~= S.lastStun then
        S.lastStun = action
        self:recover(S.lastFoe or S.target)
    elseif not action then S.lastStun = nil end
    if S.recover == 0 then return false end
    self:cancel()
    local m = h.OriginalModel
    local max = m:GetAttribute("MaxPosture")
    local val = m:GetAttribute("Posture")
    local posture = type(val) ~= "number" or type(max) ~= "number" or max <= 0
        or val / max >= self:flag("PostureMin", 75) / 100
    local free = not action or (action.ActionType ~= "Stagger" and action.CanCancel)
    if free and posture and now - S.recoverAt >= 0.45 then
        if S.stableAt == 0 then S.stableAt = now end
    else S.stableAt = 0 end
    if (S.stableAt > 0 and now - S.stableAt >= 0.15) or (now >= S.recover and free) then
        S.recover, S.stableAt = 0, 0
        S.recoverFoe = nil
        S.nextAtk = math.max(S.nextAtk, now + 0.12)
        return false
    end
    if action and (self:parryStun(action) or action.ActionType == "BasicAttack") and action.CanCancel then
        self:dodge(S.recoverFoe, now)
    end
    return true
end

function App:danger(rec, now)
    if not self:flag("AntiParry", true) then return false end
    if now < rec.danger or (rec.h and rec.h.IsParrying) then return true end
    if self:flag("Adapt", true) and rec.guarding then
        local risk = rec.risk * math.max(0, 1 - (now - rec.riskAt) / 30)
        return risk >= 1 and now - rec.guardAt < self:flag("FreshGuard", 0.28) + risk * 0.12
    end
    return false
end

function App:lead()
    local lead = self:flag("Lead", 85) / 1000
    if self:flag("PingLead", true) then lead += math.clamp(S.ping * 0.5, 0, 0.08) end
    return math.clamp(lead, 0.02, 0.28)
end

function App:pressure(rec, now, run, remaining)
    if run.noted then return end
    run.noted = true
    if (rec.burst or 0) >= 2 or (run.def and run.def.air) then
        if now >= S.pressEnd or not S.pressFoe or self:dist(rec) <= self:dist(S.pressFoe) then
            S.pressFoe = rec
        end
        S.pressEnd = math.max(S.pressEnd, now + math.clamp((remaining or 0) + 0.4, 0.65, 1.4))
    end
end

function App:covered(now, remaining, guard)
    local h = S.h
    local am = h and h.ActionManager
    if not h or not am then return false end
    local action = am.CurrentAction
    local left = math.max(remaining or 0, 0)
    if h.IsDodging and action and action.ActionType == "Dodge" then
        local time = action.ActionTime
        if type(time) == "number" and time + left + S.frame < 0.3 then return true end
    end
    local block = am.BlockAction
    if guard and self:flag("AutoParry", true) and h.IsBlocking and block
        and not block._isReleasing and not block._wantsToRelease then
        if S.guardHeld then S.blockEnd = math.max(S.blockEnd, now + left + 0.08) end
        return true
    end
    return false
end

function App:threatens(rec, info, remaining, air)
    local root, other = S.h.Root, rec.h.Root
    local range = self:flag("ThreatDist", 18)
    local delta = root.Position - other.Position
    if delta.Magnitude > range then return false end
    local t = math.clamp(remaining, 0, 0.25)
    local motion = ((root.AssemblyLinearVelocity or Vector3.zero)
        - (other.AssemblyLinearVelocity or Vector3.zero)) * t
    local projected = delta + motion
    if air then
        local flat = self:flat(projected)
        return flat.Magnitude <= math.min(range, 12)
            and (math.abs(projected.Y) <= 8 or math.abs(delta.Y) <= 6)
    end
    if math.min(math.abs(delta.Y), math.abs(projected.Y)) > 10 then return false end
    if info and typeof(info.hitboxSize) == "Vector3" and typeof(info.hitboxCFrame) == "CFrame" then
        local point = root.Position + motion
        local cf = other.CFrame * info.hitboxCFrame
        local rel = cf:PointToObjectSpace(point)
        local half = info.hitboxSize * 0.5 + Vector3.new(3, 3, 3)
        if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then return true end
        if remaining < 0.12 then return false end
    end
    local flat = self:flat(delta)
    local look = self:flat(other.CFrame.LookVector)
    return flat.Magnitude < 4 or (flat.Magnitude > 0.01 and look.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) > 0.05)
end

function App:defend(rec, heavy, ult, now, remaining)
    self:cancel()
    if self:covered(now, remaining, false) then
        S.busyEnd = math.max(S.busyEnd, now + math.max(remaining or 0, 0) + 0.08)
        return true
    end
    local mode = self:flag("DefMode", "Hybrid")
    local dodge = mode == "Dodge" or (ult and self:flag("DodgeUlt", true))
        or (mode == "Hybrid" and heavy and self:flag("DodgeHeavy", true)) or S.recover > 0
    local am = S.h and S.h.ActionManager
    if am and (am._blockStrength or 1) < 0.25 then dodge = true end
    local model = S.h and S.h.OriginalModel
    local posture = model and model:GetAttribute("Posture")
    local max = model and model:GetAttribute("MaxPosture")
    if type(posture) == "number" and type(max) == "number" and max > 0 and posture < max * 0.35 then
        dodge = true
    end
    local acted
    if dodge then acted = self:dodge(rec, now)
    else acted = self:covered(now, remaining, true) or self:parry(now) end
    if not acted then
        if dodge then acted = self:covered(now, remaining, true) or self:parry(now)
        else acted = self:dodge(rec, now) end
    end
    if acted then S.busyEnd = math.max(S.busyEnd, now + 0.18) end
    return acted
end

function App:threats(now)
    local chosen, chosenRun, soon, heavy, ult
    local nearest = math.huge
    local lead = self:lead()
    for _, rec in S.foes do
        if self:valid(rec, self:flag("ThreatDist", 18))
            and (self:flag("Multi", true) or rec == S.target) then
            self:guard(rec)
            for track, run in rec.runs do
                if not track.IsPlaying or (track.WeightCurrent < 0.02 and now - run.born > 0.12)
                    or now - run.born > 12 then
                    self:endRun(rec, track)
                else
                    local def = run.def
                    local hit = def and def.hits[run.index]
                    if def and not hit then
                        self:endRun(rec, track)
                    else
                        local speed = math.abs(track.Speed)
                        if speed > 0.01 then
                            local left = hit and (hit.markerTime - track.TimePosition) / speed or 0.04
                            while hit and (left < -0.10 or (run.acted == run.index and left < 0)) do
                                run.index += 1
                                run.due = 0
                                hit = def.hits[run.index]
                                left = hit and (hit.markerTime - track.TimePosition) / speed or math.huge
                            end
                            if (hit or not def) and self:threatens(rec, hit and hit.impactInfo, left, def and def.air) then
                                nearest = math.min(nearest, left)
                                self:pressure(rec, now, run, left)
                                if now >= run.due and left <= lead and (not soon or left < soon) then
                                    chosen, chosenRun, soon, heavy, ult = rec, run, left, def and def.heavy, def and def.ult
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    S.pending = chosen ~= nil
    if chosen and self:defend(chosen, heavy, ult, now, soon) then
        chosenRun.acted = chosenRun.index
        chosenRun.due = now + math.max(0.03, soon + 0.03)
        S.pending = false
    end
    return nearest
end

function App:impact(data)
    if self:paused() or not self:flag("Impact", true) or type(data) ~= "table" then return end
    local rec = data.attackerCharacter and S.foes[data.attackerCharacter]
    if rec and not self:valid(rec, self:flag("ThreatDist", 18) + 5) then return end
    local src = data.sourceModule
    local name = typeof(src) == "Instance" and src.Name:lower() or tostring(src):lower()
    local now = os.clock()
    self:defend(rec, name:find("heavy", 1, true) ~= nil, name:find("ultimate", 1, true) ~= nil, now)
end

function App:attackDef(kind)
    local data = self:weapon(S.h)
    if not data then return end
    if kind == "Ultimate" then return data.ultimate end
    local am = S.h.ActionManager
    local name = am and (kind == "Heavy" and am._nextHeavyAttackName or am._nextLightAttackName)
    if name then
        for _, def in data.byName do
            local low = def.name:lower():gsub("attack", "")
            local suffix = name:lower():gsub("attack", "")
            if low:sub(-#suffix) == suffix then return def end
        end
    end
    return kind == "Heavy" and data.heavy or data.light
end

function App:commitTime(kind)
    local def = self:attackDef(kind)
    local info = def and def.info
    local marks = info and info.timeMarkers
    local speed = info and info.attackSpeedMultiplier or 1
    speed = math.max(0.01, speed)
    local duration = marks and (marks.canCancel or marks.complete)
    if type(duration) ~= "number" then
        duration = kind == "Heavy" and 1 or kind == "Ultimate" and 1.2 or 0.7
    end
    return duration / speed + self:lead() + math.clamp(S.frame, 1 / 240, 0.06)
end

function App:canAttack()
    local am = S.h and S.h.ActionManager
    if not am then return not C.native end
    if am.ExpectingServerOwnership or am.CurrentMiniStun or am.IsSwappingWeapon then return false end
    local action, block = am.CurrentAction, am.BlockAction
    if action and action.ActionType == "Stagger" then return false end
    if action and not action.CanCancel and not action.CanChainBasicAttack
        and not action.CanQueueBasicAttacks and not action.CanQueueActions then return false end
    if block and not block.CanCancel then return false end
    return not am._queuedActionType
end

function App:queue(kind, rec, now)
    if not self:canAttack() then return false end
    local ok = true
    self:releaseGuard()
    if C.native then
        local action = kind == "Ultimate" and "Ultimate" or kind .. "Attack"
        local am = S.h.ActionManager
        if C.desktop and am and am.TryQueueBasicAttack then
            ok = self:call(am.TryQueueBasicAttack, am, kind) == true
            if ok then
                S.queueData = am._queuedActionProperties
                S.queuedInput = false
            end
        else
            S.h._desiredQueuedAction = action
            S.h._desiredQueuedActionDuration = 0.12
            S.queuedInput = true
        end
        if ok then S.queued = action end
    else
        ok = self:tap(kind)
    end
    if not ok then return false end
    S.lastAtk, S.lastFoe = now, rec
    S.nextAtk = now + self:flag("AtkGap", 0.15)
    if not C.native then
        local def = self:attackDef(kind)
        local markers = def and def.info.timeMarkers
        local duration = markers and (markers.canCancel or markers.complete)
        if duration then
            S.nextAtk = now + math.max(self:flag("AtkGap", 0.15), duration / (def.info.attackSpeedMultiplier or 1))
        end
    end
    S.stats.attacks += 1
    S.combo = (S.combo or 0) + 1
    return true
end

function App:offense(now, soon)
    if not self:flag("AutoAttack", false) then return end
    local rec = S.target
    if not self:valid(rec, self:flag("AtkRange", 10)) or not self:sight(rec, now) then return end
    if S.recover > 0 or now < S.busyEnd or now < S.nextAtk or self:danger(rec, now) then return end
    if soon < 0.24 or not self:canAttack() then return end
    local action = S.h.ActionManager and S.h.ActionManager.CurrentAction
    if now < S.evadeEnd or (action and action.ActionType == "Dodge" and not action.IsCompleted) then return end
    if now < S.pressEnd then
        local counter = S.counter
        if not counter or counter.rec ~= rec or counter.epoch ~= S.epoch
            or now < counter.at or now > counter.untilAt then return end
    end
    if soon < math.huge and action and not action.CanCancel then return end
    if not S.h.EquippedWeapon then return end
    if self:flag("AutoCrit", true) and now - (S.lastCrit or 0) > 0.45 then
        local critical = C.lock and C.lock.CriticalStrikeTarget or rec.h.Root
        if critical and (C.lock and C.lock.CriticalStrikeTarget == critical or critical:GetAttribute("OpenForCritical")) then
            local remote = Req:FindFirstChild("CriticalStrike")
            if remote and critical:IsDescendantOf(rec.model) then
                self:cancel()
                remote:FireServer(rec.model)
                S.lastCrit, S.nextAtk = now, now + 0.45
                return
            end
        end
    end
    local kind = self:flag("AttackMode", "Smart")
    local counter = S.counter
    if counter and (counter.epoch ~= S.epoch or now > counter.untilAt or counter.rec ~= rec) then
        S.counter, counter = nil, nil
    end
    local counterNow = counter and now >= counter.at
    if counter and not counterNow then return end
    if counterNow then
        kind = self:flag("CounterAtk", "Smart")
    elseif self:flag("AutoUlt", true) and (S.h.OriginalModel:GetAttribute("UltimateEnergy") or 0) >= 100
        and not rec.guarding and soon > math.max(0.8, self:commitTime("Ultimate"))
        and now - (S.lastUlt or 0) > 1.5 then
        if self:queue("Ultimate", rec, now) then S.lastUlt = now end
        return
    end
    if kind == "Mixed" then kind = ((S.combo or 0) % 4 == 3) and "Heavy" or "Light" end
    if kind == "Smart" then
        local posture, max = rec.model:GetAttribute("Posture"), rec.model:GetAttribute("MaxPosture")
        local low = type(posture) == "number" and type(max) == "number" and posture < max * 0.3
        kind = (rec.guarding or low or counterNow) and "Heavy" or "Light"
    end
    if soon < self:commitTime(kind) then return end
    if self:queue(kind, rec, now) and counterNow then S.counter = nil end
end

function App:move(dir)
    local h = S.h
    if C.native then
        if h and h.Root then
            if dir.Magnitude > 0.01 then
                h.DesiredMoveTo = h.Root.Position + dir * 7
                S.moving = true
            elseif S.moving then
                h.DesiredMoveTo = nil
                S.moving = false
            end
        end
    else
        local cam = workspace.CurrentCamera
        local cf = cam and cam.CFrame or CFrame.new()
        local front, right = self:flat(cf.LookVector), self:flat(cf.RightVector)
        local f, r = 0, 0
        if dir.Magnitude > 0.01 and front.Magnitude > 0.01 and right.Magnitude > 0.01 then
            f, r = dir.Unit:Dot(front.Unit), dir.Unit:Dot(right.Unit)
        end
        for _, key in { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D } do
            local down = (key == Enum.KeyCode.W and f > 0.28) or (key == Enum.KeyCode.S and f < -0.28)
                or (key == Enum.KeyCode.D and r > 0.28) or (key == Enum.KeyCode.A and r < -0.28)
            self:send(key, down)
        end
        S.moving = dir.Magnitude > 0.01
    end
    S.moveDir = dir
end

function App:navigate(now)
    if now < S.forceEnd then self:move(S.forceDir) return end
    if not self:flag("AutoAttack", false) or not self:flag("Chase", true) then
        self:move(Vector3.zero)
        return
    end
    local retreat = now < S.pressEnd or now < S.evadeEnd
    local rec = S.recover > 0 and S.recoverFoe or (retreat and S.pressFoe) or S.target
    if not self:valid(rec, self:flag("PickRange", 90)) then self:move(Vector3.zero) return end
    local root, other = S.h.Root, rec.h.Root
    local delta = self:flat(other.Position - root.Position)
    if delta.Magnitude < 0.01 then self:move(Vector3.zero) return end
    local dist, toward = delta.Magnitude, delta.Unit
    local space = math.min(self:flag("Spacing", 7), self:flag("AtkRange", 10) - 1)
    if S.recover > 0 then space = self:flag("Retreat", 13) end
    if retreat then space = math.max(space, self:flag("Retreat", 13)) end
    if self:danger(rec, now) then space = math.max(space, self:flag("AtkRange", 10) + 2) end
    local predict = self:flat(other.AssemblyLinearVelocity) * self:flag("Predict", 0.12)
    if predict.Magnitude > 4 then predict = predict.Unit * 4 end
    local dir
    if dist > space + 1 and not retreat then
        dir = self:flat(other.Position + predict - root.Position).Unit
    elseif dist < space - 1 then
        dir = -toward
    elseif self:flag("Strafe", true) then
        if now >= S.sideAt then S.side = -S.side S.sideAt = now + 2.5 end
        dir = Vector3.new(-toward.Z, 0, toward.X) * S.side
    else dir = Vector3.zero end
    self:move(self:route(dir, rec, false))
end

function App:halt()
    self:cancel()
    self:releaseGuard()
    self:move(Vector3.zero)
    self:unlock()
    S.target, S.counter = nil, nil
    S.forceEnd, S.busyEnd, S.pending = 0, 0, false
    S.pressEnd, S.evadeEnd, S.pressFoe = 0, 0, nil
end

function App:hud()
    if not UI.lib or UI.lib.Unloaded then return end
    if setthreadidentity then pcall(setthreadidentity, 8) end
    local enabled = self:flag("Master", true) and self:flag("AutoAttack", false)
    if UI.float then
        local text = enabled and "Auto attack: ON" or "Auto attack: OFF"
        if UI.float.Button.Text ~= text then UI.float:SetText(text) end
        UI.float.Button.Visible = self:flag("Float", true)
    end
    local rec = S.target
    local player = rec and Players:GetPlayerByUserId(rec.model:GetAttribute("UserId") or 0)
    local name = player and player.DisplayName or rec and rec.model.Name or "none"
    local text = S.mode .. (rec and (" | " .. name .. " | " .. math.floor(self:dist(rec)) .. " studs") or "")
    if UI.hud then UI.hud:SetText(text) UI.hud:SetVisible(self:flag("HUD", true)) end
    if UI.info then UI.info:SetText("Target: " .. name) end
    if UI.detail then
        local m = rec and rec.model
        local am = S.h and S.h.ActionManager
        local detail = S.mode
        if m then detail ..= "\nHealth: " .. tostring(m:GetAttribute("Health") or "?")
            .. " | Posture: " .. tostring(m:GetAttribute("Posture") or "?") end
        if am then detail ..= string.format("\nDodge: %d%% | Guard: %d%%",
            math.floor((am._dodgeStamina or 0) * 100), math.floor((am._blockStrength or 0) * 100)) end
        UI.detail:SetText(detail)
    end
    if UI.counts then
        UI.counts:SetText(string.format("Attacks: %d\nSuccessful parries: %d\nDodges: %d",
            S.stats.attacks, S.stats.parries, S.stats.dodges))
    end
end

function App:step(dt)
    local now = os.clock()
    S.frame = S.frame * 0.85 + math.clamp(dt, 1 / 500, 0.1) * 0.15
    if now - S.lastBind >= 0.5 then
        S.lastBind = now
        self:bind()
        for model, rec in S.foes do
            if not model.Parent then self:remove(model) else
                rec.h = self:handler(model) or rec.h
                rec.weapon = self:weapon(rec.h) or rec.weapon
                self:animator(rec)
            end
        end
        self:scan()
    end
    if now - S.lastPing >= 2 then
        S.lastPing = now
        if C.ping then
            local ok, ping = pcall(self.call, self, C.ping.GetPing, C.ping)
            if ok and type(ping) == "number" then S.ping = math.clamp(ping, 0, 0.4) end
        end
    end
    local paused = self:paused()
    if paused then
        S.mode = paused
        self:halt()
    else
        local recovering = self:recovery(now)
        if self:flag("AutoAttack", false) and now - S.lastPick >= 0.15 then
            S.lastPick = now
            self:setTarget(self:pick(now))
        elseif not self:flag("AutoAttack", false) then
            self:setTarget(nil)
        end
        if S.guardHeld and now >= S.blockEnd then self:releaseGuard() end
        S.defTick = (S.defTick or 0) + dt
        local interval = C.desktop and 1 / 120 or 0.025
        if S.pending or S.defTick >= interval then
            S.defTick %= interval
            local soon = self:threats(now)
            if not recovering then self:offense(now, soon) end
        end
        if self:flag("AutoAttack", false) and self:flag("AutoEquip", true) and not S.h.EquippedWeapon
            and now - S.lastEquip >= 0.9 then
            local equip = Req:FindFirstChild("SetEquippedWeapon")
            if equip then equip:FireServer(true) end
            S.lastEquip = now
        end
        if now - S.lastNav >= 0.1 then S.lastNav = now self:navigate(now) end
        if recovering then S.mode = "Recovering"
        elseif now < S.busyEnd then S.mode = "Defending"
        elseif now < S.evadeEnd then S.mode = "Dodge recovery"
        elseif now < S.pressEnd then S.mode = "Watching follow-ups"
        elseif S.target and self:danger(S.target, now) then S.mode = "Waiting out parry"
        elseif S.target then S.mode = "Fighting"
        elseif self:flag("AutoAttack", false) then S.mode = "Looking for target"
        else S.mode = "Defense only" end
    end
    if now - S.lastHud >= 0.25 then S.lastHud = now self:hud() end
end

function App:cleanup()
    if not S.alive then return end
    if setthreadidentity then pcall(setthreadidentity, 8) end
    S.alive, S.ready = false, false
    pcall(self.halt, self)
    self:drop(S.cons)
    self:drop(S.own)
    for model in S.foes do self:remove(model) end
    for key in S.keys do self:send(key, false) end
    for key in S.tokens do S.tokens[key] += 1 end
    if C.input then C.input:Destroy() C.input = nil end
    if UI.float and not UI.float.Destroyed then pcall(UI.float.Destroy, UI.float) end
    if UI.hud and not UI.hud.Destroyed then pcall(UI.hud.Destroy, UI.hud) end
    if Gate then Gate:Destroy() Gate = nil end
    table.clear(S.weapons)
    table.clear(S.loadNext)
    table.clear(S.los)
    S.h, S.target, S.lastFoe, S.recoverFoe = nil, nil, nil, nil
end

function App:unload()
    if setthreadidentity then pcall(setthreadidentity, 8) end
    self:cleanup()
    if UI.lib and not UI.lib.Unloaded then UI.lib:Unload() end
end

local ok, err = xpcall(function() App:boot() end, debug.traceback)
if not ok then
    if setthreadidentity then pcall(setthreadidentity, 8) end
    pcall(App.unload, App)
    error("[Dueling Grounds] " .. tostring(err), 0)
end
return App
