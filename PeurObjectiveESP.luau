local plr = game:GetService("Players").LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local rs = game:GetService("ReplicatedStorage")
local gs = rs:WaitForChild("GameState")
local hs = game:GetService("HttpService")
local UIP = loadstring(game:HttpGet("https://ltseverydayyou.github.io/UIprotector.luau"))()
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

            if p and p:IsA("BasePart") and p.Transparency < 0.95 and gs:GetAttribute(v:GetAttribute("KeyId") or v.Name) ~= true then
                mark(v, p, "KEY " .. (v.Name:match("%d+") or ""), cols.key, seen, pos)
            end
        end
    end

    local boxes = workspace:FindFirstChild("Fuses")

    if boxes then
        for _, v in boxes:GetChildren() do
            local p = v:FindFirstChildWhichIsA("ProximityPrompt", true)

            if p and p.Parent:IsA("BasePart") and p.Parent.Transparency < 0.95 then
                local act = p.ActionText:upper()
                if act:find("UNLOCK", 1, true) or act:find("TAKE", 1, true) or act:find("COLLECT", 1, true) or act:find("PICK", 1, true) then
                    mark(v, p.Parent, act:find("UNLOCK", 1, true) and "FUSE LOCKBOX" or "FUSE - " .. act, cols.box, seen, pos)
                end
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
                local part = p and p.Parent or v:FindFirstChild("EscapeZone", true) or v:FindFirstChildWhichIsA("BasePart", true)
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
                    end

                    if digit and digit:IsA("TextLabel") and digit.Text:match("^%d$") then
                        name ..= " = " .. digit.Text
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
panel.Size = UDim2.fromOffset(304, 32)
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

local toggle = btn("Route ON", 2, 176)
local nextBtn = btn("Next", 180, 54)
local autoBtn = btn("Auto: OFF", 236, 66)
local auto = false
local sent
local held
local holdEnd = 0
local retryAt = 0
local lastPrompt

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
        if workspace:Raycast(a + off, d, rp) or workspace:Raycast(b + off, -d, rp) then return false end
    end

    return true
end

