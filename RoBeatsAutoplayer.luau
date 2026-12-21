local old = shared.RoBeatsAutoplayer
if type(old) == "table" and type(old.Unload) == "function" then
    old:Unload()
end

local SR = shared.__lt_service_resolver
if type(SR) ~= "table" or type(SR.cs) ~= "function" then
    SR = assert(loadstring(game:HttpGet("https://ltseverydayyou.github.io/ServiceResolver.luau"), "@ServiceResolver.luau"))()
    assert(type(SR) == "table" and type(SR.cs) == "function", "ServiceResolver failed to load")
    shared.__lt_service_resolver = SR
end

local Run = SR.cs("RunService", cloneref)
local UIS = SR.cs("UserInputService", cloneref)
local RS = SR.cs("ReplicatedStorage", cloneref)
local Sounds = SR.cs("SoundService", cloneref)
local VIM = SR.cs("VirtualInputManager", cloneref)
local hasVim = VIM ~= nil
local hasDebug = type(getconnections) == "function" and type(debug) == "table"
    and (type(debug.getupvalues) == "function" or type(debug.getupvalue) == "function")
    and type(debug.getconstants) == "function"
local hasFire = hasDebug and type(firesignal) == "function"
local okPlat, plat = pcall(function()
    return UIS:GetPlatform().Name
end)
local mobile = (okPlat and (plat == "IOS" or plat == "Android" or plat == "AndroidTV"
    or plat == "Chromecast" or plat == "MetaOS")) or (UIS.TouchEnabled and not UIS.MouseEnabled)
