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
	MinimumStationReserve = 100,
	BillReserveMultiplier = 2,
	BillExtraBuffer = 25,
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
	AutoStamina = true,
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
	"AutoBuyFuel", "AutoBuyProducts", "AutoRestock", "AutoClean", "AutoCashier",
	"AutoRefuel", "AutoCarWash", "AutoWindshield", "AutoScrap", "AutoRetire",
	"AutoStamina", "AutoRepair", "AutoMechanic", "AutoMechanicStock",
	"FuelThreshold", "ProductMinimum", "MechanicMinimum", "RestLow", "RestHigh",
}
local SavedSettingLookup = {}
for _, key in ipairs(SavedSettingKeys) do SavedSettingLookup[key] = true end

local function collectSettings()
	local data = { Version = 1 }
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
    local limits = {
        Interval = {0.05, 0.5}, ChecksPerTick = {1, 10}, UpgradeCheckInterval = {2, 60},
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
	local current = LocalPlayer:GetAttribute("Stamina") or 0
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
	return managerPresent() and "Client" or "Station"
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
		estimatedBills() * math.max(1, tonumber(Hub.BillReserveMultiplier) or 1) + math.max(0, tonumber(Hub.BillExtraBuffer) or 0)
	)
end
Hub.GetStationReserve = stationReserve

local function availableFunds(source)
	local reservations = reservedFunds(source)
	local available = math.max(0, rawFunds(source) - reservations)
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
	if now() < (Hub.ForceClientFundingUntil or 0) then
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
    local source = now() < (Hub.ForceClientFundingUntil or 0) and "Client" or preferredFundingSource()
    local budget = availableFunds(source)
    if source == "Station" then budget = math.max(budget, availableFunds("Client")) end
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

local function moveAndPrompt(prompt, status)
    if not Hub.Enabled or Hub.Paused or characterBusy() or not prompt or not prompt.Parent or not prompt.Enabled then return false end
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
        task.wait(0.08)
        if not Hub.Enabled or Hub.Paused or char ~= getCharacter() or seated() or not prompt.Parent or not prompt.Enabled then return false end
        fireproximityprompt(prompt, 0)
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
	local price=tonumber((prompt.ActionText or ""):match("%$([%d%.]+)"))
	if price then return price end
	if prompt.Name == "BuyExpansion" then return 500 end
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
	local roots={root("Tycoon_BuyPlates"),root("Solar"),root("Pumps"),root("ElectricChargers"),root("FuelTanks"),root("Parking"),root("CarWash"),root("Windows"),root("StorageSystem"),root("StationUpgrade_1_Remove")}
	local out={}
	for _,root in pairs(roots) do
		if root then
			for _,prompt in ipairs(root:GetDescendants()) do
				if prompt:IsA("ProximityPrompt") and prompt.Enabled and UpgradePromptNames[prompt.Name] and string.find(string.lower(prompt.ObjectText or ""),"station funds",1,true) then
					local price=stationUpgradePrice(prompt)
					if price then table.insert(out,{Prompt=prompt,Price=price}) end
				end
			end
		end
	end
	return out
end

local function stationUpgradeStep()
	if characterBusy() or Hub.Resting or not Hub.AutoStationUpgrades or now() < (Hub.NextUpgradeCheck or 0) or now() < (Hub.UpgradeReadyAt or 0) or not workspace:GetAttribute("FinishedUpgrading") then return false end
	Hub.NextUpgradeCheck=now()+math.max(2,tonumber(Hub.UpgradeCheckInterval) or 5)
	local budget=availableFunds("Station")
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
	if moveAndPrompt(chosen.Prompt, "Buying station upgrade: " .. chosen.Prompt.ActionText) then
        reserveFunds("Station", chosen.Price, 5)
        Hub.UpgradeReadyAt = now() + math.max(5, chosen.Price / 50)
        Hub.Stats.StationUpgrades = Hub.Stats.StationUpgrades + 1
        return true
    end
	return false
