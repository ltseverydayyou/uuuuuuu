local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
local parent = type(gethui) == "function" and gethui() or game:GetService("CoreGui")
local old = parent:FindFirstChild("PianoMIDI_Autoplay")
if old then
    local stop = old:FindFirstChild("StopSignal")
    if stop then
        stop:Fire()
    end
    old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "PianoMIDI_Autoplay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 900
gui.Parent = parent

local signal = Instance.new("BindableEvent")
signal.Name = "StopSignal"
signal.Parent = gui

local conns = {}
local playing = false
local run = 0
local song = nil
local stats = nil
local alive = true
local loadId = 0
local voices = {}

local function add(conn)
    conns[#conns + 1] = conn
    return conn
end

local function corner(obj, rad)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, rad or 6)
    c.Parent = obj
end

local function create(class, props, par)
    local obj = Instance.new(class)
    for k, v in props do
        obj[k] = v
    end
    obj.Parent = par
    return obj
end

local bg = Color3.fromRGB(25, 27, 34)
local panel = Color3.fromRGB(35, 38, 49)
local ink = Color3.fromRGB(236, 239, 247)
local muted = Color3.fromRGB(163, 170, 187)
local blue = Color3.fromRGB(98, 127, 232)

local main = create("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(470, 390),
    BackgroundColor3 = bg,
    BorderSizePixel = 0,
    Active = true
}, gui)
corner(main, 8)

local stroke = create("UIStroke", {
    Color = Color3.fromRGB(65, 69, 86),
    Thickness = 1
}, main)

local top = create("Frame", {
    Name = "Top",
    BackgroundColor3 = Color3.fromRGB(32, 35, 44),
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 42),
    Active = true
}, main)
corner(top, 8)

create("TextLabel", {
    Text = "Piano MIDI Autoplay",
    BackgroundTransparency = 1,
    TextColor3 = ink,
    TextSize = 17,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(14, 0),
    Size = UDim2.new(1, -64, 1, 0)
}, top)

local close = create("TextButton", {
    Text = "×",
    TextSize = 24,
    Font = Enum.Font.Gotham,
    TextColor3 = muted,
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -42, 0, 0),
    Size = UDim2.fromOffset(40, 42)
}, top)

local function label(txt, x, y, w)
    return create("TextLabel", {
        Text = txt,
        BackgroundTransparency = 1,
        TextColor3 = muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, 19)
    }, main)
end

local function input(txt, x, y, w)
    local box = create("TextBox", {
        Text = txt,
        ClearTextOnFocus = false,
        PlaceholderColor3 = Color3.fromRGB(123, 130, 151),
        TextColor3 = ink,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundColor3 = panel,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, 34)
    }, main)
    corner(box, 6)
    create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 7)}, box)
    return box
end

local function button(txt, x, y, w, color)
    local btn = create("TextButton", {
        Text = txt,
        TextColor3 = ink,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
        BackgroundColor3 = color or panel,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, 35)
    }, main)
    corner(btn, 6)
    return btn
end

label("BITMIDI SONG LINK  /  DIRECT MIDI URL  /  EXECUTOR FILE PATH", 15, 53, 442)
local path = input("https://bitmidi.com/beethoven-mid", 15, 77, 440)
local load = button("Load MIDI", 15, 121, 142, blue)
local play = button("Play", 165, 121, 142, Color3.fromRGB(55, 119, 93))
local stop = button("Stop", 315, 121, 140, Color3.fromRGB(114, 60, 70))

label("SPEED MULTIPLIER  (0.25 – 3)", 15, 175, 210)
label("TRANSPOSE  (-36 TO +36)", 245, 175, 210)
local speed = input("1", 15, 197, 210)
local shift = input("0", 245, 197, 210)

label("LOWEST KEY MIDI NOTE", 15, 239, 210)
label("CHANNEL  (ALL OR 1 – 16)", 245, 239, 210)
local base = input("36", 15, 261, 210)
local channel = input("All", 245, 261, 210)

