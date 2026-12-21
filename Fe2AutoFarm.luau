local __exec = (function()
	local function asFunction(value)
		return type(value) == "function" and value or nil
	end

	return {
		getgenv = asFunction(getgenv),
		gethui = asFunction(gethui),
		cloneref = asFunction(cloneref),
		getsenv = asFunction(getsenv),
		getfenv = asFunction(getfenv),
		getconnections = asFunction(getconnections),
		hookfunction = asFunction(hookfunction),
		hookmetamethod = asFunction(hookmetamethod),
		newcclosure = asFunction(newcclosure),
		getgc = asFunction(getgc),
		getinstances = asFunction(getinstances),
		getnilinstances = asFunction(getnilinstances),
		getupvalue = asFunction(getupvalue),
		getupvalues = asFunction(getupvalues),
		setupvalue = asFunction(setupvalue),
		firetouchinterest = asFunction(firetouchinterest),
		readfile = asFunction(readfile),
		writefile = asFunction(writefile),
		isfile = asFunction(isfile),
		isfolder = asFunction(isfolder),
		makefolder = asFunction(makefolder),
		delfile = asFunction(delfile),
		listfiles = asFunction(listfiles),
		loader = asFunction(loadstring) or asFunction(load),
	}
end)()

local __traceback = if type(debug) == "table" and type(debug.traceback) == "function" then debug.traceback else function(err)
	return tostring(err)
end

local function __safeGlobalEnv()
	local env = nil
	if __exec.getgenv then
		local ok, result = pcall(__exec.getgenv)
		if ok and type(result) == "table" then
			env = result
		end
	end
	if type(env) == "table" then
		return env
	end
	if type(_G) == "table" then
		return _G
	end
	return {}
end

local __lt = (function()
	local g = __safeGlobalEnv()
	local sh = rawget(type(_G) == "table" and _G or {}, "shared")
	local host = type(sh) == "table" and sh or (type(g) == "table" and g or nil)

	local function fb()
		return {
			cs = function(n, cr)
				local ok, svc = pcall(game.GetService, game, n)
				if not ok or not svc then
					return nil
				end
				if type(cr) == "function" then
					local ok2, v = pcall(cr, svc)
					if ok2 and v then
						return v
					end
				end
				return svc
			end,
			cm = function(s, m, ...)
				local obj = s
				if type(s) == "string" then
					local ok, svc = pcall(game.GetService, game, s)
					if not ok then
						return nil
					end
					obj = svc
				end
				if typeof(obj) ~= "Instance" and type(obj) ~= "table" then
					return nil
				end
				local fn = obj[m]
				if type(fn) ~= "function" then
					return nil
				end
				local ok, res = pcall(fn, obj, ...)
				if ok then
					return res
				end
				return nil
			end,
		}
	end

	if host then
		local c = rawget(host, "__lt_service_resolver")
		if type(c) == "table" then
			return c
		end
	end

	local out
	local ok = pcall(function()
		local ld = __exec.loader
		if type(ld) ~= "function" then
			error("loader unavailable")
		end
		local src = game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau")
		local fn = ld(src, "@ServiceResolver.luau")
		if type(fn) ~= "function" then
			error("compile failed")
		end
		local t = fn()
		if type(t) ~= "table" then
			error("resolver load failed")
		end
		out = t
	end)

	if not ok or type(out) ~= "table" then
		out = fb()
	end

	if host then
		host.__lt_service_resolver = out
	end

	return out
end)()
local __NAUIProtector = (function()
	local globalEnv = __safeGlobalEnv();
	local sharedEnv = rawget(type(_G) == "table" and _G or {}, "shared");
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_ui_protector");
		if type(cached) == "table" then
			return cached;
		end;
	end;
	local loader = __exec.loader;
	if type(loader) ~= "function" then
		return nil;
	end;
	local okSource, source = pcall(function()
		return game:HttpGet("https://ltseverydayyou.gitlab.io/UIprotector.luau");
	end);
	if not okSource or type(source) ~= "string" or source == "" then
		return nil;
	end;
	local chunk = loader(source, "@UIprotector.luau");
	if type(chunk) ~= "function" then
		return nil;
	end;
	local okLoaded, loaded = pcall(chunk);
	if okLoaded and type(loaded) == "table" then
		if cacheHost then
			cacheHost.__lt_ui_protector = loaded;
		end;
		return loaded;
	end;
	return nil;
end)();
local g = __safeGlobalEnv()
local sh = rawget(type(_G) == "table" and _G or {}, "shared")
local host = type(sh) == "table" and sh or (type(g) == "table" and g or nil)

if host and type(host.__lt_af_ctx) == "table" then
	local old = host.__lt_af_ctx
	if type(old.stop) == "function" then
		pcall(old.stop)
	elseif type(old.applyFeMovement) == "function" then
		if type(old.opt) == "table" then
			old.opt.fePhysicsOn = false
		end
		pcall(old.applyFeMovement, true)
	elseif type(old.con) == "table" then
		for _, c in old.con do
			if c and type(c.Disconnect) == "function" then
				pcall(function()
					c:Disconnect()
				end)
			end
		end
	end
	old.live = false
	host.__lt_af_ctx = nil
end

local ctx = {
	live = true,
	con = {},
	threads = {},
	ui = {},
	opt = {},
	cache = {},
	flood = {},
	exec = __exec,
}

if host then
	host.__lt_af_ctx = ctx
end

local __NAOriginalGetHui = __exec.gethui;
ctx.gethui = function()
	if __NAUIProtector and type(__NAUIProtector.huiGrabber) == "function" then
		local ok, ui = pcall(__NAUIProtector.huiGrabber);
		if ok and typeof(ui) == "Instance" then
			return ui;
		end;
	end;
	if type(__NAOriginalGetHui) == "function" then
		local ok, ui = pcall(__NAOriginalGetHui);
		if ok then
			return ui;
		end;
	end;
	return nil;
end;
ctx.__NAProtectUI = function(gui, options)
	if __NAUIProtector and type(__NAUIProtector.protectUI) == "function" then
		local ok, protected = pcall(__NAUIProtector.protectUI, gui, options);
		if ok and protected then
			return protected;
		end;
	end;
	return nil;
end;

ctx.protectedScreen = function(name)
	local gui = nil
	if __NAUIProtector and type(__NAUIProtector.getScreenGui) == "function" then
		local ok, res = pcall(__NAUIProtector.getScreenGui, name)
		if ok and typeof(res) == "Instance" then
			gui = res
		end
	end
	if not gui then
		gui = Instance.new("ScreenGui")
		gui.Name = name
		local par = nil
		if __NAUIProtector and type(__NAUIProtector.parent) == "function" then
			local ok, res = pcall(__NAUIProtector.parent)
			if ok and typeof(res) == "Instance" then
				par = res
			end
		end
		if not par then
			local cg = type(ctx.gt) == "function" and ctx.gt("CoreGui") or nil
			local ps = type(ctx.gt) == "function" and ctx.gt("Players") or nil
			local lp = ps and ps.LocalPlayer or nil
			par = ctx.gethui() or cg or (lp and lp:FindFirstChildOfClass("PlayerGui"))
		end
		if not par then
			return nil
		end
		pcall(function()
			gui.Parent = par
		end)
	end
	pcall(function()
		gui.Name = name
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	end)
	ctx.__NAProtectUI(gui, {
		name = name,
		keepName = true,
		harden = true,
		deep = true,
		watch = true,
		rename = false,
	})
	return gui
end

ctx.pruneCons = function()
	for i = #ctx.con, 1, -1 do
		local c = ctx.con[i]
		if not c or c.Connected == false then
			table.remove(ctx.con, i)
		end
	end
end

ctx.bind = function(c)
	if c then
		ctx.con[#ctx.con + 1] = c
		if #ctx.con % 32 == 0 then
			ctx.pruneCons()
		end
	end
	return c
end

ctx.dropThread = function(th)
	for i = #ctx.threads, 1, -1 do
		if ctx.threads[i] == th then
			table.remove(ctx.threads, i)
			return
		end
	end
end

ctx.spawnLoop = function(fn, ...)
	local args = table.pack(...)
	local th
	th = task.spawn(function()
		local ok, err = xpcall(function()
			return fn(table.unpack(args, 1, args.n))
		end, __traceback)
		args = nil
		if not ok and (type(ctx.current) ~= "function" or ctx.current()) then
			warn(err)
		end
		ctx.dropThread(th)
	end)
	ctx.threads[#ctx.threads + 1] = th
	return th
end

ctx.cut = function(c)
	if c then
		pcall(function()
			c:Disconnect()
		end)
	end
end

ctx.clearCons = function(t)
	if type(t) ~= "table" then
		return
	end
	for i = #t, 1, -1 do
		ctx.cut(t[i])
		t[i] = nil
	end
end

ctx.gt = function(n)
	local ok, svc = pcall(function()
		return __lt.cs(n, __exec.cloneref)
	end)
	if ok and svc then
		return svc
	end
	local ok2, svc2 = pcall(game.GetService, game, n)
	if ok2 then
		if __exec.cloneref then
			local ok3, v = pcall(__exec.cloneref, svc2)
			if ok3 and v then
				return v
			end
		end
		return svc2
	end
	return nil
end

local Plr = ctx.gt("Players")
local Wsp = ctx.gt("Workspace")
local Rsp = ctx.gt("ReplicatedStorage")
local Run = ctx.gt("RunService")
local Uis = ctx.gt("UserInputService")
local Sgui = ctx.gt("StarterGui")
local Guis = ctx.gt("GuiService")
local Cgui = ctx.gt("CoreGui")
local LP = Plr and Plr.LocalPlayer or nil

ctx.isPremiumPlayer = function(player)
	if not player then
		return false
	end
	local okMembership, membershipType = pcall(function()
		return player.MembershipType
	end)
	if okMembership then
		return membershipType == Enum.MembershipType.Premium
	end

	local okSubscription, hasSubscription = pcall(function()
		return player.HasRobloxSubscription
	end)
	return okSubscription and hasSubscription == true
end

ctx.isLocalPremium = function()
	return ctx.isPremiumPlayer(LP)
end

ctx.compatibility = {
	advancedEnvironment = __exec.getsenv ~= nil,
	functionEnvironment = __exec.getfenv ~= nil,
	signalIntrospection = __exec.getconnections ~= nil,
	functionHooking = __exec.hookfunction ~= nil,
	metamethodHooking = __exec.hookmetamethod ~= nil,
	touchSimulation = __exec.firetouchinterest ~= nil,
	filesystem = __exec.readfile ~= nil and __exec.writefile ~= nil,
}
ctx.compatibility.degraded = not (ctx.compatibility.advancedEnvironment and ctx.compatibility.signalIntrospection)

ctx.hs = ctx.gt("HttpService")
ctx.cfgPath = "ltseverydayyou-fe2/gay.json"
ctx.cfgDir = "ltseverydayyou-fe2"
ctx.gameProfiles = {
	[323675642] = "FE2",
	[761462079] = "FEM",
	[4229990801] = "FE2CM",
}
ctx.placeProfiles = {
	[12339127827] = "FE2_Retro",
	[11951199229] = "FE2CM",
	[12074120006] = "FE2CM",
	[14708572114] = "FE2CM",
}
ctx.fe2cmPlaces = {
	[11951199229] = true,
	[12074120006] = true,
	[14708572114] = true,
}
ctx.profileName = function()
	ctx.tmpPlaceId = ctx.placeId()
	if ctx.placeProfiles[ctx.tmpPlaceId] then
		return ctx.placeProfiles[ctx.tmpPlaceId]
	end
	ctx.tmpGameId = ctx.gameId()
	return ctx.gameProfiles[ctx.tmpGameId] or ("Game_" .. tostring(ctx.tmpGameId or "Unknown"))
end

ctx.placeId = function()
	if ctx.cache.placeId ~= nil then
		return ctx.cache.placeId
	end
	ctx.tmpPlaceId = nil
	pcall(function()
		ctx.tmpPlaceId = game.PlaceId
	end)
	ctx.cache.placeId = ctx.tmpPlaceId
	return ctx.tmpPlaceId
end

ctx.gameId = function()
	if ctx.cache.gameId ~= nil then
		return ctx.cache.gameId
	end
	ctx.tmpGameId = nil
	pcall(function()
		ctx.tmpGameId = game.GameId
	end)
	ctx.cache.gameId = ctx.tmpGameId
	return ctx.tmpGameId
end

ctx.hasFE2CMRuntime = function()
	local remote = Rsp and Rsp:FindFirstChild("Remote")
	local testFolder = remote and remote:FindFirstChild("TEST")
	if testFolder then
		local hasMapTesting = testFolder:FindFirstChild("ReqTestMap")
			or testFolder:FindFirstChild("tSPOgWeVyzmFZtkPoORSawvTCEerdTpd")
			or testFolder:FindFirstChild("wzLbxpDgodnfZRXLvbtMfaQsCyjSzVXs")
		if hasMapTesting then
			return true
		end
	end

	local playerGui = LP and LP:FindFirstChildOfClass("PlayerGui")
	local menuGui = playerGui and playerGui:FindFirstChild("MenuGui")
	return menuGui and menuGui:FindFirstChild("MapTest") ~= nil or false
end

ctx.isFE2CMGame = function()
	if ctx.gameId() == 323675642 then
		return false
	end

	return ctx.gameId() == 4229990801
		or ctx.fe2cmPlaces[ctx.placeId()] == true
		or ctx.hasFE2CMRuntime()
end

ctx.isFE2Game = function()
	return ctx.gameId() == 323675642
		or ctx.placeId() == 12339127827
		or ctx.isFE2CMGame()
end

ctx.isRetroGame = function()
	return ctx.placeId() == 12339127827
end

ctx.isFEMGame = function()
	return ctx.gameId() == 761462079
end

ctx.helperTitle = function()
	if ctx.isFEMGame() then
		return "FEM Helper"
	end
	if ctx.isFE2CMGame() then
		return "FE2CM Helper"
	end
	if ctx.isRetroGame() then
		return "FE2 Retro Helper"
	end
	if ctx.isFE2Game() then
		return "FE2 Helper"
	end
	return "FE2 Helper"
end

ctx.helperIconName = function()
	return (ctx.helperTitle():gsub("%s+", "_")) .. "_Dropdown"
end

ctx.support = function(k)
	local retro, fem = ctx.isRetroGame(), ctx.isFEMGame()
	local modern = not retro and not fem and ctx.isFE2Game()
	if k=="start" then return not retro end
	if k=="infJump" or k=="clickTp" then return true end
	if not (modern or retro or fem) then return false end
	if k=="aura" or k=="shop" or k=="infAir" or k=="next" then return true end
	if k=="femVote" then return fem end
	if k=="survive" then return modern end
	if k=="paid" then return not retro end
	if k=="zip" then return modern or fem end
	if not modern then return false end
	local rem=Rsp and Rsp:FindFirstChild("Remote")
	local pg=LP and LP:FindFirstChildOfClass("PlayerGui")
	local ps=LP and LP:FindFirstChild("PlayerScripts")
	local char=LP and LP.Character
	local sc=game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
	local function has(n)
		return (char and char:FindFirstChild(n)) or (sc and sc:FindFirstChild(n))
	end
	if k=="challenges" then return (rem and rem:FindFirstChild("Challenges")~=nil) or (pg and pg:FindFirstChild("DailyChallengeGui")~=nil) or false end
	if k=="rescue" then return has("CL_RescueVisual")~=nil or (rem and rem:FindFirstChild("RescueTrigger")~=nil) or false end
	if k=="bonus" then return ctx.support("rescue") or (rem and rem:FindFirstChild("LostPageCollected")~=nil) or false end
	if k=="flood" then return ps and ps:FindFirstChild("CL_WaterColors",true)~=nil or false end
	if k=="clip" then return has("CL_AntiSideClip")~=nil end
	if k=="fpfx" then return has("CL_FirstPerson_ParticleManager")~=nil end
	return k=="dev"
end
local MP = Wsp and (Wsp:FindFirstChild("Multiplayer") or Wsp:WaitForChild("Multiplayer", 10)) or nil

local TPD = 0.05
local BTD = 0.05
local SCI = 0.08
local VDY = -50
local EXP = Vector3.new(50, -1, 50)
local JMP = Vector3.new(0, 100, 0)
local PSZ = Vector3.new(24, 2, 24)
local ESY = 5
local LFG = Vector3.new(0, 0, 100)
local RRP = 5
local RRG = 0.3
local EXM = 50
local FGM = 2
local LHW = 8
local PCD = 0.1 -- Button press cooldown per button/locator hit
local RFD = { 0, 0.25, 0.75, 1.5, 3, 5 }
local FDM = 160
local VLM = 20
local RCH = 12
local LDB = 6
local LDI = 0.1
local BSI = 0.1 -- Direct button spam loop wait floor
local ASI = 0.1 -- Button aura spam loop interval
local PLI = 2 -- Loaded remote interval
local PSI = 0.05 -- Survived remote interval while a round is active
local PMW = 0.2 -- Passive remote loop wait / tick speed
local FMI = 0.2
local RSI = 3
local SRI = 1.5
local DRI = 6
local RBI = 3
local SFT = 20
local SFI = 0.35
local CHI = 1.5

local on = false
local cur = nil
local tok = 0
local aVc
local nCc
local nCd1
local nCd2
local chC
local gui
local btn
local panel
local plt
local cTab = {}
local locBtns = {}
local pressTimes = setmetatable({}, { __mode = "k" })
local fusePressed = setmetatable({}, { __mode = "k" })
local pressWin = 0
local pressCnt = 0
local pressMax = 6
local pressGap = 0.25
local pressBudget = 2
local bonusSeen = setmetatable({}, { __mode = "k" })
local bMap = nil
local bCache = nil
local bCons = {}
local bDirty = true
local bScanAt = 0
local locSeq = 0
local roundCur = nil
local roundTotal = nil
local roundLeft = nil
local roundState = nil
local safeCf = nil
local safeAt = 0
local voidAt = 0
local farmTok = 0
local pdata = nil
local lastData = 0
local lastStat = 0
local lastRb = 0
local lastBurst = 0
local survivedAt = 0
local survivedSeen = false
local statsSig = nil
local lastFreshData = 0
local pendingSaveSig = nil
local saveFlushTok = 0
local auraOn = false
local auraUseDistance = true
local auraDist = 7
local auraTok = 0
local auraList = {}
local auraMap = nil
local auraAt = 0
local autoCollectBonuses = true
local autoChallenges = false
ctx.opt.floodOn = true
ctx.opt.floodEnabled = true
ctx.opt.floodRandom = false
ctx.cache.floodTok = 0
ctx.cache.floodHooks = setmetatable({}, { __mode = "k" })
ctx.cache.uiTok = 0
ctx.cache.uiHooks = setmetatable({}, { __mode = "k" })
ctx.opt.passOn = true
ctx.opt.paidOn = true
ctx.opt.clipOn = false
ctx.opt.fePhysicsOn = false
ctx.opt.fpPartOn = false
ctx.opt.rescueOn = false
ctx.opt.devOn = false
ctx.opt.wallLvl = 0
ctx.opt.zipFastOn = false
ctx.opt.zipSpeed = 90
ctx.opt.zipStopOn = false
ctx.opt.zipAutoOn = true
ctx.opt.zipActive = false
ctx.opt.infAirOn = false
ctx.opt.infJumpOn = false
ctx.opt.clickTpOn = false
ctx.opt.femVoteOn = false
ctx.opt.surviveLoopOn = false
ctx.opt.claimBusy = false
ctx.opt.shopBusy = false
ctx.cache.zipOld = setmetatable({}, { __mode = "k" })
ctx.cache.zipWatches = setmetatable({}, { __mode = "k" })
ctx.cache.remoteByName = {}
ctx.cache.auraPromptCons = {}
ctx.cache.zipPromptCons = {}
ctx.cache.godAt = 0
ctx.cache.zipAt = 0
ctx.cache.zipConn = nil
ctx.cache.zipChar = nil
ctx.cache.zipStateSource = nil
ctx.cache.zipEventKnown = false
ctx.cache.zipWasActive = false
ctx.cache.zipMoverBaseline = setmetatable({}, { __mode = "k" })
ctx.cache.zipDismountToken = 0
ctx.cache.jumpHeld = false
ctx.cache.jumpHeldUntil = 0
ctx.cache.jumpButton = nil
ctx.cache.jumpButtonCons = {}
ctx.cache.airHum = nil
ctx.cache.airHealthConn = nil
ctx.cache.airDiedConn = nil
ctx.cache.airHooked = false
ctx.cache.airAlertEnv = nil
ctx.cache.airAlertOld = nil
ctx.cache.airFastAt = 0
ctx.cache.airLocalAt = 0
ctx.cache.airRemoteAt = 0
ctx.cache.airProtectAt = 0
ctx.cache.airFnEnv = nil
ctx.cache.airTakeFn = nil
ctx.cache.airSwitchFn = nil
ctx.cache.airRegenRemote = nil
ctx.cache.curMap = nil
ctx.cache.curMapAt = 0
ctx.cache.mapRef = nil
ctx.cache.mapSettings = nil
ctx.cache.mapExit = nil
ctx.cache.mapExitAt = 0
ctx.cache.femStarted = false
ctx.cache.femVoteAt = 0
ctx.cache.femLastVoteId = nil
ctx.cache.femBtnStarted = false
ctx.cache.femButtonPart = nil
ctx.cache.femZipStarted = false
ctx.cache.femZipStopStarted = false
ctx.cache.femRopeData = nil
ctx.cache.femRopeOld = setmetatable({}, { __mode = "k" })
ctx.cache.jumpAt = 0
ctx.cache.wallAt = 0
ctx.cache.slideAt = 0
ctx.flood.floodColors = {
	water = Color3.fromHSV(0.6, 0.99, 0.99),
	acid = Color3.fromHSV(0.33, 0.99, 0.99),
	lava = Color3.fromHSV(0.01, 0.99, 0.99),
}

ctx.cfgKeys = {
	"auraOn",
	"auraUseDistance",
	"auraDist",
	"autoCollectBonuses",
	"autoChallenges",
	"floodOn",
	"floodEnabled",
	"floodRandom",
	"paidOn",
	"clipOn",
	"fpPartOn",
	"rescueOn",
	"devOn",
	"zipFastOn",
	"zipSpeed",
	"zipStopOn",
	"zipAutoOn",
	"infAirOn",
	"infJumpOn",
	"clickTpOn",
	"femVoteOn",
	"surviveLoopOn",
}

ctx.getSetting = function(k)
	if k == "auraOn" then
		return auraOn
	elseif k == "auraUseDistance" then
		return auraUseDistance
	elseif k == "auraDist" then
		return auraDist
	elseif k == "autoCollectBonuses" then
		return autoCollectBonuses
	elseif k == "autoChallenges" then
		return autoChallenges
	elseif ctx.opt[k] ~= nil then
		return ctx.opt[k]
	end
	return nil
end

ctx.setSetting = function(k, v)
	if k == "auraOn" then
		auraOn = v == true
	elseif k == "auraUseDistance" then
		auraUseDistance = v ~= false
	elseif k == "auraDist" then
		if type(v) == "number" then
			auraDist = math.clamp(v, 0, 1000)
		end
	elseif k == "autoCollectBonuses" then
		autoCollectBonuses = v == true
	elseif k == "autoChallenges" then
		autoChallenges = v == true
	elseif ctx.opt[k] ~= nil then
		if type(ctx.opt[k]) == "number" then
			ctx.opt[k] = tonumber(v) or ctx.opt[k]
		else
			ctx.opt[k] = v == true
		end
	end
end

ctx.fs = ctx.fs or {}
ctx.fs.dir = ctx.cfgDir
ctx.fs.path = ctx.cfgPath
ctx.fs.ready = function()
	ctx.fs.hasRead = __exec.readfile ~= nil
	ctx.fs.hasWrite = __exec.writefile ~= nil
	ctx.fs.hasIsFile = __exec.isfile ~= nil
	ctx.fs.hasIsFolder = __exec.isfolder ~= nil
	ctx.fs.hasMakeFolder = __exec.makefolder ~= nil
	ctx.fs.hasDeleteFile = __exec.delfile ~= nil
	ctx.fs.hasListFiles = __exec.listfiles ~= nil
	ctx.fs.hasAppendFile = type(appendfile) == "function"
	ctx.fs.hasLoadFile = type(loadfile) == "function"
	return ctx.fs.hasRead and ctx.fs.hasWrite and ctx.fs.hasIsFile
end

ctx.fs.jsonEncode = function(t)
	if not ctx.hs then
		return nil
	end
	ctx.fs.ok, ctx.fs.res = pcall(function()
		return ctx.hs:JSONEncode(t)
	end)
	if ctx.fs.ok and type(ctx.fs.res) == "string" then
		return ctx.fs.res
	end
	return nil
end

ctx.fs.jsonDecode = function(s)
	if not ctx.hs then
		return nil
	end
	ctx.fs.ok, ctx.fs.res = pcall(function()
		return ctx.hs:JSONDecode(s)
	end)
	if ctx.fs.ok and type(ctx.fs.res) == "table" then
		return ctx.fs.res
	end
	return nil
end

ctx.fs.ensure = function()
	if not ctx.fs.ready() then
		return false
	end
	if ctx.fs.hasIsFolder and ctx.fs.hasMakeFolder then
		pcall(function()
			if not __exec.isfolder(ctx.fs.dir) then
				__exec.makefolder(ctx.fs.dir)
			end
		end)
	end
	return true
end

ctx.fs.write = function(path, txt)
	if not ctx.fs.ensure() or type(txt) ~= "string" then
		return false
	end
	ctx.fs.ok = pcall(__exec.writefile, path, txt)
	return ctx.fs.ok == true
end

ctx.fs.read = function(path)
	if not ctx.fs.ready() then
		return nil
	end
	ctx.fs.ok, ctx.fs.res = pcall(function()
		if not __exec.isfile(path) then
			return nil
		end
		return __exec.readfile(path)
	end)
	if ctx.fs.ok and type(ctx.fs.res) == "string" then
		return ctx.fs.res
	end
	return nil
end

ctx.readCfgRoot = function()
	ctx.tmpTxt = ctx.fs.read(ctx.cfgPath)
	if type(ctx.tmpTxt) ~= "string" or ctx.tmpTxt == "" then
		return {}
	end
	ctx.tmpData = ctx.fs.jsonDecode(ctx.tmpTxt)
	if type(ctx.tmpData) == "table" then
		return ctx.tmpData
	end
	return {}
end

ctx.profileCfg = function(root)
	ctx.tmpProfile = ctx.profileName()
	if type(root) ~= "table" then
		return {}
	end
	if type(root[ctx.tmpProfile]) == "table" then
		return root[ctx.tmpProfile]
	end
	for _, k in ctx.cfgKeys do
		if root[k] ~= nil then
			return root
		end
	end
	return {}
end

ctx.saveNow = function()
	ctx.tmpRootCfg = ctx.readCfgRoot()
	ctx.tmpProfile = ctx.profileName()
	ctx.tmpCfg = {}
	for _, k in ctx.cfgKeys do
		ctx.tmpCfg[k] = ctx.getSetting(k)
	end
	ctx.tmpRootCfg[ctx.tmpProfile] = ctx.tmpCfg
	ctx.tmpTxt = ctx.fs.jsonEncode(ctx.tmpRootCfg)
	if type(ctx.tmpTxt) ~= "string" then
		return false
	end
	return ctx.fs.write(ctx.cfgPath, ctx.tmpTxt)
end

ctx.saveSoon = function()
	ctx.cache.saveTok = (ctx.cache.saveTok or 0) + 1
	task.delay(0.2, function(tk)
		if ctx.alive() and ctx.cache.saveTok == tk then
			ctx.saveNow()
		end
	end, ctx.cache.saveTok)
end

ctx.loadSettings = function()
	ctx.tmpRootCfg = ctx.readCfgRoot()
	ctx.tmpData = ctx.profileCfg(ctx.tmpRootCfg)
	if type(ctx.tmpData) ~= "table" then
		return false
	end
	for _, k in ctx.cfgKeys do
		if ctx.tmpData[k] ~= nil then
			ctx.setSetting(k, ctx.tmpData[k])
		end
	end
	return true
end

ctx.loadSettings()
if not ctx.support("bonus") then autoCollectBonuses=false end
if not ctx.support("challenges") then autoChallenges=false end
for k,keys in {flood={"floodOn"},paid={"paidOn"},clip={"clipOn"},fpfx={"fpPartOn"},rescue={"rescueOn"},dev={"devOn"},zip={"zipFastOn","zipAutoOn","zipStopOn"},femVote={"femVoteOn"},survive={"surviveLoopOn"}} do
	if not ctx.support(k) then for _,key in keys do ctx.opt[key]=false end end
end
ctx.opt.fePhysicsOn = false
local optionsOpen = false
local chSeen = setmetatable({}, { __mode = "k" })
local chWallSeen = setmetatable({}, { __mode = "k" })
local chZipSeen = setmetatable({}, { __mode = "k" })
local chSlideSeen = setmetatable({}, { __mode = "k" })
local chMap = nil
local chAt = 0
local chCache = {}
local zipBusy = false
local chSlideAt = 0
local chWallAt = 0
local chZipAt = 0
local chAirAt = 0
local chDumpAt = 0
local chRegAt = 0
local chLavaAt = 0
local chCons = {}
local chTok = 0
local chIndex = { air = {}, wall = {}, zip = {}, slide = {} }

ctx.current = function()
	return ctx.live and (not host or host.__lt_af_ctx == ctx)
end

ctx.alive = function()
	return ctx.current() and LP and LP.Parent and Run ~= nil
end

ctx.killPlat = function()
	if plt and plt.Parent then
		pcall(function()
			plt:Destroy()
		end)
	end
	plt = nil
end

ctx.clearLocators = function()
	locBtns = {}
	locSeq += 1
	pressTimes = setmetatable({}, { __mode = "k" })
end

ctx.releaseRoot = function(root)
	if type(ctx.rh) ~= "function" and not root then
		return
	end
	local r, h = root, nil
	if not r then
		r, h = ctx.rh(false)
	elseif type(ctx.rh) == "function" then
		local _, hum = ctx.rh(false)
		h = hum
	end
	if r then
		pcall(function()
			r.Anchored = false
			if r.AssemblyLinearVelocity.Magnitude < 0.05 then
				r.AssemblyLinearVelocity = Vector3.new(0, 1, 0)
			end
		end)
	end
	if h then
		pcall(function()
			h.PlatformStand = false
			h:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end
end

ctx.clearBonuses = function()
	for i = 1, #bCons do
		ctx.cut(bCons[i])
		bCons[i] = nil
	end
	bMap = nil
	bCache = nil
	ctx.cache.bonusContact=nil
	bDirty = true
	bScanAt = 0
end

ctx.stop = function()
	if type(ctx.setFePhysicsFallback) == "function" then
		ctx.setFePhysicsFallback(false)
	end
	if not ctx.live then
		return
	end
	ctx.opt.fePhysicsOn = false
	if type(ctx.applyFeMovement) == "function" then
		pcall(ctx.applyFeMovement, true)
	end
	if type(ctx.restoreFeOptionManagers) == "function" then
		pcall(ctx.restoreFeOptionManagers)
	end
	if type(ctx.setZipAttrs) == "function" then
		pcall(ctx.setZipAttrs, false)
	end
	ctx.live = false
	on = false
	tok += 1
	cur = nil
	ctx.cut(aVc)
	ctx.cut(nCc)
	ctx.cut(nCd1)
	ctx.cut(nCd2)
	ctx.cut(chC)
	ctx.cut(ctx.cache.zipConn)
	ctx.cut(ctx.cache.infAirHb)
	ctx.cut(ctx.cache.airHealthConn)
	ctx.cut(ctx.cache.airDiedConn)
	ctx.clearCons(ctx.cache.jumpButtonCons)
	for _, th in ctx.threads do
		if type(task.cancel) == "function" then
			pcall(task.cancel, th)
		end
	end
	ctx.threads = {}
	aVc = nil
	nCc = nil
	nCd1 = nil
	nCd2 = nil
	chC = nil
	ctx.cache.zipConn = nil
	ctx.cache.infAirHb = nil
	ctx.cache.airHealthConn = nil
	ctx.cache.airDiedConn = nil
	ctx.cache.airHealthHum = nil
	ctx.cache.jumpHeld = false
	ctx.cache.jumpHeldUntil = 0
	ctx.cache.jumpButton = nil
	for _, c in ctx.con do
		ctx.cut(c)
	end
	ctx.con = {}
	if type(ctx.restoreNc) == "function" then
		ctx.restoreNc()
	end
	cTab = {}
	pressTimes = setmetatable({}, { __mode = "k" })
	bonusSeen = setmetatable({}, { __mode = "k" })
	if ctx.clearBonuses then
		ctx.clearBonuses()
	end
	if ctx.unprotectAirHealth then
		ctx.unprotectAirHealth()
	end
	ctx.clearLocators()
	auraList = {}
	auraMap = nil
	auraAt = 0
	pressWin = 0
	pressCnt = 0
	roundCur = nil
	roundTotal = nil
	roundLeft = nil
	roundState = nil
	safeCf = nil
	safeAt = 0
	voidAt = 0
	farmTok += 1
	auraTok += 1
	saveFlushTok += 1
	pendingSaveSig = nil
	ctx.killPlat()
	ctx.releaseRoot()
	if type(ctx.closeAuraPrompt) == "function" then
		ctx.closeAuraPrompt()
	elseif ctx.ui.auraPrompt then
		pcall(function()
			ctx.ui.auraPrompt:Destroy()
		end)
		ctx.ui.auraPrompt = nil
	end
	if type(ctx.closeZipPrompt) == "function" then
		ctx.closeZipPrompt()
	elseif ctx.ui.zipPrompt then
		pcall(function()
			ctx.ui.zipPrompt:Destroy()
		end)
		ctx.ui.zipPrompt = nil
	end
	if gui and gui.Parent then
		pcall(function()
			gui:Destroy()
		end)
	end
	if ctx.ui.rootIcon then
		pcall(function()
			ctx.ui.rootIcon:destroy()
		end)
	end
	if type(ctx.ui.menu) == "table" then
		for _, ic in ctx.ui.menu do
			if ic and type(ic.destroy) == "function" then
				pcall(function()
					ic:destroy()
				end)
			end
		end
	end
	gui = nil
	btn = nil
	panel = nil
	ctx.ui.optBtn = nil
	ctx.ui.optionsFrame = nil
	ctx.ui.auraBtn = nil
	ctx.ui.distModeBtn = nil
	ctx.ui.distBtn = nil
	ctx.ui.distLabel = nil
	ctx.ui.distRow = nil
	ctx.ui.bonusBtn = nil
	ctx.ui.chBtn = nil
	ctx.ui.floodBtn = nil
	ctx.ui.passBtn = nil
	ctx.ui.paidBtn = nil
	ctx.ui.buyCoinBtn = nil
	ctx.ui.buyGemBtn = nil
	ctx.ui.clipBtn = nil
	ctx.ui.rescueBtn = nil
	ctx.ui.devBtn = nil
	ctx.ui.zipBtn = nil
	ctx.ui.zipStopBtn = nil
	ctx.ui.zipAutoBtn = nil
	ctx.ui.infAirBtn = nil
	ctx.ui.infJumpBtn = nil
	ctx.ui.clickTpBtn = nil
	ctx.ui.femVoteBtn = nil
	ctx.ui.surviveBtn = nil
	ctx.ui.nextBtn = nil
	ctx.ui.rootIcon = nil
	ctx.ui.menu = {}
	ctx.cache.floodTok += 1
	ctx.cache.uiTok += 1
	ctx.cache.floodHooks = setmetatable({}, { __mode = "k" })
	ctx.cache.uiHooks = setmetatable({}, { __mode = "k" })
	chSeen = setmetatable({}, { __mode = "k" })
	chWallSeen = setmetatable({}, { __mode = "k" })
	chZipSeen = setmetatable({}, { __mode = "k" })
	chSlideSeen = setmetatable({}, { __mode = "k" })
	chMap = nil
	chAt = 0
	chCache = {}
	chSlideAt = 0
	chWallAt = 0
	chZipAt = 0
	chDumpAt = 0
	chRegAt = 0
	chLavaAt = 0
	chTok += 1
	for _, c in chCons do
		ctx.cut(c)
	end
	chCons = {}
	chIndex = { air = {}, wall = {}, zip = {}, slide = {} }
	ctx.cache.remoteByName = {}
	ctx.cache.zipOld = setmetatable({}, { __mode = "k" })
	ctx.cache.zipWatches = setmetatable({}, { __mode = "k" })
	ctx.cache.femRopeOld = setmetatable({}, { __mode = "k" })
	ctx.cache.femRopeData = nil
	ctx.cache.shopItems = nil
	ctx.cache.airEnv = nil
	ctx.cache.airFastAt = 0
	ctx.cache.airLocalAt = 0
	ctx.cache.airRemoteAt = 0
	ctx.cache.airProtectAt = 0
	ctx.cache.airFnEnv = nil
	ctx.cache.airTakeFn = nil
	ctx.cache.airSwitchFn = nil
	ctx.cache.airRegenRemote = nil
	ctx.cache.feApplyTok = (ctx.cache.feApplyTok or 0) + 1
	ctx.cache.feApplying = false
	ctx.cache.fePendingApply = false
	ctx.cache.fePendingRestore = false
	ctx.cache.fePatchState = nil
	ctx.cache.feAppliedChar = nil
	ctx.cache.buttonSpamKey = nil
	ctx.cache.curMap = nil
	ctx.cache.curMapAt = 0
	ctx.cache.mapRef = nil
	ctx.cache.mapSettings = nil
	ctx.cache.mapExit = nil
	ctx.cache.mapExitAt = 0
	if host and host.__lt_af_ctx == ctx then
		host.__lt_af_ctx = nil
	end
end

ctx.descOf = function(obj)
	if not obj then
		return {}
	end
	local ok, res = pcall(function()
		return obj:QueryDescendants("Instance")
	end)
	if ok and type(res) == "table" then
		return res
	end
	return {}
end

ctx.ffc = function(obj, n, rec)
	if not obj then
		return nil
	end
	local ok, res = pcall(obj.FindFirstChild, obj, n, rec)
	if ok then
		return res
	end
	return nil
end

ctx.liveChildOf = function(obj, parent)
	if not (obj and obj.Parent) then
		return false
	end
	if not parent then
		return true
	end
	local ok, res = pcall(function()
		return obj:IsDescendantOf(parent)
	end)
	return ok and res == true
end

ctx.clearMapRuntime = function(nextMap)
	ctx.clearLocators()
	auraList = {}
	auraMap = nil
	auraAt = 0
	pressTimes = setmetatable({}, { __mode = "k" })
	fusePressed = setmetatable({}, { __mode = "k" })
	pressWin = 0
	pressCnt = 0
	ctx.cache.buttonSpamKey = nil
	bonusSeen = setmetatable({}, { __mode = "k" })
	if bMap and bMap ~= nextMap then
		ctx.clearBonuses()
	end
	if chMap and chMap ~= nextMap then
		for _, c in chCons do
			ctx.cut(c)
		end
		chCons = {}
		chMap = nil
		chAt = 0
		chCache = {}
		chIndex = { air = {}, wall = {}, zip = {}, slide = {} }
	end
end

ctx.resetMapCache = function(map)
	if map ~= nil and ctx.cache.mapRef == map then
		return
	end
	ctx.clearMapRuntime(map)
	ctx.cache.mapRef = map
	ctx.cache.mapSettings = nil
	ctx.cache.mapExit = nil
	ctx.cache.mapExitAt = 0
end

ctx.mapSettings = function(map)
	if not (map and map.Parent) then
		ctx.resetMapCache(nil)
		return nil
	end
	ctx.resetMapCache(map)
	if ctx.liveChildOf(ctx.cache.mapSettings, map) then
		return ctx.cache.mapSettings
	end
	ctx.cache.mapSettings = ctx.ffc(map, "Settings", false)
	return ctx.cache.mapSettings
end

ctx.mapExit = function(map)
	if not (map and map.Parent) then
		ctx.resetMapCache(nil)
		return nil
	end
	ctx.resetMapCache(map)
	if ctx.liveChildOf(ctx.cache.mapExit, map) then
		return ctx.cache.mapExit
	end
	local now = os.clock()
	if now < (ctx.cache.mapExitAt or 0) then
		return nil
	end
	ctx.cache.mapExit = ctx.ffc(map, "ExitRegion", true)
	ctx.cache.mapExitAt = now + (ctx.cache.mapExit and 2 or 0.25)
	return ctx.cache.mapExit
end

ctx.uiPar = function()
	if type(ctx.gethui) == "function" then
		local ok, ui = pcall(ctx.gethui)
		if ok and typeof(ui) == "Instance" then
			return ui
		end
	end
	return Cgui or (LP and LP:FindFirstChildOfClass("PlayerGui")) or nil
end

local Cls = LP and LP:FindFirstChild("PlayerScripts") or nil
local Clm = Cls and Cls:FindFirstChild("CL_MAIN_GameScript") or nil
local cenv = nil

if Clm and __exec.getsenv then
	local ok, env = pcall(__exec.getsenv, Clm)
	if ok and type(env) == "table" then
		cenv = env
	end
end

local alert = cenv and cenv.newAlert or nil

ctx.note = function(msg)
	msg = tostring(msg)

	if type(alert) == "function" then
		local ok = pcall(alert, msg, nil, nil, "rainbow")
		if ok then
			return
		end
		alert = nil
	end

	if Sgui then
		for _ = 1, 3 do
			local ok = pcall(function()
				Sgui:SetCore("SendNotification", {
					Title = "AutoFarm",
					Text = msg,
					Duration = 3,
				})
			end)
			if ok then
				return
			end
			task.wait(0.15)
		end
	end

	if Guis and type(Guis.SetCore) == "function" then
		pcall(function()
			Guis:SetCore("SendNotification", {
				Title = "AutoFarm",
				Text = msg,
				Duration = 3,
			})
		end)
	end
end

local Lift = nil
local PressRemotes = {}
local LocatorRemotes = {}
local RoundStatsRemotes = {}
local LoadedMapRemotes = {}
local SurvivedRemotes = {}
local PlayerDataRemotes = {}
local ItemDataRemotes = {}
local GameStateRemotes = {}
local ChallengeRemotes = {
	GetAirBubble = {},
	SwimInLava = {},
	RegeneratedAir = {},
	SlideCheck = {},
	Walljumped = {},
	RideZipline = {},
}
local ZiplineRemotes = {
	RideZipline = {},
	Zipline = {},
}
local WalljumpRemotes = {
	Walljump = {},
}
local RebirthRemote = nil
local PasskeyRemote = nil
local ItemDataFunction = nil
local ConfirmItemRemote = nil
local PassReqSeasonData = nil
local PassReqSeasonList = nil
local passKey = nil
local FE2CalcLevelXP = nil
do
	local mods = Rsp and Rsp:FindFirstChild("Modules")
	local shared = mods and mods:FindFirstChild("Shared")
	local lib = shared and shared:FindFirstChild("FE2Library")
	if lib and type(require) == "function" then
		local ok, loaded = pcall(require, lib)
		if ok and type(loaded) == "table" and type(loaded.calcLevelXP) == "function" then
			FE2CalcLevelXP = loaded.calcLevelXP
		end
	end
	local lib2 = mods and mods:FindFirstChild("Library")
	if not FE2CalcLevelXP and lib2 and type(require) == "function" then
		local ok, loaded = pcall(require, lib2)
		if ok and type(loaded) == "table" and type(loaded.GetLevelExperience) == "function" then
			FE2CalcLevelXP = function(lv)
				return loaded.GetLevelExperience(lv)
			end
		end
	end
end

do
	local remFolders = {}
	local seenFolders = {}

	local function addFolder(folder)
		if folder and not seenFolders[folder] then
			seenFolders[folder] = true
			remFolders[#remFolders + 1] = folder
		end
	end

	addFolder(Rsp and Rsp:FindFirstChild("Remote"))
	addFolder(Rsp and Rsp:FindFirstChild("Events"))
	local rmt = Rsp and Rsp:FindFirstChild("Remote")
	local chFolder = rmt and rmt:FindFirstChild("Challenges")
	local gpFolder = rmt and rmt:FindFirstChild("Gameplay")
	addFolder(chFolder)
	addFolder(gpFolder)
	addFolder(rmt and rmt:FindFirstChild("TEST"))
	addFolder(rmt and rmt:FindFirstChild("Pass"))
	addFolder(rmt and rmt:FindFirstChild("Goals"))
	addFolder(rmt and rmt:FindFirstChild("ClientTimelines"))
	addFolder(rmt and rmt:FindFirstChild("Replication"))

	local function scanRuntime(name, cls)
		local scanners = {}
		if __exec.getnilinstances then
			scanners[#scanners + 1] = __exec.getnilinstances
		end
		if __exec.getinstances then
			scanners[#scanners + 1] = __exec.getinstances
		end
		for _, fn in scanners do
			local ok, list = pcall(fn)
			if ok and type(list) == "table" then
				for _, obj in list do
					if typeof(obj) == "Instance" and obj.Name == name and (not cls or obj:IsA(cls)) then
						return obj
					end
				end
			end
		end
		return nil
	end

	local function findRemote(name, cls)
		for _, folder in remFolders do
			local obj = folder:FindFirstChild(name) or folder:FindFirstChild(name, true)
			if obj and (not cls or obj:IsA(cls)) then
				return obj
			end
		end
		return scanRuntime(name, cls)
	end

	local ok, r = pcall(function()
		return findRemote("dKgyIXnLdhwvSyEorkEWJJAkgUslGCtR", "RemoteEvent")
			or findRemote("sTYfsJjxNdIpKgbXIuymAQiYcmAaORRN", "RemoteEvent")
			or findRemote("AddedWaiting", "RemoteEvent")
	end)
	Lift = ok and r or nil

	local function addRemote(list, name)
		local obj = findRemote(name, "RemoteEvent")
		if obj and obj:IsA("RemoteEvent") then
			for _, old in list do
				if old == obj then
					return
				end
			end
			list[#list + 1] = obj
		end
	end

	local function addFolderRemote(list, folder, name)
		local obj = folder and folder:FindFirstChild(name)
		if obj and obj:IsA("RemoteEvent") then
			for _, old in list do
				if old == obj then
					return
				end
			end
			list[#list + 1] = obj
		end
	end

	local pk = findRemote("ReqPasskey", "RemoteFunction")
	if pk and pk:IsA("RemoteFunction") then
		PasskeyRemote = pk
	end

	local rb = findRemote("ReqRebirth", "RemoteEvent") or findRemote("rebirth", "RemoteEvent") or findRemote("LxWowhVdggjbxLTozuicVKHltFbUuVUg", "RemoteEvent")
	if rb and rb:IsA("RemoteEvent") then
		RebirthRemote = rb
	end

	addRemote(PressRemotes, "PressedMapButton")
	addRemote(PressRemotes, "igzyswprgEbMOxwZWHUxvFWNJhDtaODb")
	addRemote(LocatorRemotes, "UpdGoalLocator")
	addRemote(LocatorRemotes, "FiIxfRCqDOTWRKHqFMoRjSaAxXOutMzD")
	addRemote(LocatorRemotes, "SetButtonLocator")
	addRemote(RoundStatsRemotes, "UpdIngameStats")
	addRemote(RoundStatsRemotes, "flDEUOrLddFXZVDiezUpxyiHWduVnlEC")
	addRemote(RoundStatsRemotes, "UpdateGameInfo")
	addRemote(LoadedMapRemotes, "LoadedMap")
	addRemote(SurvivedRemotes, "Survived")
	addRemote(PlayerDataRemotes, "UpdPlayerData")
	addRemote(PlayerDataRemotes, "mbTUpXEtICXoMoBrBEoiHpRywCzJjtba")
	addRemote(ItemDataRemotes, "ReqItemData")
	addRemote(ItemDataRemotes, "jBRXdUHKhwduqDelrUCPdolYbvaFGFMi")
	local idf = findRemote("ReqItemData", "RemoteFunction")
	if idf and idf:IsA("RemoteFunction") then
		ItemDataFunction = idf
	end
	ConfirmItemRemote = findRemote("ConfirmItem", "RemoteEvent") or findRemote("IBHzeWzRcHyDJcPNXXfEkcXARFJrSvvt", "RemoteEvent")
	do
		local rr = Rsp and Rsp:FindFirstChild("Remote")
		local pf = rr and rr:FindFirstChild("Pass")
		local rsd = pf and (pf:FindFirstChild("ReqSeasonData") or pf:FindFirstChild("wYXTxuCjheiXJfcizJPuPwrfonMOVMVJ"))
		local rsl = pf and (pf:FindFirstChild("ReqSeasonList") or pf:FindFirstChild("eumTfRpsBhpIbMhPbsgBhNWijGPZcWZZ"))
		PassReqSeasonData = rsd and rsd:IsA("RemoteEvent") and rsd or nil
		PassReqSeasonList = rsl and rsl:IsA("RemoteEvent") and rsl or nil
	end
	addRemote(GameStateRemotes, "UpdateGameState")
	addRemote(GameStateRemotes, "FBbJEWQDfbOPQZBNaWtXPmnKTDndEbbK")
	addRemote(ChallengeRemotes.GetAirBubble, "GetAirBubble")
	addRemote(ChallengeRemotes.SwimInLava, "SwimInLava")
	addRemote(ChallengeRemotes.SwimInLava, "fvgxdrskCQyGiyAbJXnVrzFRinSqigYN")
	addRemote(ChallengeRemotes.RegeneratedAir, "RegeneratedAir")
	addRemote(ChallengeRemotes.RegeneratedAir, "ZdwUWbHbtYFphslKtWDPwBpPOrOQbGPZ")
	addRemote(ChallengeRemotes.SlideCheck, "SlideCheck")
	addRemote(ChallengeRemotes.Walljumped, "Walljumped")
	addRemote(ChallengeRemotes.Walljumped, "cLtjGlpevadbSJSvVQMCvNicyzbFZMGj")
	addFolderRemote(ChallengeRemotes.RideZipline, chFolder, "RideZipline")
	addFolderRemote(ZiplineRemotes.RideZipline, rmt, "RideZipline")
	addRemote(ZiplineRemotes.Zipline, "Zipline")
	addFolderRemote(ZiplineRemotes.Zipline, gpFolder, "Zipline")
	addFolderRemote(WalljumpRemotes.Walljump, gpFolder, "Walljump")
	addRemote(WalljumpRemotes.Walljump, "Walljump")
end

ctx.chr = function(w)
	if not LP then
		return nil
	end
	local c = LP.Character
	if c then
		return c
	end
	if w then
		local ok, res = pcall(function()
			return LP.CharacterAdded:Wait()
		end)
		if ok then
			return res
		end
	end
	return nil
end

ctx.rh = function(w)
	local c = ctx.chr(w)
	if not c then
		return nil, nil, nil
	end
	local r = c:FindFirstChild("HumanoidRootPart")
	local h = c:FindFirstChildOfClass("Humanoid")
	if w then
		if not r then
			r = c:WaitForChild("HumanoidRootPart", 10)
		end
		if not h then
			h = c:WaitForChild("Humanoid", 10)
		end
	end
	return r, h, c
end

ctx.pivotRootTo = function(cf, r, c)
	if typeof(cf) ~= "CFrame" then
		return
	end
	if not r or not r.Parent then
		r = select(1, ctx.rh(false))
	end
	if not c or not c.Parent then
		c = ctx.chr(false)
	end
	if c and c.Parent and r and r.Parent then
		local ok, pivot = pcall(function()
			return c:GetPivot()
		end)
		if ok and pivot then
			local ok2, rel = pcall(function()
				return r.CFrame:ToObjectSpace(pivot)
			end)
			pcall(function()
				c:PivotTo(ok2 and (cf * rel) or cf)
			end)
			return
		end
	end
	if r and r.Parent then
		pcall(function()
			r:PivotTo(cf)
		end)
	end
end

ctx.voidY = function()
	local y = -500
	if Wsp then
		pcall(function()
			local v = Wsp.FallenPartsDestroyHeight
			if type(v) == "number" and v == v then
				y = v
			end
		end)
	end
	return y
end

ctx.limVel = function(r, hard)
	if not r or not r.Parent then
		return
	end
	pcall(function()
		local v = r.AssemblyLinearVelocity
		local x = math.clamp(v.X, -VLM, VLM)
		local y = v.Y
		if hard then
			y = math.clamp(y, -VLM, VLM)
		elseif y < -VLM then
			y = -VLM
		end
		local z = math.clamp(v.Z, -VLM, VLM)
		r.AssemblyLinearVelocity = Vector3.new(x, y, z)
		local a = r.AssemblyAngularVelocity
		if a.Magnitude > VLM then
			r.AssemblyAngularVelocity = a.Unit * VLM
		end
	end)
end

ctx.saveSafe = function(r)
	if not r or not r.Parent then
		return
	end
	local y = ctx.voidY()
	local pos = r.Position
	if pos.Y > y + FDM then
		safeCf = r.CFrame
		safeAt = os.clock()
	end
end

ctx.safeMapCf = function(map, r)
	local y = ctx.voidY()
	if safeCf and safeCf.Position.Y > y + FDM then
		return safeCf + Vector3.new(0, RCH, 0)
	end
	if map and map.Parent then
		local ok, cf, sz = pcall(map.GetBoundingBox, map)
		if ok and cf and sz then
			local pos = cf.Position + Vector3.new(0, sz.Y / 2 + RCH, 0)
			if pos.Y > y + FDM then
				return CFrame.new(pos)
			end
		end
	end
	if r and r.Parent then
		return CFrame.new(r.Position.X, y + FDM + RCH, r.Position.Z)
	end
	return CFrame.new(0, y + FDM + RCH, 0)
end

ctx.inState = function(nm)
	if LP then
		local ok, a = pcall(function()
			return LP:GetAttribute(nm == "InLift" and "IsInLift" or "IsPlaying")
		end)
		if ok and a ~= nil then
			if nm == "InGame" then
				local survived = false
				pcall(function()
					survived = LP:GetAttribute("SurvivedRound") == true
				end)
				return a == true and not survived
			end
			return a == true
		end
	end

	local r = select(1, ctx.rh(false))
	if not r then
		return false
	end
	if nm == "InLift" then
		return r.Position.X < 50 and r.Position.Z > 70
	elseif nm == "InGame" then
		return r.Position.X > 50
	end
	return false
end

ctx.activeRun = function(map, id)
	return ctx.alive() and on and cur == map and map and map.Parent and tok == id
end

ctx.updateRoundStats = function(stats)
	if type(stats) ~= "table" then
		return
	end

	local curVal = stats.currentButton
	local newButtonMode = false
	if curVal == nil then
		curVal = stats.CurrentButton
		newButtonMode = curVal ~= nil
	end
	if type(curVal) == "number" then
		if newButtonMode then
			roundLeft = curVal
			if curVal <= 0 then
				roundCur = 1
				if type(roundTotal) ~= "number" then
					roundTotal = 1
				end
			else
				roundCur = curVal
			end
		else
			roundCur = curVal
		end
	end

	local totalVal = stats.totalButtons or stats.TotalButtons or stats.TotalButton or stats.ButtonsTotal
	if type(totalVal) == "number" then
		roundTotal = totalVal
	end

	local stateVal = stats.gameStatus or stats.GameStatus or stats.GameState or stats.State
	if type(stateVal) == "string" then
		local st = stateVal:lower()
		roundState = st
		if st == "ingame" then
			survivedSeen = false
		elseif st == "survived" then
			ctx.markSurvived("round")
		end
	end
end

ctx.buttonsDone = function()
	if roundState and roundState ~= "ingame" then
		return false
	end
	if type(roundLeft) == "number" then
		return roundLeft <= 0
	end
	if type(roundCur) == "number" and type(roundTotal) == "number" then
		return roundCur >= roundTotal
	end
	return false
end

ctx.isRoundIngame = function()
	local physical = ctx.inState("InGame")
	if type(roundState) == "string" then
		return roundState:lower() == "ingame" or physical
	end
	return physical
end

ctx.isRand = function(s)
	if type(s) ~= "string" or #s == 0 then
		return false
	end
	for i = 1, #s do
		local c = s:sub(i, i)
		if c:lower() == c then
			return false
		end
	end
	return true
end

ctx.mkPlat = function(r)
	local c = ctx.chr(false)
	if not c or not r or not r.Parent then
		return
	end
	local ok, cf, sz = pcall(c.GetBoundingBox, c)
	if not ok or not cf or not sz then
		return
	end
	local y = cf.Position.Y - sz.Y / 2
	if not (plt and plt.Parent) then
		local p = Instance.new("Part")
		p.Name = "AF_SafePlatform"
		p.Size = PSZ
		p.Anchored = true
		p.CanCollide = true
		p.Transparency = 1
		p:PivotTo(CFrame.new(r.Position.X, y - PSZ.Y / 2 - 0.05, r.Position.Z))
		p.Parent = Wsp
		plt = p
	else
		plt:PivotTo(CFrame.new(r.Position.X, y - PSZ.Y / 2 - 0.05, r.Position.Z))
	end
end

ctx.anyPart = function(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj
	end
	if obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart
		end
		for _, d in ctx.descOf(obj) do
			if d:IsA("BasePart") then
				return d
			end
		end
	end
	return nil
end

ctx.moveTo = function(obj, r)
	if not obj or not r or not r.Parent then
		return false
	end
	local p = ctx.anyPart(obj)
	if not p then
		return false
	end
	local moved = false
	if __exec.firetouchinterest ~= nil and p:IsA("BasePart") then
		pcall(function()
			__exec.firetouchinterest(r, p, 0)
			task.wait()
			__exec.firetouchinterest(r, p, 1)
		end)
	end
	if obj:IsA("Model") then
		moved = pcall(function()
			obj:PivotTo(r.CFrame)
		end)
	else
		moved = pcall(function()
			p:PivotTo(r.CFrame)
		end)
	end
	if p.Parent and r.Parent then
		moved = pcall(function()
			r.CFrame = p.CFrame + Vector3.new(0, 1.5, 0)
			r.AssemblyLinearVelocity = Vector3.zero
		end) or moved
	end
	return moved
end

ctx.bKind = function(obj)
	if not obj then
		return nil
	end
	local nm = obj.Name
	if type(nm) ~= "string" then
		return nil
	end
	nm = nm:lower()
	if nm == "_lostpage" or nm == "lostpage" or string.find(nm, "lostpage", 1, true) or string.find(nm, "lost_page", 1, true) then
		return "pg"
	end
	if nm == "contact" or nm == "escapeecontact" or (string.find(nm, "escapee", 1, true) and string.find(nm, "contact", 1, true)) then
		return "ct"
	end
	if nm == "npc" or (string.find(nm, "escapee", 1, true) and (obj:IsA("Model") or obj:IsA("BasePart"))) then
		return "npc"
	end
	return nil
end

ctx.addBonus = function(obj)
	if not bCache or not obj then
		return
	end
	local k = ctx.bKind(obj)
	if k == "pg" then
		if not (bCache.pg and bCache.pg.Parent) then
			bCache.pg = obj
		end
	elseif k == "ct" then
		if not (bCache.ct and bCache.ct.Parent) then
			bCache.ct = obj
		end
	elseif k == "npc" then
		if not (bCache.npc and bCache.npc.Parent) then
			bCache.npc = obj
		end
		if not (bCache.ct and bCache.ct.Parent) and obj.Parent then
			local ok, ct = pcall(function()
				return obj.Parent:FindFirstChild("Contact")
			end)
			if ok and ct then
				bCache.ct = ct
			end
		end
	end
end

ctx.scanBonuses = function(map)
	if not bCache then
		bCache = {}
	end
	bCache.pg = nil
	bCache.ct = nil
	bCache.npc = nil
	for _, obj in ctx.descOf(map) do
		ctx.addBonus(obj)
		if bCache.pg and bCache.ct then
			break
		end
	end
	if not bCache.ct and bCache.npc and bCache.npc.Parent then
		local ok, ct = pcall(function()
			return bCache.npc.Parent:FindFirstChild("Contact")
		end)
		if ok and ct then
			bCache.ct = ct
		end
	end
	bDirty = false
end

ctx.getBonuses = function(map)
	if not (map and map.Parent) then
		ctx.clearBonuses()
		return nil
	end
	if map ~= bMap then
		ctx.clearBonuses()
		bMap = map
		bCache = {}
		bDirty = true
		bCons[#bCons + 1] = map.DescendantAdded:Connect(function(obj)
			if not bCache then
				return
			end
			local k = ctx.bKind(obj)
			if k then
				ctx.addBonus(obj)
			end
		end)
		bCons[#bCons + 1] = map.DescendantRemoving:Connect(function(obj)
			if bCache and (obj == bCache.pg or obj == bCache.ct or obj == bCache.npc) then
				if obj == bCache.pg then
					bCache.pg = nil
				end
				if obj == bCache.ct then
					bCache.ct = nil
				end
				if obj == bCache.npc then
					bCache.npc = nil
				end
				bDirty = true
			end
		end)
	end
	local now = os.clock()
	if bDirty and now >= bScanAt then
		bScanAt = now + 0.3
		ctx.scanBonuses(map)
	end
	return bCache
end

ctx.takeBonus = function(obj, r, notify, msg, allowMove)
	if not (obj and obj.Parent) then
		return false
	end
	local now = os.clock()
	if allowMove and msg=="Got Lost Page." and bonusSeen[obj] and now-bonusSeen[obj]<=2 then return false end
	local part = ctx.anyPart(obj)
	if not (part and r and r.Parent) then return false end
	local ok = false
	if allowMove and msg == "Got Lost Page." then
		bonusSeen[obj] = now
		ok = ctx.moveTo(obj, r)
	else
		local rel = part.CFrame:PointToObjectSpace(r.Position)
		local half = part.Size * 0.5
		local dist = (rel - Vector3.new(math.clamp(rel.X,-half.X,half.X),math.clamp(rel.Y,-half.Y,half.Y),math.clamp(rel.Z,-half.Z,half.Z))).Magnitude
		local seen=ctx.cache.bonusContact
		if not seen then seen=setmetatable({}, {__mode="k"});ctx.cache.bonusContact=seen end
		if dist>3 then seen[obj]=nil;return false end
		if seen[obj] then return false end
		seen[obj]=true
		bonusSeen[obj] = now
		local char = r.Parent
		local hb = char:FindFirstChild("FE2_Hitbox") or r
		if __exec.firetouchinterest and hb:IsA("BasePart") then
			ok = pcall(function()
				__exec.firetouchinterest(hb, part, 0)
				task.wait()
				if hb.Parent and part.Parent then __exec.firetouchinterest(hb, part, 1) end
			end)
		end
	end
	if ok then
		if notify then
			ctx.note(msg)
		end
		task.wait(TPD)
	end
	return ok
end

ctx.collectMapBonuses = function(map, r, notify, allowMove)
	if not (map and map.Parent) then
		return false
	end
	if not (r and r.Parent) then
		r = select(1, ctx.rh(false))
	end
	if not (r and r.Parent) then
		return false
	end
	local bc = ctx.getBonuses(map)
	if not bc then
		return false
	end
	local moved = false
	if bc.pg and not bc.pg.Parent then
		bc.pg = nil
		bDirty = true
	end
	if bc.ct and not bc.ct.Parent then
		bc.ct = nil
		bDirty = true
	end
	if not bc.ct and bc.npc and bc.npc.Parent then
		local ok, ct = pcall(function()
			return bc.npc.Parent:FindFirstChild("Contact")
		end)
		if ok and ct then
			bc.ct = ct
		end
	end
	moved = ctx.takeBonus(bc.pg, r, nil, "Got Lost Page.", allowMove) or moved
	moved = ctx.takeBonus(bc.ct, r, nil, "Got Escapee.", false) or moved
	return moved
end

ctx.addBtnEntry = function(t, src, hit, loc, retro)
	if not hit or not hit:IsA("BasePart") then
		return
	end
	t[#t + 1] = {
		src = src or hit,
		hit = hit,
		loc = loc and true or false,
		retro = retro and true or false,
	}
end

ctx.scanBtns = function(map)
	local t = {}
	for _, obj in ctx.descOf(map) do
		if obj.ClassName == "Model" then
			if ctx.isRetroGame() and tostring(obj.Name):match("^_Button%d+$") then
				local hit = obj:FindFirstChild("Hitbox", true)
				if hit and hit:IsA("BasePart") then
					ctx.addBtnEntry(t, obj, hit, false, true)
				end
				continue
			end
			local hit = nil
			local hasUi = obj:FindFirstChildWhichIsA("BillboardGui", true) ~= nil
			local hasFuse = ctx.ffc(obj, "Fuse", true) ~= nil
			for _, ch in obj:GetChildren() do
				if ch:IsA("BasePart") and tostring(ch.BrickColor) ~= "Medium stone grey" then
					hit = ch
					break
				end
			end
			local hasTouch = hit and ctx.ffc(hit, "TouchInterest", true) ~= nil
			if hit and ctx.buttonHitAllowed(hit, map) and (ctx.isRand(obj.Name) or hasUi or hasFuse or hasTouch) then
				if ctx.isRand(hit.Name) then
					hit.Name = "Hitbox"
				end
				ctx.addBtnEntry(t, obj, hit, false)
			end
		end
	end
	if ctx.isRetroGame() then
		table.sort(t, function(a, b)
			local aSrc = a and (a.src or a.hit)
			local bSrc = b and (b.src or b.hit)
			local aNum = tonumber(tostring(aSrc and aSrc.Name or ""):match("%d+"))
			local bNum = tonumber(tostring(bSrc and bSrc.Name or ""):match("%d+"))
			if aNum and bNum then
				return aNum < bNum
			end
			if aNum then
				return true
			end
			if bNum then
				return false
			end
			return false
		end)
	end
	return t
end

ctx.valOf = function(obj, names)
	if not obj then
		return nil
	end
	for _, n in names do
		local ok, v = pcall(function()
			return obj:GetAttribute(n)
		end)
		if ok and v ~= nil then
			return v
		end
	end
	for _, d in ctx.descOf(obj) do
		if d:IsA("ValueBase") then
			local nm = d.Name:lower():gsub("[^%w]", "")
			for _, n in names do
				if nm == n:lower():gsub("[^%w]", "") then
					return d.Value
				end
			end
		end
	end
	return nil
end

ctx.numOf = function(obj)
	local v = ctx.valOf(obj, { "ButtonID", "ButtonId", "ButtonIndex", "ButtonNumber", "ButtonNum", "Number", "ID", "Index", "Order" })
	v = tonumber(v)
	if v then
		return v
	end
	local nm = obj and tostring(obj.Name) or ""
	local a = nm:match("%d+")
	return tonumber(a)
end

ctx.guiOn = function(obj)
	if not obj then
		return false
	end
	for _, d in ctx.descOf(obj) do
		if d:IsA("BillboardGui") and d.Enabled then
			return true
		end
	end
	return false
end

ctx.truthyValue = function(v)
	if v == nil then
		return nil
	end
	if type(v) == "boolean" then
		return v
	end
	if type(v) == "number" then
		return v ~= 0
	end
	local s = tostring(v):lower()
	if s == "true" or s == "yes" or s == "on" or s == "enabled" or s == "active" or s == "pressed" or s == "done" or s == "complete" or s == "completed" then
		return true
	end
	if s == "false" or s == "no" or s == "off" or s == "disabled" or s == "inactive" or s == "unpressed" or s == "pending" then
		return false
	end
	return nil
end

ctx.buttonHitAllowed = function(hit, map)
	if not (hit and hit.Parent and hit:IsA("BasePart")) then
		return false
	end
	if map and not hit:IsDescendantOf(map) then
		return false
	end
	local src = hit.Parent or hit
	if tostring(hit.Name) == "AirTank" or tostring(src.Name) == "AirTank" then
		return false
	end
	if tostring(hit.Name) == "Hitbox" and hit.Parent and tostring(hit.Parent.Name) == "AirTank" then
		return false
	end
	local hasUi = false
	pcall(function()
		hasUi = (src and src:FindFirstChildWhichIsA("BillboardGui", true) ~= nil) or hit:FindFirstChildWhichIsA("BillboardGui", true) ~= nil
	end)
	local hasFuse = ctx.ffc(src, "Fuse", true) ~= nil or ctx.ffc(hit, "Fuse", true) ~= nil
	local hasTouch = ctx.ffc(hit, "TouchInterest", true) ~= nil or ctx.ffc(src, "TouchInterest", true) ~= nil
	return ctx.isRand(tostring(src.Name)) or ctx.isRand(tostring(hit.Name)) or hasUi or hasFuse or hasTouch
end

ctx.entryKnownPressed = function(entry)
	local src = entry and entry.src
	local hit = entry and entry.hit
	local v = ctx.valOf(src, { "Pressed", "IsPressed", "Completed", "Complete", "Done", "Finished", "Activated", "Triggered" })
	if v == nil then
		v = ctx.valOf(hit, { "Pressed", "IsPressed", "Completed", "Complete", "Done", "Finished", "Activated", "Triggered" })
	end
	local b = ctx.truthyValue(v)
	return b == true
end

ctx.entryReady = function(entry, map, sent)
	local hit = entry and entry.hit
	local src = entry and entry.src
	if not (hit and hit.Parent and hit:IsA("BasePart")) then
		return false
	end
	if map and not hit:IsDescendantOf(map) then
		return false
	end
	if entry.loc then
		return locBtns[hit] == entry
	end
	if sent and sent[hit] then
		return false
	end
	if not ctx.buttonHitAllowed(hit, map) then
		return false
	end
	if ctx.entryKnownPressed(entry) then
		return false
	end
	if type(ctx.fuseUnsafe) == "function" and ctx.fuseUnsafe(src, hit, map) then
		return false
	end
	if entry.retro then
		return true
	end
	local av = ctx.valOf(src, { "Active", "IsActive", "Enabled", "Pressable", "CanPress", "Current", "Selected" })
	if av ~= nil then
		return ctx.truthyValue(av) == true
	end
	if type(roundCur) == "number" then
		local n = ctx.numOf(src) or ctx.numOf(hit)
		if n then
			return n == roundCur or n == roundCur + 1
		end
	end
	if ctx.isFuseBtn(src) then
		return ctx.ffc(hit, "TouchInterest", true) ~= nil
	end
	return ctx.guiOn(src) or ctx.guiOn(hit) or ctx.ffc(hit, "TouchInterest", true) ~= nil
end

ctx.hasReadyEntry = function(entries, map, sent)
	entries = type(entries) == "table" and entries or {}
	for _, entry in entries do
		if ctx.entryReady(entry, map, sent) then
			return true
		end
	end
	return false
end

ctx.allButtonsHandled = function(entries, map, sent)
	entries = type(entries) == "table" and entries or {}
	local sawButton = false
	for _, entry in entries do
		local hit = entry and entry.hit
		local src = entry and entry.src
		if hit and hit.Parent and (not map or hit:IsDescendantOf(map)) and not entry.loc then
			sawButton = true
			local handled = (sent and sent[hit]) or ctx.entryKnownPressed(entry) or (type(ctx.fuseUnsafe) == "function" and ctx.fuseUnsafe(src, hit, map))
			if not handled then
				return false
			end
		end
	end
	return sawButton
end

ctx.auraReady = function(entry)
	local hit = entry and entry.hit
	local src = entry and entry.src
	if not (hit and hit.Parent) then
		return false
	end
	if ctx.entryKnownPressed(entry) then
		return false
	end
	if type(ctx.fuseUnsafe) == "function" and ctx.fuseUnsafe(src, hit) then
		return false
	end
	if entry.retro then
		return true
	end
	if entry.loc then
		return true
	end
	local av = ctx.valOf(src, { "Active", "IsActive", "Enabled", "Pressable", "CanPress", "Current", "Selected" })
	if av ~= nil then
		return av == true or av == 1 or tostring(av):lower() == "true"
	end
	if type(roundCur) == "number" then
		local n = ctx.numOf(src) or ctx.numOf(hit)
		if n then
			return n == roundCur or n == roundCur + 1
		end
	end
	if ctx.isFuseBtn(src) then
		return ctx.ffc(hit, "TouchInterest", true) ~= nil
	end
	if ctx.guiOn(src) or ctx.guiOn(hit) then
		return true
	end
	return ctx.ffc(hit, "TouchInterest", true) ~= nil
end

ctx.auraEntries = function(map)
	local t = ctx.locatorEntries(map)
	if #t > 0 then
		return t, true
	end
	local now = os.clock()
	if auraMap ~= map or now - auraAt > 0.6 then
		auraMap = map
		auraAt = now
		auraList = {}
		local ok, res = pcall(ctx.scanBtns, map)
		if ok and type(res) == "table" then
			for _, entry in res do
				if ctx.auraReady(entry) then
					auraList[#auraList + 1] = entry
				end
			end
		end
	end
	for i = #auraList, 1, -1 do
		local entry = auraList[i]
		local hit = entry and entry.hit
		if not (hit and hit.Parent and hit:IsDescendantOf(map) and ctx.auraReady(entry)) then
			table.remove(auraList, i)
		end
	end
	return auraList, false
end

ctx.asPart = function(v)
	if typeof(v) == "Instance" and v:IsA("BasePart") then
		return v
	end
	if type(v) ~= "table" then
		return nil
	end
	local r = select(1, ctx.rh(false))
	local best = nil
	local bestDist = math.huge
	for _, obj in v do
		if typeof(obj) == "Instance" and obj:IsA("BasePart") then
			local dist = r and (r.Position - obj.Position).Magnitude or 0
			if dist < bestDist then
				best = obj
				bestDist = dist
			end
		end
	end
	return best
end

ctx.addLocatorBtn = function(hit, nextHit)
	ctx.clearLocators()
	hit = ctx.asPart(hit)
	nextHit = ctx.asPart(nextHit)
	if not hit then
		return
	end
	local src = hit.Parent or hit
	locBtns[hit] = {
		src = src,
		hit = hit,
		loc = true,
		next = nextHit,
		seq = locSeq,
	}
end

ctx.locatorEntries = function(map)
	local t = {}
	for hit, entry in locBtns do
		if hit and hit.Parent and (not map or hit:IsDescendantOf(map)) then
			t[#t + 1] = entry
		else
			locBtns[hit] = nil
		end
	end
	return t
end

ctx.nearestEntry = function(entries, pos)
	local best = nil
	local bestDist = math.huge
	if not pos then
		return nil
	end
	for _, entry in entries do
		local hit = entry and entry.hit
		if hit and hit.Parent then
			local dist = (pos - hit.Position).Magnitude
			if dist < bestDist then
				best = entry
				bestDist = dist
			end
		end
	end
	return best
end

ctx.pressAuraEntries = function(entries, map, allowNearestFallback)
	local hb = type(ctx.rootPart) == "function" and ctx.rootPart() or nil
	local maxDist = math.max(0, tonumber(auraDist) or 7)
	local pressed = false
	local used = 0
	if not hb and auraUseDistance then
		return false
	end

	if not auraUseDistance and allowNearestFallback then
		if not (hb and hb.Parent) then
			return false
		end
		local entry = ctx.nearestEntry(entries, hb and hb.Position or nil)
		local hit = entry and entry.hit
		if hit and hit.Parent and (not map or hit:IsDescendantOf(map)) then
			return ctx.pressMapButton(hit) == true
		end
		return false
	end

	for i = #entries, 1, -1 do
		local entry = entries[i]
		local hit = entry and entry.hit
		if not (hit and hit.Parent and (not map or hit:IsDescendantOf(map))) then
			table.remove(entries, i)
		elseif used < pressBudget and (not auraUseDistance or (hb and hb.Parent and (hb.Position - hit.Position).Magnitude <= maxDist)) then
			used += 1
			if type(ctx.pressMapButton) == "function" and ctx.pressMapButton(hit) then
				pressed = true
			end
		end
	end
	return pressed
end

ctx.mergeLocatorBtns = function(t, map)
	local seen = {}
	for _, entry in t do
		if entry.hit and (not entry.loc or locBtns[entry.hit] == entry) then
			seen[entry.hit] = true
		end
	end
	for hit, entry in locBtns do
		if not (hit and hit.Parent) then
			locBtns[hit] = nil
		elseif not seen[hit] and (not map or hit:IsDescendantOf(map)) then
			t[#t + 1] = entry
			seen[hit] = true
		end
	end
	return t
end

ctx.isFuseBtn = function(src)
	local f = ctx.ffc(src, "Fuse", true)
	if not f and src and src.Parent then
		f = ctx.ffc(src.Parent, "Fuse", true)
	end
	return f and f:IsA("ValueBase")
end

ctx.fuseValueTarget = function(src, hit)
	local f = ctx.ffc(src, "Fuse", true)
	if not f and hit and hit.Parent then
		f = ctx.ffc(hit.Parent, "Fuse", true)
	end
	if not (f and f:IsA("ValueBase")) then
		return nil
	end
	local ok, v = pcall(function()
		return f.Value
	end)
	if ok and typeof(v) == "Instance" then
		return v
	end
	return nil
end

ctx.isFuseBlastPart = function(obj)
	local ok, isPart = pcall(function()
		return obj and obj:IsA("Part")
	end)
	if not (ok and isPart) then
		return false
	end
	local okProps, shape, size, color, material, brickColor = pcall(function()
		return obj.Shape, obj.Size, obj.Color, obj.Material, obj.BrickColor
	end)
	if not okProps or shape ~= Enum.PartType.Ball then
		return false
	end
	local sz = math.max(size.X, size.Y, size.Z)
	if sz < 10 then
		return false
	end
	local red = color.R > 0.75 and color.G < 0.2 and color.B < 0.2
	local neon = material == Enum.Material.Neon
	local reallyRed = tostring(brickColor) == "Really red"
	return red and (neon or reallyRed or sz >= 18)
end

ctx.nearFuseBlast = function(src, hit, map)
	if not (hit and hit.Parent) then
		return false, nil
	end
	local target = ctx.fuseValueTarget(src, hit)
	if target and ctx.isFuseBlastPart(target) then
		return true, target
	end
	local root = src
	if hit and hit.Parent and (not root or root == hit) then
		root = hit.Parent
	end
	local parts = {}
	if root then
		for _, obj in ctx.descOf(root) do
			if obj ~= hit and ctx.isFuseBlastPart(obj) then
				parts[#parts + 1] = obj
			end
		end
	end
	local best = nil
	local bestDist = math.huge
	for _, part in parts do
		if part then
			local okPart, size, pos = pcall(function()
				return part.Size, part.Position
			end)
			if okPart and size and pos then
				local radius = math.max(size.X, size.Y, size.Z) * 0.5
				local dist = (hit.Position - pos).Magnitude
				if dist <= math.max(80, radius + 35) and dist < bestDist then
					best = part
					bestDist = dist
				end
			end
		end
	end
	return best ~= nil, best
end

ctx.fuseBlastSizePosition = function(part)
	local ok, size, pos = pcall(function()
		return part and part.Size, part and part.Position
	end)
	if ok and size and pos then
		return size, pos
	end
	return nil, nil
end

ctx.markFusePressed = function(src, hit)
	local untilTime = os.clock() + 2.5
	if src then
		fusePressed[src] = untilTime
	end
	if hit then
		fusePressed[hit] = untilTime
	end
	if hit and hit.Parent then
		fusePressed[hit.Parent] = untilTime
	end
	ctx.cache.fuseBlastAt = 0
end

ctx.fusePressedRecently = function(src, hit)
	local now = os.clock()
	for _, obj in { src, hit, hit and hit.Parent } do
		local t = obj and fusePressed[obj]
		if type(t) == "number" then
			if now < t then
				return true
			end
			fusePressed[obj] = nil
		end
	end
	return false
end

ctx.fuseUnsafe = function(src, hit, map)
	if not ctx.isFuseBtn(src or hit) then
		return false
	end
	if ctx.fusePressedRecently(src, hit) then
		return true
	end
	local near = ctx.nearFuseBlast(src, hit, map)
	return near == true
end

ctx.fuseRange = function(src, hit)
	local best = nil
	local bestSize = 0
	local root = src
	if hit and hit.Parent and (not root or root == hit) then
		root = hit.Parent
	end
	for _, obj in ctx.descOf(root) do
		if obj ~= hit and ctx.isFuseBlastPart(obj) then
			local sz = math.max(obj.Size.X, obj.Size.Y, obj.Size.Z)
			if sz > bestSize then
				best = obj
				bestSize = sz
			end
		end
	end
	if not best then
		local _, blast = ctx.nearFuseBlast(src, hit)
		best = blast
	end
	return best
end

ctx.fuseSafePosition = function(src, hit, r)
	local sp = ctx.fuseRange(src, hit)
	local spSize, spPos = ctx.fuseBlastSizePosition(sp)
	if not (spSize and spPos) then
		if not hit then
			return nil
		end
		local away = Vector3.new(hit.CFrame.LookVector.X, 0, hit.CFrame.LookVector.Z)
		if away.Magnitude < 0.05 then
			away = Vector3.new(1, 0, 0)
		end
		return hit.Position + away.Unit * 35 + Vector3.new(0, ESY, 0)
	end
	local origin = spPos
	local from = (r and r.Parent and r.Position) or (hit and hit.Position) or (origin + Vector3.new(1, 0, 0))
	local away = Vector3.new(from.X - origin.X, 0, from.Z - origin.Z)
	if away.Magnitude < 0.05 and hit then
		away = Vector3.new(hit.Position.X - origin.X, 0, hit.Position.Z - origin.Z)
	end
	if away.Magnitude < 0.05 then
		away = Vector3.new(1, 0, 0)
	end
	local radius = math.max(spSize.X, spSize.Y, spSize.Z) * 0.5
	return origin + away.Unit * (radius + 12) + Vector3.new(0, ESY, 0)
end

ctx.waitFuseRange = function(src, hit, keepGoing)
	if keepGoing and not keepGoing() then
		return nil
	end
	return ctx.fuseRange(src, hit)
end

ctx.moveFuseSafe = function(src, hit, r, keepGoing)
	if keepGoing and not keepGoing() then
		return
	end
	if not hit or not hit.Parent then
		return
	end
	if not r or not r.Parent then
		r = select(1, ctx.rh(false))
	end
	if not r or not r.Parent then
		return
	end
	local pos = ctx.fuseSafePosition(src, hit, r)
	if not pos then
		return
	end
	pcall(function()
		ctx.pivotRootTo(CFrame.new(pos), r)
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
		r.Anchored = true
	end)
end

ctx.pressMapButton = function(hit)
	if not hit or not hit.Parent then
		return false
	end
	local now = os.clock()
	local last = pressTimes[hit]
	if last and now - last < PCD then
		return false
	end
	if now - pressWin >= pressGap then
		pressWin = now
		pressCnt = 0
	end
	if pressCnt >= pressMax then
		return false
	end
	pressCnt += 1
	pressTimes[hit] = now
	if ctx.isRetroGame() and __exec.firetouchinterest ~= nil then
		local r = type(ctx.rootPart) == "function" and ctx.rootPart() or nil
		if r and r.Parent then
			pcall(__exec.firetouchinterest, r, hit, 0)
			pcall(__exec.firetouchinterest, hit, r, 0)
			task.wait(0.03)
			pcall(__exec.firetouchinterest, r, hit, 1)
			pcall(__exec.firetouchinterest, hit, r, 1)
		end
	end
	local fired = false
	for _, rem in PressRemotes do
		if rem and rem.Parent then
			local ok = pcall(function()
				rem:FireServer(hit)
			end)
			fired = fired or ok
		end
	end
	if fired and type(ctx.markFusePressed) == "function" and ctx.isFuseBtn(hit.Parent or hit) then
		ctx.markFusePressed(hit.Parent or hit, hit)
	end
	return fired
end

ctx.startPressLoop = function(hit, runId, keepGoing)
	if not hit or not hit.Parent then
		return
	end
	ctx.spawnLoop(function()
		local tries = 0
		local t0 = os.clock()
		while ctx.alive() and on and tok == runId and hit and hit.Parent and tries < 80 and os.clock() - t0 < 8 do
			if type(keepGoing) == "function" and not keepGoing() then
				break
			end
			if ctx.pressMapButton(hit) then
				tries += 1
			end
			task.wait(math.max(BSI, PCD))
		end
	end)
end

ctx.startAutoFarmButtonSpam = function(map, runId, entries)
	if not map or not map.Parent then
		return
	end
	local spamKey = tostring(runId) .. ":" .. tostring(map)
	if ctx.cache.buttonSpamKey == spamKey then
		return
	end
	ctx.cache.buttonSpamKey = spamKey
	entries = type(entries) == "table" and entries or {}
	ctx.spawnLoop(function()
		local idx = 1
		while ctx.activeRun(map, runId) and ctx.inState("InGame") do
			ctx.mergeLocatorBtns(entries, map)
			if not ctx.buttonsDone() then
				local total = #entries
				local tried = 0
				local done = 0
				while total > 0 and tried < total and done < pressBudget do
					if idx > #entries then
						idx = 1
					end
					local entry = entries[idx]
					local hit = entry and entry.hit
					if hit and hit.Parent and hit:IsDescendantOf(map) then
						if ctx.entryReady(entry, map) then
							ctx.pressMapButton(hit)
							done += 1
						end
						idx += 1
					else
						table.remove(entries, idx)
						if idx > #entries then
							idx = 1
						end
					end
					tried += 1
				end
			end
			task.wait(BSI)
		end
		if ctx.cache.buttonSpamKey == spamKey then
			ctx.cache.buttonSpamKey = nil
		end
	end)
end

ctx.retroButtonsDone = function(entries, sent)
	entries = type(entries) == "table" and entries or {}
	sent = type(sent) == "table" and sent or {}
	local hasRetro = false
	for _, entry in entries do
		if entry and entry.retro then
			local hit = entry.hit
			if hit and hit.Parent then
				hasRetro = true
				if not sent[hit] then
					return false
				end
			end
		end
	end
	return hasRetro
end

ctx.getPassArg = function(force)
	if force then
		passKey = nil
	end
	if passKey ~= nil then
		return type(passKey) == "number" and -passKey or passKey
	end
	if not (PasskeyRemote and PasskeyRemote.Parent) then
		return nil
	end
	local ok, res = pcall(function()
		return PasskeyRemote:InvokeServer()
	end)
	if not ok or res == nil then
		return nil
	end
	passKey = res
	return type(res) == "number" and -res or res
end


ctx.dataSig = function(data)
	local st = data and data.stats
	if type(st) ~= "table" then
		return nil
	end
	local parts = {}
	for k, v in st do
		if type(v) ~= "table" and typeof(v) ~= "Instance" then
			parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
		end
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

ctx.cacheData = function(data)
	if type(data) == "table" and type(data.stats) == "table" then
		local sig = ctx.dataSig(data)
		pdata = data
		if data.dailyChallenges ~= nil and type(ctx.updateChallengePlan) == "function" then
			ctx.updateChallengePlan(data)
		end
		if sig then
			if sig ~= statsSig then
				lastFreshData = os.clock()
				if pendingSaveSig and sig ~= pendingSaveSig then
					pendingSaveSig = nil
				end
			end
			statsSig = sig
		end
		if type(ctx.paintStats) == "function" then
			ctx.paintStats()
		end
	end
end

ctx.cacheLocalData = function()
	if not LP then
		return
	end
	local data = LP:FindFirstChild("Data")
	if not data then
		return
	end
	local function val(n)
		local obj = data:FindFirstChild(n)
		return obj and obj:IsA("ValueBase") and obj.Value or nil
	end
	ctx.cacheData({
		stats = {
			level = val("Level"),
			xp = val("Experience"),
			coins = val("Coins"),
			gems = val("Amethysts"),
			rebirth = val("Rebirths"),
		},
	})
end

ctx.needXp = function(lv, rb)
	lv = tonumber(lv) or 0
	rb = tonumber(rb) or 0
	if FE2CalcLevelXP then
		local ok, xp = pcall(FE2CalcLevelXP, lv, rb)
		if ok and type(xp) == "number" then
			return xp
		end
	end
	if lv == 0 then
		return 1
	end
	local base = math.clamp(200 + (lv - 1) * 200, 1, 12000)
	return base + base * (math.clamp(rb, 0, 30) * 0.05)
end

ctx.paintStats = function()
	local st = pdata and pdata.stats
	if type(st) ~= "table" or not LP then
		return
	end
	local pg = LP:FindFirstChild("PlayerGui")
	local gg = pg and pg:FindFirstChild("GameGui")
	local hud = gg and gg:FindFirstChild("HUD")
	local main = hud and hud:FindFirstChild("Main")
	local gs = main and main:FindFirstChild("GameStats")
	local ui = gs and gs:FindFirstChild("Stats")
	if not ui then
		return
	end
	local lv = tonumber(st.level) or 0
	local rb = tonumber(st.rebirth) or 0
	local xp = tonumber(st.xp) or 0
	local req = ctx.needXp(lv, rb)
	if req <= 0 then
		req = 1
	end
	local rdy = lv >= 100 and rb < 30 and xp >= req
	local xs = ui:FindFirstChild("XPStats")
	if xs then
		local ic = ctx.ffc(xs, "Icon", false)
		local inf = ic and ic:FindFirstChild("Info")
		if inf then
			inf.Text = tostring(lv)
		end
		local xt = xs:FindFirstChild("XP")
		if xt then
			xt.Text = tostring(xp) .. "/" .. tostring(req) .. " XP"
		end
		local pb = ctx.ffc(xs, "Percentage", true)
		if pb then
			pb.Size = UDim2.new(math.clamp(xp / req, 0, 1), 0, 1, 0)
		end
		local reb = xs:FindFirstChild("Rebirth")
		if reb then
			reb.Visible = rb > 0
			local ri = reb:FindFirstChild("Info")
			if ri then
				ri.Text = "x" .. tostring(rb)
			end
		end
		xs.Visible = not rdy
	end
	local rbui = ui:FindFirstChild("Rebirth")
	if rbui then
		rbui.Visible = rdy
	end
	local ms = ui:FindFirstChild("MapStats")
	local mb = ms and ms:FindFirstChild("MapBar")
	if mb then
		local dm = tonumber(st.dailyMapsCompleted) or 0
		for i = 1, 10 do
			local m = mb:FindFirstChild("Map" .. i)
			if m then
				m.BackgroundTransparency = i <= dm and 0.2 or 0.7
			end
		end
	end
	local cur = ui:FindFirstChild("Currency")
	if cur then
		local ca = ctx.ffc(cur, "CoinAmt", true)
		local ga = ctx.ffc(cur, "GemAmt", true)
		local ct = ca and ctx.ffc(ca, "Amount", true)
		local gx = ga and ctx.ffc(ga, "Amount", true)
		if ct then
			ct.Text = tostring(st.coins or 0)
		end
		if gx then
			gx.Text = tostring(st.gems or 0)
		end
	end
end

ctx.canRebirth = function()
	local st = pdata and pdata.stats
	if type(st) ~= "table" then
		return nil
	end
	local lv = tonumber(st.level) or 0
	local rb = tonumber(st.rebirth) or 0
	local xp = tonumber(st.xp) or 0
	local req = ctx.needXp(lv, rb)
	if rb >= 30 or lv < 100 then
		return false
	end
	return req <= 0 or xp >= req
end

ctx.fireLoaded = function(key)
	for _, rem in LoadedMapRemotes do
		if rem and rem.Parent then
			pcall(function()
				if key ~= nil then
					rem:FireServer(key)
				else
					rem:FireServer()
				end
			end)
		end
	end
end

ctx.fireSurvived = function(key, tm)
	tm = tonumber(tm) or 100
	ctx.tmpHasSurvived = false
	for _, rem in SurvivedRemotes do
		if rem and rem.Parent then
			ctx.tmpHasSurvived = true
			break
		end
	end
	if not ctx.tmpHasSurvived and os.clock() >= (ctx.cache.surviveFindAt or 0) then
		ctx.addRemoteOnce(SurvivedRemotes, ctx.findRemoteNamed("Survived"))
		ctx.cache.surviveFindAt = os.clock() + 3
	end
	ctx.tmpSurvivedFired = false
	for _, rem in SurvivedRemotes do
		if rem and rem.Parent then
			if key ~= nil then
				ctx.tmpOk = pcall(function() rem:FireServer(key, tm) end)
				ctx.tmpSurvivedFired = ctx.tmpSurvivedFired or ctx.tmpOk
				ctx.tmpOk = pcall(function() rem:FireServer(key) end)
				ctx.tmpSurvivedFired = ctx.tmpSurvivedFired or ctx.tmpOk
			end
			ctx.tmpOk = pcall(function() rem:FireServer(tm) end)
			ctx.tmpSurvivedFired = ctx.tmpSurvivedFired or ctx.tmpOk
			ctx.tmpOk = pcall(function() rem:FireServer() end)
			ctx.tmpSurvivedFired = ctx.tmpSurvivedFired or ctx.tmpOk
		end
	end
	return ctx.tmpSurvivedFired
end

ctx.requestRoundStats = function()
	for _, rem in RoundStatsRemotes do
		if rem and rem.Parent then
			pcall(function()
				rem:FireServer()
			end)
		end
	end
end

ctx.requestPlayerData = function(force)
	local now = os.clock()
	if not force and now - lastData < DRI then
		return
	end
	lastData = now
	local key = ctx.getPassArg(false)
	if ItemDataFunction and ItemDataFunction.Parent then
		local ok, data, items = pcall(function()
			if key ~= nil then
				return ItemDataFunction:InvokeServer(key, LP, true)
			end
			return ItemDataFunction:InvokeServer(nil, LP, true)
		end)
		if ok then
			ctx.cacheData(data)
			if type(items) == "table" then
				ctx.cache.shopItems = items
			end
		end
	end
	for _, rem in ItemDataRemotes do
		if rem and rem.Parent then
			pcall(function()
				if key ~= nil then
					rem:FireServer(key, true)
				else
					rem:FireServer(nil, true)
				end
			end)
		end
	end
	for _, rem in PlayerDataRemotes do
		if rem and rem.Parent then
			pcall(function()
				rem:FireServer()
			end)
		end
	end
	ctx.cacheLocalData()
end

ctx.tryRebirth = function(force)
	if not (RebirthRemote and RebirthRemote.Parent) then
		return
	end
	local now = os.clock()
	local okRb = ctx.canRebirth()
	if okRb ~= true then
		return
	end
	local gap = RBI
	if not force and now - lastRb < gap then
		return
	end
	lastRb = now
	local key = ctx.getPassArg(false)
	pcall(function()
		if key ~= nil then
			RebirthRemote:FireServer(key)
		else
			RebirthRemote:FireServer()
		end
	end)
end

ctx.statPulse = function(force)
	local now = os.clock()
	if not force and now - lastStat < SRI then
		return
	end
	lastStat = now
	ctx.requestRoundStats()
	ctx.requestPlayerData(true)
	task.delay(0.5, function()
		if ctx.alive() and on then
			ctx.requestPlayerData(true)
			ctx.tryRebirth(true)
		end
	end)
end

ctx.statBurst = function()
	local now = os.clock()
	if now - lastBurst < 0.5 then
		return
	end
	lastBurst = now
	for _, d in RFD do
		task.delay(d, function()
			if ctx.alive() and on then
				ctx.requestRoundStats()
				ctx.requestPlayerData(true)
				ctx.tryRebirth(true)
			end
		end)
	end
end

ctx.flushStatsAfterSurvival = function()
	saveFlushTok += 1
	local id = saveFlushTok
	pendingSaveSig = statsSig or ""
	local started = os.clock()
	ctx.spawnLoop(function()
		while ctx.alive() and on and saveFlushTok == id and os.clock() - started < SFT do
			ctx.requestRoundStats()
			ctx.requestPlayerData(true)
			ctx.tryRebirth(true)
			if pendingSaveSig == nil and lastFreshData >= started then
				break
			end
			task.wait(SFI)
		end
		if ctx.alive() and on and saveFlushTok == id then
			ctx.requestRoundStats()
			ctx.requestPlayerData(true)
			ctx.tryRebirth(true)
		end
	end)
end

ctx.markSurvived = function(src)
	if survivedSeen then
		return
	end
	local now = os.clock()
	survivedSeen = true
	survivedAt = now
	roundState = "survived"
	tok += 1
	ctx.releaseRoot()
	ctx.statPulse(true)
	ctx.statBurst()
	ctx.flushStatsAfterSurvival()
	if src then
		ctx.note("Survived; refreshing stats")
	end
end

ctx.burstLoaded = function()
	local key = ctx.getPassArg(false)
	for _ = 1, LDB do
		if not (ctx.alive() and on) then
			return
		end
		ctx.fireLoaded(key)
		ctx.requestRoundStats()
		task.wait(LDI)
	end
end

ctx.startFarmRemotes = function()
	farmTok += 1
	local id = farmTok
	ctx.spawnLoop(function()
		local ka = 0
		local ra = 0
		while ctx.alive() and on and farmTok == id do
			local ok, err = xpcall(function()
				local now = os.clock()
				if now >= ka then
					ctx.getPassArg(true)
					ctx.requestPlayerData(false)
					ctx.tryRebirth(false)
					ka = now + 2
				end
				if now >= ra then
					ctx.requestRoundStats()
					ra = now + RSI
				end
			end, __traceback)
			if not ok then
				warn(err)
			end
			task.wait(FMI)
		end
	end)
end

ctx.startPassiveRemotes = function()
	ctx.spawnLoop(function()
		local ra = 0
		local la = 0
		local sa = 0
		local ka = 0
		local sk = nil
		while ctx.alive() do
			if ctx.isFEMGame() then
				task.wait(0.5)
				continue
			end
			local now = os.clock()
			local playing = on or autoChallenges
			local inRound = ctx.isRoundIngame()
			local doSurvive = ctx.opt.surviveLoopOn and ctx.support("survive") and inRound and not survivedSeen
			if doSurvive and now >= la then
				if now >= ka then
					sk = ctx.getPassArg(false)
					ka = now + 3
				end
				ctx.fireLoaded(sk)
				la = now + PLI
			end
			if doSurvive and now >= sa then
				if now >= ka then
					sk = ctx.getPassArg(false)
					ka = now + 3
				end
				ctx.fireSurvived(sk, 100)
				sa = now + PSI
			end
			if playing and now >= ra then
				ctx.requestRoundStats()
				ra = now + RSI
			end
			task.wait(PMW)
		end
	end)
end

for _, rem in LocatorRemotes do
	if rem then
		ctx.bind(rem.OnClientEvent:Connect(function(goal, hit, ui, nextHit)
			ctx.addLocatorBtn(hit or goal, nextHit or ui)
		end))
	end
end

for _, rem in RoundStatsRemotes do
	if rem then
		ctx.bind(rem.OnClientEvent:Connect(ctx.updateRoundStats))
		if rem.Parent then
			pcall(function()
				rem:FireServer()
			end)
		end
	end
end

for _, rem in PlayerDataRemotes do
	if rem and rem.Parent then
		ctx.bind(rem.OnClientEvent:Connect(ctx.cacheData))
	end
end

for _, rem in ItemDataRemotes do
	if rem and rem.Parent then
		ctx.bind(rem.OnClientEvent:Connect(function(data, items)
			ctx.cacheData(data)
			if type(items) == "table" then
				ctx.cache.shopItems = items
			end
		end))
	end
end

for _, rem in SurvivedRemotes do
	if rem and rem.Parent then
		ctx.bind(rem.OnClientEvent:Connect(function(ok)
			if ok == true or tostring(ok):lower() == "survived" then
				ctx.markSurvived("remote")
			end
		end))
	end
end

for _, rem in GameStateRemotes do
	if rem and rem.Parent then
		ctx.bind(rem.OnClientEvent:Connect(function(st)
			local state = tostring(st):lower()
			if state ~= "" and state ~= "nil" then
				roundState = state
			end
			if state == "ingame" then
				survivedSeen = false
			elseif state == "survived" then
				ctx.markSurvived("state")
			end
		end))
	end
end

ctx.cache.fe2RemoteBound = ctx.cache.fe2RemoteBound or setmetatable({}, { __mode = "k" })
ctx.cache.fe2RemoteRoot = nil
ctx.cache.fe2RemoteRootConn = nil

ctx.resolveFE2Remote = function(name, className)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local root = Rsp and Rsp:FindFirstChild("Remote")
	local found = root and (root:FindFirstChild(name) or root:FindFirstChild(name, true)) or nil
	if found and (not className or found:IsA(className)) then
		return found
	end
	return nil
end

ctx.bindLateFE2Remote = function(kind, rem)
	if not (rem and rem:IsA("RemoteEvent")) or ctx.cache.fe2RemoteBound[rem] then
		return
	end
	ctx.cache.fe2RemoteBound[rem] = true

	if kind == "locator" then
		ctx.bind(rem.OnClientEvent:Connect(function(goal, hit, ui, nextHit)
			ctx.addLocatorBtn(hit or goal, nextHit or ui)
		end))
	elseif kind == "round" then
		ctx.bind(rem.OnClientEvent:Connect(ctx.updateRoundStats))
		pcall(function()
			rem:FireServer()
		end)
	elseif kind == "playerData" then
		ctx.bind(rem.OnClientEvent:Connect(ctx.cacheData))
	elseif kind == "itemData" then
		ctx.bind(rem.OnClientEvent:Connect(function(data, items)
			ctx.cacheData(data)
			if type(items) == "table" then
				ctx.cache.shopItems = items
			end
		end))
	elseif kind == "survived" then
		ctx.bind(rem.OnClientEvent:Connect(function(ok)
			if ok == true or tostring(ok):lower() == "survived" then
				ctx.markSurvived("remote")
			end
		end))
	elseif kind == "gameState" then
		ctx.bind(rem.OnClientEvent:Connect(function(st)
			local state = tostring(st):lower()
			if state ~= "" and state ~= "nil" then
				roundState = state
			end
			if state == "ingame" then
				survivedSeen = false
			elseif state == "survived" then
				ctx.markSurvived("state")
			end
		end))
	end
end

ctx.refreshFE2RemoteRegistry = function()
	local function addOne(list, kind, rem)
		if not (rem and rem:IsA("RemoteEvent")) then
			return
		end
		for _, current in list do
			if current == rem then
				return
			end
		end
		list[#list + 1] = rem
		ctx.bindLateFE2Remote(kind, rem)
	end

	local function addGroup(list, kind, names)
		for _, name in names do
			addOne(list, kind, ctx.resolveFE2Remote(name, "RemoteEvent"))
		end
	end

	addGroup(PressRemotes, nil, { "PressedMapButton", "igzyswprgEbMOxwZWHUxvFWNJhDtaODb" })
	addGroup(LocatorRemotes, "locator", { "UpdGoalLocator", "FiIxfRCqDOTWRKHqFMoRjSaAxXOutMzD", "SetButtonLocator" })
	addGroup(RoundStatsRemotes, "round", { "UpdIngameStats", "flDEUOrLddFXZVDiezUpxyiHWduVnlEC", "UpdateGameInfo" })
	addGroup(LoadedMapRemotes, nil, { "LoadedMap" })
	addGroup(SurvivedRemotes, "survived", { "Survived" })
	addGroup(PlayerDataRemotes, "playerData", { "UpdPlayerData", "mbTUpXEtICXoMoBrBEoiHpRywCzJjtba" })
	addGroup(ItemDataRemotes, "itemData", { "ReqItemData", "jBRXdUHKhwduqDelrUCPdolYbvaFGFMi" })
	addGroup(GameStateRemotes, "gameState", { "UpdateGameState", "FBbJEWQDfbOPQZBNaWtXPmnKTDndEbbK" })
	addGroup(ChallengeRemotes.GetAirBubble, nil, { "GetAirBubble" })
	addGroup(ChallengeRemotes.SwimInLava, nil, { "SwimInLava", "fvgxdrskCQyGiyAbJXnVrzFRinSqigYN" })
	addGroup(ChallengeRemotes.RegeneratedAir, nil, { "RegeneratedAir", "ZdwUWbHbtYFphslKtWDPwBpPOrOQbGPZ" })
	addGroup(ChallengeRemotes.SlideCheck, nil, { "SlideCheck" })
	addGroup(ChallengeRemotes.Walljumped, nil, { "Walljumped", "cLtjGlpevadbSJSvVQMCvNicyzbFZMGj" })

	local remoteRoot = Rsp and Rsp:FindFirstChild("Remote")
	local challengeFolder = remoteRoot and remoteRoot:FindFirstChild("Challenges")
	local gameplayFolder = remoteRoot and remoteRoot:FindFirstChild("Gameplay")
	addOne(ChallengeRemotes.RideZipline, nil, challengeFolder and challengeFolder:FindFirstChild("RideZipline"))
	addOne(ZiplineRemotes.RideZipline, nil, remoteRoot and remoteRoot:FindFirstChild("RideZipline"))
	addOne(ZiplineRemotes.Zipline, nil, remoteRoot and remoteRoot:FindFirstChild("Zipline"))
	addOne(ZiplineRemotes.Zipline, nil, gameplayFolder and gameplayFolder:FindFirstChild("Zipline"))
	addOne(WalljumpRemotes.Walljump, nil, gameplayFolder and gameplayFolder:FindFirstChild("Walljump"))

	Lift = Lift or ctx.resolveFE2Remote("AddedWaiting", "RemoteEvent")
		or ctx.resolveFE2Remote("sTYfsJjxNdIpKgbXIuymAQiYcmAaORRN", "RemoteEvent")
		or ctx.resolveFE2Remote("dKgyIXnLdhwvSyEorkEWJJAkgUslGCtR", "RemoteEvent")
	PasskeyRemote = PasskeyRemote or ctx.resolveFE2Remote("ReqPasskey", "RemoteFunction")
	RebirthRemote = RebirthRemote or ctx.resolveFE2Remote("ReqRebirth", "RemoteEvent")
		or ctx.resolveFE2Remote("LxWowhVdggjbxLTozuicVKHltFbUuVUg", "RemoteEvent")
	ConfirmItemRemote = ConfirmItemRemote or ctx.resolveFE2Remote("ConfirmItem", "RemoteEvent")
		or ctx.resolveFE2Remote("IBHzeWzRcHyDJcPNXXfEkcXARFJrSvvt", "RemoteEvent")

	local passFolder = Rsp and Rsp:FindFirstChild("Remote")
	passFolder = passFolder and passFolder:FindFirstChild("Pass")
	if passFolder then
		PassReqSeasonData = PassReqSeasonData
			or passFolder:FindFirstChild("ReqSeasonData")
			or passFolder:FindFirstChild("wYXTxuCjheiXJfcizJPuPwrfonMOVMVJ")
		PassReqSeasonList = PassReqSeasonList
			or passFolder:FindFirstChild("ReqSeasonList")
			or passFolder:FindFirstChild("eumTfRpsBhpIbMhPbsgBhNWijGPZcWZZ")
	end
end

ctx.startFE2RemoteRegistry = function()
	for _, list in { LocatorRemotes, RoundStatsRemotes, PlayerDataRemotes, ItemDataRemotes, SurvivedRemotes, GameStateRemotes } do
		for _, rem in list do
			if rem and rem.Parent then
				ctx.cache.fe2RemoteBound[rem] = true
			end
		end
	end

	ctx.refreshFE2RemoteRegistry()
	local function bindRoot(root)
		if not root or ctx.cache.fe2RemoteRoot == root then
			return
		end
		ctx.cut(ctx.cache.fe2RemoteRootConn)
		ctx.cache.fe2RemoteRoot = root
		ctx.cache.fe2RemoteRootConn = root.DescendantAdded:Connect(function(obj)
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
				task.defer(ctx.refreshFE2RemoteRegistry)
			end
		end)
		ctx.bind(ctx.cache.fe2RemoteRootConn)
	end

	bindRoot(Rsp and Rsp:FindFirstChild("Remote"))
	if Rsp then
		ctx.bind(Rsp.ChildAdded:Connect(function(child)
			if child.Name == "Remote" then
				bindRoot(child)
				task.defer(ctx.refreshFE2RemoteRegistry)
			end
		end))
	end
end

ctx.startFE2RemoteRegistry()

if LP then
	ctx.bind(LP:GetAttributeChangedSignal("SurvivedRound"):Connect(function()
		if LP:GetAttribute("SurvivedRound") == true then
			ctx.markSurvived("attribute")
		elseif LP:GetAttribute("IsPlaying") == true then
			survivedSeen = false
			roundState = "ingame"
		end
	end))
	ctx.bind(LP:GetAttributeChangedSignal("IsPlaying"):Connect(function()
		if LP:GetAttribute("IsPlaying") == true and LP:GetAttribute("SurvivedRound") ~= true then
			survivedSeen = false
			roundState = "ingame"
		end
	end))
end

ctx.requestPlayerData(true)

ctx.restoreNc = function()
	for part, originalCanCollide in cTab do
		if part and part.Parent and type(originalCanCollide) == "boolean" then
			pcall(function()
				if part.CanCollide ~= originalCanCollide then
					part.CanCollide = originalCanCollide
				end
			end)
		end
	end
end

ctx.addNc = function(obj)
	if obj and obj:IsA("BasePart") and cTab[obj] == nil then
		local ok, originalCanCollide = pcall(function()
			return obj.CanCollide
		end)
		if ok then
			cTab[obj] = originalCanCollide
		end
	end
end

ctx.clrNc = function()
	ctx.cut(nCd1)
	ctx.cut(nCd2)
	nCd1 = nil
	nCd2 = nil
	ctx.restoreNc()
	cTab = {}
end

ctx.bindNc = function(c)
	ctx.clrNc()
	if not c then
		return
	end
	ctx.addNc(c)
	for _, d in ctx.descOf(c) do
		ctx.addNc(d)
	end
	nCd1 = c.DescendantAdded:Connect(function(d)
		ctx.addNc(d)
	end)
	nCd2 = c.DescendantRemoving:Connect(function(d)
		local originalCanCollide = cTab[d]
		if d and d:IsA("BasePart") and type(originalCanCollide) == "boolean" then
			pcall(function()
				if d.CanCollide ~= originalCanCollide then
					d.CanCollide = originalCanCollide
				end
			end)
		end
		cTab[d] = nil
	end)
end

ctx.setNc = function(v)
	ctx.cut(nCc)
	nCc = nil
	ctx.clrNc()
	if not v or not Run or not LP then
		return
	end
	ctx.bindNc(LP.Character)
	nCc = Run.PreSimulation:Connect(function()
		if not on then
			return
		end
		for part in cTab do
			if part and part.Parent then
				if part.CanCollide ~= false then
					part.CanCollide = false
				end
			else
				cTab[part] = nil
			end
		end
	end)
end

ctx.liftTarget = function()
	local lobby = Wsp and Wsp:FindFirstChild("Lobby")
	if not lobby then
		return nil
	end
	local play = lobby:FindFirstChild("PlayHere")
	if play then
		local best = nil
		for _, obj in ctx.descOf(play) do
			if obj:IsA("BasePart") then
				if obj:FindFirstChild("SurfaceGui") or not best then
					best = obj
				end
			end
		end
		if best then
			return best
		end
	end
	local mw = lobby:FindFirstChild("MapWaiting")
	local direct = mw and (mw:FindFirstChild("LiftTeleport", true) or mw:FindFirstChild("LiftCollision", true) or mw:FindFirstChild("Plate", true))
	if direct and direct:IsA("BasePart") then
		return direct
	end
	return nil
end

ctx.touchLift = function(part, r)
	if not (part and part.Parent and r and r.Parent) then
		return
	end
	if __exec.firetouchinterest ~= nil then
		pcall(__exec.firetouchinterest, r, part, 0)
		pcall(__exec.firetouchinterest, r, part, 1)
	end
end

ctx.pushLift = function()
	local r = select(1, ctx.rh(true))
	if not r then
		return
	end
	pcall(function()
		ctx.pivotRootTo(r.CFrame + Vector3.new(0, 5, 0), r)
	end)
	while ctx.alive() and on and not ctx.inState("InLift") do
		task.wait(0.1)
		local rr = select(1, ctx.rh(false))
		if not rr then
			continue
		end
		local part = ctx.liftTarget()
		if part then
			pcall(function()
				ctx.pivotRootTo(part.CFrame + Vector3.new(0, 3, 0), rr)
				rr.AssemblyLinearVelocity = Vector3.zero
			end)
			ctx.touchLift(part, rr)
		else
			rr.AssemblyLinearVelocity = LFG
		end
		ctx.mkPlat(rr)
	end
end

ctx.doLift = function()
	if not on then
		return
	end
	if Lift then
		pcall(function()
			Lift:FireServer()
		end)
	end
	ctx.spawnLoop(function()
		local ok, err = xpcall(ctx.pushLift, __traceback)
		if not ok then
			warn(err)
		end
	end)
end

ctx.antiVoid = function(getMap)
	ctx.cut(aVc)
	aVc = nil
	if not Run then
		return
	end
	aVc = Run.Heartbeat:Connect(function()
		if not on then
			return
		end
		local r = select(1, ctx.rh(false))
		if not r then
			return
		end

		local fy = ctx.voidY()
		local pos = r.Position
		local vel = Vector3.zero
		pcall(function()
			vel = r.AssemblyLinearVelocity
		end)

		local nearVoid = pos.Y <= fy + FDM
		local badFall = vel.Y < -VLM and pos.Y <= fy + FDM * 2

		if not nearVoid and not badFall then
			ctx.saveSafe(r)
			return
		end

		if nearVoid or badFall then
			ctx.limVel(r, nearVoid)
		end

		local map = nil
		local ok, res = pcall(getMap)
		if ok then
			map = res
		end

		local cf = ctx.safeMapCf(map, r)
		pcall(function()
			ctx.pivotRootTo(cf, r)
		end)
		ctx.limVel(r, true)
		ctx.mkPlat(r)

		if os.clock() - voidAt > 1 then
			voidAt = os.clock()
			ctx.note("Recovered from void")
		end
	end)
end

ctx.uiLabel = function(o, t)
	if not o then
		return
	end
	if type(o.setLabel) == "function" then
		pcall(function()
			o:setLabel(t)
		end)
	else
		pcall(function()
			o.Text = t
		end)
	end
end

ctx.uiColor = function(o, c)
	if not o then
		return
	end
	if type(o.modifyTheme) == "function" then
		pcall(function()
			o:modifyTheme({
				{ "IconButton", "BackgroundColor3", c },
				{ "IconOverlay", "BackgroundColor3", c },
			})
		end)
	else
		pcall(function()
			o.BackgroundColor3 = c
		end)
	end
end

ctx.setTopBtn = function(o, t, st, col)
	ctx.uiLabel(o, t)
	ctx.uiColor(o, col or (st and Color3.fromRGB(60, 130, 210) or Color3.fromRGB(70, 70, 70)))
end

ctx.setBtn = function()
	if not ctx.support("start") then
		ctx.setTopBtn(ctx.ui.startBtn or btn,"AutoFarm: BETA",false,Color3.fromRGB(120,120,120))
		return
	end
	ctx.setTopBtn(ctx.ui.startBtn or btn, on and "Stop AutoFarm" or "Start AutoFarm", on, on and Color3.fromRGB(180, 60, 60) or Color3.fromRGB(60, 180, 60))
end

ctx.setAuraBtn = function()
	ctx.setTopBtn(ctx.ui.auraBtn, auraOn and "Button Aura: ON" or "Button Aura: OFF", auraOn)
end

ctx.setDistModeBtn = function()
	ctx.setTopBtn(ctx.ui.distModeBtn, auraUseDistance and "Button Distance: ON" or "Button Distance: OFF", auraUseDistance)
end

ctx.setDistBtn = function()
	ctx.setTopBtn(ctx.ui.distBtn, "Aura Dist: " .. tostring(auraDist), false, Color3.fromRGB(55, 55, 55))
end

ctx.setBonusBtn = function()
	ctx.setTopBtn(ctx.ui.bonusBtn, autoCollectBonuses and "Collect Bonuses: ON" or "Collect Bonuses: OFF", autoCollectBonuses)
end

ctx.setChallengeBtn = function()
	ctx.setTopBtn(ctx.ui.chBtn, autoChallenges and "Challenge Manager: ON" or "Challenge Manager: OFF", autoChallenges)
end

ctx.setFloodBtn = function()
	ctx.setTopBtn(ctx.ui.floodBtn, ctx.opt.floodOn and "Custom Flood: ON" or "Custom Flood: OFF", ctx.opt.floodOn)
end

ctx.setPassBtn = function()
end

ctx.setPaidBtn = function()
	ctx.setTopBtn(ctx.ui.paidBtn, ctx.opt.paidOn and "Paid UI Locks: ON" or "Paid UI Locks: OFF", ctx.opt.paidOn)
end

ctx.setBuyCoinBtn = function()
	ctx.setTopBtn(ctx.ui.buyCoinBtn, ctx.opt.shopBusy and "Buying Shop Items..." or "Buy Coin Shop Items", ctx.opt.shopBusy, ctx.opt.shopBusy and Color3.fromRGB(155, 89, 182) or Color3.fromRGB(218, 165, 32))
end

ctx.setBuyGemBtn = function()
	ctx.setTopBtn(ctx.ui.buyGemBtn, ctx.opt.shopBusy and "Buying Shop Items..." or "Buy Gem Shop Items", ctx.opt.shopBusy, ctx.opt.shopBusy and Color3.fromRGB(155, 89, 182) or Color3.fromRGB(142, 68, 173))
end

ctx.setClipBtn = function()
	ctx.setTopBtn(ctx.ui.clipBtn, ctx.opt.clipOn and "Side-Clip Rollback: BLOCKED" or "Side-Clip Rollback: GAME", ctx.opt.clipOn)
end

ctx.setFpPartBtn = function()
	ctx.setTopBtn(ctx.ui.fpPartBtn, ctx.opt.fpPartOn and "First-Person FX: VISIBLE" or "First-Person FX: GAME", ctx.opt.fpPartOn)
end

ctx.setRescueBtn = function()
	ctx.setTopBtn(ctx.ui.rescueBtn, ctx.opt.rescueOn and "Rescue Visual: HIDDEN" or "Rescue Visual: GAME", ctx.opt.rescueOn)
end

ctx.setDevBtn = function()
	ctx.setTopBtn(ctx.ui.devBtn, ctx.opt.devOn and "DevTools: ON" or "DevTools: OFF", ctx.opt.devOn)
end

ctx.setWallBtn = function()
end

ctx.setSlidePhysBtn = function()
end

ctx.setZipBtn = function()
	local enabled = ctx.opt.zipAutoOn and ctx.opt.zipFastOn
	local label = ctx.opt.zipFastOn and ("Zip Speed: " .. tostring(ctx.opt.zipSpeed)) or "Zip Speed: OFF"
	if ctx.opt.zipFastOn and not ctx.opt.zipAutoOn then
		label ..= " (AUTO OFF)"
	end
	ctx.setTopBtn(ctx.ui.zipBtn, label, enabled)
end

ctx.setZipStopBtn = function()
	local enabled = ctx.opt.zipAutoOn and ctx.opt.zipStopOn
	local label = ctx.opt.zipStopOn and "Zip Stop Velocity: ON" or "Zip Stop Velocity: OFF"
	if ctx.opt.zipStopOn and not ctx.opt.zipAutoOn then
		label ..= " (AUTO OFF)"
	end
	ctx.setTopBtn(ctx.ui.zipStopBtn, label, enabled)
end

ctx.setZipAutoBtn = function()
	ctx.setTopBtn(ctx.ui.zipAutoBtn, ctx.opt.zipAutoOn and "Zip Auto Apply: ON" or "Zip Auto Apply: OFF", ctx.opt.zipAutoOn)
end

ctx.setInfAirBtn = function()
	ctx.setTopBtn(ctx.ui.infAirBtn, ctx.opt.infAirOn and "Inf Air: ON" or "Inf Air: OFF", ctx.opt.infAirOn)
end

ctx.setInfJumpBtn = function()
	ctx.setTopBtn(ctx.ui.infJumpBtn, ctx.opt.infJumpOn and "Inf Jump: ON" or "Inf Jump: OFF", ctx.opt.infJumpOn)
end

ctx.setClickTpBtn = function()
	ctx.setTopBtn(ctx.ui.clickTpBtn, ctx.opt.clickTpOn and "Click TP: ON" or "Click TP: OFF", ctx.opt.clickTpOn)
end

ctx.setFemVoteBtn = function()
	ctx.setTopBtn(ctx.ui.femVoteBtn, ctx.opt.femVoteOn and "FEM Auto Vote: ON" or "FEM Auto Vote: OFF", ctx.opt.femVoteOn)
end

ctx.setSurviveBtn = function()
	ctx.setTopBtn(ctx.ui.surviveBtn, ctx.opt.surviveLoopOn and "Survived Loop: ON" or "Survived Loop: OFF", ctx.opt.surviveLoopOn)
end

ctx.setOptionsOpen = function(open)
	optionsOpen = open and true or false
end

local mouseButtonFixHooks = setmetatable({}, { __mode = "k" })

ctx.tryDisconnect = function(conn)
	if conn and type(conn.Disconnect) == "function" then
		pcall(function()
			conn:Disconnect()
		end)
	end
end

ctx.MouseButtonFix = function(button, clickCallback, pressInput)
	if not button or type(clickCallback) ~= "function" then
		return { Connected = false, Disconnect = function() end }
	end

	local clickTimeThreshold = 0.45
	local moveThreshold = 10
	local mouseDownTime = 0
	local isPointerDown = false
	local startPosition = nil
	local maxMoveDistance = 0
	local connections = {}
	local disconnected = false
	local wantedInput = pressInput or Enum.UserInputType.MouseButton1
	local hookKey = tostring(wantedInput)
	local hooks = mouseButtonFixHooks[button]
	if type(hooks) ~= "table" then
		hooks = {}
		mouseButtonFixHooks[button] = hooks
	end
	local existing = hooks[hookKey]
	if existing then
		ctx.tryDisconnect(existing)
	end

	local state = {
		Connected = true,
	}

	local function disconnectAll()
		if disconnected then
			return
		end
		disconnected = true
		state.Connected = false
		for i = 1, #connections do
			ctx.tryDisconnect(connections[i])
			connections[i] = nil
		end
		if hooks[hookKey] == state then
			hooks[hookKey] = nil
		end
	end

	function state:Disconnect()
		disconnectAll()
	end

	hooks[hookKey] = state

	local function getSignal(obj, signalName)
		local ok, signal = pcall(function()
			return obj[signalName]
		end)
		if ok and signal then
			return signal
		end
		return nil
	end

	local function connectSignal(signal, fn)
		if disconnected or not signal then
			return false
		end
		local ok, conn = pcall(function()
			return signal:Connect(fn)
		end)
		if ok and conn then
			connections[#connections + 1] = conn
			return true
		end
		return false
	end

	local function isPressInput(inputType)
		if wantedInput == Enum.UserInputType.MouseButton1 then
			return inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch
		end
		return inputType == wantedInput
	end

	local function resetState()
		mouseDownTime = 0
		isPointerDown = false
		startPosition = nil
		maxMoveDistance = 0
	end

	local function beginPointer(input)
		if disconnected then
			return
		end
		isPointerDown = true
		mouseDownTime = tick()
		maxMoveDistance = 0
		local pos = input and input.Position
		startPosition = pos and Vector2.new(pos.X, pos.Y) or nil
	end

	local function endPointer()
		if disconnected then
			return
		end
		if not isPointerDown or mouseDownTime == 0 then
			resetState()
			return
		end
		local holdDuration = tick() - mouseDownTime
		local isClick = holdDuration < clickTimeThreshold and maxMoveDistance <= moveThreshold
		resetState()
		if isClick then
			clickCallback()
		end
	end

	local boundPress = false
	local isGuiButton = type(button.IsA) == "function" and button:IsA("GuiButton")
	if isGuiButton then
		local downName = wantedInput == Enum.UserInputType.MouseButton2 and "MouseButton2Down" or "MouseButton1Down"
		local upName = wantedInput == Enum.UserInputType.MouseButton2 and "MouseButton2Up" or "MouseButton1Up"
		local downBound = connectSignal(getSignal(button, downName), function()
			beginPointer(nil)
		end)
		local upBound = connectSignal(getSignal(button, upName), function()
			endPointer()
		end)
		boundPress = downBound and upBound
	end

	if not boundPress then
		local beganBound = connectSignal(getSignal(button, "InputBegan"), function(input)
			if input and isPressInput(input.UserInputType) then
				beginPointer(input)
			end
		end)
		local endedBound = connectSignal(getSignal(button, "InputEnded"), function(input)
			if input and isPressInput(input.UserInputType) then
				endPointer()
			end
		end)
		boundPress = beganBound and endedBound
	end

	connectSignal(getSignal(button, "InputChanged"), function(input)
		if not isPointerDown then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local pos = input.Position
		if not pos then
			return
		end
		if not startPosition then
			startPosition = Vector2.new(pos.X, pos.Y)
			return
		end
		local delta = (Vector2.new(pos.X, pos.Y) - startPosition).Magnitude
		if delta > maxMoveDistance then
			maxMoveDistance = delta
		end
	end)

	if not boundPress then
		disconnectAll()
		return state
	end

	connectSignal(getSignal(button, "AncestryChanged"), function(_, parent)
		if not parent then
			task.defer(disconnectAll)
		end
	end)
	connectSignal(getSignal(button, "Destroying"), disconnectAll)

	return state
end

local NAgui = {
	_dragState = {},
	_draggerCleanups = {},
}

ctx.NAgui_dragger = function(ui, dragui)
	if not ui then
		return { Connected = false, Disconnect = function() end }
	end
	dragui = dragui or ui

	local draggerId = tostring((ui.GetDebugId and ui:GetDebugId()) or ui)
	local oldCleanup = NAgui._draggerCleanups[draggerId]
	if type(oldCleanup) == "function" then
		pcall(oldCleanup)
	end

	local ds = NAgui._dragState
	local dragging = false
	local dragStart = nil
	local startPos = nil
	local cleaned = false
	local dragPointer = nil
	local pendingInput = nil
	local connections = {}
	local moveConn = nil
	local endConn = nil
	local stepConn = nil

	local state = {
		Connected = true,
	}

	local function addConn(conn)
		if conn then
			connections[#connections + 1] = conn
		end
		return conn
	end

	local function disconnectLiveInput()
		ctx.tryDisconnect(moveConn)
		ctx.tryDisconnect(endConn)
		ctx.tryDisconnect(stepConn)
		moveConn = nil
		endConn = nil
		stepConn = nil
		pendingInput = nil
	end

	local function stopDrag()
		dragging = false
		dragPointer = nil
		pendingInput = nil
		if ds.owner == ui then
			ds.owner = nil
			ds.input = nil
		end
		disconnectLiveInput()
	end

	local function cleanupDragger()
		if cleaned then
			return
		end
		cleaned = true
		state.Connected = false
		stopDrag()
		for i = 1, #connections do
			ctx.tryDisconnect(connections[i])
			connections[i] = nil
		end
		if NAgui._draggerCleanups[draggerId] == cleanupDragger then
			NAgui._draggerCleanups[draggerId] = nil
		end
	end

	function state:Disconnect()
		cleanupDragger()
	end

	NAgui._draggerCleanups[draggerId] = cleanupDragger

	local function getOrder(g)
		local z = 0
		pcall(function()
			z = g.ZIndex or 0
		end)
		local lc = g:FindFirstAncestorWhichIsA("LayerCollector")
		local d = 0
		if lc and lc:IsA("ScreenGui") then
			pcall(function()
				d = lc.DisplayOrder or 0
			end)
		end
		return d * 10000 + z
	end

	local function isTopMost(root, input)
		if not (Guis and input and input.Position) then
			return true
		end
		local pos = input.Position
		local list = nil
		local ok = pcall(function()
			list = Guis:GetGuiObjectsAtPosition(pos.X, pos.Y)
		end)
		if not ok or type(list) ~= "table" or #list == 0 then
			return true
		end
		local top = nil
		local topOrder = nil
		for _, g in list do
			if typeof(g) == "Instance" and g:IsA("GuiObject") then
				local order = getOrder(g)
				if not top or order > topOrder then
					top = g
					topOrder = order
				end
			end
		end
		if not top then
			return true
		end
		return top == root or top:IsDescendantOf(root)
	end

	local function getParentSize()
		local parent = ui.Parent
		if parent then
			local ok, size = pcall(function()
				return parent.AbsoluteSize
			end)
			if ok and size and size.X > 0 and size.Y > 0 then
				return size
			end
		end
		local cam = Wsp and Wsp.CurrentCamera
		if cam then
			return cam.ViewportSize
		end
		return Vector2.new(1920, 1080)
	end

	local function update(input)
		if not ui or not ui.Parent or not input or not dragStart or not startPos then
			return
		end
		local delta = input.Position - dragStart
		local screenSize = getParentSize()
		if not screenSize or screenSize.X <= 0 or screenSize.Y <= 0 then
			return
		end
		local newXScale = startPos.X.Scale + (startPos.X.Offset + delta.X) / screenSize.X
		local newYScale = startPos.Y.Scale + (startPos.Y.Offset + delta.Y) / screenSize.Y
		ui.Position = UDim2.new(newXScale, 0, newYScale, 0)
	end

	addConn(dragui.InputBegan:Connect(function(input)
		if cleaned then
			return
		end
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
			and (not ds.owner or ds.owner == ui)
			and isTopMost(dragui, input) then
			ds.owner = ui
			ds.input = input
			dragging = true
			dragPointer = input
			dragStart = input.Position
			startPos = ui.Position
			disconnectLiveInput()
			if Uis then
				moveConn = Uis.InputChanged:Connect(function(changedInput)
					if not dragging or ds.owner ~= ui then
						return
					end
					local inputType = changedInput.UserInputType
					if inputType == Enum.UserInputType.MouseMovement then
						pendingInput = changedInput
					elseif inputType == Enum.UserInputType.Touch and changedInput == dragPointer then
						pendingInput = changedInput
					end
				end)
				endConn = Uis.InputEnded:Connect(function(endedInput)
					if not dragging then
						return
					end
					local inputType = endedInput.UserInputType
					if inputType == Enum.UserInputType.MouseButton1 or (inputType == Enum.UserInputType.Touch and endedInput == dragPointer) then
						stopDrag()
					end
				end)
			end
			if Run then
				stepConn = Run.RenderStepped:Connect(function()
					local frameInput = pendingInput
					if not frameInput then
						return
					end
					pendingInput = nil
					if not dragging or ds.owner ~= ui then
						return
					end
					update(frameInput)
				end)
			end
		end
	end))

	addConn(ui.AncestryChanged:Connect(function(_, parent)
		if not parent then
			task.defer(cleanupDragger)
		end
	end))
	if ui.Destroying then
		addConn(ui.Destroying:Connect(cleanupDragger))
	end
	if dragui ~= ui then
		addConn(dragui.AncestryChanged:Connect(function(_, parent)
			if not parent then
				task.defer(cleanupDragger)
			end
		end))
		if dragui.Destroying then
			addConn(dragui.Destroying:Connect(cleanupDragger))
		end
	end

	pcall(function()
		ui.Active = true
	end)
	pcall(function()
		dragui.Active = true
	end)

	return state
end

ctx.toggle = function(v)
	if v and not ctx.support("start") then
		ctx.note("AutoFarm is currently not supported in FE2 Retro (BETA).")
		return false
	end
	on = v and true or false
	tok += 1
	cur = nil
	pressWin = 0
	pressCnt = 0
	ctx.clearLocators()
	survivedSeen = false
	ctx.setBtn()
	ctx.note(on and "Enabled" or "Disabled")
	ctx.setNc(on)
	farmTok += 1

	if not on then
		saveFlushTok += 1
		pendingSaveSig = nil
		ctx.releaseRoot()
		ctx.killPlat()
		return
	end

	ctx.startFarmRemotes()
	ctx.spawnLoop(ctx.burstLoaded)
	ctx.requestPlayerData(true)

	if ctx.inState("InGame") then
		ctx.note("Resuming current map")
		local m = ctx.curMap()
		if m and m.Parent then
			cur = m
			local id = tok
			ctx.spawnLoop(function()
				ctx.onMap(m, id)
			end)
		end
	else
		ctx.doLift()
	end
end

ctx.onChar = function(c)
	if not ctx.alive() then
		return
	end
	ctx.bindNc(c)
	ctx.hookZipStop(c)
	ctx.patchSideClip()
	ctx.patchFpParts()
	ctx.patchRescue()
	if ctx.opt.zipFastOn and ctx.opt.zipAutoOn then
		task.defer(ctx.reapplyZipSpeed)
	end
	if on then
		ctx.spawnLoop(function()
			if not Lift then
				return
			end
			for _ = 1, RRP do
				if not (ctx.alive() and on) then
					return
				end
				pcall(function()
					Lift:FireServer()
				end)
				task.wait(RRG)
			end
		end)
		ctx.spawnLoop(function()
			local ok, err = xpcall(ctx.pushLift, __traceback)
			if not ok then
				warn(err)
			end
		end)
	end
end

ctx.onMap = function(map, id)
	local hp
	local ok, err = xpcall(function()
		local r, h = ctx.rh(true)
		if not r or not h or not map or not map.Parent then
			return
		end
		safeCf = r.CFrame
		safeAt = os.clock()

		ctx.resetMapCache(map)
		local st = ctx.mapSettings(map)
		local nm = nil
		if st then
			local ok2, v = pcall(function()
				return st:GetAttribute("MapName")
			end)
			if ok2 then
				nm = v
			end
		end
		if not nm then
			nm = map.Name
		end

		survivedSeen = false
		ctx.note("Map Loaded! " .. tostring(nm))
		ctx.spawnLoop(ctx.burstLoaded)

		if not ctx.inState("InGame") then
			ctx.note("Skipping due to InGame == false.")
			cur = nil
			return
		end

		local btns = {}
		local ok2, res = pcall(ctx.scanBtns, map)
		if ok2 and type(res) == "table" then
			btns = res
		end
		ctx.mergeLocatorBtns(btns, map)
		ctx.startAutoFarmButtonSpam(map, id, btns)

		ctx.collectMapBonuses(map, r, true, true)

		ctx.note("Commencing Auto Farm")

		hp = h:GetPropertyChangedSignal("Health"):Connect(function()
			pcall(function()
				if h.Parent and h.Health < 1000 then
					h.Health = 1000
				end
			end)
		end)

		roundCur = nil
		roundTotal = nil
		roundLeft = nil
		roundState = nil
		for _, rem in RoundStatsRemotes do
			if rem and rem.Parent then
				pcall(function()
					rem:FireServer()
				end)
			end
		end
		local tr = 0
		local sent = {}
		local lastPress = {}
		local pressLoops = {}
		local lastExitPulse = 0
		local waitLocSeq = nil
		local waitLocAt = 0

		while ctx.activeRun(map, id) and ctx.inState("InGame") do
			task.wait(SCI)
			if not (ctx.activeRun(map, id) and ctx.inState("InGame")) then
				break
			end

			r, h = ctx.rh(false)
			if not r or not h then
				continue
			end

			pcall(function()
				h.Jump = true
			end)

			local ex = ctx.mapExit(map)
			ctx.mergeLocatorBtns(btns, map)
			local exitReady = ex and (ctx.buttonsDone() or (not ctx.isFE2CMGame() and ctx.allButtonsHandled(btns, map, sent)))
			if ctx.isRetroGame() then
				exitReady = ex and ctx.retroButtonsDone(btns, sent)
			end

			if waitLocSeq and locSeq ~= waitLocSeq then
				waitLocSeq = nil
			end

			local pressFirst = not exitReady
			if exitReady then
				for _, entry in btns do
					if entry.loc and entry.hit and entry.hit.Parent and locBtns[entry.hit] == entry then
						pressFirst = true
						break
					end
				end
			end

			if exitReady and not pressFirst and waitLocSeq and os.clock() - waitLocAt < LHW then
				ctx.releaseRoot(r)
				ctx.mkPlat(r)
				continue
			end

			if pressFirst then
				for _, entry in btns do
					if not ctx.activeRun(map, id) then
						break
					end

					local b = entry.src
					local hit = entry.hit
					local key = entry.loc and entry or hit
					local currentLoc = not entry.loc or locBtns[hit] == entry
					local canPress = entry.loc or ctx.entryReady(entry, map)
					if currentLoc and canPress and (not exitReady or entry.loc) and hit and hit.Parent then
						local ti = ctx.ffc(hit, "TouchInterest", true) or ctx.ffc(b, "TouchInterest", true)
						local gg = nil
						pcall(function()
							gg = (b and b:FindFirstChildWhichIsA("BillboardGui", true)) or hit:FindFirstChildWhichIsA("BillboardGui", true)
						end)
						if entry.loc or entry.retro or (ti and gg) then
							r, h = ctx.rh(false)
							if not r or not h then
								break
							end
							if not ctx.activeRun(map, id) then
								break
							end
							local fuse = ctx.isFuseBtn(b)
							pcall(function()
								r.Anchored = false
								ctx.pivotRootTo(CFrame.new(hit.Position), r)
								h:ChangeState(Enum.HumanoidStateType.Jumping)
								r.Velocity = JMP
							end)
							task.wait(TPD)
							if not ctx.activeRun(map, id) then
								ctx.releaseRoot()
								break
							end
							local now = os.clock()
							local pressedNow = false
							if entry.loc then
								if not lastPress[key] or now - lastPress[key] >= PCD then
									lastPress[key] = now
									pressedNow = ctx.pressMapButton(hit) == true
									waitLocSeq = entry.seq
									waitLocAt = now
								end
							else
								if not fuse and not pressLoops[key] then
									pressLoops[key] = true
									ctx.startPressLoop(hit, id, function()
										return ctx.activeRun(map, id) and ctx.inState("InGame") and not ctx.buttonsDone() and ctx.entryReady(entry, map)
									end)
								end
								pressedNow = ctx.pressMapButton(hit) == true
								if pressedNow then
									sent[key] = true
								end
							end
							if fuse then
								if pressedNow then
									ctx.moveFuseSafe(b, hit, r, function()
										return ctx.activeRun(map, id)
									end)
								else
									ctx.releaseRoot(r)
								end
							else
								pcall(function()
									ctx.pivotRootTo(CFrame.new(hit.Position + Vector3.new(0, ESY, 0)), r)
									r.Anchored = true
								end)
							end
							task.wait(BTD)
							ctx.releaseRoot(r)
							if not ctx.activeRun(map, id) then
								ctx.releaseRoot()
								break
							end
						end
					end
				end
			else
				if not ctx.activeRun(map, id) then
					break
				end
				pcall(function()
					r.Anchored = false
				end)
				if tr < EXM then
					tr += 1
					pcall(function()
						ctx.pivotRootTo(ex.CFrame, r)
						r.Velocity = EXP
					end)
					ctx.mkPlat(r)
					task.wait(TPD)
					if not ctx.activeRun(map, id) then
						ctx.releaseRoot()
						break
					end
					if (r.Position - ex.Position).Magnitude <= 5 then
						tr += 1
						ctx.fireSurvived(ctx.getPassArg(false), 100)
						local now = os.clock()
						if now - lastExitPulse >= 0.5 then
							lastExitPulse = now
							ctx.statPulse(false)
							ctx.statBurst()
							if pendingSaveSig == nil then
								ctx.flushStatsAfterSurvival()
							end
						end
					end
				else
					tr = 0
					ctx.mkPlat(r)
					task.wait(TPD)
					if not ctx.activeRun(map, id) then
						ctx.releaseRoot()
						break
					end
				end
			end
		end
	end, __traceback)

	ctx.cut(hp)

	if not ok then
		warn(err)
		ctx.note("Map handler error; continuing")
	end

	if not ctx.activeRun(map, id) then
		ctx.clearLocators()
		ctx.releaseRoot()
		return
	end

	local r = select(1, ctx.rh(false))
	if r then
		ctx.mkPlat(r)
	end

	if not (ctx.alive() and on) then
		return
	end

	ctx.note("Complete. Waiting for next map..")

	while ctx.alive() and on do
		task.wait(0.2)
		local m = ctx.curMap()
		local rr = select(1, ctx.rh(false))
		if rr then
			ctx.mkPlat(rr)
		end
		if m and m ~= map then
			ctx.clearLocators()
			break
		end
	end
end

ctx.curMap = function()
	if not MP or not MP.Parent then
		MP = Wsp and Wsp:FindFirstChild("Multiplayer") or nil
	end
	if ctx.liveChildOf(ctx.cache.curMap, MP) and (ctx.cache.curMap.Name == "Map" or ctx.cache.curMap.Name == "NewMap") then
		return ctx.cache.curMap
	end
	local now = os.clock()
	if now < (ctx.cache.curMapAt or 0) then
		return nil
	end
	ctx.cache.curMapAt = now + 0.1
	ctx.cache.curMap = MP and (MP:FindFirstChild("Map") or MP:FindFirstChild("NewMap")) or nil
	if ctx.cache.curMap then
		ctx.resetMapCache(ctx.cache.curMap)
	end
	return ctx.cache.curMap
end

ctx.rootPart = function()
	local c = ctx.chr(false)
	if not c then
		return nil
	end
	return c:FindFirstChild("HumanoidRootPart", true)
end

ctx.startButtonAura = function()
	auraTok += 1
	local id = auraTok
	ctx.spawnLoop(function()
		local map = nil
		local req = 0
		while ctx.alive() and auraTok == id do
			if not auraOn then
				task.wait(0.1)
				map = nil
				auraList = {}
				auraMap = nil
				continue
			end

			local m = ctx.curMap()
			if m ~= map then
				map = m
				auraList = {}
				auraMap = nil
			end

			local now = os.clock()
			if not ctx.isFEMGame() and now >= req then
				ctx.requestRoundStats()
				req = now + 0.75
			end

			if ctx.isFEMGame() and type(ctx.pressMapButton) == "function" then
				ctx.tmpRoot = select(1, ctx.rh(false))
				ctx.tmpHit = ctx.femLocatorHit()
				if ctx.tmpRoot and ctx.tmpHit and ctx.tmpHit.Parent then
					ctx.tmpDist = (ctx.tmpRoot.Position - ctx.tmpHit.Position).Magnitude
					if not auraUseDistance or ctx.tmpDist <= auraDist then
						ctx.pressMapButton(ctx.tmpHit)
					end
				end
			elseif map and ctx.isRoundIngame() and type(ctx.pressMapButton) == "function" then
				local entries, hasLoc = ctx.auraEntries(map)
				if #entries > 0 then
					ctx.pressAuraEntries(entries, map, not hasLoc)
				end
			end

			task.wait(ASI)
		end
	end)
end

ctx.addRemoteOnce = function(list, obj)
	if type(list) ~= "table" or not (obj and typeof(obj) == "Instance" and obj:IsA("RemoteEvent")) then
		return false
	end
	for _, old in list do
		if old == obj then
			return true
		end
	end
	list[#list + 1] = obj
	return true
end

ctx.findRemoteNamed = function(nm)
	if type(nm) ~= "string" or nm == "" then
		return nil
	end
	ctx.tmpCachedRemote = ctx.cache.remoteByName[nm]
	if ctx.tmpCachedRemote and ctx.tmpCachedRemote.Parent then
		return ctx.tmpCachedRemote
	end
	ctx.tmpRootRemote = Rsp and Rsp:FindFirstChild("Remote")
	ctx.tmpTestRemote = ctx.tmpRootRemote and ctx.tmpRootRemote:FindFirstChild("TEST")
	ctx.tmpFoundRemote = ctx.tmpTestRemote and ctx.tmpTestRemote:FindFirstChild(nm) or nil
	if not (ctx.tmpFoundRemote and ctx.tmpFoundRemote:IsA("RemoteEvent")) then
		ctx.tmpFoundRemote = ctx.tmpRootRemote and ctx.tmpRootRemote:FindFirstChild(nm, true) or nil
	end
	if not (ctx.tmpFoundRemote and ctx.tmpFoundRemote:IsA("RemoteEvent")) then
		pcall(function()
			for _, o in Rsp:QueryDescendants("Instance") do
				if o.Name == nm and o:IsA("RemoteEvent") then
					ctx.tmpFoundRemote = o
					break
				end
			end
		end)
	end
	if not (ctx.tmpFoundRemote and ctx.tmpFoundRemote:IsA("RemoteEvent")) then
		ctx.tmpScanFns = {}
		if __exec.getnilinstances then
			ctx.tmpScanFns[#ctx.tmpScanFns + 1] = __exec.getnilinstances
		end
		if __exec.getinstances then
			ctx.tmpScanFns[#ctx.tmpScanFns + 1] = __exec.getinstances
		end
		for _, fn in ctx.tmpScanFns do
			ctx.tmpOk, ctx.tmpList = pcall(fn)
			if ctx.tmpOk and type(ctx.tmpList) == "table" then
				for _, o in ctx.tmpList do
					if typeof(o) == "Instance" and o.Name == nm and o:IsA("RemoteEvent") then
						ctx.tmpFoundRemote = o
						break
					end
				end
			end
			if ctx.tmpFoundRemote then
				break
			end
		end
	end
	if ctx.tmpFoundRemote and ctx.tmpFoundRemote:IsA("RemoteEvent") then
		ctx.cache.remoteByName[nm] = ctx.tmpFoundRemote
		return ctx.tmpFoundRemote
	end
	return nil
end

ctx.fireChallenge = function(n, ...)
	local t = ChallengeRemotes[n]
	if type(t) ~= "table" then
		return false
	end
	local hasRemote = false
	for _, rem in t do
		if rem and rem.Parent then
			hasRemote = true
			break
		end
	end
	if not hasRemote then
		ctx.addRemoteOnce(t, ctx.findRemoteNamed(n))
	end
	local fired = false
	for _, rem in t do
		if rem and rem.Parent then
			local ok = pcall(function(...)
				rem:FireServer(...)
			end, ...)
			fired = fired or ok
		end
	end
	return fired
end

ctx.fireZipline = function(part)
	if not (part and part.Parent) then
		return false
	end
	local fired = ctx.fireChallenge("RideZipline", part)
	for _, rem in ZiplineRemotes.RideZipline do
		if rem and rem.Parent then
			local ok = pcall(function()
				rem:FireServer(part)
			end)
			fired = fired or ok
		end
	end
	for _, rem in ZiplineRemotes.Zipline do
		if rem and rem.Parent then
			local ok = pcall(function()
				rem:FireServer(part)
			end)
			fired = fired or ok
		end
	end
	return fired
end

ctx.wallData = function(wall, r, c)
	if not (wall and wall.Parent and wall:IsA("BasePart")) then
		return nil
	end
	r = r or select(1, ctx.rh(false))
	c = c or ctx.chr(false)
	local rp = r and r.Position or (wall.Position + wall.CFrame.LookVector * 4)
	local pos = wall.Position
	local norm = nil
	local dir = wall.Position - rp
	if dir.Magnitude > 0.05 and Wsp then
		local prm = RaycastParams.new()
		prm.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		if c then
			ex[#ex + 1] = c
		end
		if Wsp.CurrentCamera then
			ex[#ex + 1] = Wsp.CurrentCamera
		end
		prm.FilterDescendantsInstances = ex
		local ok, hit = pcall(function()
			return Wsp:Raycast(rp, dir.Unit * math.min(dir.Magnitude + 6, 12), prm)
		end)
		if ok and hit then
			local okPos, hitPos = pcall(function()
				return hit.Position
			end)
			local okNorm, hitNorm = pcall(function()
				return hit.Normal
			end)
			if okPos and hitPos then
				pos = hitPos
			end
			if okNorm and hitNorm then
				norm = hitNorm
			end
		end
	end
	if not norm then
		norm = rp - wall.Position
		norm = Vector3.new(norm.X, 0, norm.Z)
		if norm.Magnitude < 0.05 then
			norm = wall.CFrame.LookVector
		end
		norm = norm.Unit
	end
	local c0 = wall.CFrame:ToObjectSpace(CFrame.new(pos + norm * 0.5, pos + norm))
	return pos, norm, c0
end

ctx.fireWalljump = function(wall, c0)
	if not (wall and wall.Parent) then
		return false
	end
	local fired = false
	for _, rem in WalljumpRemotes.Walljump do
		if rem and rem.Parent then
			local ok = pcall(function()
				if c0 ~= nil then
					rem:FireServer(wall, c0)
				else
					rem:FireServer(wall)
				end
			end)
			fired = fired or ok
		end
	end
	fired = ctx.fireChallenge("Walljumped", wall) or fired
	return fired
end

ctx.releaseWalljump = function()
	local r, h, c = ctx.rh(false)
	for _, rem in WalljumpRemotes.Walljump do
		if rem and rem.Parent then
			pcall(function()
				rem:FireServer()
			end)
		end
	end
	if r and r.Parent then
		for _, ch in r:GetChildren() do
			if ch.ClassName == "ManualWeld" and (ch.Name == "WalljumpWeld_Live" or ch.Name == "WalljumpWeld_Server") then
				pcall(function()
					ch.Part0 = nil
					ch.Part1 = nil
					ch:Destroy()
				end)
			end
		end
	end
	if h then
		pcall(function()
			h.AutoRotate = true
			h:SetStateEnabled(Enum.HumanoidStateType.Running, true)
			h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			h:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, true)
			h:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
			h:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end
	local ps = LP and LP:FindFirstChild("PlayerScripts")
	local main = ps and ps:FindFirstChild("CL_MAIN_GameScript")
	local tv = main and main:FindFirstChild("ToggleVelocity")
	if tv and tv.Fire then
		pcall(function()
			tv:Fire(true)
		end)
	end
end

ctx.jumpOffWall = function(wall, norm)
	local r, h = ctx.rh(false)
	if not (r and r.Parent) then
		return
	end
	norm = norm or Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	if norm.Magnitude < 0.05 then
		norm = Vector3.new(0, 0, -1)
	end
	norm = norm.Unit
	local cfg = wall and wall:FindFirstChild("_Wall")
	local ang = 45
	if cfg then
		local a = cfg:GetAttribute("JumpAngle")
		if type(a) == "number" then
			ang = math.clamp(a, -90, 90)
		end
	end
	local sp = 70.71
	local cf = CFrame.new(Vector3.new(), norm)
	local lv = (cf * CFrame.Angles(math.rad(ang), 0, 0)).LookVector
	ctx.releaseWalljump()
	pcall(function()
		r.AssemblyLinearVelocity = Vector3.new(lv.X * sp, math.max(48, lv.Y * sp), lv.Z * sp)
		r.AssemblyAngularVelocity = Vector3.zero
		if h then
			h:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
end

ctx.dumpChallenges = function()
	return
end

ctx.addChallengeHit = function(list, obj)
	if obj and not list[obj] then
		list[obj] = true
	end
end

ctx.remChallengeHit = function(list, obj)
	if obj then
		list[obj] = nil
	end
end

ctx.clearChallengeIndex = function()
	chTok += 1
	for _, c in chCons do
		ctx.cut(c)
	end
	chCons = {}
	chIndex = { air = {}, wall = {}, zip = {}, slide = {} }
	chCache = chIndex
end

ctx.airHitbox = function(obj)
	if not obj then
		return nil
	end
	if obj.Name == "AirTank" then
		local hb = obj:FindFirstChild("Hitbox")
		if hb and hb:IsA("BasePart") then
			return hb
		end
	elseif obj:IsA("BasePart") and obj.Name == "Hitbox" and obj.Parent and obj.Parent.Name == "AirTank" then
		return obj
	end
	return nil
end

ctx.indexChallengeObj = function(obj)
	if not obj then
		return
	end
	local hb = ctx.airHitbox(obj)
	if hb then
		ctx.addChallengeHit(chIndex.air, hb)
	end
	if obj:IsA("BasePart") then
		if obj:FindFirstChild("_Wall") then
			ctx.addChallengeHit(chIndex.wall, obj)
		elseif obj.Name == "RopeStart" then
			ctx.addChallengeHit(chIndex.zip, obj)
		elseif obj.Name == "SlideBeam" then
			ctx.addChallengeHit(chIndex.slide, obj)
		end
	end
end

ctx.unindexChallengeObj = function(obj)
	if not obj then
		return
	end
	local hb = ctx.airHitbox(obj)
	if hb then
		ctx.remChallengeHit(chIndex.air, hb)
	end
	ctx.remChallengeHit(chIndex.air, obj)
	ctx.remChallengeHit(chIndex.wall, obj)
	ctx.remChallengeHit(chIndex.zip, obj)
	ctx.remChallengeHit(chIndex.slide, obj)
end

ctx.seedChallengeRoot = function(root, id)
	if not (root and root.Parent) then
		return
	end
	ctx.indexChallengeObj(root)
	local q = { root }
	local qi = 1
	local steps = 0
	while ctx.alive() and chTok == id and qi <= #q do
		local obj = q[qi]
		qi += 1
		if obj and obj.Parent then
			ctx.indexChallengeObj(obj)
			local ok, kids = pcall(obj.GetChildren, obj)
			if ok and type(kids) == "table" then
				for _, ch in kids do
					q[#q + 1] = ch
				end
			end
		end
		steps += 1
		if steps % 120 == 0 then
			task.wait()
		end
	end
end

ctx.bindChallengeRoot = function(root, id, seed)
	if not (root and root.Parent) then
		return
	end
	chCons[#chCons + 1] = root.DescendantAdded:Connect(function(obj)
		if chTok == id then
			ctx.indexChallengeObj(obj)
		end
	end)
	chCons[#chCons + 1] = root.DescendantRemoving:Connect(function(obj)
		if chTok == id then
			ctx.unindexChallengeObj(obj)
		end
	end)
	if seed ~= false then
		ctx.spawnLoop(function()
			ctx.seedChallengeRoot(root, id)
		end)
	end
end

ctx.ensureChallenges = function(map)
	if not (map and map.Parent) then
		if chMap ~= nil then
			chMap = nil
			ctx.clearChallengeIndex()
		end
		return false
	end
	if chMap == map then
		return true
	end
	chMap = map
	ctx.clearChallengeIndex()
	local id = chTok
	chSeen = setmetatable({}, { __mode = "k" })
	chWallSeen = setmetatable({}, { __mode = "k" })
	chZipSeen = setmetatable({}, { __mode = "k" })
	chSlideSeen = setmetatable({}, { __mode = "k" })
	chSlideAt = 0
	chWallAt = 0
	chZipAt = 0
	chAirAt = 0
	ctx.bindChallengeRoot(map, id, true)
	local deb = Wsp and Wsp:FindFirstChild("Debris")
	if deb then
		ctx.bindChallengeRoot(deb, id, false)
	end
	return true
end

ctx.listFromIndex = function(src, root)
	local out = {}
	local deb = Wsp and Wsp:FindFirstChild("Debris")
	for obj in src do
		if obj and obj.Parent and ((root and obj:IsDescendantOf(root)) or (deb and obj:IsDescendantOf(deb))) then
			out[#out + 1] = obj
		else
			src[obj] = nil
		end
	end
	return out
end

ctx.challengeHits = function(map)
	if not ctx.ensureChallenges(map) then
		return { air = {}, wall = {}, zip = {}, slide = {} }
	end
	return {
		air = ctx.listFromIndex(chIndex.air, map),
		wall = ctx.listFromIndex(chIndex.wall, map),
		zip = ctx.listFromIndex(chIndex.zip, map),
		slide = ctx.listFromIndex(chIndex.slide, map),
	}
end

ctx.feScript = function()
	local c = ctx.chr(false)
	if not c then
		return nil
	end
	local fe = c:FindFirstChild("FE2_Character")
	if fe then
		return fe
	end
	return nil
end

ctx.envOf = function(scr)
	if not scr then
		return nil
	end
	if __exec.getsenv then
		local ok, env = pcall(__exec.getsenv, scr)
		if ok and type(env) == "table" then
			return env
		end
	end
	return nil
end

ctx.gameEnv = function()
	if ctx.cache.gameEnv then
		return ctx.cache.gameEnv
	end
	local m = ctx.mainScript()
	ctx.cache.gameEnv = ctx.envOf(m)
	return ctx.cache.gameEnv
end

ctx.baseEnv = function()
	if ctx.cache.baseEnv ~= nil then
		return ctx.cache.baseEnv ~= false and ctx.cache.baseEnv or nil
	end
	if __exec.getfenv then
		local ok, env = pcall(__exec.getfenv)
		if ok and type(env) == "table" then
			ctx.cache.baseEnv = env
			return env
		end
	end
	ctx.cache.baseEnv = type(_G) == "table" and _G or false
	return ctx.cache.baseEnv ~= false and ctx.cache.baseEnv or nil
end

ctx.scriptGlobal = function(env, name)
	if type(env) == "table" then
		local v = rawget(env, name)
		if v ~= nil then
			return v
		end
		local g = rawget(env, "_G")
		if type(g) == "table" and rawget(g, name) ~= nil then
			return rawget(g, name)
		end
	end
	local b = ctx.baseEnv()
	if type(b) == "table" then
		if rawget(b, name) ~= nil then
			return rawget(b, name)
		end
		local g = rawget(b, "_G")
		if type(g) == "table" then
			return rawget(g, name)
		end
	end
	return nil
end

ctx.callScriptGlobal = function(env, name, ...)
	local fn = ctx.scriptGlobal(env, name)
	if type(fn) ~= "function" then
		return false
	end
	return pcall(fn, ...)
end

ctx.feEnv = function()
	ctx.tmpFeScript = ctx.feScript()
	return ctx.envOf(ctx.tmpFeScript)
end

ctx.feCall = function(name, ...)
	return ctx.callScriptGlobal(ctx.feEnv(), name, ...)
end

ctx.slidePts = function(bm, r)
	if not (bm and bm.Parent and bm:IsA("BasePart")) then
		return nil
	end
	local sx = bm.Size.X
	local sz = bm.Size.Z
	local ax = sx >= sz and bm.CFrame.RightVector or bm.CFrame.LookVector
	ax = Vector3.new(ax.X, 0, ax.Z)
	if ax.Magnitude < 0.05 then
		ax = r and Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) or Vector3.new(1, 0, 0)
	end
	ax = ax.Unit
	local len = math.max(sx, sz)
	local a = bm.Position - ax * math.max(8, len * 0.48)
	local b = bm.Position + ax * math.max(28, len * 0.48)
	local y = bm.Position.Y - math.max(2.25, bm.Size.Y * 0.5 + 1.75)
	return Vector3.new(a.X, y, a.Z), Vector3.new(b.X, y, b.Z), ax
end



ctx.getFeHitbox = function()
	local c = ctx.chr(false)
	if not c then
		return nil
	end
	local hb = c:FindFirstChild("FE2_Hitbox")
	if hb and hb:IsA("BasePart") then
		return hb
	end
	return nil
end



ctx.cache.challengePlan = ctx.cache.challengePlan or {
	known = false,
	active = true,
	all = true,
	air = true,
	lava = true,
	slide = true,
	wall = true,
	zip = true,
}

ctx.updateChallengePlan = function(data)
	ctx.tmpDaily = type(data) == "table" and data.dailyChallenges or nil
	if type(ctx.tmpDaily) ~= "table" then
		ctx.cache.challengePlan.known = false
		ctx.cache.challengePlan.active = true
		ctx.cache.challengePlan.all = true
		return
	end

	ctx.tmpTier = "standard"
	ctx.tmpStandard = ctx.tmpDaily.standard
	if type(ctx.tmpStandard) == "table" then
		ctx.tmpAllStandard = true
		for _, challenge in ctx.tmpStandard do
			if type(challenge)=="table" and challenge.completed~=true and (tonumber(challenge.amtCurrent) or 0)<(tonumber(challenge.amtRequired) or 1) then
				ctx.tmpAllStandard = false
				break
			end
		end
		if ctx.tmpAllStandard then
			ctx.tmpTier = "master"
		end
	end

	ctx.tmpRows = ctx.tmpDaily[ctx.tmpTier]
	if type(ctx.tmpRows) ~= "table" then
		ctx.cache.challengePlan.known = false
		ctx.cache.challengePlan.active = true
		ctx.cache.challengePlan.all = true
		return
	end

	ctx.tmpPlan = {
		known = true,
		active = false,
		all = false,
		air = false,
		lava = false,
		slide = false,
		wall = false,
		zip = false,
		premium = ctx.isLocalPremium(),
		premiumBlocked = false,
		tier = ctx.tmpTier,
		rows = {},
		rescue = false,
		page = false,
		explode = false,
		group = false,
	}

	for _, challenge in ctx.tmpRows do
		if type(challenge) == "table" then
			ctx.tmpRequired = tonumber(challenge.amtRequired) or 1
			ctx.tmpCurrent = tonumber(challenge.amtCurrent) or 0
			ctx.tmpPremiumChallenge = challenge.isPremium == true
			ctx.tmpPremiumAllowed = not ctx.tmpPremiumChallenge or ctx.tmpPlan.premium == true
			if challenge.completed ~= true and ctx.tmpCurrent < ctx.tmpRequired and ctx.tmpPremiumAllowed then
				ctx.tmpPlan.active = true
				local name=tostring(challenge.desc or challenge.name or "Challenge")
				ctx.tmpPlan.rows[#ctx.tmpPlan.rows+1]={name=name,current=ctx.tmpCurrent,required=ctx.tmpRequired}
				ctx.tmpDesc=string.lower(name)
				ctx.tmpMatched = false
				for key,word in {rescue="rescu",page="lost page",explode="explod",group="group button"} do
					if ctx.tmpDesc:find(word,1,true) then ctx.tmpPlan[key]=true;ctx.tmpMatched=true end
				end
				if string.find(ctx.tmpDesc, "air", 1, true) or string.find(ctx.tmpDesc, "bubble", 1, true) or string.find(ctx.tmpDesc, "tank", 1, true) or string.find(ctx.tmpDesc, "regenerat", 1, true) then
					ctx.tmpPlan.air = true
					ctx.tmpMatched = true
				end
				if string.find(ctx.tmpDesc, "lava", 1, true) or string.find(ctx.tmpDesc, "acid", 1, true) then
					ctx.tmpPlan.lava = true
					ctx.tmpMatched = true
				end
				if string.find(ctx.tmpDesc, "slide", 1, true) then
					ctx.tmpPlan.slide = true
					ctx.tmpMatched = true
				end
				if string.find(ctx.tmpDesc, "wall", 1, true) then
					ctx.tmpPlan.wall = true
					ctx.tmpMatched = true
				end
				if string.find(ctx.tmpDesc, "zip", 1, true) then
					ctx.tmpPlan.zip = true
					ctx.tmpMatched = true
				end
				if not ctx.tmpMatched then
					ctx.tmpPlan.other = true
				end
			elseif challenge.completed ~= true and ctx.tmpCurrent < ctx.tmpRequired and ctx.tmpPremiumChallenge then
				ctx.tmpPlan.premiumBlocked = true
			end
		end
	end

	ctx.cache.challengePlan = ctx.tmpPlan
end

ctx.refreshChallengeEligibility = function()
	if type(ctx.updateChallengePlan) == "function" then
		ctx.updateChallengePlan(pdata)
	end
end

if LP then
	pcall(function()
		ctx.bind(LP:GetPropertyChangedSignal("MembershipType"):Connect(ctx.refreshChallengeEligibility))
	end)
	pcall(function()
		ctx.bind(LP:GetPropertyChangedSignal("HasRobloxSubscription"):Connect(ctx.refreshChallengeEligibility))
	end)
end
if Plr and Plr.PlayerMembershipChanged then
	ctx.bind(Plr.PlayerMembershipChanged:Connect(function(player)
		if player == LP then
			ctx.refreshChallengeEligibility()
		end
	end))
end

ctx.challengeNeeded = function(kind)
	ctx.tmpPlan = ctx.cache.challengePlan
	if type(ctx.tmpPlan) ~= "table" or ctx.tmpPlan.known ~= true then
		return true
	end
	if ctx.tmpPlan.active ~= true then
		return false
	end
	return ctx.tmpPlan.all == true or ctx.tmpPlan[kind] == true
end

ctx.doChallenges = function(map)
	if not (autoChallenges and ctx.isRoundIngame() and map) then
		ctx.cache.challengeHint=nil
		return
	end
	local plan=ctx.cache.challengePlan
	if not (plan and plan.known and plan.active) then return end
	local r,h=ctx.rh(false)
	if not (r and r.Parent and h and h.Health>0) then return end
	local hits=ctx.challengeHits(map)
	local best,dist,kind=nil,math.huge,nil
	local function consider(obj,label)
		local part=ctx.anyPart(obj)
		if part and part.Parent then
			local d=(r.Position-part.Position).Magnitude
			if d<dist then best,dist,kind=part,d,label end
		end
	end
	for key,label in {air="Air tank",slide="Slide",wall="Wall jump",zip="Zipline"} do
		if plan[key] then
			for _,obj in hits[key] or {} do consider(obj,label) end
		end
	end
	if plan.rescue or plan.page then
		local bc=ctx.getBonuses(map)
		if bc then
			if plan.rescue then consider(bc.ct,"Escapee");ctx.takeBonus(bc.ct,r,false,"Got Escapee.",false) end
			if plan.page then consider(bc.pg,"Lost page");ctx.takeBonus(bc.pg,r,false,"Got Lost Page.",false) end
		end
	end
	if plan.explode or plan.group then
		for hit,entry in locBtns do
			if hit.Parent and hit:IsDescendantOf(map) then
				local src=entry.src or hit
				if plan.explode and ctx.isFuseBtn(src) then consider(hit,"Exploding button")
				elseif plan.group then
					local val=src:GetAttribute("GroupButton") or src:GetAttribute("IsGroupButton")
					if val==true then consider(hit,"Group button") end
				end
			end
		end
	end
	if plan.air then
		for _,obj in hits.air or {} do
			local part=ctx.anyPart(obj)
			if part and (r.Position-part.Position).Magnitude<=8 then ctx.takeBonus(part,r,false,"Air tank",false) end
		end
	end
	if plan.slide and h.FloorMaterial~=Enum.Material.Air and h.MoveDirection.Magnitude>0.1 and os.clock()-chSlideAt>4 then
		local fe=ctx.feScript()
		local slide=fe and fe:FindFirstChild("Slide")
		if slide and slide:IsA("BindableEvent") then
			local dir=h.MoveDirection
			for _,beam in hits.slide or {} do
				if beam:IsA("BasePart") and beam.Parent and beam.Name=="SlideBeam" and not chSlideSeen[beam] then
					local rel=beam.CFrame:PointToObjectSpace(r.Position+dir*4)
					local half=beam.Size*0.5
					if math.abs(rel.X)<=half.X+1.5 and math.abs(rel.Z)<=half.Z+1.5 and rel.Y<=half.Y and rel.Y>=-half.Y-5 then
						chSlideAt=os.clock()
						chSlideSeen[beam]=chSlideAt
						slide:Fire(nil,Enum.UserInputState.Begin,true)
						break
					end
				end
			end
		end
	end
	local hint=best and (kind.." nearby: "..math.floor(dist+0.5).." studs") or (plan.lava and "Lava swim challenge active" or nil)
	local old=ctx.cache.challengeHint
	if hint and (not old or old.map~=map or old.kind~=kind or os.clock()-old.at>20) then
		ctx.cache.challengeHint={map=map,kind=kind,at=os.clock()}
		ctx.note(hint)
	end
end

ctx.startChallenges = function()
	ctx.updateChallengePlan(pdata)
	ctx.spawnLoop(function()
		local prev,refreshAt=nil,0
		while ctx.alive() do
			if autoChallenges then
				if os.clock()>=refreshAt then
					refreshAt=os.clock()+2
					local main=ctx.mainScript()
					local ev=main and main:FindFirstChild("GetPlayerData")
					if ev and ev:IsA("BindableFunction") then
						local ok,data=pcall(ev.Invoke,ev)
						if ok and type(data)=="table" and type(data.dailyChallenges)=="table" then ctx.updateChallengePlan(data) end
					end
					local plan=ctx.cache.challengePlan
					if plan and plan.known then
						local rows={}
						for _,v in plan.rows or {} do rows[#rows+1]=v.name.." ("..v.current.."/"..v.required..")" end
						local progress=#rows>0 and table.concat(rows," | ") or "All eligible challenges complete"
						if progress~=prev then
							prev=progress
							ctx.note(progress)
						end
					end
				end
				ctx.doChallenges(ctx.curMap())
			else
				ctx.cache.challengeHint=nil
				prev=nil
			end
			task.wait(0.25)
		end
	end)
	ctx.spawnLoop(function()
		while ctx.alive() do
			if ctx.opt.infAirOn then ctx.fireRegenAir() end
			task.wait(1)
		end
	end)
end

ctx.startBonusCollector = function()
	ctx.spawnLoop(function()
		while ctx.alive() do
			if autoCollectBonuses and ctx.isRoundIngame() then
				local map = ctx.curMap()
				if map and map.Parent then
					local r = select(1, ctx.rh(false))
					ctx.collectMapBonuses(map, r, true)
				end
			end
			task.wait(0.3) -- Bonus collector loop interval
		end
	end)
end

ctx.floodPage = function()
	local pg = LP and LP:FindFirstChildOfClass("PlayerGui")
	local mg = pg and pg:FindFirstChild("MenuGui")
	local op = mg and mg:FindFirstChild("Options")
	local win = op and op:FindFirstChild("Window")
	local cont = win and win:FindFirstChild("Content")
	local pages = cont and cont:FindFirstChild("Pages")
	return pages and pages:FindFirstChild("CustomFloodColors") or nil
end

ctx.floodWaterScript = function()
	local ps = LP and LP:FindFirstChild("PlayerScripts")
	local misc = ps and ps:FindFirstChild("Misc")
	return misc and misc:FindFirstChild("CL_WaterColors") or nil
end

ctx.floodBind = function(obj, ev, fn)
	if not obj or ctx.cache.floodHooks[obj] then
		return
	end
	local sig = obj[ev]
	if not sig then
		return
	end
	ctx.cache.floodHooks[obj] = true
	ctx.bind(sig:Connect(fn))
end

ctx.floodCols = function()
	if not ctx.opt.floodRandom then
		return ctx.flood.floodColors
	end
	local cfg = Rsp and Rsp:FindFirstChild("Config")
	local rnd = cfg and cfg:FindFirstChild("RandomFloodColors")
	if not rnd then
		return ctx.flood.floodColors
	end
	local out = {}
	for k, v in ctx.flood.floodColors do
		local ok, c = pcall(function()
			return rnd:GetAttribute(k)
		end)
		out[k] = ok and typeof(c) == "Color3" and c or v
	end
	return out
end

ctx.floodSetProp = function(obj, prop, col)
	pcall(function()
		local old = obj[prop]
		local val = typeof(old) == "ColorSequence" and ColorSequence.new(col) or col
		local cache = ctx.cache.floodOld
		if not cache then cache = setmetatable({}, {__mode="k"});ctx.cache.floodOld=cache end
		local props = cache[obj]
		if not props then props={};cache[obj]=props end
		local rec = props[prop]
		if not rec then rec={base=old};props[prop]=rec
		elseif old~=rec.last then rec.base=old end
		if old~=val then obj[prop]=val end
		rec.last=val
	end)
end

ctx.floodVisual = function(col, obj)
	if not obj then
		return
	end
	if obj:IsA("BasePart") then
		ctx.floodSetProp(obj, "Color", col)
	elseif obj:IsA("Light") then
		ctx.floodSetProp(obj, "Color", col)
	elseif obj.ClassName == "Decal" then
		ctx.floodSetProp(obj, "Color3", col)
	elseif obj.ClassName == "Smoke" then
		ctx.floodSetProp(obj, "Color", col)
	elseif obj.ClassName == "Trail" or obj.ClassName == "ParticleEmitter" or obj.ClassName == "Beam" then
		ctx.floodSetProp(obj, "Color", col)
	elseif obj.ClassName == "Fire" then
		ctx.floodSetProp(obj, "Color", col)
		ctx.floodSetProp(obj, "SecondaryColor", col)
	elseif obj.ClassName == "Sparkles" then
		ctx.floodSetProp(obj, "SparklesColor", col)
	elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
		ctx.floodSetProp(obj, "ImageColor3", col)
	end
end

ctx.floodState = function(part)
	local st = "water"
	local val = part and part:FindFirstChild("WaterState")
	pcall(function()
		if val and type(val.Value) == "string" then
			st = string.lower(val.Value)
		end
	end)
	if ctx.flood.floodColors[st] then
		return st
	end
	local nm = string.lower(part and part.Name or "")
	if string.find(nm, "acid") then
		return "acid"
	elseif string.find(nm, "lava") then
		return "lava"
	end
	return "water"
end

ctx.floodRestore = function()
	local old = ctx.cache.floodOld
	if not old then return end
	for obj, props in old do
		if obj.Parent then
			for prop, rec in props do
				pcall(function()
					if obj[prop]==rec.last and obj[prop]~=rec.base then obj[prop]=rec.base end
				end)
			end
		end
	end
	ctx.cache.floodOld=nil
end

ctx.floodIndex = function(root)
	local idx=ctx.cache.floodIndex
	if idx and idx.root==root then return idx end
	if idx then
		for _,c in idx.cons do c:Disconnect() end
		for _,c in idx.watch do c:Disconnect() end
	end
	idx={root=root,water={},links={},cons={},watch={}}
	ctx.cache.floodIndex=idx
	local function add(obj)
		if obj:IsA("BasePart") and obj.Name:find("_Water",1,true) then idx.water[obj]=true
		elseif obj:IsA("ObjectValue") and obj.Name=="_LinkColor" then idx.links[obj]=true end
	end
	local function refresh()
		if idx.pending then return end
		idx.pending=true
		task.defer(function()
			idx.pending=false
			if ctx.alive() and ctx.cache.floodIndex==idx then ctx.floodApply(root) end
		end)
	end
	local function watch(obj)
		if obj:IsA("ValueBase") and (obj.Name=="WaterState" or idx.links[obj]) and not idx.watch[obj] then
			idx.watch[obj]=obj:GetPropertyChangedSignal("Value"):Connect(refresh)
		end
	end
	for _,obj in ctx.descOf(root) do add(obj);watch(obj) end
	idx.cons[1]=root.DescendantAdded:Connect(function(obj)
		add(obj);watch(obj)
		if idx.water[obj] or idx.links[obj] or obj.Name=="WaterState" or obj.Parent and (idx.water[obj.Parent] or obj.Parent:FindFirstChild("_LinkColor")) then refresh() end
	end)
	idx.cons[2]=root.DescendantRemoving:Connect(function(obj)
		idx.water[obj]=nil
		idx.links[obj]=nil
		if idx.watch[obj] then idx.watch[obj]:Disconnect();idx.watch[obj]=nil end
	end)
	return idx
end

ctx.floodApply = function(root)
	if not (ctx.opt.floodOn and ctx.opt.floodEnabled) then
		local idx=ctx.cache.floodIndex
		if idx then
			for _,c in idx.cons do c:Disconnect() end
			for _,c in idx.watch do c:Disconnect() end
			ctx.cache.floodIndex=nil
		end
		ctx.floodRestore()
		return
	end
	if not (root and root.Parent) then return end
	local idx=ctx.floodIndex(root)
	local cols=ctx.floodCols()
	for obj in idx.water do
		if obj.Parent then ctx.floodVisual(cols[ctx.floodState(obj)] or cols.water,obj) end
	end
	for obj in idx.links do
		if obj.Parent and obj.Value and obj.Value:IsA("BasePart") then
			local p=obj.Parent
			local col=obj.Value.Color
			ctx.floodVisual(col,p)
			for _,ch in ctx.descOf(p) do ctx.floodVisual(col,ch) end
		end
	end
end

ctx.floodSetHsv = function(key, nm, val)
	local h, s, v = ctx.flood.floodColors[key]:ToHSV()
	val = math.clamp(val, 0.01, 0.99)
	if nm == "Hue" then
		h = val
	elseif nm == "Saturation" then
		s = val
	elseif nm == "Value" then
		v = val
	end
	ctx.flood.floodColors[key] = Color3.fromHSV(h, s, v)
	ctx.floodPush()
end

ctx.floodStep = function(key, nm, dir)
	local h, s, v = ctx.flood.floodColors[key]:ToHSV()
	local cur = nm == "Hue" and h or nm == "Saturation" and s or v
	ctx.floodSetHsv(key, nm, cur + 0.06125 * dir)
end

ctx.floodUi = function()
	local page = ctx.floodPage()
	if not page then
		return
	end
	local buy = page:FindFirstChild("PurchaseGamepass")
	if buy then
		buy.Visible = false
		buy.Active = false
	end
	local tog = page:FindFirstChild("CustomToggle")
	if tog then
		tog.Text = ctx.opt.floodEnabled and "Enabled" or "Disabled"
		tog.BackgroundColor3 = ctx.opt.floodEnabled and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(24, 34, 44)
	end
	local rnd = page:FindFirstChild("MapRandomizer")
	if rnd then
		rnd.BackgroundColor3 = ctx.opt.floodRandom and Color3.fromRGB(46, 204, 113) or Color3.fromRGB(24, 34, 44)
	end
	local hsv = page:FindFirstChild("HSV_Container")
	if not hsv then
		return
	end
	for key, col in ctx.flood.floodColors do
		local box = hsv:FindFirstChild(key .. "_HSV")
		if box then
			pcall(function()
				local h, ss, vv = col:ToHSV()
				local dat = {
					{ n = "Hue", v = h },
					{ n = "Saturation", v = ss },
					{ n = "Value", v = vv },
				}
				for _, it in dat do
					local cn = it.n == "Saturation" and "Sat" or it.n == "Value" and "Val" or it.n
					local obj = box.Config[cn]
					obj.Info.Text = it.n .. ": " .. tostring(math.floor(it.v * 100 * 1.021) - 1) .. "%"
					local pos=UDim2.new(it.v,0,0.5,0)
					if obj.Bar.Graphic.Marker.Position~=pos then obj.Bar.Graphic.Marker.Position=pos end
				end
				if not box.Input.HexInput:IsFocused() then box.Input.HexInput.Text = "#" .. col:ToHex() end
				box.Preview.BackgroundColor3 = col
				box.Config.Val.Bar.Graphic.BackgroundColor3 = Color3.fromHSV(h, ss, 1)
				box.Config.Sat.Bar.Graphic.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				box.Config.Sat.Bar.Graphic.DarknessCover.BackgroundTransparency = vv
			end)
		end
	end
end

ctx.floodPush = function()
	local wc = ctx.floodWaterScript()
	local ev = wc and wc:FindFirstChild("UpdCustomColors")
	if ev and ev.Fire then
		pcall(function()
			ev:Fire(ctx.flood.floodColors, ctx.opt.floodOn and ctx.opt.floodEnabled, ctx.opt.floodRandom, "RGB")
		end)
	end
	ctx.floodUi()
	ctx.floodApply(ctx.curMap())
end

ctx.floodHookUi = function()
	local page = ctx.floodPage()
	if not page then
		return
	end
	ctx.floodUi()
	ctx.floodBind(page:FindFirstChild("CustomToggle"), "Activated", function()
		if not ctx.opt.floodOn then
			return
		end
		ctx.opt.floodEnabled = not ctx.opt.floodEnabled
		ctx.floodPush()
	end)
	ctx.floodBind(page:FindFirstChild("MapRandomizer"), "Activated", function()
		if not ctx.opt.floodOn then
			return
		end
		ctx.opt.floodRandom = not ctx.opt.floodRandom
		ctx.floodPush()
	end)
	local hsv = page:FindFirstChild("HSV_Container")
	if not hsv then
		return
	end
	local themes = {
		Classic = { water = Color3.fromRGB(13, 105, 172), acid = Color3.fromRGB(3, 252, 3), lava = Color3.fromRGB(252, 28, 3) },
		Realism = { water = Color3.fromRGB(152, 194, 219), acid = Color3.fromRGB(117, 17, 1), lava = Color3.fromRGB(213, 115, 61) },
		Vapor = { water = Color3.fromRGB(86, 3, 252), acid = Color3.fromRGB(252, 169, 3), lava = Color3.fromRGB(3, 252, 252) },
		Soda = { water = Color3.fromRGB(252, 169, 3), acid = Color3.fromRGB(252, 84, 126), lava = Color3.fromRGB(84, 84, 252) },
	}
	local th = hsv:FindFirstChild("Themes")
	local tc = th and th:FindFirstChild("ThemeContainer")
	if tc then
		for _, b in tc:GetChildren() do
			if b:IsA("GuiButton") then
				ctx.floodBind(b, "Activated", function()
					local dat = themes[b.Text]
					if not dat then
						return
					end
					for k, v in dat do
						ctx.flood.floodColors[k] = v
					end
					ctx.floodPush()
				end)
			end
		end
	end
	for key in ctx.flood.floodColors do
		local box = hsv:FindFirstChild(key .. "_HSV")
		if box then
			local hex = box:FindFirstChild("Input") and box.Input:FindFirstChild("HexInput")
			ctx.floodBind(hex, "FocusLost", function()
				local ok, c = pcall(function()
					return Color3.fromHex(hex.Text)
				end)
				if ok and typeof(c) == "Color3" then
					ctx.flood.floodColors[key] = c
				end
				ctx.floodPush()
			end)
			for _, sp in {
				{ n = "Hue" },
				{ n = "Saturation" },
				{ n = "Value" },
			} do
				local cn = sp.n == "Saturation" and "Sat" or sp.n == "Value" and "Val" or sp.n
				local row = box.Config and box.Config:FindFirstChild(cn)
				local bar = row and row:FindFirstChild("Bar")
				local gr = bar and bar:FindFirstChild("Graphic")
				ctx.floodBind(bar and bar:FindFirstChild("Less"), "Activated", function()
					ctx.floodStep(key, sp.n, -1)
				end)
				ctx.floodBind(bar and bar:FindFirstChild("More"), "Activated", function()
					ctx.floodStep(key, sp.n, 1)
				end)
				ctx.floodBind(gr, "MouseButton1Down", function(x)
					if type(x) ~= "number" or gr.AbsoluteSize.X <= 0 then
						return
					end
					ctx.floodSetHsv(key, sp.n, (x - gr.AbsolutePosition.X) / gr.AbsoluteSize.X)
				end)
			end
		end
	end
end

ctx.startFloodColors = function()
	if not ctx.support("flood") then
		return
	end
	ctx.cache.floodTok += 1
	local id = ctx.cache.floodTok
	local rmt = Rsp and Rsp:FindFirstChild("Remote")
	local tw = rmt and rmt:FindFirstChild("TweenWaterColor")
	if tw and tw:IsA("RemoteEvent") then
		ctx.bind(tw.OnClientEvent:Connect(function(part)
			if ctx.opt.floodOn and part then
				task.defer(function()
					ctx.floodApply(ctx.curMap() or part.Parent)
				end)
			end
		end))
	end
	ctx.spawnLoop(function()
		local uiAt = 0
		local lastMap = nil
		while ctx.alive() and ctx.cache.floodTok == id do
			if ctx.opt.floodOn then
				local now = os.clock()
				if now >= uiAt then
					ctx.floodHookUi()
					uiAt = now + 3
				end
				local map = ctx.curMap()
				if map ~= lastMap then
					lastMap = map
					if map then ctx.floodApply(map)
					else
						local idx=ctx.cache.floodIndex
						if idx then for _,c in idx.cons do c:Disconnect() end;for _,c in idx.watch do c:Disconnect() end;ctx.cache.floodIndex=nil end
						ctx.floodRestore()
					end
				end
			end
			task.wait(1.5)
		end
	end)
end

ctx.pg = function()
	return LP and LP:FindFirstChildOfClass("PlayerGui") or nil
end

ctx.uiSet = function(obj, prop, val)
	if not obj then
		return
	end
	pcall(function()
		obj[prop] = val
	end)
end

ctx.uiHide = function(obj)
	ctx.uiSet(obj, "Visible", false)
	ctx.uiSet(obj, "Active", false)
end

ctx.uiEach = function(root, fn)
	if not (root and type(fn) == "function") then
		return
	end
	fn(root)
	for _, obj in ctx.descOf(root) do
		fn(obj)
	end
end

ctx.uiBind = function(obj, ev, tag, fn)
	if not (obj and type(fn) == "function") then
		return
	end
	local h = ctx.cache.uiHooks[obj]
	if type(h) ~= "table" then
		h = {}
		ctx.cache.uiHooks[obj] = h
	end
	local k = tostring(ev) .. tostring(tag)
	if h[k] then
		return
	end
	local sig = obj[ev]
	if not sig then
		return
	end
	h[k] = true
	ctx.bind(sig:Connect(fn))
end

ctx.dataLib = function()
	local mods = Rsp and Rsp:FindFirstChild("Modules")
	local sh = mods and mods:FindFirstChild("Shared")
	local m = sh and sh:FindFirstChild("FE2DataLibrary")
	if m and type(require) == "function" then
		local ok, lib = pcall(require, m)
		if ok and type(lib) == "table" then
			return lib
		end
	end
end


ctx.shopItemList = function()
	local dl = ctx.dataLib()
	if dl and type(dl.ItemData) == "table" then
		ctx.cache.shopItems = dl.ItemData
		return ctx.cache.shopItems, dl
	end
	if type(ctx.cache.shopItems) == "table" then
		return ctx.cache.shopItems, dl
	end
	ctx.requestPlayerData(true)
	local st = os.clock()
	repeat
		dl = ctx.dataLib()
		if dl and type(dl.ItemData) == "table" then
			ctx.cache.shopItems = dl.ItemData
			return ctx.cache.shopItems, dl
		end
		if type(ctx.cache.shopItems) == "table" then
			return ctx.cache.shopItems, dl
		end
		task.wait(0.05)
	until os.clock() - st > 3 or not ctx.alive()
	return ctx.cache.shopItems, dl
end

ctx.ownedItems = function()
	local out = {}
	local inv = type(pdata) == "table" and pdata.inventory or nil
	if type(inv) == "table" then
		for _, id in inv do
			local n = tonumber(id) or id
			out[n] = true
		end
	end
	return out
end

ctx.shopBuyIds = function(cur)
	local list = ctx.shopItemList()
	local ids = {}
	local seen = {}
	local owned = ctx.ownedItems()
	cur = tonumber(cur)
	if type(list) ~= "table" then
		return ids
	end
	for _, it in list do
		if type(it) == "table" then
			local id = tonumber(it.ID)
			local cat = tostring(it.catagory or "")
			local cc = tonumber(it.currency)
			if id and cc == cur and not seen[id] and not owned[id] and it.notForSale ~= true and cat ~= "Currency" and cat ~= "Gamepasses" and cat ~= "UGC" then
				seen[id] = true
				ids[#ids + 1] = id
			end
		end
	end
	return ids
end

ctx.buyShopCurrency = function(cur)
	if ctx.isFEMGame() then
		return ctx.buyFemShopCurrency(cur)
	end
	if ctx.opt.shopBusy then
		return
	end
	ctx.opt.shopBusy = true
	ctx.setBuyCoinBtn()
	ctx.setBuyGemBtn()
	local name = cur == 1 and "gem" or "coin"
	local function done(msg)
		ctx.opt.shopBusy = false
		ctx.setBuyCoinBtn()
		ctx.setBuyGemBtn()
		if msg then
			ctx.note(msg)
		end
	end

	if not (ConfirmItemRemote and ConfirmItemRemote.Parent) then
		done("ConfirmItem remote not found.")
		return
	end
	local key = ctx.getPassArg(false)
	if key == nil then
		done("Passkey not ready.")
		return
	end
	ctx.requestPlayerData(true)
	local ids = ctx.shopBuyIds(cur)
	if #ids < 1 then
		done("No " .. name .. " shop items found.")
		return
	end
	for _, id in ids do
		pcall(function()
			ConfirmItemRemote:FireServer(key, id)
		end)
		task.wait(0.08)
	end
	pcall(function()
		ConfirmItemRemote:FireServer(key, -1)
	end)
	ctx.requestPlayerData(true)
	done(("Sent %d %s shop purchase%s"):format(#ids, name, #ids == 1 and "" or "s"))
end


ctx.isFxObj = function(o)
	return o and (o:IsA("ParticleEmitter") or o:IsA("Beam") or o:IsA("Trail") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles"))
end

ctx.feManagers = ctx.feManagers or {}
ctx.feManagers.sideClip = ctx.feManagers.sideClip or {
	original = setmetatable({}, { __mode = "k" }),
	watches = setmetatable({}, { __mode = "k" }),
}
ctx.feManagers.firstPersonFx = ctx.feManagers.firstPersonFx or {
	scriptOriginal = setmetatable({}, { __mode = "k" }),
	fxOriginal = setmetatable({}, { __mode = "k" }),
	fxWatches = setmetatable({}, { __mode = "k" }),
}
ctx.feManagers.rescue = ctx.feManagers.rescue or {
	scriptOriginal = setmetatable({}, { __mode = "k" }),
	original = setmetatable({}, { __mode = "k" }),
	watches = setmetatable({}, { __mode = "k" }),
	camera = nil,
	cameraCons = {},
}
ctx.cache.feOptionChar = nil
ctx.cache.feOptionCharCons = ctx.cache.feOptionCharCons or {}
ctx.cache.feOptionStarted = ctx.cache.feOptionStarted or false

ctx.feManagerSet = function(obj, prop, value)
	if not obj then
		return false
	end
	ctx.tmpSetOk = pcall(function()
		if obj[prop] ~= value then
			obj[prop] = value
		end
	end)
	return ctx.tmpSetOk
end

ctx.currentZipState = function()
	if ctx.cache.zipStateSource == "bindable" and ctx.cache.zipEventKnown then
		return ctx.opt.zipActive == true
	end
	if ctx.cache.zipStateSource == "attribute" and LP then
		local ok, value = pcall(function()
			return LP:GetAttribute("Ziplining") == true
		end)
		if ok then
			return value
		end
	end
	ctx.tmpZipState = ctx.opt.zipActive == true
	if LP then
		pcall(function()
			ctx.tmpZipState = ctx.tmpZipState or LP:GetAttribute("Ziplining") == true
		end)
	end
	return ctx.tmpZipState == true
end

ctx.watchSideClipScript = function(scr)
	if not (scr and scr:IsA("LocalScript")) or ctx.feManagers.sideClip.watches[scr] then
		return
	end
	ctx.tmpCons = {}
	ctx.feManagers.sideClip.watches[scr] = ctx.tmpCons
	ctx.tmpCons[#ctx.tmpCons + 1] = scr:GetPropertyChangedSignal("Disabled"):Connect(function()
		if ctx.opt.clipOn and scr.Parent and scr.Disabled ~= true then
			ctx.feManagerSet(scr, "Disabled", true)
		end
	end)
	ctx.tmpCons[#ctx.tmpCons + 1] = scr.ChildAdded:Connect(function(child)
		if child.Name == "Ziplining" then
			task.defer(ctx.patchSideClip)
			task.defer(ctx.hookZipStop, scr.Parent)
		end
	end)
	ctx.tmpCons[#ctx.tmpCons + 1] = scr.Destroying:Once(function()
		ctx.clearCons(ctx.feManagers.sideClip.watches[scr])
		ctx.feManagers.sideClip.watches[scr] = nil
		ctx.feManagers.sideClip.original[scr] = nil
	end)
end

ctx.patchSideClip = function()
	ctx.tmpChar = ctx.chr(false)
	ctx.tmpScript = ctx.tmpChar and ctx.tmpChar:FindFirstChild("CL_AntiSideClip")
	if not (ctx.tmpScript and ctx.tmpScript:IsA("LocalScript")) then
		return false
	end
	if ctx.feManagers.sideClip.original[ctx.tmpScript] == nil then
		ctx.feManagers.sideClip.original[ctx.tmpScript] = ctx.tmpScript.Disabled
	end
	ctx.watchSideClipScript(ctx.tmpScript)
	ctx.tmpBlock = ctx.opt.clipOn == true
	ctx.feManagerSet(ctx.tmpScript, "Disabled", ctx.tmpBlock and true or ctx.feManagers.sideClip.original[ctx.tmpScript])
	ctx.tmpZipEvent = ctx.tmpScript:FindFirstChild("Ziplining")
	if ctx.tmpZipEvent and ctx.tmpZipEvent:IsA("BindableEvent") and not ctx.tmpBlock then
		pcall(function()
			ctx.tmpZipEvent:Fire(ctx.currentZipState())
		end)
	end
	return true
end

ctx.watchFirstPersonFx = function(obj)
	if not (ctx.isFxObj(obj) and obj.Parent) then
		return
	end
	if ctx.feManagers.firstPersonFx.fxOriginal[obj] == nil then
		ctx.feManagers.firstPersonFx.fxOriginal[obj] = obj.Enabled
	end
	if not ctx.feManagers.firstPersonFx.fxWatches[obj] then
		ctx.tmpCons = {}
		ctx.feManagers.firstPersonFx.fxWatches[obj] = ctx.tmpCons
		ctx.tmpCons[#ctx.tmpCons + 1] = obj:GetPropertyChangedSignal("Enabled"):Connect(function()
			if ctx.opt.fpPartOn and obj.Parent and obj.Enabled ~= true then
				ctx.feManagerSet(obj, "Enabled", true)
			end
		end)
		ctx.tmpCons[#ctx.tmpCons + 1] = obj.Destroying:Once(function()
			ctx.clearCons(ctx.feManagers.firstPersonFx.fxWatches[obj])
			ctx.feManagers.firstPersonFx.fxWatches[obj] = nil
			ctx.feManagers.firstPersonFx.fxOriginal[obj] = nil
		end)
	end
	if ctx.opt.fpPartOn then
		ctx.feManagerSet(obj, "Enabled", true)
	end
end

ctx.restoreFirstPersonFx = function()
	for obj, original in ctx.feManagers.firstPersonFx.fxOriginal do
		if obj and obj.Parent then
			ctx.feManagerSet(obj, "Enabled", original)
		end
	end
	for obj, cons in ctx.feManagers.firstPersonFx.fxWatches do
		ctx.clearCons(cons)
		ctx.feManagers.firstPersonFx.fxWatches[obj] = nil
	end
	ctx.feManagers.firstPersonFx.fxOriginal = setmetatable({}, { __mode = "k" })
	ctx.feManagers.firstPersonFx.fxWatches = setmetatable({}, { __mode = "k" })
	for scr, original in ctx.feManagers.firstPersonFx.scriptOriginal do
		if scr and scr.Parent then
			ctx.feManagerSet(scr, "Disabled", original)
		end
	end
end

ctx.patchFpParts = function()
	ctx.tmpChar = ctx.chr(false)
	if not ctx.tmpChar then
		return false
	end
	ctx.tmpManager = ctx.tmpChar:FindFirstChild("CL_FirstPerson_ParticleManager")
	if ctx.tmpManager and ctx.tmpManager:IsA("LocalScript") then
		if ctx.feManagers.firstPersonFx.scriptOriginal[ctx.tmpManager] == nil then
			ctx.feManagers.firstPersonFx.scriptOriginal[ctx.tmpManager] = ctx.tmpManager.Disabled
		end
		ctx.feManagerSet(ctx.tmpManager, "Disabled", ctx.opt.fpPartOn and true or ctx.feManagers.firstPersonFx.scriptOriginal[ctx.tmpManager])
	end
	if not ctx.opt.fpPartOn then
		ctx.restoreFirstPersonFx()
		return true
	end
	for _, obj in ctx.descOf(ctx.tmpChar) do
		if ctx.isFxObj(obj) then
			ctx.watchFirstPersonFx(obj)
		end
	end
	return true
end

ctx.isRescueVisual = function(obj)
	ctx.tmpCam = Wsp and Wsp.CurrentCamera
	if not (obj and ctx.tmpCam and obj:IsDescendantOf(ctx.tmpCam)) then
		return false
	end
	ctx.tmpParent = obj
	while ctx.tmpParent and ctx.tmpParent ~= ctx.tmpCam do
		if ctx.tmpParent:IsA("Model") and ctx.tmpParent.Name == "NPC" then
			return true
		end
		ctx.tmpParent = ctx.tmpParent.Parent
	end
	return false
end

ctx.watchRescueObject = function(obj)
	if not (ctx.opt.rescueOn and ctx.isRescueVisual(obj)) then
		return
	end
	ctx.tmpProp = nil
	ctx.tmpHidden = nil
	if obj:IsA("BasePart") then
		ctx.tmpProp = "LocalTransparencyModifier"
		ctx.tmpHidden = 1
	elseif ctx.isFxObj(obj) then
		ctx.tmpProp = "Enabled"
		ctx.tmpHidden = false
	end
	if not ctx.tmpProp then
		return
	end
	if ctx.feManagers.rescue.original[obj] == nil then
		ctx.feManagers.rescue.original[obj] = {
			property = ctx.tmpProp,
			value = obj[ctx.tmpProp],
		}
	end
	if not ctx.feManagers.rescue.watches[obj] then
		ctx.tmpCons = {}
		ctx.feManagers.rescue.watches[obj] = ctx.tmpCons
		local watchProp = ctx.tmpProp
		local watchValue = ctx.tmpHidden
		ctx.tmpCons[#ctx.tmpCons + 1] = obj:GetPropertyChangedSignal(watchProp):Connect(function()
			if ctx.opt.rescueOn and obj.Parent and ctx.isRescueVisual(obj) and obj[watchProp] ~= watchValue then
				ctx.feManagerSet(obj, watchProp, watchValue)
			end
		end)
		ctx.tmpCons[#ctx.tmpCons + 1] = obj.Destroying:Once(function()
			ctx.clearCons(ctx.feManagers.rescue.watches[obj])
			ctx.feManagers.rescue.watches[obj] = nil
			ctx.feManagers.rescue.original[obj] = nil
		end)
	end
	ctx.feManagerSet(obj, ctx.tmpProp, ctx.tmpHidden)
end

ctx.restoreRescueVisuals = function()
	for scr, original in ctx.feManagers.rescue.scriptOriginal do
		if scr and scr.Parent then
			ctx.feManagerSet(scr, "Disabled", original)
		end
	end
	for obj, snapshot in ctx.feManagers.rescue.original do
		if obj and obj.Parent and type(snapshot) == "table" then
			ctx.feManagerSet(obj, snapshot.property, snapshot.value)
		end
	end
	for obj, cons in ctx.feManagers.rescue.watches do
		ctx.clearCons(cons)
		ctx.feManagers.rescue.watches[obj] = nil
	end
	ctx.feManagers.rescue.scriptOriginal = setmetatable({}, { __mode = "k" })
	ctx.feManagers.rescue.original = setmetatable({}, { __mode = "k" })
	ctx.feManagers.rescue.watches = setmetatable({}, { __mode = "k" })
end

ctx.patchRescueScript = function()
	ctx.tmpChar = ctx.chr(false)
	ctx.tmpScript = ctx.tmpChar and ctx.tmpChar:FindFirstChild("CL_RescueVisual")
	if not (ctx.tmpScript and ctx.tmpScript:IsA("LocalScript")) then
		return false
	end
	if ctx.feManagers.rescue.scriptOriginal[ctx.tmpScript] == nil then
		ctx.feManagers.rescue.scriptOriginal[ctx.tmpScript] = ctx.tmpScript.Disabled
	end
	ctx.feManagerSet(ctx.tmpScript, "Disabled", ctx.opt.rescueOn and true or ctx.feManagers.rescue.scriptOriginal[ctx.tmpScript])
	return true
end

ctx.bindRescueCamera = function()
	ctx.clearCons(ctx.feManagers.rescue.cameraCons)
	ctx.feManagers.rescue.camera = Wsp and Wsp.CurrentCamera or nil
	ctx.tmpCam = ctx.feManagers.rescue.camera
	if not ctx.tmpCam then
		return
	end
	ctx.feManagers.rescue.cameraCons[#ctx.feManagers.rescue.cameraCons + 1] = ctx.tmpCam.DescendantAdded:Connect(function(obj)
		if ctx.opt.rescueOn then
			task.defer(ctx.watchRescueObject, obj)
		end
	end)
	if ctx.opt.rescueOn then
		for _, obj in ctx.descOf(ctx.tmpCam) do
			ctx.watchRescueObject(obj)
		end
	end
end

ctx.patchRescue = function()
	ctx.patchRescueScript()
	if not ctx.opt.rescueOn then
		ctx.restoreRescueVisuals()
		return true
	end
	if ctx.feManagers.rescue.camera ~= (Wsp and Wsp.CurrentCamera) then
		ctx.bindRescueCamera()
	end
	ctx.tmpCam = Wsp and Wsp.CurrentCamera
	if not ctx.tmpCam then
		return false
	end
	for _, obj in ctx.descOf(ctx.tmpCam) do
		ctx.watchRescueObject(obj)
	end
	return true
end

ctx.bindFeOptionCharacter = function(char)
	ctx.clearCons(ctx.cache.feOptionCharCons)
	ctx.cache.feOptionChar = char
	if not char then
		return
	end
	ctx.cache.feOptionCharCons[#ctx.cache.feOptionCharCons + 1] = char.ChildAdded:Connect(function(child)
		if child.Name == "CL_AntiSideClip" then
			task.defer(ctx.patchSideClip)
		elseif child.Name == "CL_FirstPerson_ParticleManager" then
			task.defer(ctx.patchFpParts)
		elseif child.Name == "CL_RescueVisual" then
			task.defer(ctx.patchRescue)
		end
	end)
	ctx.cache.feOptionCharCons[#ctx.cache.feOptionCharCons + 1] = char.DescendantAdded:Connect(function(obj)
		if ctx.opt.fpPartOn and ctx.isFxObj(obj) then
			task.defer(ctx.watchFirstPersonFx, obj)
		end
	end)
	task.defer(ctx.patchSideClip)
	task.defer(ctx.patchFpParts)
	task.defer(ctx.patchRescue)
end

ctx.startFeOptionManagers = function()
	if ctx.cache.feOptionStarted then
		return
	end
	ctx.cache.feOptionStarted = true
	if LP then
		ctx.bind(LP.CharacterAdded:Connect(function(char)
			task.defer(ctx.bindFeOptionCharacter, char)
		end))
	end
	if Wsp then
		ctx.bind(Wsp:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			task.defer(ctx.bindRescueCamera)
		end))
	end
	ctx.bindFeOptionCharacter(LP and LP.Character or nil)
	ctx.bindRescueCamera()
	ctx.patchRescue()
end

ctx.restoreFeOptionManagers = function()
	ctx.opt.clipOn = false
	ctx.opt.fpPartOn = false
	ctx.opt.rescueOn = false
	ctx.patchSideClip()
	for scr, cons in ctx.feManagers.sideClip.watches do
		ctx.clearCons(cons)
		ctx.feManagers.sideClip.watches[scr] = nil
	end
	ctx.feManagers.sideClip.original = setmetatable({}, { __mode = "k" })
	ctx.feManagers.sideClip.watches = setmetatable({}, { __mode = "k" })
	ctx.restoreFirstPersonFx()
	ctx.feManagers.firstPersonFx.scriptOriginal = setmetatable({}, { __mode = "k" })
	ctx.restoreRescueVisuals()
	ctx.clearCons(ctx.cache.feOptionCharCons)
	ctx.clearCons(ctx.feManagers.rescue.cameraCons)
end

ctx.setDevTools = function(st)
	ctx.opt.devOn = st and true or false
	ctx.opt.infAirOn = ctx.opt.devOn
	ctx.opt.infJumpOn = ctx.opt.devOn
	ctx.opt.clickTpOn = ctx.opt.devOn
	local main = LP and LP:FindFirstChild("PlayerScripts") and LP.PlayerScripts:FindFirstChild("CL_MAIN_GameScript")
	local god = main and main:FindFirstChild("GodMode")
	if god and god.Fire then
		pcall(function()
			god:Fire(ctx.opt.devOn)
		end)
	end
	if ctx.opt.infAirOn then
		ctx.keepAirFast()
	else
		ctx.unprotectAirHealth()
	end
	ctx.setDevBtn()
	ctx.setInfAirBtn()
	ctx.setInfJumpBtn()
	ctx.setClickTpBtn()
end


ctx.patchPaidUi = function()
	if not ctx.opt.paidOn then
		return
	end
	local pg = ctx.pg()
	if not pg then
		return
	end
	if ctx.support("flood") then
		ctx.floodUi()
	end
	local roots = {
		pg:FindFirstChild("MenuGui"),
		pg:FindFirstChild("GameGui"),
		pg:FindFirstChild("DailyChallengeGui"),
	}
	local lob = Wsp and Wsp:FindFirstChild("Lobby")
	if lob then
		roots[#roots + 1] = lob:FindFirstChild("ProductWindows")
	end
	for _, root in roots do
		ctx.uiEach(root, function(o)
			if o.Name == "PurchaseGamepass" or o.Name == "PremiumOnly" or o.Name == "LockedFrame" then
				ctx.uiHide(o)
			elseif o:IsA("GuiButton") then
				ctx.uiSet(o, "Active", true)
				ctx.uiSet(o, "AutoButtonColor", true)
			elseif o:IsA("TextLabel") or o:IsA("TextButton") then
				local tx = tostring(o.Text or "")
				if string.find(tx, "Unlock") then
					ctx.uiSet(o, "Text", (string.gsub(tx, "Unlock & ", "")))
				elseif string.find(tx, "Premium Only") then
					ctx.uiSet(o, "Visible", false)
				end
			end
		end)
	end
end


ctx.mainScript = function()
	local ps = LP and LP:FindFirstChild("PlayerScripts")
	return ps and ps:FindFirstChild("CL_MAIN_GameScript") or nil
end

ctx.partWords = function(p, words)
	if not p then
		return false
	end
	ctx.tmpName = string.lower((p.Name or "") .. " " .. (p.Parent and p.Parent.Name or ""))
	for _, w in words do
		if string.find(ctx.tmpName, w, 1, true) then
			return true
		end
	end
	return false
end

ctx.nearNamedPart = function(r, words, dist)
	if not (Wsp and r) then
		return false
	end
	ctx.tmpParts = nil
	pcall(function()
		ctx.tmpParts = Wsp:GetPartBoundsInRadius(r.Position, dist or 8)
	end)
	if type(ctx.tmpParts) == "table" then
		for _, p in ctx.tmpParts do
			if p and p:IsA("BasePart") then
				if table.find(words, "truss") and p:IsA("TrussPart") then
					return true
				end
				if ctx.partWords(p, words) then
					return true
				end
			end
		end
	end
	ctx.tmpMap = ctx.curMap() or MP
	if ctx.tmpMap then
		for _, p in ctx.descOf(ctx.tmpMap) do
			if p and p:IsA("BasePart") then
				if table.find(words, "truss") and p:IsA("TrussPart") and (r.Position - p.Position).Magnitude <= (dist or 8) then
					return true
				end
				if ctx.partWords(p, words) and (r.Position - p.Position).Magnitude <= (dist or 8) then
					return true
				end
			end
		end
	end
	return false
end

ctx.nearWalljump = function(r)
	if not r then
		return nil
	end
	ctx.tmpBestWall = nil
	ctx.tmpBestWallDist = 9
	ctx.tmpMap = ctx.curMap()
	if ctx.tmpMap then
		ctx.ensureChallenges(ctx.tmpMap)
		ctx.tmpHits = ctx.challengeHits(ctx.tmpMap)
		for _, wall in ctx.tmpHits.wall do
			if wall and wall.Parent then
				ctx.tmpDist = (r.Position - wall.Position).Magnitude
				if ctx.tmpDist < ctx.tmpBestWallDist then
					ctx.tmpBestWall = wall
					ctx.tmpBestWallDist = ctx.tmpDist
				end
			end
		end
	end
	ctx.tmpRoots = { ctx.tmpMap, MP }
	for _, root in ctx.tmpRoots do
		if root then
			for _, p in ctx.descOf(root) do
				if p and p:IsA("BasePart") and ((p:FindFirstChild("_Wall") ~= nil) or ctx.partWords(p, { "walljump", "wall_jump", "_wall" })) then
					ctx.tmpDist = (r.Position - p.Position).Magnitude
					if ctx.tmpDist < ctx.tmpBestWallDist then
						ctx.tmpBestWall = p
						ctx.tmpBestWallDist = ctx.tmpDist
					end
				end
			end
		end
	end
	if ctx.tmpBestWall then
		ctx.tmpPos, ctx.tmpNorm = ctx.wallData(ctx.tmpBestWall, r, ctx.chr(false))
		return ctx.tmpBestWall, ctx.tmpNorm
	end
	return nil
end

ctx.climbJump = function(lvl)
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	if not (ctx.tmpRoot and ctx.tmpHum) then
		return false
	end
	ctx.tmpOldState = ctx.tmpHum:GetState()
	if ctx.tmpOldState ~= Enum.HumanoidStateType.Climbing then
		return false
	end
	ctx.tmpPow = lvl == 1 and 6 or lvl == 2 and 11 or 16
	ctx.tmpFwd = lvl == 1 and 4 or lvl == 2 and 7 or 10
	pcall(function()
		ctx.tmpHum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		ctx.tmpHum.Jump = true
		ctx.tmpHum:ChangeState(Enum.HumanoidStateType.Jumping)
	end)
	if ctx.feCall("AccurateJump", true) ~= true then
		ctx.callScriptGlobal(ctx.feEnv(), "AccurateJump", true)
	end
	pcall(function()
		ctx.tmpVel = ctx.tmpRoot.AssemblyLinearVelocity
		ctx.tmpLoc = ctx.tmpRoot.CFrame:VectorToObjectSpace(ctx.tmpVel)
		ctx.tmpLoc = Vector3.new(ctx.tmpLoc.X, ctx.tmpLoc.Y + ctx.tmpPow, ctx.tmpLoc.Z + ctx.tmpFwd)
		ctx.tmpVel = ctx.tmpRoot.CFrame:VectorToWorldSpace(ctx.tmpLoc)
		ctx.tmpRoot.Velocity = ctx.tmpVel
		ctx.tmpRoot.AssemblyLinearVelocity = ctx.tmpVel
	end)
	return true
end

ctx.jumpRoot = function(pow, fwd, climb)
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	if not (ctx.tmpRoot and ctx.tmpHum) then
		return false
	end
	if climb then
		return false
	end
	ctx.tmpVel = ctx.tmpRoot.AssemblyLinearVelocity
	pcall(function()
		ctx.tmpHum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		ctx.tmpHum.Jump = true
		ctx.tmpHum:ChangeState(Enum.HumanoidStateType.Jumping)
		ctx.tmpRoot.Velocity = Vector3.new(ctx.tmpVel.X, math.max(ctx.tmpVel.Y, pow), ctx.tmpVel.Z)
		ctx.tmpRoot.AssemblyLinearVelocity = ctx.tmpRoot.Velocity
	end)
	return true
end

ctx.doJumpBoost = function()
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	if not (ctx.tmpHum and ctx.tmpRoot) then
		return
	end
	ctx.tmpState = ctx.tmpHum:GetState()
	if ctx.opt.infJumpOn then
		ctx.jumpRoot(52, 0, false)
	end
end

ctx.clickTeleportTo = function(pos)
	if typeof(pos) ~= "Vector3" then
		return false
	end
	ctx.tmpRoot = select(1, ctx.rh(false))
	if not (ctx.tmpRoot and ctx.tmpRoot.Parent) then
		return false
	end
	ctx.tmpRx, ctx.tmpRy, ctx.tmpRz = ctx.tmpRoot.CFrame:ToEulerAnglesXYZ()
	pcall(function()
		ctx.pivotRootTo(CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.fromEulerAnglesXYZ(ctx.tmpRx, ctx.tmpRy, ctx.tmpRz), ctx.tmpRoot)
	end)
	return true
end

ctx.touchClickTeleport = function(points, processed)
	if processed or not ctx.opt.clickTpOn then
		return
	end
	ctx.tmpPoint = type(points) == "table" and points[1] or nil
	if typeof(ctx.tmpPoint) ~= "Vector2" then
		return
	end
	ctx.tmpCam = Wsp and Wsp.CurrentCamera
	if not ctx.tmpCam then
		return
	end
	ctx.tmpRay = ctx.tmpCam:ViewportPointToRay(ctx.tmpPoint.X, ctx.tmpPoint.Y)
	ctx.tmpParams = RaycastParams.new()
	ctx.tmpParams.FilterType = Enum.RaycastFilterType.Exclude
	ctx.tmpChar = ctx.chr(false)
	ctx.tmpParams.FilterDescendantsInstances = ctx.tmpChar and { ctx.tmpChar } or {}
	ctx.tmpHit = Wsp:Raycast(ctx.tmpRay.Origin, ctx.tmpRay.Direction * 1000, ctx.tmpParams)
	if ctx.tmpHit then
		ctx.clickTeleportTo(ctx.tmpHit.Position)
	end
end


ctx.remoteRoot = function()
	return Rsp and Rsp:FindFirstChild("Remote") or nil
end

ctx.remotePath = function(...)
	ctx.tmpNode = ctx.remoteRoot()
	for _, nm in { ... } do
		ctx.tmpNode = ctx.tmpNode and ctx.tmpNode:FindFirstChild(nm)
	end
	return ctx.tmpNode
end

ctx.fireRemote = function(rem, ...)
	if not (rem and rem.FireServer) then
		return false
	end
	return pcall(function(...)
		rem:FireServer(...)
	end, ...)
end

ctx.fireRegenAir = function(force)
	local now = os.clock()
	if force ~= true and now < (ctx.cache.airRemoteAt or 0) then
		return true
	end
	ctx.cache.airRemoteAt = now + 1
	if not (ctx.cache.airRegenRemote and ctx.cache.airRegenRemote.Parent) then
		local list = ChallengeRemotes.RegeneratedAir
		if type(list) == "table" then
			for _, rem in list do
				if rem and rem.Parent then
					ctx.cache.airRegenRemote = rem
					break
				end
			end
		end
		if not (ctx.cache.airRegenRemote and ctx.cache.airRegenRemote.Parent) then
			ctx.cache.airRegenRemote = ctx.remotePath("Challenges", "RegeneratedAir") or ctx.findRemoteNamed("RegeneratedAir")
			ctx.addRemoteOnce(list, ctx.cache.airRegenRemote)
		end
	end
	ctx.tmpRem = ctx.cache.airRegenRemote
	ctx.tmpOk = ctx.fireRemote(ctx.tmpRem, 9999)
	ctx.tmpOk = ctx.fireRemote(ctx.tmpRem, 300) or ctx.tmpOk
	ctx.tmpOk = ctx.fireRemote(ctx.tmpRem) or ctx.tmpOk
	return ctx.tmpOk
end

ctx.keepAirLocal = function()
	ctx.tmpAirEnv = ctx.cache.airEnv or ctx.gameEnv()
	if ctx.tmpAirEnv then
		ctx.cache.airEnv = ctx.tmpAirEnv
	end
	ctx.callAirFns(ctx.tmpAirEnv)
	local now = os.clock()
	if now >= (ctx.cache.airLocalAt or 0) then
		ctx.cache.airLocalAt = now + 0.75
		ctx.tmpPg = ctx.pg()
		ctx.tmpAir = ctx.tmpPg and ctx.tmpPg:FindFirstChild("Air", true)
		ctx.tmpCnt = ctx.tmpAir and ctx.tmpAir:FindFirstChild("Count", true)
		if ctx.tmpCnt and (ctx.tmpCnt:IsA("TextLabel") or ctx.tmpCnt:IsA("TextButton")) then
			pcall(function()
				ctx.tmpCnt.Text = "���������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������������"
				ctx.tmpCnt.TextColor3 = Color3.new(1, 1, 1)
			end)
		end
	end
end

ctx.airHpValue = function(h)
	ctx.tmpHp = 100
	if h then
		pcall(function()
			ctx.tmpHp = math.max(100, h.MaxHealth)
		end)
	end
	return ctx.tmpHp
end

ctx.resetAirHealth = function(h)
	if not h then
		return
	end
	pcall(function()
		if ctx.live and ctx.opt.infAirOn and h.Health <= math.max(1, h.MaxHealth * 0.2) then
			h.Health = ctx.airHpValue(h)
		end
	end)
end

ctx.airBlockAlert = function(env)
	if type(env) ~= "table" then
		return
	end
	if ctx.cache.airAlertEnv ~= env then
		if ctx.cache.airAlertEnv and ctx.cache.airAlertOld then
			pcall(function()
				ctx.cache.airAlertEnv.newAlert = ctx.cache.airAlertOld
			end)
		end
		ctx.cache.airAlertEnv = env
		ctx.cache.airAlertOld = type(env.newAlert) == "function" and env.newAlert or nil
	end
	if type(ctx.cache.airAlertOld) ~= "function" then
		return
	end
	if env.newAlert ~= ctx.cache.airAlertWrap then
		ctx.cache.airAlertWrap = function(msg, ...)
			if ctx.live and ctx.opt.infAirOn and type(msg) == "string" and (msg:find("Drowned") or msg:find("drowned") or msg:find("lava") or msg:find("Lava")) then
				return
			end
			return ctx.cache.airAlertOld(msg, ...)
		end
		pcall(function()
			env.newAlert = ctx.cache.airAlertWrap
		end)
	end
end

ctx.unblockAirAlert = function()
	if ctx.cache.airAlertEnv and ctx.cache.airAlertOld then
		pcall(function()
			ctx.cache.airAlertEnv.newAlert = ctx.cache.airAlertOld
		end)
	end
	ctx.cache.airAlertEnv = nil
	ctx.cache.airAlertOld = nil
	ctx.cache.airAlertWrap = nil
end

ctx.protectAirHealth = function()
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	if not ctx.tmpHum then
		return
	end
	ctx.cache.airHum = ctx.tmpHum
	if ctx.cache.airHealthHum ~= ctx.tmpHum then
		ctx.cut(ctx.cache.airHealthConn)
		ctx.cut(ctx.cache.airDiedConn)
		ctx.cache.airHealthHum = ctx.tmpHum
		ctx.cache.airHealthConn = ctx.tmpHum:GetPropertyChangedSignal("Health"):Connect(function()
			ctx.resetAirHealth(ctx.cache.airHealthHum)
		end)
		ctx.cache.airDiedConn = ctx.tmpHum.Died:Connect(function()
			if ctx.live and ctx.opt.infAirOn then
				ctx.resetAirHealth(ctx.cache.airHealthHum)
			end
		end)
	end
	pcall(function()
		ctx.tmpHum.BreakJointsOnDeath = false
	end)
	pcall(function()
		ctx.tmpHum.RequiresNeck = false
	end)
	pcall(function()
		ctx.tmpHum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	pcall(function()
		if ctx.tmpHum.Health <= math.max(1, ctx.tmpHum.MaxHealth * 0.2) then
			ctx.tmpHum.Health = ctx.airHpValue(ctx.tmpHum)
		end
	end)
end

ctx.unprotectAirHealth = function()
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	ctx.cut(ctx.cache.airHealthConn)
	ctx.cut(ctx.cache.airDiedConn)
	ctx.cache.airHealthConn = nil
	ctx.cache.airDiedConn = nil
	ctx.cache.airHealthHum = nil
	ctx.cache.airHum = nil
	if ctx.tmpHum then
		pcall(function()
			ctx.tmpHum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		end)
	end
	ctx.unblockAirAlert()
	ctx.cache.airFnEnv = nil
	ctx.cache.airTakeFn = nil
	ctx.cache.airSwitchFn = nil
end

ctx.refreshAirFns = function(env)
	if ctx.cache.airFnEnv == env then
		return
	end
	ctx.cache.airFnEnv = env
	ctx.cache.airTakeFn = type(env) == "table" and ctx.scriptGlobal(env, "takeAir") or nil
	ctx.cache.airSwitchFn = type(env) == "table" and ctx.scriptGlobal(env, "switchAir") or nil
end

ctx.callAirFns = function(env)
	ctx.refreshAirFns(env)
	if type(ctx.cache.airTakeFn) == "function" then
		pcall(ctx.cache.airTakeFn, -9999)
	end
	if type(ctx.cache.airSwitchFn) == "function" then
		pcall(ctx.cache.airSwitchFn, "tank", true)
	end
end

ctx.keepAirFast = function()
	local now = os.clock()
	if now >= (ctx.cache.airProtectAt or 0) then
		ctx.cache.airProtectAt = now + 0.75
		ctx.protectAirHealth()
	end
	ctx.tmpAirEnv = ctx.cache.airEnv or ctx.gameEnv()
	if ctx.tmpAirEnv then
		ctx.cache.airEnv = ctx.tmpAirEnv
		ctx.airBlockAlert(ctx.tmpAirEnv)
	end
	ctx.callAirFns(ctx.tmpAirEnv)
	ctx.fireRegenAir()
	if now >= (ctx.cache.airLocalAt or 0) then
		ctx.keepAirLocal()
	end
end

ctx.fireGod = function(st)
	ctx.tmpMain = ctx.mainScript()
	ctx.tmpGod = ctx.tmpMain and ctx.tmpMain:FindFirstChild("GodMode")
	if ctx.tmpGod and ctx.tmpGod.Fire then
		pcall(function()
			ctx.tmpGod:Fire(st == true)
		end)
	end
	if st == true then
		ctx.keepAirLocal()
		ctx.fireRegenAir(true)
	end
end

ctx.femLocatorHit = function()
	ctx.tmpPg = ctx.pg()
	ctx.tmpLoc = ctx.tmpPg and ctx.tmpPg:FindFirstChild("Locator", true)
	ctx.tmpView = ctx.tmpLoc and ctx.tmpLoc:FindFirstChild("LocatorViewport", true)
	ctx.tmpBall = ctx.tmpView and ctx.tmpView:FindFirstChild("Ball")
	if ctx.tmpBall and ctx.tmpBall:IsA("BasePart") then
		return ctx.tmpBall
	end
	return nil
end

ctx.fireNextButton = function()
	ctx.tmpMap = ctx.curMap()
	ctx.tmpRoot = select(1, ctx.rh(false))
	if ctx.isFEMGame() then
		ctx.tmpHit = ctx.femLocatorHit()
		if ctx.tmpHit and ctx.tmpHit.Parent then
			if ctx.tmpRoot and ctx.tmpRoot.Parent then
				pcall(function()
					ctx.pivotRootTo(ctx.tmpHit.CFrame + Vector3.new(0, 3, 0), ctx.tmpRoot)
					ctx.tmpRoot.AssemblyLinearVelocity = Vector3.zero
				end)
				task.wait(0.08)
			end
			ctx.cache.muteNotifyUntil = os.clock() + 1.5
			ctx.pressMapButton(ctx.tmpHit)
			return true
		end
	end
	ctx.tmpEntries = {}
	if ctx.tmpMap then
		ctx.tmpRawEntries = ctx.auraEntries(ctx.tmpMap) or {}
		ctx.mergeLocatorBtns(ctx.tmpRawEntries, ctx.tmpMap)
		if #ctx.tmpRawEntries <= 0 then
			ctx.tmpOk, ctx.tmpRes = pcall(ctx.scanBtns, ctx.tmpMap)
			if ctx.tmpOk and type(ctx.tmpRes) == "table" then
				ctx.tmpRawEntries = ctx.tmpRes
			end
		end
		for _, entry in ctx.tmpRawEntries do
			if ctx.entryReady(entry, ctx.tmpMap) then
				ctx.tmpEntries[#ctx.tmpEntries + 1] = entry
			end
		end
		if #ctx.tmpEntries <= 0 then
			ctx.tmpExit = ctx.mapExit(ctx.tmpMap)
			if ctx.tmpExit and (ctx.buttonsDone() or (not ctx.isFE2CMGame() and #ctx.tmpRawEntries > 0)) and ctx.tmpRoot and ctx.tmpRoot.Parent then
				pcall(function()
					ctx.pivotRootTo(ctx.tmpExit.CFrame, ctx.tmpRoot)
					ctx.tmpRoot.AssemblyLinearVelocity = Vector3.zero
				end)
				return true
			end
		end
	end
	ctx.tmpEntry = ctx.nearestEntry(ctx.tmpEntries, ctx.tmpRoot and ctx.tmpRoot.Position)
	ctx.tmpHit = ctx.tmpEntry and ctx.tmpEntry.hit
	if ctx.tmpHit and ctx.tmpHit.Parent then
		if ctx.tmpRoot and ctx.tmpRoot.Parent then
			pcall(function()
				ctx.pivotRootTo(ctx.tmpHit.CFrame + Vector3.new(0, 3, 0), ctx.tmpRoot)
				ctx.tmpRoot.AssemblyLinearVelocity = Vector3.zero
			end)
			task.wait(0.08)
			if __exec.firetouchinterest ~= nil then
				pcall(__exec.firetouchinterest, ctx.tmpRoot, ctx.tmpHit, 0)
				pcall(__exec.firetouchinterest, ctx.tmpRoot, ctx.tmpHit, 1)
			end
		end
		ctx.cache.muteNotifyUntil = os.clock() + 1.5
		ctx.pressMapButton(ctx.tmpHit)
		return true
	end
	ctx.note("No map button found")
	return false
end

ctx.fireTestRemote = function(nm)
	if nm == "NextButton" then
		return ctx.fireNextButton()
	end
	ctx.tmpEv = ctx.findRemoteNamed(nm)
	if not (ctx.tmpEv and ctx.tmpEv.FireServer) then
		ctx.note(tostring(nm) .. " remote not found")
		return false
	end
	return ctx.fireRemote(ctx.tmpEv)
end


ctx.safeParent = function(o)
	ctx.tmpOk, ctx.tmpPar = pcall(function()
		return o and o.Parent
	end)
	if ctx.tmpOk then
		return ctx.tmpPar
	end
	return nil
end

ctx.zipTarget = function(o)
	if not (o and typeof(o) == "Instance") then
		return false
	end
	ctx.tmpZipPar = ctx.safeParent(o)
	ctx.tmpZipName = string.lower((o.Name or "") .. " " .. (ctx.tmpZipPar and ctx.tmpZipPar.Name or ""))
	return string.find(ctx.tmpZipName, "zip", 1, true)
		or string.find(ctx.tmpZipName, "rope", 1, true)
		or o:GetAttribute("RopeSpeed") ~= nil
		or o:GetAttribute("ZiplineSpeed") ~= nil
		or o:GetAttribute("VelocityInheritance") ~= nil
end

ctx.zipPatchOne = function(o, st)
	if not (o and typeof(o) == "Instance") then
		return
	end
	if ctx.cache.zipOld[o] == nil then
		ctx.cache.zipOld[o] = {
			o:GetAttribute("RopeSpeed"),
			o:GetAttribute("ZiplineSpeed"),
			o:GetAttribute("Speed"),
			o:GetAttribute("VelocityInheritance"),
		}
	end
	pcall(function()
		if st and ctx.opt.zipSpeed > 0 then
			o:SetAttribute("RopeSpeed", ctx.opt.zipSpeed)
			o:SetAttribute("ZiplineSpeed", ctx.opt.zipSpeed)
			o:SetAttribute("Speed", ctx.opt.zipSpeed)
		elseif ctx.cache.zipOld[o] then
			o:SetAttribute("RopeSpeed", ctx.cache.zipOld[o][1])
			o:SetAttribute("ZiplineSpeed", ctx.cache.zipOld[o][2])
			o:SetAttribute("Speed", ctx.cache.zipOld[o][3])
		end
	end)
end

ctx.watchZipRoot = function(root)
	if not (root and typeof(root) == "Instance") or ctx.cache.zipWatches[root] then
		return
	end
	ctx.cache.zipWatches[root] = true
	if root.DescendantAdded then
		ctx.bind(root.DescendantAdded:Connect(function(o)
			if not (ctx.alive() and ctx.opt.zipFastOn and ctx.opt.zipAutoOn) then
				return
			end
			task.defer(function()
				if not (ctx.alive() and ctx.opt.zipFastOn and ctx.opt.zipAutoOn) then
					return
				end
				if ctx.zipTarget(o) then
					ctx.zipPatchOne(o, true)
				end
				ctx.tmpZipPar = ctx.safeParent(o)
				if ctx.tmpZipPar and ctx.zipTarget(ctx.tmpZipPar) then
					ctx.zipPatchOne(ctx.tmpZipPar, true)
				end
			end)
		end))
	end
end

ctx.setZipAttrs = function(st)
	ctx.tmpMap = ctx.curMap()
	ctx.tmpZipRoots = {}
	if ctx.tmpMap then
		ctx.tmpZipRoots[#ctx.tmpZipRoots + 1] = ctx.tmpMap
	end
	if MP then
		ctx.tmpZipRoots[#ctx.tmpZipRoots + 1] = MP
	end
	for _, root in ctx.tmpZipRoots do
		ctx.watchZipRoot(root)
		for _, o in ctx.descOf(root) do
			if ctx.zipTarget(o) then
				ctx.zipPatchOne(o, st)
			end
			ctx.tmpZipPar = ctx.safeParent(o)
			if ctx.tmpZipPar and ctx.zipTarget(ctx.tmpZipPar) then
				ctx.zipPatchOne(ctx.tmpZipPar, st)
			end
		end
	end
end

ctx.reapplyZipSpeed = function()
	if not (ctx.opt.zipFastOn and ctx.opt.zipAutoOn) then
		return
	end
	ctx.setZipAttrs(true)
end

ctx.resetZipVelocity = function()
	ctx.tmpRoot = select(1, ctx.rh(false))
	if not ctx.tmpRoot then
		return
	end
	pcall(function()
		local velocity = ctx.tmpRoot.AssemblyLinearVelocity
		ctx.tmpRoot.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
	end)
end

ctx.zipGroundClearance = function(character, root, humanoid)
	local clearance = math.max(root.Size.Y * 0.5 + humanoid.HipHeight, root.Size.Y * 0.5)
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		local legHeight = 0
		for _, name in { "Left Leg", "Right Leg" } do
			local leg = character:FindFirstChild(name)
			if leg and leg:IsA("BasePart") then
				legHeight = math.max(legHeight, leg.Size.Y)
			end
		end
		clearance += legHeight
	end
	return math.max(clearance, 2.5)
end

ctx.isZipMover = function(obj)
	return obj and (obj:IsA("BodyPosition")
		or obj:IsA("BodyVelocity")
		or obj:IsA("BodyGyro")
		or obj:IsA("LinearVelocity")
		or obj:IsA("AlignPosition")
		or obj:IsA("AlignOrientation"))
end

ctx.captureZipMovers = function(root)
	ctx.cache.zipMoverBaseline = setmetatable({}, { __mode = "k" })
	if not root then
		return
	end
	for _, obj in root:GetChildren() do
		if ctx.isZipMover(obj) then
			ctx.cache.zipMoverBaseline[obj] = true
		end
	end
end

ctx.clearZipMovers = function(root)
	if not root then
		return
	end
	for _, obj in root:GetChildren() do
		if ctx.isZipMover(obj) and not ctx.cache.zipMoverBaseline[obj] then
			pcall(function()
				obj:Destroy()
			end)
		end
	end
end

ctx.setMainVelocityEnabled = function(enabled)
	local main = ctx.mainScript and ctx.mainScript() or nil
	local toggle = main and main:FindFirstChild("ToggleVelocity")
	if toggle and toggle:IsA("BindableEvent") then
		pcall(function()
			toggle:Fire(enabled == true)
		end)
		return true
	end
	return false
end

ctx.zipRootBlocked = function(character, root)
	if not (workspace.GetPartBoundsInBox and character and root) then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = root.CollisionGroup
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInBox(root.CFrame, root.Size * 0.88, params)
	end)
	if not ok then
		return false
	end
	for _, part in parts do
		if part:IsA("BasePart") and part.CanCollide then
			return true
		end
	end
	return false
end

ctx.raiseZipCharacter = function(character, root, humanoid)
	local moved = false
	local clearance = ctx.zipGroundClearance(character, root, humanoid)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	params.CollisionGroup = root.CollisionGroup

	local origin = root.Position + Vector3.new(0, math.max(clearance + 8, 12), 0)
	local result = workspace:Raycast(origin, Vector3.new(0, -math.max(clearance + 22, 30), 0), params)
	if result and result.Normal.Y > 0.35 then
		local targetY = result.Position.Y + clearance + 0.12
		if root.Position.Y < targetY then
			local delta = Vector3.new(0, targetY - root.Position.Y, 0)
			pcall(function()
				character:PivotTo(character:GetPivot() + delta)
			end)
			moved = true
		end
	end

	for _ = 1, 28 do
		if not ctx.zipRootBlocked(character, root) then
			break
		end
		pcall(function()
			character:PivotTo(character:GetPivot() + Vector3.new(0, 0.25, 0))
		end)
		moved = true
	end
	return moved
end

ctx.recoverZipDismount = function(token)
	if not (ctx.opt.zipAutoOn and ctx.opt.zipStopOn) then
		return false
	end
	if not ctx.alive() or token ~= ctx.cache.zipDismountToken or ctx.currentZipState() then
		return false
	end
	local root, humanoid = ctx.rh(false)
	if not (root and humanoid and humanoid.Health > 0) then
		return false
	end
	pcall(function()
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
	end)
	return true
end

ctx.finishZipDismount = function()
	if not (ctx.opt.zipAutoOn and ctx.opt.zipStopOn) then
		return
	end
	ctx.cache.zipDismountToken = (ctx.cache.zipDismountToken or 0) + 1
	local token = ctx.cache.zipDismountToken
	task.defer(function()
		ctx.recoverZipDismount(token)
	end)
	if Run and Run.Heartbeat then
		task.spawn(function()
			Run.Heartbeat:Wait()
			ctx.recoverZipDismount(token)
		end)
	end
end

ctx.hookZipStop = function(c)
	if ctx.cache.zipChar == c and ctx.cache.zipConn then
		return
	end
	ctx.cut(ctx.cache.zipConn)
	ctx.cache.zipConn = nil
	ctx.cache.zipChar = c
	ctx.tmpAnti = c and c:FindFirstChild("CL_AntiSideClip")
	ctx.tmpZipEv = ctx.tmpAnti and ctx.tmpAnti:FindFirstChild("Ziplining")
	if ctx.tmpZipEv and ctx.tmpZipEv.Event then
		ctx.cache.zipConn = ctx.tmpZipEv.Event:Connect(function(st)
			local wasActive = ctx.opt.zipActive == true or ctx.cache.zipWasActive == true
			ctx.cache.zipStateSource = "bindable"
			ctx.cache.zipEventKnown = true
			ctx.opt.zipActive = st and true or false
			ctx.cache.zipWasActive = ctx.opt.zipActive
			if st then
				ctx.cache.zipDismountToken = (ctx.cache.zipDismountToken or 0) + 1
			elseif wasActive then
				ctx.finishZipDismount()
			end
		end)
	end
end

ctx.fireSlideBindable = function()
	ctx.tmpOk = ctx.feCall("runSlide", "FE2Helper", Enum.UserInputState.Begin, true)
	if ctx.tmpOk then
		return true
	end
	ctx.tmpChar = ctx.chr(false)
	ctx.tmpFe = ctx.tmpChar and ctx.tmpChar:FindFirstChild("FE2_Character")
	ctx.tmpSlide = ctx.tmpFe and ctx.tmpFe:FindFirstChild("Slide")
	if ctx.tmpSlide and ctx.tmpSlide.Fire then
		pcall(function()
			ctx.tmpSlide:Fire("FE2Helper", Enum.UserInputState.Begin, true)
		end)
		return true
	end
	return false
end

ctx.isKeyDown = function(key)
	if not (Uis and key) then
		return false
	end
	local ok, down = pcall(function()
		return Uis:IsKeyDown(key)
	end)
	return ok and down == true
end

ctx.isGamepadDown = function(key)
	if not (Uis and key and type(Uis.IsGamepadButtonDown) == "function") then
		return false
	end
	local ok, down = pcall(function()
		return Uis:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key)
	end)
	return ok and down == true
end

ctx.isJumpHeld = function()
	local now = os.clock()
	return ctx.cache.jumpHeld == true
		or now < (ctx.cache.jumpHeldUntil or 0)
		or ctx.isKeyDown(Enum.KeyCode.Space)
		or ctx.isGamepadDown(Enum.KeyCode.ButtonA)
end

ctx.isJumpInput = function(inp)
	if not inp then
		return false
	end
	return inp.KeyCode == Enum.KeyCode.Space or inp.KeyCode == Enum.KeyCode.ButtonA
end

ctx.pulseJumpIntent = function(held)
	ctx.cache.jumpHeld = held == true
	if held == true then
		ctx.cache.jumpHeldUntil = os.clock() + 0.45
	else
		ctx.cache.jumpHeldUntil = 0
	end
end

ctx.bumpJumpIntent = function()
	ctx.cache.jumpHeldUntil = os.clock() + 0.45
end

ctx.bindMobileJumpButton = function()
	ctx.tmpPg = LP and LP:FindFirstChildOfClass("PlayerGui")
	ctx.tmpJumpBtn = ctx.tmpPg and ctx.tmpPg:FindFirstChild("JumpButton", true)
	if not (ctx.tmpJumpBtn and ctx.tmpJumpBtn ~= ctx.cache.jumpButton) then
		return
	end
	ctx.clearCons(ctx.cache.jumpButtonCons)
	ctx.cache.jumpButton = ctx.tmpJumpBtn
	ctx.cache.jumpButtonCons[#ctx.cache.jumpButtonCons + 1] = ctx.tmpJumpBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			ctx.pulseJumpIntent(true)
			ctx.doJumpBoost()
		end
	end)
	ctx.cache.jumpButtonCons[#ctx.cache.jumpButtonCons + 1] = ctx.tmpJumpBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			ctx.pulseJumpIntent(false)
		end
	end)
	ctx.cache.jumpButtonCons[#ctx.cache.jumpButtonCons + 1] = ctx.tmpJumpBtn.AncestryChanged:Connect(function(_, parent)
		if parent ~= nil then
			return
		end
		ctx.clearCons(ctx.cache.jumpButtonCons)
		ctx.cache.jumpButton = nil
		ctx.pulseJumpIntent(false)
	end)
end

ctx.applyPhysicsOptions = function()
	if not (ctx.opt.infJumpOn or (ctx.opt.zipFastOn and ctx.opt.zipAutoOn)) then
		return
	end
	ctx.tmpRoot, ctx.tmpHum, ctx.tmpChar = ctx.rh(false)
	if not (ctx.tmpChar and ctx.tmpHum and ctx.tmpRoot) then
		return
	end
	ctx.tmpNow = os.clock()
	ctx.tmpSpace = ctx.isJumpHeld()

	if ctx.opt.infJumpOn and ctx.tmpSpace and ctx.tmpNow - ctx.cache.jumpAt >= 0.16 and ctx.tmpHum:GetState() ~= Enum.HumanoidStateType.Climbing then
		ctx.cache.jumpAt = ctx.tmpNow
		ctx.jumpRoot(52, 0, false)
	end
end

ctx.startInfAirHeartbeat = function()
	if not Run or ctx.cache.infAirHb then
		return
	end
	ctx.cache.infAirHb = Run.Heartbeat:Connect(function()
		if not ctx.alive() then
			return
		end
		if ctx.opt.infAirOn then
			local now = os.clock()
			if now < (ctx.cache.airFastAt or 0) then
				return
			end
			ctx.cache.airFastAt = now + 0.25
			ctx.keepAirFast()
		elseif ctx.cache.airAlertEnv then
			ctx.unprotectAirHealth()
		end
	end)
	ctx.bind(ctx.cache.infAirHb)
end

ctx.cache.feMoveOrig = ctx.cache.feMoveOrig or setmetatable({}, { __mode = "k" })
ctx.cache.feMoveModOrig = ctx.cache.feMoveModOrig or {}
ctx.cache.feMoveChar = nil
ctx.cache.feMoveCharCons = ctx.cache.feMoveCharCons or {}
ctx.cache.feMoveLoop = nil
ctx.cache.feVelHb = ctx.cache.feVelHb
ctx.cache.feVelTask = ctx.cache.feVelTask
ctx.cache.feVelSeen = ctx.cache.feVelSeen
ctx.cache.feVelLast = 0
ctx.cache.feVelLastState = nil
ctx.cache.feVelTickAt = 0
ctx.cache.feApplyTok = 0
ctx.cache.feApplying = false
ctx.cache.fePatchState = nil
ctx.cache.feAppliedChar = nil

ctx.feMoveNoop = function()
end

ctx.patchFeMoveEnv = function(scr, st)
	if not (__exec.getsenv and scr) then
		return false
	end
	local ok, env = pcall(__exec.getsenv, scr)
	if not ok or type(env) ~= "table" then
		return
	end
	local save = ctx.cache.feMoveOrig[scr]
	if type(save) ~= "table" then
		save = {}
		ctx.cache.feMoveOrig[scr] = save
	end
	for _, n in { "AccurateJump" } do
		if st == true then
			if save[n] ~= nil then
				env[n] = save[n]
			end
		else
			if save[n] == nil and type(env[n]) == "function" and env[n] ~= ctx.feMoveNoop then
				save[n] = env[n]
			end
			if type(env[n]) == "function" then
				env[n] = ctx.feMoveNoop
			end
		end
	end
end

ctx.patchFeAntiWallhop = function(st)
	local mods = Rsp and Rsp:FindFirstChild("Modules")
	local client = mods and mods:FindFirstChild("Client")
	local mod = client and client:FindFirstChild("AntiWallhop")
	if not (mod and type(require) == "function") then
		return false
	end
	local ok, t = pcall(require, mod)
	if not ok or type(t) ~= "table" then
		return false
	end
	for _, n in { "onPostSimulation" } do
		if st == true then
			if ctx.cache.feMoveModOrig[n] ~= nil then
				t[n] = ctx.cache.feMoveModOrig[n]
			end
		else
			if ctx.cache.feMoveModOrig[n] == nil and type(t[n]) == "function" and t[n] ~= ctx.feMoveNoop then
				ctx.cache.feMoveModOrig[n] = t[n]
			end
			if type(t[n]) == "function" then
				t[n] = ctx.feMoveNoop
			end
		end
	end
	return true
end

ctx.connectionFn = function(c)
	if type(c) ~= "table" and typeof(c) ~= "RBXScriptConnection" then
		return nil
	end
	for _, k in { "Function", "func", "Callback", "_function" } do
		local ok, v = pcall(function()
			return c[k]
		end)
		if ok and type(v) == "function" then
			return v
		end
	end
	return nil
end

ctx.connectionMethod = function(c, n)
	if not c then
		return nil
	end
	local ok, v = pcall(function()
		return c[n]
	end)
	if ok and type(v) == "function" then
		return v
	end
	return nil
end

ctx.fnEnvScript = function(fn)
	if type(fn) ~= "function" or not __exec.getfenv then
		return nil
	end
	local ok, env = pcall(__exec.getfenv, fn)
	if ok and type(env) == "table" and typeof(env.script) == "Instance" then
		return env.script
	end
	return nil
end

ctx.fnBelongsToScript = function(fn, scr)
	if not (scr and type(fn) == "function") then
		return false
	end
	local envScript = ctx.fnEnvScript(fn)
	if envScript == scr then
		return true
	end
	local dbg = type(debug) == "table" and debug or nil
	local info = dbg and dbg.info
	if type(info) == "function" then
		local ok, src = pcall(info, fn, "s")
		if ok and type(src) == "string" and string.find(src, scr.Name, 1, true) then
			return true
		end
	end
	return false
end

ctx.setFirstBoolUpvalue = function(fn, v)
	if type(fn) ~= "function" then
		return false
	end
	local dbg = type(debug) == "table" and debug or nil
	local setup = (dbg and dbg.setupvalue) or __exec.setupvalue
	if type(setup) ~= "function" then
		return false
	end
	local getvals = (dbg and dbg.getupvalues) or __exec.getupvalues
	if type(getvals) == "function" then
		local ok, vals = pcall(getvals, fn)
		if ok and type(vals) == "table" then
			for i, val in vals do
				if type(i) == "number" and type(val) == "boolean" then
					local ok2 = pcall(setup, fn, i, v == true)
					return ok2
				end
			end
		end
	end
	local getone = (dbg and dbg.getupvalue) or __exec.getupvalue
	if type(getone) ~= "function" then
		return false
	end
	for i = 1, 64 do
		local ok, a, b = pcall(getone, fn, i)
		if not ok or (a == nil and b == nil) then
			break
		end
		local val = if b ~= nil then b else a
		if type(val) == "boolean" then
			local ok2 = pcall(setup, fn, i, v == true)
			return ok2
		end
	end
	return false
end

ctx.eachSignalConnection = function(sig, cb)
	if not (__exec.getconnections and sig) then
		return false
	end
	local ok, list = pcall(__exec.getconnections, sig)
	if not ok or type(list) ~= "table" then
		return false
	end
	local hit = false
	for _, con in list do
		hit = true
		pcall(cb, con)
	end
	return hit
end

ctx.patchFeSignalConnections = function(sig, scr, key, st)
	if not sig then
		return false
	end
	ctx.cache[key] = ctx.cache[key] or setmetatable({}, { __mode = "k" })
	if st == true then
		for con in ctx.cache[key] do
			local enable = ctx.connectionMethod(con, "Enable")
			if enable then
				pcall(function()
					enable(con)
				end)
			end
		end
		ctx.cache[key] = setmetatable({}, { __mode = "k" })
		return true
	end
	local patched = false
	ctx.eachSignalConnection(sig, function(con)
		local fn = ctx.connectionFn(con)
		if not ctx.fnBelongsToScript(fn, scr) then
			return
		end
		local disable = ctx.connectionMethod(con, "Disable")
		local enable = ctx.connectionMethod(con, "Enable")
		if disable and enable then
			pcall(function()
				disable(con)
			end)
			ctx.cache[key][con] = true
			patched = true
		end
	end)
	return patched
end

ctx.patchFeHumanoidSignals = function(scr, st)
	local _, h = ctx.rh(false)
	if not (scr and h) then
		return
	end
	if __exec.getconnections then
		ctx.patchFeSignalConnections(h.StateChanged, scr, "feStateCons", st)
		ctx.patchFeSignalConnections(h.FallingDown, scr, "feFallCons", st)
	end
	if st == true then
		ctx.cut(ctx.cache.feScanConn)
		ctx.cache.feScanConn = nil
		return
	end
	if ctx.cache.feScanHum == h and ctx.cache.feScanConn then
		return
	end
	ctx.cut(ctx.cache.feScanConn)
	ctx.cache.feScanHum = h
	ctx.cache.feScanConn = h.StateChanged:Connect(function(_, newState)
		if ctx.opt.fePhysicsOn ~= true then
			return
		end
		if newState ~= Enum.HumanoidStateType.Freefall and newState ~= Enum.HumanoidStateType.Jumping then
			return
		end
		local env = ctx.envOf(scr)
		if env and type(env.scanWalljumps) == "function" then
			task.defer(function()
				pcall(env.scanWalljumps)
			end)
		elseif ctx.opt.fePhysicsOn then
			task.defer(function()
				ctx.patchFeAntiWallhop(false)
				pcall(function()
					h:SetStateEnabled(Enum.HumanoidStateType.Landed, true)
				end)
			end)
		end
	end)
	ctx.bind(ctx.cache.feScanConn)
end

ctx.patchFeMainEnv = function(st)
	local env = ctx.gameEnv()
	if not env then
		return
	end
	local save = ctx.cache.feMoveOrig.__main
	if type(save) ~= "table" then
		save = {}
		ctx.cache.feMoveOrig.__main = save
	end
	for _, n in { "AccurateJump" } do
		if st == true then
			if save[n] ~= nil then
				env[n] = save[n]
			end
		else
			if save[n] == nil and type(env[n]) == "function" and env[n] ~= ctx.feMoveNoop then
				save[n] = env[n]
			end
			if type(env[n]) == "function" then
				env[n] = ctx.feMoveNoop
			end
		end
	end
end

ctx.setFePhysicsFallback = function(enabled)
	if enabled ~= true then
		ctx.cut(ctx.cache.feCompatPostSimulation)
		ctx.cache.feCompatPostSimulation = nil
		ctx.cache.feCompatFallback = false
		return
	end
	ctx.cache.feCompatFallback = true
	if ctx.cache.feCompatPostSimulation or not (Run and Run.PostSimulation) then
		return
	end
	ctx.cache.feCompatPostSimulation = Run.PostSimulation:Connect(function()
		if not (ctx.alive() and ctx.opt.fePhysicsOn) then
			return
		end
		local _, humanoid = ctx.rh(false)
		if humanoid then
			pcall(function()
				if humanoid:GetStateEnabled(Enum.HumanoidStateType.Landed) ~= true then
					humanoid:SetStateEnabled(Enum.HumanoidStateType.Landed, true)
				end
			end)
		end
	end)
	ctx.bind(ctx.cache.feCompatPostSimulation)
end

ctx.canRestoreFePhysics = function(force)
	if force == true then
		return true
	end
	return ctx.opt.zipActive ~= true
end

ctx.patchFeMovementState = function(st, force)
	ctx.tmpSameState = force ~= true and ctx.cache.fePatchState == st
	if not ctx.tmpSameState then
		ctx.tmpAntiWallhopPatched = ctx.patchFeAntiWallhop(st)
		ctx.patchFeMainEnv(st)
		ctx.setFePhysicsFallback(st == false and ctx.tmpAntiWallhopPatched ~= true)
		ctx.cache.fePatchState = st
	end
	ctx.tmpRoot, ctx.tmpHum = ctx.rh(false)
	ctx.tmpConfig = Rsp and Rsp:FindFirstChild("Config")
	ctx.tmpAntiWallhopActive = not ctx.tmpConfig or ctx.tmpConfig:GetAttribute("Unpatched") ~= true
	if ctx.tmpHum and ctx.tmpAntiWallhopActive then
		pcall(function()
			ctx.tmpHum:SetStateEnabled(Enum.HumanoidStateType.Landed, st ~= true)
		end)
	end
	return true
end

ctx.restoreFeMoveEnv = function(scr)
	local save = ctx.cache.feMoveOrig[scr]
	if type(save) ~= "table" then
		return
	end
	local env = ctx.envOf(scr)
	if not env then
		return
	end
	for n, fn in save do
		if type(n) == "string" and type(fn) == "function" then
			env[n] = save[n]
		end
	end
end

ctx.applyFeMovement = function(force)
	if ctx.cache.feApplying and force ~= true then
		ctx.cache.fePendingApply = true
		return false
	end
	local st = ctx.opt.fePhysicsOn ~= true
	if st and ctx.cache.fePatchState == false and not ctx.canRestoreFePhysics(force) then
		ctx.cache.fePendingRestore = true
		local now = os.clock()
		if now >= (ctx.cache.fePendingNoteAt or 0) then
			ctx.cache.fePendingNoteAt = now + 3
			ctx.note("Movement guard restore queued until the zipline ends")
		end
		return false
	end
	ctx.cache.fePendingRestore = false
	local c = ctx.chr(false)
	if force ~= true and ctx.cache.feLastApplyState == st and ctx.cache.feAppliedChar == c and not ctx.cache.fePendingApply then
		return true
	end
	ctx.cache.feApplying = true
	ctx.cache.fePendingApply = false
	local ok = pcall(function()
		ctx.patchFeMovementState(st, force)
		if not c then
			return
		end
		local fe = c:FindFirstChild("FE2_Character")
		if fe and fe:IsA("LocalScript") then
			ctx.patchFeMoveEnv(fe, st)
			ctx.patchFeHumanoidSignals(fe, st)
		end
		ctx.patchSideClip()
		local main = ctx.mainScript()
		if main then
			ctx.patchFeMoveEnv(main, st)
		end
		ctx.cache.feLastApplyState = st
		ctx.cache.feAppliedChar = c
	end)
	ctx.cache.feApplying = false
	if not ok then
		ctx.cache.fePatchState = nil
		ctx.cache.fePendingApply = true
		ctx.scheduleFeMovement(0.35)
		return false
	end
	if not c then
		return false
	end
	if ctx.cache.fePendingApply then
		ctx.scheduleFeMovement(0.15)
	end
	return true
end

ctx.scheduleFeMovement = function(delayTime, force)
	ctx.cache.feApplyTok = (ctx.cache.feApplyTok or 0) + 1
	local id = ctx.cache.feApplyTok
	task.delay(delayTime or 0.12, function()
		if not ctx.alive() or ctx.cache.feApplyTok ~= id then
			return
		end
		ctx.applyFeMovement(force == true)
	end)
end

ctx.bindFeMovementChar = function(c)
	ctx.clearCons(ctx.cache.feMoveCharCons)
	ctx.cache.feMoveChar = c
	if not c then
		return
	end
	ctx.cache.feMoveCharCons[#ctx.cache.feMoveCharCons + 1] = c.ChildAdded:Connect(function(v)
		if v.Name == "FE2_Character" or v.Name == "CL_AntiSideClip" then
			ctx.scheduleFeMovement(0.1)
		end
	end)
	ctx.scheduleFeMovement(0.1)
end

ctx.startFeMovementPatch = function()
	if ctx.cache.feMoveLoop then
		return
	end
	if LP then
		ctx.bind(LP.CharacterAdded:Connect(function(c)
			task.defer(ctx.bindFeMovementChar, c)
		end))
	end
	if LP and LP.Character then
		ctx.bindFeMovementChar(LP.Character)
	end
	ctx.cache.feMoveLoop = true
	ctx.spawnLoop(function()
		local appliedCharacter = nil
		while ctx.alive() do
			ctx.opt.fePhysicsOn = false
			if LP and LP.Character ~= ctx.cache.feMoveChar then
				ctx.bindFeMovementChar(LP.Character)
			end
			if appliedCharacter ~= LP.Character or ctx.cache.fePendingRestore or ctx.cache.fePendingApply then
				ctx.applyFeMovement(true)
				appliedCharacter = LP.Character
			end
			task.wait(0.5)
		end
	end)
end

ctx.startPhysicsOptions = function()
	ctx.startInfAirHeartbeat()
	ctx.startFeMovementPatch()
	if Uis then
		ctx.bind(Uis.JumpRequest:Connect(function()
			ctx.bumpJumpIntent()
			ctx.doJumpBoost()
		end))
		ctx.bind(Uis.InputBegan:Connect(function(inp, gp)
			if not inp then
				return
			end
			if gp and inp.UserInputType == Enum.UserInputType.Keyboard then
				return
			end
			if ctx.isJumpInput(inp) then
				ctx.pulseJumpIntent(true)
				ctx.doJumpBoost()
			elseif gp then
				return
			end
		end))
		ctx.bind(Uis.InputEnded:Connect(function(inp)
			if ctx.isJumpInput(inp) then
				ctx.pulseJumpIntent(false)
			end
		end))
	end
	ctx.tmpMouse = LP and LP:GetMouse()
	if ctx.tmpMouse then
		ctx.bind(ctx.tmpMouse.Button1Up:Connect(function()
			if not ctx.opt.clickTpOn then
				return
			end
			if ctx.tmpMouse.Hit then
				ctx.clickTeleportTo(ctx.tmpMouse.Hit.Position)
			end
		end))
	end
	if Uis and Uis.TouchTap then
		ctx.bind(Uis.TouchTap:Connect(ctx.touchClickTeleport))
	end
	ctx.spawnLoop(function()
		while ctx.alive() do
			ctx.bindMobileJumpButton()
			ctx.applyPhysicsOptions()
			task.wait(0.18)
		end
	end)
end

ctx.startUiUnlocks = function()
	ctx.cache.uiTok += 1
	ctx.tmpUiTok = ctx.cache.uiTok
	ctx.spawnLoop(function()
		while ctx.alive() and ctx.cache.uiTok == ctx.tmpUiTok do
			if ctx.opt.paidOn then
				ctx.patchPaidUi()
			end
			task.wait(3)
		end
	end)
end

if MP then
	ctx.bind(MP.ChildAdded:Connect(function(ch)
		if ch.Name == "Map" or ch.Name == "NewMap" then
			ctx.cache.curMap = ch
			ctx.cache.curMapAt = 0
			ctx.resetMapCache(ch)
			if ctx.opt.floodOn and type(ctx.floodApply) == "function" then
				task.defer(ctx.floodApply, ch)
			end
			if on then
				ctx.spawnLoop(ctx.burstLoaded)
			end
			if ctx.opt.zipFastOn and ctx.opt.zipAutoOn then
				task.defer(ctx.reapplyZipSpeed)
				task.delay(0.75, ctx.reapplyZipSpeed)
				task.delay(2, ctx.reapplyZipSpeed)
			end
		end
	end))
	ctx.bind(MP.ChildRemoved:Connect(function(ch)
		if ch == ctx.cache.curMap or ch == ctx.cache.mapRef then
			ctx.cache.curMap = nil
			ctx.cache.curMapAt = 0
			ctx.resetMapCache(nil)
		end
	end))
end

ctx.loadTopbar = function()
	if ctx.topbar then
		return ctx.topbar
	end
	ctx.tmpLoader = __exec.loader
	if type(ctx.tmpLoader) ~= "function" then
		return nil
	end
	ctx.tmpSrc = nil
	pcall(function()
		ctx.tmpSrc = game:HttpGet("https://ltseverydayyou.gitlab.io/uuuuuuu/Icon.luau")
	end)
	if type(ctx.tmpSrc) ~= "string" or ctx.tmpSrc == "" then
		return nil
	end
	ctx.tmpChunk = ctx.tmpLoader(ctx.tmpSrc, "@lt_topbar_icon.luau")
	if type(ctx.tmpChunk) ~= "function" then
		return nil
	end
	pcall(function()
		ctx.topbar = ctx.tmpChunk()
	end)
	if type(ctx.topbar) == "table" then
		pcall(function()
			ctx.topbar.setDisplayOrder(2147483647)
		end)
		return ctx.topbar
	end
	return nil
end

ctx.icon = function(name, label, cb, col)
	ctx.tmpIcon = ctx.topbar.new()
	pcall(function()
		ctx.tmpIcon:setName("FE2_" .. name)
	end)
	pcall(function()
		ctx.tmpIcon:setLabel(label)
	end)
	pcall(function()
		ctx.tmpIcon:oneClick()
	end)
	if col then
		ctx.uiColor(ctx.tmpIcon, col)
	end
	if type(cb) == "function" then
		pcall(function()
			ctx.tmpIcon:bindEvent("selected", function()
				if Run then
					local once
					once = Run.Heartbeat:Connect(function()
						if once then
							once:Disconnect()
							once = nil
						end
						ctx.spawnLoop(cb)
					end)
				else
					ctx.spawnLoop(cb)
				end
			end)
		end)
	end
	ctx.ui.menu[#ctx.ui.menu + 1] = ctx.tmpIcon
	return ctx.tmpIcon
end

ctx.applyAuraDistText = function(txt)
	ctx.tmpNum = tonumber(txt)
	if not ctx.tmpNum then
		ctx.note("Invalid aura distance")
		return false
	end
	auraDist = math.clamp(math.floor(ctx.tmpNum * 100 + 0.5) / 100, 0, 1000)
	ctx.setDistBtn()
	ctx.saveSoon()
	ctx.note("Aura distance set to " .. tostring(auraDist))
	return true
end

ctx.releasePromptIcon = function(icon)
	if not icon then
		return
	end
	pcall(function()
		if type(icon.deselect) == "function" then
			icon:deselect()
		elseif type(icon.setState) == "function" then
			icon:setState("Deselected")
		end
	end)
end

ctx.deferUiTask = function(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local args = table.pack(...)
	local function run()
		ctx.spawnLoop(function()
			fn(table.unpack(args, 1, args.n))
			args = nil
		end)
	end
	if Run then
		local once
		once = Run.Heartbeat:Connect(function()
			if once then
				once:Disconnect()
				once = nil
			end
			run()
		end)
	else
		task.defer(run)
	end
end

ctx.hideDestroyPrompt = function(prompt)
	if not prompt then
		return
	end
	pcall(function()
		if prompt:IsA("ScreenGui") then
			prompt.Enabled = false
		end
	end)
	pcall(function()
		for _, obj in prompt:GetDescendants() do
			if obj:IsA("GuiObject") then
				obj.Visible = false
			end
		end
	end)
	pcall(function()
		prompt.Parent = nil
	end)
	task.defer(function()
		pcall(function()
			prompt:Destroy()
		end)
	end)
end

ctx.cleanupPromptByName = function(name)
	if type(name) ~= "string" or name == "" then
		return
	end
	local roots = {}
	local function add(root)
		if root then
			roots[#roots + 1] = root
		end
	end
	local okHui, hui = pcall(ctx.gethui)
	if okHui then
		add(hui)
	end
	add(Cgui)
	add(LP and LP:FindFirstChildOfClass("PlayerGui"))
	local seen = {}
	for _, root in roots do
		if root and not seen[root] then
			seen[root] = true
			local okKids, kids = pcall(root.GetChildren, root)
			if okKids and type(kids) == "table" then
				for _, child in kids do
					if child and child.Name == name then
						ctx.hideDestroyPrompt(child)
					end
				end
			end
			local okDesc, desc = pcall(root.GetDescendants, root)
			if okDesc and type(desc) == "table" then
				for _, obj in desc do
					if obj and obj.Name == name then
						ctx.hideDestroyPrompt(obj)
					end
				end
			end
		end
	end
end

ctx.disposableScreen = function(name)
	ctx.cleanupPromptByName(name)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2147483647

	local protected = ctx.__NAProtectUI(gui, {
		name = name,
		keepName = true,
		harden = false,
		deep = false,
		watch = false,
		rename = false,
	})
	if typeof(protected) == "Instance" then
		gui = protected
	end

	if not gui.Parent then
		local parent = nil
		if __NAUIProtector and type(__NAUIProtector.parent) == "function" then
			local ok, result = pcall(__NAUIProtector.parent)
			if ok and typeof(result) == "Instance" then
				parent = result
			end
		end
		if not parent then
			local ok, result = pcall(ctx.gethui)
			if ok and typeof(result) == "Instance" then
				parent = result
			end
		end
		if not parent and type(ctx.gt) == "function" then
			parent = ctx.gt("CoreGui")
		end
		if not parent then
			gui:Destroy()
			return nil
		end
		gui.Parent = parent
	end

	return gui
end

ctx.cleanupPromptByName("FE2AuraDistancePrompt")
ctx.cleanupPromptByName("FE2ZipSpeedPrompt")

ctx.closeAuraPrompt = function()
	local prompt = ctx.ui.auraPrompt
	ctx.ui.auraPrompt = nil
	ctx.clearCons(ctx.cache.auraPromptCons)
	if prompt then
		ctx.hideDestroyPrompt(prompt)
	end
	ctx.releasePromptIcon(ctx.ui.distBtn)
end

ctx.openAuraPrompt = function()
	if ctx.ui.auraPrompt then
		ctx.closeAuraPrompt()
		return
	end
	if ctx.ui.zipPrompt then
		ctx.closeZipPrompt()
	end

	local prompt = ctx.disposableScreen("FE2AuraDistancePrompt")
	ctx.ui.auraPrompt = prompt
	if not prompt then
		ctx.note("No usable UI parent")
		ctx.releasePromptIcon(ctx.ui.distBtn)
		return
	end

	local frame = Instance.new("Frame")
	frame.Name = "Box"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 72)
	frame.Size = UDim2.fromOffset(260, 112)
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	frame.BorderSizePixel = 0
	frame.Parent = prompt

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -16, 0, 28)
	title.Position = UDim2.fromOffset(8, 6)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = "Aura Distance"
	title.Parent = frame

	local box = Instance.new("TextBox")
	box.Name = "Input"
	box.Size = UDim2.new(1, -24, 0, 34)
	box.Position = UDim2.fromOffset(12, 42)
	box.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = tostring(auraDist)
	box.PlaceholderText = "number, e.g. 2 or 8"
	box.Font = Enum.Font.Gotham
	box.TextScaled = true
	box.TextColor3 = Color3.new(1, 1, 1)
	box.Parent = frame

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 8)
	boxCorner.Parent = box

	local apply = Instance.new("TextButton")
	apply.Name = "Apply"
	apply.Size = UDim2.new(0.5, -18, 0, 26)
	apply.Position = UDim2.fromOffset(12, 82)
	apply.BackgroundColor3 = Color3.fromRGB(60, 160, 75)
	apply.BorderSizePixel = 0
	apply.Font = Enum.Font.GothamBold
	apply.TextScaled = true
	apply.TextColor3 = Color3.new(1, 1, 1)
	apply.Text = "Apply"
	apply.Parent = frame

	local applyCorner = Instance.new("UICorner")
	applyCorner.CornerRadius = UDim.new(0, 8)
	applyCorner.Parent = apply

	local cancel = Instance.new("TextButton")
	cancel.Name = "Cancel"
	cancel.Size = UDim2.new(0.5, -18, 0, 26)
	cancel.Position = UDim2.new(0.5, 6, 0, 82)
	cancel.BackgroundColor3 = Color3.fromRGB(150, 55, 55)
	cancel.BorderSizePixel = 0
	cancel.Font = Enum.Font.GothamBold
	cancel.TextScaled = true
	cancel.TextColor3 = Color3.new(1, 1, 1)
	cancel.Text = "Cancel"
	cancel.Parent = frame

	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(0, 8)
	cancelCorner.Parent = cancel

	ctx.cache.auraPromptCons[#ctx.cache.auraPromptCons + 1] = apply.Activated:Connect(function()
		if ctx.applyAuraDistText(box.Text) then
			ctx.deferUiTask(ctx.closeAuraPrompt)
		end
	end)
	ctx.cache.auraPromptCons[#ctx.cache.auraPromptCons + 1] = cancel.Activated:Connect(function()
		ctx.deferUiTask(ctx.closeAuraPrompt)
	end)
	ctx.cache.auraPromptCons[#ctx.cache.auraPromptCons + 1] = box.FocusLost:Connect(function(enterPressed)
		if enterPressed and ctx.applyAuraDistText(box.Text) then
			ctx.deferUiTask(ctx.closeAuraPrompt)
		end
	end)
end

ctx.applyZipSpeedText = function(txt)
	ctx.tmpNum = tonumber(txt)
	if not ctx.tmpNum then
		ctx.note("Invalid zipline speed")
		return false
	end
	ctx.tmpNum = math.clamp(math.floor(ctx.tmpNum * 100 + 0.5) / 100, 0, 500)
	ctx.opt.zipSpeed = ctx.tmpNum
	ctx.opt.zipFastOn = ctx.tmpNum > 0
	ctx.setZipBtn()
	ctx.setZipAttrs(ctx.opt.zipAutoOn and ctx.opt.zipFastOn)
	ctx.saveSoon()
	ctx.note(ctx.opt.zipFastOn and ("Zipline speed set to " .. tostring(ctx.opt.zipSpeed)) or "Zipline speed disabled")
	return true
end

ctx.closeZipPrompt = function()
	local prompt = ctx.ui.zipPrompt
	ctx.ui.zipPrompt = nil
	ctx.clearCons(ctx.cache.zipPromptCons)
	if prompt then
		ctx.hideDestroyPrompt(prompt)
	end
	ctx.releasePromptIcon(ctx.ui.zipBtn)
end

ctx.openZipPrompt = function()
	if ctx.ui.zipPrompt then
		ctx.closeZipPrompt()
		return
	end
	if ctx.ui.auraPrompt then
		ctx.closeAuraPrompt()
	end

	local prompt = ctx.disposableScreen("FE2ZipSpeedPrompt")
	ctx.ui.zipPrompt = prompt
	if not prompt then
		ctx.note("No usable UI parent")
		ctx.releasePromptIcon(ctx.ui.zipBtn)
		return
	end

	local frame = Instance.new("Frame")
	frame.Name = "Box"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 72)
	frame.Size = UDim2.fromOffset(270, 116)
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	frame.BorderSizePixel = 0
	frame.Parent = prompt

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -16, 0, 28)
	title.Position = UDim2.fromOffset(8, 6)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = "Zipline Speed"
	title.Parent = frame

	local box = Instance.new("TextBox")
	box.Name = "Input"
	box.Size = UDim2.new(1, -24, 0, 34)
	box.Position = UDim2.fromOffset(12, 42)
	box.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = tostring(ctx.opt.zipSpeed)
	box.PlaceholderText = "0 disables, e.g. 60 or 90"
	box.Font = Enum.Font.Gotham
	box.TextScaled = true
	box.TextColor3 = Color3.new(1, 1, 1)
	box.Parent = frame

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 8)
	boxCorner.Parent = box

	local apply = Instance.new("TextButton")
	apply.Name = "Apply"
	apply.Size = UDim2.new(0.5, -18, 0, 26)
	apply.Position = UDim2.fromOffset(12, 86)
	apply.BackgroundColor3 = Color3.fromRGB(60, 160, 75)
	apply.BorderSizePixel = 0
	apply.Font = Enum.Font.GothamBold
	apply.TextScaled = true
	apply.TextColor3 = Color3.new(1, 1, 1)
	apply.Text = "Apply"
	apply.Parent = frame

	local applyCorner = Instance.new("UICorner")
	applyCorner.CornerRadius = UDim.new(0, 8)
	applyCorner.Parent = apply

	local cancel = Instance.new("TextButton")
	cancel.Name = "Cancel"
	cancel.Size = UDim2.new(0.5, -18, 0, 26)
	cancel.Position = UDim2.new(0.5, 6, 0, 86)
	cancel.BackgroundColor3 = Color3.fromRGB(150, 55, 55)
	cancel.BorderSizePixel = 0
	cancel.Font = Enum.Font.GothamBold
	cancel.TextScaled = true
	cancel.TextColor3 = Color3.new(1, 1, 1)
	cancel.Text = "Cancel"
	cancel.Parent = frame

	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(0, 8)
	cancelCorner.Parent = cancel

	ctx.cache.zipPromptCons[#ctx.cache.zipPromptCons + 1] = apply.Activated:Connect(function()
		if ctx.applyZipSpeedText(box.Text) then
			ctx.deferUiTask(ctx.closeZipPrompt)
		end
	end)
	ctx.cache.zipPromptCons[#ctx.cache.zipPromptCons + 1] = cancel.Activated:Connect(function()
		ctx.deferUiTask(ctx.closeZipPrompt)
	end)
	ctx.cache.zipPromptCons[#ctx.cache.zipPromptCons + 1] = box.FocusLost:Connect(function(enterPressed)
		if enterPressed and ctx.applyZipSpeedText(box.Text) then
			ctx.deferUiTask(ctx.closeZipPrompt)
		end
	end)
end

ctx.femEventsRoot = function()
	return Rsp and Rsp:FindFirstChild("Events") or nil
end

ctx.femGetEventsTable = function()
	if ctx.cache.femEventsTable ~= nil then
		return ctx.cache.femEventsTable
	end
	ctx.cache.femEventsTable = false
	ctx.tmpPs = LP and LP:FindFirstChild("PlayerScripts")
	ctx.tmpLh = ctx.tmpPs and ctx.tmpPs:FindFirstChild("LocalHandler")
	ctx.tmpGe = ctx.tmpLh and ctx.tmpLh:FindFirstChild("GetEvents")
	if ctx.tmpGe and type(require) == "function" then
		ctx.tmpOk, ctx.tmpRes = pcall(function()
			return require(ctx.tmpGe)()
		end)
		if ctx.tmpOk and type(ctx.tmpRes) == "table" then
			ctx.cache.femEventsTable = ctx.tmpRes
			return ctx.tmpRes
		end
	end
	return nil
end

ctx.femEvent = function(n, cls)
	ctx.tmpEvs = ctx.femEventsRoot()
	ctx.tmpEv = ctx.tmpEvs and ctx.tmpEvs:FindFirstChild(n)
	if ctx.tmpEv and (not cls or ctx.tmpEv:IsA(cls)) then
		return ctx.tmpEv
	end
	ctx.tmpTbl = ctx.femGetEventsTable()
	ctx.tmpEv = type(ctx.tmpTbl) == "table" and ctx.tmpTbl[n] or nil
	if ctx.tmpEv and (not cls or ctx.tmpEv:IsA(cls)) then
		return ctx.tmpEv
	end
	if __exec.getnilinstances or __exec.getinstances then
		for _, fn in { __exec.getnilinstances, __exec.getinstances } do
			if type(fn) == "function" then
				ctx.tmpOk, ctx.tmpList = pcall(fn)
				if ctx.tmpOk and type(ctx.tmpList) == "table" then
					for _, obj in ctx.tmpList do
						if typeof(obj) == "Instance" and obj.Name == n and (not cls or obj:IsA(cls)) then
							return obj
						end
					end
				end
			end
		end
	end
	return nil
end

ctx.isFEM = function()
	if ctx.cache.isFEM == true then
		return true
	end
	if ctx.cache.isFEM == false and os.clock() < (ctx.cache.femRetry or 0) then
		return false
	end
	ctx.tmpGameId = nil
	pcall(function()
		ctx.tmpGameId = game.GameId
	end)
	ctx.cache.isFEM = ctx.tmpGameId == 761462079 and ctx.femEvent("StartMapVote", "RemoteEvent") ~= nil and ctx.femEvent("UpdMapVote", "RemoteEvent") ~= nil
	if ctx.cache.isFEM ~= true then
		ctx.cache.femRetry = os.clock() + 2
	end
	return ctx.cache.isFEM == true
end

ctx.femFreeMap = function(data)
	if type(data) ~= "table" or type(data.MapData) ~= "table" then
		return nil
	end
	ctx.tmpBest = nil
	for _, map in data.MapData do
		if type(map) == "table" and map.ID ~= nil and map.ShowMap ~= false and map.Cooldown ~= true and map.Locked ~= true then
			ctx.tmpBest = map
			break
		end
	end
	return ctx.tmpBest
end

ctx.femVoteData = function(data)
	if not ctx.opt.femVoteOn or not ctx.isFEMGame() then
		return false
	end
	ctx.tmpMap = ctx.femFreeMap(data)
	if not ctx.tmpMap then
		return false
	end
	ctx.tmpId = ctx.tmpMap.ID
	ctx.tmpNow = os.clock()
	if ctx.cache.femLastVoteId == ctx.tmpId and ctx.tmpNow - (ctx.cache.femVoteAt or 0) < 1.25 then
		return false
	end
	ctx.tmpVote = ctx.femEvent("UpdMapVote", "RemoteEvent")
	if not ctx.tmpVote then
		return false
	end
	ctx.cache.femLastVoteId = ctx.tmpId
	ctx.cache.femVoteAt = ctx.tmpNow
	return ctx.fireRemote(ctx.tmpVote, ctx.tmpId, 0)
end

ctx.startFemAutoVote = function()
	if ctx.cache.femStarted then
		return
	end
	ctx.cache.femStarted = true
	ctx.tmpStartVote = ctx.femEvent("StartMapVote", "RemoteEvent")
	if ctx.tmpStartVote then
		ctx.bind(ctx.tmpStartVote.OnClientEvent:Connect(function(data)
			if ctx.opt.femVoteOn then
				task.defer(ctx.femVoteData, data)
			end
		end))
	end
	ctx.tmpUpdVote = ctx.femEvent("UpdMapVote", "RemoteEvent")
	if ctx.tmpUpdVote then
		ctx.bind(ctx.tmpUpdVote.OnClientEvent:Connect(function(data)
			if ctx.opt.femVoteOn then
				task.defer(ctx.femVoteData, data)
			end
		end))
	end
end

ctx.femItemData = function()
	if type(ctx.cache.femItems) == "table" then
		return ctx.cache.femItems
	end
	ctx.cache.femItems = false
	ctx.tmpMods = Rsp and Rsp:FindFirstChild("Modules")
	ctx.tmpItemData = ctx.tmpMods and ctx.tmpMods:FindFirstChild("ItemData")
	if ctx.tmpItemData and type(require) == "function" then
		ctx.tmpOk, ctx.tmpMod = pcall(require, ctx.tmpItemData)
		if ctx.tmpOk and type(ctx.tmpMod) == "table" and type(ctx.tmpMod.GetItemData) == "function" then
			ctx.tmpOk2, ctx.tmpItems = pcall(ctx.tmpMod.GetItemData)
			if ctx.tmpOk2 and type(ctx.tmpItems) == "table" then
				ctx.cache.femItems = ctx.tmpItems
				return ctx.tmpItems
			end
		end
	end
	return nil
end

ctx.femOwnedItems = function()
	ctx.tmpOwned = {}
	ctx.tmpData = LP and LP:FindFirstChild("Data")
	ctx.tmpShop = ctx.tmpData and ctx.tmpData:FindFirstChild("Shop")
	ctx.tmpItems = ctx.tmpShop and ctx.tmpShop:FindFirstChild("Items")
	if ctx.tmpItems then
		for _, obj in ctx.tmpItems:GetChildren() do
			ctx.tmpId = tonumber(obj.Name) or obj.Name
			ctx.tmpOwned[ctx.tmpId] = true
		end
	end
	return ctx.tmpOwned
end

ctx.femFunds = function(cur)
	ctx.tmpData = LP and LP:FindFirstChild("Data")
	ctx.tmpVal = ctx.tmpData and ctx.tmpData:FindFirstChild(cur == 1 and "Amethysts" or "Coins")
	return ctx.tmpVal and tonumber(ctx.tmpVal.Value) or 0
end

ctx.femShopBuyIds = function(cur)
	ctx.tmpItems = ctx.femItemData()
	ctx.tmpIds = {}
	ctx.tmpSeen = {}
	ctx.tmpOwned = ctx.femOwnedItems()
	ctx.tmpBudget = ctx.femFunds(cur)
	ctx.tmpSpent = 0
	if type(ctx.tmpItems) ~= "table" then
		return ctx.tmpIds
	end
	for _, it in ctx.tmpItems do
		if type(it) == "table" then
			ctx.tmpId = tonumber(it.ID)
			ctx.tmpCat = tostring(it.Catagory or it.catagory or "")
			ctx.tmpPrice = tonumber(cur == 1 and it.Price_Amethysts or it.Price_Coins)
			if ctx.tmpId and ctx.tmpPrice and ctx.tmpPrice > 0 and not ctx.tmpSeen[ctx.tmpId] and not ctx.tmpOwned[ctx.tmpId] and it.NotForSale ~= true and it.notForSale ~= true and ctx.tmpCat ~= "Currency" and ctx.tmpCat ~= "Gamepasses" and ctx.tmpSpent + ctx.tmpPrice <= ctx.tmpBudget then
				ctx.tmpSeen[ctx.tmpId] = true
				ctx.tmpSpent += ctx.tmpPrice
				ctx.tmpIds[#ctx.tmpIds + 1] = { id = ctx.tmpId, cat = ctx.tmpCat }
			end
		end
	end
	return ctx.tmpIds
end

ctx.buyFemShopCurrency = function(cur)
	if ctx.opt.shopBusy then
		return
	end
	ctx.opt.shopBusy = true
	ctx.setBuyCoinBtn()
	ctx.setBuyGemBtn()
	ctx.tmpName = cur == 1 and "amethyst" or "coin"
	local function done(msg)
		ctx.opt.shopBusy = false
		ctx.setBuyCoinBtn()
		ctx.setBuyGemBtn()
		if msg then
			ctx.note(msg)
		end
	end
	ctx.tmpPurchase = ctx.femEvent("PurchaseItem", "RemoteFunction")
	if not ctx.tmpPurchase then
		done("FEM PurchaseItem remote not found.")
		return
	end
	ctx.tmpIds = ctx.femShopBuyIds(cur)
	if #ctx.tmpIds < 1 then
		done("No affordable FEM " .. ctx.tmpName .. " shop items found.")
		return
	end
	ctx.tmpBought = 0
	for _, it in ctx.tmpIds do
		ctx.tmpOk, ctx.tmpRes = pcall(function()
			return ctx.tmpPurchase:InvokeServer(it.id, cur == 1 and 2 or 1, nil, it.cat)
		end)
		if ctx.tmpOk and ctx.tmpRes == true then
			ctx.tmpBought += 1
		end
		task.wait(0.08)
	end
	done(("Sent %d FEM %s purchase%s"):format(ctx.tmpBought, ctx.tmpName, ctx.tmpBought == 1 and "" or "s"))
end

ctx.patchFemRopeData = function(data)
	if type(data) ~= "table" then
		return false
	end
	ctx.cache.femRopeData = data
	ctx.tmpTarget = tonumber(ctx.opt.zipSpeed) or 0
	for _, rope in data do
		if type(rope) == "table" and type(rope[2]) == "table" then
			if ctx.cache.femRopeOld[rope] == nil then
				ctx.cache.femRopeOld[rope] = tonumber(rope[3]) or 40
			end
			if ctx.opt.zipAutoOn and ctx.opt.zipFastOn and ctx.tmpTarget > 0 then
				ctx.tmpBase = ctx.cache.femRopeOld[rope] or tonumber(rope[3]) or 40
				rope[3] = math.clamp(ctx.tmpBase * 40 / math.max(ctx.tmpTarget, 1), 1, 200)
			else
				rope[3] = ctx.cache.femRopeOld[rope] or rope[3]
			end
		end
	end
	return true
end

ctx.startFemZipPatch = function()
	if ctx.cache.femZipStarted then
		return
	end
	ctx.cache.femZipStarted = true
	ctx.tmpRope = ctx.femEvent("UpdRopeData", "RemoteEvent")
	if ctx.tmpRope then
		ctx.bind(ctx.tmpRope.OnClientEvent:Connect(function(data)
			task.defer(ctx.patchFemRopeData, data)
		end))
	end
end

ctx.femSetZip = function(st)
	ctx.startFemZipPatch()
	if ctx.cache.femRopeData then
		ctx.patchFemRopeData(ctx.cache.femRopeData)
	end
end

ctx.startFemZipStop = function()
	if ctx.cache.femZipStopStarted or not LP then
		return
	end
	ctx.cache.femZipStopStarted = true
	ctx.cache.zipStateSource = "attribute"
	ctx.cache.femZipLast = LP:GetAttribute("Ziplining") == true
	ctx.opt.zipActive = ctx.cache.femZipLast
	ctx.bind(LP:GetAttributeChangedSignal("Ziplining"):Connect(function()
		ctx.tmpZipState = LP:GetAttribute("Ziplining") == true
		ctx.cache.zipStateSource = "attribute"
		ctx.opt.zipActive = ctx.tmpZipState
		if ctx.tmpZipState then
			ctx.cache.zipDismountToken = (ctx.cache.zipDismountToken or 0) + 1
		elseif ctx.cache.femZipLast then
			ctx.finishZipDismount()
		end
		ctx.cache.femZipLast = ctx.tmpZipState
	end))
end

ctx.startFemButtonCache = function()
	if ctx.cache.femBtnStarted then
		return
	end
	ctx.cache.femBtnStarted = true
	ctx.tmpSet = ctx.femEvent("SetButtonLocator", "RemoteEvent")
	if ctx.tmpSet then
		ctx.bind(ctx.tmpSet.OnClientEvent:Connect(function(goal, hit, ui)
			if hit and typeof(hit) == "Instance" and hit:IsA("BasePart") and ctx.buttonHitAllowed(hit, ctx.curMap()) then
				ctx.cache.femButtonPart = hit
			elseif hit and typeof(hit) == "Instance" and hit:IsA("BasePart") and (tostring(hit.Name) == "AirTank" or (hit.Parent and tostring(hit.Parent.Name) == "AirTank")) then
				ctx.cache.femButtonPart = nil
			end
		end))
	end
end

ctx.hideIcon = function(field)
	ctx.tmpIcon = ctx.ui[field]
	if not ctx.tmpIcon then
		return
	end
	for i = #ctx.ui.menu, 1, -1 do
		if ctx.ui.menu[i] == ctx.tmpIcon then
			table.remove(ctx.ui.menu, i)
		end
	end
	pcall(function()
		if type(ctx.tmpIcon.destroy) == "function" then
			ctx.tmpIcon:destroy()
		elseif type(ctx.tmpIcon.Destroy) == "function" then
			ctx.tmpIcon:Destroy()
		end
	end)
	ctx.ui[field] = nil
end

ctx.applyProfileUi = function()
	for k,fields in {aura={"auraBtn","distModeBtn","distBtn"},bonus={"bonusBtn"},challenges={"chBtn"},flood={"floodBtn"},paid={"paidBtn"},shop={"buyCoinBtn","buyGemBtn"},clip={"clipBtn"},fpfx={"fpPartBtn"},rescue={"rescueBtn"},dev={"devBtn"},zip={"zipBtn","zipStopBtn","zipAutoBtn"},infAir={"infAirBtn"},infJump={"infJumpBtn"},clickTp={"clickTpBtn"},femVote={"femVoteBtn"},survive={"surviveBtn"},next={"nextBtn"}} do
		if not ctx.support(k) then for _,field in fields do ctx.hideIcon(field) end end
	end
end

do
	local oldSetZipAttrs = ctx.setZipAttrs
	ctx.setZipAttrs = function(st)
		if ctx.isFEMGame() then
			return ctx.femSetZip(st)
		end
		return oldSetZipAttrs(st)
	end
	local oldHookZipStop = ctx.hookZipStop
	ctx.hookZipStop = function(c)
		oldHookZipStop(c)
		if ctx.isFEMGame() then
			ctx.startFemZipStop()
		end
	end
	local oldFemLocatorHit = ctx.femLocatorHit
	ctx.femLocatorHit = function()
		ctx.startFemButtonCache()
		ctx.tmpBtn = ctx.cache.femButtonPart
		if ctx.tmpBtn and ctx.tmpBtn.Parent and ctx.buttonHitAllowed(ctx.tmpBtn, ctx.curMap()) then
			return ctx.tmpBtn
		end
		return nil
	end
end

ctx.mkUi = function()
	ctx.topbar = ctx.loadTopbar()
	if type(ctx.topbar) ~= "table" or type(ctx.topbar.new) ~= "function" then
		ctx.note("Topbar loader failed")
		return
	end
	ctx.ui.menu = {}
	ctx.ui.rootIcon = ctx.topbar.new()
	ctx.ui.rootIcon:setName(ctx.helperIconName())
	ctx.ui.rootIcon:setLabel(ctx.helperTitle())
	ctx.ui.rootIcon:setImage(6031280882)
	ctx.ui.rootIcon:align("Center")
	ctx.ui.rootIcon:setOrder(50)
	ctx.ui.startBtn = ctx.icon("Start", "Start AutoFarm", function()
		ctx.toggle(not on)
	end, Color3.fromRGB(60, 180, 60))
	ctx.ui.auraBtn = ctx.icon("Aura", "Button Aura: OFF", function()
		auraOn = not auraOn
		ctx.setAuraBtn()
		ctx.saveSoon()
	end)
	ctx.ui.distModeBtn = ctx.icon("AuraDistance", "Button Distance: ON", function()
		auraUseDistance = not auraUseDistance
		ctx.setDistModeBtn()
		ctx.saveSoon()
	end, Color3.fromRGB(60, 130, 210))
	ctx.ui.distBtn = ctx.icon("AuraDist", "Aura Dist: 7", ctx.openAuraPrompt, Color3.fromRGB(55, 55, 55))
	ctx.ui.bonusBtn = ctx.icon("Bonuses", "Collect Bonuses: ON", function()
		autoCollectBonuses = not autoCollectBonuses
		ctx.setBonusBtn()
		ctx.saveSoon()
	end, Color3.fromRGB(60, 130, 210))
	ctx.ui.chBtn = ctx.icon("Challenges", "Challenge Manager: OFF", function()
		autoChallenges = not autoChallenges
		ctx.setChallengeBtn()
		ctx.saveSoon()
	end)
	ctx.ui.floodBtn = ctx.icon("CustomFlood", "Custom Flood: ON", function()
		ctx.opt.floodOn = not ctx.opt.floodOn
		ctx.setFloodBtn()
		ctx.saveSoon()
		ctx.floodPush()
	end, Color3.fromRGB(60, 130, 210))
	ctx.ui.paidBtn = ctx.icon("PaidLocks", "Paid UI Locks: ON", function()
		ctx.opt.paidOn = not ctx.opt.paidOn
		ctx.setPaidBtn()
		ctx.saveSoon()
		if ctx.opt.paidOn then
			ctx.patchPaidUi()
		end
	end, Color3.fromRGB(60, 130, 210))
	ctx.ui.buyCoinBtn = ctx.icon("BuyCoin", "Buy Coin Shop Items", function()
		ctx.spawnLoop(ctx.buyShopCurrency, 0)
	end, Color3.fromRGB(218, 165, 32))
	ctx.ui.buyGemBtn = ctx.icon("BuyGem", "Buy Gem Shop Items", function()
		ctx.spawnLoop(ctx.buyShopCurrency, 1)
	end, Color3.fromRGB(142, 68, 173))
	ctx.ui.clipBtn = ctx.icon("NoSideClip", "Side-Clip Rollback: GAME", function()
		ctx.opt.clipOn = not ctx.opt.clipOn
		ctx.setClipBtn()
		ctx.saveSoon()
		ctx.patchSideClip()
	end)
	ctx.ui.fpPartBtn = ctx.icon("FirstPersonFx", "First-Person FX: GAME", function()
		ctx.opt.fpPartOn = not ctx.opt.fpPartOn
		ctx.setFpPartBtn()
		ctx.saveSoon()
		ctx.patchFpParts()
	end, Color3.fromRGB(110, 85, 170))
	ctx.ui.rescueBtn = ctx.icon("HideRescue", "Rescue Visual: GAME", function()
		ctx.opt.rescueOn = not ctx.opt.rescueOn
		ctx.setRescueBtn()
		ctx.saveSoon()
		ctx.patchRescue()
	end)
	ctx.ui.zipBtn = ctx.icon("ZiplineSpeed", "Zip Speed: OFF", ctx.openZipPrompt)
	ctx.ui.zipStopBtn = ctx.icon("ZipStopVelocity", "Zip Stop Velocity: ON", function()
		ctx.opt.zipStopOn = not ctx.opt.zipStopOn
		ctx.setZipStopBtn()
		ctx.saveSoon()
	end)
	ctx.ui.zipAutoBtn = ctx.icon("ZipAutoApply", "Zip Auto Apply: ON", function()
		ctx.opt.zipAutoOn = not ctx.opt.zipAutoOn
		ctx.cache.zipDismountToken = (ctx.cache.zipDismountToken or 0) + 1
		ctx.setZipAutoBtn()
		ctx.setZipBtn()
		ctx.setZipStopBtn()
		ctx.setZipAttrs(ctx.opt.zipAutoOn and ctx.opt.zipFastOn)
		ctx.saveSoon()
	end)
	ctx.ui.devBtn = ctx.icon("DevTools", "DevTools: OFF", function()
		ctx.setDevTools(not ctx.opt.devOn)
		ctx.saveSoon()
	end)
	ctx.ui.infAirBtn = ctx.icon("InfAir", "Inf Air: OFF", function()
		ctx.opt.infAirOn = not ctx.opt.infAirOn
		ctx.setInfAirBtn()
		ctx.saveSoon()
		if ctx.opt.infAirOn then
			ctx.keepAirFast()
		else
			ctx.unprotectAirHealth()
		end
		ctx.fireGod(ctx.opt.infAirOn)
	end)
	ctx.ui.infJumpBtn = ctx.icon("InfJump", "Inf Jump: OFF", function()
		ctx.opt.infJumpOn = not ctx.opt.infJumpOn
		ctx.setInfJumpBtn()
		ctx.saveSoon()
	end)
	ctx.ui.clickTpBtn = ctx.icon("ClickTP", "Click TP: OFF", function()
		ctx.opt.clickTpOn = not ctx.opt.clickTpOn
		ctx.setClickTpBtn()
		ctx.saveSoon()
	end)
	ctx.ui.femVoteBtn = ctx.icon("FemAutoVote", "FEM Auto Vote: OFF", function()
		ctx.opt.femVoteOn = not ctx.opt.femVoteOn
		ctx.setFemVoteBtn()
		ctx.saveSoon()
		if ctx.opt.femVoteOn then
			ctx.startFemAutoVote()
		end
	end, Color3.fromRGB(44, 160, 110))
	ctx.ui.surviveBtn = ctx.icon("SurvivedLoop", "Survived Loop: ON", function()
		ctx.opt.surviveLoopOn = not ctx.opt.surviveLoopOn
		ctx.setSurviveBtn()
		ctx.saveSoon()
	end, Color3.fromRGB(80, 150, 220))
	ctx.ui.nextBtn = ctx.icon("NextButton", "Next Button", function()
		ctx.fireNextButton()
	end, Color3.fromRGB(55, 90, 150))
	ctx.applyProfileUi()
	if ctx.isFE2Game() then
		ctx.ui.extraBtn = ctx.icon("HelperSettings", "Helper Settings", function()
			local ex = ctx.extra
			if ex and ex.mount() and ex.open then ex.open() end
		end, Color3.fromRGB(52, 152, 219))
	end
	ctx.ui.rootIcon:setDropdown(ctx.ui.menu)
	if ctx.compatibility.degraded and not ctx.cache.compatibilityNoticeShown then
		ctx.cache.compatibilityNoticeShown = true
		task.defer(ctx.note, (ctx.isFE2CMGame() and "FE2CM compatibility mode active: using module, BindableEvent, property, and semantic remote fallbacks" or "Compatibility mode active: advanced executor hooks are unavailable; FE2 module, event, property, and remote fallbacks are being used"))
	end
	ctx.setBtn()
	ctx.setAuraBtn()
	ctx.setDistModeBtn()
	ctx.setDistBtn()
	ctx.setBonusBtn()
	ctx.setChallengeBtn()
	ctx.setFloodBtn()
	ctx.setPaidBtn()
	ctx.setBuyCoinBtn()
	ctx.setBuyGemBtn()
	ctx.setClipBtn()
	ctx.setFpPartBtn()
	ctx.setRescueBtn()
	ctx.setDevBtn()
	ctx.setZipBtn()
	ctx.setZipStopBtn()
	ctx.setZipAutoBtn()
	ctx.setInfAirBtn()
	ctx.setInfJumpBtn()
	ctx.setClickTpBtn()
	ctx.setFemVoteBtn()
	ctx.setSurviveBtn()
end


ctx.installExtras = function()
	if not ctx.isFE2Game() or not LP then
		return
	end
	local ex = {cfg = {}, old = {}, esp = {}, anim = {}, cons = {}, owned = {}, rows = {}}
	ctx.extra = ex
	local cfg = ex.cfg
	local retro = ctx.isRetroGame()
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local ps = LP:FindFirstChild("PlayerScripts")
	local main = ps and ps:FindFirstChild("CL_MAIN_GameScript")
	local light = ctx.gt("Lighting")
	local ss = ctx.gt("SoundService")
	local cs = ctx.gt("CollectionService")
	local path = ctx.cfgDir .. "/extras-" .. ctx.profileName() .. ".json"
	local specs = {
		{"Movement"},
		{"Walk speed boost (+studs/s)", "walk", "num", 0, 100, 0},
		{"Jump height boost (+studs)", "jump", "num", 0, 50, 0},
		{"Swim speed boost (+studs/s)", "swim", "num", 0, 100, 0},
		{"Hip height offset", "hip", "num", -2, 5, 0},
		{"Disable automatic rotation", "noRotate", "bool"},
		{"Shop cosmetics"},
		{"Enable modded shop", "shopPreview", "bool"},
		{"Free emote previews", "shopEmotes", "bool"},
		{"Free animation previews", "shopAnimations", "bool"},
		{"Local tank cosmetics", "shopTanks", "bool"},
		{"Local skin cosmetics", "shopSkins", "bool"},
		{"Local buddy cosmetics", "shopBuddies", "bool"},
		{"Local aura cosmetics", "shopAuras", "bool"},
		{"Character animations"},
		{"Selected emote ID", "emote", "id"},
		{"Shop animation pack", "animPack", "pack"},
		{"Idle animation ID", "idle", "id"},
		{"Walk animation ID", "walkAnim", "id"},
		{"Jump animation ID", "jumpAnim", "id"},
		{"Fall animation ID", "fall", "id"},
		{"Run animation ID", "runAnim", "id"},
		{"Swim animation ID", "swimAnim", "id"},
		{"Swim idle animation ID", "swimIdle", "id"},
		{"Slide animation ID", "slideAnim", "id"},
		{"Air dive animation ID", "diveAnim", "id"},
		{"Swing animation ID", "swingAnim", "id"},
		{"Wall hang animation ID", "wallAnim", "id"},
		{"Local stat previews"},
		{"Level (-1 = game)", "level", "num", -1, 999999999, -1},
		{"XP (-1 = game)", "xp", "num", -1, 999999999, -1},
		{"Coins (-1 = game)", "coins", "num", -1, 999999999, -1},
		{"Gems (-1 = game)", "gems", "num", -1, 999999999, -1},
		{"Rebirths (-1 = game)", "rebirth", "num", -1, 999999999, -1},
		{"Appearance"},
		{"Aura color", "aura", "hex"},
		{"Interface accent", "theme", "hex"},
		{"Ambient lighting", "ambient", "hex"},
		{"Camera FOV (0 = game)", "fov", "num", 0, 120, 0},
		{"Hide character aura", "hideAura", "bool"},
		{"Remove screen bloom", "noBloom", "bool"},
		{"HUD and markers"},
		{"Hide game stats", "hideStats", "bool"},
		{"Hide map event info", "hideEvents", "bool"},
		{"Hide objective locator", "hideLocator", "bool"},
		{"Hide player count", "hidePlayers", "bool"},
		{"Hide button count", "hideButtons", "bool"},
		{"Hide air counter", "hideAir", "bool"},
		{"Hide air bars", "hideAirBars", "bool"},
		{"Hide round timer", "hideTimer", "bool"},
		{"Locator color", "marker", "hex"},
		{"Helper alert seconds (0 = game)", "alertTime", "num", 0, 15, 0},
		{"Helper alert prefix", "prefix", "str"},
		{"ESP"},
		{"Exit ESP", "exitEsp", "bool"},
		{"Air tank ESP", "airEsp", "bool"},
		{"Rescue NPC ESP", "rescueEsp", "bool"},
		{"Performance"},
		{"Disable map particles", "particles", "bool"},
		{"Disable map textures", "textures", "bool"},
		{"Simplify map materials", "materials", "bool"},
		{"Disable shadows", "shadows", "bool"},
		{"Performance statistics", "perf", "bool"},
		{"Audio"},
		{"Background music", "music", "id"},
		{"UI click sound", "clickSnd", "id"},
		{"Wall jump sound", "wallSnd", "id"},
		{"Slide sound", "slideSnd", "id"},
		{"Zipline sound", "zipSnd", "id"},
		{"Air pickup sound", "airSnd", "id"},
		{"Music volume (-1 = game)", "bgmVol", "num", -1, 100, -1},
		{"Game SFX volume (-1 = game)", "sfxVol", "num", -1, 100, -1},
		{"Boombox volume (-1 = game)", "boxVol", "num", -1, 100, -1},
	}
	local function clean(s, v)
		local k = s[3]
		if k == "bool" then return v == true end
		if k == "num" then
			local n = tonumber(v)
			if not n or n ~= n or math.abs(n) == math.huge then return s[6] end
			return math.clamp(n, s[4], s[5])
		end
		v = tostring(v or ""):match("^%s*(.-)%s*$")
		if k == "hex" then
			v = v:gsub("^#", ""):upper()
			return #v == 6 and v:match("^%x+$") and v or ""
		elseif k == "id" or k=="pack" then
			return v:match("^rbxassetid://(%d+)$") or v:match("^(%d+)$") or ""
		end
		return v:sub(1, 32)
	end
	local function supported(key)
		if key=="rescueEsp" then return ctx.support("rescue") end
		if key=="hideEvents" then return pg and pg:FindFirstChild("MapEventInfo",true)~=nil end
		if key=="boxVol" then return ss and ss:FindFirstChild("Boomboxes")~=nil end
		if key=="fov" then return not retro end
		return true
	end
	local stored = ctx.fs.read(path)
	local data = stored and ctx.fs.jsonDecode(stored)
	for _, s in specs do
		if s[2] then cfg[s[2]] = clean(s, supported(s[2]) and type(data) == "table" and data[s[2]] or nil) end
	end
	local catsMap={Emotes="shopEmotes",Animations="shopAnimations",Tanks="shopTanks",Skins="shopSkins",Buddies="shopBuddies",Auras="shopAuras"}
	local cosKeys={Tanks="tankId",Skins="skinId",Buddies="buddyId",Auras="auraId"}
	for _,key in catsMap do
		if type(data)~="table" or data[key]==nil then cfg[key]=true end
	end
	for _,key in cosKeys do
		cfg[key]=type(data)=="table" and tostring(data[key] or ""):match("^%d+$") or ""
		cfg[key]=cfg[key] or ""
	end
	if type(data)~="table" or data.shopPreview==nil then cfg.shopPreview=true end
	local function shopOn(cat)
		return cfg.shopPreview and catsMap[cat]~=nil and cfg[catsMap[cat]]==true
	end
	if type(data)=="table" and data.moveMode~="boost" then
		cfg.walk,cfg.jump,cfg.swim=0,0,0
	end
	cfg.moveMode="boost"
	local function save()
		local txt = ctx.fs.jsonEncode(cfg)
		if type(txt) == "string" then ctx.fs.write(path, txt) end
	end
	local function set(group, obj, prop, val)
		if not obj or not obj.Parent then return end
		local ok, cur = pcall(function() return obj[prop] end)
		if not ok then return end
		local bucket = ex.old[group]
		if not bucket then bucket = setmetatable({}, {__mode = "k"}); ex.old[group] = bucket end
		local props = bucket[obj]
		if not props then props = {}; bucket[obj] = props end
		local rec = props[prop]
		if not rec then rec = {base = cur}; props[prop] = rec
		elseif rec.last ~= nil and cur ~= rec.last then rec.base = cur end
		if cur ~= val then
			local done = pcall(function() obj[prop] = val end)
			if not done then return end
		end
		rec.last = val
	end
	local function base(group,obj,prop)
		local rec=ex.old[group] and ex.old[group][obj]
		rec=rec and rec[prop]
		local cur=obj[prop]
		return rec and cur==rec.last and rec.base or cur
	end
	local function restore(group)
		local bucket = ex.old[group]
		if not bucket then return end
		for obj, props in bucket do
			if obj.Parent then
				for prop, rec in props do
					pcall(function()
						if obj[prop] == rec.last and obj[prop] ~= rec.base then obj[prop] = rec.base end
					end)
				end
			end
		end
		ex.old[group] = nil
	end
	local function color(key)
		local v = cfg[key]
		if type(v) == "string" and #v == 6 then return Color3.fromHex(v) end
	end
	local function child(obj, ...)
		for _, name in {...} do obj = obj and obj:FindFirstChild(name) end
		return obj
	end
	local function own(obj)
		ex.owned[#ex.owned + 1] = obj
		return obj
	end
	local function bind(sig, fn)
		local c = sig:Connect(fn)
		ex.cons[#ex.cons + 1] = c
		return c
	end
	local slots={idle="idle",walk="walkAnim",run="runAnim",jump="jumpAnim",fall="fall",swim="swimAnim",swimidle="swimIdle",slide="slideAnim",airdive="diveAnim",swing="swingAnim",wallhang="wallAnim"}
	local function setPack(id)
		local items=child(Rsp,"Items","Animations")
		local pack=id~="" and child(items,id)
		if id~="" and not pack then return false end
		cfg.animPack=id
		for slot,key in slots do
			local val=pack and pack:GetAttribute(slot)
			cfg[key]=val and tostring(val) or ""
			local ctrl=ex.rows[key]
			if ctrl then ctrl.Text=cfg[key] end
		end
		return true
	end
	local function anims(char)
		local scr=child(char,"Animate")
		for slot,key in slots do
			local id=(cfg.animPack=="" or shopOn("Animations")) and cfg[key] or ""
			local group="anim_"..slot
			local rec=ex.anim[slot]
			if rec and (id=="" or rec.scr~=scr or rec.id~=id or not rec.obj.Parent) then
				if rec.obj.Parent then rec.obj:Destroy() end
				ex.anim[slot]=nil
				rec=nil
			end
			if id=="" or not scr then
				restore(group)
			else
				local folder=scr:FindFirstChild(slot)
				if folder then
					for _,obj in folder:GetChildren() do
						if obj:IsA("Animation") then set(group,obj,"AnimationId","rbxassetid://"..id) end
					end
				elseif not rec then
					local folder=Instance.new("Folder")
					folder.Name=slot
					local anim=Instance.new("Animation")
					anim.Name="HelperAnimation"
					anim.AnimationId="rbxassetid://"..id
					anim.Parent=folder
					folder.Parent=scr
					ex.anim[slot]={obj=folder,scr=scr,id=id}
				end
			end
		end
	end

	local function syncEmote(char)
		local scr=child(char,"Animate")
		local rec=ex.emote
		if rec and rec.scr~=scr then
			if rec.created and rec.folder.Parent then rec.folder:Destroy()
			elseif rec.added and rec.added.Parent then rec.added:Destroy() end
			ex.emote=nil
			rec=nil
		end
		local id=shopOn("Emotes") and cfg.emote or ""
		if not scr or id=="" then
			restore("emote")
			if rec then
				if rec.created and rec.folder.Parent then rec.folder:Destroy()
				elseif rec.added and rec.added.Parent then rec.added:Destroy() end
				ex.emote=nil
			end
			return
		end
		local folder=scr:FindFirstChild("customemote")
		if folder and not folder:IsA("Folder") then return end
		if not folder then
			folder=Instance.new("Folder")
			folder.Name="customemote"
			local anim=Instance.new("Animation")
			anim.Name="FE2HelperEmote"
			anim.AnimationId="rbxassetid://"..id
			anim.Parent=folder
			folder.Parent=scr
			ex.emote={scr=scr,folder=folder,created=true}
		else
			if not rec or rec.folder~=folder then rec={scr=scr,folder=folder};ex.emote=rec end
			local any=false
			for _,anim in folder:GetChildren() do
				if anim:IsA("Animation") then
					set("emote",anim,"AnimationId","rbxassetid://"..id)
					any=true
				end
			end
			if not any then
				local anim=Instance.new("Animation")
				anim.Name="FE2HelperEmote"
				anim.AnimationId="rbxassetid://"..id
				anim.Parent=folder
				rec.added=anim
			end
		end
	end
	local cosmetics={}
	local cosFails={}
	local cosRoot
	local cosConn
	local function localRoot()
		if cosRoot and cosRoot.Parent then return cosRoot end
		cosRoot=Instance.new("Folder")
		cosRoot.Name="FE2HelperLocalCosmetics"
		cosRoot.Parent=Wsp
		return cosRoot
	end
	local function cleanCos(cat)
		local rec=cosmetics[cat]
		if not rec then return end
		cosmetics[cat]=nil
		restore("cos_"..cat)
		for _,obj in rec.owned do
			if obj.Parent then obj:Destroy() end
		end
		for obj,parent in rec.held do
			if obj.Parent==rec.bin and parent.Parent then
				pcall(function() obj.Parent=parent end)
			end
		end
		if rec.bin then rec.bin:Destroy() end
	end
	local function cosOwn(rec,obj)
		rec.owned[#rec.owned+1]=obj
		return obj
	end
	local function hold(rec,obj)
		if not obj or not obj.Parent or rec.held[obj] then return end
		rec.held[obj]=obj.Parent
		obj.Parent=rec.bin
	end
	local function strip(obj)
		for _,v in obj:GetDescendants() do
			if v:IsA("BaseScript") or v:IsA("ModuleScript") or v:IsA("ProximityPrompt") or v:IsA("ClickDetector") or v:IsA("Sound") then
				v:Destroy()
			elseif v:IsA("BasePart") then
				v.CanCollide=false
				v.CanTouch=false
				v.CanQuery=false
				v.Massless=true
			end
		end
	end
	local function hideModel(cat,obj)
		if not obj then return end
		local group="cos_"..cat
		for _,v in obj:GetDescendants() do
			if v:IsA("BasePart") then set(group,v,"LocalTransparencyModifier",1)
			elseif v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Light") then set(group,v,"Enabled",false)
			elseif v:IsA("Decal") then set(group,v,"Transparency",1) end
		end
	end
	local function skinItem(obj)
		return obj:IsA("Accessory") or obj:IsA("Clothing") or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") or obj:IsA("BodyColors")
	end
	local function skinHead(obj)
		return obj:IsA("Decal") or obj:IsA("SpecialMesh")
	end
	local function buildCos(cat,rec,asset)
		local char=rec.char
		local group="cos_"..cat
		if cat=="Tanks" or cat=="Buddies" then
			if not asset:IsA("Model") then return false end
			local model=cosOwn(rec,asset:Clone())
			model.Name="FE2Helper"..cat
			strip(model)
			local root=cat=="Tanks" and model:FindFirstChild("Center",true) or model.PrimaryPart or model:FindFirstChild("HumanoidRootPart",true) or model:FindFirstChild("Head",true) or model:FindFirstChildWhichIsA("BasePart",true)
			if not root or not root:IsA("BasePart") then model:Destroy();return false end
			model.PrimaryPart=root
			for _,obj in model:GetDescendants() do
				if obj:IsA("BasePart") then obj.Anchored=true end
			end
			model.Parent=localRoot()
			rec.model=model
			rec.root=root
			if cat=="Tanks" then
				local torso=child(char,"Torso") or child(char,"UpperTorso")
				if torso then model:PivotTo(torso.CFrame) end
			else
				local hr=child(char,"HumanoidRootPart")
				if hr then
					rec.cf=hr.CFrame*CFrame.new(2.8,-1.2,2.4)
					model:PivotTo(rec.cf)
				end
			end
		elseif cat=="Auras" then
			for _,folder in asset:GetChildren() do
				local part=child(char,folder.Name)
				if part and part:IsA("BasePart") then
					for _,obj in folder:GetChildren() do
						if obj:IsA("ParticleEmitter") or obj:IsA("Attachment") or obj:IsA("Light") then
							local clone=cosOwn(rec,obj:Clone())
							strip(clone)
							if clone:IsA("ParticleEmitter") then clone.Enabled=true end
							for _,v in clone:GetDescendants() do
								if v:IsA("ParticleEmitter") then v.Enabled=true end
							end
							clone.Parent=part
						end
					end
				end
			end
		elseif cat=="Skins" then
			local head=child(char,"Head")
			if not head then return false end
			local src=asset:Clone()
			strip(src)
			local r6=src:FindFirstChild("R6")
			if r6 then for _,obj in r6:GetChildren() do obj.Parent=src end end
			local function attach(obj)
				local handle=obj:FindFirstChild("Handle")
				if not handle or not handle:IsA("BasePart") then obj:Destroy();return end
				for _,joint in handle:GetChildren() do if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then joint:Destroy() end end
				local att=handle:FindFirstChildWhichIsA("Attachment")
				local target=att and char:FindFirstChild(att.Name,true)
				local part=target and target:IsA("Attachment") and target.Parent or head
				if not part:IsA("BasePart") then part=head end
				local weld=Instance.new("Weld")
				weld.Name="AccessoryWeld"
				weld.Part0=handle
				weld.Part1=part
				weld.C0=att and att.CFrame or CFrame.identity
				weld.C1=target and target:IsA("Attachment") and target.CFrame or CFrame.new(0,head.Size.Y/2,0)*obj.AttachmentPoint:Inverse()
				handle.CFrame=part.CFrame*weld.C1*weld.C0:Inverse()
				handle.Anchored=false
				weld.Parent=handle
				obj.Parent=char
			end
			for _,obj in char:GetChildren() do
				if skinItem(obj) then hold(rec,obj) end
			end
			for _,obj in head:GetChildren() do
				if skinHead(obj) then hold(rec,obj) end
			end
			for _,obj in src:GetChildren() do
				if skinItem(obj) or skinHead(obj) then
					local clone=cosOwn(rec,obj:Clone())
					if clone:IsA("Accessory") then
						attach(clone)
					elseif skinHead(clone) then
						clone.Parent=head
					else
						clone.Parent=char
					end
				end
			end
			src:Destroy()
		end
		return #rec.owned>0
	end
	local function syncCos()
		local char=LP.Character
		local root=char and child(char,"HumanoidRootPart")
		for cat,key in cosKeys do
			local id=not retro and shopOn(cat) and cfg[key] or ""
			local rec=cosmetics[cat]
			if rec and (rec.char~=char or rec.id~=id or not root) then cleanCos(cat);rec=nil end
			if id~="" and root then
				if not rec then
					local fail=cosFails[cat]
					local asset=child(Rsp,"Items",cat,id)
					if asset and not (fail and fail.char==char and fail.id==id and os.clock()<fail.untilAt) then
						local bin=Instance.new("Folder")
						bin.Name="Original"..cat
						bin.Parent=cat=="Skins" and Rsp or localRoot()
						rec={char=char,id=id,owned={},held={},bin=bin}
						cosmetics[cat]=rec
						local ok,done=pcall(buildCos,cat,rec,asset)
						if not ok or not done then
							cleanCos(cat)
							cosFails[cat]={char=char,id=id,untilAt=os.clock()+5}
							if not ex.cosErr then ex.cosErr=true;warn("FE2 Helper cosmetic: "..tostring(done)) end
							rec=nil
						else
							cosFails[cat]=nil
						end
					end
				end
				if rec then
					if cat=="Tanks" then
						hideModel(cat,child(char,"Tank"))
					elseif cat=="Buddies" then
						hideModel(cat,child(Wsp,"Buddies",LP.Name.."_Buddy"))
					elseif cat=="Skins" then
						local owned={}
						for _,v in rec.owned do owned[v]=true end
						for _,v in char:GetChildren() do
							if not owned[v] and skinItem(v) then hold(rec,v) end
						end
						local head=child(char,"Head")
						for _,v in head and head:GetChildren() or {} do
							if not owned[v] and skinHead(v) then hold(rec,v) end
						end
					elseif cat=="Auras" then
						local owned={}
						for _,v in rec.owned do owned[v]=true end
						for _,part in char:GetChildren() do
							if part:IsA("BasePart") then
								for _,v in part:GetChildren() do
									if v:IsA("ParticleEmitter") and not owned[v] and (v.Name=="Particles" or v.Name:sub(1,5)=="Aura_") then
										set("cos_"..cat,v,"Enabled",false)
									end
								end
							end
						end
					end
				end
			end
		end
		local moving=cosmetics.Tanks or cosmetics.Buddies
		if moving and not cosConn then
			local run=ctx.gt("RunService")
			cosConn=run.RenderStepped:Connect(function(dt)
				local tank=cosmetics.Tanks
				if tank and tank.model and tank.model.Parent then
					local torso=child(tank.char,"Torso") or child(tank.char,"UpperTorso")
					if torso then tank.model:PivotTo(torso.CFrame) end
				end
				local buddy=cosmetics.Buddies
				if buddy and buddy.model and buddy.model.Parent then
					local hr=child(buddy.char,"HumanoidRootPart")
					if hr then
						local target=hr.CFrame*CFrame.new(2.8,-1.2,2.4)
						buddy.cf=(buddy.cf or target):Lerp(target,1-math.exp(-9*dt))
						buddy.model:PivotTo(buddy.cf)
					end
				end
			end)
		elseif not moving and cosConn then cosConn:Disconnect();cosConn=nil end
	end
	local function stat(key, obj, text)
		if cfg[key] >= 0 then set("stat_" .. key, obj, "Text", text) else restore("stat_" .. key) end
	end
	local function speedFrame(obj)
		local attrs
		if typeof(obj)=="Instance" then
			attrs=obj:GetAttributes()
		elseif type(obj)=="table" then
			attrs=obj.Attributes
		end
		return type(attrs)=="table" and attrs.XFrame_Function=="SetHumanoid" and type(attrs.Property_WalkSpeed)=="number"
	end
	local function lockSpeed(keep)
		ex.speedLocked=true
		if keep then ex.old.walk=nil else restore("walk") end
	end
	local function scanSpeed(obj)
		if typeof(obj)~="Instance" then return end
		if speedFrame(obj) then lockSpeed(false);return end
		for _, item in obj:GetDescendants() do
			if speedFrame(item) then lockSpeed(false);return end
		end
	end
	local function syncSpeedMap()
		local map=ctx.curMap() or false
		if ex.speedMap~=map then
			ctx.cut(ex.speedConn)
			ex.speedConn=nil
			restore("walk")
			ex.speedMap=map
			ex.speedLocked=false
			if map then
				scanSpeed(map)
				ex.speedConn=map.DescendantAdded:Connect(function(obj)
					if ex.speedMap==map and not ex.speedLocked and speedFrame(obj) then lockSpeed(false) end
				end)
			end
		end
		return map
	end
	local tl=child(Rsp,"Remote","ClientTimelines")
	local perform=child(tl,"PerformClientXFrame")
	if perform and perform:IsA("RemoteEvent") then
		ctx.bind(perform.OnClientEvent:Connect(function(frame)
			if speedFrame(frame) then
				syncSpeedMap()
				lockSpeed(true)
			end
		end))
	end
	local init=child(tl,"InitClientTimelines") or child(tl,"LedFaZoREZBrrmOnLLAtAuFgsjnANieN")
	if init and init:IsA("RemoteEvent") then
		ctx.bind(init.OnClientEvent:Connect(function(_,_,frames)
			syncSpeedMap()
			if type(frames)=="table" then
				for _, obj in frames do scanSpeed(obj) end
			end
		end))
	end
	local function fast()
		pg = LP:FindFirstChildOfClass("PlayerGui")
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = child(char, "HumanoidRootPart")
		local sw = false
		local b = child(main, "isSwimming")
		if b and b:IsA("BindableFunction") and (cfg.walk > 0 or cfg.swim > 0) then
			local ok, val = pcall(b.Invoke, b)
			sw = ok and val == true
		end
		if retro then
			local vel=child(root,"SwimVel")
			sw=vel and vel:IsA("BodyVelocity") and vel.MaxForce.Y>0 and vel.Velocity.Y~=50 or false
		end
		local speed = sw and cfg.swim or cfg.walk
		if ex.wasSwimming~=sw then restore("walk");ex.wasSwimming=sw end
		syncSpeedMap()
		if hum and speed>0 and not ex.speedLocked then set("walk",hum,"WalkSpeed",base("walk",hum,"WalkSpeed")+speed) else restore("walk") end
		if hum and cfg.jump>0 then
			if hum.UseJumpPower then
				restore("jumpH")
				local pow=base("jump",hum,"JumpPower")
				set("jump",hum,"JumpPower",math.sqrt(pow*pow+2*Wsp.Gravity*cfg.jump))
			else
				restore("jump")
				set("jumpH",hum,"JumpHeight",base("jumpH",hum,"JumpHeight")+cfg.jump)
			end
		else restore("jump");restore("jumpH") end
		if hum and cfg.hip~=0 then set("hip",hum,"HipHeight",math.max(0,base("hip",hum,"HipHeight")+cfg.hip)) else restore("hip") end
		if hum and cfg.noRotate then set("rotate",hum,"AutoRotate",false) else restore("rotate") end
		local vel = child(root, "SwimVel")
		if sw and cfg.swim > 0 and vel and vel:IsA("BodyVelocity") then
			local v=base("swimvel",vel,"Velocity")
			if math.abs(v.Y)>0.1 then
				set("swimvel",vel,"Velocity",Vector3.new(v.X,v.Y+math.sign(v.Y)*cfg.swim,v.Z))
			else restore("swimvel") end
		else restore("swimvel") end
		if cfg.fov > 0 then set("fov", Wsp.CurrentCamera, "FieldOfView", math.clamp(cfg.fov, 1, 120)) else restore("fov") end
		anims(char)
		syncEmote(char)
		syncCos()
		local hud = child(pg, "GameGui", "HUD")
		local gs = child(hud, "Main", "GameStats")
		local stats = retro and child(hud,"MenuToggle","Stats") or child(gs,"Stats")
		if retro then gs=stats end
		local xp = child(stats, "XPStats")
		local cur = retro and stats or child(stats,"Currency")
		local coin = cur and cur:FindFirstChild("CoinAmt", true)
		local gem = cur and cur:FindFirstChild("GemAmt", true)
		stat("level", child(xp, "Icon", "Info"), tostring(math.floor(cfg.level)))
		local xt = child(xp, "XP")
		local req = xt and xt.Text:match("/%s*([%d,]+)") or nil
		if cfg.xp >= 0 and xt then
			stat("xp", xt, tostring(math.floor(cfg.xp)) .. "/" .. (req or "?") .. " XP")
			local n = req and tonumber((req:gsub(",", "")))
			local bar = xp and xp:FindFirstChild("Percentage", true)
			if n and n > 0 and bar and bar:IsA("GuiObject") then set("xpbar", bar, "Size", UDim2.new(math.clamp(cfg.xp/n,0,1),0,1,0)) end
		else restore("stat_xp"); restore("xpbar") end
		local rb = child(xp, "Rebirth")
		stat("rebirth", retro and rb or child(rb,"Info"), "x" .. tostring(math.floor(cfg.rebirth)))
		if cfg.rebirth >= 0 then set("rebirthvis", rb, "Visible", cfg.rebirth > 0) else restore("rebirthvis") end
		stat("coins", coin and coin:FindFirstChild("Amount", true), tostring(math.floor(cfg.coins)))
		stat("gems", gem and gem:FindFirstChild("Amount", true), tostring(math.floor(cfg.gems)))
		if cfg.hideStats then set("hudstats", gs, "Visible", false) else restore("hudstats") end
		local ing=child(gs,"Ingame")
		local info=child(ing,"Info")
		for key,obj in {hidePlayers=child(info,"PlayerCount"),hideButtons=child(info,"Buttons"),hideAir=child(info,"Air"),hideTimer=child(info,"Time"),hideAirBars=child(ing,"AirBars")} do
			if cfg[key] then set(key,obj,"Visible",false) else restore(key) end
		end
		if cfg.hideEvents then set("hudevents", child(hud,"MapEventInfo"), "Visible", false) else restore("hudevents") end
		local loc = child(pg, "LocatorGui")
		if cfg.hideLocator then set("locator", loc, "Enabled", false) else restore("locator") end
		local mc = color("marker")
		if mc and loc then
			local vp = child(loc,"Locater")
			for _, part in vp and vp:GetChildren() or {} do
				if part:IsA("BasePart") then set("marker",part,"Color",mc) end
			end
		else restore("marker") end
		if cfg.perf then set("perf",child(pg,retro and "FPS_Counter" or "PerformanceStats"),"Enabled",true) else restore("perf") end
	end
	local function highlight(obj, kind, col)
		if ex.esp[obj] then return end
		local h = Instance.new("Highlight")
		h.Name = "FE2HelperESP"
		h.Adornee = obj
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillColor = col
		h.OutlineColor = col
		h.FillTransparency = 0.75
		h.OutlineTransparency = 0.1
		h.Parent = obj
		local part = obj:IsA("BasePart") and obj or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart",true)
		local tag
		if part then
			tag = Instance.new("BillboardGui")
			tag.Name = "FE2HelperLabel"
			tag.Adornee = part
			tag.Size = UDim2.fromOffset(110,25)
			tag.StudsOffsetWorldSpace = Vector3.new(0,3,0)
			tag.AlwaysOnTop = true
			tag.Parent = part
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1,1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.Highway
			label.Text = kind
			label.TextScaled = true
			label.TextColor3 = col
			label.TextStrokeTransparency = 0.1
			label.Parent = tag
		end
		ex.esp[obj] = {h,tag}
	end
	local function clearEsp(obj)
		local list = ex.esp[obj]
		if list then
			for _, item in list do item:Destroy() end
			ex.esp[obj] = nil
		end
	end
	local function visual()
		local map = ctx.curMap()
		local want = {}
		if retro and map then
			local mc=color("marker")
			if cfg.hideLocator or mc then
				for _,obj in map:GetDescendants() do
					if obj:IsA("BillboardGui") and obj.Name=="Marker" then
						if cfg.hideLocator then set("rMarker",obj,"Enabled",false) end
						if mc then for _,v in obj:GetDescendants() do if v:IsA("ImageLabel") then set("rColor",v,"ImageColor3",mc) elseif v:IsA("TextLabel") then set("rColor",v,"TextColor3",mc) end end end
					end
				end
			end
		end
		if not cfg.hideLocator then restore("rMarker") end
		if not color("marker") then restore("rColor") end
		if map and (cfg.exitEsp or cfg.airEsp or cfg.rescueEsp or cfg.particles or cfg.textures or cfg.materials) then
			local exit = cfg.exitEsp and ctx.mapExit(map)
			if exit and (exit:IsA("BasePart") or exit:IsA("Model")) then want[exit]={"Exit",Color3.fromRGB(80,255,135)} end
			for _, obj in map:GetDescendants() do
				local n = obj.Name:lower()
				if obj:IsA("Model") or obj:IsA("BasePart") then
					local kind
					if cfg.exitEsp and (n=="exitregion" or n=="_exit" or n=="exit") then kind={"Exit",Color3.fromRGB(80,255,135)}
					elseif cfg.airEsp and (n=="airtank" or n==".airtank" or n=="_airtank") then kind={"Air tank",Color3.fromRGB(100,215,255)}
					elseif cfg.rescueEsp and (n=="_rescue" or n=="rescuenpc" or n=="rescue") then kind={"Rescue",Color3.fromRGB(255,200,80)} end
					if kind and not want[obj.Parent] then want[obj]=kind end
				end
				if cfg.particles and (obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")) and not n:find("water",1,true) then
					set("particles",obj,"Enabled",false)
				end
				if cfg.textures and (obj:IsA("Decal") or obj:IsA("Texture")) then set("textures",obj,"Transparency",1) end
				if cfg.materials and obj:IsA("BasePart") and not n:find("water",1,true) and not obj:FindFirstChild("WaterState") then set("materials",obj,"Material",Enum.Material.SmoothPlastic) end
			end
		end
		for obj in ex.esp do if not want[obj] or not obj.Parent then clearEsp(obj) end end
		for obj, v in want do highlight(obj,v[1],v[2]) end
		if not cfg.particles then restore("particles") end
		if not cfg.textures then restore("textures") end
		if not cfg.materials then restore("materials") end
		if cfg.shadows then
			set("shadows",light,"GlobalShadows",false)
			set("shadows",child(light,"GPU_SkipGlow"),"Enabled",true)
		else restore("shadows") end
		local amb=color("ambient")
		if amb then set("ambient",light,"Ambient",amb);set("ambient",light,"OutdoorAmbient",amb) else restore("ambient") end
		if cfg.noBloom then
			for _,obj in light and light:GetChildren() or {} do if obj:IsA("BloomEffect") then set("bloom",obj,"Enabled",false) end end
		else restore("bloom") end
		local ac = color("aura")
		local char = LP.Character
		if (ac or cfg.hideAura) and char then
			for _, obj in char:GetDescendants() do
				local n=obj.Name
				if n~="Bubbles" and n~="SlideParticles" and n~="PlayBeam" and not obj:FindFirstAncestor("FE2_Character") and not obj:FindFirstChild("_IgnoreAura") then
					if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Sparkles") or obj:IsA("Fire") or obj:IsA("Smoke") then
						if cfg.hideAura then set("hideAura",obj,"Enabled",false) end
						if ac then
							if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then set("aura",obj,"Color",ColorSequence.new(ac))
							elseif obj:IsA("Sparkles") then set("aura",obj,"SparkleColor",ac)
							else set("aura",obj,"Color",ac) end
						end
					end
				end
			end
		end
		if not ac then restore("aura") end
		if not cfg.hideAura then restore("hideAura") end
		local tc = color("theme")
		if tc and pg then
			for _, obj in pg:GetDescendants() do
				if obj:IsA("GuiButton") and (obj.Name=="Close" or obj.Name=="Confirm") then set("theme",obj,"BackgroundColor3",tc) end
			end
			local menu=child(pg,"GameGui","HUD","Main","MenuButtons","Content")
			for _, obj in menu and menu:GetChildren() or {} do if obj:IsA("GuiObject") then set("theme",obj,"BackgroundColor3",tc) end end
		else restore("theme") end
	end
	local function audio()
		local custom = cfg.music ~= "" and ss
		if custom then
			if not ex.music then
				ex.music=Instance.new("Sound")
				ex.music.Name="FE2HelperMusic"
				ex.music.Looped=true
				ex.music.Parent=ss
			end
			local id="rbxassetid://"..cfg.music
			if ex.music.SoundId~=id then ex.music.SoundId=id; ex.music:Play() end
			ex.music.Volume=cfg.bgmVol>=0 and cfg.bgmVol/100 or 0.5
		elseif ex.music then ex.music:Destroy(); ex.music=nil end
		local bgm=retro and main or child(ps,"BGM_Folder")
		local sfx=retro and main or child(ps,"SFX_Folder")
		for key,name in {clickSnd="UI_Click",wallSnd="Wall_Jump",slideSnd="Slide",zipSnd="Ziplining",airSnd="GetAir"} do
			local obj=sfx and sfx:FindFirstChild(name,true)
			if cfg[key]~="" and obj and obj:IsA("Sound") then set(key,obj,"SoundId","rbxassetid://"..cfg[key]) else restore(key) end
		end
		if custom or cfg.bgmVol>=0 then
			for _, obj in bgm and bgm:GetDescendants() or {} do if obj:IsA("Sound") and (not retro or obj.Name=="BGM") then set("bgm",obj,"Volume",custom and 0 or cfg.bgmVol/100) end end
		else restore("bgm") end
		if cfg.sfxVol>=0 then
			for _, root in {sfx,LP.Character} do
				if root then for _, obj in root:GetDescendants() do
					if obj:IsA("Sound") and obj.Name~="Boombox" and obj.Name~="BGM" then set("sfx",obj,"Volume",cfg.sfxVol/100) end
				end end
			end
		else restore("sfx") end
		if cfg.boxVol>=0 then set("boxvol",child(ss,"Boomboxes"),"Volume",cfg.boxVol/100) else restore("boxvol") end
	end
	local oldNote=ctx.note
	ctx.note=function(msg)
		if cfg.alertTime>0 or cfg.prefix~="" then
			local str=(cfg.prefix~="" and cfg.prefix.." " or "")..tostring(msg)
			local fn=cenv and cenv.newAlert
			if type(fn)=="function" and pcall(fn,str,nil,cfg.alertTime>0 and cfg.alertTime or nil,"rainbow") then return end
			return oldNote(str)
		end
		return oldNote(msg)
	end
	local function apply()
		for _, fn in {fast,visual,audio} do
			local ok,err=pcall(fn)
			if not ok then warn("FE2 Helper: "..tostring(err)) end
		end
		if ex.shopSync then ex.shopSync() end
	end
	local function clearShop()
		for _,c in ex.shopCons or {} do c:Disconnect() end
		for _,c in ex.shopCards or {} do c:Disconnect() end
		ex.shopCons,ex.shopCards={},{}
		if ex.shopRestore then ex.shopRestore();ex.shopRestore=nil end
		if ex.shopPanel then ex.shopPanel:Destroy() end
		ex.shop,ex.shopPanel,ex.shopCat,ex.shopSync=nil,nil,nil,nil
	end
	local function mountShop()
		if retro then return end
		local gui=LP:FindFirstChildOfClass("PlayerGui")
		local shop=child(gui,"MenuGui","Shop")
		local content=child(shop,"Window","Content")
		local list=child(content,"ItemList")
		local cats=child(content,"Categories")
		local temp=child(shop,"CL_ShopScript","ItemListFrame")
		local orig=child(content,"ItemView")
		local native=child(list,"ScrollingFrame")
		if not (shop and list and cats and temp and orig and native) then
			if ex.shop then clearShop() end
			return
		end
		if ex.shop==shop and ex.shopPanel and ex.shopPanel.Parent==list then
			if ex.shopSync then ex.shopSync() end
			return
		end
		clearShop()
		ex.shop=shop
		ex.shopCons={}
		ex.shopCards={}
		local mod=child(Rsp,"Modules","Client","ViewportLibrary")
		local ok,lib=pcall(require,mod)
		local renderer=ok and type(lib)=="table" and lib.DisplayItemImgOrViewport or nil
		local previews={}
		local pending=false
		local selected
		local blockUntil=0
		local nativeState
		local panel=Instance.new("Frame")
		panel.Name="FE2HelperShopPreview"
		panel.BorderSizePixel=0
		panel.Size=UDim2.fromScale(1,1)
		panel.BackgroundColor3=Color3.fromRGB(28,40,52)
		panel.ZIndex=50
		panel.Active=true
		panel.Visible=false
		panel.Parent=list
		ex.shopPanel=panel
		local function syncNative()
			if panel.Visible and panel.Parent then
				if not nativeState then nativeState={visible=native.Visible,interactable=native.Interactable} end
				if native.Interactable then native.Interactable=false end
				if native.Visible then native.Visible=false end
			elseif nativeState then
				local state=nativeState
				nativeState=nil
				if native.Parent then
					if native.Visible~=state.visible then native.Visible=state.visible end
					if native.Interactable~=state.interactable then native.Interactable=state.interactable end
				end
			end
		end
		ex.shopRestore=function()
			if nativeState and native.Parent then
				native.Visible=nativeState.visible
				native.Interactable=nativeState.interactable
			end
			nativeState=nil
		end
		local function text(parent,name,msg,size,pos,color)
			local obj=Instance.new("TextLabel")
			obj.Name=name
			obj.Text=msg
			obj.Font=Enum.Font.Highway
			obj.TextColor3=color or Color3.new(1,1,1)
			obj.TextSize=17
			obj.TextXAlignment=Enum.TextXAlignment.Left
			obj.TextTruncate=Enum.TextTruncate.AtEnd
			obj.BackgroundTransparency=1
			obj.Size=size
			obj.Position=pos
			obj.ZIndex=51
			obj.Parent=parent
			return obj
		end
		local title=text(panel,"Title","Emotes",UDim2.new(1,-12,0,24),UDim2.fromOffset(6,1))
		title.TextSize=21
		local desc=text(panel,"Desc","FREE LOCAL PREVIEW • Ownership unchanged",UDim2.new(1,-12,0,18),UDim2.fromOffset(6,24),Color3.fromRGB(165,188,207))
		desc.TextSize=12
		local search=Instance.new("TextBox")
		search.Name="Search"
		search.PlaceholderText="Search cosmetics..."
		search.ClearTextOnFocus=false
		search.Text=""
		search.Font=Enum.Font.Highway
		search.TextSize=16
		search.TextColor3=Color3.new(1,1,1)
		search.PlaceholderColor3=Color3.fromRGB(166,182,193)
		search.BackgroundColor3=Color3.fromRGB(55,75,92)
		search.Size=UDim2.new(1,-12,0,29)
		search.Position=UDim2.fromOffset(6,45)
		search.ZIndex=51
		search.Parent=panel
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(0,5)
		corner.Parent=search
		local scroll=Instance.new("ScrollingFrame")
		scroll.Name="Catalog"
		scroll.Size=UDim2.new(1,-12,1,-86)
		scroll.Position=UDim2.fromOffset(6,80)
		scroll.BackgroundTransparency=1
		scroll.BorderSizePixel=0
		scroll.ScrollBarThickness=4
		scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
		scroll.CanvasSize=UDim2.new()
		scroll.ScrollingDirection=Enum.ScrollingDirection.Y
		scroll.ZIndex=51
		scroll.Parent=panel
		local layout=Instance.new("UIGridLayout")
		layout.SortOrder=Enum.SortOrder.LayoutOrder
		layout.CellPadding=UDim2.fromOffset(5,5)
		layout.Parent=scroll
		local detail=orig:Clone()
		detail.Name="FE2HelperItemView"
		detail.AnchorPoint=Vector2.zero
		detail.Position=UDim2.fromScale(0,0)
		detail.Size=UDim2.fromScale(1,1)
		detail.Visible=false
		detail.Active=true
		detail.ZIndex=60
		for _,obj in detail:GetDescendants() do
			if obj:IsA("GuiObject") then obj.ZIndex+=60
			elseif obj:IsA("UIScale") then obj.Scale=1 end
		end
		local view=detail.ItemViewport
		for _,obj in view:GetChildren() do obj:Destroy() end
		view.CurrentCamera=nil
		detail.Parent=panel
		local gate=Instance.new("Frame")
		gate.Name="FE2DetailVisibility"
		gate.BackgroundTransparency=1
		gate.Size=UDim2.fromOffset(0,0)
		gate.Visible=false
		gate.Parent=detail
		local function isEquipped(it)
			if it.catagory=="Emotes" then return cfg.emote==tostring(it.animID) end
			if it.catagory=="Animations" then return cfg.animPack==tostring(it.ID) end
			local key=cosKeys[it.catagory]
			return key~=nil and cfg[key]==tostring(it.ID)
		end
		local function syncDetail()
			if selected then
				local label=detail.Confirm.Info
				local msg=isEquipped(selected) and "Unequip" or "Equip"
				if label.Text~=msg then label.Text=msg end
			end
			local visible=selected~=nil and shop.Visible and list.Visible and panel.Visible and detail.Visible
			if gate.Visible~=visible then gate.Visible=visible end
		end
		local function sizeCells()
			local w=scroll.AbsoluteSize.X
			local cols=math.clamp(math.floor(w/105),2,5)
			local size=UDim2.new(1/cols,-5,0,math.max(76,math.min(108,w/cols)))
			if layout.CellSize~=size then layout.CellSize=size end
		end
		local function updateViews()
			if pending then return end
			pending=true
			task.defer(function()
				pending=false
				if not panel.Parent or ex.shop~=shop then return end
				syncDetail()
				local active=shop.Visible and list.Visible and panel.Visible and not detail.Visible
				local top=scroll.AbsolutePosition.Y
				local bottom=top+scroll.AbsoluteSize.Y
				for frame,rec in previews do
					if not frame.Parent then
						previews[frame]=nil
					else
						local y=frame.AbsolutePosition.Y
						local visible=active and scroll.AbsoluteSize.Y>0 and y+frame.AbsoluteSize.Y>top and y<bottom
						if rec.gate.Visible~=visible then rec.gate.Visible=visible end
						if visible and not rec.started then
							rec.started=true
							if renderer then
								local good,err=pcall(renderer,rec.item,rec.icon,rec.view,false,0,rec.gate)
								if not good then warn("FE2 Helper viewport: "..tostring(err)) end
							end
						end
					end
				end
			end)
		end
		local function itemsFor(cat)
			local lib=ctx.dataLib()
			local all=lib and lib.ItemData or ctx.cache.shopItems
			local out={}
			for _,it in all or {} do
				if type(it)=="table" and it.catagory==cat then
					if cat=="Emotes" and tostring(it.animID or ""):match("^%d+$") then
						out[#out+1]=it
					elseif cat~="Emotes" and child(Rsp,"Items",cat,tostring(it.ID)) then
						out[#out+1]=it
					end
				end
			end
			table.sort(out,function(a,b) return tostring(a.name):lower()<tostring(b.name):lower() end)
			return out
		end
		local function clearDetail()
			if selected then blockUntil=os.clock()+0.15 end
			selected=nil
			detail.Visible=false
			gate.Visible=false
			for _,obj in view:GetChildren() do obj:Destroy() end
			view.CurrentCamera=nil
			title.Visible=true
			desc.Visible=true
			search.Visible=true
			scroll.Visible=true
			scroll.Interactable=true
			scroll.ScrollingEnabled=true
			updateViews()
		end
		local function openDetail(it)
			if selected or not panel.Visible or not shop.Visible or not scroll.Interactable or os.clock()<blockUntil then return end
			clearDetail()
			selected=it
			detail.ItemName.Text=tostring(it.name or it.ID)
			detail.ItemDesc.Visible=false
			detail.CurrencyInfo.Visible=false
			detail.Cancel.Info.Text="Back"
			local cat=cats:FindFirstChild(it.catagory)
			if cat then
				local h=cat.BackgroundColor3:ToHSV()
				detail.BackgroundColor3=Color3.fromHSV(h,0.45098039215686275,0.25098039215686274)
			end
			title.Visible=false
			desc.Visible=false
			search.Visible=false
			scroll.Interactable=false
			scroll.ScrollingEnabled=false
			scroll.Visible=false
			detail.Visible=true
			syncDetail()
			local icon=detail.ItemImg
			icon.Image=tonumber(it.imgID) and "rbxassetid://"..tostring(it.imgID) or ""
			if renderer then
				local good,err=pcall(renderer,it,icon,view,false,0,gate)
				if not good then warn("FE2 Helper viewport: "..tostring(err)) end
			else
				icon.Visible=true
				view.Visible=false
			end
			updateViews()
		end
		local function refresh()
			for _,c in ex.shopCards do c:Disconnect() end
			table.clear(ex.shopCards)
			table.clear(previews)
			for _,obj in scroll:GetChildren() do
				if obj:IsA("GuiObject") then obj:Destroy() end
			end
			local cat=ex.shopCat
			if not shopOn(cat) then return end
			local needle=search.Text:lower()
			local all=itemsFor(cat)
			local total=0
			for _,it in all do
				if needle=="" or tostring(it.name):lower():find(needle,1,true) or tostring(it.ID):find(needle,1,true) then
					total+=1
					local frame=temp:Clone()
					frame.Name="Cosmetic_"..tostring(it.ID)
					frame.LayoutOrder=total
					frame.Visible=true
					frame.ZIndex=52
					local btn=frame:FindFirstChild("ItemButton")
					if btn and btn:IsA("GuiButton") then
						btn.ZIndex=53
						local id=cat=="Emotes" and tostring(it.animID) or tostring(it.ID)
						local chosen=isEquipped(it)
						local name=btn:FindFirstChild("ItemName")
						if name then
							name.Text=(chosen and "✓ " or "")..tostring(it.name or it.ID)
							name.ZIndex=54
						end
						local icon=btn:FindFirstChild("ItemImg")
						local view=btn:FindFirstChild("ItemViewport")
						if icon and icon:IsA("ImageLabel") then
							icon.Image=tonumber(it.imgID) and "rbxassetid://"..tostring(it.imgID) or ""
							icon.ZIndex=53
						end
						if renderer and icon and view and view:IsA("ViewportFrame") then
							view.ZIndex=53
							local gate=Instance.new("Frame")
							gate.Name="FE2PreviewVisibility"
							gate.BackgroundTransparency=1
							gate.Size=UDim2.fromOffset(0,0)
							gate.Visible=false
							gate.Parent=frame
							previews[frame]={gate=gate,item=it,icon=icon,view=view}
						end
						local cur=btn:FindFirstChild("Currency")
						if cur then
							cur.Visible=true
							cur.ZIndex=54
							local amt=cur:FindFirstChild("Amt")
							if amt then amt.Text=chosen and "SELECTED" or "FREE";amt.ZIndex=55 end
							local img=cur:FindFirstChild("Currency_Img")
							if img then img.Visible=false end
						end
						local status=btn:FindFirstChild("OwnStatus")
						if status then status.Visible=false end
						ex.shopCards[#ex.shopCards+1]=btn.Activated:Connect(function()
							openDetail(it)
						end)
					end
					frame.Parent=scroll
				end
			end
			title.Text=cat.." • "..tostring(total).." available"
			sizeCells()
			updateViews()
		end
		ex.shopCons[#ex.shopCons+1]=detail.Confirm.Activated:Connect(function()
			local it=selected
			if not it or not detail.Visible or not panel.Visible or not shop.Visible then return end
			local equipped=isEquipped(it)
			if it.catagory=="Emotes" then
				cfg.emote=equipped and "" or tostring(it.animID)
				local row=ex.rows.emote
				if row then row.Text=cfg.emote end
				syncEmote(LP.Character)
			elseif it.catagory=="Animations" then
				if not setPack(equipped and "" or tostring(it.ID)) then return end
				local row=ex.rows.animPack
				if row then row.Text=cfg.animPack end
				anims(LP.Character)
			else
				local key=cosKeys[it.catagory]
				if not key then return end
				cfg[key]=equipped and "" or tostring(it.ID)
				syncCos()
			end
			save()
			syncDetail()
			for frame,rec in previews do
				local btn=frame:FindFirstChild("ItemButton")
				if btn then
					local chosen=isEquipped(rec.item)
					btn.ItemName.Text=(chosen and "✓ " or "")..tostring(rec.item.name or rec.item.ID)
					btn.Currency.Amt.Text=chosen and "SELECTED" or "FREE"
				end
			end
		end)
		ex.shopCons[#ex.shopCons+1]=detail.Cancel.Activated:Connect(clearDetail)
		local function show(cat)
			clearDetail()
			ex.shopCat=cat
			local yes=shopOn(cat)
			panel.Visible=yes
			syncNative()
			if yes then refresh() end
			updateViews()
		end
		ex.shopSync=function()
			local current
			for cat in catsMap do
				local button=cats:FindFirstChild(cat)
				if button and not button.Visible then current=cat;break end
			end
			local changed=ex.shopCat~=current
			ex.shopCat=current
			local yes=shopOn(current)
			if panel.Visible~=yes then panel.Visible=yes;changed=true end
			syncNative()
			if changed then clearDetail() end
			if yes and changed then refresh() end
			syncDetail()
			updateViews()
		end
		for _,button in cats:GetChildren() do
			if button:IsA("GuiButton") and (button.Name=="Emotes" or button.Name=="Animations" or button.Name=="Auras" or button.Name=="Tanks" or button.Name=="Buddies" or button.Name=="Skins" or button.Name=="Gamepasses" or button.Name=="Currency" or button.Name=="BoostIntensity") then
				ex.shopCons[#ex.shopCons+1]=button.Activated:Connect(function()
					show(button.Name)
				end)
			end
		end
		local ev=child(shop,"CL_ShopScript","ShowCategory")
		if ev and ev:IsA("BindableEvent") then
			ex.shopCons[#ex.shopCons+1]=ev.Event:Connect(function(cat)
				if type(cat)=="string" then show(cat:sub(1,1):upper()..cat:sub(2):lower()) end
			end)
		end
		ex.shopCons[#ex.shopCons+1]=search:GetPropertyChangedSignal("Text"):Connect(function()
			if shopOn(ex.shopCat) then refresh() end
		end)
		ex.shopCons[#ex.shopCons+1]=scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			sizeCells()
			updateViews()
		end)
		for _,obj in {shop,list,panel} do
			ex.shopCons[#ex.shopCons+1]=obj:GetPropertyChangedSignal("Visible"):Connect(function()
				if not shop.Visible then clearDetail() end
				updateViews()
			end)
		end
		for _,prop in {"Visible","Interactable"} do
			ex.shopCons[#ex.shopCons+1]=native:GetPropertyChangedSignal(prop):Connect(function()
				if panel.Visible then syncNative() end
			end)
		end
		ex.shopCons[#ex.shopCons+1]=scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(updateViews)
		ex.shopCons[#ex.shopCons+1]=layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateViews)
		for name in catsMap do
			local button=cats:FindFirstChild(name)
			if button then
				ex.shopCons[#ex.shopCons+1]=button:GetPropertyChangedSignal("Visible"):Connect(function()
					task.defer(function()
						if ctx.alive() and ex.shop==shop and ex.shopSync then ex.shopSync() end
					end)
				end)
			end
		end
		ex.shopSync()
	end
	local function clearUi()
		if ex.closePick then ex.closePick();ex.closePick=nil end
		for _, c in ex.cons do c:Disconnect() end
		table.clear(ex.cons)
		if ex.page and ex.page.Parent and ex.page.Visible then
			local base=ex.page.Parent:FindFirstChild(retro and "Content" or "Main")
			if base then base.Visible=true end
		end
		for _, obj in ex.owned do if obj.Parent then obj:Destroy() end end
		table.clear(ex.owned)
		table.clear(ex.rows)
		if ex.swatches then table.clear(ex.swatches) end
		ex.tab,ex.page,ex.open=nil,nil,nil
	end
	local function mount()
		local options=retro and child(pg,"GameGui","Options") or child(pg,"MenuGui","Options")
		local content=child(options,"Window","Content")
		local cats=child(content,"Categories")
		local pages=child(content,"Pages")
		local base=child(cats,"Main")
		local src=child(pages,"Main")
		if retro then cats=options;pages=options;base=child(options,"Close");src=child(options,"Content") end
		if not (base and src and (src:IsA("ScrollingFrame") or src:IsA("Frame"))) then return false end
		if ex.page and ex.page.Parent==pages and ex.tab and ex.tab.Parent==cats then return true end
		clearUi()
		local tab=own(base:Clone())
		tab.Name="FE2Helper"
		tab.LayoutOrder=13
		tab.BackgroundColor3=Color3.fromRGB(127,140,141)
		local title=tab:FindFirstChildWhichIsA("TextLabel")
		if title then title.Text="Helper" end
		if retro then
			tab.Text="Helper";tab.Size=UDim2.fromScale(0.24,0.095);tab.Position=UDim2.fromScale(0.76,0);tab.ZIndex=5;tab.TextColor3=Color3.new(1,1,1)
			for _,obj in tab:GetChildren() do obj:Destroy() end
		end
		tab.Parent=cats
		local page
		if src:IsA("ScrollingFrame") then
			page=own(src:Clone())
		else
			page=own(Instance.new("ScrollingFrame"))
			for _, prop in {"Size","Position","AnchorPoint","BackgroundColor3","BackgroundTransparency","BorderSizePixel","ZIndex","LayoutOrder"} do
				page[prop]=src[prop]
			end
			for _, obj in src:GetChildren() do
				if obj:IsA("UIScale") or obj:IsA("UICorner") or obj:IsA("UIGradient") then obj:Clone().Parent=page end
			end
		end
		if not page:FindFirstChildOfClass("UIScale") then Instance.new("UIScale",page) end
		page.Name="FE2Helper"
		for _, obj in page:GetChildren() do
			if not (obj:IsA("UIScale") or obj:IsA("UICorner") or obj:IsA("UIGradient")) then obj:Destroy() end
		end
		page.Visible=false
		page.CanvasSize=UDim2.new()
		page.AutomaticCanvasSize=Enum.AutomaticSize.Y
		page.ScrollingDirection=Enum.ScrollingDirection.Y
		page.ScrollBarThickness=5
		local list=Instance.new("UIListLayout")
		list.SortOrder=Enum.SortOrder.LayoutOrder
		list.Padding=UDim.new(0,4)
		list.Parent=page
		local pad=Instance.new("UIPadding")
		pad.PaddingLeft=UDim.new(0,7)
		pad.PaddingRight=UDim.new(0,7)
		pad.PaddingTop=UDim.new(0,7)
		pad.PaddingBottom=UDim.new(0,7)
		pad.Parent=page
		local function label(parent, name, size, pos)
			local t=Instance.new("TextLabel")
			t.BackgroundTransparency=1
			t.Font=Enum.Font.Highway
			t.TextColor3=Color3.new(1,1,1)
			t.TextScaled=true
			t.TextXAlignment=Enum.TextXAlignment.Left
			t.Text=name
			t.Size=size
			t.Position=pos
			t.Parent=parent
			local lim=Instance.new("UITextSizeConstraint")
			lim.MaxTextSize=19
			lim.MinTextSize=9
			lim.Parent=t
			return t
		end
		local function rounded(obj)
			local c=Instance.new("UICorner")
			c.CornerRadius=UDim.new(0,5)
			c.Parent=obj
		end
		local function assetId(val)
			return tostring(val or ""):match("^%s*rbxassetid://(%d+)%s*$") or tostring(val or ""):match("^%s*(%d+)%s*$")
		end
		local function picks(key, typ)
			local out,seen={},{}
			local function add(name,id)
				id=assetId(id)
				if id and not seen[id] then seen[id]=true;out[#out+1]={name=name,id=id} end
			end
			if typ=="hex" then
				for _,v in {{"White","FFFFFF"},{"Red","F44336"},{"Orange","FF9800"},{"Yellow","FFEB3B"},{"Green","4CAF50"},{"Cyan","00BCD4"},{"Blue","2196F3"},{"Purple","9C27B0"},{"Pink","E91E63"},{"Slate","607D8B"}} do out[#out+1]={name=v[1],id=v[2]} end
				return out
			end
			local slot
			for name,k in slots do if k==key then slot=name;break end end
			if slot or typ=="pack" then
				local items=child(Rsp,"Items","Animations")
				local lib=ctx.dataLib()
				local names={}
				for _,it in lib and lib.ItemData or ctx.cache.shopItems or {} do
					if type(it)=="table" and tostring(it.catagory):lower()=="animations" then names[tostring(it.ID)]=it.name end
				end
				for _,pack in items and items:GetChildren() or {} do
					add(names[pack.Name] or ("Animation "..pack.Name),typ=="pack" and pack.Name or pack:GetAttribute(slot))
				end
				if slot then
					local defaults=child(Rsp,"Animations","AnimIDs")
					for _,obj in defaults and defaults:GetChildren() or {} do
						if obj:IsA("ValueBase") and obj.Name:lower()==slot then add("Game default",obj.Value) end
					end
				end
			else
				for _,root in {child(ps,"BGM_Folder"),child(ps,"SFX_Folder"),ss,retro and main or nil,Rsp,ctx.curMap()} do
					if root then
						for _,obj in root:GetDescendants() do
							if obj:IsA("Sound") and obj~=ex.music then
								local id=obj.SoundId
								for _,group in {"clickSnd","wallSnd","slideSnd","zipSnd","airSnd"} do
									local rec=ex.old[group] and ex.old[group][obj]
									rec=rec and rec.SoundId
									if rec and id==rec.last then id=rec.base;break end
								end
								add(obj.Name,id)
							end
						end
					end
				end
			end
			table.sort(out,function(a,b) return a.name:lower()<b.name:lower() end)
			return out
		end
		local popup,pcons,pkey
		local function closePick()
			for _,c in pcons or {} do c:Disconnect() end
			pcons,pkey=nil,nil
			if popup then popup:Destroy();popup=nil end
		end
		ex.closePick=closePick
		local function showPick(key,s,ctrl,row)
			if popup then
				local same=pkey==key
				closePick()
				if same then return end
			end
			pkey=key
			local opts=picks(key,s[3])
			table.insert(opts,1,{name="Game default / clear",id=""})
			local box=Instance.new("ScrollingFrame")
			box.Name="AssetChoices"
			box.LayoutOrder=row.LayoutOrder+1
			box.Size=UDim2.new(1,0,0,math.min(180,#opts*30+6))
			box.AutomaticCanvasSize=Enum.AutomaticSize.Y
			box.CanvasSize=UDim2.new()
			box.ScrollBarThickness=4
			box.BackgroundColor3=Color3.fromRGB(28,39,50)
			rounded(box)
			local layout=Instance.new("UIListLayout",box)
			layout.SortOrder=Enum.SortOrder.LayoutOrder
			popup=box
			pcons={}
			for i,opt in opts do
				local btn=Instance.new("TextButton")
				btn.LayoutOrder=i
				btn.Size=UDim2.new(1,-6,0,30)
				btn.BackgroundColor3=Color3.fromRGB(54,73,88)
				btn.TextColor3=Color3.new(1,1,1)
				btn.Text=opt.name..(s[3]=="id" and opt.id~="" and ("  ·  "..opt.id) or "")
				btn.Font=Enum.Font.Highway
				btn.TextSize=15
				if s[3]=="hex" and opt.id~="" then
					btn.BackgroundColor3=Color3.fromHex(opt.id)
					local c=btn.BackgroundColor3
					btn.TextColor3=c.R*0.299+c.G*0.587+c.B*0.114>0.6 and Color3.new(0,0,0) or Color3.new(1,1,1)
				end
				btn.Parent=box
				pcons[#pcons+1]=btn.Activated:Connect(function()
					local val=clean(s,opt.id)
					if s[3]=="pack" then setPack(val) else cfg[key]=val end
					ctrl.Text=tostring(cfg[key])
					if ex.swatches and ex.swatches[key] then ex.swatches[key]() end
					closePick();save();apply()
				end)
			end
			box.Parent=page
		end
		ex.rows={}
		ex.swatches={}
		for i,s in specs do
			local key=s[2]
			if key and not supported(key) then continue end
			local row=Instance.new("Frame")
			row.Name=key or s[1]
			row.LayoutOrder=i*2
			row.Size=UDim2.new(1,0,0,key and 42 or 29)
			row.BackgroundColor3=key and Color3.fromRGB(43,60,77) or Color3.fromRGB(31,44,56)
			row.BackgroundTransparency=key and 0.15 or 0.1
			rounded(row)
			row.Parent=page
			label(row,s[1],UDim2.new(key and 0.57 or 0.94,0,0.82,0),UDim2.fromScale(0.03,0.09))
			if key then
				local ctrl
				if s[3]=="bool" then
					ctrl=Instance.new("TextButton")
					local function update()
						ctrl.Text=cfg[key] and "On" or "Off"
						ctrl.BackgroundColor3=cfg[key] and Color3.fromRGB(39,140,95) or Color3.fromRGB(83,99,111)
					end
					update()
					bind(ctrl.Activated,function() cfg[key]=not cfg[key];update();save();apply() end)
				else
					ctrl=Instance.new("TextBox")
					ctrl.ClearTextOnFocus=false
					ctrl.Text=tostring(cfg[key])
					ctrl.PlaceholderText=s[3]=="hex" and "Default" or s[3]=="id" and "Asset ID" or s[3]=="pack" and "Shop pack" or "Default"
					ctrl.BackgroundColor3=Color3.fromRGB(79,98,115)
					bind(ctrl.FocusLost,function()
						local val=clean(s,ctrl.Text)
						if s[3]=="pack" then setPack(val) else cfg[key]=val end
						ctrl.Text=tostring(cfg[key])
						if ex.swatches[key] then ex.swatches[key]() end
						save();apply()
					end)
				end
				ctrl.Name="Value"
				ctrl.Font=Enum.Font.Highway
				ctrl.TextColor3=Color3.new(1,1,1)
				ctrl.TextScaled=true
				ctrl.Size=UDim2.fromScale(0.36,0.78)
				ctrl.Position=UDim2.fromScale(0.61,0.11)
				rounded(ctrl)
				ctrl.Parent=row
				if s[3]=="id" or s[3]=="hex" or s[3]=="pack" then
					ctrl.Size=UDim2.fromScale(0.25,0.78)
					local pick=Instance.new("TextButton")
					pick.Name="Browse"
					pick.Text="..."
					pick.Font=Enum.Font.Highway
					pick.TextSize=20
					pick.TextColor3=Color3.new(1,1,1)
					pick.BackgroundColor3=Color3.fromRGB(52,106,145)
					pick.Size=UDim2.fromScale(0.10,0.78)
					pick.Position=UDim2.fromScale(0.87,0.11)
					rounded(pick)
					pick.Parent=row
					if s[3]=="hex" then
						local function swatch()
							local c=color(key)
							pick.BackgroundColor3=c or Color3.fromRGB(52,106,145)
							pick.TextColor3=c and c.R*0.299+c.G*0.587+c.B*0.114>0.6 and Color3.new(0,0,0) or Color3.new(1,1,1)
							pick.Text=c and " " or "..."
						end
						ex.swatches[key]=swatch
						swatch()
					end
					bind(pick.Activated,function() showPick(key,s,ctrl,row) end)
				end
				local lim=Instance.new("UITextSizeConstraint")
				lim.MaxTextSize=18
				lim.MinTextSize=9
				lim.Parent=ctrl
				ex.rows[key]=ctrl
			end
		end
		page.Parent=pages
		ex.page,ex.tab=page,tab
		local function select()
			if not page.Parent then return end
			if retro then
				page.Visible=not page.Visible;src.Visible=not page.Visible;tab.Text=page.Visible and "Back" or "Helper"
				return
			end
			for _, obj in pages:GetChildren() do
				if obj:IsA("GuiObject") then obj.Visible=obj==page end
			end
			for _, obj in cats:GetChildren() do
				if obj:IsA("TextButton") then obj.BackgroundColor3=obj==tab and Color3.fromRGB(52,152,219) or Color3.fromRGB(127,140,141) end
			end
			local scale=page:FindFirstChildOfClass("UIScale")
			if scale then scale.Scale=1 end
		end
		bind(tab.Activated,select)
		if retro then bind(options:GetPropertyChangedSignal("Visible"),function() if not options.Visible and page.Visible then select() end end) end
		ex.open=function()
			if not options.Visible then
				local ev=child(main,"ViewMenu")
				if retro and cenv and type(cenv.changeMenu)=="function" then cenv.changeMenu(4)
				elseif ev and ev:IsA("BindableEvent") then ev:Fire(options) else options.Visible=true end
			end
			if not retro or not page.Visible then select() end
		end
		return true
	end
	local prevStop=ctx.stop
	ctx.stop=function()
		local idx=ctx.cache.floodIndex
		if idx then for _,c in idx.cons do c:Disconnect() end;for _,c in idx.watch do c:Disconnect() end;ctx.cache.floodIndex=nil end
		ctx.floodRestore()
		ctx.cut(ex.speedConn)
		ex.speedConn=nil
		clearShop()
		clearUi()
		if cosConn then cosConn:Disconnect();cosConn=nil end
		for cat in cosmetics do cleanCos(cat) end
		if cosRoot then cosRoot:Destroy();cosRoot=nil end
		if ex.emote then
			restore("emote")
			if ex.emote.created and ex.emote.folder.Parent then ex.emote.folder:Destroy()
			elseif ex.emote.added and ex.emote.added.Parent then ex.emote.added:Destroy() end
			ex.emote=nil
		end
		for group in ex.old do restore(group) end
		for obj in ex.esp do clearEsp(obj) end
		for _, rec in ex.anim do if rec.obj.Parent then rec.obj:Destroy() end end
		if ex.music then ex.music:Destroy() end
		ctx.note=oldNote
		return prevStop()
	end
	ex.mount=mount
	mount()
	mountShop()
	ctx.spawnLoop(function()
		local slow=0
		while ctx.alive() do
			local ok,err=pcall(fast)
			if not ok and not ex.fastErr then ex.fastErr=true;warn("FE2 Helper: "..tostring(err)) end
			if os.clock()>=slow then
				slow=os.clock()+1.25
				for _,fn in {mount,mountShop,visual,audio} do
					local good,e=pcall(fn)
					if not good and not ex[fn] then ex[fn]=true;warn("FE2 Helper: "..tostring(e)) end
				end
			end
			task.wait(0.2)
		end
	end)
end

ctx.mkUi()
ctx.installExtras()
ctx.startPassiveRemotes()
ctx.startButtonAura()
if ctx.support("bonus") then
	ctx.startBonusCollector()
end
if ctx.support("challenges") then
	ctx.startChallenges()
end
if ctx.support("flood") then
	ctx.startFloodColors()
end
ctx.startUiUnlocks()
if ctx.support("clip") or ctx.support("fpfx") or ctx.support("rescue") then ctx.startFeOptionManagers() end
ctx.startPhysicsOptions()
if ctx.support("femVote") then
	ctx.startFemAutoVote()
end
if ctx.isFEMGame() then
	ctx.startFemButtonCache()
	ctx.startFemZipPatch()
	ctx.startFemZipStop()
end
if LP and LP.Character then
	ctx.hookZipStop(LP.Character)
end
if ctx.opt.zipFastOn and ctx.opt.zipAutoOn then
	task.defer(ctx.reapplyZipSpeed)
end

if LP then
	chC = LP.CharacterAdded:Connect(ctx.onChar)
	if LP.Character then
		ctx.spawnLoop(ctx.onChar, LP.Character)
	end
end

ctx.antiVoid(ctx.curMap)
ctx.note("Ready [" .. ctx.profileName() .. "]")

ctx.spawnLoop(function()
	while ctx.alive() do
		local ok, err = xpcall(function()
			task.wait(SCI)
			if not on then
				return
			end
			local m = ctx.curMap()
			local ig = ctx.inState("InGame")
			if m and ig and m ~= cur then
				cur = m
				tok += 1
				local id = tok
				ctx.note("New Map")
				ctx.onMap(m, id)
			elseif not m or not ig then
				cur = nil
			end
		end, __traceback)

		if not ok then
			warn(err)
			ctx.note("Loop error; continuing")
			task.wait(0.25)
		end
	end
end)
