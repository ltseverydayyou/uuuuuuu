local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local Remote = ReplicatedStorage:WaitForChild("Remote", 10)
local StatModule = ReplicatedStorage:WaitForChild("StatHolder", 10)
if not LocalPlayer or not Remote or not Remote:IsA("RemoteEvent") or not StatModule then
    warn("[ZSS] Required game objects are unavailable")
    return
end
local StatHolder = require(StatModule)
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local ShopFunc = remotes and remotes:FindFirstChild("ShopFunc")
local BoxFunc = remotes and remotes:FindFirstChild("BoxFunc")
local modern = type(StatHolder.Shop) == "table" and ShopFunc and ShopFunc:IsA("RemoteFunction")
local function root(name)
    local dyn = workspace:FindFirstChild("Dynamic")
    local misc = workspace:FindFirstChild("Misc")
    local static = workspace:FindFirstChild("Static")
    local station = dyn and dyn:FindFirstChild("Station")
    local obj = dyn and dyn:FindFirstChild(name)
    if not obj and name == "Solar" then obj = dyn and dyn:FindFirstChild("SolarPanels") end
    return obj or (station and station:FindFirstChild(name)) or (misc and misc:FindFirstChild(name)) or (static and static:FindFirstChild(name)) or workspace:FindFirstChild(name)
end
local function fuelRoot()
    return root("FuelTanks") or root("Pumps")
end
local notifications = ReplicatedStorage:FindFirstChild("Notifications")
local NotificationEvent = notifications and (notifications:FindFirstChild("yes") or notifications:FindFirstChild("Remote"))
local ProductValidate
local nextValid = 0
local function getValidator()
    if ProductValidate then return ProductValidate end
    if os.clock() < nextValid or type(getgc) ~= "function" then return nil end
    nextValid = os.clock() + 30
    local ok, objects = pcall(getgc, false)
    if not ok then return nil end
    for _, obj in ipairs(objects) do
        if type(obj) == "function" then
            local good, name, src = pcall(debug.info, obj, "ns")
            if good and name == "ValidatePosition" and src == "ReplicatedStorage.ProductHandler" then
                ProductValidate = obj
                break
            end
        end
    end
    return ProductValidate
end

local env = getgenv()
local prev = env.ZSSHub or env.ZSSAutomation
if prev then
    if type(prev.Stop) == "function" then
        pcall(prev.Stop)
    else
        prev.Enabled = false
        for _, conn in ipairs(prev.Connections or {}) do pcall(function() conn:Disconnect() end) end
        if prev.Window then pcall(function() prev.Window:Destroy() end) end
    end
end

local Hub = {
	Enabled = true,
	Paused = true,
	Interval = 0.3,
	AutoStationUpgrades = true,
	CheapestPurchases = true,
	ExpansionPriority = true,
	MinimumStationReserve = 25,
	WalletReserve = 100,
	AllowWallet = false,
	AutoPower = true,
    FastCashier = true,
    FastRestock = true,
    FastCrank = true,
    AutoManager = true,
    ReviewPriority = true,
    AutoLicense = true,
    AutoEquipment = true,
    AutoAssortment = true,
    ManagerShare = 0.60,
    StarterStock = 8,
    AutoShift = true,
    ShiftLights = true,
    ShiftAC = true,
    ShiftRadio = true,
    ShiftMusic = "Last channel",
	PowerLow = 0.40,
	PowerHigh = 0.85,
	UpgradeFraction = 0.25,
	BillReserveMultiplier = 2,
	BillExtraBuffer = 5,
	UpgradeSpendCap = 500,
	UpgradeCheckInterval = 5,
	NextUpgradeCheck = 0,
	UpgradeReadyAt = 0,
	AutoBuyFuel = true,
	AutoBuyProducts = true,
	AutoRestock = true,
	AutoClean = true,
	AutoCashier = true,
	AutoRefuel = true,
	AutoCarWash = true,
	AutoWindshield = true,
	AutoScrap = true,
	AutoRetire = true,
    AutoPaycheck = true,
    AutoTokens = true,
    ShowWatermark = true,
    RetireMinRP = 10,
    RetireJobs = 1,
    FuelTarget = 0.75,
    ProductTarget = 0.5,
    ProductBatch = 16,
    BatchOrders = true,
    BatchTypes = 6,
    OrderFraction = 0.45,
	AutoStamina = true,
    RestMethod = "BloxBull",
	AutoRepair = true,
	AutoMechanic = true,
	AutoMechanicStock = true,
	FuelThreshold = 0.15,
	ProductMinimum = 0,
	MechanicMinimum = 3,
	RestLow = 0.5,
	RestHigh = 0.85,
	Status = "Starting",
	TaskCursor = 0,
	ChecksPerTick = 3,
	NextPurchaseCheck = 0,
	RetirePending = false,
	RetireAttemptAt = 0,
	RetireRetryAt = 0,
	Prompting = false,
	Resting = false,
	PendingStack = nil,
	PendingScrap = nil,
	LastStackKey = nil,
	LastPurchaseAt = 0,
	PurchaseReadyAt = 0,
	FuelRequests = {},
	Cooldowns = setmetatable({}, { __mode = "k" }),
	BadStacks = {},
	Connections = {},
	Stats = {
		FuelLiters = 0,
		ProductsBought = 0,
		MechanicPartsBought = 0,
		Restocked = 0,
		Cleaned = 0,
		Scanned = 0,
		CarsRefueled = 0,
		CarWashSides = 0,
		WindshieldsCleaned = 0,
		ScrapsCollected = 0,
		Retirements = 0,
		MachinesRepaired = 0,
		MechanicSteps = 0,
		Rests = 0,
		EnergyBoosts = 0,
		InvalidPositions = 0,
		Purchases = 0,
		StationUpgrades = 0,
		SettingsSaves = 0,
	},
}

env.ZSSHub = Hub
env.ZSSAutomation = Hub

local SettingsFile = "ZSS_Automation_Settings.json"
local SavedSettingKeys = {
	"Interval", "ChecksPerTick", "UpgradeCheckInterval", "AutoStationUpgrades", "CheapestPurchases", "ExpansionPriority",
	"MinimumStationReserve", "BillReserveMultiplier", "BillExtraBuffer", "UpgradeSpendCap",
    "WalletReserve", "AllowWallet", "AutoPower", "PowerLow", "PowerHigh", "UpgradeFraction",
    "AutoShift", "ShiftLights", "ShiftAC", "ShiftRadio", "ShiftMusic",
    "FastCashier", "FastRestock", "FastCrank",
    "AutoManager", "AutoLicense", "AutoEquipment", "AutoAssortment", "ManagerShare", "StarterStock", "ReviewPriority",
    "AutoPaycheck", "AutoTokens", "ShowWatermark", "RetireMinRP", "RetireJobs", "FuelTarget", "ProductTarget", "ProductBatch", "OrderFraction", "BatchOrders", "BatchTypes",
	"AutoBuyFuel", "AutoBuyProducts", "AutoRestock", "AutoClean", "AutoCashier",
	"AutoRefuel", "AutoCarWash", "AutoWindshield", "AutoScrap", "AutoRetire",
	"AutoStamina", "AutoRepair", "AutoMechanic", "AutoMechanicStock",
	"FuelThreshold", "ProductMinimum", "MechanicMinimum", "RestLow", "RestHigh", "RestMethod",
}
local SavedSettingLookup = {}
for _, key in ipairs(SavedSettingKeys) do SavedSettingLookup[key] = true end

local function collectSettings()
	local data = { Version = 9 }
	for _, key in ipairs(SavedSettingKeys) do data[key] = Hub[key] end
	return data
end

local function saveSettings()
	if type(writefile) ~= "function" then return false end
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, collectSettings())
	if not ok then return false end
	local wrote = pcall(writefile, SettingsFile, encoded)
	if wrote then Hub.Stats.SettingsSaves = (Hub.Stats.SettingsSaves or 0) + 1 end
	return wrote
end

local function loadSettings()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
    local ok, decoded = pcall(function()
        if isfile(SettingsFile) then return HttpService:JSONDecode(readfile(SettingsFile)) end
    end)
    if not ok or type(decoded) ~= "table" then return false end
    for key, value in pairs(decoded) do
        if SavedSettingLookup[key] and type(value) == type(Hub[key]) then Hub[key] = value end
    end
    if (tonumber(decoded.Version) or 1) < 2 then
        if Hub.MinimumStationReserve == 100 then Hub.MinimumStationReserve = 25 end
        if Hub.BillExtraBuffer == 25 then Hub.BillExtraBuffer = 5 end
    end
    if (tonumber(decoded.Version) or 1) < 4 and Hub.PowerLow == 0.30 then Hub.PowerLow = 0.40 end
    if Hub.RestMethod ~= "Seat" and Hub.RestMethod ~= "BloxBull" and Hub.RestMethod ~= "Automatic" then Hub.RestMethod = "BloxBull" end
    local limits = {
        ManagerShare = {0.1,1}, StarterStock = {2,20},
        RetireMinRP = {1, 100}, RetireJobs = {1, 5}, FuelTarget = {0.4, 1}, ProductTarget = {0.2, 1}, ProductBatch = {4, 50}, BatchTypes = {1, 12}, OrderFraction = {0.1, 1},
        Interval = {0.05, 0.5}, ChecksPerTick = {1, 10}, UpgradeCheckInterval = {2, 60},
        WalletReserve = {0, 100000}, PowerLow = {0.05, 0.8}, PowerHigh = {0.2, 1}, UpgradeFraction = {0.05, 1},
        MinimumStationReserve = {0, 2000}, BillReserveMultiplier = {1, 5},
        BillExtraBuffer = {0, 500}, UpgradeSpendCap = {20, 2000},
        FuelThreshold = {0, 0.5}, ProductMinimum = {0, 100},
        MechanicMinimum = {0, 100}, RestLow = {0.1, 0.9}, RestHigh = {0.2, 1}
    }
    for key, range in pairs(limits) do
        local val = Hub[key]
        if val ~= val then val = range[1] end
        Hub[key] = math.clamp(val, range[1], range[2])
    end
    Hub.RestHigh = math.max(Hub.RestHigh, Hub.RestLow + 0.05)
    Hub.PowerHigh = math.max(Hub.PowerHigh, Hub.PowerLow + 0.05)
    return true
end

loadSettings()
Hub.SaveSettings = saveSettings
Hub.LoadSettings = loadSettings
local dirtyAt
local function changed()
    dirtyAt = os.clock() + 0.6
end

local function now()
	return os.clock()
end

local function setStatus(text)
    Hub.Status = text
    Hub.StatusAt = os.clock()
end

local function cooldownReady(key)
	return (Hub.Cooldowns[key] or 0) <= now()
end

local function setCooldown(key, duration)
	Hub.Cooldowns[key] = now() + duration
end

local function getCharacter()
	return LocalPlayer.Character
end

local function getHumanoid()
	local character = getCharacter()
	return character and character:FindFirstChildOfClass("Humanoid")
end

local restSeat, restHum

local function seated()
    local hum = getHumanoid()
    return hum ~= nil and (hum.Sit or hum.SeatPart ~= nil)
end

local function ownsRestSeat()
    local hum = getHumanoid()
    return hum ~= nil and hum == restHum and restSeat ~= nil and (hum.SeatPart == restSeat or restSeat.Occupant == hum)
end

local function clearRest(stand)
    local owned = ownsRestSeat()
    local hum = restHum
    Hub.Resting = false
    restSeat, restHum = nil, nil
    if stand and owned and hum and hum.Sit then hum.Sit = false end
end

local function characterBusy()
	local character = getCharacter()
	local humanoid = getHumanoid()
	if not character or not humanoid or humanoid.Health <= 0 or seated() then
		return true
	end
	local action = character:GetAttribute("PlayerAction")
	if action and action ~= "" then
		return true
	end
	if character:FindFirstChild("RestockBox") or LocalPlayer:GetAttribute("PerformingService") then
		return true
	end
	if Hub.Prompting then
		return true
	end
	return false
end

local function effectiveMaxStamina()
	local base = LocalPlayer:GetAttribute("MaxStamina") or 100
	local ok, value = pcall(function()
		return StatHolder.GetAccessoryBonus(LocalPlayer, "Energy", base)
	end)
	if ok and type(value) == "number" then
		return math.max(base, value)
	end
	return base
end

local function staminaRatio()
	local current = LocalPlayer:GetAttribute("Stamina") or LocalPlayer:GetAttribute("Energy") or effectiveMaxStamina()
	local maximum = effectiveMaxStamina()
	if maximum <= 0 then
		return 1
	end
	return math.clamp(current / maximum, 0, 1)
end

Hub.FundReservations = Hub.FundReservations or {}
Hub.Stats.FundsSkipped = Hub.Stats.FundsSkipped or 0
Hub.LastFundingIssue = Hub.LastFundingIssue or nil

local function managerPresent()
	local teams = game:FindFirstChild("Teams")
	local managers = teams and teams:FindFirstChild("Manager")
	return managers and #managers:GetPlayers() > 0 or false
end

local function preferredFundingSource()
	return "Station"
end

local function rawFunds(source)
	if source == "Client" then
		return tonumber(LocalPlayer:GetAttribute("Money")) or 0
	end
	local station = root("Station")
	return tonumber(station and station:GetAttribute("Money")) or 0
end

local function clearFundReservations()
	local currentTime = now()
	for index = #Hub.FundReservations, 1, -1 do
		local reservation = Hub.FundReservations[index]
		if not reservation or currentTime >= reservation.Expires then
			table.remove(Hub.FundReservations, index)
		end
	end
end

local function reservedFunds(source)
	clearFundReservations()
	local total = 0
	for _, reservation in ipairs(Hub.FundReservations) do
		if reservation.Source == source then
			total = total + reservation.Amount
		end
	end
	return total
end

local function isStationOwner()
	local ownerId = workspace:GetAttribute("Owner")
	return type(ownerId) == "number" and ownerId ~= 0 and LocalPlayer.UserId == ownerId
end

local function contributionFunds()
	if managerPresent() or isStationOwner() then
		return math.huge
	end
	local attributeValue = tonumber(LocalPlayer:GetAttribute("Contributions")) or 0
	local contributions = StatHolder.Contributions
	local syncedValue = tonumber(contributions and contributions[LocalPlayer]) or 0
	return math.max(attributeValue, syncedValue)
end

local function estimatedBills()
	local station = root("Station")
	return math.max(0, tonumber(station and station:GetAttribute("EstBills")) or 0)
end

local function stationReserve()
	return math.max(
		math.max(0, tonumber(Hub.MinimumStationReserve) or 0),
		(estimatedBills() + math.max(0, tonumber(root("Station") and root("Station"):GetAttribute("EstimatedWages")) or 0)) * math.max(1, tonumber(Hub.BillReserveMultiplier) or 1) + math.max(0, tonumber(Hub.BillExtraBuffer) or 0)
	)
end
Hub.GetStationReserve = stationReserve

local function availableFunds(source)
	local reservations = reservedFunds(source)
	local available = math.max(0, rawFunds(source) - reservations)
	if source == "Client" then
        return Hub.AllowWallet and math.max(0, available - Hub.WalletReserve) or 0
    end
    if source == "Station" then
		available = math.max(0, available - stationReserve())
        if available <= 0 then return 0 end
        if modern and type(Hub.StationSpendLimit) == "number" then
            available = math.min(available, math.max(0, Hub.StationSpendLimit - reservations))
        elseif not managerPresent() and not isStationOwner() and not LocalPlayer:GetAttribute("Permission_CommissionBypass") then
            available = math.min(available, math.max(0, contributionFunds() - reservations))
        end
	end
	return available
end

local function markFundingWait(source, available, required)
	local currentTime = now()
	local previous = Hub.LastFundingIssue
	if not previous or previous.Source ~= source or math.abs(previous.Required - required) > 0.01 or currentTime - previous.Time >= 3 then
		Hub.Stats.FundsSkipped = Hub.Stats.FundsSkipped + 1
	end
	Hub.LastFundingIssue = {
		Source = source,
		Available = available,
		Required = required,
		Time = currentTime,
	}
	Hub.PurchaseReadyAt = math.max(Hub.PurchaseReadyAt or 0, currentTime + 3)
	setStatus(string.format("Waiting for %s funds: $%.2f / $%.2f", source == "Client" and "wallet" or "station", available, required))
end

local function fundingSource(price)
	local required = math.max(0, tonumber(price) or 0)
	local source
	if Hub.AllowWallet and now() < (Hub.ForceClientFundingUntil or 0) then
		source = "Client"
	else
		source = preferredFundingSource()
	end
	local available = availableFunds(source)
	if available + 0.001 >= required then
		return source, source, available
	end
	if source == "Station" then
		local walletAvailable = availableFunds("Client")
		if walletAvailable + 0.001 >= required then
			Hub.Stats.FundingFallbacks = (Hub.Stats.FundingFallbacks or 0) + 1
			Hub.LastFundingFallback = {
				Reason = contributionFunds() + 0.001 < required and "Contribution" or "StationFunds",
				Station = rawFunds("Station"),
				Contribution = contributionFunds(),
				Required = required,
				Time = now(),
			}
			return "Client", "Client", walletAvailable
		end
	end
	return nil, source, available
end

local function purchaseBudget()
    local source = Hub.AllowWallet and now() < (Hub.ForceClientFundingUntil or 0) and "Client" or preferredFundingSource()
    local budget = availableFunds(source)
    if source == "Station" and Hub.AllowWallet then budget = math.max(budget, availableFunds("Client")) end
    return source, budget
end

local function reserveFunds(source, amount, duration)
	table.insert(Hub.FundReservations, {
		Source = source,
		Amount = amount,
		Expires = now() + math.max(2, duration or 2),
	})
end

local function promptCFrame(prompt)
	local parent = prompt and prompt.Parent
	if not parent then
		return nil
	end
	if parent:IsA("Attachment") then
		return parent.WorldCFrame
	end
	if parent:IsA("BasePart") then
		return parent.CFrame
	end
	if parent:IsA("Model") then
		return parent:GetPivot()
	end
	local ancestorPart = parent:FindFirstAncestorWhichIsA("BasePart")
	if ancestorPart then
		return ancestorPart.CFrame
	end
	local ancestorModel = parent:FindFirstAncestorWhichIsA("Model")
	if ancestorModel then
		return ancestorModel:GetPivot()
	end
	return nil
end

local index = { Prompts = {}, Seats = {} }
local function indexAdd(obj)
    if obj:IsA("ProximityPrompt") then
        index.Prompts[obj] = true
    elseif obj:IsA("Seat") then
        index.Seats[obj] = true
    end
end
local function indexDel(obj)
    index.Prompts[obj] = nil
    index.Seats[obj] = nil
    Hub.Cooldowns[obj] = nil
end
local function connect(sig, cb)
    local conn = sig:Connect(cb)
    table.insert(Hub.Connections, conn)
    return conn
end
connect(workspace.DescendantAdded, indexAdd)
connect(workspace.DescendantRemoving, indexDel)
for _, obj in ipairs(workspace:GetDescendants()) do indexAdd(obj) end

local function moveAndPrompt(prompt, status, carrying)
    if not Hub.Enabled or Hub.Paused or (not carrying and characterBusy()) or not prompt or not prompt.Parent or not prompt.Enabled then return false end
    if type(fireproximityprompt) ~= "function" then
        setStatus("Executor does not support proximity prompts")
        return false
    end
    local char = getCharacter()
    local cf = promptCFrame(prompt)
    if not char or not cf then return false end
    Hub.Prompting = true
    setStatus(status or ("Prompt: " .. prompt.ActionText))
    local ok, fired = pcall(function()
        char:PivotTo(cf * CFrame.new(0, 2.5, 0))
        task.wait(0.35)
        if not Hub.Enabled or Hub.Paused or char ~= getCharacter() or seated() or not prompt.Parent or not prompt.Enabled then return false end
        fireproximityprompt(prompt)
        task.wait(0.22)
        return true
    end)
    Hub.Prompting = false
    if not ok then
        setStatus("Prompt error: " .. tostring(fired))
        return false
    end
    return fired == true
