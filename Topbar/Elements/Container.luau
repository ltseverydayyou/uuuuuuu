local hasBecomeOldTheme = false
local previousInsetHeight = 0
return function(Icon)

	local GuiService = __lt.cs("GuiService", cloneref)
	local Players =  __lt.cs("Players", cloneref)
	local UserInputService = __lt.cs("UserInputService", cloneref)
	local container = {}
	local Signal = Import(script.Parent.Parent.Packages.GoodSignal)
	local insetChanged = Icon._janitor:add(Signal.new())
	local Janitor = Import(script.Parent.Parent.Packages.Janitor)
	local humJan = Icon._janitor:add(Janitor.new())
	local function track(conn)
		return Icon._janitor:add(conn)
	end
	local guiInset = GuiService:GetGuiInset()
	local startInset = 0
	local yDownOffset = 0
	local ySizeOffset = 0
	local checkCount = 0
	local isConsoleScreen = false
	local isUsingVR = false
	local function checkInset()
		if Icon._dead then
			return
		end
		local currentHeight = GuiService.TopbarInset.Height
		local isOldTopbar = currentHeight <= 36

		isConsoleScreen = GuiService:IsTenFootInterface()
		isUsingVR = UserInputService.VREnabled
		Icon.isOldTopbar = isOldTopbar
		checkCount += 1
		if checkCount == 1 then
			task.delay(5, function()
				local localPlayer = Players.LocalPlayer
				if Icon._dead or not localPlayer then
					return
				end
				localPlayer:WaitForChild("PlayerGui")
				if checkCount == 1 and not Icon._dead then
					checkInset()
				end
			end)
		end

		if Icon.isOldTopbar and currentHeight ~= 0 and not isConsoleScreen and not isUsingVR and hasBecomeOldTheme == false then
			hasBecomeOldTheme = true
			task.defer(function()
				if Icon._dead then return end
				local themes = script.Parent.Parent.Features.Themes
				local Classic = Import(themes.Classic)
				Icon.modifyBaseTheme(Classic)

				local function decideToHideTopbar()
					if GuiService.MenuIsOpen then
						Icon.setTopbarEnabled(false, true)
					else
						Icon.setTopbarEnabled()
					end
				end
				Icon._janitor:add(GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(decideToHideTopbar))
				decideToHideTopbar()
			end)
		end

		guiInset = GuiService:GetGuiInset()
		startInset = if isOldTopbar then 12 else guiInset.Y - 50
		yDownOffset = if isOldTopbar then 2 else 0
		ySizeOffset = -2
		if GuiService.TopbarInset.Height == 0 and not hasBecomeOldTheme then
			yDownOffset += 13
			ySizeOffset = 50
		end

		insetChanged:Fire(guiInset)
		local insetHeight = guiInset.Y
		if insetHeight ~= previousInsetHeight then
			previousInsetHeight = insetHeight
			task.defer(function()
				if not Icon._dead then
					Icon.insetHeightChanged:Fire(insetHeight)
				end
			end)
		end

	end
	Icon._janitor:add(GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(checkInset))
	checkInset()

	local screenGui = Instance.new("ScreenGui")
	Icon._janitor:add(insetChanged:Connect(function()
		screenGui:SetAttribute("StartInset", startInset)
	end))
	screenGui.Name = "TopbarStandard"
	screenGui.Enabled = true
	screenGui.DisplayOrder = Icon.baseDisplayOrder
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	container[screenGui.Name] = screenGui
	Icon._janitor:add(Icon.baseDisplayOrderChanged:Connect(function()
		screenGui.DisplayOrder = Icon.baseDisplayOrder
	end))

	local holders = Instance.new("Frame")
	holders.Name = "Holders"
	holders.BackgroundTransparency = 1
	Icon._janitor:add(insetChanged:Connect(function()

		local holderSize = if isConsoleScreen and isUsingVR then UDim2.new(1, 0, 0, 36) else UDim2.new(1, 0, 1, ySizeOffset)
		holders.Position = UDim2.new(0, 0, 0, yDownOffset)
		holders.Size = holderSize
	end))
	holders.Visible = true
	holders.ZIndex = 1
	holders.Parent = screenGui

	local screenGuiCenter = screenGui:Clone()
	local holdersCenter = screenGuiCenter.Holders
	local function updateCenteredHoldersHeight()
		holdersCenter.Size = UDim2.new(1, 0, 0, GuiService.TopbarInset.Height+ySizeOffset)
	end
	screenGuiCenter.Name = "TopbarCentered"
	screenGuiCenter.DisplayOrder = Icon.baseDisplayOrder
	screenGuiCenter.ScreenInsets = Enum.ScreenInsets.None
	Icon._janitor:add(Icon.baseDisplayOrderChanged:Connect(function()
		screenGuiCenter.DisplayOrder = Icon.baseDisplayOrder
	end))
	container[screenGuiCenter.Name] = screenGuiCenter

	Icon._janitor:add(insetChanged:Connect(updateCenteredHoldersHeight))
	updateCenteredHoldersHeight()

	local screenGuiClipped = screenGui:Clone()
	screenGuiClipped.Name = screenGuiClipped.Name.."Clipped"
	screenGuiClipped.DisplayOrder = (Icon.baseDisplayOrder + 1)
	Icon._janitor:add(Icon.baseDisplayOrderChanged:Connect(function()
		screenGuiClipped.DisplayOrder = (Icon.baseDisplayOrder + 1)
	end))
	container[screenGuiClipped.Name] = screenGuiClipped

	local screenGuiCenterClipped = screenGuiCenter:Clone()
	screenGuiCenterClipped.Name = screenGuiCenterClipped.Name.."Clipped"
	screenGuiCenterClipped.DisplayOrder = (Icon.baseDisplayOrder + 1)
	Icon._janitor:add(Icon.baseDisplayOrderChanged:Connect(function()
		screenGuiCenterClipped.DisplayOrder = (Icon.baseDisplayOrder + 1)
	end))
	container[screenGuiCenterClipped.Name] = screenGuiCenterClipped

	local holderReduction = -24
	local left = Instance.new("ScrollingFrame")
	left:SetAttribute("IsAHolder", true)
	left.Name = "Left"
	Icon._janitor:add(insetChanged:Connect(function()
		left.Position = UDim2.fromOffset(startInset, 0)
	end))
	left.Size = UDim2.new(1, holderReduction, 1, 0)
	left.BackgroundTransparency = 1
	left.Visible = true
	left.ZIndex = 1
	left.Active = false
	left.ClipsDescendants = true
	left.HorizontalScrollBarInset = Enum.ScrollBarInset.None
	left.CanvasSize = UDim2.new(0, 0, 1, -1)
	left.AutomaticCanvasSize = Enum.AutomaticSize.X
	left.ScrollingDirection = Enum.ScrollingDirection.X
	left.ScrollBarThickness = 0
	left.BorderSizePixel = 0
	left.Selectable = false
	left.ScrollingEnabled = false
	left.ElasticBehavior = Enum.ElasticBehavior.Never
	left.Parent = holders

	local UIListLayout = Instance.new("UIListLayout")
	Icon._janitor:add(insetChanged:Connect(function()
		UIListLayout.Padding = UDim.new(0, startInset)
	end))
	UIListLayout.FillDirection = Enum.FillDirection.Horizontal
	UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	UIListLayout.Parent = left

	local center = left:Clone()
	Icon._janitor:add(insetChanged:Connect(function()
		center.UIListLayout.Padding = UDim.new(0, startInset)
	end))
	center.ScrollingEnabled = false
	center.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	center.Name = "Center"
	center.Parent = holdersCenter

	local right = left:Clone()
	Icon._janitor:add(insetChanged:Connect(function()
		right.UIListLayout.Padding = UDim.new(0, startInset)
	end))
	right.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	right.Name = "Right"
	right.AnchorPoint = Vector2.new(1, 0)

	local EDGE_MARGIN = 16
	right.Position = UDim2.new(1, -EDGE_MARGIN, 0, 0)
	right.Parent = holders

	local StarterGui = __lt.cs("StarterGui", cloneref)
	local HEALTH_BAR_WIDTH = 136
	local charSeq = 0
	local function updateRightOffset()
		if Icon._dead then return end
		local isHealthBarShowing = false
		local character = Players.LocalPlayer and Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
		if humanoid and not Icon.isOldTopbar and not isConsoleScreen and not isUsingVR then
			local success, isHealthEnabled = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health)
			local displayType = humanoid.HealthDisplayType
			if success and isHealthEnabled and displayType ~= Enum.HumanoidHealthDisplayType.AlwaysOff then
				isHealthBarShowing = displayType == Enum.HumanoidHealthDisplayType.AlwaysOn or humanoid.Health < humanoid.MaxHealth
			end
		end
		local healthOffset = if isHealthBarShowing then HEALTH_BAR_WIDTH else 0
		right.Position = UDim2.new(1, -EDGE_MARGIN - healthOffset, 0, 0)
		right.Size = UDim2.new(1, holderReduction - healthOffset, 1, 0)
	end
	local function trackCharacter(character)
		charSeq += 1
		local seq = charSeq
		humJan:clean()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if Icon._dead or seq ~= charSeq then return end
		if humanoid then
			humJan:add(humanoid.HealthChanged:Connect(updateRightOffset))
			humJan:add(humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateRightOffset))
			humJan:add(humanoid:GetPropertyChangedSignal("HealthDisplayType"):Connect(updateRightOffset))
		end
		updateRightOffset()
	end
	Icon._janitor:add(insetChanged:Connect(updateRightOffset))
	track(StarterGui.CoreGuiChangedSignal:Connect(function(kind)
		if kind == Enum.CoreGuiType.Health or kind == Enum.CoreGuiType.All then
			updateRightOffset()
		end
	end))
	task.defer(function()
		local localPlayer = Players.LocalPlayer
		if Icon._dead or not localPlayer then return end
		Icon._janitor:add(localPlayer.CharacterAdded:Connect(trackCharacter))
		if localPlayer.Character then
			trackCharacter(localPlayer.Character)
		end
	end)

	insetChanged:Fire(guiInset)

	return container
end
