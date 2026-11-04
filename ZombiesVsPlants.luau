local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

if game.PlaceId ~= 101836755911726 then
    warn("[Zombies vs. Plants] This script is for Zombies vs. Plants.")
    return
end

local player = Players.LocalPlayer
local pvz = game:GetService("ReplicatedFirst"):WaitForChild("PvZ", 15)
if not pvz then return end

local getId = getthreadidentity or getidentity
local setId = setthreadidentity or setidentity
local oldId

if type(getId) == "function" and type(setId) == "function" then
    local okId, id = pcall(getId)
    if okId then
        oldId = id
        if id ~= 2 then pcall(setId, 2) end
    end
end

local ok, app = pcall(require, pvz.Engine.App)
local ok2, lawn = pcall(require, pvz.Game.Lawn)
local ok4, enums = pcall(require, pvz.Game.ConstEnums)
local ok3, seed, bmod, plant = pcall(function()
    return lawn.SeedPacket, lawn.Board, lawn.Plant
end)

if oldId ~= nil and oldId ~= 2 then
    pcall(setId, oldId)
end

if not (ok and ok2 and ok4 and ok3 and app and lawn and enums and seed and bmod and plant) then
    warn("[Zombies vs. Plants] Failed to load game modules: " .. tostring(
        not ok and app or not ok2 and lawn or not ok4 and enums or not ok3 and seed
    ))
    return
end

local pg = player:WaitForChild("PlayerGui")
local prev = pg:FindFirstChild("ZVPControlPanel")
if prev then
    local stop = prev:FindFirstChild("Stop")
    if stop and stop:IsA("BindableEvent") then
        stop:Fire()
    else
        prev:Destroy()
    end
end

local opts = {
    sun = 9990,
    autoSun = true,
    cooldown = 0,
    customCd = true,
    speed = 1,
    coins = 99999,
    autoCoins = true,
    unlockAll = true,
    stack = false,
    direct = false,
    terrain = false
}

local conns = {}
local alive = true
local lastX, lastY = 400, 300
local oldPlant = lawn.SeedPacket.WasPlanted
local oldSet = lawn.SeedPacket.SetPacketType
local oldStep = app.Step
local oldCan = lawn.Board.CanPlantAt
local oldReq = lawn.Board.PlantingRequirementsMet
local oldMouse = lawn.Board.MouseDownWithPlant
local oldDie = lawn.Plant.Die
local speedCarry = 0
local noSeed = enums.SeedType.SEED_NONE
local done = setmetatable({}, {__mode = "k"})

local function connect(sig, fn)
    local conn = sig:Connect(fn)
    table.insert(conns, conn)
    return conn
end

local function board()
    local a = app.Instance
    return a and a.mBoard, a
end

local function patchSeed(p)
    if not alive or not opts.customCd or not p or p.mPacketType == noSeed then return end
    local b, a = p.mBoard, p.mApp
    if not b or not a or a:IsSlotMachineLevel() or b:HasConveyorBeltSeedBank() then return end
    local ticks = math.floor(opts.cooldown * 100 + 0.5)
    if ticks == 0 then
        p.mRefreshTime = 0
        p.mRefreshCounter = 0
        p.mRefreshing = false
        p.mActive = true
    elseif p.mRefreshing then
        if p.mRefreshTime ~= ticks then
            local ratio = p.mRefreshTime > 0 and p.mRefreshCounter / p.mRefreshTime or 0
            p.mRefreshTime = ticks
            p.mRefreshCounter = math.clamp(math.floor(ratio * ticks), 0, ticks - 1)
        end
        p.mActive = false
    end
end

local function patchBank(b)
    local bank = b and b.mSeedBank
    if not bank then return end
    for i = 0, (bank.mNumPackets or 0) - 1 do
        patchSeed(bank.mSeedPackets[i])
    end
end

local function setSun()
    local b = board()
    if b then b.mSunMoney = opts.sun end
end

local function applyCd()
    local b = board()
    if b then patchBank(b) end
end

local function saveProfile(p)
    if not p then return false end
    local okSave, err = pcall(function() p:SaveDetails() end)
    if not okSave then warn("[Zombies vs. Plants] Profile save failed: " .. tostring(err)) end
    return okSave
