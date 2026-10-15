--!nonstrict
local task, coroutine, TweenInfo = task, coroutine, TweenInfo
local unpack = table.unpack or unpack
local loadstring = loadstring or load
local newproxy = newproxy or function()
	return setmetatable({}, {
		__tostring = function()
			return "userdata: 0x0"
		end,
	})
end

local __lt = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {};
	local sharedEnv = rawget(_G, "shared");
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_service_resolver");
		if type(cached) == "table" then
			return cached;
		end;
	end;
	local loader = loadstring or load;
	if type(loader) ~= "function" then
		error("Service resolver loader unavailable");
	end;
	local resolver = loader(game:HttpGet("https://gitlab.com/ltseverydayyou/ltseverydayyou.gitlab.io/-/raw/main/ServiceResolver.luau"), "@ServiceResolver.luau");
	if type(resolver) ~= "function" then
		error("Service resolver failed to compile");
	end;
	local loaded = resolver();
	if type(loaded) ~= "table" then
		error("Service resolver failed to load");
	end;
	if cacheHost then
		cacheHost.__lt_service_resolver = loaded;
	end;
	return loaded;
end)();

--[[
	Script Viewer App Module
	
	A script viewer that is basically a notepad
]]
-- Common Locals
local Main,Lib,Apps,Settings -- Main Containers
local Explorer, Properties, ScriptViewer, Notebook -- Major Apps
local API,RMD,env,service,plr,create,createSimple -- Main Locals

	local function initDeps(data)
	Main = data.Main
	task = Main.Tasks or task
	coroutine = Main.Coroutine or coroutine
	TweenInfo = Main.TweenInfo or TweenInfo
	Lib = data.Lib
	Apps = data.Apps
	Settings = data.Settings

	API = data.API
	RMD = data.RMD
	env = data.env
	service = data.service
	plr = data.plr
	create = data.create
	createSimple = data.createSimple
end

local function initAfterMain()
	Explorer = Apps.Explorer
	Properties = Apps.Properties
	ScriptViewer = Apps.ScriptViewer
	Notebook = Apps.Notebook
end

local function trackConn(conn)
	if conn and Main and type(Main.TrackConn) == "function" then
		return Main.TrackConn(conn)
	end
	return conn
end

local function safeConnect(signal, callback)
	if not signal or type(callback) ~= "function" then
		return nil
	end

	local connect = signal.Connect or signal.connect
	if type(connect) ~= "function" then
		return nil
	end

	local ok, conn = pcall(Main.Connect, signal, callback)
	if ok then
		return trackConn(conn)
	end
	return nil
end

local executorName = "Unknown"
local executorVersion = "???"
if identifyexecutor then
	local name,ver = identifyexecutor()
	executorName = name
	executorVersion = ver
elseif __lt.cs("RunService", cloneref):IsStudio() then
	executorName = "Studio"
	executorVersion = version()
end

local function getPath(obj)
	if obj.Parent == nil then
		return "Nil parented"
	else
		return Explorer.GetInstancePath(obj)
	end
end

local function canDecompile()
	if not env then return false end
	if env.isdecompile ~= nil then
		if type(env.isdecompile) == "function" then
			local ok, result = pcall(env.isdecompile)
			return ok and not not result
		end
		return not not env.isdecompile
	end
	return env.decompile ~= nil or env.getscriptbytecode ~= nil
