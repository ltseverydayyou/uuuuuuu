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

local function liveReport(reportId)
	local start = os.clock()
	local ui = game:GetService("UserInputService")
	local function get(fn, fallback)
		local ok, val = pcall(fn)
		if ok and val ~= nil then return val end
		return fallback
	end
	local function str(val, cap)
		local v = tostring(val or "Unavailable"):gsub("[%c@<>]", ""):sub(1, cap)
		while #v > 0 and not utf8.len(v) do v = v:sub(1, -2) end
		return v ~= "" and v or "Unavailable"
	end
	local function num(val)
		return math.max(0, math.floor(tonumber(val) or 0))
	end
	local ex, ver = "Unavailable", "Unavailable"
	if type(identifyexecutor) == "function" then
		local ok, a, b = pcall(identifyexecutor)
		if ok then ex, ver = a or ex, b or ver end
	end
	local info = get(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end, {})
	local inputs = {}
	for _, entry in {{"Touch","TouchEnabled"},{"Keyboard","KeyboardEnabled"},{"Mouse","MouseEnabled"},{"Gamepad","GamepadEnabled"}} do
		if get(function() return ui[entry[2]] end, false) then inputs[#inputs+1] = entry[1] end
	end
	local p = {
		reportId=reportId;
		username=str(get(function() return game:GetService("Players").LocalPlayer.Name end),20);
		executor=str(ex,100); executorVersion=str(ver,80);
		platform=str(get(function() return ui:GetPlatform().Name end,ui.TouchEnabled and "Mobile" or "Desktop"),40);
		experience=str(info.Name or "Unavailable",150);
		placeId=num(game.PlaceId); placeVersion=num(game.PlaceVersion);
		robloxVersion=str(get(function() return version() end),80);
		viewport=str(get(function() local v=workspace.CurrentCamera.ViewportSize return string.format("%dx%d",math.floor(v.X),math.floor(v.Y)) end),30);
		graphics=str(get(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Name end),40);
		input=str(table.concat(inputs,", "),80); variant=readProtectedGlobal("NATestingVer") == true and "Testing" or "Normal"; details=math.min(60,os.clock()-start);
	}
	return p
end

local function liveSend(reportId, send, encode, decode)
	local report = liveReport(reportId)
	local ok, res = pcall(send, {
		Url = "https://discord-relay.ltseverydayyou.workers.dev/send";
		Method = "POST";
		Headers = {["Content-Type"]="application/json; charset=utf-8"};
		Body = encode(report);
		Timeout = 10;
	})
	if not ok or type(res) ~= "table" then return false, "transport failed" end
	local status = tonumber(res.StatusCode or res.Status or res.status)
	local raw = res.Body or res.body
	if type(raw) ~= "string" or #raw > 16384 then return false, "invalid response" end
	local parsed, data = pcall(decode, raw)
	if not parsed or type(data) ~= "table" then return false, "invalid JSON" end
	if status ~= 200 or data.generatedBy ~= "Cloudflare" or data.accepted ~= true or data.deliveryStatus ~= 204 or data.fieldCount ~= 4 then
		return false, {status=status; error=data.error; deliveryStatus=data.deliveryStatus; category=data.category}
	end
	return true, {status=status; deliveryStatus=data.deliveryStatus; fieldCount=data.fieldCount; generatedBy=data.generatedBy}
end

local function sendDiagnostics(consent)
	if consent ~= true or not alive() then return false, "diagnostic consent required" end
	if state.sent or state.sending then return false, "already submitted" end
	state.sending = true
	local ok, result = limited(20, function()
		local sent, data = liveSend(HttpService:GenerateGUID(false), post, jenc, jdec)
		return {ok=sent; data=data}
	end)
	state.sending = false
	if not ok or type(result) ~= "table" then return false, "diagnostic request failed" end
	state.sent = result.ok
	state.phase = result.ok and "diagnostic_delivered" or "diagnostic_failed"
	state.result = result.data
	return result.ok, result.data
end

state.sendDiagnostics = sendDiagnostics

local function promptDiagnostics()
	local sg = Service("StarterGui")
	if not sg or not alive() then return end
	local cb = Instance.new("BindableFunction")
	local choice
	local cancel = state.cancel
	state.cancel = function()
		cb:Destroy()
		if cancel then cancel() end
	end
	cb.OnInvoke = function(button)
		if choice == nil then choice = button == "Send" end
	end
	local shown = false
	local deadline = os.clock() + 5
	repeat
		if not alive() then break end
		shown = pcall(function()
			sg:SetCore("SendNotification", {
				Title = "NA diagnostics";
				Text = "Send your Roblox username, executor, game and client settings to NA Discord logs?";
				Duration = 15;
				Button1 = "Send";
				Button2 = "Skip";
				Callback = cb;
			})
		end)
		if not shown then task.wait(0.25) end
	until shown or os.clock() >= deadline
	if shown then
		deadline = os.clock() + 16
		while choice == nil and alive() and os.clock() < deadline do task.wait(0.1) end
	end
	cb:Destroy()
	state.cancel = cancel
	if choice == true and alive() then
		local ok, result = sendDiagnostics(true)
		if alive() then
			pcall(function()
				sg:SetCore("SendNotification", {
					Title = "NA diagnostics";
					Text = ok and "Diagnostic report delivered." or "Report not sent: "..tostring(type(result) == "table" and (result.error or result.status) or result);
					Duration = 5;
				})
			end)
		end
	elseif alive() then
		state.phase = "diagnostic_skipped"
	end
end

state.phase = "awaiting_diagnostic_consent"
state.done = true
startJob(promptDiagnostics)
return true
