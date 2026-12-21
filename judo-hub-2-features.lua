local function ToggleVoiceReact()
    local V = State.Features.Voice
    if V.On then
        V.On = false
        V.Gen += 1
        for _, rec in pairs(V.Analyzers) do if rec.analyzer then pcall(function() rec.analyzer:Destroy() end) end end
        V.Analyzers = {}
        Notify("Voice reactor off")
        return false
    end
    V.On = true
    V.Gen += 1
    V.Analyzers = {}
    V.Reacting = false -- clear any stuck flag from a prior reaction that may have errored out
    local gen = V.Gen
    Notify("Voice reactor ON - have a friend talk to test")
    task.spawn(function()
        local ticks, anyFound = 0, false
        while State.Active and V.On and V.Gen == gen do
            task.wait(0.15)
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer and pl.Character then
                    local az = GetVoiceAnalyzer(pl)
                    if az then
                        anyFound = true
                        local lvl = 0
                        pcall(function() lvl = az.RmsLevel end)
                        if lvl > V.Threshold and tick() - V.LastReact > 3 and not V.Reacting then
                            V.LastReact = tick()
                            if V.StatusLabel then V.StatusLabel.Text = "reacting to " .. pl.Name .. "  (lvl " .. string.format("%.2f", lvl) .. ")" end
                            ReactToSpeaker(pl)
                        end
                    end
                end
            end
            ticks = ticks + 1
            if ticks == 8 and not anyFound and V.StatusLabel then
                V.StatusLabel.Text = "no mic inputs found - this game may not have voice chat / Audio API on"
            end
        end
    end)
    return true
end

-- ===== LOCK-ON, TORNADO SPIN, BLACK HOLE =====

-- The part of a character to aim at: torso (default) or head.
local function GetAimPart(char, which)
    if not char then return nil end
    if which == "Head" then return char:FindFirstChild("Head") end
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
end

-- ===== AIM LOCK 2.0 =====
-- Picks its own target every 0.1s using: team check (never your own team), friends check, field-of-view
-- circle around the crosshair, wall check (raycast), sort mode (crosshair / distance / lowest health),
-- sticky lock, lead/prediction, smoothing, optional "only while zoomed in" (binoculars) and hold-RMB mode.
-- Your character turning to face the target replicates (everyone sees it); camera/ring/FOV circle are local.
local LockFriendCache = {}
local function LockIsFriend(pl)
    local c = LockFriendCache[pl]
    if c == nil then
        LockFriendCache[pl] = false -- answer arrives async; treated as "not a friend" until then
        task.spawn(function()
            local ok, r = pcall(function() return Players.LocalPlayer:IsFriendsWith(pl.UserId) end)
            LockFriendCache[pl] = (ok and r == true)
        end)
        return false
    end
    return c
end

