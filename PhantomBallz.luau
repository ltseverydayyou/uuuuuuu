local gEnv

do
	local ok, env = pcall(function()
		if type(getgenv) == "function" then
			return getgenv()
		end
	end)
	gEnv = ok and type(env) == "table" and env or _G
	if type(gEnv) ~= "table" then
		gEnv = {}
	end
end

local function safeSvc(name, cr)
	local ok, svc = pcall(function()
		return game:GetService(name)
	end)
	if not ok or not svc then
		return nil
	end

	local fn = type(cr) == "function" and cr or (type(cloneref) == "function" and cloneref or nil)
	if fn then
		local okRef, ref = pcall(fn, svc)
		if okRef and ref then
			return ref
		end
	end

	return svc
end

local function safeCM(root, method, ...)
	local obj = root
	if type(root) == "string" then
		obj = safeSvc(root)
	end
	if typeof(obj) ~= "Instance" then
		return nil
	end

	local fn = obj[method]
	if type(fn) ~= "function" then
		return nil
	end

	local ok, res = pcall(fn, obj, ...)
	if ok then
		return res
	end
	return nil
end

local __lt = (function()
	local globalEnv = gEnv or _G or {}
	local sharedEnv = type(_G) == "table" and rawget(_G, "shared") or nil
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil)
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_service_resolver")
		if type(cached) == "table" then
			if type(cached.cs) ~= "function" then
				cached.cs = safeSvc
			end
			if type(cached.cm) ~= "function" then
				cached.cm = safeCM
			end
			return cached
		end
	end

	local loaded
	local loader = loadstring or load
	if type(loader) == "function" then
		local okSrc, src = pcall(function()
			return game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau")
		end)
		if okSrc and type(src) == "string" and src ~= "" then
			local okCompile, resolver = pcall(function()
				return loader(src, "@ServiceResolver.luau")
			end)
			if okCompile and type(resolver) == "function" then
				local okLoad, got = pcall(resolver)
				if okLoad and type(got) == "table" then
					loaded = got
				end
			end
		end
	end

	if type(loaded) ~= "table" then
		loaded = {}
	end
	if type(loaded.cs) ~= "function" then
		loaded.cs = safeSvc
	end
	if type(loaded.cm) ~= "function" then
		loaded.cm = safeCM
	end

	if cacheHost then
		cacheHost.__lt_service_resolver = loaded
	end

	return loaded
end)()

local function safeReq(mod)
	if typeof(mod) ~= "Instance" or not mod.Parent or not mod:IsA("ModuleScript") then
		return nil
	end
	if type(require) ~= "function" then
		return nil
	end
	local ok, res = pcall(require, mod)
	if ok then
		return res
	end
	return nil
end

local function waitChild(parent, name, tm)
	if typeof(parent) ~= "Instance" then
		return nil
	end
	return parent:FindFirstChild(name) or parent:WaitForChild(name, tm or 10)
end

local function stepSig()
	local r = safeSvc("RunService")
	return r and (r.PostSimulation or r.Heartbeat)
end

local function spamSig()
	local r = safeSvc("RunService")
	return r and (r.PostSimulation or r.Heartbeat)
end

if type(gEnv.__na_aex_cleanup) == "function" then
	pcall(gEnv.__na_aex_cleanup)
end
gEnv.__na_aex = true
gEnv.__na_aex_cleanup = nil

if game.GameId ~= 4538598064 then
	return
end

local cref = type(cloneref) == "function" and cloneref or nil
local Plrs = __lt.cs("Players", cref)
local Run = __lt.cs("RunService", cref)
local SS = __lt.cs("SoundService", cref)
local TS = __lt.cs("TweenService", cref)
local RSrv = __lt.cs("ReplicatedStorage", cref)
local UIS = __lt.cs("UserInputService", cref)
local SG = __lt.cs("StarterGui", cref)
local WS = workspace

local lp = Plrs and Plrs.LocalPlayer
if not lp then
	gEnv.__na_aex = nil
	return
end

local TSFolder = waitChild(RSrv, "TS", 10)
local Remotes = waitChild(RSrv, "Remotes", 10)

local PNotif = __lt.cm("ReplicatedStorage", "FindFirstChild", "PromptNotification")

local cleanup
local notify
local parryRemote
local cfg
local lastSend = 0