end

local pendingOrders = {}
local function slots()
    local out = {}
    local shelves = root("Shelves")
    if shelves then
        for _, shelf in ipairs(shelves:GetChildren()) do
            for _, part in ipairs(shelf:GetChildren()) do
                local name = part:GetAttribute("CurrentProduct")
                local amount = part:GetAttribute("Amount")
                local cap = part:GetAttribute("Max")
                if part:IsA("BasePart") and part.Name:match("^Valid_") and type(name) == "string" and name ~= "" and type(amount) == "number" and type(cap) == "number" and cap > amount then
                    out[#out+1] = {Name=name, Shelf=shelf, Part=part, Amount=amount, Need=cap-amount}
                end
            end
        end
    end
    table.sort(out, function(a,b) return a.Amount < b.Amount end)
    return out
end

local function stockBoxes()
    local out = {}
    for _, folder in pairs({root("StorageShelves"), root("DeliveryFolder"), root("Garage")}) do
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

local function modernOrder()
    if not Hub.Enabled or Hub.Paused or not canPurchase() then return false end
    if workspace:GetAttribute("StaticTransitioning") then return false end
    local stock = {}
    for _, entry in ipairs(stockBoxes()) do
        stock[entry.Name] = (stock[entry.Name] or 0) + entry.Amount
    end
    local wanted = {}
    local function need(name, count, stat)
        local old = pendingOrders[name]
        if old and old > now() then return end
        if count > 0 then
            wanted[name] = {Count=math.floor(count), Stat=stat}
        end
    end
    if Hub.AutoBuyProducts then
        for _, entry in ipairs(slots()) do
            local amount = stock[entry.Name] or 0
            if amount <= Hub.ProductMinimum then
                local qty = math.min(entry.Need - amount, Hub.CheapestPurchases and 1 or 10)
                if qty > 0 then need(entry.Name, qty, "ProductsBought") end
            end
        end
    end
    local tanks = fuelRoot()
    if Hub.AutoBuyFuel and tanks then
        for name, data in pairs(StatHolder.Shop) do
            if data.Category == "Fuel" and name ~= "Electricity" then
                local cur = tanks:GetAttribute(name)
                local cap = tanks:GetAttribute(name .. "_Max")
                if type(cur) == "number" and type(cap) == "number" and cap > 0 and (Hub.FuelRequests[name] or cur / cap <= Hub.FuelThreshold) then
                    local missing = math.max(0, cap-cur-(stock[name] or 0))
                    need(name, math.min(missing, Hub.CheapestPurchases and 1 or 25), "FuelLiters")
                end
            end
        end
    end
    if Hub.AutoMechanicStock then
        local garage = root("Garage")
        local gs = garage and garage:FindFirstChild("Storage")
        if gs then
            local parts = {["Door (Left)"]="Door_Left",["Door (Right)"]="Door_Right",["Mirror (Left)"]="Mirror_Left",["Mirror (Right)"]="Mirror_Right",Wheel="Tires",Brakedisk="Brake_Discs"}
            for name, attr in pairs(parts) do
                local amount = gs:GetAttribute(attr)
                if type(amount) == "number" and amount <= Hub.MechanicMinimum then
                    local qty = math.max(0, Hub.MechanicMinimum+1-amount-(stock[name] or 0))
                    need(name, math.min(qty, Hub.CheapestPurchases and 1 or 5), "MechanicPartsBought")
                end
            end
        end
    end
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local products = assets and assets:FindFirstChild("Products")
    local choices = {}
    for name, entry in pairs(wanted) do
        local obj = products and products:FindFirstChild(name)
        if entry.Count > 0 and obj and obj:GetAttribute("Unlocked") == true then
            local ok, quote = pcall(StatHolder.GetStockOrderQuote, LocalPlayer, {[name]=entry.Count}, false, 0, function() return entry.Count end)
            if ok and type(quote) == "table" and type(quote.Total) == "number" and quote.Total >= 0 and type(quote.Items) == "table" then
                choices[#choices+1] = {Name=name, Quote=quote, Stat=entry.Stat}
            end
        end
    end
    table.sort(choices, function(a,b)
        if a.Quote.Total == b.Quote.Total then return a.Name < b.Name end
        return a.Quote.Total < b.Quote.Total
    end)
    local choice = choices[1]
    if not choice then return false end
    local quote = choice.Quote
    local src, expected, available = fundingSource(quote.Total)
    if not src then markFundingWait(expected, available, quote.Total); return false end
    Hub.LastPurchaseAt = now()
    Hub.LastPurchasePrice = quote.Total
    Hub.PurchaseReadyAt = now() + 8
    setStatus("Ordering " .. choice.Name)
    local ok, result = pcall(function()
        return ShopFunc:InvokeServer("SendOrder", {quote.Items, false, src == "Client" and true or nil})
    end)
    if not Hub.Enabled then return false end
    if not ok or not result then
        Hub.Stats.OrderFailures = (Hub.Stats.OrderFailures or 0)+1
        Hub.PurchaseReadyAt = now() + 15
        setStatus("Order rejected: " .. choice.Name)
        return false
    end
    local qty = quote.Items[choice.Name] or 0
    pendingOrders[choice.Name] = now() + math.max(30, (tonumber(quote.DeliveryTime) or 0)+20)
    reserveFunds(src, quote.Total, 3)
    Hub.Stats.Purchases = Hub.Stats.Purchases + 1
    Hub.Stats[choice.Stat] = Hub.Stats[choice.Stat] + qty
    Hub.FuelRequests[choice.Name] = nil
    Hub.LastOrder = {Name=choice.Name, Count=qty, Price=quote.Total, Source=src}
    setStatus("Ordered " .. qty .. "x " .. choice.Name)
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
        nextScanAt = now() + 10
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
        nextScanAt = now() + 10
        if stopRemote or scanning() then releaseScanner() end
    elseif stopRemote and m.Id and m.Remote then
        pcall(function() m.Remote:FireServer("Stop", m.Id) end)
    end
    local obj = m.Target
    if obj and obj.Parent then
        local qty
        if m.Kind == "Restock" then qty = tonumber(obj:GetAttribute("Amount")) or m.Before
        else
            local items = obj:FindFirstChild("Items")
            qty = items and #items:GetChildren() or 0
        end
        local delta = m.Kind == "Restock" and qty-m.Before or m.Before-qty
        if delta > 0 then
            local key = m.Kind == "Restock" and "Restocked" or "Scanned"
            Hub.Stats[key] = Hub.Stats[key] + delta
        end
    end
end

local function beginMini(kind, remote, target, before)
    if not remote or mini then return false end
    mini = {Kind=kind, Remote=remote, Target=target, Before=before, Started=now(), Seen={}, EmptyAt=nil}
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
        elseif m.Id and data.Id == m.Id then
            if action == "Cycle" and not m.Seen[data.Sequence] then
                local a, b = tonumber(data.HitStart), tonumber(data.HitEnd)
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
            elseif action == "End" or action == "Stop" then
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
    if not Hub.AutoRestock or not BoxFunc or mini or not cooldownReady("box-step") then return false end
    local char = getCharacter()
    if not char then return false end
    local held = char:FindFirstChild("RestockBox")
    if held and held ~= ownBox then return false end
    if not held then ownBox = nil end
    local targets = slots()
    if held then
        local name = held:GetAttribute("Content")
        for _, entry in ipairs(targets) do
            if entry.Name == name and cooldownReady(entry.Part) and approach(entry.Part) then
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
        setStatus("Holding remaining " .. tostring(name) .. " stock")
        return false
    end
    local demand = {}
    for _, entry in ipairs(targets) do demand[entry.Name] = true end
    for _, box in ipairs(stockBoxes()) do
        if demand[box.Name] and cooldownReady(box.Obj) and approach(box.Obj) then
            setCooldown(box.Obj, 4)
            setCooldown("box-step", 0.7)
            setStatus("Collecting " .. box.Name)
            local ok, result = pcall(function() return BoxFunc:InvokeServer("PickUp", box.Obj) end)
            if ok and result then
                ownBox = typeof(result) == "Instance" and result or char:FindFirstChild("RestockBox")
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
				if modern then return moveAndPrompt(prompt, "Disposing trash") end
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
			if modern then return moveAndPrompt(prompt, "Cleaning: " .. prompt.ObjectText) end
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
				if modern then return moveAndPrompt(prompt, "Finishing refuel") end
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
					Hub.FuelRequests[fuelType or "Gasoline87"] = true
					setStatus("Buying fuel for: " .. car.Name)
					return false
				end
				setCooldown(car, 15)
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
				if modern then return moveAndPrompt(prompt, "Washing: " .. side) end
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
				if modern then return moveAndPrompt(prompt, "Cleaning windshield") end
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

local function retireStep()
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

local function staminaStep()
    if not Hub.AutoStamina then
        clearRest(false)
        return false
    end
    local ratio = staminaRatio()
    if Hub.Resting then
        if seated() and not ownsRestSeat() then
            clearRest(false)
            setStatus("Sitting manually")
            return true
        end
        if ratio >= math.max(Hub.RestHigh, Hub.RestLow + 0.05) then
            clearRest(true)
            setStatus("Energy restored")
            return false
        end
        setStatus("Resting: " .. tostring(math.floor(ratio * 100)) .. "%")
        if seated() then return true end
        local humanoid = getHumanoid()
        local character = getCharacter()
        if humanoid and character and cooldownReady("seat") then
            setCooldown("seat", 2)
            local seat = bestSeat()
            if seat then
                pcall(function()
                    character:PivotTo(seat.CFrame * CFrame.new(0, 2.5, 0))
                end)
                task.wait(0.05)
                if not Hub.Enabled or Hub.Paused or character ~= getCharacter() then return true end
                if seated() then
                    if humanoid.SeatPart == seat or seat.Occupant == humanoid then
                        restSeat, restHum = seat, humanoid
                    else
                        clearRest(false)
                    end
                    return true
                end
                if not seat.Parent or seat.Disabled or seat.Occupant then return true end
                restSeat, restHum = seat, humanoid
                pcall(function() seat:Sit(humanoid) end)
                return true
            end
        end
        if not seated() and cooldownReady("bloxbull") then
            local vendors = root("Vendors")
            if vendors and (vendors:GetAttribute("Available") or 0) > 0 then
                for prompt in pairs(index.Prompts) do
                    if prompt.Name == "BuyBloxBull" and prompt.Enabled then
                        setCooldown("bloxbull", 30)
                        if moveAndPrompt(prompt, "Buying BloxBull for energy") then
                            Hub.Stats.EnergyBoosts = Hub.Stats.EnergyBoosts + 1
                            return true
                        end
                    end
                end
            end
        end
        return true
    end
    if ratio <= Hub.RestLow and not characterBusy() then
        Hub.Resting = true
        Hub.Stats.Rests = Hub.Stats.Rests + 1
        setStatus("Starting energy recovery")
        return true
    end
    return false
end

local WorkOrder = {
    {"Retire", "AutoRetire", retireStep},
    {"Cashier", "AutoCashier", cashierStep},
    {"Refuel", "AutoRefuel", refuelStep},
    {"Car wash", "AutoCarWash", carWashStep},
    {"Windshield", "AutoWindshield", windshieldStep},
    {"Scrap", "AutoScrap", scrapStep},
    {"Mechanic", "AutoMechanic", mechanicStep},
    {"Repair", "AutoRepair", machineRepairStep},
    {"Clean", "AutoClean", cleanStep},
    {"Restock", "AutoRestock", restockStep},
}

local function workStep()
    local char = getCharacter()
    if char and char:GetAttribute("CarryingTrash") and Hub.AutoClean and cleanStep() then return true end
    local checks = 0
    for _ = 1, #WorkOrder do
        Hub.TaskCursor = Hub.TaskCursor % #WorkOrder + 1
        local entry = WorkOrder[Hub.TaskCursor]
        if Hub[entry[2]] then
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
	if eventName == "Retired" then
		Hub.RetirePending = false
		Hub.RetireRetryAt = now() + 300
		Hub.Stats.Retirements = (Hub.Stats.Retirements or 0) + 1
		setStatus("Retired successfully")
	end
end)
table.insert(Hub.Connections, retirementConnection)

local Library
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
                finishMini(true)
                clearRest(false)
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
    slider(energy, "RestLow", "Rest below", 10, 90, 0, 100, "%")
    slider(energy, "RestHigh", "Resume above", 20, 100, 0, 100, "%")
    toggle(energy, "AutoRetire", "Auto retire", "Requests retirement when an eligible job reaches level 20.")
    local jobs = store:AddLeftGroupbox("Store jobs")
    toggle(jobs, "AutoRestock", "Restock shelves")
    toggle(jobs, "AutoClean", "Clean station")
    toggle(jobs, "AutoCashier", "Cashier")
    local stock = store:AddRightGroupbox("Stock and purchasing")
    toggle(stock, "AutoBuyFuel", "Buy fuel")
    toggle(stock, "AutoBuyProducts", "Buy products")
    toggle(stock, "AutoMechanicStock", "Buy mechanic parts")
    slider(stock, "FuelThreshold", "Fuel threshold", 0, 50, 0, 100, "%")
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
    local upgrades = budget:AddRightGroupbox("Station upgrades")
    toggle(upgrades, "AutoStationUpgrades", "Automatic upgrades")
    toggle(upgrades, "ExpansionPriority", "Prioritize expansion")
    slider(upgrades, "UpgradeSpendCap", "Maximum upgrade cost", 20, 2000, 0)
    slider(upgrades, "UpgradeCheckInterval", "Upgrade check delay", 2, 60, 0, 1, "s")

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
    setLabel("upgradePerm", "Upgrade permission: " .. boolAttr(LocalPlayer, "Permission_BuyStationUpgrades", "Allowed", "Denied"))
    setLabel("upgradeCash", string.format("Upgrade budget: $%.2f", math.min(availableFunds("Station"), math.max(0, tonumber(Hub.UpgradeSpendCap) or 0))))
    setLabel("upgradeState", "Upgrade setting: " .. (Hub.AutoStationUpgrades and "On" or "Off"))
    local tanks = fuelRoot()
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
    setLabel("status", "Status: " .. Hub.Status)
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
    resolvePendingStack()
    resolvePendingScrap()
    resolveRetirement()
    if modern and mini and mini.Kind == "Cashier" then
        local reg = mini.Target
        local items = reg and reg.Parent and reg:FindFirstChild("Items")
        local empty = not items or #items:GetChildren() == 0
        if empty then
            mini.EmptyAt = mini.EmptyAt or now()
        else
            mini.EmptyAt = nil
        end
        if not Hub.AutoCashier or (mini.EmptyAt and now()-mini.EmptyAt >= 1.2) or now()-mini.Started >= 15 then
            finishMini(true)
        end
    end
    if mini and ((not mini.Id and now()-mini.Started > 5) or now()-mini.Started > 100) then finishMini(true) end
    if modern and scanning() and (not mini or mini.Kind ~= "Cashier") then
        if not Hub.Paused or scanOwned then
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
        local acted = staminaStep()
        if Hub.Enabled and not Hub.Paused and not acted and not characterBusy() then
            Hub.Stage = "Work"
            acted = stationUpgradeStep() or purchaseStep() or workStep()
        elseif Hub.Enabled and not Hub.Paused then
            purchaseStep()
        end
        if not acted and now() - (Hub.StatusAt or 0) > 2 then setStatus("Idle") end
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