-- ===== TEAM ENGINE =====
-- Games store teams in dozens of different ways, so instead of guessing one, we read EVERY signal we can
-- find on every player, and only trust a signal when it actually tells players apart:
--   explicit signals (trusted even if everyone is on one team): Roblox Teams, Team/Side/Faction-style
--     attributes, Team-style values in the player / leaderstats / character.
--   implicit signals (trusted only when at least 2 different values exist, so a shared "Characters"
--     folder or everyone-wears-default-clothes can't make everyone look like a teammate): the folder
--     the character sits in, Highlight / name-tag colours, uniform (shirt+pants).
-- The first signal that applies to both you and that player decides, and its name is remembered so you
-- can SEE why (tags + Team report). Your manual marks always win. Results refresh once a second.
local TEAM_NAMES = {"Team", "team", "TeamName", "TeamColor", "TeamId", "TeamID", "Side", "Faction", "Squad", "Alliance"}
local TEAM_HOLDERS = {"leaderstats", "PlayerData", "Data", "Stats", "stats", "Info"}

local function LockValueKey(v)
    if typeof(v) == "Instance" then return v.Name end
    return tostring(v)
end

local TeamSignals = {
    {name = "Roblox Team", explicit = true, get = function(pl) return pl.Team and pl.Team.Name end},
    {name = "attribute", explicit = true, get = function(pl)
        local char = pl.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        for _, holder in ipairs({pl, char, hum}) do
            if holder then
                for _, n in ipairs(TEAM_NAMES) do
                    local v = holder:GetAttribute(n)
                    if v ~= nil then return LockValueKey(v) end
                end
            end
        end
    end},
    {name = "value", explicit = true, get = function(pl)
        local holders = {pl, pl.Character}
        for _, h in ipairs(TEAM_HOLDERS) do holders[#holders + 1] = pl:FindFirstChild(h) end
        for _, holder in ipairs(holders) do
            if holder then
                for _, n in ipairs(TEAM_NAMES) do
                    local o = holder:FindFirstChild(n)
                    if o and o:IsA("ValueBase") then return LockValueKey(o.Value) end
                end
            end
        end
    end},
    {name = "folder", explicit = false, get = function(pl)
        local par = pl.Character and pl.Character.Parent
        if par and par ~= workspace then return par.Name end
    end},
    {name = "colour tag", explicit = false, get = function(pl)
        local c = pl.Character
        if not c then return nil end
        local hl = c:FindFirstChildOfClass("Highlight")
        if hl then return tostring(hl.FillColor) end
        local head = c:FindFirstChild("Head")
        if head then
            for _, g in ipairs(head:GetChildren()) do
                if g:IsA("BillboardGui") then
                    for _, d in ipairs(g:GetDescendants()) do
                        if d:IsA("TextLabel") then return tostring(d.TextColor3) end
                        if d:IsA("ImageLabel") then return tostring(d.ImageColor3) end
                    end
                end
            end
        end
    end},
    {name = "uniform", explicit = false, get = function(pl)
        local c = pl.Character
        if not c then return nil end
        local sh, pa = c:FindFirstChildOfClass("Shirt"), c:FindFirstChildOfClass("Pants")
        local k = (sh and sh.ShirtTemplate or "") .. "|" .. (pa and pa.PantsTemplate or "")
        if k == "|" then return nil end
        return k
    end},
    {name = "spawn point", explicit = false, get = function(pl)
        -- Team games assign each side its own SpawnLocation; Roblox exposes where each player respawns.
        local sp = pl.RespawnLocation
        if sp then return sp.Neutral and sp.Name or tostring(sp.TeamColor) end
    end},
    {name = "accessories", explicit = false, get = function(pl)
        -- Team hats/helmets/armour: the set of accessory names worn (needs 2+ different sets to count).
        local c = pl.Character
        if not c then return nil end
        local names = {}
        for _, a in ipairs(c:GetChildren()) do if a:IsA("Accessory") then names[#names + 1] = a.Name end end
        if #names == 0 then return nil end
        table.sort(names)
        return table.concat(names, ",")
    end},
}

local TEAM_SIG_WEIGHT = {folder = 2, ['colour tag'] = 2, ['spawn point'] = 2} -- everything else weighs 1
local LockTeamCache = {At = 0, Res = {}, Last = {}}
local function LockTeamRefresh()
    if tick() - LockTeamCache.At < 1 then return end
    LockTeamCache.At = tick()
    local lp = Players.LocalPlayer
    local all = Players:GetPlayers()
    local keys, distinct = {}, {}
    for si, sig in ipairs(TeamSignals) do
        local set, n = {}, 0
        for _, pl in ipairs(all) do
            local ok, k = pcall(sig.get, pl)
            if ok and k ~= nil then
                k = tostring(k)
                keys[pl] = keys[pl] or {}
                keys[pl][si] = k
                if not set[k] then set[k] = true n += 1 end
            end
        end
        distinct[si] = n
    end
    local res = {}
    for _, pl in ipairs(all) do
        if pl ~= lp then
            local verdict, why
            local agreeW, disW, agreeN, disN = 0, 0, {}, {}
            for si, sig in ipairs(TeamSignals) do
                local mine = keys[lp] and keys[lp][si]
                local theirs = keys[pl] and keys[pl][si]
                if mine and theirs and distinct[si] >= 2 then
                    if sig.explicit then
                        -- explicit signals decide on their own
                        verdict = (mine == theirs)
                        why = sig.name .. ": " .. theirs
                        break
                    end
                    -- implicit signals vote (weighted); a tie means "can't tell"
                    local w = TEAM_SIG_WEIGHT[sig.name] or 1
                    if mine == theirs then agreeW = agreeW + w agreeN[#agreeN + 1] = sig.name
                    else disW = disW + w disN[#disN + 1] = sig.name end
                end
            end
            if verdict == nil and agreeW ~= disW then
                verdict = agreeW > disW
                why = ("vote: %s (%d vs %d)"):format(table.concat(verdict and agreeN or disN, "+"), math.max(agreeW, disW), math.min(agreeW, disW))
            end
            res[pl] = {team = verdict, why = why}
        end
    end
    -- Remember verdicts: if someone is dead/respawning and gives no signal right now, keep their last known
    -- side for 3 minutes instead of flipping them to "unknown".
    for pl, r in pairs(res) do
        if r.team ~= nil then
            LockTeamCache.Last[pl.UserId] = {team = r.team, why = r.why, t = tick()}
        else
            local m = LockTeamCache.Last[pl.UserId]
            if m and tick() - m.t < 180 then r.team, r.why = m.team, "remembered " .. m.why end
        end
    end
    LockTeamCache.Res = res
end

-- true = teammate, false = enemy, plus a short reason string.
local function LockTeamInfo(pl)
    local L = State.Features.LockOn
    if pl == Players.LocalPlayer then return true, "you" end
    if L.EnemyMarks[pl.UserId] then return false, "marked enemy by you" end
    if L.TeamMarks[pl.UserId] then return true, "marked teammate by you" end
    -- Learned in-game: whoever just damaged you is an enemy (for 60s), whatever the signals say.
    local hurt = L.Hurt[pl.UserId]
    if L.Learn and hurt and hurt > tick() then return false, "hurt you recently" end
    LockTeamRefresh()
    local r = LockTeamCache.Res[pl]
    if r and r.team ~= nil then return r.team, r.why end
    -- Optional squad detection: someone who keeps staying close to you for a long time is probably on your side.
    if L.Squad and (L.Near[pl.UserId] or 0) >= 25 then return true, "squad: stays near you" end
    return L.UnknownTeam == "team", "no team info"
end

local function LockSameTeam(pl)
    return (LockTeamInfo(pl))
end

local function LockAllowed(L, pl)
    if pl == Players.LocalPlayer then return false end
    local ban = L.Banned[pl]
    if ban and ban > tick() then return false end
    if L.IgnoreTeam and LockSameTeam(pl) then return false end
    if L.IgnoreFriends and LockIsFriend(pl) then return false end
    return true
end

local function LockParts(L, tChar)
    local head = tChar:FindFirstChild("Head")
    local torso = tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Torso") or tChar:FindFirstChild("HumanoidRootPart")
    if L.Part == "Head" then return {head} end
    if L.Part == "Torso" then return {torso} end
    local out = {}
    if head then out[#out + 1] = head end
    if torso then out[#out + 1] = torso end
    return out
end

local function LockVisible(cam, part, tChar)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {tChar}
    if Players.LocalPlayer.Character then ignore[2] = Players.LocalPlayer.Character end
    params.FilterDescendantsInstances = ignore
    params.RespectCanCollide = true
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, part.Position - origin, params) == nil
end

local function LockCenter(cam)
    local vp = cam.ViewportSize
    return Vector2.new(vp.X / 2, vp.Y / 2)
end

-- How dangerous is this player to ME right now (0..1)? Mixes "are they facing me" and "are they running at me".
local function LockThreat(pl, myPos)
    local ch = pl.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp then return 0 end
    local to = myPos - hrp.Position
    local d = to.Magnitude
    if d < 1 then return 1 end
    local dir = to / d
    local facing = math.max(0, hrp.CFrame.LookVector:Dot(dir))
    local closing = math.clamp(hrp.AssemblyLinearVelocity:Dot(dir) / 20, 0, 1)
    return math.clamp(facing * 0.7 + closing * 0.3, 0, 1)
end

local function LockPing()
    local ok, v = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
    return (ok and type(v) == "number") and v / 1000 or 0
end

-- Best player/part right now under the current filters (or nil).
local function LockPick(L, cam)
    local center = LockCenter(cam)
    local _, myHrp = GetChar()
    local myPos = myHrp and myHrp.Position or cam.CFrame.Position
    local pool = (L.Pinned and L.Pinned.Parent) and {L.Pinned} or Players:GetPlayers()
    local best, bestPart, bestScore
    for _, pl in ipairs(pool) do
        if L.Pinned == pl or LockAllowed(L, pl) then
            local tChar = pl.Character
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tHum and tHum.Health > 0 then
                for _, part in ipairs(LockParts(L, tChar)) do
                    local sp, on = cam:WorldToViewportPoint(part.Position)
                    local sd = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    local pinned = (L.Pinned == pl)
                    local inView
                    if L.Scan360 then
                        -- 360 scan: anyone within range counts, even behind you. "Distance from crosshair" becomes the
                        -- angle between where you're looking and where they are, so the scoring still makes sense.
                        local off = part.Position - cam.CFrame.Position
                        if off.Magnitude > 0.1 then
                            sd = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(off.Unit), -1, 1))) / 180 * math.max(L.Fov, 1) * 2
                        end
                        inView = off.Magnitude <= L.Range
                    else
                        inView = on and sp.Z > 0 and (L.Mode == "Distance" or L.Mode == "Health" or sd <= L.Fov)
                    end
                    if pinned or inView then
                        if (not L.Wall) or LockVisible(cam, part, tChar) then
                            local score
                            local dist = (part.Position - cam.CFrame.Position).Magnitude
                            if L.Mode == "Smart" then
                                -- lower = better: near the crosshair, close, low health, and dangerous to me
                                score = L.WCenter * (sd / math.max(L.Fov, 1)) + L.WDist * (dist / 300)
                                    + L.WHealth * (tHum.Health / math.max(tHum.MaxHealth, 1)) - L.WThreat * LockThreat(pl, myPos)
                                if pl == L.Target then score = score - 0.15 end -- hysteresis: don't flip-flop between two close targets
                            else
                                if L.Mode == "Crosshair" then score = sd
                                elseif L.Mode == "Health" then score = tHum.Health
                                else score = dist end
                                if pl == L.Target then score = score * 0.75 end
                            end
                            if not bestScore or score < bestScore then best, bestPart, bestScore = pl, part, score end
                        end
                    end
                end
            end
        end
    end
    return best, bestPart
end

-- Is the current target still worth keeping (sticky lock)? Returns the part to aim at, or nil.
local function LockKeep(L, cam, pl)
    if not (pl and pl.Parent) then return nil end
    if not (L.Pinned == pl or LockAllowed(L, pl)) then return nil end
    local tChar = pl.Character
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not (tHum and tHum.Health > 0) then return nil end
    local center = LockCenter(cam)
    for _, part in ipairs(LockParts(L, tChar)) do
        local sp, on = cam:WorldToViewportPoint(part.Position)
        local pinned = (L.Pinned == pl)
        local inFov = pinned or (L.Scan360 and (part.Position - cam.CFrame.Position).Magnitude <= L.Range * 1.1) or (on and sp.Z > 0 and (L.Mode == "Distance" or L.Mode == "Health" or (Vector2.new(sp.X, sp.Y) - center).Magnitude <= L.Fov * 1.4))
        if inFov and ((not L.Wall) or LockVisible(cam, part, tChar)) then return part end
    end
    return nil
end

local function StopLockOn()
    local L = State.Features.LockOn
    L.On = false
    L.Gen += 1
    L.Target, L.AimPart = nil, nil
    pcall(function() RunService:UnbindFromRenderStep("JudoLockOn") end)
    if L.Cleanup then pcall(L.Cleanup) L.Cleanup = nil end
end

-- Skip the current target for 5 seconds (or clear the pin) and pick the next best.
local function LockSwitch()
    local L = State.Features.LockOn
    if L.Pinned then L.Pinned = nil Notify("Pin cleared - auto targeting") end
    if L.Target then
        L.Banned[L.Target] = tick() + 5
        Notify("Skipping " .. L.Target.DisplayName .. " for 5s")
    end
    L.Target, L.AimPart = nil, nil
end

local function ToggleLockOn()
    local L = State.Features.LockOn
    if L.On then StopLockOn() Notify("Aim lock off") return false end
    L.On = true
    L.Gen += 1
    L.Target, L.AimPart = nil, nil
    local gen = L.Gen

    local drawings = {}
    local function mk(kind, props)
        if not Drawing then return nil end
        local ok, d = pcall(function()
            local o = Drawing.new(kind)
            for k, v in pairs(props) do o[k] = v end
            return o
        end)
        if ok then drawings[#drawings + 1] = d return d end
        return nil
    end
    local RED = Color3.fromRGB(255, 60, 60)
    local fovCircle = mk("Circle", {Radius = L.Fov, Thickness = 1, NumSides = 64, Filled = false, Color = Color3.fromRGB(255, 255, 255), Transparency = 0.4, Visible = false})
    local ring = mk("Circle", {Radius = 22, Thickness = 2, NumSides = 40, Filled = false, Color = RED, Transparency = 1, Visible = false})
    local dot = mk("Circle", {Radius = 3, Thickness = 1, NumSides = 16, Filled = true, Color = RED, Transparency = 1, Visible = false})
    local label = mk("Text", {Size = 14, Center = true, Outline = true, Color = Color3.fromRGB(255, 255, 255), Transparency = 1, Visible = false})

    local _, _, hum0 = GetChar()
    local oldAuto = true
    if hum0 then oldAuto = hum0.AutoRotate end
    local faced = false
    local function releaseFacing()
        if faced then
            faced = false
            local _, _, h = GetChar()
            if h and oldAuto ~= nil then pcall(function() h.AutoRotate = oldAuto end) end
        end
    end
    local function hideAll()
        if ring then ring.Visible = false end
        if dot then dot.Visible = false end
        if label then label.Visible = false end
    end
    L.Cleanup = function()
        for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
        drawings = {}
        releaseFacing()
    end
    Notify(L.Pinned and ("Aim lock ON - pinned on " .. L.Pinned.DisplayName) or "Aim lock ON - auto targeting (your team is ignored)")

    local lastEval = 0
    local function step()
        if not (State.Active and L.On and L.Gen == gen) then
            pcall(function() RunService:UnbindFromRenderStep("JudoLockOn") end)
            if L.Cleanup then pcall(L.Cleanup) L.Cleanup = nil end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local _, hrp, hum = GetChar()

        -- Activation gates: hold-RMB mode and "only while zoomed in" (binoculars/scope lower the FOV).
        local active = true
        if L.Hold and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then active = false end
        if L.ZoomOnly and cam.FieldOfView > L.ZoomFov then active = false end
        if fovCircle then
            fovCircle.Radius = L.Fov
            fovCircle.Position = LockCenter(cam)
            fovCircle.Visible = active and (L.Mode == "Crosshair" or L.Mode == "Smart") and not L.Pinned and not L.Scan360 and not State.Features.FovDraw.On
        end
        if not active then
            L.Target, L.AimPart = nil, nil
            hideAll() releaseFacing()
            if L.Info and tick() - lastEval > 0.3 then lastEval = tick() L.Info.Text = "idle (waiting for " .. (L.ZoomOnly and "zoom" or "hold RMB") .. ")" end
            return
        end

        -- Re-evaluate the target 10x a second (raycasts aren't free).
        local now = tick()
        if L.ForceEval or now - lastEval >= 0.1 then
            L.ForceEval = false
            lastEval = now
            local keepPart = L.Sticky and L.Target and LockKeep(L, cam, L.Target)
            if L.PingComp then L.Ping = LockPing() end
            if keepPart then
                L.AimPart = keepPart
                L.Lost = nil
            else
                local old, oldPart = L.Target, L.AimPart
                local pl, pt = LockPick(L, cam)
                if not pl and old and oldPart and oldPart.Parent and L.Sticky then
                    -- target ducked behind something for a moment: keep aiming at where they were for 0.4s
                    L.Lost = L.Lost or now
                    if now - L.Lost < 0.4 then pl, pt = old, oldPart end
                else
                    L.Lost = nil
                end
                L.Target, L.AimPart = pl, pt
            end
            if L.Info then
                L.Info.Text = L.Target and ("target: " .. L.Target.DisplayName .. (L.Pinned and " (pinned)" or "")) or "no enemy in view"
            end
        end

        local target, part = L.Target, L.AimPart
        if not (target and part and part.Parent) then
            L.Target, L.AimPart = nil, nil
            hideAll() releaseFacing()
            return
        end
        local tHum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if not (tHum and tHum.Health > 0) then L.Target, L.AimPart = nil, nil hideAll() releaseFacing() return end

        local frameNow = tick()
        local dt = math.min(frameNow - (L.LastFrame or frameNow), 0.1)
        L.LastFrame = frameNow
        -- Smoothed target velocity measured from real movement (raw replicated velocity is jittery).
        if L.VelTarget ~= target then L.VelTarget = target L.Vel = Vector3.zero L.LastAimPos = nil end
        local posNow = part.Position
        if L.LastAimPos and dt > 0 then
            local raw = (posNow - L.LastAimPos) / dt
            if raw.Magnitude < 250 then L.Vel = L.Vel:Lerp(raw, 0.25) end -- ignore teleports/respawns
        end
        L.LastAimPos = posNow
        local aim = posNow
        local lead = L.Predict
        if L.BulletSpeed > 0 then lead = lead + (aim - cam.CFrame.Position).Magnitude / L.BulletSpeed end -- projectile travel time
        if lead > 0 and L.PingComp then lead = lead + L.Ping / 2 end -- plus half your ping: they've moved on by the time you fire
        if lead > 0 then aim = aim + L.Vel * lead end
        if L.Cam then
            local want = CFrame.lookAt(cam.CFrame.Position, aim)
            if L.Smooth >= 0.99 then
                cam.CFrame = want
            else
                -- frame-rate independent smoothing: same feel at 30 or 240 fps
                local alpha = 1 - (1 - math.clamp(L.Smooth, 0.02, 0.99)) ^ (dt * 60)
                cam.CFrame = cam.CFrame:Lerp(want, alpha)
            end
        end
        if L.Face and hrp and hum and hum.Health > 0 and not State.Features.Fly.Enabled and not State.Features.Spin.On then
            hum.AutoRotate = false
            faced = true
            local flat = Vector3.new(aim.X, hrp.Position.Y, aim.Z)
            if (flat - hrp.Position).Magnitude > 0.5 then hrp.CFrame = CFrame.lookAt(hrp.Position, flat) end
        else
            releaseFacing()
        end
        local sp, onScreen = cam:WorldToViewportPoint(aim)
        local pos = Vector2.new(sp.X, sp.Y)
        local show = onScreen and sp.Z > 0
        if ring then ring.Position = pos ring.Visible = show end
        if dot then dot.Position = pos dot.Visible = show end
        if label then
            label.Text = ("%s  %d studs  HP %d"):format(target.DisplayName, hrp and (hrp.Position - part.Position).Magnitude or 0, tHum.Health)
            if show then
                label.Position = pos + Vector2.new(0, 28)
            else
                -- target is off-screen (behind you in 360 mode): park the label at the screen edge pointing their way
                local rel = cam.CFrame:PointToObjectSpace(aim)
                local dir = Vector2.new(rel.X, -rel.Y)
                if dir.Magnitude < 0.01 then dir = Vector2.new(0, 1) end
                local vp = cam.ViewportSize
                label.Position = LockCenter(cam) + dir.Unit * (math.min(vp.X, vp.Y) * 0.4)
                label.Text = "<< " .. label.Text
            end
            label.Visible = true
        end
    end

    -- The per-frame work is wrapped in pcall: one bad frame (a player leaving mid-scan, a missing part...)
    -- can no longer kill the lock - it logs, drops the target and carries on next frame.
    local function runStep()
        L.LastTick = tick()
        local ok, err = pcall(step)
        if not ok then
            L.Errs = (L.Errs or 0) + 1
            L.Target, L.AimPart, L.VelTarget = nil, nil, nil
            if L.Errs <= 3 or L.Errs % 100 == 0 then warn("[Judo Hub] aim lock error #" .. L.Errs .. ": " .. tostring(err)) end
            if L.Info then L.Info.Text = "hiccup (auto-recovering): " .. tostring(err):sub(1, 60) end
        end
    end
    -- Bind LAST so we run after the game's own camera scripts (binoculars, scopes) and win the camera.
    local function bindStep()
        pcall(function() RunService:UnbindFromRenderStep("JudoLockOn") end)
        RunService:BindToRenderStep("JudoLockOn", Enum.RenderPriority.Last.Value, runStep)
        L.LastTick = tick()
    end
    bindStep()

    -- WATCHDOG: every 2s check the lock is still ticking (a game script or an error can silently stop a render
    -- step); every 10s do a light "reload": rebind, drop stale state, re-pick the target. Costs almost nothing.
    task.spawn(function()
        local lastRefresh = tick()
        while State.Active and L.On and L.Gen == gen do
            task.wait(2)
            if not (State.Active and L.On and L.Gen == gen) then break end
            local now = tick()
            local stale = now - (L.LastTick or 0) > 1.5
            if stale or now - lastRefresh >= 10 then
                lastRefresh = now
                bindStep()
                L.VelTarget, L.LastAimPos, L.Lost = nil, nil, nil
                for pl, t in pairs(L.Banned) do if t < now or not pl.Parent then L.Banned[pl] = nil end end
                LockTeamCache.At = 0
                L.ForceEval = true
                if stale then warn("[Judo Hub] aim lock had stalled - restarted it") end
            end
        end
    end)
    return true
end

-- TEAM / ENEMY TAGS: a label over every player's head showing what the aim lock thinks they are
-- (green TEAM, red ENEMY, and which one is LOCKED). Turn it on to SEE whether team detection is right.
local function StopLockEsp()
    local L = State.Features.LockOn
    L.EspOn = false
    L.EspGen += 1
    if L.EspCleanup then pcall(L.EspCleanup) L.EspCleanup = nil end
end

local function ToggleLockEsp()
    local L = State.Features.LockOn
    if L.EspOn then StopLockEsp() return false end
    if not Drawing then Notify("This executor has no Drawing library") return false end
    L.EspOn = true
    L.EspGen += 1
    local gen = L.EspGen
    local labels = {}
    local function kill(pl)
        local d = labels[pl]
        if d then pcall(function() d:Remove() end) labels[pl] = nil end
    end
    local function cleanup() for pl in pairs(labels) do kill(pl) end end
    L.EspCleanup = cleanup
    local GREEN, RED = Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 70, 70)
    task.spawn(function()
        while State.Active and L.EspOn and L.EspGen == gen do
            RunService.RenderStepped:Wait()
            local cam = workspace.CurrentCamera
            if cam then
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl ~= Players.LocalPlayer then
                        local ch = pl.Character
                        local head = ch and ch:FindFirstChild("Head")
                        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                        if head and hum and hum.Health > 0 then
                            local sp, on = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2, 0))
                            local d = labels[pl]
                            if not d then
                                d = Drawing.new("Text")
                                d.Size = 13 d.Center = true d.Outline = true d.Transparency = 1
                                labels[pl] = d
                            end
                            if on and sp.Z > 0 then
                                local team, why = LockTeamInfo(pl)
                                d.Color = team and GREEN or RED
                                local warn = ""
                                if not team and LockThreat(pl, cam.CFrame.Position) > 0.85 and (head.Position - cam.CFrame.Position).Magnitude < 250 then warn = "  ! FACING YOU" end
                                d.Text = ("%s [%s - %s]%s%s"):format(pl.DisplayName, team and "TEAM" or "ENEMY", why or "?", (L.Target == pl) and "  <<< LOCKED" or "", warn)
                                d.Position = Vector2.new(sp.X, sp.Y)
                                d.Visible = true
                            else
                                d.Visible = false
                            end
                        else
                            kill(pl)
                        end
                    end
                end
                for pl in pairs(labels) do if not pl.Parent then kill(pl) end end
            end
        end
        cleanup()
    end)
    return true
end

-- ===== TEAM REVIEW (freecam through every player) =====
-- Flies YOUR camera around each player in turn (nothing moves in the world, only your view). For each one:
--   SPACE = enemy    T = safe (teammate)    Right/Enter = skip    Left = back    Backspace = clear mark    Esc = done
-- While it runs those keys are captured, so Space won't make you jump. Marks beat every automatic signal.
local ContextActionService = game:GetService("ContextActionService")

local function StopTeamScan()
    local L = State.Features.LockOn
    if L.ScanCleanup then pcall(L.ScanCleanup) L.ScanCleanup = nil end
    L.Scanning = false
end

local function StartTeamScan()
    local L = State.Features.LockOn
    if L.Scanning then StopTeamScan() return false end
    if L.On then StopLockOn() Notify("Aim lock paused for the team review") end
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local _, myHrp = GetChar()
    local function dist(pl)
        local c = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
        return (c and myHrp) and (c.Position - myHrp.Position).Magnitude or 1e9
    end
    local list = {}
    for _, pl in ipairs(Players:GetPlayers()) do if pl ~= Players.LocalPlayer then list[#list + 1] = pl end end
    if #list == 0 then Notify("No other players to review") return false end
    table.sort(list, function(a, b) return dist(a) < dist(b) end) -- nearest first

    L.Scanning = true
    local idx, angle = 1, 0
    local oldType, oldSubject = cam.CameraType, cam.CameraSubject
    local drawings = {}
    local function mk(props)
        if not Drawing then return nil end
        local ok, d = pcall(function()
            local o = Drawing.new("Text")
            for k, v in pairs(props) do o[k] = v end
            return o
        end)
        if ok then drawings[#drawings + 1] = d return d end
        return nil
    end
    local head = mk({Size = 22, Center = true, Outline = true, Color = Color3.fromRGB(255, 255, 255), Transparency = 1, Visible = true})
    local help = mk({Size = 16, Center = true, Outline = true, Color = Color3.fromRGB(220, 225, 235), Transparency = 1, Visible = true,
        Text = "SPACE = enemy     T = safe     Right = skip     Left = back     Backspace = clear     Esc = done"})
    local GREEN, RED = Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 80, 80)

    local function finish(msg)
        StopTeamScan()
        local t, e = 0, 0
        for _ in pairs(L.TeamMarks) do t += 1 end
        for _ in pairs(L.EnemyMarks) do e += 1 end
        Notify(msg .. " - " .. t .. " safe, " .. e .. " enemy marked")
    end
    L.ScanCleanup = function()
        pcall(function() RunService:UnbindFromRenderStep("JudoTeamScanCam") end)
        pcall(function() ContextActionService:UnbindAction("JudoTeamScan") end)
        for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
        drawings = {}
        local c = workspace.CurrentCamera
        if c then
            c.CameraType = (oldType == Enum.CameraType.Scriptable) and Enum.CameraType.Custom or oldType
            if oldSubject then c.CameraSubject = oldSubject end
        end
    end

    local function mark(kind)
        local pl = list[idx]
        if not pl then return end
        local id = pl.UserId
        if kind == "enemy" then L.EnemyMarks[id] = true L.TeamMarks[id] = nil L.Hurt[id] = nil
        elseif kind == "team" then L.TeamMarks[id] = true L.EnemyMarks[id] = nil L.Hurt[id] = nil
        else L.TeamMarks[id] = nil L.EnemyMarks[id] = nil end
        if L.OnMarks then pcall(L.OnMarks) end
    end
    local function advance(d)
        idx += d
        if idx > #list then finish("Team review done") elseif idx < 1 then idx = 1 end
    end

    ContextActionService:BindActionAtPriority("JudoTeamScan", function(_, state, input)
        if state == Enum.UserInputState.Begin and L.Scanning then
            local k = input.KeyCode
            if k == Enum.KeyCode.Space then mark("enemy") advance(1)
            elseif k == Enum.KeyCode.T then mark("team") advance(1)
            elseif k == Enum.KeyCode.Backspace then mark("clear")
            elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.Return then advance(1)
            elseif k == Enum.KeyCode.Left then advance(-1)
            elseif k == Enum.KeyCode.Escape then finish("Team review stopped") end
        end
        return Enum.ContextActionResult.Sink
    end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.T, Enum.KeyCode.Backspace, Enum.KeyCode.Right, Enum.KeyCode.Left, Enum.KeyCode.Return, Enum.KeyCode.Escape)

    Notify("Team review: SPACE = enemy, T = safe, Right = skip, Esc = done")
    RunService:BindToRenderStep("JudoTeamScanCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
        if not (State.Active and L.Scanning) then
            if L.ScanCleanup then pcall(L.ScanCleanup) L.ScanCleanup = nil end
            L.Scanning = false
            return
        end
        local c = workspace.CurrentCamera
        local pl = list[idx]
        if not (c and pl) then return end
        c.CameraType = Enum.CameraType.Scriptable
        local ch = pl.Character
        local focus = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
        if focus then
            angle += dt * 0.6
            local center = focus.Position
            c.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(angle) * 9, 2.5, math.cos(angle) * 9), center)
        end
        local vp = c.ViewportSize
        if head then
            local team, why = LockTeamInfo(pl)
            head.Text = ("[%d/%d]  %s  -  currently %s  (%s)"):format(idx, #list, pl.DisplayName, team and "SAFE" or "ENEMY", why or "?")
            head.Color = team and GREEN or RED
            head.Position = Vector2.new(vp.X / 2, vp.Y * 0.82)
        end
        if help then help.Position = Vector2.new(vp.X / 2, vp.Y * 0.82 + 30) end
    end)
    return true
end

-- ===== VISUALS: ESP, FOV CIRCLE, TRIGGER BOT =====
-- ESP and the FOV circle are drawn on YOUR screen only (Drawing library). The trigger bot clicks for you
-- when your crosshair is on an enemy - for your own game / friends only.
local FOV_COLORS = {
    {"White", Color3.fromRGB(255, 255, 255)}, {"Red", Color3.fromRGB(255, 70, 70)}, {"Green", Color3.fromRGB(80, 255, 120)},
    {"Blue", Color3.fromRGB(80, 160, 255)}, {"Purple", Color3.fromRGB(190, 120, 255)}, {"Yellow", Color3.fromRGB(255, 220, 60)},
}

local function StopVisEsp()
    local E = State.Features.Esp
    E.On = false
    E.Gen += 1
    if E.Cleanup then pcall(E.Cleanup) E.Cleanup = nil end
end

local function ToggleVisEsp()
    local E = State.Features.Esp
    if E.On then StopVisEsp() return false end
    if not Drawing then Notify("This executor has no Drawing library (Chams still work if on)") end
    E.On = true
    E.Gen += 1
    local gen = E.Gen
    local objs, chams = {}, {}
    local holder
    pcall(function() holder = (gethui and gethui()) or game:GetService("CoreGui") end)
    local GREEN, RED, YELLOW = Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 220, 60)

    local function mk(kind, props)
        if not Drawing then return nil end
        local ok, d = pcall(function()
            local o = Drawing.new(kind)
            for k, v in pairs(props) do o[k] = v end
            return o
        end)
        return ok and d or nil
    end
    local function line(th) return mk("Line", {Thickness = th, Transparency = 1, Visible = false}) end
    local function get(pl)
        local o = objs[pl]
        if not o then
            o = {
                bt = line(1.5), bb = line(1.5), bl = line(1.5), br = line(1.5), -- box = 4 lines (works everywhere)
                name = mk("Text", {Size = 13, Center = true, Outline = true, Transparency = 1, Visible = false}),
                tool = mk("Text", {Size = 12, Center = true, Outline = true, Transparency = 1, Visible = false, Color = Color3.fromRGB(230, 230, 230)}),
                hpBack = line(4), hp = line(2), tracer = line(1),
                arrow = mk("Triangle", {Filled = true, Thickness = 1, Transparency = 1, Visible = false}),
            }
            if o.hpBack then o.hpBack.Color = Color3.fromRGB(20, 20, 20) end
            objs[pl] = o
        end
        return o
    end
    local function hide(o) for _, d in pairs(o) do d.Visible = false end end
    local function setLine(d, a, b, col, vis)
        if not d then return end
        d.From = a d.To = b d.Color = col d.Visible = vis
    end
    local function setCham(pl, ch, col, vis)
        local h = chams[pl]
        if not vis then if h then h.Enabled = false end return end
        if not h or not h.Parent or h.Adornee ~= ch then
            if h then pcall(function() h:Destroy() end) end
            local ok, hl = pcall(function()
                local x = Instance.new("Highlight") -- client-only: nobody else sees it
                x.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                x.FillTransparency = 0.65
                x.OutlineTransparency = 0
                x.Adornee = ch
                x.Parent = holder or ch
                return x
            end)
            h = ok and hl or nil
            chams[pl] = h
        end
        if h then h.FillColor = col h.OutlineColor = col h.Enabled = true end
    end
    local function kill(pl)
        local o = objs[pl]
        if o then for _, d in pairs(o) do pcall(function() d:Remove() end) end objs[pl] = nil end
        local h = chams[pl]
        if h then pcall(function() h:Destroy() end) chams[pl] = nil end
    end
    local function cleanup()
        for pl in pairs(objs) do kill(pl) end
        for pl in pairs(chams) do kill(pl) end
    end
    E.Cleanup = cleanup

    task.spawn(function()
        while State.Active and E.On and E.Gen == gen do
            RunService.RenderStepped:Wait()
            pcall(function()
                local cam = workspace.CurrentCamera
                if not cam then return end
                local vp = cam.ViewportSize
                local camCF = cam.CFrame
                local lockTarget = State.Features.LockOn.Target
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl ~= Players.LocalPlayer then
                        local ch = pl.Character
                        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                        local root = ch and ch:FindFirstChild("HumanoidRootPart")
                        local o = get(pl)
                        local team = LockSameTeam(pl)
                        local dist = root and (root.Position - camCF.Position).Magnitude or math.huge
                        local alive = hum and root and hum.Health > 0
                        if not alive or dist > E.MaxDist or (E.EnemiesOnly and team) then
                            hide(o)
                            setCham(pl, ch, RED, false)
                        else
                            local col = (lockTarget == pl) and YELLOW or (team and GREEN or RED)
                            setCham(pl, ch, col, E.Chams)
                            local rsp = cam:WorldToViewportPoint(root.Position)
                            local onScreen = rsp.Z > 0 and rsp.X >= 0 and rsp.X <= vp.X and rsp.Y >= 0 and rsp.Y <= vp.Y
                            if not onScreen then
                                -- off-screen (including behind you): hide the box, show an edge arrow pointing their way
                                for k, d in pairs(o) do if k ~= "arrow" then d.Visible = false end end
                                if o.arrow then
                                    local rel = camCF:PointToObjectSpace(root.Position)
                                    local dir = Vector2.new(rel.X, rel.Z)
                                    dir = (dir.Magnitude > 0.01) and dir.Unit or Vector2.new(0, 1)
                                    local perp = Vector2.new(-dir.Y, dir.X)
                                    local pos = Vector2.new(vp.X / 2, vp.Y / 2) + dir * (math.min(vp.X, vp.Y) * 0.42)
                                    o.arrow.PointA = pos + dir * 12
                                    o.arrow.PointB = pos - dir * 8 + perp * 8
                                    o.arrow.PointC = pos - dir * 8 - perp * 8
                                    o.arrow.Color = col
                                    o.arrow.Visible = E.Arrows
                                end
                            else
                                if o.arrow then o.arrow.Visible = false end
                                -- A fixed-size box around the root part: steady while limbs swing (a bounding box jitters).
                                local cf = root.CFrame
                                local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
                                for dx = -2, 2, 4 do
                                    for _, dy in ipairs({-3.1, 2.8}) do -- (explicit list: a float-step loop can skip its last value)
                                        for dz = -1, 1, 2 do
                                            local sp = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(dx, dy, dz)))
                                            if sp.Z > 0 then -- skip corners behind the camera instead of hiding the whole box
                                                if sp.X < minX then minX = sp.X end
                                                if sp.X > maxX then maxX = sp.X end
                                                if sp.Y < minY then minY = sp.Y end
                                                if sp.Y > maxY then maxY = sp.Y end
                                            end
                                        end
                                    end
                                end
                                if minX == math.huge then
                                    hide(o)
                                else
                                    local w, h = maxX - minX, maxY - minY
                                    local cx = (minX + maxX) / 2
                                    local tl, trp, bl, brp = Vector2.new(minX, minY), Vector2.new(maxX, minY), Vector2.new(minX, maxY), Vector2.new(maxX, maxY)
                                    setLine(o.bt, tl, trp, col, E.Boxes)
                                    setLine(o.bb, bl, brp, col, E.Boxes)
                                    setLine(o.bl, tl, bl, col, E.Boxes)
                                    setLine(o.br, trp, brp, col, E.Boxes)
                                    if o.name then
                                        o.name.Text = pl.DisplayName .. (E.Dist and ("  [" .. math.floor(dist) .. "]") or "")
                                        o.name.Color = col
                                        o.name.Position = Vector2.new(cx, minY - 16)
                                        o.name.Visible = E.Names
                                    end
                                    if o.tool then
                                        local tool = ch:FindFirstChildOfClass("Tool")
                                        o.tool.Text = tool and tool.Name or ""
                                        o.tool.Position = Vector2.new(cx, maxY + 2)
                                        o.tool.Visible = E.Tool and tool ~= nil
                                    end
                                    local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                    local x = minX - 6
                                    setLine(o.hpBack, Vector2.new(x, maxY + 1), Vector2.new(x, minY - 1), Color3.fromRGB(20, 20, 20), E.Health)
                                    setLine(o.hp, Vector2.new(x, maxY), Vector2.new(x, maxY - h * frac), RED:Lerp(GREEN, frac), E.Health)
                                    setLine(o.tracer, Vector2.new(vp.X / 2, vp.Y), Vector2.new(cx, maxY), col, E.Tracers)
                                end
                            end
                        end
                    end
                end
                for pl in pairs(objs) do if not pl.Parent then kill(pl) end end
            end)
        end
        cleanup()
    end)
    return true
