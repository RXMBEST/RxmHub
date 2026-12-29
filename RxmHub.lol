local Library = loadstring(game:HttpGet("https://rxmbest.github.io/rxmthebest-ui/"))("library")

-- catat kartu yang dibuat fn, supaya bisa disembunyikan per tech
local function capture(Tab, fn)
	local before = {}
	for _, c in ipairs(Tab.Page:GetChildren()) do before[c] = true end
	fn()
	local list = {}
	for _, c in ipairs(Tab.Page:GetChildren()) do
		if not before[c] and c:IsA("GuiObject") then list[#list + 1] = c end
	end
	return list
end

function Library:AddAutoBlock(Window, Tab, opts)
	assert(Window and Tab, "AddAutoBlock(Window, Tab): Window/Tab is missing")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local LP = Players.LocalPlayer

	local CFG = {
	    Keybind = Enum.KeyCode.B,
	    AutoBlock = true,
	    CounterM1 = true,
	    CharacterLock = true,
	    BlockRange = 14,
	    M1HoldMs = 220,
	    FourthM1HoldMs = 320,
	    LockRange = 14,
	    LockStrength = 80,
	    DashBlockRange = 28,
	    DashHoldMs = 450,
	}

	for k, v in pairs(opts or {}) do CFG[k] = v end

	local M1, SPECIAL, DASH = {}, {}, {}
	local function add(set, list)
	    for id in list:gmatch("%d+") do set[id] = true end
	end
	add(M1, "10469493270 10469630950 10469639222 10469643643") -- Saitama
	add(M1, "13532562418 13532600125 13532604085 13294471966") -- Garou
	add(M1, "13491635433 13296577783 13295919399 13295936866") -- Genos
	add(M1, "13370310513 13390230973 13378751717 13378708199") -- Sonic
	add(M1, "14004222985 13997092940 14001963401 14136436157") -- Metal Bat
	add(M1, "15259161390 15240216931 15240176873 15162694192") -- Atomic
	add(M1, "16515503507 16515520431 16515448089 16552234590") -- Tatsumaki
	add(M1, "17889458563 17889461810 17889471098 17889290569") -- Suiryu
	add(M1, "123005629431309 100059874351664 104895379416342 134775406437626") -- Idk
	add(M1, "13532608661 113390230973 14357997687") -- ID lama dari script sebelumnya
	add(SPECIAL, "10503381238 13379003796") -- atas (uppercut)
	add(SPECIAL, "10470104242") -- bawah (downslam)
	add(DASH, "10479335397") -- dash

	local env = (getgenv and getgenv()) or _G
	if env.XT_AB_Cleanup then pcall(env.XT_AB_Cleanup) end

	local conns, armed, busy = {}, true, false
	local count, lastSeen = {}, {}
	local lastTarget, lastBlock = nil, 0
	local attacker, attackedAt = nil, 0

	env.XT_AB_ManualBlock = false
	if not env.XT_AB_Hooked and hookmetamethod and getnamecallmethod then
	    env.XT_AB_Hooked = pcall(function()
	        local wrap = newcclosure or function(f) return f end
	        local old
	        old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
	            if getnamecallmethod() == "FireServer" and not (checkcaller and checkcaller()) then
	                local data = ...
	                if type(data) == "table" and data.Key == Enum.KeyCode.F
	                    and typeof(self) == "Instance" and self.Name == "Communicate" then
	                    if data.Goal == "KeyPress" then
	                        env.XT_AB_ManualBlock = true
	                    elseif data.Goal == "KeyRelease" then
	                        env.XT_AB_ManualBlock = false
	                    end
	                end
	            end
	            return old(self, ...)
	        end))
	    end)
	end

	local function bind(signal, fn)
	    local c = signal:Connect(fn)
	    table.insert(conns, c)
	    return c
	end

	local function parts(char)
	    if not char then return end
	    local root = char:FindFirstChild("HumanoidRootPart")
	    local hum = char:FindFirstChildOfClass("Humanoid")
	    if root and hum and hum.Health > 0 then return root, hum end
	end

	local function ragdolled()
	    local _, hum = parts(LP.Character)
	    if not hum then return true end
	    local s = hum:GetState()
	    return s == Enum.HumanoidStateType.Ragdoll
	        or s == Enum.HumanoidStateType.Physics
	        or s == Enum.HumanoidStateType.GettingUp
	end

	local function send(data)
	    local char = LP.Character
	    local remote = char and char:FindFirstChild("Communicate")
	    if remote then remote:FireServer(data) end
	end

	local function punch()
	    send({ Goal = "LeftClick", Mobile = true })
	    task.delay(0.05, function()
	        send({ Goal = "LeftClickRelease", Mobile = true })
	    end)
	end

	local holdUntil = 0
	local function blockThenPunch(holdMs)
	    if ragdolled() then return end
	    holdUntil = math.max(holdUntil, os.clock() + holdMs / 1000)
	    if busy then return end -- sudah block, cukup diperpanjang
	    busy = true
	    send({ Goal = "KeyPress", Key = Enum.KeyCode.F })
	    task.spawn(function()
	        while armed and os.clock() < holdUntil do task.wait() end
	        send({ Goal = "KeyRelease", Key = Enum.KeyCode.F })
	        busy = false
	        if armed and CFG.CounterM1 and not ragdolled() then punch() end
	    end)
	end

	local function onAttack(plr, kind)
	    if not armed then return end
	    local mine = parts(LP.Character)
	    local theirs = parts(plr.Character)
	    if not (mine and theirs) then return end
	    local range = kind == "dash" and CFG.DashBlockRange or CFG.BlockRange
	    if (mine.Position - theirs.Position).Magnitude > range then return end
	    local toMe = (mine.Position - theirs.Position) * Vector3.new(1, 0, 1)
	    local facing = toMe.Magnitude < 2 or theirs.CFrame.LookVector:Dot(toMe.Unit) > 0.2
	    if facing and (plr == attacker or os.clock() - attackedAt > 0.8) then
	        attacker, attackedAt = plr, os.clock()
	    end
	    if not CFG.AutoBlock then return end

	    local hold = kind == "dash" and CFG.DashHoldMs or CFG.FourthM1HoldMs
	    if kind == "m1" then
	        local now, id = os.clock(), plr.UserId
	        if now - (lastSeen[id] or 0) > 1.5 then count[id] = 0 end
	        count[id] = (count[id] or 0) + 1
	        lastSeen[id] = now
	        local cooldown = (plr == lastTarget) and 1.2 or 0.6
	        if now - lastBlock < cooldown then return end
	        lastTarget, lastBlock = plr, now
	        if count[id] % 4 ~= 0 then hold = CFG.M1HoldMs end
	    end
	    blockThenPunch(hold)
	end

	local function watch(plr)
	    if plr == LP then return end
	    local function onChar(char)
	        local hum = char:WaitForChild("Humanoid", 10)
	        local animator = hum and hum:WaitForChild("Animator", 10)
	        if not animator then return end
	        bind(animator.AnimationPlayed, function(track)
	            local anim = track.Animation
	            local id = anim and anim.AnimationId:match("%d+")
	            if not id then return end
	            local kind = (M1[id] and "m1") or (SPECIAL[id] and "special") or (DASH[id] and "dash")
	            if kind then onAttack(plr, kind) end
	        end)
	    end
	    if plr.Character then task.spawn(onChar, plr.Character) end
	    bind(plr.CharacterAdded, onChar)
	end

	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	bind(Players.PlayerAdded, watch)

	local function closest()
	    local mine = parts(LP.Character)
	    if not mine then return end
	    local best, dist = nil, CFG.LockRange
	    for _, p in ipairs(Players:GetPlayers()) do
	        local root = p ~= LP and parts(p.Character)
	        if root then
	            local d = (root.Position - mine.Position).Magnitude
	            if d <= dist then best, dist = root, d end
	        end
	    end
	    return best
	end

	local function attackerRoot()
	    if not attacker then return end
	    local manual = env.XT_AB_ManualBlock or UIS:IsKeyDown(Enum.KeyCode.F)
	    local limit = manual and 4 or 2
	    if (busy or manual) and os.clock() - attackedAt < limit then
	        return (parts(attacker.Character))
	    end
	end

	local locking = false
	local function restoreRotate()
	    if not locking then return end
	    locking = false
	    local _, hum = parts(LP.Character)
	    if hum then hum.AutoRotate = true end
	end

	-- M1 milikmu dideteksi dari animasinya, jadi jalan di PC maupun tombol HP
	local lastSwing = 0
	local function swinging()
	    local _, hum = parts(LP.Character)
	    for _, track in ipairs(hum and hum:GetPlayingAnimationTracks() or {}) do
	        local anim = track.Animation
	        local id = anim and anim.AnimationId:match("%d+")
	        if id and (M1[id] or SPECIAL[id]) then
	            lastSwing = os.clock()
	            break
	        end
	    end
	    return os.clock() - lastSwing < 0.3 -- jeda kecil antar pukulan kombo
	end

	bind(RunService.Heartbeat, function(dt)
	    if not armed or Library.Gliding then return end
	    local root, hum = parts(LP.Character)
	    -- body lock cuma jalan saat block (olehmu atau auto block) dan saat M1
	    local holding = busy or env.XT_AB_ManualBlock
	        or (UIS:IsKeyDown(Enum.KeyCode.F) and not UIS:GetFocusedTextBox())
	    local target = (holding or swinging()) and (attackerRoot() or closest())
	    if not (CFG.CharacterLock and root and target) or ragdolled() then
	        restoreRotate()
	        return
	    end
	    hum.AutoRotate = false
	    locking = true
	    local look = Vector3.new(target.Position.X, root.Position.Y, target.Position.Z)
	    if (look - root.Position).Magnitude > 0.1 then
	        root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, look),
	            math.clamp(CFG.LockStrength * dt, 0, 1))
	    end
	end)

	local defaults, controls = {}, {}
	for k, v in pairs(CFG) do defaults[k] = v end

	local master = Tab:AddToggle("AUTO BLOCK", true, function(v)
	    armed = v
	    if not v then restoreRotate() end
	end)
	local function toggle(label, key)
	    controls[key] = { Tab:AddToggle(label, CFG[key], function(v)
	        CFG[key] = v
	        if key == "CharacterLock" and not v then restoreRotate() end
	    end), 1 }
	end
	local function slider(label, key, min, max, step, suffix, scale)
	    scale = scale or 1
	    controls[key] = { Tab:AddSlider(label, min, max, step, CFG[key] * scale, suffix, function(v)
	        CFG[key] = v / scale
	    end), scale }
	end

	Tab:AddSection("Auto Block")
	toggle("Counter M1", "CounterM1")
	slider("Block Range", "BlockRange", 6, 30, 1, " st")
	slider("M1 Block Hold", "M1HoldMs", 100, 500, 10, " ms")
	slider("4th M1 Block Hold", "FourthM1HoldMs", 150, 700, 10, " ms")
	slider("Dash Block Range", "DashBlockRange", 8, 50, 1, " st")
	slider("Dash Block Hold", "DashHoldMs", 200, 1000, 10, " ms")
	Tab:AddSection("Lock")
	toggle("Body Lock", "CharacterLock")
	slider("Lock Range", "LockRange", 6, 30, 1, " st")
	Tab:AddKeybind({ Name = "Toggle Key", Default = CFG.Keybind, Changed = function(k) CFG.Keybind = k end })

	bind(UIS.InputBegan, function(input, typing)
	    if not typing and CFG.Keybind ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.Keybind then
	        master.set(not armed)
	    end
	end)
	bind(LP.CharacterAdded, function()
	    busy, locking, holdUntil = false, false, 0
	    attacker = nil
	    env.XT_AB_ManualBlock = false
	end)

	Window:OnReset(function()
	    for key, c in pairs(controls) do
	        CFG[key] = defaults[key]
	        local value = defaults[key]
	        if type(value) == "number" then value = value * c[2] end
	        c[1].set(value)
	    end
	    master.set(true)
	end)

	local function cleanup()
	    armed = false
	    restoreRotate()
	    for _, c in ipairs(conns) do c:Disconnect() end
	    if env.XT_AB_Cleanup == cleanup then env.XT_AB_Cleanup = nil end
	end
	env.XT_AB_Cleanup = cleanup
	Window:OnDestroy(cleanup)

	return { Config = CFG, SetEnabled = function(v) master.set(v) end, Stop = cleanup }
end