end

local ProductShopMap = {}
for shopName, categories in pairs(StatHolder.Shops or {}) do
	if type(categories) == "table" and shopName ~= "Syntin Petrol Co" and shopName ~= "Zal's Auto Parts" then
		for categoryName, items in pairs(categories) do
			if type(items) == "table" then
				for itemName, data in pairs(items) do
					if type(itemName) == "string" and type(data) == "table" then
						ProductShopMap[itemName] = {
							Shop = shopName,
							Category = categoryName,
							Data = data,
						}
					end
				end
			end
		end
	end
end

local MechanicCategory = {
	["Door (Left)"] = "Exterior / Cosmetical",
	["Door (Right)"] = "Exterior / Cosmetical",
	["Mirror (Left)"] = "Exterior / Cosmetical",
	["Mirror (Right)"] = "Exterior / Cosmetical",
	["Wheel"] = "Exterior / Cosmetical",
	["Brakedisk"] = "Technical / Wear & Tear",
}

local function purchaseCooldown(price)
	return math.max((tonumber(price) or 0) / 100, 1)
end

local function canPurchase()
	return now() >= Hub.PurchaseReadyAt
end

local function buyItem(shop, category, item, amountOrIndex, price, statName, statAmount)
	if not Hub.Enabled or Hub.Paused or not canPurchase() then
		return false
	end
	price = math.max(0, tonumber(price) or 0)
	local source, expectedSource, available = fundingSource(price)
	if not source then
		markFundingWait(expectedSource, available, price)
		return false
	end
	local cooldown = purchaseCooldown(price)
	Hub.PurchaseReadyAt = now() + cooldown
	Hub.LastPurchaseAt = now()
    Hub.LastPurchasePrice = price
	reserveFunds(source, price, cooldown + 1)
	Remote:FireServer("BuyItem", shop, category, item, source, amountOrIndex)
	Hub.Stats.Purchases = Hub.Stats.Purchases + 1
	if statName and Hub.Stats[statName] ~= nil then
		Hub.Stats[statName] = Hub.Stats[statName] + (statAmount or 1)
	end
	setStatus("Buying: " .. tostring(item))
	return true
end
local function buyFuelStep()
	if not Hub.AutoBuyFuel then return false end
	local pumps = fuelRoot()
	local fuelShop = StatHolder.Shops and StatHolder.Shops["Syntin Petrol Co"]
	if not pumps or not fuelShop then return false end
	local source, budget = purchaseBudget()
	local candidates = {}
	local cheapestRequired = nil
	for _, fuelName in ipairs({ "Gasoline 87", "Gasoline 90" }) do
		local compact = fuelName:gsub("%s+", "")
		local current = pumps:GetAttribute(compact)
		local maximum = pumps:GetAttribute(compact .. "_Max") or pumps:GetAttribute("Max" .. compact)
		local buying = pumps:GetAttribute("Buying_" .. compact)
		local requested = Hub.FuelRequests[compact]
		if type(current) == "number" and type(maximum) == "number" and maximum > 0 and not (type(buying) == "number" and buying > 0) and (requested or current / maximum <= Hub.FuelThreshold) then
			local missing = maximum - current
			for index, package in ipairs(fuelShop[fuelName] or {}) do
				local liters = tonumber(package[1]) or 0
				local price = tonumber(package[2]) or math.huge
				if liters > 0 and liters <= missing then
					cheapestRequired = math.min(cheapestRequired or price, price)
					if price <= budget + 0.001 then table.insert(candidates,{FuelName=fuelName,Compact=compact,Index=index,Liters=liters,Price=price}) end
				end
			end
		end
	end
	table.sort(candidates,function(a,b) if a.Price == b.Price then return a.Liters < b.Liters end return a.Price < b.Price end)
	local chosen = candidates[1]
	if chosen and buyItem("Syntin Petrol Co",chosen.FuelName,chosen.Index,1,chosen.Price,"FuelLiters",chosen.Liters) then Hub.FuelRequests[chosen.Compact] = nil return true end
	if cheapestRequired then markFundingWait(source,budget,cheapestRequired) end
	return false
end

local function rounded(value, increment)
	return math.floor(value / increment + 0.5) * increment
end

