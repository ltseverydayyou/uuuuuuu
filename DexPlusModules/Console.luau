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
	local resolver = loader(game:HttpGet("https://gitlab.com/ltseverydayyou/ltseverydayyou.github.io/-/raw/main/ServiceResolver.luau"), "@ServiceResolver.luau");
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
	Console Module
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
	if Main and Main.TrackConn then
		return Main.TrackConn(conn)
	end
	return conn
end
local function main()
	local Console = {}

	local window,ConsoleFrame

	local OutputLimit = 500 -- Same as Roblox Console.


	-- Instances: 29 | Scripts: 1 | Modules: 1 | Tags: 0
	local G2L = {};

	-- StarterGui.ScreenGui
	window = Lib.Window.new()
	window:SetTitle("Console")
	window:Resize(500,400)
	Console.Window = window

	-- StarterGui.ScreenGui.Console
	ConsoleFrame = Instance.new("ImageButton", window.GuiElems.Content);
	ConsoleFrame["BorderSizePixel"] = 0;
	ConsoleFrame["AutoButtonColor"] = false;
	ConsoleFrame["BackgroundTransparency"] = 1;
	ConsoleFrame["BackgroundColor3"] = Color3.fromRGB(47, 47, 47);
	ConsoleFrame["Selectable"] = false;
	ConsoleFrame["Size"] = UDim2.new(1,0,1,0);
	ConsoleFrame["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	ConsoleFrame["Name"] = [[ConsoleFrame]];
	ConsoleFrame["Position"] = UDim2.new(0,0,0,0);


	-- StarterGui.ScreenGui.Console.CommandLine
	G2L["3"] = Lib.Frame.new().Gui--Instance.new("Frame", ConsoleFrame);
	G2L["3"].Parent = ConsoleFrame
	G2L["3"]["BorderSizePixel"] = 0;
	G2L["3"]["BackgroundColor3"] = Color3.fromRGB(37, 37, 37);
	G2L["3"]["AnchorPoint"] = Vector2.new(0.5, 1);
	G2L["3"]["ClipsDescendants"] = true;
	G2L["3"]["Size"] = UDim2.new(1, -8, 0, 22);
	G2L["3"]["Position"] = UDim2.new(0.5, 0, 1, -5);
	G2L["3"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["3"]["Name"] = [[CommandLine]];


	-- StarterGui.ScreenGui.Console.CommandLine.UIStroke
	G2L["4"] = Instance.new("UIStroke", G2L["3"]);
	G2L["4"]["Transparency"] = 0.65;
	G2L["4"]["Thickness"] = 1.25;


	-- StarterGui.ScreenGui.Console.CommandLine.ScrollingFrame
	G2L["5"] = Instance.new("ScrollingFrame", G2L["3"]);
	G2L["5"]["Active"] = true;
	G2L["5"]["ScrollingDirection"] = Enum.ScrollingDirection.X;
	G2L["5"]["BorderSizePixel"] = 0;
	G2L["5"]["CanvasSize"] = UDim2.new(0, 0, 0, 0);
	G2L["5"]["ElasticBehavior"] = Enum.ElasticBehavior.Never;
	G2L["5"]["TopImage"] = [[rbxasset://textures/ui/Scroll/scroll-middle.png]];
	G2L["5"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["5"]["HorizontalScrollBarInset"] = Enum.ScrollBarInset.Always;
	G2L["5"]["BottomImage"] = [[rbxasset://textures/ui/Scroll/scroll-middle.png]];
	G2L["5"]["AutomaticCanvasSize"] = Enum.AutomaticSize.X;
	G2L["5"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["5"]["ScrollBarImageColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["5"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["5"]["ScrollBarThickness"] = 2;
	G2L["5"]["BackgroundTransparency"] = 1;

	-- StarterGui.ScreenGui.Console.CommandLine.ScrollingFrame.TextBox
	G2L["6"] = Instance.new("TextBox", G2L["5"]);
	G2L["6"]["CursorPosition"] = -1;
	G2L["6"]["TextXAlignment"] = Enum.TextXAlignment.Left;
	G2L["6"]["PlaceholderColor3"] = Color3.fromRGB(211, 211, 211);
	G2L["6"]["BorderSizePixel"] = 0;
	G2L["6"]["TextSize"] = 13;
	G2L["6"]["TextColor3"] = Color3.fromRGB(211, 211, 211);
	G2L["6"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["6"]["FontFace"] = Font.new([[rbxasset://fonts/families/Inconsolata.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["6"]["AutomaticSize"] = Enum.AutomaticSize.X;
	G2L["6"]["ClearTextOnFocus"] = false;
	G2L["6"]["PlaceholderText"] = [[Run a command]];
	G2L["6"]["Size"] = UDim2.new(0, 246, 0, 22);
	G2L["6"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["6"]["Text"] = [[]];
	G2L["6"]["BackgroundTransparency"] = 1;


	-- StarterGui.ScreenGui.Console.CommandLine.ScrollingFrame.TextBox.UIPadding
	G2L["7"] = Instance.new("UIPadding", G2L["6"]);
	G2L["7"]["PaddingLeft"] = UDim.new(0, 7);


	-- StarterGui.ScreenGui.Console.CommandLine.ScrollingFrame.Highlight
	G2L["8"] = Instance.new("TextLabel", G2L["5"]);
	G2L["8"]["Interactable"] = false;
	G2L["8"]["ZIndex"] = 2;
	G2L["8"]["BorderSizePixel"] = 0;
	G2L["8"]["TextSize"] = 13;
	G2L["8"]["TextXAlignment"] = Enum.TextXAlignment.Left;
	G2L["8"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["8"]["FontFace"] = Font.new([[rbxasset://fonts/families/Inconsolata.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["8"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["8"]["BackgroundTransparency"] = 1;
	G2L["8"]["RichText"] = true;
	G2L["8"]["Size"] = UDim2.new(0, 246, 0, 22);
	G2L["8"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["8"]["Text"] = [[]];
	G2L["8"]["Selectable"] = true;
	G2L["8"]["AutomaticSize"] = Enum.AutomaticSize.X;
	G2L["8"]["Name"] = [[Highlight]];


	-- StarterGui.ScreenGui.Console.CommandLine.ScrollingFrame.Highlight.UIPadding
	G2L["9"] = Instance.new("UIPadding", G2L["8"]);
	G2L["9"]["PaddingLeft"] = UDim.new(0, 7);

	G2L["backgroundOutput"] = Instance.new("Frame", ConsoleFrame);
	G2L["backgroundOutput"]["BorderSizePixel"] = 0;
	G2L["backgroundOutput"]["BackgroundColor3"] = Color3.fromRGB(36, 36, 36);
	G2L["backgroundOutput"]["Name"] = [[BackgroundOutput]];
	G2L["backgroundOutput"]["AnchorPoint"] = Vector2.new(0, 0);
	G2L["backgroundOutput"]["Size"] = UDim2.new(1, -8, 1, -55);
	G2L["backgroundOutput"]["Position"] = UDim2.new(0, 4, 0, 23);
	G2L["backgroundOutput"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["backgroundOutput"]["ZIndex"] = 1;

	local scrollbar = Lib.ScrollBar.new()
	scrollbar.Gui.Parent = ConsoleFrame
	scrollbar.Gui.Size = UDim2.new(0, 16, 1, -55);
	scrollbar.Gui.Position = UDim2.new(1, -20,0, 23);
	scrollbar.Gui.Up.ZIndex = 3
	scrollbar.Gui.Down.ZIndex = 3

	-- StarterGui.ScreenGui.Console.Output
	G2L["a"] = Instance.new("ScrollingFrame", ConsoleFrame);
	G2L["a"]["Active"] = true;
	G2L["a"]["BorderSizePixel"] = 0;
	G2L["a"]["CanvasSize"] = UDim2.new(0, 0, 0, 0);
	G2L["a"]["TopImage"] = '';
	G2L["a"]["BackgroundColor3"] = Color3.fromRGB(36, 36, 36);
	G2L["a"].BackgroundTransparency = 1
	G2L["a"]["Name"] = [[Output]];
	G2L["a"]["ScrollBarImageTransparency"] = 0;
	G2L["a"]["BottomImage"] = '';
	G2L["a"]["AnchorPoint"] = Vector2.new(0, 0);
	G2L["a"]["AutomaticCanvasSize"] = Enum.AutomaticSize.Y;
	G2L["a"]["Size"] = UDim2.new(1, -8, 1, -55);
	G2L["a"]["Position"] = UDim2.new(0, 4, 0, 23);
	G2L["a"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["a"].ScrollBarImageColor3 = Color3.fromRGB(70, 70, 70)
	G2L["a"]["ScrollBarThickness"] = 16;
	G2L["a"]["ZIndex"] = 1;

	Main.Connect(G2L["a"]:GetPropertyChangedSignal("AbsoluteWindowSize"), function()
		if G2L["a"].AbsoluteCanvasSize ~= G2L["a"].AbsoluteWindowSize then
			scrollbar.Gui.Visible = true
		else
			scrollbar.Gui.Visible = false
		end
	end)

	-- StarterGui.ScreenGui.Console.Output.UIListLayout
	G2L["b"] = Instance.new("UIListLayout", G2L["a"]);
	G2L["b"]["SortOrder"] = Enum.SortOrder.LayoutOrder;


	-- StarterGui.ScreenGui.Console.Output.UIStroke
	G2L["c"] = Instance.new("UIStroke", G2L["a"]);
	G2L["c"]["Transparency"] = 0.7;
	G2L["c"]["Thickness"] = 1.25;
	G2L["c"]["Color"] = Color3.fromRGB(12, 12, 12);


	-- StarterGui.ScreenGui.Console.Output.OutputTextSize
	G2L["d"] = Instance.new("NumberValue", G2L["a"]);
	G2L["d"]["Name"] = [[OutputTextSize]];
	G2L["d"]["Value"] = 15;


	-- StarterGui.ScreenGui.Console.Output.OutputLimit
	G2L["e"] = Instance.new("NumberValue", G2L["a"]);
	G2L["e"]["Name"] = [[OutputLimit]];
	G2L["e"]["Value"] = OutputLimit;


	-- StarterGui.ScreenGui.Console.Output.UIPadding
	G2L["f"] = Instance.new("UIPadding", G2L["a"]);
	G2L["f"]["PaddingTop"] = UDim.new(0, 2);


	-- StarterGui.ScreenGui.Console.TextSizeBox
	G2L["10"] = Instance.new("Frame", ConsoleFrame);
	G2L["10"]["BorderSizePixel"] = 0;
	G2L["10"]["BackgroundColor3"] = Color3.fromRGB(37, 37, 37);
	G2L["10"]["ClipsDescendants"] = true;
	G2L["10"]["Size"] = UDim2.new(0, 37, 0, 15);
	G2L["10"]["Position"] = UDim2.new(0, 4, 0, 4);
	G2L["10"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["10"]["Name"] = [[TextSizeBox]];


	-- StarterGui.ScreenGui.Console.TextSizeBox.TextBox
	G2L["11"] = Instance.new("TextBox", G2L["10"]);
	G2L["11"]["PlaceholderColor3"] = Color3.fromRGB(108, 108, 108);
	G2L["11"]["BorderSizePixel"] = 0;
	G2L["11"]["TextWrapped"] = true;
	G2L["11"]["TextSize"] = 15;
	G2L["11"]["TextColor3"] = Color3.fromRGB(211, 211, 211);
	G2L["11"]["TextScaled"] = true;
	G2L["11"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["11"]["FontFace"] = Font.new([[rbxasset://fonts/families/Inconsolata.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["11"]["PlaceholderText"] = [[Size]];
	G2L["11"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["11"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["11"]["Text"] = [[]];
	G2L["11"]["BackgroundTransparency"] = 1;


	-- StarterGui.ScreenGui.Console.TextSizeBox.TextBox.UIPadding
	G2L["12"] = Instance.new("UIPadding", G2L["11"]);
	G2L["12"]["PaddingTop"] = UDim.new(0, 2);
	G2L["12"]["PaddingRight"] = UDim.new(0, 5);
	G2L["12"]["PaddingLeft"] = UDim.new(0, 5);
	G2L["12"]["PaddingBottom"] = UDim.new(0, 2);


	-- StarterGui.ScreenGui.Console.TextSizeBox.UIStroke
	G2L["13"] = Instance.new("UIStroke", G2L["10"]);
	G2L["13"]["Transparency"] = 0.65;
	G2L["13"]["Thickness"] = 1.25;


	-- StarterGui.ScreenGui.Console.Clear
	G2L["14"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["14"]["BorderSizePixel"] = 0;
	G2L["14"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["14"]["Size"] = UDim2.new(0, 37, 0, 15);
	G2L["14"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["14"]["Name"] = [[Clear]];
	G2L["14"]["Position"] = UDim2.new(1, -42, 0, 4);


	-- StarterGui.ScreenGui.Console.Clear.TextLabel
	G2L["15"] = Instance.new("TextLabel", G2L["14"]);
	G2L["15"]["TextWrapped"] = true;
	G2L["15"]["Interactable"] = false;
	G2L["15"]["BorderSizePixel"] = 0;
	G2L["15"]["TextSize"] = 20;
	G2L["15"]["TextScaled"] = true;
	G2L["15"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["15"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["15"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["15"]["BackgroundTransparency"] = 1;
	G2L["15"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["15"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["15"]["Text"] = [[Clear]];


	-- StarterGui.ScreenGui.Console.Clear.UIPadding
	G2L["16"] = Instance.new("UIPadding", G2L["14"]);
	G2L["16"]["PaddingTop"] = UDim.new(0, 1);
	G2L["16"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.OutputTemplate
	G2L["17"] = Instance.new("TextBox", ConsoleFrame);
	G2L["17"]["Visible"] = false;
	G2L["17"]["Active"] = false;
	G2L["17"]["Name"] = [[OutputTemplate]];
	G2L["17"]["TextXAlignment"] = Enum.TextXAlignment.Left;
	G2L["17"]["BorderSizePixel"] = 0;
	G2L["17"]["TextEditable"] = false;
	G2L["17"]["TextWrapped"] = true;
	G2L["17"]["TextSize"] = 15;
	G2L["17"]["TextColor3"] = Color3.fromRGB(171, 171, 171);
	G2L["17"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["17"]["RichText"] = true;
	G2L["17"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["17"]["AutomaticSize"] = Enum.AutomaticSize.Y;
	G2L["17"]["Selectable"] = false;
	G2L["17"]["ClearTextOnFocus"] = false;
	G2L["17"]["Size"] = UDim2.new(1, 0, 0, 1);
	G2L["17"]["Position"] = UDim2.new(0, 20, 0, 0);
	G2L["17"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["17"]["Text"] = [[(timestamp) <font color="rgb(255, 255, 255)">Output</font>]];
	G2L["17"]["BackgroundTransparency"] = 1;


	-- StarterGui.ScreenGui.Console.OutputTemplate.UIPadding
	G2L["18"] = Instance.new("UIPadding", G2L["17"]);
	G2L["18"]["PaddingRight"] = UDim.new(0, 6);
	G2L["18"]["PaddingLeft"] = UDim.new(0, 6);


	-- StarterGui.ScreenGui.Console.CtrlScroll
	G2L["19"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["19"]["BorderSizePixel"] = 0;
	G2L["19"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["19"]["Size"] = UDim2.new(0, 60, 0, 15);
	G2L["19"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["19"]["Name"] = [[CtrlScroll]];
	G2L["19"]["Position"] = UDim2.new(0, 46, 0, 4);


	-- StarterGui.ScreenGui.Console.CtrlScroll.TextLabel
	G2L["1a"] = Instance.new("TextLabel", G2L["19"]);
	G2L["1a"]["TextWrapped"] = true;
	G2L["1a"]["Interactable"] = false;
	G2L["1a"]["BorderSizePixel"] = 0;
	G2L["1a"]["TextSize"] = 20;
	G2L["1a"]["TextScaled"] = true;
	G2L["1a"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["1a"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["1a"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["1a"]["BackgroundTransparency"] = 1;
	G2L["1a"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["1a"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["1a"]["Text"] = [[Ctrl Scroll]];


	-- StarterGui.ScreenGui.Console.CtrlScroll.UIPadding
	G2L["1b"] = Instance.new("UIPadding", G2L["19"]);
	G2L["1b"]["PaddingTop"] = UDim.new(0, 1);
	G2L["1b"]["PaddingBottom"] = UDim.new(0, 1);

	-- StarterGui.ScreenGui.Console.AutoScroll
	G2L["20"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["20"]["BorderSizePixel"] = 0;
	G2L["20"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["20"]["Size"] = UDim2.new(0, 60, 0, 15);
	G2L["20"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["20"]["Name"] = [[AutoScroll]];
	G2L["20"]["Position"] = UDim2.new(0, 110, 0, 4);


	-- StarterGui.ScreenGui.Console.FilterOutput
	G2L["21"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["21"]["BorderSizePixel"] = 0;
	G2L["21"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["21"]["Size"] = UDim2.new(0, 52, 0, 15);
	G2L["21"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["21"]["Name"] = [[FilterOutput]];
	G2L["21"]["Position"] = UDim2.new(0, 174, 0, 4);


	-- StarterGui.ScreenGui.Console.FilterOutput.TextLabel
	G2L["22"] = Instance.new("TextLabel", G2L["21"]);
	G2L["22"]["TextWrapped"] = true;
	G2L["22"]["Interactable"] = false;
	G2L["22"]["BorderSizePixel"] = 0;
	G2L["22"]["TextSize"] = 20;
	G2L["22"]["TextScaled"] = true;
	G2L["22"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["22"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["22"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["22"]["BackgroundTransparency"] = 1;
	G2L["22"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["22"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["22"]["Text"] = [[Output]];


	-- StarterGui.ScreenGui.Console.FilterOutput.UIPadding
	G2L["23"] = Instance.new("UIPadding", G2L["21"]);
	G2L["23"]["PaddingTop"] = UDim.new(0, 1);
	G2L["23"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.FilterInfo
	G2L["24"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["24"]["BorderSizePixel"] = 0;
	G2L["24"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["24"]["Size"] = UDim2.new(0, 52, 0, 15);
	G2L["24"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["24"]["Name"] = [[FilterInfo]];
	G2L["24"]["Position"] = UDim2.new(0, 228, 0, 4);


	-- StarterGui.ScreenGui.Console.FilterInfo.TextLabel
	G2L["25"] = Instance.new("TextLabel", G2L["24"]);
	G2L["25"]["TextWrapped"] = true;
	G2L["25"]["Interactable"] = false;
	G2L["25"]["BorderSizePixel"] = 0;
	G2L["25"]["TextSize"] = 20;
	G2L["25"]["TextScaled"] = true;
	G2L["25"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["25"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["25"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["25"]["BackgroundTransparency"] = 1;
	G2L["25"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["25"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["25"]["Text"] = [[Info]];


	-- StarterGui.ScreenGui.Console.FilterInfo.UIPadding
	G2L["26"] = Instance.new("UIPadding", G2L["24"]);
	G2L["26"]["PaddingTop"] = UDim.new(0, 1);
	G2L["26"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.FilterWarn
	G2L["27"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["27"]["BorderSizePixel"] = 0;
	G2L["27"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["27"]["Size"] = UDim2.new(0, 52, 0, 15);
	G2L["27"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["27"]["Name"] = [[FilterWarn]];
	G2L["27"]["Position"] = UDim2.new(0, 282, 0, 4);


	-- StarterGui.ScreenGui.Console.FilterWarn.TextLabel
	G2L["28"] = Instance.new("TextLabel", G2L["27"]);
	G2L["28"]["TextWrapped"] = true;
	G2L["28"]["Interactable"] = false;
	G2L["28"]["BorderSizePixel"] = 0;
	G2L["28"]["TextSize"] = 20;
	G2L["28"]["TextScaled"] = true;
	G2L["28"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["28"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["28"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["28"]["BackgroundTransparency"] = 1;
	G2L["28"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["28"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["28"]["Text"] = [[Warn]];


	-- StarterGui.ScreenGui.Console.FilterWarn.UIPadding
	G2L["29"] = Instance.new("UIPadding", G2L["27"]);
	G2L["29"]["PaddingTop"] = UDim.new(0, 1);
	G2L["29"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.FilterError
	G2L["2a"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["2a"]["BorderSizePixel"] = 0;
	G2L["2a"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["2a"]["Size"] = UDim2.new(0, 52, 0, 15);
	G2L["2a"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["2a"]["Name"] = [[FilterError]];
	G2L["2a"]["Position"] = UDim2.new(0, 336, 0, 4);


	-- StarterGui.ScreenGui.Console.FilterError.TextLabel
	G2L["2b"] = Instance.new("TextLabel", G2L["2a"]);
	G2L["2b"]["TextWrapped"] = true;
	G2L["2b"]["Interactable"] = false;
	G2L["2b"]["BorderSizePixel"] = 0;
	G2L["2b"]["TextSize"] = 20;
	G2L["2b"]["TextScaled"] = true;
	G2L["2b"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["2b"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["2b"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["2b"]["BackgroundTransparency"] = 1;
	G2L["2b"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["2b"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["2b"]["Text"] = [[Error]];


	-- StarterGui.ScreenGui.Console.FilterError.UIPadding
	G2L["2c"] = Instance.new("UIPadding", G2L["2a"]);
	G2L["2c"]["PaddingTop"] = UDim.new(0, 1);
	G2L["2c"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.Listen
	G2L["2d"] = Instance.new("ImageButton", ConsoleFrame);
	G2L["2d"]["BorderSizePixel"] = 0;
	G2L["2d"]["BackgroundColor3"] = Color3.fromRGB(57, 57, 57);
	G2L["2d"]["Size"] = UDim2.new(0, 52, 0, 15);
	G2L["2d"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["2d"]["Name"] = [[Listen]];
	G2L["2d"]["Position"] = UDim2.new(0, 390, 0, 4);


	-- StarterGui.ScreenGui.Console.Listen.TextLabel
	G2L["2e"] = Instance.new("TextLabel", G2L["2d"]);
	G2L["2e"]["TextWrapped"] = true;
	G2L["2e"]["Interactable"] = false;
	G2L["2e"]["BorderSizePixel"] = 0;
	G2L["2e"]["TextSize"] = 20;
	G2L["2e"]["TextScaled"] = true;
	G2L["2e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["2e"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["2e"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["2e"]["BackgroundTransparency"] = 1;
	G2L["2e"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["2e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["2e"]["Text"] = [[Listen]];


	-- StarterGui.ScreenGui.Console.Listen.UIPadding
	G2L["2f"] = Instance.new("UIPadding", G2L["2d"]);
	G2L["2f"]["PaddingTop"] = UDim.new(0, 1);
	G2L["2f"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.Console.AutoScroll.TextLabel
	G2L["1e"] = Instance.new("TextLabel", G2L["20"]);
	G2L["1e"]["TextWrapped"] = true;
	G2L["1e"]["Interactable"] = false;
	G2L["1e"]["BorderSizePixel"] = 0;
	G2L["1e"]["TextSize"] = 20;
	G2L["1e"]["TextScaled"] = true;
	G2L["1e"]["BackgroundColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["1e"]["FontFace"] = Font.new([[rbxasset://fonts/families/SourceSansPro.json]], Enum.FontWeight.Regular, Enum.FontStyle.Normal);
	G2L["1e"]["TextColor3"] = Color3.fromRGB(255, 255, 255);
	G2L["1e"]["BackgroundTransparency"] = 1;
	G2L["1e"]["Size"] = UDim2.new(1, 0, 1, 0);
	G2L["1e"]["BorderColor3"] = Color3.fromRGB(0, 0, 0);
	G2L["1e"]["Text"] = [[Auto Scroll]];


	-- StarterGui.ScreenGui.Console.AutoScroll.UIPadding
	G2L["1f"] = Instance.new("UIPadding", G2L["20"]);
	G2L["1f"]["PaddingTop"] = UDim.new(0, 1);
	G2L["1f"]["PaddingBottom"] = UDim.new(0, 1);


	-- StarterGui.ScreenGui.ConsoleHandler
	G2L["1c"] = {};
	G2L["1c"]["Name"] = [[ConsoleHandler]];


	-- StarterGui.ScreenGui.ConsoleHandler.SyntaxHighlighter
	G2L["1d"] = {};
	G2L["1c"].SyntaxHighlighter = G2L["1d"];
	G2L["1d"]["Name"] = [[SyntaxHighlighter]];


	-- Require G2L wrapper
	local G2L_REQUIRE = require;
	local G2L_MODULES = {};
	local function require(Module)
		local ModuleState = G2L_MODULES[Module];
		if ModuleState then
			if not ModuleState.Required then
				ModuleState.Required = true;
				ModuleState.Value = ModuleState.Closure();
			end
			return ModuleState.Value;
		end;
		return G2L_REQUIRE(Module);
	end

	G2L_MODULES[G2L["1d"]] = {
		Closure = function()
			local script = G2L["1d"];local highlighter = {}
			local keywords = {
				lua = {
					"and", "break", "or", "else", "elseif", "if", "then", "until", "repeat", "while", "do", "for", "in", "end",
					"local", "return", "function", "export"
				},
				rbx = {
					"game", "workspace", "script", "math", "string", "table", "task", "wait", "select", "next", "Enum",
					"error", "warn", "tick", "assert", "shared", "loadstring", "tonumber", "tostring", "type",
					"typeof", "unpack", "print", "Instance", "CFrame", "Vector3", "Vector2", "Color3", "UDim", "UDim2", "Ray", "BrickColor",
					"OverlapParams", "RaycastParams", "Axes", "Random", "Region3", "Rect", "TweenInfo",
					"collectgarbage", "not", "utf8", "pcall", "xpcall", "_G", "setmetatable", "getmetatable", "os", "pairs", "ipairs"
				},
				exploit = {
					"hookmetamethod", "hookfunction", "getgc", "filtergc", "Drawing", "getgenv", "getsenv", "getrenv", "getfenv", "setfenv",
					"decompile", "saveinstance", "getrawmetatable", "setrawmetatable", "checkcaller", "cloneref", "clonefunction",
					"iscclosure", "islclosure", "isexecutorclosure", "newcclosure", "getfunctionhash", "crypt", "writefile", "appendfile", "loadfile", "readfile", "listfiles",
					"makefolder", "isfolder", "isfile", "delfile", "delfolder", "getcustomasset", "fireclickdetector", "firetouchinterest", "fireproximityprompt"
				},
				operators = {
					"#", "+", "-", "*", "%", "/", "^", "=", "~", "=", "<", ">", ",", ".", "(", ")", "{", "}", "[", "]", ";", ":"
				}
			}

			local colors = {
				numbers = Color3.fromRGB(255, 198, 0),
				boolean = Color3.fromRGB(255, 198, 0),
				operator = Color3.fromRGB(204, 204, 204),
				lua = Color3.fromRGB(132, 214, 247),
				exploit = Color3.fromRGB(171, 84, 247),
				rbx = Color3.fromRGB(248, 109, 124),
				str = Color3.fromRGB(173, 241, 132),
				comment = Color3.fromRGB(102, 102, 102),
				null = Color3.fromRGB(255, 198, 0),
				call = Color3.fromRGB(253, 251, 172),
				self_call = Color3.fromRGB(253, 251, 172),
				local_color = Color3.fromRGB(248, 109, 115),
				function_color = Color3.fromRGB(248, 109, 115),
				self_color = Color3.fromRGB(248, 109, 115),
				local_property = Color3.fromRGB(97, 161, 241),
			}

			local function createKeywordSet(keywords)
				local keywordSet = {}
				for _, keyword in keywords do
					keywordSet[keyword] = true
				end
				return keywordSet
			end

			local luaSet = createKeywordSet(keywords.lua)
			local exploitSet = createKeywordSet(keywords.exploit)
			local rbxSet = createKeywordSet(keywords.rbx)
			local operatorsSet = createKeywordSet(keywords.operators)

			local function getHighlight(tokens, index)
				local token = tokens[index]

				if colors[token .. "_color"] then
					return colors[token .. "_color"]
				end

				if tonumber(token) then
					return colors.numbers
				elseif token == "nil" then
					return colors.null
				elseif token:sub(1, 2) == "--" then
					return colors.comment
				elseif operatorsSet[token] then
					return colors.operator
				elseif luaSet[token] then
					return colors.rbx
				elseif rbxSet[token] then
					return colors.lua
				elseif exploitSet[token] then
					return colors.exploit
				elseif token:sub(1, 1) == "\"" or token:sub(1, 1) == "\'" then
					return colors.str
				elseif token == "true" or token == "false" then
					return colors.boolean
				end

				if tokens[index + 1] == "(" then
					if tokens[index - 1] == ":" then
						return colors.self_call
					end

					return colors.call
				end

				if tokens[index - 1] == "." then
					if tokens[index - 2] == "Enum" then
						return colors.rbx
					end

					return colors.local_property
				end
			end

			function highlighter.run(source)
				local tokens = {}
				local currentToken = ""

				local inString = false
				local inComment = false
				local commentPersist = false

				for i = 1, #source do
					local character = source:sub(i, i)

					if inComment then
						if character == "\n" and not commentPersist then
							table.insert(tokens, currentToken)
							table.insert(tokens, character)
							currentToken = ""

							inComment = false
						elseif source:sub(i - 1, i) == "]]" and commentPersist then
							currentToken ..= "]"

							table.insert(tokens, currentToken)
							currentToken = ""

							inComment = false
							commentPersist = false
						else
							currentToken = currentToken .. character
						end
					elseif inString then
						if character == inString and source:sub(i-1, i-1) ~= "\\" or character == "\n" then
							currentToken = currentToken .. character
							inString = false
						else
							currentToken = currentToken .. character
						end
					else
						if source:sub(i, i + 1) == "--" then
							table.insert(tokens, currentToken)
							currentToken = "-"
							inComment = true
							commentPersist = source:sub(i + 2, i + 3) == "[["
						elseif character == "\"" or character == "\'" then
							table.insert(tokens, currentToken)
							currentToken = character
							inString = character
						elseif operatorsSet[character] then
							table.insert(tokens, currentToken)
							table.insert(tokens, character)
							currentToken = ""
						elseif character:match("[%w_]") then
							currentToken = currentToken .. character
						else
							table.insert(tokens, currentToken)
							table.insert(tokens, character)
							currentToken = ""
						end
					end
				end

				table.insert(tokens, currentToken)

				local highlighted = {}

				for i, token in tokens do
					local highlight = getHighlight(tokens, i)

					if highlight then
						local syntax = string.format("<font color = \"#%s\">%s</font>", highlight:ToHex(), token:gsub("<", "&lt;"):gsub(">", "&gt;"))

						table.insert(highlighted, syntax)
					else
						table.insert(highlighted, token)
					end
				end

				return table.concat(highlighted)
			end

			return highlighter
		end;
	};

	Console.Init = function()
		-- StarterGui.ScreenGui.ConsoleHandler

		local CtrlScroll = false
		local AutoScroll = false
		local userFilters = (Main.UserSettings and Main.UserSettings.ConsoleFilters) or {}
		Main.UserSettings = Main.UserSettings or {}
		Main.UserSettings.ConsoleFilters = userFilters

		local function getFlag(name, default)
			local val = userFilters[name]
			if val == nil then
				userFilters[name] = default
				return default
			end
			return val
		end

		local function getUserBool(name, default)
			local val = Main.UserSettings[name]
			if type(val) ~= "boolean" then
				Main.UserSettings[name] = default
				return default
			end
			return val
		end

		local function getUserNumber(name, default, minValue, maxValue)
			local val = math.floor(tonumber(Main.UserSettings[name]) or default)
			val = math.clamp(val, minValue, maxValue)
			Main.UserSettings[name] = val
			return val
		end

		local listenEnabled = getFlag("Listen", true)

		local filterState = {
			[Enum.MessageType.MessageOutput] = getFlag("Output", true),
			[Enum.MessageType.MessageInfo] = getFlag("Info", true),
			[Enum.MessageType.MessageWarning] = getFlag("Warn", true),
			[Enum.MessageType.MessageError] = getFlag("Error", true)
		}

		local LogService = __lt.cs("LogService", cloneref)
		local Players = __lt.cs("Players", cloneref)
		local LocalPlayer = Players.LocalPlayer
		local Mouse = LocalPlayer:GetMouse()
		local UserInputService = __lt.cs("UserInputService", cloneref)
		local RunService = __lt.cs("RunService", cloneref)

		local consoleApp = Console
		local Console = ConsoleFrame
		local SyntaxHighlightingModule = require(G2L["1c"].SyntaxHighlighter)
		local OutputTextSize = Console.Output.OutputTextSize
		local OutputLimit = Console.Output.OutputLimit
		local displayedOutput = {}

		consoleApp.GetLogs = function(limit, filter)
			limit = math.clamp(math.floor(tonumber(limit) or 100), 1, 1000)
			local wanted = tostring(filter or ""):lower()
			local out = {}
			local startIndex = math.max(1, #displayedOutput - limit + 1)
			for i = startIndex, #displayedOutput do
				local inst = displayedOutput[i]
				if inst and inst.Parent then
					local message = tostring(inst:GetAttribute("RawMessage") or inst.Text or "")
					local messageType = tostring(inst:GetAttribute("MessageType") or "")
					if wanted == "" or message:lower():find(wanted, 1, true) or messageType:lower():find(wanted, 1, true) then
						out[#out + 1] = {
							message = message,
							messageType = messageType,
							timestamp = inst:GetAttribute("Timestamp"),
						}
					end
				end
			end
			return out
		end

		consoleApp.Run = function(source)
			source = tostring(source or "")
			if source == "" then
				return {ok = false, error = "empty source"}
			end
			local loader = loadstring or load
			if type(loader) ~= "function" then
				return {ok = false, error = "loadstring unavailable"}
			end
			local fn, compileErr = loader(source, "@DexConsoleMCP")
			if type(fn) ~= "function" then
				return {ok = false, error = tostring(compileErr)}
			end
			local results = table.pack(pcall(fn))
			if not results[1] then
				return {ok = false, error = tostring(results[2])}
			end
			local out = {}
			for i = 2, math.min(results.n, 9) do
				out[#out + 1] = {
					type = typeof(results[i]),
					value = tostring(results[i]),
				}
			end
			return {ok = true, results = out, count = math.max(0, results.n - 1)}
		end


		CtrlScroll = getUserBool("ConsoleCtrlScroll", false)
		AutoScroll = getUserBool("ConsoleAutoScroll", false)
		OutputTextSize.Value = getUserNumber("ConsoleTextSize", OutputTextSize.Value, 1, 64)
		OutputLimit.Value = getUserNumber("ConsoleOutputLimit", OutputLimit.Value, 10, 5000)

		local function Tween(obj, info, prop)
			local tween = __lt.cs("TweenService", cloneref):Create(obj, info, prop)
			__lt.cm("TweenService", "Play")
			return tween
		end



		-- MOUSE STUFFS

		local activeColor = Color3.fromRGB(11, 90, 175)
		local inactiveColor = Color3.fromRGB(56, 56, 56)

		local function setToggle(btn, state)
			if btn then
				btn.BackgroundColor3 = state and activeColor or inactiveColor
			end
		end

		local function trimOutputToLimit()
			while #displayedOutput > OutputLimit.Value do
				local oldest = table.remove(displayedOutput, 1)
				if oldest and typeof(oldest) == "Instance" then
					oldest:Destroy()
				end
			end
		end

		local function persistPreferences()
			userFilters.Output = filterState[Enum.MessageType.MessageOutput] ~= false
			userFilters.Info = filterState[Enum.MessageType.MessageInfo] ~= false
			userFilters.Warn = filterState[Enum.MessageType.MessageWarning] ~= false
			userFilters.Error = filterState[Enum.MessageType.MessageError] ~= false
			userFilters.Listen = listenEnabled
			Main.UserSettings.ConsoleCtrlScroll = CtrlScroll
			Main.UserSettings.ConsoleAutoScroll = AutoScroll
			Main.UserSettings.ConsoleOutputLimit = OutputLimit.Value
			Main.UserSettings.ConsoleTextSize = OutputTextSize.Value
			if Main.SaveUserSettings then
				Main.SaveUserSettings()
			end
		end

		setToggle(Console.CtrlScroll, CtrlScroll)
		Main.Connect(Console.CtrlScroll.MouseButton1Click, function()
			CtrlScroll = not CtrlScroll
			setToggle(Console.CtrlScroll, CtrlScroll)
			persistPreferences()
		end)

		local IsHoldingCTRL = false
		Main.Connect(UserInputService.InputBegan, function(input, gameproc)
			if not gameproc then
				if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
					IsHoldingCTRL = true
				end
			end
		end)
		Main.Connect(UserInputService.InputEnded, function(input, gameproc)
			if not gameproc then
				if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
					IsHoldingCTRL = false
				end
			end
		end)

		setToggle(Console.AutoScroll, AutoScroll)
		Main.Connect(Console.AutoScroll.MouseButton1Click, function()
			AutoScroll = not AutoScroll
			setToggle(Console.AutoScroll, AutoScroll)
			if AutoScroll then
				Console.Output.CanvasPosition = Vector2.new(0, 9e9)
			end
			persistPreferences()
		end)

		setToggle(Console.FilterOutput, filterState[Enum.MessageType.MessageOutput])
		setToggle(Console.FilterInfo, filterState[Enum.MessageType.MessageInfo])
		setToggle(Console.FilterWarn, filterState[Enum.MessageType.MessageWarning])
		setToggle(Console.FilterError, filterState[Enum.MessageType.MessageError])
		setToggle(Console.Listen, listenEnabled)
		persistPreferences()

		local function refreshVisibility()
			for i = #displayedOutput, 1, -1 do
				local inst = displayedOutput[i]
				if not inst or not inst.Parent then
					table.remove(displayedOutput, i)
				else
					local mt = inst:GetAttribute("MessageType")
					local enumType = mt and Enum.MessageType[mt]
					local enabled = enumType and filterState[enumType]
					inst.Visible = enabled ~= false
				end
			end
		end

		local function toggleFilter(enumType, btn)
			filterState[enumType] = not filterState[enumType]
			setToggle(btn, filterState[enumType])
			refreshVisibility()
			persistPreferences()
		end

		Main.Connect(Console.FilterOutput.MouseButton1Click, function()
			toggleFilter(Enum.MessageType.MessageOutput, Console.FilterOutput)
		end)
		Main.Connect(Console.FilterInfo.MouseButton1Click, function()
			toggleFilter(Enum.MessageType.MessageInfo, Console.FilterInfo)
		end)
		Main.Connect(Console.FilterWarn.MouseButton1Click, function()
			toggleFilter(Enum.MessageType.MessageWarning, Console.FilterWarn)
		end)
		Main.Connect(Console.FilterError.MouseButton1Click, function()
			toggleFilter(Enum.MessageType.MessageError, Console.FilterError)
		end)

		Main.Connect(Console.Listen.MouseButton1Click, function()
			listenEnabled = not listenEnabled
			setToggle(Console.Listen, listenEnabled)
			persistPreferences()
		end)

		consoleApp.SetTextSize = function(size)
			local n = math.clamp(math.floor(tonumber(size) or OutputTextSize.Value), 1, 64)
			OutputTextSize.Value = n
		end

		consoleApp.SetOutputLimit = function(limit)
			local n = math.clamp(math.floor(tonumber(limit) or OutputLimit.Value), 10, 5000)
			OutputLimit.Value = n
			trimOutputToLimit()
			persistPreferences()
		end

		consoleApp.SetCtrlScrollEnabled = function(state)
			CtrlScroll = state == true
			setToggle(Console.CtrlScroll, CtrlScroll)
			persistPreferences()
		end

		consoleApp.SetAutoScrollEnabled = function(state)
			AutoScroll = state == true
			setToggle(Console.AutoScroll, AutoScroll)
			if AutoScroll then
				Console.Output.CanvasPosition = Vector2.new(0, 9e9)
			end
			persistPreferences()
		end

		local scrollConsoleInput
		-- Console part
		Console.TextSizeBox.TextBox.Text = tostring(OutputTextSize.Value)
		consoleApp.Destroy = function()
			if scrollConsoleInput then scrollConsoleInput:Disconnect() end
			for _, row in displayedOutput do row:Destroy() end
			table.clear(displayedOutput)
		end

		Main.Connect(Console.TextSizeBox.TextBox:GetPropertyChangedSignal("Text"), function()
			local tonum = tonumber(Console.TextSizeBox.TextBox.Text)
			if tonum then
				OutputTextSize.Value = math.clamp(math.floor(tonum), 1, 64)
			end
		end)
		Main.Connect(OutputTextSize:GetPropertyChangedSignal("Value"), function()
			local clamped = math.clamp(math.floor(OutputTextSize.Value), 1, 64)
			if OutputTextSize.Value ~= clamped then
				OutputTextSize.Value = clamped
				return
			end
			Console.TextSizeBox.TextBox.Text = tostring(OutputTextSize.Value)
			for _, row in displayedOutput do row.TextSize = OutputTextSize.Value end
			persistPreferences()
		end)

		Main.Connect(Console.Output.MouseEnter, function()
			if scrollConsoleInput then scrollConsoleInput:Disconnect() end
			scrollConsoleInput = Main.Connect(UserInputService.InputChanged, function(input)
				if CtrlScroll and input.UserInputType == Enum.UserInputType.MouseWheel and IsHoldingCTRL == true then
					Console.Output.ScrollingEnabled = false
					local newTextSize = OutputTextSize.Value + input.Position.Z
					if newTextSize >= 1 then
						OutputTextSize.Value = newTextSize
					end
				else
					Console.Output.ScrollingEnabled = true
				end
			end)
		end)
		Main.Connect(Console.Output.MouseLeave, function()
			if scrollConsoleInput then
				scrollConsoleInput:Disconnect()
				scrollConsoleInput = nil
			end
		end)


		Main.Connect(Console.Clear.MouseButton1Click, function()
			for _, log in Console.Output:GetChildren() do
				if log:IsA("TextBox") then
					log:Destroy()
				end
			end
			if table.clear then
				table.clear(displayedOutput)
			else
				for i = #displayedOutput, 1, -1 do
					displayedOutput[i] = nil
				end
			end
		end)

		local focussedOutput

		local function pushLog(msg, msgtype, timestamp)
			msgtype = msgtype or Enum.MessageType.MessageOutput
			local formattedText = ""
			local unformattedText = ""
			local newOutputText = Console.OutputTemplate:Clone()
			table.insert(displayedOutput, newOutputText)

			if #displayedOutput > OutputLimit.Value then
				local oldest = table.remove(displayedOutput, 1)
				if oldest and typeof(oldest) == "Instance" then
					oldest:Destroy()
				end
			end

			local timeFmt = timestamp and os.date("%H:%M:%S", timestamp) or os.date("%H:%M:%S")
			unformattedText = timeFmt..'   '..msg
			if msgtype == Enum.MessageType.MessageOutput then
				formattedText = timeFmt..'   <font color="rgb(204, 204, 204)">'..msg..'</font>'
				newOutputText.Text = formattedText
			elseif msgtype == Enum.MessageType.MessageWarning then
				formattedText = timeFmt..'   <b><font color="rgb(255, 142, 60)">'..msg..'</font></b>'
				newOutputText.Text = formattedText
			elseif msgtype == Enum.MessageType.MessageError then
				formattedText = timeFmt..'   <b><font color="rgb(255, 68, 68)">'..msg..'</font></b>'
				newOutputText.Text = formattedText
			elseif msgtype == Enum.MessageType.MessageInfo then
				formattedText = timeFmt..'   <font color="rgb(128, 215, 255)">'..msg..'</font>'
				newOutputText.Text = formattedText
			end

			newOutputText.TextSize = OutputTextSize.Value

			newOutputText:SetAttribute("MessageType", msgtype.Name or "MessageOutput")
			newOutputText:SetAttribute("RawMessage", tostring(msg))
			newOutputText:SetAttribute("Timestamp", tonumber(timestamp) or os.time())

			Main.Connect(newOutputText.Focused, function()
				focussedOutput = newOutputText
				newOutputText.Text = unformattedText
			end)
			Main.Connect(newOutputText.FocusLost, function()
				focussedOutput = nil
				newOutputText.Text = formattedText
			end)

			newOutputText.Parent = Console.Output
			newOutputText.Visible = filterState[msgtype] ~= false

			if AutoScroll then
				Console.Output.CanvasPosition = Vector2.new(0, 9e9)
			end
		end

		local historySuccess, history = pcall(function()
			return __lt.cm("LogService", "GetLogHistory")
		end)
		if historySuccess and type(history) == "table" then
			for _, entry in history do
				pushLog(entry.message or entry.Message or "", entry.messageType or entry.MessageType, entry.timestamp or entry.time)
			end
		end

		Main.Connect(LogService.MessageOut, function(msg, msgtype)
			if not listenEnabled then
				return
			end
			pushLog(msg, msgtype)
		end)

		Main.Connect(Console.Output.MouseLeave, function()
			if focussedOutput then
				focussedOutput:ReleaseFocus()
			end
		end)

		Main.Connect(Console.CommandLine.ScrollingFrame.TextBox:GetPropertyChangedSignal("Text"), function()

			local oneliner = string.gsub(Console.CommandLine.ScrollingFrame.TextBox.Text, "\n", "    ")
			if Console.CommandLine.ScrollingFrame.TextBox.Text ~= oneliner then
				Console.CommandLine.ScrollingFrame.TextBox.Text = oneliner
			end

			Console.CommandLine.ScrollingFrame.Highlight.Text = SyntaxHighlightingModule.run(Console.CommandLine.ScrollingFrame.TextBox.Text)
		end)



		Main.Connect(Console.CommandLine.ScrollingFrame.TextBox.FocusLost, function(enterPressed)
			if enterPressed and Console.CommandLine.ScrollingFrame.TextBox.Text ~= "" then
				print("> "..Console.CommandLine.ScrollingFrame.TextBox.Text)
				loadstring(Console.CommandLine.ScrollingFrame.TextBox.Text)()
			end
		end)

		consoleApp.ApplyTheme = function()
			local t = Settings and Settings.Theme
			if not t then return end
			if consoleApp.Window and consoleApp.Window.ApplyTheme then
				consoleApp.Window:ApplyTheme()
			end
			if ConsoleFrame then
				ConsoleFrame.BackgroundColor3 = t.Main1 or ConsoleFrame.BackgroundColor3
			end
			if G2L and G2L["3"] then
				G2L["3"].BackgroundColor3 = t.TextBox or G2L["3"].BackgroundColor3
			end
			if G2L and G2L["6"] then
				G2L["6"].TextColor3 = t.Text or G2L["6"].TextColor3
				G2L["6"].PlaceholderColor3 = t.PlaceholderText or G2L["6"].PlaceholderColor3
			end
		end
	end

	return Console
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