end

local function fillCoins()
    local a = app.Instance
    local p = a and a.mPlayerInfo
    if not p then return false end
    p.mCoins = opts.coins
    return true
end

local function unlockProfile(p)
    if not p then return false end
    p.mFinishedAdventure = math.max(p.mFinishedAdventure or 0, 2)
    p.mLevel = math.max(p.mLevel or 1, 50)
    p.mHasUnlockedMinigames = 1
    p.mHasUnlockedPuzzleMode = 1
    p.mHasUnlockedSurvivalMode = 1
    p.mHasSeenUpsell = 1
    p.mHasSeenStinky = 1
    p.mHasWokenStinky = 1
    p.mNeedsMagicTacoReward = 0
    for i = 0, 99 do
        p.mChallengeRecords[i] = math.max(p.mChallengeRecords[i] or 0, 100)
    end
    for i = 0, 19 do
        p.mEarnedAchievements[i] = true
        p.mShownAchievements[i] = true
        p.mMiniGamesCompleted[i] = true
    end
    local buy = p.mPurchases
    for i = 0, 8 do buy[i] = 1 end
    buy[9] = 2
    for _, i in {13, 16, 17, 18, 19, 22, 23, 25, 27, 29} do
        buy[i] = 1
    end
    buy[14] = 1016
    buy[15] = 1016
    buy[20] = 2
    buy[21] = 4
    buy[24] = 3
    buy[26] = 1010
    buy[28] = 1011
    done[p] = true
    if opts.autoCoins then p.mCoins = opts.coins end
    local a = app.Instance
    if a and a.mSeedChooserScreen then
        pcall(function() a.mSeedChooserScreen:UpdateAfterPurchase() end)
    end
    if a and a.mGameSelector then
        pcall(function() a.mGameSelector:SyncProfile(false) end)
    end
    return saveProfile(p)
end

local plantHook = function(p, ...)
    local result = table.pack(oldPlant(p, ...))
    patchSeed(p)
    return table.unpack(result, 1, result.n)
end

local setHook = function(p, ...)
    local result = table.pack(oldSet(p, ...))
    patchSeed(p)
    return table.unpack(result, 1, result.n)
end

local stepHook = function(p)
    oldStep(p)
    if not alive or opts.speed <= 1 then
        speedCarry = 0
        return
    end
    speedCarry = math.min(opts.speed, speedCarry + opts.speed - 1)
    local start = os.clock()
    while speedCarry >= 1 and os.clock() - start < 0.004 do
        oldStep(p)
        speedCarry -= 1
    end
end

local pr = enums.PlantingReason
local st = enums.SeedType
local gt = enums.GridSquareType
local stackSkip = {}
for _, name in {"SEED_LILYPAD","SEED_FLOWERPOT","SEED_PUMPKINSHELL","SEED_GRAVEBUSTER","SEED_INSTANT_COFFEE","SEED_TANGLEKELP","SEED_SEASHROOM","SEED_CATTAIL","SEED_COBCANNON"} do
    if st[name] then stackSkip[st[name]] = true end
end
local terrainErr = {}
for _, name in {"PLANTING_ONLY_IN_POOL","PLANTING_NOT_ON_WATER","PLANTING_NEEDS_POT","PLANTING_NEEDS_GROUND","PLANTING_ONLY_ON_GROUND","PLANTING_NOT_ON_CRATER","PLANTING_NOT_ON_GRAVE","PLANTING_NOT_ON_ART"} do
    if pr[name] then terrainErr[pr[name]] = true end
end
local reqHook = function(b, seed, ...)
    if alive and opts.direct and lawn.Plant.IsUpgrade(seed) then return true end
    return oldReq(b, seed, ...)
end
local function safeCob(b, x, y)
    local col = b.mGridSquareType[x + 1]
    local tile = col and col[y]
    if not tile or tile == gt.GRIDSQUARE_NONE or tile == gt.GRIDSQUARE_DIRT then return false end
    local plants = b:GetPlantsOnLawn(x + 1, y, lawn.Board.NewPlantsOnLawn())
    return not plants or not plants.mNormalPlant
