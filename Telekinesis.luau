local ENV = (getgenv and getgenv()) or _G

if type(ENV.__Telekinesis) == "table" and type(ENV.__Telekinesis.Unload) == "function" then
	pcall(ENV.__Telekinesis.Unload)
end

local loader = loadstring or load
assert(type(loader) == "function", "Telekinesis: loadstring/load unavailable")

local SR = assert(loader(game:HttpGet("https://ltseverydayyou.github.io/ServiceResolver.luau"), "@ServiceResolver.luau"))()
local UIP = assert(loader(game:HttpGet("https://ltseverydayyou.github.io/UIprotector.luau"), "@UIprotector.luau"))()
assert(type(SR) == "table" and type(SR.cs) == "function", "Telekinesis: ServiceResolver failed")
assert(type(UIP) == "table" and type(UIP.protectUI) == "function", "Telekinesis: UIprotector failed")

local ref = type(cloneref) == "function" and cloneref or function(value)
	return value
end

local S = {
	connections = {},
	toolConns = {},
	uiOnly = (...) == "ui",
	enabled = false,
	frozen = {},
	hold = nil,
	holds = {},
	multi = false,
	pickViewArmed = false,
	mouseHeld = false,
	noclip = false,
	groupDistance = 15,
	groupLift = 0,
	tool = nil,
	character = nil,
	equipped = false,
	mobile = false,
	mobileKeyboardDetected = false,
	floatingButtons = {},
	unloaded = false,
	simClock = 0,
	lastTouch = nil,
	distanceInput = {pull = false, push = false},
	physicsOwners = {service = nil, original = nil, changed = false},
	keybinds = {},
	keyLabels = {},
	keyActions = {},
	bindingCapture = nil,
	ui = {},
}

local Services = {}
for _, name in ipairs({"Players", "RunService", "UserInputService", "Workspace", "TweenService", "GuiService", "CoreGui", "HttpService"}) do
	Services[name] = SR.cs(name, ref) or SR.gs(name)
	assert(Services[name], "Telekinesis: missing service " .. name)
end

local Players = Services.Players
local RunService = Services.RunService
local UIS = Services.UserInputService
local Workspace = Services.Workspace
local TweenService = Services.TweenService
local GuiService = Services.GuiService
local CoreGui = Services.CoreGui
local HttpService = Services.HttpService
local LocalPlayer = Players.LocalPlayer
local hiddenProperty = type(sethiddenproperty) == "function" and sethiddenproperty or nil

S.mobile = UIS.TouchEnabled and (not UIS.KeyboardEnabled or not UIS.MouseEnabled)
S.character = LocalPlayer.Character

local COLORS = {
	bg = Color3.fromRGB(10, 6, 18),
	bg2 = Color3.fromRGB(16, 9, 29),
	panel = Color3.fromRGB(22, 13, 38),
	panel2 = Color3.fromRGB(31, 18, 52),
	panelHover = Color3.fromRGB(45, 27, 73),
	line = Color3.fromRGB(78, 48, 116),
	lineSoft = Color3.fromRGB(53, 31, 82),
	text = Color3.fromRGB(247, 242, 255),
	muted = Color3.fromRGB(167, 145, 193),
	accent = Color3.fromRGB(161, 91, 255),
	accent2 = Color3.fromRGB(208, 151, 255),
	accentDark = Color3.fromRGB(91, 43, 153),
	good = Color3.fromRGB(116, 231, 174),
	warn = Color3.fromRGB(255, 198, 110),
	bad = Color3.fromRGB(255, 105, 137),
}

local ACTION_META = {
	{action = "multi", name = "Multi", description = "Toggle multi-part selection", default = "M"},
	{action = "pickview", name = "Pick View", description = "Click to grab / click again to drop", default = "P"},
	{action = "noclip", name = "Noclip", description = "Toggle held-part collision", default = "N"},
	{action = "freeze", name = "Freeze", description = "Lock / unlock", default = "F"},
	{action = "pull", name = "Pull", description = "Bring closer", default = "Q"},
	{action = "push", name = "Push", description = "Move farther", default = "E"},
	{action = "near", name = "Near", description = "Reset distance", default = "X"},
	{action = "throw", name = "Throw", description = "Maximum force", default = "Y"},
	{action = "fling", name = "Fling", description = "Toggle active fling", default = "J"},
	{action = "spin", name = "Spin", description = "Toggle rotation", default = "U"},
	{action = "lock", name = "Lock Rot.", description = "Hold orientation", default = "L"},
	{action = "lower", name = "Lower", description = "-10 studs", default = "LeftBracket"},
	{action = "lift", name = "Lift", description = "+10 studs", default = "RightBracket"},
	{action = "owners", name = "Phys Owners", description = "Ownership view", default = "K"},
	{action = "toggle", name = "Toggle Control", description = "Enable or disable UI-only telekinesis", default = "G", settingsOnly = true},
	{action = "ui", name = "Show / Hide UI", description = "Toggle interface", default = "H", settingsOnly = true},
}

local DEFAULT_KEYBINDS = {}
local ACTION_BY_NAME = {}
for _, meta in ipairs(ACTION_META) do
	DEFAULT_KEYBINDS[meta.action] = meta.default
	ACTION_BY_NAME[meta.action] = meta
end

local CONFIG_DIR = "Telekinesis"
local CONFIG_FILE = CONFIG_DIR .. "/settings.json"

local KEY_DISPLAY = {
	LeftBracket = "[",
	RightBracket = "]",
	Semicolon = ";",
	Quote = "'",
	BackSlash = "\\",
	Backquote = "`",
	LeftControl = "LCtrl",
	RightControl = "RCtrl",
	LeftShift = "LShift",
	RightShift = "RShift",
	LeftAlt = "LAlt",
	RightAlt = "RAlt",
	CapsLock = "Caps",
	PageUp = "PgUp",
	PageDown = "PgDn",
	Insert = "Ins",
	Delete = "Del",
	Return = "Enter",
}

local function keyDisplay(keyName)
	if KEY_DISPLAY[keyName] then return KEY_DISPLAY[keyName] end
	return tostring(keyName or "?"):gsub("Keypad", "Num")
end

local function rebuildKeyActions()
	table.clear(S.keyActions)
	for action, keyName in pairs(S.keybinds) do
		if action ~= "ui" and action ~= "toggle" then
			local keyCode = Enum.KeyCode[keyName]
			if keyCode then
				S.keyActions[keyCode] = action
			end
		end
	end
end

local function loadSettings()
	for action, keyName in pairs(DEFAULT_KEYBINDS) do
		S.keybinds[action] = keyName
	end
	if type(isfile) == "function" and type(readfile) == "function" then
		local okExists, exists = pcall(isfile, CONFIG_FILE)
		if okExists and exists then
			local okRead, raw = pcall(readfile, CONFIG_FILE)
			if okRead and type(raw) == "string" then
				local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
				if okDecode and type(data) == "table" and type(data.keybinds) == "table" then
					for action, keyName in pairs(data.keybinds) do
						if DEFAULT_KEYBINDS[action] and type(keyName) == "string" and Enum.KeyCode[keyName] then
							S.keybinds[action] = keyName
						end
					end
				end
			end
		end
	end
	rebuildKeyActions()
end

local function saveSettings()
	if type(writefile) ~= "function" then
		return false
	end
	if type(makefolder) == "function" then
		pcall(makefolder, CONFIG_DIR)
	end
	local okEncode, raw = pcall(function()
		return HttpService:JSONEncode({version = 1, keybinds = S.keybinds})
	end)
	if not okEncode then
		return false
	end
	return pcall(writefile, CONFIG_FILE, raw)
end

local function refreshKeyLabels(action)
	local labels = S.keyLabels[action]
	if not labels then return end
	local textValue = keyDisplay(S.keybinds[action])
	for _, label in ipairs(labels) do
		if label and label.Parent then
			label.Text = textValue
		end
	end
end

local function registerKeyLabel(action, label)
	S.keyLabels[action] = S.keyLabels[action] or {}
	table.insert(S.keyLabels[action], label)
	label.Text = keyDisplay(S.keybinds[action])
end

loadSettings()

