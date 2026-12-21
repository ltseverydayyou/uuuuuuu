local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

if game.GameId ~= 10771317358 then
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

local okV, vers = pcall(function() return lawn.Versus end)
if not okV then vers = nil end
local okR, vr = pcall(function() return require(pvz.Content.VersusRules) end)
if not okR then vr = nil end
local pg = player:WaitForChild("PlayerGui")
local prev = pg:FindFirstChild("ZVPControlPanel")
if prev then
    local stop = prev:FindFirstChild("Stop")
    if stop and stop:IsA("BindableEvent") then
        stop:Fire()
        local deadline = os.clock() + 2
        while prev.Parent and os.clock() < deadline do task.wait() end
        if prev.Parent then
            warn("[Zombies vs. Plants] Previous panel did not unload.")
            return
        end
    else
        prev:Destroy()
    end
end

local oldSend = vers and vers.SendZombie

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
    terrain = false,
    pattern = "Off",
    awake = false,
    pickupSun = false,
    pickupCoins = false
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
    return not plants or not plants.mNormalPlant or b:IsValidCobCannonSpot(x, y)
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
    local base = up and normal and normal:IsUpgradableTo(seed)
    local layered = seed == st.SEED_LILYPAD or seed == st.SEED_FLOWERPOT
        or seed == st.SEED_PUMPKINSHELL or lawn.Plant.IsFlying(seed)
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

    if opts.terrain and terrainErr[reason] and (not up or opts.direct or upStack or base) then
        if normal and not (canStack or base or layered) then return reason end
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

local mirror = {ctx = nil, buttons = {}, care = {}, oldAdd = lawn.Board.AddPlant, careTime = 0}

function mirror.isPlay(b)
    return b and b.mApp.mGameScene == enums.GameScenes.SCENE_PLAYING
        and not b.mLevelComplete
        and b.mApp.mGameMode ~= enums.GameMode.GAMEMODE_CHALLENGE_ZEN_GARDEN
end

function mirror.allowed(b)
    if not mirror.isPlay(b) then return false end
    local a = b.mApp
    local gm = enums.GameMode
    local mode = a.mGameMode
    return mode ~= gm.GAMEMODE_CHALLENGE_COLUMN
        and mode ~= gm.GAMEMODE_CHALLENGE_BEGHOULED
        and mode ~= gm.GAMEMODE_CHALLENGE_BEGHOULED_TWIST
        and mode ~= gm.GAMEMODE_CHALLENGE_ZOMBIQUARIUM
        and not a:IsWallnutBowlingLevel()
        and not a:IsIZombieLevel()
        and not a:IsArtChallenge()
end

function mirror.valid(b, x, y, seed)
    if type(seed) ~= "number" or seed < 0 or seed >= st.NUM_SEED_TYPES then return false end
    local col = b.mGridSquareType[x]
    local tile = col and col[y]
    if not tile or tile == gt.GRIDSQUARE_NONE or tile == gt.GRIDSQUARE_DIRT then return false end
    if b:CanPlantAt(x, y, seed) ~= pr.PLANTING_OK then return false end
    local found = b:GetPlantsOnLawn(x, y, lawn.Board.NewPlantsOnLawn()) or {}
    local normal = found.mNormalPlant
    if seed == st.SEED_LILYPAD or seed == st.SEED_FLOWERPOT then
        return not found.mUnderPlant, found
    elseif seed == st.SEED_PUMPKINSHELL then
        return true, found
    elseif lawn.Plant.IsFlying(seed) then
        return not found.mFlyingPlant, found
    elseif seed == st.SEED_COBCANNON then
        local nextCol = b.mGridSquareType[x + 1]
        local nextTile = nextCol and nextCol[y]
        if not nextTile or nextTile == gt.GRIDSQUARE_NONE or nextTile == gt.GRIDSQUARE_DIRT then return false end
        for p in b:IteratePlants() do
            if not p.mDead and p.mSeedType == st.SEED_COBCANNON and p.mRow == y
                and math.abs(p.mPlantCol - x) <= 1 then return false end
        end
        local nextFound = b:GetPlantsOnLawn(x + 1, y, lawn.Board.NewPlantsOnLawn()) or {}
        local other = nextFound.mNormalPlant
        if normal and normal:IsUpgradableTo(seed) and other and other.mSeedType == st.SEED_KERNELPULT then
            return true, found, other
        end
        return opts.direct and not normal and not other, found
    elseif seed == st.SEED_CATTAIL then
        return not normal or opts.stack, found
    elseif lawn.Plant.IsUpgrade(seed) then
        return (normal and normal:IsUpgradableTo(seed)) or opts.stack and normal ~= nil or opts.direct and not normal, found
    elseif seed == st.SEED_GRAVEBUSTER or seed == st.SEED_INSTANT_COFFEE then
        return true, found
    end
    return not normal or opts.stack and not stackSkip[seed]
        or normal.mSeedType == seed and (seed == st.SEED_WALLNUT or seed == st.SEED_TALLNUT), found
end

function mirror.place(b, x, y, seed, imit, kind)
    local ok, found, other = mirror.valid(b, x, y, kind)
    if not ok then return end
    local normal = found.mNormalPlant
    local awake, wake = false, 0
    if normal and normal:IsUpgradableTo(kind) then
        if kind == st.SEED_GLOOMSHROOM then
            awake, wake = not normal.mIsAsleep, normal.mWakeUpCounter
        end
        normal:Die()
        normal = nil
    end
    if kind == st.SEED_WALLNUT or kind == st.SEED_TALLNUT then
        if normal and normal.mSeedType == kind and not opts.stack then normal:Die() end
    elseif kind == st.SEED_PUMPKINSHELL then
        if found.mPumpkinPlant then found.mPumpkinPlant:Die() end
    elseif kind == st.SEED_COBCANNON then
        if other then other:Die() end
    elseif kind == st.SEED_CATTAIL then
        if found.mUnderPlant and found.mUnderPlant.mSeedType == st.SEED_LILYPAD then found.mUnderPlant:Die() end
        if normal and not opts.stack then normal:Die() end
    end
    local p = mirror.oldAdd(b, x, y, seed, imit)
    if p and kind == st.SEED_GLOOMSHROOM then
        if awake then p:SetSleeping(false) else p.mWakeUpCounter = wake or 0 end
    end
    return p