function Library:AddSideDash(Window, Tab, opts)
	assert(Window and Tab, "AddSideDash(Window, Tab): Window/Tab is missing")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local LP = Players.LocalPlayer
	local CFG = { Enabled = false, Range = 22, Gap = 4, Duration = 0.28, Cooldown = 1,
		HitAtEnd = true, FollowCamera = true }
	for k, v in pairs(opts or {}) do CFG[k] = v end
	local SIDE = { ["10480796021"] = 1, ["10480793962"] = -1 }
	local active, animConn, last, alive = nil, nil, 0, true

	local function body(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then return root, hum end
	end
	local function down(hum)
		local s = hum:GetState()
		return s == Enum.HumanoidStateType.Ragdoll or s == Enum.HumanoidStateType.Physics
	end
	local function yaw(v) return math.atan2(v.X, v.Z) end

	local function findTarget(root)
		local look = workspace.CurrentCamera.CFrame.LookVector
		local live = workspace:FindFirstChild("Live")
		local list = live and live:GetChildren() or {}
		if not live then
			for _, p in ipairs(Players:GetPlayers()) do list[#list + 1] = p.Character end
		end
		local best, bestScore = nil, math.huge
		for _, model in ipairs(list) do
			local part = model ~= LP.Character and body(model)
			if part then
				local d = part.Position - root.Position
				local dist = d.Magnitude
				if dist > 0.5 and dist <= CFG.Range then
					local off = math.acos(math.clamp(look:Dot(d.Unit), -1, 1))
					local score = off * 10 + dist * 0.4
					if off < 1.9 and score < bestScore then best, bestScore = part, score end
				end
			end
		end
		return best
	end

	local function click(char)
		local remote = char:FindFirstChild("Communicate")
		if not remote then return end
		remote:FireServer({ Goal = "LeftClick", Mobile = true })
		task.delay(0.05, function()
			remote:FireServer({ Goal = "LeftClickRelease", Mobile = true })
		end)
	end

	local function stop(arrived)
		local a = active
		if not a then return end
		active, Library.Gliding = nil, false
		RunService:UnbindFromRenderStep("XT_SideDash")
		if a.hum.Parent then a.hum.AutoRotate = a.autoRotate end
		if arrived and CFG.HitAtEnd then click(a.char) end
	end

	local function step(dt)
		local a = active
		if not a then return end
		local root, target = a.root, a.target
		if not (root.Parent and target.Parent) or a.hum.Health <= 0 or down(a.hum) then return stop(false) end
		a.t = math.min(a.t + dt / math.max(CFG.Duration, 0.05), 1)
		local e = 1 - (1 - a.t) ^ 3
		local center = target.Position
		local angle = a.angle + a.sweep * e
		local radius = a.radius + (CFG.Gap - a.radius) * e
		local pos = Vector3.new(center.X + math.sin(angle) * radius,
			a.y + (center.Y - a.y) * e, center.Z + math.cos(angle) * radius)

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { a.char, target.Parent, workspace:FindFirstChild("Live") }
		local hit = workspace:Raycast(root.Position, pos - root.Position, params)
		if hit and hit.Instance.CanCollide then return stop(false) end

		root.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
		root.AssemblyLinearVelocity = Vector3.zero

		local cam = workspace.CurrentCamera
		local flat = (center - pos) * Vector3.new(1, 0, 1)
		if CFG.FollowCamera and flat.Magnitude > 0.5 and cam.CameraType ~= Enum.CameraType.Scriptable then
			local focus = cam.Focus.Position
			local dist = (cam.CFrame.Position - focus).Magnitude
			local want = (flat.Unit - Vector3.new(0, 0.3, 0)).Unit
			local rot = cam.CFrame.Rotation:Lerp(CFrame.lookAt(Vector3.zero, want), 0.3)
			cam.CFrame = CFrame.new(focus - rot.LookVector * dist) * rot
		end
		if a.t >= 1 then stop(true) end
	end

	local function start(dir)
		if not CFG.Enabled or active or os.clock() - last < CFG.Cooldown then return end
		local char = LP.Character
		local root, hum = body(char)
		if not root or down(hum) then return end
		local target = findTarget(root)
		if not target then return end
		local offset = root.Position - target.Position
		local angle = yaw(offset)
		local sweep = dir * math.pi / 2
		last = os.clock()
		active = { char = char, root = root, hum = hum, target = target, t = 0, angle = angle, sweep = sweep,
			radius = Vector3.new(offset.X, 0, offset.Z).Magnitude, y = root.Position.Y,
			autoRotate = hum.AutoRotate }
		hum.AutoRotate = false
		Library.Gliding = true
		RunService:BindToRenderStep("XT_SideDash", Enum.RenderPriority.Last.Value, step)
	end

	local function hook(char)
		local hum = char:WaitForChild("Humanoid", 10)
		local animator = hum and hum:WaitForChild("Animator", 10)
		if not (alive and animator) then return end
		if animConn then animConn:Disconnect() end
		animConn = animator.AnimationPlayed:Connect(function(track)
			local id = track.Animation and track.Animation.AnimationId:match("%d+")
			if id and SIDE[id] then start(SIDE[id]) end
		end)
	end
	if LP.Character then task.spawn(hook, LP.Character) end
	local charConn = LP.CharacterAdded:Connect(function(char)
		stop(false)
		hook(char)
	end)

	local defaults, controls = {}, {}
	for k, v in pairs(CFG) do defaults[k] = v end
	local function toggle(label, key)
		controls[key] = { Tab:AddToggle(label, CFG[key], function(v)
			CFG[key] = v
			if key == "Enabled" and not v then stop(false) end
		end), 1 }
	end
	local function slider(label, key, min, max, step_, suffix, scale)
		scale = scale or 1
		controls[key] = { Tab:AddSlider(label, min, max, step_, CFG[key] * scale, suffix, function(v)
			CFG[key] = v / scale
		end), scale }
	end
	Tab:AddSection("Side Dash")
	toggle("Side Dash", "Enabled")
	toggle("Hit on Arrival", "HitAtEnd")
	toggle("Follow Camera", "FollowCamera")
	slider("Target Search Range", "Range", 8, 40, 1, " st")
	slider("Side Distance", "Gap", 2, 8, 1, " st")
	slider("Glide Duration", "Duration", 150, 600, 10, " ms", 1000)
	slider("Cooldown", "Cooldown", 0, 3000, 100, " ms", 1000)

	Window:OnReset(function()
		for key, c in pairs(controls) do
			CFG[key] = defaults[key]
			local v = defaults[key]
			if type(v) == "number" then v = v * c[2] end
			c[1].set(v)
		end
		stop(false)
	end)
	local function cleanup()
		alive = false
		stop(false)
		if animConn then animConn:Disconnect() end
		charConn:Disconnect()
	end
	Window:OnDestroy(cleanup)
	return { Config = CFG, Stop = cleanup }
end

function Library:AddDashTech(Window, Tab, opts)
	assert(Window and Tab, "AddDashTech(Window, Tab): Window/Tab is missing")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Stats = game:GetService("Stats")
	local LP = Players.LocalPlayer
	local CFG = { Jump = true, RotateCam = false, FollowPath = false,
		L1First = 90, L1Spin = 270, L1Time = 0.3, L1LookUp = false, HitDelay = 0.38,
		FirstAngle = 0, SecondAngle = 0, SecondDelay = 0, SecondDuration = 0,
		ThirdAngle = 0, ThirdDelay = 0, ThirdDuration = 0,
		LockOn = false, LockAfterThird = true, LockDelay = 0,
		LoopJump = true, LoopRotateCam = true, LoopAngle = 1, LoopDelay = 0.04, LoopPrecision = 0.25 }
	for k, v in pairs(opts or {}) do CFG[k] = v end
	local UPPERCUT = { ["10503381238"] = true, ["13379003796"] = true }
	local busy, alive, animConn, camOn = false, true, nil, false

	local function body(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then return root, hum end
	end
	local function ping()
		local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		return ok and v / 1000 or 0.05
	end
	local function closest(root)
		local live = workspace:FindFirstChild("Live")
		local list = live and live:GetChildren() or {}
		if not live then
			for _, p in ipairs(Players:GetPlayers()) do list[#list + 1] = p.Character end
		end
		local best, dist = nil, 16
		for _, model in ipairs(list) do
			local part = model ~= LP.Character and body(model)
			if part and (part.Position - root.Position).Magnitude <= dist then
				best, dist = model, (part.Position - root.Position).Magnitude
			end
		end
		return best
	end
	local function yawOf(v) return math.atan2(-v.X, -v.Z) end
	local function face(root, yaw)
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
		if not camOn then return end
		local cam = workspace.CurrentCamera
		local focus = cam.Focus.Position
		local dist = (cam.CFrame.Position - focus).Magnitude
		local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.asin(cam.CFrame.LookVector.Y), 0, 0)
		cam.CFrame = CFrame.new(focus - rot.LookVector * dist) * rot
	end
	local function flick(root, degrees, duration)
		local from, start = yawOf(root.CFrame.LookVector), os.clock()
		while alive and root.Parent do
			local t = duration > 0 and math.min((os.clock() - start) / duration, 1) or 1
			face(root, from + math.rad(degrees) * t * t * (3 - 2 * t))
			if t >= 1 then break end
			RunService.RenderStepped:Wait()
		end
	end
	local function lockOn(root, hum, target)
		task.wait(CFG.LockDelay)
		local stopAt = os.clock() + 0.4
		while alive and os.clock() < stopAt and hum.Health > 0 and root.Parent do
			local part = body(target)
			if not part then break end
			face(root, yawOf(part.Position - root.Position))
			RunService.Heartbeat:Wait()
		end
	end

	local function landed(char, root, target)
		local tRoot, tHum = body(target)
		if not tRoot then return false end
		local health, height, lastHit = tHum.Health, tRoot.Position.Y, char:GetAttribute("LastM1Hitted")
		local name = target.Name:lower()
		local dummy = not Players:GetPlayerFromCharacter(target) or name:find("dummy") or name:find("npc")
		task.wait(math.max(0.05, CFG.HitDelay - ping()))
		local stopAt = os.clock() + 0.22
		while os.clock() < stopAt and tRoot.Parent and root.Parent and tHum.Health > 0 do
			if not dummy and (target:GetAttribute("Blocking") == true or target:FindFirstChild("Blocking")) then return false end
			local dist = (root.Position - tRoot.Position).Magnitude
			if tHum.Health < health or tRoot.AssemblyLinearVelocity.Y > 6 or tRoot.Position.Y > height + 0.6
				or target:FindFirstChild("Ragdoll") or target:FindFirstChild("BeingLaunched")
				or char:GetAttribute("LastM1Hitted") ~= lastHit or (dummy and dist <= 12) then
				return dist <= 15
			end
			RunService.Heartbeat:Wait()
		end
		return dummy and tRoot.Parent ~= nil and (root.Position - tRoot.Position).Magnitude <= 13
	end

	local function perform(char, root, hum, target)
		if CFG.Jump then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, 50, v.Z)
		end
		Library.Gliding = true
		hum.AutoRotate = false
		flick(root, CFG.FirstAngle, 0)
		local remote = char:FindFirstChild("Communicate")
		if remote then
			remote:FireServer({ Dash = Enum.KeyCode.W, Key = Enum.KeyCode.Q, Goal = "KeyPress" })
		end
		task.wait(ping() + 0.05 + CFG.SecondDelay)
		flick(root, CFG.SecondAngle, CFG.SecondDuration)
		if CFG.LockOn and not CFG.LockAfterThird then
			lockOn(root, hum, target)
		else
			task.wait(CFG.ThirdDelay)
			flick(root, CFG.ThirdAngle, CFG.ThirdDuration)
			if CFG.LockOn then lockOn(root, hum, target) end
		end
	end

	local function dashing(hum)
		for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
			if t.Animation and t.Animation.AnimationId:find("10479335397") then return true end
		end
		return false
	end

	local function performLoop(char, root, hum, target)
		camOn = CFG.LoopRotateCam
		if CFG.LoopJump then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, 50, v.Z)
		end
		Library.Gliding = true
		hum.AutoRotate = false
		flick(root, CFG.LoopAngle, 0)
		local remote = char:FindFirstChild("Communicate")
		if remote then
			remote:FireServer({ Dash = Enum.KeyCode.W, Key = Enum.KeyCode.Q, Goal = "KeyPress" })
		end
		task.wait(ping() + 0.05 + CFG.LoopDelay)
		local stopAt = os.clock() + 0.4
		while alive and os.clock() < stopAt and hum.Health > 0 and root.Parent do
			local part = body(target)
			if not part or target:FindFirstChild("BeingLaunched") or not target:FindFirstChild("Ragdoll")
				or not dashing(hum) then break end
			local now = yawOf(root.CFrame.LookVector)
			local diff = (yawOf(part.Position - root.Position) - now + math.pi) % (math.pi * 2) - math.pi
			face(root, now + diff * CFG.LoopPrecision)
			RunService.Heartbeat:Wait()
		end
	end

	-- Loop Dash (versi pertama): dash, flick 90, putar 270, lalu tempel musuh
	local function performLoop1(char, root, hum, target)
		camOn = false
		Library.Gliding = true
		hum.AutoRotate = false
		local remote = char:FindFirstChild("Communicate")
		if remote then
			remote:FireServer({ Dash = Enum.KeyCode.W, Key = Enum.KeyCode.Q, Goal = "KeyPress" })
		end
		task.wait(ping() + 0.05)
		flick(root, CFG.L1First, 0)
		flick(root, CFG.L1Spin, CFG.L1Time)
		local frozen
		local stopAt = os.clock() + 0.4
		while alive and os.clock() < stopAt and hum.Health > 0 and root.Parent do
			local part = body(target)
			if not part or target:FindFirstChild("BeingLaunched") or not target:FindFirstChild("Ragdoll")
				or not dashing(hum) then break end
			local d = part.Position - root.Position
			if frozen or (Vector3.new(d.X, 0, d.Z).Magnitude <= 0.2 and root.Position.Y < part.Position.Y) then
				frozen = frozen or (CFG.L1LookUp
					and CFrame.lookAt(root.Position, root.Position + Vector3.new(1.5, 1.5, 0)) or root.CFrame)
				char:PivotTo(frozen)
			else
				face(root, yawOf(d))
			end
			RunService.Heartbeat:Wait()
		end
	end

	Library.LoopDashOn = function() return alive and (CFG.Mode == "Loop1" or CFG.Mode == "Loop2") end

	local function onUppercut()
		if busy or not CFG.Mode then return end
		local char = LP.Character
		local root, hum = body(char)
		local target = root and closest(root)
		if not target then return end
		busy = true
		local handed = false -- true kalau gerak dash diambil Draw Path
		local ok, err = pcall(function()
			if not (landed(char, root, target) and alive and hum.Health > 0) then return end
			local mode = CFG.Mode
			if not mode then return end
			if mode ~= "Custom" and CFG.FollowPath and Library.DrawPathActive and Library.PathDash then
				handed = Library.PathDash(target, mode == "Loop1" and "loop1" or "loop2") == true
				if handed then return end
			end
			if Library.OnTech then
				Library.OnTech(mode == "Loop1" and "loop1" or mode == "Loop2" and "loop2" or "custom", target)
			end
			if mode == "Loop1" then
				performLoop1(char, root, hum, target)
			elseif mode == "Loop2" then
				performLoop(char, root, hum, target)
			else
				camOn = CFG.RotateCam
				perform(char, root, hum, target)
			end
		end)
		if not ok then warn("[DashTech] " .. tostring(err)) end
		if not handed then
			if hum.Parent then hum.AutoRotate = true end
			Library.Gliding = false
		end
		busy = false
	end

	local function hook(char)
		local hum = char:WaitForChild("Humanoid", 10)
		local animator = hum and hum:WaitForChild("Animator", 10)
		if not (alive and animator) then return end
		if animConn then animConn:Disconnect() end
		animConn = animator.AnimationPlayed:Connect(function(track)
			local id = track.Animation and track.Animation.AnimationId:match("%d+")
			if id and UPPERCUT[id] then task.spawn(onUppercut) end
		end)
	end
	if LP.Character then task.spawn(hook, LP.Character) end
	local charConn = LP.CharacterAdded:Connect(hook)

	local defaults, controls = {}, {}
	for k, v in pairs(CFG) do defaults[k] = v end
	local function toggle(label, key)
		controls[key] = { Tab:AddToggle(label, CFG[key], function(v) CFG[key] = v end), 1 }
	end
	local function slider(label, key, min, max, step, suffix, scale)
		scale = scale or 1
		controls[key] = { Tab:AddSlider(label, min, max, step, CFG[key] * scale, suffix, function(v)
			CFG[key] = v / scale
		end), scale }
	end

	local groups = {}
	groups.uppercut = capture(Tab, function()
		Tab:AddSection("Uppercut")
		slider("Delay After Uppercut", "HitDelay", 100, 700, 10, " ms", 1000)
	end)
	groups.loop1 = capture(Tab, function()
		Tab:AddSection("Loop Dash")
		slider("First Flick", "L1First", -360, 360, 5, " deg")
		slider("Spin Angle", "L1Spin", -360, 360, 5, " deg")
		slider("Spin Time", "L1Time", 100, 600, 10, " ms", 1000)
		toggle("Look Up", "L1LookUp")
	end)
	groups.loop2 = capture(Tab, function()
		Tab:AddSection("Loop Dash v2")
		toggle("Jump", "LoopJump")
		toggle("Rotate Camera", "LoopRotateCam")
		slider("Flick 1 Angle", "LoopAngle", -360, 360, 1, " deg")
		slider("Flick 2 Delay", "LoopDelay", 0, 500, 10, " ms", 1000)
		slider("Precision", "LoopPrecision", 0, 100, 1, "%", 100)
	end)
	groups.custom = capture(Tab, function()
		Tab:AddSection("Custom Dash v2")
		toggle("Jump", "Jump")
		toggle("Rotate Camera", "RotateCam")
		slider("Flick 1 Angle", "FirstAngle", -360, 360, 5, " deg")
		slider("Flick 2 Delay", "SecondDelay", 0, 500, 10, " ms", 1000)
		slider("Flick 2 Angle", "SecondAngle", -360, 360, 5, " deg")
		slider("Flick 2 Duration", "SecondDuration", 0, 500, 10, " ms", 1000)
		slider("Flick 3 Delay", "ThirdDelay", 0, 500, 10, " ms", 1000)
		slider("Flick 3 Angle", "ThirdAngle", -360, 360, 5, " deg")
		slider("Flick 3 Duration", "ThirdDuration", 0, 500, 10, " ms", 1000)
		toggle("Lock On", "LockOn")
		toggle("Lock After Flick 3 (off = Flick 2)", "LockAfterThird")
		slider("Lock Delay", "LockDelay", 0, 500, 10, " ms", 1000)
	end)

	Window:OnReset(function()
		for key, c in pairs(controls) do
			CFG[key] = defaults[key]
			local v = defaults[key]
			if type(v) == "number" then v = v * c[2] end
			c[1].set(v)
		end
	end)
	local function cleanup()
		alive, CFG.Mode = false, nil
		if animConn then animConn:Disconnect() end
		charConn:Disconnect()
	end
	Window:OnDestroy(cleanup)

	local MODES = { loop1 = "Loop1", loop2 = "Loop2", custom = "Custom" }
	return { Config = CFG, Groups = groups, Stop = cleanup,
		SetMode = function(id) CFG.Mode = MODES[id] end }
end

function Library:AddDrawPath(Window, Tab, opts)
	assert(Window and Tab, "AddDrawPath(Window, Tab): Window/Tab is missing")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")
	local HttpService = game:GetService("HttpService")
	local LocalPlayer = Players.LocalPlayer
	local StepSignal = RunService.Heartbeat
	pcall(function() StepSignal = RunService.PreSimulation or StepSignal end)
	local Theme = {
		Ink = Color3.fromRGB(6, 6, 6), Steel = Color3.fromRGB(44, 44, 44),
		Silver = Color3.fromRGB(245, 245, 245), Mist = Color3.fromRGB(150, 150, 150),
		Aura = Color3.fromRGB(255, 255, 255),
	}
	local Runtime = {cooldown = false, dashing = false}

	local env = (getgenv and getgenv()) or _G
	if env.drawPathCore and env.drawPathCore.destroyGui then pcall(env.drawPathCore.destroyGui) end
	if env.XT_DP_Cleanup then pcall(env.XT_DP_Cleanup) end

	local cfg = {
		LethalDelay = 0.285, LethalJump = 55, DrawLine = {}, DrawRadius = 12,
		MaxSpeed = 95, DashRange = 8, LethalCancelDelay = 0.4, LockTime = 0.1, PredictTime = 0.05,
		AimVertical = true, AimOffset = 1, PathSmooth = 0, PathDelay = 0.1, ArmSmooth = 10,
		CamSmoothDelay = 0, CamDuration = 1.5, CamSmooth = false, CooldownActive = true,
	}
	local defaults = {}
	for k, v in pairs(cfg) do defaults[k] = v end
	cfg.LethalAnim, cfg.NoClipRadius, cfg.CooldownTime, cfg.HitDistance = "rbxassetid://10503381238", 20, 5, 0.1
	cfg.CancelEnabled, cfg.NoClipEnabled = true, true
	cfg.CooldownAnims = {["10491993682"] = true, ["10479335397"] = true, ["13380255751"] = true}

	local FILE = "DrawPath_config.json"
	local store, saveId = {}, 0
	pcall(function()
		if isfile and readfile and isfile(FILE) then
			local data = HttpService:JSONDecode(readfile(FILE))
			if type(data) == "table" then store = data end
		end
	end)
	for key, default in pairs(defaults) do
		if type(store[key]) == type(default) then cfg[key] = store[key] end
	end
	for k, v in pairs(opts or {}) do cfg[k] = v end
	local freeLine = {}
	for _, p in ipairs(cfg.DrawLine) do
		if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" and #freeLine < 300 then
			freeLine[#freeLine + 1] = {math.clamp(p[1], -200, 200), math.clamp(p[2], -200, 200)}
		end
	end
	cfg.DrawLine = freeLine

	local function save()
		saveId = saveId + 1
		local token = saveId
		task.delay(0.4, function()
			if token ~= saveId or not writefile then return end
			for key in pairs(defaults) do store[key] = cfg[key] end
			pcall(function() writefile(FILE, HttpService:JSONEncode(store)) end)
		end)
	end
	local function persist(key, value)
		cfg[key] = value
		save()
	end

	local function randomName()
		local chars = {}
		for i = 1, 12 do chars[i] = string.char(math.random(97, 122)) end
		return table.concat(chars)
	end
	local function new(class, props, parent)
		local inst = Instance.new(class)
		for key, value in pairs(props) do inst[key] = value end
		if parent then inst.Parent = parent end
		return inst
	end

	local function round(parent, radius)
		return new("UICorner", {CornerRadius = radius}, parent)
	end

	local function outline(parent, color, thickness, transparency)
		return new("UIStroke", {
			Color = color,
			Thickness = thickness or 1,
			Transparency = transparency or 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, parent)
	end
	local function isPress(input)
		local t = input.UserInputType
		return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
	end

	local function isSamePointer(input, active)
		return input == active
			or (active.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1)
	end
	local function mountGui(gui)
		local ok = pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end)
		if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
	end

	local AIM = {
		LockMargin = 1,
		FacingMin = 0.75,
		LockGain = 60,
		VerticalGain = 30,
		MaxVerticalSpeed = 120,
		MaxTargetSpeed = 200,
		MaxPredictShift = 30,
		MaxPing = 0.4,
		VelocitySmoothing = 30,
	}

	local Pth = {}
	do
		local spacing = 0.25

		function Pth.flat(v)
			return Vector3.new(v.X, 0, v.Z)
		end

		function Pth.flatDist(a, b)
			local dx, dz = a.X - b.X, a.Z - b.Z
			return math.sqrt(dx * dx + dz * dz)
		end

		local function knot(t, a, b)
			return t + math.max((b - a).Magnitude, 1e-3) ^ 0.5
		end

		local function centripetal(p0, p1, p2, p3, u)
			local t0 = 0
			local t1 = knot(t0, p0, p1)
			local t2 = knot(t1, p1, p2)
			local t3 = knot(t2, p2, p3)
			local t = t1 + (t2 - t1) * u
			local a1 = p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
			local a2 = p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
			local a3 = p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
			local b1 = a1 * ((t2 - t) / (t2 - t0)) + a2 * ((t - t0) / (t2 - t0))
			local b2 = a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
			return b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1))
		end

		function Pth.spline(points, perSegment)
			local count = #points
			if count < 3 then
				local copy = {}
				for i, p in ipairs(points) do
					copy[i] = p
				end
				return copy
			end
			local out = {points[1]}
			for i = 1, count - 1 do
				local p0 = points[math.max(i - 1, 1)]
				local p1, p2 = points[i], points[i + 1]
				local p3 = points[math.min(i + 2, count)]
				for s = 1, perSegment do
					out[#out + 1] = centripetal(p0, p1, p2, p3, s / perSegment)
				end
			end
			return out
		end

		local function resample(path)
			local cum = {0}
			for i = 2, #path do
				cum[i] = cum[i - 1] + (path[i] - path[i - 1]).Magnitude
			end
			local length = cum[#path]
			local count = math.max(math.ceil(length / spacing), 2)
			local even, j = {}, 1
			for k = 0, count do
				local s = length * k / count
				while j < #path - 1 and cum[j + 1] < s do
					j = j + 1
				end
				local seg = cum[j + 1] - cum[j]
				even[k + 1] = path[j]:Lerp(path[j + 1], seg > 0 and math.clamp((s - cum[j]) / seg, 0, 1) or 0)
			end

			local radius = math.clamp(tonumber(cfg.PathSmooth) or 0, 0, 500)
			local whole = math.floor(radius)
			local frac = radius - whole
			local function average(i, r)
				r = math.min(r, i - 1, #even - i)
				local sum = Vector3.zero
				for o = -r, r do
					sum = sum + even[i + o]
				end
				return sum / (2 * r + 1)
			end
			local out = {}
			for i = 1, #even do
				local base = average(i, whole)
				out[i] = frac > 0 and base:Lerp(average(i, whole + 1), frac) or base
			end
			return out, length
		end

		Pth.resample = resample

		function Pth.build(root, target)
			local flat = Pth.flat
			local toTarget = flat(target.Position - root.Position)
			if toTarget.Magnitude < 0.05 then
				toTarget = flat(root.CFrame.LookVector)
				if toTarget.Magnitude < 0.05 then
					toTarget = Vector3.new(0, 0, -1)
				end
			end
			local forward = toTarget.Unit
			local right = forward:Cross(Vector3.yAxis)

			local control = {flat(root.Position - target.Position)}
			for _, p in ipairs(cfg.DrawLine) do
				control[#control + 1] = right * p[1] + forward * p[2]
			end
			control[#control + 1] = Vector3.zero

			-- jalur = goresanmu apa adanya
			local offsets, total = resample(control)
			total = math.max(total, 0.01)
			local speed = tonumber(cfg.MaxSpeed) or 95
			if speed <= 0 then
				speed = 1000
			end
			return forward, offsets, math.min(speed, 1000), total
		end
	end

	local function makeBar(session)
		local screenGui = new("ScreenGui", {
			Name = randomName(),
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 997,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		})
		mountGui(screenGui)
		session:onClose(function()
			screenGui:Destroy()
		end)

		local bar = new("Frame", {
			Name = "CooldownBar",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 56),
			Size = UDim2.fromOffset(150, 6),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Visible = false,
		}, screenGui)
		round(bar, UDim.new(1, 0))
		outline(bar, Theme.Steel, 1, 0.2)
		local fill = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Aura,
			BorderSizePixel = 0,
		}, bar)
		round(fill, UDim.new(1, 0))

		local overlay = {}
		function overlay.ShowCooldown(duration)
			bar.Visible = true
			fill.Size = UDim2.fromScale(1, 1)
			TweenService:Create(fill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(0, 1)}):Play()
		end
		function overlay.HideCooldown()
			bar.Visible = false
		end
		return overlay
	end

	local function startDash(session)
		local Config = cfg
		local flat, flatDist = Pth.flat, Pth.flatDist

		local noclipOn = false
		local onCd = false
		local inDash = false
		local noclipChanged = {}
		local curFinish = nil
		local overlay = nil

		local camConn = nil
		local camOn = false
		local prevCamSubject = nil
		local prevCamType = nil
		local dashT0 = nil
		local pdir = nil

		local function getId(value)
			return string.match(tostring(value), "%d+")
		end

		local function fireDash()
			local char = LocalPlayer.Character
			local communicate = char and char:FindFirstChild("Communicate")
			if communicate then
				pcall(function()
					communicate:FireServer({
						Dash = Enum.KeyCode.W,
						Key = Enum.KeyCode.Q,
						Goal = "KeyPress",
					})
				end)
			end
		end

		local function fixCollide()
			for part in pairs(noclipChanged) do
				if part and part.Parent then
					part.CanCollide = true
				end
				noclipChanged[part] = nil
			end
		end

		local function clip()
			noclipOn = false
			fixCollide()
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChild("Humanoid")
			if hum then
				hum.AutoRotate = true
			end
		end

		local function cancelMove()
			clip()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				for _, obj in pairs(hrp:GetChildren()) do
					if obj:IsA("BodyVelocity") or obj:IsA("LinearVelocity") or obj:IsA("BodyAngularVelocity") then
						obj:Destroy()
					end
				end
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end

		local cdTok = 0

		local function startCd(duration)
			if not session.active then
				return
			end
			cdTok = cdTok + 1
			local token = cdTok
			onCd = true
			Runtime.cooldown = true
			if overlay then
				overlay.ShowCooldown(duration)
			end
			task.delay(duration, function()
				if token ~= cdTok then
					return
				end
				onCd = false
				if session.active then
					Runtime.cooldown = false
				end
				if overlay then
					overlay.HideCooldown()
				end
			end)
		end

		local function getArmPart(model)
			return model:FindFirstChild("Right Arm")
				or model:FindFirstChild("RightUpperArm")
				or model:FindFirstChild("Torso")
				or model:FindFirstChild("UpperTorso")
				or model:FindFirstChild("HumanoidRootPart")
		end

		local function getBodyPart(model)
			return model:FindFirstChild("HumanoidRootPart")
				or model:FindFirstChild("Torso")
				or model:FindFirstChild("UpperTorso")
		end

		local function findTarget()
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then
				return nil
			end

			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {char}

			local parts = workspace:GetPartBoundsInRadius(root.Position, Config.DashRange, params)
			local target, body = nil, nil
			local dist = Config.DashRange

			for _, part in pairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				local targetHum = model and model:FindFirstChildOfClass("Humanoid")
				if targetHum and targetHum.Health > 0 and model ~= char then
					local arm = getArmPart(model)
					if arm then
						local d = (root.Position - arm.Position).Magnitude
						if d < dist then
							dist = d
							target = arm
							body = getBodyPart(model) or arm
						end
					end
				end
			end
			return target, body
		end

		local function resetCam()
			if not camOn then
				return
			end
			camOn = false
			pcall(function()
				local cam = workspace.CurrentCamera
				local char = LocalPlayer.Character
				local subject = prevCamSubject
				if not subject or not subject.Parent then
					subject = char and char:FindFirstChildOfClass("Humanoid")
				end
				cam.CameraType = prevCamType or Enum.CameraType.Custom
				cam.CameraSubject = subject
			end)
			prevCamSubject = nil
			prevCamType = nil
		end

		local function stopCam()
			if camConn then
				camConn:Disconnect()
				camConn = nil
			end
			resetCam()
		end

		local function startCam()
			stopCam()
			if not Config.CamSmooth then
				return
			end
			camConn = RunService.RenderStepped:Connect(function()
				if not session.active then
					stopCam()
					return
				end
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local cam = workspace.CurrentCamera
				if not root or not cam or not dashT0 then
					return
				end
				if not Config.CamSmooth then
					resetCam()
					return
				end

				local delay = tonumber(Config.CamSmoothDelay) or 0
				local duration = tonumber(Config.CamDuration) or 0
				local elapsed = os.clock() - dashT0
				local inWindow = inDash and elapsed >= delay and elapsed <= delay + duration

				if not inWindow then
					resetCam()
					return
				end

				if not camOn then
					prevCamSubject = cam.CameraSubject
					prevCamType = cam.CameraType
					camOn = true
				end
				pcall(function()
					cam.CameraType = Enum.CameraType.Attach
					cam.CameraSubject = root
				end)
			end)
		end

		local function onDashStart()
			dashT0 = os.clock()
			startCam()
		end

		local function onDashEnd()
			dashT0 = nil
			pdir = nil
			stopCam()
		end

		local function stripMovers(root, keepA, keepB)
			for _, obj in ipairs(root:GetChildren()) do
				if obj ~= keepA and obj ~= keepB then
					if obj:IsA("BodyVelocity") or obj:IsA("LinearVelocity") or obj:IsA("BodyAngularVelocity") then
						obj:Destroy()
					end
				end
			end
		end

		local function runDash(model, owner)
			if not session.active or inDash or onCd or Library.Gliding then
				return
			end

			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum or hum.Health <= 0 then
				return
			end

			local target, body
			if model then
				target = getArmPart(model)
				body = getBodyPart(model) or target
			else
				target, body = findTarget()
			end
			if not target then
				clip()
				return
			end

			inDash = true
			Runtime.dashing = true
			Library.Gliding = true

			local bv, bav, conn
			local started = false
			local finished = false
			local yOn = false

			local function finish(forced)
				if finished then
					return
				end
				finished = true
				curFinish = nil
				if conn then
					conn:Disconnect()
					conn = nil
				end
				if bv then
					bv:Destroy()
					bv = nil
				end
				if bav then
					bav:Destroy()
					bav = nil
				end
				if started and root and root.Parent then
					local v = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(0, yOn and math.min(v.Y, 0) or v.Y, 0)
				end
				if forced then
					cancelMove()
				else
					clip()
				end
				inDash = false
				Runtime.dashing = false
				Library.Gliding = false
				onDashEnd()
				if started and session.active and Library.OnTech then Library.OnTech(owner or "draw", target.Parent) end
			end
			curFinish = finish

			task.wait(model and 0 or math.max(tonumber(Config.LethalDelay) or 0, 0))

			if not session.active or not root.Parent or hum.Health <= 0 then
				finish(false)
				return
			end

			local nearest, nearestBody
			if not model then nearest, nearestBody = findTarget() end
			if nearest then
				target, body = nearest, nearestBody
			else
				local targetHum = target.Parent and target.Parent:FindFirstChildOfClass("Humanoid")
				if not target.Parent or not targetHum or targetHum.Health <= 0 then
					finish(false)
					return
				end
			end

			pcall(function()
				local toward = flat(target.Position - root.Position)
				if toward.Magnitude > 0.05 then
					hum.AutoRotate = false
					root.CFrame = CFrame.lookAt(root.Position, root.Position + toward.Unit)
				end
			end)

			local forward, offsets, speed, total
			local okSetup = pcall(function()
				if Config.AimVertical ~= true then
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, tonumber(Config.LethalJump) or 55, root.AssemblyLinearVelocity.Z)
				end
				started = true
				noclipOn = true

				forward, offsets, speed, total = Pth.build(root, target)
				hum.AutoRotate = false
				root.CFrame = CFrame.lookAt(root.Position, root.Position + forward)

				bv = Instance.new("BodyVelocity")
				bv.MaxForce = Vector3.new(1e9, 0, 1e9)
				bv.P = 1e5
				bv.Velocity = Vector3.zero
				bv.Parent = root

				bav = Instance.new("BodyAngularVelocity")
				bav.MaxTorque = Vector3.new(0, 1000000, 0)
				bav.P = 15000
				bav.Parent = root

			end)
			if not okSetup then
				finish(true)
				return
			end
			local okDash = pcall(function()
				fireDash()
				onDashStart()
			end)
			if not okDash then
				finish(true)
				return
			end
			local pdelay = math.max(tonumber(Config.PathDelay) or 0, 0)

			local startT = os.clock() + pdelay
			local maxT = math.max(1.5, total / math.max(speed, 1) * 2)
			local trav = 0
			local locked = false
			local lockT0 = 0
			local hitDist = Config.HitDistance
			local cancelT = tonumber(Config.LethalCancelDelay) or 0.4
			local lockTime = math.max(tonumber(Config.LockTime) or 0, 0)
			local predT = math.max(tonumber(Config.PredictTime) or 0, 0)
			local aimY = Config.AimVertical == true
			local prevBody = (body or target).Position
			local armK = math.max(tonumber(Config.ArmSmooth) or 10, 0)
			local armLocal = (body or target).CFrame:PointToObjectSpace(target.Position)
			local tVel = Vector3.zero
			local lastRootPos, stall, cfMove = nil, 0, false

			local function faceDir(dir)
				local look = flat(root.CFrame.LookVector)
				if look.Magnitude > 0.01 then
					look = look.Unit
					bav.AngularVelocity = Vector3.new(0, math.atan2(look:Cross(dir).Y, look:Dot(dir)) * 30, 0)
				end
			end

			local function pathAt(s)
				local f = math.clamp(s / total, 0, 1) * (#offsets - 1)
				local i = math.floor(f)
				return offsets[i + 1]:Lerp(offsets[math.min(i + 2, #offsets)], f - i)
			end

			local function step(dt)
				if finished then
					return
				end
				if not session.active or not target.Parent or not root.Parent or hum.Health <= 0 then
					finish(false)
					return
				end
				local tHum = target.Parent:FindFirstChildOfClass("Humanoid")
				if tHum and tHum.Health <= 0 then
					finish(false)
					return
				end

				local elapsed = os.clock() - startT
				local rootPos = root.Position
				local targetPos, bodyPos
				if body and body.Parent then
					local bodyCF = body.CFrame
					bodyPos = bodyCF.Position
					local rawLocal = bodyCF:PointToObjectSpace(target.Position)
					armLocal = armLocal:Lerp(rawLocal, armK > 0 and (1 - math.exp(-armK * dt)) or 1)
					targetPos = bodyCF:PointToWorldSpace(armLocal)
				else
					targetPos = target.Position
					bodyPos = targetPos
				end
				hum.AutoRotate = false
				stripMovers(root, bv, bav)

				if dt > 0 then
					local measured = (bodyPos - prevBody) / dt
					if measured.Magnitude > AIM.MaxTargetSpeed then
						measured = measured.Unit * AIM.MaxTargetSpeed
					end
					tVel = tVel:Lerp(measured, 1 - math.exp(-AIM.VelocitySmoothing * dt))
				end
				prevBody = bodyPos
				if os.clock() < startT then
					bv.Velocity = Vector3.zero
					return
				end

				local lead = predT + math.clamp(LocalPlayer:GetNetworkPing(), 0, AIM.MaxPing)
				local shift = tVel * lead
				if shift.Magnitude > AIM.MaxPredictShift then
					shift = shift.Unit * AIM.MaxPredictShift
				end
				local aimPos = targetPos + shift

				local progress = math.clamp(trav / total, 0, 1)
				local anchor = targetPos + shift * (progress * progress)
				local toAim = flat(aimPos - rootPos)
				local aimDist = toAim.Magnitude
				local velocity = bv.Velocity

				if trav >= total - 0.3 then
					if not locked and aimDist <= hitDist + AIM.LockMargin then
						locked = true
						lockT0 = os.clock()
					end
					local drift = flat(tVel)
					local closing = Vector3.zero
					if aimDist > hitDist then
						closing = toAim.Unit * math.clamp((aimDist - hitDist) * math.min(AIM.LockGain, 0.9 / math.max(dt, 1 / 240)), 0, speed)
					end
					velocity = Vector3.new(drift.X + closing.X, 0, drift.Z + closing.Z)
					if aimDist > AIM.FacingMin then
						local facing = toAim.Unit
						pdir = facing
						bav.AngularVelocity = Vector3.zero
						root.CFrame = CFrame.lookAt(root.Position, root.Position + facing)
					else
						bav.AngularVelocity = Vector3.zero
					end
				else
					local d = math.clamp(dt, 1 / 240, 1 / 20)
					local here = pathAt(trav)
					local nextAt = math.min(trav + speed * d, total)
					local fix = flat(anchor + here - rootPos) * math.min(60, 0.9 / d)
					if fix.Magnitude > speed * 0.8 then
						fix = fix.Unit * speed * 0.8
					end
					local want = flat(pathAt(nextAt) - here) / d + fix
					trav = nextAt
					if want.Magnitude > speed * 2 then
						want = want.Unit * speed * 2
					end
					if want.Magnitude > 0.05 then
						pdir = want.Unit
						velocity = Vector3.new(want.X, 0, want.Z)
						faceDir(pdir)
					end
				end

				if aimY then
					if not yOn then
						yOn = true
						bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
					end
					local climb = math.clamp((aimPos.Y + (tonumber(Config.AimOffset) or 1) - rootPos.Y) * AIM.VerticalGain, -AIM.MaxVerticalSpeed, AIM.MaxVerticalSpeed)
					velocity = Vector3.new(velocity.X, climb, velocity.Z)
				end
				local hv = Vector3.new(velocity.X, 0, velocity.Z)
				if not cfMove and hv.Magnitude > 12 and lastRootPos then
					if flat(rootPos - lastRootPos).Magnitude < hv.Magnitude * dt * 0.25 then
						stall = stall + 1
						if stall >= 5 then
							cfMove = true
						end
					else
						stall = 0
					end
				end
				lastRootPos = rootPos
				if cfMove then
					root.CFrame = root.CFrame + hv * dt
					bv.Velocity = Vector3.new(0, velocity.Y, 0)
				else
					bv.Velocity = velocity
				end

				if locked and Config.CancelEnabled and elapsed > cancelT and os.clock() - lockT0 >= lockTime then
					finish(true)
					return
				end

				if elapsed > maxT then
					finish(false)
					return
				end
			end

			conn = StepSignal:Connect(function(dt)
				if not pcall(step, dt) then
					finish(true)
				end
			end)
			return true
		end
		Library.PathDash = runDash

		local function hookChar(char)
			local hum = char:WaitForChild("Humanoid", 10)
			if not hum or not session.active then
				return
			end
			session:connect(hum.AnimationPlayed, function(animTrack)
				local anim = animTrack.Animation
				if not anim then
					return
				end
				local animId = getId(anim.AnimationId)

				if Config.CooldownActive and animId and Config.CooldownAnims[animId] then
					startCd(tonumber(Config.CooldownTime) or 5)
				end

				if animId and animId == getId(Config.LethalAnim)
					and not (Library.LoopDashOn and Library.LoopDashOn()) then
					runDash()
				end
			end)
		end

		local noclipSkip = setmetatable({}, {__mode = "k"})
		local noclipParams = OverlapParams.new()
		noclipParams.FilterType = Enum.RaycastFilterType.Exclude

		session:connect(RunService.Stepped, function()
			if not Config.NoClipEnabled or not noclipOn then
				return
			end
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end

			noclipParams.FilterDescendantsInstances = {char}
			local radius = math.max(tonumber(Config.NoClipRadius) or 20, 5)
			for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, radius, noclipParams)) do
				if part.CanCollide and not noclipSkip[part] then
					local model = part:FindFirstAncestorOfClass("Model")
					if model and model:FindFirstChildOfClass("Humanoid") then
						part.CanCollide = false
						noclipChanged[part] = true
					else
						noclipSkip[part] = true
					end
				end
			end
		end)

		session:connect(LocalPlayer.CharacterAdded, function(character)
			task.spawn(hookChar, character)
		end)
		if LocalPlayer.Character then
			task.spawn(hookChar, LocalPlayer.Character)
		end

		overlay = makeBar(session)

		session:onClose(function()
			if curFinish then
				pcall(curFinish, true)
			else
				pcall(clip)
			end
			pcall(stopCam)
			pcall(fixCollide)
			inDash = false
			Library.PathDash = nil
		end)
	end

	local session = nil
	local function setEnabled(on)
		if on and not session then
			session = {active = true, connections = {}, closers = {}}
			function session:connect(signal, callback)
				table.insert(self.connections, signal:Connect(callback))
			end
			function session:onClose(callback)
				table.insert(self.closers, callback)
			end
			Library.DrawPathActive = true
			task.spawn(startDash, session)
		elseif not on and session then
			local old = session
			session = nil
			old.active = false
			Library.DrawPathActive = false
			for _, callback in ipairs(old.closers) do pcall(callback) end
			for _, c in ipairs(old.connections) do c:Disconnect() end
		end
	end

	local MAX_LINE = 300
	local line, history = {}, {}
	local drawInput, before, changed = nil, nil, false
	local lastX, lastY, strokeLen = 0, 0, 0
	local W, H = 360, 220
	local cx, cy, ppu, outerPx = W / 2, H / 2, 5, 60
	local reveal, revealStart, animT = 1, 0, 0
	local pathPx, pathCum = {}, {0}
	local editorOpen = false
	local conns = {}
	local function track(c) table.insert(conns, c) end

	local function tween(object, duration, goal, style)
		TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
	end
	local function box(parent, x, y, w, h, color)
		return new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = color, BorderSizePixel = 0}, parent)
	end
	local function iconImage(parent, name, size, color)
		local icons = Library.MaterialIcons or {}
		return new("ImageLabel", {BackgroundTransparency = 1, Image = icons[name] or "", ImageColor3 = color,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size), ZIndex = 8}, parent)
	end

	-- editor menyatu di halaman library: tombol Draw + satu kartu
	Tab:AddSection("Draw Path")
	local setEditorOpen
	local drawButton = Tab:AddButton("Draw", function() setEditorOpen(not editorOpen) end)
	drawButton.card.title.Position = UDim2.new(0, 40, 0, 0)
	iconImage(drawButton.card.frame, "brush", 18, Theme.Silver).Position = UDim2.new(0, 22, 0.5, 0)

	local note = Tab:AddNote("", H + 52)
	local slot, holder = note.slot, note.frame
	slot.Visible = false

	local function iconButton(index, name)
		local b = new("TextButton", {Text = "", AutoButtonColor = false,
			Position = UDim2.new((index - 1) / 3, 6, 0, 6), Size = UDim2.new(1 / 3, -12, 0, 30),
			BackgroundColor3 = Theme.Steel, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 7}, holder)
		round(b, UDim.new(0, 8))
		local image = iconImage(b, name, 18, Theme.Silver)
		local pop = new("UIScale", {Scale = 1}, image)
		b.Activated:Connect(function()
			pop.Scale = 0.55
			tween(pop, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
		end)
		return b
	end
	local undoButton = iconButton(1, "undo")
	local clearButton = iconButton(2, "delete")
	local doneButton = iconButton(3, "done")

	local canvas = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44),
		Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		ClipsDescendants = true, Active = true, ZIndex = 7}, holder)
	round(canvas, UDim.new(0, 10))
	outline(canvas, Theme.Steel, 1, 0.1)
	new("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(22, 22, 22), Color3.fromRGB(7, 7, 7))}, canvas)

	local function circle(size, color, z)
		local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z}, canvas)
		round(f, UDim.new(1, 0))
		return f
	end
	local function hollow(size, color, thick, transparency, z)
		local f = circle(size, Theme.Ink, z)
		f.BackgroundTransparency = 1
		return f, outline(f, color, thick, transparency)
	end

	local gridV, gridH, rings = {}, {}, {}
	for i = 1, 7 do
		gridV[i] = box(canvas, 0, 0, 1, H, Theme.Steel)
		gridV[i].BackgroundTransparency = i == 4 and 0.2 or 0.55
	end
	for i = 1, 5 do
		gridH[i] = box(canvas, 0, 0, W, 1, Theme.Steel)
		gridH[i].BackgroundTransparency = i == 3 and 0.2 or 0.55
	end
	for i = 1, 3 do rings[i] = hollow(10, Theme.Steel, 1, i == 3 and 0.1 or 0.45, 1) end

	local targetDot = circle(14, Theme.Aura, 4)
	local targetRing = hollow(26, Theme.Aura, 1, 0.65, 3)
	local startDot = circle(14, Theme.Ink, 4)
	outline(startDot, Theme.Aura, 2)
	local startCore = circle(4, Theme.Aura, 5)
	local startPulse, startPulseStroke = hollow(14, Theme.Aura, 1, 1, 3)
	local pulses, comet = {}, {}
	for i = 1, 2 do
		local f, s = hollow(10, Theme.Aura, 1, 1, 1)
		pulses[i] = {frame = f, stroke = s}
	end
	for i = 1, 4 do
		comet[i] = circle(({6, 5, 4, 3})[i], Theme.Aura, 6)
		comet[i].BackgroundTransparency = ({0, 0.45, 0.7, 0.85})[i]
		comet[i].Visible = false
	end
	local function tapRipple(x, y)
		local f, s = hollow(6, Theme.Aura, 1.5, 0.2, 6)
		f.Position = UDim2.fromOffset(x, y)
		tween(f, 0.45, {Size = UDim2.fromOffset(34, 34)})
		tween(s, 0.45, {Transparency = 1})
		task.delay(0.55, function() f:Destroy() end)
	end

	local segs = {}
	local function copyPoints(source)
		local out = {}
		for i, p in ipairs(source) do out[i] = {p[1], p[2]} end
		return out
	end
	local function radiusValue() return math.max(tonumber(cfg.DrawRadius) or 12, 0.5) end
	local function toPx(x, y) return cx + x * ppu, cy - y * ppu end
	local function localPos(position)
		local size = canvas.AbsoluteSize
		local k = size and size.X / W or 1 -- skala UI library
		if k <= 0 then k = 1 end
		return (position.X - canvas.AbsolutePosition.X) / k, (position.Y - canvas.AbsolutePosition.Y) / k
	end
	local function toStuds(lx, ly) -- gambar bebas di seluruh kanvas
		return (math.clamp(lx, 3, W - 3) - cx) / ppu, (cy - math.clamp(ly, 3, H - 3)) / ppu
	end

	local function layout()
		local radius = radiusValue()
		ppu = (math.min(W, H) / 2 - 12) / radius
		outerPx = ppu * radius
		for i = 1, 3 do
			local d = 2 * outerPx * i / 3
			rings[i].Size = UDim2.fromOffset(d, d)
			rings[i].Position = UDim2.fromOffset(cx, cy)
		end
		for i = 1, 7 do gridV[i].Position = UDim2.fromOffset(cx + (i - 4) * outerPx / 2, 0) end
		for i = 1, 5 do gridH[i].Position = UDim2.fromOffset(0, cy + (i - 3) * outerPx / 2) end
		local startY = math.clamp(tonumber(cfg.DashRange) or 8, 1, radius)
		local sx, sy = toPx(0, -startY)
		startDot.Position = UDim2.fromOffset(sx, sy)
		startCore.Position = startDot.Position
		startPulse.Position = startDot.Position
		targetDot.Position = UDim2.fromOffset(cx, cy)
		targetRing.Position = targetDot.Position
	end

	local function render()
		layout()
		local startY = math.clamp(tonumber(cfg.DashRange) or 8, 1, radiusValue())
		local control = {Vector3.new(0, 0, -startY)}
		for _, p in ipairs(line) do control[#control + 1] = Vector3.new(p[1], 0, p[2]) end
		control[#control + 1] = Vector3.zero
				local pts, cum = {}, {0}
		for i, s in ipairs(control) do
			local x, y = toPx(s.X, s.Z)
			pts[i] = {x, y}
			if i > 1 then cum[i] = cum[i - 1] + math.sqrt((x - pts[i - 1][1]) ^ 2 + (y - pts[i - 1][2]) ^ 2) end
		end
		pathPx, pathCum = pts, cum
		local count = #pts - 1
		local limit = math.floor(count * reveal + 0.5)
		for i = 1, count do
			local ax, ay, bx, by = pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]
			local dx, dy = bx - ax, by - ay
			local seg = segs[i] or circle(2, Theme.Silver, 2)
			segs[i] = seg
			seg.Visible = i <= limit
			-- sambungan dari START / ke TARGET samar, garis gambarmu terang
			seg.BackgroundTransparency = (#line == 0 or i == 1 or i == count) and 0.65 or 0
			seg.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
			seg.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1.5, 2.5)
			seg.Rotation = math.deg(math.atan2(dy, dx))
		end
		for i = count + 1, #segs do segs[i].Visible = false end

	end

	local function commit()
		persist("DrawLine", copyPoints(line))
		render()
	end
	local function remember(snapshot)
		history[#history + 1] = snapshot
		if #history > 30 then table.remove(history, 1) end
	end
	local function lockScroll(locked)
		if Tab.Page then Tab.Page.ScrollingEnabled = not locked end
	end

	canvas.InputBegan:Connect(function(input)
		if not isPress(input) or drawInput then return end
		layout()
		reveal = 1
		lockScroll(true) -- supaya halaman tidak ikut tergeser saat menggambar
		local lx, ly = localPos(input.Position)
		before, changed, drawInput = copyPoints(line), false, input
		lastX, lastY, strokeLen = lx, ly, 0
		line = {{toStuds(lx, ly)}}
		tapRipple(lx, ly)
	end)

	track(UIS.InputChanged:Connect(function(input)
		if not drawInput then return end
		if input ~= drawInput and not (input.UserInputType == Enum.UserInputType.MouseMovement
			and drawInput.UserInputType == Enum.UserInputType.MouseButton1) then return end
		local lx, ly = localPos(input.Position)
		local step = math.sqrt((lx - lastX) ^ 2 + (ly - lastY) ^ 2)
		if step < 3 then return end
		lastX, lastY, strokeLen = lx, ly, strokeLen + step
		line[#line + 1] = {toStuds(lx, ly)}
		if #line > MAX_LINE then
			local thin = {}
			for i = 1, #line, 2 do thin[#thin + 1] = line[i] end
			if #line % 2 == 0 then thin[#thin + 1] = line[#line] end
			line = thin
		end
		if strokeLen < 8 then return end
		changed = true
		render()
	end))

	track(UIS.InputEnded:Connect(function(input)
		if not drawInput or not isSamePointer(input, drawInput) then return end
		drawInput = nil
		lockScroll(false)
		if changed then
			remember(before)
			commit()
		else
			line = before -- cuma tap: garis lama tetap ada
			render()
		end
	end))

	undoButton.Activated:Connect(function()
		if drawInput then return end
		line = table.remove(history) or {}
		commit()
	end)
	clearButton.Activated:Connect(function()
		if drawInput then return end
		if #line > 0 then remember(copyPoints(line)) end
		line = {}
		commit()
	end)

	setEditorOpen = function(open)
		if open == editorOpen then return end
		editorOpen = open
		slot.Visible = open
		drawInput = nil
		lockScroll(false)
		if open then
			line = copyPoints(cfg.DrawLine)
			reveal, revealStart = 0, os.clock()
			render()
		end
	end
	doneButton.Activated:Connect(function() setEditorOpen(false) end)

	track(RunService.Heartbeat:Connect(function(dt)
		if not editorOpen then return end
		animT = animT + dt
		if reveal < 1 then
			reveal = math.min((os.clock() - revealStart) / 0.7, 1)
			render()
		end
		for i, pulse in ipairs(pulses) do
			local phase = (animT * 0.35 + (i - 1) * 0.5) % 1
			local d = math.max(outerPx * 2 * phase, 2)
			pulse.frame.Position = UDim2.fromOffset(cx, cy)
			pulse.frame.Size = UDim2.fromOffset(d, d)
			pulse.stroke.Transparency = 0.45 + 0.55 * phase
		end
		local sp = (animT * 0.9) % 1
		startPulse.Size = UDim2.fromOffset(14 + 16 * sp, 14 + 16 * sp)
		startPulseStroke.Transparency = 0.3 + 0.7 * sp
		local breathe = 26 + 3 * math.sin(animT * 2.2)
		targetRing.Size = UDim2.fromOffset(breathe, breathe)

		local n = #pathPx
		local head = (animT * 0.5) % 1
		local j = 1
		for i = #comet, 1, -1 do
			local spark = comet[i]
			local u = head - (i - 1) * 0.025
			if u < 0 or n < 2 or reveal < 1 then
				spark.Visible = false
			else
				local s = u * pathCum[n]
				while j < n - 1 and pathCum[j + 1] < s do j = j + 1 end
				local span = pathCum[j + 1] - pathCum[j]
				local f = span > 0 and math.clamp((s - pathCum[j]) / span, 0, 1) or 0
				spark.Position = UDim2.fromOffset(pathPx[j][1] + (pathPx[j + 1][1] - pathPx[j][1]) * f,
					pathPx[j][2] + (pathPx[j + 1][2] - pathPx[j][2]) * f)
				spark.Visible = true
			end
		end
	end))

	local controls = {}
	local function toggle(label, key)
		controls[key] = { Tab:AddToggle(label, cfg[key], function(v)
			persist(key, v)
		end), 1 }
	end
	local function slider(label, key, min, max, step, suffix, scale)
		scale = scale or 1
		controls[key] = { Tab:AddSlider(label, min, max, step, cfg[key] * scale, suffix, function(v)
			persist(key, v / scale)
			if editorOpen then render() end
		end), scale }
	end

	toggle("Cooldown After Skill", "CooldownActive")
	toggle("Vertical Aim", "AimVertical")
	Tab:AddSection("Path")
	slider("Start Delay", "LethalDelay", 0, 1000, 5, " ms", 1000)
	slider("Path Delay", "PathDelay", 0, 500, 10, " ms", 1000)
	slider("Speed (0 = unlimited)", "MaxSpeed", 0, 300, 5, " st/s")
	slider("Editor Radius", "DrawRadius", 4, 40, 1, " st")
	slider("Corner Smoothing", "PathSmooth", 0, 50, 1, "")
	slider("Target Range", "DashRange", 4, 30, 1, " st")
	Tab:AddSection("Aim")
	slider("Aim Offset", "AimOffset", -5, 5, 1, " st")
	slider("Jump Power", "LethalJump", 0, 120, 5, "")
	slider("Cancel After", "LethalCancelDelay", 0, 1500, 10, " ms", 1000)
	slider("Lock Time", "LockTime", 0, 1000, 10, " ms", 1000)
	slider("Prediction", "PredictTime", 0, 500, 5, " ms", 1000)
	slider("Arm Smoothing", "ArmSmooth", 0, 40, 1, "")
	Tab:AddSection("Camera")
	toggle("Smooth Camera", "CamSmooth")
	slider("Camera Delay", "CamSmoothDelay", 0, 1000, 10, " ms", 1000)
	slider("Camera Duration", "CamDuration", 0, 3000, 100, " ms", 1000)

	Window:OnReset(function()
		for key, c in pairs(controls) do
			local v = defaults[key]
			persist(key, v)
			if type(v) == "number" then v = v * c[2] end
			c[1].set(v)
		end
		line, history = {}, {}
		persist("DrawLine", {})
		setEditorOpen(false)
	end)

	local function cleanup()
		setEnabled(false)
		for _, c in ipairs(conns) do c:Disconnect() end
		if env.XT_DP_Cleanup == cleanup then env.XT_DP_Cleanup = nil end
	end
	env.XT_DP_Cleanup = cleanup
	Window:OnDestroy(cleanup)

	return { Config = cfg, SetEnabled = setEnabled, CloseEditor = function() setEditorOpen(false) end,
		EditorSlot = slot, Stop = cleanup }
end

-- Dash berjeda (Lethal Dash): gerakannya sama persis dengan script aslinya
function Library:AddTimedDash(Window, Tab, spec)
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local LP = Players.LocalPlayer
	local CFG = { Delay = spec.delay, Jump = spec.jump, Accuracy = spec.accuracy, Range = spec.range,
		Cancel = spec.cancel, CancelDelay = spec.cancelDelay, LockMove = true }
	local STEP = "XT_" .. spec.id
	local enabled, busy, alive, active, animConn = false, false, true, nil, nil

	local function findTarget(char, root)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local best, bestModel, dist = nil, nil, CFG.Range
		for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, CFG.Range, params)) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model ~= char and model:FindFirstChild("Humanoid") then
				local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
					or model:FindFirstChild("HumanoidRootPart")
				local d = torso and (root.Position - torso.Position).Magnitude
				if d and d < dist then best, bestModel, dist = torso, model, d end
			end
		end
		return best, bestModel
	end

	local function getControls()
		local ok, result = pcall(function()
			return require(LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2)):GetControls()
		end)
		return ok and result or nil
	end

	local function stop()
		local a = active
		if not a then return end
		active, Library.Gliding = nil, false
		a.conn:Disconnect()
		RunService:UnbindFromRenderStep(STEP)
		if a.bav then a.bav:Destroy() end
		if a.moves then pcall(function() a.moves:Enable() end) end
		if a.root.Parent then
			-- Attachment milik game sengaja tidak dihapus
			for _, obj in ipairs(a.root:GetChildren()) do
				if obj:IsA("BodyVelocity") or obj:IsA("LinearVelocity") or obj:IsA("BodyAngularVelocity") then
					obj:Destroy()
				end
			end
			a.root.AssemblyLinearVelocity = Vector3.zero
		end
		if a.hum.Parent then a.hum.AutoRotate = true end
	end

	local function start(char, root, hum, target, model)
		-- input jalan (W/thumbstick) dimatikan selama dash supaya tidak menarik arah
		local moves = CFG.LockMove and getControls() or nil
		if moves then
			pcall(function() moves:Disable() end)
			task.delay(2.5, function() if not active then pcall(function() moves:Enable() end) end end)
		end
		Library.Gliding = true
		local forward = (target.Position - root.Position).Unit
		local side = Vector3.new(-forward.Z, 0, forward.X)
		hum.AutoRotate = false
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z))
		local v = root.AssemblyLinearVelocity
		if CFG.LockMove then v = Vector3.zero end
		root.AssemblyLinearVelocity = Vector3.new(v.X, CFG.Jump, v.Z)
		task.wait(0)
		local remote = char:FindFirstChild("Communicate")
		if remote then
			remote:FireServer({ Dash = Enum.KeyCode.W, Key = Enum.KeyCode.Q, Goal = "KeyPress" })
		end
		if Library.OnTech then Library.OnTech(spec.id, model) end

		local started = os.clock()
		local bav = Instance.new("BodyAngularVelocity")
		bav.Name = STEP
		bav.MaxTorque = Vector3.new(0, math.huge, 0)
		bav.P = 100000
		bav.AngularVelocity = Vector3.zero
		bav.Parent = root
		local look
		local conn = RunService.Heartbeat:Connect(function()
			if not (alive and enabled and target.Parent and root.Parent and hum.Health > 0) then return stop() end
			hum.AutoRotate = false
			local t = os.clock() - started
			local turn, progress = t / 0.45 * (math.pi / 1.5), math.clamp(t / 0.45, 0, 1)
			local aim = target.Position + (side * math.cos(turn) + forward * math.sin(turn)) * (CFG.Accuracy * (1 - progress))
			look = CFrame.lookAt(root.Position, Vector3.new(aim.X, root.Position.Y, aim.Z))
			local _, yaw = (root.CFrame:Inverse() * look):ToEulerAnglesXYZ()
			if bav.Parent then bav.AngularVelocity = Vector3.new(0, yaw * 30, 0) end
			local flat = (target.Position - root.Position) * Vector3.new(1, 0, 1)
			-- beri waktu dash jalan dulu sebelum boleh dibatalkan
			if (CFG.Cancel and t > math.max(CFG.CancelDelay, 0.12) and flat.Magnitude < 2.2) or t > 1.5 then
				return stop()
			end
		end)
		active = { conn = conn, root = root, hum = hum, moves = moves, bav = bav }
		-- shift lock memutar karakter tiap frame, jadi arah dash dipasang ulang setelahnya
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, function()
			if look and root.Parent and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + look.LookVector)
			end
		end)
	end

	local function run()
		if not enabled or busy or active then return end
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChild("Humanoid")
		if not (root and hum) then return end
		local target, model = findTarget(char, root)
		if not target then return end
		busy = true
		task.wait(math.max(0, CFG.Delay))
		if alive and enabled and target.Parent and root.Parent and hum.Health > 0 and not Library.Gliding then
			local ok, err = pcall(start, char, root, hum, target, model)
			if not ok then
				warn("[" .. spec.title .. "] " .. tostring(err))
				Library.Gliding = false
			end
		end
		busy = false
	end

	local function hook(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not (alive and hum) then return end
		if animConn then animConn:Disconnect() end
		animConn = hum.AnimationPlayed:Connect(function(track)
			local id = track.Animation and track.Animation.AnimationId:match("%d+")
			if id == spec.anim then task.spawn(run) end
		end)
	end
	if LP.Character then task.spawn(hook, LP.Character) end
	local charConn = LP.CharacterAdded:Connect(function(char)
		stop()
		busy = false
		hook(char)
	end)

	local defaults, controls = {}, {}
	for k, v in pairs(CFG) do defaults[k] = v end
	local function toggle(label, key)
		controls[key] = { Tab:AddToggle(label, CFG[key], function(v) CFG[key] = v end), 1 }
	end
	local function slider(label, key, min, max, step, suffix, scale)
		scale = scale or 1
		controls[key] = { Tab:AddSlider(label, min, max, step, CFG[key] * scale, suffix, function(v)
			CFG[key] = v / scale
		end), scale }
	end
	Tab:AddSection(spec.title)
	slider("Delay", "Delay", 0, 3000, 1, " ms", 1000)
	slider("Jump Power", "Jump", 0, 120, 1, "")
	slider("Accuracy (Curve)", "Accuracy", -30, 30, 0.5, " st")
	slider("Target Range", "Range", 4, 30, 0.1, " st")
	toggle("Lock Movement While Dashing", "LockMove")
	toggle("Cancel Near Target", "Cancel")
	slider("Cancel Delay", "CancelDelay", 0, 1500, 10, " ms", 1000)

	Window:OnReset(function()
		for key, c in pairs(controls) do
			CFG[key] = defaults[key]
			local v = defaults[key]
			if type(v) == "number" then v = v * c[2] end
			c[1].set(v)
		end
	end)
	local function cleanup()
		alive, enabled = false, false
		stop()
		if animConn then animConn:Disconnect() end
		charConn:Disconnect()
	end
	Window:OnDestroy(cleanup)
	return { Config = CFG, Stop = cleanup, SetEnabled = function(v)
		enabled = v
		if not v then stop() end
	end }
end

function Library:AddMagnet(Window, Tab, opts)
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local LP = Players.LocalPlayer
	local CFG = { Touch = false, Auto = false, TechDelay = 0, Duration = 0.5, Height = 2,
		Strength = 50, Smoothness = 0.65, MaxDistance = 100, DashCancel = true, Keybind = Enum.KeyCode.V }
	for k, v in pairs(opts or {}) do CFG[k] = v end
	local NAMES = { draw = "Draw Path", loop1 = "Loop Dash", loop2 = "Loop Dash v2",
		custom = "Custom Dash v2", lethal = "Lethal Dash" }
	local ALL = { "Draw Path", "Loop Dash", "Loop Dash v2", "Custom Dash v2", "Lethal Dash" }
	local triggers = {}
	for _, name in ipairs(ALL) do triggers[name] = true end
	local conn

	local function stop()
		if conn then conn:Disconnect() conn = nil end
	end
	local function body(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then return root, hum end
	end
	local function nearest(from)
		local best, dist = nil, CFG.MaxDistance
		local function consider(model)
			local part = model and model ~= LP.Character and body(model)
			if part then
				local d = (from - part.Position).Magnitude
				if d < dist and d > 0.1 then best, dist = part, d end
			end
		end
		local live = workspace:FindFirstChild("Live")
		for _, model in ipairs(live and live:GetChildren() or {}) do consider(model) end
		if not best then
			for _, p in ipairs(Players:GetPlayers()) do consider(p.Character) end
		end
		return best
	end

	local function pull(target)
		stop()
		local started = os.clock()
		conn = RunService.Heartbeat:Connect(function()
			local root = body(LP.Character)
			if not (root and target.Parent) or os.clock() - started >= CFG.Duration then
				return stop()
			end
			local dir = (target.Position - root.Position) * Vector3.new(1, 0, 1)
			if dir.Magnitude > 1 then
				local v = root.AssemblyLinearVelocity
				local n = v:Lerp(dir.Unit * CFG.Strength, CFG.Smoothness)
				root.AssemblyLinearVelocity = Vector3.new(n.X * 0.85, v.Y, n.Z * 0.85)
			end
		end)
	end

	local function execute(preferred)
		local char = LP.Character
		local root = body(char)
		if not root then return end
		local target = (preferred and preferred.Parent and preferred) or nearest(root.Position)
		if not target then
			Window:Notify("Magnet: no target in range")
			return
		end
		if CFG.DashCancel then
			for _, holder in ipairs({ char, root }) do
				for _, obj in ipairs(holder:GetChildren()) do
					if obj:IsA("BodyVelocity") or obj:IsA("LinearVelocity") then obj:Destroy() end
				end
			end
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		end
		root.CFrame = CFrame.new(target.Position + Vector3.new(0, CFG.Height, 0))
		pull(target)
	end

	-- dipanggil tiap tech saat dash-nya jalan
	Library.OnTech = function(id, model)
		if not (CFG.Auto and triggers[NAMES[id] or ""]) then return end
		task.delay(CFG.TechDelay, function()
			execute(model and model:FindFirstChild("HumanoidRootPart"))
		end)
	end

	-- tombol TOUCH di layar: muncul saat saklarnya nyala, bisa digeser
	local env = (getgenv and getgenv()) or _G
	if env.XT_MagTouch then pcall(function() env.XT_MagTouch:Destroy() end) end
	local gui = Instance.new("ScreenGui")
	gui.Name = "XTTouch"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 998
	gui.Enabled = false
	local ok = pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end)
	if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
	env.XT_MagTouch = gui

	local touch = Instance.new("TextButton")
	touch.Text = "TOUCH"
	touch.AutoButtonColor = false
	touch.AnchorPoint = Vector2.new(0.5, 0.5)
	touch.Position = UDim2.new(0.78, 0, 0.42, 0)
	touch.Size = UDim2.fromOffset(62, 62)
	touch.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
	touch.BackgroundTransparency = 0.15
	touch.TextColor3 = Color3.fromRGB(245, 245, 245)
	touch.Font = Enum.Font.GothamBold
	touch.TextSize = 13
	touch.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = touch
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(245, 245, 245)
	stroke.Thickness = 1.8
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = touch

	local press, from, startPos, moved
	local function samePointer(input, kind)
		return input == press or (press.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == kind)
	end
	touch.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if press or not (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1) then return end
		press, from, startPos, moved = input, input.Position, touch.Position, false
		stroke.Thickness = 3
	end)
	local moveConn = UIS.InputChanged:Connect(function(input)
		if not (press and samePointer(input, Enum.UserInputType.MouseMovement)) then return end
		local d = input.Position - from
		if math.abs(d.X) + math.abs(d.Y) > 10 then moved = true end
		if moved then
			touch.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	local endConn = UIS.InputEnded:Connect(function(input)
		if not (press and samePointer(input, Enum.UserInputType.MouseButton1)) then return end
		press = nil
		stroke.Thickness = 1.8
		if not moved and gui.Enabled then execute() end -- digeser tidak menjalankan magnet
	end)

	local defaults, controls = {}, {}
	for k, v in pairs(CFG) do defaults[k] = v end
	local function toggle(label, key)
		controls[key] = { Tab:AddToggle(label, CFG[key], function(v)
			CFG[key] = v
			if key == "Auto" and not v then stop() end
			if key == "Touch" then gui.Enabled, press = v, nil end
		end), 1 }
	end
	local function slider(label, key, min, max, step, suffix, scale)
		scale = scale or 1
		controls[key] = { Tab:AddSlider(label, min, max, step, CFG[key] * scale, suffix, function(v)
			CFG[key] = v / scale
		end), scale }
	end
	Tab:AddSection("Auto Magnet")
	toggle("Auto Magnet", "Auto")
	local picker = Tab:AddDropdown("Tech Trigger", ALL, ALL, function(list)
		triggers = {}
		for _, name in ipairs(type(list) == "table" and list or { list }) do triggers[name] = true end
	end, true)
	slider("Tech Delay", "TechDelay", 0, 2000, 10, " ms", 1000)
	Tab:AddSection("Manual")
	toggle("Magnet Touch Button", "Touch")
	Tab:AddKeybind({ Name = "Magnet Key", Default = CFG.Keybind, Changed = function(k) CFG.Keybind = k end })
	Tab:AddSection("Pull")
	slider("Pull Duration", "Duration", 0, 2000, 50, " ms", 1000)
	slider("TP Height", "Height", 0, 10, 1, " st")
	slider("Pull Strength", "Strength", 0, 200, 5, "")
	slider("Max Distance", "MaxDistance", 10, 300, 5, " st")
	toggle("Dash Cancel", "DashCancel")

	local inputConn = UIS.InputBegan:Connect(function(input, typing)
		if not typing and CFG.Keybind ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.Keybind then execute() end
	end)
	Window:OnReset(function()
		for key, c in pairs(controls) do
			CFG[key] = defaults[key]
			local v = defaults[key]
			if type(v) == "number" then v = v * c[2] end
			c[1].set(v)
		end
		triggers = {}
		for _, name in ipairs(ALL) do triggers[name] = true end
		picker.set(ALL)
		stop()
	end)
	Window:OnDestroy(function()
		stop()
		inputConn:Disconnect()
		moveConn:Disconnect()
		endConn:Disconnect()
		gui:Destroy()
		if env.XT_MagTouch == gui then env.XT_MagTouch = nil end
		Library.OnTech = nil
	end)
	return { Config = CFG, Execute = execute, Stop = stop }
end

function Library:AddPlayerMods(Window, Tab)
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local LP = Players.LocalPlayer
	local CFG = { NoStun = false, NoSlow = false, NoFatigue = false, AlwaysJump = false,
		NoSideDashCD = false, NoEndlag = false }
	local conns, charConns = {}, {}
	local oldNoDash

	local function removeChild(c)
		if (CFG.NoStun and c.Name == "Freeze") or (CFG.NoSlow and c.Name == "Slowed") then
			task.defer(function() c:Destroy() end)
		end
	end
	local function fixJump(char, hum)
		if CFG.AlwaysJump or (CFG.NoFatigue and not char:FindFirstChild("NoJump")) then
			if hum.JumpPower < 50 then hum.JumpPower = 50 end
		end
	end
	local function removeDashState(char)
		for _, name in ipairs({ "InDash", "UsedDash" }) do
			local obj = char:FindFirstChild(name)
			if obj then obj:Destroy() end
		end
	end
	local function scan()
		local char = LP.Character
		if not char then return end
		for _, c in ipairs(char:GetChildren()) do removeChild(c) end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then fixJump(char, hum) end
	end
	local function hook(char)
		for _, c in ipairs(charConns) do c:Disconnect() end
		charConns = { char.ChildAdded:Connect(removeChild) }
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			charConns[#charConns + 1] = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
				fixJump(char, hum)
			end)
		end
		scan()
	end
	if LP.Character then task.spawn(hook, LP.Character) end
	conns[#conns + 1] = LP.CharacterAdded:Connect(hook)

	conns[#conns + 1] = RunService.Heartbeat:Connect(function()
		local char = LP.Character
		if not (CFG.NoSideDashCD and char) then return end
		if char:GetAttribute("CustomSideDashCooldown") ~= 0 then
			pcall(function() char:SetAttribute("CustomSideDashCooldown", 0) end)
		end
		removeDashState(char)
	end)
	conns[#conns + 1] = UIS.InputBegan:Connect(function(input, typing)
		local char = LP.Character
		if typing or input.KeyCode ~= Enum.KeyCode.Q or not char then return end
		local side = UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.D)
		if CFG.NoEndlag and not side and not UIS:IsKeyDown(Enum.KeyCode.S) and char:FindFirstChild("UsedDash") then
			local remote = char:FindFirstChild("Communicate")
			if remote then
				remote:FireServer({ Dash = Enum.KeyCode.W, Key = Enum.KeyCode.Q, Goal = "KeyPress" })
			end
		elseif CFG.NoSideDashCD and side then
			removeDashState(char)
		end
	end)

	local function setSideDash(v)
		if v then
			oldNoDash = workspace:GetAttribute("NoDashCooldown")
			workspace:SetAttribute("NoDashCooldown", true)
		else
			workspace:SetAttribute("NoDashCooldown", oldNoDash)
		end
	end
	local controls = {}
	local function toggle(label, key)
		controls[key] = Tab:AddToggle(label, false, function(v)
			CFG[key] = v
			if key == "NoSideDashCD" then setSideDash(v) end
			scan()
		end)
	end
	Tab:AddSection("No Stun")
	toggle("No Stun", "NoStun")
	toggle("No Slow", "NoSlow")
	toggle("No Fatigue", "NoFatigue")
	toggle("No No Jump", "AlwaysJump")
	Tab:AddSection("Dash")
	toggle("No Side Dash Cooldown", "NoSideDashCD")
	toggle("No Dash Endlag", "NoEndlag")

	local function off()
		for _, c in pairs(controls) do c.set(false) end
	end
	Window:OnReset(off)
	Window:OnDestroy(function()
		off()
		for _, c in ipairs(conns) do c:Disconnect() end
		for _, c in ipairs(charConns) do c:Disconnect() end
	end)
	return { Config = CFG }
end

function Library:AddTechTab(Window, Tab)
	local TweenService = game:GetService("TweenService")
	local icons = Library.MaterialIcons or {}
	-- upper = dipicu uppercut, jadi hanya satu dari kelompok ini yang bisa nyala
	local TECHS = {
		{ id = "draw", name = "Draw Path", icon = "gesture", upper = true },
		{ id = "loop1", name = "Loop Dash", icon = "loop", upper = true },
		{ id = "loop2", name = "Loop Dash v2", icon = "all_inclusive", upper = true },
		{ id = "custom", name = "Custom Dash v2", icon = "tune", upper = true },
		{ id = "lethal", name = "Lethal Dash", icon = "whatshot" },
	}
	local HEAD, ROW = 40, 32
	local white = Color3.fromRGB(245, 245, 245)

	-- dropdown tech dengan ikon di tiap pilihan
	local card = Tab:AddNote("", HEAD)
	local frame, slot = card.frame, card.slot
	frame.ClipsDescendants = true
	local function make(class, props, parent)
		local inst = Instance.new(class)
		for k, v in pairs(props) do inst[k] = v end
		inst.Parent = parent
		return inst
	end
	local function row(y, height, tech)
		local b = make("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.new(0, 6, 0, y),
			Size = UDim2.new(1, -12, 0, height), BackgroundColor3 = Color3.fromRGB(44, 44, 44),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7 }, frame)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		local image = make("ImageLabel", { BackgroundTransparency = 1, Image = icons[tech.icon] or "",
			ImageColor3 = white, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(18, 18), ZIndex = 8 }, b)
		local label = make("TextLabel", { BackgroundTransparency = 1, Text = tech.name, TextColor3 = white,
			Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -90, 1, 0), ZIndex = 8 }, b)
		return b, image, label
	end
	local head, headIcon, headLabel = row(4, HEAD - 8, TECHS[1])
	local caret = make("TextLabel", { BackgroundTransparency = 1, Text = "▼", TextColor3 = white,
		Font = Enum.Font.GothamBold, TextSize = 10, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(14, 14), ZIndex = 8 }, head)

	local open = false
	local function setOpen(v)
		open = v
		caret.Rotation = v and 180 or 0
		TweenService:Create(slot, TweenInfo.new(0.2), {
			Size = UDim2.new(1, 0, 0, v and HEAD + #TECHS * ROW + 4 or HEAD),
		}):Play()
	end

	local groups, rows, marks, enabled = {}, {}, {}, {}
	local draw, dash, lethal, enableSwitch, followSwitch, apply
	local current, followPath = "draw", false

	-- saklar enable/disable untuk tech yang sedang dipilih
	enableSwitch = Tab:AddToggle("Enable Draw Path", false, function(on)
		enabled[current] = on
		local picked
		for _, tech in ipairs(TECHS) do
			if tech.id == current then picked = tech end
		end
		if on and picked.upper then
			for _, tech in ipairs(TECHS) do
				if tech.upper and tech.id ~= current and enabled[tech.id] then
					enabled[tech.id] = false
					Window:Notify(tech.name .. " turned off (same trigger)")
				end
			end
		end
		apply()
	end)

	groups.follow = capture(Tab, function()
		followSwitch = Tab:AddToggle("Follow Draw Path", false, function(v)
			followPath = v
			if dash then
				dash.Config.FollowPath = v
				apply()
			end
		end)
	end)
	groups.draw = capture(Tab, function() draw = Library:AddDrawPath(Window, Tab) end)
	for i = #groups.draw, 1, -1 do -- kartu editor diatur sendiri oleh tombol Draw
		if groups.draw[i] == draw.EditorSlot then table.remove(groups.draw, i) end
	end
	dash = Library:AddDashTech(Window, Tab)
	for id, list in pairs(dash.Groups) do groups[id] = list end
	groups.lethal = capture(Tab, function()
		lethal = Library:AddTimedDash(Window, Tab, { id = "lethal", title = "Lethal Dash", anim = "12296113986",
			delay = 1.7, jump = 65, accuracy = -14.5, range = 6, cancel = false, cancelDelay = 0.3 })
	end)

	apply = function()
		local upper
		for _, tech in ipairs(TECHS) do
			if tech.upper and enabled[tech.id] then upper = tech.id end
		end
		local useDraw = upper == "draw" or ((upper == "loop1" or upper == "loop2") and followPath)
		draw.SetEnabled(useDraw)
		dash.SetMode(upper)
		lethal.SetEnabled(enabled.lethal == true)

		local loop = current == "loop1" or current == "loop2"
		local showDraw = current == "draw" or (loop and followPath)
		if not showDraw then draw.CloseEditor() end
		local show = {
			draw = showDraw, follow = loop, uppercut = loop or current == "custom",
			loop1 = current == "loop1", loop2 = current == "loop2", custom = current == "custom",
			lethal = current == "lethal",
		}
		for id, list in pairs(groups) do
			for _, item in ipairs(list) do item.Visible = show[id] == true end
		end
		for _, tech in ipairs(TECHS) do
			if tech.id == current then
				headIcon.Image = icons[tech.icon] or ""
				headLabel.Text = tech.name
				enableSwitch.card.title.Text = "Enable " .. tech.name
				enableSwitch.set(enabled[tech.id] == true, true)
			end
			rows[tech.id].BackgroundTransparency = tech.id == current and 0.3 or 1
			marks[tech.id].Visible = enabled[tech.id] == true
		end
	end

	for i, tech in ipairs(TECHS) do
		local b = row(HEAD + (i - 1) * ROW, ROW - 2, tech)
		rows[tech.id] = b
		marks[tech.id] = make("TextLabel", { BackgroundTransparency = 1, Text = "ON",
			TextColor3 = Color3.fromRGB(110, 230, 140), Font = Enum.Font.GothamBold, TextSize = 11,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(28, 14), Visible = false, ZIndex = 8 }, b)
		b.Activated:Connect(function()
			current = tech.id
			setOpen(false)
			apply()
		end)
	end
	head.Activated:Connect(function() setOpen(not open) end)
	apply()

	Window:OnReset(function()
		enabled, current = {}, "draw"
		followSwitch.set(false)
		setOpen(false)
		apply()
	end)
	return { Select = function(id) current = id apply() end }
end

function Library:AddFixLag(Window, Tab)
	local RunService = game:GetService("RunService")
	local LocalPlayer = game:GetService("Players").LocalPlayer

	-- Services untuk fitur Anti Lag.
	local WorkspaceService = game:GetService("Workspace")
	local LightingService = game:GetService("Lighting")
	local ReplicatedStorageService = game:GetService("ReplicatedStorage")

	Tab:AddSection("Anti Lag")
	-- TSB VISUAL PACK — AI TRAP EDITION 
	do
		local visualPackEnabled = false
		local visualPackConnections = {}
		local visualSkyIds = {
			Bk = 92959017845968, Ft = 129304841254693, Lf = 129249062260004,
			Rt = 117319232583147, Up = 121193772599100, Dn = 115022734343595,
		}
		local visualOldLighting, visualOldSky, visualOldAtmosphere, visualOldClouds
		local visualOldEffects = {}
		local visualOldHeroEffects = {}
		local visualApplying = false
		local visualTerrain = WorkspaceService:FindFirstChildOfClass("Terrain")

		local function disconnectVisualPack()
			for _, connection in ipairs(visualPackConnections) do pcall(function() connection:Disconnect() end) end
			table.clear(visualPackConnections)
		end

		local function visualSafeConnect(signal, callback)
			local ok, connection = pcall(function() return signal:Connect(callback) end)
			if ok and connection then table.insert(visualPackConnections, connection) end
		end

		local function applyHeroHunterEffect(object)
			if not object or not (object:IsA("Trail") or object:IsA("ParticleEmitter")) then return end
			if not visualOldHeroEffects[object] then
				visualOldHeroEffects[object] = {Color = object.Color, Texture = object:IsA("Trail") and object.Texture or nil, LightEmission = object.LightEmission}
			end
			pcall(function()
				object.Color = ColorSequence.new(Color3.fromRGB(0, 85, 190))
				if object:IsA("Trail") then object.Texture = "" end
				object.LightEmission = object:IsA("Trail") and 0.8 or 0.75
			end)
		end

		local function applyVisualPack()
			if not visualPackEnabled or visualApplying then return end
			visualApplying = true
			pcall(function()
				LightingService.ClockTime = 12
				LightingService.GlobalShadows = false
				LightingService.Brightness = 0.8
				LightingService.ExposureCompensation = -0.2
				LightingService.FogStart, LightingService.FogEnd = 9e9, 9e9
				local sky = LightingService:FindFirstChildOfClass("Sky")
				if not sky then sky = Instance.new("Sky"); sky.Name = "RXM_TSB_VisualSky"; sky.Parent = LightingService end
				for key, assetId in pairs(visualSkyIds) do sky["Skybox" .. key] = "rbxassetid://" .. tostring(assetId) end
				sky.SunAngularSize, sky.SunTextureId, sky.MoonAngularSize, sky.MoonTextureId = 0, "", 0, ""
				for _, effect in ipairs(LightingService:GetChildren()) do
					if effect:IsA("Atmosphere") then
						if visualOldAtmosphere and not visualOldAtmosphere[effect] then visualOldAtmosphere[effect] = {Density = effect.Density, Haze = effect.Haze, Glare = effect.Glare} end
						effect.Density, effect.Haze, effect.Glare = 0, 0, 0
					elseif effect:IsA("PostEffect") or effect:IsA("SunRaysEffect") then
						if visualOldEffects and visualOldEffects[effect] == nil then visualOldEffects[effect] = effect.Enabled end
						effect.Enabled = false
					end
				end
				if visualTerrain then
					for _, cloud in ipairs(visualTerrain:GetChildren()) do
						if cloud:IsA("Clouds") then
							if visualOldClouds and visualOldClouds[cloud] == nil then visualOldClouds[cloud] = cloud.Enabled end
							cloud.Enabled = false
						end
					end
				end
				local function hookCharacter(character)
					for _, object in ipairs(character:GetDescendants()) do
						if object:IsA("Trail") or object:IsA("ParticleEmitter") then applyHeroHunterEffect(object) end
					end
					-- daftar karakter yang sudah di-hook disimpan di visualPackConnections.hooked
					-- (otomatis terhapus saat Visual Pack dimatikan; tidak menambah local di Main)
					local hooked = visualPackConnections.hooked
					if not hooked then hooked = setmetatable({}, {__mode = "k"}); visualPackConnections.hooked = hooked end
					if hooked[character] then return end
					hooked[character] = true
					visualSafeConnect(character.DescendantAdded, function(object)
						if visualPackEnabled and (object:IsA("Trail") or object:IsA("ParticleEmitter")) then applyHeroHunterEffect(object) end
					end)
				end
				if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
			end)
			visualApplying = false
		end

		local function enableVisualPack(enabled)
			if visualPackEnabled == enabled then return end
			visualPackEnabled = enabled
			if enabled then
				visualOldLighting = {ClockTime = LightingService.ClockTime, Brightness = LightingService.Brightness, ExposureCompensation = LightingService.ExposureCompensation, GlobalShadows = LightingService.GlobalShadows, FogStart = LightingService.FogStart, FogEnd = LightingService.FogEnd}
				local oldSky = LightingService:FindFirstChildOfClass("Sky")
				visualOldSky = oldSky and oldSky:Clone() or nil
				visualOldAtmosphere, visualOldEffects, visualOldHeroEffects = {}, {}, {}
				for _, object in ipairs(LightingService:GetChildren()) do
					if object:IsA("Atmosphere") then visualOldAtmosphere[object] = {Density=object.Density, Haze=object.Haze, Glare=object.Glare}
					elseif object:IsA("PostEffect") or object:IsA("SunRaysEffect") then visualOldEffects[object] = object.Enabled end
				end
				visualOldClouds = {}
				if visualTerrain then for _, cloud in ipairs(visualTerrain:GetChildren()) do if cloud:IsA("Clouds") then visualOldClouds[cloud] = cloud.Enabled end end end
				applyVisualPack()
				visualSafeConnect(LocalPlayer.CharacterAdded, function(character)
					-- Mati / reset / respawn: pasang ulang langsung (detik 0), lalu ulangi di ~0.6s, ~1.5s, ~3s
					-- supaya tidak kalah dengan game yang me-reset Lighting / efek sesudah karakter spawn.
					for _, delay in ipairs({0, 0.6, 0.9, 1.5}) do
						if delay > 0 then task.wait(delay) end
						if not visualPackEnabled or LocalPlayer.Character ~= character then return end
						applyVisualPack()
					end
				end)
				visualSafeConnect(LightingService.ChildAdded, function(child)
					if not visualPackEnabled then return end
					if child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("PostEffect") or child:IsA("SunRaysEffect") then task.defer(applyVisualPack) end
				end)
				if visualTerrain then visualSafeConnect(visualTerrain.ChildAdded, function(child) if visualPackEnabled and child:IsA("Clouds") then child.Enabled = false end end) end
			else
				disconnectVisualPack()
				pcall(function()
					if visualOldLighting then for key, value in pairs(visualOldLighting) do LightingService[key] = value end end
					local currentSky = LightingService:FindFirstChildOfClass("Sky"); if currentSky then currentSky:Destroy() end
					if visualOldSky then visualOldSky:Clone().Parent = LightingService end
					for object, values in pairs(visualOldAtmosphere or {}) do if object and object.Parent then for key, value in pairs(values) do object[key] = value end end end
					for object, wasEnabled in pairs(visualOldEffects or {}) do if object and object.Parent then object.Enabled = wasEnabled end end
					for cloud, wasEnabled in pairs(visualOldClouds or {}) do if cloud and cloud.Parent then cloud.Enabled = wasEnabled end end
					for object, values in pairs(visualOldHeroEffects or {}) do if object and object.Parent then pcall(function() object.Color = values.Color; if object:IsA("Trail") then object.Texture = values.Texture end; object.LightEmission = values.LightEmission end) end end
				end)
				visualOldLighting, visualOldSky, visualOldAtmosphere, visualOldClouds, visualOldEffects, visualOldHeroEffects = nil, nil, nil, nil, {}, {}
			end
		end
		Window:OnDestroy(function() pcall(enableVisualPack, false) end)
		Tab:AddToggle("TSB Visual Pack", false, enableVisualPack)
	end

	local performanceEnabled = false
	local ultraPreferenceEnabled = false
	local superAntiLagEnabled = false
	local miscPersistentConnections = {}
	local maxPerformanceStepConnection
	local ultraPreferenceConnection
	local superAntiLagConnections = {}
	local superSavedEnabled = {}
	local superSavedCastShadow = {}
	local superOldGlobalShadows
	local effectClasses = {
		ParticleEmitter = true, Trail = true, Beam = true,
		Fire = true, Smoke = true, Sparkles = true,
	}

	local function keepMiscConnection(signal, callback, bucket)
		local connection = signal:Connect(callback)
		table.insert(bucket or miscPersistentConnections, connection)
		return connection
	end
	local function disconnectMiscList(list)
		for i = #list, 1, -1 do
			local connection = list[i]
			pcall(function() if connection then connection:Disconnect() end end)
			list[i] = nil
		end
	end
	local function removeNamedChildren(root, token)
		if not root then return end
		for _, child in ipairs(root:GetChildren()) do
			if string.find(string.lower(child.Name), string.lower(token), 1, true) then
				pcall(function() child:Destroy() end)
			else
				removeNamedChildren(child, token)
			end
		end
	end
	local function removeNamedNewChild(root, token)
		keepMiscConnection(root.ChildAdded, function(child)
			if performanceEnabled and string.find(string.lower(child.Name), string.lower(token), 1, true) then
				pcall(function() child:Destroy() end)
			end
		end)
	end
	-- Keep the original script's automatic cleanup for newly added Effect/MeshPart objects.
	removeNamedNewChild(WorkspaceService, "Effect")
	removeNamedNewChild(ReplicatedStorageService, "Effect")
	removeNamedNewChild(WorkspaceService, "MeshPart")
	removeNamedNewChild(ReplicatedStorageService, "MeshPart")

	Tab:AddToggle("Max Performance", false, function(enabled)
		local ok, err = pcall(function()
			performanceEnabled = enabled
			if enabled then
				removeNamedChildren(WorkspaceService, "Effect")
				removeNamedChildren(ReplicatedStorageService, "Effect")
				removeNamedChildren(WorkspaceService, "MeshPart")
				removeNamedChildren(ReplicatedStorageService, "MeshPart")
				if maxPerformanceStepConnection then maxPerformanceStepConnection:Disconnect(); maxPerformanceStepConnection = nil end
				maxPerformanceStepConnection = RunService.Stepped:Connect(function()
					if not performanceEnabled then return end
					pcall(function()
						local thrown = WorkspaceService:FindFirstChild("Thrown")
						if thrown then
							for _, object in ipairs(thrown:GetChildren()) do
								if object and object.Parent and object.Name ~= "Dragon" and object.Name ~= "Aurora" and object.Name ~= "starterdeb" then object:Destroy() end
							end
						end
					end)
				end)
				LightingService.GlobalShadows = false
				if type(setfpscap) == "function" then pcall(function() setfpscap(144) end) end
			else
				if maxPerformanceStepConnection then maxPerformanceStepConnection:Disconnect(); maxPerformanceStepConnection = nil end
				LightingService.GlobalShadows = superAntiLagEnabled and false or true
			end
		end)
		if not ok then warn("[FixLag] MAX PERFORMANCE error: " .. tostring(err)) end
	end)

	local ultraKeepParticleNames = {
		"Shockwave2", "Shockwave", "PunchingWind", "landRays", "ohye",
		"DragWind", "Maybe", "ItsWindTime", "STuff", "Land", "Wind2",
		"Combine", "pls", "omggg", "MainWave", "TParticles2", "Lightning",
		"BROO3", "BROO2", "BROO5", "Impact", "TBottom", "Skull", "BROO",
	}
	local function isUltraKeepParticle(name)
		for _, keptName in ipairs(ultraKeepParticleNames) do
			if name == keptName then return true end
		end
		return false
	end
	local function removeUltraPreferenceResources()
		local resources = ReplicatedStorageService:FindFirstChild("Resources")
		if not resources then return end
		local legacyReplication = resources:FindFirstChild("LegacyReplication")
		if legacyReplication then
			local hunterUlt = legacyReplication:FindFirstChild("HunterUlt")
			local attachment = hunterUlt and hunterUlt:FindFirstChild("Attachment1")
			if attachment then
				for _, name in ipairs({"6", "4-4", "4-3", "4-2", "4"}) do
					local object = attachment:FindFirstChild(name)
					if object then object:Destroy() end
				end
			end
			for _, name in ipairs({"UpSmoke2", "UpSmoke", "TreeFire", "Trans", "SmokeOne", "Smoke", "Leaves", "ImpactGlow", "Effect", "BackSmoke", "Push"}) do
				local object = legacyReplication:FindFirstChild(name)
				if object then object:Destroy() end
			end
		end
		for _, name in ipairs({
			"HeadFirst", "FlyingKicks", "WhirlwindDrop", "VanishingKick", "FlashFinisher", "PurpleAura", "PurpleM1",
			"le phone", "eject (2)", "Windy", "WindPurp", "Splash", "Slam", "Rocks", "Rock", "PhonePhysicsTest",
			"NewSlash", "Mah", "Katana", "FirstHit", "FinalEffects", "FSExpl", "EmergeSword", "CyborgArms",
			"Clone_Rig", "CloneRigEm", "CloneRig", "BatBarrageEffects", "AuraHolder", "AtomicFX", "Afterimage",
			"AcidExplosion", "QuickSlash", "MonsterSmash", "MonsterMoveTest", "MonsterAwaken", "FiveSeasonsFX",
			"FinisherEmerge", "FirstUltimateMoveMech", "FirstMonsterVFX", "DogVariant", "DeadlySliceVfx",
			"Consecutive Punches Finisher", "Slap", "SecM1", "Fast", "Fang", "EsperAwakening", "EffectsMech",
			"DragonUppercut", "DownSlam", "DoomFinish", "CrushingPushFinisher", "DashMechVfx", "Bossfight", "allvfx",
			"AtomicSlash", "CrushingPull", "GreenLights", "GreenTornado", "HeadFirstFinisher", "Collat", "Chain", "Cannon",
			"StoicBomb", "Meteor", "MechVfx", "CrabSlash", "CrabBeam", "Brother", "Blackholevfx", "BarrageFinisher",
		}) do
			local object = resources:FindFirstChild(name)
			if object then object:Destroy() end
		end
	end
	local function removeUltraParticles(root)
		if not root then return end
		local resources = ReplicatedStorageService:FindFirstChild("Resources")
		local smoke = resources and resources:FindFirstChild("Smoke")
		for _, object in ipairs(root:GetDescendants()) do
			if object:IsA("ParticleEmitter") and not isUltraKeepParticle(object.Name) and not (smoke and object:IsDescendantOf(smoke)) then
				pcall(function() object:Destroy() end)
			end
		end
	end
	Tab:AddToggle("Ultra Max Preference", false, function(enabled)
		ultraPreferenceEnabled = enabled
		if enabled then
			removeUltraPreferenceResources()
			removeUltraParticles(WorkspaceService)
			if ultraPreferenceConnection then ultraPreferenceConnection:Disconnect() end
			ultraPreferenceConnection = game.DescendantAdded:Connect(function(object)
				if ultraPreferenceEnabled and object:IsA("ParticleEmitter") and not isUltraKeepParticle(object.Name) then
					local resources = ReplicatedStorageService:FindFirstChild("Resources")
					local smoke = resources and resources:FindFirstChild("Smoke")
					if not (smoke and object:IsDescendantOf(smoke)) then pcall(function() object:Destroy() end) end
				end
			end)
		else
			if ultraPreferenceConnection then ultraPreferenceConnection:Disconnect(); ultraPreferenceConnection = nil end
		end
	end)

	local function applySuperAntiLagObject(object)
		if not superAntiLagEnabled or not object then return end
		pcall(function()
			if effectClasses[object.ClassName] and superSavedEnabled[object] == nil then
				superSavedEnabled[object] = object.Enabled
				object.Enabled = false
			end
			if object:IsA("BasePart") and superSavedCastShadow[object] == nil then
				superSavedCastShadow[object] = object.CastShadow
				object.CastShadow = false
			end
		end)
	end
	local function scanSuperAntiLag(root)
		if root then for _, object in ipairs(root:GetDescendants()) do applySuperAntiLagObject(object) end end
	end
	local function setSuperAntiLag(enabled)
		if superAntiLagEnabled == enabled then return end
		superAntiLagEnabled = enabled
		if enabled then
			superSavedEnabled, superSavedCastShadow = {}, {}
			superOldGlobalShadows = LightingService.GlobalShadows
			LightingService.GlobalShadows = false
			scanSuperAntiLag(WorkspaceService)
			scanSuperAntiLag(LocalPlayer.Character)
			scanSuperAntiLag(LocalPlayer:FindFirstChild("Backpack"))
			table.insert(superAntiLagConnections, WorkspaceService.DescendantAdded:Connect(applySuperAntiLagObject))
			local backpack = LocalPlayer:FindFirstChild("Backpack")
			if backpack then table.insert(superAntiLagConnections, backpack.DescendantAdded:Connect(applySuperAntiLagObject)) end
			table.insert(superAntiLagConnections, LocalPlayer.CharacterAdded:Connect(function(character)
				task.defer(function() if superAntiLagEnabled then scanSuperAntiLag(character) end end)
			end))
		else
			disconnectMiscList(superAntiLagConnections)
			for object, wasEnabled in pairs(superSavedEnabled) do
				if object and object.Parent then pcall(function() object.Enabled = wasEnabled end) end
			end
			for object, hadCastShadow in pairs(superSavedCastShadow) do
				if object and object.Parent then pcall(function() object.CastShadow = hadCastShadow end) end
			end
			if superOldGlobalShadows ~= nil then
				LightingService.GlobalShadows = performanceEnabled and false or superOldGlobalShadows
			end
			superSavedEnabled, superSavedCastShadow, superOldGlobalShadows = {}, {}, nil
		end
	end
	Tab:AddToggle("Anti Lag (Super Max)", false, setSuperAntiLag)

	local function cleanupMiscAntiLag()
		performanceEnabled = false
		ultraPreferenceEnabled = false
		if maxPerformanceStepConnection then pcall(function() maxPerformanceStepConnection:Disconnect() end); maxPerformanceStepConnection = nil end
		if ultraPreferenceConnection then pcall(function() ultraPreferenceConnection:Disconnect() end); ultraPreferenceConnection = nil end
		disconnectMiscList(miscPersistentConnections)
		if superAntiLagEnabled then setSuperAntiLag(false) end
		disconnectMiscList(superAntiLagConnections)
	end

	Window:OnDestroy(cleanupMiscAntiLag)
end

function Library:RunAutoBlock(opts)
	local Window = Library:CreateWindow({ CustomTabs = {
		{ Id = "Combat", Title = "Auto Block", Short = "BLOCK", Icon = "shield", Description = "Auto block, M1 counter, and lock." },
		{ Id = "Tech", Title = "Tech", Short = "TECH", Icon = "bolt", Description = "Pick one tech from the list." },
		{ Id = "Dash", Title = "Side Dash", Short = "DASH", Icon = "swap_horiz", Description = "Side dash to the enemy's flank." },
		{ Id = "Magnet", Title = "Magnet", Short = "MAGNET", Icon = "compress", Description = "Snap and pull to the nearest enemy." },
		{ Id = "Player", Title = "No Stun", Short = "NOSTUN", Icon = "block", Description = "No stun, no slow, and dash mods." },
		{ Id = "Lag", Title = "Fix Lag", Short = "FIXLAG", Icon = "speed", Description = "Anti lag and visual pack." },
	} })
	if not Window then return nil end
	local control = Library:AddAutoBlock(Window, Window.Tabs.Combat, opts)
	Library:AddTechTab(Window, Window.Tabs.Tech)
	Library:AddSideDash(Window, Window.Tabs.Dash)
	Library:AddMagnet(Window, Window.Tabs.Magnet)
	Library:AddPlayerMods(Window, Window.Tabs.Player)
	Library:AddFixLag(Window, Window.Tabs.Lag)
	return Window, control
end

Library:RunAutoBlock()
