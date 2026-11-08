local Main, Lib, Apps, Settings, service, create
local task = task

local function initDeps(data)
	Main, Lib, Apps, Settings = data.Main, data.Lib, data.Apps, data.Settings
	service, create = data.service, data.createSimple
	task = Main.Tasks or task
end

local function main()
	local Caller = {}
	local methods = {
		RemoteEvent = "FireServer", UnreliableRemoteEvent = "FireServer",
		RemoteFunction = "InvokeServer", BindableEvent = "Fire", BindableFunction = "Invoke",
	}
	local kinds = {"String", "Number", "Boolean", "Table", "Nil", "Instance", "Vector2", "Vector3", "CFrame", "Color3", "EnumItem"}
	local hints = {
		String = "Text is sent exactly as entered, without adding quotes.",
		Number = "Example: 25, -3.5 or 1e3",
		Boolean = "true or false", Table = 'Example: {name = "Test", 25, active = true} or JSON',
		Nil = "Sends nil in this argument slot.", Instance = 'workspace.Part or game:GetService("Players").LocalPlayer',
		Vector2 = "x, y", Vector3 = "x, y, z", CFrame = "x, y, z or CFrame.new(...)",
		Color3 = "r, g, b (0-255) or Color3.new(r, g, b)", EnumItem = "Enum.Material.Plastic",
	}
	local defaults = {String = "", Number = "0", Boolean = "true", Table = "{}", Nil = "", Instance = "workspace", Vector2 = "0, 0", Vector3 = "0, 0, 0", CFrame = "0, 0, 0", Color3 = "255, 255, 255", EnumItem = "Enum.Material.Plastic"}
	local ctors = {
		["Vector2.new"] = Vector2.new, ["Vector3.new"] = Vector3.new,
		["CFrame.new"] = CFrame.new, ["CFrame.Angles"] = CFrame.Angles,
		["Color3.new"] = Color3.new, ["Color3.fromRGB"] = Color3.fromRGB,
		["Color3.fromHex"] = Color3.fromHex,
	}
	local win, list, types, input, hint, status, target, info, fire, copy
	local rows, pool = {}, {}
	local selected, syncing, busy, serial = 0, false, false, 0
	local worker, timer, menu, menuObj

	local function finite(n)
		return type(n) == "number" and n == n and math.abs(n) < math.huge
	end

	local function literal(src)
		assert(#src <= 32768, "Value is too long (maximum 32768 characters)")
		local pos, steps = 1, 0
		local value
		local function skip()
			local _, last = src:find("^%s*", pos)
			pos = (last or pos - 1) + 1
		end
		local function take(mark)
			skip()
			if src:sub(pos, pos + #mark - 1) == mark then pos += #mark return true end
			return false
		end
		local function need(mark)
			assert(take(mark), "Expected '" .. mark .. "' at character " .. pos)
		end
		local function ident()
			skip()
			local word = src:match("^[_%a][_%w]*", pos)
			if word then pos += #word end
			return word
		end
		local function quoted()
			local quote = src:sub(pos, pos)
			pos += 1
			local out = {}
			local escapes = {n = "\n", r = "\r", t = "\t", b = "\b", f = "\f", v = "\v", a = "\a"}
			while pos <= #src do
				local ch = src:sub(pos, pos)
				pos += 1
				if ch == quote then return table.concat(out) end
				if ch == "\\" then
					ch = src:sub(pos, pos)
					pos += 1
					if ch == "z" then
						skip()
						ch = ""
					elseif ch == "x" then
						local hex = src:sub(pos, pos + 1)
						assert(hex:match("^%x%x$"), "Invalid hexadecimal escape")
						ch = string.char(tonumber(hex, 16))
						pos += 2
					elseif ch:match("%d") then
						local num = src:match("^%d%d?%d?", pos - 1)
						assert(tonumber(num) <= 255, "String escape exceeds 255")
						pos += #num - 1
						ch = string.char(tonumber(num))
					elseif escapes[ch] then ch = escapes[ch]
					else assert(ch == "\\" or ch == '"' or ch == "'" or ch == "\n", "Invalid string escape") end
				end
				out[#out + 1] = ch
			end
			error("Unclosed string", 0)
		end
		local function args(depth)
			need("(")
			local out = {n = 0}
			if not take(")") then
				repeat
					assert(out.n < 12, "Too many constructor arguments")
					out.n += 1
					out[out.n] = value(depth + 1)
				until not take(",")
				need(")")
			end
			return out
		end
		value = function(depth)
			steps += 1
			assert(depth <= 20 and steps <= 4096, "Value is too deeply nested or too large")
			skip()
			local ch = src:sub(pos, pos)
			if ch == '"' or ch == "'" then return quoted() end
			if take("{") then
				local out, index = {}, 1
				if take("}") then return out end
				repeat
					local key, item
					if take("[") then
						key = value(depth + 1)
						assert(key ~= nil and (type(key) ~= "number" or finite(key)), "Invalid table key")
						need("]") need("=")
						item = value(depth + 1)
					else
						local saved = pos
						local word = ident()
						if word and take("=") then
							key, item = word, value(depth + 1)
						else
							pos = saved
							key, item = index, value(depth + 1)
							index += 1
						end
					end
					out[key] = item
					if take("}") then return out end
					assert(take(",") or take(";"), "Expected ',' or '}' at character " .. pos)
				until take("}")
				return out
			end
			local num = src:match("^[+-]?0[xX]%x+", pos) or src:match("^[+-]?%d+%.?%d*[eE][+-]?%d+", pos) or src:match("^[+-]?%.%d+[eE][+-]?%d+", pos) or src:match("^[+-]?%d+%.?%d*", pos) or src:match("^[+-]?%.%d+", pos)
			if num then
				pos += #num
				local n = tonumber(num)
				assert(finite(n), "Expected a finite number")
				return n
			end
			local word = ident()
			if word == "true" then return true end
			if word == "false" then return false end
			if word == "nil" then return nil end
			assert(word, "Expected a value at character " .. pos)
			if word == "Enum" then
				need(".")
				local enum = ident()
				need(".")
				local item = ident()
				assert(enum and item, "Expected Enum.Type.Item")
				return Enum[enum][item]
			end
			if word == "Vector2" or word == "Vector3" or word == "Color3" or word == "CFrame" then
				need(".")
				local ctor = ctors[word .. "." .. tostring(ident())]
				assert(ctor, "Unsupported constructor")
				local vals = args(depth)
				return ctor(table.unpack(vals, 1, vals.n))
			end
			local obj
			if word == "game" then obj = game
			elseif word == "workspace" then obj = service.Workspace
			elseif word == "LocalPlayer" then obj = service.Players.LocalPlayer end
			assert(obj, "Unknown value '" .. word .. "'")
			while true do
				local key
				if take(".") then
					key = ident()
					assert(key, "Expected an Instance name")
				elseif take("[") then
					key = value(depth + 1)
					assert(type(key) == "string", "Instance names must be strings")
					need("]")
				elseif take(":") then
					local method = ident()
					assert(method == "GetService" or method == "FindFirstChild" or method == "WaitForChild", "Use GetService or FindFirstChild in paths")
					local vals = args(depth)
					assert(vals.n == 1 and type(vals[1]) == "string", "Expected one Instance name")
					if method == "GetService" then
						assert(obj == game, "GetService must be called on game")
						obj = game:GetService(vals[1])
					else obj = obj:FindFirstChild(vals[1]) end
					assert(typeof(obj) == "Instance", "Instance was not found")
				else break end
				if key then
					obj = obj[key]
					assert(typeof(obj) == "Instance", "Path must point to an Instance")
				end
			end
			return obj
		end
		local out = value(0)
		skip()
		assert(pos > #src, "Unexpected text at character " .. pos)
		return out
	end

	Caller.Parse = function(kind, text)
		return pcall(function()
			assert(type(text) == "string" and #text <= 32768, "Value is too long")
			if kind == "String" then return text end
			if kind == "Nil" then return nil end
			if kind == "Number" then
				local n = tonumber(text)
				assert(finite(n), "Enter a finite number")
				return n
			end
			if kind == "Boolean" then
				local str = text:match("^%s*(.-)%s*$"):lower()
				assert(str == "true" or str == "false", "Enter true or false")
				return str == "true"
			end
			if kind == "Table" then
				local ok, out = pcall(service.HttpService.JSONDecode, service.HttpService, text)
				if ok and type(out) == "table" then return out end
			elseif kind == "Vector2" or kind == "Vector3" or kind == "CFrame" or kind == "Color3" then
				if not text:match("^%s*" .. kind .. "%.") then
					text = kind .. (kind == "Color3" and ".fromRGB(" or ".new(") .. text .. ")"
				end
			end
			local out = literal(text)
			local expect = kind == "Table" and "table" or kind
			assert(typeof(out) == expect, "Expected " .. kind)
			return out
		end)
	end

	Caller.Pack = function(items)
		local out = {n = #items}
		for i, row in items do
			local ok, val = Caller.Parse(row.Kind, row.Text)
			if not ok then return nil, "Argument " .. i .. ": " .. tostring(val) end
			out[i] = val
		end
		return out
	end

	local function encode(val, depth)
		depth = depth or 0
		assert(depth <= 20, "Value is too deeply nested")
		local kind = typeof(val)
		if kind == "nil" then return "nil" end
		if kind == "string" then return string.format("%q", val) end
		if kind == "number" or kind == "boolean" then return tostring(val) end
		if kind == "EnumItem" then return tostring(val) end
		if kind == "Instance" then return Apps.Explorer.GetInstancePath(val) end
		if kind == "Vector2" then return "Vector2.new(" .. val.X .. ", " .. val.Y .. ")" end
		if kind == "Vector3" then return "Vector3.new(" .. val.X .. ", " .. val.Y .. ", " .. val.Z .. ")" end
		if kind == "Color3" then return "Color3.new(" .. val.R .. ", " .. val.G .. ", " .. val.B .. ")" end
		if kind == "CFrame" then return "CFrame.new(" .. table.concat({val:GetComponents()}, ", ") .. ")" end
		if kind == "table" then
			local parts = {}
			for key, item in val do parts[#parts + 1] = "[" .. encode(key, depth + 1) .. "] = " .. encode(item, depth + 1) end
			table.sort(parts)
			return "{" .. table.concat(parts, ", ") .. "}"
		end
		error("Cannot copy " .. kind, 0)
	end

	Caller.Code = function(obj, items)
		local args, err = Caller.Pack(items)
		if not args then return nil, err end
		local ok, code = pcall(function()
			local method = methods[obj.ClassName]
			assert(method, "Select a remote or bindable")
			local parts = {}
			for i = 1, args.n do parts[i] = encode(args[i]) end
			local prefix = method == "InvokeServer" or method == "Invoke"
			return "local remote = " .. Apps.Explorer.GetInstancePath(obj) .. "\n" .. (prefix and "return " or "") .. "remote:" .. method .. "(" .. table.concat(parts, ", ") .. ")"
		end)
		if ok then return code end
		return nil, tostring(code)
	end

	local function say(text, bad)
		if status then
			status.Text = text
			Lib.BindTheme(status, {TextColor3 = bad and "Important" or "Text"})
		end
	end

	local function cancel()
		serial += 1
		for _, thread in {worker, timer} do if thread then pcall(task.cancel, thread) end end
		worker, timer, busy = nil, nil, false
		if fire then fire.Text = target and methods[target.ClassName] or "Fire" end
	end

	local refresh
	local function pick(index)
		selected = index
		local row = rows[index]
		syncing = true
		types:SetSelected(row and row.Kind or "String")
		input.Text = row and row.Text or ""
		input.TextEditable = row ~= nil and row.Kind ~= "Nil"
		hint.Text = row and hints[row.Kind] or "Add an argument, or fire with no arguments."
		syncing = false
		refresh()
	end

	refresh = function()
		for i = 1, #rows do
			if not pool[i] then
				local btn = create("TextButton", {
					Name = "Argument" .. i, Parent = list, AutoButtonColor = false, BorderSizePixel = 0,
					Size = UDim2.new(1, -6, 0, 28), Position = UDim2.fromOffset(0, (i - 1) * 30),
					Font = Lib.GetUIFont(), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				Main.Connect(btn.MouseButton1Click, function() if rows[i] then pick(i) end end)
				pool[i] = btn
			end
		end
		for i, btn in pool do
			local row = rows[i]
			btn.Visible = row ~= nil
			if row then
				btn.Text = "  " .. i .. "   " .. row.Kind .. "   " .. row.Text:gsub("%s+", " "):sub(1, 160)
				Lib.BindTheme(btn, {BackgroundColor3 = i == selected and "ListSelection" or "Main2", TextColor3 = "Text"})
			end
		end
		list.CanvasSize = UDim2.fromOffset(0, #rows * 30)
		if target then info.Text = target.ClassName .. "  /  " .. methods[target.ClassName] .. "  /  " .. #rows .. " arguments" end
	end

	local function add(kind)
		if #rows >= 64 then say("Maximum 64 arguments.", true) return end
		kind = kind or "String"
		rows[#rows + 1] = {Kind = kind, Text = defaults[kind] or ""}
		pick(#rows)
		list.CanvasPosition = Vector2.new(0, math.max(0, #rows * 30 - list.AbsoluteSize.Y))
	end

	Caller.Send = function()
		if busy then say("Waiting for a reply. Close the window to cancel waiting.", true) return false end
		if not target then say("Select a remote or bindable first.", true) return false end
		local args, err = Caller.Pack(rows)
		if not args then say(err, true) return false end
		local obj, method = target, methods[target.ClassName]
		serial += 1
		local ticket = serial
		busy = true
		fire.Text = "Waiting..."
		say("Calling " .. method .. "...")
		timer = task.delay(15, function()
			if ticket ~= serial then return end
			timer = nil
			cancel()
			say("No reply after 15 seconds. You can try again.", true)
		end)
		worker = task.spawn(function()
			local out = table.pack(pcall(function() return obj[method](obj, table.unpack(args, 1, args.n)) end))
			if ticket ~= serial then return end
			if timer then pcall(task.cancel, timer) timer = nil end
			worker, busy = nil, false
			fire.Text = method
			if not out[1] then say(tostring(out[2]):sub(1, 2000), true) return end
			if method == "InvokeServer" or method == "Invoke" then
				local parts = {}
				for i = 2, math.min(out.n, 9) do
					local val = out[i]
					parts[#parts + 1] = typeof(val) == "table" and "<table>" or tostring(val):sub(1, 200)
				end
				say("Returned " .. (out.n - 1) .. " values: " .. table.concat(parts, ", "))
			else say("Sent " .. args.n .. " arguments with " .. method .. ".") end
		end)
		if not busy then worker = nil end
		return true
	end

	local function build()
		win = Lib.Window.new()
		Caller.Window = win
		win.Alignable, win.RestoreLastSide = false, false
		win.MinX, win.MinY = 320, 240
		win:SetTitle("Fire / Invoke Remote")
		win:SetSize(Lib.FitSize(560, 510))
		local outer = create("ScrollingFrame", {Name = "RemoteCallerScroll", Parent = win.ContentPane, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y})
		local pane = create("Frame", {Name = "RemoteCallerBody", Parent = outer, BackgroundTransparency = 1, Size = UDim2.new(1, -4, 1, 0)})
		create("UISizeConstraint", {Parent = pane, MinSize = Vector2.new(0, 420)})
		local function label(name, y, height)
			return create("TextLabel", {Name = name, Parent = pane, BackgroundTransparency = 1, Font = Lib.GetUIFont(), TextColor3 = Settings.Theme.Text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, y < 0 and 1 or 0, y), Size = UDim2.new(1, -16, 0, height), Text = ""})
		end
		target = nil
		info = label("Method", 30, 18)
		Caller.Path = label("RemotePath", 6, 20)
		Caller.Path.TextTruncate = Enum.TextTruncate.AtEnd
		list = create("ScrollingFrame", {Name = "Arguments", Parent = pane, BackgroundColor3 = Settings.Theme.TextBox, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 56), Size = UDim2.new(1, -16, 1, -316), ScrollBarThickness = 5, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y})
		local function button(name, text, x, width, y, callback)
			local btn = Lib.Button.new()
			btn.Gui.Name, btn.Text = name, text
			btn.Position, btn.Size = UDim2.new(x, 8, 1, y), UDim2.new(width, -10, 0, 26)
			btn.Gui.Parent = pane
			Main.Connect(btn.OnClick, callback)
			return btn
		end
		button("AddArgument", "+ Add", 0, .2, -252, function() add(types.Selected) end)
		button("RemoveArgument", "Remove", .2, .2, -252, function()
			if rows[selected] then table.remove(rows, selected) pick(math.min(selected, #rows)) end
		end)
		button("MoveUp", "Up", .4, .2, -252, function()
			if selected > 1 then rows[selected], rows[selected - 1] = rows[selected - 1], rows[selected] pick(selected - 1) end
		end)
		button("MoveDown", "Down", .6, .2, -252, function()
			if selected > 0 and selected < #rows then rows[selected], rows[selected + 1] = rows[selected + 1], rows[selected] pick(selected + 1) end
		end)
		button("ClearArguments", "Clear", .8, .2, -252, function() table.clear(rows) pick(0) say("No arguments.") end)
		local title = label("ArgumentType", -218, 26)
		title.Text, title.Size = "Type", UDim2.fromOffset(60, 26)
		types = Lib.DropDown.new()
		types.Gui.Name = "ArgumentTypePicker"
		types.CanBeEmpty = false
		types:SetOptions(kinds)
		types.Position, types.Size = UDim2.new(0, 68, 1, -218), UDim2.new(1, -76, 0, 26)
		types.Gui.Parent = pane
		Main.Connect(types.OnSelect, function(kind)
			if syncing then return end
			if rows[selected] then rows[selected].Kind = kind rows[selected].Text = defaults[kind] end
			pick(selected)
		end)
		hint = label("ValueHint", -184, 18)
		hint.TextTruncate = Enum.TextTruncate.AtEnd
		local scroller = create("ScrollingFrame", {Name = "ValueScroll", Parent = pane, BackgroundColor3 = Settings.Theme.TextBox, BorderColor3 = Settings.Theme.Outline3, Position = UDim2.new(0, 8, 1, -162), Size = UDim2.new(1, -16, 0, 68), ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y})
		input = create("TextBox", {Name = "ArgumentValue", Parent = scroller, BackgroundTransparency = 1, ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, Font = Enum.Font.Code, TextSize = 14, TextColor3 = Settings.Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -12, 0, 62), AutomaticSize = Enum.AutomaticSize.Y, Text = ""})
		Main.Connect(input:GetPropertyChangedSignal("Text"), function()
			if not syncing and rows[selected] then rows[selected].Text = input.Text refresh() end
		end)
		status = label("CallStatus", -86, 44)
		status.TextWrapped, status.TextYAlignment = true, Enum.TextYAlignment.Top
		status.TextTruncate = Enum.TextTruncate.AtEnd
		fire = button("FireRemote", "Fire", 0, .5, -34, Caller.Send)
		copy = button("CopyCall", "Copy Code", .5, .5, -34, function()
			if not target then return end
			local code, err = Caller.Code(target, rows)
			if not code then say(err, true) return end
			local ok, why = pcall(function()
				assert(type(setclipboard) == "function", "Clipboard is unavailable")
				setclipboard(code)
			end)
			say(ok and "Copied the call to your clipboard." or tostring(why), not ok)
		end)
		Main.Connect(win.OnDeactivate, function()
			cancel()
			target = nil
			if types.Context.CloseEvent then types.Context.CloseEvent:Disconnect() end
			types.Context:Hide()
		end)
		Caller.Gui = {List = list, Type = types, Input = input, Status = status, Fire = fire, Copy = copy}
	end

	Caller.Open = function(obj, preset)
		assert(typeof(obj) == "Instance" and methods[obj.ClassName], "Select a remote or bindable")
		if not win then build() end
		cancel()
		target = obj
		Caller.Path.Text = Apps.Explorer.GetInstancePath(obj)
		table.clear(rows)
		if preset and defaults[preset] ~= nil then add(preset) else pick(0) end
		fire.Text = methods[obj.ClassName]
		say("Ready. Review the arguments, then click " .. methods[obj.ClassName] .. ".")
		win:ShowAndFocus()
		return win
	end

	Caller.ShowMenu = function(obj, x, y)
		menuObj = obj
		if not menu then
			menu = Lib.ContextMenu.new()
			menu.Iconless, menu.Width, menu.MaxHeight = true, 200, 300
			local function choose(kind)
				local obj = menuObj
				menuObj = nil
				if menu.CloseEvent then menu.CloseEvent:Disconnect() end
				Caller.Open(obj, kind)
			end
			menu:Add({Name = "No Arguments", OnClick = function() choose() end})
			for _, kind in kinds do menu:Add({Name = kind, OnClick = function() choose(kind) end}) end
		end
		menu:Show(x, y)
	end

	Caller.GetRows = function() return rows end
	Caller.GetTarget = function() return target end
	Caller.IsBusy = function() return busy end
	Caller.Destroy = function()
		cancel()
		target, menuObj = nil, nil
		if win then win:Destroy() win = nil end
		for _, ctx in {menu, types and types.Context} do
			if ctx then
				if ctx.CloseEvent then ctx.CloseEvent:Disconnect() end
				ctx.Gui:Destroy()
			end
		end
		if types then types.OnSelect:Destroy() end
		table.clear(rows)
		table.clear(pool)
	end

	return Caller
end

return {InitDeps = initDeps, Main = main}