local function build(nav, doors, y, rp)
    table.clear(nodes)
    table.clear(edges)

    local map = workspace:FindFirstChild("Map")
    local ok, area = pcall(hs.JSONDecode, hs, map and map:GetAttribute("NavArea") or "")
    local ok2, links = pcall(hs.JSONDecode, hs, map and map:GetAttribute("NavLinks") or "")
    local cell = map and map:GetAttribute("NavCell") or 10
    local grid = {}

    if ok and ok2 and type(area) == "table" and type(links) == "table" then
        local function add(key)
            if grid[key] then return end
            local x, z = key:match("^(-?%d+),(-?%d+)$")
            if not x then return end
            local i = #nodes + 1
            grid[key] = i
            nodes[i] = Vector3.new((tonumber(x) + 0.5) * cell, y, (tonumber(z) + 0.5) * cell)
            edges[i] = {}
        end

        for key in area do add(key) end
        for key, kind in links do
            if kind == "Open" or kind == "Door" or kind == "Doorway" then
                local a, b = key:match("^([^|]+)|([^|]+)$")
                if a and b then add(a); add(b) end
            end
        end

        local function connect(i, j)
            local dist = (nodes[i] - nodes[j]).Magnitude
            if dist > 0.05 and line(nodes[i], nodes[j], rp) then
                table.insert(edges[i], {j, dist})
                table.insert(edges[j], {i, dist})
            end
        end

        for key, i in grid do
            if not root.Parent then return end
            local x, z = key:match("^(-?%d+),(-?%d+)$")
            x, z = tonumber(x), tonumber(z)
            for _, d in {{1, 0}, {0, 1}} do
                local other = (x + d[1]) .. "," .. (z + d[2])
                local j = grid[other]
                if j then
                    local kind = links[key .. "|" .. other] or links[other .. "|" .. key]
                    local allow = kind == "Open" or kind == "Door" or kind == "Doorway"
                    if not kind then
                        allow = area[key] ~= nil and area[key] == area[other]
                    end
                    if allow then connect(i, j) end
                end
            end
            if i % 40 == 0 then task.wait() end
        end
        local base = #nodes
        local function extra(pos)
            for _, p in nodes do
                if (p - pos).Magnitude < 0.7 then return end
            end
            table.insert(nodes, pos)
            edges[#nodes] = {}
        end

        if nav then
            for _, p in nav:GetChildren() do
                if p:IsA("BasePart") then extra(flat(p.Position, y)) end
            end
        end
        for key, kind in links do
            if kind == "Open" or kind == "Door" or kind == "Doorway" then
                local a, b = key:match("^([^|]+)|([^|]+)$")
                local i, j = grid[a], grid[b]
                if i and j then extra((nodes[i] + nodes[j]) * 0.5) end
            end
        end

        local bins = {}
        local size = cell * 1.5
        local function bin(x, z) return x .. "," .. z end
        for i, p in nodes do
            local key = bin(math.floor(p.X / size), math.floor(p.Z / size))
            local list = bins[key]
            if not list then list = {}; bins[key] = list end
            table.insert(list, i)
        end
        for i = base + 1, #nodes do
            if not root.Parent then return end
            local p = nodes[i]
            local x, z = math.floor(p.X / size), math.floor(p.Z / size)
            for dx = -1, 1 do
                for dz = -1, 1 do
                    for _, j in bins[bin(x + dx, z + dz)] or {} do
                        if (j <= base or j < i) and (p - nodes[j]).Magnitude <= size then
                            connect(i, j)
                        end
                    end
                end
            end
            if i % 20 == 0 then task.wait() end
        end
        return
    end

    if nav then
        for _, p in nav:GetChildren() do
            if p:IsA("BasePart") then
                table.insert(nodes, flat(p.Position, y))
            end
        end
    end

    for i = 1, #nodes do edges[i] = {} end
    for i = 1, #nodes do
        if not root.Parent then return end
        for j = i + 1, #nodes do
            local d = (nodes[i] - nodes[j]).Magnitude
            if d <= 15 and d > 0.05 and line(nodes[i], nodes[j], rp) then
                table.insert(edges[i], {j, d})
                table.insert(edges[j], {i, d})
            end
        end
        if i % 24 == 0 then task.wait() end
    end
end

local function graph(a, b, rp, part)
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
            if not finish or cost < finish[2] then finish = {idx, cost, true} end
        elseif part and part.Name ~= "EscapeZone" then
            local prompt = part:FindFirstChildWhichIsA("ProximityPrompt", true)
            local range = prompt and (prompt:GetAttribute("BaseDist") or prompt.MaxActivationDistance) or 0
            local delta = part.Position - p
            if range > 0 and delta.Magnitude <= range - 0.5 then
                local hit = workspace:Raycast(p, delta, rp)
                if not hit or hit.Instance == part then
                    local cost = low + delta.Magnitude
                    if not finish or cost < finish[2] then finish = {idx, cost, false} end
                end
            end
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
    if finish and finish[3] then table.insert(pts, b) end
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

local function codeText()
    local txt = gs:GetAttribute("CodeText")
    return type(txt) == "string" and txt:gsub("%s", "") or ""
end

local extreme = game.PlaceId == 111023594147609
local codeLen = extreme and 6 or 4
local clueDone = {}
local clueTry = {}
local clueCache = {}
local clueSig
local clueCount = 0
local pending
local prompts = game:GetService("ProximityPromptService")

local function codeSize(text)
    if text:match("^[%d_?]+$") then
        codeLen = math.max(codeLen, #text)
    end
    return codeLen
end

local function completeCode(text)
    return #text == codeSize(text) and text:match("^%d+$") ~= nil
end

local function phase()
    local found = gs:GetAttribute("FusesFound") or 0
    local total = gs:GetAttribute("FuseTotal") or 4
    local ins = gs:GetAttribute("FusesIn") or 0
    local count = gs:GetAttribute("CodeFound") or 0
    local text = codeText()
    local owned = 0
    local keys = {}
    for id, val in gs:GetAttributes() do
        if id:match("^Key_%d+$") and val == true then
            owned += 1
            table.insert(keys, id)
        end
    end
    table.sort(keys)
    local bits = table.concat(keys, ",")

    local mode
    if gs:GetAttribute("PowerOn") == true or gs:GetAttribute("State") == "FINAL_SEQUENCE" then
        mode = "exit"
    elseif gs:GetAttribute("FusesDone") == true or ins >= total then
        mode = gs:GetAttribute("CodeDiscovered") == true and completeCode(text) and "keypad" or "clue"
    elseif found >= total and ins < total then
        mode = "insert"
    else
        mode = "collect"
    end
    return mode, table.concat({mode, bits, found, ins, count, text, tostring(gs:GetAttribute("FuseStage"))}, ":"), owned, text
end

local function clueDigit(obj)
    local gui = obj:FindFirstChildWhichIsA("SurfaceGui")
    local digit = gui and gui:FindFirstChild("Digits")
    if digit and digit:IsA("TextLabel") and digit.Text:match("^%d$") then
        return digit.Text
    end
end

local function syncClues(text)
    if not extreme then return end
    local count = gs:GetAttribute("CodeFound") or 0
    if count < clueCount then
        table.clear(clueDone)
        table.clear(clueTry)
        pending = nil
    elseif count > clueCount then
        if pending and pending.obj.Parent and os.clock() - pending.at < 6 then
            clueDone[pending.obj] = true
        end
        pending = nil
        table.clear(clueTry)
    end
    clueCount = count

    local sig = text .. ":" .. count
    if sig == clueSig then return end
    clueSig = sig
    table.clear(clueCache)

    local found, groups = {}, {}
    for digit in text:gmatch("%d") do
        found[digit] = (found[digit] or 0) + 1
    end

    for obj, m in marks do
        if m.col == cols.clue and obj.Parent then
            local digit = clueDigit(obj)
            if digit then
                local list = groups[digit]
                if not list then list = {}; groups[digit] = list end
                table.insert(list, obj)
            end
        end
    end

    for digit, list in groups do
        local n = found[digit] or 0
        if n >= #list then
            for _, obj in list do clueCache[obj] = true end
        end
    end
end

local function eligible(obj, m, mode, owned, text)
    local name = m.name or ""
    if mode == "exit" then return name == "EXIT LIFT" and 0 or nil end
    if mode == "keypad" then return name == "LIFT KEYPAD" and 0 or nil end
    if mode == "insert" then return name == "FUSE BOX" and 0 or nil end
    if mode == "clue" then
        local idx = tonumber(obj:GetAttribute("CodeIndex"))
        if idx and idx >= 1 and idx <= codeSize(text) then
            if extreme then
                syncClues(text)
                if not clueDone[obj] and not clueCache[obj] then
                    return clueTry[obj] and 1 or 0
                end
            elseif not text:sub(idx, idx):match("%d") then
                return 0
            end
        end
        if m.col == cols.page and not gs:GetAttribute("CodeDiscovered") then return 1 end
        return nil
    end
    if m.col == cols.key then
        local id = obj:GetAttribute("KeyId") or obj.Name
        if not gs:GetAttribute(id) and owned < (gs:GetAttribute("KeysNeeded") or gs:GetAttribute("FuseTotal") or 4) then return 1 end
    elseif m.col == cols.box then
        local p = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not p then return nil end
        local act = p.ActionText:upper()
        if act:find("UNLOCK", 1, true) then
            if owned > (gs:GetAttribute("FusesFound") or 0) then return 0 end
        elseif act:find("TAKE", 1, true) or act:find("COLLECT", 1, true) or act:find("PICK", 1, true) then
            return -1
        end
    end
    return nil
end

local function pick(pos, routeCost)
    local mode, sig, owned, text = phase()
    if sig ~= stage then
        stage = sig
        table.clear(visited)
        target = nil
    end

    if target and marks[target] and marks[target].gui.Adornee
        and type((eligible(target, marks[target], mode, owned, text))) == "number" then
        return target, mode
    end

    local best, score
    for obj, m in marks do
        local p = m.gui.Adornee
        local rank = eligible(obj, m, mode, owned, text)
        if p and type(rank) == "number" and not visited[obj] then
            local cost = rank * 10000 + (routeCost and routeCost(p) or (pos - p.Position).Magnitude)
            if not score or cost < score then best, score = obj, cost end
        end
    end

    if not best and next(visited) then
        table.clear(visited)
        return pick(pos, routeCost)
    end

    target = best
    return target, mode
end

local function stopHold()
    if held then
        pcall(held.InputHoldEnd, held)
        held = nil
    end
    holdEnd = 0
end

local function autoCollect(hrp)
    local now = os.clock()
    if extreme then
        syncClues(codeText())
        if pending and now - pending.at > 3 then
            local obj = pending.obj
            pending = nil
            clueTry[obj] = true
            if target == obj then
                visited[obj] = true
                target = nil
                force = true
            end
        end
    end
    local obj = target
    local m = obj and marks[obj]
    local mode, _, owned, txt = phase()
    if not auto or not enabled or not hrp or not m or not obj.Parent
        or plr:GetAttribute("Hiding") or plr:GetAttribute("Dead")
        or plr:GetAttribute("UIOpen") or type((eligible(obj, m, mode, owned, txt))) ~= "number" then
        stopHold()
        return
    end

    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt or not prompt.Enabled then
        stopHold()
        return
    end

    local part = prompt.Parent
    local pos = part:IsA("Attachment") and part.WorldPosition
        or part:IsA("BasePart") and part.Position
        or part:IsA("Model") and part:GetPivot().Position

    if not pos or (hrp.Position - pos).Magnitude > prompt.MaxActivationDistance then
        stopHold()
        return
    end

    if prompt.RequiresLineOfSight then
        local cam = workspace.CurrentCamera
        local origin = cam and cam.CFrame.Position or hrp.Position
        local hit = workspace:Raycast(origin, pos - origin, params(false))
        if hit and not hit.Instance:IsDescendantOf(obj) and hit.Instance ~= obj then
            stopHold()
            return
        end
    end

    if held then
        if held ~= prompt or now >= holdEnd then
            stopHold()
            retryAt = now + 1
        end
        return
    end

    if prompt == lastPrompt and now < retryAt then return end

    lastPrompt = prompt
    retryAt = now + 1

    if pcall(prompt.InputHoldBegin, prompt) then
        if extreme and mode == "clue" and not pending then
            pending = {obj = obj, at = now}
        end
        held = prompt
        holdEnd = now + math.max(prompt.HoldDuration, 0.05)
    end
end

local function autoCode()
    if not auto or gs:GetAttribute("PowerOn") == true or not gs:GetAttribute("FusesDone") or not gs:GetAttribute("CodeDiscovered") then
        sent = nil
        return
    end
    local ui = pg:FindFirstChild("MonochromeUI")
    local pad = ui and ui:FindFirstChild("Keypad")
    if not pad or not pad.Visible or pad.GroupTransparency > 0.1 then
        sent = nil
        return
    end
    local txt = codeText()
    if not completeCode(txt) or sent == txt then return end
    local rem = rs:FindFirstChild("Remotes")
    local act = rem and rem:FindFirstChild("Action")
    if act and act:IsA("RemoteEvent") then
        sent = txt
        act:FireServer("KeypadSubmit", txt)
    end
end

local function approachPos(part, a, y)
    if part.Name == "EscapeZone" then return flat(part.Position, y) end
    local parent = part.Parent
    if parent and (parent.Name == "Keypad" or parent.Name == "FuseBox") then
        return flat(part.Position + part.CFrame.LookVector * 3.5, y)
    end
    local gui = part:FindFirstChildWhichIsA("SurfaceGui")
    local delta = gui and flat(part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face)), 0)
        or flat(a - part.Position, 0)
    local offset = gui and 4 or 2.5
    local approach = delta.Magnitude > 0.1 and delta.Unit * offset or Vector3.zero
    return flat(part.Position + approach, y)
