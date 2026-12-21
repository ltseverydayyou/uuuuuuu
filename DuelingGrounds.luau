local Players = cloneref and cloneref(game:GetService("Players")) or game:GetService("Players")
local RS = cloneref and cloneref(game:GetService("ReplicatedStorage")) or game:GetService("ReplicatedStorage")
local Run = cloneref and cloneref(game:GetService("RunService")) or game:GetService("RunService")
local Tags = cloneref and cloneref(game:GetService("CollectionService")) or game:GetService("CollectionService")
local Input = cloneref and cloneref(game:GetService("UserInputService")) or game:GetService("UserInputService")
local Http = cloneref and cloneref(game:GetService("HttpService")) or game:GetService("HttpService")
local Player = Players.LocalPlayer
local App = {}
local S = {
    alive = true, ready = false, cons = {}, own = {}, foes = {}, weapons = {},
    keys = {}, tokens = {}, target = nil, lastHit = 0, lastAtk = 0, nextAtk = 0,
    blockEnd = 0, busyEnd = 0, recover = 0, recoverAt = 0, stableAt = 0,
    lastDodge = 0, lastGuard = 0, lastEquip = 0, counter = nil, moving = false,
    forceDir = Vector3.zero, forceEnd = 0, moveDir = Vector3.zero,
    side = 1, sideAt = 0, mode = "Ready", stats = { attacks = 0, parries = 0, dodges = 0, chains = 0, jumps = 0, rushes = 0, trades = 0, punishes = 0 },
    lastPick = 0, lastNav = 0, lastBind = 0, lastHud = 0, lastPing = 0,
    ping = 0, epoch = 0, failures = 0, los = {}, loadNext = {}, frame = 1 / 60,
    pressEnd = 0, evadeEnd = 0, combo = 0, lastJump = 0,
    chainAt = 0, lastSet = 0, soon = math.huge, lastRush = 0,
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
                chains = S.stats.chains, jumps = S.stats.jumps, combo = S.combo,
                config = UI.cfgName, saving = UI.save ~= nil, version = 4,
                aggressive = self:aggressive(), rushes = S.stats.rushes, trades = S.stats.trades,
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
    local music = pcall(self.startMusic, self)
    if not music then
        pcall(self.stopMusic, self)
        self:note("Music overrides are unavailable in this area.")
    end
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
    self:link(Run.PreRender, function(dt) self:step(dt) end)
    if setthreadidentity then pcall(setthreadidentity, 8) end
    self:link(UI.lib.ScreenGui.Destroying, function() self:cleanup() end)
    S.ready = true
    self:loadPrefs()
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
        Aggression = UI.win:AddTab("Aggression", "flame"),
        Movement = UI.win:AddTab("Movement", "move"),
        Skins = UI.win:AddTab("Skins", "palette"),
        Settings = UI.win:AddTab("Settings", "settings"),
    }
    UI.prefKeys = { "FightKey", "MenuKey" }
    local function tog(box, key, text, value, tip)
        table.insert(UI.prefKeys, key)
        return box:AddToggle(key, { Text = text, Default = value, Tooltip = tip })
    end
    local function slide(box, key, text, value, low, high, digits, suffix)
        table.insert(UI.prefKeys, key)
        return box:AddSlider(key, { Text = text, Default = value, Min = low, Max = high,
            Rounding = digits or 0, Suffix = suffix or "" })
    end
    local function pick(box, key, text, values, value)
        table.insert(UI.prefKeys, key)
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
    tog(main, "Combos", "Chain attacks into combos", true)
    tog(main, "JumpAtk", "Use jump attacks", true)
    slide(main, "JumpGap", "Jump attack cooldown", 2.4, 1, 6, 1, " s")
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
    tog(def, "Perfect", "Time dodges close to impact", true)
    slide(def, "DodgeLead", "Dodge timing lead", 65, 25, 160, 0, " ms")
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
    local push = tabs.Aggression:AddLeftGroupbox("Pressure")
    tog(push, "Aggro", "Aggressive combat", false)
    slide(push, "Commit", "Attack commitment", 70, 0, 100, 0, "%")
    push:AddLabel("Higher commitment takes shorter openings and can leave less time to defend.", true)
    slide(push, "AggroGap", "Attack retry delay", 0.09, 0.06, 0.3, 2, " s")
    tog(push, "Punish", "Punish missed swings", true)
    tog(push, "Rush", "Dash into attack range", true)
    slide(push, "RushRange", "Dash-in distance", 18, 10, 28, 0, " studs")
    slide(push, "DashGap", "Dash-in cooldown", 1.15, 0.6, 3, 2, " s")
    tog(push, "Trades", "Allow light-hit trades", false,
        "May take a light hit to finish a swing that is about to land.")
    slide(push, "TradeHp", "Stop trades below", 40, 10, 90, 0, "% health")
    local follow = tabs.Aggression:AddRightGroupbox("Follow-ups")
    pick(follow, "Finisher", "Combo finisher", { "Smart", "Light", "Heavy", "Jump" }, "Smart")
    slide(follow, "ComboLen", "Combo length", 3, 2, 5, 0)
    tog(follow, "Quick", "Counter as soon as possible", true)
    tog(follow, "Close", "Stay close to the target", true)
    slide(follow, "CloseDist", "Pressure distance", 4.5, 3, 9, 1, " studs")
    follow:AddButton("Aggressive preset", function() self:preset("Aggressive") end)
    follow:AddButton("Rush preset", function() self:preset("Rush") end)
    follow:AddLabel("Rush closes in more often and allows light-hit trades. Both presets keep your auto attack toggle.", true)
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
    local music = tabs.Settings:AddLeftGroupbox("Music")
    for _, info in { { "LobbyMusic", "Lobby music" }, { "FightMusic", "Fighting music" } } do
        table.insert(UI.prefKeys, info[1])
        music:AddDropdown(info[1], {
            Text = info[2], Values = self:musicOptions(info[1]), Default = "Default", Multi = false,
            Searchable = true,
            Tooltip = info[1] == "LobbyMusic" and "Replace lobby music, or select Default to restore it."
                or "Use a map track with its native intro cuts, loop region and match transitions. Selection and victory cues stay native.",
            Callback = function() self:updateMusic() end,
        })
    end
    local opts = tabs.Settings:AddLeftGroupbox("Controls")
    tog(opts, "Float", "Floating attack button", true)
    tog(opts, "HUD", "Floating status", true)
    opts:AddLabel("Menu key"):AddKeyPicker("MenuKey", {
        Default = "RightControl", NoUI = true, Text = "Menu key",
    })
    lib.ToggleKeybind = lib.Options.MenuKey
    tog(opts, "AutoSave", "Save changes automatically", true,
        "Keeps your loaded config up to date, including keybinds and floating controls.")
    opts:AddButton("Save settings now", function() self:savePrefs(true) end)
    UI.cfgStatus = opts:AddLabel("Settings ready", true)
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
    lib.Toggles.Aggro:OnChanged(function()
        S.lastRush, S.tradeAction = 0, nil
        self:cancel()
        self:hud()
    end)
    lib.Toggles.AutoTarget:OnChanged(function()
        self:unlock()
        S.manual = false
        self:setTarget(nil)
    end)
    self:makeSkins(tabs.Skins)
    local ok, err = pcall(function()
        UI.save = self:load("addons/SaveManager.lua")
        UI.save:SetLibrary(lib)
        UI.save:IgnoreThemeSettings()
        UI.save:SetFolder("DuelingGrounds/Combat")
        self:config()
        UI.save:BuildConfigSection(tabs.Settings)
    end)
    if not ok then
        UI.save = nil
        warn("[Dueling Grounds] Settings: " .. tostring(err))
        UI.cfgStatus:SetText("Settings unavailable: " .. tostring(err))
    end
    local themed, why = pcall(function()
        UI.theme = self:load("addons/ThemeManager.lua")
        UI.theme:SetLibrary(lib)
        UI.theme:SetFolder("DuelingGrounds")
        UI.theme:ApplyToTab(tabs.Settings)
    end)
    if not themed then warn("[Dueling Grounds] Theme: " .. tostring(why)) end
end

