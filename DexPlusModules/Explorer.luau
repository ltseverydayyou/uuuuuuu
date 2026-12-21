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

local __NAUIProtector = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {};
	local sharedEnv = rawget(_G, "shared");
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_ui_protector");
		if type(cached) == "table" then
			return cached;
		end;
	end;
	local loader = loadstring or load;
	if type(loader) ~= "function" then
		return nil;
	end;
	local okSource, source = pcall(function()
		return game:HttpGet("https://ltseverydayyou.github.io/UIprotector.luau");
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
local __NAOriginalGetHui = gethui;
local gethui = function()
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
local function __NAProtectUI(gui, options)
	if __NAUIProtector and type(__NAUIProtector.protectUI) == "function" then
		local ok, protected = pcall(__NAUIProtector.protectUI, gui, options);
		if ok and protected then
			return protected;
		end;
	end;
	return nil;
end;
--[[
	Explorer App Module
	
	The main explorer interface
]]

-- Common Locals
local Main,Lib,Apps,Settings -- Main Containers
local Explorer, Properties, ScriptViewer, ModelViewer, Notebook -- Major Apps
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
	ModelViewer = Apps.ModelViewer
	Notebook = Apps.Notebook
end

local function trackConn(conn)
	if Main and Main.TrackConn then
		return Main.TrackConn(conn)
	end
	return conn
end
local function main()
	local Explorer = {}
	local tree,listEntries,explorerOrders,searchResults,specResults = {},{},{},{},{}
	local expanded
	local entryTemplate,treeFrame,toolBar,descendantAddedCon,descendantRemovingCon,itemChangedCon
	local ffa = game.FindFirstAncestorWhichIsA
	local function pruneRefs(objs)
		local size = #objs
		local count = 0
		for i = 1, size do
			local obj = objs[i]
			if obj.ClassName ~= "NetworkClient" then
				count += 1
				objs[count] = obj
			end
		end
		for i = count + 1, size do objs[i] = nil end
		return objs
	end
	local function queryDescendants(root)
		if not root or root.ClassName == "NetworkClient" then return {} end
		local okQuery, result = pcall(function()
			return root:QueryDescendants("Instance")
		end)
		if okQuery and type(result) == "table" then
			return pruneRefs(result)
		end
		local okFallback, fallback = pcall(function()
			return root:GetDescendants()
		end)
		if okFallback and type(fallback) == "table" then
			return pruneRefs(fallback)
		end
		return {}
	end
	local getDescendants = queryDescendants
	local getTextSize = service.TextService.GetTextSize
	local updateDebounce,refreshDebounce = false,false
	local scrollQueued = false
	local rowClasses = {}
	local rowIconStyle
	local searchRun,searchEdit = 0,0
	local searchPending
	local initialPending
	local nilNode = {Obj = Main.TrackResource(Instance.new("Folder"))}
	local pinnedNode = {Obj = Main.TrackResource(Instance.new("Folder"))}
	local idCounter = 0
	local scrollV,scrollH,clipboard
	local renameBox,renamingNode,searchFunc,shortcutInputCon
	local sortingEnabled,autoUpdateSearch
	local table,math = table,math
	local nilMap,nilCons = {},{}
	local dirty = {}
	local pinnedObjects,pinnedMap,pinnedNodeMap = {},{},{}
	local stickyHeader
	local allowFrozenNilSnapshotAdd = false
	local function connectSignal(signal, func)
		return Main.Connect(signal, func)
	end
	local addObject,removeObject,moveObject = nil,nil,nil

	local iconData
	local remote_blocklist = {} -- list of remotes beng blocked, k = the remote instance, v = their old function :3
	local remote_block_hooked = false
	nodes = nodes or {}

	local function isNilInstancesEnabled()
		return Settings and Settings.Explorer and Settings.Explorer.ShowNilInstances == true and env.getnilinstances ~= nil
	end

	local function isNilSearchEnabled()
		return isNilInstancesEnabled() and Settings.Explorer.SearchNilInstances == true
	end

	local function isNilFreezeEnabled()
		return isNilInstancesEnabled() and Settings.Explorer.FreezeNilInstances == true
	end

	local function freezeExplorerUpdates()
		local explorerSettings = Settings and Settings.Explorer
		if not explorerSettings then return end

		explorerSettings.AutoUpdateMode = 3
		if Explorer and Explorer.SetupConnections then
			task.defer(Explorer.SetupConnections)
		end
	end

	local function shouldFreezeNilObject()
		return isNilFreezeEnabled() and not allowFrozenNilSnapshotAdd
	end

	local function disconnectNilCons()
		for _, cons in next,nilCons do
			if cons[1] then cons[1]:Disconnect() end
			if cons[2] then cons[2]:Disconnect() end
		end
		table.clear(nilCons)
	end

	local function isPinnedEnabled()
		return Settings and Settings.Explorer and Settings.Explorer.PinnedObjects ~= false
	end

	local function rebuildPinnedNodes()
		for i = #pinnedNode, 1, -1 do pinnedNode[i] = nil end
		if not isPinnedEnabled() then
			return
		end

		local nextPinned = {}
		local nextMap = {}
		local nextNodeMap = {}
		for _, obj in pinnedObjects do
			local okParent, parent = pcall(function()
				return obj.Parent
			end)
			if okParent and parent ~= nil then
				local node = pinnedNodeMap[obj] or {
					Obj = obj,
					Parent = pinnedNode,
					PinnedProxy = true,
				}
				node.Parent = pinnedNode
				node.Obj = obj
				node.PinnedProxy = true
				nextPinned[#nextPinned + 1] = obj
				nextMap[obj] = true
				nextNodeMap[obj] = node
				pinnedNode[#pinnedNode + 1] = node
			end
		end
		pinnedObjects = nextPinned
		pinnedMap = nextMap
		pinnedNodeMap = nextNodeMap
	end

	local function shouldFreezeForObject(obj)
		local explorerSettings = Settings and Settings.Explorer
		if not explorerSettings or explorerSettings.FreezeSearchEnabled ~= true then
			return false
		end

		local term = tostring(explorerSettings.FreezeSearchTerm or ""):lower()
		if term == "" then
			return false
		end

		local okName, name = pcall(function()
			return obj.Name
		end)
		if okName and tostring(name):lower():find(term, 1, true) then
			return true
		end

		if explorerSettings.FreezeSearchClassName == true then
			local okClass, className = pcall(function()
				return obj.ClassName
			end)
			if okClass and tostring(className):lower():find(term, 1, true) then
				return true
			end
		end

		return false
	end

	addObject = function(root)
		if root.ClassName == "NetworkClient" or nodes[root] then return end
		if shouldFreezeForObject(root) then
			freezeExplorerUpdates()
			return
		end

		local isNil = false
		local rootParObj = ffa(root,"Instance")
		local par = nodes[rootParObj]

		-- Nil Handling
		if not par then
			if nilMap[root] then
				nilCons[root] = nilCons[root] or {
					connectSignal(root.ChildAdded,addObject),
					connectSignal(root.AncestryChanged,moveObject),
				}
				par = nilNode
				isNil = true
			else
				if initialPending then initialPending[root] = true end
				return
			end
		elseif nilMap[rootParObj] or par == nilNode then
			nilMap[root] = true
			nilCons[root] = nilCons[root] or {
				connectSignal(root.ChildAdded,addObject),
				connectSignal(root.AncestryChanged,moveObject),
			}
			isNil = true
		end

		if isNil and shouldFreezeNilObject() then
			freezeExplorerUpdates()
			return
		end

		local newNode = {Obj = root, Parent = par}
		nodes[root] = newNode

		-- Automatic sorting if expanded
		if sortingEnabled and expanded[par] and par.Sorted then
			local left,right = 1,#par
			local floor = math.floor
			local sorter = Explorer.NodeSorter
			local pos = (right == 0 and 1)

			if not pos then
				while true do
					if left >= right then
						if sorter(newNode,par[left]) then
							pos = left
						else
							pos = left+1
						end
						break
					end

					local mid = floor((left+right)/2)
					if sorter(newNode,par[mid]) then
						right = mid-1
					else
						left = mid+1
					end
				end
			end

			table.insert(par,pos,newNode)
		else
			par[#par+1] = newNode
			par.Sorted = nil
		end

		local insts = getDescendants(root)
		for i = 1,#insts do
			local obj = insts[i]
			if nodes[obj] then continue end -- Deferred

			local par = nodes[ffa(obj,"Instance")]
			if not par then continue end
			local newNode = {Obj = obj, Parent = par}
			nodes[obj] = newNode
			par[#par+1] = newNode

			-- Nil Handling
			if isNil then
				nilMap[obj] = true
				nilCons[obj] = nilCons[obj] or {
					connectSignal(obj.ChildAdded,addObject),
					connectSignal(obj.AncestryChanged,moveObject),
				}
			end
		end

		if autoUpdateSearch then
			if searchPending then searchPending[#searchPending + 1] = newNode end
			if searchFunc then searchFunc({newNode}) end
		end

		local autoUpdateMode = tonumber(Settings.Explorer.AutoUpdateMode) or 0
		if autoUpdateMode < 1 and not updateDebounce and Explorer.IsNodeVisible(par) then
			if expanded[par] then
				Explorer.PerformUpdate()
			elseif not refreshDebounce then
				Explorer.PerformRefresh()
			end
		end
	end

	removeObject = function(root)
		local node = nodes[root]
		if not node then return end

		-- Nil Handling
		if nilMap[node.Obj] then
			moveObject(node.Obj)
			return
		end

		local par = node.Parent
		if par then
			par.HasDel = true
			dirty[par] = true
		end

		local function recur(root)
			for i = 1,#root do
				local node = root[i]
				if not node.Del then
					nodes[node.Obj] = nil
					node.Del = true
					searchResults[node] = nil
					Explorer.Expanded[node] = nil
					Explorer.SearchExpanded[node] = nil
					if #node > 0 then recur(node) end
				end
			end
		end
		recur(node)
		node.Del = true
		searchResults[node] = nil
		Explorer.Expanded[node] = nil
		Explorer.SearchExpanded[node] = nil
		nodes[root] = nil

		local autoUpdateMode = tonumber(Settings.Explorer.AutoUpdateMode) or 0
		if autoUpdateMode < 1 and par and not updateDebounce and Explorer.IsNodeVisible(par) then
			if expanded[par] then
				Explorer.PerformUpdate()
			elseif not refreshDebounce then
				Explorer.PerformRefresh()
			end
		end
	end

	moveObject = function(obj)
		local node = nodes[obj]
		if not node then return end

		local oldPar = node.Parent
		local newPar = nodes[ffa(obj,"Instance")]
		if oldPar == newPar then return end

		-- Nil Handling
		if not newPar then
			if nilMap[obj] then
				newPar = nilNode
			else
				if initialPending then initialPending[obj] = true end
				return
			end
		elseif nilMap[newPar.Obj] or newPar == nilNode then
			nilMap[obj] = true
			nilCons[obj] = nilCons[obj] or {
				connectSignal(obj.ChildAdded,addObject),
				connectSignal(obj.AncestryChanged,moveObject),
			}
		end

		if oldPar then
			local parPos = table.find(oldPar,node)
			if parPos then table.remove(oldPar,parPos) end
		end

		node.Id = nil
		node.Parent = newPar

		if sortingEnabled and expanded[newPar] and newPar.Sorted then
			local left,right = 1,#newPar
			local floor = math.floor
			local sorter = Explorer.NodeSorter
			local pos = (right == 0 and 1)

			if not pos then
				while true do
					if left >= right then
						if sorter(node,newPar[left]) then
							pos = left
						else
							pos = left+1
						end
						break
					end

					local mid = floor((left+right)/2)
					if sorter(node,newPar[mid]) then
						right = mid-1
					else
						left = mid+1
					end
				end
			end

			table.insert(newPar,pos,node)
		else
			newPar[#newPar+1] = node
			newPar.Sorted = nil
		end

		if searchFunc and searchResults[node] then
			local currentNode = node.Parent
			while currentNode and (not searchResults[currentNode] or expanded[currentNode] == 0) do
				expanded[currentNode] = true
				searchResults[currentNode] = true
				currentNode = currentNode.Parent
			end
		end

		local autoUpdateMode = tonumber(Settings.Explorer.AutoUpdateMode) or 0
		if autoUpdateMode < 1 and not updateDebounce and (Explorer.IsNodeVisible(newPar) or Explorer.IsNodeVisible(oldPar)) then
			if expanded[newPar] or expanded[oldPar] then
				Explorer.PerformUpdate()
			elseif not refreshDebounce then
				Explorer.PerformRefresh()
			end
		end
	end

	Explorer.ViewWidth = 0
	Explorer.Index = 0
	Explorer.EntryIndent = 20
	Explorer.FreeWidth = 32
	Explorer.GuiElems = {}

	Explorer.InitRenameBox = function()
		renameBox = create({{1,"TextBox",{BackgroundColor3=Color3.new(0.17647059261799,0.17647059261799,0.17647059261799),BorderColor3=Color3.new(0.062745101749897,0.51764708757401,1),BorderMode=2,ClearTextOnFocus=false,Font=3,Name="RenameBox",PlaceholderColor3=Color3.new(0.69803923368454,0.69803923368454,0.69803923368454),Position=UDim2.new(0,26,0,2),Size=UDim2.new(0,200,0,16),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,TextXAlignment=0,Visible=false,ZIndex=2}}})

		renameBox.Parent = Explorer.Window.GuiElems.Content.List

		Main.Connect(renameBox.FocusLost, function()
			if not renamingNode then return end

			pcall(function() renamingNode.Obj.Name = renameBox.Text end)
			renamingNode = nil
			Explorer.Refresh()
		end)

		Main.Connect(renameBox.Focused, function()
			renameBox.SelectionStart = 1
			renameBox.CursorPosition = #renameBox.Text + 1
		end)
	end

	Explorer.SetRenamingNode = function(node)
		renamingNode = node
		renameBox.Text = tostring(node.Obj)
		renameBox:CaptureFocus()
		Explorer.Refresh()
	end

	Explorer.SetSortingEnabled = function(val)
		sortingEnabled = val
		Settings.Explorer.Sorting = val
	end

	Explorer.SetAutoUpdateSearch = function(val)
		local enabled = (val ~= false)
		autoUpdateSearch = enabled
		Settings.Explorer.AutoUpdateSearch = enabled
		if enabled and Explorer.GuiElems and Explorer.GuiElems.SearchBar then
			Explorer.DoSearch(Explorer.GuiElems.SearchBar.Text or "")
		end
	end

	Explorer.UpdateView = function()
		local maxNodes = math.ceil(treeFrame.AbsoluteSize.Y / 20)
		local maxX = treeFrame.AbsoluteSize.X
		local totalWidth = Explorer.ViewWidth + Explorer.FreeWidth

		scrollV.VisibleSpace = maxNodes
		scrollV.TotalSpace = #tree + 1
		scrollH.VisibleSpace = maxX
		scrollH.TotalSpace = totalWidth

		scrollV.Gui.Visible = #tree + 1 > maxNodes
		scrollH.Gui.Visible = totalWidth > maxX

		local oldSize = treeFrame.Size
		treeFrame.Size = UDim2.new(1,(scrollV.Gui.Visible and -16 or 0),1,(scrollH.Gui.Visible and -39 or -23))
		if oldSize ~= treeFrame.Size then
			Explorer.UpdateView()
		else
			scrollV:Update()
			scrollH:Update()

			renameBox.Size = UDim2.new(0,maxX-100,0,16)

			if scrollV.Gui.Visible and scrollH.Gui.Visible then
				scrollV.Gui.Size = UDim2.new(0,16,1,-39)
				scrollH.Gui.Size = UDim2.new(1,-16,0,16)
				Explorer.Window.GuiElems.Content.ScrollCorner.Visible = true
			else
				scrollV.Gui.Size = UDim2.new(0,16,1,-23)
				scrollH.Gui.Size = UDim2.new(1,0,0,16)
				Explorer.Window.GuiElems.Content.ScrollCorner.Visible = false
			end

			Explorer.Index = scrollV.Index
		end
	end

	Explorer.NodeSorter = function(a,b)
		if a.Del then return false end
		if b.Del then return true end

		local aClass = a.Class
		local bClass = b.Class
		if not aClass then aClass = a.Obj.ClassName a.Class = aClass end
		if not bClass then bClass = b.Obj.ClassName b.Class = bClass end

		local aOrder = explorerOrders[aClass]
		local bOrder = explorerOrders[bClass]
		if not aOrder then aOrder = RMD.Classes[aClass] and tonumber(RMD.Classes[aClass].ExplorerOrder) or 9999 explorerOrders[aClass] = aOrder end
		if not bOrder then bOrder = RMD.Classes[bClass] and tonumber(RMD.Classes[bClass].ExplorerOrder) or 9999 explorerOrders[bClass] = bOrder end

		if aOrder ~= bOrder then
			return aOrder < bOrder
		else
			local aName,bName = tostring(a.Obj),tostring(b.Obj)
			if aName ~= bName then
				return aName < bName
			elseif aClass ~= bClass then
				return aClass < bClass
			else
				local aId = a.Id if not aId then aId = idCounter idCounter = (idCounter+0.001)%999999999 a.Id = aId end
				local bId = b.Id if not bId then bId = idCounter idCounter = (idCounter+0.001)%999999999 b.Id = bId end
				return aId < bId
			end
		end
	end

	Explorer.Update = function()
		table.clear(tree)
		local maxNameWidth,maxDepth,count = 0,1,1
		local nameCache = {}
		local font = Enum.Font.SourceSans
		local size = Vector2.new(math.huge,20)
		local useNameWidth = Settings.Explorer.UseNameWidth
		local tSort = table.sort
		local sortFunc = Explorer.NodeSorter
		local isSearching = (expanded == Explorer.SearchExpanded)
		local textServ = service.TextService

		local function recur(root,depth)
			if depth > maxDepth then maxDepth = depth end
			depth = depth + 1
			local children = root
			if sortingEnabled and not root.Sorted then
				if isSearching then
					children = {}
					for i = 1,#root do
						local n = root[i]
						if not n.Del and searchResults[n] then children[#children + 1] = n end
					end
					tSort(children,sortFunc)
				else
					tSort(root,sortFunc)
					root.Sorted = true
				end
			end
			for i = 1,#children do
				local n = children[i]

				if (isSearching and not searchResults[n]) or n.Del then continue end

				if useNameWidth then
					local nameWidth = n.NameWidth
					if not nameWidth then
						local objName = tostring(n.Obj)
						nameWidth = nameCache[objName]
						if not nameWidth then
							nameWidth = getTextSize(textServ,objName,14,font,size).X
							nameCache[objName] = nameWidth
						end
						n.NameWidth = nameWidth
					end
					if nameWidth > maxNameWidth then
						maxNameWidth = nameWidth
					end
				end

				tree[count] = n
				count = count + 1
				if expanded[n] and #n > 0 then
					recur(n,depth)
				end
			end
		end

		rebuildPinnedNodes()
		if isPinnedEnabled() and #pinnedNode > 0 and not (isSearching and not searchResults[pinnedNode]) then
			tree[count] = pinnedNode
			count = count + 1
			if expanded[pinnedNode] then
				recur(pinnedNode,2)
			end
		end

		recur(nodes[game],1)

		-- Nil Instances
		if isNilInstancesEnabled() then
			if not (isSearching and not searchResults[nilNode]) then
				tree[count] = nilNode
				count = count + 1
				if expanded[nilNode] then
					recur(nilNode,2)
				end
			end
		end

		Explorer.MaxNameWidth = maxNameWidth
		Explorer.MaxDepth = maxDepth
		Explorer.ViewWidth = useNameWidth and Explorer.EntryIndent*maxDepth + maxNameWidth + 26 or Explorer.EntryIndent*maxDepth + 226
		Explorer.UpdateView()
	end

	Explorer.StartDrag = function(offX,offY)
		if Settings.Explorer.DragReparenting == false then return end
		if Explorer.Dragging then return end
		for i,v in next, selection.List do
			local Obj = v.Obj
			if Obj.Parent == game or Obj:IsA("Player") then
				return
			end
		end
		Explorer.Dragging = true

		local dragTree = treeFrame:Clone()
		dragTree:ClearAllChildren()

		for i,v in listEntries do
			local node = tree[i + Explorer.Index]
			if node and selection.Map[node] then
				local clone = v:Clone()
				clone.Active = false
				clone.Indent.Expand.Visible = false
				clone.Parent = dragTree
			end
		end

		local newGui = Instance.new("ScreenGui")
		newGui.DisplayOrder = Main.DisplayOrders.Menu
		dragTree.Parent = newGui
		Lib.ShowGui(newGui)

		local dragOutline = create({
			{1,"Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Name="DragSelect",Size=UDim2.new(1,0,1,0),}},
			{2,"Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Name="Line",Parent={1},Size=UDim2.new(1,0,0,1),ZIndex=2,}},
			{3,"Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Name="Line",Parent={1},Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),ZIndex=2,}},
			{4,"Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Name="Line",Parent={1},Size=UDim2.new(0,1,1,0),ZIndex=2,}},
			{5,"Frame",{BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Name="Line",Parent={1},Position=UDim2.new(1,-1,0,0),Size=UDim2.new(0,1,1,0),ZIndex=2,}},
		})
		dragOutline.Parent = treeFrame

		local mouse = Main.Mouse or service.Players.LocalPlayer:GetMouse()
		local function move()
			local posX = mouse.X - offX
			local posY = mouse.Y - offY
			dragTree.Position = UDim2.new(0,posX,0,posY)

			for i = 1,#listEntries do
				local entry = listEntries[i]
				if Lib.CheckMouseInGui(entry) then
					dragOutline.Position = UDim2.new(0,entry.Indent.Position.X.Offset-scrollH.Index,0,entry.Position.Y.Offset)
					dragOutline.Size = UDim2.new(0,entry.Size.X.Offset-entry.Indent.Position.X.Offset,0,20)
					dragOutline.Visible = true
					return
				end
			end
			dragOutline.Visible = false
		end
		move()

		local input = service.UserInputService
		local mouseEvent,releaseEvent

		mouseEvent = Main.Connect(input.InputChanged, function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				move()
			end
		end)

		releaseEvent = Main.Connect(input.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				releaseEvent:Disconnect()
				mouseEvent:Disconnect()
				newGui:Destroy()
				dragOutline:Destroy()
				Explorer.Dragging = false

				for i = 1,#listEntries do
					if Lib.CheckMouseInGui(listEntries[i]) then
						local node = tree[i + Explorer.Index]
						if node then
							if selection.Map[node] then return end
							local newPar = node.Obj
							local sList = selection.List
							for i = 1,#sList do
								local n = sList[i]
								pcall(function() n.Obj.Parent = newPar end)
							end
							Explorer.ViewNode(sList[1])
						end
						break
					end
				end
			end
		end)
	end

	Explorer.NewListEntry = function(index)
		local newEntry = entryTemplate:Clone()
		newEntry.Position = UDim2.new(0,0,0,20*(index-1))

		local isRenaming = false

		Main.Connect(newEntry.InputBegan, function(input)
			local node = tree[index + Explorer.Index]
			if not node or selection.Map[node] or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch) then return end

			newEntry.Indent.BackgroundColor3 = Settings.Theme.Button
			newEntry.Indent.BorderSizePixel = 0
			newEntry.Indent.BackgroundTransparency = 0
		end)

		Main.Connect(newEntry.InputEnded, function(input)
			local node = tree[index + Explorer.Index]
			if not node or selection.Map[node] or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch) then return end

			newEntry.Indent.BackgroundTransparency = 1
		end)

		Main.Connect(newEntry.MouseButton1Down, function()

		end)

		Main.Connect(newEntry.MouseButton1Up, function()

		end)

		Main.Connect(newEntry.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local releaseEvent, mouseEvent

				local mouse = Main.Mouse or plr:GetMouse()
				local startX, startY

				if input.UserInputType == Enum.UserInputType.Touch then
					startX = input.Position.X
					startY = input.Position.Y
				else
					startX = mouse.X
					startY = mouse.Y
				end

				local listOffsetX = startX - treeFrame.AbsolutePosition.X
				local listOffsetY = startY - treeFrame.AbsolutePosition.Y

				releaseEvent = Main.Connect(service.UserInputService.InputEnded, function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						releaseEvent:Disconnect()
						mouseEvent:Disconnect()
					end
				end)

				mouseEvent = Main.Connect(service.UserInputService.InputChanged, function(input)
					if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
						local currentX, currentY

						if input.UserInputType == Enum.UserInputType.Touch then
							currentX = input.Position.X
							currentY = input.Position.Y
						else
							currentX = mouse.X
							currentY = mouse.Y
						end

						local deltaX = currentX - startX
						local deltaY = currentY - startY
						local dist = math.sqrt(deltaX^2 + deltaY^2)

						if dist > 5 then
							releaseEvent:Disconnect()
							mouseEvent:Disconnect()
							isRenaming = false
							Explorer.StartDrag(listOffsetX, listOffsetY)
						end
					end
				end)
			end
		end)

		Main.Connect(newEntry.MouseButton2Down, function()

		end)

		Main.Connect(newEntry.Indent.Expand.InputBegan, function(input)
			local node = tree[index + Explorer.Index]
			if not node or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch) then return end

			if input.UserInputType == Enum.UserInputType.Touch then
				Explorer.MiscIcons:DisplayByKey(newEntry.Indent.Expand.Icon, expanded[node] and "Collapse_Over" or "Expand_Over")
			elseif input.UserInputType == Enum.UserInputType.MouseMovement then
				Explorer.MiscIcons:DisplayByKey(newEntry.Indent.Expand.Icon, expanded[node] and "Collapse_Over" or "Expand_Over")
			end
		end)

		Main.Connect(newEntry.Indent.Expand.InputEnded, function(input)
			local node = tree[index + Explorer.Index]
			if not node or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch) then return end

			if input.UserInputType == Enum.UserInputType.Touch then
				Explorer.MiscIcons:DisplayByKey(newEntry.Indent.Expand.Icon, expanded[node] and "Collapse" or "Expand")
			elseif input.UserInputType == Enum.UserInputType.MouseMovement then
				Explorer.MiscIcons:DisplayByKey(newEntry.Indent.Expand.Icon, expanded[node] and "Collapse" or "Expand")
			end
		end)

		Main.Connect(newEntry.Indent.Expand.MouseButton1Down, function()
			local node = tree[index + Explorer.Index]
			if not node or #node == 0 then return end

			expanded[node] = not expanded[node]
			Explorer.Update()
			Explorer.Refresh()
		end)

		newEntry.Parent = treeFrame
		return newEntry
	end

	Explorer.UpdateStickyHeader = function()
		if not stickyHeader then return end
		if Settings.Explorer.StickyExplorerHeader == false or #tree == 0 then
			stickyHeader.Visible = false
			return
		end

		local node = tree[Explorer.Index + 1]
		if not node then
			stickyHeader.Visible = false
			return
		end

		local root = node
		if root.Parent == nilNode or root.Parent == pinnedNode then
			root = root.Parent
		end
		while root.Parent and root.Parent ~= nodes[game] and root.Parent ~= nilNode and root.Parent ~= pinnedNode do
			root = root.Parent
		end

		if not root or root == node and Explorer.NodeDepth(node) <= 1 then
			stickyHeader.Visible = false
			return
		end

		stickyHeader.Text = tostring(root.Obj)
		stickyHeader.BackgroundColor3 = Settings.Theme.Main2
		stickyHeader.TextColor3 = Settings.Theme.Text
		stickyHeader.Visible = true
	end

	Explorer.UpdateCameraFollow = function()
		if Settings.Explorer.CameraFollowSelection ~= true then
			return
		end

		local node = selection and selection.List and selection.List[1]
		local obj = node and node.Obj
		if not obj then return end

		local subject = obj
		if obj:IsA("Player") then
			subject = obj.Character
		end
		if subject and subject:IsA("Model") then
			subject = subject:FindFirstChildOfClass("Humanoid") or subject.PrimaryPart or subject:FindFirstChildWhichIsA("BasePart")
		end
		if subject then
			pcall(function()
				local cam = workspace.CurrentCamera
				if cam then
					if not Explorer.OldCamera then Explorer.OldCamera = {cam, cam.CameraSubject} end
					Explorer.LastSubject = subject
					cam.CameraSubject = subject
				end
			end)
		end
	end

	Explorer.Refresh = function()
		local maxNodes = math.max(math.ceil((treeFrame.AbsoluteSize.Y) / 20), 0)	
		local renameNodeVisible = false
		local isa = game.IsA
		if rowIconStyle ~= Settings.ClassIcon then
			rowIconStyle = Settings.ClassIcon
			table.clear(rowClasses)
		end

		for i = 1,maxNodes do
			local entry = listEntries[i]
			if not listEntries[i] then entry = Explorer.NewListEntry(i) listEntries[i] = entry Explorer.ClickSystem:Add(entry) end

			local node = tree[i + Explorer.Index]
			if node then
				local obj = node.Obj
				local depth = Explorer.EntryIndent*Explorer.NodeDepth(node)

				entry.Visible = true
				entry.Position = UDim2.new(0,-scrollH.Index,0,entry.Position.Y.Offset)
				entry.Size = UDim2.new(0,Explorer.ViewWidth,0,20)
				entry.Indent.EntryName.Text = tostring(node.Obj)
				entry.Indent.Position = UDim2.new(0,depth,0,0)
				entry.Indent.Size = UDim2.new(1,-depth,1,0)

				entry.Indent.EntryName.TextTruncate = (Settings.Explorer.UseNameWidth and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd)

				local class = node.Class or obj.ClassName
				node.Class = class
				if rowClasses[i] ~= class then
					Explorer.MiscIcons:DisplayExplorerIcons(entry.Indent.Icon, class)
					rowClasses[i] = class
				end

				if selection.Map[node] then
					entry.Indent.BackgroundColor3 = Settings.Theme.ListSelection
					entry.Indent.BorderSizePixel = 0
					entry.Indent.BackgroundTransparency = 0
				else
					if Lib.CheckMouseInGui(entry) then
						entry.Indent.BackgroundColor3 = Settings.Theme.Button
					else
						entry.Indent.BackgroundTransparency = 1
					end
				end

				if node == renamingNode then
					renameNodeVisible = true
					renameBox.Position = UDim2.new(0,depth+25-scrollH.Index,0,entry.Position.Y.Offset+2)
					renameBox.Visible = true
				end

				if #node > 0 and expanded[node] ~= 0 then
					if Lib.CheckMouseInGui(entry.Indent.Expand) then
						Explorer.MiscIcons:DisplayByKey(entry.Indent.Expand.Icon, expanded[node] and "Collapse_Over" or "Expand_Over")
					else
						Explorer.MiscIcons:DisplayByKey(entry.Indent.Expand.Icon, expanded[node] and "Collapse" or "Expand")
					end
					entry.Indent.Expand.Visible = true
				else
					entry.Indent.Expand.Visible = false
				end
			else
				entry.Visible = false
			end
		end

		if not renameNodeVisible then
			renameBox.Visible = false
		end

		Explorer.UpdateStickyHeader()

		for i = maxNodes+1, #listEntries do
			Explorer.ClickSystem:Remove(listEntries[i])
			listEntries[i]:Destroy()
			listEntries[i] = nil
			rowClasses[i] = nil
		end
	end

	local function queueScrollRefresh()
		if scrollQueued then return end
		scrollQueued = true
		task.defer(function()
			scrollQueued = false
			if Main.__DexExiting or not Explorer.Window:IsVisible() then return end
			Explorer.Index = scrollV.Index
			Explorer.Refresh()
		end)
	end

	Explorer.PerformUpdate = function(instant)
		updateDebounce = true
		Lib.FastWait(not instant and 0.1)
		if not updateDebounce then return end
		updateDebounce = false
		if not Explorer.Window:IsVisible() then return end
		Explorer.Update()
		Explorer.Refresh()
	end

	Explorer.ForceUpdate = function(norefresh)
		updateDebounce = false
		Explorer.Update()
		if not norefresh then Explorer.Refresh() end
	end

	Explorer.PerformRefresh = function()
		refreshDebounce = true
		Lib.FastWait(0.1)
		refreshDebounce = false
		if updateDebounce or not Explorer.Window:IsVisible() then return end
		Explorer.Refresh()
	end

	Explorer.IsNodeVisible = function(node)
		if not node then return end

		local curNode = node.Parent
		while curNode do
			if not expanded[curNode] then return false end
			curNode = curNode.Parent
		end
		return true
	end

	Explorer.NodeDepth = function(node)
		local depth = 0

		if node == nilNode or node == pinnedNode then
			return 1
		end

		local curNode = node.Parent
		while curNode do
			if curNode == nilNode or curNode == pinnedNode then depth = depth + 1 end
			curNode = curNode.Parent
			depth = depth + 1
		end
		return depth
	end

	Explorer.SetupConnections = function()
		if descendantAddedCon then descendantAddedCon:Disconnect() end
		if descendantRemovingCon then descendantRemovingCon:Disconnect() end
		if itemChangedCon then itemChangedCon:Disconnect() end
		descendantAddedCon = nil
		descendantRemovingCon = nil
		itemChangedCon = nil

		local autoUpdateMode = math.floor(tonumber(Settings.Explorer.AutoUpdateMode) or 0)

		if autoUpdateMode < 2 then
			if Main.Elevated then
				descendantAddedCon = Main.Connect(game.DescendantAdded, addObject)
				descendantRemovingCon = Main.Connect(game.DescendantRemoving, removeObject)
			else
				descendantAddedCon = Main.Connect(game.DescendantAdded, function(obj) pcall(addObject,obj) end)
				descendantRemovingCon = Main.Connect(game.DescendantRemoving, function(obj) pcall(removeObject,obj) end)
			end
		end

		if autoUpdateMode < 3 then
			local useNameWidth = Settings.Explorer.UseNameWidth
			local onChanged = Main.WrapCall(function(obj, prop)
				local node = nodes[obj]
				if not node then return end
				if prop == "Parent" then
					moveObject(obj)
				else
					node.NameWidth = nil
				end
			end)
			itemChangedCon = Main.TrackConn(game.ItemChanged:Connect(function(obj, prop)
				if prop ~= "Parent" and (not useNameWidth or prop ~= "Name") then return end
				if nodes[obj] then onChanged(obj, prop) end
			end))
		end
	end

	Explorer.ViewNode = function(node)
		if not node then return end

		Explorer.MakeNodeVisible(node)
		Explorer.ForceUpdate(true)
		local visibleSpace = scrollV.VisibleSpace

		for i,v in next,tree do
			if v == node then
				local relative = i - 1
				if Explorer.Index > relative then
					scrollV.Index = relative
				elseif Explorer.Index + visibleSpace - 1 <= relative then
					scrollV.Index = relative - visibleSpace + 2
				end
			end
		end

		scrollV:Update() Explorer.Index = scrollV.Index
		Explorer.Refresh()
	end

	Explorer.ViewObj = function(obj)
		Explorer.ViewNode(nodes[obj])
	end

	Explorer.GetNode = function(obj)
		return nodes[obj]
	end

	Explorer.GetSelectedObjects = function(limit)
		limit = math.clamp(math.floor(tonumber(limit) or 25), 1, 250)
		local out = {}
		if not selection or type(selection.List) ~= "table" then
			return out
		end
		for i, node in ipairs(selection.List) do
			if i > limit then
				break
			end
			if type(node) == "table" and typeof(node.Obj) == "Instance" then
				out[#out + 1] = node.Obj
			end
		end
		return out
	end

	Explorer.SelectObject = function(obj, additive)
		if typeof(obj) ~= "Instance" then
			return false, "expected Instance"
		end
		if not selection then
			return false, "Explorer selection is not initialized"
		end

		local node = nodes[obj]
		if not node then
			return false, "instance is not indexed"
		end

		if additive == true then
			if not selection.Map[node] then
				selection:Add(node)
			end
		else
			selection.ShiftSet = {}
			selection:Set(node)
			selection.Piviot = node
		end

		Explorer.ViewNode(node)
		Explorer.Refresh()
		return true
	end


	Explorer.MakeNodeVisible = function(node,expandRoot)
		if not node then return end

		local hasExpanded = false

		if expandRoot and not expanded[node] then
			expanded[node] = true
			hasExpanded = true
		end

		local currentNode = node.Parent
		while currentNode do
			hasExpanded = true
			expanded[currentNode] = true
			currentNode = currentNode.Parent
		end

		if hasExpanded and not updateDebounce then
			coroutine.wrap(Explorer.PerformUpdate)(true)
		end
	end

	local shortcutCache = {}
	local function isAltDown()
		local userInput = service.UserInputService
		return userInput:IsKeyDown(Enum.KeyCode.LeftAlt) or userInput:IsKeyDown(Enum.KeyCode.RightAlt)
	end

	local function parseShortcut(shortcut)
		local cached = shortcutCache[shortcut]
		if cached ~= nil then
			return cached or nil
		end
		if type(shortcut) ~= "string" or #shortcut == 0 then
			shortcutCache[shortcut] = false
			return nil
		end

		local parsed = {
			Ctrl = false,
			Shift = false,
			Alt = false,
			KeyCode = nil
		}
		for token in shortcut:gmatch("[^%+]+") do
			local lowerToken = token:lower():gsub("%s+", "")
			if lowerToken == "ctrl" or lowerToken == "control" then
				parsed.Ctrl = true
			elseif lowerToken == "shift" then
				parsed.Shift = true
			elseif lowerToken == "alt" then
				parsed.Alt = true
			elseif lowerToken == "del" or lowerToken == "delete" then
				parsed.KeyCode = Enum.KeyCode.Delete
			elseif lowerToken == "f2" then
				parsed.KeyCode = Enum.KeyCode.F2
			elseif #lowerToken == 1 then
				parsed.KeyCode = Enum.KeyCode[lowerToken:upper()]
			end
		end

		if not parsed.KeyCode then
			shortcutCache[shortcut] = false
			return nil
		end

		shortcutCache[shortcut] = parsed
		return parsed
	end

	local function shortcutMatchesInput(input, shortcut)
		local parsed = parseShortcut(shortcut)
		if not parsed or input.KeyCode ~= parsed.KeyCode then
			return false
		end

		return Lib.IsCtrlDown() == parsed.Ctrl and Lib.IsShiftDown() == parsed.Shift and isAltDown() == parsed.Alt
	end

	Explorer.PopulateRightClickContext = function(context)
		context:Clear()
		local sList = selection.List
		local sMap = selection.Map
		local emptyClipboard = #clipboard == 0
		local presentClasses = {}
		local apiClasses = API.Classes

		for i = 1, #sList do
			local node = sList[i]
			local class = node.Class
			local obj = node.Obj

			if not presentClasses.isViableDecompileScript then
				presentClasses.isViableDecompileScript = env.isViableDecompileScript(obj)
			end
			if not class then
				class = obj.ClassName
				node.Class = class
			end

			local curClass = apiClasses[class]
			while curClass and not presentClasses[curClass.Name] do
				presentClasses[curClass.Name] = true
				curClass = curClass.Superclass
			end
		end

		context:AddRegistered("CUT")
		context:AddRegistered("COPY")
		context:AddRegistered("PASTE", emptyClipboard)
		context:AddRegistered("DUPLICATE")
		context:AddRegistered("DELETE")
		context:AddRegistered("DELETE_CHILDREN", #sList ~= 1)
		context:AddRegistered("RENAME", #sList ~= 1)

		context:AddDivider()
		context:AddRegistered("GROUP")
		context:AddRegistered("UNGROUP")
		context:AddRegistered("SELECT_CHILDREN")
		context:AddRegistered("JUMP_TO_PARENT")
		if isPinnedEnabled() then
			local hasPinnedSelection = false
			local hasUnpinnedSelection = false
			for i = 1,#sList do
				local obj = sList[i].Obj
				if obj ~= pinnedNode.Obj and obj ~= nilNode.Obj then
					if pinnedMap[obj] then
						hasPinnedSelection = true
					else
						hasUnpinnedSelection = true
					end
				end
			end
			if hasUnpinnedSelection then context:AddRegistered("PIN_SELECTION") end
			if hasPinnedSelection then context:AddRegistered("UNPIN_SELECTION") end
		end
		context:AddRegistered("EXPAND_ALL")
		context:AddRegistered("COLLAPSE_ALL")

		context:AddDivider()

		if expanded == Explorer.SearchExpanded then context:AddRegistered("CLEAR_SEARCH_AND_JUMP_TO") end
		if env.setclipboard then context:AddRegistered("COPY_PATH") end
		context:AddRegistered("INSERT_OBJECT")
		context:AddRegistered("SAVE_INST")
		-- context:AddRegistered("CALL_FUNCTION")
		-- context:AddRegistered("VIEW_CONNECTIONS")
		-- context:AddRegistered("GET_REFERENCES")
		context:AddRegistered("COPY_API_PAGE")

		context:QueueDivider()

		local can3DPreview = presentClasses["BasePart"]
			or presentClasses["Model"]
			or presentClasses["ParticleEmitter"]
			or presentClasses["Beam"]
			or presentClasses["Trail"]
			or presentClasses["Fire"]
			or presentClasses["Smoke"]
			or presentClasses["Sparkles"]
			or presentClasses["Attachment"]

		if presentClasses["BasePart"] or presentClasses["Model"] then
			context:AddRegistered("TELEPORT_TO")
			context:AddRegistered("VIEW_OBJECT")
		end
		if can3DPreview then
			context:AddRegistered("3DVIEW_MODEL")
		end
		if presentClasses["Tween"] then context:AddRegistered("PLAY_TWEEN") end
		if presentClasses["Animation"] then
			context:AddRegistered("LOAD_ANIMATION")
			context:AddRegistered("STOP_ANIMATION")
		end

		if presentClasses["TouchTransmitter"] then context:AddRegistered("FIRE_TOUCHTRANSMITTER", firetouchinterest == nil) end
		if presentClasses["ClickDetector"] then context:AddRegistered("FIRE_CLICKDETECTOR", fireclickdetector == nil) end
		if presentClasses["ProximityPrompt"] then context:AddRegistered("FIRE_PROXIMITYPROMPT", fireproximityprompt == nil) end

		if presentClasses.RemoteEvent or presentClasses.RemoteFunction or presentClasses.UnreliableRemoteEvent
			or presentClasses.BindableEvent or presentClasses.BindableFunction then
			context:AddRegistered("FIRE_REMOTE", #sList ~= 1)
			context:AddRegistered("FIRE_REMOTE_WITH", #sList ~= 1)
			context:AddRegistered("BLOCK_REMOTE")
			context:AddRegistered("UNBLOCK_REMOTE")
		end

		if presentClasses["Player"] then context:AddRegistered("SELECT_CHARACTER")context:AddRegistered("VIEW_PLAYER") end
		if presentClasses["Players"] then
			context:AddRegistered("SELECT_LOCAL_PLAYER")
			context:AddRegistered("SELECT_ALL_CHARACTERS")
		end

		if presentClasses["LuaSourceContainer"] then
			local canDecompile = false
			if env.isdecompile ~= nil then
				if type(env.isdecompile) == "function" then
					local ok, result = pcall(env.isdecompile)
					canDecompile = ok and not not result
				else
					canDecompile = not not env.isdecompile
				end
			else
				canDecompile = env.decompile ~= nil or env.getscriptbytecode ~= nil
			end

			context:AddRegistered("VIEW_SCRIPT", not presentClasses.isViableDecompileScript or not canDecompile)
			context:AddRegistered("VIEW_ENVIRONMENT", env.getsenv == nil and env.getgc == nil)
			context:AddRegistered("DUMP_FUNCTIONS", not presentClasses.isViableDecompileScript or env.getupvalues == nil or env.getconstants == nil)
			context:AddRegistered("SAVE_SCRIPT", not presentClasses.isViableDecompileScript or not canDecompile or env.writefile == nil)
			context:AddRegistered("SAVE_BYTECODE", not presentClasses.isViableDecompileScript or env.getscriptbytecode == nil or env.writefile == nil)

		end

		if sMap[nilNode] then
			context:AddRegistered("REFRESH_NIL")
			context:AddRegistered("HIDE_NIL")
		end

		context:QueueDivider()
		context:AddRegistered("REJOIN_PLACE")
		context:AddRegistered("REJOIN_JOB")
		context:AddRegistered("KICK_SELF")
	end

	Explorer.TryHandleShortcut = function(input)
		if Settings.Explorer.KeyboardShortcuts == false or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return false
		end
		if service.UserInputService:GetFocusedTextBox() or not Explorer.Active or #selection.List == 0 then
			return false
		end

		local context = Explorer.RightClickContext
		if not context then
			return false
		end

		Explorer.PopulateRightClickContext(context)
		for i = 1,#context.Items do
			local item = context.Items[i]
			if not item.Divider and not item.Disabled and shortcutMatchesInput(input, item.Shortcut) then
				if context.Gui.Parent then
					context:Hide()
				end
				if item.OnClick then
					item.OnClick(item.Name)
					return true
				end
			end
		end

		return false
	end

	Explorer.ShowRightClick = function(MousePos)
		local Mouse = MousePos or Main.Mouse
		local context = Explorer.RightClickContext
		local absoluteSize = context.Gui.AbsoluteSize
		context.MaxHeight = (absoluteSize.Y <= 600 and (absoluteSize.Y - 40)) or nil
		Explorer.PopulateRightClickContext(context)
		Explorer.LastRightClickX, Explorer.LastRightClickY = Mouse.X, Mouse.Y
		context:Show(Mouse.X, Mouse.Y)
	end

	Explorer.InitRightClick = function()
		local context = Lib.ContextMenu.new()

		context:Register("CUT",{Name = "Cut", IconMap = Explorer.MiscIcons, Icon = "Cut", DisabledIcon = "Cut_Disabled", Shortcut = "Ctrl+Z", OnClick = function()
			local destroy,clone = game.Destroy,game.Clone
			local sList,newClipboard = selection.List,{}
			local count = 1
			for i = 1,#sList do
				local inst = sList[i].Obj
				local s,cloned = pcall(clone,inst)
				if s and cloned then
					newClipboard[count] = cloned
					count = count + 1
				end
				pcall(destroy,inst)
			end
			clipboard = newClipboard
			selection:Clear()
		end})

		context:Register("COPY",{Name = "Copy", IconMap = Explorer.MiscIcons, Icon = "Copy", DisabledIcon = "Copy_Disabled", Shortcut = "Ctrl+C", OnClick = function()
			local clone = game.Clone
			local sList,newClipboard = selection.List,{}
			local count = 1
			for i = 1,#sList do
				local inst = sList[i].Obj
				local s,cloned = pcall(clone,inst)
				if s and cloned then
					newClipboard[count] = cloned
					count = count + 1
				end
			end
			clipboard = newClipboard
		end})

		context:Register("PASTE",{Name = "Paste Into", IconMap = Explorer.MiscIcons, Icon = "Paste", DisabledIcon = "Paste_Disabled", Shortcut = "Ctrl+Shift+V", OnClick = function()
			local sList = selection.List
			local newSelection = {}
			local count = 1
			for i = 1,#sList do
				local node = sList[i]
				local inst = node.Obj
				Explorer.MakeNodeVisible(node,true)
				for c = 1,#clipboard do
					local cloned = clipboard[c]:Clone()
					if cloned then
						cloned.Parent = inst
						local clonedNode = nodes[cloned]
						if clonedNode then newSelection[count] = clonedNode count = count + 1 end
					end
				end
			end
			selection:SetTable(newSelection)

			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			end
		end})

		context:Register("DUPLICATE",{Name = "Duplicate", IconMap = Explorer.MiscIcons, Icon = "Copy", DisabledIcon = "Copy_Disabled", Shortcut = "Ctrl+D", OnClick = function()
			local clone = game.Clone
			local sList = selection.List
			local newSelection = {}
			local count = 1
			for i = 1,#sList do
				local node = sList[i]
				local inst = node.Obj
				local instPar = node.Parent and node.Parent.Obj
				Explorer.MakeNodeVisible(node)
				local s,cloned = pcall(clone,inst)
				if s and cloned then
					cloned.Parent = instPar
					local clonedNode = nodes[cloned]
					if clonedNode then newSelection[count] = clonedNode count = count + 1 end
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			end
		end})

		context:Register("DELETE",{Name = "Delete", IconMap = Explorer.MiscIcons, Icon = "Delete", DisabledIcon = "Delete_Disabled", Shortcut = "Del", OnClick = function()
			local destroy = game.Destroy
			local sList = selection.List
			for i = 1,#sList do
				pcall(destroy,sList[i].Obj)
			end
			selection:Clear()
		end})
		
		context:Register("DELETE_CHILDREN",{Name = "Delete Children", IconMap = Explorer.MiscIcons, Icon = "Delete", DisabledIcon = "Delete_Disabled", Shortcut = "Shift+Del", OnClick = function()
			local sList = selection.List
			for i = 1,#sList do
				pcall(sList[i].Obj.ClearAllChildren,sList[i].Obj)
			end
			selection:Clear()
		end})
		context:Register("RENAME",{Name = "Rename", IconMap = Explorer.MiscIcons, Icon = "Rename", DisabledIcon = "Rename_Disabled", Shortcut = "F2", OnClick = function()
			local sList = selection.List
			if sList[1] then
				Explorer.SetRenamingNode(sList[1])
			end
		end})

		context:Register("GROUP",{Name = "Group", IconMap = Explorer.MiscIcons, Icon = "Group", DisabledIcon = "Group_Disabled", Shortcut = "Ctrl+G", OnClick = function()
			local sList = selection.List
			if #sList == 0 then return end

			local model = Instance.new("Model",sList[#sList].Obj.Parent)
			for i = 1,#sList do
				pcall(function() sList[i].Obj.Parent = model end)
			end

			if nodes[model] then
				selection:Set(nodes[model])
				Explorer.ViewNode(nodes[model])
			end
		end})

		context:Register("UNGROUP",{Name = "Ungroup", IconMap = Explorer.MiscIcons, Icon = "Ungroup", DisabledIcon = "Ungroup_Disabled", Shortcut = "Ctrl+U", OnClick = function()
			local newSelection = {}
			local count = 1
			local isa = game.IsA

			local function ungroup(node)
				local par = node.Parent.Obj
				local ch = {}
				local chCount = 1

				for i = 1,#node do
					local n = node[i]
					newSelection[count] = n
					ch[chCount] = n
					count = count + 1
					chCount = chCount + 1
				end

				for i = 1,#ch do
					pcall(function() ch[i].Obj.Parent = par end)
				end

				node.Obj:Destroy()
			end

			for i,v in next,selection.List do
				if isa(v.Obj,"Model") then
					ungroup(v)
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			end
		end})

		context:Register("SELECT_CHILDREN",{Name = "Select Children", IconMap = Explorer.MiscIcons, Icon = "SelectChildren", DisabledIcon = "SelectChildren_Disabled", OnClick = function()
			local newSelection = {}
			local count = 1
			local sList = selection.List

			for i = 1,#sList do
				local node = sList[i]
				for ind = 1,#node do
					local cNode = node[ind]
					if ind == 1 then Explorer.MakeNodeVisible(cNode) end

					newSelection[count] = cNode
					count = count + 1
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			else
				Explorer.Refresh()
			end
		end})

		context:Register("JUMP_TO_PARENT",{Name = "Jump to Parent", IconMap = Explorer.MiscIcons, Icon = "JumpToParent", OnClick = function()
			local newSelection = {}
			local count = 1
			local sList = selection.List

			for i = 1,#sList do
				local node = sList[i]
				if node.Parent then
					newSelection[count] = node.Parent
					count = count + 1
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			else
				Explorer.Refresh()
			end
		end})

		context:Register("PIN_SELECTION",{Name = "Pin", IconMap = Explorer.MiscIcons, Icon = "AddStar", OnClick = function()
			local changed = false
			for _, node in selection.List do
				local obj = node.Obj
				if obj and obj ~= pinnedNode.Obj and obj ~= nilNode.Obj and not pinnedMap[obj] then
					pinnedObjects[#pinnedObjects + 1] = obj
					pinnedMap[obj] = true
					changed = true
				end
			end
			if changed then
				expanded[pinnedNode] = true
				Explorer.ForceUpdate()
			end
		end})

		context:Register("UNPIN_SELECTION",{Name = "Unpin", IconMap = Explorer.MiscIcons, Icon = "RemoveStar", OnClick = function()
			local removeMap = {}
			for _, node in selection.List do
				if node.Obj then
					removeMap[node.Obj] = true
				end
			end

			local nextPinned = {}
			for _, obj in pinnedObjects do
				if not removeMap[obj] then
					nextPinned[#nextPinned + 1] = obj
				else
					pinnedMap[obj] = nil
					pinnedNodeMap[obj] = nil
				end
			end
			pinnedObjects = nextPinned
			Explorer.ForceUpdate()
		end})

		context:Register("TELEPORT_TO",{Name = "Teleport To", IconMap = Explorer.MiscIcons, Icon = "TeleportTo", OnClick = function()
			local sList = selection.List
			local plrRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")

			if not plrRP then return end

			for _,node in next, sList do
				local Obj = node.Obj

				if Obj:IsA("BasePart") then
					if Obj.CanCollide then
						plr.Character:MoveTo(Obj.Position)
					else
						plrRP.CFrame = CFrame.new(Obj.Position + Settings.Explorer.TeleportToOffset)
					end
					break
				elseif Obj:IsA("Model") then
					if Obj.PrimaryPart then
						if Obj.PrimaryPart.CanCollide then
							plr.Character:MoveTo(Obj.PrimaryPart.Position)
						else
							plrRP.CFrame = CFrame.new(Obj.PrimaryPart.Position + Settings.Explorer.TeleportToOffset)
						end
						break
					else
						local part = Obj:FindFirstChildWhichIsA("BasePart", true)
						if part and nodes[part] then
							if part.CanCollide then
								plr.Character:MoveTo(part.Position)
							else
								plrRP.CFrame = CFrame.new(part.Position + Settings.Explorer.TeleportToOffset)
							end
							break
						elseif Obj.WorldPivot then
							plrRP.CFrame = Obj.WorldPivot
						end
					end
				end
			end
		end})

		local OldAnimation
		context:Register("PLAY_TWEEN",{Name = "Play Tween", IconMap = Explorer.MiscIcons, Icon = "Play", OnClick = function()
			local sList = selection.List

			for i = 1, #sList do
				local node = sList[i]
				local Obj = node.Obj

				if Obj:IsA("Tween") then Obj:Play() end
			end
		end})

		local OldAnimation
		context:Register("LOAD_ANIMATION",{Name = "Load Animation", IconMap = Explorer.MiscIcons, Icon = "Play", OnClick = function()
			local sList = selection.List

			local Humanoid = plr.Character and plr.Character:FindFirstChild("Humanoid")
			if not Humanoid then return end

			for i = 1, #sList do
				local node = sList[i]
				local Obj = node.Obj

				if Obj:IsA("Animation") then
					if OldAnimation then OldAnimation:Stop() end
					OldAnimation = Humanoid:LoadAnimation(Obj)
					OldAnimation:Play()
					break
				end
			end
		end})

		context:Register("STOP_ANIMATION",{Name = "Stop Animation", IconMap = Explorer.MiscIcons, Icon = "Pause", OnClick = function()
			local sList = selection.List

			local Humanoid = plr.Character and plr.Character:FindFirstChild("Humanoid")
			if not Humanoid then return end

			for i = 1, #sList do
				local node = sList[i]
				local Obj = node.Obj

				if Obj:IsA("Animation") then
					if OldAnimation then OldAnimation:Stop() end
					Humanoid:LoadAnimation(Obj):Stop()
					break
				end
			end
		end})

		context:Register("EXPAND_ALL",{Name = "Expand All", OnClick = function()
			local sList = selection.List

			local function expand(node)
				expanded[node] = true
				for i = 1,#node do
					if #node[i] > 0 then
						expand(node[i])
					end
				end
			end

			for i = 1,#sList do
				expand(sList[i])
			end

			Explorer.ForceUpdate()
		end})

		context:Register("COLLAPSE_ALL",{Name = "Collapse All", OnClick = function()
			local sList = selection.List

			local function expand(node)
				expanded[node] = nil
				for i = 1,#node do
					if #node[i] > 0 then
						expand(node[i])
					end
				end
			end

			for i = 1,#sList do
				expand(sList[i])
			end

			Explorer.ForceUpdate()
		end})

		context:Register("CLEAR_SEARCH_AND_JUMP_TO",{Name = "Clear Search and Jump to", OnClick = function()
			local newSelection = {}
			local count = 1
			local sList = selection.List

			for i = 1,#sList do
				newSelection[count] = sList[i]
				count = count + 1
			end

			selection:SetTable(newSelection)
			Explorer.ClearSearch()
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			end
		end})

		-- this code is very bad but im lazy and it works so cope
		local clth = function(str)
			if str:sub(1, 28) == "game:GetService(\"Workspace\")" then str = str:gsub("game:GetService%(\"Workspace\"%)", "workspace", 1) end
			if str:sub(1, 27 + #plr.Name) == "game:GetService(\"Players\")." .. plr.Name then str = str:gsub("game:GetService%(\"Players\"%)." .. plr.Name, "game:GetService(\"Players\").LocalPlayer", 1) end
			return str
		end

		context:Register("COPY_PATH",{Name = "Copy Path", IconMap = Explorer.LegacyClassIcons, Icon = 50, OnClick = function()
			local sList = selection.List
			if #sList == 1 then
				env.setclipboard(clth(Explorer.GetInstancePath(sList[1].Obj)))
			elseif #sList > 1 then
				local resList = {"{"}
				local count = 2
				for i = 1,#sList do
					local path = "\t"..clth(Explorer.GetInstancePath(sList[i].Obj))..","
					if #path > 0 then
						resList[count] = path
						count = count+1
					end
				end
				resList[count] = "}"
				env.setclipboard(table.concat(resList,"\n"))
			end
		end})

		context:Register("INSERT_OBJECT",{Name = "Insert Object", IconMap = Explorer.MiscIcons, Icon = "InsertObject", OnClick = function()
			local mouse = Main.Mouse
			local x,y = Explorer.LastRightClickX or mouse.X, Explorer.LastRightClickY or mouse.Y
			Explorer.InsertObjectContext:Show(x,y)
		end})

		--[[context:Register("CALL_FUNCTION",{Name = "Call Function", IconMap = Explorer.ClassIcons, Icon = 66, OnClick = function()

		end})

		context:Register("GET_REFERENCES",{Name = "Get Lua References", IconMap = Explorer.ClassIcons, Icon = 34, OnClick = function()

		end})]]

		context:Register("SAVE_INST",{Name = "Save to File", IconMap = Explorer.MiscIcons, Icon = "Save", OnClick = function()
			local objs = {}
			for _, node in selection.List do
				if typeof(node.Obj) == "Instance" then
					objs[#objs + 1] = node.Obj
				end
			end
			local obj = objs[1]
			if not obj then return end

			local single = #objs == 1
			local saveName = Main.FormatFileName(Settings.Files.ObjectSaveNameFormat, {
				name = single and obj.Name or "Selection",
				className = single and obj.ClassName or "Model",
				index = 1,
				count = #objs,
			})
			Lib.SaveAsPrompt(saveName, function(filename)
				Main.SaveSelection(objs, filename)
			end, false)
		end})

        --[[context:Register("VIEW_CONNECTIONS",{Name = "View Connections", OnClick = function()
            
        end})]]
		local ClassFire = {
			RemoteEvent = "FireServer",
			RemoteFunction = "InvokeServer",
			UnreliableRemoteEvent = "FireServer",

			BindableEvent = "Fire",
			BindableFunction = "Invoke",
		}

		local function openRemote(presets)
			if #selection.List ~= 1 then return end
			local obj = selection.List[1].Obj
			if not ClassFire[obj.ClassName] then return end
			local caller = Apps.RemoteCaller or Main.LoadOptionalModule("RemoteCaller")
			if not caller then return end
			if presets then
				caller.ShowMenu(obj, Explorer.LastRightClickX, Explorer.LastRightClickY)
			else
				caller.Open(obj)
			end
		end

		context:Register("FIRE_REMOTE", {Name = "Fire / Invoke...", IconMap = Explorer.MiscIcons, Icon = "Play", OnClick = function()
			openRemote(false)
		end})
		context:Register("FIRE_REMOTE_WITH", {Name = "Fire With...", IconMap = Explorer.MiscIcons, Icon = "Play", OnClick = function()
			openRemote(true)
		end})

		local function ensureRemoteBlockHook()
			if remote_block_hooked then
				return true
			end

			local hookInstaller = nil
			if env and type(env.GetHookMetamethod) == "function" then
				hookInstaller = env.GetHookMetamethod()
			elseif env then
				hookInstaller = env.hookmetamethod
			end
			if type(hookInstaller) ~= "function" then
				return false
			end

			local oldNamecall
			oldNamecall = hookInstaller((oldgame or game), "__namecall", function(self, ...)
				local functionToHook = remote_blocklist[self]
				if functionToHook and getnamecallmethod() == functionToHook then
					return nil
				end
				return oldNamecall(self, ...)
			end)
			remote_block_hooked = true
			return true
		end

		context:Register("BLOCK_REMOTE",{Name = "Block From Firing", IconMap = Explorer.MiscIcons, Icon = "Delete", DisabledIcon = "Empty", OnClick = function()
			if not ensureRemoteBlockHook() then
				return
			end

			local sList = selection.List
			for i, list in sList do
				local obj = list.Obj
				local functionToHook = ClassFire[obj.ClassName]
				if functionToHook and not remote_blocklist[obj] then
					remote_blocklist[obj] = functionToHook
					if Settings.RemoteBlockWriteAttribute then
						obj:SetAttribute("IsBlocked", true)
					end
					--print("blocking ",functionToHook)
				end
			end
		end})
		
		context:Register("UNBLOCK_REMOTE",{Name = "Unblock", IconMap = Explorer.MiscIcons, Icon = "Play", DisabledIcon = "Empty", OnClick = function()
			local sList = selection.List
			for i, list in sList do
				local obj = list.Obj
				if remote_blocklist[obj] then
					remote_blocklist[obj] = nil
					if Settings.RemoteBlockWriteAttribute then
						list.Obj:SetAttribute("IsBlocked", false)
					end
					--print("unblocking ",functionToHook)
				end
			end
		end})

		context:Register("COPY_API_PAGE",{Name = "Copy Roblox API Page URL", IconMap = Explorer.MiscIcons, Icon = "Reference", OnClick = function()
			local sList = selection.List
			if #sList == 1 then
				env.setclipboard(
					"https://create.roblox.com/docs/reference/engine/classes/"..sList[1].Obj.ClassName
				)
			end
		end})

		context:Register("3DVIEW_MODEL",{Name = "3D Preview Object", IconMap = Explorer.LegacyClassIcons, Icon = 54, OnClick = function()
			local sList = selection.List
			local isa = game.IsA
			
			if #sList == 1 then
				if ModelViewer and ModelViewer.CanView and ModelViewer.CanView(sList[1].Obj) then
					ModelViewer.ViewModel(sList[1].Obj)
					return
				elseif ModelViewer and (isa(sList[1].Obj,"BasePart") or isa(sList[1].Obj,"Model")) then
					ModelViewer.ViewModel(sList[1].Obj)
					return
				end
			end
		end})
		
		context:Register("VIEW_OBJECT",{Name = "View Object (Right click to reset)", IconMap = Explorer.LegacyClassIcons, Icon = 5, OnClick = function()
			local sList = selection.List
			local isa = game.IsA

			for i = 1,#sList do
				local node = sList[i]

				if isa(node.Obj,"BasePart") or isa(node.Obj,"Model") then
					workspace.CurrentCamera.CameraSubject = node.Obj
					break
				end
			end
		end, OnRightClick = function()
			workspace.CurrentCamera.CameraSubject = plr.Character
		end})

		context:Register("VIEW_SCRIPT",{Name = "View Script", IconMap = Explorer.MiscIcons, Icon = "ViewScript", DisabledIcon = "Empty", OnClick = function()
			local scr = selection.List[1] and selection.List[1].Obj
			if scr then ScriptViewer.ViewScript(scr) end
		end})
		context:Register("VIEW_ENVIRONMENT",{Name = "View Environment", IconMap = Explorer.MiscIcons, Icon = "SelectChildren", DisabledIcon = "Empty", OnClick = function()
			local scr = selection.List[1] and selection.List[1].Obj
			if not scr or not scr:IsA("LuaSourceContainer") then return end
			local moduleData = Apps.EnvExplorer or (Main.LoadOptionalModule and Main.LoadOptionalModule("EnvExplorer"))
			if moduleData and type(moduleData.ViewEnvironment) == "function" then
				moduleData.ViewEnvironment(scr)
			end
		end})
		context:Register("DUMP_FUNCTIONS",{Name = "Dump Functions", IconMap = Explorer.MiscIcons, Icon = "SelectChildren", DisabledIcon = "Empty", OnClick = function()
			local scr = selection.List[1] and selection.List[1].Obj
			if scr then ScriptViewer.DumpFunctions(scr) end
		end})

		context:Register("FIRE_TOUCHTRANSMITTER",{Name = "Fire TouchTransmitter", OnClick = function()
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			for _, v in selection.List do if v.Obj and v.Obj:IsA("TouchTransmitter") then firetouchinterest(hrp, v.Obj.Parent, 0) end end
		end})

		context:Register("FIRE_CLICKDETECTOR",{Name = "Fire ClickDetector", OnClick = function()
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			for _, v in selection.List do if v.Obj and v.Obj:IsA("ClickDetector") then fireclickdetector(v.Obj) end end
		end})

		context:Register("FIRE_PROXIMITYPROMPT",{Name = "Fire ProximityPrompt", OnClick = function()
			local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			for _, v in selection.List do if v.Obj and v.Obj:IsA("ProximityPrompt") then fireproximityprompt(v.Obj) end end
		end})

		context:Register("VIEW_SCRIPT",{Name = "View Script", IconMap = Explorer.MiscIcons, Icon = "ViewScript", DisabledIcon = "Empty", OnClick = function()
			local scr = selection.List[1] and selection.List[1].Obj
			if scr then ScriptViewer.ViewScript(scr) end
		end})

		context:Register("SAVE_SCRIPT",{Name = "Save Script", IconMap = Explorer.MiscIcons, Icon = "Save", DisabledIcon = "Empty", OnClick = function()
			for _, v in next, selection.List do
				if v.Obj:IsA("LuaSourceContainer") and env.isViableDecompileScript(v.Obj) then
					local success, source, decompileErr = pcall(env.decompile, v.Obj)
					if not success then
						source = ("-- DEX - %s failed to decompile %s\n-- Reason: %s"):format(env.executor, v.Obj.ClassName, tostring(source))
					elseif not source then
						source = ("-- DEX - %s failed to decompile %s\n-- Reason: %s"):format(env.executor, v.Obj.ClassName, tostring(decompileErr or "Unknown Error"))
					end
					local fileName = ("%s_%s_%i_Source.txt"):format(env.parsefile(v.Obj.Name), v.Obj.ClassName, game.PlaceId)
					--env.writefile(fileName, source)
					Lib.SaveAsPrompt(fileName, source)
					
					task.wait(0.2)
				end
			end
		end})

		context:Register("SAVE_BYTECODE",{Name = "Save Script Bytecode", IconMap = Explorer.MiscIcons, Icon = "Save", DisabledIcon = "Empty", OnClick = function()
			for _, v in next, selection.List do
				if v.Obj:IsA("LuaSourceContainer") and env.isViableDecompileScript(v.Obj) then
					local success, bytecode = pcall(env.getscriptbytecode, v.Obj)
					if success and type(bytecode) == "string" then
						local fileName = ("%s_%s_%i_Bytecode.txt"):format(env.parsefile(v.Obj.Name), v.Obj.ClassName, game.PlaceId)
						--env.writefile(fileName, bytecode)
						Lib.SaveAsPrompt(fileName, bytecode)
						task.wait(0.2)
					end
				end
			end
		end})

		context:Register("REJOIN_PLACE",{Name = "Quick: Rejoin Place", IconMap = Explorer.MiscIcons, Icon = "TeleportTo", OnClick = function()
			local teleportService = service.TeleportService
			if teleportService and plr then
				pcall(function()
					teleportService:Teleport(game.PlaceId, plr)
				end)
			end
		end})

		context:Register("REJOIN_JOB",{Name = "Quick: Rejoin Current Job", IconMap = Explorer.MiscIcons, Icon = "TeleportTo", OnClick = function()
			local teleportService = service.TeleportService
			if teleportService and plr then
				pcall(function()
					teleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, plr)
				end)
			end
		end})

		context:Register("KICK_SELF",{Name = "Quick: Kick Self", IconMap = Explorer.MiscIcons, Icon = "Delete", OnClick = function()
			if plr then
				pcall(function()
					plr:Kick("Kicked via Dex++")
				end)
			end
		end})

		context:Register("SELECT_CHARACTER",{Name = "Select Character", IconMap = Explorer.LegacyClassIcons, Icon = 9, OnClick = function()
			local newSelection = {}
			local count = 1
			local sList = selection.List
			local isa = game.IsA

			for i = 1,#sList do
				local node = sList[i]
				if isa(node.Obj,"Player") and nodes[node.Obj.Character] then
					newSelection[count] = nodes[node.Obj.Character]
					count = count + 1
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			else
				Explorer.Refresh()
			end
		end})

		context:Register("VIEW_PLAYER",{Name = "View Player", IconMap = Explorer.LegacyClassIcons, Icon = 5, OnClick = function()
			local newSelection = {}
			local count = 1
			local sList = selection.List
			local isa = game.IsA

			for i = 1,#sList do
				local node = sList[i]
				local Obj = node.Obj
				if Obj:IsA("Player") and Obj.Character then
					workspace.CurrentCamera.CameraSubject = Obj.Character
					break
				end
			end
		end})

		context:Register("SELECT_LOCAL_PLAYER",{Name = "Select Local Player", IconMap = Explorer.LegacyClassIcons, Icon = 9, OnClick = function()
			pcall(function() if nodes[plr] then selection:Set(nodes[plr]) Explorer.ViewNode(nodes[plr]) end end)
		end})

		context:Register("SELECT_ALL_CHARACTERS",{Name = "Select All Characters", IconMap = Explorer.LegacyClassIcons, Icon = 2, OnClick = function()
			local newSelection = {}
			local sList = selection.List

			for i,v in next, service.Players:GetPlayers() do
				if v.Character and nodes[v.Character] then
					if i == 1 then Explorer.MakeNodeVisible(v.Character) end
					table.insert(newSelection, nodes[v.Character])
				end
			end

			selection:SetTable(newSelection)
			if #newSelection > 0 then
				Explorer.ViewNode(newSelection[1])
			else
				Explorer.Refresh()
			end
		end})

		context:Register("REFRESH_NIL",{Name = "Refresh Nil Instances", OnClick = function()
			Explorer.RefreshNilInstances()
		end})

		context:Register("HIDE_NIL",{Name = "Hide Nil Instances", OnClick = function()
			Explorer.HideNilInstances()
		end})

		Explorer.RightClickContext = context
		if shortcutInputCon then
			shortcutInputCon:Disconnect()
		end
		shortcutInputCon = Main.Connect(service.UserInputService.InputBegan, function(input, gameProcessedEvent)
			if gameProcessedEvent then return end
			Explorer.TryHandleShortcut(input)
		end)
	end

	Explorer.HideNilInstances = function()
		table.clear(nilMap)

		disconnectNilCons()

		for i = 1,#nilNode do
			coroutine.wrap(removeObject)(nilNode[i].Obj)
		end
		nodes[nilNode.Obj] = nil

		Explorer.Update()
		Explorer.Refresh()
	end

	Explorer.RefreshNilInstances = function()
		if not isNilInstancesEnabled() then return end

		nodes[nilNode.Obj] = nilNode

		local nilInsts = pruneRefs(env.getnilinstances())
		local game = game
		local getDescs = queryDescendants
		local oldAllowFrozenNilSnapshotAdd = allowFrozenNilSnapshotAdd
		allowFrozenNilSnapshotAdd = isNilFreezeEnabled() and #nilNode == 0
		local freezeNewNilInstances = isNilFreezeEnabled() and not allowFrozenNilSnapshotAdd
		local foundFrozenNilInstance = false
		--local newNilMap = {}
		--local newNilRoots = {}
		--local nilRoots = Explorer.NilRoots
		--local connect = game.DescendantAdded.Connect
		--local disconnect
		--if not nilRoots then nilRoots = {} Explorer.NilRoots = nilRoots end

		for i = 1,#nilInsts do
			local obj = nilInsts[i]
			if obj ~= game then
				nilMap[obj] = true
				--newNilRoots[obj] = true

				local descs = getDescs(obj)
				for j = 1,#descs do
					nilMap[descs[j]] = true
				end
			end
		end

		-- Remove unmapped nil nodes
		--[[for i = 1,#nilNode do
			local node = nilNode[i]
			if not newNilMap[node.Obj] then
				nilMap[node.Obj] = nil
				coroutine.wrap(removeObject)(node)
			end
		end]]

		--nilMap = newNilMap

		for i = 1,#nilInsts do
			local obj = nilInsts[i]
			local node = nodes[obj]
			if not node then
				if freezeNewNilInstances then
					foundFrozenNilInstance = true
				else
					coroutine.wrap(addObject)(obj)
				end
			end
		end
		allowFrozenNilSnapshotAdd = oldAllowFrozenNilSnapshotAdd

		if foundFrozenNilInstance then
			freezeExplorerUpdates()
		end

		--[[
		-- Remove old root connections
		for obj in next,nilRoots do
			if not newNilRoots[obj] then
				if not disconnect then disconnect = obj[1].Disconnect end
				disconnect(obj[1])
				disconnect(obj[2])
			end
		end
		
		for obj in next,newNilRoots do
			if not nilRoots[obj] then
				nilRoots[obj] = {
					connect(obj.DescendantAdded,addObject),
					connect(obj.DescendantRemoving,removeObject)
				}
			end
		end]]

		--nilMap = newNilMap
		--Explorer.NilRoots = newNilRoots

		Explorer.Update()
		Explorer.Refresh()
	end

	Explorer.SetNilInstancesEnabled = function(enabled)
		Settings.Explorer.ShowNilInstances = enabled == true
		if Settings.Explorer.ShowNilInstances then
			nodes[nilNode.Obj] = nilNode
			Explorer.RefreshNilInstances()
		else
			Settings.Explorer.SearchNilInstances = false
			Explorer.HideNilInstances()
		end
	end

	Explorer.GetInstancePath = function(obj)
		local ffc = game.FindFirstChild
		local getCh = game.GetChildren
		local path = ""
		local curObj = obj
		local ts = tostring
		local match = string.match
		local gsub = string.gsub
		local tableFind = table.find
		local useGetCh = Settings.Explorer.CopyPathUseGetChildren
		local formatLuaString = Lib.FormatLuaString

		while curObj do
			if curObj == game then
				path = "game"..path
				break
			end

			local className = curObj.ClassName
			local curName = ts(curObj)
			local indexName
			if match(curName,"^[%a_][%w_]*$") then
				indexName = "."..curName
			else
				local cleanName = formatLuaString(curName)
				indexName = '["'..cleanName..'"]'
			end

			local parObj = curObj.Parent
			if parObj then
				local fc = ffc(parObj,curName)
				if useGetCh and fc and fc ~= curObj then
					local parCh = getCh(parObj)
					local fcInd = tableFind(parCh,curObj)
					indexName = ":GetChildren()["..fcInd.."]"
				elseif parObj == game and API.Classes[className] and API.Classes[className].Tags.Service then
					indexName = ':GetService("'..className..'")'
				end
			elseif parObj == nil then
				local getnil = "local getNil = function(name, class) for _, v in next, getnilinstances() do if v.ClassName == class and v.Name == name then return v end end end"
				local gotnil = "\n\ngetNil(\"%s\", \"%s\")"
				indexName = getnil .. gotnil:format(curObj.Name, className)
			end

			path = indexName..path
			curObj = parObj
		end

		return path
	end

	Explorer.DefaultProps = {
		["BasePart"] = {
			Position = function(Obj)
				local Player = service.Players.LocalPlayer
				if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
					Obj.Position = (Player.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -10)).p
				end
				return Obj.Position
			end,
			Anchored = true
		},
		["GuiObject"] = {
			Position = function(Obj) return (Obj.Parent:IsA("ScreenGui") and UDim2.new(0.5, 0, 0.5, 0)) or Obj.Position end,
			Active = true
		}
	}

	Explorer.InitInsertObject = function()
		local context = Lib.ContextMenu.new()
		context.SearchEnabled = true
		context.MaxHeight = 400
		context:ApplyTheme({
			ContentColor = Settings.Theme.Main2,
			OutlineColor = Settings.Theme.Outline1,
			DividerColor = Settings.Theme.Outline1,
			TextColor = Settings.Theme.Text,
			HighlightColor = Settings.Theme.ButtonHover
		})

		local classes = {}
		for i,class in next,API.Classes do
			local tags = class.Tags
			if not tags.NotCreatable and not tags.Service then
				local rmdEntry = RMD.Classes[class.Name]
				classes[#classes+1] = {class,rmdEntry and rmdEntry.ClassCategory or "Uncategorized"}
			end
		end
		table.sort(classes,function(a,b)
			if a[2] ~= b[2] then
				return a[2] < b[2]
			else
				return a[1].Name < b[1].Name
			end
		end)

		local function defaultProps(obj)
			for class, props in Explorer.DefaultProps do
				if obj:IsA(class) then
					for prop, value in props do
						obj[prop] = (type(value) == "function" and value(obj)) or value
					end
				end
			end
		end

		local function onClick(className)
			local sList = selection.List
			local instNew = Instance.new
			for i = 1,#sList do
				local node = sList[i]
				local obj = node.Obj
				Explorer.MakeNodeVisible(node, true)
				local success, obj = pcall(instNew, className, obj)
				if success and obj then defaultProps(obj) end
			end
		end

		local lastCategory = ""
		for i = 1,#classes do
			local class = classes[i][1]
			local rmdEntry = RMD.Classes[class.Name]
			local iconInd = rmdEntry and tonumber(rmdEntry.ExplorerImageIndex) or 0
			local category = classes[i][2]

			if lastCategory ~= category then
				context:AddDivider(category)
				lastCategory = category
			end
			
			local icon
			if iconData then
				icon = iconData.Icons[class.Name] or iconData.Icons.Placeholder
			else
				icon = iconInd
			end
			context:Add({Name = class.Name, IconMap = Explorer.ClassIcons, Icon = icon, OnClick = onClick})
		end

		Explorer.InsertObjectContext = context
	end
	
	--[[
		Headers, Setups, Predicate, ObjectDefs
	]]
	local resolvedSearchClassNames = {}
	local function getSearchNameQuery(argString)
		if type(argString) ~= "string" then return "" end
		local match = string.match
		return (match(argString, "^%s*%S+%s+(.+)$") or ""):match("^%s*(.-)%s*$") or ""
	end

	local function appendNameSearchPredicate(filterData, nameQuery)
		nameQuery = tostring(nameQuery or "")
		if #nameQuery == 0 then
			return filterData
		end

		local cleanString = nameQuery:gsub("\"","\\\""):gsub("\n","\\n"):lower()
		local headers = {}
		local objectDefs = {}
		local setups = {}

		if filterData.Headers then
			for i = 1,#filterData.Headers do
				headers[#headers + 1] = filterData.Headers[i]
			end
		end
		if filterData.ObjectDefs then
			for i = 1,#filterData.ObjectDefs do
				objectDefs[#objectDefs + 1] = filterData.ObjectDefs[i]
			end
		end
		if filterData.Setups then
			for i = 1,#filterData.Setups do
				setups[#setups + 1] = filterData.Setups[i]
			end
		end

		headers[#headers + 1] = "local lower = string.lower"
		headers[#headers + 1] = "local find = string.find"
		headers[#headers + 1] = "local tostring = tostring"
		objectDefs[#objectDefs + 1] = "local lowerName = lower(tostring(obj))"

		return {
			Headers = headers,
			ObjectDefs = objectDefs,
			Setups = setups,
			Predicate = "(" .. filterData.Predicate .. ") and find(lowerName,\"" .. cleanString .. "\",1,true)"
		}
	end

	local function resolveSearchClassName(argString, allowPartial)
		if type(argString) ~= "string" then return end

		local lower = string.lower
		local find = string.find
		local match = string.match
		local classQuery = match(argString, "^%s*(%S+)")
		if not classQuery then return end
		classQuery = lower(classQuery)
		local cacheKey = (allowPartial and "partial:" or "exact:") .. classQuery
		local cached = resolvedSearchClassNames[cacheKey]
		if cached ~= nil then
			return cached or nil
		end

		local partialClassName
		for class,_ in API.Classes do
			local cName = lower(class)
			if cName == classQuery then
				resolvedSearchClassNames[cacheKey] = class
				return class
			elseif allowPartial and find(cName,classQuery,1,true) then
				partialClassName = class
			end
		end

		resolvedSearchClassNames[cacheKey] = partialClassName or false
		return partialClassName
	end

	local function buildIsAComparison(argString)
		local className = resolveSearchClassName(argString, true)
		if not className then return end

		return appendNameSearchPredicate({
			Headers = {"local isa = game.IsA"},
			Predicate = "isa(obj,'" .. className .. "')"
		}, getSearchNameQuery(argString))
	end

	local function buildClassNameComparison(argString)
		local className = resolveSearchClassName(argString, true)
		if not className then return end

		return appendNameSearchPredicate({
			Predicate = "obj.ClassName == '" .. className .. "'"
		}, getSearchNameQuery(argString))
	end

	Explorer.SearchFilters = {
		Comparison = {
			["isa"] = buildIsAComparison,
			["is"] = buildIsAComparison,
			["classname"] = buildClassNameComparison,
			["remotes"] = function(argString)
				return {
					Headers = {"local isa = game.IsA"},
					Predicate = "isa(obj,'RemoteEvent') or isa(obj,'RemoteFunction') or isa(obj,'UnreliableRemoteEvent')"
				}
			end,
			["bindables"] = function(argString)
				return {
					Headers = {"local isa = game.IsA"},
					Predicate = "isa(obj,'BindableEvent') or isa(obj,'BindableFunction')"
				}
			end,
			["rad"] = function(argString)
				local num = tonumber(argString)
				if not num then return end

				if not service.Players.LocalPlayer.Character or not service.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or not service.Players.LocalPlayer.Character.HumanoidRootPart:IsA("BasePart") then return end

				return {
					Headers = {"local isa = game.IsA", "local hrp = service.Players.LocalPlayer.Character.HumanoidRootPart"},
					Setups = {"local hrpPos = hrp.Position"},
					ObjectDefs = {"local isBasePart = isa(obj,'BasePart')"},
					Predicate = "(isBasePart and (obj.Position-hrpPos).Magnitude <= "..num..")"
				}
			end,
		},
		Specific = {
			["players"] = function()
				return function() return service.Players:GetPlayers() end
			end,
			["loadedmodules"] = function()
				return env.getloadedmodules
			end,
		},
		Default = function(argString,caseSensitive)
			local cleanString = argString:gsub("\"","\\\""):gsub("\n","\\n")
			if caseSensitive then
				return {
					Headers = {"local find = string.find"},
					ObjectDefs = {"local objName = tostring(obj)"},
					Predicate = "find(objName,\"" .. cleanString .. "\",1,true)"
				}
			else
				return {
					Headers = {"local lower = string.lower","local find = string.find","local tostring = tostring"},
					ObjectDefs = {"local lowerName = lower(tostring(obj))"},
					Predicate = "find(lowerName,\"" .. cleanString:lower() .. "\",1,true)"
				}
			end
		end,
		SpecificDefault = function(n)
			return {
				Headers = {},
				ObjectDefs = {"local isSpec"..n.." = specResults["..n.."][node]"},
				Predicate = "isSpec"..n
			}
		end,
		ColonComparison = {
			["classname"] = buildClassNameComparison,
			["is"] = buildIsAComparison,
			["isa"] = buildIsAComparison,
		},
	}

	if not env.getloadedmodules then
		Explorer.SearchFilters.Specific.loadedmodules = nil
	end

	Explorer.BuildSearchFunc = function(query, resultMap, expandMap, specificMap)
		local specFilterList,specMap = {},{}
		local finalPredicate = ""
		local rep = string.rep
		local formatQuery = query:gsub("\\.","  "):gsub('".-"',function(str) return rep(" ",#str) end)
		local headers = {}
		local objectDefs = {}
		local setups = {}
		local find = string.find
		local sub = string.sub
		local lower = string.lower
		local match = string.match
		local ops = {
			["("] = "(",
			[")"] = ")",
			["||"] = " or ",
			["&&"] = " and "
		}
		local filterCount = 0
		local compFilters = Explorer.SearchFilters.Comparison
		local colonCompFilters = Explorer.SearchFilters.ColonComparison
		local specFilters = Explorer.SearchFilters.Specific
		local init = 1
		local lastOp = nil
		local propFilterIndex = 0

		local function quoteLua(value)
			return string.format("%q", tostring(value or ""))
		end

		local function buildPropertyComparison(propName, op, rawValue)
			if not (Settings and Settings.Explorer and Settings.Explorer.AdvancedPropertySearch ~= false) then
				return nil
			end
			if type(propName) ~= "string" or propName == "" or type(op) ~= "string" then
				return nil
			end

			rawValue = tostring(rawValue or ""):match("^%s*(.-)%s*$") or ""
			if rawValue == "" then
				return nil
			end

			propFilterIndex = propFilterIndex + 1
			local idx = propFilterIndex
			local propLit = quoteLua(propName)
			local valueLit = quoteLua(rawValue)
			local lowerValue = rawValue:lower()
			local lowerLit = quoteLua(lowerValue)
			local readDef = ("local propOk%d, propVal%d = pcall(function() return obj[%s] end)"):format(idx, idx, propLit)

			if op == ">" or op == "<" or op == ">=" or op == "<=" then
				local objectDef = table.concat({
					readDef,
					("local propNum%d = tonumber(propVal%d)"):format(idx, idx),
					("local queryNum%d = tonumber(%s)"):format(idx, valueLit),
				}, "\n")
				return {
					Headers = {"local tonumber = tonumber"},
					ObjectDefs = {objectDef},
					Predicate = ("propOk%d and propNum%d and queryNum%d and propNum%d %s queryNum%d"):format(idx, idx, idx, idx, op, idx)
				}
			elseif op == "~" then
				local objectDef = table.concat({
					readDef,
					("local propText%d = lower(tostring(propVal%d))"):format(idx, idx),
				}, "\n")
				return {
					Headers = {"local tostring = tostring", "local lower = string.lower", "local find = string.find"},
					ObjectDefs = {objectDef},
					Predicate = ("propOk%d and find(propText%d,%s,1,true) ~= nil"):format(idx, idx, lowerLit)
				}
			else
				local equalsOp = (op == "=" or op == "==")
				local notEqualsOp = (op == "~=" or op == "!=")
				if not equalsOp and not notEqualsOp then
					return nil
				end

				local objectDef = table.concat({
					readDef,
					("local propNum%d = tonumber(propVal%d)"):format(idx, idx),
					("local queryNum%d = tonumber(%s)"):format(idx, valueLit),
					("local propText%d = lower(tostring(propVal%d))"):format(idx, idx),
				}, "\n")
				local equalsPredicate = ("((propNum%d and queryNum%d and propNum%d == queryNum%d) or propText%d == %s)"):format(idx, idx, idx, idx, idx, lowerLit)
				if notEqualsOp then
					equalsPredicate = ("not %s"):format(equalsPredicate)
				end
				return {
					Headers = {"local tostring = tostring", "local lower = string.lower", "local tonumber = tonumber"},
					ObjectDefs = {objectDef},
					Predicate = ("propOk%d and %s"):format(idx, equalsPredicate)
				}
			end
		end

		local function parsePropertyTerm(term)
			local propName, rest = match(term, "^([%a_][%w_]*)%s*(.+)$")
			if not propName then
				return nil
			end

			rest = rest:match("^%s*(.-)%s*$") or ""
			for _, op in {"<=", ">=", "~=", "!=", "==", "=", "<", ">", "~"} do
				if rest:sub(1, #op) == op then
					return propName, op, rest:sub(#op + 1)
				end
			end

			return nil
		end

		local function processFilter(dat)
			if dat.Headers then
				local t = dat.Headers
				for i = 1,#t do
					headers[t[i]] = true
				end
			end

			if dat.ObjectDefs then
				local t = dat.ObjectDefs
				for i = 1,#t do
					objectDefs[t[i]] = true
				end
			end

			if dat.Setups then
				local t = dat.Setups
				for i = 1,#t do
					setups[t[i]] = true
				end
			end

			finalPredicate = finalPredicate..dat.Predicate
		end

		local found = {}
		local foundData = {}
		local find = string.find
		local sub = string.sub

		local function findAll(str,pattern)
			local count = #found+1
			local init = 1
			local sz = #pattern
			local x,y,extra = find(str,pattern,init,true)
			while x do
				found[count] = x
				foundData[x] = {sz,pattern}

				count = count+1
				init = y+1
				x,y,extra = find(str,pattern,init,true)
			end
		end
		local start = tick()
		findAll(formatQuery,'&&')
		findAll(formatQuery,"||")
		findAll(formatQuery,"(")
		findAll(formatQuery,")")
		table.sort(found)
		table.insert(found,#formatQuery+1)

		local function inQuotes(str)
			local len = #str
			if sub(str,1,1) == '"' and sub(str,len,len) == '"' then
				return sub(str,2,len-1)
			end
		end

		for i = 1,#found do
			local nextInd = found[i]
			local nextData = foundData[nextInd] or {1}
			local op = ops[nextData[2]]
			local term = sub(query,init,nextInd-1)
			term = match(term,"^%s*(.-)%s*$") or "" -- Trim

			if #term > 0 then
				if sub(term,1,1) == "!" then
					term = sub(term,2)
					finalPredicate = finalPredicate.."not "
				end

				local qTerm = inQuotes(term)
				if qTerm then
					processFilter(Explorer.SearchFilters.Default(qTerm,true))
				else
					local colonSpecifier, colonArg = match(term,"^([%w_]+)%s*:%s*(.-)$")
					local colonCompFunc = colonSpecifier and colonCompFilters[lower(colonSpecifier)]
					if colonCompFunc then
						local ret = colonCompFunc(inQuotes(colonArg) or colonArg)
						if ret then
							processFilter(ret)
						else
							finalPredicate = finalPredicate.."false"
						end
					else
						local propName, propOp, propValue = parsePropertyTerm(term)
						local propFilter = propName and buildPropertyComparison(propName, propOp, inQuotes(propValue) or propValue)
						if propFilter then
							processFilter(propFilter)
						else
							local x,y = find(term,"%S+")
							if x then
								local first = sub(term,x,y)
								local specifier = sub(first,1,1) == "/" and lower(sub(first,2))
								local compFunc = specifier and compFilters[specifier]
								local specFunc = specifier and specFilters[specifier]

								if compFunc then
									local argStr = sub(term,y+2)
									local ret = compFunc(inQuotes(argStr) or argStr)
									if ret then
										processFilter(ret)
									else
										finalPredicate = finalPredicate.."false"
									end
								elseif specFunc then
									local argStr = sub(term,y+2)
									local ret = specFunc(inQuotes(argStr) or argStr)
									if ret then
										if not specMap[term] then
											specFilterList[#specFilterList + 1] = ret
											specMap[term] = #specFilterList
										end
										processFilter(Explorer.SearchFilters.SpecificDefault(specMap[term]))
									else
										finalPredicate = finalPredicate.."false"
									end
								else
									processFilter(Explorer.SearchFilters.Default(term))
								end
							end
						end
					end
				end				
			end

			if op then
				finalPredicate = finalPredicate..op
				if op == "(" and (#term > 0 or lastOp == ")") then -- Handle bracket glitch
					return
				else
					lastOp = op
				end
			end
			init = nextInd+nextData[1]
		end

		local finalSetups = ""
		local finalHeaders = ""
		local finalObjectDefs = ""

		for setup,_ in next,setups do finalSetups = finalSetups..setup.."\n" end
		for header,_ in next,headers do finalHeaders = finalHeaders..header.."\n" end
		for oDef,_ in next,objectDefs do finalObjectDefs = finalObjectDefs..oDef.."\n" end

		local template = [==[
local searchResults = searchResults
local nodes = nodes
local expandTable = expandTable
local specResults = specResults
local service = service

%s
local function search(root, step, flat)
%s
	for i = 1,#root do
		if step and not step() then return false end
		local node = root[i]
		if not node or node.Del then continue end
		local obj = node.Obj

%s

		if %s then
			if not expandTable[node] then expandTable[node] = 0 end
			searchResults[node] = true
			local parnode = node.Parent
			while parnode and (not searchResults[parnode] or expandTable[parnode] == 0) do
				expandTable[parnode] = true
				searchResults[parnode] = true
				parnode = parnode.Parent
			end
		end

		if not flat and #node > 0 and search(node, step) == false then return false end
	end
	return true
end
return search]==]

		local funcStr = template:format(finalHeaders,finalSetups,finalObjectDefs,finalPredicate)
		local s,func = pcall(loadstring,funcStr)
		if not s or not func then return nil,specFilterList end

		local env = setmetatable({["searchResults"] = resultMap or searchResults, ["nodes"] = nodes,
			["expandTable"] = expandMap or Explorer.SearchExpanded, ["specResults"] = specificMap or specResults,
			["service"] = service},{__index = getfenv()})
		setfenv(func,env)

		return func(),specFilterList
	end

	local function snapshotSearch(root, out)
		local stack = {root}
		while #stack > 0 do
			local parent = table.remove(stack)
			for i = 1,#parent do
				local node = parent[i]
				if not node.Del then
					out[#out + 1] = node
					if #node > 0 then stack[#stack + 1] = node end
				end
			end
		end
	end

	Explorer.DoSearch = function(query)
		searchEdit += 1
		searchRun += 1
		local run = searchRun
		searchPending = nil

		if #query == 0 then
			searchFunc = nil
			searchResults = {}
			specResults = {}
			Explorer.SearchExpanded = {}
			expanded = Explorer.Expanded
			Explorer.ForceUpdate()
			return
		end

		local results, expandTable, specifics = {}, {}, {}
		local pending = {}
		searchPending = pending
		local func, specFilters
		local lowerQuery = string.lower(query)

		local function defaultSearch(root, step, flat)
			for i = 1,#root do
				if step and not step() then return false end
				local node = root[i]
				if not node or node.Del then continue end
				if string.find(string.lower(tostring(node.Obj)), lowerQuery, 1, true) then
					if not expandTable[node] then expandTable[node] = 0 end
					results[node] = true
					local parent = node.Parent
					while parent and (not results[parent] or expandTable[parent] == 0) do
						expandTable[parent] = true
						results[parent] = true
						parent = parent.Parent
					end
				end
				if not flat and #node > 0 and defaultSearch(node, step) == false then return false end
			end
			return true
		end

		if Main.Elevated then
			func,specFilters = Explorer.BuildSearchFunc(query, results, expandTable, specifics)
		else
			func = defaultSearch
		end

		local deadline = os.clock() + 0.004
		local count = 0
		local function step()
			count += 1
			if count % 128 == 0 and os.clock() >= deadline then
				task.wait()
				deadline = os.clock() + 0.004
			end
			return run == searchRun and not Main.__DexExiting
		end

		local function collect()
			if specFilters then
				for i = 1,#specFilters do
					local map = {}
					specifics[i] = map
					for _, obj in specFilters[i]() do
						if not step() then return false end
						local node = nodes[obj]
						if node then map[node] = true end
					end
				end
			end

			if not func then return true end
			local snapshot = {}
			if isPinnedEnabled() then
				rebuildPinnedNodes()
				snapshotSearch(pinnedNode, snapshot)
			end
			snapshotSearch(nodes[game], snapshot)
			if isNilSearchEnabled() then snapshotSearch(nilNode, snapshot) end

			if not func(snapshot, step, true) then return false end
			local i = 1
			while i <= #pending do
				if not step() or not func({pending[i]}, step) then return false end
				i += 1
			end
			return true
		end

		local ok, done = pcall(collect)
		if searchPending == pending then searchPending = nil end
		if not ok then error(done, 0) end
		if not done or run ~= searchRun or Main.__DexExiting then return end

		searchFunc = func
		searchResults = results
		specResults = specifics
		Explorer.SearchExpanded = expandTable
		expanded = expandTable
		Explorer.ForceUpdate()
	end

	Explorer.ClearSearch = function()
		Explorer.GuiElems.SearchBar.Text = ""
		searchEdit += 1
		searchRun += 1
		searchPending = nil
		expanded = Explorer.Expanded
		searchFunc = nil
		searchResults = {}
		specResults = {}
		Explorer.SearchExpanded = {}
	end

	Explorer.InitSearch = function()
		local SearchFrame = Explorer.GuiElems.ToolBar.SearchFrame
		local searchBox = SearchFrame.SearchBox
		Explorer.GuiElems.SearchBar = searchBox
		local suggestionEntries = {}
		local suggestionButtons = {}
		local suggestionHover = false
		local suggestionPicking = false
		local searchFocused = false
		local classSuggestions = {}
		if API and type(API.Classes) == "table" then
			for className in API.Classes do
				classSuggestions[#classSuggestions + 1] = {
					Name = className,
					Lower = className:lower()
				}
			end
			table.sort(classSuggestions, function(a,b)
				return a.Name < b.Name
			end)
		end

		local suggestionFrame = createSimple("Frame", {
			Name = "Suggestions",
			BackgroundColor3 = Color3.fromRGB(18, 20, 28),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = SearchFrame,
			Position = UDim2.new(0,0,1,4),
			Size = UDim2.new(1,0,0,0),
			Visible = false,
			ZIndex = 25
		})
		createSimple("UICorner", {
			CornerRadius = UDim.new(0,6),
			Parent = suggestionFrame
		})
		createSimple("UIStroke", {
			Color = Color3.fromRGB(49, 52, 67),
			Parent = suggestionFrame,
			Thickness = 1
		})
		Main.Connect(suggestionFrame.MouseEnter, function()
			suggestionHover = true
		end)
		Main.Connect(suggestionFrame.MouseLeave, function()
			suggestionHover = false
		end)

		local function setSuggestionButtonStyle(button, index, hovering)
			local isPrimary = index == 1
			if hovering then
				button.BackgroundColor3 = Color3.fromRGB(52, 56, 76)
				button.BackgroundTransparency = 0
			elseif isPrimary then
				button.BackgroundColor3 = Color3.fromRGB(41, 44, 58)
				button.BackgroundTransparency = 0
			else
				button.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
				button.BackgroundTransparency = 1
			end
		end

		local function hideSuggestions()
			suggestionEntries = {}
			suggestionFrame.Visible = false
			suggestionFrame.Size = UDim2.new(1,0,0,0)
			for _, button in suggestionButtons do
				button.Visible = false
			end
		end

		local function getActiveClassSearch(text)
			local commaIndex
			for i = #text, 1, -1 do
				if text:sub(i,i) == "," then
					commaIndex = i
					break
				end
			end

			local prefixText = commaIndex and text:sub(1, commaIndex) or ""
			local segmentText = commaIndex and text:sub(commaIndex + 1) or text
			local leadingWhitespace = segmentText:match("^(%s*)") or ""
			local trimmedSegment = segmentText:match("^%s*(.-)%s*$") or ""
			local filterName, filterQuery = trimmedSegment:match("^([%a_]+)%s*:%s*(.-)$")
			filterName = filterName and filterName:lower()
			if filterName == "class" or filterName == "classname" or filterName == "is" or filterName == "isa" then
				return {
					Before = prefixText,
					LeadingWhitespace = leadingWhitespace,
					Filter = filterName,
					Query = filterQuery or ""
				}
			end
		end

		local function collectClassSuggestions(filterQuery)
			local lowerQuery = tostring(filterQuery or ""):lower()
			if #lowerQuery == 0 then
				return {}
			end

			local prefixMatches = {}
			local containsMatches = {}
			for _, entry in classSuggestions do
				local position = entry.Lower:find(lowerQuery, 1, true)
				if position then
					if position == 1 then
						prefixMatches[#prefixMatches + 1] = entry.Name
					else
						containsMatches[#containsMatches + 1] = entry.Name
					end
				end
			end

			local results = {}
			for _, name in prefixMatches do
				results[#results + 1] = name
				if #results >= 6 then
					return results
				end
			end
			for _, name in containsMatches do
				results[#results + 1] = name
				if #results >= 6 then
					break
				end
			end

			return results
		end

		local function applySuggestion(className)
			local activeSearch = getActiveClassSearch(searchBox.Text or "")
			if not activeSearch then
				hideSuggestions()
				return
			end

			local newText = activeSearch.Before .. activeSearch.LeadingWhitespace .. activeSearch.Filter .. ":" .. className
			suggestionPicking = false
			searchBox.Text = newText
			hideSuggestions()
			Explorer.DoSearch(newText)
			task.defer(function()
				pcall(function()
					searchBox:CaptureFocus()
				end)
			end)
		end

		local function ensureSuggestionButton(index)
			local button = suggestionButtons[index]
			if button then
				return button
			end

			button = createSimple("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = Color3.fromRGB(18, 20, 28),
				BorderSizePixel = 0,
				Font = Enum.Font.SourceSans,
				Name = "Suggestion" .. index,
				Parent = suggestionFrame,
				Position = UDim2.new(0,6,0,5 + (index - 1) * 24),
				Size = UDim2.new(1,-12,0,22),
				Text = "",
				TextColor3 = Color3.fromRGB(235, 235, 235),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 26
			})
			createSimple("UICorner", {
				CornerRadius = UDim.new(0,6),
				Parent = button
			})
			Main.Connect(button.MouseEnter, function()
				suggestionHover = true
				setSuggestionButtonStyle(button, index, true)
			end)
			Main.Connect(button.MouseLeave, function()
				suggestionHover = false
				setSuggestionButtonStyle(button, index, false)
			end)
			Main.Connect(button.MouseButton1Down, function()
				suggestionPicking = true
			end)
			Main.Connect(button.MouseButton1Click, function()
				local selected = suggestionEntries[index]
				if selected then
					applySuggestion(selected)
				end
			end)
			suggestionButtons[index] = button
			return button
		end

		local function updateSuggestions()
			if not searchFocused then
				hideSuggestions()
				return
			end

			local activeSearch = getActiveClassSearch(searchBox.Text or "")
			if not activeSearch then
				hideSuggestions()
				return
			end

			local results = collectClassSuggestions(activeSearch.Query)
			if #results == 0 then
				hideSuggestions()
				return
			end

			suggestionEntries = results
			suggestionFrame.Visible = true
			suggestionFrame.Size = UDim2.new(1,0,0,10 + #results * 24)
			for index = 1, #results do
				local button = ensureSuggestionButton(index)
				button.Text = results[index]
				button.Visible = true
				button.Position = UDim2.new(0,6,0,5 + (index - 1) * 24)
				setSuggestionButtonStyle(button, index, false)
			end
			for index = #results + 1, #suggestionButtons do
				suggestionButtons[index].Visible = false
			end
		end

		Lib.ViewportTextBox.convert(searchBox)

		Main.Connect(searchBox:GetPropertyChangedSignal("Text"), function()
			updateSuggestions()
			if autoUpdateSearch then
				searchEdit += 1
				searchRun += 1
				searchPending = nil
				local edit = searchEdit
				task.delay(0.15, function()
					if edit == searchEdit and autoUpdateSearch then
						Explorer.DoSearch(searchBox.Text)
					end
				end)
			end
		end)

		Main.Connect(searchBox.Focused, function()
			searchFocused = true
			updateSuggestions()
		end)

		Main.Connect(searchBox.FocusLost, function()
			searchFocused = false
			Explorer.DoSearch(searchBox.Text)
			task.delay(0.1, function()
				if (not searchFocused) and (not suggestionHover) and (not suggestionPicking) then
					hideSuggestions()
				end
				suggestionPicking = false
			end)
		end)
	end

	Explorer.InitEntryTemplate = function()
		entryTemplate = create({
			{1,"TextButton",{AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,BorderColor3=Color3.new(0,0,0),Font=3,Name="Entry",Position=UDim2.new(0,1,0,1),Size=UDim2.new(0,250,0,20),Text="",TextSize=14,}},
			{2,"Frame",{BackgroundColor3=Color3.new(0.04313725605607,0.35294118523598,0.68627452850342),BackgroundTransparency=1,BorderColor3=Color3.new(0.33725491166115,0.49019610881805,0.73725491762161),BorderSizePixel=0,Name="Indent",Parent={1},Position=UDim2.new(0,20,0,0),Size=UDim2.new(1,-20,1,0),}},
			{3,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="EntryName",Parent={2},Position=UDim2.new(0,26,0,0),Size=UDim2.new(1,-26,1,0),Text="Workspace",TextColor3=Color3.new(0.86274516582489,0.86274516582489,0.86274516582489),TextSize=14,TextXAlignment=0,}},
			{4,"TextButton",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ClipsDescendants=true,Font=3,Name="Expand",Parent={2},Position=UDim2.new(0,-20,0,0),Size=UDim2.new(0,20,0,20),Text="",TextSize=14,}},
			{5,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image=Main.ResolveAsset("rbxassetid://5642383285"),ImageRectOffset=Vector2.new(144,16),ImageRectSize=Vector2.new(16,16),Name="Icon",Parent={4},Position=UDim2.new(0,2,0,2),ScaleType=4,Size=UDim2.new(0,16,0,16),}},
			{6,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ImageRectOffset=Vector2.new(304,0),ImageRectSize=Vector2.new(16,16),Name="Icon",Parent={2},Position=UDim2.new(0,4,0,2),ScaleType=4,Size=UDim2.new(0,16,0,16),}},
		})

		local sys = Lib.ClickSystem.new()
		sys.AllowedButtons = {1,2}
		Main.Connect(sys.OnDown, function(item,combo,button)
			local ind = table.find(listEntries,item)
			if not ind then return end
			local node = tree[ind + Explorer.Index]
			if not node then return end

			local entry = listEntries[ind]

			if button == 1 then
				if combo == 2 then
					if node.Obj:IsA("LuaSourceContainer") then
						ScriptViewer.ViewScript(node.Obj)
					elseif #node > 0 and expanded[node] ~= 0 then
						expanded[node] = not expanded[node]
						Explorer.Update()
					end
				end

				if Properties.SelectObject(node.Obj) then
					sys.IsRenaming = false
					return
				end

				sys.IsRenaming = selection.Map[node] and Settings.Explorer.ClickToRename == true

				if Lib.IsShiftDown() then
					if not selection.Piviot then return end

					local fromIndex = table.find(tree,selection.Piviot)
					local toIndex = table.find(tree,node)
					if not fromIndex or not toIndex then return end
					fromIndex,toIndex = math.min(fromIndex,toIndex),math.max(fromIndex,toIndex)

					local sList = selection.List
					for i = #sList,1,-1 do
						local elem = sList[i]
						if selection.ShiftSet[elem] then
							selection.Map[elem] = nil
							table.remove(sList,i)
						end
					end
					selection.ShiftSet = {}
					for i = fromIndex,toIndex do
						local elem = tree[i]
						if not selection.Map[elem] then
							selection.ShiftSet[elem] = true
							selection.Map[elem] = true
							sList[#sList+1] = elem
						end
					end
					selection.Changed:Fire()
				elseif Lib.IsCtrlDown() then
					selection.ShiftSet = {}
					if selection.Map[node] then selection:Remove(node) else selection:Add(node) end
					selection.Piviot = node
					sys.IsRenaming = false
				elseif not selection.Map[node] then
					selection.ShiftSet = {}
					selection:Set(node)
					selection.Piviot = node
				end
			elseif button == 2 then
				if Properties.SelectObject(node.Obj) then
					return
				end

				if not Lib.IsCtrlDown() and not selection.Map[node] then
					selection.ShiftSet = {}
					selection:Set(node)
					selection.Piviot = node
					Explorer.Refresh()
				end
			end

			Explorer.Refresh()
		end)

		Main.Connect(sys.OnRelease, function(item,combo,button,position)
			local ind = table.find(listEntries,item)
			if not ind then return end
			local node = tree[ind + Explorer.Index]
			if not node then return end

			if button == 1 then
				if selection.Map[node] and not Lib.IsShiftDown() and not Lib.IsCtrlDown() then
					selection.ShiftSet = {}
					selection:Set(node)
					selection.Piviot = node
					Explorer.Refresh()
				end

				local id = sys.ClickId
				Lib.FastWait(sys.ComboTime)
				if combo == 1 and id == sys.ClickId and sys.IsRenaming and selection.Map[node] and Settings.Explorer.ClickToRename == true then
					Explorer.SetRenamingNode(node)
				end
			elseif button == 2 then
				Explorer.ShowRightClick(position)
			end
		end)
		Explorer.ClickSystem = sys
	end

	Explorer.InitDelCleaner = function()
		coroutine.wrap(function()
			while not Main.__DexExiting do
				local count = 0
				for node in dirty do
					dirty[node] = nil
					local size = #node
					local at = 1
					for i = 1, size do
						local child = node[i]
						if not child.Del then node[at] = child at += 1 end
					end
					for i = at, size do node[i] = nil end
					node.HasDel = false
					count += 1
					if count % 128 == 0 then task.wait() end
				end
				if count > 0 and not refreshDebounce then Explorer.PerformRefresh() end
				task.wait(0.5)
			end
		end)()
	end

	Explorer.UpdateSelectionVisuals = function()
		local holder = Explorer.SelectionVisualsHolder
		local isa = game.IsA
		local clone = game.Clone
		if not holder then
			holder = Instance.new("ScreenGui")
			holder.Name = "ExplorerSelections"
			holder:SetAttribute("DexSelectionOverlay", true)
			holder.DisplayOrder = Main.DisplayOrders.Core
			holder.IgnoreGuiInset = true
			pcall(function() holder.ScreenInsets = Enum.ScreenInsets.None end)
			pcall(function() holder.ClipToDeviceSafeArea = false end)
			Lib.ShowGui(holder)
			Explorer.SelectionVisualsHolder = holder
			Explorer.SelectionVisualCons = {}

			local guiTemplate = create({
				{1,"Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Size=UDim2.new(0,100,0,100),}},
				{2,"Frame",{BackgroundColor3=Color3.new(0.04313725605607,0.35294118523598,0.68627452850342),BorderSizePixel=0,Parent={1},Position=UDim2.new(0,-1,0,-1),Size=UDim2.new(1,2,0,1),}},
				{3,"Frame",{BackgroundColor3=Color3.new(0.04313725605607,0.35294118523598,0.68627452850342),BorderSizePixel=0,Parent={1},Position=UDim2.new(0,-1,1,0),Size=UDim2.new(1,2,0,1),}},
				{4,"Frame",{BackgroundColor3=Color3.new(0.04313725605607,0.35294118523598,0.68627452850342),BorderSizePixel=0,Parent={1},Position=UDim2.new(0,-1,0,0),Size=UDim2.new(0,1,1,0),}},
				{5,"Frame",{BackgroundColor3=Color3.new(0.04313725605607,0.35294118523598,0.68627452850342),BorderSizePixel=0,Parent={1},Position=UDim2.new(1,0,0,0),Size=UDim2.new(0,1,1,0),}},
			})
			Explorer.SelectionVisualGui = guiTemplate

			local boxTemplate = Instance.new("SelectionBox")
			boxTemplate.LineThickness = 0.03
			boxTemplate.Color3 = Color3.fromRGB(0, 170, 255)
			Explorer.SelectionVisualBox = boxTemplate
		end
		holder:ClearAllChildren()

		-- Updates theme
		for i,v in Explorer.SelectionVisualGui:GetChildren() do
			v.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
		end

		local attachCons = Explorer.SelectionVisualCons
		for i = 1,#attachCons do
			attachCons[i].Destroy()
		end
		table.clear(attachCons)

		local partEnabled = Settings.Explorer.PartSelectionBox
		local guiEnabled = Settings.Explorer.GuiSelectionBox
		local selectionCap = math.max(0, tonumber(Settings.Explorer.MaxSelectionBoxes) or 1000)
		if not partEnabled and not guiEnabled then return end

		local svg = Explorer.SelectionVisualGui
		local svb = Explorer.SelectionVisualBox
		local attachTo = Lib.AttachTo
		local sList = selection.List
		local count = 1
		local boxCount = 0
		local workspaceNode = nodes[workspace]
		for i = 1,#sList do
			if selectionCap > 0 and boxCount >= selectionCap then break end
			local node = sList[i]
			local obj = node.Obj

			if node ~= workspaceNode then
				if isa(obj,"GuiObject") and guiEnabled then
					local newVisual = clone(svg)
					newVisual.Parent = holder
					attachCons[count] = attachTo(newVisual,{Target = obj, Resize = true, ScreenSpace = true})
					count = count + 1
					boxCount = boxCount + 1
				elseif isa(obj,"PVInstance") and partEnabled then
					local newBox = clone(svb)
					newBox.Adornee = obj
					newBox.Parent = holder
					boxCount = boxCount + 1
				end
			end
		end
	end

	Explorer.Destroy = function()
		Explorer.Active = false
		Explorer.Dragging = false
		searchRun += 1
		searchEdit += 1
		searchPending = nil
		searchFunc = nil
		table.clear(searchResults)
		table.clear(specResults)
		table.clear(rowClasses)
		if selection then
			table.clear(selection.List)
			table.clear(selection.Map)
		end
		for _, attach in Explorer.SelectionVisualCons or {} do pcall(attach.Destroy) end
		for _, name in {"SelectionVisualsHolder", "SelectionVisualGui", "SelectionVisualBox"} do
			local obj = Explorer[name]
			if obj then pcall(obj.Destroy, obj) Explorer[name] = nil end
		end
		local old = Explorer.OldCamera
		if old and old[1].Parent and old[1].CameraSubject == Explorer.LastSubject then
			local target = old[2]
			if target and target.Parent then old[1].CameraSubject = target end
		end
		Explorer.OldCamera = nil
		Explorer.LastSubject = nil
		table.clear(dirty)
		table.clear(nodes)
		table.clear(tree)
		table.clear(listEntries)
		table.clear(nilMap)
		table.clear(nilCons)
		table.clear(pinnedObjects)
		table.clear(pinnedMap)
		if entryTemplate then entryTemplate:Destroy() entryTemplate = nil end
		for _, node in {nilNode, pinnedNode} do
			if node.Obj then node.Obj:Destroy() end
		end
	end

	Explorer.Init = function()
		Explorer.LegacyClassIcons = Lib.IconMap.newLinear("rbxasset://textures/ClassImages.PNG", 16,16)
		
		if Settings.ClassIcon ~= nil and Settings.ClassIcon ~= "Old" then
			iconData = Lib.IconMap.getIconDataFromName(Settings.ClassIcon)
			
			Explorer.ClassIcons = Lib.IconMap.new("rbxassetid://"..tostring(iconData.MapId), iconData.IconSize * iconData.Witdh, iconData.IconSize * iconData.Height,iconData.IconSize,iconData.IconSize)
			-- move every value dict 1 behind because SetDict starts at 0 not 1 lol
			local fixed = {}
			for i,v in iconData.Icons do
				fixed[i] = v - 1
			end
			
			iconData.Icons = fixed
			Explorer.ClassIcons:SetDict(fixed)
		else
			Explorer.ClassIcons = Lib.IconMap.newLinear("rbxasset://textures/ClassImages.PNG", 16,16)
		end
		
		Explorer.MiscIcons = Main.MiscIcons

		clipboard = {}

		selection = Lib.Set.new()
		selection.ShiftSet = {}
		Main.Connect(selection.Changed, Properties.OnSelectionChanged)
		Explorer.Selection = selection

		Explorer.InitRightClick()
		Explorer.InitInsertObject()
		Explorer.SetSortingEnabled(Settings.Explorer.Sorting)
		Explorer.Expanded = {}
		Explorer.SearchExpanded = {}
		expanded = Explorer.Expanded

		nilNode.Obj.Name = "Nil Instances"
		nilNode.Locked = true
		pinnedNode.Obj.Name = "Pinned Objects"
		pinnedNode.Locked = true

		local explorerItems = create({
			{1,"Folder",{Name="ExplorerItems",}},
			{2,"Frame",{BackgroundColor3=Color3.new(0.20392157137394,0.20392157137394,0.20392157137394),BorderSizePixel=0,Name="ToolBar",Parent={1},Size=UDim2.new(1,0,0,22),}},
			{3,"Frame",{BackgroundColor3=Color3.new(0.14901961386204,0.14901961386204,0.14901961386204),BorderColor3=Color3.new(0.1176470592618,0.1176470592618,0.1176470592618),BorderSizePixel=0,Name="SearchFrame",Parent={2},Position=UDim2.new(0,3,0,1),Size=UDim2.new(1,-6,0,18),}},
			{4,"TextBox",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ClearTextOnFocus=false,Font=3,Name="SearchBox",Parent={3},PlaceholderColor3=Color3.new(0.39215689897537,0.39215689897537,0.39215689897537),PlaceholderText="Search workspace",Position=UDim2.new(0,4,0,0),Size=UDim2.new(1,-24,0,18),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,TextXAlignment=0,}},
			{5,"UICorner",{CornerRadius=UDim.new(0,2),Parent={3},}},
			{6,"UIStroke",{Thickness=1.4,Parent={3},Color=Color3.fromRGB(42,42,42)}},
			{7,"TextButton",{AutoButtonColor=false,BackgroundColor3=Color3.new(0.12549020349979,0.12549020349979,0.12549020349979),BackgroundTransparency=1,BorderSizePixel=0,Font=3,Name="Reset",Parent={3},Position=UDim2.new(1,-17,0,1),Size=UDim2.new(0,16,0,16),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,}},
			{8,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image=Main.ResolveAsset("rbxassetid://5034718129"),ImageColor3=Color3.new(0.39215686917305,0.39215686917305,0.39215686917305),Parent={7},Size=UDim2.new(0,16,0,16),}},
			{9,"TextButton",{AutoButtonColor=false,BackgroundColor3=Color3.new(0.12549020349979,0.12549020349979,0.12549020349979),BackgroundTransparency=1,BorderSizePixel=0,Font=3,Name="Refresh",Parent={2},Position=UDim2.new(1,-20,0,1),Size=UDim2.new(0,18,0,18),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,Visible=false,}},
			{10,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image=Main.ResolveAsset("rbxassetid://5642310344"),Parent={9},Position=UDim2.new(0,3,0,3),Size=UDim2.new(0,12,0,12),}},
			{11,"Frame",{BackgroundColor3=Color3.new(0.15686275064945,0.15686275064945,0.15686275064945),BorderSizePixel=0,Name="ScrollCorner",Parent={1},Position=UDim2.new(1,-16,1,-16),Size=UDim2.new(0,16,0,16),Visible=false,}},
			{12,"Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ClipsDescendants=true,Name="List",Parent={1},Position=UDim2.new(0,0,0,23),Size=UDim2.new(1,0,1,-23),}}
		})

		toolBar = explorerItems.ToolBar
		treeFrame = explorerItems.List
		stickyHeader = createSimple("TextLabel", {
			Name = "StickyHeader",
			BackgroundColor3 = Settings.Theme.Main2,
			BorderSizePixel = 0,
			Font = Enum.Font.SourceSans,
			Parent = treeFrame,
			Position = UDim2.new(0,0,0,0),
			Size = UDim2.new(1,0,0,20),
			Text = "",
			TextColor3 = Settings.Theme.Text,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = false,
			ZIndex = 5
		})
		createSimple("UIPadding", {
			PaddingLeft = UDim.new(0,6),
			Parent = stickyHeader
		})

		Explorer.GuiElems.ToolBar = toolBar
		Explorer.GuiElems.TreeFrame = treeFrame
		Explorer.GuiElems.StickyHeader = stickyHeader

		scrollV = Lib.ScrollBar.new()		
		scrollV.WheelIncrement = 3
		scrollV.Gui.Position = UDim2.new(1,-16,0,23)
		scrollV:SetScrollFrame(treeFrame)
		Main.Connect(scrollV.Scrolled, queueScrollRefresh)

		scrollH = Lib.ScrollBar.new(true)
		scrollH.Increment = 5
		scrollH.WheelIncrement = Explorer.EntryIndent
		scrollH.Gui.Position = UDim2.new(0,0,1,-16)
		Main.Connect(scrollH.Scrolled, queueScrollRefresh)

		local window = Lib.Window.new({ignoreGuiInset = false})
		Explorer.Window = window
		window:SetTitle("Explorer")
		window.GuiElems.Line.Position = UDim2.new(0,0,0,22)

		Explorer.InitEntryTemplate()
		toolBar.Parent = window.GuiElems.Content
		treeFrame.Parent = window.GuiElems.Content
		explorerItems.ScrollCorner.Parent = window.GuiElems.Content
		scrollV.Gui.Parent = window.GuiElems.Content
		scrollH.Gui.Parent = window.GuiElems.Content

		Explorer.ApplyTheme = function()
			local t = Settings and Settings.Theme
			if not t then return end
			if Explorer.Window and Explorer.Window.ApplyTheme then
				Explorer.Window:ApplyTheme()
			end
			local g = Explorer.GuiElems
			if g.ToolBar then g.ToolBar.BackgroundColor3 = t.Main2 or g.ToolBar.BackgroundColor3 end
			if g.TreeFrame then g.TreeFrame.BackgroundColor3 = t.Main1 or g.TreeFrame.BackgroundColor3 end
			if g.StickyHeader then
				g.StickyHeader.BackgroundColor3 = t.Main2 or g.StickyHeader.BackgroundColor3
				g.StickyHeader.TextColor3 = t.Text or g.StickyHeader.TextColor3
			end
			if g.ScrollCorner then g.ScrollCorner.BackgroundColor3 = t.Main1 or g.ScrollCorner.BackgroundColor3 end
			if g.SearchBar then g.SearchBar.BackgroundColor3 = t.TextBox or g.SearchBar.BackgroundColor3 end
			Explorer.Refresh()
		end

		-- Init stuff that requires the window
		Explorer.InitRenameBox()
		Explorer.InitSearch()
		Explorer.InitDelCleaner()
		Main.Connect(selection.Changed, Explorer.UpdateSelectionVisuals)
		Main.Connect(selection.Changed, Explorer.UpdateCameraFollow)

		-- Window events
		Main.Connect(window.GuiElems.Main:GetPropertyChangedSignal("AbsoluteSize"), function()
			if Explorer.Active then
				Explorer.UpdateView()
				Explorer.Refresh()
			end
		end)
		Main.Connect(window.OnActivate, function()
			Explorer.Active = true
			Explorer.UpdateView()
			Explorer.Update()
			Explorer.Refresh()
		end)
		Main.Connect(window.OnRestore, function()
			Explorer.Active = true
			Explorer.UpdateView()
			Explorer.Update()
			Explorer.Refresh()
		end)
		Main.Connect(window.OnDeactivate, function() Explorer.Active = false end)
		Main.Connect(window.OnMinimize, function() Explorer.Active = false end)

		-- Settings
		autoUpdateSearch = Settings.Explorer.AutoUpdateSearch

		-- Fill in nodes
		nodes[game] = {Obj = game}
		expanded[nodes[game]] = true

		-- Nil Instances
		nodes[pinnedNode.Obj] = pinnedNode
		if isNilInstancesEnabled() then
			nodes[nilNode.Obj] = nilNode
		end

		initialPending = {}
		Explorer.SetupConnections()

		local insts = getDescendants(game)
		local deadline = os.clock() + 0.004
		local function step(i)
			if i % 128 == 0 and os.clock() >= deadline then
				task.wait()
				deadline = os.clock() + 0.004
			end
			return not Main.__DexExiting
		end

		for i = 1,#insts do
			if not step(i) then return end
			local obj = insts[i]
			if nodes[obj] then continue end
			local parObj
			if Main.Elevated then
				parObj = ffa(obj,"Instance")
			else
				local ok, parent = pcall(ffa,obj,"Instance")
				if not ok then continue end
				parObj = parent
			end
			local par = nodes[parObj]
			if not par then
				if parObj then initialPending[obj] = true end
				continue
			end
			local newNode = {Obj = obj, Parent = par}
			nodes[obj] = newNode
			par[#par+1] = newNode
			par.Sorted = nil
		end

		local pending = initialPending
		initialPending = nil
		local count = 0
		for obj in pending do
			count += 1
			if not step(count) then return end
			if nodes[obj] then
				moveObject(obj)
			else
				local ok, parent = pcall(ffa,obj,"Instance")
				if ok and nodes[parent] then addObject(obj) end
			end
		end

		if isNilInstancesEnabled() then
			Explorer.RefreshNilInstances()
		end
	end

	return Explorer
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