end
local canHook = function(b, x, y, seed)
    local reason = oldCan(b, x, y, seed)
    if not alive or reason == pr.PLANTING_OK or not (opts.stack or opts.direct or opts.terrain) then return reason end
    local col = b.mGridSquareType[x]
    local tile = col and col[y]
    if not tile or tile == gt.GRIDSQUARE_NONE or tile == gt.GRIDSQUARE_DIRT then return reason end
    if b.mApp.mGameMode == enums.GameMode.GAMEMODE_CHALLENGE_ZEN_GARDEN or b.mChallenge:CanPlantAt(x, y, seed) ~= pr.PLANTING_OK then return reason end
    if b:GetScaryPotAt(x, y) or b:IsIceAt(x, y) then return reason end
    if not opts.terrain and (b:GetGraveStoneAt(x, y) or b:GetCraterAt(x, y)) then return reason end

    local up = lawn.Plant.IsUpgrade(seed)
    local plants = b:GetPlantsOnLawn(x, y, lawn.Board.NewPlantsOnLawn())
    local normal = plants and plants.mNormalPlant
    local upStack = opts.stack and up and normal and lawn.Plant.IsUpgrade(normal.mSeedType)
    local canStack = opts.stack and normal and not lawn.Plant.IsFlying(seed)
        and (not stackSkip[seed] or upStack and seed ~= st.SEED_COBCANNON)

    if canStack and (reason == pr.PLANTING_NOT_HERE or up and reason == pr.PLANTING_NEEDS_UPGRADE) then
        if seed == st.SEED_CATTAIL and tile ~= gt.GRIDSQUARE_POOL and not opts.terrain then return reason end
        if seed == st.SEED_COBCANNON and not safeCob(b, x, y) then return reason end
        return pr.PLANTING_OK
    end

    if opts.direct and up and reason == pr.PLANTING_NEEDS_UPGRADE and (not normal or opts.stack)
        and not (plants and plants.mFlyingPlant) then
        if seed == st.SEED_CATTAIL and tile ~= gt.GRIDSQUARE_POOL and not opts.terrain then return reason end
        if seed == st.SEED_COBCANNON and not safeCob(b, x, y) then return reason end
        return pr.PLANTING_OK
    end

    if opts.terrain and terrainErr[reason] and (not up or opts.direct or upStack) then
        if normal and not canStack then return reason end
        if plants then
            if plants.mUnderPlant and (seed == st.SEED_LILYPAD or seed == st.SEED_FLOWERPOT) then return reason end
            if plants.mFlyingPlant and lawn.Plant.IsFlying(seed) then return reason end
            if plants.mPumpkinPlant and seed == st.SEED_PUMPKINSHELL then return reason end
        end
        if seed == st.SEED_COBCANNON and not safeCob(b, x, y) then return reason end
        return pr.PLANTING_OK
    end

    return reason
end

local keepPlant
local dieHook = function(p, ...)
    if keepPlant and p == keepPlant then return end
    return oldDie(p, ...)
end

local mouseHook = function(b, px, py, btn, ...)
    if alive and opts.stack and btn >= 0 then
        local seed = b:GetSeedTypeInCursor()
        if seed == st.SEED_CATTAIL then
            local x = b:PlantingPixelToGridX(px, py, seed)
            local y = b:PlantingPixelToGridY(px, py, seed)
            local col = b.mGridSquareType[x]
            if col and col[y] then
                local found = b:GetPlantsOnLawn(x, y, lawn.Board.NewPlantsOnLawn())
                local normal = found and found.mNormalPlant
                if normal and lawn.Plant.IsUpgrade(normal.mSeedType) then
                    keepPlant = normal
                end
            end
        end
    end
    local res = table.pack(pcall(oldMouse, b, px, py, btn, ...))
    keepPlant = nil
    if not res[1] then error(res[2], 0) end
    return table.unpack(res, 2, res.n)
end

lawn.SeedPacket.WasPlanted = plantHook
lawn.SeedPacket.SetPacketType = setHook
app.Step = stepHook
lawn.Board.CanPlantAt = canHook
lawn.Board.PlantingRequirementsMet = reqHook
lawn.Board.MouseDownWithPlant = mouseHook
lawn.Plant.Die = dieHook