local function isParryRemote(v)
	return typeof(v) == "Instance" and v:IsA("RemoteEvent") and v.Parent ~= nil
end

local function resolveParryRemote()
	if isParryRemote(parryRemote) then
		return parryRemote
	end

	parryRemote = nil

	local touchTap = RSrv and RSrv:FindFirstChild("TouchTap") or nil
	if not touchTap or not touchTap:IsA("BindableEvent") or type(getconnections) ~= "function" then
		return nil
	end

	local okConnections, connections = pcall(getconnections, touchTap.Event)
	if not okConnections or type(connections) ~= "table" then
		return nil
	end

	for _, connection in ipairs(connections) do
		local fn = connection.Function
		if type(fn) == "function" then
			if type(getfenv) == "function" then
				local okEnv, env = pcall(getfenv, fn)
				if okEnv and type(env) == "table" then
					local globalEnv = rawget(env, "_G")
					local did = type(globalEnv) == "table" and rawget(globalEnv, "did2") or nil
					if isParryRemote(did) then
						parryRemote = did
						return parryRemote
					end
				end
			end

			if debug and type(debug.getupvalues) == "function" then
				local okUps, upvalues = pcall(debug.getupvalues, fn)
				if okUps and type(upvalues) == "table" then
					for _, value in pairs(upvalues) do
						if type(value) == "table" and rawget(value, "Owner") == lp and rawget(value, "BaseDistance") == 8.5 then
							local did = rawget(value, "did")
							if isParryRemote(did) then
								parryRemote = did
								return parryRemote
							end
						end
					end
				end
			end
		end
	end

	return nil
end

function notify(txt, okv)
	task.defer(function()
		if PNotif then
			local ok = pcall(function()
				PNotif:Fire(txt, okv)
			end)
			if ok then
				return
			end
		end
		if SG then
			pcall(function()
				SG:SetCore("SendNotification", {
					Title = "Nameless Admin",
					Text = tostring(txt),
					Duration = 4
				})
			end)
		end
	end)
end

local function getAim(cf)
	if not cfg or not cfg.aim then
		return cf.LookVector
	end
	local ch = lp.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return cf.LookVector
	end

	local closest, best = math.huge, nil
	for _, plr in Plrs:GetPlayers() do
		if plr ~= lp and (not lp.Team or plr.Team ~= lp.Team) then
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local dist = (root.Position - hrp.Position).Magnitude
				if dist < closest then
					closest, best = dist, root
				end
			end
		end
	end
	if best then
		local dir = best.Position - cf.Position
		if dir.Magnitude > 0.01 then
			return dir.Unit
		end
	end
	return cf.LookVector
end

local function sendParry()
	if lastSend > 0 and os.clock() - lastSend < 0.048 then
		return false
	end
	local remote = resolveParryRemote()
	if not remote then
		return false
	end

	local cam = WS.CurrentCamera
	local cf = cam and cam.CFrame or CFrame.identity
	local pos, dir = cf.Position, getAim(cf)
	local packet = buffer.create(25)
	buffer.writeu8(packet, 0, 1)
	buffer.writef32(packet, 1, pos.X)
	buffer.writef32(packet, 5, pos.Y)
	buffer.writef32(packet, 9, pos.Z)
	buffer.writef32(packet, 13, dir.X)
	buffer.writef32(packet, 17, dir.Y)
	buffer.writef32(packet, 21, dir.Z)

	lastSend = os.clock()
	local ok = pcall(remote.FireServer, remote, packet)
	if not ok then
		parryRemote = nil
	end
	return ok
end

notify("Auto Parry loaded (Remote)", true)

