local Themes = {}
local Utility = Import(script.Parent.Parent.Utility)
local baseTheme = Import(script.Default)
local isStudio = __lt.cs("RunService", cloneref):IsStudio()
local alreadyWarned = {}

local KNOWN_INSTANCE_NAMES = {
	"Box", "Caption", "CaptionCorner", "Caret", "ClickRegion", "Contents", "ContentsList", "DropShadow",
	"Dropdown", "DropdownCorner", "DropdownList", "DropdownPadding", "DropdownScroller", "DropdownSpeed",
	"Header", "Hotkeys", "IconButton", "IconCorners", "IconGradient", "IconImage", "IconImageCorner",
	"IconImageRatio", "IconImageScale", "IconLabel", "IconLabelContainer", "IconOverlay", "IconSpot",
	"IconSpotGradient", "Indicator", "IndicatorButton", "Inset", "Key1", "LabelContent", "Layout", "Layout1",
	"Menu", "MenuGap", "MenuUIListLayout", "Notice", "NoticeLabel", "OverlayUICorner", "Padding",
	"PaddingCenter", "PaddingLeft", "PaddingRight", "Selection", "SelectionContainer", "SelectionGradient",
	"UICorner", "UIStroke", "Widget",
}

local baseThemeProperties = {}
for _, detail in baseTheme do
	baseThemeProperties[detail[2]] = true
end

local function warnOnce(key, message)
	if alreadyWarned[key] then
		return
	end
	alreadyWarned[key] = true
	warn(`TopbarPlus: {message} (this warning only shows in Studio)`)
end

function Themes.getThemeValue(stateGroup, instanceName, property, iconState)
	if stateGroup then
		for _, detail in stateGroup do
			local checkingInstanceName, checkingPropertyName, checkingValue = unpack(detail)
			if instanceName == checkingInstanceName and property == checkingPropertyName then
				return checkingValue
			end
		end
	end
	return nil
end

function Themes.getInstanceValue(instance, property)
	local success, value = pcall(function()
		return instance[property]
	end)
	if not success then
		value = instance:GetAttribute(property)
	end
	return value
end

function Themes.getRealInstance(instance)
	if not instance:GetAttribute("IsAClippedClone") then
		return
	end
	local originalInstance = instance:FindFirstChild("OriginalInstance")
	if not originalInstance then
		return
	end
	return originalInstance.Value
end

function Themes.getClippedClone(instance)
	if not instance:GetAttribute("HasAClippedClone") then
		return
	end
	local clippedClone = instance:FindFirstChild("ClippedClone")
	if not clippedClone then
		return
	end
	return clippedClone.Value
end

function Themes.getActiveGroup(icon)

	local stateGroup = icon:getStateGroup()
	if icon.activeState ~= "Viewing" then
		return stateGroup
	end
	local underlyingState = if icon.isSelected then "Selected" else "Deselected"
	local combined = {}
	local positions = {}
	for _, detail in icon:getStateGroup(underlyingState) do
		table.insert(combined, detail)
		positions[detail[1].."-"..detail[2]] = #combined
	end
	for _, detail in stateGroup do
		local detailState = detail[4]
		if typeof(detailState) == "string" and string.lower(detailState) == "viewing" then
			local position = positions[detail[1].."-"..detail[2]]
			if position then
				combined[position] = detail
			else
				table.insert(combined, detail)
			end
		end
	end
	return combined
end

function Themes.refresh(icon, instance, specificProperty)

	if specificProperty then
		local stateGroup = Themes.getActiveGroup(icon)
		local value = Themes.getThemeValue(stateGroup, instance.Name, specificProperty) or Themes.getInstanceValue(instance, specificProperty)
		Themes.apply(icon, instance, specificProperty, value, true)
		return
	end

	local stateGroup = Themes.getActiveGroup(icon)
	if not stateGroup then
		return
	end
	local validInstances = {[instance.Name] = instance}
	for _, child in instance:GetDescendants() do
		local collective = child:GetAttribute("Collective")
		if collective then
			validInstances[collective] = child
		end
		validInstances[child.Name] = child
	end
	for _, detail in stateGroup do
		local checkingInstanceName, checkingPropertyName, checkingValue = unpack(detail)
		local instanceToUpdate = validInstances[checkingInstanceName]
		if instanceToUpdate then
			Themes.apply(icon, instanceToUpdate.Name, checkingPropertyName, checkingValue, true)
		end
	end
	return