local gui = Instance.new("ScreenGui")
gui.Name = "ZVPControlPanel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 1020
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local stop = Instance.new("BindableEvent")
stop.Name = "Stop"
stop.Parent = gui

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in props do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, obj)
end

local panel = create("Frame", {
    Name = "Panel",
    BackgroundColor3 = Color3.fromRGB(25, 29, 37),
    BorderSizePixel = 0,
    Size = UDim2.fromOffset(286, 326),
    Active = true
}, gui)
round(panel, 7)

local stroke = create("UIStroke", {
    Color = Color3.fromRGB(75, 84, 99),
    Thickness = 1,
    Transparency = 0.24
}, panel)

local scale = create("UIScale", {Scale = 1}, panel)
local head = create("Frame", {
    Name = "Header",
    BackgroundColor3 = Color3.fromRGB(35, 40, 50),
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 38),
    Active = true
}, panel)
round(head, 7)

create("TextLabel", {
    Name = "Title",
    BackgroundTransparency = 1,
    Text = "Zombies vs. Plants",
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextColor3 = Color3.fromRGB(242, 246, 251),
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(11, 0),
    Size = UDim2.fromOffset(190, 38)
}, head)

local function button(name, title, x, y, w, h, parent, bg)
    local b = create("TextButton", {
        Name = name,
        Text = title,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(242, 244, 247),
        BackgroundColor3 = bg or Color3.fromRGB(54, 62, 75),
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h)
    }, parent)
    round(b, 5)
    return b
end

local mini = button("Minimize", "–", 222, 5, 25, 28, head)
local close = button("Close", "×", 251, 5, 27, 28, head, Color3.fromRGB(127, 57, 63))

local tabs = create("Frame", {
    Name = "Tabs",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 43),
    Size = UDim2.fromOffset(268, 31)
}, panel)

local mobile = UIS.TouchEnabled
local cheatsTab = button("SettingsTab", "Settings", 0, 0, mobile and 51 or 64, 30, tabs)
local speedTab = button("SpeedTab", "Speed", mobile and 54 or 68, 0, mobile and 50 or 64, 30, tabs)
local unlockTab = button("UnlockTab", "Unlocks", mobile and 107 or 136, 0, mobile and 54 or 64, 30, tabs)
local plantTab = button("PlantTab", "Plants", mobile and 164 or 204, 0, mobile and 50 or 64, 30, tabs)
local touchTab = button("TouchTab", "Touch", 217, 0, 51, 30, tabs)
touchTab.Visible = mobile

local settings = create("Frame", {
    Name = "Settings",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 80),
    Size = UDim2.fromOffset(268, 237)
}, panel)

local plantPage = create("Frame", {
    Name = "PlantControls",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 80),
    Size = UDim2.fromOffset(268, 237),
    Visible = false
}, panel)

local touchPage = create("Frame", {
    Name = "TouchControls",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 80),
    Size = UDim2.fromOffset(268, 237),
    Visible = false
}, panel)

local speedPage = create("Frame", {
    Name = "SpeedControls",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 80),
    Size = UDim2.fromOffset(268, 237),
    Visible = false
}, panel)

local unlockPage = create("Frame", {
    Name = "UnlockControls",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(9, 80),
    Size = UDim2.fromOffset(268, 237),
    Visible = false
}, panel)

local function label(name, title, x, y, w, h, parent, size)
    return create("TextLabel", {
        Name = name,
        BackgroundTransparency = 1,
        Text = title,
        Font = Enum.Font.GothamMedium,
        TextColor3 = Color3.fromRGB(212, 219, 229),
        TextSize = size or 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h)
    }, parent)
end

local function input(name, value, x, y, w, parent)
    local box = create("TextBox", {
        Name = name,
        Text = value,
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextColor3 = Color3.fromRGB(245, 246, 250),
        BackgroundColor3 = Color3.fromRGB(46, 53, 65),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(w, 33),
        Position = UDim2.fromOffset(x, y),
        TextXAlignment = Enum.TextXAlignment.Center
    }, parent)
    round(box, 5)
    return box
end

