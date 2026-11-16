local plr = game:GetService("Players").LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local UIP = loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/UIprotector.luau"))()
local parent = UIP.parent()

if not parent then
    warn("[PEUR] UI parent unavailable")
    return
end

for _, host in {parent, pg} do
    for _, name in {"ObjectiveESP", "CodePageESP"} do
        local old = host:FindFirstChild(name)
        if old then
            UIP.cleanup(old)
            old:Destroy()
        end
    end
end

local root = Instance.new("ScreenGui")
root.Name = "ObjectiveESP"
root.ResetOnSpawn = false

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

    m.name = name
    m.col = col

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

local ps = game:GetService("PathfindingService")
local prompts = game:GetService("ProximityPromptService")
local oldRoute = workspace:FindFirstChild("PeurRoute")
if oldRoute then oldRoute:Destroy() end

local route = Instance.new("Folder")
route.Name = "PeurRoute"
route.Parent = workspace
local segs = {}
local nodes = {}
local edges = {}
local navRef
local navNum = 0
local doorNum = 0
local enabled = true
local target
local visited = {}
local stage = ""
local force = true
local lastPos
local lastRun = 0
local lastChar
local busy = false

local panel = Instance.new("Frame")
panel.Name = "Route"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 8)
panel.Size = UDim2.fromOffset(280, 32)
panel.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
panel.BackgroundTransparency = 0.15
panel.Parent = root

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = panel

local function btn(name, x, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(w, 28)
    b.Position = UDim2.fromOffset(x, 2)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.Text = name
    b.Parent = panel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = b
    return b
end

local toggle = btn("Route ON", 2, 208)
local nextBtn = btn("Next", 212, 66)

local function clear()
    for _, p in segs do
        p.Transparency = 1
    end
end

local function flat(p, y)
    return Vector3.new(p.X, y, p.Z)
end

local function params(skipDoors)
    local list = {route}
    local char = plr.Character
    if char then table.insert(list, char) end

    local mob = workspace:FindFirstChild("Monster")
    if mob then table.insert(list, mob) end

    if skipDoors then
        local doors = workspace:FindFirstChild("Doors")
        if doors then table.insert(list, doors) end
    end

    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = list
    rp.RespectCanCollide = true
    return rp
end

local function ground(p, rp)
    local map = workspace:FindFirstChild("Map")
    local struct = map and map:FindFirstChild("Structure")
    local floors = struct and struct:FindFirstChild("Floors")
    local hit

    if floors then
        local fp = RaycastParams.new()
        fp.FilterType = Enum.RaycastFilterType.Include
        fp.FilterDescendantsInstances = {floors}
        hit = workspace:Raycast(p + Vector3.new(0, 5, 0), Vector3.new(0, -25, 0), fp)
    end

    hit = hit or workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -18, 0), rp)
    return hit and hit.Position
end

local function hideExit(pos)
    local spots = workspace:FindFirstChild("HidingSpots")
    if not spots then return end

    for _, v in spots:GetChildren() do
        local inside = v:FindFirstChild("Inside", true)
        local exit = v:FindFirstChild("Exit", true)

        if inside and inside:IsA("BasePart") and exit and exit:IsA("BasePart")
            and (inside.Position - pos).Magnitude < 2 then
            return exit.Position
        end
    end
end

local function line(a, b, rp)
    local d = b - a
    if d.Magnitude < 0.1 then return true end
    local side = Vector3.new(-d.Z, 0, d.X)
    if side.Magnitude > 0.1 then side = side.Unit * 0.65 end

    for _, off in {Vector3.zero, side, -side} do
        if workspace:Raycast(a + off, d, rp) then return false end
    end

    return true
end

local function build(nav, doors, y, rp)
    table.clear(nodes)
    table.clear(edges)

    if nav then
        for _, p in nav:GetChildren() do
            if p:IsA("BasePart") then
                table.insert(nodes, flat(p.Position, y))
            end
        end
    end

    if doors then
        for _, v in doors:GetChildren() do
            local cf = v:GetAttribute("ClosedCF")
            if typeof(cf) == "CFrame" then
                local p = flat(cf.Position, y)
                local dir = flat(cf.RightVector, 0)
                if dir.Magnitude > 0.1 then
                    dir = dir.Unit * 3
                    table.insert(nodes, p + dir)
                    table.insert(nodes, p - dir)
                end
            else
                local p = v:FindFirstChild("Blocker") or v:FindFirstChildWhichIsA("BasePart", true)
                if p and p:IsA("BasePart") then
                    local cf2 = p.CFrame
                    local dir = p.Size.X < p.Size.Z and cf2.RightVector or cf2.LookVector
                    dir = flat(dir, 0)
                    if dir.Magnitude > 0.1 then
                        dir = dir.Unit * 3
                        table.insert(nodes, flat(p.Position, y) + dir)
                        table.insert(nodes, flat(p.Position, y) - dir)
                    end
                end
            end
        end
    end

    for i = 1, #nodes do edges[i] = {} end

    for i = 1, #nodes do
        if not root.Parent then return end
        local a = nodes[i]
        for j = i + 1, #nodes do
            local b = nodes[j]
            local d = (a - b).Magnitude
            if d <= 38 and d > 0.05 and line(a, b, rp) then
                table.insert(edges[i], {j, d})
                table.insert(edges[j], {i, d})
            end
        end
        if i % 24 == 0 then task.wait() end
    end
