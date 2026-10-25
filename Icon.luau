local BASE_URL = "https://gitlab.com/ltseverydayyou/uuuuuuu/-/raw/main/Topbar/"
local revision = 4
local host = type(_G) == "table" and _G or {}
local loader = rawget(host, "__TopbarHttpLoader")

local function dispose(state)
	local lib = type(state.moduleCache) == "table" and state.moduleCache["Icon.luau"]
	if type(lib) ~= "table" then
		return
	end
	if type(lib._destroy) == "function" then
		lib._destroy()
		return
	end
	for _, icon in table.clone(lib.iconsDictionary or {}) do
		pcall(icon.destroy, icon)
	end
	for _, gui in lib.container or {} do
		pcall(gui.Destroy, gui)
	end
end

if type(loader) ~= "table" or loader.revision ~= revision or loader.baseUrl ~= BASE_URL then
	if type(loader) == "table" then
		dispose(loader)
	end
	loader = {
		sourceCache = {},
		moduleCache = {},
		nodes = {},
		pending = {},
		baseUrl = BASE_URL,
		revision = revision,
	}
	pcall(rawset, host, "__TopbarHttpLoader", loader)
elseif loader.moduleCache["Icon.luau"] and loader.moduleCache["Icon.luau"]._dead then
	dispose(loader)
	table.clear(loader.sourceCache)
	table.clear(loader.moduleCache)
end

local sourceCache = loader.sourceCache
local moduleCache = loader.moduleCache
local nodes = loader.nodes
local pending = loader.pending
local compile = loadstring or load
assert(type(compile) == "function", "Topbar requires loadstring support")

local function encode(value)
	return (value:gsub("[^%w%-_%.~]", function(char)
		return string.format("%%%02X", string.byte(char))
	end))
end

local function valid(body)
	if type(body) ~= "string" or body:match("^%s*$") then
		return nil
	end
	body = body:gsub("^\239\187\191", "")
	if body:match("^%s*<") then
		return nil
	end
	return body
end