end

local function StopFovDraw()
    local F = State.Features.FovDraw
    F.On = false
    F.Gen += 1
    if F.Cleanup then pcall(F.Cleanup) F.Cleanup = nil end
end

-- FOV CIRCLE: draws the aim lock's FOV circle (size comes from Aim > Targeting) at the screen centre.
local function ToggleFovDraw()
    local F = State.Features.FovDraw
    if F.On then StopFovDraw() return false end
    if not Drawing then Notify("This executor has no Drawing library") return false end
    local okc, circle = pcall(function() return Drawing.new("Circle") end)
    if not okc or not circle then return false end
    F.On = true
    F.Gen += 1
    local gen = F.Gen
    F.Cleanup = function() pcall(function() circle:Remove() end) end
    task.spawn(function()
        while State.Active and F.On and F.Gen == gen do
            RunService.RenderStepped:Wait()
            pcall(function()
                local cam = workspace.CurrentCamera
                if not cam then return end
                local vp = cam.ViewportSize
                circle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
                circle.Radius = math.min(State.Features.LockOn.Fov, math.min(vp.X, vp.Y) * 0.5)
                circle.NumSides = 72
                circle.Thickness = F.Thickness
                circle.Filled = F.Filled
                circle.Color = FOV_COLORS[F.ColorIdx][2]
                circle.Transparency = F.Alpha / 100
                circle.Visible = true
            end)
        end
        pcall(function() circle:Remove() end)
    end)
    return true
