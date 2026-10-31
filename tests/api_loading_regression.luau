local good = '{"Classes":[{"Name":"Instance","Superclass":"<<<ROOT>>>","Members":[]}],"Enums":[{"Name":"Test","Items":[]}]}'
local bom = "\239\187\191"
local apiPath = "DexPlusPlus/rbx_api.dat"
local verPath = "DexPlusPlus/deps_version.dat"
local count = 0

local function make(cfg)
	local now, calls, writes, alerts, waits = 0, {}, {}, {}, {}
	local root = coroutine.running()
	local function resume(co)
		local ok, span = coroutine.resume(co)
		assert(ok, tostring(span))
		waits[co] = coroutine.status(co) == "suspended" and now + (span or 0) or nil
	end
	local task = {}
	task.spawn = function(fn)
		local co = coroutine.create(fn)
		resume(co)
		return co
	end
	task.cancel = function(co)
		waits[co] = nil
		coroutine.close(co)
	end
	task.wait = function(span)
		if coroutine.running() ~= root then return coroutine.yield(span) end
		local target = now + span
		while true do
			local nextCo, due
			for co, at in waits do
				if at <= target and (not due or at < due) then nextCo, due = co, at end
			end
			if not nextCo then break end
			now = due
			waits[nextCo] = nil
			resume(nextCo)
		end
		now = target
	end
	local files = {[apiPath] = cfg.cache, [verPath] = cfg.meta}
	local ctx = setmetatable({
		Main = {Elevated = cfg.elev ~= false, ClientVersion = "client", RobloxVersion = cfg.noVer and nil or "version-test", DepsVersionData = cfg.fresh and {"client", "version-test"} or nil},
		Lib = {ReadFile = function(path)
			if cfg.readErr and path == apiPath then error("read failed") end
			return files[path]
		end},
		service = {HttpService = {JSONDecode = function(_, body)
			if body == good then
				return {Classes = {{Name = "Instance", Superclass = "<<<ROOT>>>", Members = {}}}, Enums = {{Name = "Test", Items = {}}}}
			elseif body == '{}' then return {}
			elseif body == '{"Classes":[],"Enums":[]}' then return {Classes = {}, Enums = {}} end
			error("Can't parse JSON")
		end}},
		game = {},
		oldgame = {HttpGet = function(_, url)
			calls[#calls + 1] = url
			if url:find("Full%-API%-Dump") then return good end
			if url:find("clientsettings", 1, true) then
				if cfg.verErr then error("version unavailable") end
				return cfg.verBody or '{"clientVersionUpload":"version-test"}'
			end
			if cfg.hang then task.wait(1000) end
			if cfg.reply then return cfg.reply(url, #calls) end
			return good
		end},
		script = {API = {}, FindFirstChild = function() return cfg.embedded end},
		require = function() return cfg.embedded end,
		env = {writefile = function(path, body)
			if cfg.writeErr and path == apiPath then error("write failed") end
			files[path] = body
			writes[#writes + 1] = path
		end},
		task = task,
		os = {clock = function() return now end},
		version = function() return "client" end,
		warn = function(msg) alerts[#alerts + 1] = msg end,
	}, {__index = getfenv()})
	if cfg.noVer then ctx.Main.RobloxVersion = nil end
	local main = factory(ctx)
	return main, {calls = calls, writes = writes, files = files, waits = waits, alerts = alerts, time = function() return now end}
end

local function run(name, cfg, check)
	local main, state = make(cfg)
	local api = main.FetchAPI()
	assert(next(state.waits) == nil, name..": task left running")
	check(main, state, api)
	count += 1
end

local function valid(main, state, api)
	assert(not api.Skipped and api.Classes.Instance and api.Enums.Test)
	assert(main.RawAPI == good)
	assert(#api.GetMember("Instance", "Properties") == 0)
end

run("valid cache", {fresh = true, cache = good}, function(main, state, api)
	valid(main, state, api)
	assert(#state.calls == 1 and state.calls[1]:find("Full%-API%-Dump"))
end)

for _, body in {"", " ", "<html>Forbidden</html>", "<?xml version='1.0'?><Error/>", "{", '{}', '{"Classes":[],"Enums":[]}'} do
	run("invalid cache: "..body, {fresh = true, cache = body}, function(main, state, api)
		valid(main, state, api)
		assert(main.DepsVersionData[1] == "")
		assert(state.calls[1]:find("https://setup.rbxcdn.com/", 1, true) == 1)
		main.SaveDeps()
		assert(state.files[apiPath] == good and state.writes[#state.writes] == verPath)
	end)
end

run("cache read failure", {fresh = true, readErr = true}, valid)
run("BOM cache", {fresh = true, cache = bom..good}, valid)
run("HTTPS fallback", {reply = function(_, i) return i == 1 and "<html>Unavailable</html>" or good end}, function(main, state, api)
	valid(main, state, api)
	assert(state.calls[2]:find("https://setup.roblox.com/", 1, true) == 1)
end)
run("tracker fallback", {reply = function(url) return url:find("raw.githubusercontent.com", 1, true) and good or "{" end}, function(main, state, api)
	valid(main, state, api)
	assert(state.calls[3]:find("API%-Dump.json$"))
end)
run("missing version", {noVer = true}, function(main, state, api)
	valid(main, state, api)
	assert(state.calls[1]:find("raw.githubusercontent.com", 1, true))
	main.SaveDeps()
	assert(state.files[verPath] == "client\n")
end)
run("all malformed", {reply = function() return "{" end}, function(main, state, api)
	assert(api.Skipped and main.RawAPI == nil and #state.calls == 3)
	assert(type(api.HiddenProperties) == "table" and #api.GetMember() == 0)
	main.SaveDeps()
	assert(#state.writes == 0)
end)
run("all HTTP errors", {reply = function() error("HTTP 403") end}, function(main, state, api)
	assert(api.Skipped and main.RawAPI == nil and #state.calls == 3)
end)
run("all timeouts", {hang = true}, function(main, state, api)
	assert(api.Skipped and main.RawAPI == nil and state.time() == 30)
end)
run("failed cache write", {writeErr = true}, function(main, state, api)
	valid(main, state, api)
	main.SaveDeps()
	assert(state.files[verPath] == nil)
end)
run("valid embedded API", {elev = false, embedded = good}, valid)
run("invalid embedded API", {elev = false, embedded = "{"}, function(main, state, api)
	assert(api.Skipped and #state.calls == 0 and main.RawAPI == nil)
end)
run("missing embedded API", {elev = false}, function(main, state, api)
	assert(api.Skipped and #state.calls == 0)
end)

for _, cfg in {{meta = "client\r\nversion-cached\r\n", expected = "version-cached"}, {meta = "client\ninvalid", expected = "version-test"}, {verErr = true}, {verBody = "<html>Bad gateway</html>"}} do
	local main, state = make(cfg)
	main.RobloxVersion = nil
	main.CheckVersion()
	assert(main.RobloxVersion == cfg.expected, "version recovery failed")
	count += 1
end

print("PASS: "..count.." API loading regression cases")