end

local function reroute(hrp)
    local pos = hrp.Position
    local rp = params(false)
    local plan = params(true)
    local exit = hideExit(pos)
    local start = exit or pos
    local floor = ground(start, rp)
    local y = floor and floor.Y + 3 or start.Y
    local a = flat(start, y)
    local map = workspace:FindFirstChild("Map")
    local nav = map and map:FindFirstChild("Nav")
    local doors = workspace:FindFirstChild("Doors")
    local count = nav and #nav:GetChildren() or 0
    local dc = doors and #doors:GetChildren() or 0

    local function ensureGraph()
        if nav ~= navRef or count ~= navNum or dc ~= doorNum or #nodes == 0 then
            build(nav, doors, y, plan)
            navRef, navNum, doorNum = nav, count, dc
        end
    end

    local function routeCost(part)
        local dst = approachPos(part, a, y)
        if line(a, dst, plan) then return (a - dst).Magnitude end
        ensureGraph()
        local pts, full = graph(a, dst, plan, part)
        local len = 0
        for i = 2, #pts do len += (pts[i] - pts[i - 1]).Magnitude end
        if full then return len end
        return 100000 + len + ((pts[#pts] or a) - dst).Magnitude
    end

    local obj, mode = pick(pos, routeCost)
    local m = obj and marks[obj]
    local part = m and m.gui.Adornee
    if not part then
        clear()
        toggle.Text = mode == "collect" and "Waiting for keys / fuses" or "Route: waiting for " .. mode
        return
    end

    local dst = approachPos(part, a, y)

    local pts, full = native(a, dst)

    for i, p in pts do
        local g = ground(p, rp)
        pts[i] = g and g + Vector3.new(0, 3, 0) or p
    end

    if not full then
        ensureGraph()

        local alt, reached
        if line(a, dst, plan) then
            alt, reached = {a, dst}, true
        else
            alt, reached = graph(a, dst, plan, part)
        end
        if #alt > 1 then pts, full = alt, reached end
    end

    local _, sig = phase()
    if not root.Parent or not enabled or target ~= obj or stage ~= sig or plr.Character ~= hrp.Parent then return end
    local safe = {a}
    local blocked = false
    local doorHit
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
            if doors and hit.Instance:IsDescendantOf(doors) then doorHit = true end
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
    elseif doorHit then
        toggle.Text = "Open door | " .. label
    elseif #safe < 2 then
        toggle.Text = "Route: blocked | " .. label
    elseif blocked or not full then
        toggle.Text = "Route: partial | " .. label
    else
        toggle.Text = "Route: " .. label
    end
end

autoBtn.Activated:Connect(function()
    auto = not auto
    sent = nil
    if not auto then stopHold() end
    autoBtn.Text = auto and "Auto: ON" or "Auto: OFF"
end)

toggle.Activated:Connect(function()
    enabled = not enabled
    force = true
    if not enabled then stopHold(); clear(); toggle.Text = "Route OFF" end
end)

nextBtn.Activated:Connect(function()
    stopHold()
    if target then visited[target] = true end
    target = nil
    force = true
end)

local clueConn = prompts.PromptTriggered:Connect(function(prompt, player)
    if not extreme or player ~= plr then return end
    local obj = prompt.Parent
    if obj and obj:GetAttribute("CodeIndex") then
        pending = {obj = obj, at = os.clock()}
    end
end)

local conn = gs.AttributeChanged:Connect(function(attr)
    if extreme and (attr == "CodeFound" or attr == "CodeText") then
        syncClues(codeText())
    end
    if attr == "CodeFound" or attr == "CodeText" or attr == "CodeDiscovered"
        or attr == "PowerOn" or attr == "State" or attr == "FusesFound"
        or attr == "FusesIn" or attr == "FusesDone" or attr == "FuseStage"
        or attr:match("^Key_%d+$") then
        local _, sig = phase()
        if sig ~= stage then force = true end
    end
end)

root.Destroying:Once(function()
    stopHold()
    conn:Disconnect()
    clueConn:Disconnect()
    table.clear(clueDone)
    table.clear(clueTry)
    table.clear(clueCache)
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

        local autoOk, autoErr = pcall(autoCollect, hrp)
        if not autoOk then
            stopHold()
            auto = false
            autoBtn.Text = "Auto: OFF"
            warn("[PEUR Auto]", autoErr)
        end
        if hrp then
            local codeOk, codeErr = pcall(autoCode)
            if not codeOk then
                auto = false
                autoBtn.Text = "Auto: OFF"
                warn("[PEUR Code]", codeErr)
            end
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