local function bind(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(S.connections, connection)
	return connection
end

local function destroy(object)
	if object then
		pcall(function()
			object:Destroy()
		end)
	end
end

local function rounded(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = object
	return corner
end

local function stroke(object, color, thickness, transparency)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = color or COLORS.line
	uiStroke.Thickness = thickness or 1
	uiStroke.Transparency = transparency or 0
	uiStroke.Parent = object
	return uiStroke
end

local function tween(object, properties, duration)
	pcall(function()
		TweenService:Create(object, TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties):Play()
	end)
end

local function safeName(instance)
	if not instance then
		return "nothing"
	end
	local ok, value = pcall(function()
		return instance.Name
	end)
	return ok and tostring(value) or "object"
end

local function heldCount()
	local count = 0
	for i = #S.holds, 1, -1 do
		local data = S.holds[i]
		if data and data.part and data.part.Parent then
			count += 1
		else
			table.remove(S.holds, i)
		end
	end
	S.hold = S.holds[1]
	return count
end

local function heldDataForPart(part)
	for index, data in ipairs(S.holds) do
		if data.part == part then
			return data, index
		end
	end
	return nil, nil
end

local function heldSummary()
	local count = heldCount()
	if count == 0 then
		return nil, 0
	elseif count == 1 then
		return safeName(S.hold.part), 1
	end
	return tostring(count) .. " parts", count
end

local function countFrozen()
	local count = 0
	for part, data in pairs(S.frozen) do
		if part and part.Parent and data then
			count += 1
		else
			S.frozen[part] = nil
		end
	end
	return count
end

local function setStatus(text, tone)
	local label = S.ui.statusText
	local dot = S.ui.statusDot
	if label then
		label.Text = text
	end
	if dot then
		local color = COLORS.muted
		if tone == "good" then
			color = COLORS.good
		elseif tone == "warn" then
			color = COLORS.warn
		elseif tone == "bad" then
			color = COLORS.bad
		elseif tone == "accent" then
			color = COLORS.accent
		end
		tween(dot, {BackgroundColor3 = color}, 0.12)
	end
end

local function controlActive()
	return S.character ~= nil and (S.equipped or (S.uiOnly and S.enabled))
end

local function updateGrabButton()
	local button = S.ui.grabButton
	local sub = S.ui.grabSub
	if not button or not sub then
		return
	end
	local summary, count = heldSummary()
	if count > 0 then
		button.Text = "RELEASE"
		sub.Text = summary .. "  •  " .. tostring(math.floor(S.groupDistance + 0.5)) .. " studs" .. (S.multi and "  •  MULTI" or "") .. (S.pickViewArmed and "  •  PICK VIEW" or "") .. (S.noclip and "  •  NOCLIP" or "")
		tween(button, {BackgroundColor3 = COLORS.accent}, 0.12)
	elseif controlActive() then
		button.Text = "GRAB"
		if S.pickViewArmed then
			sub.Text = S.hold and (S.mobile and "Tap the world again to drop the group" or "Click the world again to drop the group") or (S.mobile and "Tap the world to grab all viewport parts" or "Click the world to grab all viewport parts")
		elseif S.multi then
			sub.Text = S.mobile and "Tap parts to add / remove them" or "Click parts to add / remove them"
		else
			sub.Text = S.mobile and "Tap a world part to grab it" or "Hold left click on an unanchored part"
		end
		tween(button, {BackgroundColor3 = COLORS.panel2}, 0.12)
	else
		button.Text = S.uiOnly and "ENABLE CONTROL" or "EQUIP TOOL"
		sub.Text = S.uiOnly and "Enable Telekinesis to grab parts" or "Equip Telekinesis to begin"
		tween(button, {BackgroundColor3 = COLORS.panel2}, 0.12)
	end
end

local function updateStatus()
	updateGrabButton()
	if S.ui.toggle then
		S.ui.toggle.Visible = S.uiOnly
		S.ui.toggle.Text = S.enabled and "ON" or "OFF"
	end
	local summary, count = heldSummary()
	if count > 0 then
		setStatus("Holding " .. summary .. (S.multi and "  •  MULTI" or "") .. (S.pickViewArmed and "  •  PICK VIEW" or "") .. (S.noclip and "  •  NOCLIP" or ""), "accent")
	elseif not controlActive() then
		setStatus(S.uiOnly and "Controls off" or "Equip Telekinesis to begin", "warn")
	else
		local frozen = countFrozen()
		local prefix = "Ready" .. (S.multi and "  •  MULTI" or "") .. (S.pickViewArmed and "  •  PICK VIEW" or "") .. (S.noclip and "  •  NOCLIP" or "")
		if frozen > 0 then
			setStatus(prefix .. "  •  " .. frozen .. " frozen", "good")
		else
			setStatus(prefix, "good")
		end
	end
end

local function cancelBindingCapture(message)
	local capture = S.bindingCapture
	S.bindingCapture = nil
	if capture then
		refreshKeyLabels(capture.action)
	end
	if message then
		setStatus(message, "good")
	end
end

local function beginBindingCapture(action)
	if not DEFAULT_KEYBINDS[action] then return end
	if S.bindingCapture then
		refreshKeyLabels(S.bindingCapture.action)
	end
	S.bindingCapture = {action = action}
	local labels = S.keyLabels[action] or {}
	for _, label in ipairs(labels) do
		if label and label.Parent then label.Text = "..." end
	end
	local meta = ACTION_BY_NAME[action]
	setStatus("Press a key for " .. (meta and meta.name or action) .. "  •  Esc to cancel", "accent")
end

local function assignKeybind(action, keyCode)
	if not keyCode or keyCode == Enum.KeyCode.Unknown then return false end
	local keyName = keyCode.Name
	for otherAction, otherKey in pairs(S.keybinds) do
		if otherAction ~= action and otherKey == keyName then
			local otherMeta = ACTION_BY_NAME[otherAction]
			setStatus(keyDisplay(keyName) .. " is already bound to " .. (otherMeta and otherMeta.name or otherAction), "warn")
			return false
		end
	end
	S.keybinds[action] = keyName
	rebuildKeyActions()
	refreshKeyLabels(action)
	S.bindingCapture = nil
	local saved = saveSettings()
	local meta = ACTION_BY_NAME[action]
	setStatus((meta and meta.name or action) .. " → " .. keyDisplay(keyName) .. (saved and "  •  saved" or ""), "good")
	return true
end

local function resetKeybinds()
	for action, keyName in pairs(DEFAULT_KEYBINDS) do
		S.keybinds[action] = keyName
	end
	rebuildKeyActions()
	for action in pairs(S.keyLabels) do refreshKeyLabels(action) end
	S.bindingCapture = nil
	saveSettings()
	setStatus("Keybinds reset to defaults", "good")
end

local function currentCamera()	return Workspace.CurrentCamera
end

local function centerPoint()
	local camera = currentCamera()
	if not camera then
		return Vector2.zero
	end
	local size = camera.ViewportSize
	return Vector2.new(size.X * 0.5, size.Y * 0.5)
end

local Mouse = LocalPlayer:GetMouse()

local function aimPoint()
	if S.mobile then
		return centerPoint()
	end
	return Vector2.new(Mouse.X, Mouse.Y)
end

local function rayFromPoint(point)
	local camera = currentCamera()
	if not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(point.X, point.Y)
	return ray
end

local function targetFromPoint(point)
	local ray = rayFromPoint(point)
	if not ray then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excludes = {}
	if S.character then
		table.insert(excludes, S.character)
	end
	if S.tool then
		table.insert(excludes, S.tool)
	end
	params.FilterDescendantsInstances = excludes
	params.IgnoreWater = true
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 1500, params)
	if result and result.Instance and result.Instance:IsA("BasePart") then
		return result.Instance, result.Position, ray
	end
	return nil, nil, ray
end

local function clearBeam(data)
	if not data then
		return
	end
	destroy(data.beam)
	destroy(data.beamA0)
	destroy(data.beamA1)
	data.beam = nil
	data.beamA0 = nil
	data.beamA1 = nil
end

local function restoreOriginalCollision(data)
	if data and data.part and data.part.Parent and data.originalCanCollide ~= nil then
		pcall(function()
			data.part.CanCollide = data.originalCanCollide
		end)
	end
end

local function applyHeldCollision(data)
	if not data or not data.part or not data.part.Parent then return end
	pcall(function()
		if S.noclip then
			data.part.CanCollide = false
		elseif data.fling then
			data.part.CanCollide = true
		elseif data.originalCanCollide ~= nil then
			data.part.CanCollide = data.originalCanCollide
		end
	end)
end

local function clearMotionExtras(data)
	if not data then
		return
	end
	destroy(data.spinner)
	destroy(data.rotationLock)
	destroy(data.flingMover)
	restoreOriginalCollision(data)
	if data.bodyPosition and data.bodyPosition.Parent then
		pcall(function()
			data.bodyPosition.P = data.flingOriginalP or 26000
			data.bodyPosition.D = data.flingOriginalD or 1150
		end)
	end
	data.spinner = nil
	data.rotationLock = nil
	data.flingMover = nil
end

local function createHeldSelection(part)
	local box = Instance.new("SelectionBox")
	box.Name = "TelekinesisHeld"
	box.LineThickness = 0.035
	box.Color3 = COLORS.accent2
	box.SurfaceTransparency = 1
	box.Adornee = part
	box.Parent = part
	return box
end

local function releaseData(data, keepBodyPosition)
	if not data then return end
	clearBeam(data)
	clearMotionExtras(data)
	destroy(data.selection)
	data.selection = nil
	if not keepBodyPosition then
		destroy(data.bodyPosition)
	end
end

local function releaseHeld(keepBodyPosition)
	if #S.holds == 0 then
		S.hold = nil
		return
	end
	for i = #S.holds, 1, -1 do
		releaseData(S.holds[i], keepBodyPosition)
		table.remove(S.holds, i)
	end
	S.hold = nil
	if S.ui.selection then
		S.ui.selection.Adornee = nil
	end
	updateStatus()
end

local function removeHeldPart(part, keepBodyPosition)
	local data, index = heldDataForPart(part)
	if not data then return false end
	releaseData(data, keepBodyPosition)
	table.remove(S.holds, index)
	S.hold = S.holds[1]
	if S.ui.selection then
		S.ui.selection.Adornee = S.hold and S.hold.part or nil
	end
	updateStatus()
	return true
end

local function unfreeze(part)
	local data = S.frozen[part]
	if not data then
		return false
	end
	destroy(data.bodyPosition)
	destroy(data.box)
	S.frozen[part] = nil
	updateStatus()
	return true
end

local function clearFrozen()
	for part, data in pairs(S.frozen) do
		destroy(data.bodyPosition)
		destroy(data.box)
		S.frozen[part] = nil
	end
	updateStatus()
end

local function attachBeam(part)
	local originPart
	if S.equipped and S.tool then
		originPart = S.tool:FindFirstChild("Handle")
	elseif S.character then
		originPart = S.character:FindFirstChild("RightHand") or S.character:FindFirstChild("Right Arm")
			or S.character:FindFirstChild("HumanoidRootPart")
	end
	if not originPart or not originPart:IsA("BasePart") then
		return nil, nil, nil
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "TKBeamOrigin"
	a0.Parent = originPart
	local a1 = Instance.new("Attachment")
	a1.Name = "TKBeamTarget"
	a1.Parent = part
	local beam = Instance.new("Beam")
	beam.Name = "TKBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Width0 = 0.055
	beam.Width1 = 0.035
	beam.LightEmission = 0.8
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(1, 0.38),
	})
	beam.Color = ColorSequence.new(COLORS.accent2)
	beam.Parent = originPart
	return beam, a0, a1
end

local function grab(part, additive, point)
	if not controlActive() or not part or not part.Parent or not part:IsA("BasePart") or part.Anchored then
		return false
	end
	local existing = heldDataForPart(part)
	if existing then
		if additive then
			removeHeldPart(part, false)
			setStatus("Removed " .. safeName(part) .. " from multi hold", "good")
			return true
		end
		return true
	end
	if S.frozen[part] then
		unfreeze(part)
	end
	if not additive then
		releaseHeld(false)
	end
	local camera = currentCamera()
	local ray = rayFromPoint(point or aimPoint())
	if not camera or not ray then
		return false
	end
	local bodyPosition = Instance.new("BodyPosition")
	bodyPosition.Name = "TelekinesisPosition"
	bodyPosition.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bodyPosition.P = 26000
	bodyPosition.D = 1150
	bodyPosition.Position = part.Position
	bodyPosition.Parent = part
	if #S.holds == 0 then
		S.groupDistance = math.clamp((part.Position - camera.CFrame.Position).Magnitude, 5, 500)
		S.groupLift = 0
	end
	local groupTarget = ray.Origin + ray.Direction.Unit * S.groupDistance + Vector3.new(0, S.groupLift, 0)
	local beam, a0, a1 = attachBeam(part)
	local data = {
		part = part,
		bodyPosition = bodyPosition,
		offset = part.Position - groupTarget,
		beam = beam,
		beamA0 = a0,
		beamA1 = a1,
		selection = createHeldSelection(part),
		spinner = nil,
		rotationLock = nil,
		fling = false,
		flingMover = nil,
		originalCanCollide = part.CanCollide,
		flingOriginalCanCollide = part.CanCollide,
		flingOriginalP = bodyPosition.P,
		flingOriginalD = bodyPosition.D,
	}
	table.insert(S.holds, data)
	applyHeldCollision(data)
	S.hold = S.holds[1]
	if S.ui.selection then
		S.ui.selection.Adornee = S.hold and S.hold.part or nil
	end
	updateStatus()
	return true
end

