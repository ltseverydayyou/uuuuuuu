local SERVICE_RESOLVER_URL = "https://ltseverydayyou.gitlab.io/ServiceResolver.luau"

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
		pcall(function()
			registry = getreg()
		end)
	end
	if type(registry) ~= "table" and type(debug) == "table" and type(debug.getregistry) == "function" then
		pcall(function()
			registry = debug.getregistry()
		end)
	end

	local root = type(registry) == "table" and rawget(registry, "__nameless_admin_private") or nil
	local testing = type(root) == "table" and rawget(root, "testing") or nil
	return type(testing) == "table" and testing or nil
end

local function readProtectedGlobal(key)
	local private = getPrivateNA()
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
			ok, value = pcall(function()
				return source[key]
			end)
			if ok and value ~= nil then
				return value
			end
		end
	end
end

local function syncProtectedGlobals()
	local keys = {
		"NAverify",
		"NAKey",
		"__NAKeySource",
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
			pcall(function()
				env[key] = value
			end)
		end
	end
end

syncProtectedGlobals()

local function loadServiceResolver()
	local cached = readProtectedGlobal("__NAServiceResolver")
	if type(cached) == "table" then
		return cached
	end

	local loader = loadstring or load
	if type(loader) ~= "function" then
		return nil
	end

	local okFetch, source = pcall(function()
		return game:HttpGet(SERVICE_RESOLVER_URL)
	end)
	if not okFetch or type(source) ~= "string" or source == "" then
		return nil
	end

	local chunk = loader(source, "@ServiceResolver.luau")
	if type(chunk) ~= "function" then
		return nil
	end

	local okRun, resolver = pcall(chunk)
	if okRun and type(resolver) == "table" then
		pcall(function()
			env.__NAServiceResolver = resolver
		end)
		return resolver
	end
end

local __lt = loadServiceResolver()

local function Service(name)
	if type(__lt) == "table" then
		if type(cloneref) == "function" and type(__lt.cs) == "function" then
			local ok, svc = pcall(__lt.cs, name, cloneref)
			if ok and svc then
				return svc
			end
		end
		if type(__lt.gs) == "function" then
			local ok, svc = pcall(__lt.gs, name)
			if ok and svc then
				return svc
			end
		end
	end

	local svc = game:GetService(name)
	return (type(cloneref) == "function" and cloneref(svc)) or svc
end

local allowedNames = {
	["NA"] = true;
	["Nameless Admin"] = true;
	["NA Testing"] = true;
}

local function isValidName(value)
	return type(value) == "string" and value ~= "" and allowedNames[value] == true
end

local renamedKeys = {}

local function flagInvalid(key)
	local value = readProtectedGlobal(key)
	if value == nil or not isValidName(value) then
		table.insert(renamedKeys, key)
	end
end

flagInvalid("adminName")
flagInvalid("mainName")
flagInvalid("testingName")

if readProtectedGlobal("usingRealNAorsomethingidkARYSSUCKSASS") ~= "arysSUCKMYDICK" then
	table.insert(renamedKeys, "guardFlag")
end

if #renamedKeys > 0 then
	local testing = readProtectedGlobal("NATestingVer") == true
	local loadstr = testing and 'loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/Nameless-Admin/-/raw/main/NA%20testing.lua"))()' or 'loadstring(game:HttpGet("https://gitlab.com/ltseverydayyou/Nameless-Admin/-/raw/main/Source.lua"))()'
	if setclipboard then
		pcall(setclipboard, loadstr)
	end
	local lp = Service("Players").LocalPlayer
	if lp and lp.Kick then
		pcall(function()
			lp:Kick("You're using a renamed/stolen copy of Nameless Admin.\nThe correct loadstring was copied to your clipboard.")
			task.wait(1)
			while true do end
		end)
	end
end