local modes = {}
if hasVim then
    modes[#modes + 1] = "Virtual Input"
end
if hasFire then
    modes[#modes + 1] = "firesignal"
end
assert(#modes > 0, "No supported RoBeats input mode")

local defaultMode = mobile and hasFire and "firesignal" or modes[1]
local keyIds = mobile and {2, 3, 0, 1} or {0, 1, 2, 3}
local keys = mobile and {Enum.KeyCode.J, Enum.KeyCode.K, Enum.KeyCode.D, Enum.KeyCode.F}
    or {Enum.KeyCode.D, Enum.KeyCode.F, Enum.KeyCode.J, Enum.KeyCode.K}
local st = {
    alive = true,
    enabled = true,
    external = not hasDebug,
    mode = defaultMode,
    offset = 0,
    vimOffset = hasDebug and (mobile and -16 or -8) or 75,
    tapMs = 35,
    status = "Waiting for RoBeats",
    laneKeys = table.clone(keys),
    down = {},
    done = {},
    conns = {},
    attempts = 0,
    nextScan = 0,
    nextKeys = 0,
    chartPos = 1,
}

local function upvals(fn)
    if debug.getupvalues then
        local ok, vals = pcall(debug.getupvalues, fn)
        if ok and type(vals) == "table" then
            return vals
        end
    end

    local vals = {}
    if debug.getupvalue then
        for i = 1, 40 do
            local ok, val = pcall(debug.getupvalue, fn, i)
            if not ok then
                break
            end
            vals[i] = val
        end
    end
    return vals
end

local function consts(fn)
    local ok, vals = pcall(debug.getconstants, fn)
    return ok and type(vals) == "table" and vals or {}
end

local function read(fn, ...)
    if type(fn) == "function" then
        local ok, val = pcall(fn, ...)
        if ok then
            return val
        end
    end
    return nil
end

local function findServices()
    local seen = {}
    local function scan(fn, depth)
        if type(fn) ~= "function" or seen[fn] or depth > 5 then
            return nil
        end
        seen[fn] = true
        local vals = upvals(fn)
        for _, val in vals do
            if type(val) == "table" and type(rawget(val, "local_services_copy")) == "function"
                and rawget(val, "_game_join") and rawget(val, "_input") then
                return val
            end
        end
        for _, val in vals do
            local found = scan(val, depth + 1)
            if found then
                return found
            end
        end
        return nil
    end

    for _, signal in {Run.Heartbeat, Run.RenderStepped, Run.Stepped} do
        for _, conn in read(getconnections, signal) or {} do
            local ok, fn = pcall(function()
                return conn.Function
            end)
            local svc = ok and scan(fn, 0)
            if svc then
                return svc
            end
        end
    end
    return nil
end

local function getGame()
    local svc = st.svc
    return svc and read(svc._game_join.get_game, svc._game_join)
end

local function refreshKeys()
    local input = st.game and st.game._input or (st.svc and st.svc._input)
    if not input then
        return
    end
    for lane = 1, 4 do
        local key = read(input.get_custom_key_keycode, input, keyIds[lane])
        st.laneKeys[lane] = typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown and key or keys[lane]
    end
end

local function setLaneKey(lane, text)
    text = tostring(text or ""):gsub("%s+", "")
    if text == "" then
        st.laneKeys[lane] = keys[lane]
        return true
    end
    local key = read(function()
        return Enum.KeyCode[text]
    end) or read(function()
        return Enum.KeyCode[text:upper()]
    end)
    if key and key ~= Enum.KeyCode.Unknown then
        st.laneKeys[lane] = key
        return true
    end
    return false
end

local function sendLane(lane, key, down, mode)
    if mode == "firesignal" then
        local slot, g = st.slot, st.game
        local handler = down and st.pressFn or (not down and st.relFn)
        if not slot or not g or not handler then
            return false
        end
        local call = {handler = handler, slot = slot, game = g, lane = lane, down = down}
        local token = (st.signalToken or 0) + 1
        st.signalToken = token
        st.signalCall = call
        local fired = pcall(firesignal, st.bridge.Event, token)
        st.signalCall = nil
        return fired and call.ok == true
    end

    if not hasVim or not key or (down and UIS:GetFocusedTextBox()) then
        return false
    end
    return pcall(function()
        VIM:SendKeyEvent(down, key, false, game)
    end)
end

if hasFire then
    st.bridge = Instance.new("BindableEvent")
    st.bridge.Name = "RoBeatsAutoplayerInputBridge"
    st.bridgeConn = st.bridge.Event:Connect(function(token)
        local call = st.signalCall
        if token ~= st.signalToken or not call then
            return
        end
        local ok, result = pcall(call.handler, call.slot, call.game, call.lane)
        if ok then
            local pressed = read(call.slot.is_lane_pressed, call.slot, call.lane)
            if type(pressed) == "boolean" then
                call.ok = pressed == call.down
            else
                call.ok = result ~= false or not call.down
            end
        end
    end)
end

local function releaseLane(lane)
    local held = st.down[lane]
    if not held then
        return true
    end
    if not sendLane(lane, held.key, false, held.mode) then
        return false
    end
    st.down[lane] = nil
    return true
end

local function releaseAll()
    for lane = 1, 4 do
        releaseLane(lane)
    end
    table.clear(st.down)
end

local function sendHit(lane, now, tail, note)
    if not releaseLane(lane) then
        return false
    end

    local key = st.laneKeys[lane]
    if not sendLane(lane, key, true, st.mode) then
        return false
    end
    st.down[lane] = {
        key = key,
        mode = st.mode,
        since = now,
        tapAt = not tail and now + st.tapMs / 1000 or nil,
        tail = tail,
        note = note,
        idx = note and read(note.get_note_index, note),
    }
    st.attempts += 1
    return true
end

local function isSlot(obj)
    return type(obj) == "table" and type(rawget(obj, "get_active_note_display_mode")) == "function"
        and type(rawget(obj, "is_lane_pressed")) == "function"
end

local function isAudio(obj)
    return type(obj) == "table" and type(rawget(obj, "get_bgm")) == "function"
        and type(rawget(obj, "is_playing")) == "function" and type(rawget(obj, "get_pre_start_time_ms")) == "function"
end

local function findPart(g, check)
    for _, value in g do
        if check(value) then
            return value
        end
    end
    for _, fn in g do
        if type(fn) == "function" then
            for _, value in upvals(fn) do
                if check(value) then
                    return value
                end
            end
        end
    end
    return nil
end

local function isList(obj)
    return type(obj) == "table" and type(rawget(obj, "get")) == "function"
        and type(rawget(obj, "count")) == "function"
end

local function isNote(obj)
    return type(obj) == "table" and type(rawget(obj, "get_note_index")) == "function"
        and type(rawget(obj, "get_track_index")) == "function" and type(rawget(obj, "get_state")) == "function"
        and type(rawget(obj, "get_delta_time_from_hit_time")) == "function"
end

local function contains(values, wanted)
    for _, value in values do
        if value == wanted then
            return true
        end
    end
    return false
end

local function findSlot(g, calls)
    for i, name in calls do
        if name == "control_just_pressed" and type(calls[i + 1]) == "string" then
            local getter = rawget(g, calls[i + 1])
            if type(getter) == "function" and debug.info(getter, "a") == 1 then
                local slot = read(getter, g)
                if isSlot(slot) then
                    return slot
                end
            end
        end
    end
    for _, val in upvals(g.update) do
        if isSlot(val) then
            return val
        end
    end
    return findPart(g, isSlot)
end

local function bindTrack(g)
    local calls = consts(g.update)
    if not st.slot then
        st.slot = findSlot(g, calls)
    end
    local slot = st.slot
    if not slot then
        return
    end

    if not st.pressFn or not st.relFn then
        for name, fn in slot do
            if type(fn) == "function" and debug.info(fn, "a") == 3 then
                local c = consts(fn)
                local press, release = contains(c, "press"), contains(c, "release")
                if press and not release and (not st.pressFn or contains(calls, name)) then
                    st.pressFn = fn
                elseif release and not press and (not st.relFn or contains(calls, name)) then
                    st.relFn = fn
                end
            end
        end
    end

    if not st.notes and st.pressFn and st.relFn then
        local press = upvals(st.pressFn)
        for _, val in upvals(st.relFn) do
            if isList(val) and contains(press, val) then
                local count = read(val.count, val)
                if count == 0 or isNote(read(val.get, val, 1)) then
                    st.notes = val
                    break
                end
            end
        end
    end
    if not st.notes then
        for _, fn in slot do
            if type(fn) == "function" then
                for _, val in upvals(fn) do
                    if isList(val) and isNote(read(val.get, val, 1)) then
                        st.notes = val
                        return
                    end
                end
            end
        end
    end
end

local function resetTrack(g)
    releaseAll()
    table.clear(st.done)
    st.attempts = 0
    st.game = g
    st.slot = nil
    st.audio = nil
    st.notes = nil
    st.pressFn = nil
    st.relFn = nil
    st.nextBind = 0
    st.nextKeys = 0
    st.lastPos = nil
end

local function offsetMs()
    return st.offset + (st.mode == "Virtual Input" and st.vimOffset or 0)
end

local function releaseDue(now, shift, clock)
    for lane = 1, 4 do
        local held = st.down[lane]
        if held then
            if held.note then
                local note = held.note
                local state = read(note.get_state, note)
                local delta = type(state) == "number" and state ~= 0
                    and read(note.get_delta_time_from_release_time, note)
                local tailT = delta == 0 and shift > 0 and read(note.get_tail_t, note)
                if read(note.get_note_index, note) ~= held.idx or read(note.did_trigger_tail, note)
                    or (type(delta) == "number" and delta >= shift)
                    or (type(tailT) == "number" and tailT > 1)
                    or ((not delta or delta == 0) and now - held.since >= 90) then
                    releaseLane(lane)
                end
            elseif (held.tapAt and now >= held.tapAt) or (clock and held.tail and clock >= held.tail + shift) then
                releaseLane(lane)
            end
        end
    end
end

local function updateLocal(now)
    if not st.svc then
        if now >= st.nextScan then
            st.nextScan = now + 0.25
            st.svc = findServices()
        end
        if not st.svc then
            st.status = "Waiting for RoBeats"
            return
        end
    end

    local g = getGame()
    if g ~= st.game then
        resetTrack(g)
    end
    if not g or read(g.is_spectate, g) then
        st.status = g and "Spectating" or "Waiting for a song"
        return
    end

    if not st.audio then
        st.audio = findPart(g, isAudio)
    end
    if st.audio then
        local sound = read(st.audio.get_bgm, st.audio)
        if typeof(sound) == "Instance" and sound:IsA("Sound") then
            local pos = sound.TimePosition
            if st.lastPos and pos < st.lastPos - 0.25 then
                releaseAll()
                table.clear(st.done)
                st.attempts = 0
            end
            st.lastPos = pos
        end
    end
    if now >= st.nextBind and (not st.notes or (st.mode == "firesignal" and (not st.pressFn or not st.relFn))) then
        st.nextBind = now + 0.25
        bindTrack(g)
    end
    if now >= st.nextKeys then
        st.nextKeys = now + 1
        refreshKeys()
    end
    if not st.enabled then
        st.status = "Paused"
        return
    end
    if not st.notes or (st.mode == "firesignal" and (not st.pressFn or not st.relFn)) then
        st.status = "Waiting for the local track"
        return
    end

    local shift = offsetMs()
    releaseDue(now, shift)
    if st.audio and not read(st.audio.is_playing, st.audio) then
        if read(st.audio.is_finished, st.audio) then
            releaseAll()
            st.status = "Song finished"
        else
            st.status = "Waiting for the song clock"
        end
        return
    end

    local notes = st.notes
    local count = read(notes.count, notes)
    if type(count) ~= "number" then
        st.notes = nil
        return
    end

    st.status = "Playing / " .. st.mode
    local tried = {}
    for i = 1, count do
        local note = read(notes.get, notes, i)
        if isNote(note) and read(note.get_state, note) == 0 then
            local idx = read(note.get_note_index, note)
            if idx ~= nil and not st.done[idx] then
                local delta = read(note.get_delta_time_from_hit_time, note)
                if type(delta) == "number" and delta >= shift then
                    local lane = read(note.get_track_index, note)
                    if delta > math.max(90, shift + 32) then
                        st.done[idx] = true
                    elseif type(lane) == "number" and lane >= 1 and lane <= 4 and not tried[lane] then
                        local held = st.down[lane]
                        if held and held.note then
                            continue
                        end
                        tried[lane] = true
                        local hold = type(rawget(note, "get_delta_time_from_release_time")) == "function"
                        if sendHit(lane, now, hold, hold and note or nil) then
                            st.done[idx] = true
                        else
                            st.status = "Input rejected / " .. st.mode
                        end
                    end
                end
            end
        end
    end
end

local function byClass(root, class)
    local found = read(function()
        return root:QueryDescendants(class)
    end)
    if found then
        return found
    end
    local items = {}
    for _, obj in root:GetDescendants() do
        if obj:IsA(class) then
            items[#items + 1] = obj
        end
    end
    return items
end

local function getChart(src)
    local compressed = type(src.HitObjects) ~= "table"
    local raw = compressed and src.Notes or src.HitObjects
    if type(raw) ~= "table" then
        return nil
    end

    local notes, last = {}, -math.huge
    for _, item in raw do
        if type(item) == "table" then
            local lane = tonumber(compressed and item[1] or item.Track)
            local ms = tonumber(compressed and item[2] or item.Time)
            local len = tonumber(compressed and item[3] or item.Duration)
            if lane and lane >= 1 and lane <= 4 and lane % 1 == 0 and ms and ms >= -5000 and ms < math.huge then
                local tail = len and len > 0 and len < math.huge and (ms + len) or nil
                notes[#notes + 1] = {lane = lane, ms = ms, tail = tail}
                last = math.max(last, tail or ms)
            end
        end
    end
    if #notes == 0 or (#notes < 8 and type(src.TimingPoints) ~= "table") then
        return nil
    end
    table.sort(notes, function(a, b)
        return a.ms == b.ms and a.lane < b.lane or a.ms < b.ms
    end)
    return {notes = notes, last = last}
end

local function scanChart(value, seen, depth, best)
    if type(value) ~= "table" or seen[value] or depth > 7 then
        return best
    end
    seen[value] = true
    local chart = getChart(value)
    if chart and (not best or #chart.notes > #best.notes) then
        best = chart
    end
    for key, child in value do
        if key ~= "HitObjects" and key ~= "Notes" and type(child) == "table" then
            best = scanChart(child, seen, depth + 1, best)
        end
    end
    return best
end

local function resetChart(chart)
    resetTrack(nil)
    st.chart = chart
    st.chartPos = 1
    st.sound = nil
    st.extTime = nil
    st.chartAt = chart and os.clock() or nil
end

local function captureChart(...)
    local seen, chart = {}, nil
    for i = 1, select("#", ...) do
        chart = scanChart(select(i, ...), seen, 0, chart)
    end
    if not chart then
        return
    end
    local oldChart = st.chart
    if oldChart and #oldChart.notes == #chart.notes and oldChart.last == chart.last
        and oldChart.notes[1].ms == chart.notes[1].ms and os.clock() - st.chartAt < 5 then
        return
    end
    resetChart(chart)
end

local function attachExternal()
    st.remotes = {}
    st.sounds = {}
    local function watchRemote(obj)
        if obj:IsA("RemoteEvent") and not st.remotes[obj] then
            st.remotes[obj] = obj.OnClientEvent:Connect(captureChart)
        end
    end
    for _, obj in byClass(RS, "RemoteEvent") do
        watchRemote(obj)
    end
    st.conns[#st.conns + 1] = RS.DescendantAdded:Connect(watchRemote)
    st.conns[#st.conns + 1] = RS.DescendantRemoving:Connect(function(obj)
        local conn = st.remotes[obj]
        if conn then
            conn:Disconnect()
            st.remotes[obj] = nil
        end
    end)

    for _, root in {workspace, Sounds} do
        for _, obj in byClass(root, "Sound") do
            st.sounds[obj] = true
        end
        st.conns[#st.conns + 1] = root.DescendantAdded:Connect(function(obj)
            if obj:IsA("Sound") then
                st.sounds[obj] = true
            end
        end)
        st.conns[#st.conns + 1] = root.DescendantRemoving:Connect(function(obj)
            st.sounds[obj] = nil
        end)
    end
end

local function findSong(chart)
    local expect = chart.last / 1000
    local best, score = nil, math.huge
    for sound in st.sounds do
        if sound.IsPlaying and not sound.Looped and sound.TimeLength >= 2 then
            local pos = sound.TimePosition
            local gap = math.abs(sound.TimeLength - expect)
            local nearStart = pos <= 2.5 and gap <= math.max(15, expect * 0.3)
            local midSong = pos < expect and gap <= math.max(3, expect * 0.05)
            local rank = gap + pos * 2
            if rank < score and (nearStart or midSong) then
                best, score = sound, rank
            end
        end
    end
    return best
end

local function updateExternal(now)
    local chart = st.chart
    if not chart then
        st.status = st.enabled and "Waiting for a chart" or "Paused"
        return
    end
    local sound = st.sound
    if not sound then
        sound = findSong(chart)
        if not sound then
            if now - st.chartAt > 45 then
                resetChart(nil)
            end
            st.status = "Waiting for song audio"
            return
        end
        st.sound = sound
    end
    if not sound.Parent then
        resetChart(nil)
        return
    end
    if not sound.IsPlaying then
        releaseAll()
        if st.extTime and st.extTime >= chart.last - 100 then
            resetChart(nil)
        end
        return
    end

    local clock = sound.TimePosition * 1000
    if st.extTime and clock < st.extTime - 250 then
        releaseAll()
        st.chartPos = 1
    end
    st.extTime = clock
    if not st.enabled then
        st.status = "Paused"
        return
    end

    local shift = offsetMs()
    releaseDue(now, shift, clock)
    local notes = chart.notes
    local tried = {}
    while st.chartPos <= #notes do
        local i = st.chartPos
        local note = notes[i]
        local delta = clock - note.ms
        if delta < shift then
            break
        end
        if delta <= math.max(90, shift + 32) then
            if tried[note.lane] or not sendHit(note.lane, now, note.tail) then
                break
            end
            tried[note.lane] = true
        end
        st.chartPos += 1
    end
    st.status = "Playing / External Virtual Input"
end

local function getLobby()
    local svc = st.svc
    if svc and not getGame() then
        return read(svc._lobby_join.get_lobby, svc._lobby_join)
    end
    return nil
end

local function findVisits(mgr)
    local objs = read(filtergc, "table", {Keys = {"get_webnpcid", "get_tier"}}) or read(getgc, true) or {}
    local ids = {}
    for _, data in objs do
        if type(data) == "table" and type(rawget(data, "get_webnpcid")) == "function"
            and type(rawget(data, "get_tier")) == "function" then
            local id = read(data.get_webnpcid, data)
            local tier = read(data.get_tier, data)
            if type(id) == "number" and type(tier) == "number" and tier > 1
                and read(mgr.webnpcid_should_trigger_reward, mgr, id) then
                ids[id] = true
            end
        end
    end
    local list = {}
    for id in ids do
        list[#list + 1] = id
    end
    table.sort(list)
    return list
end

local function waitReply(key, send)
    local prev = st[key]
    if prev and not prev.res then
        return nil, "Waiting for the previous request"
    end

    local reply = {}
    st[key] = reply
    local ok, err = pcall(send, function(...)
        reply.res = table.pack(...)
    end)
    if not ok then
        st[key] = nil
        return nil, tostring(err)
    end

    local expires = os.clock() + 6
    while st.alive and not reply.res and os.clock() < expires do
        task.wait(0.06)
    end
    if reply.res then
        st[key] = nil
        return reply.res
    end
    return nil, "RoBeats did not answer"
end

local function collectRewards()
    local lobby = getLobby()
    if not lobby then
        return "Open the lobby first"
    end
    if type(filtergc) ~= "function" and type(getgc) ~= "function" then
        return "NPC lookup is unavailable on this executor"
    end
    local npcs = lobby._npcs
    local mgr = npcs and read(npcs.get_web_npc_manager, npcs)
    local svc = st.svc
    local protocol = svc._shop_local_protocol
    if not mgr or not protocol or not protocol.visit_webnpc then
        return "NPC rewards are still loading"
    end

    local ids = findVisits(mgr)
    if #ids == 0 then
        return "No unclaimed NPC gifts in this lobby"
    end
    local claimed, last, stopped = 0, nil, nil
    for i, id in ids do
        if not st.alive or st.stopClaims or getLobby() ~= lobby then
            stopped = "Stopped"
            break
        end
        if read(mgr.webnpcid_should_trigger_reward, mgr, id) then
            st.rewardText = string.format("Checking NPC %d of %d", i, #ids)
            local res, err = waitReply("npcReply", function(reply)
                protocol:visit_webnpc(id, reply)
            end)
            if not res then
                stopped = err
                break
            end
            if res[1] == true then
                mgr:trigger_reward_local_cache(id)
                if type(res[3]) == "table" and next(res[3]) ~= nil then
                    claimed += 1
                    last = type(res[2]) == "string" and res[2] or nil
                end
            end
            if i < #ids then
                task.wait(0.3)
            end
        end
    end
    if claimed > 0 then
        local bm = svc._player_blob_manager
        read(bm.do_sync, bm)
    end
    local msg = string.format("Collected %d of %d NPC gifts", claimed, #ids)
    if stopped then
        return msg .. " / " .. stopped
    end
    return last and (msg .. "\n" .. last) or msg
end

local function loadGear()
    if st.gearSort then
        return st.gearSort, st.gearData
    end
    for _, mod in read(getloadedmodules) or {} do
        if mod.Name == "GearSort" then
            local sort = read(require, mod)
            if type(sort) == "table" and type(sort.owned_data_get_gearpower) == "function"
                and type(sort.owned_data_get_slot) == "function" then
                for _, val in upvals(sort.owned_data_get_gearpower) do
                    if type(val) == "table" and type(val.playerblob_equip_ownedid) == "function" then
                        st.gearSort, st.gearData = sort, val
                        return sort, val
                    end
                end
            end
        end
    end
    return nil, nil
end

local function equipBest()
    if not getLobby() then
        return "Open the lobby first"
    end
    local svc = st.svc
    local bm = svc._player_blob_manager
    local blob = read(bm.get_player_blob, bm)
    local sort, gearData = loadGear()
    if not sort or not blob or type(blob.OwnedEquipment) ~= "table" or type(blob.Equipped) ~= "table" then
        return "Gear inventory is unavailable"
    end

    local worn, best = {}, {}
    for _, gear in blob.Equipped do
        worn[gear.OwnedID] = true
    end
    for _, gear in blob.OwnedEquipment do
        local slot = read(sort.owned_data_get_slot, sort, blob, gear)
        local power = read(sort.owned_data_get_gearpower, sort, blob, gear)
        if type(slot) == "number" and slot > 0 and type(power) == "number" and type(gear.OwnedID) == "number" then
            local current = best[slot]
            if not current or power > current.power or (power == current.power and worn[gear.OwnedID]) then
                best[slot] = {id = gear.OwnedID, power = power}
            end
        end
    end

    local copy, changed = table.clone(blob), 0
    copy.Equipped = {}
    for i, gear in blob.Equipped do
        copy.Equipped[i] = table.clone(gear)
    end
    for _, gear in best do
        if not worn[gear.id] then
            gearData:playerblob_equip_ownedid(copy, gear.id)
            changed += 1
        end
    end
    if changed == 0 then
        return "Your highest-power owned gear is equipped"
    end

    local evt = svc._evt
    local shop = svc._shop_local_protocol
    local ids
    for _, val in upvals(shop.visit_webnpc) do
        if type(val) == "table" and val.EVT_Lobby_ClientNotifyCharacterUpdateEquipped
            and val.EVT_Lobby_ServerAcknowledgeCharacterUpdateEquipped then
            ids = val
            break
        end
    end
    if not ids or not evt then
        return "Gear saving is unavailable"
    end
    local res, err = waitReply("gearReply", function(reply)
        evt:wait_on_event_once(ids.EVT_Lobby_ServerAcknowledgeCharacterUpdateEquipped, reply)
        evt:fire_event_to_server(ids.EVT_Lobby_ClientNotifyCharacterUpdateEquipped,
            copy.Equipped, blob.Loadouts or {}, blob.EquippedPets or {})
    end)
    if not res then
        return err
    end
    read(bm.do_sync, bm)
    if res[1] ~= true then
        return type(res[2]) == "string" and res[2] or "RoBeats could not equip that gear"
    end
    return string.format("Equipped %d gear upgrades", changed)
end

local function openGearShop()
    local lobby = getLobby()
    local npcs = lobby and lobby._npcs
    local dict = npcs and read(npcs.get_id_to_npcs, npcs)
    local all = dict and (read(dict.get_table, dict) or dict._table)
    if type(all) == "table" then
        for _, npc in all do
            local proto = read(npc.get_popup_proto, npc)
            if typeof(proto) == "Instance" and proto.Name == "DialoguePopupGearShop" then
                return pcall(npc.on_popup_triggered, npc)
            end
        end
    end
    return false
end

function st:Rebind()
    if self.external then
        resetChart(nil)
    else
        releaseAll()
        self.svc = nil
        self.slot = nil
        self.notes = nil
        self.audio = nil
        self.pressFn = nil
        self.relFn = nil
        self.nextBind = 0
        self.nextScan = 0
        self.nextKeys = 0
    end
end

function st:Unload()
    if not self.alive then
        return
    end
    self.alive = false
    releaseAll()
    for _, conn in self.conns do
        conn:Disconnect()
    end
    table.clear(self.conns)
    for _, conn in self.remotes or {} do
        conn:Disconnect()
    end
    if self.remotes then
        table.clear(self.remotes)
        table.clear(self.sounds)
    end
    if self.bridge then
        self.bridgeConn:Disconnect()
        self.bridge:Destroy()
    end
    if shared.RoBeatsAutoplayer == self then
        shared.RoBeatsAutoplayer = nil
    end
    if self.lib and not self.lib.Unloaded then
        self.lib:Unload()
    end
end

shared.RoBeatsAutoplayer = st
if st.external then
    attachExternal()
end

local nextUi = 0
local function setLabel(label, text)
    if label and label.Text ~= text then
        label:SetText(text)
    end
end

local function step()
    local now = os.clock()
    if st.external then
        updateExternal(now)
    else
        updateLocal(now)
    end
    if now >= nextUi then
        nextUi = now + 0.25
        setLabel(st.statusLabel, st.status)
        setLabel(st.inputLabel, string.format("Notes sent: %d", st.attempts))
        setLabel(st.rewardLabel, st.rewardText or "Collect coin and star gifts from lobby NPCs.")
        setLabel(st.gearLabel, st.gearText or "Equip the highest-power gear you own in each slot.")
    end
end
st.conns[#st.conns + 1] = Run.Heartbeat:Connect(step)

local function work(key, action, initial)
    if st.miscBusy then
        return
    end
    st.miscBusy = true
    st[key] = initial
    task.spawn(function()
        local ok, msg = pcall(action)
        st.miscBusy = false
        if st.alive then
            st[key] = ok and msg or "RoBeats could not finish the request"
            if not ok then
                warn("[RoBeats]", msg)
            end
        end
    end)
end

local function makeUI()
    local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
    local function loadPart(path)
        return assert(loadstring(game:HttpGet(repo .. path)))()
    end

    local Library = loadPart("Library.lua")
    if not st.alive then
        Library:Unload()
        return
    end
    st.lib = Library
    Library:OnUnload(function()
        st.lib = nil
        st:Unload()
    end)
    local Window = Library:CreateWindow({
        Title = "RoBeats Autoplayer",
        Footer = "RoBeats!",
        Icon = "music",
        Center = true,
        Resizable = true,
        AutoShow = true,
        ShowMobileButtons = true,
        ToggleKeybind = Enum.KeyCode.RightControl,
        CornerRadius = 6,
    })
    local Main = Window:AddTab("Main", "music")
    local Misc = Window:AddTab("Misc", "gift")
    local Settings = Window:AddTab("Settings", "settings")
    local play = Main:AddLeftGroupbox("Playback")
    local live = Main:AddRightGroupbox("Status")

    play:AddToggle("RoBeats_Autoplay", {
        Text = "Autoplay",
        Default = st.enabled,
        Callback = function(value)
            st.enabled = value
            if not value then
                releaseAll()
            end
        end,
    })
    if #modes > 1 then
        play:AddDropdown("RoBeats_InputMode", {
            Text = "Input mode",
            Values = modes,
            Default = table.find(modes, defaultMode),
            Callback = function(value)
                if value ~= st.mode and table.find(modes, value) then
                    releaseAll()
                    st.mode = value
                end
            end,
        })
    else
        play:AddLabel("Input mode / " .. defaultMode)
    end
    play:AddSlider("RoBeats_TimingOffset", {
        Text = "Hit offset",
        Tooltip = "Use a negative value to hit earlier.",
        Min = -100,
        Max = 100,
        Default = st.offset,
        Rounding = 0,
        Suffix = " ms",
        Callback = function(value)
            st.offset = value
        end,
    })
    if hasVim then
        play:AddSlider("RoBeats_VirtualOffset", {
            Text = "Virtual Input offset",
            Tooltip = "Extra timing adjustment for Virtual Input.",
            Min = -100,
            Max = 100,
            Default = st.vimOffset,
            Rounding = 0,
            Suffix = " ms",
            Callback = function(value)
                st.vimOffset = value
            end,
        })
    end
    play:AddSlider("RoBeats_TapDuration", {
        Text = "Tap duration",
        Min = 10,
        Max = 80,
        Default = st.tapMs,
        Rounding = 0,
        Suffix = " ms",
        Callback = function(value)
            st.tapMs = value
        end,
    })

    st.statusLabel = live:AddLabel(st.status, true)
    st.inputLabel = live:AddLabel("Notes sent: 0")
    live:AddButton("Rebind", function()
        st:Rebind()
        Library:Notify("Rebinding RoBeats")
    end)
    if st.external then
        local lanes = Main:AddRightGroupbox("Lane keys")
        for lane = 1, 4 do
            lanes:AddInput("RoBeats_ExternalKey_" .. lane, {
                Text = "Lane " .. lane,
                Default = st.laneKeys[lane].Name,
                Finished = true,
                Callback = function(value)
                    if not setLaneKey(lane, value) then
                        Library:Notify("Unknown key for lane " .. lane)
                    end
                end,
            })
        end
    end

    local rewards = Misc:AddLeftGroupbox("NPC rewards")
    local gear = Misc:AddRightGroupbox("Gear")
    if st.external then
        rewards:AddLabel("NPC rewards need an executor that can read RoBeats' lobby.", true)
        gear:AddLabel("Gear options need access to RoBeats' inventory.", true)
    else
        st.rewardLabel = rewards:AddLabel("Collect coin and star gifts from lobby NPCs.", true)
        rewards:AddButton("Collect NPC gifts", function()
            if not st.miscBusy then
                st.stopClaims = false
                work("rewardText", collectRewards, "Looking for NPC gifts")
            end
        end)
        rewards:AddButton("Stop collecting", function()
            st.stopClaims = true
        end)

        st.gearLabel = gear:AddLabel("Equip the highest-power gear you own in each slot.", true)
        gear:AddButton("Equip best owned gear", function()
            work("gearText", equipBest, "Checking owned gear")
        end)
        gear:AddButton("Open Gear Shop", function()
            if openGearShop() then
                Library:Toggle(false)
            else
                Library:Notify("Gear Shop is available in the lobby")
            end
        end)
    end

    local menu = Settings:AddLeftGroupbox("Menu")
    menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", {
        Default = "RightControl",
        Mode = "Toggle",
        NoUI = true,
        Text = "Menu key",
    })
    Library.ToggleKeybind = Library.Options.MenuKeybind
    menu:AddButton("Unload", function()
        st:Unload()
    end)

    if type(isfolder) == "function" and type(makefolder) == "function" and type(writefile) == "function"
        and type(isfile) == "function" and type(readfile) == "function" and type(listfiles) == "function" then
        local ok, err = pcall(function()
            local ThemeManager = loadPart("addons/ThemeManager.lua")
            local SaveManager = loadPart("addons/SaveManager.lua")
            if not st.alive then
                return
            end
            ThemeManager:SetLibrary(Library)
            SaveManager:SetLibrary(Library)
            SaveManager:IgnoreThemeSettings()
            SaveManager:SetIgnoreIndexes({"MenuKeybind"})
            ThemeManager:SetFolder("RoBeatsAutoplayer")
            SaveManager:SetFolder("RoBeatsAutoplayer")
            SaveManager:BuildConfigSection(Settings)
            ThemeManager:ApplyToTab(Settings)
            SaveManager:LoadAutoloadConfig()
        end)
        if not ok and st.alive then
            warn("[RoBeats]", err)
            Library:Notify("Could not load themes and configs")
        end
    else
        menu:AddLabel("Config files are unavailable on this executor.", true)
    end
end

task.spawn(function()
    local ok, err = pcall(makeUI)
    if not ok and st.alive then
        st:Unload()
        warn("[RoBeats] Obsidian could not load:", err)
    end
end)