end

	local function main()
		local ScriptViewer = {}
		local window, codeFrame
	
		local execute, clear, dumpbtn, dumpScriptBtn, dumpBytecodeBtn, searchBox, searchBoxView, searchButton
		local textSizeValue, textSizeFrame, textSizeInput
	
	local PreviousScr = nil

	local function sanitizeFilePart(value)
		value = tostring(value or "Script")
		value = value:gsub("[<>:\"/\\|%?%*]", "_")
		value = value:gsub("%s+", "_")
		if value == "" then
			value = "Script"
		end
		return value
	end

	local function scriptFileBase(scr, suffix)
		local name = scr and scr.Name or "Script"
		local className = scr and scr.ClassName or "LuaSourceContainer"
		return ("%s_%s_%s_%i"):format(sanitizeFilePart(name), sanitizeFilePart(className), suffix, game.PlaceId)
	end

	local function setButtonEnabled(button, enabled)
		if not button then return end
		button.TextColor3 = enabled and Color3.new(1,1,1) or Color3.new(0.5,0.5,0.5)
		button.Interactable = enabled
	end

	local function setButtonFlash(button, text)
		if not button then return end
		local oldText = button.Text
		button.Text = text
		task.delay(1.2, function()
			if button and button.Parent then
				button.Text = oldText
			end
		end)
	end

	local function functionBelongsToScript(fn, scr)
		if type(getfenv) ~= "function" then
			return false
		end
		local okEnv, fnEnv = pcall(getfenv, fn)
		if not okEnv or type(fnEnv) ~= "table" then
			return false
		end
		return rawget(fnEnv, "script") == scr
	end

	local function formatSearchValue(value)
		local okType, valueType = pcall(typeof, value)
		valueType = okType and valueType or type(value)
		local okText, text = pcall(tostring, value)
		if not okText then
			text = "<unprintable>"
		end
		return ("[%s] %s"):format(tostring(valueType), tostring(text))
	end

	local function appendScriptViewerBlock(title, lines)
		local current = codeFrame and codeFrame:GetText() or ""
		local block = {"", "", "--[[", title}
		for i = 1, #lines do
			block[#block + 1] = lines[i]
		end
		block[#block + 1] = "]]"
		if codeFrame then
			codeFrame:SetText(current .. table.concat(block, "\n"))
		end
	end
	
	ScriptViewer.DumpFunctions = function(scr)
		-- thanks King.Kevin#6025 you'll obviously be credited (no discord tag since that can easily be impersonated)
		local getgc = getgc or get_gc_objects
		local getupvalues = (debug and debug.getupvalues) or getupvalues or getupvals
		local getconstants = (debug and debug.getconstants) or getconstants or getconsts
		local getinfo = (debug and (debug.getinfo or debug.info)) or getinfo
		local original = ("\n-- // Function Dumper made by King.Kevin\n-- // Script Path: %s\n\n--[["):format(getPath(scr))
		local dump = original
		local functions, function_count, data_base = {}, 0, {}
		function functions:add_to_dump(str, indentation, new_line)
			local new_line = new_line or true
			dump = dump .. ("%s%s%s"):format(string.rep("		", indentation), tostring(str), new_line and "\n" or "")
		end
		function functions:get_function_name(func)
			local n = getinfo(func).name
			return n ~= "" and n or "Unknown Name"
		end
		function functions:dump_table(input, indent, index)
			local indent = indent < 0 and 0 or indent
			functions:add_to_dump(("%s [%s] %s"):format(tostring(index), tostring(typeof(input)), tostring(input)), indent - 1)
			local count = 0
			for index, value in input do
				count = count + 1
				if type(value) == "function" then
					functions:add_to_dump(("%d [function] = %s"):format(count, functions:get_function_name(value)), indent)
				elseif type(value) == "table" then
					if not data_base[value] then
						data_base[value] = true
						functions:add_to_dump(("%d [table]:"):format(count), indent)
						functions:dump_table(value, indent + 1, index)
					else
						functions:add_to_dump(("%d [table] (Recursive table detected)"):format(count), indent)
					end
				else
					functions:add_to_dump(("%d [%s] = %s"):format(count, tostring(typeof(value)), tostring(value)), indent)
				end
			end
		end
		function functions:dump_function(input, indent)
			functions:add_to_dump(("\nFunction Dump: %s"):format(functions:get_function_name(input)), indent)
			functions:add_to_dump(("\nFunction Upvalues: %s"):format(functions:get_function_name(input)), indent)
			for index, upvalue in getupvalues(input) do
				if type(upvalue) == "function" then
					functions:add_to_dump(("%d [function] = %s"):format(index, functions:get_function_name(upvalue)), indent + 1)
				elseif type(upvalue) == "table" then
					if not data_base[upvalue] then
						data_base[upvalue] = true
						functions:add_to_dump(("%d [table]:"):format(index), indent + 1)
						functions:dump_table(upvalue, indent + 2, index)
					else
						functions:add_to_dump(("%d [table] (Recursive table detected)"):format(index), indent + 1)
					end
				else
					functions:add_to_dump(("%d [%s] = %s"):format(index, tostring(typeof(upvalue)), tostring(upvalue)), indent + 1)
				end
			end
			functions:add_to_dump(("\nFunction Constants: %s"):format(functions:get_function_name(input)), indent)
			for index, constant in getconstants(input) do
				if type(constant) == "function" then
					functions:add_to_dump(("%d [function] = %s"):format(index, functions:get_function_name(constant)), indent + 1)
				elseif type(constant) == "table" then
					if not data_base[constant] then
						data_base[constant] = true
						functions:add_to_dump(("%d [table]:"):format(index), indent + 1)
						functions:dump_table(constant, indent + 2, index)
					else
						functions:add_to_dump(("%d [table] (Recursive table detected)"):format(index), indent + 1)
					end
				else
					functions:add_to_dump(("%d [%s] = %s"):format(index, tostring(typeof(constant)), tostring(constant)), indent + 1)
				end
			end
		end
		for _, _function in env.getgc() do
			if typeof(_function) == "function" and getfenv(_function).script and getfenv(_function).script == scr then
				functions:dump_function(_function, 0)
				functions:add_to_dump("\n" .. ("="):rep(100), 0, false)
			end
		end
		local source = codeFrame:GetText()

		if dump ~= original then source = source .. dump .. "]]" end
		codeFrame:SetText(source)
		
		window:Show()
	end

	ScriptViewer.Init = function()
		window = Lib.Window.new()
		window:SetTitle("Executor")
		window:Resize(500,400)
		ScriptViewer.Window = window
	ScriptViewer.ShowExecutor = function()
		if window then window:SetTitle("Executor") end
		if dumpbtn then dumpbtn.Visible = false end
		if dumpScriptBtn then dumpScriptBtn.Visible = false end
		if dumpBytecodeBtn then dumpBytecodeBtn.Visible = false end
		if searchBoxView and searchBoxView.Gui then
			searchBoxView.Gui.Visible = false
		elseif searchBox then
			searchBox.Visible = false
		end
		if searchButton then searchButton.Visible = false end
	end

	ScriptViewer.SetTextSize = function(size)
		local n = math.floor(tonumber(size) or 16)
		n = math.clamp(n, 1, 64)
		if textSizeValue then
			textSizeValue.Value = n
		end
		if Main then
			Main.UserSettings = Main.UserSettings or {}
			Main.UserSettings.ScriptViewerTextSize = n
			if Main.SaveUserSettings then
				Main.SaveUserSettings()
			end
		end
	end

		codeFrame = Lib.CodeFrame.new()
		codeFrame.Frame.Position = UDim2.new(0,0,0,44)
		codeFrame.Frame.Size = UDim2.new(1,0,1,-64)
		codeFrame.Frame.Parent = window.GuiElems.Content

		textSizeValue = Instance.new("NumberValue")
		textSizeValue.Name = "CodeTextSize"
		textSizeValue.Parent = codeFrame.Frame

		local savedTextSize = Main and Main.UserSettings and tonumber(Main.UserSettings.ScriptViewerTextSize)
		textSizeValue.Value = savedTextSize or codeFrame.FontSize or 16

		textSizeFrame = Instance.new("Frame", window.GuiElems.Content)
		textSizeFrame.Name = "TextSizeBox"
		textSizeFrame.BorderSizePixel = 0
		textSizeFrame.BackgroundColor3 = Color3.fromRGB(37, 37, 37)
		textSizeFrame.ClipsDescendants = true
		textSizeFrame.Size = UDim2.new(0.08, 0, 0, 18)
		textSizeFrame.Position = UDim2.new(0.91, 0, 0, 1)

		local textSizeStroke = Instance.new("UIStroke", textSizeFrame)
		textSizeStroke.Transparency = 0.65
		textSizeStroke.Thickness = 1.25

		textSizeInput = Instance.new("TextBox", textSizeFrame)
		textSizeInput.Name = "TextBox"
		textSizeInput.PlaceholderColor3 = Color3.fromRGB(108, 108, 108)
		textSizeInput.BorderSizePixel = 0
		textSizeInput.TextWrapped = true
		textSizeInput.TextSize = 15
		textSizeInput.TextColor3 = Color3.fromRGB(211, 211, 211)
		textSizeInput.TextScaled = true
		textSizeInput.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		textSizeInput.FontFace = Font.new([[rbxasset://fonts/families/Inconsolata.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		textSizeInput.PlaceholderText = [[Size]]
		textSizeInput.Size = UDim2.new(1, 0, 1, 0)
		textSizeInput.BorderColor3 = Color3.fromRGB(0, 0, 0)
		textSizeInput.ClearTextOnFocus = false
		textSizeInput.Text = tostring(textSizeValue.Value)
		textSizeInput.BackgroundTransparency = 1

		local textSizePad = Instance.new("UIPadding", textSizeInput)
		textSizePad.PaddingTop = UDim.new(0, 2)
		textSizePad.PaddingRight = UDim.new(0, 5)
		textSizePad.PaddingLeft = UDim.new(0, 5)
		textSizePad.PaddingBottom = UDim.new(0, 2)

		local sizeBoxFocused = false
		safeConnect(textSizeInput.Focused, function()
			sizeBoxFocused = true
		end)

		local saveQueued = false
		local function queueSaveUserSettings()
			if not (Main and Main.SaveUserSettings) then return end
			if saveQueued then return end
			saveQueued = true
			local function saveNow()
				saveQueued = false
				if Main and Main.SaveUserSettings then
					pcall(Main.SaveUserSettings)
				end
			end
			local delayFn = (task and task.delay) or delay
			if type(delayFn) == "function" then
				delayFn(0.35, saveNow)
			else
				saveNow()
			end
		end

		local function applyTextSize()
			if not (codeFrame and textSizeValue) then return end

			local size = math.floor(tonumber(textSizeValue.Value) or (codeFrame.FontSize or 16))
			size = math.clamp(size, 1, 64)
			if size ~= textSizeValue.Value then
				textSizeValue.Value = size
				return
			end

			if not sizeBoxFocused and textSizeInput then
				textSizeInput.Text = tostring(size)
			end

			codeFrame.FontSize = size
			if codeFrame.LineFrames then
				for i = #codeFrame.LineFrames, 1, -1 do
					local lf = codeFrame.LineFrames[i]
					if lf and lf.Destroy then
						lf:Destroy()
					end
					codeFrame.LineFrames[i] = nil
				end
			end
			codeFrame:UpdateView()
			codeFrame:Refresh()

			if Main then
				Main.UserSettings = Main.UserSettings or {}
				Main.UserSettings.ScriptViewerTextSize = size
				queueSaveUserSettings()
			end
		end

		safeConnect(textSizeInput.FocusLost, function()
			sizeBoxFocused = false
			local n = tonumber(textSizeInput.Text)
			if n and n > 0 then
				textSizeValue.Value = n
			else
				textSizeInput.Text = tostring(textSizeValue.Value)
			end
		end)
		safeConnect(textSizeValue:GetPropertyChangedSignal("Value"), applyTextSize)
		applyTextSize()

		local UserInputService = __lt.cs("UserInputService", cloneref)
		local isHoldingCTRL = false
		local function setWheelScrollingEnabled(enabled)
			if not (codeFrame and codeFrame.ScrollV) then return end
			local scrollV = codeFrame.ScrollV

			if not enabled then
				if scrollV.ScrollUpEvent then
					scrollV.ScrollUpEvent:Disconnect()
					scrollV.ScrollUpEvent = nil
				end
				if scrollV.ScrollDownEvent then
					scrollV.ScrollDownEvent:Disconnect()
					scrollV.ScrollDownEvent = nil
				end
				return
			end

			local lines = codeFrame.Frame and codeFrame.Frame:FindFirstChild("Lines")
			if lines then
				scrollV:SetScrollFrame(lines)
			end
		end

		safeConnect(UserInputService and UserInputService.InputBegan, function(input, gameproc)
			if gameproc then return end
			if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
				isHoldingCTRL = true
				setWheelScrollingEnabled(false)
			end
		end)
		safeConnect(UserInputService and UserInputService.InputEnded, function(input, gameproc)
			if gameproc then return end
			if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
				isHoldingCTRL = false
				setWheelScrollingEnabled(true)
			end
		end)

		local linesFrame = codeFrame.Frame:FindFirstChild("Lines")
		if linesFrame then
			safeConnect(linesFrame.MouseWheelForward, function()
				if isHoldingCTRL then
					textSizeValue.Value = textSizeValue.Value + 1
				end
			end)
			safeConnect(linesFrame.MouseWheelBackward, function()
				if isHoldingCTRL then
					local newSize = textSizeValue.Value - 1
					if newSize >= 1 then
						textSizeValue.Value = newSize
					end
				end
			end)
		end
		
		local copy = Instance.new("TextButton",window.GuiElems.Content)
		copy.BackgroundTransparency = 1
		copy.Size = UDim2.new(0.18,0,0,20)
		copy.Position = UDim2.new(0,0,0,0)
		copy.Text = "Copy"
		
		if env.setclipboard then
			copy.TextColor3 = Color3.new(1,1,1)
			copy.Interactable = true
		else
			copy.TextColor3 = Color3.new(0.5,0.5,0.5)
			copy.Interactable = false
		end

		safeConnect(copy.MouseButton1Click, function()
			local source = codeFrame:GetText()
			if env.setclipboard then
				env.setclipboard(source)
			end
		end)

		local save = Instance.new("TextButton",window.GuiElems.Content)
		save.BackgroundTransparency = 1
		save.Size = UDim2.new(0.16,0,0,20)
		save.Position = UDim2.new(0.18,0,0,0)
		save.Text = "Save to File"
		save.TextColor3 = Color3.new(1,1,1)
		
		if env.writefile then
			save.TextColor3 = Color3.new(1,1,1)
			save.Interactable = true
		else
			save.TextColor3 = Color3.new(0.5,0.5,0.5)
			--save.Interactable = false
		end

		safeConnect(save.MouseButton1Click, function()
			local source = codeFrame:GetText()
			local filename = "Place_"..game.PlaceId.."_Script_"..os.time()..".txt"

			Lib.SaveAsPrompt(filename,source)
			--env.writefile(filename,source)
		end)

		dumpScriptBtn = Instance.new("TextButton",window.GuiElems.Content)
		dumpScriptBtn.BackgroundTransparency = 1
		dumpScriptBtn.Size = UDim2.new(0.17,0,0,20)
		dumpScriptBtn.Position = UDim2.new(0.34,0,0,0)
		dumpScriptBtn.Text = "Dump Script"
		dumpScriptBtn.TextColor3 = Color3.new(1,1,1)
		dumpScriptBtn.Visible = false
		safeConnect(dumpScriptBtn.MouseButton1Click, function()
			local source = codeFrame:GetText()
			local filename = scriptFileBase(PreviousScr, "Source")..".luau"
			if env.writefile then
				Lib.SaveAsPrompt(filename, source, "luau")
			elseif env.setclipboard then
				env.setclipboard(source)
				setButtonFlash(dumpScriptBtn, "Copied")
			end
		end)

		dumpBytecodeBtn = Instance.new("TextButton",window.GuiElems.Content)
		dumpBytecodeBtn.BackgroundTransparency = 1
		dumpBytecodeBtn.Size = UDim2.new(0.19,0,0,20)
		dumpBytecodeBtn.Position = UDim2.new(0.51,0,0,0)
		dumpBytecodeBtn.Text = "Dump Bytecode"
		dumpBytecodeBtn.TextColor3 = Color3.new(0.5,0.5,0.5)
		dumpBytecodeBtn.Interactable = false
		dumpBytecodeBtn.Visible = false
		safeConnect(dumpBytecodeBtn.MouseButton1Click, function()
			if not PreviousScr or not env.getscriptbytecode then return end
			local ok, bytecode = pcall(env.getscriptbytecode, PreviousScr)
			if not ok or type(bytecode) ~= "string" or bytecode == "" then
				setButtonFlash(dumpBytecodeBtn, "Failed")
				return
			end
			local filename = scriptFileBase(PreviousScr, "Bytecode")..".txt"
			if env.writefile then
				Lib.SaveAsPrompt(filename, bytecode, "txt")
			elseif env.setclipboard then
				env.setclipboard(bytecode)
				setButtonFlash(dumpBytecodeBtn, "Copied")
			end
		end)

		searchBox = Instance.new("TextBox", window.GuiElems.Content)
		searchBox.BackgroundColor3 = Color3.fromRGB(37, 37, 37)
		searchBox.BackgroundTransparency = 0
		searchBox.BorderSizePixel = 0
		searchBox.ClearTextOnFocus = false
		searchBox.Font = Enum.Font.SourceSans
		searchBox.PlaceholderText = "Search constants & upvalues"
		searchBox.PlaceholderColor3 = Color3.fromRGB(108, 108, 108)
		searchBox.Position = UDim2.new(0, 4, 0, 23)
		searchBox.Size = UDim2.new(0.7, -8, 0, 18)
		searchBox.Text = ""
		searchBox.TextColor3 = Color3.new(1,1,1)
		searchBox.TextSize = 14
		searchBox.TextXAlignment = Enum.TextXAlignment.Left
		local searchPadding = Instance.new("UIPadding", searchBox)
		searchPadding.PaddingLeft = UDim.new(0, 5)
		searchPadding.PaddingRight = UDim.new(0, 5)
		searchBoxView = Lib.ViewportTextBox.convert(searchBox)
		searchBoxView.Gui.Visible = false

		searchButton = Instance.new("TextButton", window.GuiElems.Content)
		searchButton.BackgroundTransparency = 1
		searchButton.Position = UDim2.new(0.7,0,0,22)
		searchButton.Size = UDim2.new(0.3,0,0,20)
		searchButton.Text = "Search Functions"
		searchButton.TextColor3 = Color3.new(0.5,0.5,0.5)
		searchButton.Interactable = false
		searchButton.Visible = false
		safeConnect(searchButton.MouseButton1Click, function()
			if not PreviousScr or not env.getgc or not env.getconstants or not env.getupvalues then return end
			local query = searchBox and searchBox.Text or ""
			query = tostring(query or ""):lower()
			if query == "" then return end

			local lines = {}
			local matches = 0
			local getInfo = (debug and (debug.getinfo or debug.info)) or getinfo
			local function functionName(fn)
				local ok, info = pcall(getInfo, fn)
				if ok and type(info) == "table" and info.name and info.name ~= "" then
					return info.name
				end
				return "anonymous"
			end

			local function scanList(kind, fn, values)
				for index, value in values do
					local formatted = formatSearchValue(value)
					if formatted:lower():find(query, 1, true) then
						matches += 1
						lines[#lines + 1] = ("%s %s[%s] in %s: %s"):format(matches, kind, tostring(index), functionName(fn), formatted)
					end
				end
			end

			local okGc, gcList = pcall(env.getgc)
			if okGc and type(gcList) == "table" then
				for _, fn in gcList do
					if typeof(fn) == "function" and functionBelongsToScript(fn, PreviousScr) then
						local okConstants, constants = pcall(env.getconstants, fn)
						if okConstants and type(constants) == "table" then
							scanList("constant", fn, constants)
						end
						local okUpvalues, upvalues = pcall(env.getupvalues, fn)
						if okUpvalues and type(upvalues) == "table" then
							scanList("upvalue", fn, upvalues)
						end
					end
				end
			end

			if #lines == 0 then
				lines[1] = "No matching constants or upvalues found."
			end
			appendScriptViewerBlock(("Function Search: %q"):format(searchBox.Text), lines)
		end)
		-- Buttons below the editor
		
		
		execute = Instance.new("TextButton",window.GuiElems.Content)
		execute.BackgroundTransparency = 1
		execute.Size = UDim2.new(0.5,0,0,20)
		execute.Position = UDim2.new(0,0,1,-20)
		execute.Text = "Execute"
		execute.TextColor3 = Color3.new(1,1,1)
		
		if env.loadstring then
			execute.TextColor3 = Color3.new(1,1,1)
			execute.Interactable = true
		else
			execute.TextColor3 = Color3.new(0.5,0.5,0.5)
			execute.Interactable = false
		end

		safeConnect(execute.MouseButton1Click, function()
			local source = codeFrame:GetText()
			if env.loadstring then
				local fn = env.loadstring(source)
				if type(fn) == "function" then
					fn()
				end
			end
		end)

		clear = Instance.new("TextButton",window.GuiElems.Content)
		clear.BackgroundTransparency = 1
		clear.Size = UDim2.new(0.5,0,0,20)
		clear.Position = UDim2.new(0.5,0,1,-20)
		clear.Text = "Clear"
		clear.TextColor3 = Color3.new(1,1,1)

		safeConnect(clear.MouseButton1Click, function()
			codeFrame:SetText("")
		end)

		ScriptViewer.ApplyTheme = function()
			local t = Settings and Settings.Theme
			if not t then return end
			if ScriptViewer.Window and ScriptViewer.Window.ApplyTheme then
				ScriptViewer.Window:ApplyTheme()
			end
			if codeFrame and codeFrame.Frame then
				codeFrame:ApplyTheme()
				codeFrame:MakeRichTemplates()
				table.clear(codeFrame.ColoredLines)
				codeFrame:Refresh()
			end
			if textSizeFrame then
				textSizeFrame.BackgroundColor3 = t.TextBox or textSizeFrame.BackgroundColor3
			end
		end
	end

	ScriptViewer.RefreshCurrentView = function()
		if ScriptViewer.CurrentScript then
			ScriptViewer.ViewScript(ScriptViewer.CurrentScript)
		elseif ScriptViewer.ApplyTheme then
			ScriptViewer.ApplyTheme()
		end
	end
	
	ScriptViewer.ViewScript = function(scr)
		ScriptViewer.CurrentScript = scr
		local oldtick = tick()
		local s,source,decompileErr = pcall(env.decompile or function() end,scr)
		local showMoreInfo = not (Settings and Settings.ScriptViewer and Settings.ScriptViewer.ShowMoreInfo == false)

		if window then window:SetTitle("Script Viewer") end

		if not dumpbtn then
			dumpbtn = Instance.new("TextButton",window.GuiElems.Content)
			dumpbtn.BackgroundTransparency = 1
			dumpbtn.Position = UDim2.new(0.70,0,0,0)
			dumpbtn.Size = UDim2.new(0.21,0,0,20)
			dumpbtn.Text = "Dump Functions"
			dumpbtn.TextColor3 = Color3.new(0.5,0.5,0.5)
			dumpbtn.Visible = false -- hidden until viewing a script

			safeConnect(dumpbtn.MouseButton1Click, function()
				if PreviousScr ~= nil then
					pcall(ScriptViewer.DumpFunctions, PreviousScr)
				end
			end)
		end
		dumpbtn.Visible = true
		if dumpScriptBtn then dumpScriptBtn.Visible = true end
		if dumpBytecodeBtn then dumpBytecodeBtn.Visible = true end
		if searchBoxView and searchBoxView.Gui then
			searchBoxView.Gui.Visible = true
		elseif searchBox then
			searchBox.Visible = true
		end
		if searchButton then searchButton.Visible = true end
		setButtonEnabled(dumpbtn, env.getgc ~= nil and env.getupvalues ~= nil and env.getconstants ~= nil)
		setButtonEnabled(dumpBytecodeBtn, PreviousScr ~= nil and env.getscriptbytecode ~= nil)
		setButtonEnabled(searchButton, PreviousScr ~= nil and env.getgc ~= nil and env.getupvalues ~= nil and env.getconstants ~= nil)
		if dumpScriptBtn then
			setButtonEnabled(dumpScriptBtn, env.writefile ~= nil or env.setclipboard ~= nil)
		end

		if not s or not source then
			PreviousScr = nil
			setButtonEnabled(dumpbtn, false)
			setButtonEnabled(dumpBytecodeBtn, false)
			setButtonEnabled(searchButton, false)
			local decompileFailReason
			if not s then
				decompileFailReason = tostring(source)
			elseif decompileErr then
				decompileFailReason = tostring(decompileErr)
			end
			source = "-- Unable to view source.\n"
			if showMoreInfo then
				source = source .. "-- Script Path: "..getPath(scr).."\n"
				local isViableScript = env.isViableDecompileScript and env.isViableDecompileScript(scr)
				if not isViableScript then
					source = source .. "-- Reason: The script is not running on client. (attempt to decompile ServerScript or 'Script' with RunContext Server)\n"
				elseif not canDecompile() then
					source = source .. "-- Reason: Your executor does not support decompiler. (missing 'decompile' function and 'getscriptbytecode' function as fallback)\n"
				elseif decompileFailReason and decompileFailReason ~= "" then
					source = source .. "-- Reason: "..decompileFailReason.."\n"
				else
					source = source .. "-- Reason: Unknown Error.\n"
				end
				source = source .. "-- Executor: "..executorName.." ("..executorVersion..")"
			end
		else
			PreviousScr = scr
			setButtonEnabled(dumpbtn, env.getgc ~= nil and env.getupvalues ~= nil and env.getconstants ~= nil)
			setButtonEnabled(dumpBytecodeBtn, env.getscriptbytecode ~= nil)
			setButtonEnabled(searchButton, env.getgc ~= nil and env.getupvalues ~= nil and env.getconstants ~= nil)

			local decompiled = source

			source = "-- Script Path: "..getPath(scr).."\n"
			if showMoreInfo then
				source = source .. "-- Took "..tostring(math.floor( (tick() - oldtick) * 100) / 100).."s to decompile.\n"
				source = source .. "-- Executor: "..executorName.." ("..executorVersion..")\n\n"
			end

			source = source .. decompiled

			oldtick = nil
			decompiled = nil
		end

		codeFrame:SetText(source)
		if window then window:SetTitle("Script Viewer") end
		window:Show()
	end

	return ScriptViewer
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