end

local function graph(a, b, rp)
    local dist, prev, done = {}, {}, {}
    local best, near = nil, (a - b).Magnitude
    local finish

    for i, p in nodes do
        local d = (a - p).Magnitude
        if d <= 55 and line(a, p, rp) then dist[i] = d end
    end

    for _ = 1, #nodes do
        local idx, low
        for i, d in dist do
            if not done[i] and (not low or d < low) then
                idx, low = i, d
            end
        end
        if not idx then break end

        done[idx] = true
        local p = nodes[idx]
        local rem = (p - b).Magnitude

        if rem < near then best, near = idx, rem end

        if rem <= 55 and line(p, b, rp) then
            local cost = low + rem
            if not finish or cost < finish[2] then finish = {idx, cost} end
        end

        if finish and low >= finish[2] then break end

        for _, edge in edges[idx] do
            local j, cost = edge[1], low + edge[2]
            if not done[j] and (not dist[j] or cost < dist[j]) then
                dist[j], prev[j] = cost, idx
            end
        end
    end

    local idx = finish and finish[1] or best
    if not idx then return {a}, false end

    local pts = {}
    while idx do
        table.insert(pts, 1, nodes[idx])
        idx = prev[idx]
    end
    table.insert(pts, 1, a)
    if finish then table.insert(pts, b) end
    return pts, finish ~= nil
end

local function native(a, b)
    local path = ps:CreatePath({
        AgentRadius = 1,
        AgentHeight = 4,
        AgentCanJump = false,
        WaypointSpacing = 4,
        PathSettings = {SupportPartialPath = true}
    })
    local ok = pcall(path.ComputeAsync, path, a, b)
    local pts, full = {}, false

    if ok then
        full = path.Status == Enum.PathStatus.Success
        for _, wp in path:GetWaypoints() do
            table.insert(pts, wp.Position)
        end
    end

    path:Destroy()
    return pts, full
end

local function draw(pts, col, rp)
    local count = 0
    local last

    for _, p in pts do
        local hit = ground(p, rp)
        local at = hit and hit + Vector3.new(0, 0.24, 0) or p - Vector3.new(0, 2.9, 0)
        if last then
            local d = (at - last).Magnitude
            if d > 0.15 then
                count += 1
                local part = segs[count]
                if not part then
                    part = Instance.new("Part")
                    part.Name = "RouteLine"
                    part.Anchored = true
                    part.CanCollide = false
                    part.CanTouch = false
                    part.CanQuery = false
                    part.CastShadow = false
                    part.Material = Enum.Material.Neon
                    part.Parent = route
                    segs[count] = part
                end
                part.Color = col
                part.Transparency = 0
                part.Size = Vector3.new(0.65, 0.16, d + 0.15)
                part.CFrame = CFrame.lookAt((last + at) * 0.5, at)
            end
        end
        last = at
    end

    for i = count + 1, #segs do segs[i].Transparency = 1 end
end

local function objective()
    local ui = pg:FindFirstChild("MonochromeUI")
    local hud = ui and ui:FindFirstChild("HUD")
    local obj = hud and hud:FindFirstChild("Objective")
    local main = obj and obj:FindFirstChild("Main", true)
    return main and main:IsA("TextLabel") and main.Text:lower() or ""
end

local function rank(m, text)
    local n = m.name or ""
    if text:find("page", 1, true) then
        return m.col == cols.page and 0 or 3
    elseif text:find("code", 1, true) and not text:find("enter", 1, true) and not text:find("keypad", 1, true) then
        return (m.col == cols.clue or m.col == cols.page) and 0 or 3
    elseif text:find("keypad", 1, true) or text:find("enter", 1, true) and text:find("code", 1, true) then
        return n == "LIFT KEYPAD" and 0 or 3
    elseif text:find("escape", 1, true) then
        return n == "EXIT LIFT" and 0 or 3
    elseif text:find("insert", 1, true) or text:find("restore", 1, true) then
        return n == "FUSE BOX" and 0 or 3
    end

    if m.col == cols.key or m.col == cols.box then return 0 end
    if m.col == cols.clue or m.col == cols.page then return 1 end
    if n == "FUSE BOX" or n == "LIFT KEYPAD" then return 2 end
    return 3
end

local function pick(pos)
    local text = objective()
    if text ~= stage then
        stage = text
        table.clear(visited)
        target = nil
    end

    if target and marks[target] and marks[target].gui.Adornee then return target end

    local best, score
    for obj, m in marks do
        local p = m.gui.Adornee
        if p and m.col ~= cols.entity and not visited[obj] then
            local cost = rank(m, text) * 10000 + (pos - p.Position).Magnitude
            if not score or cost < score then best, score = obj, cost end
        end
    end

    if not best and next(visited) then
        table.clear(visited)
        return pick(pos)
    end

    target = best
    return target