do
	local mas = __lt.cm("SoundService", "FindFirstChild", "Master")
	local mus = mas and mas:FindFirstChild("Music")
	local gam = mus and mus:FindFirstChild("Game")
	local lob = mus and mus:FindFirstChild("Lobby")
	local main = lob and lob:FindFirstChild("Main")

	if mus and gam and main then
		local saved = {}
		for _, v in gam:GetChildren() do
			if v:IsA("Sound") then
				saved[v] = v.Volume
				v.Volume = 0
			end
		end

		local ids = {
			"rbxassetid://15448175657",
			"rbxassetid://15448189246",
			"rbxassetid://15492387259",
			"rbxassetid://15492384385",
			"rbxassetid://15619382428",
			"rbxassetid://15619385373",
			"rbxassetid://15933457903"
		}

		local spd = {1, 1.1, 1, 1, 1, 1, 1}
		local MAXV = 1
		local FADE = 0.35
		local vars = table.create(#ids)

		for i = 1, #ids do
			local s = Instance.new("Sound")
			s.Name = "Variant" .. i
			s.SoundId = ids[i]
			s.SoundGroup = mus
			s.Looped = false
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.PlaybackSpeed = spd[i]
			pcall(function()
				s.Pitch = spd[i]
			end)
			s.Volume = 0
			s.Parent = gam
			vars[i] = s
		end

		local function isPlay(s)
			if not s or not s.Parent then
				return false
			end
			local ok, v = pcall(function()
				return s.IsPlaying
			end)
			if ok then
				return v
			end
			ok, v = pcall(function()
				return s.Playing
			end)
			return ok and v or false
		end

		local tws = {}

		local function twVol(s, v, t)
			if not (s and s.Parent) then
				return
			end

			local old = tws[s]
			if old then
				pcall(function()
					old:Cancel()
				end)
			end

			local ok, tw = pcall(function()
				return TS:Create(s, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					Volume = v
				})
			end)

			if ok and tw then
				tws[s] = tw
				tw.Completed:Once(function()
					if tws[s] == tw then
						tws[s] = nil
					end
				end)
				tw:Play()
			else
				pcall(function()
					s.Volume = v
				end)
			end
		end

		local function stopFade(s, t)
			if not (s and s.Parent) then
				return
			end
			twVol(s, 0, t)
			task.delay(t, function()
				if dead or not (s and s.Parent) then
					return
				end
				pcall(function()
					s:Stop()
				end)
				pcall(function()
					s.Volume = 0
				end)
			end)
		end

		local rng = Random.new()
		local cur, curI, con, tok = nil, nil, nil, 0
		musicStop = function()
			tok += 1
			if con then
				con:Disconnect()
				con = nil
			end
			for _, tween in tws do
				pcall(function() tween:Cancel() end)
			end
			table.clear(tws)
			for _, sound in vars do
				if sound.Parent then
					sound:Stop()
					sound:Destroy()
				end
			end
			for sound, volume in saved do
				if sound.Parent then
					sound.Volume = volume
				end
			end
		end

		local function clearEnded()
			if con then
				con:Disconnect()
				con = nil
			end
		end

		local function pickNext(lastI)
			if #vars <= 1 then
				return 1
			end
			local i
			repeat
				i = rng:NextInteger(1, #vars)
			until i ~= lastI
			return i
		end

		local function playRand()
			tok += 1
			local my = tok
			clearEnded()

			local i = pickNext(curI)
			curI = i
			local s = vars[i]
			cur = s

			if not (s and s.Parent) then
				cur = nil
				return
			end

			pcall(function()
				s:Stop()
				s.TimePosition = 0
				s.Volume = 0
				s:Play()
			end)

			twVol(s, MAXV, 0.45)

			con = s.Ended:Connect(function()
				if tok ~= my then
					return
				end
				if not dead and main.Parent and not isPlay(main) then
					playRand()
				else
					cur = nil
				end
			end)
		end

		task.spawn(function()
			while not dead and main.Parent do
				if isPlay(main) then
					tok += 1
					clearEnded()

					if cur then
						local s = cur
						cur = nil
						stopFade(s, FADE)
					end

					repeat
						task.wait(0.1)
					until dead or not (main.Parent and isPlay(main))
				else
					if not (cur and cur.Parent and isPlay(cur)) then
						playRand()
					end
					task.wait(0.05)
				end
			end

			tok += 1
			clearEnded()
			if cur then
				stopFade(cur, 0.25)
			end
		end)
	end
end

local gi
do
	local mod = TSFolder and safeReq(TSFolder:FindFirstChild("GameInfo"))
	if mod and mod.GameInfo then
		gi = mod.GameInfo
	end
end

local br
local isClash
do
	local bf = TSFolder and TSFolder:FindFirstChild("BallReplicator")
	local mod = bf and safeReq(bf:FindFirstChild("BallReplicator"))
	if mod and mod.BallReplicator then
		br = mod.BallReplicator
	end
	local folder = TSFolder and TSFolder:FindFirstChild("Gameplay")
	local gm = folder and safeReq(folder:FindFirstChild("GameBall"))
	local obj = gm and gm.GameBall
	if obj and type(obj.IsInClash) == "function" then
		isClash = function()
			local ok, result = pcall(obj.IsInClash, obj, lp)
			return ok and result == true
		end
	end
end

cfg = {
	auto = true,
	clash = true,
	spam = false,
	aim = false,
	fast = false,
	vis = true,
	esp = true,
	fx = true
}

local white = Color3.fromRGB(255, 255, 255)
local red = Color3.fromRGB(255, 0, 0)
local softRed = Color3.fromRGB(255, 60, 60)
local green = Color3.fromRGB(60, 255, 120)
local yellow = Color3.fromRGB(255, 200, 60)

local simConn
local spamConn
local spamAcc = 0
local spamLast = 0
local spamStep = 1 / 20
local spamBurst = 1
local ancConn
local charConn
local fxConn
local ring
local mob
local syncIcon = false
local bindId = 0
local dead = false
local inputConn
local ballGui
local ballText
local targetMark
local musicStop

local delMap = {
	ballhit = true,
	slasheffect = true
}

local function disc(c)
	if c then
		c:Disconnect()
	end
	return nil
end

local function kill(o)
	if o then
		pcall(function()
			o:Destroy()
		end)
	end
	return nil
end

local function getBall()
	local bm = gi and gi.BallModel
	if bm and bm.Parent then
		return bm
	end
	return WS:FindFirstChild("GameBall")
end

local function tgtOn()
	local target = WS:GetAttribute("GameBallTarget")
	if type(target) == "number" and target > 0 then
		return target == lp.UserId
	end

	local sd = br and br.syncData
	return sd ~= nil and (sd.HighlightTargetPlayerID == lp.UserId or sd.TargetPlayerID == lp.UserId)
end

local function setRingOn(v)
	if ring and ring.Parent then
		ring.Transparency = v and 0.5 or 1
	end
end

local function updIcons()
	if not mob then
		return
	end

	syncIcon = true

	if mob.spam then
		mob.spam:setLabel(cfg.spam and "Spam: ON" or "Spam: OFF")
		if cfg.spam then
			mob.spam:select("Sync", mob.spam)
		else
			mob.spam:deselect("Sync", mob.spam)
		end
	end

	if mob.vis then
		mob.vis:setLabel(cfg.vis and "Visualizer: ON" or "Visualizer: OFF")
		if cfg.vis then
			mob.vis:select("Sync", mob.vis)
		else
			mob.vis:deselect("Sync", mob.vis)
		end
	end

	if mob.fx then
		mob.fx:setLabel(cfg.fx and "FX Clean: ON" or "FX Clean: OFF")
		if cfg.fx then
			mob.fx:select("Sync", mob.fx)
		else
			mob.fx:deselect("Sync", mob.fx)
		end
	end

	for key, label in {
		auto = "Auto Parry", clash = "Auto Clash", aim = "Auto Aim",
		fast = "Aggressive", esp = "Ball ESP"
	} do
		local icon = mob[key]
		if icon then
			icon:setLabel(label .. (cfg[key] and ": ON" or ": OFF"))
			if cfg[key] then
				icon:select("Sync", icon)
			else
				icon:deselect("Sync", icon)
			end
		end
	end
	if mob.root then
		mob.root:setLabel(cfg.auto and "Parry: ON" or "Parry: OFF")
	end
	setRingOn(cfg.vis)
	if ballGui then ballGui.Enabled = cfg.esp end
	if targetMark then targetMark.Enabled = cfg.esp end

	syncIcon = false
end

local function runSpam(dt)
	if not cfg.spam or not tgtOn() or not getBall() then
		spamAcc = 0
		spamLast = os.clock()
		return
	end

	local now = os.clock()
	local add = 0
	if spamLast > 0 then
		add = now - spamLast
	elseif type(dt) == "number" and dt > 0 then
		add = dt
	end
	spamLast = now

	if type(dt) == "number" and dt > add and dt < 0.25 then
		add = dt
	end

	if add < 0 then
		add = 0
	elseif add > spamStep * spamBurst then
		add = spamStep * spamBurst
	end

	spamAcc = math.min(spamAcc + add, spamStep * spamBurst)
	local sent = 0
	while spamAcc >= spamStep and sent < spamBurst do
		spamAcc -= spamStep
		sent += 1
		sendParry()
	end
end

local function setSpam(v)
	if cfg.spam == v then
		updIcons()
		return
	end

	cfg.spam = v

	if cfg.spam then
		spamAcc = spamStep
		spamLast = os.clock()
		if not spamConn then
			local sig = spamSig()
			if sig then
				spamConn = sig:Connect(function(dt)
					runSpam(dt)
				end)
			end
		end
	else
		spamConn = disc(spamConn)
		spamAcc = 0
		spamLast = 0
	end

	updIcons()
end

local function setVis(v)
	cfg.vis = v and true or false
	setRingOn(cfg.vis)
	updIcons()
end

local function setFx(v)
	cfg.fx = v and true or false
	updIcons()
end

local function setExtra(key, v)
	cfg[key] = v and true or false
	updIcons()
end

local function makeESP()
	if ballGui then return end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PhantomBallzInfo"
	gui.Size = UDim2.fromOffset(150, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.Enabled = cfg.esp
	gui.Parent = lp:WaitForChild("PlayerGui")
	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundTransparency = 1
	txt.TextColor3 = white
	txt.TextStrokeTransparency = 0.25
	txt.TextScaled = true
	txt.Font = Enum.Font.GothamBold
	txt.Text = "BALL"
	txt.Parent = gui
	ballGui, ballText = gui, txt

	local mark = Instance.new("Highlight")
	mark.Name = "PhantomBallzTarget"
	mark.FillColor = red
	mark.OutlineColor = yellow
	mark.FillTransparency = 0.8
	mark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	mark.Enabled = cfg.esp
	mark.Parent = lp.PlayerGui
	targetMark = mark
end

local function clearBind()
	bindId += 1
	simConn = disc(simConn)
	ancConn = disc(ancConn)
	ring = kill(ring)
end

local function makeRing()
	local p = Instance.new("Part")
	p.Name = "__ltseverydayyou__VISUALIZER__"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.ForceField
	p.Transparency = cfg.vis and 0.5 or 1
	p.Color = white
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(10, 10, 10)
	p.Parent = WS
	return p
end

local function bind(ch)
	clearBind()

	if dead or not (ch and ch.Parent) then
		return
	end

	local myId = bindId
	local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:WaitForChild("HumanoidRootPart", 10)
	if myId ~= bindId or not (hrp and hrp.Parent) then
		return
	end

	ring = makeRing()
	makeESP()

	local lastPos
	local lastT
	local vel = Vector3.zero
	local tau = 0.05
	local flashT = 0
	local armed = true
	local lastTargeted = false
	local ping = 0
	local pingAt = 0
	local espAt = 0
	local lastHit = 0
	local clashAt = 0
	local clash = false

	local ball
	local ballAt = 0
	local ballCd = 0.12

	local sig = stepSig()
	if not sig then
		return
	end

	simConn = sig:Connect(function(dt)
		if dead or myId ~= bindId then
			return
		end

		if not (ch.Parent and hrp.Parent and ring and ring.Parent) then
			clearBind()
			return
		end

		local now = os.clock()

		if now - pingAt >= 1 then
			pingAt = now
			local okPing, value = pcall(function()
				return lp:GetNetworkPing()
			end)
			if okPing and type(value) == "number" and value >= 0 then
				ping = value
			end
		end

		if not (ball and ball.Parent) or now - ballAt >= ballCd then
			ball = getBall()
			ballAt = now
		end

		if not (ball and ball.Parent) then
			if ballGui then ballGui.Adornee = nil end
			if targetMark then targetMark.Adornee = nil end
			ring.Color = cfg.spam and red or white
			ring.CFrame = CFrame.new(hrp.Position)
			armed = true
			lastTargeted = false
			return
		end

		local bp = ball.Position
		local raw
		local okVel, av = pcall(function()
			return ball.AssemblyLinearVelocity
		end)

		if okVel and typeof(av) == "Vector3" and av.Magnitude > 0.1 then
			raw = av
			vel = av
			lastPos = bp
			lastT = now
		else
			if lastPos and lastT then
				local dtt = now - lastT
				if dtt > 0 then
					raw = (bp - lastPos) / dtt
					local frameDt = type(dt) == "number" and math.max(dt, 1 / 240) or 1 / 60
					local a = frameDt / (tau + frameDt)
					vel = vel + (raw - vel) * a
				end
			end
			lastPos = bp
			lastT = now
		end

		local hrpPos = hrp.Position
		local off = hrpPos - bp
		local distance = off.Magnitude
		local sd = br and br.syncData
		local syncSpeed = sd and sd.Speed
		local speed = math.max(vel.Magnitude, type(syncSpeed) == "number" and syncSpeed or 0)
		if vel.Magnitude < speed * 0.15 and br and type(br.baseSnap) == "table" then
			local dir = br.baseSnap.direction
			if typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then
				vel = dir.Unit * speed
			end
		end
		local targeted = tgtOn()
		local approaching = distance > 0.1 and vel:Dot(off.Unit) > 2
		if now - clashAt > 0.12 then
			clashAt = now
			clash = isClash and isClash() or false
		end

		if not targeted then
			armed = true
		elseif not lastTargeted then
			armed = true
		end
		lastTargeted = targeted

		local display = br and type(br.displayDelay) == "number" and br.displayDelay or 0
		local lead = math.clamp(0.10 + ping * 1.5 + display * 0.3 + (cfg.fast and 0.06 or 0), 0.115, 0.40)
		local parryRadius = math.clamp(speed * lead + 8.5, 11, 220)

		ring.Size = Vector3.new(parryRadius * 2, parryRadius * 2, parryRadius * 2)
		ring.CFrame = CFrame.new(hrpPos)

		if cfg.spam then
			ring.Color = red
		elseif now - flashT <= 0.12 then
			ring.Color = softRed
		elseif not targeted then
			ring.Color = white
		elseif distance <= parryRadius then
			ring.Color = green
		else
			ring.Color = yellow
		end

		if now - espAt >= 0.2 then
			espAt = now
			if ballGui then
				ballGui.Adornee = ball
				ballGui.Enabled = cfg.esp
			end
			if ballText then
				ballText.Text = string.format("BALL %.0f studs/s\n%.0f studs", speed, distance)
				ballText.TextColor3 = targeted and red or white
			end
			if targetMark then
				local id = WS:GetAttribute("GameBallTarget")
				if type(id) ~= "number" or id == 0 then
					id = sd and sd.HighlightTargetPlayerID or 0
				end
				local player = id and Plrs:GetPlayerByUserId(id)
				targetMark.Adornee = player and player ~= lp and player.Character or nil
				targetMark.Enabled = cfg.esp
			end
		end

		if targeted and approaching and speed > 5 and distance <= parryRadius then
			if cfg.auto and armed and now - lastHit > 0.095 then
				armed = false
				lastHit = now
				flashT = now
				sendParry()
			elseif cfg.auto and cfg.clash and clash and now - lastHit > 0.12 then
				lastHit = now
				flashT = now
				sendParry()
			elseif cfg.auto and not armed and distance < parryRadius * 0.65 and now - lastHit > 0.22 then
				lastHit = now
				flashT = now
				sendParry()
			end
		elseif not approaching and now - lastHit > 0.08 then
			armed = true
		end
	end)

	ancConn = ch.AncestryChanged:Connect(function(_, p)
		if not p then
			clearBind()
		end
	end)
end

if UIS then
	inputConn = UIS.InputBegan:Connect(function(inp, gpe)
		if dead or gpe or UIS:GetFocusedTextBox() then
			return
		end

		local kc = inp.KeyCode
		if kc == Enum.KeyCode.X then
			setSpam(not cfg.spam)
		elseif kc == Enum.KeyCode.Z then
			setVis(not cfg.vis)
		elseif kc == Enum.KeyCode.C then
			setFx(not cfg.fx)
		elseif kc == Enum.KeyCode.V then
			setExtra("auto", not cfg.auto)
		elseif kc == Enum.KeyCode.B then
			setExtra("aim", not cfg.aim)
		elseif kc == Enum.KeyCode.N then
			setExtra("esp", not cfg.esp)
		elseif kc == Enum.KeyCode.M then
			setExtra("clash", not cfg.clash)
		end
	end)
end

task.spawn(function()
	local ok, Icon = pcall(function()
		return (loadstring(game:HttpGet("https://ltseverydayyou.gitlab.io/uuuuuuu/Icon.luau")))()
	end)

	if dead then return end
	if not ok or not Icon then
		warn("Failed to load topbar icons")
		return
	end

	local root = Icon.new()
		:setName("AEXRoot")
		:setLabel("Auto Parry")
		:align("Right")
		:autoDeselect(false)

	local spam = Icon.new()
		:setName("ParrySpam")
		:setLabel("Spam: OFF")
		:autoDeselect(false)

	local vis = Icon.new()
		:setName("ParryVis")
		:setLabel("Visualizer: ON")
		:autoDeselect(false)

	local fx = Icon.new()
		:setName("ParryFx")
		:setLabel("FX Clean: ON")
		:autoDeselect(false)

	local extra = {}
	local extraConns = {}
	for _, opt in {
		{"auto", "Auto Parry"}, {"clash", "Auto Clash"},
		{"aim", "Auto Aim"}, {"fast", "Aggressive"}, {"esp", "Ball ESP"}
	} do
		local key = opt[1]
		local icon = Icon.new():setName("PB" .. key):setLabel(opt[2]):autoDeselect(false)
		extra[key] = icon
		table.insert(extraConns, icon.selected:Connect(function()
			if not syncIcon and not dead then setExtra(key, true) end
		end))
		table.insert(extraConns, icon.deselected:Connect(function()
			if not syncIcon and not dead then setExtra(key, false) end
		end))
	end
	root:setMenu({extra.auto, extra.clash, spam, extra.aim, extra.fast, vis, extra.esp, fx})

	local c1 = spam.selected:Connect(function()
		if syncIcon then
			return
		end
		setSpam(true)
	end)

	local c2 = spam.deselected:Connect(function()
		if syncIcon then
			return
		end
		setSpam(false)
	end)

	local c3 = vis.selected:Connect(function()
		if syncIcon then
			return
		end
		setVis(true)
	end)

	local c4 = vis.deselected:Connect(function()
		if syncIcon then
			return
		end
		setVis(false)
	end)

	local c5 = fx.selected:Connect(function()
		if syncIcon then
			return
		end
		setFx(true)
	end)

	local c6 = fx.deselected:Connect(function()
		if syncIcon then
			return
		end
		setFx(false)
	end)

	if root.addToJanitor then
		root:addToJanitor(c1)
		root:addToJanitor(c2)
		root:addToJanitor(c3)
		root:addToJanitor(c4)
		root:addToJanitor(c5)
		root:addToJanitor(c6)
		for _, con in extraConns do
			root:addToJanitor(con)
		end

		root:addToJanitor(function()
			dead = true
			clearBind()
			spamConn = disc(spamConn)
			charConn = disc(charConn)
			fxConn = disc(fxConn)
		end)
	end

	mob = {
		root = root,
		spam = spam,
		vis = vis,
		fx = fx,
		auto = extra.auto,
		clash = extra.clash,
		aim = extra.aim,
		fast = extra.fast,
		esp = extra.esp
	}

	updIcons()
end)

charConn = lp.CharacterAdded:Connect(function(ch)
	task.defer(bind, ch)
end)

if lp.Character then
	task.defer(bind, lp.Character)
end

do
	local function chk(inst)
		if dead or not cfg.fx then
			return
		end

		if not inst or not inst.Parent then
			return
		end

		if not inst:IsDescendantOf(WS) then
			return
		end

		local n = inst.Name
		if type(n) ~= "string" or n == "" then
			return
		end

		local l = n:lower()
		if delMap[l] or l:find("ballhit", 1, true) or l:find("slasheffect", 1, true) then
			pcall(function()
				inst:Destroy()
			end)
		end
	end

	for _, d in WS:QueryDescendants("#BallHit, #SlashEffect") do
		task.defer(chk, d)
	end

fxConn = WS.DescendantAdded:Connect(function(inst)
		if dead or not cfg.fx then return end
		local n = inst.Name:lower()
		if delMap[n] or n:find("ballhit", 1, true) or n:find("slasheffect", 1, true) then
			task.defer(chk, inst)
		end
	end)
end

cleanup = function()
	dead = true
	clearBind()
	spamConn = disc(spamConn)
	charConn = disc(charConn)
	fxConn = disc(fxConn)
	inputConn = disc(inputConn)
	ballGui = kill(ballGui)
	targetMark = kill(targetMark)
	ballText = nil
	if musicStop then
		pcall(musicStop)
		musicStop = nil
	end
	if mob and mob.root and type(mob.root.destroy) == "function" then
		pcall(function()
			mob.root:destroy()
		end)
	end
	gEnv.__na_aex = nil
	gEnv.__na_aex_cleanup = nil
end

gEnv.__na_aex_cleanup = cleanup