local function grabAt(point, additive)
	if not controlActive() then
		updateStatus()
		return false
	end
	local part = targetFromPoint(point or aimPoint())
	if not part then
		setStatus("No unanchored part under aim", "bad")
		return false
	end
	if part.Anchored then
		setStatus("That part is anchored", "bad")
		return false
	end
	return grab(part, additive == true, point)
end

local function freezeAction()
	if heldCount() > 0 then
		local frozenCount = 0
		for i = #S.holds, 1, -1 do
			local data = S.holds[i]
			local part = data.part
			if part and part.Parent then
				clearBeam(data)
				clearMotionExtras(data)
				destroy(data.selection)
				local box = Instance.new("SelectionBox")
				box.Name = "TelekinesisFrozen"
				box.LineThickness = 0.035
				box.Color3 = COLORS.good
				box.SurfaceTransparency = 1
				box.Adornee = part
				box.Parent = part
				S.frozen[part] = {bodyPosition = data.bodyPosition, box = box}
				frozenCount += 1
			else
				releaseData(data, false)
			end
			table.remove(S.holds, i)
		end
		S.hold = nil
		if S.ui.selection then S.ui.selection.Adornee = nil end
		updateStatus()
		setStatus("Froze " .. tostring(frozenCount) .. (frozenCount == 1 and " part" or " parts"), "good")
		return frozenCount > 0
	end
	local part = targetFromPoint(aimPoint())
	if part and S.frozen[part] then
		unfreeze(part)
		setStatus("Unfroze " .. safeName(part), "good")
		return true
	end
	setStatus("Grab something first", "warn")
	return false
end

local function changeDistance(delta)
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	S.groupDistance = math.clamp(S.groupDistance + delta, 3, 500)
	updateStatus()
	return true
end

local function setNear()
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	S.groupDistance = 15
	S.groupLift = 0
	updateStatus()
	return true
end

local function adjustLift(delta)
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	S.groupLift = math.clamp(S.groupLift + delta, -100, 100)
	setStatus((delta > 0 and "Lifted " or "Lowered ") .. tostring(heldCount()) .. (heldCount() == 1 and " part" or " parts"), "accent")
	return true
end

local function spinAction()
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	local allSpinning = true
	for _, data in ipairs(S.holds) do
		if not data.spinner or not data.spinner.Parent then allSpinning = false break end
	end
	for _, data in ipairs(S.holds) do
		if allSpinning then
			destroy(data.spinner)
			data.spinner = nil
		else
			destroy(data.rotationLock)
			data.rotationLock = nil
			if not data.spinner or not data.spinner.Parent then
				local spinner = Instance.new("BodyAngularVelocity")
				spinner.Name = "TelekinesisSpin"
				spinner.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
				spinner.P = 1250
				spinner.AngularVelocity = Vector3.new(0, 7.5, 0)
				spinner.Parent = data.part
				data.spinner = spinner
			end
		end
	end
	setStatus(allSpinning and "Spin off" or "Spin on", allSpinning and "good" or "accent")
	return true
end

local function lockRotationAction()
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	local allLocked = true
	for _, data in ipairs(S.holds) do
		if not data.rotationLock or not data.rotationLock.Parent then allLocked = false break end
	end
	for _, data in ipairs(S.holds) do
		if allLocked then
			destroy(data.rotationLock)
			data.rotationLock = nil
		else
			destroy(data.spinner)
			data.spinner = nil
			pcall(function() data.part.AssemblyAngularVelocity = Vector3.zero end)
			if not data.rotationLock or not data.rotationLock.Parent then
				local gyro = Instance.new("BodyGyro")
				gyro.Name = "TelekinesisRotationLock"
				gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
				gyro.P = 18000
				gyro.D = 700
				gyro.CFrame = data.part.CFrame
				gyro.Parent = data.part
				data.rotationLock = gyro
			end
		end
	end
	setStatus(allLocked and "Rotation unlocked" or "Rotation locked", allLocked and "good" or "accent")
	return true
end

local function throwAction(power)
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	local ray = rayFromPoint(aimPoint())
	if not ray then return false end
	local direction = ray.Direction.Unit
	local parts = {}
	for _, data in ipairs(S.holds) do
		if data.part and data.part.Parent then table.insert(parts, data.part) end
	end
	releaseHeld(false)
	for _, part in ipairs(parts) do
		pcall(function() part.AssemblyLinearVelocity = direction * power + Vector3.new(0, power * 0.08, 0) end)
	end
	setStatus("Threw " .. tostring(#parts) .. (#parts == 1 and " part" or " parts"), "accent")
	return #parts > 0
end

local function setFlingActive(data, enabled)
	if not data or not data.part or not data.part.Parent then return false end
	data.fling = enabled == true
	if data.fling then
		if not data.flingMover or not data.flingMover.Parent then
			local mover = Instance.new("BodyAngularVelocity")
			mover.Name = "TelekinesisFling"
			mover.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
			mover.P = 1e9
			mover.AngularVelocity = Vector3.new(0, 5000, 0)
			mover.Parent = data.part
			data.flingMover = mover
		end
		pcall(function()
			data.part.CanCollide = not S.noclip
			if data.bodyPosition and data.bodyPosition.Parent then
				data.bodyPosition.P = 65000
				data.bodyPosition.D = 2600
			end
		end)
	else
		destroy(data.flingMover)
		data.flingMover = nil
		pcall(function()
			data.part.AssemblyAngularVelocity = Vector3.zero
			data.part.RotVelocity = Vector3.zero
		end)
		applyHeldCollision(data)
		if data.bodyPosition and data.bodyPosition.Parent then
			pcall(function()
				data.bodyPosition.P = data.flingOriginalP or 26000
				data.bodyPosition.D = data.flingOriginalD or 1150
			end)
		end
	end
	return true
end

local function flingAction()
	if heldCount() == 0 then
		setStatus("Grab something first", "warn")
		return false
	end
	local allFlinging = true
	for _, data in ipairs(S.holds) do if not data.fling then allFlinging = false break end end
	local enabled = not allFlinging
	for _, data in ipairs(S.holds) do setFlingActive(data, enabled) end
	setStatus((enabled and "Fling on  •  " or "Fling off  •  ") .. tostring(heldCount()) .. (heldCount() == 1 and " part" or " parts"), enabled and "accent" or "good")
	return true
end

local PICK_VIEW_RANGE = 500

local function pickViewAction()
	if not controlActive() then
		setStatus("Equip Telekinesis first", "warn")
		return false
	end

	local camera = currentCamera()
	if not camera then
		setStatus("Camera unavailable", "bad")
		return false
	end

	local origin = camera.CFrame.Position
	local viewport = camera.ViewportSize

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local excludes = {}
	if S.character then
		table.insert(excludes, S.character)
	end
	if S.tool then
		table.insert(excludes, S.tool)
	end
	overlap.FilterDescendantsInstances = excludes

	local candidates = {}
	local seen = {}
	local ok, nearby = pcall(function()
		return Workspace:GetPartBoundsInRadius(origin, PICK_VIEW_RANGE, overlap)
	end)
	if not ok or type(nearby) ~= "table" then
		setStatus("Viewport scan unavailable", "bad")
		return false
	end

	for _, part in ipairs(nearby) do
		if part
			and part:IsA("BasePart")
			and part.Parent
			and not part.Anchored
			and not seen[part]
			and (not S.character or not part:IsDescendantOf(S.character))
			and (not S.tool or not part:IsDescendantOf(S.tool))
		then
			local screenPoint, onScreen = camera:WorldToViewportPoint(part.Position)
			if onScreen
				and screenPoint.Z > 0
				and screenPoint.X >= 0
				and screenPoint.Y >= 0
				and screenPoint.X <= viewport.X
				and screenPoint.Y <= viewport.Y
			then
				local delta = part.Position - origin
				if delta.Magnitude <= PICK_VIEW_RANGE and delta.Magnitude > 0.01 then
					seen[part] = true
					table.insert(candidates, {
						part = part,
						distance = delta.Magnitude,
					})
				end
			end
		end
	end

	if #candidates == 0 then
		setStatus("No visible unanchored parts in viewport", "warn")
		return false
	end

	table.sort(candidates, function(a, b)
		return a.distance < b.distance
	end)

	releaseHeld(false)

	local commonPoint = aimPoint()
	local grabbed = 0
	for _, candidate in ipairs(candidates) do
		if grab(candidate.part, true, commonPoint) then
			grabbed += 1
		end
	end

	if grabbed > 0 then
		setStatus("Picked " .. tostring(grabbed) .. (grabbed == 1 and " visible part" or " visible parts"), "accent")
		return true
	end

	setStatus("Could not grab visible parts", "bad")
	return false
end

local function pickViewToggle(forceState)
	if not controlActive() then
		setStatus("Equip Telekinesis first", "warn")
		return false
	end
	if forceState == nil then
		S.pickViewArmed = not S.pickViewArmed
	else
		S.pickViewArmed = forceState == true
	end
	updateStatus()
	if S.pickViewArmed then
		setStatus(S.mobile and "Pick View enabled  •  tap to grab, tap again to drop" or "Pick View enabled  •  click to grab, click again to drop", "accent")
	else
		setStatus("Pick View disabled", "good")
	end
	return S.pickViewArmed
end

local function multiAction()
	S.multi = not S.multi
	updateStatus()
	setStatus("Multi-part " .. (S.multi and "enabled" or "disabled"), S.multi and "accent" or "good")
	return true
end

local function noclipAction(forceState)
	if forceState == nil then
		S.noclip = not S.noclip
	else
		S.noclip = forceState == true
	end
	for _, data in ipairs(S.holds) do
		applyHeldCollision(data)
	end
	updateStatus()
	setStatus("Held-part noclip " .. (S.noclip and "enabled" or "disabled") .. "  •  collision restores on release", S.noclip and "accent" or "good")
	return S.noclip
end

local function togglePhysicsOwners()
	local state = S.physicsOwners
	if not state.service then
		local ok, service = pcall(function()
			return settings():GetService("PhysicsSettings")
		end)
		if not ok or not service then
			setStatus("PhysicsSettings unavailable", "bad")
			return false
		end
		state.service = service
		local readOk, original = pcall(function()
			return service.AreOwnersShown
		end)
		if readOk then
			state.original = original
		end
	end
	local currentOk, current = pcall(function()
		return state.service.AreOwnersShown
	end)
	if not currentOk then
		setStatus("Could not read physics owners", "bad")
		return false
	end
	local nextValue = not current
	local setOk = pcall(function()
		state.service.AreOwnersShown = nextValue
	end)
	if not setOk then
		setStatus("Could not change physics owners", "bad")
		return false
	end
	state.changed = true
	setStatus("Physics owners " .. (nextValue and "shown" or "hidden"), nextValue and "accent" or "good")
	return true
end

local function stopControl()
	S.mouseHeld = false
	S.distanceInput.pull, S.distanceInput.push = false, false
	releaseHeld(false)
end

local function setControl(enabled)
	if not S.uiOnly then return false end
	S.enabled = enabled == true
	if not S.enabled then stopControl() end
	updateStatus()
	return S.enabled
end

local perform
perform = function(action)
	if action == "toggle" then
		return setControl(not S.enabled)
	elseif action == "multi" then
		return multiAction()
	elseif action == "pickview" then
		return pickViewToggle()
	elseif action == "noclip" then
		return noclipAction()
	elseif action == "freeze" then
		return freezeAction()
	elseif action == "pull" then
		return changeDistance(-5)
	elseif action == "push" then
		return changeDistance(5)
	elseif action == "near" then
		return setNear()
	elseif action == "throw" then
		return throwAction(425)
	elseif action == "fling" then
		return flingAction()
	elseif action == "owners" then
		return togglePhysicsOwners()
	elseif action == "spin" then
		return spinAction()
	elseif action == "lock" then
		return lockRotationAction()
	elseif action == "lift" then
		return adjustLift(10)
	elseif action == "lower" then
		return adjustLift(-10)
	elseif action == "release" then
		releaseHeld(false)
		return true
	elseif action == "grab" then
		if S.hold then
			releaseHeld(false)
			return true
		end
		if not controlActive() then
			if S.uiOnly then return setControl(true) end
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and S.tool and S.tool.Parent then
				humanoid:EquipTool(S.tool)
				setStatus("Telekinesis equipped", "good")
				return true
			end
			setStatus("Could not equip Telekinesis", "bad")
			return false
		end
		return grabAt(aimPoint())
	end
	return false
end

local function disconnectTool()
	for _, conn in S.toolConns do conn:Disconnect() end
	table.clear(S.toolConns)
end

local function createTool()
	if S.unloaded or S.uiOnly then return end
	local bag = LocalPlayer:FindFirstChildOfClass("Backpack") or LocalPlayer:WaitForChild("Backpack", 3)
	if S.unloaded then return end
	if not bag then
		S.uiOnly = true
		updateStatus()
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Telekinesis"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = S.mobile and "Tap a part to grab it" or "Hold left click to grab"
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.6, 0.6, 0.6)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool
	S.tool = tool
	local function on(sig, fn)
		table.insert(S.toolConns, sig:Connect(fn))
	end
	local function removed()
		if S.unloaded or S.tool ~= tool then return end
		disconnectTool()
		S.tool, S.equipped = nil, false
		S.uiOnly = true
		setControl(false)
	end
	on(tool.Equipped, function()
		S.equipped = true
		S.character = tool.Parent
		updateStatus()
	end)
	on(tool.Unequipped, function()
		S.equipped = false
		stopControl()
		updateStatus()
	end)
	on(tool.AncestryChanged, function()
		if not tool.Parent then removed() end
	end)
	on(tool.Destroying, removed)
	tool.Parent = bag
	updateStatus()
end

local screen = Instance.new("ScreenGui")
screen.Name = "TelekinesisUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 999998
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local reopen = Instance.new("TextButton")
reopen.Name = "Reopen"
reopen.AnchorPoint = Vector2.new(1, 1)
reopen.Position = UDim2.new(1, -16, 1, -16)
reopen.Size = UDim2.fromOffset(44, 44)
reopen.BackgroundColor3 = COLORS.panel2
reopen.BorderSizePixel = 0
reopen.AutoButtonColor = false
reopen.Font = Enum.Font.GothamBold
reopen.Text = "TK"
reopen.TextColor3 = COLORS.accent2
reopen.TextSize = S.mobile and 14 or 12
reopen.Visible = false
reopen.Parent = screen
Instance.new("UICorner", reopen).CornerRadius = UDim.new(0.5, 0)
stroke(reopen, COLORS.accentDark, 1, 0.12)
local reopenScale = Instance.new("UIScale")
reopenScale.Parent = reopen

local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(1, 0.5)
main.Position = UDim2.new(1, -18, 0.5, 0)
main.Size = UDim2.fromOffset(340, 454)
main.BackgroundColor3 = COLORS.bg
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.Parent = screen
rounded(main, 16)
local mainStroke = stroke(main, COLORS.accentDark, 1, 0.12)
local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.94
mainScale.Parent = main

local mainGradient = Instance.new("UIGradient")
mainGradient.Rotation = 35
mainGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, COLORS.bg),
	ColorSequenceKeypoint.new(0.55, COLORS.bg2),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 12, 39)),
})
mainGradient.Parent = main
pcall(function()
	TweenService:Create(mainGradient, TweenInfo.new(6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Offset = Vector2.new(0.08, 0)}):Play()
end)

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = COLORS.panel
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, S.mobile and 48 or 54)
header.Active = true
header.Parent = main
rounded(header, 16)