end

function mirror.fill(ctx)
    local b, x, y, seed, imit = ctx.b, ctx.x, ctx.y, ctx.seed, ctx.imit
    local kind = seed == st.SEED_IMITATER and imit or seed
    if type(kind) ~= "number" or kind == st.SEED_IMITATER then return end
    local mode = ctx.mode
    for cx = 0, 8 do
        for cy = 0, 5 do
            if (cx ~= x or cy ~= y)
                and (mode == "Lawn" or mode == "Column" and cx == x
                    or mode == "Row" and cy == y or mode == "Cross" and (cx == x or cy == y))
                then
                mirror.place(b, cx, cy, seed, imit, kind)
            end
        end
    end
end

mirror.addHook = function(b, x, y, seed, imit, ...)
    local p = mirror.oldAdd(b, x, y, seed, imit, ...)
    local ctx = mirror.ctx
    if ctx and ctx.b == b and p then
        ctx.n += 1
        if ctx.n == 1 and x == ctx.x and y == ctx.y then
            ctx.seed, ctx.imit = seed, imit
        end
    end
    return p
end

local allies = {
    list = {},
    units = setmetatable({}, {__mode = "k"}),
    hooks = {},
    selected = 0,
    armed = false,
    repeatPlace = false,
    count = 1,
    zt = enums.ZombieType,
    phase = enums.ZombiePhase
}

do
    local names = {
        "Normal", "Flag", "Conehead", "Pole Vaulting", "Buckethead", "Newspaper", "Screen Door",
        "Football", "Dancing", "Backup Dancer", "Ducky Tube", "Snorkel", "Zamboni", "Bobsled",
        "Dolphin Rider", "Jack-in-the-Box", "Balloon", "Digger", "Pogo", "Yeti", "Bungee",
        "Ladder", "Catapult", "Gargantuar", "Imp", "Dr. Zomboss", "Peashooter Head", "Wall-nut Head",
        "Jalapeno Head", "Gatling Head", "Squash Head", "Tall-nut Head", "Red-eye Gargantuar", "Zombatar"
    }
    for i, name in names do allies.list[i - 1] = name end
end

function allies.ready(b)
    return mirror.isPlay(b) and not b.mPaused and b.mBoardFadeOutCounter < 0
        and not b.mApp:IsIZombieLevel() and not b.mApp:IsWallnutBowlingLevel()
        and b.mApp.mGameMode ~= enums.GameMode.GAMEMODE_CHALLENGE_ZOMBIQUARIUM
end

function allies.valid(b, x, y, kind)
    if not allies.ready(b) or kind == allies.zt.ZOMBIE_BOSS then return false end
    local col = b.mGridSquareType[x]
    local tile = col and col[y]
    if not tile or tile == gt.GRIDSQUARE_NONE or tile == gt.GRIDSQUARE_DIRT then return false end
    local water = tile == gt.GRIDSQUARE_POOL
    local aquatic = kind == 10 or kind == 11 or kind == 14
    if aquatic and not water then return false end
    if water and not (aquatic or kind == 16 or lawn.Zombie.ZombieTypeCanGoInPool(kind)) then return false end
    return b:RowCanHaveZombies(y)
end

function allies.report(msg, bad)
    if allies.info then
        allies.info.Text = msg
        allies.info.TextColor3 = bad and Color3.fromRGB(247, 148, 148) or Color3.fromRGB(134, 214, 176)
    end
end

function allies.spawn(b, x, y, kind)
    if not allies.valid(b, x, y, kind) then return nil, "Choose a compatible lawn tile." end
    if b.mZombies.mSize >= b.mZombies.mMaxSize - 5 then return nil, "Zombie limit reached." end
    local z
    local okSpawn, err = pcall(function()
        z = b.mZombies:DataArrayAlloc()
        z:ZombieInitialize(y, kind, false, nil, lawn.Zombie.ZOMBIE_WAVE_DEBUG)
        z:StartMindControlled()
        z.mMindControlled = true
        local special = kind == 8 or kind == 9 or kind >= 12 and kind <= 23 or kind >= 26 and kind <= 32
        local water = b:IsPoolSquare(x, y)
        if water then special = true end
        allies.units[z] = {kind = kind, custom = special, tick = 0, b = b, id = b:ZombieGetID(z)}
        z.mPosX = b:GridToPixelX(x, y) - 25
        z.mPosY = z:GetPosYBasedOnRow(y)
        z.mX, z.mY = math.floor(z.mPosX), math.floor(z.mPosY)
        z.mInPool = water
        if special then
            z.mPhaseCounter = 0
            if kind ~= 16 and kind ~= 20 and kind ~= 13 then
                z.mZombiePhase = allies.phase.PHASE_ZOMBIE_NORMAL
                pcall(z.StartWalkAnim, z, 0)
            elseif kind == 20 then
                z.mZombiePhase = allies.phase.PHASE_BUNGEE_AT_BOTTOM
                z.mAltitude = 0
            end
        end
        z:UpdateReanim()
    end)
    if not okSpawn then
        if z then
            allies.units[z] = nil
            pcall(z.DieNoLoot, z)
        end
        return nil, tostring(err)
    end
    return z
end