local status = create("TextLabel", {
    Text = "Load a MIDI file, then sit at a piano and press Play.",
    TextColor3 = muted,
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    BackgroundColor3 = panel,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(15, 309),
    Size = UDim2.fromOffset(440, 53)
}, main)
corner(status, 6)
create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, status)

label("MIDI notes only · Drums excluded · 61-key piano range", 15, 368, 440)

local function report(msg, good)
    if not alive then return end
    status.Text = msg
    status.TextColor3 = good == true and Color3.fromRGB(135, 216, 171) or (good == false and Color3.fromRGB(255, 158, 153) or ink)
end

local function u16(s, p)
    local a, b = s:byte(p, p + 1)
    if not b then error("Unexpected end of MIDI header") end
    return a * 256 + b
end

local function u32(s, p)
    local a, b, c, d = s:byte(p, p + 3)
    if not d then error("Unexpected end of MIDI data") end
    return ((a * 256 + b) * 256 + c) * 256 + d
end

local function vlq(s, p, last)
    local n = 0
    for _ = 1, 5 do
        if p >= last then error("Truncated MIDI variable-length value") end
        local b = s:byte(p)
        p += 1
        n = n * 128 + b % 128
        if b < 128 then return n, p end
    end
    error("Invalid MIDI variable-length value")
end

