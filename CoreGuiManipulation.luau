local PROXY = "https://na-discord.ltseverydayyou.workers.dev"
local SMALL_IMAGE = "https://gitlab.com/ltseverydayyou/Nameless-Admin/-/raw/main/NAimages/NAnew.png"

local blacklistMessage = "are you serious???"
local blacklist = {
	[8523781134] = true,
	[2521585756] = true,
	[3350084310] = true,
	[3101266219] = true,
	[4625827007] = true,
	[10250882660] = true,
}

local function getEnv()
	if type(getgenv) == "function" then
		local ok, got = pcall(getgenv)
		if ok and type(got) == "table" then
			return got
		end
	end
	if type(_G) == "table" then
		return _G
	end
	return {}
end

local env = getEnv()

local function getPrivateNA()
	local registry
	if type(getreg) == "function" then
		local ok, got = pcall(getreg)
		if ok then registry = got end
	end
	if type(registry) ~= "table" and type(debug) == "table" and type(debug.getregistry) == "function" then
		local ok, got = pcall(debug.getregistry)
		if ok then registry = got end
	end

	local root = type(registry) == "table" and rawget(registry, "__nameless_admin_private") or nil
	local testing = type(root) == "table" and rawget(root, "testing") or nil
	return type(testing) == "table" and testing or nil
end

local private = getPrivateNA()

local function index(obj, key)
	return obj[key]
end

local function assign(obj, key, value)
	obj[key] = value
end