label("SunLabel", "Sun amount", 2, 1, 250, 21, settings)
local sunBox = input("SunInput", "9990", 2, 26, 188, settings)
local sunSet = button("SetSun", "Set", 197, 26, 69, 33, settings)
local autoBtn = button("AutoSun", "Auto-refill sun: ON", 2, 64, 264, 31, settings)
label("CoolLabel", "Plant cooldown (seconds)", 2, 107, 264, 21, settings)
local coolBox = input("CooldownInput", "0", 2, 133, 188, settings)
local coolSet = button("SetCooldown", "Set", 197, 133, 69, 33, settings)
local coolBtn = button("CustomCooldown", "Custom cooldown: ON", 2, 171, 264, 31, settings)
local status = label("Status", "Ready", 3, 210, 260, 23, settings, 12)
status.TextColor3 = Color3.fromRGB(146, 202, 170)

local stackBtn = button("PlantStacking", "Plant stacking: OFF", 2, 5, 264, 35, plantPage)
local directBtn = button("DirectUpgrades", "Direct upgrades: OFF", 2, 48, 264, 35, plantPage)
local terrainBtn = button("AnyTerrain", "Plant anywhere: OFF", 2, 91, 264, 35, plantPage)
label("PlantInfo", "Stack normal and upgraded plants, or skip", 3, 143, 264, 22, plantPage, 12)
label("PlantInfo2", "upgrade bases. Anywhere includes craters.", 3, 166, 264, 22, plantPage, 12)

local esc = button("Escape", "ESC / Pause", 2, 3, 264, 36, touchPage)
local cancel = button("Cancel", "Right-click / Cancel", 2, 44, 264, 36, touchPage)
local enter = button("Enter", "Enter", 2, 85, 129, 35, touchPage)
local back = button("Backspace", "Backspace", 137, 85, 129, 35, touchPage)
local typeBox = input("KeyboardInput", "", 2, 127, 192, touchPage)
typeBox.PlaceholderText = "Type text here"
local send = button("Send", "Send", 199, 127, 67, 33, touchPage)
label("TouchHint", "Tap to select, drag to move or plant.", 2, 172, 265, 32, touchPage, 12)
label("TouchHint2", "Use Settings to edit sun and cooldown.", 2, 197, 265, 32, touchPage, 12)

label("SpeedLabel", "Game speed multiplier", 2, 3, 264, 23, speedPage)
local speedBox = input("SpeedInput", "1", 2, 29, 188, speedPage)
local speedSet = button("SetSpeed", "Apply", 197, 29, 69, 33, speedPage)
label("SpeedHint", "Enter any multiplier from 1x upward.", 2, 69, 264, 24, speedPage, 12)
local rate1 = button("Speed1", "1x", 2, 100, 60, 34, speedPage)
local rate5 = button("Speed5", "5x", 70, 100, 60, 34, speedPage)
local rate2 = button("Speed2", "2x", 138, 100, 60, 34, speedPage)
local rate10 = button("Speed10", "10x", 206, 100, 60, 34, speedPage)
local speedInfo = label("SpeedInfo", "Current speed: 1x", 2, 146, 264, 28, speedPage)
speedInfo.TextColor3 = Color3.fromRGB(146, 202, 170)
label("SpeedWarn", "Actual speed depends on device performance.", 2, 181, 264, 28, speedPage, 12)

label("CoinsLabel", "Coins (profile balance)", 2, 3, 264, 23, unlockPage)
local coinsBox = input("CoinsInput", "99999", 2, 29, 188, unlockPage)
local coinsSet = button("SetCoins", "Set", 197, 29, 69, 33, unlockPage)
local coinsToggle = button("UnlimitedCoins", "Unlimited coins: ON", 2, 70, 264, 34, unlockPage)
local unlockBtn = button("UnlockEverything", "Unlock everything", 2, 116, 264, 39, unlockPage, Color3.fromRGB(63, 111, 82))
local unlockInfo = label("UnlockStatus", "Adventure, modes, plants and shop items", 2, 165, 264, 28, unlockPage, 12)
unlockInfo.TextColor3 = Color3.fromRGB(146, 202, 170)
label("UnlockHint", "Saves to your active game profile.", 2, 197, 264, 29, unlockPage, 12)

