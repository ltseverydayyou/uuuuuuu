local function __betterGetService(name)
	local service = game:FindService(name)
	if service then
		return service
	end
	local ok, inst = pcall(Instance.new, name)
	if ok and inst and typeof(inst) == "Instance" then
		return inst
	end
	return nil
end
local TweenService = __betterGetService("TweenService")

local TabSelector = {}

local Base = import("rbxassetid://11389137937").Base
local Tabs = Base.Tabs.Container
local Pages = Base.Body.Pages

if Tabs and Tabs.IsA and Tabs:IsA("GuiObject") then
    Tabs.Active = true
    local tabsParent = Tabs.Parent
    if tabsParent and tabsParent.IsA and tabsParent:IsA("GuiObject") then
        tabsParent.Active = true
    end
end

local MessageBox, MessageType = import("ui/controls/MessageBox")

local requiredMethods = {
    ConstantScanner = import("modules/ConstantScanner").RequiredMethods,
    UpvalueScanner = import("modules/UpvalueScanner").RequiredMethods,
    ScriptScanner = import("modules/ScriptScanner").RequiredMethods,
    ModuleScanner = import("modules/ModuleScanner").RequiredMethods,
    ClosureSpy = import("modules/ClosureSpy").RequiredMethods,
    RemoteSpy = import("modules/RemoteSpy").RequiredMethods
}

local constants = {
    fadeLength = TweenInfo.new(0.15),
    tabSelected = Color3.fromRGB(45, 45, 45),
    iconSelected = Color3.fromRGB(255, 255, 255),
    tabUnselected = Color3.fromRGB(20, 20, 20),
    iconUnselected = Color3.fromRGB(127, 127, 127)
}

local selectedTab
local selectedPage = Pages:FindFirstChild("Home")
if not selectedPage or not selectedPage:IsA("GuiObject") then
    selectedPage = Instance.new("Frame")
    selectedPage.Name = "Home"
    selectedPage.Size = UDim2.new(1, 0, 1, 0)
    selectedPage.BackgroundTransparency = 1
    selectedPage.Parent = Pages

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, -24, 1, -24)
    text.Position = UDim2.new(0, 12, 0, 12)
    text.BackgroundTransparency = 1
    text.Text = "Select a tab to get started."
    text.TextColor3 = Color3.fromRGB(180, 180, 180)
    text.TextSize = 14
    text.TextWrapped = true
    text.Parent = selectedPage
end

local function methodsCheck(methods)
    local globalMethods = oh.Methods
    local missingMethods = ""

    for methodName in methods do
        if not globalMethods[methodName] then
            missingMethods = missingMethods .. methodName .. ", "
        end
    end

    return (missingMethods ~= "" and missingMethods:sub(1, -3)) or nil
end

local animationCache = {}
local function selectTab(tabName)
    local tab = Tabs:FindFirstChild(tabName)
    local page = Pages:FindFirstChild(tabName)
    local icon = tab and tab:FindFirstChild("Icon")
    if not (tab and tab:IsA("ImageButton") and page and page:IsA("GuiObject") and icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton"))) then
        MessageBox.Show("Section unavailable", "This section is missing from the loaded interface.", MessageType.OK)
        return false
    end

    local methodsFound = requiredMethods[tabName]
    local missingMethods = methodsFound and methodsCheck(methodsFound)

    if missingMethods then
        return MessageBox.Show(
            "Your exploit does not support this section",
            "The following functions are missing from your exploit: " .. missingMethods,
            MessageType.OK
        )
    end

    local tabAnimation = selectedTab and animationCache[selectedTab]
    if tabAnimation then
        tabAnimation.unselected:Play()
        tabAnimation.iconUnselected:Play()
    end

    if selectedPage and selectedPage.Parent then selectedPage.Visible = false end
    page.Visible = true
    tab.ImageColor3 = constants.tabSelected
    icon.ImageColor3 = constants.iconSelected

    if type(oh.setStatus) == "function" then
        oh.setStatus(page.Name:sub(1, 1) .. page.Name:sub(2):gsub('%u', function(c) return ' ' .. c end))
    end
    
    selectedTab = tab
    selectedPage = page
    return true
end

for _i, tab in Tabs:GetChildren() do
    local icon = tab:FindFirstChild("Icon")
    if tab:IsA("ImageButton") and icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
        tab.Active = true
        local selected = TweenService:Create(tab, constants.fadeLength, { ImageColor3 = constants.tabSelected })
        local unselected = TweenService:Create(tab, constants.fadeLength, { ImageColor3 = constants.tabUnselected })
        local iconSelected = TweenService:Create(icon, constants.fadeLength, { ImageColor3 = constants.iconSelected })
        local iconUnselected = TweenService:Create(icon, constants.fadeLength, { ImageColor3 = constants.iconUnselected })

        animationCache[tab] = {
            selected = selected,
            unselected = unselected,
            iconSelected = iconSelected,
            iconUnselected = iconUnselected
        }

        local function onTabActivated()
            if selectedTab ~= tab and Tabs:FindFirstChild(tab.Name) then
                selectTab(tab.Name)
            end
        end

        tab.Activated:Connect(onTabActivated)

        tab.MouseEnter:Connect(function()
            if selectedPage ~= Pages:FindFirstChild(tab.Name) then
                selected:Play()
                iconSelected:Play()
            end
        end)

        tab.MouseLeave:Connect(function()
            if selectedPage ~= Pages:FindFirstChild(tab.Name) then
                unselected:Play()
                iconUnselected:Play()
            end
        end)
    end
end

TabSelector.SelectTab = selectTab
return TabSelector