local function buildStackGroups()
	local shelves = root("Shelves")
	local storage = root("Storage")
	if not shelves or not storage then
		return {}
	end
	local columns = {}
	for _, shelf in ipairs(shelves:GetChildren()) do
		local content = shelf:FindFirstChild("Content")
		if content then
			for _, model in ipairs(content:GetChildren()) do
				local stock = storage:FindFirstChild(model.Name)
				local cur = model:GetAttribute("CurStack")
				local max = model:GetAttribute("MaxStack")
				if model:IsA("Model") and stock and type(cur) == "number" and type(max) == "number" and model:GetAttribute("CanStack") then
					local pivot = model:GetPivot()
					local position = pivot.Position
					local columnKey = model.Name .. ":" .. tostring(rounded(position.X, 0.05)) .. ":" .. tostring(rounded(position.Z, 0.05))
					columns[columnKey] = columns[columnKey] or {
						Name = model.Name,
						Stock = stock,
						Items = {},
						ColumnKey = columnKey,
					}
					table.insert(columns[columnKey].Items, model)
				end
			end
		end
	end
	local groups = {}
	for _, column in pairs(columns) do
		table.sort(column.Items, function(a, b)
			return a:GetPivot().Position.Y < b:GetPivot().Position.Y
		end)
		local cluster = nil
		local clusterIndex = 0
		local previousItem = nil
		for _, item in ipairs(column.Items) do
			local startNew = false
			if previousItem then
				local previousY = previousItem:GetPivot().Position.Y
				local currentY = item:GetPivot().Position.Y
				local _, previousSize = previousItem:GetBoundingBox()
				local _, currentSize = item:GetBoundingBox()
				local gapLimit = math.max(previousSize.Y, currentSize.Y) * 1.8 + 0.2
				local previousCur = previousItem:GetAttribute("CurStack") or 0
				local currentCur = item:GetAttribute("CurStack") or 0
				if currentY - previousY > gapLimit or currentCur <= previousCur then
					startNew = true
				end
			end
			if not cluster or startNew then
				clusterIndex = clusterIndex + 1
				cluster = {
					Name = column.Name,
					Stock = column.Stock,
					Items = {},
					Key = column.ColumnKey .. ":" .. tostring(clusterIndex),
				}
				table.insert(groups, cluster)
			end
			table.insert(cluster.Items, item)
			previousItem = item
		end
	end
	for _, group in ipairs(groups) do
		table.sort(group.Items, function(a, b)
			local ac = a:GetAttribute("CurStack") or 0
			local bc = b:GetAttribute("CurStack") or 0
			if ac == bc then
				return a:GetPivot().Position.Y < b:GetPivot().Position.Y
			end
			return ac < bc
		end)
		group.Top = group.Items[#group.Items]
		group.Previous = group.Items[#group.Items - 1]
	end
	return groups
end

local function demandedProducts()
	local demand = {}
	for _, group in ipairs(buildStackGroups()) do
		local top = group.Top
		if top and (top:GetAttribute("CurStack") or 0) < (top:GetAttribute("MaxStack") or 0) then
			demand[group.Name] = true
		end
	end
	return demand
end

local function buyProductStep()
	if not Hub.AutoBuyProducts then return false end
	local storage = root("Storage")
	if not storage then return false end
	local source, budget = purchaseBudget()
	local candidates = {}
	local cheapestRequired = nil
	for productName in pairs(demandedProducts()) do
		local stock = storage:FindFirstChild(productName)
		local mapping = ProductShopMap[productName]
		if stock and mapping then
			local current = stock:GetAttribute("Storage") or 0
			local maximum = stock:GetAttribute("MaxStorage") or current
			if current <= Hub.ProductMinimum and maximum > current then
				local unitPrice = tonumber(mapping.Data[2]) or 0
				local capacity = math.max(0,maximum-current)
				if capacity > 0 and unitPrice >= 0 then
					cheapestRequired = math.min(cheapestRequired or unitPrice,unitPrice)
					local affordable = unitPrice > 0 and math.floor((budget+0.001)/unitPrice) or capacity
					local amount = Hub.CheapestPurchases and math.min(1,capacity,affordable) or math.min(capacity,10,affordable)
					if amount >= 1 then table.insert(candidates,{Name=productName,Mapping=mapping,UnitPrice=unitPrice,Amount=amount}) end
				end
			end
		end
	end
	table.sort(candidates,function(a,b) if a.UnitPrice == b.UnitPrice then return a.Name < b.Name end return a.UnitPrice < b.UnitPrice end)
	local chosen=candidates[1]
	if chosen and buyItem(chosen.Mapping.Shop,chosen.Mapping.Category,chosen.Name,chosen.Amount,chosen.UnitPrice*chosen.Amount,"ProductsBought",chosen.Amount) then return true end
	if cheapestRequired then markFundingWait(source,budget,cheapestRequired) end
	return false
end

local function buyMechanicStockStep()
	if not Hub.AutoMechanicStock then return false end
	local storage=root("Storage")
	local shop=StatHolder.Shops and StatHolder.Shops["Zal's Auto Parts"]
	if not storage or not shop then return false end
	local source, budget = purchaseBudget()
	local candidates={}
	local cheapestRequired=nil
	for itemName,categoryName in pairs(MechanicCategory) do
		local stock=storage:FindFirstChild(itemName)
		local data=shop[categoryName] and shop[categoryName][itemName]
		if stock and data then
			local current=stock:GetAttribute("Storage") or 0
			local maximum=stock:GetAttribute("MaxStorage") or current
			if current <= Hub.MechanicMinimum and maximum > current then
				local unitPrice=tonumber(data[2]) or 0
				local capacity=math.max(0,maximum-current)
				cheapestRequired=math.min(cheapestRequired or unitPrice,unitPrice)
				local affordable=unitPrice > 0 and math.floor((budget+0.001)/unitPrice) or capacity
				local amount=Hub.CheapestPurchases and math.min(1,capacity,affordable) or math.min(capacity,10,affordable)
				if amount >= 1 then table.insert(candidates,{Name=itemName,Category=categoryName,UnitPrice=unitPrice,Amount=amount}) end
			end
		end
	end
	table.sort(candidates,function(a,b) if a.UnitPrice == b.UnitPrice then return a.Name < b.Name end return a.UnitPrice < b.UnitPrice end)
	local chosen=candidates[1]
	if chosen and buyItem("Zal's Auto Parts",chosen.Category,chosen.Name,chosen.Amount,chosen.UnitPrice*chosen.Amount,"MechanicPartsBought",chosen.Amount) then return true end
	if cheapestRequired then markFundingWait(source,budget,cheapestRequired) end
	return false
end

local UpgradePromptNames={BuyExpansion=true,BuyStorageExpansion=true,BuyShelf=true,BuyPump=true,BuyParkingSpot=true,BuySolarGenerator=true,BuySolarBattery=true,BuyFreezer=true,BuyFresh=true,BuySelfCheckout=true,BuyWasher=true,BuyCleaner=true,BuyBusStop=true,BuySecurityGate=true,UpgradePump=true,UpgradeCharger=true,AutoWindowCleaner=true,UpgradeFuelCapacity=true,BuyParkingMeter=true,BuyPressureWasher=true,BuyAutoWash=true,BuyUpgrade=true}

local function stationUpgradePrice(prompt)
	local price=tonumber(((prompt.ActionText or ""):match("%$([%d,%.]+)") or ""):gsub(",", ""))
	if price then return price end

	if prompt.Name == "BuyStorageExpansion" then
		local storage=root("StorageSystem")
		local mirror=storage and storage:FindFirstChild("Mirror")
		local ui=mirror and mirror:FindFirstChild("MirrorUI")
		local label=ui and ui:FindFirstChild("Price")
		return label and tonumber((label.Text or ""):match("%$([%d%.]+)")) or nil
	end
	return nil
end

local function stationUpgradePrompts()
	local out={}
    for prompt in index.Prompts do
				if prompt:IsA("ProximityPrompt") and prompt.Enabled and cooldownReady(prompt) and UpgradePromptNames[prompt.Name] and string.find(string.lower(prompt.ObjectText or ""),"station funds",1,true) then
					local price=stationUpgradePrice(prompt)
					if price then table.insert(out,{Prompt=prompt,Price=price}) end
				end
	end
	return out
end

local expMod = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Expansion")
local expFunc = expMod and expMod:FindFirstChild("RemoteFunction")
local expAPI
local expPending
local function modernExpansion(station, budget)
    if not modern or not Hub.ExpansionPriority or not expFunc or not expFunc:IsA("RemoteFunction") then return false end
    if expFunc:GetAttribute("RelocationBusy") == true or expFunc:GetAttribute("RelocationVoteActive") == true then return false end
    local level = tonumber(station:GetAttribute("Station_Level"))
    local nextLevel = level and level+1
    local exp = nextLevel and StatHolder.Expansions and StatHolder.Expansions[nextLevel]
    if not exp or type(StatHolder.PlayerHasPermission) ~= "function" then return false end
    local ok, allowed = pcall(StatHolder.PlayerHasPermission, LocalPlayer, "RelocateStation")
    if not ok or allowed ~= true then return false end
    if not expAPI then
        local good, api = pcall(require, expMod)
        if not good or type(api) ~= "table" or type(api.GetRenovationRequirements) ~= "function" then return false end
        expAPI = api
    end
    local req = exp.Requirements
    if type(req) ~= "table" then return false end
    local initial = tonumber(req.StationFunds)
    if not initial or initial > math.min(budget, Hub.UpgradeSpendCap) then return false end
    local good, benefit = pcall(expFunc.InvokeServer, expFunc, "GetRenovationBenefit")
    if not good or type(benefit) ~= "boolean" then return false end
    local valid, requirements = pcall(expAPI.GetRenovationRequirements, exp, benefit)
    if not valid or type(requirements) ~= "table" then return false end
    local price = tonumber(requirements.StationFunds)
    if not price or price < 0 or price > math.min(budget, Hub.UpgradeSpendCap) then return false end
    for key, amount in requirements do
        if type(amount) ~= "number" then return false end
        if key == "StationRating" then
            if (tonumber(station:GetAttribute("Rating")) or 0) < amount then return false end
        elseif key == "ProductAssortment" then
            local seen, count = {}, 0
            for _, obj in game:GetService("CollectionService"):GetTagged("ShelfSurface") do
                local name = obj:GetAttribute("CurrentProduct")
                if obj:IsDescendantOf(workspace) and type(name) == "string" and name ~= "" and (tonumber(obj:GetAttribute("Amount")) or 0) > 0 and not seen[name] then
                    seen[name] = true
                    count += 1
                end
            end
            if count < amount then return false end
        elseif key ~= "StationFunds" then
            return false
        end
    end
    if not Hub.Enabled or Hub.Paused or price > availableFunds("Station") then return false end
    Hub.UpgradeReadyAt = now() + 60
    setStatus("Renovating: " .. tostring(exp.DisplayName or nextLevel))
    local sent, result, delay = pcall(expFunc.InvokeServer, expFunc, "Relocate", {nextLevel, benefit})
    if type(delay) == "number" then Hub.UpgradeReadyAt = now() + math.max(60, delay) end
    if sent and type(result) == "number" and result >= nextLevel then
        Hub.Stats.StationUpgrades += 1
        reserveFunds("Station", price, 5)
        setStatus("Renovation accepted: level " .. result)
        return true
    end
    if sent and result ~= false and result ~= nil then
        expPending = {Level=nextLevel, Until=now()+60}
        reserveFunds("Station", price, 5)
        return true
    end
    setStatus("Renovation rejected")
    return false
end

local function stationUpgradeStep(expOnly)
	if characterBusy() or Hub.Resting or not Hub.AutoStationUpgrades or now() < (Hub.NextUpgradeCheck or 0) or now() < (Hub.UpgradeReadyAt or 0) or workspace:GetAttribute("FinishedUpgrading") == false or LocalPlayer:GetAttribute("Permission_BuyStationUpgrades") == false then return false end
	Hub.NextUpgradeCheck=now()+math.max(2,tonumber(Hub.UpgradeCheckInterval) or 5)
	local budget=availableFunds("Station")
    local station = root("Station")
    if not station or station:GetAttribute("Power_Available") == false or (station:GetAttribute("Power_Deficit") or 0) > 0.01 then return false end
    local tanks = fuelRoot()
    if tanks then
        for name, value in tanks:GetAttributes() do
            if type(value) == "number" and name:sub(-4) ~= "_Max" then
                local cap = tanks:GetAttribute(name .. "_Max")
                if type(cap) == "number" and cap > 0 and value / cap < math.max(Hub.FuelThreshold, 0.35) then return false end
            end
        end
    end
    local expBudget = Hub.AutoManager and math.min(budget*Hub.ManagerShare, math.max(0,budget-20)) or math.min(budget*Hub.UpgradeFraction,math.max(0,budget-15))
    budget = math.min(budget * Hub.UpgradeFraction, math.max(0, budget - 15))
    if expPending then
        if (tonumber(station:GetAttribute("Station_Level")) or 0) >= expPending.Level then
            Hub.Stats.StationUpgrades += 1
            expPending = nil
        elseif now() < expPending.Until then return false
        else expPending = nil end
    end
    if modernExpansion(station, math.max(budget,expBudget)) then return true end
    if expOnly then return false end
	local candidates={}
	for _,candidate in ipairs(stationUpgradePrompts()) do
		if candidate.Price <= math.max(0,tonumber(Hub.UpgradeSpendCap) or 0) and candidate.Price <= budget+0.001 then
			local rank=3
			if Hub.ExpansionPriority and candidate.Prompt.Name=="BuyExpansion" then rank=1 elseif Hub.ExpansionPriority and candidate.Prompt.Name=="BuyStorageExpansion" then rank=2 end
			candidate.Rank=rank
			table.insert(candidates,candidate)
		end
	end
	table.sort(candidates,function(a,b) if a.Rank ~= b.Rank then return a.Rank < b.Rank end if a.Price ~= b.Price then return a.Price < b.Price end return a.Prompt:GetFullName() < b.Prompt:GetFullName() end)
	local chosen=candidates[1]
	if not chosen then return false end
    setCooldown(chosen.Prompt, 15)
	if moveAndPrompt(chosen.Prompt, "Buying station upgrade: " .. chosen.Prompt.ActionText) then
        reserveFunds("Station", chosen.Price, 5)
        Hub.UpgradeReadyAt = now() + math.max(5, chosen.Price / 50)
        Hub.Stats.StationUpgrades = Hub.Stats.StationUpgrades + 1
        return true
    end
	return false
end

local pendingOrders = {}
local orderBackoff = {}
local deliveryAt = 0
local function slots(includeFull)
    local out = {}
    local shelves = root("Shelves")
    if shelves then
        for _, shelf in ipairs(shelves:GetChildren()) do
            for _, part in ipairs(shelf:GetChildren()) do
                local name = part:GetAttribute("CurrentProduct")
                local amount = part:GetAttribute("Amount")
                local cap = part:GetAttribute("Max")
                if part:IsA("BasePart") and part.Name:match("^Valid_") and type(name) == "string" and name ~= "" and type(amount) == "number" and type(cap) == "number" and cap > 0 and (includeFull or cap > amount) then
                    out[#out+1] = {Name=name, Shelf=shelf, Part=part, Amount=amount, Need=math.max(0,cap-amount)}
                end
            end
        end
    end
    table.sort(out, function(a,b) return a.Amount < b.Amount end)
    return out
end

local function stockBoxes()
    local out = {}
    for _, folder in {root("StorageShelves"), root("DeliveryFolder"), root("Garage")} do
        for _, obj in ipairs(folder:GetDescendants()) do
            local name = obj:GetAttribute("Content")
            local qty = obj:GetAttribute("Amount")
            if type(name) == "string" and name ~= "" and type(qty) == "number" and qty > 0 and (obj:IsA("BasePart") or obj:IsA("Model")) then
                out[#out+1] = {Obj=obj, Name=name, Amount=qty}
            end
        end
    end
    return out
end

Hub.Manager = (function()
    local m = {Next=0, ScanAt=0, ReviewAt=0, Reviews={}, Demand={}, Missing={}, Backoff={}, Status="Starting"}
    local cs = game:GetService("CollectionService")
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local products = assets and assets:FindFirstChild("Products")
    local place = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("PlacementHandler")
    local rf = place and place:FindFirstChild("RemoteFunction")
    local reviews = remotes and remotes:FindFirstChild("StationReviews")
    local kinds = {Default="Shelf_Normal_Old",Fresh="Shelf_Fresh",Cold="Shelf_Cold",Frozen="Shelf_Frozen",Hot="Shelf_Hot"}
    local api
    Hub.Stats.LicensesBought = 0
    Hub.Stats.EquipmentBought = 0
    Hub.Stats.EquipmentPlaced = 0
    Hub.Stats.ExpansionSpend = 0
    if reviews and reviews:IsA("RemoteEvent") then
        connect(reviews.OnClientEvent,function(action,data)
            if action ~= "UpdateReviews" or type(data) ~= "table" then return end
            m.Reviews = type(data.RecentReviews)=="table" and data.RecentReviews or {}
            for _, r in m.Reviews do if type(r)=="table" then m.ReviewId=math.max(m.ReviewId or 0,tonumber(r.Id) or 0) end end
            m.Scores = data.StationReviews
            m.ScanAt = 0
        end)
    end
    local function perm(name)
        local ok, yes = pcall(StatHolder.PlayerHasPermission,LocalPlayer,name)
        return ok and yes == true
    end
    local function price(name)
        local info = StatHolder.Shop[name]
        return info and tonumber(info.BuyPrice or info.Price) or 0
    end
    local function reviewCache()
        local pg=LocalPlayer:FindFirstChild("PlayerGui")
        local ui=pg and pg:FindFirstChild("GameUI")
        local mon=ui and ui:FindFirstChild("Monitor")
        local screen=mon and mon:FindFirstChild("Screen")
        local win=screen and screen:FindFirstChild("Window")
        local panel=win and win:FindFirstChild("StationReviews")
        local recent=panel and panel:FindFirstChild("Recent")
        if not recent then return end
        local found={}
        local newest=0
        for _, row in recent:GetChildren() do
            local id=tonumber(row.Name:match("^Review_(%d+)$"))
            local msg=row:FindFirstChild("ReviewText")
            if id and msg and (msg:IsA("TextLabel") or msg:IsA("TextButton")) then
                found[#found+1]={Id=id,Text=msg.Text}
                newest=math.max(newest,id)
            end
        end
        if #found>0 and newest>=(m.ReviewId or 0) then
            m.ReviewId=newest
            m.Reviews=found
        end
        if type(StatHolder.StationReviews)=="table" then m.Scores=StatHolder.StationReviews end
    end
    local function compatible(part,name)
        local info = StatHolder.Shop[name]
        if not info or not part or not part.Parent then return false end
        local cond = part:GetAttribute("Condition") or part.Parent:GetAttribute("Condition") or "Default"
        local cat = part:GetAttribute("Category") or part.Parent:GetAttribute("Category")
        return (not cat or cat == info.Category) and cond == (info.Condition or "Default")
    end
    function m.Scan(force)
        if not force and now()<m.ScanAt then return end
        m.ScanAt = now()+3
        if Hub.AutoManager and Hub.Enabled and not Hub.Paused and reviews and now()>=m.ReviewAt then
            m.ReviewAt = now()+45
            reviews:FireServer("UpdateReviews")
        end
        reviewCache()
        local assigned, stocked, free, counts = {}, {}, {}, {}
        local shelves = root("Shelves")
        if shelves then
            for _, p in cs:GetTagged("ShelfSurface") do
                if p:IsA("BasePart") and p:IsDescendantOf(shelves) then
                    local name = p:GetAttribute("CurrentProduct")
                    local amount = tonumber(p:GetAttribute("Amount")) or 0
                    local cond = p:GetAttribute("Condition") or p.Parent:GetAttribute("Condition") or "Default"
                    if type(name)=="string" and name~="" then
                        assigned[name] = true
                        if amount>0 then stocked[name]=true end
                    elseif amount<=0 then
                        free[#free+1] = p
                        counts[cond] = (counts[cond] or 0)+1
                    end
                end
            end
        end
        local wanted, hits = {}, {}
        local issues = {Clean=0,Refuel=0,Cashier=0,Comfort=0}
        local terms = {Clean={"dirty","filthy","smelled unpleasant","not look like the station had been cleaned","insides looked like outside","no trash bin"},Refuel={"never refueled","no fuel","fuel pump","refueling queue","waited for fuel"},Cashier={"checkout line","checkout queue","waited to pay","queue was full"},Comfort={"too cold","too hot","uncomfortable","freezing","temperature"}}
        for _, r in m.Reviews do
            local msg=type(r)=="table" and r.Text
            if type(msg)=="string" then
                local low=msg:lower()
                for key, group in terms do
                    for _, term in group do
                        if low:find(term,1,true) then issues[key]+=1; break end
                    end
                end
            end
        end
        m.Issues=issues
        if products then
            for name, info in StatHolder.Shop do
                local obj = products:FindFirstChild(name)
                local cond = info.Condition or "Default"
                if info.Category=="General" and kinds[cond] and obj then
                    local count = 0
                    for _, r in m.Reviews do
                        local msg = type(r)=="table" and r.Text
                        if type(msg)=="string" and msg:lower():find(name:lower(),1,true) and (tonumber(r.Rating) or 0)<5 then count+=1 end
                    end
                    hits[name]=count
                    local unlocked = obj:GetAttribute("Unlocked")==true
                    local license = tonumber(info.License)
                    if not assigned[name] and (unlocked or (license and license>=0)) then
                        wanted[#wanted+1]={Name=name, Cond=cond, Hits=count, Unlocked=unlocked, License=license or 0, Obj=obj, Price=price(name)}
                    end
                end
            end
        end
        table.sort(wanted,function(a,b)
            if a.Hits~=b.Hits then return a.Hits>b.Hits end
            if a.Unlocked~=b.Unlocked then return a.Unlocked end
            if a.License~=b.License then return a.License<b.License end
            if a.Price~=b.Price then return a.Price<b.Price end
            return a.Name<b.Name
        end)
        table.sort(free,function(a,b) return a:GetFullName()<b:GetFullName() end)
        local demand, used = {}, {}
        if Hub.AutoManager and Hub.AutoAssortment then
            for _, entry in wanted do
                if entry.Unlocked or Hub.AutoLicense then
                    for _, p in free do
                        if not used[p] and compatible(p,entry.Name) then
                            used[p]=true
                            entry.Part=p
                            demand[entry.Name]=entry
                            break
                        end
                    end
                end
            end
        end
        local n, total = 0,0
        for _ in stocked do n+=1 end
        for _ in assigned do total+=1 end
        m.Stocked, m.Assigned = n,total
        m.Free, m.Demand, m.Missing, m.Counts = free,demand,wanted,counts
        m.Hits=hits
        local st = root("Station")
        local lv = st and tonumber(st:GetAttribute("Station_Level")) or 1
        local exp = StatHolder.Expansions and StatHolder.Expansions[lv+1]
        m.Target = exp and exp.Requirements and tonumber(exp.Requirements.ProductAssortment) or nil
        m.NextRating = exp and exp.Requirements and tonumber(exp.Requirements.StationRating) or nil
        m.NextPrice = exp and exp.Requirements and tonumber(exp.Requirements.StationFunds) or nil
    end
    function m.ExpansionCost()
        if not Hub.AutoManager or not Hub.AutoStationUpgrades or not Hub.ExpansionPriority then return nil end
        m.Scan()
        local st=root("Station")
        local lv=st and tonumber(st:GetAttribute("Station_Level"))
        local exp=lv and StatHolder.Expansions and StatHolder.Expansions[lv+1]
        local req=exp and exp.Requirements
        if type(req)~="table" then return nil end
        for k,v in req do
            if type(v)~="number" then return nil end
            if k=="StationRating" then
                if (tonumber(st:GetAttribute("Rating")) or 0)<v then return nil end
            elseif k=="ProductAssortment" then
                if (m.Stocked or 0)<v then return nil end
            elseif k~="StationFunds" then return nil end
        end
        return tonumber(req.StationFunds)
    end
    function m.Slot(name)
        if not Hub.AutoManager or not Hub.AutoAssortment then return nil end
        m.Scan()
        local e=m.Demand[name]
        local p=e and e.Part
        if p and p.Parent and (tonumber(p:GetAttribute("Amount")) or 0)<=0 and (p:GetAttribute("CurrentProduct") or "")=="" and compatible(p,name) then
            return {Name=name,Shelf=p.Parent,Part=p,Amount=0,Need=Hub.StarterStock}
        end
        return nil
    end
    local function budget()
        local cash = availableFunds("Station")
        return math.max(0,math.min(cash*Hub.ManagerShare,cash-20,Hub.UpgradeSpendCap))
    end
    local function affordable(cost)
        return type(cost)=="number" and cost==cost and cost>=0 and cost<=budget()+0.001
    end
    local function equipment(name)
        local info = StatHolder.PlacementShop and StatHolder.PlacementShop[name]
        if not info or not rf or not rf:IsA("RemoteFunction") then return false end
        if (m.Backoff[name] or 0)>now() then return false end
        local platforms = root("PlacementPlatforms")
        if not platforms then return false end
        local spot
        for _, p in cs:GetTagged(info.Platform) do
            if p:IsA("BasePart") and p:IsDescendantOf(platforms) and p:GetAttribute("Content")=="" and (not spot or p.Name<spot.Name) then spot=p end
        end
        if not spot then return false end
        if not api then
            local ok, lib = pcall(require,place)
            if ok and type(lib)=="table" then api=lib end
        end
        local stock = api and api.PlacementStock
        local owned = type(stock)=="table" and (tonumber(stock[name]) or 0)>0
        local cost = 0
        if not owned then
            if not perm("BuyPlacementItems") then return false end
            cost = tonumber(info.Price)
            if not affordable(cost) then return false end
            local ok, q = pcall(rf.InvokeServer,rf,"GetEquipmentPrices",info.Platform)
            if ok and type(q)=="table" and tonumber(q[name]) then cost=tonumber(q[name]) end
            if not affordable(cost) then return false end
        elseif not perm("PlacePlacementItems") then return false end
        if Hub.Paused or not Hub.Enabled or not Hub.AutoEquipment or spot:GetAttribute("Content")~="" or not affordable(cost) then return false end
        m.Backoff[name]=now()+30
        m.Status=(owned and "Placing " or "Buying ")..(info.DisplayName or name)
        setStatus(m.Status)
        local before=rawFunds("Station")
        local ok, result = pcall(rf.InvokeServer,rf,owned and "Place" or "BuyItem",owned and {spot,name} or {spot,name,cost})
        if ok and type(result)=="table" then
            if api and type(api.SetPlacementStock)=="function" then pcall(api.SetPlacementStock,result) end
            local untilAt=now()+2
            repeat task.wait(.1) until spot:GetAttribute("Content")==name or now()>=untilAt or not Hub.Enabled
            if spot:GetAttribute("Content")==name then
                if owned then Hub.Stats.EquipmentPlaced+=1 else
                    Hub.Stats.EquipmentBought+=1
                    Hub.Stats.ExpansionSpend+=math.max(0,before-rawFunds("Station"))
                    reserveFunds("Station",cost,3)
                end
                m.Scan(true)
                m.Next=now()+12
                return true
            end
        end
        m.Status="Equipment not confirmed: "..name
        return false
    end
    local function complaints(terms)
        local count=0
        for _, r in m.Reviews do
            local msg=type(r)=="table" and r.Text
            if type(msg)=="string" then
                local low=msg:lower()
                for _, t in terms do if low:find(t,1,true) then count+=1; break end end
            end
        end
        return count
    end
    local function shelfPlan()
        local platforms=root("PlacementPlatforms")
        local free=0
        if platforms then
            for _, p in cs:GetTagged("ShelfPlatform") do
                if p:IsA("BasePart") and p:IsDescendantOf(platforms) and p:GetAttribute("Content")=="" then free+=1 end
            end
        end
        if free==0 then return {} end
        local byCond={}
        for _, e in m.Missing do
            if not m.Demand[e.Name] and (e.Unlocked or Hub.AutoLicense) then
                local list=byCond[e.Cond] or {}
                list[#list+1]=e
                byCond[e.Cond]=list
            end
        end
        local models=assets and assets:FindFirstChild("Placement")
        models=models and models:FindFirstChild("Shelves")
        local choices={}
        if models then
            for _, obj in models:GetChildren() do
                local info=StatHolder.PlacementShop[obj.Name]
                local cond=obj:GetAttribute("Condition") or "Default"
                local missing=byCond[cond]
                local cost=info and tonumber(info.Price)
                if missing and #missing>0 and cost and cost>0 and (m.Counts[cond] or 0)==0 then
                    local slots=0
                    for _, part in obj:GetDescendants() do if part:IsA("BasePart") and part.Name:match("^Valid_") then slots+=1 end end
                    local count=math.min(slots,#missing)
                    local hits=0
                    for i=1,count do hits+=math.min(6,missing[i].Hits or 0) end
                    local diversity=math.max(0,(m.Target or 0)-(m.Stocked or 0))
                    local score=count*(diversity>0 and 8 or 4)+hits*2-cost*.07
                    if free<=2 then score+=count*5 end
                    if count>0 then choices[#choices+1]={Name=obj.Name,Score=score,Count=count,Cost=cost} end
                end
            end
        end
        table.sort(choices,function(a,b) if a.Score~=b.Score then return a.Score>b.Score end if a.Cost~=b.Cost then return a.Cost<b.Cost end return a.Name<b.Name end)
        return choices
    end
    function m.Step()
        if not modern or not Hub.AutoManager or not Hub.Enabled or Hub.Paused or characterBusy() or Hub.Resting or now()<m.Next then return false end
        if workspace:GetAttribute("StaticTransitioning") or workspace:GetAttribute("FinishedUpgrading")==false then return false end
        m.Next=now()+8
        m.Scan(true)
        if not canPurchase() or next(pendingOrders) then m.Status="Waiting for deliveries"; return false end
        if Hub.AutoAssortment and Hub.AutoLicense and Hub.AutoBuyProducts and perm("PuchaseStock") then
            for _, entry in m.Missing do
                if m.Demand[entry.Name] and not entry.Unlocked and affordable(entry.License+entry.Price*Hub.StarterStock) and (m.Backoff[entry.Name] or 0)<=now() then
                    m.Backoff[entry.Name]=now()+45
                    m.Status="Unlocking "..entry.Name
                    setStatus(m.Status)
                    local before=rawFunds("Station")
                    local ok, result=pcall(ShopFunc.InvokeServer,ShopFunc,"Unlock",entry.Name)
                    if ok and result then
                        local untilAt=now()+2
                        repeat task.wait(.1) until entry.Obj:GetAttribute("Unlocked")==true or now()>=untilAt or not Hub.Enabled
                        if entry.Obj:GetAttribute("Unlocked")==true then
                            Hub.Stats.LicensesBought+=1
                            Hub.Stats.ExpansionSpend+=math.max(0,before-rawFunds("Station"))
                            reserveFunds("Station",entry.License,3)
                            m.Scan(true)
                            m.Next=now()+12
                            return true
                        end
                    end
                    m.Status="License not confirmed: "..entry.Name
                    return false
                end
            end
        end
        if not Hub.AutoEquipment or not Hub.AutoStationUpgrades then return false end
        local st = root("Station")
        local tanks = fuelRoot()
        local cur = tanks and tonumber(tanks:GetAttribute("Electricity"))
        local cap = tanks and tonumber(tanks:GetAttribute("Electricity_Max"))
        local low = cur and cap and cap>0 and cur/cap<0.5
        if st and st:GetAttribute("Power_HasGrid")~=true and (low or (tonumber(st:GetAttribute("Power_Deficit")) or 0)>0) then
            if equipment("Solar_Panel_Basic") or equipment("Solar_Panel_DIY") then return true end
        end
        local expansion=m.ExpansionCost()
        if expansion then
            m.Status=string.format("Saving for renovation ($%.0f)",expansion)
            return false
        end
        if Hub.AutoAssortment and Hub.AutoBuyProducts then
            if next(m.Demand) then m.Status="Filling new shelves"; return false end
            for _, choice in shelfPlan() do
                if equipment(choice.Name) then return true end
            end
        end
        if not low and complaints({"checkout line","checkout queue","waited to pay","queue was full"})>=2 then
            if equipment("SelfCheckout_Basic") or equipment("Checkout_Compact_Old") then return true end
        end
        if not low and complaints({"no fuel","fuel pump","refueling queue","waited for fuel"})>=3 then
            if equipment("FuelPump_Mk1") then return true end
        end
        if complaints({"no parking","parking was full","nowhere to park"})>=2 then
            if equipment("BasicParking") then return true end
        end
        if not low and complaints({"no car wash","car wash was full","could not wash"})>=3 then
            if equipment("BasicCarWash") then return true end
        end
        if st and (tonumber(st:GetAttribute("Climate_ComfortMultiplier")) or 1)<0.9 and not low then
            local ac=false
            for _, obj in cs:GetTagged("ACUnit") do if obj:IsDescendantOf(workspace) then ac=true; break end end
            if not ac and equipment("ModernAirCondition") then return true end
        end
        if ((m.Scores and (tonumber(m.Scores.Cleanliness) or 5)<4) or (m.Issues and m.Issues.Clean>=3)) and not low then
            if equipment("RobotCleaner_Basic") then return true end
            if affordable(85)==false then
                m.Status="Saving for cleaning equipment / renovation"
                return false
            end
        end
        if m.Target and m.Stocked>=m.Target and m.NextRating and st and (tonumber(st:GetAttribute("Rating")) or 0)<m.NextRating then
            m.Status=string.format("Renovation waiting for rating %.1f",m.NextRating)
            return false
        end
        m.Status=string.format("Monitoring | %d stocked%s",m.Stocked or 0,m.Target and "/"..m.Target or "")
        return false
    end
    return m
end)()

local function refreshOrders(stock)
    if not next(pendingOrders) then return end
    if not stock then
        stock = {}
        for _, box in stockBoxes() do stock[box.Name] = (stock[box.Name] or 0)+box.Amount end
        local char = getCharacter()
        local held = char and char:FindFirstChild("RestockBox")
        if held then
            local name, amt = held:GetAttribute("Content"), tonumber(held:GetAttribute("Amount"))
            if type(name) == "string" and amt then stock[name] = (stock[name] or 0)+amt end
        end
    end
    for name, entry in pendingOrders do
        if entry.Until <= now() or (stock[name] or 0) > entry.Before then pendingOrders[name] = nil end
    end
end

local function modernOrder()
    if not Hub.Enabled or Hub.Paused or not canPurchase() or workspace:GetAttribute("StaticTransitioning") then return false end
    local _, budget = purchaseBudget()
    if budget <= 0 then return false end
    local stock, wanted, choices = {}, {}, {}
    local held = getCharacter() and getCharacter():FindFirstChild("RestockBox")
    for _, box in stockBoxes() do stock[box.Name] = (stock[box.Name] or 0) + box.Amount end
    if held then
        local name, amt = held:GetAttribute("Content"), tonumber(held:GetAttribute("Amount"))
        if type(name) == "string" and amt then stock[name] = (stock[name] or 0) + amt end
    end
    refreshOrders(stock)
    if now() < deliveryAt or next(pendingOrders) then return false end
    local function need(name, qty, rank, stat)
        if pendingOrders[name] or (orderBackoff[name] or 0) > now() or qty < 1 then return end
        local old = wanted[name]
        if not old or rank < old.Rank then
            wanted[name] = {Count=math.floor(qty), Rank=rank, Stat=stat}
        end
    end
    local tanks = fuelRoot()
    local feedback=Hub.AutoManager and Hub.ReviewPriority
    if feedback then Hub.Manager.Scan() end
    local issues=feedback and Hub.Manager.Issues or {}
    if Hub.AutoBuyFuel and tanks then
        for name, data in StatHolder.Shop do
            if data.Category == "Fuel" and name ~= "Electricity" then
                local cur, cap = tanks:GetAttribute(name), tanks:GetAttribute(name .. "_Max")
                if type(cur) == "number" and type(cap) == "number" and cap > 0 then
                    local req = Hub.FuelRequests[name]
                    if req or cur / cap <= math.max(Hub.FuelThreshold, (issues.Refuel or 0)>0 and 0.45 or 0.25) then
                        local target = math.min(cap, math.max(cap * math.max(Hub.FuelTarget, Hub.FuelThreshold+0.1,(issues.Refuel or 0)>0 and 0.85 or 0), type(req) == "number" and req or 0))
                        need(name, math.min(50, math.max(0, math.ceil(target-cur-(stock[name] or 0)))), req and 1 or 2, "FuelLiters")
                    end
                end
            end
        end
    end
    if Hub.AutoBuyProducts then
        local totals = {}
        for _, entry in slots(true) do
            local x = totals[entry.Name] or {Need=0, Amount=0}
            x.Need += entry.Need
            x.Amount += entry.Amount
            totals[entry.Name] = x
        end
        for name, x in totals do
            local cap = x.Need + x.Amount
            local popular = feedback and (Hub.Manager.Hits and Hub.Manager.Hits[name] or 0)>0
            local floor = math.min(cap, math.max(Hub.ProductMinimum, math.min(popular and 12 or 8, math.ceil(cap*(popular and 0.5 or 0.25)))))
            local onHand = x.Amount + (stock[name] or 0)
            if onHand <= floor then
                local target = math.min(cap, math.max(floor+4, math.ceil(cap*math.max(Hub.ProductTarget,popular and 0.8 or 0))))
                if popular and cap<=10 and root("StorageShelves") then target+=math.min(4,cap) end
                local qty = math.min(Hub.ProductBatch, math.max(0, target-onHand))
                need(name, qty, (x.Amount == 0 or popular) and 3 or 4, "ProductsBought")
            end
        end
    end
    if Hub.AutoBuyProducts and Hub.AutoManager and Hub.AutoAssortment then
        Hub.Manager.Scan()
        for name, entry in Hub.Manager.Demand do
            if entry.Obj:GetAttribute("Unlocked")==true and Hub.Manager.Slot(name) then
                need(name,math.max(0,Hub.StarterStock-(stock[name] or 0)),entry.Hits>0 and 3 or 4,"ProductsBought")
            end
        end
    end
    if Hub.AutoMechanicStock then
        local g = root("Garage")
        local gs = g and g:FindFirstChild("Storage")
        if gs and availableFunds("Station") > 30 then
            for name, attr in {["Door (Left)"]="Door_Left",["Door (Right)"]="Door_Right",["Mirror (Left)"]="Mirror_Left",["Mirror (Right)"]="Mirror_Right",Wheel="Tires",Brakedisk="Brake_Discs"} do
                local amt = gs:GetAttribute(attr)
                if type(amt) == "number" and amt < Hub.MechanicMinimum then
                    need(name, math.min(3, Hub.MechanicMinimum-amt-(stock[name] or 0)), 5, "MechanicPartsBought")
                end
            end
        end
    end
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local products = assets and assets:FindFirstChild("Products")
    for name, entry in wanted do
        local obj = products and products:FindFirstChild(name)
        local data = StatHolder.Shop[name]
        if data and obj and obj:GetAttribute("Unlocked") ~= false then
            local cost = tonumber(data.BuyPrice or data.Price)
            choices[#choices+1] = {Name=name, Count=entry.Count, Rank=entry.Rank, Stat=entry.Stat, Garage=data.Category == "Garage" or entry.Rank == 5, Price=cost or math.huge}
        end
    end
    table.sort(choices, function(a,b)
        if a.Rank ~= b.Rank then return a.Rank < b.Rank end
        if a.Price ~= b.Price then return a.Price < b.Price end
        return a.Name < b.Name
    end)
    if #choices == 0 then return false end

    local function getQuote(cart)
        local ok, q = pcall(StatHolder.GetStockOrderQuote, LocalPlayer, cart, false, 0, function(name)
            return cart[name] or 0
        end)
        if not ok or type(q) ~= "table" or type(q.Total) ~= "number" or q.Total ~= q.Total or q.Total < 0 or q.Total == math.huge or type(q.Items) ~= "table" then return nil end
        for name, qty in cart do
            if tonumber(q.Items[name]) ~= qty then return nil end
        end
        for name, qty in q.Items do
            if not cart[name] or tonumber(qty) ~= cart[name] then return nil end
        end
        return q
    end

    local function plan(limit, garage)
        if limit <= 0 then return nil end
        local cart, quote = {}, nil
        local fuelCost, count = 0, 0
        local maxTypes = Hub.BatchOrders and math.clamp(math.floor(Hub.BatchTypes),1,12) or 1
        local function add(entry, target)
            local name = entry.Name
            local old = cart[name] or 0
            if target <= old or (old == 0 and count >= maxTypes) then return end
            local low, high = old+1, target
            local best, qty
            while low <= high do
                local mid = math.floor((low+high)/2)
                cart[name] = mid
                local q = getQuote(cart)
                local valid = q and q.Total <= limit+0.001 and (entry.Rank <= 2 or q.Total-fuelCost <= limit*Hub.OrderFraction+0.001)
                if valid then
                    best, qty = q, mid
                    low = mid+1
                else
                    high = mid-1
                end
            end
            cart[name] = old > 0 and old or nil
            if best then
                cart[name] = qty
                quote = best
                if old == 0 then count += 1 end
            end
        end
        for _, entry in choices do
            if entry.Garage == garage and entry.Rank <= 2 then add(entry,entry.Count) end
        end
        fuelCost = quote and quote.Total or 0
        for _, entry in choices do
            if entry.Garage == garage and entry.Rank > 2 then
                add(entry,Hub.BatchOrders and math.min(entry.Count,4) or entry.Count)
            end
        end
        if Hub.BatchOrders then
            for _, entry in choices do
                if entry.Garage == garage and entry.Rank > 2 and cart[entry.Name] then add(entry,entry.Count) end
            end
        end
        return quote
    end

    local src = preferredFundingSource()
    if Hub.AllowWallet and now() < (Hub.ForceClientFundingUntil or 0) then src = "Client" end
    local limit = availableFunds(src)
    local quote = plan(limit,false) or plan(limit,true)
    if not quote and src == "Station" and Hub.AllowWallet then
        src = "Client"
        limit = availableFunds(src)
        quote = plan(limit,false) or plan(limit,true)
    end
    if not quote then return false end
    if not Hub.Enabled or Hub.Paused or not canPurchase() or quote.Total > availableFunds(src)+0.001 then return false end
    local types, total = 0, 0
    local orderNames = {}
    for name, qty in quote.Items do
        types += 1
        total += qty
        orderNames[#orderNames+1] = tostring(qty).."x "..name
    end
    table.sort(orderNames)
    Hub.LastPurchaseAt = now()
    Hub.LastPurchasePrice = quote.Total
    Hub.PurchaseReadyAt = now()+5
    setStatus(string.format("Ordering %d types ($%.2f)",types,quote.Total))
    local ok, result = pcall(function()
        return ShopFunc:InvokeServer("SendOrder", {quote.Items, false, src == "Client" and true or nil})
    end)
    if not Hub.Enabled then return false end
    if not ok or not result or (type(result) == "table" and result.Ok == false) then
        Hub.LastOrderError = tostring(result)
        Hub.Stats.OrderFailures = (Hub.Stats.OrderFailures or 0)+1
        for name in quote.Items do orderBackoff[name] = now()+20 end
        Hub.PurchaseReadyAt = now()+10
        setStatus("Batch order rejected")
        return false
    end
    local eta = math.max(0,tonumber(quote.DeliveryTime) or 0)
    deliveryAt = now()+math.max(5,eta+1)
    Hub.PurchaseReadyAt = deliveryAt
    Hub.DeliveryUntil = deliveryAt
    for name, qty in quote.Items do
        pendingOrders[name] = {Until=now()+math.max(45,eta+20), Before=stock[name] or 0}
        local entry = wanted[name]
        if entry then Hub.Stats[entry.Stat] += qty end
    end
    reserveFunds(src,quote.Total,3)
    Hub.Stats.Purchases += 1
    Hub.Stats.StockSpend = (Hub.Stats.StockSpend or 0)+quote.Total
    Hub.LastOrder = {Name=table.concat(orderNames,", "), Count=total, Types=types, Items=table.clone(quote.Items), Price=quote.Total, Source=src, DeliveryTime=eta}
    setStatus(string.format("Ordered %d types ($%.2f)",types,quote.Total))
    return true
end

local function purchaseStep()
	if now() < Hub.NextPurchaseCheck then
		return false
	end
	Hub.NextPurchaseCheck = now() + 0.5
	if not canPurchase() then
		return false
	end
    if modern then return modernOrder() end
	if buyFuelStep() then
		return true
	end
	if buyMechanicStockStep() then
		return true
	end
	if buyProductStep() then
		return true
	end
	return false
end

local function placeProduct(productName, target)
    Remote:FireServer("PlaceProduct", productName, target, true, 1)
end

local function resolvePendingStack()
	local pending = Hub.PendingStack
	if not pending then
		return
	end
	if now() - pending.Time < 1.2 then
		return
	end
	local storage = root("Storage")
    local stock = storage and storage:FindFirstChild(pending.Name)
	local current = stock and stock:GetAttribute("Storage") or pending.Storage
	if current < pending.Storage then
		Hub.Stats.Restocked = Hub.Stats.Restocked + 1
		Hub.BadStacks[pending.Key] = now() + 2
	else
		Hub.BadStacks[pending.Key] = now() + 60
	end
	Hub.PendingStack = nil
end

local function validatedStackTarget(group)
	local validate = getValidator()
    if not validate then return nil end
	local top = group.Top
	if not top or not top.Parent then
		return nil
	end
	local assetFolder = ReplicatedStorage:FindFirstChild("Assets")
	local products = assetFolder and assetFolder:FindFirstChild("Products")
	local template = products and products:FindFirstChild(group.Name)
	if not template then
		return nil
	end
	local clone = template:Clone()
	clone.Parent = workspace
	if clone.PrimaryPart then
		clone.PrimaryPart.Anchored = true
		pcall(function() clone.PrimaryPart.CollisionGroup = "Characters" end)
	end
	local delta
	local previous = group.Previous
	local cur = top:GetAttribute("CurStack") or 0
	if previous and previous.Parent and (previous:GetAttribute("CurStack") or -1) == cur - 1 then
		delta = top:GetPivot().Position - previous:GetPivot().Position
	else
		local _, size = top:GetBoundingBox()
		delta = Vector3.new(0, size.Y, 0)
	end
	local target = nil
	for step = 0, 24 do
		local offset
		if step == 0 then
			offset = 0
		else
			local amount = math.ceil(step / 2) * 0.01
			offset = step % 2 == 1 and amount or -amount
		end
		local candidate = top:GetPivot() + delta + Vector3.new(0, offset, 0)
		clone:PivotTo(candidate)
		local ok, valid = pcall(validate, clone, getCharacter())
		if ok and valid then
			target = candidate
			break
		end
	end
	clone:Destroy()
	return target
end

local modules = ReplicatedStorage:FindFirstChild("Modules")
local delivery = modules and modules:FindFirstChild("DeliveryAndHandling")
local product = ReplicatedStorage:FindFirstChild("ProductHandler")
local function miniObj(obj)
    local mod = obj and obj:FindFirstChild("Minigame")
    return mod and mod:FindFirstChild("MinigameRemote"), mod
end
local restMini, restMod = miniObj(delivery)
local scanMini = miniObj(product)
local mini
local scanStopAt = -math.huge
local nextScanAt = 0
local scanOwned = false

local function scanning()
    local char = getCharacter()
    return LocalPlayer:GetAttribute("TaskLock") == "ScanningItems" or (char and char:GetAttribute("PlayerAction") == "*SCANNING*")
end

local function releaseScanner()
    if not modern then return false end
    if now() - scanStopAt >= 1 then
        scanStopAt = now()
        nextScanAt = now() + (Hub.FastCashier and 1 or 10)
        setStatus("Releasing checkout scanner")
        Remote:FireServer("StopScanning")
    end
    return true
end

local function finishMini(stopRemote)
    local m = mini
    if not m then return end
    mini = nil
    if m.Kind == "Cashier" then
        local confirmed = not m.Pending and (m.IdleAt ~= nil or (m.WasScanning and not scanning()))
        nextScanAt = now() + (Hub.FastCashier and confirmed and 0.6 or 10)
        if stopRemote then releaseScanner() end
        scanOwned = stopRemote and scanning() or false
    elseif stopRemote and m.Id and m.Remote then
        pcall(function() m.Remote:FireServer("Stop", m.Id) end)
    elseif m.Kind == "Restock" and Hub.FastRestock and m.Target and m.Id and m.EndConfirmed then
        setCooldown(m.Target,0.35)
        setCooldown("box-step",0.15)
    end
    local elapsed=math.max(0,now()-m.Started)
    Hub.Stats[m.Kind.."Seconds"]=(Hub.Stats[m.Kind.."Seconds"] or 0)+elapsed
    local obj = m.Target
    if obj and obj.Parent then
        local qty
        if m.Kind == "Restock" then qty = tonumber(obj:GetAttribute("Amount")) or m.Before
        else
            local items = obj:FindFirstChild("Items")
            qty = items and #items:GetChildren() or 0
        end
        local delta = m.Kind == "Restock" and qty-m.Before or math.max(m.Confirmed or 0, m.Before-qty)
        if m.Kind=="Cashier" and Hub.FastCashier and m.EndConfirmed and not m.Pending and m.IdleAt then
            setCooldown(obj,0.6)
        end
        if delta > 0 then
            local key = m.Kind == "Restock" and "Restocked" or "Scanned"
            Hub.Stats[key] = Hub.Stats[key] + delta
        end
    end
end

local function beginMini(kind, remote, target, before)
    if not remote or mini then return false end
    mini = {Kind=kind, Remote=remote, Target=target, Before=before, Started=now(), Activity=now(), Seen={}, EmptyAt=nil, Pending=nil, IdleAt=nil, Confirmed=0}
    return true
end

local function bindMini(remote)
    if not remote then return end
    connect(remote.OnClientEvent, function(action, data)
        local m = mini
        if not Hub.Enabled or Hub.Paused or not m or m.Remote ~= remote or type(data) ~= "table" then return end
        if action == "Session" and not m.Id then
            m.Id = data.Id
            m.Started = now()
            m.Activity = now()
        elseif m.Id and data.Id == m.Id then
            m.Activity = now()
            if action == "Cycle" and not m.Seen[data.Sequence] then
                if m.Kind == "Cashier" then
                    m.Pending = data.Sequence
                    m.IdleAt = nil
                    m.EmptyAt = nil
                    m.Deadline = math.max(tonumber(data.EndTime) or 0, tonumber(data.Deadline) or 0, tonumber(data.HitEnd) or 0)
                    Hub.LastCashierEvent = "Cycle"
                end
                local a, b = tonumber(data.HitStart), tonumber(data.HitEnd)
                local duration=tonumber(data.Duration)
                if duration and duration>0 then Hub[m.Kind.."CycleTime"]=duration end
                Hub[m.Kind.."Multiplier"]=tonumber(data.Multiplier) or Hub[m.Kind.."Multiplier"]
                if m.Kind=="Restock" then m.Deadline=math.max(tonumber(data.EndTime) or 0,tonumber(data.Deadline) or 0,b or 0) end
                if a and b and b >= a and data.Sequence ~= nil then
                    m.Seen[data.Sequence] = true
                    task.delay(math.max(0, (a+b)*0.5-workspace:GetServerTimeNow()), function()
                        if mini ~= m or not Hub.Enabled or Hub.Paused then return end
                        local t = workspace:GetServerTimeNow()
                        if t >= a and t <= b then
                            m.Remote:FireServer("Attempt", m.Id, data.Sequence, t)
                        end
                    end)
                end
            elseif m.Kind == "Restock" and action == "Result" then
                Hub.Stats.RestockResults=(Hub.Stats.RestockResults or 0)+1
            elseif m.Kind == "Cashier" and action == "Result" then
                if m.Pending == data.Sequence then
                    m.Pending = nil
                    m.Confirmed += 1
                    Hub.LastCashierEvent = "Result"
                    Hub.Stats.ScanResults = (Hub.Stats.ScanResults or 0) + 1
                end
            elseif m.Kind == "Cashier" and action == "Idle" then
                m.IdleAt = now()
                Hub.LastCashierEvent = "Idle"
            elseif action == "End" or action == "Stop" then
                m.EndConfirmed=action=="End"
                if m.Kind == "Cashier" then
                    Hub.LastCashierEvent = action
                    if m.IdleAt and not m.Pending then Hub.LastCashierExit = "Server ended idle checkout" end
                end
                finishMini(false)
            end
        end
    end)
end
if modern then bindMini(restMini); bindMini(scanMini) end

local function approach(obj)
    local char = getCharacter()
    if not char or not obj or not obj.Parent or not Hub.Enabled or Hub.Paused or seated() then return false end
    local cf = obj:IsA("BasePart") and obj.CFrame or obj:IsA("Model") and obj:GetPivot()
    if not cf then return false end
    char:PivotTo(cf * CFrame.new(0, 2.5, 3))
    task.wait(0.12)
    return char == getCharacter() and obj.Parent ~= nil and Hub.Enabled and not Hub.Paused and not seated()
end

local ownBox
local function modernRestock()
    if not (Hub.AutoRestock or Hub.AutoBuyFuel) or not BoxFunc or mini or not cooldownReady("box-step") then return false end
    local char = getCharacter()
    if not char then return false end
    local held = char:FindFirstChild("RestockBox")
    if held and held ~= ownBox then return false end
    if not held then ownBox = nil end
    local targets = slots()
    if held then
        local name = held:GetAttribute("Content")
        local data = StatHolder.Shop[name]
        if data and data.Category == "Fuel" then
            local tanks = fuelRoot()
            if tanks then
                for _, tank in tanks:GetChildren() do
                    local cap = tonumber(tank:GetAttribute("MaxStorage")) or 0
                    local cur = tonumber(tanks:GetAttribute(name)) or 0
                    local max = tonumber(tanks:GetAttribute(name .. "_Max")) or cap
                    local prompt = tank:FindFirstChild("RefuelTank", true)
                    if (tank:GetAttribute("Content") == name or tank:GetAttribute("Forced") == name) and max > cur + 0.01 and prompt and prompt.Enabled and cooldownReady(prompt) then
                        setCooldown(prompt, 3)
                        return moveAndPrompt(prompt, "Depositing " .. name, true)
                    end
                end
            end
        end
        local fresh = Hub.Manager.Slot(name)
        if fresh then table.insert(targets,1,fresh) end
        for _, entry in ipairs(targets) do
            if Hub.AutoRestock and entry.Name == name and cooldownReady(entry.Part) and approach(entry.Part) then
                setCooldown(entry.Part, 3)
                if not beginMini("Restock", restMini, entry.Part, entry.Amount) then return false end
                setStatus("Restocking " .. name)
                local mod
                if restMod then
                    local ok, value = pcall(require, restMod)
                    if ok then mod = value end
                end
                if mod and type(mod.Prepare) == "function" then pcall(mod.Prepare) end
                local ok, result = pcall(function()
                    return BoxFunc:InvokeServer("PlaceAtShelf", {entry.Shelf, entry.Part})
                end)
                if mod and type(mod.RequestFinished) == "function" then pcall(mod.RequestFinished) end
                if not ok or not result then
                    finishMini(false)
                    setStatus("Restock rejected")
                    return false
                end
                return true
            end
        end
        local storage = root("StorageShelves")
        if storage then
            for _, shelf in storage:GetChildren() do
                local spots = shelf:FindFirstChild("Spots")
                if spots then
                    for _, spot in spots:GetChildren() do
                        if spot:IsA("BasePart") and #spot:GetChildren() == 0 and cooldownReady(spot) and approach(spot) then
                            setCooldown(spot, 5)
                            local ok, result = pcall(BoxFunc.InvokeServer, BoxFunc, "Place", {shelf, spot.Name})
                            if ok and result then setStatus("Stored " .. tostring(name)); return true end
                        end
                    end
                end
            end
        end
        local deliveries = root("DeliveryFolder")
        if deliveries then
            for _, prompt in deliveries:GetDescendants() do
                if prompt:IsA("ProximityPrompt") and prompt.Name == "PalletPrompt" and prompt.Enabled and cooldownReady(prompt) then
                    setCooldown(prompt, 8)
                    return moveAndPrompt(prompt, "Returning surplus " .. tostring(name), true)
                end
            end
        end
        setStatus("No space for " .. tostring(name))
        return false
    end
    local demand = {}
    for _, entry in targets do if Hub.AutoRestock then demand[entry.Name] = true end end
    if Hub.AutoRestock and Hub.AutoManager and Hub.AutoAssortment then
        Hub.Manager.Scan()
        for name in Hub.Manager.Demand do if Hub.Manager.Slot(name) then demand[name]=true end end
    end
    local tanks = fuelRoot()
    if tanks and Hub.AutoBuyFuel then
        for name, data in StatHolder.Shop do
            local cur, cap = tanks:GetAttribute(name), tanks:GetAttribute(name .. "_Max")
            if data.Category == "Fuel" and type(cur) == "number" and type(cap) == "number" and cap > cur + 0.01 and (Hub.FuelRequests[name] or cur/cap < 0.75) then demand[name] = true end
        end
    end
    for _, box in ipairs(stockBoxes()) do
        if (demand[box.Name] or (Hub.AutoRestock and root("DeliveryFolder") and box.Obj:IsDescendantOf(root("DeliveryFolder")))) and cooldownReady(box.Obj) and approach(box.Obj) then
            setCooldown(box.Obj, 4)
            setCooldown("box-step", 0.7)
            setStatus("Collecting " .. box.Name)
            local ok, result = pcall(function() return BoxFunc:InvokeServer("PickUp", box.Obj) end)
            if ok and result then
                ownBox = char:FindFirstChild("RestockBox") or (typeof(result) == "Instance" and result or nil)
                if not ownBox then
                    task.wait(0.25)
                    ownBox = char:FindFirstChild("RestockBox")
                end
                return true
            end
            return false
        end
    end
    return false
end

local function restockStep()
    if modern then return modernRestock() end
	if not Hub.AutoRestock or Hub.PendingStack or not getValidator() then
		return false
	end
	resolvePendingStack()
	if Hub.PendingStack then
		return false
	end
	for _, group in ipairs(buildStackGroups()) do
		local top = group.Top
		if top and top.Parent and (Hub.BadStacks[group.Key] or 0) <= now() then
			local cur = top:GetAttribute("CurStack") or 0
			local max = top:GetAttribute("MaxStack") or 0
			local stockAmount = group.Stock:GetAttribute("Storage") or 0
			if cur < max and stockAmount > 0 then
				local target = validatedStackTarget(group)
				if target then
					Hub.LastStackKey = group.Key
					Hub.PendingStack = {
						Key = group.Key,
						Name = group.Name,
						Storage = stockAmount,
						Time = now(),
					}
					setStatus("Restocking: " .. group.Name)
					placeProduct(group.Name, target)
					return true
				end
				Hub.BadStacks[group.Key] = now() + 30
			end
		end
	end
	return false
end

local function cleanStep()
	if not Hub.AutoClean then
		return false
	end
	local character = getCharacter()
	if not character then
		return false
	end
	if character:GetAttribute("CarryingTrash") then
		for prompt in pairs(index.Prompts) do
			if prompt:IsA("ProximityPrompt") and prompt.Name == "ThrowTrashbag" and prompt.Enabled and cooldownReady(prompt) then
				setCooldown(prompt, 2)
				setStatus("Disposing trash")
				if modern then return moveAndPrompt(prompt, "Disposing trash", true) end
                Remote:FireServer("ThrowTrashbag", prompt.Parent.Parent)
				Hub.Stats.Cleaned = Hub.Stats.Cleaned + 1
				return true
			end
		end
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and cooldownReady(prompt) then
			if prompt.Name == "EmptyTrashbin" then
				setCooldown(prompt, 4)
				setStatus("Emptying trash")
				if modern then return moveAndPrompt(prompt, "Emptying trash") end
                Remote:FireServer("EmptyTrashbin", prompt)
				Hub.Stats.Cleaned = Hub.Stats.Cleaned + 1
				return true
			end
		end
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Name == "Clean" and prompt.Enabled and cooldownReady(prompt) then
			setCooldown(prompt, 4)
			setStatus("Cleaning: " .. (prompt.ObjectText ~= "" and prompt.ObjectText or prompt.Parent.Name))
			if modern then
                local ok = moveAndPrompt(prompt, "Cleaning: " .. prompt.ObjectText)
                if ok then Hub.Stats.Cleaned += 1 end
                return ok
            end
            Remote:FireServer("Clean", prompt)
			Hub.Stats.Cleaned = Hub.Stats.Cleaned + 1
			return true
		end
	end
	return false
end

local function cashierStep()
    if modern then
        if not Hub.AutoCashier or mini or scanning() or now() < nextScanAt then return false end
        local checkouts = root("Checkouts")
        if not checkouts then return false end
        for _, register in ipairs(checkouts:GetChildren()) do
            local items = register:FindFirstChild("Items")
            local prompt = register:FindFirstChild("StartScanning", true)
            if items and #items:GetChildren() > 0 and prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.ActionText == "Start Scanning" and cooldownReady(register) then
                setCooldown(register, 5)
                if beginMini("Cashier", scanMini, register, #items:GetChildren()) then
                    scanOwned = true
                    if moveAndPrompt(prompt, "Starting checkout") then return true end
                    scanOwned = false
                    finishMini(false)
                end
            end
        end
        return false
    end
	if not Hub.AutoCashier then
		return false
	end
	local checkouts = root("Checkouts")
	if not checkouts then
		return false
	end
	for _, register in ipairs(checkouts:GetChildren()) do
		local items = register:FindFirstChild("Items")
		if items and cooldownReady(register) then
			for _, item in ipairs(items:GetChildren()) do
				local root = item:FindFirstChild("Root")
				local scan = root and root:FindFirstChild("Scan")
				if scan and scan:IsA("ProximityPrompt") and scan.Enabled then
					setCooldown(register, 1)
					setStatus("Cashier: " .. item.Name)
					Remote:FireServer("ScanItem", item, register)
					Hub.Stats.Scanned = Hub.Stats.Scanned + 1
					return true
				end
			end
		end
	end
	return false
end

local function refuelStep()
	if not Hub.AutoRefuel then
		return false
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Name == "FinishFuel" then
			local car = prompt:FindFirstAncestorOfClass("Model")
			local root = car and car:FindFirstChild("Root")
			local pumpValue = root and root:FindFirstChild("Pump")
			local pump = pumpValue and pumpValue.Value
			if car and pump and cooldownReady(prompt) then
				setCooldown(prompt, 3)
				setStatus("Finishing refuel: " .. car.Name)
				if modern then
                    local ok = moveAndPrompt(prompt, "Finishing refuel")
                    if ok then Hub.Stats.CarsRefueled += 1 end
                    return ok
                end
                Remote:FireServer("FinishFuel", car, pump)
				Hub.Stats.CarsRefueled = Hub.Stats.CarsRefueled + 1
				return true
			end
		end
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Name == "Refuel" then
			local car = prompt:FindFirstAncestorOfClass("Model")
			local root = car and car:FindFirstChild("Root")
			local pumpValue = root and root:FindFirstChild("Pump")
			local pump = pumpValue and pumpValue.Value
			if car and pump and not pump:GetAttribute("Broken") and cooldownReady(car) then
				local fuelType = car:GetAttribute("FuelType") or pump:GetAttribute("Type")
				local required = car:GetAttribute("RequiredFuel") or 0
				local pumps = fuelRoot()
            local available = fuelType and pumps and pumps:GetAttribute(fuelType) or 0
				if type(available) == "number" and available < required then
					Hub.FuelRequests[fuelType or "Gasoline87"] = math.max(required, tonumber(Hub.FuelRequests[fuelType or "Gasoline87"]) or 0)
					setStatus("Buying fuel for: " .. car.Name)
					continue
				end
				Hub.FuelRequests[fuelType or "Gasoline87"] = nil
                setCooldown(car, 5)
				setStatus("Refueling: " .. car.Name)
				if modern then return moveAndPrompt(prompt, "Refueling") end
                Remote:FireServer("FuelCustomer", car, pump)
				return true
			end
		end
	end
	return false
end

local function carWashStep()
	if not Hub.AutoCarWash then
		return false
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Name == "Wash" then
			local car = prompt:FindFirstAncestorOfClass("Model")
			local root = car and car:FindFirstChild("Root")
			local washValue = root and root:FindFirstChild("Wash")
			local wash = washValue and washValue.Value
			local sideName = prompt.Parent and prompt.Parent.Name or ""
			local side = sideName:match("^CleanSide_(.+)$")
			local dirt = side and car and car:FindFirstChild("Dirt_" .. side)
			if car and wash and dirt and dirt.Transparency < 0.99 and not dirt:GetAttribute("IsWashing") and cooldownReady(dirt) then
				setCooldown(dirt, 10)
				setStatus("Car wash: " .. side)
				if modern then
                    local ok = moveAndPrompt(prompt, "Washing: " .. side)
                    if ok then Hub.Stats.CarWashSides += 1 end
                    return ok
                end
                Remote:FireServer("Wash", car, wash, dirt)
				Hub.Stats.CarWashSides = Hub.Stats.CarWashSides + 1
				return true
			end
		end
	end
	return false
end

local function windshieldStep()
	if not Hub.AutoWindshield then
		return false
	end
	local character = getCharacter()
	if not character then
		return false
	end
	for prompt in pairs(index.Prompts) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Name == "CleanWindshield" and cooldownReady(prompt) then
			if not character:GetAttribute("GotWindshieldCleaningKit") then
                if not cooldownReady("cleaning-kit") then return false end
				setCooldown("cleaning-kit", 2)
				setStatus("Equipping windshield kit")
				if modern then
                    for kit in pairs(index.Prompts) do
                        if kit.Name == "CleaningKit" and kit.Enabled then return moveAndPrompt(kit, "Equipping windshield kit") end
                    end
                    return false
                end
                Remote:FireServer("CleaningKit", "Equip", true)
                return true
			end
			local car = prompt:FindFirstAncestorOfClass("Model")
			if car then
				setCooldown(prompt, 10)
				setStatus("Cleaning windshield: " .. car.Name)
				if modern then
                    local ok = moveAndPrompt(prompt, "Cleaning windshield")
                    if ok then Hub.Stats.WindshieldsCleaned += 1 end
                    return ok
                end
                Remote:FireServer("CleaningKit", "Clean", car)
				Hub.Stats.WindshieldsCleaned = Hub.Stats.WindshieldsCleaned + 1
				return true
			end
		end
	end
	return false
end

local function resolvePendingScrap()
	local pending = Hub.PendingScrap
	if not pending or now() - pending.Time < 0.6 then
		return
	end
	local character = getCharacter()
	local amount = character and (character:GetAttribute("CarryingTrash_Amount") or 0) or 0
	if not pending.Prompt.Parent or amount > pending.Amount then
		Hub.Stats.ScrapsCollected = Hub.Stats.ScrapsCollected + 1
	else
		setCooldown(pending.Prompt, 5)
	end
	Hub.PendingScrap = nil
end

local function scrapStep()
	if not Hub.AutoScrap or Hub.PendingScrap then
		return false
	end
	local character = getCharacter()
	local scraps = root("BrokenCarParts")
	if not character or not scraps or character:GetAttribute("CarryingTrash") then
		return false
	end
	for _, prompt in ipairs(scraps:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.ActionText == "Grab Scrap" and cooldownReady(prompt) then
			Hub.PendingScrap = {
				Prompt = prompt,
				Amount = character:GetAttribute("CarryingTrash_Amount") or 0,
				Time = now(),
			}
			setCooldown(prompt, 1)
			if moveAndPrompt(prompt, "Collecting mechanic scrap") then
				return true
			end
			Hub.PendingScrap = nil
		end
	end
	return false
end

local function eligibleForRetirement()
	local stats = StatHolder.PlayerStats and StatHolder.PlayerStats[LocalPlayer]
	if not stats or not stats.Jobs then
		return false
	end
	for jobName in pairs(stats.Jobs) do
		local ok, level = pcall(function()
			return StatHolder.GetLevel(LocalPlayer, jobName)[1]
		end)
		if ok and type(level) == "number" and level >= 20 then
			return true
		end
	end
	return false
end

local function resolveRetirement()
	if Hub.RetirePending and now() - Hub.RetireAttemptAt >= 8 then
		Hub.RetirePending = false
		Hub.RetireRetryAt = now() + 30
		setStatus("Retirement retry queued")
	end
end

local progression
local function retireStep()
    if modern then
        if not Hub.AutoRetire or Hub.RetirePending or now() < Hub.RetireRetryAt or characterBusy() or workspace:GetAttribute("TutorialMode") == true then return false end
        Hub.RetireRetryAt = now()+30
        if not progression then
            local mod = ReplicatedStorage:FindFirstChild("ProgressionClient")
            if not mod then return false end
            local ok, api = pcall(require, mod)
            if not ok or type(api) ~= "table" then return false end
            progression = api
        end
        local ok, result = pcall(progression.PreviewRetirement)
        local quote = ok and type(result) == "table" and result.Preview
        if type(quote) ~= "table" then return false end
        Hub.RetirePreview = quote
        local jobs = 0
        local snapshot = result.Snapshot
        for _, job in (snapshot and snapshot.Jobs or {}) do
            if job.AtLevelCap == true or (tonumber(job.Level) or 0) >= (tonumber(job.LevelCap) or 20) then jobs += 1 end
        end
        if quote.CanRetire ~= true or (tonumber(quote.CooldownSeconds) or 0) > 0 or jobs < Hub.RetireJobs or (tonumber(quote.CreditedRP) or 0) < Hub.RetireMinRP or type(quote.QuoteId) ~= "string" then return false end
        if not Hub.Enabled or Hub.Paused or not Hub.AutoRetire or characterBusy() then return false end
        Hub.RetirePending = true
        Hub.RetireAttemptAt = now()
        local before = tonumber(LocalPlayer:GetAttribute("LifetimeRetirementPoints")) or tonumber(quote.LifetimeBefore) or 0
        setStatus("Retiring for " .. quote.CreditedRP .. " RP")
        local good, reply = pcall(progression.ConfirmRetirement, quote.QuoteId)
        Hub.RetirePending = false
        Hub.RetireRetryAt = now()+60
        if good and type(reply) == "table" and reply.Ok == true then
            Hub.Stats.Retirements += 1
            local after = reply.Snapshot and tonumber(reply.Snapshot.LifetimeRP) or tonumber(quote.LifetimeAfter) or before
            Hub.Stats.RetirementRP = (Hub.Stats.RetirementRP or 0) + math.max(0, after-before)
            Hub.RetireRetryAt = now()+300
            setStatus("Retired successfully")
            return true
        end
        Hub.LastRetireError = good and type(reply) == "table" and reply.Code or tostring(reply)
        return false
    end
	if not Hub.AutoRetire or Hub.RetirePending or now() < Hub.RetireRetryAt or not eligibleForRetirement() then
		return false
	end
	Hub.RetirePending = true
	Hub.RetireAttemptAt = now()
	setStatus("Requesting retirement")
	Remote:FireServer("Retire")
	return true
end

local function machineRepairStep()
	if not Hub.AutoRepair then
		return false
	end
	local pumps = root("Pumps")
	if pumps then
		for _, pump in ipairs(pumps:GetChildren()) do
			local prompt = pump:FindFirstChild("RepairPump", true)
			if pump:GetAttribute("Broken") and prompt and prompt.Enabled and cooldownReady(pump) then
				setCooldown(pump, 12)
				setStatus("Repairing pump: " .. pump.Name)
				if modern then return moveAndPrompt(prompt, "Repairing pump") end
                Remote:FireServer("RepairPump", pump)
				Hub.Stats.MachinesRepaired = Hub.Stats.MachinesRepaired + 1
				return true
			end
		end
	end
	local carWash = root("CarWash")
	if carWash then
		for _, machine in ipairs(carWash:GetChildren()) do
			local prompt = machine:FindFirstChild("RepairCarWash", true)
			if machine:GetAttribute("Broken") and prompt and prompt.Enabled and cooldownReady(machine) then
				setCooldown(machine, 12)
				setStatus("Repairing car wash: " .. machine.Name)
				if modern then return moveAndPrompt(prompt, "Repairing car wash") end
                Remote:FireServer("RepairCarWash", machine)
				Hub.Stats.MachinesRepaired = Hub.Stats.MachinesRepaired + 1
				return true
			end
		end
	end
	return false
end

local RequirementMap = {
	["floorjack"] = { Type = "Tool", Expected = "Floorjack", Display = "Floorjack" },
	["floor jack"] = { Type = "Tool", Expected = "Floorjack", Display = "Floorjack" },
	["ratchet handle"] = { Type = "Tool", Expected = "Ratchethandle", Display = "Ratchet Handle" },
	["ratchethandle"] = { Type = "Tool", Expected = "Ratchethandle", Display = "Ratchet Handle" },
	["crowbar"] = { Type = "Tool", Expected = "Crowbar", Display = "Crowbar" },
	["hammer"] = { Type = "Tool", Expected = "Hammer", Display = "Hammer" },
	["wrench"] = { Type = "Tool", Expected = "Wrench", Display = "Wrench" },
	["paintgun"] = { Type = "Tool", Expected = "Paintgun", Display = "Paintgun" },
	["paint gun"] = { Type = "Tool", Expected = "Paintgun", Display = "Paintgun" },
	["wheel"] = { Type = "Item", Expected = "Wheel", Storage = "Wheel" },
	["brakedisk"] = { Type = "Item", Expected = "Brakedisk", Storage = "Brakedisk" },
	["brake disk"] = { Type = "Item", Expected = "Brakedisk", Storage = "Brakedisk" },
	["left mirror"] = { Type = "Item", Expected = "Mirror_Left", Storage = "Mirror (Left)" },
	["right mirror"] = { Type = "Item", Expected = "Mirror_Right", Storage = "Mirror (Right)" },
	["left door"] = { Type = "Item", Expected = "Door_Left", Storage = "Door (Left)" },
	["right door"] = { Type = "Item", Expected = "Door_Right", Storage = "Door (Right)" },
	["left hinged door"] = { Type = "Item", Expected = "Door_Left", Storage = "Door (Left)" },
	["right hinged door"] = { Type = "Item", Expected = "Door_Right", Storage = "Door (Right)" },
}

local function parseRequirements(prompt)
	local text = ((prompt.ObjectText or "") .. " " .. (prompt.ActionText or "")):lower()
	local requirementText = text:match("requires%s+([^%)]+)")
	if not requirementText then
		return {}
	end
	requirementText = requirementText:gsub("[%(%)]", ""):gsub("%s+and%s+", ",")
	local requirements = {}
	local seen = {}
	for token in requirementText:gmatch("[^,]+") do
		token = token:gsub("^%s+", ""):gsub("%s+$", "")
		local found = RequirementMap[token]
		if not found then
			local length = 0
            for key, value in pairs(RequirementMap) do
                if #key > length and token:find(key, 1, true) then
                    found = value
                    length = #key
                end
            end
		end
		if found then
			local id = found.Type .. ":" .. found.Expected
			if not seen[id] then
				seen[id] = true
				table.insert(requirements, found)
			end
		end
	end
	return requirements
end

local function findToolPrompt(requirement)
	local garage = root("Garage")
	local tools = garage and garage:FindFirstChild("Tools")
	if not tools then
		return nil
	end
	for _, prompt in ipairs(tools:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") and prompt.Name == "EquipTool" and prompt.Enabled then
			local parentName = prompt.Parent and prompt.Parent.Name or ""
			if parentName == requirement.Expected or prompt.ActionText == requirement.Display then
				return prompt
			end
		end
	end
	return nil
end

local function findItemPrompt(requirement)
	local storage = root("Storage")
	local folder = storage and storage:FindFirstChild(requirement.Storage)
	if not folder or (folder:GetAttribute("Storage") or 0) <= 0 then
		return nil
	end
	for _, prompt in ipairs(folder:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") and prompt.Name == "EquipTool" and prompt.Enabled then
			return prompt
		end
	end
	return nil
end

local function activeGarageCars()
	local cars = {}
	local container = root("CustomerCars") or workspace
    for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Model") and child:GetAttribute("InGarage") and child:GetAttribute("ServiceReady") then
			table.insert(cars, child)
		end
	end
	return cars
end

local function openGarageDoorStep()
	local garage = root("Garage")
	if not garage then
		return false
	end
	for _, prompt in ipairs(garage:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") and prompt.Name == "Power" and prompt.Enabled and prompt.ActionText == "Open" and cooldownReady(prompt) then
			setCooldown(prompt, 2)
			return moveAndPrompt(prompt, "Opening garage door")
		end
	end
	return false
end

local function mechanicStep()
	if not Hub.AutoMechanic then
		return false
	end
	local character = getCharacter()
	if not character then
		return false
	end
	local cars = activeGarageCars()
	for _, car in ipairs(cars) do
		for _, prompt in ipairs(car:GetDescendants()) do
			if prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Name ~= "CleanWindshield" and cooldownReady(prompt) then
				local requirements = parseRequirements(prompt)
				for _, requirement in ipairs(requirements) do
					if requirement.Type == "Tool" and (character:GetAttribute("PlayerCarrying_Tool") or character:GetAttribute("CarryingTool")) ~= requirement.Expected then
						local equipPrompt = findToolPrompt(requirement)
						if equipPrompt then
							setCooldown(equipPrompt, 1)
							return moveAndPrompt(equipPrompt, "Equipping: " .. requirement.Display)
						end
						setStatus("Missing tool: " .. requirement.Display)
						return false
					end
					if requirement.Type == "Item" and (character:GetAttribute("PlayerCarrying_Item") or character:GetAttribute("CarryingItem")) ~= requirement.Expected then
						local equipPrompt = findItemPrompt(requirement)
						if equipPrompt then
							setCooldown(equipPrompt, 1)
							return moveAndPrompt(equipPrompt, "Picking up: " .. requirement.Storage)
						end
						setStatus("Waiting for stock: " .. requirement.Storage)
						return false
					end
				end
				setCooldown(prompt, 1.5)
				Hub.Stats.MechanicSteps = Hub.Stats.MechanicSteps + 1
				return moveAndPrompt(prompt, "Mechanic: " .. prompt.ActionText)
			end
		end
	end
	if #cars > 0 then
		return openGarageDoorStep()
	end
	return false
end

local function bestSeat()
	local best = nil
	local bestRegen = -math.huge
	for seat in pairs(index.Seats) do
		if seat:IsA("Seat") and seat:IsDescendantOf(workspace) and not seat.Disabled and not seat.Occupant then
			local regen = seat:GetAttribute("StaminaRegen") or 0
			if regen > bestRegen then
				best = seat
				bestRegen = regen
			end
		end
	end
	return best
end

local seatFails = 0
local seatTryAt = 0
local seatEnergy = 0
local drink
local function resetRecovery()
    seatFails = 0
    seatTryAt = 0
    seatEnergy = 0
    drink = nil
end

local function drinkStep(ratio)
    if drink then
        if ratio > drink.Before + 0.02 then
            Hub.Stats.EnergyBoosts += 1
            drink = nil
        elseif now() < drink.Until then
            setStatus("Waiting for BloxBull")
            return true
        else
            drink = nil
            setCooldown("bloxbull", 8)
        end
    end
    if characterBusy() or not cooldownReady("bloxbull") then return true end
    local best, price
    for prompt in index.Prompts do
        if prompt.Name == "BuyBloxBull" and prompt.Enabled and prompt:IsDescendantOf(workspace) then
            local model = prompt:FindFirstAncestorWhichIsA("Model")
            local cost = model and tonumber(model:GetAttribute("Price"))
            if cost and cost >= 0 and model:GetAttribute("InUse") ~= true and model:GetAttribute("PowerPowered") ~= false and (not price or cost < price) then
                best, price = prompt, cost
            end
        end
    end
    if not best then
        setStatus("Waiting for available BloxBull vendor")
        return true
    end
    if rawFunds("Client") - reservedFunds("Client") - Hub.WalletReserve < price then
        setStatus("BloxBull: wallet reserve protected")
        return true
    end
    setCooldown("bloxbull", 12)
    if moveAndPrompt(best, string.format("Drinking BloxBull ($%.2f)", price)) then
        drink = {Before=ratio, Until=now()+15}
    end
    return true
end

local function staminaStep()
    if not Hub.AutoStamina then
        clearRest(true)
        resetRecovery()
        return false
    end
    local ratio = staminaRatio()
    local high = math.min(1, math.max(Hub.RestHigh, Hub.RestLow + 0.05))
    if Hub.Resting then
        if drink and ratio > drink.Before + 0.02 then
            Hub.Stats.EnergyBoosts += 1
            drink = nil
        end
        if ratio >= high then
            clearRest(true)
            resetRecovery()
            setStatus("Energy restored")
            return false
        end
        local method = Hub.RestMethod
        if method == "BloxBull" then
            if ownsRestSeat() then
                clearRest(true)
                Hub.Resting = true
            end
            return drinkStep(ratio)
        end
        if seated() and not ownsRestSeat() then
            clearRest(false)
            resetRecovery()
            setStatus("Sitting manually")
            return true
        end
        if ownsRestSeat() then
            if ratio > seatEnergy+0.01 then
                seatEnergy, seatTryAt = ratio, now()
                seatFails = 0
            elseif now()-seatTryAt >= 8 then
                clearRest(true)
                Hub.Resting = true
                seatFails += 1
                setCooldown("seat", 3)
            end
            setStatus("Resting on seat: " .. math.floor(ratio*100) .. "%")
            return true
        end
        if restSeat and now()-seatTryAt >= 2 then
            restSeat, restHum = nil, nil
            seatFails += 1
        end
        if method == "Automatic" and seatFails >= 2 then
            if Hub.AllowWallet then return drinkStep(ratio) end
            setStatus("Seat failed; wallet fallback disabled")
            return true
        end
        if characterBusy() then return true end
        if cooldownReady("seat") and not restSeat then
            setCooldown("seat", 3)
            local seat, hum, char = bestSeat(), getHumanoid(), getCharacter()
            if seat and hum and char then
                char:PivotTo(seat.CFrame * CFrame.new(0,2.5,0))
                task.wait(0.35)
                if not Hub.Enabled or Hub.Paused or char ~= getCharacter() then return true end
                if seated() and hum.SeatPart ~= seat then
                    clearRest(false)
                    return true
                end
                if seat.Parent and not seat.Disabled and (not seat.Occupant or seat.Occupant == hum) then
                    restSeat, restHum = seat, hum
                    seatTryAt, seatEnergy = now(), ratio
                    pcall(seat.Sit, seat, hum)
                else
                    seatFails += 1
                end
            else
                seatFails += 1
            end
        end
        setStatus("Seeking recovery seat")
        return true
    end
    if ratio <= Hub.RestLow and not characterBusy() then
        resetRecovery()
        Hub.Resting = true
        Hub.Stats.Rests += 1
        setStatus("Starting energy recovery: " .. Hub.RestMethod)
        return true
    end
    return false
end

local crankRemote = remotes and remotes:FindFirstChild("CrankGenerator")
local crank
local crankAt = 0
Hub.Stats.Cranks = 0

local function stopCrank()
    local session = crank
    crank = nil
    crankAt = now() + 2
    if session and session.Id and crankRemote then
        pcall(crankRemote.FireServer, crankRemote, "Stop", session.Id)
    end
end

local function powerCritical()
    local station, tanks = root("Station"), fuelRoot()
    if not station or not tanks then return false end
    local cur, cap = tonumber(tanks:GetAttribute("Electricity")), tonumber(tanks:GetAttribute("Electricity_Max"))
    local deficit = station:GetAttribute("Power_Available") == false or (tonumber(station:GetAttribute("Power_Deficit")) or 0) > 0.01
    if deficit then return not cur or not cap or cap <= 0 or cur < cap*0.95 end
    return station:GetAttribute("Power_HasGrid") ~= true and cur ~= nil and cap ~= nil and cap > 0 and cur/cap <= 0.15
end

local function crankEnergy()
    return powerCritical() and math.min(Hub.RestLow, 0.12) or Hub.RestLow
end

local function powerNeeded(starting)
    local station, tanks = root("Station"), fuelRoot()
    if not station or not tanks then return false end
    local cur, cap = tonumber(tanks:GetAttribute("Electricity")), tonumber(tanks:GetAttribute("Electricity_Max"))
    local deficit = station:GetAttribute("Power_Available") == false or (tonumber(station:GetAttribute("Power_Deficit")) or 0) > 0.01
    local threshold = starting and Hub.PowerLow or math.min(1,math.max(Hub.PowerHigh, Hub.PowerLow+0.05))
    if cur and cap and cap > 0 then
        if starting and deficit then return cur/cap < math.min(0.95, math.max(Hub.PowerHigh, threshold)) end
        if cur/cap >= threshold then return false end
        if station:GetAttribute("Power_HasGrid") == true and not deficit then return false end
        return true
    end
    return deficit
end

local function queueCrank(session, data)
    if type(data) ~= "table" or data.Id ~= session.Id or type(data.Cycle) ~= "number" or type(data.CycleStart) ~= "number" or type(data.Duration) ~= "number" or data.Duration <= 0 or type(data.TargetAngle) ~= "number" or session.Seen[data.Cycle] then return end
    Hub.CrankCycleTime=data.Duration
    local target = data.CycleStart + math.clamp(data.TargetAngle/360, 0.015, 0.985)*data.Duration
    if target < workspace:GetServerTimeNow()-0.05 then return end
    session.Seen[data.Cycle] = true
    task.delay(math.max(0,target-workspace:GetServerTimeNow()), function()
        if crank ~= session or not Hub.Enabled or Hub.Paused or not Hub.AutoPower then return end
        if not powerNeeded(false) or staminaRatio() <= crankEnergy() then stopCrank(); return end
        local t = workspace:GetServerTimeNow()
        if t < data.CycleStart or t >= data.CycleStart + data.Duration then return end
        crankRemote:FireServer("Tap", session.Id, data.Cycle, t)
        Hub.Stats.Cranks += 1
    end)
end

if crankRemote and crankRemote:IsA("RemoteEvent") then
    connect(crankRemote.OnClientEvent, function(action, data)
        local session = crank
        if not session or type(data) ~= "table" then return end
        if action == "Open" and not session.Id and data.Protocol == 4 then
            Hub.LastCrankPacket = action
            session.Id = data.Id
            session.Started = now()
        elseif session.Id and data.Id == session.Id then
            if action == "Stopped" then crank = nil; crankAt = now()+(Hub.FastCrank and 0.6 or 2); return end
            session.Last = now()
            Hub.LastCrankPacket = action
            if action == "Cycle" and type(data.Result) == "table" and data.Result.Success == true then
                Hub.Stats.CrankHits = (Hub.Stats.CrankHits or 0) + 1
            end
            if action == "Started" or action == "Cycle" or action == "Sync" or action == "Result" then
                queueCrank(session, data)
                queueCrank(session, data.NextCycle)
            end
        end
    end)
end

local function powerStep()
    if crank then
        if not Hub.AutoPower or Hub.Paused or not powerNeeded(false) or staminaRatio() <= crankEnergy() or now()-(crank.Last or crank.Started) > (crank.Id and 8 or 2.5) then
            stopCrank()
        else
            setStatus("Cranking generator")
            return true
        end
    end
    if not Hub.AutoPower or not crankRemote or not crankRemote:IsA("RemoteEvent") or now() < crankAt or staminaRatio() <= crankEnergy() or not powerNeeded(true) or characterBusy() then return false end
    for prompt in index.Prompts do
        if prompt.Name == "Crank" and prompt.Enabled and cooldownReady(prompt) then
            crank = {Started=now(), Seen={}}
            setCooldown(prompt, 3)
            if moveAndPrompt(prompt, "Starting power generator") then return true end
            stopCrank()
        end
    end
    return false
end

Hub.Shift = (function()
    local shift = {At=0, LastMusic="LoFiRadio"}
    local radio = ReplicatedStorage:FindFirstChild("RadioCommand")
    local event = ReplicatedStorage:FindFirstChild("RadioMenu")
    local ids = {["LoFi Stereo"]="LoFiRadio",["Generic Techno"]="ImagineBunny",["Calm Electronics"]="ArtAndMind",["Funky Country"]="ZhakyntosCountry"}
    local valid = {}
    for _, id in ids do valid[id] = true end
    if Hub.ShiftMusic ~= "Last channel" and not ids[Hub.ShiftMusic] then Hub.ShiftMusic = "Last channel" end

    function shift.Open()
        local st = root("Station")
        if not st then return nil end
        if st:GetAttribute("Time_ForceClose") == true then return false end
        local open = st:GetAttribute("Time_IsOpen")
        if type(open) == "boolean" then return open end
        open = st:GetAttribute("Open")
        if type(open) == "boolean" then return open end
        return nil
    end

    function shift.Radio()
        local state = ReplicatedStorage:FindFirstChild("StationRadioState")
        local raw = state and state:GetAttribute("Playback")
        if type(raw) ~= "string" then return nil end
        local ok, data = pcall(HttpService.JSONDecode,HttpService,raw)
        return ok and type(data) == "table" and data or nil
    end

    local function getGui()
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        local ui = pg and pg:FindFirstChild("GameUI")
        return ui and ui:FindFirstChild("RadioControl")
    end

    if event and event:IsA("RemoteEvent") then
        connect(event.OnClientEvent,function(action,id)
            local pending = shift.Pending
            if pending and action == "Open" and (type(id) == "string" or type(id) == "number") then pending.Id = id end
        end)
    end

    local function close(pending)
        if not pending or not pending.Id then return end
        local gui = getGui()
        local title = gui and gui:FindFirstChild("Title")
        local btn = title and title:FindFirstChild("Close")
        if btn and gui:GetAttribute("MenuOpen") == true and type(firesignal) == "function" then
            local ok = pcall(firesignal,btn.Activated)
            if ok then return end
        end
        if radio then pcall(radio.InvokeServer,radio,"Close",{SessionId=pending.Id}) end
    end

    local function radioStep(open)
        local data = shift.Radio()
        if not data or not radio or not radio:IsA("RemoteFunction") or not event then return false end
        if valid[data.ChannelId] then shift.LastMusic = data.ChannelId end
        local on = data.Enabled == true and data.ChannelId ~= "Off"
        local target = open and (ids[Hub.ShiftMusic] or shift.LastMusic) or "Off"
        if on == open then return false end
        local gui = getGui()
        if gui and gui:GetAttribute("MenuOpen") == true then return false end
        if not cooldownReady("shift-radio") then return false end
        local ctrl = root("RadioController")
        local prompt = ctrl and ctrl:FindFirstChild("RadioPrompt",true)
        if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then return false end
        setCooldown("shift-radio",12)
        local pending = {}
        shift.Pending = pending
        local moved = moveAndPrompt(prompt,open and "Starting shift radio" or "Turning shift radio off")
        if moved then
            local untilAt = now()+2
            while not pending.Id and Hub.Enabled and not Hub.Paused and now()<untilAt do task.wait(0.1) end
        end
        if pending.Id and Hub.Enabled and not Hub.Paused and Hub.AutoShift and Hub.ShiftRadio and shift.Open() == open then
            task.wait(0.6)
            if Hub.Enabled and not Hub.Paused and Hub.AutoShift and Hub.ShiftRadio and shift.Open() == open then
                local ok, result = pcall(radio.InvokeServer,radio,"Channel",{Id=target,SessionId=pending.Id})
                Hub.LastShiftRadio = ok and type(result) == "table" and result.Ok ~= false and "Requested" or "Request rejected"
            end
        else
            Hub.LastShiftRadio = "Radio session unavailable"
        end
        shift.Pending = nil
        close(pending)
        return moved
    end

    local function acStep(open)
        local units, enabled, waiting = 0,0,false
        local function matches(prompt)
            local act = prompt.ActionText:lower()
            if open then return act:find("turn on",1,true) or act:find("turn ac on",1,true) or act:find("enable",1,true) end
            return act:find("turn off",1,true) or act:find("turn ac off",1,true) or act:find("disable",1,true)
        end
        for _, unit in game:GetService("CollectionService"):GetTagged("ACUnit") do
            if unit:IsDescendantOf(workspace) then
                units += 1
                local on = unit:GetAttribute("PowerEnabled")
                if on == true then enabled += 1 end
                if type(on) == "boolean" and on ~= open then
                    waiting = true
                    for _, prompt in unit:GetDescendants() do
                        if prompt:IsA("ProximityPrompt") and prompt.Enabled and cooldownReady(prompt) and matches(prompt) then
                            setCooldown(prompt,8)
                            Hub.ShiftACState = "Changing AC"
                            return moveAndPrompt(prompt,open and "Turning AC on" or "Turning AC off")
                        end
                    end
                end
            end
        end
        local st = root("Station")
        local global = st and st:GetAttribute("AC")
        if units > 0 and type(global) == "boolean" and global ~= open then
            waiting = true
            for prompt in index.Prompts do
                if prompt:IsDescendantOf(st) and prompt.Enabled and cooldownReady(prompt) then
                    local obj, act = prompt.ObjectText:lower(), prompt.ActionText:lower()
                    local ac = obj == "ac" or obj:find("air condition",1,true) or act:find("turn ac",1,true)
                    if ac and matches(prompt) then
                        setCooldown(prompt,8)
                        Hub.ShiftACState = "Changing AC"
                        return moveAndPrompt(prompt,open and "Turning AC on" or "Turning AC off")
                    end
                end
            end
        end
        Hub.ShiftACState = units == 0 and "Not installed" or waiting and "No verified switch" or string.format("%d/%d enabled",enabled,units)
        return false
    end

    function shift.Step()
        if not Hub.AutoShift or Hub.Paused or not Hub.Enabled or characterBusy() or now()<shift.At then return false end
        local open = shift.Open()
        if open == nil then return false end
        shift.At = now()+2
        local st = root("Station")
        if not st then return false end
        Hub.ShiftState = open and "Open shift" or "Closed shift"
        if Hub.ShiftLights then
            local on = st:GetAttribute("Lights_Enabled")
            if type(on) == "boolean" and on ~= open then
                local switch = st:FindFirstChild("LightSwitch",true)
                local prompt = switch and switch:FindFirstChild("Toggle",true)
                if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled and cooldownReady(prompt) then
                    setCooldown(prompt,5)
                    return moveAndPrompt(prompt,open and "Turning station lights on" or "Turning station lights off")
                end
            end
        end
        if Hub.ShiftAC and acStep(open) then return true end
        if Hub.ShiftRadio and radioStep(open) then return true end
        return false
    end
    return shift
end)()

local WorkOrder = {
    {"Cashier", "AutoCashier", cashierStep},
    {"Refuel", "AutoRefuel", refuelStep},
    {"Car wash", "AutoCarWash", carWashStep},
    {"Windshield", "AutoWindshield", windshieldStep},
    {"Scrap", "AutoScrap", scrapStep},
    {"Mechanic", "AutoMechanic", mechanicStep},
    {"Repair", "AutoRepair", machineRepairStep},
    {"Clean", "AutoClean", cleanStep},
    {"Restock", "AutoRestock", restockStep},
    {"Retire", "AutoRetire", retireStep},
}

function Hub.Manager.ServiceStep()
    if not Hub.AutoManager or not Hub.ReviewPriority or Hub.Paused or not Hub.Enabled then return false end
    local m=Hub.Manager
    if now()<(m.ServiceAt or 0) then return false end
    local char=getCharacter()
    if char and char:GetAttribute("CarryingTrash") and Hub.AutoClean and cleanStep() then m.ServiceAt=now()+0.5; return true end
    local issues=m.Issues or {}
    local st=root("Station")
    local open=st and st:GetAttribute("Time_IsOpen")==true
    local list={}
    if Hub.AutoClean and (issues.Clean or 0)>0 then list[#list+1]=cleanStep end
    if open and Hub.AutoRefuel then list[#list+1]=refuelStep end
    if open and Hub.AutoCashier then list[#list+1]=cashierStep end
    if #list==0 then return false end
    for _=1,#list do
        m.ServiceCursor=(m.ServiceCursor or 0)%#list+1
        if list[m.ServiceCursor]() then m.ServiceAt=now()+0.7; return true end
    end
    m.ServiceAt=now()+0.5
    return false
end

local function workStep()
    local char = getCharacter()
    if char and char:GetAttribute("CarryingTrash") and Hub.AutoClean and cleanStep() then return true end
    local checks = 0
    for _ = 1, #WorkOrder do
        Hub.TaskCursor = Hub.TaskCursor % #WorkOrder + 1
        local entry = WorkOrder[Hub.TaskCursor]
        if Hub[entry[2]] or (entry[1] == "Restock" and modern and Hub.AutoBuyFuel) then
            checks = checks + 1
            local ok, result = pcall(entry[3])
            if not ok then
                Hub.Stats.Errors = (Hub.Stats.Errors or 0) + 1
                setStatus(entry[1] .. ": " .. tostring(result))
            elseif result then
                return true
            end
            if checks >= Hub.ChecksPerTick then break end
        end
    end
    return false
end

local notificationRemote = NotificationEvent
if notificationRemote and notificationRemote:IsA("RemoteEvent") then
	local connection = notificationRemote.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then
			return
		end
		local text = (tostring(data.Header or data.Title or "") .. " " .. tostring(data.BodyText or data.Description or "")):lower()
		if text:find("out of fuel", 1, true) or text:find("automatic fuel pump is requiring", 1, true) then
			if text:find("gasoline90", 1, true) or text:find("gasoline 90", 1, true) then
				Hub.FuelRequests.Gasoline90 = true
			elseif text:find("gasoline87", 1, true) or text:find("gasoline 87", 1, true) then
				Hub.FuelRequests.Gasoline87 = true
			else
				Hub.FuelRequests.Gasoline87 = true
				Hub.FuelRequests.Gasoline90 = true
			end
		end
		if text:find("invalid position", 1, true) then
			Hub.Stats.InvalidPositions = Hub.Stats.InvalidPositions + 1
			if Hub.LastStackKey then
				Hub.BadStacks[Hub.LastStackKey] = now() + 60
			end
			Hub.PendingStack = nil
		end
	end)
	table.insert(Hub.Connections, connection)
end

local notifications = ReplicatedStorage:FindFirstChild("Notifications")
local noFundsRemote = notifications and (notifications:FindFirstChild("yes") or notifications:FindFirstChild("Remote"))
if noFundsRemote and noFundsRemote:IsA("RemoteEvent") then
	local connection = noFundsRemote.OnClientEvent:Connect(function(data)
		if now() - (Hub.LastPurchaseAt or 0) > 5 or type(data) ~= "table" then
			return
		end
		local body = string.lower(tostring(data.BodyText or data.Description or ""))
		local header = string.lower(tostring(data.Header or data.Title or ""))
		local noFunds = header:find("no funds", 1, true) or body:find("no funds", 1, true) or body:find("can not afford", 1, true)
		local noContribution = header:find("not enough contribution", 1, true) or body:find("not enough contribution", 1, true) or body:find("not contributed enough", 1, true) or body:find("contribute more", 1, true)
		if not noFunds and not noContribution then
			return
		end
		table.clear(Hub.FundReservations)
		Hub.PurchaseReadyAt = now() + 3
		Hub.NextPurchaseCheck = now() + 3
		if noContribution then
			Hub.ForceClientFundingUntil = now() + 30
			Hub.Stats.ContributionFallbacks = (Hub.Stats.ContributionFallbacks or 0) + 1
			Hub.LastFundingIssue = {
				Source = "Station",
				Available = contributionFunds(),
				Required = Hub.LastPurchasePrice or 0,
				Reason = "Contribution",
				Time = now(),
			}
			setStatus("Contribution too low; using wallet")
		else
			Hub.Stats.FundsSkipped = (Hub.Stats.FundsSkipped or 0) + 1
			setStatus("Station funds changed; recalculating")
		end
	end)
	table.insert(Hub.Connections, connection)
end

local retirementConnection = Remote.OnClientEvent:Connect(function(eventName)
	if eventName == "Retired" and not modern then
		Hub.RetirePending = false
		Hub.RetireRetryAt = now() + 300
		Hub.Stats.Retirements = (Hub.Stats.Retirements or 0) + 1
		setStatus("Retired successfully")
	end
end)
table.insert(Hub.Connections, retirementConnection)

local payMod = ReplicatedStorage:FindFirstChild("Paycheck")
local payEvent = payMod and payMod:FindFirstChild("Event")
local payout = ReplicatedStorage:FindFirstChild("TimePayout")
local claimEvent = payout and payout:FindFirstChild("Event")
local tokenFunc = ReplicatedStorage:FindFirstChild("RewardTokensRequest")
local checks, payDone = {}, {}
local payAt, tokenAt = 0, 0
local activePay
Hub.Stats.Paychecks = 0
Hub.Stats.PaycheckCash = 0
Hub.Stats.Tokens = 0
Hub.Stats.TokenClaims = 0
Hub.Stats.RetirementRP = 0
Hub.Stats.StockSpend = 0

if payEvent and payEvent:IsA("RemoteEvent") then
    connect(payEvent.OnClientEvent, function(data)
        if type(data) == "table" and data.ClaimType == "Playtime" and type(data.Id) == "string" and not payDone[data.Id] then
            checks[data.Id] = checks[data.Id] or {Amount=tonumber(data.Amount) or 0, Retry=0}
        end
    end)
end
if claimEvent and claimEvent:IsA("RemoteEvent") then
    connect(claimEvent.OnClientEvent, function(action, data)
        if action ~= "ClaimResult" or type(data) ~= "table" then return end
        local id = data.Token
        local check = type(id) == "string" and checks[id]
        if not check then return end
        if data.Ok == true then
            Hub.Stats.Paychecks += 1
            Hub.Stats.PaycheckCash += check.Amount
            Hub.LastReward = string.format("Paycheck +$%.2f",check.Amount)
            payDone[id] = true
            checks[id] = nil
        else
            check.Retry = now()+30
        end
        if activePay == id then activePay = nil end
    end)
end

local function rewardStep()
    if not Hub.Enabled then return end
    if Hub.AutoPaycheck and claimEvent and claimEvent:IsA("RemoteEvent") and now() >= payAt then
        payAt = now()+5
        if activePay and checks[activePay] and checks[activePay].Retry <= now() then activePay = nil end
        if not activePay then
            for id, check in checks do
                if check.Retry <= now() then
                    check.Retry = now()+15
                    activePay = id
                    local native = false
                    if not check.NativeTried and payMod then
                        check.NativeTried = true
                        local ok, api = pcall(require, payMod)
                        if ok and type(api) == "table" and type(api.cashCheck) == "function" then
                            native = pcall(api.cashCheck)
                        end
                    end
                    if not native and Hub.Enabled and Hub.AutoPaycheck and activePay == id then
                        claimEvent:FireServer("Claim", id)
                    end
                    break
                end
            end
        end
        if not activePay then claimEvent:FireServer("Sync") end
    end
    if Hub.AutoTokens and tokenFunc and tokenFunc:IsA("RemoteFunction") and now() >= tokenAt then
        tokenAt = now()+20
        local ok, result = pcall(tokenFunc.InvokeServer, tokenFunc, "GetState")
        local state = ok and type(result) == "table" and result.State
        if type(state) ~= "table" then return end
        Hub.TokenBalance = state.Balance
        for i, reward in (state.Milestones or {}) do
            if reward.Status == "Ready" and Hub.Enabled and Hub.AutoTokens then
                local good, reply = pcall(tokenFunc.InvokeServer, tokenFunc, "Claim", i)
                if good and type(reply) == "table" and reply.Ok == true then
                    local bal = reply.State and tonumber(reply.State.Balance)
                    local old = tonumber(Hub.TokenBalance)
                    local gained = bal and old and math.max(0,bal-old) or tonumber(reward.Amount) or 0
                    Hub.Stats.Tokens += gained
                    Hub.Stats.TokenClaims += 1
                    Hub.TokenBalance = bal or Hub.TokenBalance
                    Hub.LastReward = "Tokens +" .. gained
                end
                break
            end
        end
    end
end

local Library
local mark
local markText
local labels = {}
local stopped = false
local lastUi = 0
local lastClean = 0
local lastErr = 0

local function stop(fromUI)
    if stopped then return end
    stopped = true
    Hub.Enabled = false
    Hub.Paused = true
    stopCrank()
    finishMini(true)
    if scanOwned and scanning() then releaseScanner() end
    clearRest(false)
    saveSettings()
    for _, conn in ipairs(Hub.Connections) do pcall(function() conn:Disconnect() end) end
    table.clear(Hub.Connections)
    table.clear(index.Prompts)
    table.clear(index.Seats)
    table.clear(Hub.Cooldowns)
    table.clear(Hub.BadStacks)
    table.clear(Hub.FundReservations)
    Hub.PendingStack = nil
    Hub.PendingScrap = nil
    if env.ZSSHub == Hub then env.ZSSHub = nil end
    if env.ZSSAutomation == Hub then env.ZSSAutomation = nil end
    setStatus("Stopped")
    if mark then pcall(function() mark:Destroy() end); mark = nil end
    table.clear(checks)
    table.clear(payDone)
    if Library and not fromUI then pcall(function() Library:Unload() end) end
end
Hub.Stop = stop

local function toggle(box, key, title, tip)
    box:AddToggle(key, {
        Text = title, Default = Hub[key], Tooltip = tip,
        Callback = function(val)
            Hub[key] = val
            changed()
        end,
    })
end

local function slider(box, key, title, min, max, round, scale, suffix)
    scale = scale or 1
    box:AddSlider(key, {
        Text = title, Default = Hub[key] * scale,
        Min = min, Max = max, Rounding = round, Suffix = suffix,
        Callback = function(val)
            Hub[key] = val / scale
            changed()
        end,
    })
end

local fuels = {"Gasoline87", "Gasoline90", "Gasoline94", "DieselBasic", "DieselPlus", "Electricity"}
local fuelNames = {"Gasoline 87", "Gasoline 90", "Gasoline 94", "Diesel basic", "Diesel plus", "Electricity"}

local function ui()
    local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
    Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
    local Theme = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
    local Save = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
    Library:OnUnload(function() stop(true) end)
    local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
    local win = Library:CreateWindow({
        Title = "ZSS Autofarm",
        Footer = "Zach's Service Station",
        Icon = "wrench",
        Center = true,
        AutoShow = true,
        Resizable = true,
        ShowCustomCursor = not Library.IsMobile,
        MobileButtonsSide = "Right",
        NotifySide = "Right",
        Size = UDim2.fromOffset(math.clamp(view.X - 36, 480, 740), math.clamp(view.Y - 54, 240, 520)),
    })
    Hub.Window = win
    Hub.Library = Library
    if type(Library.AddDraggableLabel) == "function" then
        mark = Library:AddDraggableLabel("ZSS | Paused", "activity")
        mark:SetVisible(Hub.ShowWatermark)
        Hub.Watermark = mark
    end
    local main = win:AddTab("Main", "house")
    local store = win:AddTab("Store", "shopping-cart")
    local cars = win:AddTab("Vehicles", "car")
    local budget = win:AddTab("Budget", "wallet")
    local station = win:AddTab("Station", "zap")
    local settings = win:AddTab("Settings", "settings")

    local ctrl = main:AddLeftGroupbox("Automation")
    ctrl:AddToggle("ZSSRunning", {
        Text = "Enable autofarm", Default = false,
        Callback = function(val)
            Hub.Paused = not val
            if not val then
                stopCrank()
                finishMini(true)
                clearRest(true)
                resetRecovery()
                if scanOwned and scanning() then releaseScanner() end
            end
            setStatus(val and "Starting automation" or "Paused")
        end,
    })
    labels.status = ctrl:AddLabel("Status: Paused", false)
    ctrl:AddLabel(modern and "Current station API" or "Legacy station API", true)
    labels.energy = ctrl:AddLabel("Energy: --", false)
    labels.funds = ctrl:AddLabel("Funds: --", false)
    ctrl:AddButton("Unload", function() stop(false) end)
    local stats = main:AddRightGroupbox("Session statistics")
    labels.store = stats:AddLabel("Store: --", false)
    labels.cars = stats:AddLabel("Vehicles: --", false)
    labels.other = stats:AddLabel("Purchases: --", false)
    labels.errors = stats:AddLabel("Errors: 0", false)
    stats:AddButton("Reset counters", function()
        for key in pairs(Hub.Stats) do Hub.Stats[key] = 0 end
    end)
    local energy = main:AddLeftGroupbox("Energy and progression")
    toggle(energy, "AutoStamina", "Recover stamina")
    energy:AddDropdown("RestMethod", {Text="Energy recovery method", Values={"Seat","BloxBull","Automatic"}, Default=Hub.RestMethod, Callback=function(val)
        if Hub.RestMethod ~= val then clearRest(true); resetRecovery() end
        Hub.RestMethod = val
        changed()
    end})
    energy:AddLabel("BloxBull uses personal funds above the wallet reserve. Automatic only buys with wallet spending enabled.", true)
    slider(energy, "RestLow", "Rest below", 10, 90, 0, 100, "%")
    slider(energy, "RestHigh", "Resume above", 20, 100, 0, 100, "%")
    toggle(energy, "AutoRetire", "Auto retire", "Uses the current retirement preview and confirmation. Resets job levels in exchange for RP.")
    slider(energy, "RetireMinRP", "Minimum retirement RP", 1, 100, 0)
    slider(energy, "RetireJobs", "Jobs at level cap", 1, 5, 0)
    local rewards = main:AddRightGroupbox("Rewards")
    toggle(rewards, "AutoPaycheck", "Claim paychecks")
    toggle(rewards, "AutoTokens", "Claim playtime tokens")
    rewards:AddLabel("Rewards remain active when station automation is paused.", true)
    labels.rewards = rewards:AddLabel("Rewards: --", true)
    local jobs = store:AddLeftGroupbox("Store jobs")
    toggle(jobs, "AutoRestock", "Restock shelves")
    toggle(jobs, "AutoClean", "Clean station")
    toggle(jobs, "AutoCashier", "Cashier")
    local stock = store:AddRightGroupbox("Stock and purchasing")
    toggle(stock, "AutoBuyFuel", "Buy fuel")
    toggle(stock, "AutoBuyProducts", "Buy products")
    toggle(stock, "AutoMechanicStock", "Buy mechanic parts")
    slider(stock, "FuelThreshold", "Fuel threshold", 0, 50, 0, 100, "%")
    slider(stock, "FuelTarget", "Fuel target", 40, 100, 0, 100, "%")
    slider(stock, "ProductTarget", "Shelf stock target", 20, 100, 0, 100, "%")
    toggle(stock, "BatchOrders", "Combine products into one delivery")
    slider(stock, "BatchTypes", "Maximum types per delivery", 1, 12, 0)
    slider(stock, "ProductBatch", "Maximum units per product", 4, 50, 0)
    labels.delivery = stock:AddLabel("Delivery: --", true)
    slider(stock, "ProductMinimum", "Product minimum", 0, 100, 0)
    slider(stock, "MechanicMinimum", "Part minimum", 0, 100, 0)
    local service = cars:AddLeftGroupbox("Customer services")
    toggle(service, "AutoRefuel", "Refuel customers")
    toggle(service, "AutoCarWash", "Wash cars")
    toggle(service, "AutoWindshield", "Clean windshields")
    local mech = cars:AddRightGroupbox("Garage and maintenance")
    toggle(mech, "AutoMechanic", "Mechanic jobs")
    toggle(mech, "AutoScrap", "Collect scraps")
    toggle(mech, "AutoRepair", "Repair machines")

    local money = budget:AddLeftGroupbox("Protected funds")
    labels.budgetStation = money:AddLabel("Station: --")
    labels.budgetBills = money:AddLabel("Bills: --")
    labels.budgetReserve = money:AddLabel("Protected: --")
    labels.budgetSpend = money:AddLabel("Spendable: --")
    slider(money, "MinimumStationReserve", "Minimum reserve", 0, 2000, 0)
    slider(money, "BillReserveMultiplier", "Bill multiplier", 1, 5, 2)
    slider(money, "BillExtraBuffer", "Extra bill buffer", 0, 500, 0)
    toggle(money, "CheapestPurchases", "Small purchases")
    toggle(money, "AllowWallet", "Allow personal wallet spending")
    slider(money, "OrderFraction", "Product order share of surplus", 10, 100, 0, 100, "%")
    slider(money, "WalletReserve", "Wallet reserve", 0, 100000, 0)
    local mgr = station:AddRightGroupbox("Reputation and management")
    toggle(mgr,"AutoManager","Automatic station manager")
    toggle(mgr,"ReviewPriority","Prioritize customer complaints")
    toggle(mgr,"AutoAssortment","Expand product assortment")
    toggle(mgr,"AutoLicense","Purchase product licenses")
    toggle(mgr,"AutoEquipment","Purchase and place equipment")
    slider(mgr,"ManagerShare","Management share of surplus",10,100,0,100,"%")
    slider(mgr,"StarterStock","New product starter stock",2,20,0)
    labels.manager = mgr:AddLabel("Manager: --",true)
    labels.assortment = mgr:AddLabel("Assortment: --")
    labels.rating = mgr:AddLabel("Rating: --")
    labels.reviewIssues = mgr:AddLabel("Complaints: --",true)
    labels.managementSpend = mgr:AddLabel("Investment: --",true)
    local upgrades = budget:AddRightGroupbox("Station upgrades")
    toggle(upgrades, "AutoStationUpgrades", "Automatic upgrades")
    toggle(upgrades, "ExpansionPriority", "Prioritize expansion")
    slider(upgrades, "UpgradeSpendCap", "Maximum upgrade cost", 20, 2000, 0)
    slider(upgrades, "UpgradeFraction", "Share of surplus", 5, 100, 0, 100, "%")
    slider(upgrades, "UpgradeCheckInterval", "Upgrade check delay", 2, 60, 0, 1, "s")

    local fast = main:AddRightGroupbox("Minigame performance")
    toggle(fast,"FastCashier","Fast cashier handoff")
    toggle(fast,"FastRestock","Fast restock handoff")
    toggle(fast,"FastCrank","Fast generator restart")
    labels.miniSpeed = fast:AddLabel("Cycle timing: --",true)
    fast:AddLabel("Server timing preserved. Shortens confirmed session cooldowns.",true)
    local gen = main:AddLeftGroupbox("Generator recovery")
    toggle(gen, "AutoPower", "Auto crank generator")
    local syncing = false
    local function powerSet(key,val)
        if syncing then return end
        syncing = true
        Hub[key] = val/100
        if key == "PowerLow" then
            Hub.PowerHigh = math.max(Hub.PowerHigh,Hub.PowerLow+0.05)
        else
            Hub.PowerLow = math.min(Hub.PowerLow,Hub.PowerHigh-0.05)
        end
        local opts = Library.Options
        for _, k in {"PowerLow","PowerHigh"} do
            local opt = opts and opts[k]
            local value = math.floor(Hub[k]*100+0.5)
            if opt and opt.Value ~= value then opt:SetValue(value) end
        end
        syncing = false
        changed()
    end
    gen:AddSlider("PowerLow", {Text="Start cranking below",Default=Hub.PowerLow*100,Min=5,Max=80,Rounding=0,Suffix="%",Callback=function(val) powerSet("PowerLow",val) end})
    gen:AddSlider("PowerHigh", {Text="Stop cranking at",Default=Hub.PowerHigh*100,Min=20,Max=100,Rounding=0,Suffix="%",Callback=function(val) powerSet("PowerHigh",val) end})
    labels.genCharge = gen:AddLabel("Battery: --")
    gen:AddLabel("Power shortages can start recovery early.", true)
    local power = station:AddLeftGroupbox("Power overview")
    labels.powerState = power:AddLabel("Power: --")
    labels.powerAvail = power:AddLabel("Supply: --")
    labels.powerAlert = power:AddLabel("Power health: --")
    labels.powerUse = power:AddLabel("Usage: --")
    labels.powerReq = power:AddLabel("Demand: --")
    labels.powerGap = power:AddLabel("Deficit: --")
    labels.powerSolar = power:AddLabel("Solar: --")
    labels.powerManual = power:AddLabel("Manual generation: --")
    labels.powerGrid = power:AddLabel("Grid: --")
    labels.powerBattery = power:AddLabel("Battery use: --")
    local shifts = station:AddRightGroupbox("Shift management")
    toggle(shifts,"AutoShift","Automatic shift management")
    toggle(shifts,"ShiftLights","Manage station lights")
    toggle(shifts,"ShiftAC","Manage installed AC")
    toggle(shifts,"ShiftRadio","Manage station radio")
    shifts:AddDropdown("ShiftMusic",{Text="Opening music",Values={"Last channel","LoFi Stereo","Generic Techno","Calm Electronics","Funky Country"},Default=Hub.ShiftMusic,Callback=function(val) Hub.ShiftMusic=val; changed() end})
    labels.shift = shifts:AddLabel("Shift: --")
    labels.shiftLights = shifts:AddLabel("Lights: --")
    labels.shiftAC = shifts:AddLabel("AC: --")
    labels.shiftRadio = shifts:AddLabel("Radio: --")
    shifts:AddLabel("Follows actual station business hours. Other farm tasks can continue after closing.",true)
    local tanks = station:AddRightGroupbox("Fuel and electricity")
    for i, name in ipairs(fuels) do
        labels["tank" .. name] = tanks:AddLabel(fuelNames[i] .. ": --")
    end
    local state = station:AddLeftGroupbox("Station overview")
    labels.stationLevel = state:AddLabel("Station level: --")
    labels.stationOpen = state:AddLabel("Open: --")
    labels.stationHours = state:AddLabel("Business hours: --")
    labels.upgradePerm = state:AddLabel("Upgrade permission: --")
    labels.upgradeCash = state:AddLabel("Upgrade budget: --")
    labels.pumpState = state:AddLabel("Pumps: --")
    labels.upgradeState = state:AddLabel("Upgrade setting: --")

    local run = settings:AddLeftGroupbox("Scheduler")
    slider(run, "Interval", "Check interval", 0.05, 0.5, 2, 1, "s")
    slider(run, "ChecksPerTick", "Jobs per tick", 1, 10, 0)
    run:AddButton("Save current settings", function()
        local ok = saveSettings()
        Library:Notify(ok and "Settings saved" or "Could not save settings")
    end)
    local menu = settings:AddRightGroupbox("Interface")
    menu:AddToggle("ShowWatermark", {Text="Floating status watermark", Default=Hub.ShowWatermark, Callback=function(val)
        Hub.ShowWatermark = val
        if mark then mark:SetVisible(val) end
        changed()
    end})
    menu:AddLabel("Menu keybind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
    Library.ToggleKeybind = Library.Options.MenuKeybind
    menu:AddDropdown("DPIScale", {
        Text = "UI scale", Values = {"50%", "75%", "100%", "125%", "150%"},
        Default = "100%",
        Callback = function(val) Library:SetDPIScale(tonumber(val:gsub("%%", "")) or 100) end,
    })
    Theme:SetLibrary(Library)
    Save:SetLibrary(Library)
    Theme:SetFolder("ZSSHub")
    Save:SetFolder("ZSSHub/Configs")
    Save:IgnoreThemeSettings()
    Save:SetIgnoreIndexes({"MenuKeybind", "ZSSRunning"})
    Save:BuildConfigSection(settings)
    Theme:ApplyToTab(settings)
    Save:LoadAutoloadConfig()
    Library.Toggles.ZSSRunning:SetValue(false)
    Library:Notify("ZSS loaded. Enable autofarm in Main.")
end

local function setLabel(key, val)
    if labels[key] and labels[key].Text ~= val then labels[key]:SetText(val) end
end

local function numAttr(obj, key)
    local val = obj and obj:GetAttribute(key)
    if type(val) ~= "number" or val ~= val or math.abs(val) == math.huge then return nil end
    return val
end

local function fmtAttr(obj, key)
    local val = numAttr(obj, key)
    return val and string.format("%.2f", val) or "--"
end

local function boolAttr(obj, key, yes, no)
    local val = obj and obj:GetAttribute(key)
    if type(val) ~= "boolean" then return "--" end
    return val and yes or no
end

local function updateStation()
    local station = root("Station")
    setLabel("powerState", "Power: " .. boolAttr(station, "Power", "On", "Off"))
    setLabel("powerAvail", "Supply: " .. boolAttr(station, "Power_Available", "Available", "Unavailable"))
    local gap = numAttr(station, "Power_Deficit")
    local alert = "--"
    if station then
        if station:GetAttribute("Power") == false then
            alert = "Station power off"
        elseif station:GetAttribute("Power_Available") == false then
            alert = "No power supply"
        elseif gap and gap > 0.001 then
            alert = "Insufficient power"
        elseif gap then
            alert = "No reported deficit"
        end
    end
    setLabel("powerAlert", "Power health: " .. alert)
    setLabel("powerUse", "Usage: " .. fmtAttr(station, "Power_TotalUsage"))
    setLabel("powerReq", "Demand: " .. fmtAttr(station, "Power_TotalRequested"))
    setLabel("powerGap", "Deficit: " .. fmtAttr(station, "Power_Deficit"))
    setLabel("powerSolar", "Solar: " .. fmtAttr(station, "SolarGeneration"))
    setLabel("powerManual", "Manual generation: " .. fmtAttr(station, "ManualPowerGeneration"))
    setLabel("powerGrid", "Grid: " .. boolAttr(station, "Power_HasGrid", "Connected", "Not connected"))
    setLabel("powerBattery", "Battery use: " .. boolAttr(station, "Power_UseBatteries", "Enabled", "Disabled"))
    setLabel("stationLevel", "Station level: " .. fmtAttr(station, "Station_Level"))
    setLabel("stationOpen", "Open: " .. boolAttr(station, "Open", "Yes", "No"))
    setLabel("stationHours", "Business hours: " .. boolAttr(station, "Time_IsOpen", "Active", "Inactive"))
    local open = Hub.Shift.Open()
    setLabel("shift","Shift: "..(open == nil and "Unknown" or open and "Open" or "Closed"))
    setLabel("shiftLights","Lights: "..boolAttr(station,"Lights_Enabled","On","Off"))
    setLabel("shiftAC","AC: "..(Hub.ShiftACState or "Waiting for check"))
    local radio = Hub.Shift.Radio()
    setLabel("shiftRadio","Radio: "..(radio and (radio.Enabled == true and tostring(radio.ChannelTitle or radio.ChannelId) or "Off") or "Unavailable"))
    setLabel("upgradePerm", "Upgrade permission: " .. boolAttr(LocalPlayer, "Permission_BuyStationUpgrades", "Allowed", "Denied"))
    setLabel("upgradeCash", string.format("Upgrade budget: $%.2f", math.min(availableFunds("Station"), math.max(0, tonumber(Hub.UpgradeSpendCap) or 0))))
    setLabel("upgradeState", "Upgrade setting: " .. (Hub.AutoStationUpgrades and "On" or "Off"))
    local tanks = fuelRoot()
    local elec, cap = numAttr(tanks,"Electricity"), numAttr(tanks,"Electricity_Max")
    setLabel("genCharge", elec and cap and cap>0 and string.format("Battery: %.0f%% | %s",elec/cap*100,crank and "Cranking" or "Standby") or "Battery: --")
    for i, name in ipairs(fuels) do
        local cur = numAttr(tanks, name)
        local cap = numAttr(tanks, name .. "_Max") or numAttr(tanks, "Max" .. name)
        local status = "--"
        if cur and cap and cap > 0 then
            local ratio = cur / cap
            status = string.format("%.1f/%.1f (%.0f%%)%s", cur, cap, ratio * 100, ratio <= Hub.FuelThreshold and " LOW" or "")
        end
        setLabel("tank" .. name, fuelNames[i] .. ": " .. status)
    end
    local pumps = root("Pumps")
    local count, broken = 0, 0
    if pumps then
        for _, obj in ipairs(pumps:GetChildren()) do
            if obj:IsA("Model") and obj:GetAttribute("Type") then
                count = count + 1
                if obj:GetAttribute("Broken") then broken = broken + 1 end
            end
        end
    end
    setLabel("pumpState", pumps and string.format("Pumps: %d | Broken: %d", count, broken) or "Pumps: --")
end

local function updateUI()
    if now() - lastUi < 0.5 then return end
    lastUi = now()
    local s = Hub.Stats
    if mark and Hub.ShowWatermark then
        local status = Hub.Paused and (Hub.AutoPaycheck or Hub.AutoTokens) and "Paused / rewards active" or Hub.Status
        local str = string.format("ZSS | %s | $%.1f station | %d%% energy | %d scanned / %d stocked", status, rawFunds("Station"), math.floor(staminaRatio()*100), s.Scanned or 0, s.Restocked or 0)
        if #str > 155 then str = str:sub(1,152).."..." end
        if str ~= markText then markText = str; mark:SetText(str) end
    end
    setLabel("rewards", string.format("Paychecks: %d ($%.2f) | Tokens: +%d | RP: +%d", s.Paychecks or 0,s.PaycheckCash or 0,s.Tokens or 0,s.RetirementRP or 0))
    setLabel("status", "Status: " .. Hub.Status)
    setLabel("miniSpeed",string.format("Cashier %.2fs | Restock %.2fs | Crank %.2fs",Hub.CashierCycleTime or 0,Hub.RestockCycleTime or 0,Hub.CrankCycleTime or 0))
    local mgr = Hub.Manager
    setLabel("manager","Manager: "..(Hub.AutoManager and mgr.Status or "Disabled").." | Reviews: "..#mgr.Reviews)
    setLabel("assortment",string.format("Stocked types: %d%s | Assigned: %d",mgr.Stocked or 0,mgr.Target and "/"..mgr.Target or "",mgr.Assigned or 0))
    local st = root("Station")
    setLabel("rating",string.format("Rating: %.2f%s",st and tonumber(st:GetAttribute("Rating")) or 0,mgr.NextRating and string.format(" | Next: %.1f",mgr.NextRating) or ""))
    local issues=mgr.Issues or {}
    setLabel("reviewIssues",string.format("Complaints: Clean %d | Fuel %d | Checkout %d | Comfort %d",issues.Clean or 0,issues.Refuel or 0,issues.Cashier or 0,issues.Comfort or 0))
    setLabel("managementSpend",string.format("Licenses: %d | Equipment: %d | Spend: $%.2f",s.LicensesBought or 0,s.EquipmentBought or 0,s.ExpansionSpend or 0))
    setLabel("energy", string.format("Energy: %d%%", math.floor(staminaRatio() * 100)))
    setLabel("funds", string.format("Wallet $%.2f | Station $%.2f", rawFunds("Client"), rawFunds("Station")))
    setLabel("store", string.format("Restocked: %d | Clean: %d | Scanned: %d", s.Restocked, s.Cleaned, s.Scanned))
    setLabel("cars", string.format("Fuel: %d | Wash: %d | Windows: %d | Mechanic: %d | Scrap: %d", s.CarsRefueled, s.CarWashSides, s.WindshieldsCleaned, s.MechanicSteps, s.ScrapsCollected))
    setLabel("other", string.format("Orders: %d | Upgrades: %d | Repairs: %d | Retired: %d", s.Purchases, s.StationUpgrades, s.MachinesRepaired, s.Retirements))
    setLabel("errors", string.format("Errors: %d | Invalid positions: %d | Funds skipped: %d", (s.Errors or 0)+(s.UIErrors or 0), s.InvalidPositions, s.FundsSkipped or 0))
    setLabel("budgetStation", string.format("Station: $%.2f", rawFunds("Station")))
    setLabel("budgetBills", string.format("Bills: $%.2f", estimatedBills()))
    setLabel("budgetReserve", string.format("Protected: $%.2f", stationReserve()))
    setLabel("budgetSpend", string.format("Spendable: $%.2f", availableFunds("Station")))
    local last = Hub.LastOrder
    local waiting = math.max(0,math.ceil(deliveryAt-now()))
    setLabel("delivery", waiting>0 and string.format("Delivery: %ds | %d types",waiting,last and last.Types or 0) or (next(pendingOrders) and "Delivery: awaiting stock" or "Delivery: ready"))
    updateStation()
end

local ok, err = pcall(ui)
if not ok then
    warn("[ZSS] Obsidian failed: " .. tostring(err))
    stop(false)
    return
end

local function tick()
    Hub.Stage = "Settings"
    if dirtyAt and now() >= dirtyAt then
        dirtyAt = nil
        saveSettings()
    end
    if now() - lastClean >= 15 then
        lastClean = now()
        for key, expiry in pairs(Hub.Cooldowns) do
            if expiry <= lastClean then Hub.Cooldowns[key] = nil end
        end
        for key, expiry in pairs(Hub.BadStacks) do
            if expiry <= lastClean then Hub.BadStacks[key] = nil end
        end
        clearFundReservations()
    end
    Hub.Stage = "Pending tasks"
    refreshOrders()
    if Hub.AutoManager and not Hub.Paused then Hub.Manager.Scan() end
    resolvePendingStack()
    resolvePendingScrap()
    resolveRetirement()
    if modern and mini and mini.Kind == "Cashier" then
        local m = mini
        local reg = m.Target
        local items = reg and reg.Parent and reg:FindFirstChild("Items")
        local count = items and #items:GetChildren()
        if count ~= m.LastCount then
            m.LastCount = count
            m.Activity = now()
        end
        if count == 0 then
            m.EmptyAt = m.EmptyAt or now()
        else
            m.EmptyAt = nil
        end
        local active = scanning()
        if active then m.WasScanning = true end
        local inFlight = m.Pending ~= nil
        local pastDeadline = not m.Deadline or workspace:GetServerTimeNow() > m.Deadline + 12
        if not Hub.AutoCashier or not reg or not reg.Parent then
            finishMini(true)
        elseif m.WasScanning and not active and reg:GetAttribute("InUse") ~= true then
            Hub.LastCashierExit = "Server released checkout"
            finishMini(false)
        elseif m.Id and m.IdleAt and m.EmptyAt and not inFlight and now()-math.max(m.IdleAt,m.EmptyAt) >= (Hub.FastCashier and 0.6 or 1.5) then
            Hub.LastCashierExit = "Confirmed idle"
            Hub.Stats.CompletedCheckouts = (Hub.Stats.CompletedCheckouts or 0) + 1
            finishMini(true)
        elseif now()-m.Activity > 30 and pastDeadline then
            Hub.LastCashierExit = "Inactive timeout"
            Hub.Stats.CashierTimeouts = (Hub.Stats.CashierTimeouts or 0) + 1
            finishMini(true)
        end
    end
    if mini and mini.Kind ~= "Cashier" then
        local expired = mini.Deadline and workspace:GetServerTimeNow()>mini.Deadline+12 or not mini.Deadline
        if (not mini.Id and now()-mini.Started>5) or (now()-mini.Activity>30 and expired) then finishMini(true) end
    end
    if modern and scanning() and (not mini or mini.Kind ~= "Cashier") then
        if scanOwned then
            releaseScanner()
            return
        end
    elseif not scanning() and not (mini and mini.Kind == "Cashier") then
        scanOwned = false
    end
    if Hub.Paused then
        setStatus("Paused")
    elseif not root("Station") then
        setStatus("Waiting for station to load")
    elseif crank then
        powerStep()
        return
    elseif seated() then
        if mini then finishMini(true) end
        if Hub.Resting and ownsRestSeat() then
            staminaStep()
        else
            clearRest(false)
            setStatus("Sitting manually - automation waiting")
        end
        return
    elseif mini then
        setStatus(mini.Kind .. " in progress")
    elseif modern and ownBox and getCharacter() and getCharacter():FindFirstChild("RestockBox") == ownBox then
        modernRestock()
    elseif Hub.Resting or not characterBusy() then
        Hub.Stage = "Stamina"
        local acted = false
        if not Hub.Resting and Hub.Shift.Open() == false and not characterBusy() then acted = Hub.Shift.Step() end
        if not acted and Hub.AutoPower and powerCritical() and not characterBusy() then
            acted = powerStep()
        end
        if not acted then acted = staminaStep() end
        if Hub.Enabled and not Hub.Paused and not acted and not characterBusy() then
            Hub.Stage = "Work"
            acted = Hub.Shift.Step() or powerStep() or Hub.Manager.ServiceStep() or retireStep() or (modern and modernRestock()) or (Hub.Manager.ExpansionCost()~=nil and stationUpgradeStep(true)) or Hub.Manager.Step() or workStep() or purchaseStep() or stationUpgradeStep()
        elseif Hub.Enabled and not Hub.Paused then
            purchaseStep()
        end
        if not acted and now() - (Hub.StatusAt or 0) > 2 then setStatus("Idle") end
        if not Hub.Paused and not mini and not crank and not characterBusy() and now() >= Hub.NextPurchaseCheck then purchaseStep() end
    end
end

task.spawn(function()
    while Hub.Enabled do
        if modern and type(StatHolder.GetStationSpendLimit) == "function" then
            local ok, value = pcall(StatHolder.GetStationSpendLimit, LocalPlayer)
            if ok and type(value) == "number" then Hub.StationSpendLimit = value end
        end
        task.wait(2)
    end
end)
task.spawn(function()
    while Hub.Enabled do
        local ok, err = pcall(rewardStep)
        if not ok then Hub.LastRewardError = tostring(err); task.wait(5) end
        task.wait(1)
    end
end)

task.spawn(function()
    while Hub.Enabled do
        local ok, err = pcall(updateUI)
        if not ok then
            Hub.Stats.UIErrors = (Hub.Stats.UIErrors or 0) + 1
            Hub.LastUIError = tostring(err)
        end
        task.wait(0.5)
    end
end)
task.spawn(function()
    while Hub.Enabled do
        local started = now()
        local success, why = xpcall(tick, function(err)
            return tostring(Hub.Stage) .. ": " .. debug.traceback(tostring(err), 2)
        end)
        if not success then
            Hub.Stats.Errors = (Hub.Stats.Errors or 0) + 1
            Hub.LastError = tostring(why)
            setStatus("Scheduler: " .. tostring(why))
            if now() - lastErr >= 5 then
                lastErr = now()
                warn("[ZSS] " .. tostring(why))
            end
        end
        if Hub.Enabled then task.wait(math.max(0.03, Hub.Interval - (now() - started))) end
    end
end)
print("[ZSS] Obsidian loaded; awaiting activation")