local headerGradient = Instance.new("UIGradient")
headerGradient.Rotation = 12
headerGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 19, 65)),
	ColorSequenceKeypoint.new(0.6, COLORS.panel),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 13, 43)),
})
headerGradient.Parent = header
pcall(function()
	TweenService:Create(headerGradient, TweenInfo.new(4.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Offset = Vector2.new(-0.12, 0)}):Play()
end)

local headerMask = Instance.new("Frame")
headerMask.BackgroundColor3 = COLORS.panel
headerMask.BackgroundTransparency = 0.15
headerMask.BorderSizePixel = 0
headerMask.Position = UDim2.new(0, 0, 1, -14)
headerMask.Size = UDim2.new(1, 0, 0, 14)
headerMask.Parent = header

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(S.mobile and 12 or 14, S.mobile and 5 or 7)
title.Size = UDim2.new(1, S.mobile and -150 or -82, 0, 21)
title.Font = Enum.Font.GothamBold
title.Text = "TELEKINESIS"
title.TextColor3 = COLORS.text
title.TextSize = S.mobile and 15 or 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.fromOffset(S.mobile and 12 or 14, S.mobile and 26 or 28)
subtitle.Size = UDim2.new(1, S.mobile and -150 or -82, 0, 15)
subtitle.Font = Enum.Font.GothamMedium
subtitle.Text = S.mobile and "TOUCH CONTROL" or "DESKTOP CONTROL"
subtitle.TextColor3 = COLORS.accent2
subtitle.TextSize = S.mobile and 9 or 8
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

local function headerButton(name, textValue, xOffset, width)
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, xOffset, 0.5, 0)
	button.Size = UDim2.fromOffset(width or 28, S.mobile and 36 or 28)
	button.BackgroundColor3 = COLORS.panel2
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBold
	button.Text = textValue
	button.TextColor3 = COLORS.muted
	button.TextSize = S.mobile and 10 or 9
	button.Parent = header
	rounded(button, 9)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	bind(button.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tween(scale, {Scale = 0.9}, 0.08)
		end
	end)
	bind(button.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tween(scale, {Scale = 1}, 0.16)
		end
	end)
	if not S.mobile then
		bind(button.MouseEnter, function() tween(button, {BackgroundColor3 = COLORS.panelHover, TextColor3 = COLORS.text}, 0.12) end)
		bind(button.MouseLeave, function() tween(button, {BackgroundColor3 = COLORS.panel2, TextColor3 = COLORS.muted}, 0.16) end)
	end
	return button
end

local floatingPickerButton
if S.mobile then
	floatingPickerButton = headerButton("FloatingPicker", "+", -100, 38)
	floatingPickerButton.TextSize = 18
end
local minimize = headerButton("Minimize", "—", S.mobile and -55 or -40, S.mobile and 38 or 28)
minimize.TextSize = S.mobile and 16 or 14
local close = headerButton("Unload", "×", S.mobile and -10 or -8, S.mobile and 38 or 28)
close.TextSize = S.mobile and 18 or 16

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Position = UDim2.fromOffset(S.mobile and 10 or 12, S.mobile and 54 or 64)
content.Size = UDim2.new(1, S.mobile and -20 or -24, 1, S.mobile and -64 or -76)
content.Parent = main

local statusFrame = Instance.new("Frame")
statusFrame.Name = "Status"
statusFrame.BackgroundColor3 = COLORS.panel
statusFrame.BorderSizePixel = 0
statusFrame.Size = UDim2.new(1, 0, 0, S.mobile and 36 or 34)
statusFrame.Parent = content
rounded(statusFrame, 10)
stroke(statusFrame, COLORS.lineSoft, 1, 0.2)

local statusDot = Instance.new("Frame")
statusDot.AnchorPoint = Vector2.new(0, 0.5)
statusDot.Position = UDim2.new(0, 11, 0.5, 0)
statusDot.Size = UDim2.fromOffset(8, 8)
statusDot.BackgroundColor3 = COLORS.warn
statusDot.BorderSizePixel = 0
statusDot.Parent = statusFrame
rounded(statusDot, 8)

local statusText = Instance.new("TextLabel")
statusText.BackgroundTransparency = 1
statusText.Position = UDim2.fromOffset(27, 0)
statusText.Size = UDim2.new(1, -38, 1, 0)
statusText.Font = Enum.Font.GothamMedium
statusText.Text = "Loading"
statusText.TextColor3 = COLORS.text
statusText.TextSize = S.mobile and 11 or 10
statusText.TextXAlignment = Enum.TextXAlignment.Left
statusText.TextTruncate = Enum.TextTruncate.AtEnd
statusText.Parent = statusFrame

local toggle = Instance.new("TextButton")
toggle.Name = "ControlToggle"
toggle.AnchorPoint = Vector2.new(1, 0.5)
toggle.Position = UDim2.new(1, -4, 0.5, 0)
toggle.Size = UDim2.fromOffset(42, S.mobile and 32 or 26)
toggle.BackgroundColor3 = COLORS.panel2
toggle.BorderSizePixel = 0
toggle.Font = Enum.Font.GothamBold
toggle.TextColor3 = COLORS.accent2
toggle.TextSize = 12
toggle.Visible = S.uiOnly
toggle.Parent = statusFrame
rounded(toggle, 6)
bind(toggle.Activated, function() perform("toggle") end)
bind(toggle:GetPropertyChangedSignal("Visible"), function()
	statusText.Size = UDim2.new(1, toggle.Visible and -78 or -38, 1, 0)
end)
if S.uiOnly then statusText.Size = UDim2.new(1, -78, 1, 0) end

local grabWrap = Instance.new("Frame")
grabWrap.Name = "GrabWrap"
grabWrap.BackgroundTransparency = 1
grabWrap.Position = UDim2.fromOffset(0, S.mobile and 42 or 42)
grabWrap.Size = UDim2.new(1, 0, 0, S.mobile and 48 or 54)
grabWrap.Parent = content

local grabButton = Instance.new("TextButton")
grabButton.Name = "Grab"
grabButton.BackgroundColor3 = COLORS.panel2
grabButton.BorderSizePixel = 0
grabButton.Size = UDim2.new(1, 0, 0, S.mobile and 34 or 36)
grabButton.AutoButtonColor = false
grabButton.Font = Enum.Font.GothamBold
grabButton.Text = "GRAB"
grabButton.TextColor3 = COLORS.text
grabButton.TextSize = S.mobile and 12 or 11
grabButton.Parent = grabWrap
rounded(grabButton, 10)
stroke(grabButton, COLORS.line, 1, 0.2)
local grabScale = Instance.new("UIScale")
grabScale.Parent = grabButton
bind(grabButton.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		tween(grabScale, {Scale = 0.975}, 0.07)
	end
end)
bind(grabButton.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		tween(grabScale, {Scale = 1}, 0.15)
	end
end)

