-- ===== PROJECTILE DODGE =====
-- Watches for fast-moving parts (bullets, arrows, thrown objects) that are on course to hit you, works out
-- where each one will pass you, and sidesteps away from that line just before it arrives. A dash or a short
-- blink moves your real character, so everyone sees you dodge. It can't see instant-hit (raycast) weapons,
-- because there is no projectile to watch. Own game / friends only.
-- SAFE UNSTICK (own character; the move replicates): after any temporary noclip, check whether the body is inside
-- solid geometry and, if so, lift it out (or send it to a fallback spot) BEFORE collisions come back on, so turning
-- noclip off can never trap you in a wall or drop you through the floor. Used by the dodge; reusable by anything below.
local SafeOverlap = OverlapParams.new()
SafeOverlap.FilterType = Enum.RaycastFilterType.Exclude
SafeOverlap.MaxParts = 12
local function SafeStuck(cf)
    for _, p in ipairs(workspace:GetPartBoundsInBox(cf, Vector3.new(1.8, 3, 1), SafeOverlap)) do
        if p.CanCollide then
            local m = p:FindFirstAncestorOfClass("Model")
            if not (m and m:FindFirstChildOfClass("Humanoid")) then return true end -- ignore other players
        end
    end
    return false
end
local function SafeUnstick(char, hrp, fallback)
    local moved = false
    pcall(function()
        SafeOverlap.FilterDescendantsInstances = {char}
        local cf = hrp.CFrame
        if not SafeStuck(cf) then return end
        for _ = 1, 25 do
            cf = cf + Vector3.new(0, 2, 0)
            if not SafeStuck(cf) then
                hrp.CFrame = cf + Vector3.new(0, 1, 0)
                hrp.AssemblyLinearVelocity = Vector3.zero
                moved = true
                return
            end
        end
        if fallback then hrp.CFrame = fallback hrp.AssemblyLinearVelocity = Vector3.zero moved = true end
    end)
    return moved
end

-- Dodge noclip bookkeeping: overlapping dodges extend ONE window instead of fighting over CanCollide.
local DodgeNC = {Parts = {}, Until = 0}
local function DodgeRestore(char, hrp, start, force)
    if not force and tick() < DodgeNC.Until then return end -- a newer dodge extended the window; it restores later
    pcall(function()
        if hrp and hrp.Parent and char and char.Parent then
            local back = CFrame.new(start + Vector3.new(0, 3, 0))
            if hrp.Position.Y < start.Y - 6 then hrp.CFrame = back hrp.AssemblyLinearVelocity = Vector3.zero end -- fell out of the map
            SafeUnstick(char, hrp, back)
        end
    end)
    for part in pairs(DodgeNC.Parts) do if part.Parent then part.CanCollide = true end end
    DodgeNC.Parts = {}
    DodgeNC.Until = 0
end

local function StopDodge()
    local D = State.Features.Dodge
    D.On = false
    D.Gen += 1
    if next(DodgeNC.Parts) then -- switched off mid-noclip: give collisions back right now
        local c, h = GetChar()
        DodgeRestore(c, h, h and h.Position or Vector3.zero, true)
    end
end

-- INVISIBILITY (void-hide): your REAL character is moved far under the map and anchored there, where nobody
-- can see it, while a see-through copy of you stays above ground and becomes the character you control (the copy
-- only exists on your screen). Other players see your body vanish. Limits: while hidden you can't use tools or
-- interact with game objects through the copy, and some games react to a body under the map.
local function StopInvis()
    local I = State.Features.Invis
    if not I.On then return end
    I.On = false
    I.Gen += 1
    local lp = Players.LocalPlayer
    local real, ghost = I.Real, I.Ghost
    local rh = real and real:FindFirstChild("HumanoidRootPart")
    local gh = ghost and ghost:FindFirstChild("HumanoidRootPart")
    local rhum = real and real:FindFirstChildOfClass("Humanoid")
    local alive = real and real.Parent and rhum and rhum.Health > 0
    if rh and alive then
        if gh then rh.CFrame = gh.CFrame end -- come back where the copy is standing
        rh.AssemblyLinearVelocity = Vector3.zero
        rh.Anchored = false
    end
    if alive and (lp.Character == ghost or lp.Character == nil) then lp.Character = real end
    local cam = workspace.CurrentCamera
    if cam and alive and rhum then
        cam.CameraSubject = rhum
        if cam.CameraType ~= Enum.CameraType.Custom and cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
    end
    if ghost then pcall(function() ghost:Destroy() end) end
    I.Real, I.Ghost = nil, nil
    if not alive then -- the real body died or was replaced: make sure the camera follows whatever character you have now
        task.delay(1.2, function()
            local c2 = workspace.CurrentCamera
            local ch = lp.Character
            local h2 = ch and ch:FindFirstChildOfClass("Humanoid")
            if c2 and h2 and (not c2.CameraSubject or not c2.CameraSubject:IsDescendantOf(workspace)) then c2.CameraSubject = h2 end
        end)
    end
end

local function ToggleInvis()
    local I = State.Features.Invis
    if I.On then StopInvis() Notify("Invisibility OFF") return false end
    local lp = Players.LocalPlayer
    local real = lp.Character
    local rh = real and real:FindFirstChild("HumanoidRootPart")
    local rhum = real and real:FindFirstChildOfClass("Humanoid")
    if not (rh and rhum and rhum.Health > 0) then Notify("No character") return false end
    real.Archivable = true
    local okc, ghost = pcall(function() return real:Clone() end)
    if not okc or not ghost then Notify("Could not copy your character") return false end
    for _, d in ipairs(ghost:GetDescendants()) do
        if d:IsA("Tool") or ((d:IsA("Script") or d:IsA("LocalScript")) and d.Name ~= "Animate") then
            pcall(function() d:Destroy() end)
        end
    end
    for _, d in ipairs(ghost:GetDescendants()) do
        if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then d.Transparency = math.max(d.Transparency, I.Alpha) end
    end
    ghost.Name = "JudoGhost"
    local gh = ghost:FindFirstChildOfClass("Humanoid")
    local ghrp = ghost:FindFirstChild("HumanoidRootPart")
    if not (gh and ghrp) then pcall(function() ghost:Destroy() end) Notify("Could not copy your character") return false end
    gh.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    ghost.Parent = workspace
    ghrp.CFrame = rh.CFrame

    local hideY = workspace.FallenPartsDestroyHeight + 40
    if hideY ~= hideY or hideY < -5000 then hideY = -400 end
    I.On = true
    I.Gen += 1
    local gen = I.Gen
    I.Real, I.Ghost = real, ghost
    rh.Anchored = true
    rh.CFrame = CFrame.new(rh.Position.X, hideY, rh.Position.Z)
    lp.Character = ghost
    local cam = workspace.CurrentCamera
    if cam then cam.CameraSubject = gh end
    local lastGood = ghrp.Position
    Notify("Invisible - your REAL body is hidden under the map (others see you vanish); the see-through copy is only on your screen")

    task.spawn(function()
        while State.Active and I.On and I.Gen == gen do
            task.wait(0.15)
            cam = workspace.CurrentCamera -- the game can swap cameras; always use the live one
            local cc = lp.Character
            local lost = not real.Parent or rhum.Health <= 0 or not ghost.Parent or gh.Health <= 0 or not ghrp.Parent
            if not lost and cc ~= ghost and cc ~= real and cc ~= nil then lost = true end -- a new character spawned
            if lost then
                if I.Gen == gen then StopInvis() Notify("Invisibility ended") end
                break
            end
            if cc ~= ghost then lp.Character = ghost end
            if cam and cam.CameraSubject ~= gh then cam.CameraSubject = gh end
            -- keep the copy matching the real humanoid movement stats (sprint scripts, speed pads) so it feels like you
            pcall(function()
                if gh.WalkSpeed ~= rhum.WalkSpeed then gh.WalkSpeed = rhum.WalkSpeed end
                if gh.UseJumpPower and gh.JumpPower ~= rhum.JumpPower then gh.JumpPower = rhum.JumpPower end
                if not gh.UseJumpPower and gh.JumpHeight ~= rhum.JumpHeight then gh.JumpHeight = rhum.JumpHeight end
            end)
            if ghrp.Position.Y < workspace.FallenPartsDestroyHeight + 30 then ghrp.CFrame = CFrame.new(lastGood + Vector3.new(0, 5, 0)) ghrp.AssemblyLinearVelocity = Vector3.zero else lastGood = ghrp.Position end -- the copy fell out of the world
            if rh.Parent then
                rh.Anchored = true
                local p = ghrp.Position
                rh.CFrame = CFrame.new(p.X, hideY, p.Z) -- keep the hidden body right under the copy
            end
        end
        -- the hub was unloaded (or reloaded) while hidden: never leave the real body anchored under the map
        if I.On and I.Gen == gen and not State.Active then StopInvis() end
    end)
    return true