function allies.place(b, x, y)
    local kind = allies.selected
    local mode = opts.pattern
    local n, fail, stop = 0, nil, false
    local function place(cx, cy)
        if stop or not allies.valid(b, cx, cy, kind) then return end
        for _ = 1, allies.count do
            if n >= 45 then
                stop = true
                return
            end
            local z, err = allies.spawn(b, cx, cy, kind)
            if not z then
                fail, stop = err, true
                return
            end
            n += 1
        end
    end
    place(x, y)
    if mode ~= "Off" and not stop and n > 0 then
        for cx = 0, 8 do
            for cy = 0, 5 do
                if (cx ~= x or cy ~= y) and (mode == "Lawn"
                    or mode == "Column" and cx == x
                    or mode == "Row" and cy == y
                    or mode == "Cross" and (cx == x or cy == y)) then
                    place(cx, cy)
                    if stop then break end
                end
            end
            if stop then break end
        end
    end
    allies.report(n > 0 and ("Placed " .. n .. " friendly " .. allies.list[kind] .. ".")
        or fail or "Choose a compatible lawn tile.", n == 0)
    if n == 0 then return false end
    if not allies.repeatPlace then allies.armed = false end
    if allies.arm then allies.arm.Text = allies.armed and "Cancel placement" or "Place on lawn" end
    return true
end

function allies.get(z)
    local info = allies.units[z]
    if info and z.mMindControlled and z.mBoard == info.b and info.b:ZombieTryToGet(info.id) == z then
        return info
    end
    allies.units[z] = nil
end

function allies.target(z, range)
    local best, dist
    for other in z.mBoard:IterateZombies() do
        if other ~= z and not other.mMindControlled and not other:IsDeadOrDying() and other.mRow == z.mRow then
            local dx = other.mPosX - z.mPosX
            if dx >= -60 and dx <= range and (not dist or math.abs(dx) < dist) then
                best, dist = other, math.abs(dx)
            end
        end
    end
    return best
end

function allies.update(z, info)
    local kind = info.kind
    if z:IsDeadOrDying() then return end
    if z.mPosX > 850 then z:DieNoLoot(); return end
    if z:IsImmobilizied() then return end
    info.tick += 1
    local ranged = kind == 20 or kind == 22 or kind == 26 or kind == 29
    local heavy = kind == 12 or kind == 23 or kind == 32
    local burst = kind == 15 or kind == 28 or kind == 30
    local range = ranged and 480 or burst and 130 or heavy and 95 or 65
    if info.tick % 12 == 1 then
        info.target = allies.target(z, range)
        info.targetId = info.target and z.mBoard:ZombieGetID(info.target)
    end
    local target = info.target
    if target and (z.mBoard:ZombieTryToGet(info.targetId) ~= target or target.mMindControlled or target:IsDeadOrDying() or target.mRow ~= z.mRow
        or math.abs(target.mPosX - z.mPosX) > range + 30) then
        target, info.target = nil, nil
    end
    if target then
        local delay = ranged and 55 or heavy and 35 or burst and 20 or 12
        if info.tick % delay == 0 then
            if burst then
                for enemy in z.mBoard:IterateZombies() do
                    if not enemy.mMindControlled and not enemy:IsDeadOrDying() and enemy.mRow == z.mRow
                        and math.abs(enemy.mPosX - z.mPosX) <= (kind == 28 and 900 or 145) then
                        enemy:TakeDamage(kind == 30 and 900 or 1800, 9)
                    end
                end
                z:DieNoLoot()
                return
            end
            target:TakeDamage(heavy and 180 or ranged and (kind == 29 and 80 or 60) or 24, 9)
        end
        if not ranged and not heavy and not burst and not z.mIsEating then pcall(z.StartEating, z) end
    else
        if z.mIsEating then pcall(z.StopEating, z) end
        local speed = heavy and 0.35 or kind == 16 and 0.7 or kind == 13 and 0.85 or math.clamp(z.mVelX or 0.3, 0.25, 0.9)
        z.mPosX += speed
        z.mPosY = z:GetPosYBasedOnRow(z.mRow)
    end
end

function allies.hook(tbl, name, fn)
    local old = tbl[name]
    if type(old) ~= "function" then return end
    local new = function(...) return fn(old, ...) end
    tbl[name] = new
    table.insert(allies.hooks, {tbl, name, old, new})
end

allies.hook(lawn.Zombie, "UpdatePlaying", function(old, z, ...)
    local info = allies.get(z)
    if info and info.custom then return allies.update(z, info) end
    return old(z, ...)
end)
for _, name in {"UpdateZombieBungee", "UpdateZombiePogo"} do
    allies.hook(lawn.Zombie, name, function(old, z, ...)
        local info = allies.get(z)
        if info and info.custom then return end
        return old(z, ...)
    end)
end
allies.hook(lawn.Zombie, "CanTargetPlant", function(old, z, ...)
    if allies.get(z) then return false end
    return old(z, ...)
end)
allies.hook(lawn.Board, "MouseDown", function(old, b, px, py, btn, ...)
    if allies.armed and allies.ready(b) then
        if btn < 0 then
            allies.armed = false
            if allies.arm then allies.arm.Text = "Place on lawn" end
            allies.report("Placement cancelled.")
            return
        end
        local x, y = b:PixelToGridX(px, py), b:PixelToGridY(px, py)
        if btn > 0 and x >= 0 and x <= 8 and y >= 0 and y <= 5 and px >= 40 and py >= 70 then
            b.mIgnoreMouseUp = true
            allies.place(b, x, y)
            return
        end
    end
    return old(b, px, py, btn, ...)
end)

local keepPlant
local dieHook = function(p, ...)
    if keepPlant and p == keepPlant then return end
    return oldDie(p, ...)
end