local grabSub = Instance.new("TextLabel")
grabSub.BackgroundTransparency = 1
grabSub.Position = UDim2.fromOffset(2, S.mobile and 34 or 37)
grabSub.Size = UDim2.new(1, -4, 0, S.mobile and 13 or 15)
grabSub.Font = Enum.Font.Gotham
grabSub.Text = ""
grabSub.TextColor3 = COLORS.muted
grabSub.TextSize = S.mobile and 9 or 8
grabSub.TextXAlignment = Enum.TextXAlignment.Center
grabSub.TextTruncate = Enum.TextTruncate.AtEnd
grabSub.Parent = grabWrap

local tabBar = Instance.new("Frame")
tabBar.Name = "Tabs"
tabBar.BackgroundColor3 = COLORS.panel
tabBar.BorderSizePixel = 0
tabBar.Position = UDim2.fromOffset(0, S.mobile and 96 or 103)
tabBar.Size = UDim2.new(1, 0, 0, S.mobile and 36 or 32)
tabBar.Parent = content
rounded(tabBar, 10)

local controlsTab = Instance.new("TextButton")
controlsTab.Name = "Controls"
controlsTab.Position = UDim2.fromOffset(3, 3)
controlsTab.Size = UDim2.new(0.5, -5, 1, -6)
controlsTab.BackgroundColor3 = COLORS.accentDark
controlsTab.BorderSizePixel = 0
controlsTab.AutoButtonColor = false
controlsTab.Font = Enum.Font.GothamBold
controlsTab.Text = "CONTROLS"
controlsTab.TextColor3 = COLORS.text
controlsTab.TextSize = S.mobile and 9 or 8
controlsTab.Parent = tabBar
rounded(controlsTab, 8)

local keybindsTab = Instance.new("TextButton")
keybindsTab.Name = "Keybinds"
keybindsTab.AnchorPoint = Vector2.new(1, 0)
keybindsTab.Position = UDim2.new(1, -3, 0, 3)
keybindsTab.Size = UDim2.new(0.5, -5, 1, -6)
keybindsTab.BackgroundColor3 = COLORS.panel2
keybindsTab.BorderSizePixel = 0
keybindsTab.AutoButtonColor = false
keybindsTab.Font = Enum.Font.GothamBold
keybindsTab.Text = "KEYBINDS"
keybindsTab.TextColor3 = COLORS.muted
keybindsTab.TextSize = S.mobile and 9 or 8
keybindsTab.Parent = tabBar
rounded(keybindsTab, 8)

local function refreshMobileKeyboardUI()
	if not S.mobile then
		keybindsTab.Visible = true
		controlsTab.Size = UDim2.new(0.5, -5, 1, -6)
		return
	end
	local show = S.mobileKeyboardDetected == true
	keybindsTab.Visible = show
	if show then
		controlsTab.Size = UDim2.new(0.5, -5, 1, -6)
	else
		controlsTab.Size = UDim2.new(1, -6, 1, -6)
	end
end
refreshMobileKeyboardUI()

local grid = Instance.new("ScrollingFrame")
grid.Name = "Actions"
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.Position = UDim2.fromOffset(0, S.mobile and 138 or 143)
grid.Size = UDim2.new(1, 0, 1, S.mobile and -138 or -143)
grid.CanvasSize = UDim2.fromOffset(0, 0)
grid.ScrollBarThickness = S.mobile and 3 or 2
grid.ScrollBarImageColor3 = COLORS.accentDark
grid.ScrollingDirection = Enum.ScrollingDirection.Y
grid.Parent = content
local controlsPageScale = Instance.new("UIScale")
controlsPageScale.Parent = grid

local actionLayout = Instance.new("UIGridLayout")
actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
actionLayout.CellPadding = UDim2.fromOffset(0, 6)
actionLayout.CellSize = UDim2.new(1, -4, 0, 40)
actionLayout.Parent = grid
bind(actionLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
	grid.CanvasSize = UDim2.fromOffset(0, actionLayout.AbsoluteContentSize.Y + 4)
end)

local keybindPage = Instance.new("ScrollingFrame")
keybindPage.Name = "KeybindSettings"
keybindPage.BackgroundTransparency = 1
keybindPage.BorderSizePixel = 0
keybindPage.Position = grid.Position
keybindPage.Size = grid.Size
keybindPage.CanvasSize = UDim2.fromOffset(0, 0)
keybindPage.ScrollBarThickness = S.mobile and 3 or 2
keybindPage.ScrollBarImageColor3 = COLORS.accentDark
keybindPage.Visible = false
keybindPage.Parent = content
local keybindPageScale = Instance.new("UIScale")
keybindPageScale.Parent = keybindPage

local keybindLayout = Instance.new("UIListLayout")
keybindLayout.Padding = UDim.new(0, 6)
keybindLayout.SortOrder = Enum.SortOrder.LayoutOrder
keybindLayout.Parent = keybindPage
bind(keybindLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
	keybindPage.CanvasSize = UDim2.fromOffset(0, keybindLayout.AbsoluteContentSize.Y + 8)
end)

local function pulseControl(button, scale, down)
	if scale then tween(scale, {Scale = down and 0.975 or 1}, down and 0.06 or 0.14) end
	if not down then tween(button, {BackgroundColor3 = COLORS.panel}, 0.15) end
end

local function createActionButton(order, meta)
	local action = meta.action
	local button = Instance.new("TextButton")
	button.Name = meta.name:gsub("%W", "")
	button.LayoutOrder = order
	button.BackgroundColor3 = COLORS.panel
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = ""
	button.Parent = grid
	rounded(button, 11)
	stroke(button, COLORS.lineSoft, 1, 0.18)
	local scale = Instance.new("UIScale")
	scale.Parent = button

	local keyLabel = Instance.new("TextLabel")
	keyLabel.AnchorPoint = S.mobile and Vector2.new(1, 0) or Vector2.new(0, 0.5)
	keyLabel.BackgroundColor3 = COLORS.panel2
	keyLabel.BorderSizePixel = 0
	keyLabel.Position = S.mobile and UDim2.new(1, -8, 0, 6) or UDim2.new(0, 8, 0.5, 0)
	keyLabel.Size = UDim2.fromOffset(S.mobile and 34 or 28, S.mobile and 24 or 22)
	keyLabel.Font = Enum.Font.GothamBold
	keyLabel.TextColor3 = COLORS.accent2
	keyLabel.TextSize = S.mobile and 10 or 9
	keyLabel.TextScaled = true
	keyLabel.TextTruncate = Enum.TextTruncate.AtEnd
	keyLabel.Parent = button
	local keySizeConstraint = Instance.new("UITextSizeConstraint")
	keySizeConstraint.MinTextSize = S.mobile and 7 or 6
	keySizeConstraint.MaxTextSize = S.mobile and 10 or 9
	keySizeConstraint.Parent = keyLabel
	rounded(keyLabel, 6)
	registerKeyLabel(action, keyLabel)

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Position = S.mobile and UDim2.fromOffset(10, 4) or UDim2.fromOffset(44, 0)
	nameLabel.Size = S.mobile and UDim2.new(1, -56, 0, 22) or UDim2.fromOffset(92, 40)
	nameLabel.Font = Enum.Font.GothamSemibold
	nameLabel.Text = meta.name
	nameLabel.TextColor3 = COLORS.text
	nameLabel.TextSize = S.mobile and 11 or 10
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = button

	local desc = Instance.new("TextLabel")
	desc.BackgroundTransparency = 1
	desc.Position = S.mobile and UDim2.fromOffset(10, 25) or UDim2.fromOffset(137, 0)
	desc.Size = S.mobile and UDim2.new(1, -18, 0, 20) or UDim2.new(1, -145, 1, 0)
	desc.Font = Enum.Font.Gotham
	desc.Text = meta.description
	desc.TextColor3 = COLORS.muted
	desc.TextSize = S.mobile and 9 or 8
	desc.TextXAlignment = S.mobile and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	desc.TextTruncate = Enum.TextTruncate.AtEnd
	desc.Parent = button

	local isDistance = action == "pull" or action == "push"
	local distanceHeld = false
	local function beginDistanceHold()
		if not (S.mobile and isDistance) or distanceHeld then return end
		distanceHeld = true
		S.distanceInput[action] = true
		perform(action)
	end
	local function endDistanceHold()
		if not isDistance then return end
		distanceHeld = false
		S.distanceInput[action] = false
	end
	bind(button.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tween(scale, {Scale = 0.97}, 0.06)
			tween(button, {BackgroundColor3 = COLORS.panelHover}, 0.08)
			beginDistanceHold()
		end
	end)
	bind(button.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pulseControl(button, scale, false)
			endDistanceHold()
		end
	end)
	if S.mobile and isDistance then
		bind(button.MouseButton1Down, beginDistanceHold)
		bind(button.MouseButton1Up, endDistanceHold)
	end
	bind(button.Activated, function()
		if not (S.mobile and isDistance) then perform(action) end
	end)
	if not S.mobile then
		bind(button.MouseEnter, function() tween(button, {BackgroundColor3 = COLORS.panelHover}, 0.12); tween(scale, {Scale = 1.012}, 0.12) end)
		bind(button.MouseLeave, function() tween(button, {BackgroundColor3 = COLORS.panel}, 0.16); tween(scale, {Scale = 1}, 0.16) end)
	end
	return button
end

local controlOrder = 0
for _, meta in ipairs(ACTION_META) do
	if not meta.settingsOnly then
		controlOrder += 1
		createActionButton(controlOrder, meta)
	end
end

local function createKeybindRow(order, meta)
	local row = Instance.new("Frame")
	row.Name = meta.action
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -4, 0, S.mobile and 44 or 40)
	row.BackgroundColor3 = COLORS.panel
	row.BorderSizePixel = 0
	row.Parent = keybindPage
	rounded(row, 10)
	stroke(row, COLORS.lineSoft, 1, 0.25)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(11, 0)
	label.Size = UDim2.new(1, -106, 1, 0)
	label.Font = Enum.Font.GothamSemibold
	label.Text = meta.name
	label.TextColor3 = COLORS.text
	label.TextSize = S.mobile and 11 or 9
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local bindButton = Instance.new("TextButton")
	bindButton.AnchorPoint = Vector2.new(1, 0.5)
	bindButton.Position = UDim2.new(1, -8, 0.5, 0)
	bindButton.Size = UDim2.fromOffset(S.mobile and 88 or 78, S.mobile and 34 or 28)
	bindButton.BackgroundColor3 = COLORS.panel2
	bindButton.BorderSizePixel = 0
	bindButton.AutoButtonColor = false
	bindButton.Font = Enum.Font.GothamBold
	bindButton.TextColor3 = COLORS.accent2
	bindButton.TextSize = S.mobile and 10 or 9
	bindButton.TextTruncate = Enum.TextTruncate.AtEnd
	bindButton.Parent = row
	rounded(bindButton, 8)
	registerKeyLabel(meta.action, bindButton)
	bind(bindButton.Activated, function() beginBindingCapture(meta.action) end)
	if not S.mobile then
		bind(bindButton.MouseEnter, function() tween(bindButton, {BackgroundColor3 = COLORS.panelHover}, 0.12) end)
		bind(bindButton.MouseLeave, function() tween(bindButton, {BackgroundColor3 = COLORS.panel2}, 0.15) end)
	end