end

local function reroute(hrp)
    local pos = hrp.Position
    local obj = pick(pos)
    local m = obj and marks[obj]
    local part = m and m.gui.Adornee
    if not part then clear(); toggle.Text = "Route: no objective"; return end

    local rp = params(false)
    local plan = params(true)
    local exit = hideExit(pos)
    local start = exit or pos
    local floor = ground(start, rp)
    local y = floor and floor.Y + 3 or start.Y
    local a = flat(start, y)
    local gui = part:FindFirstChildWhichIsA("SurfaceGui")
    local delta = gui and flat(part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face)), 0)
        or flat(a - part.Position, 0)
    local approach = delta.Magnitude > 0.1 and delta.Unit * 4 or Vector3.zero
    local dst = flat(part.Position + approach, y)
    local map = workspace:FindFirstChild("Map")
    local nav = map and map:FindFirstChild("Nav")
    local doors = workspace:FindFirstChild("Doors")
    local count = nav and #nav:GetChildren() or 0
    local dc = doors and #doors:GetChildren() or 0

    local pts, full = native(a, dst)

    for i, p in pts do
        local g = ground(p, rp)
        pts[i] = g and g + Vector3.new(0, 3, 0) or p
    end

    if not full then
        if nav ~= navRef or count ~= navNum or dc ~= doorNum then
            build(nav, doors, y, plan)
            navRef, navNum, doorNum = nav, count, dc
        end

        local alt, reached
        if line(a, dst, plan) then
            alt, reached = {a, dst}, true
        else
            alt, reached = graph(a, dst, plan)
        end
        if #alt > 1 then pts, full = alt, reached end
    end

    if not root.Parent or not enabled or target ~= obj or plr.Character ~= hrp.Parent then return end
    local safe = {a}
    local blocked = false
    if #pts > 0 then
        if (pts[1] - a).Magnitude > 0.1 then
            table.insert(pts, 1, a)
        else
            pts[1] = a
        end
    end

    for i = 2, #pts do
        local x, z = pts[i - 1], pts[i]
        local d = z - x
        local hit = workspace:Raycast(x, d, rp)
        if hit then
            if d.Magnitude > 0.1 then
                local stop = hit.Position - d.Unit * 1.4
                if (stop - x).Magnitude > 0.15 and (stop - x):Dot(d) > 0 then table.insert(safe, stop) end
            end
            blocked = true
            break
        end
        table.insert(safe, z)
    end

    draw(safe, (blocked or not full) and Color3.fromRGB(255, 170, 45) or m.col, rp)
    local label = m.name or "Objective"
    if exit then
        toggle.Text = "Exit hiding spot | " .. label
    elseif #safe < 2 then
        toggle.Text = "Route: blocked | " .. label
    elseif blocked or not full then
        toggle.Text = "Route: partial | " .. label
    else
        toggle.Text = "Route: " .. label
    end
end

toggle.Activated:Connect(function()
    enabled = not enabled
    force = true
    if not enabled then clear(); toggle.Text = "Route OFF" end
end)

nextBtn.Activated:Connect(function()
    if target then visited[target] = true end
    target = nil
    force = true
end)

local conn = prompts.PromptTriggered:Connect(function(prompt, player)
    if player and player ~= plr then return end
    local obj = target
    local m = obj and marks[obj]
    if not m or (m.col ~= cols.clue and m.col ~= cols.page) then return end
    if prompt:IsDescendantOf(obj) or prompt.Parent == m.gui.Adornee then
        visited[obj] = true
        target = nil
        force = true
    end
end)

root.Destroying:Once(function()
    conn:Disconnect()
    UIP.cleanup(root)
    route:Destroy()
    table.clear(segs)
    table.clear(nodes)
    table.clear(edges)
    table.clear(visited)
end)

local ok, gui = pcall(UIP.protectUI, root, {
    name = "ObjectiveESP",
    keepName = true,
    harden = true,
    deep = true,
    watch = true,
    rename = false,
    ignoreGuiInset = false
})

if not ok or not gui or not root.Parent then
    root:Destroy()
    warn("[PEUR] UI initialization failed", gui)
    return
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

task.spawn(function()
    while root.Parent do
        local char = plr.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildWhichIsA("Humanoid")
        if hum and hum.Health <= 0 then hrp = nil end

        if char ~= lastChar then
            lastChar = char
            lastPos = nil
            target = nil
            table.clear(visited)
            force = true
            clear()
        end

        if enabled and hrp and not busy then
            local now = os.clock()
            if force or not lastPos or (hrp.Position - lastPos).Magnitude >= 5 and now - lastRun >= 0.7 or now - lastRun >= 2.5 then
                force = false
                lastRun, lastPos = now, hrp.Position
                busy = true
                local ok, err = pcall(reroute, hrp)
                busy = false
                if not ok and root.Parent then
                    clear()
                    toggle.Text = "Route unavailable"
                    warn("[PEUR Route]", err)
                end
            end
        elseif not hrp then
            clear()
        end
        task.wait(0.25)
    end
end)