end

local function StopTrigger()
    local T = State.Features.Trigger
    T.On = false
    T.Gen += 1
    if T.Holding and mouse1release then pcall(mouse1release) end
    T.Holding = false
end

-- TRIGGER BOT: every frame, cast a ray through your crosshair (or the mouse if it's free). If the first thing
-- it hits is a living ENEMY, wait the reaction delay and click (or hold the button for automatic weapons).
local function ToggleTrigger()
    local T = State.Features.Trigger
    if T.On then StopTrigger() return false end
    T.On = true
    T.Gen += 1
    local gen = T.Gen
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local function release()
        if T.Holding then
            T.Holding = false
            if mouse1release then pcall(mouse1release) end
        end
    end
    local function click()
        if mouse1click then pcall(mouse1click) return end
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            local p = UserInputService:GetMouseLocation()
            vim:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
            vim:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
        end)
    end
    task.spawn(function()
        local seenAt, lastShot = nil, 0
        while State.Active and T.On and T.Gen == gen do
            RunService.Heartbeat:Wait()
            pcall(function()
                -- never fire while the hub window is open (the click would hit your own menu) or while typing
                if State.Visible or UserInputService:GetFocusedTextBox() then seenAt = nil release() return end
                if T.NeedRMB and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then seenAt = nil release() return end
                local cam = workspace.CurrentCamera
                local char = Players.LocalPlayer.Character
                if not (cam and char) then return end
                params.FilterDescendantsInstances = {char}
                local pos
                if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                    local vp = cam.ViewportSize
                    pos = Vector2.new(vp.X / 2, vp.Y / 2)
                else
                    pos = UserInputService:GetMouseLocation()
                end
                local ray = cam:ViewportPointToRay(pos.X, pos.Y)
                local res = workspace:Raycast(ray.Origin, ray.Direction * T.MaxDist, params)
                local good = false
                if res and res.Instance then
                    local model = res.Instance:FindFirstAncestorOfClass("Model")
                    local pl = model and Players:GetPlayerFromCharacter(model)
                    if pl and pl ~= Players.LocalPlayer then
                        local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health > 0 then
                            good = (not T.TeamCheck) or (not LockSameTeam(pl))
                        end
                    end
                end
                if not good then seenAt = nil release() return end
                local now = tick()
                seenAt = seenAt or now
                if now - seenAt < T.Delay / 1000 then return end
                if T.Hold and mouse1press then
                    if not T.Holding then T.Holding = true pcall(mouse1press) end
                elseif now - lastShot >= 1 / math.max(T.Rate, 1) then
                    lastShot = now
                    click()
                end
            end)
        end
        release()
    end)
    return true