end

for order, meta in ipairs(ACTION_META) do createKeybindRow(order, meta) end

local resetBinds = Instance.new("TextButton")
resetBinds.Name = "ResetKeybinds"
resetBinds.LayoutOrder = #ACTION_META + 1
resetBinds.Size = UDim2.new(1, -4, 0, S.mobile and 40 or 34)
resetBinds.BackgroundColor3 = Color3.fromRGB(53, 24, 70)
resetBinds.BorderSizePixel = 0
resetBinds.AutoButtonColor = false
resetBinds.Font = Enum.Font.GothamBold
resetBinds.Text = "RESET KEYBINDS"
resetBinds.TextColor3 = COLORS.accent2
resetBinds.TextSize = S.mobile and 10 or 8
resetBinds.Parent = keybindPage
rounded(resetBinds, 10)
bind(resetBinds.Activated, resetKeybinds)

local floatingLayer = Instance.new("Frame")
floatingLayer.Name = "FloatingControls"
floatingLayer.BackgroundTransparency = 1
floatingLayer.BorderSizePixel = 0
floatingLayer.Size = UDim2.fromScale(1, 1)
floatingLayer.Active = false
floatingLayer.Parent = screen

local floatingPicker = Instance.new("Frame")
floatingPicker.Name = "FloatingPicker"
floatingPicker.AnchorPoint = Vector2.new(0.5, 0.5)
floatingPicker.Position = UDim2.fromScale(0.5, 0.5)
floatingPicker.Size = UDim2.fromOffset(300, 300)
floatingPicker.BackgroundColor3 = COLORS.bg2
floatingPicker.BorderSizePixel = 0
floatingPicker.Visible = false
floatingPicker.ZIndex = 80
floatingPicker.Parent = main
rounded(floatingPicker, 14)
stroke(floatingPicker, COLORS.accentDark, 1, 0.08)

local pickerTitle = Instance.new("TextLabel")
pickerTitle.BackgroundTransparency = 1
pickerTitle.Position = UDim2.fromOffset(12, 8)
pickerTitle.Size = UDim2.new(1, -54, 0, 28)
pickerTitle.Font = Enum.Font.GothamBold
pickerTitle.Text = "FLOATING BUTTONS"
pickerTitle.TextColor3 = COLORS.text
pickerTitle.TextSize = 12
pickerTitle.TextXAlignment = Enum.TextXAlignment.Left
pickerTitle.ZIndex = 81
pickerTitle.Parent = floatingPicker

local pickerClose = Instance.new("TextButton")
pickerClose.AnchorPoint = Vector2.new(1, 0)
pickerClose.Position = UDim2.new(1, -8, 0, 8)
pickerClose.Size = UDim2.fromOffset(34, 28)
pickerClose.BackgroundColor3 = COLORS.panel2
pickerClose.BorderSizePixel = 0
pickerClose.Text = "×"
pickerClose.TextColor3 = COLORS.text
pickerClose.TextSize = 16
pickerClose.Font = Enum.Font.GothamBold
pickerClose.ZIndex = 81
pickerClose.Parent = floatingPicker
rounded(pickerClose, 8)

local pickerList = Instance.new("ScrollingFrame")
pickerList.BackgroundTransparency = 1
pickerList.BorderSizePixel = 0
pickerList.Position = UDim2.fromOffset(10, 44)
pickerList.Size = UDim2.new(1, -20, 1, -54)
pickerList.CanvasSize = UDim2.fromOffset(0, 0)
pickerList.ScrollBarThickness = 3
pickerList.ScrollBarImageColor3 = COLORS.accentDark
pickerList.ZIndex = 81
pickerList.Parent = floatingPicker
local pickerLayout = Instance.new("UIListLayout")
pickerLayout.Padding = UDim.new(0, 6)
pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
pickerLayout.Parent = pickerList
bind(pickerLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
	pickerList.CanvasSize = UDim2.fromOffset(0, pickerLayout.AbsoluteContentSize.Y + 6)
end)

local floatingRows = {}
local FLOATING_TOGGLE_ACTIONS = {
	multi = true,
	pickview = true,
	noclip = true,
	fling = true,
	spin = true,
	lock = true,
	owners = true,
}

local function floatingActionEnabled(action)
	if action == "multi" then
		return S.multi == true
	elseif action == "pickview" then
		return S.pickViewArmed == true
	elseif action == "noclip" then
		return S.noclip == true
	elseif action == "fling" then
		local count = heldCount()
		if count == 0 then return false end
		for _, data in ipairs(S.holds) do
			if not data.fling then return false end
		end
		return true
	elseif action == "spin" then
		local count = heldCount()
		if count == 0 then return false end
		for _, data in ipairs(S.holds) do
			if not data.spinner or not data.spinner.Parent then return false end
		end
		return true
	elseif action == "lock" then
		local count = heldCount()
		if count == 0 then return false end
		for _, data in ipairs(S.holds) do
			if not data.rotationLock or not data.rotationLock.Parent then return false end
		end
		return true
	elseif action == "owners" then
		local state = S.physicsOwners
		if not state.service then return false end
		local ok, value = pcall(function() return state.service.AreOwnersShown end)
		return ok and value == true
	end
	return false
end

local function refreshFloatingShortcut(action)
	local button = S.floatingButtons[action]
	if not button or not button.Parent then return end
	local meta = ACTION_BY_NAME[action]
	local baseText = action == "grab" and "Grab / Release" or (meta and meta.name or action)
	if FLOATING_TOGGLE_ACTIONS[action] then
		local enabled = floatingActionEnabled(action)
		button.Text = baseText .. (enabled and "  ON" or "  OFF")
		button.BackgroundColor3 = enabled and COLORS.accentDark or COLORS.panel2
		button.TextColor3 = enabled and COLORS.text or COLORS.muted
	else
		button.Text = baseText
		button.BackgroundColor3 = COLORS.panel2
		button.TextColor3 = COLORS.text
	end
end

local function refreshFloatingStates()
	for action in pairs(S.floatingButtons) do
		refreshFloatingShortcut(action)
	end
end

local function updateFloatingRow(action)
	local row = floatingRows[action]
	if not row then return end
	local enabled = S.floatingButtons[action] ~= nil
	row.Text = enabled and "REMOVE" or "ADD"
	row.TextColor3 = enabled and COLORS.bad or COLORS.good
end

local function makeFloatingShortcut(action, labelText)
	if S.floatingButtons[action] then
		S.floatingButtons[action]:Destroy()
		S.floatingButtons[action] = nil
		updateFloatingRow(action)
		return
	end
	local button = Instance.new("TextButton")
	button.Name = "Floating_" .. action
	button.AnchorPoint = Vector2.new(1, 0.5)
	local index = 0
	for _ in pairs(S.floatingButtons) do index += 1 end
	button.Position = UDim2.new(1, -84 - (index % 3) * 72, 0.5, (math.floor(index / 3) * 52) - 52)
	button.Size = UDim2.fromOffset(66, 44)
	button.BackgroundColor3 = COLORS.panel2
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBold
	button.Text = labelText
	button.TextColor3 = COLORS.text
	button.TextSize = 10
	button.TextTruncate = Enum.TextTruncate.AtEnd
	button.ZIndex = 70
	button.Parent = floatingLayer
	rounded(button, 10)
	stroke(button, COLORS.accentDark, 1, 0.1)
	S.floatingButtons[action] = button
	refreshFloatingShortcut(action)

	local dragging = false
	local moved = false
	local dragStart
	local startPosition
	local dragInput
	bind(button.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		dragging = true
		moved = false
		dragStart = input.Position
		startPosition = button.Position
		dragInput = input
		tween(button, {BackgroundColor3 = COLORS.panelHover}, 0.08)
	end)
	bind(UIS.InputChanged, function(input)
		if not dragging then return end
		if dragInput and dragInput.UserInputType == Enum.UserInputType.Touch then
			if input ~= dragInput or input.UserInputType ~= Enum.UserInputType.Touch then return end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local delta = input.Position - dragStart
		if delta.Magnitude >= 8 then moved = true end
		if moved then
			button.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
		end
	end)
	bind(UIS.InputEnded, function(input)
		if not dragging then return end
		if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		dragging = false
		if not moved then perform(action) end
		refreshFloatingShortcut(action)
	end)
	updateFloatingRow(action)
end

local performRaw = perform
perform = function(action)
	local result = performRaw(action)
	refreshFloatingStates()
	return result
end

local pickerActions = {{action = "grab", name = "Grab / Release"}}
for _, meta in ipairs(ACTION_META) do
	if not meta.settingsOnly then table.insert(pickerActions, {action = meta.action, name = meta.name}) end
end
for order, item in ipairs(pickerActions) do
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -4, 0, 42)
	row.BackgroundColor3 = COLORS.panel
	row.BorderSizePixel = 0
	row.ZIndex = 81
	row.Parent = pickerList
	rounded(row, 9)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(1, -92, 1, 0)
	label.Font = Enum.Font.GothamSemibold
	label.Text = item.name
	label.TextColor3 = COLORS.text
	label.TextSize = 10
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 82
	label.Parent = row
	local toggle = Instance.new("TextButton")
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.new(1, -7, 0.5, 0)
	toggle.Size = UDim2.fromOffset(72, 30)
	toggle.BackgroundColor3 = COLORS.panel2
	toggle.BorderSizePixel = 0
	toggle.AutoButtonColor = false
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 9
	toggle.ZIndex = 82
	toggle.Parent = row
	rounded(toggle, 8)
	floatingRows[item.action] = toggle
	updateFloatingRow(item.action)
	bind(toggle.Activated, function() makeFloatingShortcut(item.action, item.name) end)
end

bind(pickerClose.Activated, function() floatingPicker.Visible = false end)
if floatingPickerButton then
	bind(floatingPickerButton.Activated, function()
		floatingPicker.Visible = not floatingPicker.Visible
	end)
end