local function feedback(s, err)
    status.Text = s
    status.TextColor3 = err and Color3.fromRGB(255, 151, 151) or Color3.fromRGB(146, 202, 170)
end

local function key(code, ch)
    if not alive then return end
    app.Post(function()
        local a = app.Instance
        local wm = a and a.mWidgetManager
        if wm then
            wm:KeyDown(code)
            if ch then wm:KeyChar(ch) end
            wm:KeyUp(code)
        end
    end)
end

local function setCooldown()
    local val = tonumber(coolBox.Text)
    if not val or val ~= val or val == math.huge or val == -math.huge then
        feedback("Enter a valid cooldown.", true)
        return
    end
    opts.cooldown = math.clamp(math.floor(val * 100 + 0.5) / 100, 0, 600)
    coolBox.Text = tostring(opts.cooldown)
    opts.customCd = true
    coolBtn.Text = "Custom cooldown: ON"
    applyCd()
    feedback(opts.cooldown == 0 and "Instant recharge enabled." or ("Cooldown: " .. opts.cooldown .. "s"))
end

connect(sunSet.Activated, function()
    local val = tonumber(sunBox.Text)
    if not val or val ~= val or val == math.huge or val == -math.huge then
        feedback("Enter a valid sun amount.", true)
        return
    end
    opts.sun = math.clamp(math.floor(val), 0, 999999)
    sunBox.Text = tostring(opts.sun)
    setSun()
    feedback("Sun set to " .. opts.sun)
end)

connect(autoBtn.Activated, function()
    opts.autoSun = not opts.autoSun
    autoBtn.Text = "Auto-refill sun: " .. (opts.autoSun and "ON" or "OFF")
    if opts.autoSun then setSun() end
    feedback(opts.autoSun and "Auto-refill enabled." or "Auto-refill disabled.")
end)

connect(coolSet.Activated, setCooldown)
connect(coolBtn.Activated, function()
    opts.customCd = not opts.customCd
    coolBtn.Text = "Custom cooldown: " .. (opts.customCd and "ON" or "OFF")
    if opts.customCd then applyCd() end
    feedback(opts.customCd and "Custom recharge enabled." or "Normal recharge enabled.")
end)

local function bindPlant(btn, opt, name)
    connect(btn.Activated, function()
        opts[opt] = not opts[opt]
        btn.Text = name .. ": " .. (opts[opt] and "ON" or "OFF")
    end)
end

bindPlant(stackBtn, "stack", "Plant stacking")
bindPlant(directBtn, "direct", "Direct upgrades")
bindPlant(terrainBtn, "terrain", "Plant anywhere")

local function setSpeed(value)
    local n = tonumber(value)
    if not n or n ~= n or n == math.huge or n == -math.huge or n < 1 then
        speedInfo.Text = "Enter a multiplier of 1x or higher."
        speedInfo.TextColor3 = Color3.fromRGB(255, 151, 151)
        return
    end
    opts.speed = n
    speedCarry = 0
    speedBox.Text = tostring(opts.speed)
    speedInfo.Text = "Requested speed: " .. tostring(opts.speed) .. "x"
    speedInfo.TextColor3 = Color3.fromRGB(146, 202, 170)
end

connect(speedSet.Activated, function() setSpeed(speedBox.Text) end)
connect(speedBox.FocusLost, function(enterPressed)
    if enterPressed then setSpeed(speedBox.Text) end
end)
connect(rate1.Activated, function() setSpeed(1) end)
connect(rate5.Activated, function() setSpeed(5) end)
connect(rate2.Activated, function() setSpeed(2) end)
connect(rate10.Activated, function() setSpeed(10) end)

local function setCoins()
    local n = tonumber(coinsBox.Text)
    if not n or n ~= n or n == math.huge or n == -math.huge then
        unlockInfo.Text = "Enter a valid coin amount."
        return
    end
    opts.coins = math.clamp(math.floor(n), 0, 99999)
    coinsBox.Text = tostring(opts.coins)
    if fillCoins() then
        saveProfile(app.Instance.mPlayerInfo)
        unlockInfo.Text = "Coins set to " .. opts.coins
    else
        unlockInfo.Text = "Select a game profile first."
    end
