-- ===== PROJECTILE DODGE =====
-- Watches for fast-moving parts (bullets, arrows, thrown objects) that are on course to hit you, works out
-- where each one will pass you, and sidesteps away from that line just before it arrives. A dash or a short
-- blink moves your real character, so everyone sees you dodge. Instant-hit (raycast) guns leave no projectile, so they are
-- read from the evidence they leave (tracer beams / thin neon parts, fire sounds, muzzle flashes) - see DodgeX. Own game / friends only.
-- SAFE UNSTICK (own character; the move replicates): after any temporary noclip, check whether the body is inside
-- solid geometry and, if so, lift it out (or send it to a fallback spot) BEFORE collisions come back on, so turning
-- noclip off can never trap you in a wall or drop you through the floor. Used by the dodge; reusable by anything below.
-- SESSION LOG (client-side, only you see it): short timestamped lines appended to the same buffer Notify() uses
-- (State.LogLines, max 200). Read it with State.SessionAPI.Dump(n) or copy it to the clipboard with State.SessionAPI.Copy().
local function SessionNote(msg)
    pcall(function()
        local L = State.LogLines
        if not L then L = {} State.LogLines = L end
        L[#L + 1] = ("[%s] %s"):format(os.date("%H:%M:%S"), tostring(msg))
        while #L > 200 do table.remove(L, 1) end
    end)
end
State.SessionAPI = {
    Note = SessionNote,
    Dump = function(n)
        local L, out = State.LogLines or {}, {}
        for i = math.max(1, #L - (n or 30) + 1), #L do out[#out + 1] = L[i] end
        return out
    end,
    Copy = function()
        if not setclipboard then return false, "this executor has no setclipboard" end
        local ok, err = pcall(setclipboard, table.concat(State.LogLines or {}, "\n"))
        return ok, ok and ("copied " .. #(State.LogLines or {}) .. " log lines") or tostring(err)
    end,
}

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
    if State.SNCNote then State.SNCNote(1.5) end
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
    -- hub unloading: the trainer's fake shots must not outlive it (a plain "dodge off" leaves the trainer running as a baseline)
    if not State.Active and State.DodgeTrainerStop then pcall(State.DodgeTrainerStop) end
end

-- INVISIBILITY (void-hide): your REAL character is moved far under the map and anchored there, where nobody
-- can see it, while a see-through copy of you stays above ground and becomes the character you control (the copy
-- only exists on your screen). Other players see your body vanish. Limits: while hidden you can't use tools or
-- interact with game objects through the copy, and some games react to a body under the map.
local function StopInvis()
    local I = State.Features.Invis
    I.WGen = (I.WGen or 0) + 1 -- cancels any pending "hide again after respawn"
    if not I.On then return end
    I.On = false
    I.Gen += 1
    SessionNote("invisibility OFF")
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
        rh.AssemblyAngularVelocity = Vector3.zero
        local sn = State.SafeNet
        SafeUnstick(real, rh, sn and sn.Last) -- never reappear inside a wall (falls back to the last safe ground)
    end
    if alive and (lp.Character == ghost or lp.Character == nil) then lp.Character = real end
    local cam = workspace.CurrentCamera
    if cam and alive and rhum then
        cam.CameraSubject = rhum
        if cam.CameraType ~= Enum.CameraType.Custom and cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
    end
    if ghost then
        pcall(function() -- a tool equipped onto the copy is the REAL tool object: send it home or it would be destroyed with the copy
            local bp = lp:FindFirstChildOfClass("Backpack")
            for _, ch in ipairs(ghost:GetChildren()) do
                if ch:IsA("Tool") and bp then ch.Parent = bp end
            end
        end)
        pcall(function() ghost:Destroy() end)
    end
    if alive and I.Tool and I.Tool.Parent and rhum then pcall(function() rhum:EquipTool(I.Tool) end) end -- hand the tool back
    I.Tool = nil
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

-- Who sees what: the REAL body being parked under the map, anchored, and a held tool going back to your backpack are
-- seen by EVERYONE (you vanish). The see-through copy, the camera and the animation restart exist only on YOUR screen.
-- Nameplates and chat bubbles hang off the real head, so they are under the map too (the player list still shows you).
local function ToggleInvis()
    local I = State.Features.Invis
    if I.On then StopInvis() Notify("Invisibility OFF") return false end
    if I.UnequipTools == nil then I.UnequipTools = true end -- put a held tool back in the backpack while hidden
    if I.FollowTeleport == nil then I.FollowTeleport = true end -- if the game teleports your real body, the copy follows
    if I.KeepOnRespawn == nil then I.KeepOnRespawn = false end -- hide again automatically after you respawn
    if I.ResetOnGhostDeath == nil then I.ResetOnGhostDeath = true end -- Reset pressed while hidden kills only the copy: also reset the real body so you respawn
    local lp = Players.LocalPlayer
    local real = lp.Character
    local rh = real and real:FindFirstChild("HumanoidRootPart")
    local rhum = real and real:FindFirstChildOfClass("Humanoid")
    if not (rh and rhum and rhum.Health > 0) then Notify("No character") return false end
    if rhum.SeatPart or rhum.Sit then Notify("Get out of the seat / vehicle first (hiding would drag it under the map)") return false end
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
    pcall(function() gh.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end)
    ghost.Parent = workspace
    ghrp.CFrame = rh.CFrame

    I.Tool = nil
    if I.UnequipTools then
        local held = real:FindFirstChildOfClass("Tool")
        if held then I.Tool = held pcall(function() rhum:UnequipTools() end) end
    end
    local hideY = workspace.FallenPartsDestroyHeight + 40
    if hideY ~= hideY or hideY < -5000 then hideY = -400 end
    I.On = true
    I.Gen += 1
    I.WGen = (I.WGen or 0) + 1
    I.Since, I.Follows = tick(), 0
    local gen = I.Gen
    I.Real, I.Ghost = real, ghost
    rh.Anchored = true
    rh.CFrame = CFrame.new(rh.Position.X, hideY, rh.Position.Z)
    lp.Character = ghost
    local cam = workspace.CurrentCamera
    if cam then cam.CameraSubject = gh end
    local lastGood = ghrp.Position
    -- restart the copy's Animate script after the character swap so walk/jump animations bind to the copy's Humanoid
    task.defer(function()
        local an = ghost:FindFirstChild("Animate")
        if an and an:IsA("LocalScript") then
            an.Disabled = true
            task.wait()
            if an.Parent then an.Disabled = false end
        end
    end)
    SessionNote("invisibility ON")
    Notify("Invisible - your REAL body is hidden under the map (others see you vanish); the see-through copy is only on your screen")

    task.spawn(function()
        local lastTp = 0
        while State.Active and I.On and I.Gen == gen do
            task.wait(0.1)
            cam = workspace.CurrentCamera -- the game can swap cameras; always use the live one
            local cc = lp.Character
            local lost = not real.Parent or rhum.Health <= 0 or not ghost.Parent or gh.Health <= 0 or not ghrp.Parent
            if not lost and cc ~= ghost and cc ~= real and cc ~= nil then lost = true end -- a new character spawned
            if lost then
                if I.Gen == gen then
                    local ghostDied = gh.Health <= 0 and real.Parent ~= nil and rhum.Health > 0
                    StopInvis()
                    if ghostDied and I.ResetOnGhostDeath ~= false then
                        pcall(function() rhum.Health = 0 end) -- you pressed Reset on the copy: reset the real body too
                        Notify("Reset while hidden: respawning")
                    end
                    I.Status = "visible (invisibility ended)"
                    if I.StatusLabel then pcall(function() I.StatusLabel.Text = I.Status end) end
                    Notify("Invisibility ended")
                    if I.KeepOnRespawn and State.Active and tick() - (I.LastRehide or 0) > 5 then
                        local wg = I.WGen
                        task.spawn(function()
                            local ch = lp.Character
                            local h0 = ch and ch:FindFirstChildOfClass("Humanoid")
                            -- body still alive (only the copy was lost)? hide again right away; otherwise wait for the respawn
                            if not (ch and ch.Parent and h0 and h0.Health > 0) then ch = lp.CharacterAdded:Wait() end
                            if not (State.Active and I.WGen == wg and not I.On and I.KeepOnRespawn) then return end
                            ch:WaitForChild("HumanoidRootPart", 10)
                            task.wait(1.5)
                            if State.Active and I.WGen == wg and not I.On and I.KeepOnRespawn then
                                I.LastRehide = tick()
                                I.Rehides = (I.Rehides or 0) + 1
                                ToggleInvis()
                            end
                        end)
                    end
                end
                break
            end
            if cc ~= ghost then lp.Character = ghost end
            if cam and cam.CameraSubject ~= gh then cam.CameraSubject = gh end
            if tick() - (I.StatusT or 0) > 0.5 then -- status line (only you see it): what the hide is doing right now
                I.StatusT = tick()
                I.Status = ("HIDDEN %ds | body %d studs under map | tool %s | %d teleport follows | %d auto re-hides%s"):format(math.floor(tick() - (I.Since or tick())), math.floor((ghrp.Position.Y - rh.Position.Y) + 0.5), I.Tool and (I.Tool.Parent and I.Tool.Name .. " (backpack)" or "lost") or "none held", I.Follows or 0, I.Rehides or 0, I.KeepOnRespawn and " | auto re-hide ON" or "")
                if I.StatusLabel then pcall(function() I.StatusLabel.Text = I.Status end) end
            end
            if I.UnequipTools ~= false then -- a tool equipped while hidden would be destroyed with the copy (or fire from under the map)
                if ghost:FindFirstChildOfClass("Tool") then pcall(function() gh:UnequipTools() end) end
                local rt = real:FindFirstChildOfClass("Tool")
                if rt then I.Tool = I.Tool or rt pcall(function() rhum:UnequipTools() end) end
            end
            -- keep the copy matching the real humanoid movement stats (sprint scripts, speed pads) so it feels like you
            pcall(function()
                if gh.WalkSpeed ~= rhum.WalkSpeed then gh.WalkSpeed = rhum.WalkSpeed end
                if gh.UseJumpPower and gh.JumpPower ~= rhum.JumpPower then gh.JumpPower = rhum.JumpPower end
                if not gh.UseJumpPower and gh.JumpHeight ~= rhum.JumpHeight then gh.JumpHeight = rhum.JumpHeight end
            end)
            if ghrp.Position.Y < workspace.FallenPartsDestroyHeight + 30 then ghrp.CFrame = CFrame.new(lastGood + Vector3.new(0, 5, 0)) ghrp.AssemblyLinearVelocity = Vector3.zero else lastGood = ghrp.Position end -- the copy fell out of the world
            if rh.Parent then
                local now = tick()
                if I.FollowTeleport ~= false and math.abs(rh.Position.Y - hideY) > 25 and now - lastTp > 1 then
                    -- the game moved your real body (round start, checkpoint, admin teleport): bring the copy along
                    lastTp = now
                    I.Follows = (I.Follows or 0) + 1
                    ghrp.CFrame = rh.CFrame + Vector3.new(0, 3, 0)
                    ghrp.AssemblyLinearVelocity = Vector3.zero
                    lastGood = ghrp.Position
                    Notify("Invisibility: followed a teleport")
                end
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

-- ===== DODGE EXTRAS: hazards, instant-hit evidence, projectile learning, replay =====
-- Who sees what: a dodge itself moves your REAL character, so everyone sees it. Everything in this block only READS the
-- world on your machine (event listeners, the learning table, the replay log, optional Drawing lines): other players
-- never see any of it.
local DodgeX = {}
do
    local HAZ_WORDS = {"lava", "kill", "death", "acid", "spike", "toxic", "hazard", "damage", "void", "magma", "deadly", "poison", "laser", "trap"}
    local FLASH_WORDS = {"muzzle", "flash", "fire", "shoot", "shot", "tracer", "bang", "blast"}
    local WORLD_SHOT_WORDS = {"shoot", "shot", "gunshot", "bang", "blast", "bullet", "laser"}
    local TRACER_NAMES = {"tracer", "bullet", "shot", "laser", "trail"}
    local hazCache = setmetatable({}, {__mode = "k"})
    DodgeX.PartClass = {Part = true, MeshPart = true, UnionOperation = true}
    DodgeX.EvtClass = {Beam = true, Sound = true, PointLight = true, SpotLight = true, ParticleEmitter = true, Part = true, MeshPart = true, UnionOperation = true}
    DodgeX.Generic = {Part = true, MeshPart = true, UnionOperation = true, Handle = true, Baseplate = true, Terrain = true, Union = true, Wedge = true, WedgePart = true}
    DodgeX.NoInfo = {gun = true, sounds = {}, flashes = {}}
    DodgeX.Ray = RaycastParams.new()
    DodgeX.Ray.FilterType = Enum.RaycastFilterType.Exclude
    local HOT_SOUND_WORDS = {"fire", "shoot", "shot", "gun", "bang", "blast", "muzzle"} -- (no "attack"/"flash": melee swings are not gunshots)
    -- Self-check ring buffer: what the detectors saw in the last 10 s (own machine only, nothing is sent or faked).
    DodgeX.Diag = {t = {}, k = {}, i = 0, scans = 0, scanT = 0, parts = 0, fast = 0}
    function DodgeX.Note(kind)
        local G = DodgeX.Diag
        local i = (G.i % 600) + 1
        G.i = i
        G.t[i] = tick()
        G.k[i] = kind
    end
    function DodgeX.Counts(window)
        local G, now, out = DodgeX.Diag, tick(), {}
        for i = 1, 600 do
            local t = G.t[i]
            if t and now - t <= window then out[G.k[i]] = (out[G.k[i]] or 0) + 1 end
        end
        return out
    end

    -- true when a surface is something you must never land on (lava material, kill-brick style names, damage attributes)
    function DodgeX.Hazard(inst)
        if not inst then return false end
        local c = hazCache[inst]
        if c ~= nil then return c end
        local bad = false
        pcall(function()
            if inst:IsA("BasePart") and inst.Material == Enum.Material.CrackedLava then bad = true
            elseif hasWord(inst.Name, HAZ_WORDS) then bad = true
            else
                local par = inst.Parent
                if par and par ~= workspace and hasWord(par.Name, HAZ_WORDS) then bad = true
                elseif inst:GetAttribute("Damage") or inst:GetAttribute("Kill") or inst:GetAttribute("Lava") or inst:GetAttribute("Deadly") then bad = true end
            end
        end)
        hazCache[inst] = bad
        return bad
    end

    -- in-code defaults for every setting this round added (none of them need a UI to work)
    function DodgeX.Defaults(D)
        if D.Hitscan == nil then D.Hitscan = true end -- listen for tracers / fire sounds / muzzle flashes (instant-hit guns)
        if D.Adaptive == nil then D.Adaptive = true end -- learn how early to dodge from whether you got hit
        if D.AvoidHazards == nil then D.AvoidHazards = true end -- never dodge onto lava / kill bricks
        if D.PingComp == nil then D.PingComp = true end -- react a little earlier by your network ping
        if D.Learning == nil then D.Learning = true end -- remember projectile types (name -> speed / direction)
        if D.DrawDebug == nil then D.DrawDebug = false end -- draw red lines to incoming parts (only you see them)
        D.SoundRange = D.SoundRange or 180 -- studs; how far away a gunshot sound / flash counts
        D.ReplayMax = D.ReplayMax or 40 -- replay log entries kept (10..100)
        D.MaxParts = D.MaxParts or 500 -- most parts looked at per scan (150..1500); brand-new parts are always tracked even past this cap
        if D.IgnoreFalling == nil then D.IgnoreFalling = true end -- ignore parts falling almost straight down below 160 st/s (rain, leaves, debris)
        if D.PauseOnChaos == nil then D.PauseOnChaos = true end -- no projectile dodge while YOUR black hole / telekinesis / limb rain is flinging parts around you
        D.AdaptH = D.AdaptH or 0 -- learned extra reaction time in seconds (0..0.35); runtime value
        D.Misses = D.Misses or 0
        D.Learned = D.Learned or {}
        D.Replay = D.Replay or {}
    end

    function DodgeX.SegDist(a, b, p)
        local ab = b - a
        local l2 = ab:Dot(ab)
        if l2 < 1e-6 then return (p - a).Magnitude end
        local t = math.clamp((p - a):Dot(ab) / l2, 0, 1)
        return (a + ab * t - p).Magnitude
    end

    function DodgeX.NearestPlayer(pos, maxd, lp)
        local best, bd = nil, maxd
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp then
                local ch = pl.Character
                local hr = ch and ch:FindFirstChild("HumanoidRootPart")
                if hr then
                    local d = (hr.Position - pos).Magnitude
                    if d < bd then best, bd = pl, d end
                end
            end
        end
        return best, bd
    end

    -- where a sound / light / emitter sits in the world, and which player it belongs to
    function DodgeX.SourceOf(d)
        local par = d.Parent
        local pp
        if par then
            if par:IsA("BasePart") then pp = par.Position elseif par:IsA("Attachment") then pp = par.WorldPosition end
        end
        local m = d:FindFirstAncestorOfClass("Model")
        local pl = m and Players:GetPlayerFromCharacter(m)
        if not pp and m then
            local hr = m:FindFirstChild("HumanoidRootPart")
            pp = hr and hr.Position
        end
        return pp, pl
    end

    -- Turn the queued "something new appeared" events into evidence. Tracer lines (Beams or thin long parts) that pass
    -- through you give an exact shot line; fire sounds and muzzle flashes mark the owner as "hot" (firing right now).
    -- Returns the nearest line threat (or nil) and a list of events to look at again next scan (a Sound may not be
    -- playing yet in the frame it is created). NOTE: a tracer only appears AFTER an instant-hit shot has landed, so
    -- this protects you from the NEXT shots of a burst or auto-fire, not from the first one.
    function DodgeX.Process(D, q, n, me, now, hot, char, lp)
        local best
        local retry = {}
        DodgeX.Ray.FilterDescendantsInstances = {char}
        for i = 1, n do
            local e = q[i]
            q[i] = nil
            local d = e[1]
            if d.Parent and not d:IsDescendantOf(char) then
                pcall(function()
                    local cn = d.ClassName
                    local a, b
                    local needPlayer = false
                    if cn == "Beam" then
                        local a0, a1 = d.Attachment0, d.Attachment1
                        if a0 and a1 then
                            a, b = a0.WorldPosition, a1.WorldPosition
                            needPlayer = not hasWord(d.Name, TRACER_NAMES)
                        end
                    elseif DodgeX.PartClass[cn] then
                        local s = d.Size
                        local mx = math.max(s.X, s.Y, s.Z)
                        local mn = math.min(s.X, s.Y, s.Z)
                        if mx >= 6 and mn <= 0.8 and not d.CanCollide and now - e[2] < 1 then
                            local cf = d.CFrame
                            local axis = (s.Z == mx) and cf.LookVector or ((s.X == mx) and cf.RightVector or cf.UpVector)
                            a, b = d.Position - axis * (mx / 2), d.Position + axis * (mx / 2)
                            needPlayer = true
                        end
                    elseif cn == "Sound" then
                        if d.Looped then return end
                        if not d.IsPlaying then
                            if e[3] < 4 then e[3] += 1 retry[#retry + 1] = e end
                            return
                        end
                        local pp, pl = DodgeX.SourceOf(d)
                        if not pp or pl == lp then return end
                        local dist = (pp - me).Magnitude
                        if dist > D.SoundRange then return end
                        DodgeX.Note("sound")
                        if pl then
                            if hasWord(d.Name, HOT_SOUND_WORDS) and not (D.SmartTeam and LockSameTeam(pl)) then hot[pl] = now DodgeX.Note("hot") end
                        elseif D.WorldSounds ~= false and dist >= 8 and dist <= 120 and hasWord(d.Name, WORLD_SHOT_WORDS) and not workspace:Raycast(pp, me - pp, DodgeX.Ray) then
                            local th = {dist = dist, look = (me - pp).Unit, from = pp, hot = true, name = "sound source (" .. d.Name .. ")"}
                            if not best or dist < best.dist then best = th end
                        end
                        return
                    else -- PointLight / SpotLight / ParticleEmitter: a muzzle flash
                        if (cn == "ParticleEmitter" or d.Enabled) and hasWord(d.Name, FLASH_WORDS) then
                            local pp, pl = DodgeX.SourceOf(d)
                            DodgeX.Note("flash")
                            if pp and pl and pl ~= lp and (pp - me).Magnitude <= D.SoundRange and not (D.SmartTeam and LockSameTeam(pl)) then hot[pl] = now DodgeX.Note("hot") end
                        end
                        return
                    end
                    if not a or (b - a).Magnitude < 6 then return end
                    DodgeX.Note((cn == "Beam") and "beam" or "thinpart")
                    if DodgeX.SegDist(a, b, me) > D.HitRadius + 2.5 then return end
                    local pa, da = DodgeX.NearestPlayer(a, 14, lp)
                    local pb, db = DodgeX.NearestPlayer(b, 14, lp)
                    local pl, origin, target
                    if pa and (not pb or da <= db) then pl, origin, target = pa, a, b
                    elseif pb then pl, origin, target = pb, b, a end
                    if not pl then
                        if needPlayer then return end
                        if (a - me).Magnitude >= (b - me).Magnitude then origin, target = a, b else origin, target = b, a end
                    end
                    local dir = target - origin
                    if dir.Magnitude < 0.1 then return end
                    if (origin - me).Magnitude < (pl and 5 or 12) then return end -- starts at/near YOU: your own shot, not a threat
                    if pl and D.SmartTeam and LockSameTeam(pl) then return end
                    DodgeX.Note("tracer")
                    if pl then hot[pl] = now end
                    local th = {dist = (me - origin).Magnitude, look = dir.Unit, from = origin, hot = true, name = (pl and pl.Name or "unknown") .. " tracer"}
                    if not best or th.dist < best.dist then best = th end
                end)
            end
        end
        return best, retry
    end

    -- projectile type learning: "Name|Class" -> running average speed and how well its flight lines up with its LookVector
    function DodgeX.Learn(learned, part, v)
        local key = part.Name .. "|" .. part.ClassName
        local L = learned[key]
        if not L then
            if (learned[0] or 0) >= 48 then return end
            learned[0] = (learned[0] or 0) + 1
            L = {n = 0, speed = v.Magnitude, look = 0}
            learned[key] = L
        end
        L.n += 1
        L.speed = L.speed * 0.8 + v.Magnitude * 0.2
        L.look = L.look * 0.8 + v.Unit:Dot(part.CFrame.LookVector) * 0.2
        return key
    end

    function DodgeX.Record(D, kind, src, tti, dirv)
        local e = {t = tick(), kind = kind, src = src, tti = tti, dir = dirv and ("%.0f deg"):format(math.deg(math.atan2(dirv.X, dirv.Z))) or "hop", result = "pending"}
        local R = D.Replay
        SessionNote(("dodge %s from %s (tti %.2fs)"):format(kind, tostring(src or "?"), tti or 0))
        R[#R + 1] = e
        local cap = math.clamp(D.ReplayMax or 40, 10, 100)
        while #R > cap do table.remove(R, 1) end
        return e
    end

    function DodgeX.ReplayLines()
        local D = State.Features.Dodge
        local R = D.Replay
        if not R or #R == 0 then return {"replay is empty - dodge something first"} end
        local out = {}
        local now = tick()
        for i = #R, 1, -1 do
            local e = R[i]
            out[#out + 1] = ("%5.1fs ago | %-6s | %-24s | tti %.2fs | dir %s | %s"):format(now - e.t, e.kind, tostring(e.src or "?"):sub(1, 24), e.tti or 0, e.dir or "-", e.result or "?")
        end
        out[#out + 1] = ("misses %d | learned reaction bonus +%.2fs"):format(D.Misses or 0, D.AdaptH or 0)
        return out
    end

    function DodgeX.LearnedLines()
        local D = State.Features.Dodge
        local out = {}
        for k, L in pairs(D.Learned or {}) do
            if type(k) == "string" then out[#out + 1] = ("%s: seen %d, ~%.0f st/s, flies along look %.2f"):format(k, L.n, L.speed, L.look) end
        end
        table.sort(out)
        if #out == 0 then out[1] = "nothing learned yet" end
        return out
    end
end
local function DodgeReplayReport()
    local lines = DodgeX.ReplayLines()
    for _, l in ipairs(lines) do print("[Judo Hub] replay: " .. l) end
    return lines
end
-- DODGE SELF-CHECK (safe "test mode": nothing is spawned or faked - it only reports what the detectors have SEEN).
-- Shows whether each detector is armed and how many candidate beams / sounds / flashes / thin parts / fast parts were seen
-- in the last 10 seconds, so you can tell the dodge is alive. Fire a real gun in your own game to see the counters move.
-- Only you see this (printed + toast); nothing is sent to anyone.
local function DodgeSelfCheck()
    local D = State.Features.Dodge
    local G = DodgeX.Diag
    local now = tick()
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    local alive = D.On and G.gen == D.Gen and G.scanT > 0 and now - G.scanT < 1
    add(("dodge: %s | scan loop %s | listener %s | scans %d"):format(D.On and "ON" or "OFF", alive and "alive" or (D.On and "STALLED (no character?)" or "idle"), (G.conn and G.conn.Connected and D.On) and "connected" or "not connected", G.scans or 0))
    add(("armed: projectile scan %s | instant-hit watch %s | smart aim %s | hazard avoid %s | adaptive %s | learning %s"):format(D.On and "yes" or "no", (D.On and D.Hitscan ~= false) and "yes" or "no", D.Smart and "yes" or "no", D.AvoidHazards ~= false and "yes" or "no", D.Adaptive ~= false and "yes" or "no", D.Learning ~= false and "yes" or "no"))
    local c = DodgeX.Counts(10)
    add(("last 10s: beams %d | thin parts %d | fire-sounds heard %d | flashes %d | tracer hits on you %d | fast-part moments %d | players hot %d"):format(c.beam or 0, c.thinpart or 0, c.sound or 0, c.flash or 0, c.tracer or 0, c.fast or 0, c.hot or 0))
    add(("parts around you: %d (range %d) | fast right now: %d | dodges %d | misses %d | reaction +%.2fs"):format(G.parts or 0, D.Range or 0, G.fast or 0, D.Count or 0, D.Misses or 0, D.AdaptH or 0))
    if D.On and (G.scans or 0) > 50 and (c.sound or 0) + (c.beam or 0) + (c.flash or 0) + (c.fast or 0) == 0 then add("nothing seen yet: normal in a quiet spot - fire/throw something to test") end
    for _, l in ipairs(lines) do print("[Judo Hub] dodge check: " .. l) end
    Notify(("Dodge check: %s | beams %d sounds %d flashes %d fast %d (10s)"):format(alive and "alive" or (D.On and "STALLED" or "off"), c.beam or 0, c.sound or 0, c.flash or 0, c.fast or 0))
    return lines
end
State.DodgeAPI = {
    SelfCheck = DodgeSelfCheck,
    Replay = DodgeReplayReport,
    Learned = function() return DodgeX.LearnedLines() end,
    Clear = function() local D = State.Features.Dodge D.Replay = {} D.Learned = {} D.AdaptH = 0 D.Misses = 0 end,
}
pcall(DodgeX.Defaults, State.Features.Dodge) -- so a UI can read / save the new settings before the first toggle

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

-- How far below `pos` the ground is (nil = void / nothing below within 60 studs), plus whether that ground is a hazard
-- (lava / kill brick). Used so a dodge never walks or blinks off an edge or onto lava.
local function DodgeGround(pos, rayParams)
    local r = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), rayParams)
    if not r then return nil, false end
    local haz = r.Material == Enum.Material.CrackedLava or DodgeX.Hazard(r.Instance)
    return pos.Y - r.Position.Y, haz
end

local DODGE_LEVELS = {"1 - Real movement", "2 - Noclip + high jump", "3 - All out"}
-- Level 1: ordinary movement only (slide or small hop, stops at walls).  Level 2: also slips through walls for a
-- moment and springs higher than a normal jump.  Level 3: everything at once, bigger and less predictable.
-- Direction choice: 8 candidate directions are scored against EVERY tracked threat (D.Threats, each {away, w}),
-- walls (raycast), ledges and void (ground raycast at the landing spot). Reaction scales with D.TTI (time to impact):
-- very short = instant blink, long = a real run-up slide. Everything here moves the REAL character, so others see it.
local function DodgeMove(D, char, hrp, hum, v, c, rayParams)
    local lvl = math.clamp(math.floor(tonumber(D.Level) or 1), 1, 3)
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
        local drop, haz = DodgeGround(pos + d * reach, rayParams)
        if not drop then s -= 30 elseif drop > 16 then s -= 8 end
        if haz and D.AvoidHazards ~= false then s -= 40 end -- never land on lava / kill bricks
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
            local g, hz = DodgeGround(pos + dirv * d, rayParams)
            if g and g <= 16 and not (hz and D.AvoidHazards ~= false) then break end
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
    return dirv
end

local function ToggleDodge()
    local D = State.Features.Dodge
    if D.On then StopDodge() Notify("Projectile dodge off") return false end
    DodgeX.Defaults(D)
    D.On = true
    D.Gen += 1
    local gen = D.Gen
    local lp = Players.LocalPlayer
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.MaxParts = 400
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local last = {} -- part -> {pos, t, pv, a} from the previous scan, so CFrame-driven bullets (no physics velocity) still get a speed
    local lastDodge, lastSmart = 0, 0
    local burst = {}
    local aimSince = setmetatable({}, {__mode = "k"}) -- player -> when they started pointing at me (weak: leavers vanish)
    local hot = setmetatable({}, {__mode = "k"}) -- player -> when a fire sound / flash / tracer last pointed at them
    local born = setmetatable({}, {__mode = "k"}) -- part -> when it appeared (so brand-new parts get first-frame prediction)
    local charCache = setmetatable({}, {__mode = "k"}) -- part -> {parent, belongsToHumanoidModel}
    local queue, qn = {}, 0 -- new instances waiting to be checked as tracers / fire sounds / flashes
    local conns, dbg = {}, {}
    local skipBig = setmetatable({}, {__mode = "k"}) -- anchored parts bigger than D.MaxSize (floors, walls): classified once
    local fresh, fn = {}, 0 -- parts that appeared in the last few seconds: still tracked when a crowded scan hits the part cap
    local pending, okRun, lastHp, ping, pingT, warned = nil, 0, nil, 0, 0, false
    -- cheap on purpose: one table lookup per new instance; only candidates (big thin parts, beams, sounds, lights) are queued
    local c1 = workspace.DescendantAdded:Connect(function(d)
        if D.Gen ~= gen then return end -- an older run's listener that has not been disconnected yet
        local cn = d.ClassName
        if DodgeX.EvtClass[cn] then
            local t = tick()
            if DodgeX.PartClass[cn] then
                born[d] = t
                local s = d.Size
                if fn < 150 and math.max(s.X, s.Y, s.Z) <= D.MaxSize then fn += 1 fresh[fn] = d end
                if D.Hitscan ~= false and qn < 60 and (s.X >= 6 or s.Y >= 6 or s.Z >= 6) then qn += 1 queue[qn] = {d, t, 0} end
            elseif D.Hitscan ~= false and qn < 60 then
                qn += 1 queue[qn] = {d, t, 0}
            end
        end
    end)
    conns[1] = c1
    table.insert(State.Connections, c1)
    DodgeX.Diag.conn, DodgeX.Diag.gen, DodgeX.Diag.startT = c1, gen, tick()
    DodgeX.Diag.i, DodgeX.Diag.t, DodgeX.Diag.k, DodgeX.Diag.scans = 0, {}, {}, 0
    -- 5 dodges inside 2 seconds means something is wrong (or a spray); pause briefly
    local function noteDodge(now)
        burst[#burst + 1] = now
        while burst[1] and now - burst[1] > 2 do table.remove(burst, 1) end
        if #burst >= 5 then lastDodge = now + 0.8 lastSmart = now + 0.8 burst = {} end
    end
    Notify("Projectile dodge ON")
    task.spawn(function()
        local acc = 0
        while State.Active and D.On and D.Gen == gen do
            acc += RunService.Heartbeat:Wait()
            if acc >= 0.04 then -- ~25 scans a second: plenty to catch a shot, light on performance
                acc = 0
                local okS, errS = pcall(function()
                    local char, hrp, hum = GetChar()
                    if not (char and hrp and hum and hum.Health > 0) then last = {} lastHp = nil qn = 0 fn = 0 fresh = {} return end
                    local now = tick()
                    local me = hrp.Position
                    local G = DodgeX.Diag
                    G.scans += 1
                    G.scanT = now
                    -- network ping: you see a shot later than the server fires it, so react a little earlier
                    if D.PingComp ~= false and now - pingT > 2 then
                        pingT = now
                        local okp, pv = pcall(function() return lp:GetNetworkPing() end)
                        ping = (okp and type(pv) == "number") and math.clamp(pv, 0, 0.25) or 0
                    end
                    local horizon = D.Horizon + ((D.Adaptive ~= false) and D.AdaptH or 0) + ((D.PingComp ~= false) and ping or 0)
                    -- damage feedback drives the adaptive reaction time and the replay grades
                    local hp = hum.Health
                    if lastHp and hp < lastHp - 0.4 then
                        if pending and now - pending.t < 0.9 then
                            pending.e.result = "HIT right after the dodge"
                            pending = nil
                            okRun = 0
                            D.Misses += 1
                            if D.Adaptive ~= false then D.AdaptH = math.min(0.35, D.AdaptH + 0.05) end
                        elseif lastHp - hp >= 2 then
                            DodgeX.Record(D, "hurt", "not detected", 0, nil).result = ("-%.0f hp"):format(lastHp - hp)
                            if D.Adaptive ~= false then D.AdaptH = math.min(0.35, D.AdaptH + 0.02) end
                        end
                    end
                    lastHp = hp
                    if pending and now - pending.t >= 0.9 then
                        pending.e.result = "ok (no damage)"
                        pending = nil
                        okRun += 1
                        if okRun >= 6 then okRun = 0 D.AdaptH = math.max(0, D.AdaptH - 0.02) end
                    end

                    -- your own chaos (black hole, telekinesis, limb rain, juggle) makes lots of fast parts around you: don't dodge those
                    local F = State.Features
                    local chaos = D.PauseOnChaos ~= false and (F.BlackHole.On or F.Telekinesis.On or F.Troll.Raining or F.Troll.Juggling ~= nil)
                    -- seated / ragdolled / dead-ish: a sidestep would drag the vehicle or do nothing
                    local seated = hum.SeatPart ~= nil or hum.PlatformStand
                    local myRoot = hrp.AssemblyRootPart -- when seated this is the whole vehicle: its own parts are never "incoming"
                    overlap.FilterDescendantsInstances = {char}
                    overlap.MaxParts = math.clamp(math.floor(tonumber(D.MaxParts) or 500), 150, 1500)
                    local parts = chaos and {} or workspace:GetPartBoundsInRadius(me, D.Range, overlap)
                    G.chaos = chaos
                    G.parts = #parts
                    -- compact the list of brand-new parts; when the scan hit its part cap, add the new ones the cap cut off
                    if fn > 0 then
                        local inq
                        if #parts >= overlap.MaxParts then
                            G.trunc = (G.trunc or 0) + 1
                            inq = {}
                            for i = 1, #parts do inq[parts[i]] = true end
                        end
                        local w = 0
                        for i = 1, fn do
                            local fp = fresh[i]
                            if fp.Parent and now - (born[fp] or 0) < 4 then
                                w += 1
                                fresh[w] = fp
                                if inq and not inq[fp] and (fp.Position - me).Magnitude <= D.Range * 1.2 then parts[#parts + 1] = fp end
                            end
                        end
                        for i = w + 1, fn do fresh[i] = nil end
                        fn = w
                    end
                    local seen = {}
                    local worstV, worstT, worstC, worstKey
                    local threats = {}
                    local nFast = 0
                    local grav = Vector3.new(0, -workspace.Gravity, 0)
                    local learned = D.Learned
                    local ignoreFall = D.IgnoreFalling ~= false
                    local teamCheck = D.SmartTeam
                    for _, part in ipairs(parts) do
                      local sb = skipBig[part]
                      if not (sb and sb > D.MaxSize) then -- (big static scenery was already classified: no further property reads)
                        local pos = part.Position
                        local prev = last[part]
                        if part.Anchored and prev and prev.pos == pos then
                            prev.t = now -- scenery that is not moving: reuse its record, skip all the maths
                            seen[part] = prev
                        else
                            local sz = part.Size
                            local big = math.max(sz.X, sz.Y, sz.Z)
                            if big <= D.MaxSize then
                                local cc = charCache[part]
                                local par = part.Parent
                                if not cc or cc[1] ~= par then
                                    local m = par and part:FindFirstAncestorOfClass("Model")
                                    cc = {par, (m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil)}
                                    charCache[part] = cc
                                end
                                if not cc[2] and not (myRoot and part.AssemblyRootPart == myRoot) then -- skip players / NPCs and the vehicle you sit in
                                    local pv = part.AssemblyLinearVelocity
                                    local v = pv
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
                                    elseif not prev and D.Learning ~= false and v.Magnitude < D.MinSpeed then
                                        -- first frame of a brand-new part of a type we have seen fly before: assume it flies along its look vector
                                        local bt = born[part]
                                        if bt and now - bt < 0.4 and not DodgeX.Generic[part.Name] then
                                            local L = learned[part.Name .. "|" .. part.ClassName]
                                            if L and L.n >= 3 and math.abs(L.look) > 0.8 then
                                                v = part.CFrame.LookVector * (L.speed * ((L.look > 0) and 1 or -1))
                                            end
                                        end
                                    end
                                    local rec = {pos = pos, t = now, pv = pv, a = acc3, o = prev and prev.o or pos, team = prev and prev.team}
                                    seen[part] = rec
                                    local vm = v.Magnitude
                                    if vm >= math.max(D.MinSpeed, 1) and not (ignoreFall and v.Y < -0.85 * vm and vm < 160) then
                                        nFast += 1
                                        local key
                                        if prev and D.Learning ~= false and born[part] and now - born[part] < 3 and not DodgeX.Generic[part.Name] then
                                            key = DodgeX.Learn(learned, part, v)
                                        end
                                        local p = pos - me
                                        local tc, c
                                        if acc3.Magnitude < 8 then
                                            tc = -p:Dot(v) / v:Dot(v) -- straight line: seconds until closest to you
                                            if tc > 0 then c = p + v * tc end
                                        else -- curved path: sample the arc and take the closest approach
                                            local bestD = math.huge
                                            for k = 1, math.ceil(horizon / 0.04) do
                                                local t = k * 0.04
                                                local rp = p + v * t + acc3 * (0.5 * t * t)
                                                local dd = rp.Magnitude
                                                if dd < bestD then bestD, tc, c = dd, t, rp end
                                            end
                                        end
                                        if tc and c and tc > 0 and tc <= horizon and c.Magnitude <= D.HitRadius + big / 2 and teamCheck and rec.team == nil then
                                            -- whose shot is it? the player standing where it first appeared (cached per part)
                                            local opl = DodgeX.NearestPlayer(rec.o, 14, lp)
                                            rec.team = (opl ~= nil and LockSameTeam(opl)) and true or false
                                        end
                                        if tc and c and tc > 0 and tc <= horizon and c.Magnitude <= D.HitRadius + big / 2 and not (teamCheck and rec.team) then
                                            if #threats < 8 then threats[#threats + 1] = {v = v, t = tc, c = c, pos = pos} end
                                            if not worstT or tc < worstT then worstV, worstT, worstC, worstKey = v, tc, c, key or (part.Name .. "|" .. part.ClassName) end
                                        end
                                    end
                                end
                            elseif part.Anchored then
                                skipBig[part] = big
                            end
                        end
                      end
                    end
                    last = seen
                    G.fast = nFast
                    if nFast > 0 and now - (G.fastN or 0) > 0.25 then G.fastN = now DodgeX.Note("fast") end

                    -- INSTANT-HIT EVIDENCE: tracer beams / thin neon parts, fire sounds and muzzle flashes that just appeared
                    local lineThreat
                    if qn > 0 then
                        local n = qn
                        qn = 0
                        if D.Hitscan ~= false then
                            local thr, retry = DodgeX.Process(D, queue, n, me, now, hot, char, lp)
                            lineThreat = thr
                            for _, r in ipairs(retry) do qn += 1 queue[qn] = r end
                        else
                            for i = 1, n do queue[i] = nil end
                        end
                    end

                    -- SMART DETECT: reads each player's held weapon (see DodgeWeapon), finds where its barrel points and
                    -- dodges when it is aimed at you. A weapon that is visibly firing (flash, fire sound, tracer) while roughly
                    -- aimed at you dodges immediately; otherwise you have to be held in its sights for a moment first.
                    local threatened
                    local anyHot = false
                    if D.Hitscan ~= false then
                        for _, t in pairs(hot) do if now - t < 0.7 then anyHot = true break end end
                    end
                    if D.Smart or anyHot then
                        local cosCone = math.cos(math.rad(D.Cone))
                        local cosWide = math.cos(math.rad(D.Cone * 2.5))
                        for _, pl in ipairs(Players:GetPlayers()) do
                            local isHot = anyHot and hot[pl] ~= nil and now - hot[pl] < 0.7
                            local ch = (pl ~= lp and (D.Smart or isHot)) and pl.Character
                            local head = ch and ch:FindFirstChild("Head")
                            local h2 = ch and ch:FindFirstChildOfClass("Humanoid")
                            local tool = ch and ch:FindFirstChildOfClass("Tool")
                            local info = tool and DodgeWeapon(tool)
                            if not info and isHot and ch then info = DodgeX.NoInfo end
                            if head and h2 and h2.Health > 0 and info and (info.gun or isHot or not D.OnlyGuns) and not (D.SmartTeam and LockSameTeam(pl)) then
                                local origin = (info.muzzle and info.muzzle.Parent and info.muzzle.WorldPosition) or head.Position
                                local to = me - origin
                                local dist = to.Magnitude
                                local dir = dist > 0.01 and to.Unit or Vector3.zero
                                -- best aim signal: head direction, barrel direction, or the handle's pointing axis
                                local look = head.CFrame.LookVector
                                local bestDot = look:Dot(dir)
                                if info.muzzle and info.muzzle.Parent then
                                    local ml = info.muzzle.WorldCFrame.LookVector
                                    if ml:Dot(dir) > bestDot then look, bestDot = ml, ml:Dot(dir) end
                                end
                                local handle = tool and tool:FindFirstChild("Handle")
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
                                    local firing = isHot or DodgeFiring(info)
                                    if (firing or (D.Smart and bestDot >= cosCone and now - aimSince[pl] >= D.AimTime)) and (not threatened or dist < threatened.dist) then
                                        threatened = {dist = dist, look = look, from = origin, hot = firing, name = pl.Name .. " (" .. (tool and tool.Name or "?") .. (firing and ", firing" or "") .. ")"}
                                    end
                                else
                                    aimSince[pl] = nil
                                end
                            else
                                aimSince[pl] = nil
                            end
                        end
                    end
                    if lineThreat and (not threatened or lineThreat.dist < threatened.dist) then threatened = lineThreat end

                    local falling = me.Y < workspace.FallenPartsDestroyHeight + 60 or seated -- near the void, seated or ragdolled: never start a dodge
                    if threatened and not worstV and not falling and now - lastDodge >= D.Cooldown / 1000 and now - lastSmart >= (threatened.hot and D.Cooldown or math.max(D.Cooldown, 600)) / 1000 then
                        lastSmart = now
                        lastDodge = now
                        local p = me - threatened.from
                        local perp = p - threatened.look * p:Dot(threatened.look)
                        rayParams.FilterDescendantsInstances = {char}
                        D.TTI = threatened.hot and 0.1 or nil
                        local okm, dirv = pcall(DodgeMove, D, char, hrp, hum, threatened.look * 200, -perp, rayParams)
                        D.TTI = nil
                        if not okm then warn("[Judo Hub] dodge move failed: " .. tostring(dirv)) dirv = nil end
                        D.Count += 1
                        noteDodge(now)
                        pending = {e = DodgeX.Record(D, threatened.hot and "aimed+fire" or "aimed", threatened.name, threatened.hot and 0.1 or 0.3, dirv), t = now}
                        if D.Status then D.Status.Text = ("dodged %d  |  %s aimed at you from %.0f studs"):format(D.Count, threatened.name, threatened.dist) end
                    end
                    if D.Status and now - (D.StatusT or 0) > 0.5 and now - lastDodge > 2.5 then
                        D.StatusT = now
                        D.Status.Text = (chaos and "PAUSED - your own black hole / telekinesis / limb rain is moving parts around you" or seated and "PAUSED - seated or ragdolled (no sidestep)" or "") .. ("ON L%d %s  |  fast parts: %d  |  incoming: %d%s  |  dodges: %d  |  react +%.2fs"):format(D.Level, D.Mode, nFast, #threats, worstT and (" (" .. ("%.2f"):format(worstT) .. "s)") or "", D.Count, D.AdaptH) .. (D.Smart and "  |  smart detect on" or "") .. (D.Hitscan ~= false and "  |  instant-hit watch on" or "") .. "  |  moves your real body"
                    end
                    if worstV and not falling and now - lastDodge >= D.Cooldown / 1000 then
                        lastDodge = now
                        lastSmart = now
                        rayParams.FilterDescendantsInstances = {char}
                        local right = hrp.CFrame.RightVector
                        right = Vector3.new(right.X, 0, right.Z)
                        right = (right.Magnitude > 0.01) and right.Unit or Vector3.xAxis
                        local others = {}
                        local multi = (D.Multi ~= false)
                        for _, th in ipairs(threats) do
                            if multi and th.v ~= worstV then
                                others[#others + 1] = {v = DodgeAway(th.v, th.c, right), w = 1 / (th.t + 0.1)}
                            end
                        end
                        D.Threats, D.TTI = others, worstT
                        local okm, dirv = pcall(DodgeMove, D, char, hrp, hum, worstV, worstC, rayParams)
                        D.Threats, D.TTI = nil, nil
                        if not okm then warn("[Judo Hub] dodge move failed: " .. tostring(dirv)) dirv = nil end
                        D.Count += 1
                        noteDodge(now)
                        D.Last = ("%d threat(s), %.2fs to impact, %.0f studs/s"):format(#threats, worstT, worstV.Magnitude)
                        pending = {e = DodgeX.Record(D, "projectile", worstKey, worstT, dirv), t = now}
                        if D.Status then D.Status.Text = ("dodged %d  |  %s  |  moves your real body (others see it)"):format(D.Count, D.Last) end
                    end
                    -- optional debug lines (Drawing: only you see them): one red line from you to each incoming part
                    if D.DrawDebug and Drawing then
                        local cam = workspace.CurrentCamera
                        for i = 1, 6 do
                            local ln = dbg[i]
                            if not ln then
                                ln = Drawing.new("Line")
                                ln.Thickness = 2
                                ln.Color = Color3.fromRGB(255, 60, 60)
                                dbg[i] = ln
                            end
                            local th = threats[i]
                            if th and cam then
                                local a, ao = cam:WorldToViewportPoint(me)
                                local b, bo = cam:WorldToViewportPoint(th.pos)
                                ln.From = Vector2.new(a.X, a.Y)
                                ln.To = Vector2.new(b.X, b.Y)
                                ln.Visible = ao and bo
                            else
                                ln.Visible = false
                            end
                        end
                    else
                        for _, ln in pairs(dbg) do ln.Visible = false end
                    end
                end)
                if not okS and not warned then warned = true warn("[Judo Hub] dodge scan error (will keep trying): " .. tostring(errS)) end
            end
        end
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        for _, ln in pairs(dbg) do pcall(function() ln:Remove() end) end
        if D.Status and D.Gen == gen then D.Status.Text = "off" end
    end)
    return true
end

-- TROLL HELPERS (small shared tools for the troll features below)
local TrollX = {}
do
    -- false when you are close to the void kill height: troll moves that throw you around stop there
    function TrollX.Safe(hrp)
        local y = workspace.FallenPartsDestroyHeight
        if y ~= y or y < -50000 then y = -500 end
        return hrp.Position.Y > y + 80
    end
end

-- TORNADO SPIN  [VISIBLE TO EVERYONE: your root part's rotation (and, with Bob, your hover height) replicate]
-- Spins your whole character. It spins UP over ~0.6s and winds DOWN after switching off (no instant snap), runs
-- at the same speed at any frame rate, pauses while seated or flying, and always gives AutoRotate and HipHeight back
-- when it ends (also on Panic, respawn and unload). Extras (defaults in code, all optional):
--   S.Wave (bool, false): the spin speed swings between clockwise and counter-clockwise like a drunk top.
--   S.Bob (bool, false): your body bobs up and down while spinning (HipHeight, so others see you hover); S.BobHeight (studs, 2.5).
-- Note: Roblox sends rotation to other players about 20 times a second, so a very high speed looks like a blur or flicker.
local function ToggleSpin()
    local S = State.Features.Spin
    if S.On then S.On = false Notify("Tornado spin winding down") return false end
    if S.Bob == nil then S.Bob = false end
    if S.Wave == nil then S.Wave = false end
    S.BobHeight = S.BobHeight or 2.5
    S.Base = S.Base or setmetatable({}, {__mode = "k"}) -- humanoid -> its real HipHeight
    S.On = true
    S.Gen += 1
    local gen = S.Gen
    Notify(State.Features.Fly.Enabled and "Tornado spin ON (turn Fly off or it won't spin)" or "Tornado spin ON")
    task.spawn(function()
        local ramp, lastHum, t = 0, nil, 0 -- ramp: 0..1 speed multiplier
        local function restore(h)
            if not (h and h.Parent) then return end
            local L = State.Features.LockOn
            if not (L.On and L.Face and L.Target) then pcall(function() h.AutoRotate = true end) end
            local base = S.Base[h]
            if base then pcall(function() h.HipHeight = base end) S.Base[h] = nil end
        end
        while State.Active and S.Gen == gen and (S.On or ramp > 0.02) do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            t += dt
            if S.On then ramp = math.min(1, ramp + dt / 0.6) else ramp = math.max(0, ramp - dt / 0.5) end
            local _, hrp, hum = GetChar()
            if hrp and hum and hum.Health > 0 and not hum.Sit and not State.Features.Fly.Enabled then
                if hum ~= lastHum then restore(lastHum) lastHum = hum end -- respawned mid-spin: give the old body its settings back
                hum.AutoRotate = false
                local dir = S.Wave and math.sin(t * 2.1) or 1
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.Speed * ramp * dir * dt * 60), 0)
                if S.Bob then
                    if S.Base[hum] == nil then S.Base[hum] = hum.HipHeight end
                    hum.HipHeight = S.Base[hum] + (math.sin(t * 5) * 0.5 + 0.5) * S.BobHeight * ramp
                elseif S.Base[hum] ~= nil then
                    hum.HipHeight = S.Base[hum]
                    S.Base[hum] = nil
                end
            end
        end
        -- a newer spin loop (switched back on while this one wound down) owns the settings now; otherwise give everything back
        if S.Gen == gen or not S.On then restore(lastHum) end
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
-- False-trigger guards (round 5): anti-fling never touches you while seated (your velocity IS the vehicle's), while any of your own
-- movement features is on, or when your WalkSpeed / jump boost legitimately makes you fast; a speed between MaxSpeed and 4x MaxSpeed
-- must last two checks in a row (a jump pad or spring is brief), 4x MaxSpeed is cut at once. Ground is only remembered while standing
-- on something that is not hazardous.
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
                local seatedNow = hum.SeatPart ~= nil or hum.Sit
                if not seatedNow and hum.FloorMaterial ~= Enum.Material.Air and pos.Y > voidY + 40 and hrp.AssemblyLinearVelocity.Magnitude < 40 and now - lastSafeAt > 0.5 and hum.FloorMaterial ~= Enum.Material.CrackedLava then
                    lastSafeAt = now
                    Z.Safe = hrp.CFrame
                end
                local rescueCF = Z.Safe or (State.SafeNet and State.SafeNet.Last)
                if not rescueCF then local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true) rescueCF = sp and sp.CFrame end -- no remembered ground yet: use a spawn pad
                if Z.AntiVoid and pos.Y < voidY and rescueCF then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    if State.SNCNote then State.SNCNote(1.5) end
                    hrp.CFrame = rescueCF + Vector3.new(0, 4, 0)
                    Z.Saves += 1
                    Notify("Stabilizer: pulled you out of the void")
                    return
                end
                local busy = seatedNow or F.Fling.Enabled or F.Fling.Busy or F.Fly.Enabled or F.Spin.On or F.Dodge.On or F.Noclip.Enabled or (F.SafeNoclip and F.SafeNoclip.On)
                    or F.Telekinesis.On or F.Vehicle.On or (State.FollowAPI and State.FollowAPI.State.On) or (F.Copycat and F.Copycat.On)
                    or (F.Pogo and F.Pogo.On) or (F.Stilts and F.Stilts.On) or (F.Moonwalk and F.Moonwalk.On)
                    or F.WalkSpeed.Enabled or F.JumpPower.Enabled or F.Troll.Raining
                local vel = hrp.AssemblyLinearVelocity
                local flingSpeed = Vector3.new(vel.X, math.max(vel.Y, 0), vel.Z).Magnitude -- a long fall is fast but not a fling
                local limit = math.max(Z.MaxSpeed, hum.WalkSpeed * 2.5 + 20)
                if Z.AntiFling and not busy and flingSpeed > limit and pos.Y > voidY then
                    Z.Strikes = (Z.Strikes or 0) + 1
                    if Z.Strikes >= 2 or flingSpeed > limit * 4 then
                        Z.Strikes = 0
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        Z.Flings += 1
                    end
                else
                    Z.Strikes = 0
                end
                if Z.Rescue and not F.Noclip.Enabled and not (F.SafeNoclip and F.SafeNoclip.On) and not next(DodgeNC.Parts) and now - lastStuckCheck > 1 then
                    lastStuckCheck = now
                    SafeOverlap.FilterDescendantsInstances = {char}
                    if not seatedNow and SafeStuck(hrp.CFrame) and hum.FloorMaterial == Enum.Material.Air then
                        if SafeUnstick(char, hrp, rescueCF) then Z.Rescues += 1 end
                    end
                end
                Z.Status = ("saves %d | flings stopped %d | rescues %d"):format(Z.Saves, Z.Flings, Z.Rescues)
            end)
        end
    end)
    return true
end

-- BLACK HOLE  [only parts YOUR machine simulates move for everyone; the rest only move on your screen - the status line counts both]
-- Loose map objects near you get pulled in by one of four patterns (B.Mode, default "Orbit"):
--   Orbit  - spiral in and circle at B.Radius studs.   Vortex - a rising cone / tornado of junk.
--   Ring   - a flat spinning ring at chest height.     Pulse  - orbit, but every 4 seconds a shockwave blasts it all outward.
-- Other defaults: B.Radius 6 (studs), B.Spin 28 (swirl speed), B.Toss true (when you switch it off the parts get a gentle
-- fling outward instead of dropping on you). It raises your simulation radius while on and gives it back when it ends.
local function ToggleBlackHole()
    local B = State.Features.BlackHole
    if B.On then B.On = false B.Gen += 1 Notify("Black hole off") return false end
    B.Modes = B.Modes or {"Orbit", "Vortex", "Ring", "Pulse"}
    if not table.find(B.Modes, B.Mode) then B.Mode = "Orbit" end
    B.Radius = B.Radius or 6
    B.Spin = B.Spin or 28
    if B.Toss == nil then B.Toss = true end
    B.On = true
    B.Gen += 1
    local gen = B.Gen
    Notify("Black hole ON (" .. B.Mode .. ") - parts your machine owns move for everyone")
    task.spawn(function()
        local restoreSim = BoostSimRadius()
        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local parts, lastScan, lastLbl = {}, 0, 0
        local center = Vector3.zero
        local t0 = tick()
        while State.Active and B.On and B.Gen == gen do
            RunService.Heartbeat:Wait()
            local char, hrp = GetChar()
            if hrp then
                local now = tick()
                if now - lastScan > 0.35 then
                    lastScan = now
                    params.FilterDescendantsInstances = {char}
                    parts = {}
                    for _, p in ipairs(workspace:GetPartBoundsInRadius(hrp.Position, B.Reach, params)) do
                        if #parts >= B.Max then break end
                        if IsGrabbable(p, char) then parts[#parts + 1] = p end
                    end
                end
                center = hrp.Position + Vector3.new(0, 3, 0)
                local mode, rad, spin = B.Mode, B.Radius, B.Spin
                local phase = (now - t0) % 4
                local owned = 0
                for _, p in ipairs(parts) do
                    if p.Parent and not p.Anchored then
                        if IsNetOwned(p) then owned += 1 end
                        local d = center - p.Position
                        local dist = d.Magnitude
                        if dist > 0.1 then
                            local toward = d.Unit
                            local swirl = Vector3.new(-toward.Z, 0, toward.X) -- sideways, so they orbit instead of dropping in
                            local hd = Vector3.new(d.X, 0, d.Z)
                            local vel
                            if mode == "Vortex" and hd.Magnitude > 0.1 then
                                local h = p.Position.Y - center.Y
                                local err = hd.Magnitude - (rad + math.max(h, 0) * 0.6) -- the cone widens with height
                                vel = hd.Unit * math.clamp(err * 3, -40, 60) + swirl * spin * 1.4 + Vector3.new(0, math.clamp((14 - h) * 3, -30, 30), 0)
                            elseif mode == "Ring" and hd.Magnitude > 0.1 then
                                local err = hd.Magnitude - rad * 1.5
                                vel = hd.Unit * math.clamp(err * 4, -50, 70) + swirl * spin + Vector3.new(0, math.clamp(d.Y * 5, -40, 40), 0)
                            elseif mode == "Pulse" and phase < 0.8 then
                                vel = -toward * 85 + swirl * spin -- the shockwave
                            else
                                local pull = math.clamp(dist * 3, 12, 90)
                                if dist < rad then pull = -10 end -- hold a ring around you instead of crushing into you
                                vel = toward * pull + swirl * spin
                            end
                            p.AssemblyLinearVelocity = vel
                        end
                    end
                end
                if B.StatusLabel and now - lastLbl > 0.25 then
                    lastLbl = now
                    B.StatusLabel.Text = ("%s  |  pulling %d  |  owned (others see) %d"):format(mode, #parts, owned)
                end
            end
        end
        if State.Active and B.Toss ~= false and (B.Gen == gen or not B.On) then -- clean release (not if a newer run took over): a gentle fling outward instead of a pile-up on your head
            for _, p in ipairs(parts) do
                if p.Parent and not p.Anchored then
                    local o = p.Position - center
                    if o.Magnitude > 0.1 then p.AssemblyLinearVelocity = o.Unit * 45 + Vector3.new(0, 20, 0) end
                end
            end
        end
        restoreSim()
        if B.StatusLabel and B.Gen == gen then B.StatusLabel.Text = "off" end
    end)
    return true
end

-- FOLLOW / ORBIT A FRIEND  [VISIBLE TO EVERYONE: it moves your REAL character, like walking or teleporting yourself]
-- Test helper for your own game: Follow = you walk after a player and stop FollowX.Dist studs away (ordinary walking, stops at walls);
-- Orbit = you circle them at FollowX.Radius studs, FollowX.Speed rad/s, FollowX.Height studs up, always facing them (teleport-style).
-- Call ToggleFollow("friendname") to start (partial names / display names work; use your own friend), ToggleFollow() to stop.
-- Settings (plain fields on FollowX, also State.FollowAPI.Set(key, val)): Mode "Follow"|"Orbit", Dist 2..40, Radius 3..80, Speed -6..6, Height -5..30.
-- Stops by itself on Panic, respawn-safe (keeps going with the new body), never runs near the void, and pauses while you sit or fly.
local FollowX = {On = false, Gen = 0, Mode = "Follow", Name = "", Dist = 6, Radius = 10, Speed = 1.5, Height = 0, Status = "off"}
function FollowX.Find(q)
    q = tostring(q or ""):lower()
    if q == "" then return nil end
    local lp = Players.LocalPlayer
    local partial
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp then
            local n, dn = pl.Name:lower(), pl.DisplayName:lower()
            if n == q or dn == q then return pl end
            if not partial and (n:find(q, 1, true) or dn:find(q, 1, true)) then partial = pl end
        end
    end
    return partial
end
local function ToggleFollow(name)
    local Z = FollowX
    if Z.On then
        Z.On = false
        Z.Gen += 1
        Z.Status = "off"
        SessionNote("follow/orbit OFF")
        Notify("Follow/Orbit off")
        return false
    end
    if name and tostring(name) ~= "" then Z.Name = tostring(name) end
    local target = FollowX.Find(Z.Name)
    if not target then Notify("Follow: no other player matches '" .. tostring(Z.Name) .. "'") return false end
    Z.On = true
    Z.Gen += 1
    local gen = Z.Gen
    Notify(("%s ON: %s (moves your real character - everyone sees it)"):format(Z.Mode, target.Name))
    SessionNote(("%s ON -> %s"):format(Z.Mode, target.Name))
    task.spawn(function()
        local ang, lastMove, lastJump = 0, 0, 0
        local lastHum
        while State.Active and Z.On and Z.Gen == gen do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            local pl = FollowX.Find(Z.Name)
            local _, hrp, hum = GetChar()
            local th = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
            if not th then
                Z.Status = "waiting for " .. tostring(Z.Name) .. " (not here / no character)"
            elseif not (hrp and hum and hum.Health > 0) then
                Z.Status = "waiting for your character"
            elseif hum.Sit or State.Features.Fly.Enabled then
                Z.Status = "paused (sitting or flying)"
            elseif not TrollX.Safe(hrp) then
                Z.Status = "paused (near the void)"
            else
                lastHum = hum
                local tp = th.Position
                local mp = hrp.Position
                local flat = Vector3.new(tp.X - mp.X, 0, tp.Z - mp.Z)
                if Z.Mode == "Orbit" then
                    local rad = math.clamp(Z.Radius or 10, 3, 80)
                    ang = (ang + math.clamp(Z.Speed or 1.5, -6, 6) * dt) % (math.pi * 2)
                    local pos = tp + Vector3.new(math.cos(ang) * rad, math.clamp(Z.Height or 0, -5, 30), math.sin(ang) * rad)
                    local face = Vector3.new(tp.X, pos.Y, tp.Z)
                    if (face - pos).Magnitude > 0.1 then hrp.CFrame = CFrame.lookAt(pos, face) else hrp.CFrame = CFrame.new(pos) end
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    Z.Status = ("orbiting %s at %.0f studs"):format(pl.Name, rad)
                else
                    local want = math.clamp(Z.Dist or 6, 2, 40)
                    local dist = flat.Magnitude
                    if dist > want + 1.5 then
                        local now = tick()
                        if now - lastMove > 0.15 then
                            lastMove = now
                            local goal = Vector3.new(tp.X, tp.Y, tp.Z) - flat.Unit * want
                            hum:MoveTo(goal)
                            if hrp.AssemblyLinearVelocity.Magnitude < 1 and now - lastJump > 1.2 then -- stuck on a ledge: hop
                                lastJump = now
                                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                            end
                        end
                        Z.Status = ("following %s (%.0f studs away)"):format(pl.Name, dist)
                    else
                        Z.Status = ("next to %s"):format(pl.Name)
                    end
                end
            end
        end
        if Z.Gen == gen or not Z.On then
            Z.Status = "off"
            local _, hrp, hum = GetChar()
            if hum and hrp and Z.Mode ~= "Orbit" then pcall(function() hum:MoveTo(hrp.Position) end) end -- stop walking
        end
    end)
    return true
end
State.FollowAPI = {
    Toggle = ToggleFollow,
    State = FollowX,
    Set = function(k, v) if FollowX[k] ~= nil and k ~= "On" and k ~= "Gen" then FollowX[k] = v return true end return false end,
}

-- ===== SAFE RETURN ("trap-free") =====
-- A global safety net for every movement feature (dodge noclip / blink, Fly, Noclip, Fling, Tornado, Follow, invisibility...).
-- While you stand on solid, non-hazardous ground with no movement feature running, it remembers that spot (every 0.25 s; the newest
-- one plus up to 8 older spots at least 15 studs apart). SafeNet.Return() puts you back on the newest spot (call it again within 12 s
-- and it goes one spot further back, in case the first one was the problem). It also stops Fly / Noclip / Fling / Tornado / Follow
-- (SafeNet.StopMoves), gives collisions back, unseats you, zeroes your speed and unanchors you.
-- AUTO (SafeNet.Auto, default off) acts by itself only when something is clearly wrong: falling into the void, a NaN / absurd
-- position, a runaway speed, or sitting inside solid geometry for 0.75 s with no noclip running. If it has to act more than 5 times
-- in a minute it switches Auto off (something keeps pushing you) and says so. Moves your REAL character, so others see it.
-- Settings (in-code defaults): SafeNet.Enabled (bool, false), SafeNet.Auto (bool, false), SafeNet.StopMoves (bool, true).
-- API: State.SafeAPI.Return(stepsBack?) -> ok, note | .Check(immediate?) | .Status() -> string | .Set("Enabled"|"Auto"|"StopMoves", bool)
do
    local SN = {Enabled = false, Auto = false, StopMoves = true, Pts = {}, Last = nil, Returns = 0, AutoReturns = 0, StepBack = 0, LastReturnT = 0, Recent = {}, Status = "starting"}
    State.SafeNet = SN
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local stuckN = 0
    local function killY()
        local y = workspace.FallenPartsDestroyHeight
        if y ~= y or y < -50000 then y = -500 end
        return y
    end
    local function flatCF(cf)
        local p, l = cf.Position, cf.LookVector
        local f = Vector3.new(l.X, 0, l.Z)
        if f.Magnitude < 0.01 then return CFrame.new(p) end
        return CFrame.lookAt(p, p + f)
    end
    -- no movement feature that can leave you somewhere odd is running right now
    local function quiet(F)
        return not (F.Fly.Enabled or F.Noclip.Enabled or (F.SafeNoclip and F.SafeNoclip.On) or F.Fling.Enabled or F.Fling.Busy or F.Spin.On or FollowX.On
            or tick() < DodgeNC.Until or next(DodgeNC.Parts) ~= nil)
    end
    local function record(char, hrp, hum, F)
        if not quiet(F) or hum.SeatPart or hum.Sit or hum.PlatformStand then return end
        local fm = hum.FloorMaterial
        if fm == Enum.Material.Air or fm == Enum.Material.CrackedLava then return end
        local pos = hrp.Position
        if pos.Y ~= pos.Y or pos.Y < killY() + 150 then return end
        if hrp.Anchored or hrp.AssemblyLinearVelocity.Magnitude > 30 then return end
        rp.FilterDescendantsInstances = {char}
        local r = workspace:Raycast(pos, Vector3.new(0, -10, 0), rp)
        if not r or r.Material == Enum.Material.CrackedLava then return end
        local fl = r.Instance
        if DodgeX.Hazard(fl) or not (fl.Anchored or fl.AssemblyLinearVelocity.Magnitude < 1) then return end -- lava / kill bricks / moving platforms are not "safe ground"
        SafeOverlap.FilterDescendantsInstances = {char}
        if SafeStuck(hrp.CFrame) then return end
        local cf = flatCF(hrp.CFrame)
        SN.Last = cf
        local pts = SN.Pts
        local newest = pts[#pts]
        if not newest or (newest.Position - cf.Position).Magnitude >= 15 then
            pts[#pts + 1] = cf
            while #pts > 8 do table.remove(pts, 1) end
        end
    end

    function SN.Return(back, why)
        local char, hrp, hum = GetChar()
        if not (char and hrp and hum) then return false, "no character" end
        local now = tick()
        if back == nil then
            if now - SN.LastReturnT > 12 then SN.StepBack = 0 else SN.StepBack += 1 end
        end
        SN.LastReturnT = now
        local n = back or SN.StepBack
        local cand = {}
        local function addCand(cf)
            local prevc = cand[#cand]
            if cf and (not prevc or (prevc.Position - cf.Position).Magnitude > 6) then cand[#cand + 1] = cf end
        end
        addCand(SN.Last)
        for i = #SN.Pts, 1, -1 do addCand(SN.Pts[i]) end
        local target = cand[math.min(n + 1, #cand)]
        if not target then
            local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
            target = sp and (sp.CFrame + Vector3.new(0, sp.Size.Y / 2 + 3, 0))
        end
        if not target then
            Notify("Safe return: no safe ground remembered yet - stand on the ground for a moment first")
            return false, "nothing recorded"
        end
        local F = State.Features
        if SN.StopMoves then
            pcall(function() if F.Fly.Enabled then Features:ToggleFly(false) end end)
            pcall(function() if F.Noclip.Enabled then Features:ToggleNoclip(false) end end)
            pcall(function() if F.SafeNoclip and F.SafeNoclip.On then Features:ToggleSafeNoclip(false) end end)
            pcall(function() if F.Fling.Enabled or F.Fling.Busy then Features:ToggleFling(false) end end)
            pcall(function() F.Spin.On = false F.Spin.Gen += 1 end)
            pcall(function() FollowX.On = false FollowX.Gen += 1 FollowX.Status = "off" end)
        end
        local function go()
            local c2, h2, m2 = GetChar()
            if not (c2 and h2 and m2) then return end
            pcall(function()
                if State.SNCNote then State.SNCNote(1.5) end
                if h2.Anchored then h2.Anchored = false end
                m2.PlatformStand = false
                h2.AssemblyLinearVelocity = Vector3.zero
                h2.AssemblyAngularVelocity = Vector3.zero
                h2.CFrame = target + Vector3.new(0, 3, 0)
                for part in pairs(DodgeNC.Parts) do if part.Parent then part.CanCollide = true end end
                DodgeNC.Parts = {}
                DodgeNC.Until = 0
            end)
        end
        if hum.SeatPart or hum.Sit then
            pcall(function() hum.Sit = false end)
            task.delay(0.15, go) -- let go of the seat first, or the whole vehicle would come along
        else
            go()
        end
        SN.Returns += 1
        SessionNote("safe return" .. (why and (": " .. why) or ""))
        Notify("Safe return: back on solid ground" .. (why and (" (" .. why .. ")") or ""))
        return true, why or "manual"
    end

    -- looks for "something went wrong"; acts (returns the reason) or returns nil. immediate = skip the debounce (used by Panic).
    function SN.Check(immediate)
        local F = State.Features
        local char, hrp, hum = GetChar()
        if not (char and hrp and hum and hum.Health > 0) then stuckN = 0 return nil end
        local now = tick()
        local pos = hrp.Position
        local reason
        if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z or pos.Magnitude > 1e6 then
            reason = "your position went invalid"
        elseif pos.Y < killY() + 120 and hum.FloorMaterial == Enum.Material.Air then
            reason = "falling into the void"
        end
        local seated = hum.SeatPart ~= nil
        if not reason then
            local swimming = false
            pcall(function() swimming = hum:GetState() == Enum.HumanoidStateType.Swimming end) -- water counts as terrain: not "stuck"
            if not (F.Noclip.Enabled or (F.SafeNoclip and F.SafeNoclip.On) or F.Fly.Enabled or F.Fling.Enabled or F.Fling.Busy or now < DodgeNC.Until or next(DodgeNC.Parts) ~= nil or seated or swimming) then
                SafeOverlap.FilterDescendantsInstances = {char}
                if SafeStuck(hrp.CFrame) then stuckN += 1 else stuckN = 0 end
                if stuckN >= (immediate and 1 or 3) then reason = "stuck inside a wall" end
            else
                stuckN = 0
            end
        end
        if not reason and not seated and not (F.Fling.Enabled or F.Fling.Busy) and hrp.AssemblyLinearVelocity.Magnitude > 2500 then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            SessionNote("safe return: stopped a runaway speed")
            Notify("Safe return: stopped a runaway speed")
            return "runaway speed"
        end
        if not reason then return nil end
        if not immediate and now - SN.LastReturnT < 2 then return nil end
        local R = SN.Recent
        R[#R + 1] = now
        while R[1] and now - R[1] > 60 do table.remove(R, 1) end
        if #R > 5 and not immediate then
            SN.Auto = false
            Notify("Safe return: switched its AUTO mode off - something keeps pushing you (" .. reason .. "). Turn Auto back on when it is fixed")
            return nil
        end
        stuckN = 0
        SN.AutoReturns += 1
        if reason == "stuck inside a wall" and SafeUnstick(char, hrp, SN.Last and (SN.Last + Vector3.new(0, 3, 0)) or nil) then
            SessionNote("safe return: lifted out of a wall")
            Notify("Safe return: lifted you out of a wall")
            return reason
        end
        SN.Return(nil, reason)
        return reason
    end

    task.spawn(function()
        while State.Active do
            task.wait(0.25)
            if SN.Enabled then
                pcall(function()
                    local char, hrp, hum = GetChar()
                    if char and hrp and hum and hum.Health > 0 then
                        local acted = SN.Auto and SN.Check(false)
                        if not acted then record(char, hrp, hum, State.Features) end
                    end
                    SN.Status = ("safe spot %s | %d older | returns %d (auto %d) | auto %s"):format(SN.Last and "remembered" or "none yet", #SN.Pts, SN.Returns, SN.AutoReturns, SN.Auto and "on" or "off")
                end)
            end
        end
    end)
    State.SafeAPI = {
        Return = SN.Return,
        Check = SN.Check,
        Status = function() return SN.Status end,
        Set = function(k, v) if k == "Enabled" or k == "Auto" or k == "StopMoves" then SN[k] = v and true or false return true end return false end,
    }
end

-- ===== DODGE TRAINER (solo test: fake slow shots, only YOU see them) =====
-- Spawns small, labelled "TEST SHOT" orange balls on YOUR machine only (they are never sent to the server, so nobody else sees
-- them and they cannot touch, collide or hurt anything) and flies them at you one wave at a time. Each shot is graded on the
-- closest it came to your body: PASS = it missed you (you dodged, or the dodge moved you), FAIL = it passed within HitRadius of you.
-- A small on-screen panel shows PASS / FAIL / percent / how many shots the dodge reacted to / the result of the last shot, and the
-- numbers are kept per dodge level. Run it with Dodge OFF first (standing still = FAIL) for a baseline, then with Level 1 / 2 / 3.
-- The shots are always at least MinSpeed + 15 studs/s so the dodge's own speed filter sees them (still far slower than a real bullet).
-- Switch it off with the same toggle; Panic and unload also remove every shot and the panel.
-- Settings (State.DodgeTrainer, in-code defaults): Speed 40..200 studs/s (70), Interval 1..10 s between waves (3), Count 1..5 shots
-- per wave (1), Spread 0..40 degrees between fanned shots (12), Dist 25..95 studs start distance (55), HitRadius 1.5..5 studs (2.8),
-- Rounds 0..200 waves then stop, 0 = until switched off (0), Hud bool (true). Read-only: Pass, Fail, Total, Reacted, ByLevel, Last, Status (text),
-- StatusLabel (assign a TextLabel to get the text pushed into it).
State.DodgeTrainer = {On = false, Gen = 0, Speed = 70, Interval = 3, Count = 1, Spread = 12, Dist = 55, HitRadius = 2.8, Rounds = 0, Hud = true,
    Pass = 0, Fail = 0, Total = 0, Reacted = 0, Issued = 0, ByLevel = {}, Last = "", Status = "off", StatusLabel = nil}
local function ToggleDodgeTrainer()
    local T = State.DodgeTrainer
    if T.On then T.On = false T.Gen += 1 Notify("Dodge trainer off") return false end
    local D = State.Features.Dodge
    local _, h0, m0 = GetChar()
    if not (h0 and m0 and m0.Health > 0) then Notify("No character") return false end
    DodgeX.Defaults(D)
    DodgeX.Generic["JudoTrainerShot"] = true -- never let the dodge "learn" the fake shots as a real projectile type
    T.On = true
    T.Gen += 1
    local gen = T.Gen
    T.Pass, T.Fail, T.Total, T.Reacted, T.Issued, T.ByLevel, T.Last = 0, 0, 0, 0, 0, {}, ""
    T.Status = "starting"
    State.DodgeTrainerStop = function() T.On = false T.Gen += 1 end
    Notify(D.On and ("Dodge trainer ON (level " .. tostring(D.Level) .. ") - fake test shots, only you see them") or "Dodge trainer ON - Dodge is OFF, so this is a baseline: standing still = FAIL")
    SessionNote("dodge trainer ON")
    task.spawn(function()
        local lp = Players.LocalPlayer
        local folder = Instance.new("Folder")
        folder.Name = "JudoTrainer (test shots - only you see them)"
        folder.Parent = workspace
        local hud, hudLabel
        if T.Hud ~= false then
            pcall(function()
                local g = Instance.new("ScreenGui")
                g.Name = "JudoTrainerHUD"
                g.ResetOnSpawn = false
                g.DisplayOrder = 80
                g.Parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
                local l = Instance.new("TextLabel")
                l.Size = UDim2.fromOffset(520, 46)
                l.Position = UDim2.new(0.5, -260, 0, 10)
                l.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
                l.BackgroundTransparency = 0.2
                l.TextColor3 = Color3.fromRGB(255, 255, 255)
                l.TextSize = 13
                l.Font = Enum.Font.GothamBold
                l.TextWrapped = true
                l.Text = "DODGE TRAINER"
                l.Parent = g
                hud, hudLabel = g, l
            end)
        end
        local shots = {}
        local rays = RaycastParams.new()
        rays.FilterType = Enum.RaycastFilterType.Exclude
        local function summary()
            local rate = (T.Total > 0) and math.floor(T.Pass / T.Total * 100 + 0.5) or 0
            local tag = D.On and ("dodge ON, level " .. tostring(D.Level)) or "DODGE IS OFF (baseline: standing still = FAIL)"
            return ("DODGE TRAINER - fake shots, only you see them\n%s | PASS %d | FAIL %d | %d%% | dodge reacted %d%s"):format(tag, T.Pass, T.Fail, rate, T.Reacted, T.Last ~= "" and (" | last: " .. T.Last) or "")
        end
        local function makeShot(from, dir, spd, maxTravel)
            local part = Instance.new("Part")
            part.Name = "JudoTrainerShot"
            part.Shape = Enum.PartType.Ball
            part.Size = Vector3.new(1.4, 1.4, 1.4)
            part.Material = Enum.Material.Neon
            part.Color = Color3.fromRGB(255, 170, 40)
            part.Anchored = true
            part.CanCollide = false
            part.CanTouch = false
            part.CastShadow = false
            part.CFrame = CFrame.lookAt(from, from + dir)
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.fromOffset(110, 16)
            bb.StudsOffset = Vector3.new(0, 1.6, 0)
            bb.AlwaysOnTop = true
            bb.LightInfluence = 0
            bb.MaxDistance = 250
            local tl = Instance.new("TextLabel")
            tl.Size = UDim2.fromScale(1, 1)
            tl.BackgroundTransparency = 1
            tl.TextColor3 = Color3.fromRGB(255, 190, 70)
            tl.TextStrokeTransparency = 0.4
            tl.TextSize = 12
            tl.Font = Enum.Font.GothamBold
            tl.Text = "TEST SHOT"
            tl.Parent = bb
            bb.Parent = part
            part.Parent = folder
            return {part = part, pos = from, dir = dir, spd = spd, trav = 0, maxT = maxTravel, minD = math.huge, c0 = D.Count, lvl = D.Level, on = D.On}
        end
        local function spawnWave(char, hrp)
            local pos = hrp.Position
            local spd = math.clamp(math.max(tonumber(T.Speed) or 70, (D.MinSpeed or 45) + 15), 30, 200)
            local dist = math.clamp(tonumber(T.Dist) or 55, 25, math.max(30, (D.Range or 100) - 8))
            local cnt = math.clamp(math.floor(tonumber(T.Count) or 1), 1, 5)
            rays.FilterDescendantsInstances = {char, folder}
            local base
            for _ = 1, 8 do -- pick a direction with a clear line to you (a wall in between would just hide the shot)
                local ang = math.random() * math.pi * 2
                local from = pos + Vector3.new(math.cos(ang) * dist, math.random() * 3, math.sin(ang) * dist)
                if not workspace:Raycast(from, pos - from, rays) then base = from - pos break end
            end
            if not base then T.Last = "no clear line to you here (walls) - move to open ground" return false end
            local spread = math.rad(math.clamp(tonumber(T.Spread) or 12, 0, 40))
            for k = 1, cnt do
                local ang = (cnt > 1) and ((k - (cnt + 1) / 2) * spread) or 0
                local from = pos + (CFrame.fromAxisAngle(Vector3.yAxis, ang) * base)
                shots[#shots + 1] = makeShot(from, (pos - from).Unit, spd, dist + 14)
            end
            T.Issued += 1
            return true
        end
        local nextWave, lastHud, warned = tick() + 1.5, 0, false
        while State.Active and T.On and T.Gen == gen do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            local okF, errF = pcall(function()
                local char, hrp, hum = GetChar()
                local alive = hrp ~= nil and hum ~= nil and hum.Health > 0
                local now = tick()
                local hitR = math.clamp(tonumber(T.HitRadius) or 2.8, 1.5, 5)
                for i = #shots, 1, -1 do
                    local s = shots[i]
                    local step = s.spd * dt
                    local np = s.pos + s.dir * step
                    if alive then
                        local d = DodgeX.SegDist(s.pos, np, hrp.Position)
                        if d < s.minD then s.minD = d end
                    end
                    s.pos = np
                    s.trav += step
                    if s.part.Parent then s.part.CFrame = CFrame.lookAt(np, np + s.dir) end
                    if s.trav >= s.maxT or not alive then
                        table.remove(shots, i)
                        pcall(function() s.part:Destroy() end)
                        if alive and s.minD < math.huge then
                            local hit = s.minD < hitR
                            T.Total += 1
                            local rec = T.ByLevel[s.lvl]
                            if not rec then rec = {pass = 0, fail = 0, off = 0} T.ByLevel[s.lvl] = rec end
                            if hit then T.Fail += 1 rec.fail += 1 else T.Pass += 1 rec.pass += 1 end
                            if D.Count > s.c0 then T.Reacted += 1 end
                            T.Last = ("%s (closest %.1f studs%s)"):format(hit and "FAIL - it would have hit" or "PASS - missed you", s.minD, s.on and (", level " .. tostring(s.lvl)) or ", dodge off")
                        end
                    end
                end
                local rounds = math.floor(tonumber(T.Rounds) or 0)
                if alive and now >= nextWave and #shots <= 6 and (rounds <= 0 or T.Issued < rounds) then
                    nextWave = now + math.clamp(tonumber(T.Interval) or 3, 1, 10)
                    spawnWave(char, hrp)
                end
                if rounds > 0 and T.Issued >= rounds and #shots == 0 then
                    T.On = false
                    Notify(("Dodge trainer finished: PASS %d / FAIL %d"):format(T.Pass, T.Fail))
                end
                if now - lastHud > 0.2 then
                    lastHud = now
                    local txt = summary()
                    if hudLabel then hudLabel.Text = txt end
                    T.Status = (txt:gsub("\n", " | "))
                    if T.StatusLabel then T.StatusLabel.Text = T.Status end
                end
            end)
            if not okF and not warned then warned = true warn("[Judo Hub] dodge trainer error (will keep trying): " .. tostring(errF)) end
        end
        pcall(function() folder:Destroy() end)
        if hud then pcall(function() hud:Destroy() end) end
        if T.Gen == gen or not T.On then
            T.On = false
            T.Status = ("off - PASS %d / FAIL %d"):format(T.Pass, T.Fail)
            if T.StatusLabel then pcall(function() T.StatusLabel.Text = T.Status end) end
            SessionNote(("dodge trainer done: PASS %d / FAIL %d (dodge reacted %d)"):format(T.Pass, T.Fail, T.Reacted))
        end
    end)
    return true
end

-- MOUNT + MOUNT FLY ("horse fly"). Generic: a "mount" is anything you ride - a seat / vehicle your Humanoid is sitting in (SeatPart), or a model
-- your character is welded / attached to (a non-character, unanchored assembly). State.Mount: .Active() .Root() .Model() .Seat() .Name() .Info()
-- .Owner() (network-ownership text) .Refresh(force) .Pivot(cf). Pivot moves the WHOLE mount together with you (relative offsets kept, speeds zeroed)
-- when 'Move mount with me' (State.Features.MountFly.MoveWith, default ON) is on; otherwise / when not mounted it moves just your HumanoidRootPart.
-- The waypoint teleport / glide / hop / route code calls it. MOUNT FLY (Features:ToggleMountFly, toggle "MountFly"): WASD / joystick + Space / Shift fly
-- the mount with a LinearVelocity + AlignOrientation on its root part. Settings live in State.Features.MountFly (Settings > Advanced saves them).
-- NETWORK OWNERSHIP: the mount's movement only replicates to other players if YOUR client owns its physics (usually true for a mount you ride).
-- If the game anchors it or controls it on the server it may snap back; your own character's position replicates either way.
do
    local CAS = game:GetService("ContextActionService")
    local LP = Players.LocalPlayer
    local MF = {On = false, Gen = 0, Speed = 80, VSpeed = 60, Smooth = 0.5, KeepUpright = true, Hover = true, DismountStops = true, Arm = true, MoveWith = true, Status = "off"}
    State.Features.MountFly = MF
    local M = {}
    State.Mount = M
    local S = {t = 0, res = {active = false}}
    local built = {}

    local function upModel(inst)
        local p = inst and inst.Parent
        while p and not p:IsA("Model") do p = p.Parent end
        return p
    end
    local function compute()
        local char, hrp, hum = GetChar()
        local res = {char = char, active = false}
        if not (char and hrp and hrp.Parent and hum) then return res end
        local root
        local seat = hum.SeatPart
        if seat and seat.Parent then
            local ar = seat.AssemblyRootPart or seat
            if not ar:IsDescendantOf(char) then root = ar res.seat = seat res.how = "seat" end
        end
        if not root then
            local ar = hrp.AssemblyRootPart
            if ar and not ar:IsDescendantOf(char) and not ar.Anchored then root = ar res.how = "attached" end
        end
        if not root or not root:IsDescendantOf(workspace) then return res end
        local model = upModel(res.seat or root)
        while model and not root:IsDescendantOf(model) do model = upModel(model) end
        if model == char then model = nil end
        res.active, res.root, res.model, res.name = true, root, model, (model and model.Name) or root.Name
        return res
    end
    function M.Refresh(force)
        local now = os.clock()
        if force or now - S.t >= 0.2 or S.res.char ~= LP.Character then
            S.t = now
            local ok, res = pcall(compute)
            S.res = ok and res or {active = false}
        end
        return S.res
    end
    function M.Active() return M.Refresh().active == true end
    function M.Root() return M.Refresh().root end
    function M.Model() return M.Refresh().model end
    function M.Seat() return M.Refresh().seat end
    function M.Name() return M.Refresh().name end
    function M.Info() local r = M.Refresh() return r.active and ("Mounted on: " .. tostring(r.name)) or "Mounted on: nothing (sit on a mount first)" end
    -- do I appear to own the mount's physics? (text; only a guess from what a client can read)
    function M.Owner()
        local r = M.Refresh()
        if not r.active then return "not mounted" end
        local root = r.root
        if root.Anchored then return "the mount is anchored (the game holds it in place) - it cannot be flown" end
        local owned = "unknown"
        local ok, o = pcall(function() return root:GetNetworkOwner() end)
        if ok then
            owned = (o == LP) and "yes" or "no"
        else
            local fn = getgenv and getgenv().isnetworkowner
            if type(fn) == "function" then
                local ok2, v = pcall(fn, root)
                if ok2 then owned = v and "yes" or "no" end
            end
        end
        local extra = ""
        pcall(function()
            local can, why = root:CanSetNetworkOwnership()
            if can == false then extra = " (cannot be owned: " .. tostring(why) .. ")" end
        end)
        if owned == "yes" then return "you appear to own it - its movement replicates to others" .. extra end
        if owned == "no" then return "NOT yours (server or another player) - it may snap back; your own position still replicates" .. extra end
        return "unknown (this executor cannot tell) - if it snaps back the server owns it; your own position still replicates" .. extra
    end

    local function zeroVel(p)
        if p and p.Parent then
            p.AssemblyLinearVelocity = Vector3.zero
            p.AssemblyAngularVelocity = Vector3.zero
        end
    end
    -- move the rider (and the whole mount with it) so the rider's HumanoidRootPart ends at cf. Returns true, movedMount
    function M.Pivot(cf)
        local _, hrp = GetChar()
        if not (hrp and hrp.Parent) then return false end
        if MF.MoveWith ~= false then
            local r = M.Refresh()
            if r.active and r.root and r.root.Parent then
                local ok = pcall(function()
                    local delta = cf * hrp.CFrame:Inverse()
                    local model = r.model
                    if model and model.Parent then model:PivotTo(delta * model:GetPivot()) else r.root.CFrame = delta * r.root.CFrame end
                    if (hrp.Position - cf.Position).Magnitude > 3 then hrp:PivotTo(cf) end -- the rider was not carried: place the body too
                    zeroVel(r.root)
                    zeroVel(hrp)
                    built.vel = Vector3.zero
                end)
                if ok then return true, true end
            end
        end
        hrp:PivotTo(cf)
        zeroVel(hrp)
        return true, false
    end

    -- ---------- the fly ----------
    local function teardown()
        local b = built
        built = {}
        for _, k in ipairs({"lv", "ao", "att"}) do
            if b[k] then pcall(function() b[k]:Destroy() end) end
        end
        pcall(function() CAS:UnbindAction("JudoMountFlySink") end)
        if b.root and b.root.Parent then pcall(zeroVel, b.root) end
    end
    local function build(root)
        local att = Create("Attachment", {Name = "JudoMountAtt", Parent = root})
        local lv = Create("LinearVelocity", {Name = "JudoMountLV", Parent = root, Attachment0 = att, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero, MaxForce = math.huge})
        local ao = Create("AlignOrientation", {Name = "JudoMountAO", Parent = root, Attachment0 = att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 30, CFrame = root.CFrame})
        built = {root = root, att = att, lv = lv, ao = ao, vel = root.AssemblyLinearVelocity, face = root.CFrame.LookVector}
        -- Space would make you jump off the seat: swallow it while flying (Space still reads as "up" below)
        pcall(function() CAS:BindActionAtPriority("JudoMountFlySink", function() return Enum.ContextActionResult.Sink end, false, 3000, Enum.KeyCode.Space) end)
    end
    local function stepFly(dt, r, root)
        local b = built
        local cam = workspace.CurrentCamera
        if not cam then return end
        local cf = cam.CFrame
        local look, right = cf.LookVector, cf.RightVector
        local typing = UserInputService:GetFocusedTextBox() ~= nil
        local function down(k) return (not typing) and UserInputService:IsKeyDown(k) end
        local f = (down(Enum.KeyCode.W) and 1 or 0) - (down(Enum.KeyCode.S) and 1 or 0)
        local s = (down(Enum.KeyCode.D) and 1 or 0) - (down(Enum.KeyCode.A) and 1 or 0)
        local u = (down(Enum.KeyCode.Space) and 1 or 0) - ((down(Enum.KeyCode.LeftShift) or down(Enum.KeyCode.LeftControl)) and 1 or 0)
        local move = look * f + right * s
        if move.Magnitude < 0.01 and not typing then -- joystick / gamepad: Humanoid.MoveDirection (flat); look up or down to climb or dive
            local _, _, hum = GetChar()
            local md = hum and hum.MoveDirection or Vector3.zero
            if md.Magnitude > 0.05 then
                local fl = Vector3.new(look.X, 0, look.Z)
                local slope, fwd = 0, 0
                if fl.Magnitude > 0.05 then slope = math.clamp(look.Y / fl.Magnitude, -3, 3) fwd = md:Dot(fl.Unit) end
                move = md + Vector3.new(0, fwd * slope, 0)
            end
        end
        local speed = math.clamp(tonumber(MF.Speed) or 80, 10, 300)
        local vspeed = math.clamp(tonumber(MF.VSpeed) or 60, 5, 200)
        local target = (move.Magnitude > 0.01 and move.Unit * speed or Vector3.zero) + Vector3.new(0, u * vspeed, 0)
        local idle = target.Magnitude < 0.1
        local rate = 1.5 + 14 * (1 - math.clamp(tonumber(MF.Smooth) or 0.5, 0, 0.95))
        local vel = b.vel or Vector3.zero
        vel = vel:Lerp(target, 1 - math.exp(-dt * rate))
        if idle and vel.Magnitude < 0.3 then vel = Vector3.zero end
        if idle and MF.Hover == false then
            b.lv.Enabled = false -- gravity takes over
            vel = root.AssemblyLinearVelocity
        else
            b.lv.Enabled = true
            b.lv.VectorVelocity = vel
        end
        b.vel = vel
        -- face the camera: the seat (or my body when merely attached) looks where the camera looks
        local ref = r.seat
        if not ref then local _, hrp = GetChar() ref = hrp end
        if ref then
            local face = look
            if MF.KeepUpright ~= false then face = Vector3.new(look.X, 0, look.Z) end
            if face.Magnitude < 0.05 or math.abs(face.Unit.Y) > 0.98 then face = b.face else face = face.Unit end
            b.face = face
            local off = root.CFrame:ToObjectSpace(ref.CFrame)
            local offRot = off - off.Position
            b.ao.CFrame = CFrame.lookAt(Vector3.zero, face) * offRot:Inverse()
        end
        MF.Status = ("flying %s at %d st/s"):format(tostring(r.name), math.floor(vel.Magnitude + 0.5))
    end
    local function loop(gen)
        local flown, lastOwn, last = false, 0, os.clock()
        while State.Active and MF.On and MF.Gen == gen do
            RunService.Heartbeat:Wait()
            if not (State.Active and MF.On and MF.Gen == gen) then break end
            local now = os.clock()
            local dt = math.min(now - last, 0.1)
            last = now
            local quit = false
            local ok, err = pcall(function()
                local r = M.Refresh(true)
                local root = r.active and r.root
                if root and root.Anchored then
                    teardown()
                    MF.Status = "the mount is anchored by the game - it cannot be flown"
                    return
                end
                if not root then
                    if built.root then teardown() end
                    if flown then
                        flown = false
                        if MF.DismountStops ~= false then
                            quit = true
                            MF.On = false
                            MF.Gen += 1
                            MF.Status = "off (you left the mount)"
                            SyncToggle("MountFly", false)
                            Notify("Mount fly off: you left the mount")
                            return
                        end
                    end
                    MF.Status = "armed - sit on a mount to start"
                    return
                end
                if built.root ~= root or not (built.lv and built.lv.Parent == root) then
                    teardown()
                    build(root)
                    Notify("Mount fly: flying " .. tostring(r.name))
                end
                flown = true
                if now - lastOwn > 1 then lastOwn = now MF.OwnerText = M.Owner() end
                stepFly(dt, r, root)
            end)
            if not ok then
                warn("[Judo Hub] Mount fly error: " .. tostring(err))
                quit = true
                MF.On = false
                MF.Gen += 1
                MF.Status = "off (error)"
                SyncToggle("MountFly", false)
                Notify("Mount fly stopped (error, see F9)", "error")
            end
            if quit then break end
        end
        if MF.Gen == gen or not MF.On then teardown() end
    end

    function Features:ToggleMountFly(val)
        val = val and true or false
        if val == MF.On then SyncToggle("MountFly", MF.On) return end
        if not val then
            MF.On = false
            MF.Gen += 1
            teardown()
            MF.Status = "off"
            SyncToggle("MountFly", false)
            Notify("Mount fly off")
            return
        end
        if State.Features.Fly.Enabled then
            SyncToggle("MountFly", false)
            Notify("Turn Fly off first - it and Mount fly fight over the same body")
            return
        end
        if not M.Active() then
            if MF.Arm == false then
                SyncToggle("MountFly", false)
                Notify("Sit on a mount first", "error")
                return
            end
            Notify("Sit on a mount first - Mount fly is armed and starts when you mount")
        end
        teardown()
        MF.On = true
        MF.Gen += 1
        MF.Status = "armed - sit on a mount to start"
        SyncToggle("MountFly", true)
        task.spawn(loop, MF.Gen)
    end
end

-- FULLBRIGHT (toggle "Fullbright", Features:ToggleFullbright): daylight, no shadows, no fog or haze. Only on your screen.
-- If the game changes the light (day / night cycle, dark rooms) it is made bright again, and the game's latest value is what comes back on "off".
;(function()
    local L = game:GetService("Lighting")
    local FB = {On = false}
    State.Features.Fullbright = FB
    local WANT = {Brightness = 2, ClockTime = 14, FogStart = 1e6, FogEnd = 1e6, GlobalShadows = false, ExposureCompensation = 0,
        Ambient = Color3.fromRGB(178, 178, 178), OutdoorAmbient = Color3.fromRGB(178, 178, 178)}
    local held = {} -- instance -> {orig = {property = the game's value}, conns}
    local function same(a, b)
        if type(a) == "number" and type(b) == "number" then return math.abs(a - b) <= math.max(1e-3, math.abs(b) * 1e-4) end
        return a == b
    end
    local function hold(inst, want)
        if held[inst] then return end
        local h = {orig = {}, conns = {}}
        held[inst] = h
        for prop, v in pairs(want) do
            local function apply()
                if not FB.On or not State.Active then return end
                local now = inst[prop]
                if same(now, v) then return end
                h.orig[prop] = now
                inst[prop] = v
            end
            pcall(function()
                apply()
                h.conns[#h.conns + 1] = inst:GetPropertyChangedSignal(prop):Connect(function() pcall(apply) end)
            end)
        end
    end
    local function effect(inst)
        if inst:IsA("Atmosphere") then hold(inst, {Density = 0, Haze = 0, Glare = 0})
        elseif inst:IsA("ColorCorrectionEffect") then hold(inst, {Enabled = false}) end -- often used to darken the screen
    end
    local added
    function Features:ToggleFullbright(val)
        val = val and true or false
        if val ~= FB.On then
            FB.On = val
            if val then
                hold(L, WANT)
                for _, d in ipairs(L:GetDescendants()) do effect(d) end
                added = L.DescendantAdded:Connect(function(d) if FB.On then pcall(effect, d) end end)
            else
                if added then added:Disconnect() added = nil end
                for inst, h in pairs(held) do
                    for _, c in ipairs(h.conns) do c:Disconnect() end
                    for prop, v in pairs(h.orig) do pcall(function() inst[prop] = v end) end
                end
                held = {}
            end
            Notify(val and "Fullbright ON (only you see it)" or "Fullbright off")
        end
        SyncToggle("Fullbright", val)
    end
end)()

-- HORSE NOCLIP (toggle "MountNoclip", Features:ToggleMountNoclip, settings in State.Features.MountNoclip). Noclip for whatever you ride (State.Mount).
-- Riding: walls around the mount become passable for you, while the ground, slopes and anything low enough to step on stay solid, so the mount
-- never drops through the floor. Terrain stays solid while riding. Flying (Mount fly on): the mount and you pass through everything, terrain too.
-- Everything is put back when you get off, switch it off, Panic or unload. HONEST: collisions change on your side only. It works when your client
-- controls the mount (see "Network ownership" on the Move page); a mount the server moves can still be stopped by walls.
;(function()
    local N = {On = false, Gen = 0, Range = 5, FloorTol = 2.5, Status = "off"}
    State.Features.MountNoclip = N
    local world, own = {}, {} -- part -> true: things this feature made passable
    local conn, info
    local op, rp = OverlapParams.new(), RaycastParams.new()
    op.FilterType, rp.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
    op.MaxParts, rp.IgnoreWater = 250, true

    local function putBack(tbl)
        for p in pairs(tbl) do
            if p.Parent then pcall(function() p.CanCollide = true end) end
            tbl[p] = nil
        end
    end
    local function halfSize(p) -- half size of the part's upright box
        local cf, s = p.CFrame, p.Size
        local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
        return (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2,
            (math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2,
            (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
    end
    -- parts, size and exclusion list of the mount (looked up again every second or when the mount changes)
    local function mountInfo(r, char)
        if info and info.root == r.root and info.char == char and os.clock() - info.t < 1 then return info end
        local parts, seen = {}, {}
        local function add(p)
            if p:IsA("BasePart") and not p:IsA("Terrain") and not seen[p] and not p.Anchored then seen[p] = true parts[#parts + 1] = p end
        end
        for _, p in ipairs(r.root:GetConnectedParts(true)) do add(p) end
        add(r.root)
        local model = r.model
        if model and model.Parent then
            local d = model:GetDescendants()
            if #d < 1500 then for _, p in ipairs(d) do add(p) end end -- also wheels and other hinged pieces
        end
        for _, p in ipairs(char:GetDescendants()) do add(p) end
        info = {root = r.root, char = char, t = os.clock(), parts = parts, ex = {char, table.unpack(parts)}}
        return info
    end

    -- pure: is a part with this top (Y), under or beside a mount standing at feetY, ground to stand on?
    function N.IsFloor(top, feetY, tol) return top - feetY <= tol end

    local function step()
        local char, hrp, hum = GetChar()
        local r = State.Mount.Refresh()
        if not (char and hrp and hum and hum.Health > 0 and r.active and r.root and r.root.Parent) then
            putBack(world) putBack(own) info = nil
            N.Status = "waiting: get on your horse"
            return
        end
        local m = mountInfo(r, char)
        if State.Features.MountFly.On then
            putBack(world)
            for _, p in ipairs(m.parts) do
                if p.Parent and p.CanCollide then own[p] = true p.CanCollide = false end
            end
            N.Status = "flying: " .. tostring(r.name) .. " passes through everything"
            return
        end
        putBack(own)
        local pos = r.root.Position
        local bottom, reach = pos.Y, 2
        for _, p in ipairs(m.parts) do
            if p.Parent and not p:IsDescendantOf(char) then
                local hx, hy, hz = halfSize(p)
                local o = p.Position - pos
                bottom = math.min(bottom, p.Position.Y - hy)
                reach = math.max(reach, math.abs(o.X) + hx, math.abs(o.Z) + hz)
            end
        end
        reach = math.min(reach, 15)
        op.FilterDescendantsInstances, rp.FilterDescendantsInstances = m.ex, m.ex
        -- the ground under and around the mount: always solid. A tilted surface is a slope and may be higher; a flat one must be low enough to step on
        local floors, feetY = {}, bottom
        local from = Vector3.new(pos.X, pos.Y + 1, pos.Z)
        local down = Vector3.new(0, -(pos.Y + 1 - bottom + 8), 0)
        for i, o in ipairs({Vector3.zero, Vector3.new(reach, 0, 0), Vector3.new(-reach, 0, 0), Vector3.new(0, 0, reach), Vector3.new(0, 0, -reach)}) do
            local hit = workspace:Raycast(from + o, down, rp)
            if hit then
                if i == 1 then feetY = math.min(hit.Position.Y, bottom + 1) end
                if i == 1 or (hit.Normal.Y > 0.5 and hit.Normal.Y < 0.98) or N.IsFloor(hit.Position.Y, feetY, N.FloorTol) then floors[hit.Instance] = true end
            end
        end
        local speed = r.root.AssemblyLinearVelocity.Magnitude
        local near, n = {}, 0
        for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, reach + math.clamp(N.Range, 2, 20) + math.min(speed * 0.1, 15), op)) do
            if not p:IsA("Terrain") and (world[p] or p.CanCollide) then
                local _, hy = halfSize(p)
                local solid = floors[p] or N.IsFloor(p.Position.Y + hy, feetY, N.FloorTol)
                if not solid and not world[p] then
                    local mdl = p:FindFirstAncestorOfClass("Model")
                    solid = mdl ~= nil and mdl:FindFirstChildOfClass("Humanoid") ~= nil -- never other players, NPCs or their mounts
                end
                if not solid then
                    near[p] = true
                    world[p] = true
                    p.CanCollide = false
                    n += 1
                end
            end
        end
        for p in pairs(world) do
            if not near[p] then
                if p.Parent then pcall(function() p.CanCollide = true end) end
                world[p] = nil
            end
        end
        N.Status = ("riding %s: %d wall part(s) open, ground stays solid"):format(tostring(r.name), n)
    end

    function Features:ToggleMountNoclip(val)
        val = val and true or false
        if val == N.On then SyncToggle("MountNoclip", val) return end
        N.On = val
        N.Gen += 1
        local gen = N.Gen
        if conn then conn:Disconnect() conn = nil end
        if val then
            N.Status = "starting"
            local errs = 0
            conn = RunService.Stepped:Connect(function()
                if N.Gen ~= gen then return end
                if not State.Active then Features:ToggleMountNoclip(false) return end
                local ok, err = pcall(step)
                if ok then errs = 0 return end
                errs += 1
                if errs == 1 then warn("[Judo Hub] Horse noclip error: " .. tostring(err)) end
                if errs >= 30 then
                    Notify("Horse noclip turned off (internal error, see F9)", "error")
                    Features:ToggleMountNoclip(false)
                end
            end)
            Notify(State.Mount.Active() and "Horse noclip ON" or "Horse noclip ON: starts when you get on your horse")
        else
            local last = info
            putBack(world) putBack(own)
            info = nil
            N.Status = "off"
            pcall(function() -- switched off inside a wall: lift you and the mount out
                local _, hrp = GetChar()
                if not (last and hrp and State.Mount.Active() and last.root.Parent) then return end
                op.FilterDescendantsInstances = last.ex
                local function blocked(up)
                    for _, p in ipairs(workspace:GetPartBoundsInBox(hrp.CFrame + Vector3.new(0, up, 0), Vector3.new(2.4, 4, 2.4), op)) do
                        if p.CanCollide then return true end
                    end
                    return false
                end
                if not blocked(0) then return end
                for i = 1, 40 do
                    if not blocked(i * 3) then State.Mount.Pivot(hrp.CFrame + Vector3.new(0, i * 3, 0)) return end
                end
            end)
            Notify("Horse noclip off")
        end
        SyncToggle("MountNoclip", val)
    end
end)()

-- SAFE NOCLIP (toggle "SafeNoclip", Features:ToggleSafeNoclip, settings in State.Features.SafeNoclip, API State.SafeNoclipAPI).
-- Noclip like the plain one (CanCollide off on your character parts, restored exactly on off) PLUS safety checks every Heartbeat (Gen-guarded, pcall'd):
--   GROUND: a downward ray (ignores your body, non-solid and >90% transparent parts, players, roofs above your chest) + a ground memory (last spot you
--     stood on solid, non-hazard ground, not inside a wall). No ground within 'Void depth' for longer than 'Grace', or below the lowest ground seen
--     (minus 60) and below the kill height + 50 -> PivotTo the ground memory (mount-aware), velocity zeroed, toast. Fly / Mount fly / seats only count
--     as 'ground lost' while you are also falling. Stabilizer ON with a remembered spot handles its own void zone, so the two never both pull you.
--   SOFT GROUND (Stay on ground, off while 'Fly through walls' is on): within Hover height of the floor and not rising (Space / jump / upward speed) you
--     are eased back up instead of sinking in. You walk through walls at floor level but cannot drop below the floor.
--   UNREALISTIC SCENARIOS (each its own toggle): speed spike (clamped), position jump in one frame (undone; 3 in 5 s = the game is moving you, accepted),
--     rapid fall with no ground (braked), stuck inside terrain / a big solid (pushed to the nearest open spot, then ground memory), leaving the
--     map range or a NaN position (returned), 3 damage ticks in 3 s while inside walls (noclip turned off). Your own teleports (waypoints, TeleportTo,
--     safe returns, stabilizer) open a short immunity window through State.SNCNote(secs); fly / seat / vehicle / fling / spin speeds are never clamped.
--   LEVELS (setting 'Level' 1-5, default 3; API.SetLevel(n), API.Levels[n] = {name, desc, f = fields}): each level is a preset of the individual settings
--     below; every setting stays adjustable afterwards and API.LevelTag() then says 'Custom'. 5 = Paranoid also pauses noclip (collisions back on) while no
--     ground is within 12 studs, returns you to the ground memory on any anomaly, and shows a small on-screen status label (removed on off / Panic / unload).
--   Options: AutoOff seconds (0 = never), OffOnRespawn. Status line: 'L3 Balanced | ground OK | last good spot 3.2s ago | returns 0'.
-- HONEST: your noclip and every return are REAL moves of your own character - other players see you walk through walls and see the returns as teleports;
-- the game can still kill or kick you for illegal movement. 'Safe' = safe against falling out of the map, not undetectable. The stuck check runs 5x/s.
do
    local RS = game:GetService("RunService")
    local LV_NAMES = {"Light", "Basic", "Balanced", "Strict", "Paranoid"}
    local LV_DESC = {
        "Void rescue and NaN / out-of-map return only (very loose speed and jump limits).",
        "Light + pushes you out of solid terrain and brakes rapid falls.",
        "Basic + stays on the floor (soft ground), speed clamp 120, jump limit 150.",
        "Balanced + damage-in-walls auto-off, tighter limits, shorter grace, auto-off after 120 s.",
        "Strict + noclip pauses without ground within 12 studs, returns on any anomaly, HUD label, auto-off after 60 s.",
    }
    local LV_DIFF = {
        {VoidDepth = 120, Grace = 0.8, StayOnGround = false, HoverHeight = 4.5, DetSpeed = true, MaxSpeed = 400, DetJump = true, MaxJump = 500,
            DetFall = false, FallBrake = 60, DetStuck = false, DetRange = true, MaxRange = 3000, DetDamage = false, AutoOff = 0, OffOnRespawn = true,
            NeedGround = false, ReturnAll = false, Hud = false},
        {DetStuck = true, DetFall = true, FallBrake = 100, MaxSpeed = 250, MaxJump = 300},
        {StayOnGround = true, MaxSpeed = 120, MaxJump = 150, VoidDepth = 60, FallBrake = 60},
        {DetDamage = true, MaxSpeed = 80, MaxJump = 80, VoidDepth = 35, FallBrake = 60, Grace = 0.5, OffOnRespawn = true, AutoOff = 120},
        {NeedGround = true, ReturnAll = true, Hud = true, MaxSpeed = 50, MaxJump = 40, VoidDepth = 20, FallBrake = 40, Grace = 0.4, AutoOff = 60},
    }
    local LV = {}
    do
        local acc = {}
        for i = 1, 5 do
            for k, v in pairs(LV_DIFF[i]) do acc[k] = v end
            local c = {}
            for k, v in pairs(acc) do c[k] = v end
            LV[i] = {name = LV_NAMES[i], desc = LV_DESC[i], f = c}
        end
    end
    local SNC = {On = false, Gen = 0, Level = 3, FlyThroughWalls = false, Status = "off", Returns = 0}
    for k, v in pairs(LV[3].f) do SNC[k] = v end
    State.Features.SafeNoclip = SNC
    local API = {Levels = LV}
    State.SafeNoclipAPI = API
    local R = {}
    local orig = setmetatable({}, {__mode = "k"})
    local conns = {}
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.IgnoreWater = true
    local ign = {}
    local op = OverlapParams.new()
    op.FilterType = Enum.RaycastFilterType.Exclude
    local LIFT = 3
    local DIRS = {Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)}

    function API.SetLevel(n)
        n = math.clamp(math.floor((tonumber(n) or 3) + 0.5), 1, 5)
        SNC.Level = n
        for k, v in pairs(LV[n].f) do SNC[k] = v end
        return n
    end
    function API.IsCustom()
        local lv = LV[math.clamp(math.floor(tonumber(SNC.Level) or 3), 1, 5)]
        for k, v in pairs(lv.f) do
            if SNC[k] ~= v then return true end
        end
        return false
    end
    function API.LevelTag()
        local n = math.clamp(math.floor(tonumber(SNC.Level) or 3), 1, 5)
        return ("L%d %s"):format(n, API.IsCustom() and "Custom" or LV[n].name)
    end
    function API.Note(secs) R.Immune = math.max(R.Immune or 0, os.clock() + (secs or 1.2)) end
    State.SNCNote = API.Note

    local function validVec(v) return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e7 and math.abs(v.Y) < 1e7 and math.abs(v.Z) < 1e7 end
    local function toast(key, msg)
        local t = os.clock()
        R.toast = R.toast or {}
        if t - (R.toast[key] or -9) < 2 then return end
        R.toast[key] = t
        Notify(msg)
    end
    -- first solid hit along a ray: skips your body, non-collidable / transparent parts, other players and (maxY) anything above that height
    local function cast(char, origin, dir, maxY)
        for i = #ign, 2, -1 do ign[i] = nil end
        ign[1] = char
        rp.FilterDescendantsInstances = ign
        for _ = 1, 6 do
            local r = workspace:Raycast(origin, dir, rp)
            if not r then return nil end
            local p = r.Instance
            local skip = (not p.CanCollide) or p.Transparency > 0.9 or (maxY ~= nil and r.Position.Y > maxY)
            if not skip then
                local m = p:FindFirstAncestorOfClass("Model")
                if m and m:FindFirstChildOfClass("Humanoid") then skip = true end
            end
            if not skip then return r end
            ign[#ign + 1] = p
            rp.FilterDescendantsInstances = ign
        end
        return nil
    end
    local function standOffset(hum, hrp)
        local o = hum.HipHeight + hrp.Size.Y / 2
        if o < 2.5 then o = 3 end
        return o
    end
    -- inside terrain / a big solid? all 6 rays hit within 1 stud, or the point lies deep inside a solid part at least 6 studs thick
    local function insideSolid(char, pos)
        local n = 0
        for _, d in ipairs(DIRS) do
            if cast(char, pos, d) then n += 1 end
        end
        if n >= 6 then return true end
        op.FilterDescendantsInstances = {char}
        local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(pos, 0.5, op) end)
        if not ok or type(parts) ~= "table" then return false end
        for _, p in ipairs(parts) do
            if p.CanCollide and p.Transparency <= 0.9 then
                local m = p:FindFirstAncestorOfClass("Model")
                if not (m and m:FindFirstChildOfClass("Humanoid")) then
                    local s = p.Size
                    if math.min(s.X, s.Y, s.Z) >= 6 then
                        local lp = p.CFrame:PointToObjectSpace(pos)
                        if math.abs(lp.X) < s.X / 2 - 1.5 and math.abs(lp.Y) < s.Y / 2 - 1.5 and math.abs(lp.Z) < s.Z / 2 - 1.5 then return true end
                    end
                end
            end
        end
        return false
    end
    local function fallbackCF()
        local sn = State.SafeNet
        if sn and sn.Last then return sn.Last + Vector3.new(0, 3, 0) end
        if Stabilizer.Safe then return Stabilizer.Safe + Vector3.new(0, 3, 0) end
        local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
        if sp then return sp.CFrame + Vector3.new(0, sp.Size.Y / 2 + 3, 0) end
        return nil
    end
    local function moveTo(hrp, cf)
        API.Note(1.5)
        local M = State.Mount
        local ok = false
        if M and M.Pivot then ok = pcall(M.Pivot, cf) end
        if not ok then pcall(function() hrp:PivotTo(cf) end) end
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        R.lastCF = cf
    end
    local function pullBack(hrp, why)
        local t = os.clock()
        if t < (R.cool or 0) then return end
        local target = R.mem or fallbackCF()
        if not target then
            Notify("Safe noclip: " .. why .. " but no safe spot is known yet - turned off")
            Features:ToggleSafeNoclip(false)
            return
        end
        R.cool = t + 1
        R.noGroundSince = nil
        R.stuckN = 0
        SNC.Returns += 1
        local rets = R.rets
        rets[#rets + 1] = t
        while rets[1] and t - rets[1] > 30 do table.remove(rets, 1) end
        moveTo(hrp, target + Vector3.new(0, 0.3, 0))
        SessionNote("safe noclip return: " .. why)
        Notify("Safe noclip: " .. why .. ", returned you")
        if #rets >= 5 then
            Notify("Safe noclip: returned 5 times in 30 s - turned off (something keeps moving you)", "error")
            Features:ToggleSafeNoclip(false)
        end
    end
    local function resolveStuck(char, hrp)
        local t = os.clock()
        local list = R.stuckList
        list[#list + 1] = t
        while list[1] and t - list[1] > 10 do table.remove(list, 1) end
        if #list > 3 then
            R.stuckList = {}
            pullBack(hrp, "stuck inside solid ground")
            return
        end
        for dist = 3, 45, 3 do
            for _, d in ipairs(DIRS) do
                local cf = hrp.CFrame + d * dist
                if not State.HrpBlocked(char, cf) and not insideSolid(char, cf.Position) then
                    moveTo(hrp, cf)
                    Notify("Safe noclip: you were inside solid ground, pushed you out")
                    return
                end
            end
        end
        pullBack(hrp, "stuck inside solid ground")
    end

    local function partsOf(char)
        if R.partsChar ~= char then
            for _, c in ipairs(R.cc or {}) do c:Disconnect() end
            R.cc = {
                char.DescendantAdded:Connect(function(v) if v:IsA("BasePart") then R.dirty = true end end),
                char.DescendantRemoving:Connect(function(v) if v:IsA("BasePart") then R.dirty = true end end),
            }
            R.partsChar, R.dirty = char, true
        end
        if R.dirty then
            R.dirty = false
            local list = {}
            for _, v in ipairs(char:GetDescendants()) do
                if v:IsA("BasePart") then list[#list + 1] = v end
            end
            R.parts = list
        end
        return R.parts
    end
    local function restoreCollisions()
        for part in pairs(orig) do
            if part.Parent then part.CanCollide = true end
        end
        table.clear(orig)
    end
    local function collideStep()
        if not SNC.On then return end
        if R.paused then restoreCollisions() return end -- Paranoid: no ground nearby = solid again
        local char = GetChar()
        if not char then return end
        for _, v in ipairs(partsOf(char)) do
            if v.CanCollide then
                orig[v] = true
                v.CanCollide = false
            end
        end
    end
    -- Paranoid level: a small on-screen status label (only created while SNC.Hud and the feature are on)
    local function hudUpdate()
        if SNC.Hud and SNC.On then
            if not (R.hud and R.hud.Parent) then
                pcall(function()
                    local g = Instance.new("ScreenGui")
                    g.Name = "JudoSafeNoclipHud"
                    g.ResetOnSpawn = false
                    local l = Instance.new("TextLabel")
                    l.Size = UDim2.new(0, 330, 0, 20)
                    l.Position = UDim2.new(0.5, -165, 0, 4)
                    l.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
                    l.BackgroundTransparency = 0.35
                    l.TextColor3 = Color3.fromRGB(230, 230, 240)
                    l.TextSize = 12
                    l.Font = Enum.Font.Code
                    l.Parent = g
                    local holder = gethui and select(2, pcall(gethui))
                    if typeof(holder) ~= "Instance" then holder = Players.LocalPlayer:FindFirstChild("PlayerGui") end
                    if holder then
                        g.Parent = holder
                        R.hudGui, R.hud = g, l
                    else
                        g:Destroy()
                    end
                end)
            end
            if R.hud then R.hud.Text = "Safe noclip " .. SNC.Status end
        elseif R.hudGui then
            pcall(function() R.hudGui:Destroy() end)
            R.hudGui, R.hud = nil, nil
        end
    end

    local function step()
        local char, hrp, hum = GetChar()
        if not (char and hrp and hrp.Parent and hum) then return end
        local t = os.clock()
        if R.char ~= char then
            if R.char ~= nil and SNC.OffOnRespawn then
                Notify("Safe noclip turned off (you respawned)")
                Features:ToggleSafeNoclip(false)
                return
            end
            R.char, R.lastCF, R.mem, R.memT, R.origin, R.noGroundSince, R.lastHP = char, nil, nil, nil, nil, nil, nil
            R.dmg, R.stuckN, R.Immune = {}, 0, t + 1.5
        end
        if SNC.AutoOff > 0 and t - R.startT >= SNC.AutoOff then
            Notify("Safe noclip: turned off after " .. SNC.AutoOff .. " s")
            Features:ToggleSafeNoclip(false)
            return
        end
        if hum.Health <= 0 then R.lastCF = nil R.lastHP = nil return end
        local F = State.Features
        if F.Invis and F.Invis.On then R.lastCF = nil R.noGroundSince = nil return end -- invisibility hides your body under the map on purpose
        local pos = hrp.Position
        if not validVec(pos) then
            pullBack(hrp, "your position went invalid")
            return
        end
        local vel = hrp.AssemblyLinearVelocity
        if not validVec(vel) then
            vel = Vector3.zero
            hrp.AssemblyLinearVelocity = vel
        end
        R.origin = R.origin or pos
        local immune = t < (R.Immune or 0)
        local seated = hum.SeatPart ~= nil
        local mounted = seated or (State.Mount ~= nil and State.Mount.Active())
        local flying = F.Fly.Enabled or (F.MountFly ~= nil and F.MountFly.On)
        local fling = F.Fling.Enabled or F.Fling.Busy
        local own = flying or mounted or fling or F.Spin.On or F.Vehicle.On or FollowX.On or tick() < DodgeNC.Until

        -- (f) damage while inside walls
        local hp = hum.Health
        if SNC.DetDamage and R.lastHP and hp < R.lastHP - 0.01 and State.HrpBlocked(char, hrp.CFrame) then
            local d = R.dmg
            d[#d + 1] = t
            while d[1] and t - d[1] > 3 do table.remove(d, 1) end
            if #d >= 3 then
                R.dmg = {}
                Notify("Safe noclip turned off: you keep taking damage inside walls", "error")
                Features:ToggleSafeNoclip(false)
                return
            end
        end
        R.lastHP = hp

        -- ground detection
        local stand = standOffset(hum, hrp)
        local hit = cast(char, pos + Vector3.new(0, LIFT, 0), Vector3.new(0, -(SNC.VoidDepth + LIFT), 0), pos.Y + 1.2)
        local airFloor = hum.FloorMaterial == Enum.Material.Air
        local dGround = hit and (pos.Y - hit.Position.Y) or nil
        local nearGround = dGround ~= nil and dGround <= 6
        local supported = (not airFloor) or nearGround
        if nearGround then R.minGroundY = math.min(R.minGroundY or math.huge, hit.Position.Y) end
        if nearGround and not mounted and t - (R.memCheck or 0) >= 0.25 then
            R.memCheck = t
            local inst = hit.Instance
            if Vector3.new(vel.X, 0, vel.Z).Magnitude < 60 and vel.Y > -40 and pos.Y > State.FallY() + 100 and not hum.PlatformStand
                and hit.Material ~= Enum.Material.CrackedLava and not (DodgeX.Hazard and DodgeX.Hazard(inst))
                and (inst.Anchored or inst.AssemblyLinearVelocity.Magnitude < 1) then
                local gcf = CFrame.new(pos.X, hit.Position.Y + stand, pos.Z) * (hrp.CFrame - hrp.CFrame.Position)
                if not State.HrpBlocked(char, gcf) then R.mem, R.memT = gcf, t end
            end
        end
        -- Paranoid: noclip only works with ground within 12 studs (otherwise it pauses and you are solid again)
        if SNC.NeedGround and not (flying or mounted) and not immune then
            local far = not (dGround ~= nil and dGround <= 12)
            if far and not R.paused and not State.HrpBlocked(char, hrp.CFrame) then R.paused = true
            elseif not far then R.paused = false end
        else
            R.paused = false
        end
        local noGround = (not supported) and hit == nil
        if noGround and not immune then R.noGroundSince = R.noGroundSince or t else R.noGroundSince = nil end
        local lostFor = R.noGroundSince and (t - R.noGroundSince) or 0
        local lost = lostFor > SNC.Grace and (not (flying or mounted) or vel.Y < -40)
        local fy = State.FallY()
        local voidLine = fy + 50
        if R.minGroundY then voidLine = math.min(voidLine, R.minGroundY - 60) end
        local inVoid = pos.Y < voidLine and not immune
        local stabDefer = Stabilizer.On and Stabilizer.AntiVoid and Stabilizer.Safe ~= nil and pos.Y < fy + 60
        if (lost or inVoid) and not stabDefer then
            pullBack(hrp, lost and "ground lost" or "fell below the map")
            return
        end

        -- relocation by one of your own teleports: forget the old ground memory
        if R.lastCF and immune and (pos - R.lastCF.Position).Magnitude > SNC.MaxJump then
            R.mem, R.memT, R.origin, R.noGroundSince = nil, nil, pos, nil
        end
        -- (e) map range
        if SNC.DetRange and not immune and R.origin and (pos - R.origin).Magnitude > SNC.MaxRange then
            pullBack(hrp, "you left the map range")
            return
        end
        -- (b) position jump
        if SNC.DetJump and R.lastCF and not immune and not fling then
            if (pos - R.lastCF.Position).Magnitude > SNC.MaxJump then
                local j = R.jumps
                j[#j + 1] = t
                while j[1] and t - j[1] > 5 do table.remove(j, 1) end
                if #j >= 3 then
                    R.jumps = {}
                    R.mem, R.memT, R.origin = nil, nil, pos
                    toast("jumpacc", "Safe noclip: the game keeps moving you - accepting your new spot")
                else
                    moveTo(hrp, R.lastCF)
                    SNC.Returns += 1
                    toast("jump", "Safe noclip: sudden position jump undone")
                    return
                end
            end
        end
        -- (a) speed spike
        if SNC.DetSpeed and not own and not immune then
            local hmag = Vector3.new(vel.X, 0, vel.Z).Magnitude
            local lim = math.max(SNC.MaxSpeed, hum.WalkSpeed * 2 + 20)
            local jv = math.max(hum.JumpPower, math.sqrt(2 * workspace.Gravity * math.max(hum.JumpHeight, 0)))
            local vlim = math.max(lim, jv * 1.6 + 40)
            if hmag > lim or vel.Y > vlim then
                local kh = hmag > lim and lim / hmag or 1
                hrp.AssemblyLinearVelocity = Vector3.new(vel.X * kh, vel.Y > vlim and vlim or vel.Y, vel.Z * kh)
                toast("speed", "Safe noclip: speed spike clamped")
                if SNC.ReturnAll and R.mem then pullBack(hrp, "speed spike") return end
                if kh < 0.34 and R.lastCF then moveTo(hrp, R.lastCF) return end
            end
        end
        -- (c) rapid fall with no ground
        if SNC.DetFall and not fling and vel.Y < -(SNC.FallBrake + 90) and hit == nil then
            hrp.AssemblyLinearVelocity = Vector3.new(vel.X, -SNC.FallBrake, vel.Z)
            toast("fall", "Safe noclip: rapid fall braked")
            if SNC.ReturnAll and R.mem then pullBack(hrp, "rapid fall") return end
        end
        -- (d) stuck inside terrain / a big solid
        if SNC.DetStuck and not mounted and not immune and t - (R.stuckT or 0) >= 0.2 then
            R.stuckT = t
            if insideSolid(char, pos) then R.stuckN += 1 else R.stuckN = 0 end
            if R.stuckN >= 2 then
                R.stuckN = 0
                resolveStuck(char, hrp)
                return
            end
        end
        -- soft ground: do not sink into the floor
        if SNC.StayOnGround and not SNC.FlyThroughWalls and not mounted and dGround ~= nil and dGround <= SNC.HoverHeight then
            local rising = State.KeysDown[Enum.KeyCode.Space] or hum.Jump or vel.Y > 3
            local deficit = stand - dGround
            if not rising and deficit > 0.15 then
                local lift = math.min(deficit * 0.35 + 0.05, 0.8)
                hrp.CFrame = hrp.CFrame + Vector3.new(0, lift, 0)
                if vel.Y < 0 then hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z) end
                pcall(function()
                    if hum:GetState() == Enum.HumanoidStateType.Freefall then hum:ChangeState(Enum.HumanoidStateType.Running) end
                end)
            end
        end
        R.lastCF = hrp.CFrame
        if t - (R.statT or 0) >= 0.2 then
            R.statT = t
            local g = R.paused and "paused (no ground within 12)" or (supported and "ground OK" or (noGround and ("no ground %.1fs"):format(lostFor) or "airborne"))
            local m = R.memT and ("last good spot %.1fs ago"):format(t - R.memT) or "no good spot yet"
            SNC.Status = ("%s | %s | %s | returns %d"):format(API.LevelTag(), g, m, SNC.Returns)
            hudUpdate()
        end
    end

    function Features:ToggleSafeNoclip(val)
        val = val and true or false
        if val == SNC.On then SyncToggle("SafeNoclip", val) return end
        SNC.Gen += 1
        local gen = SNC.Gen
        if val then
            local char, hrp, hum = GetChar()
            if not (char and hrp and hum and hum.Health > 0) then
                SyncToggle("SafeNoclip", false)
                Notify("Safe noclip: no living character yet", "error")
                return
            end
            if State.Features.Noclip.Enabled then Features:ToggleNoclip(false) end
            SNC.On = true
            SNC.Returns = 0
            SNC.Status = "starting"
            local t0 = os.clock()
            R = {char = char, startT = t0, dirty = true, dmg = {}, jumps = {}, rets = {}, stuckList = {}, toast = {}, stuckN = 0,
                Immune = t0 + 0.5, origin = hrp.Position, lastHP = hum.Health}
            for i = #conns, 1, -1 do conns[i]:Disconnect() conns[i] = nil end
            conns[1] = RS.Stepped:Connect(function()
                if SNC.Gen ~= gen then return end
                pcall(collideStep)
            end)
            local errs = 0
            conns[2] = RS.Heartbeat:Connect(function()
                if SNC.Gen ~= gen or not SNC.On then return end
                if not State.Active then Features:ToggleSafeNoclip(false) return end
                local ok, err = pcall(step)
                if ok then
                    errs = 0
                else
                    errs += 1
                    if errs == 1 then warn("[Judo Hub] Safe noclip error: " .. tostring(err)) end
                    if errs >= 30 then
                        Notify("Safe noclip turned off (internal error, see F9)", "error")
                        Features:ToggleSafeNoclip(false)
                    end
                end
            end)
            Notify("Safe noclip ON (" .. API.LevelTag() .. "; others see you walk through walls)")
            SyncToggle("SafeNoclip", true)
        else
            SNC.On = false
            for i = #conns, 1, -1 do conns[i]:Disconnect() conns[i] = nil end
            pcall(function()
                local char, hrp = GetChar()
                if char and hrp and hrp.Parent then
                    local moved = false
                    if hrp.Position.Y < State.FallY() + 80 and R.mem then
                        moveTo(hrp, R.mem)
                    elseif State.HrpBlocked(char, hrp.CFrame) then
                        for i = 1, 40 do
                            local cf = hrp.CFrame + Vector3.new(0, i * 3, 0)
                            if not State.HrpBlocked(char, cf) then moveTo(hrp, cf) moved = true break end
                        end
                        if not moved and R.mem then moveTo(hrp, R.mem) end
                    end
                end
            end)
            restoreCollisions()
            for _, c in ipairs(R.cc or {}) do c:Disconnect() end
            if R.hudGui then pcall(function() R.hudGui:Destroy() end) end
            R.cc, R.partsChar, R.parts, R.hudGui, R.hud, R.paused = nil, nil, nil, nil, nil, false
            SNC.Status = "off"
            Notify("Safe noclip off")
            SyncToggle("SafeNoclip", false)
        end
    end

    -- your own teleports through the mount-aware pivot open the immunity window too
    local M = State.Mount
    if M and M.Pivot and not M.SNCWrapped then
        local base = M.Pivot
        M.SNCWrapped = true
        M.Pivot = function(cf, ...)
            API.Note(1.2)
            return base(cf, ...)
        end
    end
end

-- WALL NOCLIP (toggle "WallNoclip", Features:ToggleWallNoclip, settings in State.Features.WallNoclip).
-- Walk / run through WALLS only: every Stepped frame, solid parts inside 'Range' studs of you are classified. FLOOR-level parts stay solid (the part you
-- stand on, anything whose top is within 'Floor tolerance' of your feet, steps / thin platforms unless 'Pass thin floors'), CEILINGS stay solid unless
-- 'Pass ceilings', Terrain is never touched, other players' bodies are never touched. Everything else (walls) gets CanCollide=false and is put back
-- exactly when you move away, toggle off, die / respawn, Panic, or the hub unloads. Own scope (own local budget); no new top-level locals.
-- HONEST: CanCollide changes are client-side only; other players simply see you walk through the wall (your position replicates) and the game's
-- anti-cheat may notice. Cannot be combined with Noclip / Safe noclip (turning one on turns the others off).
;(function()
    local RS = game:GetService("RunService")
    local W = {On = false, Gen = 0, Range = 6, FloorTol = 1.5, PassCeilings = false, PassThinFloors = false, Status = "off"}
    State.Features.WallNoclip = W
    local saved = {}   -- part -> its original CanCollide
    local conn, lastChar
    local op = OverlapParams.new()
    op.FilterType = Enum.RaycastFilterType.Exclude
    op.MaxParts = 150
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.IgnoreWater = true

    local function restoreAll()
        for p, was in pairs(saved) do
            if p.Parent then pcall(function() p.CanCollide = was end) end
        end
        saved = {}
    end

    local function step()
        local char, hrp, hum = GetChar()
        if not (char and hrp and hum and hrp.Parent) or hum.Health <= 0 then
            restoreAll() lastChar = nil W.Status = "waiting for character"
            return
        end
        if char ~= lastChar then restoreAll() lastChar = char end
        local pos = hrp.Position
        local feetOff = (hum.RigType == Enum.HumanoidRigType.R6) and 3 or (hum.HipHeight + hrp.Size.Y / 2)
        local feetY = pos.Y - feetOff
        local tol = math.clamp(tonumber(W.FloorTol) or 1.5, 0.2, 6)
        local range = math.clamp(tonumber(W.Range) or 6, 2, 20)
        -- the part under your feet (always stays solid)
        rp.FilterDescendantsInstances = {char}
        local standing
        local okR, r = pcall(function() return workspace:Raycast(pos, Vector3.new(0, -(feetOff + 2.5), 0), rp) end)
        if okR and r then standing = r.Instance end
        op.FilterDescendantsInstances = {char}
        local okP, found = pcall(function() return workspace:GetPartBoundsInRadius(pos, range, op) end)
        if not okP or type(found) ~= "table" then return end
        local seen, nWall = {}, 0
        for _, p in ipairs(found) do
            if p:IsA("BasePart") and not p:IsA("Terrain") then
                seen[p] = true
                local already = saved[p] ~= nil
                if already or p.CanCollide then
                    local solid = false
                    if p == standing then
                        solid = true
                    else
                        local cf, sz = p.CFrame, p.Size
                        local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
                        local hy = (math.abs(rx.Y) * sz.X + math.abs(ry.Y) * sz.Y + math.abs(rz.Y) * sz.Z) / 2
                        local hx = (math.abs(rx.X) * sz.X + math.abs(ry.X) * sz.Y + math.abs(rz.X) * sz.Z) / 2
                        local hz = (math.abs(rx.Z) * sz.X + math.abs(ry.Z) * sz.Y + math.abs(rz.Z) * sz.Z) / 2
                        local top, bottom = cf.Position.Y + hy, cf.Position.Y - hy
                        if top - feetY <= tol then
                            solid = true -- ground level or lower = floor
                        else
                            local flat = hy * 2 <= 3 and math.min(hx, hz) * 2 >= 4
                            if flat then
                                if bottom >= pos.Y then
                                    solid = not W.PassCeilings -- ceiling
                                else
                                    solid = not W.PassThinFloors -- step / thin platform
                                end
                            end
                        end
                        if not solid and not already then
                            local m = p:FindFirstAncestorOfClass("Model")
                            if m and m:FindFirstChildOfClass("Humanoid") then solid = true end -- never other players / NPC bodies
                        end
                    end
                    if solid then
                        if already then pcall(function() p.CanCollide = saved[p] end) saved[p] = nil end
                    else
                        if not already then saved[p] = p.CanCollide end
                        p.CanCollide = false
                        nWall += 1
                    end
                end
            end
        end
        for p, was in pairs(saved) do
            if not seen[p] or not p.Parent then
                if p.Parent then pcall(function() p.CanCollide = was end) end
                saved[p] = nil
            end
        end
        local n = 0
        for _ in pairs(saved) do n += 1 end
        W.Status = ("%d part(s) passable | range %.0f | floors solid"):format(n, range)
    end

    function Features:ToggleWallNoclip(val)
        val = val and true or false
        if val == W.On then SyncToggle("WallNoclip", val) return end
        W.Gen += 1
        local gen = W.Gen
        if conn then conn:Disconnect() conn = nil end
        if val then
            local char, hrp, hum = GetChar()
            if not (char and hrp and hum and hum.Health > 0) then
                SyncToggle("WallNoclip", false)
                Notify("Wall noclip: no living character yet", "error")
                return
            end
            if State.Features.Noclip.Enabled then Features:ToggleNoclip(false) end
            local SX = State.Features.SafeNoclip
            if SX and SX.On and Features.ToggleSafeNoclip then Features:ToggleSafeNoclip(false) end
            W.On = true
            W.Status = "starting"
            lastChar = char
            local errs = 0
            conn = RS.Stepped:Connect(function()
                if W.Gen ~= gen or not W.On then return end
                if not State.Active then Features:ToggleWallNoclip(false) return end
                local ok, err = pcall(step)
                if ok then
                    errs = 0
                else
                    errs += 1
                    if errs == 1 then warn("[Judo Hub] Wall noclip error: " .. tostring(err)) end
                    if errs >= 30 then
                        Notify("Wall noclip turned off (internal error, see F9)", "error")
                        Features:ToggleWallNoclip(false)
                    end
                end
            end)
            Notify("Wall noclip ON (floors stay solid; others see you walk through walls)")
            SyncToggle("WallNoclip", true)
        else
            W.On = false
            restoreAll()
            lastChar = nil
            pcall(function()
                local char, hrp = GetChar()
                if char and hrp and hrp.Parent and State.HrpBlocked(char, hrp.CFrame) then
                    for i = 1, 40 do
                        local cf = hrp.CFrame + Vector3.new(0, i * 3, 0)
                        if not State.HrpBlocked(char, cf) then
                            hrp.CFrame = cf
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            break
                        end
                    end
                end
            end)
            W.Status = "off"
            Notify("Wall noclip off")
            SyncToggle("WallNoclip", false)
        end
    end

    -- one noclip at a time: turning the old Noclip or Safe noclip on turns this one off
    for _, nm in ipairs({"ToggleNoclip", "ToggleSafeNoclip"}) do
        local base = Features[nm]
        if type(base) == "function" then
            Features[nm] = function(self, val, ...)
                if val and W.On then Features:ToggleWallNoclip(false) end
                return base(self, val, ...)
            end
        end
    end
end)()

-- PANIC: force every troll loop off at once. Each loop is Gen-guarded, so bumping the Gen (and clearing
-- the flags) makes them all exit on their next frame, and each loop puts back what it changed (AutoRotate, HipHeight,
-- sim radius, camera). Every step runs on its own so one failing step can't stop the rest.
-- Covers: Telekinesis, Vehicle steal, Visual combo, Voice react, Juggle, Limb rain, Reanimate (swarm / corpse / possess),
-- Fling, Tornado spin, Black hole, Freecam, plus the
-- protective loops (Lock-on, Lock ESP, Team scan, Visuals, Dodge, Invisibility).
local function StopAll()
    local F = State.Features
    local n = 0
    local function stop(fn)
        n += 1
        local ok, err = pcall(fn)
        if not ok then warn("[Judo Hub] panic step failed: " .. tostring(err)) end
    end
    stop(function() F.Telekinesis.On = false F.Telekinesis.Gen += 1 F.Telekinesis.Grabbed = {} F.Telekinesis.Origins = {} end)
    stop(function() F.Vehicle.On = false F.Vehicle.Gen += 1 F.Vehicle.Seat = nil end)
    stop(function() F.VisualCombo.Running = false F.VisualCombo.Gen += 1 end)
    stop(function()
        if F.Voice.On then
            F.Voice.On = false F.Voice.Gen += 1
            for _, rec in pairs(F.Voice.Analyzers) do if rec.analyzer then pcall(function() rec.analyzer:Destroy() end) end end
            F.Voice.Analyzers = {}
        end
    end)
    stop(function() F.Troll.Juggling = nil F.Troll.JuggleGen += 1 end)
    stop(function() F.Troll.Raining = false F.Troll.RainGen += 1 end)
    stop(function()
        F.Reanim.Enabled = false F.Reanim.CorpseOn = false F.Reanim.PossessOn = false
        F.Reanim.Gen += 1 F.Reanim.CorpseGen += 1 F.Reanim.PossessGen += 1
    end)
    stop(function() Features:ToggleFling(false) end)
    stop(function() F.Spin.On = false F.Spin.Gen += 1 end)
    stop(function() F.BlackHole.On = false F.BlackHole.Gen += 1 end)
    stop(function() FollowX.On = false FollowX.Gen += 1 FollowX.Status = "off" end)
    stop(function() Stabilizer.On = false Stabilizer.Gen += 1 end)
    stop(function() if Features.ToggleSmartHide then Features:ToggleSmartHide(false) end end) -- smart hide: body back, camera back
    stop(function() if Features.ToggleMountNoclip then Features:ToggleMountNoclip(false) end end) -- horse noclip: walls solid again
    stop(function() if Features.ToggleWallNoclip then Features:ToggleWallNoclip(false) end end) -- wall noclip: parts solid again
    stop(function() if Features.ToggleSafeNoclip then Features:ToggleSafeNoclip(false) end end) -- safe noclip: collisions back, HUD removed
    stop(function() local ft = State.FreecamTP if ft and ft.On then ft.Stop(true) end end) -- Freecam TP mode (markers + HUD)
    stop(function() if State.DodgeTrainerStop then State.DodgeTrainerStop() end end) -- fake test shots and their panel
    stop(function() SessionNote("PANIC: all loops stopped") end)
    stop(StopLockOn) stop(StopLockEsp) stop(StopTeamScan) stop(StopVisuals) stop(StopDodge) stop(StopInvis)
    stop(function() if F.Freecam and F.Freecam.Enabled and SetFreecam then SetFreecam(false) end end) -- give the camera back too
    stop(function() local w = State.Waypoints if w and w.MapClose then w.MapClose() end end) -- route map: camera and keys back
    stop(function() local w = State.Waypoints if w and w.Cancel then w.Cancel() end end) -- waypoint glide / chain / route
    stop(function() if Features.ToggleMountFly then Features:ToggleMountFly(false) end end) -- mount fly
    stop(function() local sn = State.SafeNet if sn and sn.Enabled then sn.Check(true) end end) -- if a stopped feature left you in the void / a wall, put you back
    Notify(("Panic: stopped all troll loops (%d steps)"):format(n))
end

-- LOOP OVERVIEW ("what is still running?"): lists every feature that is switched on, in one place. Reads only; only you see it.
-- State.LoopAPI.Status() returns the lines (and prints them), State.LoopAPI.StopAll() is the same as Panic ("freeze all my loops").
local function LoopStatus()
    local names = {}
    local on = {}
    for name, f in pairs(State.Features) do
        if type(f) == "table" then
            local flag = rawget(f, "On") == true or rawget(f, "Enabled") == true or rawget(f, "Running") == true or rawget(f, "Raining") == true
                or rawget(f, "FlingAllOn") == true or rawget(f, "CorpseOn") == true or rawget(f, "PossessOn") == true
            if flag then names[#names + 1] = name on[name] = f end
        end
    end
    table.sort(names)
    local lines = {}
    for _, n in ipairs(names) do
        local f = on[n]
        local extra = ""
        local st = rawget(f, "Status")
        if type(st) == "string" and st ~= "" then extra = " - " .. st:sub(1, 80)
        elseif typeof(st) == "Instance" and st:IsA("TextLabel") and st.Text ~= "" then extra = " - " .. st.Text:sub(1, 80) end
        lines[#lines + 1] = n .. " ON" .. extra
    end
    if Stabilizer.On then lines[#lines + 1] = "Stabilizer ON - " .. tostring(Stabilizer.Status) end
    if FollowX.On then lines[#lines + 1] = FollowX.Mode .. " ON - " .. tostring(FollowX.Status) end
    if State.DodgeTrainer and State.DodgeTrainer.On then lines[#lines + 1] = "Dodge trainer ON - " .. tostring(State.DodgeTrainer.Status):sub(1, 80) end
    local genv = (getgenv and getgenv()) or _G
    if genv.JudoSpy and genv.JudoSpy.on then lines[#lines + 1] = "Remote spy ON" end
    if #lines == 0 then lines[1] = "nothing is running" end
    for _, l in ipairs(lines) do print("[Judo Hub] loop: " .. l) end
    Notify(#lines == 1 and lines[1] or (#lines .. " things running (see console / loop list)"))
    return lines
end
State.LoopAPI = {Status = LoopStatus, StopAll = StopAll}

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
    -- scan the places games keep remotes (not CoreGui / Roblox internals), yielding now and then so a big game does not freeze
    local roots = {}
    for _, nm in ipairs({"ReplicatedStorage", "Workspace", "ReplicatedFirst", "StarterGui", "StarterPack", "StarterPlayer", "Lighting", "Teams"}) do
        local okr, svc = pcall(game.GetService, game, nm)
        if okr and svc then roots[#roots + 1] = svc end
    end
    roots[#roots + 1] = Players.LocalPlayer
    local cnt = 0
    for _, root in ipairs(roots) do
        for _, inst in ipairs(root:GetDescendants()) do
            if REMOTE_CLASSES[inst.ClassName] then add(inst, false) end
            cnt += 1
            if cnt % 6000 == 0 and coroutine.isyieldable() then task.wait() end
        end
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
    local Spy = genv.JudoSpy or {on = false, installed = false}
    genv.JudoSpy = Spy
    Spy.log = Spy.log or {}
    setmetatable(Spy.log, {__mode = "k"}) -- remotes that get destroyed drop out of the log by themselves
    Spy.times = setmetatable({}, {__mode = "k"}) -- remote -> when it was last logged (throttle)
    Spy.cap = 300 -- most remotes remembered at once
    Spy.gap = 0.2 -- seconds: a remote that fires faster than this is only re-logged this often
    Spy.n = Spy.n or 0
    RemoteFirer.Spy = Spy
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

-- Lazy record: the arguments are only turned into text the first time somebody reads .argStr (the hook itself stays tiny).
local SpyRecMT = {__index = function(t, k)
    if k ~= "argStr" then return nil end
    local p = rawget(t, "packed")
    local s = p and spyFmt(p) or ""
    if #s > 400 then s = s:sub(1, 400) .. "..." end
    rawset(t, "argStr", s)
    rawset(t, "packed", nil)
    return s
end}

function RemoteFirer.StartSpy()
    local Spy = RemoteFirer.Spy
    if Spy.on then return true, "spy already ON" end
    if not (hookmetamethod and getnamecallmethod and typeof) then
        return false, "needs a hook-capable executor (e.g. Xeno) - this one can't spy"
    end
    -- The logging function lives on the (getgenv) Spy table, so a reloaded hub can swap the logic without a second hook.
    Spy.record = function(self, m, ...)
        if typeof(self) ~= "Instance" then return end
        local now = os.clock()
        local lastT = Spy.times[self]
        if lastT and now - lastT < Spy.gap then return end -- throttle: one record per remote per Spy.gap seconds
        if Spy.log[self] == nil then
            if Spy.n >= Spy.cap then
                local c = 0
                for _ in pairs(Spy.log) do c += 1 end -- weak keys: recount what is really still alive
                Spy.n = c
                if c >= Spy.cap then return end
            end
            Spy.n += 1
        end
        Spy.times[self] = now
        Spy.log[self] = setmetatable({packed = table.pack(...), method = m}, SpyRecMT)
    end
    if not Spy.installed then
        local wrap = function(fn) return (newcclosure and newcclosure(fn)) or fn end
        local ok, err = pcall(function()
            Spy.old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
                if Spy.on then -- (not tied to State: the hook outlives a hub reload; unload just switches Spy.on off)
                    local m = getnamecallmethod() -- read FIRST: any other method call below would overwrite it
                    if (m == "FireServer" or m == "InvokeServer") and not (checkcaller and checkcaller()) then
                        -- Logging is wrapped so a logging error can NEVER block the game's real call; the hub's own fires are skipped.
                        pcall(Spy.record, self, m, ...)
                        if setnamecallmethod then pcall(setnamecallmethod, m) end -- put it back before the real call runs
                    end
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

function RemoteFirer.SpyClear()
    local Spy = RemoteFirer.Spy
    Spy.log = setmetatable({}, {__mode = "k"})
    Spy.times = setmetatable({}, {__mode = "k"})
    Spy.n = 0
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

-- Flat {label = value} snapshot of readable, likely-meaningful state. The list of Value objects is cached (rebuilt when
-- a new one appears or every 20 s) so polling this many times a second no longer walks the whole PlayerGui each time.
RemoteFirer.VALCLS = {IntValue = true, NumberValue = true, StringValue = true, BoolValue = true, ObjectValue = true, Color3Value = true, Vector3Value = true, CFrameValue = true, BrickColorValue = true, RayValue = true}
function RemoteFirer.Snapshot()
    local snap = {}
    local lp = Players.LocalPlayer
    local VC = RemoteFirer.ValCache
    if not VC then
        VC = {list = {}, labels = setmetatable({}, {__mode = "k"}), t = -1e9, dirty = true}
        RemoteFirer.ValCache = VC
    end
    if not VC.conn then
        VC.conn = lp.DescendantAdded:Connect(function(d)
            if RemoteFirer.VALCLS[d.ClassName] then VC.dirty = true end
        end)
        table.insert(State.Connections, VC.conn)
    end
    local char = lp.Character
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    if hum then
        pcall(function()
            for _, p in ipairs(HUMANOID_PROPS) do
                local v = hum[p]
                if type(v) == "number" then snap["Humanoid." .. p] = v end
            end
        end)
    end
    local now = os.clock()
    if VC.dirty or now - VC.t > 20 then
        VC.dirty, VC.t = false, now
        local list = {}
        for _, d in ipairs(lp:GetDescendants()) do
            if RemoteFirer.VALCLS[d.ClassName] then
                list[#list + 1] = d
                if #list >= 2000 then break end
            end
        end
        VC.list = list
    end
    for _, d in ipairs(VC.list) do
        if d.Parent then
            local v = d.Value
            local tv = type(v)
            if tv == "number" or tv == "boolean" or tv == "string" then
                local label = VC.labels[d]
                if not label then
                    local ok2, full = pcall(function() return d:GetFullName() end)
                    label = (ok2 and full) or d.Name
                    VC.labels[d] = label
                end
                snap[label] = (tv == "string" and #v > 60) and v:sub(1, 60) or v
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
        if (opts.shouldStop and opts.shouldStop()) or not State.Active then break end
        if opts.onProgress then opts.onProgress(i, #list, e.name) end
        local args = (e.score ~= 0 and not RemoteFirer.IsRisky(e.name)) and RemoteFirer.DetectSignature(e.inst) or nil -- skip Roblox's own remotes and risky ones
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

-- Auto-discovery fires remotes with a probe value on its own: never do that to remotes that look like they kick / ban / buy / teleport.
RemoteFirer.RiskyWords = {"kick", "ban", "shutdown", "admin", "purchase", "robux", "gamepass", "premium", "teleport", "report"}
function RemoteFirer.IsRisky(name)
    local l = tostring(name):lower()
    for _, w in ipairs(RemoteFirer.RiskyWords) do
        if l:find(w, 1, true) then return true end
    end
    return false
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
    -- decompiled source is cached per script (weak keys), so looking up many remotes no longer re-decompiles everything
    local SC = RemoteFirer.SrcCache
    if not SC then SC = setmetatable({}, {__mode = "k"}) RemoteFirer.SrcCache = SC end
    local found, fromScript, tried = nil, nil, 0
    for _, s in ipairs(getscripts()) do
        if tried > 600 then break end
        local src = SC[s]
        if src == nil then
            tried += 1
            local okc, r = pcall(decompile, s)
            src = (okc and type(r) == "string") and r or false
            SC[s] = src
            if tried % 25 == 0 and coroutine.isyieldable() then task.wait() end
        end
        if src and src:find(key, 1, true) then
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

-- ===== WAYPOINTS: save spots (per game / PlaceId) and teleport back to them =====
-- Saved in State.Store.waypoints[tostring(PlaceId)] = {{name=, x=, y=, z=, ry=}, ...} (numbers only, max 30; survives reloads / restarts).
-- TP moves your REAL HumanoidRootPart (hrp:PivotTo), so EVERYONE sees you teleport. Style "Instant" or "Glide" (Gen-guarded loop at
-- Speed studs/s; stops on death / respawn / Panic / StopAll / unload). "Previous spot" remembers where you were before the last TP.
-- Optional: AutoDeath saves one "Death spot" slot (overwritten) when you die. Keys (default none): Save, Next, Prev, Back.
-- API: State.Waypoints.Save(name?, silent?) -> index | .Tp(i) -> bool | .List() -> {{name,x,y,z,ry,dist}} | .Delete(i) | .Rename(i, name) | .Back() | .Step(+1/-1) | .Clear() | .Cancel()
do
    local W = {Style = "Instant", Speed = 150, AutoDeath = false, Gen = 0, Idx = 0, Prev = nil, Gliding = false, ClearArm = 0, Rev = 0, KeyT = 0,
        HopDist = 50, HopDelay = 0.05, HopLift = false, -- "Hops" style (string teleport): fixed-length jumps toward the target
        Keys = {Save = Enum.KeyCode.Unknown, Next = Enum.KeyCode.Unknown, Prev = Enum.KeyCode.Unknown, Back = Enum.KeyCode.Unknown, Panel = Enum.KeyCode.Unknown, Chain = Enum.KeyCode.Unknown}}
    State.Waypoints = W
    local MAXN = 30
    local CFG_KEYS = {"Style", "Speed", "AutoDeath", "HopDist", "HopDelay", "HopLift"}
    StoreLoad("waypointCfg", W, CFG_KEYS)
    if W.Style ~= "Glide" and W.Style ~= "Hops" then W.Style = "Instant" end
    W.Speed = math.clamp(W.Speed, 50, 500)
    if W.HopDist ~= W.HopDist then W.HopDist = 50 end
    if W.HopDelay ~= W.HopDelay then W.HopDelay = 0.05 end
    W.HopDist = math.clamp(W.HopDist, 10, 200)
    W.HopDelay = math.clamp(W.HopDelay, 0, 0.5)
    W.SaveCfg = function() StoreSave("waypointCfg", W, CFG_KEYS) end

    local function finite(n) return type(n) == "number" and n == n and math.abs(n) < 1e7 end
    local function valid(e) return type(e) == "table" and finite(e.x) and finite(e.y) and finite(e.z) end
    local function round2(v) return math.floor(v * 100 + 0.5) / 100 end
    local function trim(s) local t = tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "") return t:sub(1, 40) end
    local function cfOf(e) return CFrame.new(e.x, e.y, e.z) * CFrame.Angles(0, finite(e.ry) and e.ry or 0, 0) end
    local function persist() W.Rev += 1 SaveStore() end
    local function newId()
        local seq = (tonumber(State.Store.waypointSeq) or 0) + 1
        State.Store.waypointSeq = seq
        return seq
    end
    -- the list for this game (create = make it if missing); broken entries from an old / hand-edited file are dropped
    local function bucket(create)
        local s = State.Store
        if type(s.waypoints) ~= "table" then if not create then return nil end s.waypoints = {} end
        local key = tostring(game.PlaceId)
        local b = s.waypoints[key]
        if type(b) ~= "table" then if not create then return nil end b = {} s.waypoints[key] = b end
        for i = #b, 1, -1 do if not valid(b[i]) then table.remove(b, i) end end
        for _, e in ipairs(b) do if type(e.id) ~= "number" then e.id = newId() end end
        return b
    end
    local function nextName(b)
        local mx = 0
        for _, e in ipairs(b) do
            local k = type(e.name) == "string" and tonumber(e.name:match("^Spot (%d+)$"))
            if k and k > mx then mx = k end
        end
        return "Spot " .. (mx + 1)
    end
    local function entryFor(cf, name, isDeath)
        local p = cf.Position
        local _, ry = cf:ToOrientation()
        return {id = newId(), name = name, x = round2(p.X), y = round2(p.Y), z = round2(p.Z), ry = round2(ry), d = isDeath and true or nil}
    end

    function W.Cancel()
        W.Gen += 1 W.Gliding = false
        if W.RouteStop then pcall(W.RouteStop, true) end
        if W.ChainStop then pcall(W.ChainStop, true) end -- Panic / StopAll / a new teleport also end a running Waypoint TP chain
    end

    function W.Save(name, silent)
        local _, hrp = GetChar()
        if not (hrp and hrp.Parent) then Notify("Waypoints: no character to save", "error") return nil end
        local b = bucket(true)
        if #b >= MAXN then Notify("Waypoints: this game already has " .. MAXN .. " (delete one first)", "error") return nil end
        name = trim(name)
        if name == "" then name = nextName(b) end
        b[#b + 1] = entryFor(hrp.CFrame, name, false)
        persist()
        if not silent then Notify("Saved waypoint: " .. name, "success") end
        return #b
    end

    local function saveDeath(cf)
        local b = bucket(true)
        local e = entryFor(cf, "Death spot", true)
        for i, old in ipairs(b) do if old.d == true then e.id = old.id or e.id b[i] = e persist() return end end
        if #b >= MAXN then return end
        b[#b + 1] = e
        persist()
    end

    function W.List()
        local out = {}
        local b = bucket(false)
        if not b then return out end
        local _, hrp = GetChar()
        local here = hrp and hrp.Position
        for i, e in ipairs(b) do
            out[i] = {id = e.id, name = tostring(e.name), x = e.x, y = e.y, z = e.z, ry = e.ry or 0, dist = here and (Vector3.new(e.x, e.y, e.z) - here).Magnitude or nil}
        end
        return out
    end

    -- GROUND: where the root must be to stand ON the ground below p. Casts straight down from 150 studs above p and from just above p (a roof can
    -- hide the floor) and takes the hit whose standing height is closest to refY. Ignores your character, your mount, other characters, non-collidable
    -- and > 0.9 transparent parts (Terrain / water counts as ground). With dir + range: when nothing is below p, p slides forward / back along dir in
    -- 2-stud steps (up to range) to find ground. Returns the root Vector3 or nil (void / no ground). maxd = how far from refY a hit may be (default 80).
    function W.Ground(char, p, refY, dir, range, maxd)
        local _, hrp, hum = GetChar()
        if not (hrp and hrp.Parent and hum) then return nil end
        local ex = {char or hrp.Parent}
        local mm
        pcall(function() if State.Mount.Active() then mm = State.Mount.Model() end end)
        if typeof(mm) == "Instance" then ex[#ex + 1] = mm end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ex
        local function cast(o)
            for _ = 1, 10 do
                local res = workspace:Raycast(o, Vector3.new(0, -700, 0), rp)
                if not res then return nil end
                local inst = res.Instance
                local m = inst:FindFirstAncestorOfClass("Model")
                local isChar = m and m:FindFirstChildOfClass("Humanoid")
                if inst:IsA("Terrain") or (inst.CanCollide and inst.Transparency <= 0.9 and not isChar) then return res.Position.Y end
                ex[#ex + 1] = inst
                rp.FilterDescendantsInstances = ex
            end
            return nil
        end
        local hh = hum.HipHeight + hrp.Size.Y / 2 + (hum.RigType == Enum.HumanoidRigType.R6 and 2 or 0) + 0.1
        if mm then -- riding: keep the rider's current height above the ground
            local g0 = cast(hrp.Position + Vector3.new(0, 2, 0))
            if g0 and hrp.Position.Y - g0 > 0 and hrp.Position.Y - g0 < 40 then hh = hrp.Position.Y - g0 end
        end
        refY = refY or p.Y
        maxd = maxd or 80
        local function at(q)
            local a, b = cast(q + Vector3.new(0, 150, 0)), cast(q + Vector3.new(0, 4, 0))
            local best = a
            if b and (not best or math.abs(b + hh - refY) < math.abs(best + hh - refY)) then best = b end
            if best and math.abs(best + hh - refY) <= maxd then return Vector3.new(q.X, best + hh, q.Z) end
            return nil
        end
        local d = (dir and dir.Magnitude > 0.01) and Vector3.new(dir.X, 0, dir.Z).Unit or nil
        local r = (d and range) and math.floor(range) or 0
        for o = 0, r, 2 do
            for _, sgn in ipairs(o == 0 and {1} or {1, -1}) do
                local g = at(d and (p + d * (o * sgn)) or p)
                if g then return g end
            end
        end
        return nil
    end
    -- a saved destination that floats more than ~4 studs above the ground is brought down onto it (no ground below: unchanged)
    function W.LandCF(cf)
        local gp = W.Ground(nil, cf.Position, cf.Position.Y, nil, nil, 3000)
        if gp and cf.Position.Y - gp.Y > 4 then return CFrame.new(gp) * (cf - cf.Position) end
        return cf
    end

    -- blocking glide of the real root toward cf at `speed` studs/s; ok() = keep going. Returns "done" | "cancelled" | "interrupted" (died / respawned)
    -- nat (optional, Waypoint TP): {cap = max studs/s, decel = slow down for the last 10 studs}
    local function glideTo(char, cf, speed, ok, nat)
        local rot = cf - cf.Position
        if nat and nat.cap then speed = math.min(speed, nat.cap) end
        while true do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            if not State.Active or not ok() then return "cancelled" end
            local c, r, h = GetChar()
            if c ~= char or not (r and r.Parent) or not h or h.Health <= 0 then return "interrupted" end
            local d = cf.Position - r.Position
            local sp = math.clamp(speed, 5, 2000)
            if nat and nat.decel and d.Magnitude < 10 then sp = math.max(sp * (d.Magnitude / 10), 4) end
            local step = sp * dt
            if d.Magnitude <= step then
                State.Mount.Pivot(cf) -- moves your mount too when you are riding one
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
                return "done"
            end
            State.Mount.Pivot(CFrame.new(r.Position + d.Unit * step) * rot)
            r.AssemblyLinearVelocity = Vector3.zero
        end
    end
    -- STRING TELEPORT: repeated fixed-length hops (W.HopDist studs, W.HopDelay s apart) straight toward cf; the last hop lands exactly on cf
    -- (saved facing kept). Same contract as glideTo: ok() = keep going; returns "done" | "cancelled" | "interrupted". Others see you appear at each hop point.
    -- hd / ht (optional) override the hop distance / delay for this one trip (block script "Go to" overrides)
    -- nat (optional, Waypoint TP): {cap = max studs/s, jitter = +-15% delay, decel = shorter hops for the last 10 studs, height = tiny height offset}.
    -- With nat (or any call that passes one) every intermediate hop stands ON the ground (W.Ground); "noground" = no ground along the way.
    -- A hop of L studs never comes sooner than L / cap seconds after the previous one. After each hop: velocity zeroed + one Heartbeat to settle.
    local function hopTo(char, cf, ok, hd, ht, nat)
        local dist = math.clamp(hd or W.HopDist, 2, 200)
        local delay = math.clamp(ht or W.HopDelay, 0, 5)
        local lift = (not nat and W.HopLift) and 4 or 0
        local rot = cf - cf.Position
        local hops = 0
        while true do
            if not State.Active or not ok() then return "cancelled" end
            local c, r, h = GetChar()
            if c ~= char or not (r and r.Parent) or not h or h.Health <= 0 then return "interrupted" end
            local d = cf.Position - r.Position
            local rem = d.Magnitude
            local step = dist
            if nat and nat.decel and rem <= dist + 10 then step = math.clamp(rem * 0.5, 2, dist) end
            local last = rem <= step
            local target
            if last then
                target = cf
            elseif nat then
                local dir = Vector3.new(d.X, 0, d.Z)
                local gp = W.Ground(char, r.Position + d.Unit * step, r.Position.Y, d.Unit, step)
                if not gp then return "noground" end
                if nat.height then gp += Vector3.new(0, math.random() * 0.3, 0) end
                target = (dir.Magnitude > 0.01) and CFrame.lookAt(gp, gp + dir) or (CFrame.new(gp) * rot)
            else
                target = CFrame.new(r.Position + d.Unit * step + Vector3.new(0, lift, 0)) * rot
            end
            local t0 = os.clock()
            local okP = pcall(function()
                State.Mount.Pivot(target)
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end)
            if not okP then return "interrupted" end
            if last then return "done" end
            hops += 1
            if hops > 2000 then return "cancelled" end -- hard cap
            RunService.Heartbeat:Wait() -- let the character settle before the next hop
            local wt = delay
            if nat then
                if nat.jitter then wt = wt * (0.85 + math.random() * 0.3) end
                if nat.cap then wt = math.max(wt, step / nat.cap) end
            end
            wt -= os.clock() - t0
            if wt > 0 then task.wait(wt) end
        end
    end
    -- move to a CFrame the configured way (hrp already checked by the caller); style = "Instant" | "Glide" | "Hops" (nil = the setting)
    local function go(char, hrp, cf, label, style)
        W.Cancel()
        style = style or W.Style
        if style ~= "Glide" and style ~= "Hops" then
            State.Mount.Pivot(cf)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            Notify("Teleported to " .. label .. " (everyone sees you move)", "success")
            return true
        end
        local gen = W.Gen
        local hop = (style == "Hops")
        W.Gliding = true
        task.spawn(function()
            local reason
            if hop then reason = hopTo(char, cf, function() return W.Gen == gen end, nil, nil, {height = false})
            else reason = glideTo(char, cf, W.Speed, function() return W.Gen == gen end) end
            if W.Gen == gen then W.Gliding = false end
            if reason == "done" then Notify((hop and "Hopped to " or "Glided to ") .. label, "success")
            elseif reason == "interrupted" then Notify("Waypoints: " .. (hop and "hop" or "glide") .. " stopped (you died or respawned)")
            elseif reason == "noground" then Notify("Waypoints: hop stopped, no ground along the way", "error") end
        end)
        if hop then Notify(("Hopping to %s: %d-stud hops (others see you appear at each hop point)"):format(label, W.HopDist))
        else Notify(("Gliding to %s at %d studs/s (everyone sees you move)"):format(label, W.Speed)) end
        return true
    end

    local function liveChar()
        local char, hrp, hum = GetChar()
        if char and hrp and hrp.Parent and hum and hum.Health > 0 then return char, hrp end
        Notify("Waypoints: no living character to teleport", "error")
        return nil
    end

    function W.Tp(i, style)
        local b = bucket(false)
        local e = b and b[i]
        if not valid(e) then Notify("Waypoints: that waypoint is gone", "error") return false end
        local char, hrp = liveChar()
        if not char then return false end
        W.Prev = hrp.CFrame
        W.Idx = i
        return go(char, hrp, cfOf(e), tostring(e.name), style)
    end
    function W.Hop(i) return W.Tp(i, "Hops") end -- quick action: string teleport to waypoint i whatever the style setting is

    -- self-test: one hop trip of > 120 studs to a saved waypoint (not a __test one) that is far enough away; false = skipped (none far enough)
    local hopOrigin
    function W.HopTest(on)
        if on then
            local _, hrp0 = GetChar()
            for i, e in ipairs(W.List()) do
                if hrp0 and e.dist and e.dist > 120 and e.name ~= "__test" and e.name ~= "__test2" then
                    hopOrigin = hrp0.CFrame
                    return W.Hop(i)
                end
            end
            return false
        end
        if hopOrigin then
            local back = hopOrigin
            hopOrigin = nil
            W.Cancel()
            local _, hrp = GetChar()
            if State.SNCNote then State.SNCNote(1.5) end
            if hrp and hrp.Parent then hrp:PivotTo(back) hrp.AssemblyLinearVelocity = Vector3.zero end
        end
        return true
    end

    function W.Back()
        if not W.Prev then Notify("Waypoints: no previous spot yet (teleport to a waypoint first)") return false end
        local char, hrp = liveChar()
        if not char then return false end
        local target = W.Prev
        W.Prev = hrp.CFrame -- pressing it again swaps back
        return go(char, hrp, target, "your previous spot")
    end

    function W.Step(dir)
        local b = bucket(false)
        local n = b and #b or 0
        if n == 0 then Notify("Waypoints: none saved in this game yet") return false end
        local idx = W.Idx
        if idx < 1 or idx > n then idx = dir > 0 and 0 or n + 1 end
        return W.Tp((idx - 1 + (dir > 0 and 1 or -1)) % n + 1)
    end

    function W.Delete(i)
        local b = bucket(false)
        if not (b and b[i]) then return false end
        table.remove(b, i)
        if i <= W.Idx then W.Idx = math.max(0, W.Idx - 1) end
        persist()
        return true
    end

    function W.Rename(i, name)
        local b = bucket(false)
        name = trim(name)
        if not (b and b[i]) or name == "" then return false end
        b[i].name = name
        persist()
        return true
    end

    -- first call arms (3 s), second call within 3 s clears this game's waypoints
    function W.Clear()
        if os.clock() - W.ClearArm <= 3 then
            W.ClearArm = 0
            local s = State.Store
            if type(s.waypoints) == "table" then s.waypoints[tostring(game.PlaceId)] = nil end
            W.Idx = 0
            persist()
            Notify("Waypoints: cleared this game's waypoints", "success")
            return true
        end
        W.ClearArm = os.clock()
        Notify("Click Clear again within 3 s to delete ALL waypoints in this game")
        return false
    end

    -- ===== WAYPOINT TP CHAIN: a row of boxes [Go to | How | fields] run one after another (panel UI: part 4, "Waypoint TP") =====
    -- State.Store.wptp = {cfg = {max = 20..200 (safe speed cap studs/s), natural, land, resume (booleans), px, py (panel position)},
    -- places = {[PlaceId] = {loop = bool, init = bool, boxes = {TP box {kind="tp", to = waypoint id, how = "TP"|"Hop"|"Glide", hop (studs), delay (s), speed (studs/s)}
    -- or TIME box {kind="time", secs}} (max 20)}}}
    -- Plain numbers / strings only. ONE Gen-guarded runner (W.Chain.Gen); Panic / StopAll (W.Cancel) / unload / death (unless resume) end it.
    -- ANTI-KICK: Hop and Glide are clamped to cfg.max studs/s inside hopTo / glideTo (a hop of L studs never comes sooner than L / max seconds after the last
    -- one, whatever the frame rate); "natural" adds +-15% delay jitter, a small height offset and slows down for the last 10 studs.
    -- API: W.Chain .Start/.Stop/.Toggle/.Add/.Remove/.Move/.CycleTo/.CycleHow/.SetNum/.SetLoop/.SetCfg/.Eff/.Data/.StatusText/.SetHere/.SetClick/.CancelClick/.SetCoords
    ;(function()
        local MAXB, FRAME = 20, 0.017
        local HOWS = {"TP", "Hop", "Glide"}
        local LIM = {hop = {5, 200}, delay = {0, 5}, speed = {5, 200}, secs = {0, 300}}
        local P = {Gen = 0, Running = false, Status = "idle", Rev = 0, Clicking = false, Phase = "", Target = nil, Why = nil}
        W.Chain = P
        local function num(v, lo, hi, def)
            if type(v) ~= "number" or v ~= v then v = def end
            return math.clamp(v, lo, hi)
        end
        local function clean(b)
            b.wait = nil -- old per-box "wait after" is gone: waiting is its own Time box now
            if b.kind ~= "time" then b.kind = "tp" end
            b.secs = num(b.secs, 0, 300, 2)
            b.to = (type(b.to) == "number") and b.to or nil
            local ok = false
            for _, h in ipairs(HOWS) do if b.how == h then ok = true end end
            if not ok then b.how = "Hop" end
            b.hop = num(b.hop, 5, 200, 30)
            b.delay = num(b.delay, 0, 5, 0.15)
            b.speed = num(b.speed, 5, 200, 40)
        end
        local function data()
            local s = State.Store
            if type(s.wptp) ~= "table" then s.wptp = {} end
            local t = s.wptp
            if type(t.cfg) ~= "table" then t.cfg = {} end
            local c = t.cfg
            c.max = math.floor(num(c.max, 20, 200, 60))
            if type(c.natural) ~= "boolean" then c.natural = true end
            if type(c.land) ~= "boolean" then c.land = true end
            if type(c.resume) ~= "boolean" then c.resume = false end
            if type(t.places) ~= "table" then t.places = {} end
            local key = tostring(game.PlaceId)
            local pl = t.places[key]
            if type(pl) ~= "table" then pl = {} t.places[key] = pl end
            if type(pl.boxes) ~= "table" then pl.boxes = {} end
            if type(pl.loop) ~= "boolean" then pl.loop = false end
            if not pl.init then -- a fresh chain starts as: TP box, Time box (2 s), TP box
                pl.init = true
                if #pl.boxes == 0 then
                    pl.boxes = {{kind = "tp"}, {kind = "time", secs = 2}, {kind = "tp"}}
                    local list = W.List()
                    if list[1] then pl.boxes[1].to = list[1].id pl.boxes[3].to = (list[2] or list[1]).id end
                end
            end
            local bx = pl.boxes
            for i = #bx, 1, -1 do
                if type(bx[i]) ~= "table" then table.remove(bx, i) else clean(bx[i]) end
            end
            while #bx > MAXB do table.remove(bx) end
            return pl, c
        end
        P.Data = data
        local function touch() P.Rev += 1 SaveStore() end

        -- ----- the boxes -----
        function P.Add(kind)
            local pl = data()
            if #pl.boxes >= MAXB then Notify("Waypoint TP: max " .. MAXB .. " boxes", "error") return false end
            kind = (kind == "time") and "time" or "tp"
            local nb = {kind = kind, how = "Hop", hop = 30, delay = 0.15, speed = 40, secs = 2}
            for i = #pl.boxes, 1, -1 do -- a new box copies the last box of the same kind
                if pl.boxes[i].kind == kind then for k, v in pairs(pl.boxes[i]) do nb[k] = v end break end
            end
            nb.kind = kind
            pl.boxes[#pl.boxes + 1] = nb
            touch()
            return true
        end
        function P.Remove(i)
            local pl = data()
            if not pl.boxes[i] then return false end
            table.remove(pl.boxes, i)
            touch()
            return true
        end
        function P.Move(i, dir)
            local bx = data().boxes
            local j = i + (dir < 0 and -1 or 1)
            if not (bx[i] and bx[j]) then return false end
            bx[i], bx[j] = bx[j], bx[i]
            touch()
            return true
        end
        function P.CycleHow(i)
            local b = data().boxes[i]
            if not b or b.kind ~= "tp" then return false end
            for k, h in ipairs(HOWS) do if h == b.how then b.how = HOWS[k % #HOWS + 1] break end end
            touch()
            return true
        end
        function P.CycleTo(i, dir)
            local b = data().boxes[i]
            local list = W.List()
            if not b or b.kind ~= "tp" then return false end
            if #list == 0 then Notify("Waypoint TP: save a location first") return false end
            local idx = 0
            for k, e in ipairs(list) do if e.id == b.to then idx = k end end
            idx = (idx - 1 + ((dir or 1) < 0 and -1 or 1)) % #list + 1
            b.to = list[idx].id
            touch()
            return true
        end
        function P.SetNum(i, key, v)
            local b, lim = data().boxes[i], LIM[key]
            v = tonumber(v)
            if not (b and lim and v and v == v) then return false end
            b[key] = round2(math.clamp(v, lim[1], lim[2]))
            SaveStore() -- (no rebuild: the panel updates the box text itself)
            return true
        end
        function P.SetLoop(v) local pl = data() pl.loop = v and true or false SaveStore() end
        function P.SetCfg(k, v)
            local _, c = data()
            if k == "max" then
                v = tonumber(v)
                if not v or v ~= v then return false end
                c.max = math.floor(math.clamp(v, 20, 200))
            elseif k == "natural" or k == "land" or k == "resume" then
                c[k] = v and true or false
            else
                return false
            end
            SaveStore()
            return true
        end
        -- is this box faster than the safe cap? -> slowed, cap, requested studs/s
        function P.Eff(b)
            local _, c = data()
            if b.kind == "time" then return false, c.max, 0 end
            if b.how == "Hop" then
                local sp = b.hop / (b.delay + FRAME)
                return sp > c.max + 0.5, c.max, sp
            elseif b.how == "Glide" then
                return b.speed > c.max + 0.5, c.max, b.speed
            end
            return false, c.max, 0
        end

        -- ----- setting locations (they are normal saved waypoints, same list as everywhere) -----
        local function addAt(cf, name)
            local b = bucket(true)
            if #b >= MAXN then Notify("Waypoint TP: this game already has " .. MAXN .. " locations (delete one first)", "error") return nil end
            local nm = trim(name)
            if nm == "" then nm = nextName(b) end
            b[#b + 1] = entryFor(cf, nm, false)
            persist()
            Notify("Saved location: " .. nm, "success")
            return #b
        end
        function P.SetHere() return W.Save() end
        function P.SetCoords(x, y, z)
            x, y, z = tonumber(x), tonumber(y), tonumber(z)
            if not (x and y and z and finite(x) and finite(y) and finite(z)) then Notify("Waypoint TP: type three numbers (X Y Z)", "error") return false end
            return addAt(CFrame.new(x, y, z)) ~= nil
        end
        local function overGui(loc)
            local gui = State.Gui
            if not gui then return false end
            local pt = loc
            if not gui.IgnoreGuiInset then pt = loc - game:GetService("GuiService"):GetGuiInset() end
            for _, nm in ipairs({"Main", "WaypointTPPanel"}) do
                local f = gui:FindFirstChild(nm)
                if f and f.Visible then
                    local a, s = f.AbsolutePosition, f.AbsoluteSize
                    if pt.X >= a.X and pt.X <= a.X + s.X and pt.Y >= a.Y and pt.Y <= a.Y + s.Y then return true end
                end
            end
            return false
        end
        function P.CancelClick(quiet)
            if P.Clicking then
                P.Clicking = false
                if not quiet then Notify("Click to set a location: cancelled") end
            end
        end
        function P.SetClick()
            if P.Clicking then P.CancelClick() return end
            P.Clicking = true
            P.ClickAt = os.clock()
            Notify("Click the spot in the world (ESC cancels)")
        end
        local function placeClick(loc)
            local cam = workspace.CurrentCamera
            if not cam then return end
            local r = cam:ViewportPointToRay(loc.X, loc.Y)
            local ch = Players.LocalPlayer.Character
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances = ch and {ch} or {}
            local res = workspace:Raycast(r.Origin, r.Direction.Unit * 2000, rp)
            if not res then Notify("Waypoint TP: nothing under the mouse there, click again") P.Clicking = true P.ClickAt = os.clock() return end
            local _, ry = cam.CFrame:ToOrientation()
            local gp = W.Ground(ch, res.Position + Vector3.new(0, 1, 0), res.Position.Y + 3, nil, nil, 2000) -- stand ON the ground there
            addAt(CFrame.new(gp or (res.Position + Vector3.new(0, 3, 0))) * CFrame.Angles(0, ry, 0))
        end
        table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gpe)
            if not (P.Clicking and State.Active) then return end
            if os.clock() - (P.ClickAt or 0) > 120 then P.Clicking = false return end
            local t = input.UserInputType
            if t == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape then P.CancelClick() end
                return
            end
            if t ~= Enum.UserInputType.MouseButton1 or gpe then return end
            local loc = UserInputService:GetMouseLocation()
            if overGui(loc) then return end
            P.Clicking = false
            pcall(placeClick, loc)
        end))

        -- ----- the runner -----
        local function alive(gen) return State.Active and P.Gen == gen end
        local function liveNow()
            local c, r, h = GetChar()
            if c and r and r.Parent and h and h.Health > 0 then return c, r end
            return nil
        end
        local function waitRespawn(gen)
            local t0 = os.clock()
            while alive(gen) and os.clock() - t0 < 60 do
                local c, r = liveNow()
                if c then return c, r end
                P.Status = "waiting for respawn"
                task.wait(0.25)
            end
            return nil
        end
        function P.Stop(quiet)
            local was = P.Running
            P.Gen += 1
            P.Running, P.Target, P.Phase = false, nil, ""
            if was then
                P.Status = "stopped"
                if not quiet then Notify("Waypoint TP stopped") end
            end
        end
        W.ChainStop = P.Stop
        -- one box; "ok" = done, "skip" = no location, "stop" = chain ends
        local function doBox(gen, k, n)
            local pl, cfg = data()
            local b = pl.boxes[k]
            if not b then return "skip" end
            if b.kind == "time" then -- TIME box: just wait
                local t0 = os.clock()
                while alive(gen) do
                    local rem = b.secs - (os.clock() - t0)
                    if rem <= 0 then break end
                    P.Status = ("box %d of %d: waiting %.1f s"):format(k, n, rem)
                    if not liveNow() and not cfg.resume then Notify("Waypoint TP stopped: you died or respawned", "error") return "stop" end
                    task.wait(0.1)
                end
                return alive(gen) and "time" or "stop"
            end
            local e
            for _, x in ipairs(bucket(false) or {}) do if x.id == b.to then e = x end end
            if not e then
                P.Status = ("box %d of %d: no location chosen (skipped)"):format(k, n)
                task.wait(0.5)
                return "skip"
            end
            local function okf() return alive(gen) end
            while alive(gen) do
                local char, hrp = liveNow()
                if not char then
                    if not cfg.resume then Notify("Waypoint TP stopped: you died or respawned", "error") return "stop" end
                    char = waitRespawn(gen)
                    if not char then
                        if alive(gen) then Notify("Waypoint TP stopped: no character came back", "error") end
                        return "stop"
                    end
                    task.wait(0.5)
                    char, hrp = liveNow()
                end
                if char then
                    local cf = cfOf(e)
                    if cfg.land then cf = W.LandCF(cf) end
                    local nat = {cap = cfg.max, jitter = cfg.natural, decel = cfg.natural, height = cfg.natural}
                    local res = "done"
                    P.Target = cf
                    if b.how == "Hop" then
                        P.Phase, P.Status = "hopping", ("box %d of %d: hopping"):format(k, n)
                        res = hopTo(char, cf, okf, b.hop, b.delay, nat)
                    elseif b.how == "Glide" then
                        P.Phase, P.Status = "gliding", ("box %d of %d: gliding"):format(k, n)
                        res = glideTo(char, cf, b.speed, okf, nat)
                    else
                        P.Phase, P.Status = "tp", ("box %d of %d: teleporting"):format(k, n)
                        local okp = pcall(function()
                            State.Mount.Pivot(cf)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            hrp.AssemblyAngularVelocity = Vector3.zero
                        end)
                        if not okp then res = "interrupted" end
                    end
                    P.Target, P.Phase = nil, ""
                    if res == "cancelled" then return "stop" end
                    if res == "noground" then
                        P.Why = "no ground along the way"
                        Notify("Waypoint TP stopped: no ground along the way", "error")
                        return "stop"
                    end
                    if res == "done" then return "ok" end
                    if not cfg.resume then Notify("Waypoint TP stopped: you died or respawned", "error") return "stop" end
                end
            end
            return "stop"
        end
        local function run(gen)
            local reason, k, did = "finished", 1, false
            while alive(gen) do
                local pl = data()
                local n = #pl.boxes
                if n == 0 then reason = "no boxes" break end
                if k > n then
                    if not pl.loop then break end
                    if not did then reason = "no valid locations" break end
                    k, did = 1, false
                end
                local res = doBox(gen, k, n)
                if res == "stop" then reason = "stopped" break end
                if res == "ok" then did = true end
                k += 1
                task.wait() -- always yield once per box
            end
            if P.Gen == gen then
                P.Running, P.Target, P.Phase = false, nil, ""
                P.Status = (reason == "stopped") and (P.Why or "stopped") or reason
                if reason == "finished" then Notify("Waypoint TP finished", "success")
                elseif reason ~= "stopped" then Notify("Waypoint TP: " .. reason, "error") end
            end
        end
        function P.Start()
            if P.Running then return true end
            local pl = data()
            if #pl.boxes < 1 then Notify("Waypoint TP: add at least one box first (press + in the panel)", "error") return false end
            local char, hrp = liveChar()
            if not char then return false end
            P.CancelClick(true)
            W.Cancel() -- one mover at a time (also ends a glide / hop trip)
            P.Gen += 1
            local gen = P.Gen
            P.Running, P.Why, P.Status = true, nil, "starting"
            W.Prev = hrp.CFrame
            Notify("Waypoint TP started (everyone sees you move)")
            task.spawn(function()
                local ok, err = pcall(run, gen)
                if not ok then
                    warn("[Judo Hub] waypoint TP error: " .. tostring(err))
                    if P.Gen == gen then P.Running, P.Status = false, "error" end
                end
            end)
            return true
        end
        function P.Toggle()
            if P.Running then P.Stop() return false end
            return P.Start()
        end
        function P.StatusText()
            if not P.Running then return P.Status end
            local s = P.Status
            if P.Target and (P.Phase == "hopping" or P.Phase == "gliding") then
                local _, r = GetChar()
                if r and r.Parent then s = s .. " " .. math.floor((P.Target.Position - r.Position).Magnitude + 0.5) .. " studs left" end
            end
            return s
        end

        -- self-test helper: 2 temp locations (6 and 14 studs ahead), chain TP -> Hop between them, plays it; false restores everything
        local backup, baseCF
        function W.ChainTest(on)
            if on then
                local _, hrp = GetChar()
                if not (hrp and hrp.Parent) then return false end
                local pl = data()
                baseCF = hrp.CFrame
                local b = bucket(true)
                local ia = addAt(baseCF * CFrame.new(0, 0, -6), "__wt1")
                local ib = addAt(baseCF * CFrame.new(0, 0, -14), "__wt2")
                if not (ia and ib) then return false end
                backup = {boxes = pl.boxes, loop = pl.loop}
                pl.boxes = {{kind = "tp", to = b[ia].id, how = "TP"}, {kind = "time", secs = 0.3}, {kind = "tp", to = b[ib].id, how = "Hop", hop = 5, delay = 0.1}}
                pl.loop = false
                touch()
                return P.Start()
            end
            P.Stop(true)
            if backup then
                local pl = data()
                pl.boxes, pl.loop = backup.boxes, backup.loop
                backup = nil
                touch()
            end
            local b = bucket(false)
            if b then
                for i = #b, 1, -1 do if b[i].name == "__wt1" or b[i].name == "__wt2" then table.remove(b, i) end end
                persist()
            end
            if baseCF then
                local back = baseCF
                baseCF = nil
                local _, hrp = GetChar()
                if hrp and hrp.Parent then
                    if State.SNCNote then State.SNCNote(1.5) end
                    pcall(State.Mount.Pivot, back)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
            end
            return true
        end
    end)()


    -- ===== ROUTE MAP: points placed on a top-down map (UI: part 4), travelled in small ground hops at a set speed; Go / Go back / Loop (back and forth) =====
    -- State.Store.mapRoute = {cfg = {speed, hop, loop}, places = {[PlaceId] = {{x, y, z, w = wait seconds, est = height was guessed}}}}
    -- Speed is a real average: a hop of L studs is always followed by L / speed seconds. One mover at a time; Panic / W.Cancel / death end it.
    -- API: W.Route .Data/.Add/.PlaceFromScreen/.Remove/.Undo/.Clear/.SetWait/.SetCfg/.Pick/.Start(1 | -1)/.Stop
    ;(function()
        local R = {Gen = 0, Running = false, Status = "idle", Rev = 0, MaxPoints = 30, Dir = 1, Target = nil}
        W.Route = R
        local function num(v, lo, hi, def)
            if type(v) ~= "number" or v ~= v then v = def end
            return math.clamp(v, lo, hi)
        end
        function R.Data()
            local s = State.Store
            if type(s.mapRoute) ~= "table" then s.mapRoute = {} end
            local t = s.mapRoute
            if type(t.cfg) ~= "table" then t.cfg = {} end
            if type(t.places) ~= "table" then t.places = {} end
            t.cfg.speed = num(t.cfg.speed, 5, 200, 40)
            t.cfg.hop = num(t.cfg.hop, 2, 50, 10)
            t.cfg.loop = t.cfg.loop == true
            local key = tostring(game.PlaceId)
            if type(t.places[key]) ~= "table" then t.places[key] = {} end
            local pts = t.places[key]
            for i = #pts, 1, -1 do
                if not valid(pts[i]) then table.remove(pts, i) else pts[i].w = num(pts[i].w, 0, 600, 2) end
            end
            return pts, t.cfg
        end
        local function touch() R.Rev += 1 SaveStore() end
        function R.Add(pos, est)
            local pts = R.Data()
            if #pts >= R.MaxPoints then Notify("Route: max " .. R.MaxPoints .. " points", "error") return false end
            pts[#pts + 1] = {x = round2(pos.X), y = round2(pos.Y), z = round2(pos.Z), w = 2, est = est and true or nil}
            touch()
            return true
        end
        function R.Remove(i)
            local pts = R.Data()
            if not pts[i] then return end
            if R.Running then R.Stop() end -- the numbers shift: don't walk to the wrong point
            table.remove(pts, i)
            touch()
        end
        function R.Undo() local pts = R.Data() R.Remove(#pts) end
        function R.Clear()
            local pts = R.Data()
            if R.Running then R.Stop() end
            for i = #pts, 1, -1 do pts[i] = nil end
            touch()
        end
        function R.SetWait(i, secs)
            local pts = R.Data()
            if pts[i] then pts[i].w = num(secs, 0, 600, pts[i].w) touch() end
        end
        function R.SetCfg(k, v)
            local _, cfg = R.Data()
            cfg[k] = v
            SaveStore()
        end

        -- a click on the map: the first solid thing under that pixel. Nothing loaded there: keep x / z, guess the height, find the ground on arrival
        function R.PlaceFromScreen(x, y)
            local cam = workspace.CurrentCamera
            if not cam then return false end
            local ray = cam:ViewportPointToRay(x, y)
            local o, d = ray.Origin, ray.Direction.Unit
            local ch, hrp = GetChar()
            local ex = ch and {ch} or {}
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            for _ = 1, 20 do
                rp.FilterDescendantsInstances = ex
                local res = workspace:Raycast(o, d * 6000, rp)
                if not res then break end
                local inst = res.Instance
                local m = inst:FindFirstAncestorOfClass("Model")
                if inst:IsA("Terrain") or (inst.CanCollide and inst.Transparency <= 0.9 and not (m and m:FindFirstChildOfClass("Humanoid"))) then
                    local gp = W.Ground(nil, res.Position + Vector3.new(0, 1, 0), res.Position.Y + 3, nil, nil, 30)
                    return R.Add(gp or (res.Position + Vector3.new(0, 3, 0)), false)
                end
                ex[#ex + 1] = inst
            end
            local pts = R.Data()
            local last = pts[#pts]
            local py = last and last.y or (hrp and hrp.Position.Y) or 0
            if math.abs(d.Y) < 0.05 then return false end
            local t = (py - o.Y) / d.Y
            if t <= 0 then return false end
            if R.Add(o + d * t, true) then
                Notify("That area isn't loaded for you yet. The point is saved and finds the ground when you get there")
                return true
            end
            return false
        end

        -- which point comes first from where you stand. dir 1 = Go, -1 = Go back. Pure (plain numbers only). Returns index, direction or nil, reason
        function R.Pick(pts, x, y, z, dir, loop)
            local n = #pts
            if n == 0 then return nil, "place a point on the map first" end
            local function far(p) return math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2 + (p.z - z) ^ 2) end
            if n == 1 then return 1, dir end
            local bi, bd = 1, math.huge
            for i = 1, n - 1 do
                local a, b = pts[i], pts[i + 1]
                local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
                local l2 = dx * dx + dy * dy + dz * dz
                local t = l2 > 0 and math.clamp(((x - a.x) * dx + (y - a.y) * dy + (z - a.z) * dz) / l2, 0, 1) or 0
                local ds = far({x = a.x + dx * t, y = a.y + dy * t, z = a.z + dz * t})
                if ds < bd then bi, bd = i, ds end
            end
            if bd > 60 then -- not on the route: Go starts at point 1, Go back joins at the nearest point
                if dir > 0 then return 1, 1 end
                local ni, nd = 1, math.huge
                for i, p in ipairs(pts) do local f = far(p) if f < nd then ni, nd = i, f end end
                return ni, -1
            end
            if dir > 0 then
                if far(pts[bi + 1]) > 6 then return bi + 1, 1 end
                if bi + 2 <= n then return bi + 2, 1 end
                if loop then return n - 1, -1 end
                return 1, 1 -- at the end already: start over from point 1
            end
            if far(pts[bi]) > 6 then return bi, -1 end
            if bi > 1 then return bi - 1, -1 end
            if loop then return 2, 1 end
            return nil, "you are already at point 1"
        end

        local function alive(gen) return State.Active and R.Gen == gen end
        function R.Stop(quiet)
            local was = R.Running
            R.Gen += 1
            R.Running, R.Scanning, R.Target = false, false, nil
            if was then
                R.Status = "stopped"
                if not quiet then Notify("Route stopped") end
            end
        end
        W.RouteStop = R.Stop
        local function stream(pos) -- ask the game to load that area (only matters in games that load the map in pieces)
            task.spawn(function() pcall(function() Players.LocalPlayer:RequestStreamAroundAsync(pos, 5) end) end)
        end

        -- travel to one point; returns "done" | "cancelled" | "died" | "noground" | "pulled"
        local function travel(gen, char, p, clock)
            stream(Vector3.new(p.x, p.y, p.z))
            local pulled, waited = 0, 0
            for _ = 1, 50000 do
                if not alive(gen) then return "cancelled" end
                local c, r, h = GetChar()
                if c ~= char or not (r and r.Parent and h) or h.Health <= 0 then return "died" end
                local _, cfg = R.Data()
                local cur = r.Position
                local flat = Vector3.new(p.x - cur.X, 0, p.z - cur.Z)
                local rem = flat.Magnitude
                if rem < 1.5 and math.abs(p.y - cur.Y) < 5 then return "done" end
                local dir = rem > 0.01 and flat.Unit or nil
                local step = math.max(cfg.hop, cfg.speed / 20) -- high speeds need longer hops: about 20 hops a second at most
                local goal, final = nil, false
                if rem <= step or not dir then
                    final = true
                    goal = W.Ground(char, Vector3.new(p.x, p.y, p.z), p.y, nil, nil, 60)
                    if not goal and p.est then goal = W.Ground(char, Vector3.new(p.x, cur.Y, p.z), cur.Y, nil, nil, 500) end
                    if not goal and not p.est then goal = Vector3.new(p.x, p.y, p.z) end
                else
                    for o = 0, 200, 8 do -- a gap or void: look further ahead for the next ground
                        local len = math.min(step + o, rem)
                        goal = W.Ground(char, cur + dir * len, cur.Y, nil, nil, 300)
                        if goal or len >= rem then break end
                    end
                end
                if not goal then
                    if waited >= 6 then return "noground" end
                    if waited == 0 then stream(cur + (dir or Vector3.zero) * step) end
                    waited += 0.5
                    R.Status = "waiting for the map to load"
                    task.wait(0.5)
                else
                    waited = 0
                    local hopLen = (goal - cur).Magnitude
                    local face = dir or r.CFrame.LookVector * Vector3.new(1, 0, 1)
                    local cf = face.Magnitude > 0.01 and CFrame.lookAt(goal, goal + face) or CFrame.new(goal)
                    local okP = pcall(function()
                        State.Mount.Pivot(cf)
                        r.AssemblyLinearVelocity = Vector3.zero
                        r.AssemblyAngularVelocity = Vector3.zero
                    end)
                    if not okP then return "died" end
                    clock.t = math.max(clock.t, os.clock() - 0.03) + hopLen / cfg.speed
                    repeat RunService.Heartbeat:Wait() until not alive(gen) or os.clock() >= clock.t
                    if not alive(gen) then return "cancelled" end
                    if r.Parent and (r.Position - goal).Magnitude > math.max(15, hopLen * 0.7) then
                        pulled += 1
                        if pulled >= 5 then return "pulled" end
                    else
                        pulled = 0
                        if final then
                            if p.est and not p.scan then p.y, p.est = round2(goal.Y), nil touch() end -- now the real height is known
                            return "done"
                        end
                    end
                end
            end
            return "cancelled"
        end

        local WHY = {died = "you died or respawned", noground = "no ground within 200 studs ahead", pulled = "the game keeps pulling you back, try a lower speed"}
        local function run(gen, char, target, dir)
            local clock = {t = os.clock()}
            while alive(gen) do
                local pts = R.Data()
                local p = pts[target]
                if not p then return "that point is gone" end
                R.Target, R.Dir = target, dir
                R.Status = ("%s point %d of %d"):format(dir > 0 and "going to" or "going back to", target, #pts)
                local res = travel(gen, char, p, clock)
                if res == "cancelled" then return nil end
                if res ~= "done" then return WHY[res] or res end
                local _, cfg = R.Data()
                local n = #pts
                local nxt = target + dir
                if nxt < 1 or nxt > n then
                    if not (cfg.loop and n > 1) then return "finished" end
                    dir = -dir
                    nxt = target + dir
                end
                local t0 = os.clock()
                while alive(gen) do -- the wait at this point (read live, so you can change it while it runs)
                    local rem = (p.w or 0) - (os.clock() - t0)
                    if rem <= 0 then break end
                    R.Status = ("point %d: waiting %.1f s"):format(target, rem)
                    local _, _, h = GetChar()
                    if not h or h.Health <= 0 then return WHY.died end
                    task.wait(0.1)
                end
                target = nxt
            end
            return nil
        end
        function R.Start(dir)
            local pts, cfg = R.Data()
            local char, hrp = liveChar()
            if not char then return false end
            local pos = hrp.Position
            local target, d = R.Pick(pts, pos.X, pos.Y, pos.Z, dir, cfg.loop)
            if not target then R.Status = d Notify("Route: " .. d) return false end
            W.Cancel() -- one mover at a time (this also ends the current run)
            R.Gen += 1
            local gen = R.Gen
            R.Running = true
            W.Prev = hrp.CFrame
            task.spawn(function()
                local ok, why = pcall(run, gen, char, target, d)
                if not ok then warn("[Judo Hub] route error: " .. tostring(why)) why = "error (see F9)" end
                if R.Gen == gen then
                    R.Running, R.Target = false, nil
                    R.Status = why or "stopped"
                    if why == "finished" then Notify("Route finished", "success") elseif why then Notify("Route stopped: " .. why, "error") end
                end
            end)
            return true
        end

        -- ----- MAP SCAN: finds key places and names them from clues in the game (signs, prompts, model names, spawns). Plain rules, no AI. -----
        -- A fully loaded map is read from where you stand. If the game streams its map in pieces, your character hops from area to area to load them,
        -- then comes back. Results: State.Store.mapRoute.keys[PlaceId] = {{x, y, z, n = name}}; stop / Panic / death keep what was found so far.
        local WORDS = {"shop", "store", "bank", "house", "home", "base", "station", "police", "hospital", "garage", "school", "castle", "tower", "cave", "mine", "farm",
            "dock", "harbor", "port", "airport", "market", "mall", "hotel", "church", "temple", "arena", "lobby", "camp", "village", "town", "bridge", "prison", "jail",
            "museum", "factory", "warehouse", "bunker", "lab", "office", "restaurant", "cafe", "bar", "gym", "stadium", "portal", "vault", "cabin", "barn", "stable", "saloon", "sheriff", "island", "safe zone"}
        local PLAIN = {model = 1, part = 1, meshpart = 1, union = 1, folder = 1, map = 1, group = 1, world = 1, workspace = 1, terrain = 1, handle = 1, main = 1, open = 1, close = 1,
            interact = 1, use = 1, door = 1, wall = 1, floor = 1, roof = 1, tree = 1, rock = 1, grass = 1, road = 1, light = 1, lamp = 1, textlabel = 1, label = 1, props = 1, misc = 1, assets = 1}
        R.ScanCfg = {Range = 1000}
        function R.PrettyName(s)
            s = tostring(s or ""):gsub("<[^>]->", ""):gsub("[_%-]+", " "):gsub("(%l)(%u)", "%1 %2"):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
            s = (s:gsub("%s%d+$", ""))
            if #s < 3 or #s > 30 or not s:find("%a%a%a") or PLAIN[s:lower()] then return nil end
            return s
        end
        function R.HasPlaceWord(name) -- whole words only: "Bank" yes, "Bankrupt" no
            local low = " " .. name:lower():gsub("[^%a]+", " ") .. " "
            for _, w in ipairs(WORDS) do
                if low:find(" " .. w .. " ", 1, true) or low:find(" " .. w .. "s ", 1, true) then return true end
            end
            return false
        end
        -- strongest clues first; one place per ~45 studs, at most 2 places with the same name, 40 in total
        function R.Cluster(found)
            table.sort(found, function(a, b) if a.pr ~= b.pr then return a.pr > b.pr end return a.n < b.n end)
            local out, count = {}, {}
            for _, f in ipairs(found) do
                local ok = #out < 40 and (count[f.n] or 0) < 2
                if ok then
                    for _, o in ipairs(out) do
                        if (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2 < 45 * 45 and math.abs(o.y - f.y) < 40 then ok = false break end
                    end
                end
                if ok then
                    count[f.n] = (count[f.n] or 0) + 1
                    out[#out + 1] = f
                end
            end
            return out
        end
        function R.Keys()
            R.Data()
            local t = State.Store.mapRoute
            if type(t.keys) ~= "table" then t.keys = {} end
            local key = tostring(game.PlaceId)
            if type(t.keys[key]) ~= "table" then t.keys[key] = {} end
            local list = t.keys[key]
            for i = #list, 1, -1 do if not valid(list[i]) or type(list[i].n) ~= "string" then table.remove(list, i) end end
            return list
        end
        function R.AddKey(i)
            local k = R.Keys()[i]
            if k and R.Add(Vector3.new(k.x, k.y, k.z), true) then Notify("Added to route: " .. k.n) return true end
            return false
        end
        function R.ClearKeys()
            local list = R.Keys()
            for i = #list, 1, -1 do list[i] = nil end
            touch()
        end

        local function posOf(inst)
            while inst and inst ~= workspace do
                if inst:IsA("BasePart") then return inst.Position end
                if inst:IsA("Attachment") then return inst.WorldPosition end
                if inst:IsA("Model") then return inst:GetPivot().Position end
                inst = inst.Parent
            end
            return nil
        end
        local function ownerName(inst) -- nearest parent with a real name
            local a = inst.Parent
            for _ = 1, 4 do
                if not a or a == workspace then return nil end
                local n = R.PrettyName(a.Name)
                if n then return n end
                a = a.Parent
            end
            return nil
        end
        -- one instance -> {n, x, y, z, pr} or nil
        local function classify(d)
            local n, pos, pr
            if d:IsA("SpawnLocation") then
                n, pos, pr = "Spawn", d.Position, 5
            elseif d:IsA("ProximityPrompt") then
                n, pos, pr = R.PrettyName(d.ObjectText) or ownerName(d), posOf(d.Parent), 3
                if n and R.HasPlaceWord(n) then pr = 4 end
            elseif d:IsA("TextLabel") then
                local sg = d:FindFirstAncestorOfClass("SurfaceGui")
                if not sg then return nil end
                n = R.PrettyName(d.Text)
                if not n then return nil end
                pos, pr = posOf(sg.Adornee or sg.Parent), R.HasPlaceWord(n) and 6 or 1
            elseif d:IsA("Model") then
                n = R.PrettyName(d.Name)
                if not n or d:FindFirstChildOfClass("Humanoid") then return nil end
                local cf, sz = d:GetBoundingBox()
                local foot, word = math.max(sz.X, sz.Z), R.HasPlaceWord(n)
                if foot > 400 or foot < (word and 8 or 30) then return nil end
                pos, pr = cf.Position - Vector3.new(0, sz.Y / 2 - 3, 0), word and 5 or 2
            end
            if not (n and pos) or not (finite(pos.X) and finite(pos.Y) and finite(pos.Z)) then return nil end
            local m = d:FindFirstAncestorOfClass("Model")
            while m do -- nothing that a player wears or carries
                if Players:GetPlayerFromCharacter(m) then return nil end
                m = m:FindFirstAncestorOfClass("Model")
            end
            return {n = n, x = round2(pos.X), y = round2(pos.Y), z = round2(pos.Z), pr = pr}
        end

        function R.Scan()
            local char, hrp = liveChar()
            if not char then return false end
            W.Cancel()
            hrp = select(2, GetChar()) -- Smart hide may just have moved you
            R.Gen += 1
            local gen = R.Gen
            R.Running, R.Scanning, R.Status = true, true, "scan: reading the map"
            local home = hrp.Position
            local found, queue, conn = {}, {}, nil
            local function drain()
                local q = queue
                queue = {}
                for i, d in ipairs(q) do
                    if d.Parent then
                        local ok, f = pcall(classify, d)
                        if ok and f and #found < 5000 then found[#found + 1] = f end
                    end
                    if i % 1500 == 0 then RunService.Heartbeat:Wait() if not alive(gen) then return end end
                end
            end
            local function save()
                local list = R.Keys()
                local copy = {}
                for _, f in ipairs(found) do copy[#copy + 1] = f end
                local best = R.Cluster(copy)
                for i = #list, 1, -1 do list[i] = nil end
                for i, f in ipairs(best) do list[i] = {n = f.n, x = f.x, y = f.y, z = f.z} end
                touch()
                return #best
            end
            local function interesting(d) return d:IsA("Model") or d:IsA("ProximityPrompt") or d:IsA("TextLabel") or d:IsA("SpawnLocation") end
            local function work()
                conn = workspace.DescendantAdded:Connect(function(d) if #queue < 60000 and interesting(d) then queue[#queue + 1] = d end end)
                for _, d in ipairs(workspace:GetDescendants()) do if interesting(d) then queue[#queue + 1] = d end end
                drain()
                if not alive(gen) then return nil end
                save()
                if not workspace.StreamingEnabled then return "finished" end
                -- explore outward in 200-stud squares, always to the nearest square next to one that was reached
                local CELL, MAXC = 200, 90
                local seen, open, done = {["0,0"] = true}, {}, 0
                local function neighbours(cx, cz)
                    for _, o in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                        local nx, nz = cx + o[1], cz + o[2]
                        local k = nx .. "," .. nz
                        if not seen[k] and (nx * nx + nz * nz) * CELL * CELL <= R.ScanCfg.Range ^ 2 then
                            seen[k] = true
                            open[#open + 1] = {nx, nz}
                        end
                    end
                end
                neighbours(0, 0)
                local clock = {t = os.clock()}
                while alive(gen) and #open > 0 and done < MAXC do
                    local _, r = GetChar()
                    if not r then return WHY.died end
                    local bi, bd = 1, math.huge
                    for i, c in ipairs(open) do
                        local ds = (home.X + c[1] * CELL - r.Position.X) ^ 2 + (home.Z + c[2] * CELL - r.Position.Z) ^ 2
                        if ds < bd then bi, bd = i, ds end
                    end
                    local c = table.remove(open, bi)
                    done += 1
                    R.Status = ("scan: area %d, %d place(s) so far"):format(done, #R.Keys())
                    local res = travel(gen, char, {x = home.X + c[1] * CELL, y = r.Position.Y, z = home.Z + c[2] * CELL, est = true, scan = true}, clock)
                    if res == "cancelled" then return nil end
                    if res == "died" or res == "pulled" then return WHY[res] end
                    if res == "done" then neighbours(c[1], c[2]) end -- "noground" = edge of the map there: don't go further that way
                    task.wait(0.8) -- let the area load
                    drain()
                    if not alive(gen) then return nil end
                    save()
                end
                if alive(gen) then
                    R.Status = "scan: going back to where you started"
                    travel(gen, char, {x = home.X, y = home.Y, z = home.Z}, clock)
                end
                return alive(gen) and "finished" or nil
            end
            task.spawn(function()
                local ok, why = pcall(work)
                if conn then conn:Disconnect() end
                if not ok then warn("[Judo Hub] map scan error: " .. tostring(why)) why = "error (see F9)" end
                if R.Gen == gen then
                    R.Running, R.Scanning, R.Target = false, false, nil
                    local n = #R.Keys()
                    R.Status = why == "finished" and ("scan done: %d place(s)"):format(n) or ("scan stopped: " .. tostring(why))
                    Notify(why == "finished" and ("Map scan done: %d place(s) found"):format(n) or ("Map scan stopped: " .. tostring(why)), why == "finished" and "success" or "error")
                end
            end)
            return true
        end
    end)()

    -- auto-save on death (default off): the root is still there when Died fires
    local function hookChar(char)
        task.spawn(function()
            local hum = char:WaitForChild("Humanoid", 10)
            if not hum then return end
            hum.Died:Connect(function()
                if not (State.Active and W.AutoDeath) then return end
                local r = char:FindFirstChild("HumanoidRootPart")
                if r and r.Position.Y > workspace.FallenPartsDestroyHeight + 50 then pcall(saveDeath, r.CFrame) end
            end)
        end)
    end
    local lpW = Players.LocalPlayer
    if lpW then
        table.insert(State.Connections, lpW.CharacterAdded:Connect(hookChar))
        if lpW.Character then hookChar(lpW.Character) end
    end

    -- optional hotkeys (all default to none; set from the Waypoints tab)
    table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe or State.Rebinding or not State.Active then return end
        if os.clock() - W.KeyT < 0.4 then return end -- the key that was just bound must not also fire
        local k = input.KeyCode
        if k == Enum.KeyCode.Unknown or UserInputService:GetFocusedTextBox() then return end
        local K = W.Keys
        if k == K.Save then pcall(W.Save)
        elseif k == K.Next then pcall(W.Step, 1)
        elseif k == K.Prev then pcall(W.Step, -1)
        elseif k == K.Back then pcall(W.Back)
        elseif k == K.Panel then pcall(function() if W.Panel then W.Panel.Toggle() end end)
        elseif k == K.Chain then pcall(function() if W.Chain then W.Chain.Toggle() end end) end
    end))
end

-- SMART HIDE (toggle "SmartHide", Features:ToggleSmartHide, settings in State.Features.SmartHide): you steer a marker with the normal movement keys and the
-- camera follows it; your REAL body noclips along and stays inside the best cover near the marker (walls, mountains, the ground under it).
-- Spots are scored by how much of the body is inside something solid and how many players have a clear line to it from their head.
-- HONEST: nothing about your looks changes. Others can still see you while you cross open air, when there is no cover, or if their camera is inside / below
-- the cover. The game sees your real body's position, so hits and pickups work from there, not from the marker. The marker is only on your screen.
;(function()
    local H = {On = false, Gen = 0, Radius = 25, Speed = 60, Status = "off", Hidden = false}
    State.Features.SmartHide = H
    StoreLoad("smartHide", H, {"Radius", "Speed"})
    if H.Radius ~= H.Radius then H.Radius = 25 end
    if H.Speed ~= H.Speed then H.Speed = 60 end
    H.Radius, H.Speed = math.clamp(H.Radius, 8, 60), math.clamp(H.Speed, 16, 200)
    H.SaveCfg = function() StoreSave("smartHide", H, {"Radius", "Speed"}) end
    local V, target, targetScore, marker, conn, hadNoclip, moving, lastChar
    local BODY = {Vector3.new(0, 0, 0), Vector3.new(0, 2.2, 0), Vector3.new(0, -2.7, 0), Vector3.new(1.4, 0, 0), Vector3.new(-1.4, 0, 0), Vector3.new(0, 0, 1.2), Vector3.new(0, 0, -1.2)}
    local op, rp = OverlapParams.new(), RaycastParams.new()
    op.FilterType, rp.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
    rp.IgnoreWater = true

    -- pure: higher = better. buried 0..1, seen = players with a clear view, dist = studs from the marker
    function H.Score(buried, seen, dist)
        return buried * 100 - seen * 120 - dist * 1.2
    end

    local function characters()
        local list, heads = {}, {}
        for _, pl in ipairs(Players:GetPlayers()) do
            local ch = pl.Character
            if ch then
                list[#list + 1] = ch
                local hum, head = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("Head")
                if pl ~= Players.LocalPlayer and head and hum and hum.Health > 0 then heads[#heads + 1] = head.Position end
            end
        end
        return list, heads
    end
    -- terrain around a point, read once per search: returns solid(p)
    local function terrainTest(center, r)
        local ok, mats, occ, origin = pcall(function()
            local v = Vector3.new(r, r, r)
            local reg = Region3.new(center - v, center + v):ExpandToGrid(4)
            local m, o = workspace.Terrain:ReadVoxels(reg, 4)
            return m, o, reg.CFrame.Position - reg.Size / 2
        end)
        if not ok or not occ then return function() return false end end
        return function(p)
            local q = (p - origin) / 4
            local x, y, z = math.floor(q.X) + 1, math.floor(q.Y) + 1, math.floor(q.Z) + 1
            local cx, mx = occ[x], mats[x]
            local cy, my = cx and cx[y], mx and mx[y]
            local o = cy and cy[z]
            return o ~= nil and o >= 0.6 and my[z] ~= Enum.Material.Water and my[z] ~= Enum.Material.Air
        end
    end
    local function inPart(p)
        for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(0.2, 0.2, 0.2), op)) do
            if part.Transparency < 0.1 and not part:IsA("Terrain") then return true end
        end
        return false
    end
    -- can someone at `eye` see `p`? See-through things don't count as cover
    local function sees(eye, p)
        local from = eye
        for _ = 1, 6 do
            local d = p - from
            if d.Magnitude < 0.2 then return true end
            local res = workspace:Raycast(from, d, rp)
            if not res then return true end
            if res.Instance:IsA("Terrain") or res.Instance.Transparency < 0.1 then return false end
            from = res.Position + d.Unit * 0.2
        end
        return true
    end

    local function evaluate(spot, solid, heads, needBuried)
        local n = 0
        for i, off in ipairs(BODY) do
            local p = spot + off
            if solid(p) or inPart(p) then n += 1 elseif i == 1 and needBuried then return nil end -- the middle is in the open: not a hiding spot
        end
        return n / #BODY
    end
    local function countSeen(spot, heads)
        local n = 0
        for _, eye in ipairs(heads) do
            if (eye - spot).Magnitude < 1500 and (sees(eye, spot + BODY[2]) or sees(eye, spot) or sees(eye, spot + BODY[3])) then n += 1 end
        end
        return n
    end

    local function search()
        local chars, heads = characters()
        op.FilterDescendantsInstances, rp.FilterDescendantsInstances = chars, chars
        local solid = terrainTest(V, H.Radius + 12)
        local floorY = State.FallY() + 100 -- never near the void (plain Noclip pulls you back below FallY + 80)
        local list = {}
        local function try(off, needBuried)
            local spot = V + off
            if spot.Y < floorY then return end
            local b = evaluate(spot, solid, heads, needBuried)
            if b then list[#list + 1] = {spot = spot, buried = b, dist = off.Magnitude} end
        end
        try(Vector3.zero, false)
        try(Vector3.new(0, -6.5, 0), false)
        try(Vector3.new(0, -10, 0), true)
        for _, k in ipairs({0.2, 0.4, 0.7, 1}) do
            for a = 0, 7 do
                local ang = a * math.pi / 4 + k
                local x, z = math.cos(ang) * H.Radius * k, math.sin(ang) * H.Radius * k
                try(Vector3.new(x, 0, z), true)
                try(Vector3.new(x, -6.5, z), true)
                try(Vector3.new(x, 7, z), true)
            end
        end
        if target and (target - V).Magnitude <= H.Radius + 4 then -- the spot you are in keeps a small bonus, so you don't jitter between equal ones
            local b = evaluate(target, solid, heads, false)
            list[#list + 1] = {spot = target, buried = b, dist = math.max((target - V).Magnitude - 8, 0)}
        end
        table.sort(list, function(a, b) return H.Score(a.buried, 0, a.dist) > H.Score(b.buried, 0, b.dist) end)
        local best, bestS
        for i, c in ipairs(list) do
            if i > 10 then break end -- the sight check is the expensive part: only the most promising spots
            c.seen = countSeen(c.spot, heads)
            local s = H.Score(c.buried, c.seen, c.dist)
            if not best or s > bestS then best, bestS = c, s end
        end
        if not best then return end
        target, targetScore = best.spot, bestS
        H.Hidden = best.seen == 0 and (best.buried >= 0.85 or #heads > 0)
        if H.Hidden and best.buried >= 0.85 then H.Status = ("hidden inside cover, no clear view from %d other player(s)"):format(#heads)
        elseif H.Hidden then H.Status = ("out of sight of %d player(s), but not fully inside cover"):format(#heads)
        elseif best.seen > 0 then H.Status = ("EXPOSED: %d player(s) can see you, move closer to a wall"):format(best.seen)
        else H.Status = "no good cover here, move closer to a wall or hill" end
    end

    local function killMarker() if marker then pcall(function() marker:Destroy() end) marker = nil end end
    local function makeMarker()
        killMarker()
        local p = Instance.new("Part")
        p.Name = "JudoHideMarker"
        p.Shape = Enum.PartType.Ball
        p.Size = Vector3.new(2, 2, 2)
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
        p.Material, p.Color, p.Transparency = Enum.Material.Neon, Color3.fromRGB(120, 200, 255), 0.4
        p.Position = V
        p.Parent = workspace.CurrentCamera -- only on your screen
        marker = p
    end

    local function step(dt)
        local char, hrp, hum = GetChar()
        if char ~= lastChar or not (hrp and hrp.Parent and hum) or hum.Health <= 0 or not State.Features.Noclip.Enabled then
            Features:ToggleSmartHide(false)
            return
        end
        dt = math.min(dt, 0.1)
        -- the marker walks like you would: normal movement keys, along the ground, through walls
        local mv = hum.MoveDirection
        moving = mv.Magnitude > 0.05
        if moving then
            local p = V + Vector3.new(mv.X, 0, mv.Z) * math.max(hum.WalkSpeed, 8) * dt
            V = State.Waypoints.Ground(char, p, V.Y, nil, nil, 25) or p
        end
        if not UserInputService:GetFocusedTextBox() then
            local up = (UserInputService:IsKeyDown(Enum.KeyCode.PageUp) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.PageDown) and 1 or 0)
            if up ~= 0 then V += Vector3.new(0, up * 30 * dt, 0) end
        end
        if V.Y < State.FallY() + 100 then V = Vector3.new(V.X, State.FallY() + 100, V.Z) end
        if not (marker and marker.Parent) then makeMarker() end
        marker.Position = V
        local cam = workspace.CurrentCamera
        if cam and cam.CameraSubject ~= marker then cam.CameraSubject = marker end
        -- the body follows its hiding spot at a limited speed (no teleports), faster only when the marker gets far ahead
        local goal = target or V
        local d = goal - hrp.Position
        local sp = math.max(H.Speed, moving and hum.WalkSpeed * 1.5 or 0)
        local pos = d.Magnitude <= sp * dt and goal or hrp.Position + d.Unit * sp * dt
        hrp.CFrame = CFrame.new(pos) * (hrp.CFrame - hrp.Position)
        hrp.AssemblyLinearVelocity, hrp.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end

    function Features:ToggleSmartHide(val)
        val = val and true or false
        if val == H.On then SyncToggle("SmartHide", val) return end
        H.Gen += 1
        local gen = H.Gen
        if conn then conn:Disconnect() conn = nil end
        if val then
            local char, hrp, hum = GetChar()
            if not (char and hrp and hum and hum.Health > 0) then
                SyncToggle("SmartHide", false)
                Notify("Smart hide: no living character yet", "error")
                return
            end
            if hum.SeatPart then
                SyncToggle("SmartHide", false)
                Notify("Smart hide: get out of the seat first", "error")
                return
            end
            pcall(function() State.Waypoints.Cancel() end) -- one mover at a time
            pcall(function() if State.Features.Fly.Enabled then Features:ToggleFly(false) end end)
            hadNoclip = State.Features.Noclip.Enabled
            if not hadNoclip then
                Features:ToggleNoclip(true)
                State.RememberSet("Noclip", false) -- it belongs to Smart hide: don't bring it back on its own next time
            end
            H.On, H.Status, H.Hidden = true, "looking for cover", false
            lastChar, V, target, targetScore, moving = char, hrp.Position, nil, nil, false
            makeMarker()
            local errs = 0
            local function guarded(fn, ...)
                local ok, err = pcall(fn, ...)
                if ok then errs = 0 return end
                errs += 1
                if errs == 1 then warn("[Judo Hub] Smart hide error: " .. tostring(err)) end
                if errs >= 20 and H.On then
                    Notify("Smart hide turned off (internal error, see F9)", "error")
                    Features:ToggleSmartHide(false)
                end
            end
            conn = RunService.Heartbeat:Connect(function(dt)
                if H.Gen ~= gen or not H.On then return end
                if not State.Active then Features:ToggleSmartHide(false) return end
                guarded(step, dt)
            end)
            task.spawn(function()
                while State.Active and H.On and H.Gen == gen do
                    guarded(search)
                    task.wait(0.35)
                end
            end)
            Notify("Smart hide ON: walk the blue marker, your body hides in cover near it. Page Up / Page Down moves the marker up and down")
            SyncToggle("SmartHide", true)
        else
            H.On, H.Hidden, H.Status = false, false, "off"
            killMarker()
            local char, hrp, hum = GetChar()
            if hrp and hrp.Parent and hum and hum.Health > 0 and char == lastChar and V then -- come back out where the marker stands
                pcall(function()
                    hrp.CFrame = CFrame.new(State.Waypoints.Ground(char, V, V.Y, nil, nil, 60) or V) * (hrp.CFrame - hrp.Position)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end)
            end
            local cam = workspace.CurrentCamera
            if cam and hum then cam.CameraSubject = hum end
            if not hadNoclip and State.Features.Noclip.Enabled then Features:ToggleNoclip(false) end -- also pushes you out if the marker was inside a wall
            lastChar, target = nil, nil
            Notify("Smart hide off")
            SyncToggle("SmartHide", false)
        end
    end

    -- any other trip (route, hop, glide, teleport) takes over: Smart hide switches off first
    local M = State.Mount
    if M and M.Pivot then
        local base = M.Pivot
        M.Pivot = function(...)
            if H.On then Features:ToggleSmartHide(false) end
            return base(...)
        end
    end
end)()

-- FREECAM TP (Waypoints tab): turn freecam on, then mark spots / teleport to the point under your mouse. Marks are normal waypoints ("Mark N")
-- saved per game through the waypoints store. The freecam camera and the world markers are YOU ONLY (client-side); the teleport moves your
-- REAL character, so everyone sees it. Click = mark, right-click a marker = remove, middle click / T = TP to the mouse point, Enter = TP to
-- the last mark, Backspace = undo last mark. Travel uses State.Waypoints.Tp (so the Waypoints travel style / mount-aware helper apply).
-- Gen-guarded; ends on toggle off, respawn, Panic / StopAll, unload and when freecam is switched off elsewhere.
-- API: State.FreecamTP.Start() | .Stop() | .Toggle() | .Mark() | .Undo() | .TpHere() | .TpLast() | .TestOn() | .TestOff()
do
    local FT = {On = false, Gen = 0, Started = false, MarkClick = true, Snap = true, Markers = true, MaxDist = 500, Leave = true,
        Key = Enum.KeyCode.T, KeyT = 0, RDown = 0, RPos = Vector2.zero, RValid = false, Shown = {}, Rev = -1, TestId = nil}
    State.FreecamTP = FT
    local CFG_KEYS = {"MarkClick", "Snap", "Markers", "MaxDist", "Leave"}
    StoreLoad("freecamTpCfg", FT, CFG_KEYS)
    FT.MaxDist = math.clamp(FT.MaxDist, 100, 2000)
    FT.SaveCfg = function() StoreSave("freecamTpCfg", FT, CFG_KEYS) end
    local MAXN = 30
    local folder, hud

    local function finite(n) return type(n) == "number" and n == n and math.abs(n) < 1e7 end
    local function round2(v) return math.floor(v * 100 + 0.5) / 100 end
    local function charHeight()
        local _, hrp, hum = GetChar()
        if hrp and hum then return hum.HipHeight + hrp.Size.Y / 2 + 0.1 end
        return 3
    end
    local function markNum(name) return type(name) == "string" and tonumber(name:match("^Mark (%d+)$")) end
    local function bucket()
        local s = State.Store
        if type(s.waypoints) ~= "table" then s.waypoints = {} end
        local key = tostring(game.PlaceId)
        local b = s.waypoints[key]
        if type(b) ~= "table" then b = {} s.waypoints[key] = b end
        return b
    end
    local function indexOfId(id)
        for i, e in ipairs(State.Waypoints.List()) do if e.id == id then return i end end
        return nil
    end
    local function removeId(id)
        local i = id and indexOfId(id)
        if i then return State.Waypoints.Delete(i) end
        return false
    end
    -- add a waypoint at a CFrame (same entry shape as Waypoints.Save). Returns the new id or nil.
    local function addEntry(cf, name)
        local W = State.Waypoints
        local b = bucket()
        if #b >= MAXN then Notify("Freecam TP: this game already has " .. MAXN .. " waypoints (delete one first)", "error") return nil end
        local seq = (tonumber(State.Store.waypointSeq) or 0) + 1
        State.Store.waypointSeq = seq
        local p = cf.Position
        local _, ry = cf:ToOrientation()
        if not (finite(p.X) and finite(p.Y) and finite(p.Z)) then return nil end
        b[#b + 1] = {id = seq, name = name, x = round2(p.X), y = round2(p.Y), z = round2(p.Z), ry = round2(ry)}
        W.Rev += 1
        SaveStore()
        return seq
    end
    local function marks()
        local out = {}
        for _, e in ipairs(State.Waypoints.List()) do
            local n = markNum(e.name)
            if n then out[#out + 1] = {id = e.id, name = e.name, n = n, x = e.x, y = e.y, z = e.z} end
        end
        return out
    end
    local function lastMark()
        local best
        for _, m in ipairs(marks()) do if not best or m.id > best.id then best = m end end
        return best
    end

    -- ----- world markers + HUD (client only) -----
    local function clearMarkers()
        FT.Shown = {}
        if folder then pcall(function() folder:Destroy() end) folder = nil end
    end
    local function syncMarkers()
        FT.Rev = State.Waypoints.Rev
        if not FT.On or not FT.Markers then clearMarkers() return end
        if not (folder and folder.Parent) then
            folder = Instance.new("Folder")
            folder.Name = "JudoFreecamTPMarks"
            folder.Parent = workspace
            FT.Shown = {}
        end
        local want, drop = {}, charHeight() - 0.8
        for _, m in ipairs(marks()) do want[m.id] = m end
        for id, rec in pairs(FT.Shown) do
            if not want[id] or rec.name ~= want[id].name or not rec.part.Parent then rec.part:Destroy() FT.Shown[id] = nil end
        end
        for id, m in pairs(want) do
            if not FT.Shown[id] then
                local part = Instance.new("Part")
                part.Name = "JudoMark"
                part.Shape = Enum.PartType.Ball
                part.Size = Vector3.new(2.4, 2.4, 2.4)
                part.Anchored, part.CanCollide, part.CanTouch = true, false, false
                part.CanQuery = true
                part.Material = Enum.Material.Neon
                part.Color = Color3.fromRGB(255, 190, 60)
                part.Position = Vector3.new(m.x, m.y - drop, m.z)
                part:SetAttribute("wid", id)
                local bb = Instance.new("BillboardGui")
                bb.Size = UDim2.fromOffset(110, 22)
                bb.StudsOffset = Vector3.new(0, 2.2, 0)
                bb.AlwaysOnTop = true
                bb.Parent = part
                local tl = Instance.new("TextLabel")
                tl.Size = UDim2.fromScale(1, 1)
                tl.BackgroundTransparency = 1
                tl.Text = m.name
                tl.TextColor3 = Color3.fromRGB(255, 220, 120)
                tl.TextStrokeTransparency = 0.3
                tl.TextSize = 14
                tl.Font = Enum.Font.GothamBold
                tl.Parent = bb
                part.Parent = folder
                FT.Shown[id] = {part = part, name = m.name}
            end
        end
    end
    local function clearHud() if hud then pcall(function() hud:Destroy() end) hud = nil end end
    local function buildHud()
        clearHud()
        pcall(function()
            local g = Instance.new("ScreenGui")
            g.Name = "JudoFreecamTPHud"
            g.ResetOnSpawn = false
            g.IgnoreGuiInset = true
            g.DisplayOrder = 49
            g.Parent = (gethui and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")
            local tl = Instance.new("TextLabel")
            tl.Size = UDim2.fromOffset(640, 26)
            tl.AnchorPoint = Vector2.new(0.5, 0)
            tl.Position = UDim2.new(0.5, 0, 0, 8)
            tl.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
            tl.BackgroundTransparency = 0.25
            tl.TextColor3 = Color3.fromRGB(255, 220, 120)
            tl.TextSize = 14
            tl.Font = Enum.Font.GothamBold
            tl.Text = "FREECAM TP: click = mark, middle = TP here, Enter = TP to last mark, Backspace = undo"
            tl.Active = false
            tl.Parent = g
            hud = g
        end)
    end

    function FT.Stop(silent)
        if not FT.On then return end
        FT.On = false
        FT.Gen += 1
        clearMarkers()
        clearHud()
        if FT.Started then
            FT.Started = false
            local Fc = State.Features.Freecam
            if Fc and Fc.Enabled and SetFreecam then pcall(SetFreecam, false) end
        end
        local t = State.Toggles.FreecamTP
        if t and t.Active then t:Set(false) end
        if not silent then Notify("Freecam TP off") end
    end

    function FT.Start()
        if FT.On or not State.Active then return end
        FT.On = true
        FT.Gen += 1
        local gen = FT.Gen
        local Fc = State.Features.Freecam
        FT.Started = not (Fc and Fc.Enabled)
        if FT.Started then SetFreecam(true) end
        buildHud()
        syncMarkers()
        task.spawn(function()
            while State.Active and FT.On and FT.Gen == gen do
                task.wait(0.2)
                if FT.Gen ~= gen then return end
                local f = State.Features.Freecam
                if not (f and f.Enabled) then FT.Started = false break end -- freecam was switched off elsewhere (Panic, button)
                if FT.Rev ~= State.Waypoints.Rev then pcall(syncMarkers) end
            end
            if FT.Gen == gen then FT.Stop(true) end
        end)
        Notify("Freecam TP on: your camera and markers are only yours; teleporting moves your real character")
    end
    function FT.Toggle() if FT.On then FT.Stop() else FT.Start() end end

    -- ----- picking a point under the mouse -----
    local function rayParams(withMarks)
        local rp = RaycastParams.new()
        if withMarks then
            rp.FilterType = Enum.RaycastFilterType.Include
            rp.FilterDescendantsInstances = {folder}
        else
            rp.FilterType = Enum.RaycastFilterType.Exclude
            local ex = {}
            if folder then ex[#ex + 1] = folder end
            local ch = Players.LocalPlayer.Character
            if ch then ex[#ex + 1] = ch end
            rp.FilterDescendantsInstances = ex
        end
        return rp
    end
    local function mouseRay()
        local cam = workspace.CurrentCamera
        if not cam then return nil end
        local loc = UserInputService:GetMouseLocation()
        local r = cam:ViewportPointToRay(loc.X, loc.Y)
        return r.Origin, r.Direction.Unit, cam
    end
    -- returns a CFrame to stand at (with camera yaw), and whether the ray really hit something
    local function pickPoint()
        local o, d, cam = mouseRay()
        if not o then return nil end
        local rp = rayParams(false)
        local res = workspace:Raycast(o, d * FT.MaxDist, rp)
        local hitPos, nrm, hit
        if res then hitPos, nrm, hit = res.Position, res.Normal, true
        else hitPos, nrm, hit = o + d * FT.MaxDist, Vector3.new(0, 1, 0), false end
        local p = hitPos + nrm * 0.5
        if FT.Snap then
            local down = workspace:Raycast(hitPos + nrm, Vector3.new(0, -150, 0), rp)
            if down then p = down.Position end
        end
        local _, ry = cam.CFrame:ToOrientation()
        local cf = CFrame.new(p + Vector3.new(0, charHeight(), 0)) * CFrame.Angles(0, ry, 0)
        if FT.Snap and State.Waypoints and State.Waypoints.Ground then -- stand ON the ground there (same ground check as the Waypoint TP hops)
            local gp = State.Waypoints.Ground(Players.LocalPlayer.Character, cf.Position, cf.Position.Y, nil, nil, 3000)
            if gp then cf = CFrame.new(gp) * (cf - cf.Position) end
        end
        return cf, hit
    end
    local function nextName()
        local mx = 0
        for _, m in ipairs(marks()) do if m.n > mx then mx = m.n end end
        return "Mark " .. (mx + 1)
    end

    function FT.Mark()
        if not FT.On then return nil end
        local cf, hit = pickPoint()
        if not cf then return nil end
        local name = nextName()
        local id = addEntry(cf, name)
        if not id then return nil end
        syncMarkers()
        Notify(hit and ("Marked " .. name) or ("Nothing under the mouse: marked " .. name .. " at max distance (" .. FT.MaxDist .. " studs)"), "success")
        return id
    end
    function FT.Undo()
        local m = lastMark()
        if not m then Notify("Freecam TP: no marks to undo") return false end
        removeId(m.id)
        syncMarkers()
        Notify("Removed " .. m.name)
        return true
    end
    local function finishTp(ok)
        if ok and FT.Leave and FT.On then FT.Stop() end
    end
    function FT.TpLast()
        local m = lastMark()
        if not m then Notify("Freecam TP: no marks yet (click to mark one)") return false end
        local i = indexOfId(m.id)
        if not i then return false end
        local ok = State.Waypoints.Tp(i)
        finishTp(ok)
        return ok
    end
    function FT.TpHere()
        local cf = pickPoint()
        if not cf then return false end
        local id = addEntry(cf, "__fctp") -- temporary waypoint so the shared travel code does the move
        if not id then return false end
        local i = indexOfId(id)
        local ok = i and State.Waypoints.Tp(i) or false
        removeId(id)
        finishTp(ok)
        return ok
    end
    local function removeUnderMouse()
        if not (folder and folder.Parent) then return end
        local o, d = mouseRay()
        if not o then return end
        local res = workspace:Raycast(o, d * 2000, rayParams(true))
        local id = res and res.Instance and res.Instance:GetAttribute("wid")
        if id and removeId(id) then syncMarkers() Notify("Removed marker") end
    end

    -- ----- input (one permanent connection set; everything checks FT.On) -----
    local function overHub(loc)
        if not (State.Visible and not State.Minimized and State.Gui) then return false end
        local main = State.Gui:FindFirstChild("Main")
        if not main then return false end
        local pt = loc
        if not State.Gui.IgnoreGuiInset then pt = loc - game:GetService("GuiService"):GetGuiInset() end
        local a, s = main.AbsolutePosition, main.AbsoluteSize
        return pt.X >= a.X and pt.X <= a.X + s.X and pt.Y >= a.Y and pt.Y <= a.Y + s.Y
    end
    table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gpe)
        if not (FT.On and State.Active) or State.Rebinding then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.Keyboard then
            if gpe or UserInputService:GetFocusedTextBox() then return end
            if os.clock() - FT.KeyT < 0.4 then return end
            local k = input.KeyCode
            if k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter then pcall(FT.TpLast)
            elseif k == Enum.KeyCode.Backspace then pcall(FT.Undo)
            elseif k ~= Enum.KeyCode.Unknown and k == FT.Key then pcall(FT.TpHere) end
            return
        end
        local loc = UserInputService:GetMouseLocation()
        if gpe or overHub(loc) then FT.RValid = false return end
        if t == Enum.UserInputType.MouseButton1 then
            if FT.MarkClick then pcall(FT.Mark) end
        elseif t == Enum.UserInputType.MouseButton2 then
            FT.RDown, FT.RPos, FT.RValid = os.clock(), loc, true
        elseif t == Enum.UserInputType.MouseButton3 then
            pcall(FT.TpHere)
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if not (FT.On and FT.RValid) or input.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
        FT.RValid = false
        -- a quick right-click (not a look-around drag) removes the marker under the mouse
        if os.clock() - FT.RDown < 0.3 and (UserInputService:GetMouseLocation() - FT.RPos).Magnitude < 6 then pcall(removeUnderMouse) end
    end))
    local lpF = Players.LocalPlayer
    if lpF then table.insert(State.Connections, lpF.CharacterAdded:Connect(function() if FT.On then FT.Stop() end end)) end

    -- self-test helpers: on = mode on + a mark 8 studs in front of you; off = remove that mark and restore
    function FT.TestOn()
        local _, hrp = GetChar()
        if not hrp then return false end
        FT.Start()
        local cf = CFrame.new(hrp.Position + hrp.CFrame.LookVector * 8)
        FT.TestId = addEntry(cf, nextName())
        syncMarkers()
        return FT.TestId ~= nil
    end
    function FT.TestOff()
        if FT.TestId then removeId(FT.TestId) FT.TestId = nil end
        FT.Stop(true)
        return true
    end
end

-- SELF-TEST HOOK: lets a separate test script switch every solo-testable feature on and off and read the result.
-- It only exposes the hub's own tables to your own executor session (getgenv); nothing here runs by itself.
do
    local genv = getgenv and getgenv() or _G
    local F = Features
    local function flip(fn) return function() return fn() end end
    genv.JudoState = State
    genv.JudoTests = {
        {"Fly", function() F:ToggleFly(true) end, function() F:ToggleFly(false) end},
        {"Fullbright", function() Features:ToggleFullbright(true) end, function() Features:ToggleFullbright(false) end},
        {"MountNoclip", function() Features:ToggleMountNoclip(true) end, function() Features:ToggleMountNoclip(false) end},
        {"MountFly", function()
            if not State.Mount.Active() then SessionNote("MountFly test: skipped (not mounted)") Notify("MountFly test skipped: sit on a mount first") return end
            F:ToggleMountFly(true)
        end, function() F:ToggleMountFly(false) end},
        {"Noclip", function() F:ToggleNoclip(true) end, function() F:ToggleNoclip(false) end},
        {"WallNoclip", function() F:ToggleWallNoclip(true) end, function() F:ToggleWallNoclip(false) end},
        {"SafeNoclip", function() F:ToggleSafeNoclip(true) end, function() F:ToggleSafeNoclip(false) end},
        {"SafeNoclipLevels", function()
            local api = State.SafeNoclipAPI
            F:ToggleSafeNoclip(true)
            State.SNCTestGen = (State.SNCTestGen or 0) + 1
            local tg = State.SNCTestGen
            task.spawn(function() -- cycle every level while it runs, end on the default (3)
                for lvl = 1, 5 do
                    if State.SNCTestGen ~= tg then return end
                    local ok, err = pcall(api.SetLevel, lvl)
                    if not ok then SessionNote("SafeNoclipLevels: level " .. lvl .. " failed: " .. tostring(err)) end
                    task.wait(0.4)
                end
                pcall(api.SetLevel, 3)
            end)
        end, function()
            State.SNCTestGen = (State.SNCTestGen or 0) + 1
            pcall(State.SafeNoclipAPI.SetLevel, 3)
            F:ToggleSafeNoclip(false)
        end},
        {"WalkSpeed", function() F:ToggleWalkSpeed(true) end, function() F:ToggleWalkSpeed(false) end},
        {"JumpPower", function() F:ToggleJumpPower(true) end, function() F:ToggleJumpPower(false) end},
        {"Pogo", function() F:TogglePogo(true) end, function() F:TogglePogo(false) end},
        {"Stilts", function() F:ToggleStilts(true) end, function() F:ToggleStilts(false) end},
        {"Moonwalk", function() F:ToggleMoonwalk(true) end, function() F:ToggleMoonwalk(false) end},
        {"AimLock", flip(ToggleLockOn), flip(ToggleLockOn)},
        {"AimEspTags", flip(ToggleLockEsp), flip(ToggleLockEsp)},
        {"ESP", flip(ToggleVisEsp), flip(ToggleVisEsp)},
        {"FOVCircle", flip(ToggleFovDraw), flip(ToggleFovDraw)},
        {"Trigger", flip(ToggleTrigger), flip(ToggleTrigger)},
        {"Dodge", flip(ToggleDodge), flip(ToggleDodge)},
        {"DodgeTrainer", flip(ToggleDodgeTrainer), flip(ToggleDodgeTrainer)},
        {"SafeReturn", function() State.SafeAPI.Return() end, function() State.SafeAPI.Check(false) end},
        {"Waypoints", function()
            local W = State.Waypoints
            local i = W.Save("__test", true)
            W.Save("__test2", true)
            if i then local st = W.Style W.Style = "Instant" W.Tp(i) W.Style = st end
            -- one hop trip (> 120 studs) when a far saved waypoint exists; skips safely otherwise
            pcall(W.HopTest, true)
        end, function()
            local W = State.Waypoints
            pcall(W.HopTest, false)
            local list = W.List()
            for i = #list, 1, -1 do if list[i].name == "__test" or list[i].name == "__test2" then W.Delete(i) end end
        end},
        {"WaypointTP", function()
            local W = State.Waypoints
            if W and W.ChainTest then W.ChainTest(true) end -- 2 temp locations, TP -> wait -> Hop chain, played
        end, function()
            local W = State.Waypoints
            if W and W.ChainTest then W.ChainTest(false) end
        end},
        {"SmartHide", function() Features:ToggleSmartHide(true) end, function() Features:ToggleSmartHide(false) end},
        {"Invisibility", flip(ToggleInvis), flip(ToggleInvis)},
        {"TornadoSpin", flip(ToggleSpin), flip(ToggleSpin)},
        {"Stabilizer", flip(ToggleStabilizer), flip(ToggleStabilizer)},
        {"BlackHole", flip(ToggleBlackHole), flip(ToggleBlackHole)},
        {"Telekinesis", flip(ToggleTelekinesis), flip(ToggleTelekinesis)},
        {"VehicleSteal", flip(ToggleVehicleSteal), flip(ToggleVehicleSteal)},
        {"VoiceReact", flip(ToggleVoiceReact), flip(ToggleVoiceReact)},
        {"LimbRain", flip(ToggleLimbRain), flip(ToggleLimbRain)},
        {"PinNearest", flip(TogglePinNearest), flip(TogglePinNearest)},
        {"Possess", flip(TogglePossess), flip(TogglePossess)},
        {"VisualCombo", flip(ToggleVisualCombo), flip(ToggleVisualCombo)},
        {"FreecamTP", function() State.FreecamTP.TestOn() end, function() State.FreecamTP.TestOff() end},
        {"HitIndicator", function() State.Features.HitIndicator.TestOn() end, function() State.Features.HitIndicator.TestOff() end},
    }
end