local activeTab = "controls"
local function setTab(name, instant)
	if S.mobile and name == "keybinds" and not S.mobileKeyboardDetected then
		name = "controls"
	end
	activeTab = name == "keybinds" and "keybinds" or "controls"
	local controlsOpen = activeTab == "controls"
	grid.Visible = controlsOpen
	keybindPage.Visible = not controlsOpen
	tween(controlsTab, {BackgroundColor3 = controlsOpen and COLORS.accentDark or COLORS.panel2, TextColor3 = controlsOpen and COLORS.text or COLORS.muted}, instant and 0 or 0.14)
	tween(keybindsTab, {BackgroundColor3 = controlsOpen and COLORS.panel2 or COLORS.accentDark, TextColor3 = controlsOpen and COLORS.muted or COLORS.text}, instant and 0 or 0.14)
	local page = controlsOpen and grid or keybindPage
	local pageScale = controlsOpen and controlsPageScale or keybindPageScale
	page.CanvasPosition = Vector2.zero
	pageScale.Scale = instant and 1 or 0.965
	if not instant then tween(pageScale, {Scale = 1}, 0.2) end
end
bind(controlsTab.Activated, function() setTab("controls") end)
bind(keybindsTab.Activated, function() setTab("keybinds") end)
setTab("controls", true)

local selection = Instance.new("SelectionBox")selection.Name = "TelekinesisSelection"
selection.LineThickness = 0.035
selection.Color3 = COLORS.accent2
selection.SurfaceTransparency = 1
selection.Parent = Workspace

S.ui.screen = screen
S.ui.main = main
S.ui.content = content
S.ui.statusText = statusText
S.ui.statusDot = statusDot
S.ui.toggle = toggle
S.ui.grabButton = grabButton
S.ui.grabSub = grabSub
S.ui.selection = selection
S.ui.reopen = reopen
S.ui.mainScale = mainScale
S.ui.actionLayout = actionLayout
S.ui.grid = grid
S.ui.keybindPage = keybindPage

local protected = false
local okProtect = pcall(function()
	UIP.protectUI(screen, {
		name = "TelekinesisUI",
		keepName = true,
		harden = true,
		deep = true,
		watch = true,
		rename = false,
	})
end)
protected = okProtect and screen.Parent ~= nil
if not protected then
	screen.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local function getResponsiveSize()
	local camera = currentCamera()
	if not camera then return main.Size end
	local viewport = camera.ViewportSize
	if S.mobile then
		local landscape = viewport.X > viewport.Y
		local width = math.max(1, math.min(viewport.X - 16, landscape and 760 or 560))
		local height = math.max(1, math.min(viewport.Y - 16, landscape and 366 or 620))
		local wide = landscape and width >= 620
		actionLayout.CellPadding = UDim2.fromOffset(0, 6)
		actionLayout.CellSize = UDim2.new(1, -4, 0, 52)

		header.Size = UDim2.new(1, 0, 0, 48)
		content.Position = UDim2.fromOffset(10, 54)
		content.Size = UDim2.new(1, -20, 1, -64)
		if wide then
			statusFrame.Position = UDim2.fromOffset(0, 0)
			statusFrame.Size = UDim2.new(0.42, -4, 0, 44)
			grabWrap.Position = UDim2.new(0.42, 4, 0, 0)
			grabWrap.Size = UDim2.new(0.58, -4, 0, 47)
			tabBar.Position = UDim2.fromOffset(0, 52)
			grid.Position = UDim2.fromOffset(0, 94)
			grid.Size = UDim2.new(1, 0, 1, -94)
		else
			statusFrame.Position = UDim2.fromOffset(0, 0)
			statusFrame.Size = UDim2.new(1, 0, 0, 36)
			grabWrap.Position = UDim2.fromOffset(0, 42)
			grabWrap.Size = UDim2.new(1, 0, 0, 48)
			tabBar.Position = UDim2.fromOffset(0, 96)
			grid.Position = UDim2.fromOffset(0, 138)
			grid.Size = UDim2.new(1, 0, 1, -138)
		end
		keybindPage.Position = grid.Position
		keybindPage.Size = grid.Size

		return UDim2.fromOffset(width, height)
	end
	local width = math.clamp(viewport.X - 24, 310, 340)
	local height = math.clamp(viewport.Y - 80, 390, 454)
	actionLayout.CellPadding = UDim2.fromOffset(0, 6)
	actionLayout.CellSize = UDim2.new(1, -4, 0, 40)
	return UDim2.fromOffset(width, height)
end

local function applyResponsiveSize(resetPosition)
	if not main or not main.Parent then return end
	if resetPosition then
		if S.mobile then
			main.AnchorPoint = Vector2.new(0.5, 1)
			main.Position = UDim2.new(0.5, 0, 1, -18)
			reopen.AnchorPoint = Vector2.new(1, 0.5)
			reopen.Position = UDim2.new(1, -12, 0.5, 0)
		else
			main.AnchorPoint = Vector2.new(1, 0.5)
			main.Position = UDim2.new(1, -18, 0.5, 0)
		end
	end
	main.Size = getResponsiveSize()
	S.ui.openPosition = main.Position
end

applyResponsiveSize(true)
task.defer(function()
	mainScale.Scale = 0.94
	tween(mainScale, {Scale = 1}, 0.32)
	tween(mainStroke, {Transparency = 0.32}, 0.45)
end)

local NAgui = {
	_dragState = {owner = nil, input = nil},
	_draggerCleanups = setmetatable({}, {__mode = "k"}),
}

NAgui.dragger = function(ui, dragui)
	if not ui or not ui:IsA("GuiObject") then
		return function() end
	end
	dragui = dragui or ui
	local previous = NAgui._draggerCleanups[ui]
	if previous then
		pcall(previous)
	end

	local dragging = false
	local dragStart
	local startPos
	local dragPointer
	local pendingInput
	local moveConn
	local endConn
	local stepConn
	local baseConns = {}
	local cleaned = false

	local function getParentSize()
		local parent = ui.Parent
		if parent then
			local ok, size = pcall(function()
				return parent.AbsoluteSize
			end)
			if ok and typeof(size) == "Vector2" and size.X > 0 and size.Y > 0 then
				return size
			end
		end
		local camera = currentCamera()
		return camera and camera.ViewportSize or Vector2.new(1280, 720)
	end

	local function clampPosition(position)
		if not ui or not ui.Parent then
			return
		end
		local parentSize = getParentSize()
		local size = ui.AbsoluteSize
		if parentSize.X <= 0 or parentSize.Y <= 0 or size.X <= 0 or size.Y <= 0 then
			return
		end
		local anchor = ui.AnchorPoint
		local px = position.X.Scale * parentSize.X + position.X.Offset
		local py = position.Y.Scale * parentSize.Y + position.Y.Offset
		local edgePadding = 18
		local minX = anchor.X * size.X + edgePadding
		local maxX = math.max(minX, parentSize.X - (1 - anchor.X) * size.X - edgePadding)
		local minY = anchor.Y * size.Y + edgePadding
		local maxY = math.max(minY, parentSize.Y - (1 - anchor.Y) * size.Y - edgePadding)
		px = math.clamp(px, minX, maxX)
		py = math.clamp(py, minY, maxY)
		ui.Position = UDim2.new(px / parentSize.X, 0, py / parentSize.Y, 0)
	end

	local function isTopMost(root, input)
		local list
		local ok = pcall(function()
			list = CoreGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)
		end)
		if not ok or type(list) ~= "table" or #list == 0 then
			return true
		end
		for _, gui in ipairs(list) do
			if typeof(gui) == "Instance" and gui:IsA("GuiButton") and gui.Visible and gui.Active then
				if gui ~= root and gui:IsDescendantOf(root) then
					return false
				end
				break
			end
		end
		return true
	end

	local function disconnectLiveInput()
		if moveConn then moveConn:Disconnect() moveConn = nil end
		if endConn then endConn:Disconnect() endConn = nil end
		if stepConn then stepConn:Disconnect() stepConn = nil end
		pendingInput = nil
	end

	local function stopDrag()
		dragging = false
		dragPointer = nil
		pendingInput = nil
		if NAgui._dragState.owner == ui then
			NAgui._dragState.owner = nil
			NAgui._dragState.input = nil
		end
		disconnectLiveInput()
	end

	local function cleanup()
		if cleaned then return end
		cleaned = true
		stopDrag()
		for _, connection in ipairs(baseConns) do
			pcall(function() connection:Disconnect() end)
		end
		table.clear(baseConns)
		NAgui._draggerCleanups[ui] = nil
	end

	local function update(input)
		if not dragging or not dragStart or not startPos then
			return
		end
		local parentSize = getParentSize()
		local delta = input.Position - dragStart
		local startX = startPos.X.Scale * parentSize.X + startPos.X.Offset
		local startY = startPos.Y.Scale * parentSize.Y + startPos.Y.Offset
		clampPosition(UDim2.new(0, startX + delta.X, 0, startY + delta.Y))
	end

	table.insert(baseConns, dragui.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
			and (not NAgui._dragState.owner or NAgui._dragState.owner == ui)
			and isTopMost(dragui, input) then
			NAgui._dragState.owner = ui
			NAgui._dragState.input = input
			dragging = true
			dragPointer = input
			dragStart = input.Position
			startPos = ui.Position
			disconnectLiveInput()

			moveConn = UIS.InputChanged:Connect(function(changedInput)
				if not dragging or NAgui._dragState.owner ~= ui then return end
				local inputType = changedInput.UserInputType
				if inputType == Enum.UserInputType.MouseMovement then
					pendingInput = changedInput
				elseif inputType == Enum.UserInputType.Touch and changedInput == dragPointer then
					pendingInput = changedInput
				end
			end)

			endConn = UIS.InputEnded:Connect(function(endedInput)
				if endedInput.UserInputType == Enum.UserInputType.MouseButton1
					or (endedInput.UserInputType == Enum.UserInputType.Touch and endedInput == dragPointer) then
					stopDrag()
				end
			end)

			stepConn = RunService.RenderStepped:Connect(function()
				local frameInput = pendingInput
				if not frameInput then return end
				pendingInput = nil
				update(frameInput)
			end)
		end
	end))

	table.insert(baseConns, ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		clampPosition(ui.Position)
	end))
	pcall(function()
		local parent = ui.Parent
		if parent and parent.GetPropertyChangedSignal then
			table.insert(baseConns, parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				clampPosition(ui.Position)
			end))
		end
	end)
	table.insert(baseConns, ui.AncestryChanged:Connect(function(_, parent)
		if not parent then task.defer(cleanup) end
	end))
	pcall(function()
		table.insert(baseConns, ui.Destroying:Connect(cleanup))
	end)

	ui.Active = true
	dragui.Active = true
	NAgui._draggerCleanups[ui] = cleanup
	clampPosition(ui.Position)
	return cleanup
end

local dragCleanup = NAgui.dragger(main, header)
table.insert(S.connections, {Disconnect = dragCleanup})

local function offsetHidden(position)
	if S.mobile then
		return UDim2.new(position.X.Scale, position.X.Offset, position.Y.Scale, position.Y.Offset + 72)
	end
	return UDim2.new(position.X.Scale, position.X.Offset + 54, position.Y.Scale, position.Y.Offset)
end

