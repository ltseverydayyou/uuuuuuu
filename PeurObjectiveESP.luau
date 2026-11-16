local plr = game:GetService("Players").LocalPlayer
local pg = plr:WaitForChild("PlayerGui")

for _, name in {"ObjectiveESP", "CodePageESP"} do
    local old = pg:FindFirstChild(name)
    if old then
        old:Destroy()
    end
end

local root = Instance.new("ScreenGui")
root.Name = "ObjectiveESP"
root.ResetOnSpawn = false
root.Parent = pg

local marks = {}

local cols = {
    key = Color3.fromRGB(255, 220, 65),
    box = Color3.fromRGB(255, 140, 55),
    clue = Color3.fromRGB(75, 210, 255),
    lift = Color3.fromRGB(100, 255, 140),
    page = Color3.fromRGB(255, 90, 210),
    entity = Color3.fromRGB(255, 65, 65)
}

local function mark(obj, part, name, col, seen, pos)
    if not part or not part:IsA("BasePart") then
        return
    end

    seen[obj] = true

    local m = marks[obj]

    if m and (m.gui.Parent ~= root or m.hi.Parent ~= root) then
        m.gui:Destroy()
        m.hi:Destroy()
        marks[obj] = nil
        m = nil
    end

    if not m then
        local gui = Instance.new("BillboardGui")
        gui.Name = "Objective"
        gui.AlwaysOnTop = true
        gui.ResetOnSpawn = false
        gui.Size = UDim2.fromOffset(200, 45)
        gui.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
        gui.Adornee = part
        gui.Parent = root

        local txt = Instance.new("TextLabel")
        txt.Size = UDim2.fromScale(1, 1)
        txt.BackgroundTransparency = 1
        txt.Font = Enum.Font.GothamBold
        txt.TextSize = 14
        txt.TextStrokeTransparency = 0.1
        txt.TextColor3 = col
        txt.Parent = gui

        local hi = Instance.new("Highlight")
        hi.Adornee = obj
        hi.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hi.FillColor = col
        hi.OutlineColor = col
        hi.FillTransparency = 0.8
        hi.OutlineTransparency = 0
        hi.Parent = root

        m = {gui = gui, txt = txt, hi = hi}
        marks[obj] = m
    end

    if m.gui.Adornee ~= part then
        m.gui.Adornee = part
    end

    local text = name .. (pos and ("\n" .. math.floor((pos - part.Position).Magnitude) .. " studs") or "")

    if m.txt.Text ~= text then
        m.txt.Text = text
    end
end

local function update()
    local seen = {}
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local pos = hrp and hrp.Position

    local keys = workspace:FindFirstChild("Keys")

    if keys then
        for _, v in keys:GetChildren() do
            local p = v:FindFirstChild("KeyPart", true)

            if p and p:IsA("BasePart") and p.Transparency < 0.95 then
                mark(v, p, "KEY " .. (v.Name:match("%d+") or ""), cols.key, seen, pos)
            end
        end
    end

    local boxes = workspace:FindFirstChild("Fuses")

    if boxes then
        for _, v in boxes:GetChildren() do
            local p = v:FindFirstChildWhichIsA("ProximityPrompt", true)

            if p and p.Enabled then
                mark(v, p.Parent, p.ActionText == "UNLOCK" and "FUSE LOCKBOX" or "FUSE - " .. p.ActionText, cols.box, seen, pos)
            end
        end
    end

    local puzzles = workspace:FindFirstChild("Puzzles")

    if puzzles then
        for _, v in puzzles:GetChildren() do
            if v.Name == "CodePage" then
                local p = v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart", true)
                mark(v, p, "CODE PAGE - READ THIS", cols.page, seen, pos)
            elseif v.Name == "Keypad" or v.Name == "FuseBox" or v.Name == "ElevatorCar" then
                local p = v:FindFirstChildWhichIsA("ProximityPrompt", true)
                local part = p and p.Parent or v:FindFirstChild("EscapeZone", true)
                local name = v.Name == "Keypad" and "LIFT KEYPAD"
                    or v.Name == "FuseBox" and "FUSE BOX"
                    or "EXIT LIFT"

                mark(v, part, name, cols.lift, seen, pos)
            end
        end

        for _, v in puzzles:GetDescendants() do
            if v:IsA("BasePart") then
                local idx = v:GetAttribute("CodeIndex")

                if idx then
                    local gui = v:FindFirstChildWhichIsA("SurfaceGui")
                    local letter = gui and gui:FindFirstChild("Letter")
                    local digit = gui and gui:FindFirstChild("Digits")
                    local name = "CODE CLUE " .. idx

                    if letter and letter:IsA("TextLabel") and letter.Text:match("^[PEUR]$") then
                        name = "CODE CLUE " .. letter.Text

                        if digit and digit:IsA("TextLabel") and digit.Text:match("^%d$") then
                            name ..= " = " .. digit.Text
                        end
                    end

                    mark(v, v, name, cols.clue, seen, pos)
                end
            end
        end
    end

    local mobs = workspace:FindFirstChild("Monster")

    if mobs then
        for _, v in mobs:GetChildren() do
            if v:IsA("Model") or v:IsA("BasePart") then
                local p = v:IsA("BasePart") and v
                    or v:FindFirstChild("HumanoidRootPart", true)
                    or v:FindFirstChild("RootPart", true)
                    or v.PrimaryPart
                    or v:FindFirstChildWhichIsA("BasePart", true)

                mark(v, p, v.Name:upper(), cols.entity, seen, pos)
            end
        end
    end

    for obj, m in marks do
        if not seen[obj] then
            m.gui:Destroy()
            m.hi:Destroy()
            marks[obj] = nil
        end
    end
end

update()

task.spawn(function()
    while root.Parent do
        task.wait(0.35)

        if root.Parent then
            update()
        end
    end

    table.clear(marks)
end)