local mouseHook = function(b, px, py, btn, ...)
    local ctx
    if alive and opts.pattern ~= "Off" and btn >= 0 and not mirror.ctx and mirror.allowed(b) then
        local seed = b:GetSeedTypeInCursor()
        if seed and seed ~= noSeed then
            ctx = {
                b = b,
                x = b:PlantingPixelToGridX(px, py, seed),
                y = b:PlantingPixelToGridY(px, py, seed),
                n = 0,
                mode = opts.pattern
            }
        end
    end
    if alive and opts.stack and btn >= 0 then
        local seed = b:GetSeedTypeInCursor()
        if seed == st.SEED_CATTAIL or seed == st.SEED_WALLNUT or seed == st.SEED_TALLNUT then
            local x = b:PlantingPixelToGridX(px, py, seed)
            local y = b:PlantingPixelToGridY(px, py, seed)
            local col = b.mGridSquareType[x]
            if col and col[y] then
                local found = b:GetPlantsOnLawn(x, y, lawn.Board.NewPlantsOnLawn())
                local normal = found and found.mNormalPlant
                if normal and (seed == st.SEED_CATTAIL or normal.mSeedType == seed) then
                    keepPlant = normal
                end
            end
        end
    end
    if ctx then mirror.ctx = ctx end
    local res = table.pack(pcall(oldMouse, b, px, py, btn, ...))
    if ctx then mirror.ctx = nil end
    keepPlant = nil
    if not res[1] then error(res[2], 0) end
    if ctx and ctx.n == 1 and ctx.seed ~= nil and alive and mirror.allowed(b) then
        local okFill, err = pcall(mirror.fill, ctx)
        if not okFill then warn("[Zombies vs. Plants] Pattern planting: " .. tostring(err)) end
    end
    return table.unpack(res, 2, res.n)
end

lawn.SeedPacket.WasPlanted = plantHook
lawn.SeedPacket.SetPacketType = setHook
app.Step = stepHook
lawn.Board.CanPlantAt = canHook
lawn.Board.PlantingRequirementsMet = reqHook
lawn.Board.MouseDownWithPlant = mouseHook
lawn.Board.AddPlant = mirror.addHook
lawn.Plant.Die = dieHook

local sendHook
if type(oldSend) == "function" then
    sendHook = function(id, row, ...)
        local res = table.pack(oldSend(id, row, ...))
        if alive and opts.pattern ~= "Off" and opts.pattern ~= "Row"
            and type(row) == "number" and row >= 0 and row < 5
            and vers.GetSide() == "zombies" and vers.GetPhase() == "playing" then
            local card = vr and vr.ZOMBIES and vr.ZOMBIES[id]
            local cost = card and card.cost
            local funds = vers.GetBrains()
            if type(cost) == "number" and cost > 0 and funds >= cost * 2 then
                local left = math.min(4, math.floor(funds / cost) - 1)
                for cy = 0, 4 do
                    if cy ~= row and left > 0 then
                        oldSend(id, cy)
                        left -= 1
                    end
                end
            end
        end
        return table.unpack(res, 1, res.n)
    end
    vers.SendZombie = sendHook
end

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

local W, H, HEAD = 308, 418, 46
local accent = Color3.fromRGB(94, 211, 168)
local accentText = Color3.fromRGB(16, 27, 23)
local panelBg = Color3.fromRGB(21, 25, 32)
local headBg = Color3.fromRGB(29, 34, 42)
local cardBg = Color3.fromRGB(31, 37, 46)
local rowBg = Color3.fromRGB(38, 45, 56)
local fieldBg = Color3.fromRGB(24, 29, 37)
local chipOff = Color3.fromRGB(52, 61, 74)
local lineCol = Color3.fromRGB(61, 71, 87)
local textMain = Color3.fromRGB(238, 243, 249)
local textMuted = Color3.fromRGB(154, 165, 181)
local textDim = Color3.fromRGB(116, 127, 143)
local okCol = Color3.fromRGB(134, 214, 176)
local errCol = Color3.fromRGB(247, 148, 148)
local dangerCol = Color3.fromRGB(128, 59, 67)

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in props do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, obj)
    return obj
end

local panel = create("Frame", {
    Name = "Panel",
    BackgroundColor3 = panelBg,
    BorderSizePixel = 0,
    Size = UDim2.fromOffset(W, H),
    Active = true,
    ClipsDescendants = true
}, gui)
round(panel, 8)

create("UIStroke", {
    Color = lineCol,
    Thickness = 1,
    Transparency = 0.18
}, panel)

local scale = create("UIScale", {Scale = 1}, panel)

local head = create("Frame", {
    Name = "Header",
    BackgroundColor3 = headBg,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, HEAD),
    Active = true
}, panel)
round(head, 8)

create("Frame", {
    Name = "Accent",
    BackgroundColor3 = accent,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(10, 13),
    Size = UDim2.fromOffset(3, 20)
}, head)

create("TextLabel", {
    Name = "Title",
    BackgroundTransparency = 1,
    Text = "Zombies vs. Plants",
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextColor3 = textMain,
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(20, 6),
    Size = UDim2.new(1, -96, 0, 19)
}, head)

create("TextLabel", {
    Name = "Subtitle",
    BackgroundTransparency = 1,
    Text = "CONTROL PANEL",
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextColor3 = accent,
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(20, 24),
    Size = UDim2.new(1, -96, 0, 13)
}, head)

local function smallButton(name, text, x, width, bg, fg)
    local b = create("TextButton", {
        Name = name,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = fg,
        BackgroundColor3 = bg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Position = UDim2.new(1, x, 0, 10),
        Size = UDim2.fromOffset(width, 26)
    }, head)
    round(b, 6)
    return b
end

local mini = smallButton("Minimize", "–", -64, 25, rowBg, textMain)
local close = smallButton("Close", "×", -35, 25, dangerCol, Color3.fromRGB(245, 213, 216))

local mobile = UIS.TouchEnabled
local nav = create("Frame", {
    Name = "Nav",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(0, HEAD),
    Size = UDim2.new(1, 0, 0, 38)
}, panel)
create("UIPadding", {
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 4),
    PaddingBottom = UDim.new(0, 4)
}, nav)
create("UIListLayout", {
    Padding = UDim.new(0, 4),
    FillDirection = Enum.FillDirection.Horizontal,
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Center
}, nav)