end

-- WEAPON READER: looks inside a held Tool and works out whether it is a gun, where the barrel is, how far it
-- shoots and whether it is firing right now. It reads names, attachments, sounds, values and attributes, so it
-- learns whatever weapon kit your game uses without being told. Results are cached per tool.
local GUN_WORDS = {"gun", "rifle", "pistol", "shotgun", "smg", "sniper", "bow", "crossbow", "launcher", "blaster", "revolver", "musket", "cannon", "turret", "tag", "ak", "m4", "glock", "flare", "taser"}
local STAT_WORDS = {"ammo", "mag", "clip", "bullet", "round", "damage", "firerate", "fire_rate", "cooldown", "recoil", "spread", "reload", "projectile"}
local FIRE_WORDS = {"fire", "shoot", "shot", "gun", "bang", "blast", "attack", "muzzle", "flash"}
local function hasWord(str, list)
    str = str:lower()
    for _, w in ipairs(list) do if str:find(w, 1, true) then return w end end
end
local WeaponCache = setmetatable({}, {__mode = "k"})
local function DodgeWeapon(tool)
    local info = WeaponCache[tool]
    if info and tick() - info.t < 20 then return info end
    info = {t = tick(), score = 0, reasons = {}, sounds = {}, flashes = {}, name = tool.Name}
    local function add(n, why) info.score += n if #info.reasons < 8 then table.insert(info.reasons, why) end end
    if hasWord(tool.Name, GUN_WORDS) then add(2, "name") end
    for _, d in ipairs(tool:GetDescendants()) do
        local n = d.Name
        if d:IsA("Attachment") and hasWord(n, {"muzzle", "barrel", "fire", "shoot", "bullet", "tip"}) then
            info.muzzle = info.muzzle or d
            add(3, "muzzle " .. n)
        elseif d:IsA("Sound") and hasWord(n, FIRE_WORDS) then
            table.insert(info.sounds, d) add(2, "sound " .. n)
        elseif (d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("Beam") or d:IsA("Trail")) and hasWord(n, {"muzzle", "flash", "fire", "shoot", "tracer"}) then
            table.insert(info.flashes, d) add(2, "flash " .. n)
        elseif (d:IsA("RemoteEvent") or d:IsA("BindableEvent") or d:IsA("RemoteFunction")) and hasWord(n, {"fire", "shoot", "shot", "reload", "attack", "bullet", "hit"}) then
            add(2, "remote " .. n)
        elseif (d:IsA("NumberValue") or d:IsA("IntValue")) then
            if hasWord(n, STAT_WORDS) then add(1, "value " .. n) end
            local ln = n:lower()
            if ln == "range" or ln == "maxrange" or ln == "maxdistance" or ln == "distance" then info.range = d.Value end
        end
    end
    for k, v in pairs(tool:GetAttributes()) do
        if hasWord(k, STAT_WORDS) then add(1, "attribute " .. k) end
        local lk = k:lower()
        if type(v) == "number" and (lk == "range" or lk == "maxrange" or lk == "maxdistance") then info.range = v end
    end
    local handle = tool:FindFirstChild("Handle")
    if handle then
        for _, d in ipairs(handle:GetChildren()) do
            if d:IsA("Sound") and not table.find(info.sounds, d) and hasWord(d.Name, FIRE_WORDS) then table.insert(info.sounds, d) end
        end
    end
    info.gun = info.score >= 3
    WeaponCache[tool] = info
    return info
end
-- true while the weapon looks like it is firing this instant (fire sound just started, or a flash is on)
local function DodgeFiring(info)
    for _, snd in ipairs(info.sounds) do
        if snd.Parent and snd.IsPlaying and snd.TimePosition < 0.35 then return true end
    end
    for _, f in ipairs(info.flashes) do
        if f.Parent and f.Enabled then
            if f:IsA("PointLight") or f:IsA("Beam") or f:IsA("Trail") then return true end
        end
    end
    return false
end
local function DodgeWeaponReport()
    local lines = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        local ch = pl.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if tool then
            WeaponCache[tool] = nil
            local info = DodgeWeapon(tool)
            table.insert(lines, ("%s holds %s: %s (score %d) %s%s"):format(pl.Name, tool.Name, info.gun and "GUN" or "not a gun", info.score, table.concat(info.reasons, ", "), info.range and (" | range " .. info.range) or ""))
        end
    end
    if #lines == 0 then lines[1] = "nobody is holding a tool right now" end
    for _, l in ipairs(lines) do print("[Judo Hub] weapon: " .. l) end
    return lines
end

-- Horizontal "away" direction for one threat: away from where it will pass you; if it is coming straight at you,
-- sidestep perpendicular to its flight line. Returns a unit vector on the ground plane.
local function DodgeAway(v, c, rightFallback)
    local vh = Vector3.new(v.X, 0, v.Z)
    local lat = (vh.Magnitude > 0.5) and Vector3.new(-vh.Z, 0, vh.X).Unit or rightFallback
    local side = c:Dot(lat)
    if math.abs(side) > 0.3 then return (side > 0) and -lat or lat end
    local ch = Vector3.new(c.X, 0, c.Z)
    if ch.Magnitude > 0.3 then return -ch.Unit end
    return (math.random() < 0.5) and lat or -lat
end

-- How far below `pos` the ground is (nil = void / nothing below within 60 studs). Used so a dodge never walks or blinks off an edge.
local function DodgeGround(pos, rayParams)
    local r = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), rayParams)
    if not r then return nil end
    return pos.Y - r.Position.Y
end