function App:makeSkins(tab)
    local skins = { picks = {}, drawn = {}, routes = {}, chars = C.chars }
    S.skins = skins
    if not skins.chars then
        local ok, chars = pcall(self.call, self, function()
            return require(RS.GameManager):GetController("CharacterController")
        end)
        if ok then skins.chars = chars end
    end

    local left = tab:AddLeftGroupbox("Weapon skins")
    local right = tab:AddRightGroupbox("More weapons")
    left:AddLabel("Choose a skin for each weapon. Models, sounds, and effects follow your selection. Game skin restores the equipped look.", true)
    local root = RS:FindFirstChild("WeaponModulesShared")
    if not root then return end
    local devOK, dev = self:require(RS.Modules:FindFirstChild("DevContent"))
    local weps = {}
    for _, mod in root:GetChildren() do
        local folder = mod:FindFirstChild("Cosmetics")
        if not mod:IsA("ModuleScript") or not folder then continue end
        local ok, wep = self:require(mod)
        local info = ok and type(wep) == "table" and wep.WeaponInfo
        if info and info.Cosmetics then
            table.insert(weps, { name = mod.Name, info = info, folder = folder })
        end
    end
    table.sort(weps, function(a, b) return (a.info.LayoutOrder or 0) < (b.info.LayoutOrder or 0) end)

    local count = 0
    for i, wep in weps do
        local info, name = wep.info, wep.name
        local mods = {}
        for key, mod in info.Cosmetics do mods[mod] = key end
        for _, mod in wep.folder:GetChildren() do
            if mod:IsA("ModuleScript") and not mods[mod] then mods[mod] = false end
        end

        local picks, labels, values = {}, { ["Game skin"] = "Game skin" }, {}
        for mod, listed in mods do
            local ok, skin = self:require(mod)
            if not ok or type(skin) ~= "table" or not (skin.WeaponModel or skin.RightModel or skin.LeftModel) then continue end
            local id = mod.Name
            local devId = listed or id:sub(1, #id - #name)
            local gated = devOK and dev.IsGated("WeaponCosmetic", { WeaponName = name, CosmeticName = devId })
            local tag = gated and " (dev)" or skin.IsHidden and " (hidden)" or not listed and " (unlisted)" or ""
            picks[id] = { info = skin, key = listed or id, mod = mod }
            labels[id] = (skin.DisplayName or id) .. tag
            table.insert(values, id)
        end
        if #values == 0 then continue end
        count += #values
        table.sort(values, function(a, b) return labels[a] < labels[b] end)
        table.insert(values, 1, "Game skin")
        local key = "Skin_" .. name
        local box = i <= math.ceil(#weps / 2) and left or right
        table.insert(UI.prefKeys, key)
        box:AddDropdown(key, {
            Text = info.DisplayName or name, Values = values, Default = "Game skin", Searchable = true,
            FormatValue = function(id) return labels[id] or id end,
            Callback = function(id) skins.picks[name] = picks[id] end,
        })
    end
    if count == 0 or not skins.chars then
        left:AddLabel("Weapon skins are unavailable in this session.", true)
        return
    end
    local ok, combat, cine, anim = pcall(self.call, self, function()
        local gm = require(RS.GameManager)
        return gm:GetController("CombatController"), gm:GetController("CinematicsController"), require(gm.SharedModules.SpecialAnimation)
    end)
    if ok then
        self:startSkinFX(combat, cine, anim)
    else
        left:AddLabel("Some skin effects are unavailable in this session.", true)
    end
end

local SkinCines = {
    Katana = { move = "AirborneSlashes", fov = 55, ambG = 0, lightB = 38 },
    Kusarigama = { move = "AirborneSlashes", fov = 65, ambG = 0, lightB = 38 },
    Daggers = { move = "RapidCuts", fov = 48, ambG = 16, lightB = 38 },
    CurvedBlades = { move = "RapidCuts", fov = 60, ambG = 16, lightB = 38 },
    Naginata = { move = "ImpaleAndThrow", key = "ImpactAndThrow", fov = 50, ambG = 0, lightB = 68 },
    Warhammer = { move = "ImpaleAndThrow", key = "ImpactAndThrow", fov = 60, ambG = 16, lightB = 38 },
    BoStaff = { move = "PoleSwingBeatdown", key = "ImpactAndThrow", fov = 40, ambG = 16, lightB = 38 },
    Gauntlets = { move = "DragCombo", fov = 45, ambG = 16, lightB = 38 },
}

local function actionFX(action)
    return action and action:FindFirstChildWhichIsA("ModuleScript")
end

function App:swapSkin(wep, key, mod, info)
    return self:call(function()
        local map = wep.WeaponInfo.Cosmetics
        local old = map[key]
        if old ~= mod then map[key] = mod end
        local ok, err = pcall(function()
            wep:_unloadCosmetic()
            wep:_loadCosmetic(key)
        end)
        if old ~= mod then map[key] = old end
        if not ok then error(err, 0) end
        wep.CosmeticInfo = info
        wep:SetWeaponHolding(wep.IsHolding == true, true)
    end)
end

function App:clearSkin(rec, force)
    local wep = rec.wep
    local inst = wep.WeaponInstance
    if not inst or not inst.Parent or wep.CurrentCosmetic ~= rec.key then return end
    if not force and (not rec.fx or wep.CosmeticInfo ~= rec.fx) then return end
    local ok, err = pcall(self.swapSkin, self, wep, rec.key, rec.mod, rec.base)
    if not ok then warn("[Dueling Grounds] Restore skin: " .. tostring(err)) end
end

function App:syncSkins()
    local skins = S.skins
    if not skins or not skins.chars then return end
    if not (next(skins.picks) or next(skins.drawn)) then
        skins.char, skins.hit = nil, nil
        return
    end
    local ok, h = pcall(self.call, self, skins.chars.GetLocalCharacterHandler, skins.chars)
    if not ok then return end
    if h and h.OriginalModel ~= Player.Character then h = nil end
    if h ~= skins.char or skins.hit and os.clock() >= skins.hit.ends then skins.hit = nil end
    skins.char = h
    local weps = h and h.WeaponToHandler
    local am = h and h.ActionManager
    local act = am and am.CurrentAction
    local kind = act and act.ActionType
    local busy = kind == "CriticalStrike" or kind == "Ultimate" or kind == "Ready"
        or am and am.IsSwappingWeapon

    for name, rec in skins.drawn do
        local wep = weps and weps[name]
        if wep ~= rec.wep or wep.CurrentCosmetic ~= rec.key or wep.CosmeticInfo ~= (rec.fx or rec.base) then
            self:clearSkin(rec)
            skins.drawn[name] = nil
        elseif skins.picks[name] ~= rec.pick and not busy then
            self:clearSkin(rec)
            skins.drawn[name] = nil
        end
    end
    if not weps or busy then return end

    for name, pick in skins.picks do
        local wep = weps[name]
        if not wep or skins.drawn[name] or not wep.CosmeticInfo or wep.CosmeticInfo == pick.info then continue end
        local wi, base, key = wep.WeaponInfo, wep.CosmeticInfo, wep.CurrentCosmetic
        local mod = wi.Cosmetics[key]
        if not mod then continue end
        local info = pick.info
        local fx = table.clone(info)
        fx.CriticalStrike, fx.UltimateAbility, fx.ReadySequence = base.CriticalStrike, base.UltimateAbility, base.ReadySequence
        fx.CriticalFXModule = info.CriticalFXModule or actionFX(info.CriticalStrike and info.CriticalStrike.action)
        fx.UltimateFXModule = info.UltimateFXModule or actionFX(info.UltimateAbility and info.UltimateAbility.action)
        local def = SkinCines[name]
        local ult = wi.UltimateAbilities[wi.DefaultUltimate or (def and def.move)]
        local rec = {
            name = name, wep = wep, pick = pick, key = key, mod = mod, base = base,
            crit = base.CriticalStrike or wi.CriticalStrikes.Default,
            ult = base.UltimateAbility or ult,
        }
        skins.drawn[name] = rec
        local good, err = pcall(self.swapSkin, self, wep, pick.key, pick.mod, fx)
        if good then
            rec.fx = fx
        else
            self:clearSkin(rec, true)
            warn("[Dueling Grounds] Skin: " .. tostring(err))
        end
    end
end

function App:activeSkin(model)
    local skins = S.skins
    local h = skins and skins.char
    if not h or not model or h.OriginalModel ~= Player.Character or (model ~= h.OriginalModel and model ~= h.Model) then return end
    local rec = skins.drawn[h.EquippedWeapon]
    if rec and rec.fx and rec.wep == h.WeaponToHandler[h.EquippedWeapon] and rec.wep.CosmeticInfo == rec.fx then return rec end
end

function App:skinCine(rec, props)
    local def = SkinCines[rec.name]
    if not def then return props end
    local cfg = rec.fx[(def.key or def.move) .. "CinematicSettings"]
    local cam = cfg and cfg.cameraOptions
    local out = table.clone(props)
    out.cameraOptions = table.clone(props.cameraOptions or {})
    out.cameraOptions.FOV = cam and cam.FOV or def.fov
    if cam and cam.animation then out.cameraOptions.animation = cam.animation end
    out.lightingOptions = table.clone(cfg and cfg.lightingOptions or {
        exposure = -5, ambientBrightness = 10, directLightBrightness = 70, backlightBrightness = 200,
        ambient = Color3.fromRGB(50, def.ambG, 0), directLight = Color3.fromRGB(255, 0, def.lightB),
        backlight = Color3.fromRGB(255, 255, 255),
    })
    return out
end

function App:skinAnim(anim)
    local skins = S.skins
    local h = skins and skins.char
    local props = anim.Properties
    if not h or h.OriginalModel ~= Player.Character or not props or not props.characterHandler or not props.animation then return end
    local char, mod = props.characterHandler, props.animation.Parent
    local act = h.ActionManager and h.ActionManager.CurrentAction
    if char == h then
        local rec = skins.drawn.Katana
        if not rec or not rec.fx or rec.wep.CosmeticInfo ~= rec.fx then return end
        local base, info, fx = rec.base, rec.pick.info, rec.fx
        local clip
        if base.CriticalStrike and mod == base.CriticalStrike.action then
            clip = "CriticalFXModule"
        elseif base.UltimateAbility and mod == base.UltimateAbility.action then
            clip = "UltimateFXModule"
        elseif (base.ReadySequence or info.ReadySequence) and mod == (base.ReadySequence or rec.wep.WeaponInfo.Readys.Default) then
            local out = table.clone(props)
            out.fxModule = actionFX(info.ReadySequence)
            anim.Properties = out
        end
        if clip then
            local out = table.clone(props)
            out.fxModule = fx[clip]
            out.fxProperties = table.clone(props.fxProperties or {})
            if act and act.Properties then
                out.fxProperties.targetCharacter = act.Properties.targetCharacter
                out.fxProperties.alignCFrame = act.AlignCFrame
            end
            anim.Properties = out
        end
        return
    end

    local hit = skins.hit
    local rec = hit and hit.char == char.OriginalModel and hit.mod == mod and os.clock() < hit.ends and hit.rec
    if not rec and act and act.Properties and (act.ActionType == "Ultimate" or act.ActionType == "CriticalStrike")
        and act.Properties.targetCharacter == char.OriginalModel then
        rec = self:activeSkin(h.OriginalModel)
    end
    if not rec or not rec.fx or rec.wep.CosmeticInfo ~= rec.fx then return end
    local ult = rec.ult and mod == rec.ult.reaction
    if not ult and not (rec.crit and mod == rec.crit.reaction) then return end
    local fx = rec.fx
    local out = table.clone(props)
    if ult and rec.name == "CurvedBlades" then
        out.cosmeticFxModule = fx.UltimateReactionFXModule
    elseif ult and rec.name == "Naginata" then
        out.fxModule = fx.UltimateReactionFXModule or mod:FindFirstChild("ImpaleAndThrowFX")
    end
    if props.fxProperties then
        out.fxProperties = table.clone(props.fxProperties)
        out.fxProperties.impactFXModule = fx.ImpactFX
        if ult then
            out.fxProperties.groundSlamFXModule = fx.GroundSlamFX
            out.fxProperties.abilitySound = fx.UltimateSound
        end
    end
    anim.Properties = out
end

function App:startSkinFX(combat, cine, anim)
    local skins = S.skins
    local function route(obj, key, fn)
        local old = obj and obj[key]
        if type(old) ~= "function" then return end
        local wrap = function(...) return fn(old, ...) end
        obj[key] = wrap
        table.insert(skins.routes, { obj, key, old, wrap })
    end
    route(combat, "Impact", function(old, ctrl, fx, kind, attacker, ...)
        local rec = self:activeSkin(attacker)
        if rec and (not fx or fx == rec.base.ImpactFX) then fx = rec.fx.ImpactFX end
        return old(ctrl, fx, kind, attacker, ...)
    end)
    route(cine, "PlayCinematic", function(old, ctrl, props, ...)
        local rec = props.isUltimate and props.characters and self:activeSkin(props.characters[1])
        if rec then
            if props.characters[2] and rec.ult and rec.ult.reaction then
                skins.hit = { char = props.characters[2], mod = rec.ult.reaction, rec = rec, ends = os.clock() + 8 }
            end
            props = self:skinCine(rec, props)
        end
        return old(ctrl, props, ...)
    end)
    route(anim, "Play", function(old, clip, ...)
        self:skinAnim(clip)
        return old(clip, ...)
    end)
    local switch = C.updates and C.updates:FindFirstChild("SwitchToActionModule")
    self:link(switch and switch.OnClientEvent, function(char, mod, data)
        local rec = data and self:activeSkin(data.attackerCharacter)
        if rec and (rec.ult and mod == rec.ult.reaction or rec.crit and mod == rec.crit.reaction) then
            skins.hit = { char = char, mod = mod, rec = rec, ends = os.clock() + 8 }
        elseif skins.hit and skins.hit.char == char then
            skins.hit = nil
        end
    end)
end

function App:stopSkins()
    local skins = S.skins
    if not skins then return end
    for _, route in skins.routes do
        if route[1][route[2]] == route[4] then route[1][route[2]] = route[3] end
    end
    for _, rec in skins.drawn do self:clearSkin(rec) end
    S.skins = nil
end

function App:musicOptions(key)
    if not S.music then
        local audio = {
            values = { LobbyMusic = {}, FightMusic = {} }, sources = {}, muted = {},
            records = setmetatable({}, { __mode = "k" }),
            choices = { LobbyMusic = "Default", FightMusic = "Default" },
        }
        S.music = audio
        local root = RS:FindFirstChild("Music")
        local maps = root and root:FindFirstChild("MapMusic")
        if root then
            for _, sound in root:GetDescendants() do
                if not sound:IsA("Sound") or sound.SoundId == "" and not sound:GetAttribute("UnloadedId") then continue end
                local parts, parent = { sound.Name }, sound.Parent
                while parent and parent ~= root do
                    table.insert(parts, 1, parent.Name)
                    parent = parent.Parent
                end
                local name = "Music/" .. table.concat(parts, "/")
                audio.sources[name] = sound
                table.insert(audio.values.LobbyMusic, name)
                if sound.Parent == maps and type(sound:GetAttribute("IntroToBeginTime")) == "number" then
                    table.insert(audio.values.FightMusic, name)
                end
            end
        end
        for _, values in audio.values do
            table.sort(values)
            table.insert(values, 1, "Muted")
            table.insert(values, 1, "Default")
        end
    end
    return S.music.values[key or "LobbyMusic"]
end

function App:musicSource(key, original)
    local audio = S.music
    local value = audio.restoring and "Default" or self:flag(key, "Default")
    if value == "Muted" and original then
        if not audio.muted[original] then
            local source = original:Clone()
            if source:IsA("Sound") or source:IsA("AudioPlayer") or source:IsA("AudioFader") then
                source.Volume = 0
            end
            for _, child in source:GetDescendants() do
                if child:IsA("Sound") or child:IsA("AudioPlayer") or child:IsA("AudioFader") then
                    child.Volume = 0
                end
            end
            audio.muted[original] = source
        end
        return audio.muted[original]
    end
    local source = audio.sources[value]
    if key == "FightMusic" and source and type(source:GetAttribute("IntroToBeginTime")) ~= "number" then
        return original
    end
    return source or original
end

function App:cancelMusicTasks(rec)
    for _, thread in rec.tasks do pcall(task.cancel, thread) end
    table.clear(rec.tasks)
end

function App:playMatchMusic(rec, refresh, ...)
    local audio = S.music
    self:cancelMusicTasks(rec)
    local packet = table.clone(rec.packet)
    packet.music = self:musicSource("FightMusic", packet.music)
    if refresh and not packet.serverStartTime then packet.serverStartTime = rec.received end
    rec.source = packet.music
    rec.intro = packet.music and packet.music:FindFirstChild("Intro")
    audio.active = rec
    local janitor = rec.match._janitor
    local proxy = setmetatable({
        _janitor = setmetatable({
            Add = function(_, thread, ...)
                if type(thread) == "thread" then table.insert(rec.tasks, thread) end
                return janitor:Add(thread, ...)
            end,
        }, { __index = janitor }),
    }, { __index = rec.match })
    local previous = audio.refreshThread
    if refresh then audio.refreshThread = coroutine.running() end
    local result = table.pack(pcall(self.call, self, audio.start, proxy, packet, ...))
    audio.refreshThread = previous
    if not result[1] then error(result[2], 0) end
    return table.unpack(result, 2, result.n)
end

function App:refreshLobbyMusic()
    local audio = S.music
    local current = audio.current
    if not current or current.kind ~= "Lobby" or typeof(current.track) ~= "Instance"
        or not current.track.Parent or audio.controller.CurrentMusic ~= current.track then return end
    local track = current.track
    if track:IsA("AudioFader") then
        local layer = track:GetAttribute("DefaultLayer")
        local clock = type(layer) == "string" and track:FindFirstChild(layer)
        if not clock or not clock:IsA("AudioPlayer") then
            clock = track:FindFirstChildWhichIsA("AudioPlayer")
        end
        track = clock
    end
    local options = table.clone(current.options or {})
    options.StartTime = track and (track:IsA("Sound") or track:IsA("AudioPlayer")) and track.TimePosition or 0
    return self:call(audio.controller.PlayMusic, audio.controller, audio.controller.LobbyMusic, options)
end

function App:updateMusic()
    local audio = S.music
    if not audio or not audio.controller then return end
    local lobby = self:flag("LobbyMusic", "Default")
    local fight = self:flag("FightMusic", "Default")
    if lobby ~= audio.choices.LobbyMusic then
        audio.choices.LobbyMusic = lobby
        audio.appliedLobby = self:musicSource("LobbyMusic", audio.lobby)
        audio.controller.LobbyMusic = audio.appliedLobby
        self:refreshLobbyMusic()
    end
    if fight ~= audio.choices.FightMusic then
        audio.choices.FightMusic = fight
        local rec = audio.active
        if rec and not rec.match.IsFinished and audio.current and audio.current.kind == "Fight" then
            self:playMatchMusic(rec, true)
        end
    end
end

function App:startMusic()
    self:musicOptions()
    local audio = S.music
    local ok, controller, matches = pcall(self.call, self, function()
        local gm = require(RS.GameManager)
        return gm:GetController("MusicController"), require(RS.Controllers.MatchController.MatchClient)
    end)
    if not ok or not controller or type(controller.PlayMusic) ~= "function"
        or not matches or type(matches.StartMusic) ~= "function" then
        self:note("Native music controllers are unavailable. Music overrides are inactive.")
        return
    end
    audio.controller, audio.matches = controller, matches
    audio.play, audio.start, audio.clarity = controller.PlayMusic, matches.StartMusic, controller.SetMusicClarity
    audio.lobby, audio.appliedLobby = controller.LobbyMusic, controller.LobbyMusic
    local current = controller.CurrentMusic
    local group = game:GetService("SoundService"):FindFirstChild("LobbyMusic")
    if typeof(current) == "Instance" and group and (current:IsA("Sound") and current.SoundGroup == group
        or current:IsA("AudioFader") and current:GetAttribute("LayeredMusic") == true
            and audio.lobby and current.Name == audio.lobby.Name) then
        audio.current = { kind = "Lobby", track = current, options = {
            SoundGroup = group, FadeOutTime = 1, FadeInTime = audio.lobby and audio.lobby:GetAttribute("FadeInTime"),
        } }
    end
    audio.playWrapper = function(manager, source, options, ...)
        local kind = "Other"
        local rec = audio.active
        if source and options and options.SoundGroup == group
            and (source == audio.lobby or source == manager.LobbyMusic) then
            kind = "Lobby"
        elseif source and rec and not rec.match.IsFinished and (source == rec.source or source == rec.intro) then
            kind = "Fight"
        end
        local track = audio.play(manager, source, options, ...)
        audio.current = { kind = kind, track = track, options = options }
        return track
    end
    audio.startWrapper = function(match, packet, ...)
        local old = audio.records[match]
        if old then self:cancelMusicTasks(old) end
        local rec = { match = match, packet = table.clone(packet), received = workspace:GetServerTimeNow(), tasks = {} }
        audio.records[match] = rec
        return self:playMatchMusic(rec, false, ...)
    end
    audio.clarityWrapper = function(manager, ...)
        if audio.refreshThread and audio.refreshThread == coroutine.running() then return end
        return audio.clarity(manager, ...)
    end
    controller.PlayMusic = audio.playWrapper
    matches.StartMusic = audio.startWrapper
    controller.SetMusicClarity = audio.clarityWrapper
    self:updateMusic()
end

function App:stopMusic()
    local audio = S.music
    if not audio or not audio.controller then return end
    audio.restoring = true
    for _, rec in audio.records do self:cancelMusicTasks(rec) end
    if audio.controller.LobbyMusic == audio.appliedLobby then audio.controller.LobbyMusic = audio.lobby end
    local rec = audio.active
    local current = audio.current
    if current and current.kind == "Lobby" and audio.choices.LobbyMusic ~= "Default" then
        pcall(self.refreshLobbyMusic, self)
    elseif current and current.kind == "Fight" and rec and not rec.match.IsFinished then
        pcall(self.playMatchMusic, self, rec, true)
    end
    if audio.controller.PlayMusic == audio.playWrapper then audio.controller.PlayMusic = audio.play end
    if audio.matches.StartMusic == audio.startWrapper then audio.matches.StartMusic = audio.start end
    if audio.controller.SetMusicClarity == audio.clarityWrapper then audio.controller.SetMusicClarity = audio.clarity end
    for _, sound in audio.muted do sound:Destroy() end
    table.clear(audio.muted)
    table.clear(audio.records)
    audio.controller = nil
end

function App:aggressive(key)
    return self:flag("Aggro", false) and (not key or self:flag(key, true))
end

function App:preset(name)
    local rush = name == "Rush"
    local values = {
        Aggro = true, Commit = rush and 95 or 70, AggroGap = rush and 0.06 or 0.09,
        Punish = true, Rush = true, DashGap = rush and 0.75 or 1.15,
        RushRange = rush and 24 or 18, Finisher = rush and "Jump" or "Heavy",
        ComboLen = rush and 2 or 3, Quick = true, Close = true,
        CloseDist = rush and 3.5 or 4.5, Trades = rush, TradeHp = 40,
        Combos = true, JumpAtk = true, Chase = true,
    }
    for key, value in values do
        local obj = UI.lib.Toggles[key] or UI.lib.Options[key]
        if obj then obj:SetValue(value) end
    end
    self:note(name .. " settings applied. Auto attack uses your existing toggle.")
end

function App:attackGap()
    return self:aggressive() and self:flag("AggroGap", 0.09) or self:flag("AtkGap", 0.15)
end

function App:counterGap(now)
    local delay = self:flag("CounterGap", 0.04)
    if self:aggressive("Quick") then
        delay = 0
        S.busyEnd = math.min(S.busyEnd, now)
        S.nextAtk = math.min(S.nextAtk, now)
    end
    return delay
end

function App:noticeOpen(rec, run, now)
    local def, track = run.def, run.track
    local last = def and def.hits[#def.hits]
    if not last or def.ult or run.opened or not track.IsPlaying then return end
    local pos, speed = track.TimePosition, math.abs(track.Speed)
    if speed <= 0.01 or pos < last.markerTime + 0.015 then return end
    run.opened = true
    local marks = def.info.timeMarkers
    local ends = marks and (marks.canCancel or marks.complete)
    if type(ends) ~= "number" or ends <= pos then return end
    rec.openEnd = now + math.min(0.55, (ends - pos) / speed)
    rec.openBorn = run.born
end

function App:punish(rec, now)
    return self:aggressive("Punish") and rec ~= nil and now < (rec.openEnd or 0)
        and S.lastHit <= (rec.openBorn or 0) and (rec.attackAt or 0) <= (rec.openBorn or 0) and not rec.guarding
end

function App:queueWait()
    local am = S.h and S.h.ActionManager
    local action = am and am.CurrentAction
    if not action or action.CanCancel or action.CanChainBasicAttack then return 0 end
    local info, track = action.AttackInfo, action.AnimationTrack
    local marks = info and info.timeMarkers
    if marks and track and type(marks.canCancel) == "number" then
        return math.clamp((marks.canCancel - track.TimePosition) / math.max(0.01, math.abs(track.Speed)), 0, 1.5)
    end
    return action.ActionType == "Dodge" and math.max(0, 0.267 - (action.ActionTime or 0)) or 0
end

function App:attackBudget(kind, rec, now)
    local safe = self:commitTime(kind)
    if not self:aggressive() or kind == "Ultimate" then return safe end
    local def = self:attackDef(kind)
    local hit = def and def.hits[1]
    if not hit then return safe end
    local speed = math.max(0.01, def.info.attackSpeedMultiplier or 1)
    local early = hit.markerTime / speed + self:lead() + S.frame
    local value = self:flag("Commit", 70) / 100
    if self:punish(rec, now) then value = math.max(value, 0.9) end
    return self:queueWait() + math.max(early, safe - math.max(0, safe - early) * value)
end

function App:finish(rec, now)
    if not self:aggressive() or not self:flag("Combos", true) or S.combo < 1 then return end
    local count = self:flag("ComboLen", 3)
    if S.combo % count ~= count - 1 then return end
    local kind = self:flag("Finisher", "Smart")
    if kind ~= "Smart" then return kind end
    if rec.guarding or self:punish(rec, now) then return "Heavy" end
    return math.floor(S.combo / count) % 2 == 0 and "Heavy" or "Jump"
end

function App:rush(rec, now, soon)
    if not self:aggressive("Rush") or not C.native or not self:flag("Chase", true) then return false end
    if now - S.lastRush < self:flag("DashGap", 1.15) or soon < 0.5 or S.recover > 0 then return false end
    local dist = self:dist(rec)
    if dist < self:reach("Light") + 0.5 or dist > self:flag("RushRange", 18) then return false end
    local am = S.h and S.h.ActionManager
    if not am or am.CurrentMiniStun or am.IsSwappingWeapon or am._queuedActionType then return false end
    local action = am.CurrentAction
    if action and not action.CanCancel then return false end
    if S.guardHeld or self:danger(rec, now) or not self:sight(rec, now) then return false end
    if self:dodge(rec, now, true) then
        S.lastRush = now
        S.stats.rushes += 1
        return true
    end
    return false
end

function App:trade(rec, heavy, ult, remaining)
    if not self:aggressive("Trades") or heavy or ult or S.recover > 0 or rec ~= S.target then return false end
    if remaining == nil or remaining < 0 then return false end
    local h = S.h
    local model = h and h.OriginalModel
    local hp, max = model and model:GetAttribute("Health"), model and model:GetAttribute("MaxHealth")
    if type(hp) ~= "number" or type(max) ~= "number" or max <= 0 or hp / max <= self:flag("TradeHp", 40) / 100 then return false end
    local action = h.ActionManager and h.ActionManager.CurrentAction
    if not action or action.ActionType ~= "BasicAttack" or not action.IsConfirmed or action.Recovering or action.IsImpactPaused then return false end
    local track, info = action.AnimationTrack, action.AttackInfo
    if not track or not info or not track.IsPlaying then return false end
    local speed = math.abs(track.Speed)
    if speed <= 0.01 then return false end
    local soon
    for _, hit in info.impacts do
        local left = (hit.markerTime - track.TimePosition) / speed
        if left >= -S.frame and (not soon or left < soon) then soon = left end
    end
    if not soon or soon > math.min(0.12, remaining + 0.035) then return false end
    if S.tradeAction ~= action then S.tradeAction = action S.stats.trades += 1 end
    return true
end


function App:pos(value)
    return { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset }
end

function App:fromPos(value)
    if type(value) ~= "table" or #value ~= 4 then return end
    for _, num in value do
        if type(num) ~= "number" or num ~= num or math.abs(num) > 100000 then return end
    end
    return UDim2.new(value[1], value[2], value[3], value[4])
end

function App:prefState()
    local values = {}
    for _, key in UI.prefKeys do
        local obj = UI.lib.Toggles[key] or UI.lib.Options[key]
        if obj then
            local row = { key, obj.Value }
            if obj.Type == "KeyPicker" then
                row[3] = obj.Mode
                row[4] = {}
                for _, val in obj.Modifiers or {} do table.insert(row[4], tostring(val)) end
            end
            table.insert(values, row)
        end
    end
    if UI.float then table.insert(values, { "FloatPos", self:pos(UI.float.Button.Position) }) end
    if UI.hud and UI.hud.Label then table.insert(values, { "HudPos", self:pos(UI.hud.Label.Position) }) end
    return Http:JSONEncode(values)
end

function App:cfgName(name)
    UI.cfgName = name
    local ok = pcall(writefile, "DuelingGrounds/Combat/active.txt", name)
    if ok and delfile then pcall(delfile, "DuelingGrounds/Combat/settings/active.txt") end
    if UI.cfgStatus then UI.cfgStatus:SetText("Config: " .. name) end
end

function App:config()
    local sm = UI.save
    local save, load = sm.Save, sm.Load
    local pack, unpack = sm.SaveJSON, sm.LoadJSON
    local remove = sm.Delete
    sm.SaveJSON = function(manager, name)
        local raw, ok, err = pack(manager, name)
        if not ok then return raw, ok, err end
        local data = Http:JSONDecode(raw)
        data.dueling = { version = 4 }
        if UI.float then data.dueling.float = self:pos(UI.float.Button.Position) end
        if UI.hud and UI.hud.Label then data.dueling.hud = self:pos(UI.hud.Label.Position) end
        return Http:JSONEncode(data), true
    end
    sm.LoadJSON = function(manager, raw)
        local good, data = pcall(Http.JSONDecode, Http, raw)
        if not good or type(data) ~= "table" or type(data.objects) ~= "table" then
            return false, "Config data could not be read"
        end
        UI.loadId = (UI.loadId or 0) + 1
        local token = UI.loadId
        UI.loading = true
        self:halt()
        local ok, err = unpack(manager, raw)
        if not ok then UI.loading = false return ok, err end
        task.defer(function()
            if not S.alive or token ~= UI.loadId then return end
            local extra = data.dueling
            if type(extra) == "table" then
                local float = self:fromPos(extra.float)
                local hud = self:fromPos(extra.hud)
                if float and UI.float then UI.float.Button.Position = float end
                if hud and UI.hud and UI.hud.Label then UI.hud.Label.Position = hud end
            end
            local key = UI.lib.Options.FightKey
            key.Toggled = self:flag("AutoAttack", false)
            key:Update()
            UI.loading = false
            UI.seen = self:prefState()
            UI.saved, UI.dirtyAt = UI.seen, nil
            self:hud()
        end)
        return true
    end
    sm.Save = function(manager, name)
        if UI.loading then return false, "Wait for the current config to finish loading" end
        local ok, err = save(manager, name)
        if ok then
            self:cfgName(name)
            UI.seen = self:prefState()
            UI.saved, UI.dirtyAt = UI.seen, nil
        end
        return ok, err
    end
    sm.Load = function(manager, name)
        local ok, err = load(manager, name)
        if ok then self:cfgName(name) end
        return ok, err
    end
    sm.Delete = function(manager, name)
        local ok, err = remove(manager, name)
        if ok and UI.cfgName == name then
            UI.cfgName = nil
            if delfile then
                pcall(delfile, "DuelingGrounds/Combat/active.txt")
                pcall(delfile, "DuelingGrounds/Combat/settings/active.txt")
            end
            if UI.cfgStatus then UI.cfgStatus:SetText("Config deleted") end
        end
        return ok, err
    end
end

function App:loadPrefs()
    if not UI.save then return end
    local name, good = UI.save:GetAutoloadConfig()
    if not good then
        local ok, raw = pcall(readfile, "DuelingGrounds/Combat/active.txt")
        if not ok then ok, raw = pcall(readfile, "DuelingGrounds/Combat/settings/active.txt") end
        name = ok and raw:match("^%s*(.-)%s*$") or nil
    end
    if type(name) == "string" and name ~= "" then
        local ok, err = UI.save:Load(name)
        if not ok then self:note("Could not load config: " .. tostring(err)) end
    end
    if not UI.loading then
        UI.seen = self:prefState()
        UI.saved = UI.seen
    end
end

function App:savePrefs(manual)
    if not UI.save or UI.loading then
        if manual then self:note(UI.loading and "Settings are still loading." or "Config saving is unavailable.") end
        return false
    end
    local fresh = not UI.cfgName
    local name = UI.cfgName or "Default"
    if not manual and not fresh and self:prefState() == UI.saved then return true end
    local good, ok, err = pcall(UI.save.Save, UI.save, name)
    if not good or not ok then
        local why = good and err or ok
        if manual or os.clock() - (UI.saveErr or 0) > 8 then
            UI.saveErr = os.clock()
            self:note("Settings could not save: " .. tostring(why))
        end
        return false
    end
    if fresh then
        local _, auto = UI.save:GetAutoloadConfig()
        if not auto then UI.save:SaveAutoloadConfig(name) end
        local list = UI.lib.Options.SaveManager_ConfigList
        if list then list:SetValues(UI.save:RefreshConfigList()) list:SetValue(name) end
    end
    if UI.cfgStatus then UI.cfgStatus:SetText("Saved: " .. name) end
    if manual then self:note("Saved config " .. name .. ".") end
    return true
end

function App:watchPrefs(now)
    if not UI.save or UI.loading or not S.ready then return end
    local state = self:prefState()
    if state ~= UI.seen then
        UI.seen, UI.dirtyAt = state, now
        if UI.cfgStatus then UI.cfgStatus:SetText("Unsaved changes" .. (UI.cfgName and ": " .. UI.cfgName or "")) end
    end
    if self:flag("AutoSave", true) and UI.dirtyAt and now - UI.dirtyAt >= 0.6 and state ~= UI.saved then
        self:savePrefs(false)
    end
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
    if UI.loading then return "Loading settings" end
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
    local data = { byId = {}, byName = {}, light = nil, heavy = nil, air = nil }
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
                if def.air then data.air = def end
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
    self:noticeOpen(rec, run, os.clock())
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
        rec.openEnd = 0
    end
    local run = { track = track, def = def, index = 1, cons = {}, born = now, due = 0 }
    rec.runs[track] = run
    self:link(track.Stopped, function()
        if rec.runs[track] == run then self:endRun(rec, track) end
    end, run.cons)
    if def and not self:paused() and self:valid(rec, self:flag("ThreatDist", 18)) then
        local hit = def.hits[1]
        local speed = math.abs(track.Speed)
        local left = hit and speed > 0.01 and (hit.markerTime - track.TimePosition) / speed
        if left and self:threatens(rec, hit.impactInfo, left, def.air) then
            self:pressure(rec, now, run, left)
            if left <= self:defLead(def.heavy, def.ult) and left >= -0.12 then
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
    if S.punishFoe == rec then S.punishFoe = nil end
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
    S.nextAtk, S.lastDodge, S.lastGuard, S.lastJump = 0, 0, 0, 0
    S.combo, S.chainAt, S.chainFoe, S.jump = 0, 0, nil, nil
    S.lastRush, S.winAt, S.winAction, S.tradeAction = 0, nil, nil, nil
    S.pressEnd, S.evadeEnd, S.pressFoe = 0, 0, nil
    if not h then return end
    if h.Parried then
        self:link(h.Parried, function(...)
            S.stats.parries += 1
            S.winAt = os.clock()
            self:releaseGuard()
            S.pressEnd = 0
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
                S.counter = { rec = rec, at = now + self:counterGap(now), untilAt = now + 0.7, epoch = S.epoch }
            end
        end, S.own)
    end
    local am = h.ActionManager
    if am then
        self:link(am.ActionStarted, function(action)
            self:started(action)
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
    S.combo, S.chainFoe = 0, nil
    S.target = rec
    S.counter = nil
    self:lock(rec)
end

function App:input(kind)
    local names = { Light = "LightAttackAction", Heavy = "HeavyAttackAction", Guard = "GuardAction",
        Dodge = "DodgeAction", Jump = "JumpAction", Ultimate = "UltimateAbility", Lock = "LockToTarget" }
    local ctrls = RS:FindFirstChild("Controllers")
    local ctrl = ctrls and ctrls:FindFirstChild("PlayerInputController")
    local actions = ctrl and ctrl:FindFirstChild("InputActions")
    local ctx = actions and actions:FindFirstChild("CharacterGameplayContext")
    local eq = ctx and ctx:FindFirstChild("EquippedWeaponContext")
    local parent = (kind == "Dodge" or kind == "Jump") and ctx or eq
    if kind == "Lock" then parent = actions and actions:FindFirstChild("CameraGameplayContext") end
    if kind == "Ultimate" then parent = eq and eq:FindFirstChild("UltimateAvailableContext") end
    return parent and parent:FindFirstChild(names[kind])
end

function App:key(kind)
    local defaults = { Light = Enum.KeyCode.MouseLeftButton, Heavy = Enum.KeyCode.MouseRightButton,
        Guard = Enum.KeyCode.F, Dodge = Enum.KeyCode.Q, Jump = Enum.KeyCode.Space, Ultimate = Enum.KeyCode.R }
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
    if C.native and h and S.queued then
        if S.queuedInput and h._desiredQueuedAction == S.queued then
            h._desiredQueuedAction, h._desiredQueuedActionDuration = nil, nil
        end
        local am = h.ActionManager
        if am and S.queueData and am._queuedActionProperties == S.queueData then
            self:call(am._clearQueuedAction, am)
        end
    elseif not C.native then
        for _, kind in { "Light", "Heavy", "Ultimate", "Jump" } do self:release(kind) end
    end
    S.queued, S.queueData, S.queuedInput, S.jump = nil, nil, nil, nil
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

function App:activate(am, action, guard)
    if not action or action.Started or not am._startAction then return end
    self:call(function()
        if not guard and am.BlockAction and not action.ParallelBlockAllowed then
            am:_replaceActionWith(am.BlockAction, action)
            am.BlockAction = nil
        end
        am:_startAction(action)
        local signal = guard and am.BlockActionStarted or am.ActionStarted
        signal:Fire(action)
    end)
end

function App:parry(now, remaining)
    if not self:flag("AutoParry", true) then return false end
    local h = S.h
    if not h or not h.EquippedWeapon then return false end
    if C.native then
        local am = h.ActionManager
        if not am or am.BlockAction or not h._blockInputQueue then return false end
        if not self:call(am.CanStartBlock, am) then return false end
        self:cancel()
        local item = { state = true }
        table.insert(h._blockInputQueue, item)
        S.guardHeld = item
        if am._checkForBlockActionChanges then self:call(am._checkForBlockActionChanges, am) end
        self:activate(am, am.BlockAction, true)
    else
        if now - S.lastGuard < 0.24 then return false end
        if not self:send(self:key("Guard"), true) then return false end
        S.guardHeld = true
    end
    S.lastGuard = now
    S.blockEnd = now + math.max(self:flag("BlockHold", 0.19), (remaining or 0) + 0.05)
    S.busyEnd = math.max(S.busyEnd, now + math.max(0.08, (remaining or 0) + 0.025))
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

function App:dodge(rec, now, push)
    if (not push and not self:flag("AutoDodge", true)) or now - S.lastDodge < 0.30 then return false end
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
    if push then
        dir = (-away + Vector3.new(-away.Z, 0, away.X) * S.side * 0.15).Unit
    elseif mode == "Side" then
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
        if ok then self:activate(am, action, false) end
    else
        self:move(dir)
        ok = self:tap("Dodge")
    end
    if ok then
        S.lastDodge = now
        S.evadeEnd = now + 0.30
        if not push then
            S.pressEnd = math.max(S.pressEnd, now + 0.20)
            S.pressFoe = rec or S.pressFoe
        end
        S.forceDir, S.forceEnd = dir, now + self:flag("DodgeHold", 0.16)
        S.busyEnd = math.max(S.busyEnd, now + 0.24)
        S.stats.dodges += 1
    end
    return ok
end

function App:parryStun(action)
    if not action or action == S.winAction or action.ActionType ~= "Stagger" then return false end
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

function App:lead(kind)
    local dodge = kind == "Dodge" and self:flag("Perfect", true)
    local lead = self:flag(dodge and "DodgeLead" or "Lead", dodge and 65 or 85) / 1000
    if self:flag("PingLead", true) then lead += math.clamp(S.ping * 0.5, 0, 0.08) end
    lead += math.clamp(S.frame, 1 / 240, 0.05)
    return math.clamp(lead, 0.025, 0.26)
end

function App:wantsDodge(heavy, ult)
    local mode = self:flag("DefMode", "Hybrid")
    local am = S.h and S.h.ActionManager
    local model = S.h and S.h.OriginalModel
    local val = model and model:GetAttribute("Posture")
    local max = model and model:GetAttribute("MaxPosture")
    return mode == "Dodge" or not self:flag("AutoParry", true)
        or (ult and self:flag("DodgeUlt", true)) or S.recover > 0
        or (mode == "Hybrid" and heavy and self:flag("DodgeHeavy", true))
        or (am and (am._blockStrength or 1) < 0.25)
        or (type(val) == "number" and type(max) == "number" and max > 0 and val < max * 0.35)
end

function App:defLead(heavy, ult)
    if self:wantsDodge(heavy, ult) and self:flag("AutoDodge", true) then
        return self:lead("Dodge")
    end
    return self:lead("Guard")
end

function App:pressure(rec, now, run, remaining)
    if run.noted then return end
    run.noted = true
    if (rec.burst or 0) >= 2 or (run.def and run.def.air) then
        if now >= S.pressEnd or not S.pressFoe or self:dist(rec) <= self:dist(S.pressFoe) then
            S.pressFoe = rec
        end
        S.pressEnd = math.max(S.pressEnd, now + math.clamp((remaining or 0) + 0.10, 0.12, 0.42))
    end
end

function App:covered(now, remaining, guard)
    local h = S.h
    local am = h and h.ActionManager
    if not h or not am then return false end
    local action = am.CurrentAction
    local left = math.max(remaining or 0, 0)
    if h.IsDodging and action then
        if action.ActionType == "Dodge" then
            if (action.ActionTime or 0) + left + S.frame < 0.30 then return true end
        elseif action.ActionType == "Jump" and not action.PerformedJump and left <= S.frame then
            return true
        end
    end
    local block = am.BlockAction
    if guard and self:flag("AutoParry", true) and h.IsParrying and block
        and not block._isReleasing then
        local time = block.ActionTime or now - S.lastGuard
        if time + left + S.frame < (block._parryDuration or 0.20) then
            if S.guardHeld then S.blockEnd = math.max(S.blockEnd, now + left + 0.04) end
            return true
        end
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
    if not self:flag("AutoDodge", true) and not self:flag("AutoParry", true) then return false end
    if self:trade(rec, heavy, ult, remaining) then return true end
    self:cancel()
    if self:covered(now, remaining, false) then return true end
    local dodge = self:wantsDodge(heavy, ult)
    local acted
    if dodge then acted = self:dodge(rec, now)
    else acted = self:covered(now, remaining, true) or self:parry(now, remaining) end
    if not acted then
        if dodge then acted = self:covered(now, remaining, true) or self:parry(now, remaining)
        else acted = self:dodge(rec, now) end
    end
    if not acted then
        local h = S.h
        local block = h and h.ActionManager and h.ActionManager.BlockAction
        if block and h.IsBlocking and not block._isReleasing then
            if S.guardHeld then S.blockEnd = math.max(S.blockEnd, now + math.max(remaining or 0, 0) + 0.06) end
            acted = true
        end
    end
    if acted then S.busyEnd = math.max(S.busyEnd, now + math.max(remaining or 0, 0) + 0.04) end
    return acted == true
end

function App:threats(now)
    local chosen, chosenRun, soon, heavy, ult
    local nearest = math.huge
    for _, rec in S.foes do
        if self:valid(rec, self:flag("ThreatDist", 18))
            and (self:flag("Multi", true) or rec == S.target) then
            self:guard(rec)
            for track, run in rec.runs do
                self:noticeOpen(rec, run, now)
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
                                if now >= run.due and left <= self:defLead(def and def.heavy, def and def.ult)
                                    and (not soon or left < soon) then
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
    if kind == "JumpAttack" then return data.air end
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
    local h = S.h
    local am = h and h.ActionManager
    if not am then return not C.native end
    if am.CurrentMiniStun or am.IsSwappingWeapon or am._queuedActionType then return false end
    if h._desiredQueuedAction and not S.queuedInput then return false end
    local action, block = am.CurrentAction, am.BlockAction
    if am.ExpectingServerOwnership and not action then return false end
    if action then
        if action.ActionType == "Stagger" and not (action == S.winAction and self:aggressive("Quick")
            and (action.CanQueueActions or action.CanQueueBasicAttacks or action.CanCancel)) then return false end
        if action.ActionType == "BasicAttack" and not self:flag("Combos", true) and not action.CanCancel then return false end
        if not action.CanCancel and not action.CanChainBasicAttack
            and not action.CanQueueBasicAttacks and not action.CanQueueActions then return false end
    end
    return not block or block.CanCancel == true
end

function App:queue(kind, rec, now)
    if not self:canAttack() then return false end
    self:releaseGuard()
    local ok
    if C.native then
        local h, am = S.h, S.h.ActionManager
        if am.TryQueueBasicAttack then
            ok = self:call(am.TryQueueBasicAttack, am, kind) == true
            if ok then
                S.queueData = am._queuedActionProperties
                S.queuedInput = false
            end
        else
            local action = kind == "Ultimate" and "Ultimate" or kind .. "Attack"
            h._desiredQueuedAction, h._desiredQueuedActionDuration = action, 0.15
            S.queuedInput, ok = true, true
        end
        if ok then S.queued = kind == "Ultimate" and "Ultimate" or kind .. "Attack" end
    else
        ok = self:tap(kind)
    end
    if not ok then return false end
    S.lastAtk, S.lastFoe = now, rec
    if self:punish(rec, now) and (S.punishFoe ~= rec or S.punishAt ~= rec.openBorn) then
        S.punishFoe, S.punishAt = rec, rec.openBorn
        S.stats.punishes += 1
    end
    S.nextAtk = now + self:attackGap()
    if not C.native then
        local def = self:attackDef(kind)
        local info = def and def.info
        local marks = info and info.timeMarkers
        local duration = marks and (marks.canCancel or marks.complete)
        if duration then S.nextAtk = now + math.max(self:attackGap(), duration / (info.attackSpeedMultiplier or 1)) end
        S.stats.attacks += 1
        S.combo += 1
    end
    return true
end

function App:started(action)
    if not action then return end
    local props = action.Properties
    if action ~= S.winAction then S.winAction = nil end
    if action ~= S.tradeAction then S.tradeAction = nil end
    if props and S.queueData and props.uniqueId == S.queueData.uniqueId then
        S.queued, S.queueData, S.queuedInput = nil, nil, nil
    end
    if action.ActionType == "Stagger" and props and S.winAt and os.clock() - S.winAt < 0.15
        and tostring(props.staggerType):lower() == "parry" then S.winAction = action end
    if action.ActionType == "BasicAttack" then
        local now = os.clock()
        local rec = S.lastFoe
        if not rec or now - S.lastAtk > 1.5 then return end
        local chain = S.chainFoe == rec and now - S.chainAt < 1.6
        S.combo = chain and S.combo + 1 or 1
        S.chainAt, S.chainFoe = now, rec
        S.stats.attacks += 1
        if chain then S.stats.chains += 1 end
        local name = props and tostring(props.attackName):lower() or ""
        if name:find("jump", 1, true) then S.stats.jumps += 1 end
    end
end

function App:reach(kind)
    local limit = self:flag("AtkRange", 10)
    local def = self:attackDef(kind)
    local hit = def and def.hits[1]
    local info = hit and hit.impactInfo
    if info and typeof(info.hitboxSize) == "Vector3" and typeof(info.hitboxCFrame) == "CFrame" then
        return math.min(limit, math.max(3, -info.hitboxCFrame.Z + info.hitboxSize.Z * 0.5 + 1.6))
    end
    return math.min(limit, def and def.air and 9 or limit)
end

function App:wantJump(rec, now, soon)
    if not C.native or not self:flag("JumpAtk", true) or now - S.lastJump < self:flag("JumpGap", 2.4) then return false end
    local h = S.h
    local am = h and h.ActionManager
    if not am or not am.TryQueueJump or (am._jumpStamina or 0) < 0.9 or (am._dodgeStamina or 0) < 0.85 then return false end
    if soon < 0.70 + S.ping or self:dist(rec) > self:reach("JumpAttack") then return false end
    local data = self:weapon(h)
    return data ~= nil and data.air ~= nil
end

function App:jump(rec, now, soon)
    if not self:wantJump(rec, now, soon) then return false end
    local am = S.h.ActionManager
    if not self:call(am.CanQueueJump, am) then return false end
    local dir = self:route(-self:away(rec), rec, false)
    if not self:call(am.TryQueueJump, am, dir) then return false end
    S.queued, S.queueData, S.queuedInput = "Jump", am._queuedActionProperties, false
    S.jump = { rec = rec, epoch = S.epoch, untilAt = now + 1.5 }
    S.lastJump, S.nextAtk = now, now + S.frame
    return true
end

function App:airborne(now, soon)
    local jump = S.jump
    if not jump then return false end
    local rec = jump.rec
    if jump.epoch ~= S.epoch or now > jump.untilAt or not self:flag("JumpAtk", true)
        or not self:valid(rec, self:flag("AtkRange", 10) + 4) then self:cancel() return false end
    local am = S.h.ActionManager
    local action = am and am.CurrentAction
    if action and action.ActionType == "Jump" and action.CanQueueBasicAttacks then
        if self:danger(rec, now) or soon < self:defLead(false, false) then return true end
        if self:queue("Light", rec, now) then S.jump = nil end
    end
    return S.jump ~= nil
end

function App:offense(now, soon)
    if not self:flag("AutoAttack", false) then return end
    local rec = S.target
    if not self:valid(rec, self:flag("PickRange", 90)) or not self:sight(rec, now) then return end
    if S.recover > 0 or S.pending or now < S.nextAtk or self:danger(rec, now) then return end
    if not self:valid(rec, self:flag("AtkRange", 10) + 2) then self:rush(rec, now, soon) return end
    if S.jump and self:airborne(now, soon) then return end
    if now < S.busyEnd or not self:canAttack() or not S.h.EquippedWeapon then return end
    local am = S.h.ActionManager
    local action = am and am.CurrentAction
    if action and action.ActionType == "Dodge" and not action.CanChainBasicAttack then return end
    if not C.native and now < S.evadeEnd then return end
    if soon < self:lead() + 0.045 then return end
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
    local counter = S.counter
    if counter and (counter.epoch ~= S.epoch or now > counter.untilAt or counter.rec ~= rec) then
        S.counter, counter = nil, nil
    end
    if counter and now < counter.at then return end
    local kind = counter and self:flag("CounterAtk", "Smart") or self:flag("AttackMode", "Smart")
    if not counter and self:flag("AutoUlt", true) and (S.h.OriginalModel:GetAttribute("UltimateEnergy") or 0) >= 100
        and not rec.guarding and soon > math.max(0.9, self:commitTime("Ultimate"))
        and now - (S.lastUlt or 0) > 1.5 then
        if self:queue("Ultimate", rec, now) then S.lastUlt = now end
        return
    end
    if not action and now - S.chainAt > 1.6 then S.combo = 0 end
    if kind == "Mixed" then kind = S.combo % 3 == 2 and "Heavy" or "Light" end
    if kind == "Smart" then
        local val, max = rec.model:GetAttribute("Posture"), rec.model:GetAttribute("MaxPosture")
        local low = type(val) == "number" and type(max) == "number" and max > 0 and val < max * 0.35
        kind = (rec.guarding or (low and S.combo >= 1)) and "Heavy" or "Light"
    end
    local finish = not counter and self:finish(rec, now)
    if finish == "Light" or finish == "Heavy" then kind = finish end
    if self:dist(rec) > self:reach(kind) then self:rush(rec, now, soon) return end
    if soon < self:attackBudget(kind, rec, now) then return end
    local jump = self:aggressive() and finish == "Jump"
        or (not self:aggressive() and (rec.guarding or S.combo >= 2 or self:dist(rec) >= 7))
    if not counter and jump and self:wantJump(rec, now, soon) then
        if not action or action.CanCancel then
            if self:jump(rec, now, soon) then return end
        elseif action.ActionType == "BasicAttack" then
            return
        end
    end
    if self:queue(kind, rec, now) and counter then S.counter = nil end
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
    local retreat = S.pending or (now < S.pressEnd and S.soon < 0.24)
    if self:aggressive("Close") and not S.pending and self:covered(now, S.soon, false) then retreat = false end
    local counter = S.counter
    if counter and counter.rec == S.target and now <= counter.untilAt then retreat = false end
    local rec = S.recover > 0 and S.recoverFoe or (retreat and S.pressFoe) or S.target
    if not self:valid(rec, self:flag("PickRange", 90)) then self:move(Vector3.zero) return end
    local root, other = S.h.Root, rec.h.Root
    local delta = self:flat(other.Position - root.Position)
    if delta.Magnitude < 0.01 then self:move(Vector3.zero) return end
    local dist, toward = delta.Magnitude, delta.Unit
    local space = math.min(self:flag("Spacing", 7), self:reach("Light") - 1)
    if self:aggressive("Close") then space = math.min(space, self:flag("CloseDist", 4.5))
    elseif S.combo > 0 and not retreat then space = math.max(3, space - 1) end
    if self:punish(rec, now) and not retreat then space = math.min(space, 4) end
    if S.recover > 0 then space = self:flag("Retreat", 13) end
    if retreat then space = math.max(space, self:flag("Retreat", 13)) end
    if self:danger(rec, now) then space = math.max(space, self:flag("AtkRange", 10) + 2) end
    if self:rush(rec, now, S.soon) then return end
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
    S.target, S.counter, S.jump, S.chainFoe = nil, nil, nil, nil
    S.combo, S.soon = 0, math.huge
    S.winAction, S.tradeAction, S.punishFoe = nil, nil, nil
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
    local text = (self:aggressive() and "Aggressive | " or "") .. S.mode .. (rec and (" | " .. name .. " | " .. math.floor(self:dist(rec)) .. " studs") or "")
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
        UI.counts:SetText(string.format("Attacks: %d\nCombo follow-ups: %d\nJump attacks: %d\nSuccessful parries: %d\nDodges: %d",
            S.stats.attacks, S.stats.chains, S.stats.jumps, S.stats.parries, S.stats.dodges)
            .. string.format("\nDash-ins: %d | Punishes: %d\nLight-hit trades: %d", S.stats.rushes, S.stats.punishes, S.stats.trades))
    end
end

function App:step(dt)
    local now = os.clock()
    S.frame = S.frame * 0.85 + math.clamp(dt, 1 / 500, 0.1) * 0.15
    if now - S.lastSet >= 0.25 then
        S.lastSet = now
        self:watchPrefs(now)
        self:syncSkins()
    end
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
            S.soon = soon
            if not recovering then self:offense(now, soon) end
        end
        if self:flag("AutoAttack", false) and self:flag("AutoEquip", true) and not S.h.EquippedWeapon
            and now - S.lastEquip >= 0.9 then
            local equip = Req:FindFirstChild("SetEquippedWeapon")
            if equip then equip:FireServer(true) end
            S.lastEquip = now
        end
        if now - S.lastNav >= 0.04 then S.lastNav = now self:navigate(now) end
        if recovering then S.mode = "Recovering"
        elseif now < S.busyEnd then S.mode = "Defending"
        elseif now < S.evadeEnd then S.mode = "Dodge recovery"
        elseif S.jump then S.mode = "Jump attack"
        elseif S.combo >= 2 and now - S.chainAt < 1.6 then S.mode = "Combo " .. S.combo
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
    if UI.save and not UI.loading and self:flag("AutoSave", true) then pcall(self.savePrefs, self, false) end
    S.alive, S.ready = false, false
    pcall(self.stopMusic, self)
    pcall(self.stopSkins, self)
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