end

function Themes.apply(icon, collectiveOrInstanceNameOrInstance, property, value, forceApply)

	if icon.isDestroyed then
		return
	end
	local instances
	local collectiveOrInstanceName = collectiveOrInstanceNameOrInstance
	if typeof(collectiveOrInstanceNameOrInstance) == "Instance" then
		instances = {collectiveOrInstanceNameOrInstance}
		collectiveOrInstanceName = collectiveOrInstanceNameOrInstance.Name
	else
		instances = icon:getInstanceOrCollective(collectiveOrInstanceNameOrInstance)
	end
	local key = collectiveOrInstanceName.."-"..property
	local customBehaviour = icon.customBehaviours[key]
	for _, instance in instances do
		local clippedClone = Themes.getClippedClone(instance)
		if clippedClone then

			table.insert(instances, clippedClone)
		end
	end
	for _, instance in instances do
		if property == "Position" and Themes.getClippedClone(instance) then

			continue
		elseif property == "Size" and Themes.getRealInstance(instance) then

			continue
		end
		local currentValue = Themes.getInstanceValue(instance, property)
		if not forceApply and value == currentValue then
			continue
		end
		if customBehaviour then
			local newValue = customBehaviour(value, instance, property)
			if newValue ~= nil then
				value = newValue
			end
		end

		local propertyToSet = if property == "Image" and typeof(value) == "Content" then "ImageContent" else property
		local success = pcall(function()
			instance[propertyToSet] = value
		end)
		if not success then

			local isExistingAttribute = instance:GetAttribute(property) ~= nil
			instance:SetAttribute(property, value)
			local isClippedClone = instance:GetAttribute("IsAClippedClone")
			if isStudio and not isClippedClone and not isExistingAttribute and not baseThemeProperties[property] then
				warnOnce(`Property-{collectiveOrInstanceName}-{property}`, `couldn't set {property} on {collectiveOrInstanceName} to {tostring(value)}. It's either not a real property or the value is the wrong type`)
			end
		end
	end
end

function Themes.getModifications(modifications)
	if typeof(modifications[1]) ~= "table" then

		modifications = {modifications}
	end
	return modifications
end

function Themes.checkModifications(modifications, icon)

	if not isStudio or typeof(modifications) ~= "table" then
		return
	end
	for _, modification in Themes.getModifications(modifications) do
		local instanceName = modification[1]
		if typeof(instanceName) == "string" and not table.find(KNOWN_INSTANCE_NAMES, instanceName) then

			task.defer(function()
				if icon and not icon.isDestroyed and #icon:getInstanceOrCollective(instanceName) > 0 then
					return
				end
				warnOnce("Instance-"..instanceName, `a theme names "{instanceName}" but no icon instance has that name, so it won't change anything`)
			end)
		end
	end
end

function Themes.merge(detail, modification, callback)
	local instanceName, property, value, stateName = table.unpack(modification)
	local checkingInstanceName, checkingPropertyName, _, checkingStateName = table.unpack(detail)
	if instanceName == checkingInstanceName and property == checkingPropertyName and Themes.statesMatch(stateName, checkingStateName) then
		detail[3] = value
		if callback then
			callback(detail)
		end
		return true
	end
	return false
end

function Themes.modify(icon, modifications, modificationsUID)
	Themes.checkModifications(modifications, icon)

	task.spawn(function()
		modificationsUID = modificationsUID or Utility.generateUID()
		modifications = Themes.getModifications(modifications)
		for _, modification in modifications do
			local instanceName, property, value, iconState = table.unpack(modification)
			if iconState == nil then

				Themes.modify(icon, {instanceName, property, value, "Selected"}, modificationsUID)
				Themes.modify(icon, {instanceName, property, value, "Viewing"}, modificationsUID)
			end
			local chosenState = Utility.formatStateName(iconState or "Deselected")
			local stateGroup = icon:getStateGroup(chosenState)
			local function nowSetIt()
				if chosenState == icon.activeState then
					Themes.apply(icon, instanceName, property, value)
				end
			end
			local function updateRecord()
				for stateName, detail in stateGroup do
					local didMerge = Themes.merge(detail, modification, function(detail)
						detail[5] = modificationsUID
						nowSetIt()
					end)
					if didMerge then
						return
					end
				end
				local detail = {instanceName, property, value, chosenState, modificationsUID}
				table.insert(stateGroup, detail)
				nowSetIt()
			end
			updateRecord()
		end
	end)
	return modificationsUID