end

local function StopVisuals()
    StopVisEsp()
    StopFovDraw()
    StopTrigger()
end

-- ===== PROJECTILE DODGE =====
-- Watches for fast-moving parts (bullets, arrows, thrown objects) that are on course to hit you, works out
-- where each one will pass you, and sidesteps away from that line just before it arrives. A dash or a short
-- blink moves your real character, so everyone sees you dodge. It can't see instant-hit (raycast) weapons,
-- because there is no projectile to watch. Own game / friends only.
local function StopDodge()
    local D = State.Features.Dodge
    D.On = false
    D.Gen += 1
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
    if cam and alive and rhum then cam.CameraSubject = rhum end
    if ghost then pcall(function() ghost:Destroy() end) end
    I.Real, I.Ghost = nil, nil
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
    Notify("Invisible - others can't see you (a see-through copy is you)")

    task.spawn(function()
        while State.Active and I.On and I.Gen == gen do
            task.wait(0.25)
            local cc = lp.Character
            local lost = not real.Parent or rhum.Health <= 0 or not ghost.Parent or gh.Health <= 0 or not ghrp.Parent
            if not lost and cc ~= ghost and cc ~= real and cc ~= nil then lost = true end -- a new character spawned
            if lost then
                if I.Gen == gen then StopInvis() Notify("Invisibility ended") end
                break
            end
            if cc ~= ghost then lp.Character = ghost end
            if cam and cam.CameraSubject ~= gh then cam.CameraSubject = gh end
            if rh.Parent then
                rh.Anchored = true
                local p = ghrp.Position
                rh.CFrame = CFrame.new(p.X, hideY, p.Z) -- keep the hidden body right under the copy
            end
        end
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

local DODGE_LEVELS = {"1 - Real movement", "2 - Noclip + high jump", "3 - All out"}
-- Level 1: ordinary movement only (slide or small hop, stops at walls).  Level 2: also slips through walls for a
-- moment and springs higher than a normal jump.  Level 3: everything at once, bigger and less predictable.
local function DodgeMove(D, char, hrp, hum, v, c, rayParams)
    local lvl = D.Level
    local lat = v:Cross(Vector3.yAxis)
    if lat.Magnitude < 0.01 then lat = hrp.CFrame.RightVector end
    lat = Vector3.new(lat.X, 0, lat.Z).Unit
    local dirv = (c:Dot(lat) > 0) and -lat or lat -- away from where the shot will pass
    local function blocked(d, reach) return workspace:Raycast(hrp.Position, d * reach, rayParams) ~= nil end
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
        local changed = {}
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false table.insert(changed, part) end
        end
        task.delay(secs, function()
            for _, part in ipairs(changed) do if part.Parent then part.CanCollide = true end end
            if hrp.Parent and hrp.Position.Y < start.Y - 6 then hrp.CFrame = CFrame.new(start + Vector3.new(0, 3, 0)) end -- fell out of the map: put me back
        end)
    end

    if lvl == 1 then
        local reach = (D.Mode == "Blink") and D.Dist or 5
        if blocked(dirv, reach) then dirv = (not blocked(-dirv, reach)) and -dirv or nil end
        if not dirv then hum:ChangeState(Enum.HumanoidStateType.Jumping) return end
        if D.Mode == "Blink" then hrp.CFrame = hrp.CFrame + dirv * D.Dist
        else push(Vector3.new(dirv.X * D.Speed, hrp.AssemblyLinearVelocity.Y, dirv.Z * D.Speed), 0.16) end
    elseif lvl == 2 then
        noclip(D.Noclip)
        if blocked(dirv, 5) and not blocked(-dirv, 5) then dirv = -dirv end -- prefer the open side, but walls no longer stop us
        push(Vector3.new(dirv.X * D.Speed * 1.2, D.Jump, dirv.Z * D.Speed * 1.2), 0.2) -- sideways AND up
    else
        noclip(D.Noclip * 1.8)
        local roll = math.random(1, 3)
        if roll == 1 then -- big blink away along the real miss direction (3D), plus a launch
            local away = (c.Magnitude > 0.1) and -c.Unit or dirv
            hrp.CFrame = hrp.CFrame + Vector3.new(away.X, 0, away.Z).Unit * (D.Dist * 1.8)
            push(Vector3.new(0, D.Jump * 1.6, 0), 0.18)
        elseif roll == 2 then -- fast slide through anything, high arc
            push(Vector3.new(dirv.X * D.Speed * 2, D.Jump * 1.3, dirv.Z * D.Speed * 2), 0.25)
        else -- drop and slide: go under or behind where it is flying
            hrp.CFrame = hrp.CFrame + dirv * (D.Dist * 1.2) + Vector3.new(0, 4, 0)
            push(Vector3.new(-dirv.X * D.Speed, D.Jump * 0.7, -dirv.Z * D.Speed), 0.15)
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
    local aimSince = {} -- player -> when they started pointing at me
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
                    local nFast = 0
                    for _, part in ipairs(parts) do
                        local sz = part.Size
                        local big = math.max(sz.X, sz.Y, sz.Z)
                        if big <= D.MaxSize then
                            local model = part:FindFirstAncestorOfClass("Model")
                            if not (model and model:FindFirstChildOfClass("Humanoid")) then -- skip players / NPCs
                                local pos = part.Position
                                local v = part.AssemblyLinearVelocity
                                local prev = last[part]
                                if prev and now - prev.t > 0.001 then
                                    local dv = (pos - prev.pos) / (now - prev.t)
                                    if dv.Magnitude > v.Magnitude then v = dv end
                                end
                                seen[part] = {pos = pos, t = now}
                                if v.Magnitude >= D.MinSpeed then
                                    nFast += 1
                                    local p = pos - hrp.Position
                                    local tc = -p:Dot(v) / v:Dot(v) -- seconds until it is closest to you
                                    if tc > 0 and tc <= D.Horizon then
                                        local c = p + v * tc -- where it passes you, relative to you
                                        if c.Magnitude <= D.HitRadius + big / 2 and (not worstT or tc < worstT) then
                                            worstV, worstT, worstC = v, tc, c
                                        end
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
                        D.Status.Text = ("ON and watching  |  fast parts nearby: %d  |  dodges so far: %d"):format(nFast, D.Count) .. (D.Smart and "  |  smart detect on" or "")
                    end
                    if worstV and now - lastDodge >= D.Cooldown / 1000 then
                        lastDodge = now
                        rayParams.FilterDescendantsInstances = {char}
                        DodgeMove(D, char, hrp, hum, worstV, worstC, rayParams)
                        D.Count += 1
                        if D.Status then D.Status.Text = ("dodged %d  |  last shot %d studs/s, %.2fs away"):format(D.Count, worstV.Magnitude, worstT) end
                    end
                end)
            end
        end
        if D.Status and D.Gen == gen then D.Status.Text = "off" end
    end)
    return true
end

-- TORNADO SPIN: spin your whole character around fast. Your root part's rotation replicates, so
-- everyone sees it. (Turn Fly off - fly's own alignment fights the spin.)
local function ToggleSpin()
    local S = State.Features.Spin
    if S.On then S.On = false S.Gen += 1 Notify("Tornado spin off") return false end
    S.On = true
    S.Gen += 1
    local gen = S.Gen
    local _, _, hum0 = GetChar()
    local oldAuto = true
    if hum0 then oldAuto = hum0.AutoRotate end
    Notify(State.Features.Fly.Enabled and "Tornado spin ON (turn Fly off or it won't spin)" or "Tornado spin ON")
    task.spawn(function()
        while State.Active and S.On and S.Gen == gen do
            RunService.Heartbeat:Wait()
            local _, hrp, hum = GetChar()
            if hrp and hum and hum.Health > 0 and not State.Features.Fly.Enabled then
                hum.AutoRotate = false
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.Speed), 0)
            end
        end
        local _, _, h = GetChar()
        if h and oldAuto ~= nil then pcall(function() h.AutoRotate = oldAuto end) end
    end)
    return true
end