local function parse(data)
    if #data > 4000000 then error("MIDI exceeds 4 MB limit") end
    if data:sub(1, 4) ~= "MThd" then error("Not a MIDI file (expected MThd header)") end
    local size = u32(data, 5)
    if size < 6 then error("Invalid MIDI header size") end
    local fmt = u16(data, 9)
    if fmt > 1 then error("Type 2 MIDI is not supported; export Type 0 or 1") end
    local cnt = u16(data, 11)
    local div = u16(data, 13)
    if div == 0 or div >= 32768 then error("SMPTE time divisions are unsupported") end
    if cnt > 128 then error("Too many MIDI tracks") end

    local pos = 9 + size
    local notes = {}
    local tempos = {}
    for _ = 1, cnt do
        if data:sub(pos, pos + 3) ~= "MTrk" then error("Missing MIDI track header") end
        local len = u32(data, pos + 4)
        pos += 8
        local last = pos + len
        if last - 1 > #data then error("Truncated MIDI track") end
        local tick = 0
        local prev = 0
        while pos < last do
            local delta
            delta, pos = vlq(data, pos, last)
            tick += delta
            if pos >= last then error("Truncated MIDI event") end
            local code = data:byte(pos)
            if code >= 128 then
                pos += 1
                if code < 240 then prev = code else prev = 0 end
            else
                code = prev
                if code == 0 then error("Invalid MIDI running status") end
            end

            if code == 255 then
                local meta = data:byte(pos)
                pos += 1
                local n
                n, pos = vlq(data, pos, last)
                if pos + n > last then error("Truncated MIDI metadata") end
                if meta == 81 and n == 3 then
                    local a, b, c = data:byte(pos, pos + 2)
                    local us = a * 65536 + b * 256 + c
                    if us > 0 then tempos[#tempos + 1] = {tick = tick, us = us} end
                end
                pos += n
            elseif code == 240 or code == 247 then
                local n
                n, pos = vlq(data, pos, last)
                pos += n
            elseif code >= 128 and code < 240 then
                local kind = math.floor(code / 16)
                local chan = code % 16
                local note = data:byte(pos)
                pos += 1
                if kind ~= 12 and kind ~= 13 then
                    local val = data:byte(pos)
                    pos += 1
                    if kind == 9 and val > 0 and chan ~= 9 then
                        notes[#notes + 1] = {tick = tick, note = note, chan = chan}
                        if #notes > 100000 then error("Too many notes in the MIDI") end
                    end
                end
            elseif code == 241 or code == 243 then
                pos += 1
            elseif code == 242 then
                pos += 2
            elseif code == 246 or code >= 248 then
            else
                error("Unsupported MIDI event: " .. tostring(code))
            end
            if pos > last then error("MIDI event exceeds track boundary") end
        end
        pos = last
    end

    if #notes == 0 then error("No playable MIDI note-on events found") end
    table.sort(notes, function(a, b) return a.tick < b.tick end)
    table.sort(tempos, function(a, b) return a.tick < b.tick end)

    local t, us, tick, sec = 1, 500000, 0, 0
    for _, ev in notes do
        while t <= #tempos and tempos[t].tick <= ev.tick do
            local x = tempos[t]
            sec += (x.tick - tick) * us / (div * 1000000)
            tick = x.tick
            us = x.us
            t += 1
        end
        ev.sec = sec + (ev.tick - tick) * us / (div * 1000000)
    end
    return notes, {count = #notes, tracks = cnt, seconds = notes[#notes].sec}
end

local req = request or http_request or (syn and syn.request)

local function download(url)
    if type(req) ~= "function" then error("Your executor does not support HTTP request") end
    local res = req({Url = url, Method = "GET"})
    local code = tonumber(res.StatusCode or res.Status or 0)
    if not res.Success and code ~= 200 then error("HTTP " .. tostring(code) .. " loading MIDI") end
    local data = res.Body or res.body
    if type(data) ~= "string" then error("HTTP response did not contain MIDI data") end
    return data
end

local function source(src)
    src = src:match("^%s*(.-)%s*$")
    if src == "" then error("Enter a BitMidi link, MIDI URL or workspace file path") end
    if src:match("^https?://") then
        local data = download(src)
        if data:sub(1, 4) ~= "MThd" then
            local host = src:match("^https?://([^/]+)") or ""
            if host == "bitmidi.com" or host == "www.bitmidi.com" then
                local asset = data:match("(/uploads/[%w_%-]+%.mid)")
                if not asset then error("Could not find the MIDI download on that BitMidi page") end
                data = download("https://bitmidi.com" .. asset)
            end
        end
        return data
    end
    if type(readfile) ~= "function" then error("Executor does not support readfile") end
    if type(isfile) == "function" and not isfile(src) then error("File not found in executor workspace: " .. src) end
    return readfile(src)
end

local sounds = {
    "133152573314395", "100940999083641", "139512786698120",
    "126230668495259", "108615734500706", "102530419568082"
}

local function noteSound(key)
    local folder = player:FindFirstChild("PlayerGui")
    local piano = folder and folder:FindFirstChild("PianoGui")
    local snd = piano and piano:FindFirstChild("SoundFolder")
    if not snd then return end
    local rem = (key - 1) % 12 + 1
    local oct = math.ceil(key / 12)
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://" .. sounds[math.ceil(rem / 2)]
    s.Volume = 0.5
    s.TimePosition = (oct - 1) * 16 + 8 * (1 - rem % 2)
    s.Parent = snd
    s:Play()
    Debris:AddItem(s, 4)
    voices[#voices + 1] = s
    if #voices > 10 then
        local prev = table.remove(voices, 1)
        if prev and prev.Parent then prev:Destroy() end
    end
end

local function stopPlay()
    run += 1
    playing = false
    for _, s in voices do
        if s and s.Parent then s:Destroy() end
    end
    table.clear(voices)
end

local function cleanup()
    if not alive then return end
    alive = false
    stopPlay()
    for _, conn in conns do conn:Disconnect() end
    table.clear(conns)
    gui:Destroy()
end

add(signal.Event:Connect(cleanup))
add(close.MouseButton1Click:Connect(cleanup))
add(stop.MouseButton1Click:Connect(function()
    stopPlay()
    report("Playback stopped.")
end))

add(load.MouseButton1Click:Connect(function()
    if not alive then return end
    stopPlay()
    loadId += 1
    local id = loadId
    song, stats = nil, nil
    report("Downloading and parsing MIDI…")
    task.spawn(function()
        local ok, notes, info = pcall(function()
            local raw = source(path.Text)
            return parse(raw)
        end)
        if not alive or loadId ~= id then return end
        if not ok then
            report(tostring(notes), false)
            return
        end
        song = notes
        stats = info
        report(string.format("Loaded %s notes across %s tracks (%.1f sec). Sit at a piano, then Play.", info.count, info.tracks, info.seconds), true)
    end)
end))

add(play.MouseButton1Click:Connect(function()
    if playing then report("Already playing.") return end
    if not song then report("Load a MIDI song first.", false) return end
    local mult = tonumber(speed.Text)
    local trans = tonumber(shift.Text)
    local first = tonumber(base.Text)
    if not mult or mult < 0.25 or mult > 3 then report("Speed must be 0.25–3.", false) return end
    if not trans or trans % 1 ~= 0 or trans < -36 or trans > 36 then report("Transpose must be an integer from -36 to 36.", false) return end
    if not first or first % 1 ~= 0 or first < 0 or first > 67 then report("Lowest MIDI note must be 0–67.", false) return end
    local ch = channel.Text:match("^%s*(.-)%s*$")
    local chan = nil
    if ch:lower() ~= "all" then
        chan = tonumber(ch)
        if not chan or chan % 1 ~= 0 or chan < 1 or chan > 16 then
            report("Channel must be All or 1–16.", false)
            return
        end
        if chan == 10 then report("MIDI channel 10 is percussion and is excluded.", false) return end
        chan -= 1
    end

    local piano = player:FindFirstChild("PlayerGui")
    local pg = piano and piano:FindFirstChild("PianoGui")
    local frame = pg and pg:FindFirstChild("PianoGui")
    local cam = workspace.CurrentCamera
    if not frame or not cam or frame.AbsolutePosition.Y >= cam.ViewportSize.Y - 60 then
        report("Sit at an in-game piano first, then press Play.", false)
        return
    end
    local remote = workspace:FindFirstChild("GlobalPianoConnector")
    if not remote or not remote:IsA("RemoteEvent") then
        report("The piano connector is unavailable.", false)
        return
    end

    stopPlay()
    playing = true
    local id = run
    local events = song
    task.spawn(function()
        local start = os.clock()
        local offset = events[1].sec
        local done, skipped = 0, 0
        local sec, count = -1, 0
        for _, ev in events do
            if run ~= id or not alive then break end
            if frame.AbsolutePosition.Y >= (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 1080) - 60 then
                stopPlay()
                report("Piano closed; playback stopped.", false)
                break
            end
            if chan == nil or ev.chan == chan then
                local key = ev.note - first + 1 + trans
                if key >= 1 and key <= 61 then
                    local wanted = (ev.sec - offset) / mult
                    while run == id and alive do
                        local left = wanted - (os.clock() - start)
                        if left <= 0 then break end
                        task.wait(math.min(0.03, left))
                    end
                    if run ~= id or not alive then break end
                    local now = math.floor(os.clock() - start)
                    if now ~= sec then sec, count = now, 0 end
                    if count < 35 then
                        count += 1
                        remote:FireServer("play", key)
                        noteSound(key)
                        done += 1
                        if done % 20 == 0 then
                            report(string.format("Playing… %s notes sent · %s outside range / rate-limited", done, skipped), true)
                        end
                    else
                        skipped += 1
                    end
                else
                    skipped += 1
                end
            end
        end
        if run == id and alive then
            playing = false
            report(string.format("Finished · %s notes played · %s skipped. Adjust lowest MIDI note / transpose if needed.", done, skipped), true)
        end
    end)
end))

local dragging = false
local dragFrom
local dragPos
add(top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragFrom = input.Position
        dragPos = main.Position
    end
end))
add(top.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))
add(Input.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragFrom
        main.Position = UDim2.new(dragPos.X.Scale, dragPos.X.Offset + delta.X, dragPos.Y.Scale, dragPos.Y.Offset + delta.Y)
    end
end))