end

function Themes.remove(icon, modificationsUID)
	for iconState, stateGroup in icon.appearance do
		for i = #stateGroup, 1, -1 do
			local detail = stateGroup[i]
			local checkingUID = detail[5]
			if checkingUID == modificationsUID then
				table.remove(stateGroup, i)
			end
		end
	end
	Themes.rebuild(icon)
end

function Themes.removeWith(icon, instanceName, property, state)
	for iconState, stateGroup in icon.appearance do
		if state == iconState or not state then
			for i = #stateGroup, 1, -1 do
				local detail = stateGroup[i]
				local detailName = detail[1]
				local detailProperty = detail[2]
				if detailName == instanceName and detailProperty == property then
					table.remove(stateGroup, i)
				end
			end
		end
	end
	Themes.rebuild(icon)
end

function Themes.change(icon)

	local stateGroup = Themes.getActiveGroup(icon)
	for _, detail in stateGroup do
		local instanceName, property, value = unpack(detail)
		Themes.apply(icon, instanceName, property, value)
	end
end

function Themes.set(icon, theme)

	local themesJanitor = icon.themesJanitor
	themesJanitor:clean()
	themesJanitor:add(icon.stateChanged:Connect(function()
		Themes.change(icon)
	end))
	if (type(theme) == "table" and rawget(theme, "__path")) or (typeof(theme) == "Instance" and theme:IsA("ModuleScript")) then
		local themeModule = theme :: ModuleScript
		theme = Import(themeModule)
	end
	if theme ~= baseTheme then
		Themes.checkModifications(theme, icon)
	end
	icon.appliedTheme = theme
	Themes.rebuild(icon)
end

function Themes.statesMatch(state1, state2)

	local state1lower = (state1 and string.lower(state1))
	local state2lower = (state2 and string.lower(state2))
	return state1lower == state2lower or not state1 or not state2
end

function Themes.rebuild(icon)

	local appliedTheme = icon.appliedTheme
	local statesArray = {"Deselected", "Selected", "Viewing"}
	local function generateTheme()
		for _, stateName in statesArray do

			local stateAppearance = {}
			local function updateDetails(theme, incomingStateName)

				if not theme then
					return
				end
				for _, detail in theme do
					local modificationsUID = detail[5]
					local detailStateName = detail[4]
					if Themes.statesMatch(incomingStateName, detailStateName) then
						local key = detail[1].."-"..detail[2]
						local newDetail = Utility.copyTable(detail)
						newDetail[5] = modificationsUID
						stateAppearance[key] = newDetail
					end
				end
			end

			if stateName == "Selected" then
				updateDetails(baseTheme, "Deselected")
			end
			updateDetails(baseTheme, "Empty")
			updateDetails(baseTheme, stateName)

			if appliedTheme ~= baseTheme then
				if stateName == "Selected" then
					updateDetails(appliedTheme, "Deselected")
				end
				updateDetails(appliedTheme, stateName)
			end

			local alreadyAppliedTheme = {}
			local alreadyAppliedGroup = icon.appearance[stateName]
			if alreadyAppliedGroup then
				for _, modifier in alreadyAppliedGroup do
					local modificationsUID = modifier[5]
					if modificationsUID ~= nil then
						local modification = {modifier[1], modifier[2], modifier[3], stateName, modificationsUID}
						table.insert(alreadyAppliedTheme, modification)
					end
				end
			end
			updateDetails(alreadyAppliedTheme, stateName)

			local finalStateAppearance = {}
			for _, detail in stateAppearance do
				table.insert(finalStateAppearance, detail)
			end
			icon.appearance[stateName] = finalStateAppearance
		end
		Themes.change(icon)
	end
	generateTheme()
end

return Themes