end

connect(coinsSet.Activated, setCoins)
connect(coinsBox.FocusLost, function(submit)
    if submit then setCoins() end
end)
connect(coinsToggle.Activated, function()
    opts.autoCoins = not opts.autoCoins
    coinsToggle.Text = "Unlimited coins: " .. (opts.autoCoins and "ON" or "OFF")
    if opts.autoCoins then fillCoins() end
    unlockInfo.Text = opts.autoCoins and "Coin auto-refill enabled." or "Coin auto-refill disabled."
end)
connect(unlockBtn.Activated, function()
    local a = app.Instance
    local p = a and a.mPlayerInfo
    if not p then
        unlockInfo.Text = "Select a game profile first."
        return
    end
    unlockInfo.Text = unlockProfile(p) and "Everything unlocked and saved." or "Unlocked; profile save failed."
end)

local function openTab(name)
    local isSettings = name == "Settings"
    local isSpeed = name == "Speed"
    local isUnlock = name == "Unlocks"
    local isTouch = name == "Touch" and mobile
    local isPlant = name == "Plants"
    settings.Visible = isSettings
    speedPage.Visible = isSpeed
    unlockPage.Visible = isUnlock
    touchPage.Visible = isTouch
    plantPage.Visible = isPlant
    cheatsTab.BackgroundColor3 = isSettings and Color3.fromRGB(65, 103, 151) or Color3.fromRGB(54, 62, 75)
    speedTab.BackgroundColor3 = isSpeed and Color3.fromRGB(65, 103, 151) or Color3.fromRGB(54, 62, 75)
    unlockTab.BackgroundColor3 = isUnlock and Color3.fromRGB(65, 103, 151) or Color3.fromRGB(54, 62, 75)
    touchTab.BackgroundColor3 = isTouch and Color3.fromRGB(65, 103, 151) or Color3.fromRGB(54, 62, 75)
    plantTab.BackgroundColor3 = isPlant and Color3.fromRGB(65, 103, 151) or Color3.fromRGB(54, 62, 75)
end

connect(cheatsTab.Activated, function() openTab("Settings") end)
connect(speedTab.Activated, function() openTab("Speed") end)
connect(unlockTab.Activated, function() openTab("Unlocks") end)
connect(touchTab.Activated, function() openTab("Touch") end)
connect(plantTab.Activated, function() openTab("Plants") end)
openTab("Settings")

connect(esc.Activated, function() key(27) end)
connect(enter.Activated, function() key(13, 13) end)
connect(back.Activated, function() key(8, 8) end)

local function queue(fn)
    if alive and app.Instance then
        app.Post(function()
            local a = app.Instance
            local wm = a and a.mWidgetManager
            if wm then
                local okCall, err = pcall(fn, wm)
                if not okCall then warn("[Zombies vs. Plants] " .. tostring(err)) end
            end
        end)
    end
end

connect(cancel.Activated, function()
    queue(function(wm)
        wm:MouseMove(lastX, lastY)
        wm:MouseDown(lastX, lastY, -1)
        wm:MouseUp(lastX, lastY, -1)
    end)
end)

local function sendText()
    local textValue = typeBox.Text
    typeBox.Text = ""
    for i = 1, #textValue do
        local c = string.byte(textValue, i)
        if c >= 32 and c <= 126 then
            local code = c >= 97 and c <= 122 and c - 32 or c
            key(code, c)
        end
    end
end

connect(send.Activated, sendText)
connect(typeBox.FocusLost, function(submit)
    if submit then sendText() end
end)

local hidden = false
local function togglePanel()
    hidden = not hidden
    tabs.Visible = not hidden
    settings.Visible = not hidden
    touchPage.Visible = false
    plantPage.Visible = false
    speedPage.Visible = false
    unlockPage.Visible = false
    panel.Size = UDim2.fromOffset(286, hidden and 38 or 326)
    mini.Text = hidden and "+" or "–"
    if not hidden then openTab("Settings") end
end

connect(mini.Activated, togglePanel)
connect(UIS.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightShift then
        togglePanel()
    end
end)

