local cache = type(shared) == "table" and shared or nil
local saved = cache and rawget(cache, "__lt_arceus_fps")
if type(saved) == "table" then return saved end

local api = {}
local caps = {}
local fpsGet, fpsSet = getfpscap, setfpscap
local base, applied, job

function api.read()
	if type(fpsGet) ~= "function" then return nil end
	local ok, fps = pcall(fpsGet)
	if ok and type(fps) == "number" and fps >= 0 and fps < math.huge then return fps end
end

function api.native()
	local cur = api.read()
	return cur == applied and base or cur
end

function api.owner()
	if caps.NA ~= nil then return "NA" end
	if caps.Customizer ~= nil then return "Customizer" end
end

local function apply()
	local cur = api.read()
	if cur == nil or type(fpsSet) ~= "function" then
		return false, "FPS control is unavailable in this executor."
	end
	if cur ~= applied then base = cur end
	local cap = caps.NA or caps.Customizer
	local goal = cap or base
	if goal ~= nil and cur ~= goal then
		local ok, err = pcall(fpsSet, goal)
		if not ok then return false, tostring(err) end
	end
	applied = cap
	return true
end

local function tick()
	apply()
	job = task.delay(0.25, tick)
end

function api.set(owner, cap)
	local prev = caps[owner]
	if cap == nil and prev == nil then return true end
	caps[owner] = cap
	local ok, err = apply()
	if not ok and cap ~= nil then caps[owner] = prev end
	if next(caps) then
		if not job then job = task.delay(0.25, tick) end
	else
		if job then task.cancel(job); job = nil end
		base, applied = nil, nil
	end
	return ok, err
end

if cache then cache.__lt_arceus_fps = api end
return api