local function toggleUIVisibility(forceVisible)
	local targetVisible = forceVisible
	if targetVisible == nil then targetVisible = not S.ui.visibleWanted end
	if S.ui.visibleWanted == targetVisible then return targetVisible end
	S.ui.visibleWanted = targetVisible
	if targetVisible then
		main.Visible = true
		reopen.Visible = false
		local target = S.ui.openPosition or main.Position
		main.Position = offsetHidden(target)
		mainScale.Scale = 0.92
		tween(main, {Position = target}, 0.24)
		tween(mainScale, {Scale = 1}, 0.3)
	else
		S.ui.openPosition = main.Position
		local hidden = offsetHidden(main.Position)
		tween(main, {Position = hidden}, 0.2)
		tween(mainScale, {Scale = 0.93}, 0.18)
		task.delay(0.2, function()
			if S.ui.visibleWanted == false and main and main.Parent then
				main.Visible = false
				reopen.Visible = true
				reopenScale.Scale = 0.7
				tween(reopenScale, {Scale = 1}, 0.24)
			end
		end)
	end
	return targetVisible
end

S.ui.visibleWanted = true
local reopenDragging = false
local reopenMoved = false
local reopenStart
local reopenStartPosition
local reopenInput
local function moveReopen(pos)
	local view = screen.AbsoluteSize
	if view.X <= 0 or view.Y <= 0 then return end
	local size = reopen.AbsoluteSize
	local x = math.clamp(pos.X.Scale * view.X + pos.X.Offset, math.min(view.X, size.X), view.X)
	local y = math.clamp(pos.Y.Scale * view.Y + pos.Y.Offset, math.min(view.Y, size.Y), view.Y)
	reopen.Position = UDim2.fromScale(x / view.X, y / view.Y)
end
bind(screen:GetPropertyChangedSignal("AbsoluteSize"), function() moveReopen(reopen.Position) end)
bind(reopen.InputBegan, function(input)
	if reopenDragging then return end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	reopenDragging = true
	reopenMoved = false
	reopenStart = input.Position
	reopenStartPosition = reopen.Position
	reopenInput = input
end)
bind(UIS.InputChanged, function(input)
	if not reopenDragging then return end
	if reopenInput and reopenInput.UserInputType == Enum.UserInputType.Touch then
		if input ~= reopenInput or input.UserInputType ~= Enum.UserInputType.Touch then return end
	elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	local delta = input.Position - reopenStart
	if delta.Magnitude >= 8 then reopenMoved = true end
	if reopenMoved and reopenStartPosition then
		moveReopen(reopenStartPosition + UDim2.fromOffset(delta.X, delta.Y))
	end
end)
bind(UIS.InputEnded, function(input)
	if not reopenDragging then return end
	if input ~= reopenInput then return end
	reopenDragging = false
	reopenInput = nil
end)

bind(minimize.Activated, function() toggleUIVisibility(false) end)
bind(reopen.Activated, function()
	if reopenMoved then
		reopenMoved = false
		return
	end
	toggleUIVisibility(true)
end)
bind(grabButton.Activated, function() perform("grab") end)

local function pointInsideMain(point)
	if not point or not main or not main.Parent or not main.Visible then
		return false
	end
	local position = main.AbsolutePosition
	local size = main.AbsoluteSize
	return point.X >= position.X and point.Y >= position.Y and point.X <= position.X + size.X and point.Y <= position.Y + size.Y
end


bind(UIS.InputBegan, function(input, processed)
	if S.unloaded then return end
	if S.mobile and not S.mobileKeyboardDetected and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
		S.mobileKeyboardDetected = true
		refreshMobileKeyboardUI()
		setStatus("Keyboard detected  •  keybinds enabled", "good")
	end
	if S.bindingCapture then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.Escape then
				cancelBindingCapture("Keybind change cancelled")
			elseif input.KeyCode == Enum.KeyCode.Backspace then
				local action = S.bindingCapture.action
				S.keybinds[action] = DEFAULT_KEYBINDS[action]
				rebuildKeyActions()
				S.bindingCapture = nil
				refreshKeyLabels(action)
				saveSettings()
				setStatus((ACTION_BY_NAME[action] and ACTION_BY_NAME[action].name or action) .. " reset", "good")
			elseif input.KeyCode ~= Enum.KeyCode.Unknown then
				assignKeybind(S.bindingCapture.action, input.KeyCode)
			end
		end
		return
	end
	if processed or UIS:GetFocusedTextBox() then return end
	local uiKey = Enum.KeyCode[S.keybinds.ui]
	if uiKey and input.KeyCode == uiKey then
		toggleUIVisibility()
		return
	end
	if S.uiOnly and input.KeyCode == Enum.KeyCode[S.keybinds.toggle] then
		perform("toggle")
		return
	end
	if not controlActive() then return end
	local pullKey = Enum.KeyCode[S.keybinds.pull]
	local pushKey = Enum.KeyCode[S.keybinds.push]
	if pullKey and input.KeyCode == pullKey then
		S.distanceInput.pull = true
	elseif pushKey and input.KeyCode == pushKey then
		S.distanceInput.push = true
	end
	local action = S.keyActions[input.KeyCode]
	if action then
		perform(action)
		return
	end
	if not S.mobile and input.UserInputType == Enum.UserInputType.MouseButton1 then
		if pointInsideMain(input.Position) then return end
		if S.pickViewArmed then
			if heldCount() > 0 then
				releaseHeld(false)
				setStatus("Dropped Pick View group", "good")
			else
				pickViewAction()
			end
			updateGrabButton()
			return
		end
		S.mouseHeld = grabAt(Vector2.new(input.Position.X, input.Position.Y), S.multi) and not S.multi
	end
end)

bind(UIS.InputEnded, function(input)
	local pullKey = Enum.KeyCode[S.keybinds.pull]
	local pushKey = Enum.KeyCode[S.keybinds.push]
	if pullKey and input.KeyCode == pullKey then
		S.distanceInput.pull = false
	elseif pushKey and input.KeyCode == pushKey then
		S.distanceInput.push = false
	end
	if S.unloaded or S.mobile then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and S.mouseHeld then
		S.mouseHeld = false
		if S.hold and not S.multi then releaseHeld(false) end
	end
end)

if S.mobile then
	bind(UIS.TouchTap, function(points, processed)
		if processed or S.unloaded or not controlActive() then
			return
		end
		local point = points and points[1]
		if not point or pointInsideMain(point) then
			return
		end
		S.lastTouch = point
		if S.pickViewArmed then
			if heldCount() > 0 then
				releaseHeld(false)
				setStatus("Dropped Pick View group", "good")
			else
				pickViewAction()
			end
			updateGrabButton()
			return
		elseif S.multi then
			grabAt(point, true)
		elseif S.hold then
			releaseHeld(false)
		else
			grabAt(point, false)
		end
	end)
end

bind(RunService.RenderStepped, function(dt)
	if heldCount() == 0 then return end
	local distanceDirection = (S.distanceInput.push and 1 or 0) - (S.distanceInput.pull and 1 or 0)
	if distanceDirection ~= 0 then
		S.groupDistance = math.clamp(S.groupDistance + distanceDirection * 35 * dt, 3, 500)
	end
	local ray = rayFromPoint(aimPoint())
	if not ray then return end
	local target = ray.Origin + ray.Direction.Unit * S.groupDistance + Vector3.new(0, S.groupLift, 0)
	for i = #S.holds, 1, -1 do
		local data = S.holds[i]
		if not data.part or not data.part.Parent or not data.bodyPosition or not data.bodyPosition.Parent then
			releaseData(data, false)
			table.remove(S.holds, i)
		else
			data.bodyPosition.Position = target + (data.offset or Vector3.zero)
		end
	end
	S.hold = S.holds[1]
end)

bind(RunService.Heartbeat, function(dt)
	for _, data in ipairs(S.holds) do
		if data and data.part and data.part.Parent then
			if S.noclip and data.part.CanCollide then
				pcall(function() data.part.CanCollide = false end)
			end
			if data.fling then
				setFlingActive(data, true)
			elseif data.flingMover then
				setFlingActive(data, false)
			end
		end
	end
	if not hiddenProperty then
		return
	end
	S.simClock += dt
	if S.simClock >= 1 then
		S.simClock = 0
		pcall(hiddenProperty, LocalPlayer, "SimulationRadius", 1000)
	end
end)

local viewportConnection
local function bindViewport()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = currentCamera()
	if camera then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveSize)
	end
end
bindViewport()
bind(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	bindViewport()
	applyResponsiveSize()
end)

bind(LocalPlayer.CharacterRemoving, function(character)
	if S.character ~= character then return end
	S.character, S.equipped = nil, false
	stopControl()
	clearFrozen()
end)
bind(LocalPlayer.CharacterAdded, function(character)
	S.character, S.equipped = character, false
	updateStatus()
end)

function S.Unload(skipToolDestroy)
	if S.unloaded then
		return
	end
	S.unloaded = true
	stopControl()
	clearFrozen()
	S.pickViewArmed = false
	if viewportConnection then viewportConnection:Disconnect(); viewportConnection = nil end
	disconnectTool()
	S.bindingCapture = nil
	if S.physicsOwners.changed and S.physicsOwners.service and S.physicsOwners.original ~= nil then
		pcall(function()
			S.physicsOwners.service.AreOwnersShown = S.physicsOwners.original
		end)
	end
	for _, connection in ipairs(S.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(S.connections)
	if not skipToolDestroy then
		destroy(S.tool)
	end
	S.tool = nil
	destroy(S.ui.selection)
	if UIP and type(UIP.cleanup) == "function" then
		pcall(UIP.cleanup, screen)
	end
	destroy(screen)
	if ENV.__Telekinesis == S then
		ENV.__Telekinesis = nil
	end
end

S.API = {
	Grab = grab,
	GrabAt = grabAt,
	PickView = pickViewToggle,
	PickViewNow = pickViewAction,
	SetPickView = function(enabled) return pickViewToggle(enabled) end,
	SetMulti = function(enabled) S.multi = enabled == true; updateStatus(); return S.multi end,
	SetNoclip = function(enabled) return noclipAction(enabled) end,
	Release = function()
		releaseHeld(false)
	end,
	Action = perform,
	ClearFrozen = clearFrozen,
	Status = function()
		return {
			loaded = not S.unloaded,
			equipped = S.equipped,
			uiOnly = S.uiOnly,
			active = controlActive(),
			mobile = S.mobile,
			holding = S.hold and safeName(S.hold.part) or nil,
			heldCount = heldCount(),
			pickViewArmed = S.pickViewArmed,
			multi = S.multi,
			noclip = S.noclip,
			frozen = countFrozen(),
			uiParent = screen.Parent and screen.Parent:GetFullName() or nil,
			toolParent = S.tool and S.tool.Parent and S.tool.Parent:GetFullName() or nil,
			keybinds = table.clone(S.keybinds),
			uiVisible = main and main.Visible or false,
		}
	end,
}

ENV.__Telekinesis = S
bind(screen.Destroying, function() if not S.unloaded then S.Unload() end end)
bind(close.Activated, function()
	S.Unload()
end)
createTool()
updateStatus()