local tabCount = mobile and 6 or 5
local function tabButton(name, title, order)
    local b = create("TextButton", {
        Name = name,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = textMuted,
        BackgroundColor3 = cardBg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        LayoutOrder = order,
        Size = UDim2.new(1 / tabCount, -4, 1, 0)
    }, nav)
    round(b, 6)
    return b
end

local cheatsTab = tabButton("SettingsTab", "Settings", 1)
local speedTab = tabButton("SpeedTab", "Speed", 2)
local unlockTab = tabButton("UnlockTab", "Unlocks", 3)
local plantTab = tabButton("PlantTab", "Plants", 4)
allies.tab = tabButton("ZombieTab", "Zombies", 5)
local touchTab = tabButton("TouchTab", "Touch", 6)
touchTab.Visible = mobile

local BODY_Y = HEAD + 40
local body = create("Frame", {
    Name = "Body",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(8, BODY_Y),
    Size = UDim2.new(1, -16, 1, -(BODY_Y + 8))
}, panel)

local orderMap = setmetatable({}, {__mode = "k"})

local function nextOrder(parent)
    local n = (orderMap[parent] or 0) + 1
    orderMap[parent] = n
    return n
end

local function addList(parent, pad, horizontal)
    create("UIListLayout", {
        Padding = UDim.new(0, pad),
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
        HorizontalAlignment = Enum.HorizontalAlignment.Left
    }, parent)
end

local function makePage(name)
    local p = create("ScrollingFrame", {
        Name = name,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = accent,
        ScrollBarImageTransparency = 0.35,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        ClipsDescendants = true
    }, body)
    addList(p, 8)
    create("UIPadding", {
        PaddingLeft = UDim.new(0, 2),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 6),
        PaddingBottom = UDim.new(0, 10)
    }, p)
    return p
end

local settings = makePage("Settings")
local speedPage = makePage("SpeedControls")
local unlockPage = makePage("UnlockControls")
local plantPage = makePage("PlantControls")
local touchPage = makePage("TouchControls")
allies.page = makePage("ZombieControls")

local function section(parent, title)
    return create("TextLabel", {
        Name = "Section",
        BackgroundTransparency = 1,
        Text = string.upper(title),
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextColor3 = textDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.new(1, 0, 0, 13),
        LayoutOrder = nextOrder(parent)
    }, parent)
end

local function card(parent)
    local c = create("Frame", {
        Name = "Card",
        BackgroundColor3 = cardBg,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = nextOrder(parent)
    }, parent)
    round(c, 8)
    create("UIStroke", {
        Color = lineCol,
        Thickness = 1,
        Transparency = 0.58
    }, c)
    addList(c, 8)
    create("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10)
    }, c)
    return c
end

local function label(parent, text, size, color, wrap)
    return create("TextLabel", {
        Name = "Label",
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.GothamMedium,
        TextSize = size or 12,
        TextColor3 = color or textMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = wrap or false,
        Size = wrap and UDim2.new(1, 0, 0, 0) or UDim2.new(1, 0, 0, 15),
        AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        LayoutOrder = nextOrder(parent)
    }, parent)
end

local function inputRow(parent, value, buttonText, placeholder)
    local row = create("Frame", {
        Name = "InputRow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        LayoutOrder = nextOrder(parent)
    }, parent)
    local box = create("TextBox", {
        Name = "Field",
        Text = value,
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = textDim,
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = textMain,
        BackgroundColor3 = fieldBg,
        BorderSizePixel = 0,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.new(1, -82, 1, 0),
        ClipsDescendants = true
    }, row)
    round(box, 6)
    create("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 8)
    }, box)
    local btn = create("TextButton", {
        Name = "Apply",
        Text = buttonText,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = accentText,
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Position = UDim2.new(1, -74, 0, 0),
        Size = UDim2.fromOffset(74, 34)
    }, row)
    round(btn, 6)
    return box, btn
end

local function toggleRow(parent, text)
    local row = create("TextButton", {
        Name = "Toggle",
        Text = "",
        BackgroundColor3 = rowBg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Size = UDim2.new(1, 0, 0, 40),
        LayoutOrder = nextOrder(parent)
    }, parent)
    round(row, 6)
    create("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = textMain,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -80, 1, 0)
    }, row)
    local chip = create("TextLabel", {
        Name = "State",
        BackgroundColor3 = chipOff,
        BorderSizePixel = 0,
        Text = "OFF",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = textMuted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = UDim2.new(1, -60, 0.5, -12),
        Size = UDim2.fromOffset(50, 24)
    }, row)
    round(chip, 6)
    return row, chip
end

local function chipState(chip, on)
    chip.Text = on and "ON" or "OFF"
    chip.BackgroundColor3 = on and accent or chipOff
    chip.TextColor3 = on and accentText or textMuted
end

local function statusRow(parent, text)
    local row = create("Frame", {
        Name = "Status",
        BackgroundColor3 = rowBg,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = nextOrder(parent)
    }, parent)
    round(row, 6)
    local dot = create("Frame", {
        Name = "Dot",
        BackgroundColor3 = okCol,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 9),
        Size = UDim2.fromOffset(3, 14)
    }, row)
    local lab = create("TextLabel", {
        Name = "Text",
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = okCol,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Position = UDim2.fromOffset(18, 0),
        Size = UDim2.new(1, -24, 1, 0)
    }, row)
    return lab, dot
end

