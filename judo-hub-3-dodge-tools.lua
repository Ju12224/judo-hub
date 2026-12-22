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
-- AUTO (SafeNet.Auto, default on) acts by itself only when something is clearly wrong: falling into the void, a NaN / absurd
-- position, a runaway speed, or sitting inside solid geometry for 0.75 s with no noclip running. If it has to act more than 5 times
-- in a minute it switches Auto off (something keeps pushing you) and says so. Moves your REAL character, so others see it.
-- Settings (in-code defaults): SafeNet.Enabled (bool, true), SafeNet.Auto (bool, true), SafeNet.StopMoves (bool, true).
-- API: State.SafeAPI.Return(stepsBack?) -> ok, note | .Check(immediate?) | .Status() -> string | .Set("Enabled"|"Auto"|"StopMoves", bool)
do
    local SN = {Enabled = true, Auto = true, StopMoves = true, Pts = {}, Last = nil, Returns = 0, AutoReturns = 0, StepBack = 0, LastReturnT = 0, Recent = {}, Status = "starting"}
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
    stop(function() if Features.ToggleWallNoclip then Features:ToggleWallNoclip(false) end end) -- wall noclip: parts solid again
    stop(function() if Features.ToggleSafeNoclip then Features:ToggleSafeNoclip(false) end end) -- safe noclip: collisions back, HUD removed
    stop(function() local ft = State.FreecamTP if ft and ft.On then ft.Stop(true) end end) -- Freecam TP mode (markers + HUD)
    stop(function() if State.DodgeTrainerStop then State.DodgeTrainerStop() end end) -- fake test shots and their panel
    stop(function() SessionNote("PANIC: all loops stopped") end)
    stop(StopLockOn) stop(StopLockEsp) stop(StopTeamScan) stop(StopVisuals) stop(StopDodge) stop(StopInvis)
    stop(function() if F.Freecam and F.Freecam.Enabled and SetFreecam then SetFreecam(false) end end) -- give the camera back too
    stop(function() local w = State.Waypoints if w and w.Cancel then w.Cancel() end end) -- waypoint glide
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
        Keys = {Save = Enum.KeyCode.Unknown, Next = Enum.KeyCode.Unknown, Prev = Enum.KeyCode.Unknown, Back = Enum.KeyCode.Unknown, Route = Enum.KeyCode.Unknown, Block = Enum.KeyCode.Unknown}}
    State.Waypoints = W
    local R = {Gen = 0, Playing = false, Status = "idle"}
    W.Route = R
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
        W.Gen += 1 W.Gliding = false R.Gen += 1 R.Playing = false
        if W.BlockStop then pcall(W.BlockStop, true) end -- Panic / StopAll / a new teleport also end a running block script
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

    -- blocking glide of the real root toward cf at `speed` studs/s; ok() = keep going. Returns "done" | "cancelled" | "interrupted" (died / respawned)
    local function glideTo(char, cf, speed, ok)
        local rot = cf - cf.Position
        while true do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            if not State.Active or not ok() then return "cancelled" end
            local c, r, h = GetChar()
            if c ~= char or not (r and r.Parent) or not h or h.Health <= 0 then return "interrupted" end
            local d = cf.Position - r.Position
            local step = math.clamp(speed, 10, 2000) * dt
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
    local function hopTo(char, cf, ok, hd, ht)
        local dist = math.clamp(hd or W.HopDist, 10, 200)
        local delay = math.clamp(ht or W.HopDelay, 0, 0.5)
        local lift = W.HopLift and 4 or 0
        local rot = cf - cf.Position
        local hops = 0
        while true do
            if not State.Active or not ok() then return "cancelled" end
            local c, r, h = GetChar()
            if c ~= char or not (r and r.Parent) or not h or h.Health <= 0 then return "interrupted" end
            local d = cf.Position - r.Position
            local last = d.Magnitude <= dist
            local okP = pcall(function()
                if last then
                    State.Mount.Pivot(cf)
                else
                    State.Mount.Pivot(CFrame.new(r.Position + d.Unit * dist + Vector3.new(0, lift, 0)) * rot)
                end
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end)
            if not okP then return "interrupted" end
            if last then return "done" end
            hops += 1
            if hops > 400 then return "cancelled" end -- hard cap (400 x 10 studs)
            task.wait(delay)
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
            if hop then reason = hopTo(char, cf, function() return W.Gen == gen end)
            else reason = glideTo(char, cf, W.Speed, function() return W.Gen == gen end) end
            if W.Gen == gen then W.Gliding = false end
            if reason == "done" then Notify((hop and "Hopped to " or "Glided to ") .. label, "success")
            elseif reason == "interrupted" then Notify("Waypoints: " .. (hop and "hop" or "glide") .. " stopped (you died or respawned)") end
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

    -- ===== ROUTE: play a list of waypoint steps one after another (3 named slots per game) =====
    -- State.Store.routes[tostring(PlaceId)] = {cur = 1..3, slots = {{name=, steps = {{id=, wait=, style="Default"|"Instant"|"Glide"}}} x3},
    -- loop, pingpong, random, nearest, resume (booleans), mult (0.25..4)}. Steps point at waypoint ids, so renaming never breaks a route.
    -- One Gen-guarded loop (R.Gen) plays it; Panic / StopAll / unload / Stop end it. Your REAL character moves, so everyone sees it.
    local MAXSTEPS = 100
    local function routeData()
        local s = State.Store
        if type(s.routes) ~= "table" then s.routes = {} end
        local key = tostring(game.PlaceId)
        local rd = s.routes[key]
        if type(rd) ~= "table" then rd = {} s.routes[key] = rd end
        if type(rd.slots) ~= "table" then rd.slots = {} end
        for i = 1, 3 do
            local sl = rd.slots[i]
            if type(sl) ~= "table" then sl = {} rd.slots[i] = sl end
            if type(sl.name) ~= "string" or sl.name == "" then sl.name = "Route " .. i end
            if type(sl.steps) ~= "table" then sl.steps = {} end
        end
        if type(rd.cur) ~= "number" or rd.cur < 1 or rd.cur > 3 then rd.cur = 1 end
        rd.cur = math.floor(rd.cur)
        for _, k in ipairs({"loop", "pingpong", "random", "nearest"}) do if type(rd[k]) ~= "boolean" then rd[k] = false end end
        if type(rd.resume) ~= "boolean" then rd.resume = true end
        if type(rd.mult) ~= "number" or rd.mult ~= rd.mult then rd.mult = 1 end
        rd.mult = math.clamp(rd.mult, 0.25, 4)
        return rd
    end
    local function curSteps()
        local rd = routeData()
        local st = rd.slots[rd.cur].steps
        for i = #st, 1, -1 do
            local s = st[i]
            if type(s) ~= "table" or type(s.id) ~= "number" then
                table.remove(st, i)
            else
                if type(s.wait) ~= "number" or s.wait ~= s.wait then s.wait = 2 end
                s.wait = math.clamp(s.wait, 0, 300)
                if s.style ~= "Instant" and s.style ~= "Glide" and s.style ~= "Hops" then s.style = "Default" end
            end
        end
        return st, rd
    end
    local function findById(b, id)
        if type(b) ~= "table" then return nil end
        for i, e in ipairs(b) do if e.id == id then return e, i end end
        return nil
    end
    W.RouteData = routeData
    function W.RouteSteps() local st = curSteps() return st end

    function W.RouteAdd(id)
        local st = curSteps()
        if type(id) ~= "number" then return false end
        if #st >= MAXSTEPS then Notify("Route: max " .. MAXSTEPS .. " steps", "error") return false end
        st[#st + 1] = {id = id, wait = 2, style = "Default"}
        persist()
        return true
    end
    function W.RouteAddAll()
        local b = bucket(false)
        local st = curSteps()
        if not b or #b == 0 then Notify("Route: no waypoints saved in this game yet") return false end
        for _, e in ipairs(b) do
            if #st >= MAXSTEPS then break end
            st[#st + 1] = {id = e.id, wait = 2, style = "Default"}
        end
        persist()
        return true
    end
    function W.RouteMove(i, dir)
        local st = curSteps()
        local j = i + (dir < 0 and -1 or 1)
        if not (st[i] and st[j]) then return false end
        st[i], st[j] = st[j], st[i]
        persist()
        return true
    end
    function W.RouteRemove(i)
        local st = curSteps()
        if not st[i] then return false end
        table.remove(st, i)
        persist()
        return true
    end
    function W.RouteClear()
        local rd = routeData()
        rd.slots[rd.cur].steps = {}
        persist()
        return true
    end
    function W.RouteWait(i, v)
        local st = curSteps()
        v = tonumber(v)
        if not (st[i] and v and v == v) then return false end
        st[i].wait = math.floor(math.clamp(v, 0, 300) * 10 + 0.5) / 10
        persist()
        return true
    end
    function W.RouteStyle(i)
        local s = curSteps()[i]
        if not s then return false end
        s.style = (s.style == "Default") and "Instant" or ((s.style == "Instant") and "Glide" or ((s.style == "Glide") and "Hops" or "Default"))
        persist()
        return true
    end
    function W.RouteSet(k, v)
        local rd = routeData()
        if k == "mult" then
            v = tonumber(v)
            if not v or v ~= v then return false end
            rd.mult = math.clamp(v, 0.25, 4)
        elseif k == "loop" or k == "pingpong" or k == "random" or k == "nearest" or k == "resume" then
            rd[k] = v and true or false
        else
            return false
        end
        persist()
        return true
    end
    function W.RouteStop(quiet)
        local was = R.Playing
        R.Gen += 1
        R.Playing = false
        if was then
            R.Status = "stopped"
            if not quiet then Notify("Route stopped") end
        end
    end
    function W.RouteSlot()
        W.RouteStop(true)
        local rd = routeData()
        rd.cur = rd.cur % 3 + 1
        persist()
        return rd.slots[rd.cur].name
    end
    function W.RouteRename(name)
        name = trim(name)
        if name == "" then return false end
        local rd = routeData()
        rd.slots[rd.cur].name = name
        persist()
        return true
    end

    local function routeAlive(gen) return State.Active and R.Gen == gen end
    local function liveNow()
        local c, r, h = GetChar()
        if c and r and r.Parent and h and h.Health > 0 then return c, r end
        return nil
    end
    local function waitRespawn(gen)
        local t0 = os.clock()
        while routeAlive(gen) and os.clock() - t0 < 60 do
            local c, r = liveNow()
            if c then return c, r end
            R.Status = "waiting for respawn"
            task.wait(0.25)
        end
        return nil
    end
    -- go to one step and wait there; "ok" = done, "skip" = waypoint was deleted, "stop" = route ends
    local function visit(gen, rd, step, k, n)
        local b = bucket(false)
        local e = findById(b, step.id)
        if not e then return "skip" end
        local name = tostring(e.name)
        local cf = cfOf(e)
        while routeAlive(gen) do
            local char, hrp = liveNow()
            if not char then
                if not rd.resume then Notify("Route stopped: your character is gone", "error") return "stop" end
                char, hrp = waitRespawn(gen)
                if not char then
                    if routeAlive(gen) then Notify("Route stopped: no character came back", "error") end
                    return "stop"
                end
                task.wait(0.5)
                char, hrp = liveNow()
            end
            if char then
                local style = (step.style == "Glide" or step.style == "Instant" or step.style == "Hops") and step.style or W.Style
                R.Status = ("step %d/%d -> %s (moving)"):format(k, n, name)
                local res = "done"
                if style == "Glide" then
                    res = glideTo(char, cf, math.clamp(W.Speed * rd.mult, 10, 2000), function() return routeAlive(gen) end)
                elseif style == "Hops" then
                    res = hopTo(char, cf, function() return routeAlive(gen) end)
                else
                    State.Mount.Pivot(cf)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
                if res == "cancelled" then return "stop" end
                if res == "done" then
                    local died = false
                    local t0 = os.clock()
                    while routeAlive(gen) do
                        local rem = step.wait / rd.mult - (os.clock() - t0)
                        if rem <= 0 then break end
                        R.Status = ("step %d/%d -> %s (waiting %.1fs)"):format(k, n, name, rem)
                        if not liveNow() then died = true break end
                        task.wait(0.1)
                    end
                    if not routeAlive(gen) then return "stop" end
                    if not died then return "ok" end
                end
                if not rd.resume then Notify("Route stopped: you died or respawned", "error") return "stop" end
            end
        end
        return "stop"
    end
    local function runRoute(gen, snap, rd)
        local n = #snap
        local startK = 1
        if rd.nearest and not rd.random then
            local _, r = liveNow()
            local b = bucket(false)
            if r and b then
                local best
                for k, s in ipairs(snap) do
                    local e = findById(b, s.id)
                    if e then
                        local d = (Vector3.new(e.x, e.y, e.z) - r.Position).Magnitude
                        if not best or d < best then best, startK = d, k end
                    end
                end
            end
        end
        local first, reason = true, "finished"
        while routeAlive(gen) do
            local seq = {}
            if rd.random then
                for i = 1, n do seq[i] = i end
                for i = n, 2, -1 do local j = math.random(i) seq[i], seq[j] = seq[j], seq[i] end
            else
                for i = first and startK or (rd.pingpong and 2 or 1), n do seq[#seq + 1] = i end
                if rd.pingpong then for i = n - 1, 1, -1 do seq[#seq + 1] = i end end
                if #seq == 0 then seq[1] = n end
            end
            first = false
            local did = false
            for _, k in ipairs(seq) do
                local res = visit(gen, rd, snap[k], k, n)
                if res == "stop" then reason = "stopped" break end
                if res == "ok" then did = true end
                task.wait() -- always yield at least once per step (no freeze with 0 s waits)
            end
            if reason == "stopped" then break end
            if not did then reason = "no valid waypoints" break end
            if not rd.loop then break end
        end
        if R.Gen == gen then
            R.Playing = false
            R.Status = reason
            if reason == "finished" then Notify("Route finished", "success")
            elseif reason ~= "stopped" then Notify("Route: " .. reason, "error") end
        end
    end
    function W.RoutePlay()
        if R.Playing then return true end
        local st, rd = curSteps()
        if #st == 0 then Notify("Route: add some steps first", "error") return false end
        local char, hrp = liveChar()
        if not char then return false end
        local snap = {}
        for i, s in ipairs(st) do snap[i] = {id = s.id, wait = s.wait, style = s.style} end
        W.Cancel() -- also ends any glide
        local gen = R.Gen
        R.Playing = true
        R.Status = "starting"
        W.Prev = hrp.CFrame
        Notify("Route playing (everyone sees you move along it)")
        task.spawn(function()
            local ok, err = pcall(runRoute, gen, snap, rd)
            if not ok then
                warn("[Judo Hub] route error: " .. tostring(err))
                if R.Gen == gen then R.Playing = false R.Status = "error" end
            end
        end)
        return true
    end
    function W.RouteToggle()
        if R.Playing then W.RouteStop() return false end
        return W.RoutePlay()
    end

    -- self-test helper: swaps in a 2-step route (0.5 s waits) over the "__test" / "__test2" waypoints, plays it; false restores everything
    local routeBackup
    function W.RouteTest(on)
        if on then
            local b = bucket(false)
            local a, c
            for _, e in ipairs(b or {}) do
                if e.name == "__test" then a = e elseif e.name == "__test2" then c = e end
            end
            if not (a and c) then return false end
            local rd = routeData()
            local sl = rd.slots[rd.cur]
            routeBackup = {steps = sl.steps, slot = rd.cur, loop = rd.loop, pingpong = rd.pingpong, random = rd.random, nearest = rd.nearest, mult = rd.mult}
            sl.steps = {{id = a.id, wait = 0.5, style = "Instant"}, {id = c.id, wait = 0.5, style = "Instant"}}
            rd.loop, rd.pingpong, rd.random, rd.nearest, rd.mult = false, false, false, false, 1
            return W.RoutePlay()
        end
        W.RouteStop(true)
        if routeBackup then
            local rd = routeData()
            local bk = routeBackup
            routeBackup = nil
            rd.slots[bk.slot].steps = bk.steps
            rd.loop, rd.pingpong, rd.random, rd.nearest, rd.mult = bk.loop, bk.pingpong, bk.random, bk.nearest, bk.mult
            persist()
        end
        return true
    end

    -- ===== BLOCK SCRIPT (Scratch-like): a stack of coloured blocks that runs top to bottom =====
    -- State.Store.blockScripts[tostring(PlaceId)] = {slots = {{name=, blocks={...}} x3}, active = 1..3, runOnLoad = false, resume = true}.
    -- Blocks are plain JSON-safe tables: {t="go", wp=id | pos={x,y,z,ry}, style, speed?, hopd?, hopt?, arrive}, {t="wait", a, b, rnd},
    -- {t="repeat", n, inf, body}, {t="forever", body}, {t="if", cond="health"|"near", cmp="below"|"above", n, body, hasElse, ebody},
    -- {t="toggle", name, mode}, {t="say", text}, {t="stop"}, {t="tpp", mode, name, style}, {t="alive"}; any block may carry note (label) and
    -- containers collapsed. Max 120 blocks, nesting depth 4. The runner reads every value from the LIVE tree when a block starts, so edits
    -- apply on the next iteration. One Gen-guarded interpreter (BR.Gen); Panic / StopAll (W.Cancel) / unload / Stop end it. Your REAL character
    -- moves, so everyone sees it; SAY is only you. API: W.Blocks (BR) .Play/.Stop/.Toggle/.Add/.Remove/.Move/.Dup/.Set/.Step/.Cycle/.Flip/.Export/.Import
    ;(function()
        local BR = {Gen = 0, Playing = false, Status = "idle", Cur = nil, Rev = 0, Hint = setmetatable({}, {__mode = "k"})}
        W.Blocks = BR
        W.BlockToggle = function() return BR.Toggle() end
        local MAXB, MAXD, NSLOT = 120, 4, 3
        local STYLES = {"Default", "Instant", "Glide", "Hops"}
        local TYPES = {
            go = {cat = "motion", label = "GO TO"}, tpp = {cat = "motion", label = "TELEPORT TO PLAYER"},
            wait = {cat = "control", label = "WAIT"}, ["repeat"] = {cat = "control", c = true, label = "REPEAT"},
            forever = {cat = "control", c = true, label = "FOREVER"}, ["if"] = {cat = "control", c = true, label = "IF"},
            stop = {cat = "control", label = "STOP SCRIPT"}, say = {cat = "looks", label = "SAY"},
            toggle = {cat = "events", label = "TURN"}, alive = {cat = "events", label = "WAIT UNTIL ALIVE"},
        }
        BR.Types = TYPES
        BR.Order = {{"go", "GO TO waypoint"}, {"wait", "WAIT seconds"}, {"repeat", "REPEAT N times"}, {"forever", "FOREVER loop"},
            {"ifhp", "IF health ..."}, {"ifnear", "IF player near ..."}, {"toggle", "TURN feature ON/OFF"}, {"say", "SAY / NOTIFY (only you)"},
            {"stop", "STOP SCRIPT"}, {"tpp", "TELEPORT TO PLAYER"}, {"alive", "WAIT UNTIL alive"}}
        BR.Styles = STYLES

        local function num(v, lo, hi, def)
            v = tonumber(v)
            if not v or v ~= v then v = def end
            return math.clamp(v, lo, hi)
        end
        local function r2(v) return math.floor(v * 100 + 0.5) / 100 end
        local function touch() persist() BR.Rev += 1 end
        local function cleanPos(p)
            if type(p) ~= "table" then return nil end
            local x, y, z = tonumber(p.x), tonumber(p.y), tonumber(p.z)
            if not (x and y and z and x == x and y == y and z == z) then return nil end
            return {x = r2(math.clamp(x, -1e6, 1e6)), y = r2(math.clamp(y, -1e6, 1e6)), z = r2(math.clamp(z, -1e6, 1e6)), ry = r2(num(p.ry, -7, 7, 0))}
        end
        local function optNum(v, lo, hi, def, dec)
            if v == nil then return nil end
            local n = num(v, lo, hi, def)
            return dec and r2(n) or math.floor(n + 0.5)
        end
        local function oneOf(v, arr, def)
            for _, a in ipairs(arr) do if v == a then return v end end
            return def
        end

        -- sanitising: clamps every number, rejects unknown block types (strict = import: return nil, why; else silently drop)
        local cleanBlock
        local function cleanList(list, depth, cnt, strict)
            local out = {}
            if type(list) ~= "table" then return out end
            for i = 1, math.min(#list, MAXB + 20) do
                local nb, err = cleanBlock(list[i], depth, cnt, strict)
                if nb then out[#out + 1] = nb
                elseif strict then return nil, err end
            end
            return out
        end
        cleanBlock = function(b, depth, cnt, strict)
            if type(b) ~= "table" then return nil, "a block is not an object" end
            local def = type(b.t) == "string" and TYPES[b.t]
            if not def then return nil, "unknown block type: " .. tostring(b.t):sub(1, 20) end
            if def.c and depth >= MAXD then return nil, "nesting too deep (max " .. MAXD .. ")" end
            if cnt.n >= MAXB then return nil, "too many blocks (max " .. MAXB .. ")" end
            cnt.n += 1
            local t = b.t
            local nb = {t = t}
            if type(b.note) == "string" and b.note ~= "" then nb.note = b.note:sub(1, 40) end
            if t == "go" then
                nb.wp = math.floor(num(b.wp, 0, 1e9, 0))
                nb.pos = cleanPos(b.pos)
                if nb.pos and nb.wp > 0 then nb.pos = nil end
                nb.style = oneOf(b.style, STYLES, "Default")
                nb.speed = optNum(b.speed, 10, 2000, 150, false)
                nb.hopd = optNum(b.hopd, 10, 200, 50, false)
                nb.hopt = optNum(b.hopt, 0, 0.5, 0.05, true)
                nb.arrive = b.arrive ~= false
            elseif t == "wait" then
                nb.a = r2(num(b.a, 0, 3600, 1))
                nb.b = r2(num(b.b, 0, 3600, nb.a))
                nb.rnd = b.rnd == true
            elseif t == "repeat" then
                nb.n = math.floor(num(b.n, 1, 10000, 2))
                nb.inf = b.inf == true
            elseif t == "if" then
                nb.cond = (b.cond == "near") and "near" or "health"
                nb.cmp = (b.cmp == "above") and "above" or "below"
                if nb.cond == "near" then nb.n = math.floor(num(b.n, 1, 5000, 30)) else nb.n = math.floor(num(b.n, 0, 100, 50)) end
                nb.hasElse = b.hasElse == true
            elseif t == "toggle" then
                nb.name = tostring(b.name or ""):sub(1, 40)
                nb.mode = oneOf(b.mode, {"on", "off", "toggle"}, "on")
            elseif t == "say" then
                nb.text = tostring(b.text == nil and "Hello" or b.text):sub(1, 80)
            elseif t == "tpp" then
                nb.mode = oneOf(b.mode, {"nearest", "random", "name"}, "nearest")
                nb.name = tostring(b.name or ""):sub(1, 40)
                nb.style = oneOf(b.style, STYLES, "Default")
            end
            if def.c then
                if b.collapsed == true then nb.collapsed = true end
                local body, err = cleanList(b.body, depth + 1, cnt, strict)
                if not body then return nil, err end
                nb.body = body
                if t == "if" then
                    local eb, err2 = cleanList(nb.hasElse and b.ebody or nil, depth + 1, cnt, strict)
                    if not eb then return nil, err2 end
                    nb.ebody = eb
                end
            end
            return nb
        end

        local cleaned = setmetatable({}, {__mode = "k"})
        local function sdata()
            local s = State.Store
            if type(s.blockScripts) ~= "table" then s.blockScripts = {} end
            local key = tostring(game.PlaceId)
            local d = s.blockScripts[key]
            if type(d) ~= "table" then d = {} s.blockScripts[key] = d end
            if type(d.slots) ~= "table" then d.slots = {} end
            for i = 1, NSLOT do
                local sl = d.slots[i]
                if type(sl) ~= "table" then sl = {} d.slots[i] = sl end
                if type(sl.name) ~= "string" or sl.name == "" then sl.name = "Script " .. i end
                if type(sl.blocks) ~= "table" then sl.blocks = {} end
            end
            if type(d.active) ~= "number" or d.active ~= d.active or d.active < 1 or d.active > NSLOT then d.active = 1 end
            d.active = math.floor(d.active)
            if type(d.runOnLoad) ~= "boolean" then d.runOnLoad = false end
            if type(d.resume) ~= "boolean" then d.resume = true end
            if not cleaned[d] then
                cleaned[d] = true
                for i = 1, NSLOT do d.slots[i].blocks = cleanList(d.slots[i].blocks, 1, {n = 0}, false) end
            end
            return d, d.slots[d.active]
        end
        BR.Data = sdata

        local function listAt(slot, lp) -- lp = {i, -j, ...}: i = body of block i, -i = else body of block i
            local cur = slot.blocks
            for _, i in ipairs(lp) do
                local b = cur[math.abs(i)]
                if not b then return nil end
                cur = (i < 0) and b.ebody or b.body
                if type(cur) ~= "table" then return nil end
            end
            return cur
        end
        local function countAll(list)
            local n = 0
            for _, b in ipairs(list) do
                n += 1
                if type(b.body) == "table" then n += countAll(b.body) end
                if b.hasElse and type(b.ebody) == "table" then n += countAll(b.ebody) end
            end
            return n
        end
        BR.CountAll = countAll
        local function deepcopy(v)
            if type(v) ~= "table" then return v end
            local o = {}
            for k, x in pairs(v) do o[k] = deepcopy(x) end
            return o
        end
        local function nextOf(arr, cur)
            for k, v in ipairs(arr) do if v == cur then return arr[k % #arr + 1] end end
            return arr[1]
        end
        local function toggleNames()
            local out = {}
            for name, tg in pairs(State.Toggles) do
                if type(name) == "string" and type(tg) == "table" and type(tg.Callback) == "function" then out[#out + 1] = name end
            end
            table.sort(out)
            return out
        end
        BR.ToggleNames = toggleNames

        -- ---------- editing ----------
        local function newBlock(t, preset)
            local seed = {t = t}
            for k, v in pairs(preset or {}) do seed[k] = v end
            if t == "go" then
                local bk = bucket(false)
                seed.wp = bk and bk[1] and bk[1].id or 0
            end
            return (cleanBlock(seed, 1, {n = 0}, false))
        end
        function BR.Add(t, lp, pos)
            lp = lp or {}
            local preset
            if t == "ifhp" then t, preset = "if", {cond = "health"}
            elseif t == "ifnear" then t, preset = "if", {cond = "near", n = 30} end
            local def = TYPES[t]
            local _, slot = sdata()
            local list = listAt(slot, lp)
            if not (def and list) then return false end
            if #lp + 1 > MAXD or (def.c and #lp + 1 >= MAXD) then Notify("Block script: containers can nest " .. (MAXD - 1) .. " deep at most", "error") return false end
            if countAll(slot.blocks) >= MAXB then Notify("Block script: max " .. MAXB .. " blocks", "error") return false end
            local b = newBlock(t, preset)
            if not b then return false end
            pos = math.clamp(math.floor(tonumber(pos) or (#list + 1)), 1, #list + 1)
            table.insert(list, pos, b)
            touch()
            return true
        end
        function BR.Remove(lp, i)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            if not (list and list[i]) then return false end
            table.remove(list, i)
            touch()
            return true
        end
        function BR.Move(lp, i, dir)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local j = i + (dir < 0 and -1 or 1)
            if not (list and list[i] and list[j]) then return false end
            list[i], list[j] = list[j], list[i]
            touch()
            return true
        end
        function BR.Dup(lp, i)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            if not (list and list[i]) then return false end
            local copy = deepcopy(list[i])
            if countAll(slot.blocks) + countAll({copy}) > MAXB then Notify("Block script: max " .. MAXB .. " blocks", "error") return false end
            table.insert(list, i + 1, copy)
            touch()
            return true
        end
        function BR.Flip(lp, i, key)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local b = list and list[i]
            if not b then return false end
            if key == "arrive" and b.t == "go" then b.arrive = (b.arrive == false)
            elseif (key == "rnd" and b.t == "wait") or (key == "inf" and b.t == "repeat") or (key == "hasElse" and b.t == "if")
                or (key == "collapsed" and TYPES[b.t].c) then
                b[key] = not (b[key] == true)
                if key == "hasElse" and b.hasElse and type(b.ebody) ~= "table" then b.ebody = {} end
            else
                return false
            end
            BR.Hint[b] = nil
            touch()
            return true
        end
        function BR.Cycle(lp, i, key)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local b = list and list[i]
            if not b then return false end
            local t = b.t
            if key == "style" and (t == "go" or t == "tpp") then b.style = nextOf(STYLES, b.style)
            elseif key == "mode" and t == "toggle" then b.mode = nextOf({"on", "off", "toggle"}, b.mode)
            elseif key == "mode" and t == "tpp" then b.mode = nextOf({"nearest", "random", "name"}, b.mode)
            elseif key == "cond" and t == "if" then
                b.cond = (b.cond == "near") and "health" or "near"
                if b.cond == "near" then b.n = math.clamp(b.n or 30, 1, 5000) else b.n = math.clamp(b.n or 50, 0, 100) end
            elseif key == "cmp" and t == "if" then b.cmp = (b.cmp == "above") and "below" or "above"
            elseif key == "name" and t == "toggle" then
                local names = toggleNames()
                if #names == 0 then return false end
                b.name = nextOf(names, b.name)
            elseif key == "wp" and t == "go" then
                local ids = {}
                for _, e in ipairs(W.List()) do ids[#ids + 1] = e.id end
                local cur = 0
                if (b.wp or 0) > 0 then
                    for k, id in ipairs(ids) do if id == b.wp then cur = k end end
                elseif b.pos then
                    cur = #ids + 1
                end
                local nxt = cur % (#ids + 1) + 1
                if nxt <= #ids then
                    b.wp, b.pos = ids[nxt], nil
                else
                    local _, hrp = GetChar()
                    if not (hrp and hrp.Parent) then Notify("Block script: no character to capture a position from", "error") return false end
                    local p = hrp.CFrame.Position
                    local _, ry = hrp.CFrame:ToOrientation()
                    b.wp, b.pos = 0, {x = r2(p.X), y = r2(p.Y), z = r2(p.Z), ry = r2(ry)}
                end
            else
                return false
            end
            BR.Hint[b] = nil
            touch()
            return true
        end
        function BR.Recapture(lp, i)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local b = list and list[i]
            local _, hrp = GetChar()
            if not (b and b.t == "go" and hrp and hrp.Parent) then return false end
            local p = hrp.CFrame.Position
            local _, ry = hrp.CFrame:ToOrientation()
            b.wp, b.pos = 0, {x = r2(p.X), y = r2(p.Y), z = r2(p.Z), ry = r2(ry)}
            BR.Hint[b] = nil
            touch()
            return true
        end
        -- limits for the editable number fields
        local function limFor(b, key)
            if key == "a" or key == "b" then return 0, 3600
            elseif key == "n" then
                if b.t == "repeat" then return 1, 10000 elseif b.cond == "near" then return 1, 5000 else return 0, 100 end
            elseif key == "speed" then return 10, 2000
            elseif key == "hopd" then return 10, 200
            elseif key == "hopt" then return 0, 0.5 end
            return nil
        end
        local OPTIONAL = {speed = true, hopd = true, hopt = true}
        local DECIMAL = {a = true, b = true, hopt = true}
        -- set one field from typed text / a number; returns ok, hint (hint shown in red on the row; nothing here ever throws)
        function BR.Set(lp, i, key, v)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local b = list and list[i]
            if not b then return false end
            local msg
            if key == "note" then
                b.note = tostring(v or ""):sub(1, 40)
                if b.note == "" then b.note = nil end
            elseif key == "text" and b.t == "say" then
                b.text = tostring(v or ""):sub(1, 80)
            elseif key == "name" and b.t == "tpp" then
                b.name = tostring(v or ""):sub(1, 40)
            elseif key == "name" and b.t == "toggle" then
                local q = tostring(v or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
                if q == "" then BR.Hint[b] = "type part of a feature name" BR.Rev += 1 return false, "type part of a feature name" end
                local hit
                local names = toggleNames()
                for _, nme in ipairs(names) do if nme:lower() == q then hit = nme break end end
                if not hit then for _, nme in ipairs(names) do if nme:lower():find(q, 1, true) then hit = nme break end end end
                if not hit then
                    msg = "no feature matches '" .. q:sub(1, 20) .. "'"
                    BR.Hint[b] = msg BR.Rev += 1
                    return false, msg
                end
                b.name = hit
            else
                local lo, hi = limFor(b, key)
                if not lo then return false end
                local s = tostring(v == nil and "" or v):gsub("^%s+", ""):gsub("%s+$", "")
                if OPTIONAL[key] and (s == "" or s:lower() == "auto") then
                    b[key] = nil
                else
                    local n = tonumber(s)
                    if not n or n ~= n then
                        msg = "'" .. s:sub(1, 12) .. "' is not a number (kept the old value)"
                        BR.Hint[b] = msg BR.Rev += 1
                        return false, msg
                    end
                    local c = math.clamp(n, lo, hi)
                    if c ~= n then msg = "clamped to " .. c end
                    b[key] = DECIMAL[key] and r2(c) or math.floor(c + 0.5)
                end
            end
            BR.Hint[b] = msg
            touch()
            return true, msg
        end
        -- - / + buttons: seconds step 0.1 under 5 (else 1), percent / studs 5, repeat 1, speed 10, hop distance 5, hop delay 0.05
        function BR.Step(lp, i, key, dir)
            local _, slot = sdata()
            local list = listAt(slot, lp)
            local b = list and list[i]
            if not b then return false end
            local cur = b[key]
            if cur == nil then
                cur = (key == "speed" and W.Speed) or (key == "hopd" and W.HopDist) or (key == "hopt" and W.HopDelay) or 0
            end
            local step
            if key == "a" or key == "b" then step = (cur < 5 or (dir < 0 and cur <= 5)) and 0.1 or 1
            elseif key == "n" then step = (b.t == "repeat") and 1 or 5
            elseif key == "speed" then step = 10
            elseif key == "hopd" then step = 5
            elseif key == "hopt" then step = 0.05
            else return false end
            return BR.Set(lp, i, key, r2(cur + (dir < 0 and -step or step)))
        end

        -- ---------- checking ----------
        local function hasWait(list)
            for _, b in ipairs(list) do
                if b.t == "wait" or b.t == "alive" or (b.t == "go" and b.arrive ~= false and (b.style == "Glide" or b.style == "Hops")) then return true end
                if type(b.body) == "table" and hasWait(b.body) then return true end
                if b.hasElse and type(b.ebody) == "table" and hasWait(b.ebody) then return true end
            end
            return false
        end
        -- returns message, severity ("err" = red, "note" = grey) or nil
        function BR.Warn(b)
            local h = BR.Hint[b]
            if h then return h, "err" end
            local t = b.t
            if t == "go" then
                if (b.wp or 0) > 0 then
                    if not findById(bucket(false), b.wp) then return "Go to: waypoint was deleted", "err" end
                elseif not valid(b.pos) then
                    return "Go to: no destination chosen", "err"
                end
            elseif t == "toggle" then
                if (b.name or "") == "" then return "Turn: pick a feature", "err" end
                if not State.Toggles[b.name] then return "Turn: feature '" .. tostring(b.name) .. "' not found", "err" end
            elseif t == "tpp" and b.mode == "name" and (b.name or "") == "" then
                return "Teleport: type a player name", "err"
            elseif t == "say" and (b.text or "") == "" then
                return "Say: empty text", "err"
            elseif (t == "forever" or (t == "repeat" and b.inf)) and type(b.body) == "table" then
                if #b.body == 0 then return "Loop is empty", "err" end
                if not hasWait(b.body) then return "note: no wait inside - 0.05 s yield added per loop", "note" end
            elseif TYPES[t].c and type(b.body) == "table" and #b.body == 0 and not (t == "if" and b.hasElse and #(b.ebody or {}) > 0) then
                return "note: nothing inside", "note"
            end
            return nil
        end
        function BR.Check()
            local _, slot = sdata()
            local n, msgs, k = 0, {}, 0
            local function walk(list)
                for _, b in ipairs(list) do
                    k += 1
                    local w, sev = BR.Warn(b)
                    if w and sev == "err" then n += 1 if #msgs < 3 then msgs[#msgs + 1] = "#" .. k .. " " .. w end end
                    if type(b.body) == "table" then walk(b.body) end
                    if b.hasElse and type(b.ebody) == "table" then walk(b.ebody) end
                end
            end
            walk(slot.blocks)
            return n, msgs
        end

        -- ---------- running ----------
        local EX = {}
        local runBlock
        local function alive(gen) return State.Active and BR.Gen == gen end
        local function liveCtx(ctx) local c = liveNow() return c ~= nil and c == ctx.char end
        -- sliced wait (<= 0.1 s per slice): returns nil, "stop" or "died"
        local function sleepc(ctx, secs)
            ctx.waits += 1
            local t0 = os.clock()
            while true do
                if not alive(ctx.gen) then return "stop" end
                local rem = secs - (os.clock() - t0)
                if rem <= 0 then return nil end
                task.wait(math.min(0.1, rem))
                if not liveCtx(ctx) then return alive(ctx.gen) and "died" or "stop" end
            end
        end
        local function runList(ctx, list)
            if type(list) ~= "table" then return nil end
            local i = 1
            while true do
                local b = list[i]
                if b == nil then return nil end
                if not alive(ctx.gen) then return "stop" end
                local r = runBlock(ctx, b)
                if r then return r end
                i += 1
            end
        end
        -- an iteration with no wait inside gets an automatic 0.05 s yield (no freeze)
        local function iterYield(ctx, before)
            if ctx.waits == before then return sleepc(ctx, 0.05) end
            return nil
        end
        local function moveTo(ctx, char, hrp, cf, style, spd, hd, ht, arrive)
            if style ~= "Glide" and style ~= "Hops" then
                State.Mount.Pivot(cf)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                return nil
            end
            ctx.mv = (ctx.mv or 0) + 1
            local tok, gen = ctx.mv, ctx.gen
            local function ok() return alive(gen) and ctx.mv == tok end
            local function run()
                if style == "Hops" then return hopTo(char, cf, ok, hd, ht) end
                return glideTo(char, cf, spd, ok)
            end
            if not arrive then
                task.spawn(function() pcall(run) end)
                return nil
            end
            ctx.waits += 1
            local res = run()
            if res == "cancelled" then return "stop" end
            if res == "interrupted" then return "died" end
            return nil
        end
        local function pickPlayer(mode, name, from)
            local me = Players.LocalPlayer
            local cands = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= me and not (State.WLHas and State.WLHas(p)) then
                    local ch = p.Character
                    local r = ch and ch:FindFirstChild("HumanoidRootPart")
                    local h = ch and ch:FindFirstChildOfClass("Humanoid")
                    if r and h and h.Health > 0 then cands[#cands + 1] = {p = p, r = r} end
                end
            end
            if mode == "name" then
                local q = tostring(name or ""):lower()
                if q == "" then return nil end
                for _, c in ipairs(cands) do if c.p.Name:lower() == q or c.p.DisplayName:lower() == q then return c.p end end
                for _, c in ipairs(cands) do
                    if c.p.Name:lower():find(q, 1, true) or c.p.DisplayName:lower():find(q, 1, true) then return c.p end
                end
                return nil
            elseif mode == "random" then
                return #cands > 0 and cands[math.random(#cands)].p or nil
            end
            local best, bd
            for _, c in ipairs(cands) do
                local d = (c.r.Position - from).Magnitude
                if not bd or d < bd then best, bd = c.p, d end
            end
            return best
        end
        local function warnOnce(ctx, b, text)
            if not ctx.warned[b] then ctx.warned[b] = true Notify("Block script: " .. text) end
        end

        EX.go = function(ctx, b)
            local cf
            if (b.wp or 0) > 0 then
                local e = findById(bucket(false), b.wp)
                if not e then warnOnce(ctx, b, "go to - waypoint was deleted (skipped)") return nil end
                cf = cfOf(e)
            elseif valid(b.pos) then
                cf = cfOf(b.pos)
            else
                warnOnce(ctx, b, "go to - no destination chosen (skipped)")
                return nil
            end
            local char, hrp = liveNow()
            if not char then return "died" end
            local style = b.style
            if style ~= "Instant" and style ~= "Glide" and style ~= "Hops" then style = W.Style end
            W.Prev = hrp.CFrame
            local hd = b.hopd ~= nil and num(b.hopd, 10, 200, W.HopDist) or nil
            local ht = b.hopt ~= nil and num(b.hopt, 0, 0.5, W.HopDelay) or nil
            return moveTo(ctx, char, hrp, cf, style, num(b.speed, 10, 2000, W.Speed), hd, ht, b.arrive ~= false)
        end
        EX.tpp = function(ctx, b)
            local char, hrp = liveNow()
            if not char then return "died" end
            local p = pickPlayer(b.mode, b.name, hrp.Position)
            local tHrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tHrp then warnOnce(ctx, b, "teleport to player - nobody to go to (skipped)") return nil end
            local style = b.style
            if style ~= "Instant" and style ~= "Glide" and style ~= "Hops" then style = W.Style end
            W.Prev = hrp.CFrame
            if style == "Instant" then
                if type(TeleportTo) == "function" then TeleportTo(p) else State.Mount.Pivot(tHrp.CFrame * CFrame.new(0, 0, 3)) end
                return nil
            end
            return moveTo(ctx, char, hrp, tHrp.CFrame * CFrame.new(0, 0, 3), style, W.Speed, nil, nil, true)
        end
        EX.wait = function(ctx, b)
            local a = num(b.a, 0, 3600, 1)
            local secs = a
            if b.rnd then
                local c = num(b.b, 0, 3600, a)
                secs = math.min(a, c) + math.random() * math.abs(c - a)
            end
            return sleepc(ctx, secs)
        end
        EX["repeat"] = function(ctx, b)
            local i = 0
            while true do
                local n = math.floor(num(b.n, 1, 10000, 2)) -- read live each iteration
                if b.inf ~= true and i >= n then break end
                i += 1
                local before = ctx.waits
                local r = runList(ctx, b.body)
                if r then return r end
                r = iterYield(ctx, before)
                if r then return r end
            end
            return nil
        end
        EX.forever = function(ctx, b)
            while true do
                local before = ctx.waits
                local r = runList(ctx, b.body)
                if r then return r end
                r = iterYield(ctx, before)
                if r then return r end
            end
        end
        EX["if"] = function(ctx, b)
            local hit = false
            local val
            if b.cond == "near" then
                val = num(b.n, 1, 5000, 30)
                local _, hrp = liveNow()
                local nd
                if hrp then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local r = p ~= Players.LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                        if r then
                            local d = (r.Position - hrp.Position).Magnitude
                            if not nd or d < nd then nd = d end
                        end
                    end
                end
                if b.cmp == "above" then hit = (nd == nil) or nd > val else hit = (nd ~= nil) and nd <= val end
            else
                val = num(b.n, 0, 100, 50)
                local _, _, hum = GetChar()
                if hum then
                    local pct = hum.Health / math.max(hum.MaxHealth, 1) * 100
                    if b.cmp == "above" then hit = pct > val else hit = pct < val end
                end
            end
            if hit then return runList(ctx, b.body) end
            if b.hasElse then return runList(ctx, b.ebody) end
            return nil
        end
        EX.toggle = function(ctx, b)
            local tg = State.Toggles[tostring(b.name or "")]
            if not (tg and type(tg.Callback) == "function") then
                warnOnce(ctx, b, "feature '" .. tostring(b.name) .. "' not found (skipped)")
                return nil
            end
            local want
            if b.mode == "off" then want = false elseif b.mode == "toggle" then want = not (tg.Active == true) else want = true end
            if (tg.Active == true) ~= want then State.SafeCall("script toggle " .. tostring(b.name), tg.Callback, want) end -- same click path as the restore
            return nil
        end
        EX.say = function(ctx, b)
            local s = tostring(b.text or ""):sub(1, 80)
            if s ~= "" then Notify(s) end
            return nil
        end
        EX.stop = function(ctx, b)
            ctx.reason = "stopped by a STOP SCRIPT block"
            return "stop"
        end
        EX.alive = function(ctx, b)
            ctx.waits += 1
            local t0 = os.clock()
            while alive(ctx.gen) do
                if liveNow() then
                    task.wait(0.2)
                    if liveNow() then ctx.char = (liveNow()) return nil end
                end
                if os.clock() - t0 > 60 then ctx.reason = "waited 60 s for you to be alive" return "stop" end
                task.wait(0.25)
            end
            return "stop"
        end

        local function describe(b)
            local t = b.t
            if t == "go" then
                local e = (b.wp or 0) > 0 and findById(bucket(false), b.wp)
                return "go to " .. (e and tostring(e.name) or (b.pos and "fixed position" or "?"))
            elseif t == "wait" then
                return b.rnd and ("wait %.1f-%.1fs"):format(tonumber(b.a) or 0, tonumber(b.b) or 0) or ("wait %.1fs"):format(tonumber(b.a) or 0)
            elseif t == "toggle" then return "turn " .. tostring(b.name) .. " " .. tostring(b.mode)
            elseif t == "say" then return "say"
            end
            return TYPES[t] and TYPES[t].label:lower() or tostring(t)
        end
        BR.Describe = describe

        runBlock = function(ctx, b)
            local t = b.t
            local fn = EX[t]
            if not fn then return nil end
            local now = os.clock()
            if now - ctx.sec >= 1 then ctx.sec, ctx.steps = now, 0 end
            ctx.steps += 1
            if ctx.steps > 200 then -- step cap: at most ~200 blocks per second
                ctx.steps, ctx.sec = 0, os.clock()
                local r = sleepc(ctx, 0.1)
                if r then return r end
            end
            if t ~= "alive" and not liveCtx(ctx) then return "died" end
            BR.Cur = b
            BR.Status = "running: " .. describe(b)
            local ok, res = pcall(fn, ctx, b)
            if not ok then
                warn("[Judo Hub] block script error: " .. tostring(res))
                BR.Hint[b] = "error: " .. tostring(res):sub(1, 60)
                BR.Rev += 1
                return nil
            end
            return res
        end

        local function runScript(gen)
            local reason = "finished"
            local _, slot = sdata()
            local ctx = {gen = gen, waits = 0, steps = 0, sec = os.clock(), warned = setmetatable({}, {__mode = "k"})}
            while alive(gen) do
                ctx.char = (liveNow())
                local res = "died"
                if ctx.char then res = runList(ctx, slot.blocks) end
                if res == "died" then
                    local d = sdata()
                    if not d.resume then reason = "you died or respawned" break end
                    BR.Status, BR.Cur = "waiting for respawn", nil
                    local t0 = os.clock()
                    while alive(gen) and not liveNow() and os.clock() - t0 < 60 do task.wait(0.25) end
                    if not alive(gen) then break end
                    if not liveNow() then reason = "no character came back" break end
                    task.wait(0.5)
                    Notify("Block script: restarting after respawn")
                else
                    reason = (res == "stop") and (ctx.reason or "stopped") or "finished"
                    break
                end
            end
            if BR.Gen == gen then
                BR.Playing, BR.Cur, BR.Status = false, nil, reason
                if reason == "finished" then Notify("Block script finished", "success")
                elseif reason ~= "stopped" then Notify("Block script: " .. reason) end
            end
        end

        function BR.Stop(quiet)
            local was = BR.Playing
            BR.Gen += 1
            BR.Playing, BR.Cur = false, nil
            if was then
                BR.Status = "stopped"
                if not quiet then Notify("Block script stopped") end
            end
        end
        W.BlockStop = BR.Stop
        function BR.Play()
            if BR.Playing then return true end
            local _, slot = sdata()
            if #slot.blocks == 0 then Notify("Block script: add some blocks first", "error") return false end
            if not liveChar() then return false end
            W.Cancel() -- one mover at a time (also ends a glide / route)
            BR.Gen += 1
            local gen = BR.Gen
            BR.Playing, BR.Status = true, "starting"
            Notify("Block script playing (moves are seen by everyone; SAY is only you)")
            task.spawn(function()
                local ok, err = pcall(runScript, gen)
                if not ok then
                    warn("[Judo Hub] block script error: " .. tostring(err))
                    if BR.Gen == gen then BR.Playing, BR.Cur, BR.Status = false, nil, "error" end
                end
            end)
            return true
        end
        function BR.Toggle()
            if BR.Playing then BR.Stop() return false end
            return BR.Play()
        end

        -- ---------- slots, options, import / export ----------
        function BR.Slot()
            BR.Stop(true)
            local d = sdata()
            d.active = d.active % NSLOT + 1
            touch()
        end
        function BR.Rename(name)
            name = trim(name)
            if name == "" then return false end
            local _, slot = sdata()
            slot.name = name
            touch()
            return true
        end
        function BR.Opt(k, v)
            local d = sdata()
            if k ~= "runOnLoad" and k ~= "resume" then return false end
            d[k] = v and true or false
            touch()
            return true
        end
        function BR.Clear()
            BR.Stop(true)
            local _, slot = sdata()
            slot.blocks = {}
            touch()
        end
        function BR.Export()
            local _, slot = sdata()
            local ok, s = pcall(function() return game:GetService("HttpService"):JSONEncode({v = 1, name = slot.name, blocks = slot.blocks}) end)
            return ok and s or nil
        end
        function BR.Import(text)
            text = tostring(text or "")
            if #text < 2 then return false, "paste the script text first" end
            if #text > 60000 then return false, "text too long (max 60000 characters)" end
            local ok, data = pcall(function() return game:GetService("HttpService"):JSONDecode(text) end)
            if not ok or type(data) ~= "table" then return false, "not valid JSON" end
            local blocks = data.blocks
            if blocks == nil and data[1] ~= nil then blocks = data end
            if type(blocks) ~= "table" then return false, "no blocks list found" end
            local clean, err = cleanList(blocks, 1, {n = 0}, true)
            if not clean then return false, err end
            BR.Stop(true)
            local _, slot = sdata()
            slot.blocks = clean
            if type(data.name) == "string" then
                local nm = trim(data.name)
                if nm ~= "" then slot.name = nm end
            end
            touch()
            return true, countAll(clean)
        end

        -- self-test helper: swaps the current slot for "repeat 2 [ wait 0.2 ]" and plays it; false stops and restores
        local testBackup, testSlot
        function BR.Test(on)
            if on then
                local d, slot = sdata()
                if not testBackup then testBackup, testSlot = slot.blocks, d.active end
                local rep = newBlock("repeat")
                local w = newBlock("wait")
                if not (rep and w) then return false end
                rep.n, w.a, w.b = 2, 0.2, 0.2
                rep.body = {w}
                slot.blocks = {rep}
                return BR.Play()
            end
            BR.Stop(true)
            if testBackup then
                local d = sdata()
                d.slots[testSlot].blocks = testBackup
                testBackup = nil
                touch()
            end
            return true
        end

        -- optional: run on load (default OFF): waits for your character, then plays the active slot
        task.delay(5, function()
            pcall(function()
                if not State.Active then return end
                local d = sdata()
                if not d.runOnLoad or BR.Playing then return end
                local t0 = os.clock()
                while State.Active and os.clock() - t0 < 20 and not liveNow() do task.wait(0.5) end
                if State.Active and liveNow() and not BR.Playing then BR.Play() end
            end)
        end)
    end)()

    -- ===== WEB EDITOR LINK (no server): copy / paste codes between the hub and the out-of-Roblox block editor (blocks.html) =====
    -- W.Blocks.Bridge.WaypointsCode() -> "JUDO1W:" .. base64(JSON {v, place, wps = {{id, name, x, y, z}}}) , count
    -- W.Blocks.Bridge.ImportCode(text) -> ok, info : accepts "JUDO1:" .. base64(script JSON) (or raw JSON) and goes through BR.Import
    -- (the existing strict validation: unknown types rejected, numbers clamped, max 120 blocks, depth 4). Own scope: no new top-level locals.
    ;(function()
        local BR = W.Blocks
        if not BR then return end
        local ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local REV = {}
        for i = 1, 64 do REV[ALPHA:byte(i)] = i - 1 end
        local function b64enc(s)
            local out = {}
            for i = 1, #s, 3 do
                local a, b, c = s:byte(i, i + 2)
                local n = a * 65536 + (b or 0) * 256 + (c or 0)
                local c1, c2, c3, c4 = math.floor(n / 262144) % 64, math.floor(n / 4096) % 64, math.floor(n / 64) % 64, n % 64
                out[#out + 1] = ALPHA:sub(c1 + 1, c1 + 1) .. ALPHA:sub(c2 + 1, c2 + 1) .. (b and ALPHA:sub(c3 + 1, c3 + 1) or "=") .. (c and ALPHA:sub(c4 + 1, c4 + 1) or "=")
            end
            return table.concat(out)
        end
        local function b64dec(s)
            s = s:gsub("[^%w%+/]", "")
            local out, acc, bits = {}, 0, 0
            for i = 1, #s do
                acc = acc * 64 + (REV[s:byte(i)] or 0)
                bits += 6
                if bits >= 8 then
                    bits -= 8
                    local p = 2 ^ bits
                    out[#out + 1] = string.char(math.floor(acc / p))
                    acc = acc % p
                end
            end
            return table.concat(out)
        end
        local function r2(v) return math.floor((tonumber(v) or 0) * 100 + 0.5) / 100 end
        local Bridge = {}
        BR.Bridge = Bridge
        function Bridge.WaypointsCode()
            local list = {}
            for _, e in ipairs(W.List()) do
                list[#list + 1] = {id = e.id, name = tostring(e.name), x = r2(e.x), y = r2(e.y), z = r2(e.z)}
            end
            local ok, js = pcall(function() return game:GetService("HttpService"):JSONEncode({v = 1, place = game.PlaceId, wps = list}) end)
            if not ok or type(js) ~= "string" then return nil end
            return "JUDO1W:" .. b64enc(js), #list
        end
        function Bridge.ImportCode(text)
            text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if #text < 8 then return false, "nothing to paste: copy the script code from the web editor first" end
            if #text > 90000 then return false, "code too long" end
            if text:sub(1, 7) == "JUDO1W:" then return false, "that is a waypoints code: copy the SCRIPT code from the editor" end
            local json
            if text:sub(1, 6) == "JUDO1:" then
                local ok, d = pcall(b64dec, text:sub(7))
                if not ok or type(d) ~= "string" or d == "" then return false, "the code is damaged (not base64)" end
                json = d
            elseif text:sub(1, 1) == "{" or text:sub(1, 1) == "[" then
                json = text
            else
                return false, "not a Judo script code (it should start with JUDO1:)"
            end
            return BR.Import(json)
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
        elseif k == K.Route then pcall(W.RouteToggle)
        elseif k == K.Block and W.BlockToggle then pcall(W.BlockToggle) end
    end))
end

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
        return CFrame.new(p + Vector3.new(0, charHeight(), 0)) * CFrame.Angles(0, ry, 0), hit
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
            -- one hop trip (> 120 studs) when a far saved waypoint exists (then the route test runs after it); skips safely otherwise
            State.HopTestGen = (State.HopTestGen or 0) + 1
            local tg = State.HopTestGen
            local started = false
            pcall(function() started = W.HopTest(true) end)
            if started then
                task.spawn(function()
                    local t0 = os.clock()
                    while State.HopTestGen == tg and W.Gliding and os.clock() - t0 < 20 do task.wait(0.1) end
                    if State.HopTestGen == tg then pcall(W.RouteTest, true) end
                end)
            else
                W.RouteTest(true)
            end
        end, function()
            local W = State.Waypoints
            State.HopTestGen = (State.HopTestGen or 0) + 1
            pcall(W.HopTest, false)
            W.RouteTest(false)
            local list = W.List()
            for i = #list, 1, -1 do if list[i].name == "__test" or list[i].name == "__test2" then W.Delete(i) end end
        end},
        {"BlockScript", function()
            local B = State.Waypoints and State.Waypoints.Blocks
            if B then B.Test(true) end -- builds "repeat 2 [ wait 0.2 ]" in the active slot and plays it
        end, function()
            local B = State.Waypoints and State.Waypoints.Blocks
            if B then B.Test(false) end
        end},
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
    }
end