local DODGE_LEVELS = {"1 - Real movement", "2 - Noclip + high jump", "3 - All out"}
-- Level 1: ordinary movement only (slide or small hop, stops at walls).  Level 2: also slips through walls for a
-- moment and springs higher than a normal jump.  Level 3: everything at once, bigger and less predictable.
-- Direction choice: 8 candidate directions are scored against EVERY tracked threat (D.Threats, each {away, w}),
-- walls (raycast), ledges and void (ground raycast at the landing spot). Reaction scales with D.TTI (time to impact):
-- very short = instant blink, long = a real run-up slide. Everything here moves the REAL character, so others see it.
local function DodgeMove(D, char, hrp, hum, v, c, rayParams)
    local lvl = D.Level
    local pos = hrp.Position
    local tti = D.TTI or 0.3
    local right = hrp.CFrame.RightVector
    right = Vector3.new(right.X, 0, right.Z)
    if right.Magnitude < 0.01 then right = Vector3.xAxis end
    right = right.Unit
    local main = DodgeAway(v, c, right)
    local aways = {{v = main, w = 1 / (tti + 0.1)}}
    if D.Threats then
        for i = 1, math.min(#D.Threats, 6) do aways[#aways + 1] = D.Threats[i] end
    end
    local blink = (D.Mode == "Blink") or tti < 0.12 or lvl == 3
    local reach = blink and D.Dist or (D.Speed * 0.2 + 1.5)
    if lvl >= 2 then reach = reach * 1.2 end
    local bestDir, bestScore, bestWall, bestDrop = nil, -math.huge, nil, nil
    for k = 0, 7 do
        local sgn = (k % 2 == 0) and 1 or -1
        local ang = sgn * math.ceil(k / 2) * 45 -- 0, -45(+), +45, ... so ties favour the original direction
        local d = (CFrame.fromAxisAngle(Vector3.yAxis, math.rad(ang)) * main)
        d = Vector3.new(d.X, 0, d.Z).Unit
        local s = 0
        for _, a in ipairs(aways) do s += a.w * d:Dot(a.v) end
        local wall = workspace:Raycast(pos, d * reach, rayParams)
        if wall then s -= (lvl == 1) and 4 or 0.4 end
        local drop = DodgeGround(pos + d * reach, rayParams)
        if not drop then s -= 30 elseif drop > 16 then s -= 8 end
        if s > bestScore then bestDir, bestScore, bestWall, bestDrop = d, s, wall, drop end
    end
    local dirv = bestDir or main
    local noMove = bestScore < -20 -- every direction is a void/ledge: don't leave the ground, just hop
    local function push(vel, dur)
        local att = Instance.new("Attachment")
        att.Parent = hrp
        local lv = Instance.new("LinearVelocity")
        lv.Attachment0 = att
        lv.MaxForce = 1e8
        lv.VectorVelocity = vel
        lv.Parent = hrp
        task.delay(dur, function() lv:Destroy() att:Destroy() end)
    end
    local function noclip(secs)
        local start = hrp.Position
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false DodgeNC.Parts[part] = true end
        end
        DodgeNC.Until = math.max(DodgeNC.Until, tick() + secs)
        task.delay(secs + 0.05, function() DodgeRestore(char, hrp, start) end)
    end
    -- blink up to `dist` studs along dirv, shortened until the landing spot has ground under it (and, when solid, stops before a wall)
    local function safeBlink(dist, throughWalls)
        local d = dist
        if not throughWalls then
            local w = workspace:Raycast(pos, dirv * d, rayParams)
            if w then d = math.max(0, w.Distance - 1.5) end
        end
        for _ = 1, 4 do
            local g = DodgeGround(pos + dirv * d, rayParams)
            if g and g <= 16 then break end
            d = d * 0.5
        end
        if d < 1 then return false end
        hrp.CFrame = hrp.CFrame + dirv * d
        return true
    end
    local dashDur = math.clamp((D.HitRadius + 1.5) / math.max(D.Speed, 1), 0.12, 0.3)

    if noMove then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    elseif lvl == 1 then
        if blink then
            if not safeBlink(D.Dist, false) then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        elseif bestWall and bestWall.Distance < 2.5 then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        else
            push(Vector3.new(dirv.X * D.Speed, hrp.AssemblyLinearVelocity.Y, dirv.Z * D.Speed), dashDur)
        end
    elseif lvl == 2 then
        noclip(D.Noclip)
        if tti < 0.12 then safeBlink(D.Dist, true) end
        push(Vector3.new(dirv.X * D.Speed * 1.2, D.Jump, dirv.Z * D.Speed * 1.2), math.max(dashDur, 0.2)) -- sideways AND up
    else
        noclip(D.Noclip * 1.8)
        local roll = (tti < 0.12) and 1 or ((tti > 0.4) and 2 or math.random(1, 3))
        if roll == 1 then -- big blink along the safe side, plus a launch
            safeBlink(D.Dist * 1.8, true)
            push(Vector3.new(0, D.Jump * 1.6, 0), 0.18)
        elseif roll == 2 then -- fast slide through anything, high arc
            push(Vector3.new(dirv.X * D.Speed * 2, D.Jump * 1.3, dirv.Z * D.Speed * 2), 0.25)
        else -- short hop sideways then an upward spring (over a low shot)
            safeBlink(D.Dist * 1.1, true)
            hrp.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
            push(Vector3.new(dirv.X * D.Speed, D.Jump * 0.9, dirv.Z * D.Speed), 0.15)
        end
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

local function ToggleDodge()
    local D = State.Features.Dodge
    if D.On then StopDodge() Notify("Projectile dodge off") return false end
    D.On = true
    D.Gen += 1
    local gen = D.Gen
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.MaxParts = 200
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local last = {} -- part -> {pos, t} from the previous scan, so CFrame-driven bullets (no physics velocity) still get a speed
    local lastDodge, lastSmart = 0, 0
    local burst = {}
    local aimSince = setmetatable({}, {__mode = "k"}) -- player -> when they started pointing at me (weak: leavers vanish)
    Notify("Projectile dodge ON")
    task.spawn(function()
        local acc = 0
        while State.Active and D.On and D.Gen == gen do
            acc += RunService.Heartbeat:Wait()
            if acc >= 0.04 then -- ~25 scans a second: plenty to catch a shot, light on performance
                acc = 0
                pcall(function()
                    local char, hrp, hum = GetChar()
                    if not (char and hrp and hum and hum.Health > 0) then last = {} return end
                    overlap.FilterDescendantsInstances = {char}
                    local parts = workspace:GetPartBoundsInRadius(hrp.Position, D.Range, overlap)
                    local now = tick()
                    local seen = {}
                    local worstV, worstT, worstC
                    local threats = {}
                    local nFast = 0
                    local grav = Vector3.new(0, -workspace.Gravity, 0)
                    for _, part in ipairs(parts) do
                        local sz = part.Size
                        local big = math.max(sz.X, sz.Y, sz.Z)
                        if big <= D.MaxSize then
                            local model = part:FindFirstAncestorOfClass("Model")
                            if not (model and model:FindFirstChildOfClass("Humanoid")) then -- skip players / NPCs
                                local pos = part.Position
                                local pv = part.AssemblyLinearVelocity
                                local v = pv
                                local prev = last[part]
                                local acc3 = Vector3.zero
                                if prev and now - prev.t > 0.001 then
                                    local dt = now - prev.t
                                    local dv = (pos - prev.pos) / dt
                                    if dv.Magnitude > v.Magnitude then v = dv end
                                    -- acceleration (gravity arcs, rocket thrust) from the change in physics velocity, smoothed
                                    if D.Gravity ~= false and not part.Anchored and prev.pv and pv.Magnitude > 1 then
                                        local a = (pv - prev.pv) / dt
                                        if a.Magnitude < 260 then
                                            acc3 = (prev.a or Vector3.zero) * 0.5 + a * 0.5
                                            if (acc3 - grav).Magnitude < 40 then acc3 = grav end -- it is simply falling: use exact gravity
                                        else
                                            acc3 = prev.a or Vector3.zero
                                        end
                                    end
                                end
                                seen[part] = {pos = pos, t = now, pv = pv, a = acc3}
                                if v.Magnitude >= D.MinSpeed then
                                    nFast += 1
                                    local p = pos - hrp.Position
                                    local tc, c
                                    if acc3.Magnitude < 8 then
                                        tc = -p:Dot(v) / v:Dot(v) -- straight line: seconds until closest to you
                                        if tc > 0 then c = p + v * tc end
                                    else -- curved path: sample the arc and take the closest approach
                                        local bestD = math.huge
                                        for k = 1, math.ceil(D.Horizon / 0.04) do
                                            local t = k * 0.04
                                            local rp = p + v * t + acc3 * (0.5 * t * t)
                                            local dd = rp.Magnitude
                                            if dd < bestD then bestD, tc, c = dd, t, rp end
                                        end
                                    end
                                    if tc and c and tc > 0 and tc <= D.Horizon and c.Magnitude <= D.HitRadius + big / 2 then
                                        if #threats < 8 then threats[#threats + 1] = {v = v, t = tc, c = c} end
                                        if not worstT or tc < worstT then worstV, worstT, worstC = v, tc, c end
                                    end
                                end
                            end
                        end
                    end
                    last = seen
                    -- SMART DETECT: reads each player's held weapon (see DodgeWeapon), finds where its barrel points and
                    -- dodges when it is aimed at you. A weapon that is visibly firing while roughly aimed at you dodges
                    -- immediately; otherwise you have to be held in its sights for a moment first.
                    if D.Smart then
                        local me = hrp.Position
                        local cosCone = math.cos(math.rad(D.Cone))
                        local cosWide = math.cos(math.rad(D.Cone * 2.5))
                        local threatened
                        for _, pl in ipairs(Players:GetPlayers()) do
                            local ch = pl ~= Players.LocalPlayer and pl.Character
                            local head = ch and ch:FindFirstChild("Head")
                            local h2 = ch and ch:FindFirstChildOfClass("Humanoid")
                            local tool = ch and ch:FindFirstChildOfClass("Tool")
                            local info = tool and DodgeWeapon(tool)
                            if head and h2 and h2.Health > 0 and info and (info.gun or not D.OnlyGuns) and not (D.SmartTeam and LockSameTeam(pl)) then
                                local origin = (info.muzzle and info.muzzle.Parent and info.muzzle.WorldPosition) or head.Position
                                local to = me - origin
                                local dist = to.Magnitude
                                local dir = to.Magnitude > 0.01 and to.Unit or Vector3.zero
                                -- best aim signal: head direction, barrel direction, or the handle's pointing axis
                                local look = head.CFrame.LookVector
                                local bestDot = look:Dot(dir)
                                if info.muzzle and info.muzzle.Parent then
                                    local ml = info.muzzle.WorldCFrame.LookVector
                                    if ml:Dot(dir) > bestDot then look, bestDot = ml, ml:Dot(dir) end
                                end
                                local handle = tool:FindFirstChild("Handle")
                                if handle then
                                    local hl = handle.CFrame.LookVector
                                    if hl:Dot(dir) > bestDot then look, bestDot = hl, hl:Dot(dir) end
                                end
                                local range = info.range and math.min(D.GunRange, info.range * 1.25) or D.GunRange
                                local ok = dist <= range and dist > 2 and bestDot >= cosWide
                                if ok then
                                    rayParams.FilterDescendantsInstances = {char, ch}
                                    ok = workspace:Raycast(origin, to, rayParams) == nil
                                end
                                if ok then
                                    aimSince[pl] = aimSince[pl] or now
                                    local firing = DodgeFiring(info)
                                    if (firing or (bestDot >= cosCone and now - aimSince[pl] >= D.AimTime)) and (not threatened or dist < threatened.dist) then
                                        threatened = {dist = dist, look = look, from = origin, name = pl.Name .. " (" .. tool.Name .. (firing and ", firing" or "") .. ")"}
                                    end
                                else
                                    aimSince[pl] = nil
                                end
                            else
                                aimSince[pl] = nil
                            end
                        end
                        if threatened and not worstV and now - lastSmart >= math.max(D.Cooldown, 600) / 1000 then
                            lastSmart = now
                            local p = me - threatened.from
                            local perp = p - threatened.look * p:Dot(threatened.look)
                            rayParams.FilterDescendantsInstances = {char}
                            DodgeMove(D, char, hrp, hum, threatened.look * 200, -perp, rayParams)
                            D.Count += 1
                            if D.Status then D.Status.Text = ("dodged %d  |  %s aimed at you from %d studs"):format(D.Count, threatened.name, threatened.dist) end
                        end
                    end
                    if D.Status and now - (D.StatusT or 0) > 0.5 and now - lastDodge > 2.5 then
                        D.StatusT = now
                        D.Status.Text = ("ON L%d %s  |  fast parts: %d  |  incoming: %d%s  |  dodges: %d"):format(D.Level, D.Mode, nFast, #threats, worstT and (" (" .. ("%.2f"):format(worstT) .. "s)") or "", D.Count) .. (D.Smart and "  |  smart detect on" or "") .. "  |  moves your real body"
                    end
                    local falling = hrp.Position.Y < workspace.FallenPartsDestroyHeight + 60 -- already near the void: never start a dodge
                    if worstV and not falling and now - lastDodge >= D.Cooldown / 1000 then
                        lastDodge = now
                        rayParams.FilterDescendantsInstances = {char}
                        local right = hrp.CFrame.RightVector
                        local others = {}
                        local multi = (D.Multi ~= false)
                        for _, th in ipairs(threats) do
                            if multi and th.v ~= worstV then
                                others[#others + 1] = {v = DodgeAway(th.v, th.c, right), w = 1 / (th.t + 0.1)}
                            end
                        end
                        D.Threats, D.TTI = others, worstT
                        local okm, errm = pcall(DodgeMove, D, char, hrp, hum, worstV, worstC, rayParams)
                        D.Threats, D.TTI = nil, nil
                        if not okm then warn("[Judo Hub] dodge move failed: " .. tostring(errm)) end
                        D.Count += 1
                        -- burst limiter: 5 dodges inside 2 seconds means something is wrong (or a spray); pause briefly
                        burst[#burst + 1] = now
                        while burst[1] and now - burst[1] > 2 do table.remove(burst, 1) end
                        if #burst >= 5 then lastDodge = now + 0.8 burst = {} end
                        D.Last = ("%d threat(s), %.2fs to impact, %d studs/s"):format(#threats, worstT, worstV.Magnitude)
                        if D.Status then D.Status.Text = ("dodged %d  |  %s  |  moves your real body (others see it)"):format(D.Count, D.Last) end
                    end
                end)
            end
        end
        if D.Status and D.Gen == gen then D.Status.Text = "off" end
    end)
    return true
end

-- TORNADO SPIN  [VISIBLE TO EVERYONE: your root part's rotation replicates]
-- Spins your whole character. It now spins UP over ~0.6s and winds DOWN after switching off (no instant snap), runs
-- at the same speed at any frame rate, pauses while seated or flying, and always gives AutoRotate back when it ends.
local function ToggleSpin()
    local S = State.Features.Spin
    if S.On then S.On = false Notify("Tornado spin winding down") return false end
    S.On = true
    S.Gen += 1
    local gen = S.Gen
    Notify(State.Features.Fly.Enabled and "Tornado spin ON (turn Fly off or it won't spin)" or "Tornado spin ON")
    task.spawn(function()
        local ramp, lastHum = 0, nil -- ramp: 0..1 speed multiplier
        while State.Active and S.Gen == gen and (S.On or ramp > 0.02) do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            if S.On then ramp = math.min(1, ramp + dt / 0.6) else ramp = math.max(0, ramp - dt / 0.5) end
            local _, hrp, hum = GetChar()
            if hrp and hum and hum.Health > 0 and not hum.Sit and not State.Features.Fly.Enabled then
                hum.AutoRotate = false
                lastHum = hum
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.Speed * ramp * dt * 60), 0)
            end
        end
        local L = State.Features.LockOn
        if lastHum and lastHum.Parent and not (L.On and L.Face and L.Target) then pcall(function() lastHum.AutoRotate = true end) end
    end)
    return true
end

-- ===== NEW: STABILIZER (anti-void + anti-fling + rescue) =====
-- [VISIBLE TO EVERYONE - it only moves/steadies your OWN character]
--   Anti-void: remembers the last solid ground you stood on; if you fall below the map's kill height it puts you
--     back there (instead of dying/respawning far away). Never triggers while Invisibility is on (that body is
--     deliberately hidden under the map).
--   Anti-fling: if something launches you faster than a human can move (a fling, a glitchy physics hit), your
--     velocity is zeroed so you don't get thrown across the map. Skipped while YOUR fling/fly/spin/dodge is on.
--   Rescue: if you end up inside a wall (e.g. after noclip) you are lifted out of it.
-- Not wired to a button yet: call ToggleStabilizer() (returns true when turned on). Stabilizer.Status is a text line.
local Stabilizer = {On = false, Gen = 0, Safe = nil, Saves = 0, Flings = 0, Rescues = 0, AntiVoid = true, AntiFling = true, Rescue = true, MaxSpeed = 160, Status = ""}
local function ToggleStabilizer()
    local Z = Stabilizer
    if Z.On then Z.On = false Z.Gen += 1 Notify("Stabilizer off") return false end
    Z.On = true
    Z.Gen += 1
    local gen = Z.Gen
    Z.Safe = nil
    Notify("Stabilizer ON (anti-void / anti-fling / rescue)")
    task.spawn(function()
        local lastSafeAt, lastStuckCheck = 0, 0
        while State.Active and Z.On and Z.Gen == gen do
            task.wait(0.1)
            pcall(function()
                local F = State.Features
                if F.Invis.On then return end
                local char, hrp, hum = GetChar()
                if not (char and hrp and hum and hum.Health > 0) then return end
                local now = tick()
                local pos = hrp.Position
                local killY = workspace.FallenPartsDestroyHeight
                if killY ~= killY or killY < -50000 then killY = -500 end -- NaN / absurd: fall back to the default
                local voidY = killY + 60
                -- remember safe ground: standing on something, not near the void, moving slowly
                if hum.FloorMaterial ~= Enum.Material.Air and pos.Y > voidY + 40 and hrp.AssemblyLinearVelocity.Magnitude < 40 and now - lastSafeAt > 0.5 then
                    lastSafeAt = now
                    Z.Safe = hrp.CFrame
                end
                if Z.AntiVoid and pos.Y < voidY and Z.Safe then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.CFrame = Z.Safe + Vector3.new(0, 4, 0)
                    Z.Saves += 1
                    Notify("Stabilizer: pulled you out of the void")
                    return
                end
                local busy = F.Fling.Enabled or F.Fling.Busy or F.Fly.Enabled or F.Spin.On or F.Dodge.On or F.Noclip.Enabled
                if Z.AntiFling and not busy and hrp.AssemblyLinearVelocity.Magnitude > Z.MaxSpeed and pos.Y > voidY then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    Z.Flings += 1
                end
                if Z.Rescue and not F.Noclip.Enabled and not next(DodgeNC.Parts) and now - lastStuckCheck > 1 then
                    lastStuckCheck = now
                    SafeOverlap.FilterDescendantsInstances = {char}
                    if SafeStuck(hrp.CFrame) and hum.FloorMaterial == Enum.Material.Air then
                        if SafeUnstick(char, hrp, Z.Safe) then Z.Rescues += 1 end
                    end
                end
                Z.Status = ("saves %d | flings stopped %d | rescues %d"):format(Z.Saves, Z.Flings, Z.Rescues)
            end)
        end
    end)
    return true
end

-- BLACK HOLE: loose map objects near you spiral in toward you and orbit at about 6 studs. Like
-- telekinesis, it only works on parts YOUR machine simulates (that's what others can see), so it
-- raises your simulation radius while on.
local function ToggleBlackHole()
    local B = State.Features.BlackHole
    if B.On then B.On = false B.Gen += 1 Notify("Black hole off") return false end
    B.On = true
    B.Gen += 1
    local gen = B.Gen
    Notify("Black hole ON")
    task.spawn(function()
        local restoreSim = BoostSimRadius()
        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local parts, lastScan = {}, 0
        while State.Active and B.On and B.Gen == gen do
            RunService.Heartbeat:Wait()
            local char, hrp = GetChar()
            if hrp then
                if tick() - lastScan > 0.35 then
                    lastScan = tick()
                    params.FilterDescendantsInstances = {char}
                    parts = {}
                    for _, p in ipairs(workspace:GetPartBoundsInRadius(hrp.Position, B.Reach, params)) do
                        if #parts >= B.Max then break end
                        if IsGrabbable(p, char) then parts[#parts + 1] = p end
                    end
                end
                local center = hrp.Position + Vector3.new(0, 3, 0)
                local owned = 0
                for _, p in ipairs(parts) do
                    if p.Parent and not p.Anchored then
                        if IsNetOwned(p) then owned = owned + 1 end
                        local d = center - p.Position
                        local dist = d.Magnitude
                        if dist > 0.1 then
                            local toward = d.Unit
                            local swirl = Vector3.new(-toward.Z, 0, toward.X) -- sideways, so they orbit instead of dropping in
                            local pull = math.clamp(dist * 3, 12, 90)
                            if dist < 6 then pull = -10 end -- hold a ring around you instead of crushing into you
                            p.AssemblyLinearVelocity = toward * pull + swirl * 28
                        end
                    end
                end
                if B.StatusLabel then
                    B.StatusLabel.Text = ("pulling %d  |  owned (others see) %d"):format(#parts, owned)
                end
            end
        end
        restoreSim()
    end)
    return true
end

-- ===== SYNTHBLOX: beat sequencer =====
-- A REAL jump (Humanoid.Jump = true, same as pressing space) is what other players' games react to;
-- forcing the state with ChangeState did NOT make your alt hear anything. BUT Roblox's own control
-- script (ControlModule, line "self.humanoid.Jump = ...GetIsJumping()") overwrites Humanoid.Jump with
-- false EVERY frame at Input priority - so a Jump set from Heartbeat/task code is erased before physics
-- ever sees it. We therefore set it from a render-step bound AFTER that (priority Last), once per request.
local function EnsureJumpBind()
    local S = State.Features.Synth
    if S.JumpBound then return end
    S.JumpBound = true
    pcall(function() RunService:UnbindFromRenderStep("JudoSynthJump") end)
    RunService:BindToRenderStep("JudoSynthJump", Enum.RenderPriority.Last.Value, function()
        if not State.Active then
            pcall(function() RunService:UnbindFromRenderStep("JudoSynthJump") end)
            S.JumpBound = false
            return
        end
        if S.JumpPending then
            S.JumpPending = false
            local _, _, h = GetChar()
            if h then h.Jump = true end
        end
    end)
end

-- Jump the real way when grounded; Jump is ignored in the air, so fall back to ChangeState there.
local function SynthJump(hum)
    if hum.FloorMaterial ~= Enum.Material.Air then
        State.Features.Synth.JumpPending = true
        EnsureJumpBind()
    else
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

-- Other players hear your character's sounds because THEIR game plays them when your Humanoid changes
-- state (jump, land...). So we "play drums" by changing state on a tempo. Pitch is theirs, not ours.
--   J = jump hit   L = landing hit (slam down from a short hop; faster fall = louder)   . = rest
-- Each character is one step; two steps per beat, so 120 BPM = 4 steps a second.
local function ToggleSynth()
    local S = State.Features.Synth
    if S.On then S.On = false S.Gen += 1 Notify("SynthBlox stopped") return false end
    S.On = true
    S.Gen += 1
    local gen = S.Gen
    Notify(State.Features.Fly.Enabled and "SynthBlox ON (turn Fly off or hits won't land)" or "SynthBlox ON")
    task.spawn(function()
        local step, nextT = 0, tick()
        while State.Active and S.On and S.Gen == gen do
            RunService.Heartbeat:Wait()
            local interval = 30 / math.max(S.Bpm, 1) -- seconds per step (2 steps per beat)
            local now = tick()
            if now >= nextT then
                if now - nextT > 1 then nextT = now end -- fell far behind (tab paused?) - don't machine-gun to catch up
                nextT = nextT + interval
                local pat = S.Pattern
                if #pat == 0 then pat = "." end
                step = (step % #pat) + 1
                local c = pat:sub(step, step):upper()
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 and not State.Features.Fly.Enabled then
                    if c == "J" then
                        SynthJump(hum)
                        if S.StayPut then
                            task.defer(function() -- cancel the hop so you don't bounce away while drumming
                                if hrp.Parent then
                                    local v = hrp.AssemblyLinearVelocity
                                    hrp.AssemblyLinearVelocity = Vector3.new(v.X, math.min(v.Y, 0), v.Z)
                                end
                            end)
                        end
                    elseif c == "L" then
                        -- Landing volume scales with fall speed (~50 quiet .. ~100 loud): hop up a few studs,
                        -- enter freefall, then slam down at the chosen speed.
                        hum:ChangeState(Enum.HumanoidStateType.Freefall)
                        hrp.CFrame = hrp.CFrame + Vector3.new(0, 5, 0)
                        hrp.AssemblyLinearVelocity = Vector3.new(0, -S.Slam, 0)
                    end
                end
                if S.StepLabel then S.StepLabel.Text = ("step %d/%d  [%s]"):format(step, #pat, c) end
            end
        end
        if S.StepLabel then S.StepLabel.Text = "stopped" end
    end)
    return true
end

-- HEAR TEST: a slow, labelled run so your alt can tell you what it hears. 4 jump hits, then 4 quiet
-- landings, then 4 loud landings, 2 seconds apart (jumps: 3 real-jump hits, then 3 forced-state hits). Each hit is announced on your screen.
local function SoundTest()
    local S = State.Features.Synth
    if S.Testing then Notify("Sound test already running") return end
    local _, hrp0, hum0 = GetChar()
    if not (hrp0 and hum0) then Notify("No character") return end
    if State.Features.Fly.Enabled then Notify("Turn Fly off first") return end
    S.Testing = true
    task.spawn(function()
        local plan = {}
        for i = 1, 3 do plan[#plan + 1] = {"JUMP method A (real jump) " .. i .. "/3", "JA", 0} end
        for i = 1, 3 do plan[#plan + 1] = {"JUMP method B (forced state) " .. i .. "/3", "JB", 0} end
        for i = 1, 4 do plan[#plan + 1] = {"QUIET landing " .. i .. "/4", "L", 55} end
        for i = 1, 4 do plan[#plan + 1] = {"LOUD landing " .. i .. "/4", "L", 110} end
        Notify("Sound test starting - tell your alt to stand ~10 studs away")
        task.wait(3)
        for _, step in ipairs(plan) do
            if not State.Active then break end
            local _, hrp, hum = GetChar()
            if not (hrp and hum and hum.Health > 0) then break end
            Notify(step[1])
            if step[2] == "JA" then
                S.JumpPending = true
                EnsureJumpBind()
            elseif step[2] == "JB" then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            else
                hum:ChangeState(Enum.HumanoidStateType.Freefall)
                hrp.CFrame = hrp.CFrame + Vector3.new(0, 5, 0)
                hrp.AssemblyLinearVelocity = Vector3.new(0, -step[3], 0)
            end
            task.wait(2)
        end
        S.Testing = false
        Notify("Sound test done - what did your alt hear?")
    end)
end

-- PANIC: force every troll loop off at once. Each loop is Gen-guarded, so bumping the Gen (and clearing
-- the flags) makes them all exit on their next frame. A fast way to get back to normal if things pile up.
local function StopAll()
    local F = State.Features
    F.Telekinesis.On = false F.Telekinesis.Gen = F.Telekinesis.Gen + 1 F.Telekinesis.Grabbed = {} F.Telekinesis.Origins = {}
    F.Vehicle.On = false F.Vehicle.Gen = F.Vehicle.Gen + 1 F.Vehicle.Seat = nil
    F.VisualCombo.Running = false F.VisualCombo.Gen = F.VisualCombo.Gen + 1
    if F.Voice.On then
        F.Voice.On = false F.Voice.Gen = F.Voice.Gen + 1
        for _, rec in pairs(F.Voice.Analyzers) do if rec.analyzer then pcall(function() rec.analyzer:Destroy() end) end end
        F.Voice.Analyzers = {}
    end
    F.Troll.Juggling = nil F.Troll.JuggleGen = F.Troll.JuggleGen + 1
    F.Troll.Raining = false F.Troll.RainGen = F.Troll.RainGen + 1
    F.Reanim.Enabled = false F.Reanim.CorpseOn = false F.Reanim.PossessOn = false
    F.Reanim.Gen = F.Reanim.Gen + 1 F.Reanim.CorpseGen = F.Reanim.CorpseGen + 1 F.Reanim.PossessGen = F.Reanim.PossessGen + 1
    pcall(function() Features:ToggleFling(false) end)
    pcall(StopLockOn) pcall(StopLockEsp) pcall(StopTeamScan) pcall(StopVisuals) pcall(StopDodge) pcall(StopInvis)
    F.Spin.On = false F.Spin.Gen = F.Spin.Gen + 1
    F.Synth.On = false F.Synth.Gen = F.Synth.Gen + 1
    F.BlackHole.On = false F.BlackHole.Gen = F.BlackHole.Gen + 1
    F.Synth.JumpPending = false
    if F.Freecam and F.Freecam.Enabled and SetFreecam then pcall(SetFreecam, false) end -- give the camera back too
    Notify("Stopped all troll loops")
end

-- Freecam: detach the camera from your character so you can fly the view around and WATCH the chaos
-- (limbs raining, flings landing) even while you're dead/respawning. WASD + Q/E move, hold RMB to look.
function SetFreecam(on) -- assigns to the forward-declared local above (no new 'local' = no shadow)
    local F = State.Features.Freecam
    if on == F.Enabled then return end
    F.Enabled = on
    local UIS = UserInputService
    if on then
        F.Gen += 1
        local myGen = F.Gen
        local cam = workspace.CurrentCamera
        F.PrevType = cam.CameraType
        local cf = cam.CFrame
        local pos = cf.Position
        local look = cf.LookVector
        local yaw = math.atan2(-look.X, -look.Z)
        local pitch = math.asin(math.clamp(look.Y, -1, 1))
        task.spawn(function()
            while State.Active and F.Enabled and F.Gen == myGen do
                local dt = RunService.RenderStepped:Wait()
                local c = workspace.CurrentCamera
                if not c then break end
                if c.CameraType ~= Enum.CameraType.Scriptable then c.CameraType = Enum.CameraType.Scriptable end -- keep it scriptable through respawns
                local wp = F.WatchPlayer
                local wh = wp and wp.Character and wp.Character:FindFirstChild("HumanoidRootPart")
                if wh then
                    -- Locked spectate: stare at the player being rained on so you can see it actually land.
                    c.CFrame = CFrame.lookAt(wh.Position + Vector3.new(0, 12, 18), wh.Position)
                else
                    if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                        UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
                        local md = UIS:GetMouseDelta()
                        yaw = yaw - md.X * 0.003
                        pitch = math.clamp(pitch - md.Y * 0.003, -1.45, 1.45)
                    else
                        UIS.MouseBehavior = Enum.MouseBehavior.Default
                    end
                    local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
                    local speed = (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 150 or 55) * dt
                    local move = Vector3.zero
                    if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + rot.LookVector end
                    if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - rot.LookVector end
                    if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - rot.RightVector end
                    if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + rot.RightVector end
                    if UIS:IsKeyDown(Enum.KeyCode.E) then move = move + Vector3.new(0, 1, 0) end
                    if UIS:IsKeyDown(Enum.KeyCode.Q) then move = move - Vector3.new(0, 1, 0) end
                    pos = pos + move * speed
                    c.CFrame = CFrame.new(pos) * rot
                end
            end
            UIS.MouseBehavior = Enum.MouseBehavior.Default
            local c = workspace.CurrentCamera
            if c then c.CameraType = F.PrevType or Enum.CameraType.Custom end
        end)
        Notify("Freecam ON | WASD + Q/E move, hold RMB to look, Shift = fast")
    else
        local cam = workspace.CurrentCamera
        if cam then cam.CameraType = F.PrevType or Enum.CameraType.Custom end
        UIS.MouseBehavior = Enum.MouseBehavior.Default
        Notify("Freecam OFF")
    end
end

-- REMOTE FIRER: pick a remote, auto-detect its arguments from the game's own code, fire it yourself.
-- For testing YOUR OWN game's remotes - it shows which ones trust the client.
local RemoteFirer = {}
local REMOTE_CLASSES = {RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true}

-- Words in a remote's name that suggest it does something worth testing.
local INTERESTING = {
    "damage","kill","death","health","hp","heal","revive","respawn",
    "money","cash","coin","gold","gem","cred","token","buck","dollar","currency",
    "buy","purchase","shop","sell","trade","give","grant","gift","reward","claim","prize","redeem","promo","code",
    "admin","kick","ban","mute","mod","owner","command","cmd",
    "set","change","changeval","val","value","stat","data","save","update","add","remove",
    "speed","walk","run","sprint","jump","teleport","tp","fling","pos","cframe",
    "equip","unequip","tool","weapon","gun","sword","hit","attack","fire","shoot","swing","ability","skill",
    "spawn","unlock","upgrade","boost","level","xp","exp","rank","point","score","win","promote",
    "door","button","event","server","request","use","interact",
}

-- Score a remote: 2 = name looks powerful, 1 = your game's remote, 0 = Roblox's own built-in.
local function classifyRemote(entry)
    local inst = entry.inst
    local full = entry.name:lower()
    local nm = inst.Name:lower()
    if full:find("robloxreplicatedstorage", 1, true) or full:find("coregui", 1, true)
        or nm:find("^rbx") or nm:find("^default") or full:find("chatservice", 1, true)
        or nm == "messagesservice" or full:find("corescripts", 1, true) then
        return 0, "roblox"
    end
    for _, kw in ipairs(INTERESTING) do
        if nm:find(kw, 1, true) then return 2, kw end
    end
    return 1, "game"
end

-- List every remote in the game (normal tree + nil-parented hidden ones), scored and sorted so the
-- useful-looking ones come first. Each entry: {name, inst, score, tag, display}.
function RemoteFirer.Enumerate()
    local out, seen = {}, {}
    local function add(inst, hidden)
        if seen[inst] or not inst.Parent and not hidden then return end
        seen[inst] = true
        local ok, full = pcall(function() return inst:GetFullName() end)
        local name = (hidden and "(nil) " or "") .. ((ok and full) or inst.Name)
        table.insert(out, {name = name, inst = inst})
    end
    for _, inst in ipairs(game:GetDescendants()) do
        if REMOTE_CLASSES[inst.ClassName] then add(inst, false) end
    end
    if getnilinstances then
        local ok, nils = pcall(getnilinstances)
        if ok then
            for _, inst in ipairs(nils) do
                if REMOTE_CLASSES[inst.ClassName] then add(inst, true) end
            end
        end
    end
    for _, e in ipairs(out) do
        e.score, e.tag = classifyRemote(e)
        -- Mark the promising ones with a star and strip the long "game.ReplicatedStorage." prefix for readability.
        local short = e.name:gsub("^game%.", ""):gsub("^ReplicatedStorage%.", "RS.")
        e.display = (e.score == 2 and "* " or (e.score == 0 and "- " or "  ")) .. short
    end
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.name < b.name
    end)
    State.Features.RemoteFirer.Remotes = out
    return out
end

-- Split "a, b(1,2), 'x,y'" on TOP-LEVEL commas only (ignore commas inside quotes/parens/brackets).
local function splitArgs(s)
    local parts, depth, quote, buf = {}, 0, nil, ""
    for i = 1, #s do
        local c = s:sub(i, i)
        if quote then
            if c == quote then quote = nil end
            buf = buf .. c
        elseif c == '"' or c == "'" then quote = c buf = buf .. c
        elseif c == "(" or c == "{" or c == "[" then depth = depth + 1 buf = buf .. c
        elseif c == ")" or c == "}" or c == "]" then depth = depth - 1 buf = buf .. c
        elseif c == "," and depth == 0 then table.insert(parts, buf) buf = ""
        else buf = buf .. c end
    end
    if buf:match("%S") then table.insert(parts, buf) end
    return parts
end

-- Decompile client scripts, find where the game fires THIS remote, return the argument string it uses.
-- Cached per remote name. Returns argString (e.g. "1055299, spd") or nil, plus a note.
-- ===== Remote Spy =====================================================
-- The surest way to learn a remote's real arguments in ANY game is to watch the game fire it.
-- If the executor supports metamethod hooks (Xeno does; Solara does not), we hook __namecall and
-- log the real (remote, args) of every FireServer/InvokeServer the game makes. State lives in
-- getgenv so reloading the hub doesn't stack a second hook on top of the first.
do
    local genv = (getgenv and getgenv()) or _G
    genv.JudoSpy = genv.JudoSpy or {on = false, installed = false, log = {}}
    RemoteFirer.Spy = genv.JudoSpy
end

-- Format a captured arg list into an editable string, with real Instance paths and quoted strings.
local function spyFmt(packed)
    local parts = {}
    for i = 1, (packed.n or #packed) do
        local v = packed[i]
        local tv = typeof(v)
        if tv == "Instance" then
            local ok, full = pcall(function() return v:GetFullName() end)
            parts[i] = (ok and full) or v.Name
        elseif tv == "string" then parts[i] = string.format("%q", v)
        else parts[i] = tostring(v) end
    end
    return table.concat(parts, ", ")
end

function RemoteFirer.StartSpy()
    local Spy = RemoteFirer.Spy
    if Spy.on then return true, "spy already ON" end
    if not (hookmetamethod and getnamecallmethod and typeof) then
        return false, "needs a hook-capable executor (e.g. Xeno) - this one can't spy"
    end
    if not Spy.installed then
        local wrap = function(fn) return (newcclosure and newcclosure(fn)) or fn end
        local ok, err = pcall(function()
            Spy.old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
                if Spy.on then
                    -- Logging is wrapped so a logging error can NEVER block the game's real call.
                    pcall(function(...)
                        local m = getnamecallmethod()
                        if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
                            Spy.log[self] = {argStr = spyFmt(table.pack(...)), method = m}
                        end
                    end, ...)
                end
                return Spy.old(self, ...)
            end))
        end)
        if not ok or not Spy.old then return false, "hook failed: " .. tostring(err) end
        Spy.installed = true
    end
    Spy.on = true
    return true, "spy ON - play / move so the game fires its remotes"
end

function RemoteFirer.StopSpy()
    RemoteFirer.Spy.on = false
    return true, "spy OFF"
end

function RemoteFirer.SpyCount()
    local n = 0
    for _ in pairs(RemoteFirer.Spy.log) do n = n + 1 end
    return n
end

-- Dump a structured report of every remote (path, class, score, tag, best-known argument signature)
-- to a JSON file in the executor's workspace folder, so Claude can read it straight off disk and tell
-- you which remote is the lever - no squinting at the noisy Roblox client log. Lands at
-- <executor workspace>/judo-remotes.json (e.g. Downloads/workspace/judo-remotes.json for Solara).
function RemoteFirer.DumpToFile()
    if not writefile then return false, "this executor has no writefile - can't dump to a file" end
    local HttpService = game:GetService("HttpService")
    local list = State.Features.RemoteFirer.Remotes
    if not list or #list == 0 then RemoteFirer.Enumerate() list = State.Features.RemoteFirer.Remotes end
    local remotes = {}
    for _, e in ipairs(list) do
        local entry = {path = e.name, class = e.inst.ClassName, score = e.score, tag = e.tag}
        -- best-known args: a real spy capture first, else a decompiled signature for the promising ones
        local rec = RemoteFirer.Spy and RemoteFirer.Spy.log and RemoteFirer.Spy.log[e.inst]
        if rec then
            entry.args = rec.argStr
            entry.argsSource = "spy (real call)"
        elseif e.score == 2 then
            local ok, sig, note = pcall(RemoteFirer.DetectSignature, e.inst)
            if ok and sig then entry.args, entry.argsSource, entry.argsNote = sig, "decompiled", note
            elseif ok then entry.argsNote = note end
        end
        remotes[#remotes + 1] = entry
    end
    local okt, placeName = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name end)
    local report = {
        placeId = game.PlaceId,
        placeName = okt and placeName or nil,
        isYourTestGame = (game.PlaceId == 76267176182227),
        capturedAt = (pcall(os.time) and os.time()) or 0,
        remoteCount = #remotes,
        spyCaught = RemoteFirer.SpyCount(),
        note = "score 2 = name looks powerful, 1 = this game's remote, 0 = Roblox built-in",
        remotes = remotes,
    }
    local okj, json = pcall(function() return HttpService:JSONEncode(report) end)
    if not okj then return false, "JSON encode failed: " .. tostring(json) end
    local okw, err = pcall(writefile, "judo-remotes.json", json)
    if not okw then return false, "writefile failed: " .. tostring(err) end
    return true, "wrote judo-remotes.json (" .. #remotes .. " remotes, " .. RemoteFirer.SpyCount() .. " spy-caught)"
end

-- ===== Value Watcher =================================================
-- The no-hook way to learn what a remote does: snapshot your own readable state, fire the remote,
-- then see what moved. Works on ANY executor (Solara included) because it only READS values.
-- Watches Humanoid stats, leaderstats, and every Value object under you.
RemoteFirer.Watch = {base = nil}
local HUMANOID_PROPS = {"WalkSpeed", "JumpPower", "JumpHeight", "HipHeight", "MaxHealth", "Health", "MaxSlopeAngle"}

-- Flat {label = value} snapshot of readable, likely-meaningful state.
function RemoteFirer.Snapshot()
    local snap = {}
    local lp = Players.LocalPlayer
    local char = lp.Character
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if hum then
        for _, p in ipairs(HUMANOID_PROPS) do
            local ok, v = pcall(function() return hum[p] end)
            if ok and type(v) == "number" then snap["Humanoid." .. p] = v end
        end
    end
    -- Every Value object under the player (leaderstats, PlayerGui stats, Backpack, ...).
    for _, d in ipairs(lp:GetDescendants()) do
        if d:IsA("ValueBase") then
            local ok, v = pcall(function() return d.Value end)
            if ok and (type(v) == "number" or type(v) == "boolean" or type(v) == "string") then
                local ok2, full = pcall(function() return d:GetFullName() end)
                snap[(ok2 and full) or d.Name] = v
            end
        end
    end
    return snap
end

-- Compare the stored baseline to a fresh snapshot; returns sorted {label, from, to} for what changed.
function RemoteFirer.WatchDiff()
    local base = RemoteFirer.Watch.base
    if not base then return nil end
    local now, changes = RemoteFirer.Snapshot(), {}
    for k, v in pairs(now) do
        local b = base[k]
        if b ~= nil and b ~= v then table.insert(changes, {label = k, from = b, to = v}) end
    end
    table.sort(changes, function(a, b) return a.label < b.label end)
    return changes
end

-- Built-in dictionary: games reuse the same ~dozen concepts, so a changed value's NAME usually
-- tells you what it is in plain English. Lets the Watcher say "money" instead of "leaderstats.Cash".
local VALUE_MEANINGS = {
    {say = "MOVEMENT SPEED", kw = {"walkspeed", "speed", "sprint", "runspeed"}},
    {say = "jump power",     kw = {"jump"}},
    {say = "HEALTH",         kw = {"health", "hp", "hitpoint"}},
    {say = "MONEY",          kw = {"cash", "money", "coin", "gold", "gem", "buck", "dollar", "currency", "credit", "robux", "token", "wallet"}},
    {say = "progression",    kw = {"xp", "exp", "level", "rank", "prestige", "tier"}},
    {say = "stamina/energy", kw = {"stamina", "energy", "fuel", "oxygen", "breath", "mana"}},
    {say = "ammo",           kw = {"ammo", "bullet", "mag", "clip", "round"}},
    {say = "damage/power",   kw = {"damage", "dmg", "power", "strength", "attack", "force"}},
    {say = "score/kills",    kw = {"kill", "score", "point", "win", "streak", "trophy"}},
    {say = "defense",        kw = {"shield", "armor", "armour", "defense", "defence", "block"}},
    {say = "size/scale",     kw = {"size", "scale", "height", "mass"}},
}

-- Return a plain-English meaning for a value label, or nil if we don't recognise it.
function RemoteFirer.Describe(label)
    local l = label:lower()
    for _, m in ipairs(VALUE_MEANINGS) do
        for _, k in ipairs(m.kw) do
            if l:find(k, 1, true) then return m.say end
        end
    end
    return nil
end

-- Auto-discover levers: fire each remote with a probe value and watch what moves, building a map of
-- remote -> what it controls. This finds OP remotes by EFFECT, not by name, so it works on any game
-- (including stuff you just added). opts: {list, probe, shouldStop(), onProgress(i,total,name), onHit(rec)}.
function RemoteFirer.Discover(opts)
    local results = {}
    local list = opts.list or State.Features.RemoteFirer.Remotes
    local probe = opts.probe or "1000"
    for i, e in ipairs(list) do
        if opts.shouldStop and opts.shouldStop() then break end
        if opts.onProgress then opts.onProgress(i, #list, e.name) end
        local args = RemoteFirer.DetectSignature(e.inst)
        if args then
            local opStr = RemoteFirer.CleanArgs(args, probe, true)
            local packed = RemoteFirer.ParseArgs(opStr)
            local pre = RemoteFirer.Snapshot()
            pcall(RemoteFirer.Fire, e.inst, packed)
            -- Pre-check: look for ANY movement in the first few frames. Most remotes are duds, so this
            -- skips them in ~3 frames; only the ones that actually moved something get the full poll.
            local dev = {}
            local moved = false
            for _ = 1, 3 do
                RunService.Heartbeat:Wait()
                local now = RemoteFirer.Snapshot()
                for k, v in pairs(now) do
                    if pre[k] ~= nil and pre[k] ~= v then
                        moved = true
                        if not dev[k] then dev[k] = {from = pre[k], to = v} else dev[k].to = v end
                    end
                end
                if moved then break end
            end
            if moved then -- worth it: keep watching to capture the full extent of the change
                for _ = 1, 14 do
                    local now = RemoteFirer.Snapshot()
                    for k, v in pairs(now) do
                        if pre[k] ~= nil and pre[k] ~= v then
                            if not dev[k] then dev[k] = {from = pre[k], to = v} else dev[k].to = v end
                        end
                    end
                    RunService.Heartbeat:Wait()
                end
            end
            local changes = {}
            for k, d in pairs(dev) do
                table.insert(changes, {label = k, from = d.from, to = d.to, meaning = RemoteFirer.Describe(k)})
            end
            if #changes > 0 then
                table.sort(changes, function(a, b) return a.label < b.label end)
                -- carry inst + arg template so the UI can build a "named lever" row that re-fires it
                local rec = {remote = e.name, changes = changes, inst = e.inst, template = args}
                table.insert(results, rec)
                if opts.onHit then opts.onHit(rec) end
            end
        end
    end
    return results
end

function RemoteFirer.DetectSignature(remote)
    local cache = State.Features.RemoteFirer.SigCache
    local key = remote.Name
    -- A live capture from the spy beats decompiling: these are the real args the game just sent.
    local rec = RemoteFirer.Spy and RemoteFirer.Spy.log[remote]
    if rec then return rec.argStr, "LIVE from spy (" .. rec.method .. ")" end
    if cache[key] ~= nil then return cache[key].args, cache[key].note end
    if not (decompile and getscripts) then
        cache[key] = {args = nil, note = "executor can't decompile - type args by hand"}
        return nil, cache[key].note
    end
    local pattern = "[%w_]+:(FireServer)%s*%((.-)%)"
    local found, fromScript, scanned = nil, nil, 0
    for _, s in ipairs(getscripts()) do
        if scanned > 400 then break end
        local okc, src = pcall(decompile, s)
        if okc and type(src) == "string" and src:find(key, 1, true) then
            scanned = scanned + 1
            -- Prefer a call on the variable the remote's Name was assigned to; else any Fire/InvokeServer.
            for call in src:gmatch("[%w_]+:Fire[AS]?[a-zA-Z]*Server%s*%b()") do
                found = call:match("%((.*)%)")
                fromScript = s.Name
                break
            end
            if not found then
                for call in src:gmatch("[%w_]+:InvokeServer%s*%b()") do
                    found = call:match("%((.*)%)")
                    fromScript = s.Name
                    break
                end
            end
            if found then break end
        end
    end
    local note = found and ("from " .. tostring(fromScript)) or "no FireServer call found in client scripts"
    cache[key] = {args = found, note = note}
    return found, note
end

-- Decompilers lose real variable names and emit junk like p1, v3, u2, l_u_5, arg1.
-- Recognise those so we don't send them as literal text and so we can flag/replace them.
local function isPlaceholder(tok)
    tok = tok:gsub("^%s+", ""):gsub("%s+$", "")
    return tok:match("^[pvuartl]%d+$") ~= nil
        or tok:match("^arg%d+$") ~= nil
        or tok:match("^[lvu]_.+_%d+$") ~= nil
        or tok:match("^v_u_%d+$") ~= nil
end
RemoteFirer.IsPlaceholder = isPlaceholder

-- Turn one typed token into a real value. Keywords resolve to live objects.
local function resolveToken(tok)
    tok = tok:gsub("^%s+", ""):gsub("%s+$", "")
    local lower = tok:lower()
    local mouse = Players.LocalPlayer:GetMouse()
    if tok == "" or lower == "nil" then return nil, true end
    if lower == "true" then return true, true end
    if lower == "false" then return false, true end
    if lower == "me" then return Players.LocalPlayer, true end
    if lower == "mychar" then return Players.LocalPlayer.Character, true end
    if lower == "myhrp" then local _, hrp = GetChar() return hrp, true end
    if lower == "mousehit" or lower == "mouse" then return mouse.Hit, true end
    if lower == "mousepos" then return mouse.Hit and mouse.Hit.Position, true end -- nil-guard: Hit can be nil
    if lower == "mousetarget" then return mouse.Target, true end
    local num = tonumber(tok)
    if num then return num, true end
    local str = tok:match('^"(.*)"$') or tok:match("^'(.*)'$")
    if str then return str, true end
    -- @PlayerName -> that player ; @PlayerName.char -> their character
    local pn, suffix = tok:match("^@([%w_]+)(.*)$")
    if pn then
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name:lower() == pn:lower() or p.DisplayName:lower() == pn:lower() then
                return (suffix == ".char") and p.Character or p, true
            end
        end
        return nil, false, "no player '" .. pn .. "'"
    end
    -- Instance path: workspace.X.Y or game.Service.X
    if lower:match("^workspace") or lower:match("^game%.") or lower:match("^ws%.") then
        local node = game
        local path = tok:gsub("^ws%.", "workspace."):gsub("^workspace", "Workspace")
        local okp = pcall(function()
            for part in path:gmatch("[^%.]+") do
                if part == "Workspace" then node = workspace
                elseif part == "game" then node = game
                else node = node:FindFirstChild(part) end
            end
        end)
        if okp and node and node ~= game then return node, true end
        return nil, false, "couldn't resolve path '" .. tok .. "'"
    end
    -- Decompiler placeholder (p1, v3...) that the user never replaced: send nil, flag loudly.
    if isPlaceholder(tok) then return nil, false, "arg '" .. tok .. "' is a placeholder - type a real value" end
    -- Unknown bareword -> treat as a string, but flag it.
    return tok, true, "treated '" .. tok .. "' as text"
end

-- Parse the whole argument string into a packed table {n=count, ...}. Returns table, warnings.
function RemoteFirer.ParseArgs(s)
    s = s or ""
    if not s:match("%S") then return {n = 0}, {} end
    local parts = splitArgs(s)
    local packed = {n = #parts}
    local warns = {}
    for i, raw in ipairs(parts) do
        local val, ok, msg = resolveToken(raw)
        packed[i] = val
        if msg then table.insert(warns, msg) end
        if ok == false then table.insert(warns, "arg " .. i .. ": " .. (msg or "bad value")) end
    end
    return packed, warns
end

-- Replace decompiler placeholder tokens (p1, v3...) with `fill` (default "0"), keeping real literals
-- like the key `1055299` exactly. So the box is editable/fireable, and Auto OP can blast the payload
-- slots with a huge value while leaving keys/flags intact. Returns string, number of slots replaced.
-- opMode=false (pre-fill): only replace decompiler placeholders, keep real literals.
-- opMode=true  (Auto OP): also blast SMALL numbers (likely payloads), but keep big "key-like"
--   numbers such as 1055299 - those are usually the password/flag the server checks.
function RemoteFirer.CleanArgs(raw, fill, opMode)
    fill = fill or "0"
    local parts = splitArgs(raw)
    local n = 0
    for i, tok in ipairs(parts) do
        local t = tok:gsub("^%s+", ""):gsub("%s+$", "")
        if isPlaceholder(t) then
            parts[i] = fill n = n + 1
        elseif opMode and tonumber(t) and math.abs(tonumber(t)) < 100000 then
            parts[i] = fill n = n + 1
        else
            parts[i] = t
        end
    end
    return table.concat(parts, ", "), n
end

-- Fire the remote with the parsed args. Returns ok, resultOrError.
function RemoteFirer.Fire(remote, packed)
    if not remote or not remote.Parent and not getnilinstances then return false, "remote is gone" end
    local args = {table.unpack(packed, 1, packed.n)}
    if remote:IsA("RemoteFunction") then
        return pcall(function() return remote:InvokeServer(table.unpack(args, 1, packed.n)) end)
    else
        return pcall(function() remote:FireServer(table.unpack(args, 1, packed.n)) return "fired" end)
    end
end