local function presetRow(parent, values)
    local row = create("Frame", {
        Name = "Presets",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = nextOrder(parent)
    }, parent)
    addList(row, 6, true)
    local map = {}
    for i, value in values do
        local b = create("TextButton", {
            Name = "Speed" .. value,
            Text = value .. "x",
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = textMain,
            BackgroundColor3 = rowBg,
            BorderSizePixel = 0,
            AutoButtonColor = true,
            LayoutOrder = i,
            Size = UDim2.new(1 / #values, -5, 1, 0)
        }, row)
        round(b, 6)
        map[value] = b
    end
    return map
end

local function wideButton(parent, text, primary, height)
    local b = create("TextButton", {
        Name = "Action",
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = primary and accentText or textMain,
        BackgroundColor3 = primary and accent or rowBg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Size = UDim2.new(1, 0, 0, height or 38),
        LayoutOrder = nextOrder(parent)
    }, parent)
    round(b, 6)
    return b
end

local function buttonPair(parent, leftText, rightText)
    local row = create("Frame", {
        Name = "Pair",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        LayoutOrder = nextOrder(parent)
    }, parent)
    addList(row, 8, true)
    local left = create("TextButton", {
        Name = "Left",
        Text = leftText,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = textMain,
        BackgroundColor3 = rowBg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        LayoutOrder = 1,
        Size = UDim2.new(0.5, -4, 1, 0)
    }, row)
    round(left, 6)
    local right = create("TextButton", {
        Name = "Right",
        Text = rightText,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextColor3 = textMain,
        BackgroundColor3 = rowBg,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        LayoutOrder = 2,
        Size = UDim2.new(0.5, -4, 1, 0)
    }, row)
    round(right, 6)
    return left, right
end

section(settings, "Sun / I, Zombie")
local sunCard = card(settings)
label(sunCard, "Sun / I, Zombie brain amount", 12, textMuted)
local sunBox, sunSet = inputRow(sunCard, "9990", "Apply")
local autoBtn, autoChip = toggleRow(sunCard, "Auto-refill sun / I, Zombie")
label(sunCard, "Versus brains are server-managed; changing the client balance cannot grant them.", 10, textDim, true)

section(settings, "Plant recharge")
local coolCard = card(settings)
label(coolCard, "Cooldown (seconds)", 12, textMuted)
local coolBox, coolSet = inputRow(coolCard, "0", "Apply")
label(coolCard, "0 means instant recharge.", 10, textDim)
local coolBtn, coolChip = toggleRow(coolCard, "Custom cooldown")

local status, statusDot = statusRow(settings, "Ready")

section(speedPage, "Simulation")
local speedCard = card(speedPage)
label(speedCard, "Game speed multiplier", 12, textMuted)
local speedBox, speedSet = inputRow(speedCard, "1", "Apply")
label(speedCard, "Enter any multiplier from 1x upward.", 10, textDim, true)
local speedPresets = presetRow(speedCard, {1, 2, 5, 10})
local speedInfo, speedDot = statusRow(speedPage, "Current speed: 1x")
label(speedPage, "Actual speed depends on device performance.", 10, textDim, true)

section(unlockPage, "Profile economy")
local coinCard = card(unlockPage)
label(coinCard, "Coins (profile balance)", 12, textMuted)
local coinsBox, coinsSet = inputRow(coinCard, "99999", "Apply")
local coinsToggle, coinsChip = toggleRow(coinCard, "Unlimited coins")

section(unlockPage, "Progression")
local unlockCard = card(unlockPage)
local unlockBtn = wideButton(unlockCard, "Unlock everything", true, 38)
local unlockInfo, unlockDot = statusRow(unlockCard, "Adventure, modes, plants and shop items")
label(unlockCard, "Saves to your active game profile.", 10, textDim, true)

section(plantPage, "Planting rules")
local plantCard = card(plantPage)
local stackBtn, stackChip = toggleRow(plantCard, "Plant stacking")
local directBtn, directChip = toggleRow(plantCard, "Direct upgrades")
local terrainBtn, terrainChip = toggleRow(plantCard, "Any terrain")

do
section(plantPage, "Planting patterns")
local patCard = card(plantPage)
for _, entry in {{"Column", "Column planting"}, {"Row", "Row planting"}, {"Cross", "Cross planting"}, {"Lawn", "Full lawn planting"}} do
    local btn, chip = toggleRow(patCard, entry[2])
    mirror.buttons[entry[1]] = {btn = btn, chip = chip}
end
label(patCard, "Plants and friendly zombies use these patterns. In Versus, Column / Cross / Lawn send to all affordable lanes; Row uses the selected lane.", 10, textDim, true)

section(plantPage, "Plant care")
local careCard = card(plantPage)
for _, entry in {{"awake", "Keep mushrooms awake"}, {"pickupSun", "Auto collect sun"}, {"pickupCoins", "Auto collect coins"}} do
    local btn, chip = toggleRow(careCard, entry[2])
    mirror.care[entry[1]] = {btn = btn, chip = chip}
end
end

section(plantPage, "Details")
local infoCard = card(plantPage)
label(infoCard, "Stack normal and upgraded plants, or skip upgrade bases. Anywhere includes craters.", 11, textMuted, true)

do
    section(allies.page, "Friendly zombie placement")
    local c = card(allies.page)
    allies.info = label(c, "Select a zombie below.", 11, textMuted, true)
    allies.arm = wideButton(c, "Place on lawn", true, 32)
    local repeatBtn, repeatChip = toggleRow(c, "Continuous placement")
    local countBox, countSet = inputRow(c, "1", "Apply", "Count")
    label(c, "Select a zombie, tap Place on lawn, then tap a tile.", 10, textDim, true)
    connect(allies.arm.Activated, function()
        if allies.selected == allies.zt.ZOMBIE_BOSS then
            allies.report("Zomboss uses separate boss-level logic.", true)
            return
        end
        allies.armed = not allies.armed
        allies.arm.Text = allies.armed and "Cancel placement" or "Place on lawn"
        allies.report(allies.armed and ("Tap a tile for " .. allies.list[allies.selected]) or "Placement cancelled.")
    end)
    connect(repeatBtn.Activated, function()
        allies.repeatPlace = not allies.repeatPlace
        chipState(repeatChip, allies.repeatPlace)
    end)
    local function setCount()
        local n = tonumber(countBox.Text)
        if n and n == n then allies.count = math.clamp(math.floor(n), 1, 10) end
        countBox.Text = tostring(allies.count)
    end
    connect(countSet.Activated, setCount)
    connect(countBox.FocusLost, function(ok) if ok then setCount() end end)

    section(allies.page, "Zombie roster")
    local roster = card(allies.page)
    allies.btns = {}
    for i = 0, allies.zt.NUM_ZOMBIE_TYPES - 1 do
        local id = i
        local btn = wideButton(roster, allies.list[id] or tostring(id), id == allies.selected, 28)
        allies.btns[id] = btn
        connect(btn.Activated, function()
            allies.selected = id
            if id == allies.zt.ZOMBIE_BOSS then
                allies.armed = false
                allies.arm.Text = "Place on lawn"
            end
            for k, v in allies.btns do
                v.BackgroundColor3 = k == id and accent or rowBg
                v.TextColor3 = k == id and accentText or textMain
            end
            allies.report(id == allies.zt.ZOMBIE_BOSS and "Zomboss is not supported yet." or ("Selected: " .. allies.list[id]), id == allies.zt.ZOMBIE_BOSS)
        end)
    end
end

section(touchPage, "Key controls")
local keyCard = card(touchPage)
local esc, cancel = buttonPair(keyCard, "ESC / Pause", "Right-click / Cancel")
local enter, back = buttonPair(keyCard, "Enter", "Backspace")

section(touchPage, "Text input")
local typeCard = card(touchPage)
label(typeCard, "Send to game", 12, textMuted)
local typeBox, send = inputRow(typeCard, "", "Send", "Type text here")
local hintCard = card(touchPage)
label(hintCard, "Tap to select, drag to move or plant.", 10, textDim, true)
label(hintCard, "Use Settings to edit sun and cooldown.", 10, textDim, true)

local function paintPresets()
    for value, btn in speedPresets do
        local on = opts.speed == value
        btn.BackgroundColor3 = on and accent or rowBg
        btn.TextColor3 = on and accentText or textMain
    end
end

local function syncFields()
    sunBox.Text = tostring(opts.sun)
    coolBox.Text = tostring(opts.cooldown)
    speedBox.Text = tostring(opts.speed)
    coinsBox.Text = tostring(opts.coins)
end

local function syncToggles()
    chipState(autoChip, opts.autoSun)
    chipState(coolChip, opts.customCd)
    chipState(coinsChip, opts.autoCoins)
    chipState(stackChip, opts.stack)
    chipState(directChip, opts.direct)
    chipState(terrainChip, opts.terrain)
    for opt, item in mirror.care do
        chipState(item.chip, opts[opt])
    end
    for mode, item in mirror.buttons do
        chipState(item.chip, opts.pattern == mode)
    end
end

local function feedback(s, err)
    status.Text = s
    status.TextColor3 = err and errCol or okCol
    statusDot.BackgroundColor3 = err and errCol or okCol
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
    chipState(coolChip, true)
    applyCd()
    feedback(opts.cooldown == 0 and "Instant recharge enabled." or ("Cooldown: " .. opts.cooldown .. "s"))
end

local function applySun()
    local val = tonumber(sunBox.Text)
    if not val or val ~= val or val == math.huge or val == -math.huge then
        feedback("Enter a valid sun amount.", true)
        return
    end
    opts.sun = math.clamp(math.floor(val), 0, 999999)
    sunBox.Text = tostring(opts.sun)
    setSun()
    if vers and vers.GetSide() == "zombies" and vers.GetPhase() == "playing" then
        feedback("Sun set locally; Versus brains are server-managed.", true)
    else
        feedback("Sun set to " .. opts.sun)
    end
end

connect(sunSet.Activated, applySun)
connect(sunBox.FocusLost, function(submit)
    if submit then applySun() end
end)

connect(autoBtn.Activated, function()
    opts.autoSun = not opts.autoSun
    chipState(autoChip, opts.autoSun)
    if opts.autoSun then setSun() end
    feedback(opts.autoSun and "Auto-refill enabled." or "Auto-refill disabled.")
end)

connect(coolSet.Activated, setCooldown)
connect(coolBox.FocusLost, function(submit)
    if submit then setCooldown() end
end)
connect(coolBtn.Activated, function()
    opts.customCd = not opts.customCd
    chipState(coolChip, opts.customCd)
    if opts.customCd then applyCd() end
    feedback(opts.customCd and "Custom recharge enabled." or "Normal recharge enabled.")
end)

local function bindPlant(btn, chip, opt)
    connect(btn.Activated, function()
        opts[opt] = not opts[opt]
        chipState(chip, opts[opt])
    end)
end

bindPlant(stackBtn, stackChip, "stack")
bindPlant(directBtn, directChip, "direct")
bindPlant(terrainBtn, terrainChip, "terrain")
for opt, item in mirror.care do
    bindPlant(item.btn, item.chip, opt)
end

for mode, item in mirror.buttons do
    local key = mode
    connect(item.btn.Activated, function()
        opts.pattern = opts.pattern == key and "Off" or key
        for name, row in mirror.buttons do
            chipState(row.chip, opts.pattern == name)
        end
    end)
end

local function setSpeed(value)
    local n = tonumber(value)
    if not n or n ~= n or n == math.huge or n == -math.huge or n < 1 then
        speedInfo.Text = "Enter a multiplier of 1x or higher."
        speedInfo.TextColor3 = errCol
        speedDot.BackgroundColor3 = errCol
        return
    end
    opts.speed = n
    speedCarry = 0
    speedBox.Text = tostring(opts.speed)
    speedInfo.Text = "Requested speed: " .. tostring(opts.speed) .. "x"
    speedInfo.TextColor3 = okCol
    speedDot.BackgroundColor3 = okCol
    paintPresets()
end

connect(speedSet.Activated, function() setSpeed(speedBox.Text) end)
connect(speedBox.FocusLost, function(enterPressed)
    if enterPressed then setSpeed(speedBox.Text) end
end)

for value, btn in speedPresets do
    local v = value
    connect(btn.Activated, function() setSpeed(v) end)
end

local function setCoins()
    local n = tonumber(coinsBox.Text)
    if not n or n ~= n or n == math.huge or n == -math.huge then
        unlockInfo.Text = "Enter a valid coin amount."
        unlockInfo.TextColor3 = errCol
        unlockDot.BackgroundColor3 = errCol
        return
    end
    opts.coins = math.clamp(math.floor(n), 0, 99999)
    coinsBox.Text = tostring(opts.coins)
    if fillCoins() then
        saveProfile(app.Instance.mPlayerInfo)
        unlockInfo.Text = "Coins set to " .. opts.coins
        unlockInfo.TextColor3 = okCol
        unlockDot.BackgroundColor3 = okCol
    else
        unlockInfo.Text = "Select a game profile first."
        unlockInfo.TextColor3 = errCol
        unlockDot.BackgroundColor3 = errCol
    end
end

connect(coinsSet.Activated, setCoins)
connect(coinsBox.FocusLost, function(submit)
    if submit then setCoins() end
end)
connect(coinsToggle.Activated, function()
    opts.autoCoins = not opts.autoCoins
    chipState(coinsChip, opts.autoCoins)
    if opts.autoCoins then fillCoins() end
    unlockInfo.Text = opts.autoCoins and "Coin auto-refill enabled." or "Coin auto-refill disabled."
    unlockInfo.TextColor3 = okCol
    unlockDot.BackgroundColor3 = okCol
end)
connect(unlockBtn.Activated, function()
    local a = app.Instance
    local p = a and a.mPlayerInfo
    if not p then
        unlockInfo.Text = "Select a game profile first."
        unlockInfo.TextColor3 = errCol
        unlockDot.BackgroundColor3 = errCol
        return
    end
    local saved = unlockProfile(p)
    unlockInfo.Text = saved and "Everything unlocked and saved." or "Unlocked; profile save failed."
    unlockInfo.TextColor3 = saved and okCol or errCol
    unlockDot.BackgroundColor3 = saved and okCol or errCol
end)

local currentTab = "Settings"

local function setTabStyle(btn, active)
    btn.BackgroundColor3 = active and accent or cardBg
    btn.TextColor3 = active and accentText or textMuted
end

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
    allies.page.Visible = name == "Zombies"
    currentTab = name
    setTabStyle(cheatsTab, isSettings)
    setTabStyle(speedTab, isSpeed)
    setTabStyle(unlockTab, isUnlock)
    setTabStyle(touchTab, isTouch)
    setTabStyle(plantTab, isPlant)
    setTabStyle(allies.tab, name == "Zombies")
    syncFields()
    syncToggles()
    paintPresets()
end

connect(cheatsTab.Activated, function() openTab("Settings") end)
connect(speedTab.Activated, function() openTab("Speed") end)
connect(unlockTab.Activated, function() openTab("Unlocks") end)
connect(touchTab.Activated, function() openTab("Touch") end)
connect(plantTab.Activated, function() openTab("Plants") end)
connect(allies.tab.Activated, function() openTab("Zombies") end)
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
local function currentHeight()
    return hidden and HEAD or H
end

local function fit()
    local size = gui.AbsoluteSize
    local sc = math.min(1, (size.X - 16) / W, (size.Y - 16) / H)
    scale.Scale = math.max(0.34, sc)
    local w = W * scale.Scale
    local h = currentHeight() * scale.Scale
    local pos = panel.Position
    local x = math.clamp(pos.X.Offset, 0, math.max(0, size.X - w))
    local y = math.clamp(pos.Y.Offset, 0, math.max(0, size.Y - h))
    panel.Position = UDim2.fromOffset(x, y)
end

local function togglePanel()
    hidden = not hidden
    nav.Visible = not hidden
    body.Visible = not hidden
    panel.Size = UDim2.fromOffset(W, currentHeight())
    mini.Text = hidden and "+" or "–"
    if not hidden then openTab(currentTab) end
    fit()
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
    local w = W * sc
    local h = currentHeight() * sc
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

panel.Position = UDim2.fromOffset(math.max(8, gui.AbsoluteSize.X - (W + 8)), 55)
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
            unlockInfo.TextColor3 = okCol
            unlockDot.BackgroundColor3 = okCol
        end
        if opts.autoCoins and p.mCoins ~= opts.coins then
            p.mCoins = opts.coins
        end
    end
    if not b then return end
    if opts.autoSun and b.mSunMoney ~= opts.sun then b.mSunMoney = opts.sun end
    if opts.customCd then patchBank(b) end
    mirror.careTime += 0.05
    if mirror.careTime < 0.2 then return end
    mirror.careTime = 0
    if not mirror.isPlay(b) then return end
    if opts.awake then
        for p in b:IteratePlants() do
            if p.mIsAsleep and not p.mDead and lawn.Plant.IsFungus(p.mSeedType) then
                p:SetSleeping(false)
            end
        end
    end
    if opts.pickupSun or opts.pickupCoins then
        local count = 0
        for c in b:IterateCoins() do
            if not c.mDead and not c.mIsBeingCollected
                and not c:IsLevelAward()
                and (opts.pickupSun and c:IsSun() or opts.pickupCoins and c:IsMoney()) then
                c:Collect()
                count += 1
                if count >= 30 then break end
            end
        end
    end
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
    if lawn.Board.AddPlant == mirror.addHook then lawn.Board.AddPlant = mirror.oldAdd end
    if vers and vers.SendZombie == sendHook then vers.SendZombie = oldSend end
    mirror.ctx = nil
    allies.armed = false
    for z, info in allies.units do
        if info.b == board() and allies.get(z) and not z.mDead and not z:IsDeadOrDying() then
            pcall(z.DieNoLoot, z)
        end
    end
    table.clear(allies.units)
    for _, h in allies.hooks do
        if h[1][h[2]] == h[4] then h[1][h[2]] = h[3] end
    end
    table.clear(allies.hooks)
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