local function readProtectedGlobal(key)
	local sources = { env }
	if type(shared) == "table" then
		sources[#sources + 1] = shared
	end
	if type(_G) == "table" then
		sources[#sources + 1] = _G
	end
	if type(private) == "table" then
		sources[#sources + 1] = private
		local privateShared = rawget(private, "shared")
		if type(privateShared) == "table" then
			sources[#sources + 1] = privateShared
		end
		local privateRuntime = rawget(private, "runtime")
		if type(privateRuntime) == "table" then
			sources[#sources + 1] = privateRuntime
		end
	end

	for _, source in ipairs(sources) do
		if type(source) == "table" then
			local ok, value = pcall(rawget, source, key)
			if ok and value ~= nil then
				return value
			end
			ok, value = pcall(index, source, key)
			if ok and value ~= nil then
				return value
			end
		end
	end
end

local function syncProtectedGlobals()
	local keys = {
		"adminName",
		"mainName",
		"testingName",
		"NATestingVer",
		"ActivateAprilMode",
		"NA_LOADED",
		"ltseverydayyou_NA",
		"usingRealNAorsomethingidkARYSSUCKSASS",
		"__NAServiceResolver",
	}

	for _, key in ipairs(keys) do
		local value = readProtectedGlobal(key)
		if value ~= nil and type(env) == "table" then
			pcall(assign, env, key, value)
		end
	end
end

syncProtectedGlobals()

local NAlib = {}

NAlib.isProperty = function(inst, prop)
	local ok, result = pcall(index, inst, prop)
	if not ok then
		return nil
	end
	return result
end

NAlib.setProperty = function(inst, prop, value)
	local ok = pcall(assign, inst, prop, value)
	return ok
end

local function getProperty(inst, prop, fallback)
	local value = NAlib.isProperty(inst, prop)
	if value == nil then
		return fallback
	end
	return value
end

local __lt = readProtectedGlobal("__NAServiceResolver") or readProtectedGlobal("__lt")
local services = {}

local function Service(name)
	if services[name] then
		return services[name]
	end
	local svc
	if type(__lt) == "table" then
		if type(cloneref) == "function" and type(__lt.cs) == "function" then
			local ok, value = pcall(__lt.cs, name, cloneref)
			if ok then svc = value end
		end
		if not svc and type(__lt.gs) == "function" then
			local ok, value = pcall(__lt.gs, name)
			if ok then svc = value end
		end
	end
	if not svc then
		local ok, value = pcall(function()
			if type(cloneref) == "function" then
				return cloneref(game:GetService(name))
			end
			return game:GetService(name)
		end)
		if ok then svc = value end
	end
	services[name] = svc
	return svc
end

local runtime = type(private) == "table" and rawget(private, "runtime") or nil
local owner = type(runtime) == "table" and runtime or env
local runKey = "__NAWebhookWork"
local prior = rawget(owner, runKey)
if type(prior) == "table" and type(prior.cancel) == "function" then
	pcall(prior.cancel)
end
local state = { jobs = {}; started = os.clock(); phase = "checking"; cancelled = false; }
rawset(owner, runKey, state)
local runToken = readProtectedGlobal("_NARunToken")

local function alive()
	if state.cancelled then return false end
	if rawget(owner, runKey) ~= state then return false end
	if runToken ~= nil and readProtectedGlobal("_NARunToken") ~= runToken then return false end
	local manage = type(runtime) == "table" and rawget(runtime, "NAmanage")
	local run = type(manage) == "table" and rawget(manage, "_runtimeState")
	if type(run) == "table" and run.unloading == true then return false end
	local stuff = type(runtime) == "table" and rawget(runtime, "NAStuff")
	return not (type(stuff) == "table" and stuff._unloading == true)
end

local function cancelJob(job)
	if not job then return end
	job.active = false
	state.jobs[job] = nil
	local th = job.thread
	job.thread = nil
	if th and th ~= coroutine.running() and coroutine.status(th) ~= "dead" then
		pcall(task.cancel, th)
	end
end

state.cancel = function()
	state.cancelled = true
	for job in pairs(state.jobs) do cancelJob(job) end
end

local function startJob(fn)
	local job = { active = true; }
	state.jobs[job] = true
	job.thread = task.defer(function()
		local ok, value = pcall(fn)
		if job.active and alive() then
			job.ok = ok
			job.value = value
			job.done = true
			job.at = os.clock()
		end
		state.jobs[job] = nil
		job.thread = nil
		if state.done and next(state.jobs) == nil then state.cancel = nil end
	end)
	return job
end

local function awaitJob(job, deadline)
	while not job.done and alive() and os.clock() < deadline do task.wait(0.03) end
	if not job.done or not alive() or (job.at or math.huge) > deadline then
		cancelJob(job)
		return false, alive() and "timeout" or "cancelled"
	end
	local ok, value = job.ok, job.value
	job.ok = nil
	job.value = nil
	job.active = false
	return ok, value
end

local function limited(seconds, fn)
	local deadline = os.clock() + math.max(0.05, seconds)
	return awaitJob(startJob(fn), deadline)
end

local function stop(msg)
	state.phase = "rejected"
	state.cancel()
	local players = Service("Players")
	local lp = players and players.LocalPlayer
	if lp then pcall(function() lp:Kick(msg or blacklistMessage) end) end
	task.wait(1)
	repeat
	until false
end

local function addId(t, id)
	id = tonumber(id)
	if id and id > 0 then
		t[id] = true
	end
end

local function addText(t, value)
	value = type(value) == "string" and value or tostring(value or "")
	if value ~= "" then
		t[value:lower()] = true
	end
end

local function sameText(a, b)
	if type(a) ~= "string" or type(b) ~= "string" then
		return false
	end
	return a:lower() == b:lower()
end

local function markSpoof(out, why)
	out.spoof = true
	out.reasons[#out.reasons + 1] = why
end

local function getHwid()
	local fns = {
		gethwid,
		get_hwid,
		hwid,
	}

	for i = 1, 3 do
		local fn = fns[i]
		if type(fn) == "function" then
			local ok, got = pcall(fn)
			if ok and got ~= nil then
				got = tostring(got)
				if got ~= "" then
					return got, "Executor HWID"
				end
			end
		end
	end

	local ok, ras = pcall(function()
		return Service("RbxAnalyticsService")
	end)

	if ok and ras then
		local ok2, got = pcall(function()
			return ras:GetClientId()
		end)

		if ok2 and got ~= nil then
			got = tostring(got)
			if got ~= "" then
				return got, "Roblox Client ID"
			end
		end
	end

	return nil
end

local reqFns = { request, http_request, (syn and syn.request), (http and http.request) }
local http
for i = 1, 4 do
	local fn = reqFns[i]
	if type(fn) == "function" then http = fn; break end
end
local HttpService = Service("HttpService")

local executor, execVer = "Unknown", "Unknown"
local resolver = identifyexecutor or identifyexec
if type(resolver) == "function" then
	local ok, name, ver = pcall(resolver)
	if ok then
		if name ~= nil and tostring(name) ~= "" then executor = tostring(name) end
		if ver ~= nil and tostring(ver) ~= "" then execVer = tostring(ver) end
	end
end
local nativeFn = getProperty(HttpService, "RequestAsync", nil)
local native = executor:lower() == "delta" and type(nativeFn) == "function"
state.transport = native and "roblox" or "executor"

local function post(opts)
	if native then
		local ok, resp = pcall(function()
			return HttpService:RequestAsync({
				Url = opts.Url; Method = opts.Method; Headers = opts.Headers; Body = opts.Body;
			})
		end)
		if ok then return resp end
		local msg = tostring(resp):lower()
		local blocked = msg:find("http requests are not enabled", 1, true)
			or msg:find("http requests can only be executed by game server", 1, true)
			or msg:find("current identity", 1, true)
			or msg:find("lacking capability", 1, true)
		if not blocked then error(resp, 0) end
		native = false
		state.transport = "executor"
	end
	if type(http) == "function" then return http(opts) end
end

local function jdec(str)
	if type(str) ~= "string" or str == "" then
		return nil
	end
	local ok, res = pcall(function()
		return HttpService:JSONDecode(str)
	end)
	if ok then
		return res
	end
end

local function jenc(tab)
	local ok, res = pcall(function()
		return HttpService:JSONEncode(tab)
	end)
	if ok then
		return res
	end
end

local function status(resp)
	if type(resp) ~= "table" then return nil end
	return tonumber(resp.StatusCode or resp.statusCode or resp.status or resp.Status)
end

local function response(resp)
	if type(resp) == "string" then return #resp <= 262144 and resp or nil end
	if type(resp) ~= "table" then return nil end
	local body = resp.Body or resp.body
	return type(body) == "string" and #body <= 262144 and body or nil
end

local function reqBody(url, method, body)
	method = method or "GET"
	local ok, resp = limited(3, function()
		if method == "GET" then return game:HttpGet(url) end
		if type(http) ~= "function" then return nil end
		return http({
			Url = url;
			Method = method;
			Headers = { Accept = "application/json"; ["Content-Type"] = "application/json"; };
			Body = body;
			Timeout = 3;
		})
	end)
	if not ok then return nil end
	local code = status(resp)
	if code and (code < 200 or code >= 300) then return nil end
	return response(resp)
end

local userRows = {}
local function userInfo(uid)
	uid = tonumber(uid)
	if not uid or uid <= 0 then return nil end
	if userRows[uid] ~= nil then return userRows[uid] or nil end
	userRows[uid] = false
	local users = Service("UserService")
	if not users then return nil end
	local ok, rows = limited(3, function()
		return users:GetUserInfosByUserIdsAsync({ uid })
	end)
	if ok and type(rows) == "table" then
		for _, row in pairs(rows) do
			if type(row) == "table" and tonumber(row.Id) == uid and type(row.Username) == "string" and row.Username ~= "" then
				userRows[uid] = row
				return row
			end
		end
	end
	return nil
end

local function apiIdFromName(name, known)
	if type(name) ~= "string" or name == "" then
		return nil
	end

	local info = userInfo(known)
	if info and sameText(info.Username, name) then
		return tonumber(info.Id), info.Username, info.DisplayName
	end

	local body = jenc({
		usernames = { name },
		excludeBannedUsers = false
	})
	if type(body) ~= "string" then
		return nil
	end

	local data = jdec(reqBody("https://users.roblox.com/v1/usernames/users", "POST", body))
	local row = type(data) == "table" and type(data.data) == "table" and data.data[1] or nil
	if type(row) ~= "table" then
		return nil
	end

	local id = tonumber(row.id)
	local real = type(row.name) == "string" and row.name or ""
	if id and id > 0 and real ~= "" then
		return id, real, type(row.displayName) == "string" and row.displayName or nil
	end
end

local function apiNameFromId(uid)
	uid = tonumber(uid)
	if not uid or uid <= 0 then
		return nil
	end

	local row = userInfo(uid)
	if row then return row.Username, row.DisplayName end

	local data = jdec(reqBody("https://users.roblox.com/v1/users/" .. tostring(uid), "GET"))
	if type(data) ~= "table" then
		return nil
	end

	local id = tonumber(data.id)
	local real = type(data.name) == "string" and data.name or ""
	if id and id == uid and real ~= "" then
		return real, type(data.displayName) == "string" and data.displayName or nil
	end
end

local function getNameId(players, name)
	if not players or type(name) ~= "string" or name == "" then
		return nil
	end
	local ok, got = limited(3, function()
		return players:GetUserIdFromNameAsync(name)
	end)
	got = ok and tonumber(got) or nil
	if got and got > 0 then
		return got
	end
end

local function getIdName(players, uid)
	uid = tonumber(uid)
	if not players or not uid or uid <= 0 then
		return nil
	end
	local ok, got = limited(3, function()
		return players:GetNameFromUserIdAsync(uid)
	end)
	if ok and type(got) == "string" and got ~= "" then
		return got
	end
end

local function keyList(tab)
	local out = {}
	for key in pairs(tab) do
		out[#out + 1] = key
	end
	table.sort(out, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return out
end

local identity
local function getIdentity()
	if identity then return identity end
	local out = {
		ids = {},
		names = {},
		reasons = {},
		spoof = false,
	}
	local players = Service("Players")
	local lp = players and players.LocalPlayer
	if not lp then
		markSpoof(out, "missing_local_player")
		return out
	end

	local uid = getProperty(lp, "UserId", nil)

	uid = tonumber(uid)
	local name = tostring(getProperty(lp, "Name", ""))
	local dname = tostring(getProperty(lp, "DisplayName", ""))

	out.uid = uid
	out.name = name
	out.displayName = dname
	addId(out.ids, uid)
	addText(out.names, name)
	addText(out.names, dname)

	if not uid or uid < 2 then
		markSpoof(out, "invalid_user_id")
	end

	if name == "" then
		markSpoof(out, "missing_username")
	end

	if name ~= "" then
		local mid = getNameId(players, name)
		if mid then
			out.nameId = mid
			addId(out.ids, mid)
			if uid and uid >= 2 and uid ~= mid then
				markSpoof(out, "name_to_id_mismatch")
			end
		end

		local aid, aname, adname = apiIdFromName(name, mid or uid)
		if aid then
			out.apiNameId = aid
			out.apiName = aname
			out.apiDisplayName = adname
			addId(out.ids, aid)
			addText(out.names, aname)
			addText(out.names, adname)
			if uid and uid >= 2 and uid ~= aid then
				markSpoof(out, "api_name_to_id_mismatch")
			end
			if mid and mid ~= aid then
				markSpoof(out, "async_api_id_mismatch")
			end
			if aname ~= "" and not sameText(name, aname) then
				markSpoof(out, "api_username_mismatch")
			end
		end
	end

	if uid and uid > 0 then
		local real = getIdName(players, uid)
		if real then
			out.idName = real
			addText(out.names, real)
			if name ~= "" and not sameText(name, real) then
				markSpoof(out, "id_to_name_mismatch")
			end
		end

		local apiName, apiDname = apiNameFromId(uid)
		if apiName then
			out.apiIdName = apiName
			out.apiIdDisplayName = apiDname
			addText(out.names, apiName)
			addText(out.names, apiDname)
			if name ~= "" and not sameText(name, apiName) then
				markSpoof(out, "api_id_to_name_mismatch")
			end
			if real and not sameText(real, apiName) then
				markSpoof(out, "async_api_name_mismatch")
			end
		end
	end

	out.bestId = out.apiNameId or out.nameId or (uid and uid >= 2 and uid or nil)
	out.idList = keyList(out.ids)
	out.nameList = keyList(out.names)
	out.hwid, out.hwidType = getHwid()
	identity = out
	return out
end

local function isBlacklisted()
	local id = getIdentity()
	for uid in pairs(id.ids) do
		if blacklist[uid] == true then
			return true, id
		end
	end
	if id.spoof == true then
		return true, id
	end
	return false, id
end

local players = Service("Players")
local lp = players and players.LocalPlayer
local localId = getProperty(lp, "UserId", nil)
localId = tonumber(localId)
local localName = tostring(getProperty(lp, "Name", ""))
if not lp or not localId or localId < 2 or localId % 1 ~= 0 or localName == "" or blacklist[localId] then
	stop(blacklistMessage)
end
local bad = isBlacklisted()
if not alive() then state.cancel(); error("NA webhook was cancelled.", 0) end
if bad then stop(blacklistMessage) end

local function ServiceCall(name, method, ...)
	if type(__lt) == "table" and type(__lt.cm) == "function" then
		local ok, result = pcall(__lt.cm, name, method, ...)
		if ok then
			return result
		end
	end

	local svc = Service(name)
	if svc == nil then
		return nil
	end

	local okMethod, member = pcall(function()
		return svc[method]
	end)
	if not okMethod or type(member) ~= "function" then
		return nil
	end

	local okCall, result = pcall(member, svc, ...)
	if okCall then
		return result
	end

	return nil
end

state.phase = "ready"

local function text(value, fallback)
	if value == nil then return fallback or "Unavailable" end
	value = tostring(value)
	if value == "" then return fallback or "Unavailable" end
	return value
end

local function clip(value, limit)
	value = text(value):sub(1, limit + 4):gsub("[%z\1-\8\11\12\14-\31\127]", "")
	if #value > limit then
		local at = math.max(0, limit - 3)
		while at > 0 do
			local byte = value:byte(at + 1)
			if not byte or byte < 128 or byte >= 192 then break end
			at = at - 1
		end
		value = value:sub(1, at).."..."
	end
	if utf8 and type(utf8.len) == "function" then
		local ok, len = pcall(utf8.len, value)
		if not ok or not len then value = value:gsub("[\128-\255]", "") end
	end
	return value ~= "" and value or "Unavailable"
end

local function md(value, limit)
	return (clip(value, limit or 180):gsub("([\\`*_~|%[%]<>])", "\\%1"))
end

local function code(value, limit)
	return "`"..clip(value, limit or 140):gsub("`", "'"):gsub("[\r\n]", " ").."`"
end

local function link(value, url, limit)
	value = clip(value, limit or 180)
	if value:find("[%[%]\\`<>\r\n]") then
		return code(value, limit).." ([Open]("..url.."))"
	end
	return "["..value.."]("..url..")"
end

local function safeGet(fn, fallback)
	local ok, value = pcall(fn)
	return ok and value ~= nil and value or fallback
end

local function enumText(value)
	return text(getProperty(value, "Name", value))
end

local function logRun()
	if not alive() then return end
	state.phase = "logging"
	local metaStart = os.clock()
	local uid = identity.bestId or identity.uid
	local UIS = Service("UserInputService")
	local locales = Service("LocalizationService")
	local pID = tonumber(getProperty(game, "PlaceId", 0)) or 0
	local gID = tonumber(getProperty(game, "GameId", 0)) or 0
	local jID = text(getProperty(game, "JobId", nil), "")
	local gameLink = "https://www.roblox.com/games/"..tostring(pID)
	local profile = "https://www.roblox.com/users/"..tostring(uid).."/profile"
	local manage = type(runtime) == "table" and rawget(runtime, "NAmanage")
	local cache = type(manage) == "table" and manage.BasicInfoGameCache
	local gameName = type(cache) == "table" and cache.universeId == gID and cache.name or nil
	local creator = type(cache) == "table" and cache.universeId == gID and cache.creator or nil
	local creatorId = getProperty(game, "CreatorId", nil)
	creatorId = tonumber(creatorId)
	local creatorType = enumText(getProperty(game, "CreatorType", nil))
	local deadline = os.clock() + 4
	local gameJob
	if not gameName or not creator then
		gameJob = startJob(function() return ServiceCall("MarketplaceService", "GetProductInfo", pID) end)
	end
	local voiceCache = type(manage) == "table" and manage.BasicInfoVoiceCache
	local voice = type(voiceCache) == "table" and voiceCache.userId == uid and voiceCache.value or nil
	local voiceJob
	if not voice or voice == "Unknown" then
		voiceJob = startJob(function()
			local svc = Service("VoiceChatService")
			if svc then return svc:IsVoiceEnabledForUserIdAsync(uid) end
		end)
	end
	if gameJob then
		local ok, info = awaitJob(gameJob, deadline)
		if ok and type(info) == "table" then
			gameName = text(info.Name, gameName)
			if type(info.Creator) == "table" then
				creator = text(info.Creator.Name, creator)
				creatorId = tonumber(info.Creator.CreatorTargetId or info.Creator.Id) or creatorId
				creatorType = text(info.Creator.CreatorType or info.Creator.Type, creatorType):gsub("^Enum%.CreatorType%.", "")
			end
		end
	end
	if voiceJob then
		local ok, enabled = awaitJob(voiceJob, deadline)
		if ok and type(enabled) == "boolean" then voice = enabled and "Enabled" or "Disabled" end
	end
	if not alive() then return end
	local platform = ServiceCall("UserInputService", "GetPlatform")
	local device = platform and enumText(platform) or nil
	if not device or device == "Unavailable" then
		device = getProperty(UIS, "TouchEnabled", false) and "Mobile" or "Desktop"
	end
	local viewport = safeGet(function()
		local camera = workspace.CurrentCamera
		if camera then return string.format("%dx%d", math.floor(camera.ViewportSize.X), math.floor(camera.ViewportSize.Y)) end
	end, "Unavailable")
	local quality = safeGet(function()
		return enumText(UserSettings():GetService("UserGameSettings").SavedQualityLevel)
	end, "Unavailable")
	local rbVersion = safeGet(function() return version() end, "Unavailable")
	local tested = readProtectedGlobal("NATestingVer") == true
	local variant = tested and "Testing" or "Normal"
	local function val(v, n)
		return clip(text(v):gsub("[%c@<>]", ""), n)
	end
	local function number(v, fallback)
		v = tonumber(v)
		if not v or v ~= v or v == math.huge or v == -math.huge then return fallback or 0 end
		return math.max(0, math.floor(v))
	end
	local inputs = {}
	for _, item in ipairs({ {"Touch", "TouchEnabled"}, {"Keyboard", "KeyboardEnabled"}, {"Mouse", "MouseEnabled"}, {"Gamepad", "GamepadEnabled"} }) do
		if getProperty(UIS, item[2], false) == true then inputs[#inputs + 1] = item[1] end
	end
	if type(voice) == "boolean" then voice = voice and "Enabled" or "Disabled" end
	if voice ~= "Enabled" and voice ~= "Disabled" and voice ~= "Unknown" then voice = "Unavailable" end
	local age = tonumber(getProperty(lp, "AccountAge", nil))
	local payload = jenc({
		reportId = HttpService:GenerateGUID(false);
		consent = readProtectedGlobal("NADiagnosticsConsent") == true;
		userId = number(uid);
		username = val(identity.name, 20);
		displayName = val(identity.displayName, 180);
		accountAge = age and number(age) or -1;
		membership = val(enumText(getProperty(lp, "MembershipType", nil)), 80);
		executor = val(executor, 140);
		executorVersion = val(execVer, 100);
		platform = val(device, 100);
		experience = val(gameName, 200);
		creator = val(creator, 180);
		creatorId = number(creatorId);
		creatorType = val(creatorType, 60);
		players = number(getProperty(players, "NumPlayers", 0));
		maxPlayers = number(getProperty(players, "MaxPlayers", 0));
		placeId = number(pID);
		universeId = number(gID);
		placeVersion = number(getProperty(game, "PlaceVersion", nil));
		jobId = val(jID, 180);
		robloxVersion = val(rbVersion, 100);
		viewport = val(viewport, 30);
		graphics = val(quality, 80);
		chat = val(enumText(getProperty(lp, "ChatAvailabilityStatus", nil)), 80);
		voice = voice;
		robloxLocale = val(getProperty(locales, "RobloxLocaleId", nil), 60);
		systemLocale = val(getProperty(locales, "SystemLocaleId", nil), 60);
		input = val(#inputs > 0 and table.concat(inputs, ", ") or "Unavailable", 100);
		hwidType = val(identity.hwidType or "Client Identifier", 70);
		hwid = val(identity.hwid, 300);
		checks = identity.apiNameId and identity.apiIdName and "Matched" or "Partially available";
		variant = variant;
		april = readProtectedGlobal("ActivateAprilMode") == true;
		details = math.min(60, os.clock() - metaStart);
	})
	if not payload then state.phase = "encode_failed"; return end
	local sendEnd = os.clock() + 20
	for attempt = 1, 3 do
		if not alive() or os.clock() >= sendEnd then return end
		local waitTime = math.min(6, sendEnd - os.clock())
		local ok, resp = limited(waitTime, function()
			return post({
				Url = PROXY.."/send"; Method = "POST"; Timeout = waitTime;
				Headers = { ["Content-Type"] = "application/json"; ["httpSPYisGAY"] = "aZ8fQ1nD0lKxR3pVtC7uSgB9yMjW2oHbE5iTqU4zNcA6vLmFjP0rXdY3kG1sQeO8nH7bJwR4tL2cZ9mU5vP6yFqI0aD3oK8xS1nG7uW4eV9lM6pQ2bC0jZ5hT3kF8rY1gN7dA4mX9"; };
				Body = payload;
			})
		end)
		if not alive() then return end
		local code = ok and status(resp)
		if code and code >= 200 and code < 300 then state.phase = "sent"; return end
		if code ~= 429 or attempt == 3 then break end
		local retry = jdec(response(resp))
		local delay = type(retry) == "table" and tonumber(retry.retry_after)
		if not delay and type(resp.Headers or resp.headers) == "table" then
			for name, value in pairs(resp.Headers or resp.headers) do
				if tostring(name):lower() == "retry-after" then delay = tonumber(value); break end
			end
		end
		if not delay or delay ~= delay or delay < 0 then delay = 1 end
		delay = math.max(0.1, delay)
		if os.clock() + delay + 0.1 >= sendEnd then break end
		local untilTime = os.clock() + delay
		while alive() and os.clock() < untilTime do task.wait(math.min(0.25, untilTime - os.clock())) end
	end
	state.phase = "delivery_failed"
end

startJob(function()
	task.wait(0.15)
	local ok = pcall(logRun)
	if not ok and alive() then state.phase = "logging_failed" end
	state.done = true
end)
return true
