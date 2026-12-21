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