local function download(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	local source = ok and valid(body)
	if source then
		return source
	end
	local req = if type(request) == "function" then request else http_request
	if type(req) == "function" then
		local got, res = pcall(req, { Url = url, Method = "GET" })
		if got and type(res) == "table" then
			local status = tonumber(res.StatusCode) or 0
			if status >= 200 and status < 300 then
				source = valid(res.Body)
				if source then
					return source
				end
			end
		end
	end
	return nil
end

local function fetch(path, project, file)
	local key = project and project .. "/" .. file or path
	local cached = sourceCache[key]
	if cached then
		return cached
	end
	project = project or "uuuuuuu"
	file = file or "Topbar/" .. path
	local urls = {
		"https://gitlab.com/ltseverydayyou/" .. project .. "/-/raw/main/" .. file,
		"https://gitlab.com/api/v4/projects/" .. encode("ltseverydayyou/" .. project)
			.. "/repository/files/" .. encode(file) .. "/raw?ref=main",
	}
	for attempt = 1, 2 do
		for _, url in urls do
			local source = download(url)
			if source then
				sourceCache[key] = source
				return source
			end
		end
		if attempt < 2 then
			task.wait(0.25)
		end
	end
	error("Topbar could not download " .. file .. " from GitLab", 0)
end

local function once(key, run)
	local cached = moduleCache[key]
	if cached ~= nil then
		return cached
	end
	local job = pending[key]
	if job then
		assert(job.thread ~= coroutine.running(), "Circular Topbar import: " .. key)
		while not job.done do
			task.wait()
		end
		if job.err then
			error(job.err, 0)
		end
		return moduleCache[key]
	end
	job = { thread = coroutine.running() }
	pending[key] = job
	local ok, result = pcall(run)
	if ok then
		moduleCache[key] = if result == nil then true else result
	else
		job.err = tostring(result)
	end
	job.done = true
	pending[key] = nil
	if not ok then
		error(result, 0)
	end
	return moduleCache[key]
end

local function helper(name)
	return once("@" .. name, function()
		local src = fetch(nil, "ltseverydayyou.gitlab.io", name .. ".luau")
		sourceCache["ltseverydayyou.gitlab.io/" .. name .. ".luau"] = nil
		local fn, err = compile(src, "@" .. name .. ".luau")
		if not fn then
			sourceCache["ltseverydayyou.gitlab.io/" .. name .. ".luau"] = nil
			error("Topbar could not compile " .. name .. ": " .. tostring(err), 0)
		end
		local result = fn()
		assert(type(result) == "table", name .. " must return a table")
		return result
	end)
end

local svc = helper("ServiceResolver")
local ready = svc.cs("Players", cloneref)
assert(ready, "Topbar could not resolve Players")
while not ready.LocalPlayer do
	ready:GetPropertyChangedSignal("LocalPlayer"):Wait()
end
local world = svc.cs("Workspace", cloneref)
assert(world, "Topbar could not resolve Workspace")
while not world.CurrentCamera do
	world:GetPropertyChangedSignal("CurrentCamera"):Wait()
end
local ui
local ok, result = pcall(helper, "UIprotector")
if ok then
	ui = result
end

local Node = {}
Node.__index = function(self, key)
	local kids = rawget(self, "Children")
	return (kids and kids[key]) or Node[key]
end

function Node.new(name, path, parent)
	local self = setmetatable({
		Name = name,
		Parent = parent,
		Children = {},
		__path = path,
	}, Node)
	if parent then
		parent.Children[name] = self
	end
	if path then
		nodes[path] = self
	end
	return self
end

function Node:FindFirstChild(name)
	return self.Children[name]
end

function Node:GetChildren()
	local list = {}
	for _, child in self.Children do
		table.insert(list, child)
	end
	return list
end

function Node:IsA(kind)
	return (kind == "ModuleScript" and rawget(self, "__path") ~= nil)
		or (kind == "Folder" and rawget(self, "__path") == nil)
end

if not nodes["Icon.luau"] then
	local root = Node.new("IconRoot")
	local icon = Node.new("Icon", "Icon.luau", root)
	local elements = Node.new("Elements", nil, icon)
	for _, name in { "Caption", "Container", "Indicator", "Menu", "Notice", "Selection", "Widget", "Dropdown" } do
		Node.new(name, "Elements/" .. name .. ".luau", elements)
	end
	local features = Node.new("Features", nil, icon)
	Node.new("Gamepad", "Features/Gamepad.luau", features)
	Node.new("Overflow", "Features/Overflow.luau", features)
	local themes = Node.new("Themes", "Features/Themes.luau", features)
	Node.new("Classic", "Features/Themes/Classic.luau", themes)
	Node.new("Default", "Features/Themes/Default.luau", themes)
	local packages = Node.new("Packages", nil, icon)
	Node.new("GoodSignal", "Packages/GoodSignal.luau", packages)
	Node.new("Janitor", "Packages/Janitor.luau", packages)
	for _, name in { "Types", "Reference", "Utility" } do
		Node.new(name, name .. ".luau", icon)
	end
end

local function import(target)
	if typeof(target) == "Instance" then
		return require(target)
	end
	local path
	if type(target) == "table" then
		path = rawget(target, "__path")
	elseif type(target) == "string" then
		path = target
	end
	assert(type(path) == "string" and nodes[path], "Invalid Topbar import target")
	return once(path, function()
		local src = fetch(path)
		local fn, err = compile(
			"return function(Import, script, __lt, __ui, gethui)\n" .. src .. "\nend",
			"=" .. path
		)
		sourceCache[path] = nil
		if not fn then
			error("Topbar could not compile " .. path .. ": " .. tostring(err), 0)
		end
		local run = fn()
		return run(import, nodes[path], svc, ui, gethui)
	end)
end

function loader.clear()
	assert(next(pending) == nil, "Topbar is still loading")
	dispose(loader)
	table.clear(sourceCache)
	table.clear(moduleCache)
end

loader.Node = Node
loader.import = import
local Icon = import(nodes["Icon.luau"])
Icon._mount()
return Icon