local dragging = false
local dragInput, dragStart, startPos
local function rawPos(input)
    local ins = GuiService:GetGuiInset()
    return Vector2.new(input.Position.X + ins.X, input.Position.Y + ins.Y)
end

local function movePanel(input)
    local delta = rawPos(input) - dragStart
    local vp = gui.AbsoluteSize
    local sc = scale.Scale
    local w = 286 * sc
    local h = (hidden and 38 or 326) * sc
    local x = math.clamp(startPos.X + delta.X, 0, math.max(0, vp.X - w))
    local y = math.clamp(startPos.Y + delta.Y, 0, math.max(0, vp.Y - h))
    panel.Position = UDim2.fromOffset(x, y)
end

connect(head.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
    dragging = true
    dragInput = input
    dragStart = rawPos(input)
    startPos = Vector2.new(panel.Position.X.Offset, panel.Position.Y.Offset)
end)

connect(UIS.InputChanged, function(input)
    if dragging and dragInput then
        if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
            movePanel(input)
        end
    end
end)

connect(UIS.InputEnded, function(input)
    if dragging and input == dragInput then
        dragging = false
        dragInput = nil
    end
end)

local function fit()
    local size = gui.AbsoluteSize
    local sc = math.min(1, (size.X - 16) / 286, (size.Y - 16) / 326)
    scale.Scale = math.max(0.4, sc)
    local w = 286 * scale.Scale
    local h = (hidden and 38 or 326) * scale.Scale
    local pos = panel.Position
    local x = math.clamp(pos.X.Offset, 0, math.max(0, size.X - w))
    local y = math.clamp(pos.Y.Offset, 0, math.max(0, size.Y - h))
    panel.Position = UDim2.fromOffset(x, y)
end

panel.Position = UDim2.fromOffset(math.max(8, gui.AbsoluteSize.X - 294), 55)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
fit()

local elapsed = 0
connect(RunService.Heartbeat, function(dt)
    elapsed += dt
    if elapsed < 0.05 then return end
    elapsed = 0
    local b, a = board()
    local p = a and a.mPlayerInfo
    if p then
        if opts.unlockAll and not done[p] then
            unlockProfile(p)
            unlockInfo.Text = "Everything unlocked on this profile."
        end
        if opts.autoCoins and p.mCoins ~= opts.coins then
            p.mCoins = opts.coins
        end
    end
    if not b then return end
    if opts.autoSun and b.mSunMoney ~= opts.sun then b.mSunMoney = opts.sun end
    if opts.customCd then patchBank(b) end
end)

local function cleanup()
    if not alive then return end
    alive = false
    if lawn.SeedPacket.WasPlanted == plantHook then lawn.SeedPacket.WasPlanted = oldPlant end
    if lawn.SeedPacket.SetPacketType == setHook then lawn.SeedPacket.SetPacketType = oldSet end
    if app.Step == stepHook then app.Step = oldStep end
    if lawn.Board.CanPlantAt == canHook then lawn.Board.CanPlantAt = oldCan end
    if lawn.Board.PlantingRequirementsMet == reqHook then lawn.Board.PlantingRequirementsMet = oldReq end
    if lawn.Board.MouseDownWithPlant == mouseHook then lawn.Board.MouseDownWithPlant = oldMouse end
    if lawn.Plant.Die == dieHook then lawn.Plant.Die = oldDie end
    keepPlant = nil
    for _, conn in conns do conn:Disconnect() end
    table.clear(conns)
    if gui.Parent then gui:Destroy() end
end

connect(stop.Event, cleanup)
connect(close.Activated, cleanup)
if type(scope) == "table" and type(scope.cleanup) == "function" then
    scope:cleanup(cleanup)
end

setSun()
applyCd()
local curr = app.Instance and app.Instance.mPlayerInfo
if curr then
    if opts.unlockAll then
        unlockInfo.Text = unlockProfile(curr) and "Everything unlocked and saved." or "Unlocked; profile save failed."
    end
    if opts.autoCoins then fillCoins() end
end
print("[Zombies vs. Plants] PC/mobile panel loaded. Sun: 9990; cooldown: 0s; speed: 1x; unlocks and coins enabled.")