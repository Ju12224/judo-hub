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
local LockFriendCache = setmetatable({}, {__mode = "k"}) -- weak keys: players who left don't pile up
local function LockIsFriend(pl)
    local c = LockFriendCache[pl]
    if c == nil then
        LockFriendCache[pl] = false -- answer arrives async; treated as "not a friend" until then
        task.spawn(function()
            local ok, r = pcall(function() return Players.LocalPlayer:IsFriendsWith(pl.UserId) end)
            if ok then LockFriendCache[pl] = (r == true) else task.delay(15, function() LockFriendCache[pl] = nil end) end -- network hiccup: ask again in 15s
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
    {name = "name tag", explicit = false, get = function(pl)
        -- Tags in the display name such as "[RED] Sam" or "(BLU) Sam" or "RED | Sam".
        local dn = pl.DisplayName or ""
        local t = dn:match("^%[(.-)%]") or dn:match("^%((.-)%)") or dn:match("^<(.-)>") or dn:match("^(%S+)%s*[|:%-]%s")
        if t and #t > 0 and #t <= 12 then return t:upper() end
    end},
    {name = "body colour", explicit = false, get = function(pl)
        -- Games that tint each side's character a team colour: the torso colour (needs repeats to count).
        local c = pl.Character
        local t = c and (c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"))
        if t and t:IsA("BasePart") then return tostring(t.Color) end
    end},
}

local TEAM_SIG_WEIGHT = {folder = 2, ['colour tag'] = 2, ['spawn point'] = 2, ['name tag'] = 2, ['body colour'] = 0.5} -- everything else weighs 1
-- Res[pl] = {team = true/false/nil, why = "signal: value", conf = 0..1}. Keys/Distinct/Count are kept from the last
-- refresh so LockTeamExplain can show every signal. Last remembers verdicts per UserId for respawns.
local LockTeamCache = {At = 0, Res = {}, Last = {}, Keys = {}, Distinct = {}, Count = {}}
local function LockTeamRefresh()
    if tick() - LockTeamCache.At < 1 then return end
    LockTeamCache.At = tick()
    local lp = Players.LocalPlayer
    local all = Players:GetPlayers()
    local keys, distinct, count = {}, {}, {}
    for si, sig in ipairs(TeamSignals) do
        local set, n, total = {}, 0, 0
        for _, pl in ipairs(all) do
            local ok, k = pcall(sig.get, pl)
            if ok and k ~= nil then
                k = tostring(k)
                keys[pl] = keys[pl] or {}
                keys[pl][si] = k
                total += 1
                if not set[k] then set[k] = true n += 1 end
            end
        end
        distinct[si], count[si] = n, total
    end
    -- A signal only means something if it TELLS PLAYERS APART IN GROUPS. If every player has a different value
    -- (unique avatars, one folder per player, ...) it's noise and would mark everybody as an enemy, so it is ignored.
    local function usable(si, sig)
        local n, total = distinct[si], count[si]
        if n < 2 then return false end
        if total >= 4 and n >= total then return false end -- all unique (4+ players): not a team signal
        if not sig.explicit and total >= 3 and n >= total then return false end -- implicit: needs at least one repeat
        return true
    end
    local res = {}
    for _, pl in ipairs(all) do
        if pl ~= lp then
            local verdict, why, conf
            local agreeW, disW, agreeN, disN = 0, 0, {}, {}
            for si, sig in ipairs(TeamSignals) do
                local mine = keys[lp] and keys[lp][si]
                local theirs = keys[pl] and keys[pl][si]
                if mine and theirs and usable(si, sig) then
                    if sig.explicit then
                        -- explicit signals decide on their own
                        verdict = (mine == theirs)
                        why = sig.name .. ": " .. theirs
                        conf = 0.95
                        break
                    end
                    -- implicit signals vote (weighted); a tie means "can't tell"
                    local w = TEAM_SIG_WEIGHT[sig.name] or 1
                    if mine == theirs then agreeW = agreeW + w agreeN[#agreeN + 1] = sig.name
                    else disW = disW + w disN[#disN + 1] = sig.name end
                end
            end
            if verdict == nil and math.abs(agreeW - disW) >= 1 then -- a lone weak hint (body colour = 0.5) can never decide
                verdict = agreeW > disW
                why = ("vote: %s (%g vs %g)"):format(table.concat(verdict and agreeN or disN, "+"), math.max(agreeW, disW), math.min(agreeW, disW))
                -- confidence: how lopsided the vote is, and how much total evidence there was (1 weak vote = ~0.4)
                local hi, lo = math.max(agreeW, disW), math.min(agreeW, disW)
                conf = math.clamp(0.35 + 0.5 * ((hi - lo) / (hi + lo)) + 0.05 * math.min(hi, 3), 0.3, 0.9)
            end
            res[pl] = {team = verdict, why = why, conf = conf}
        end
    end
    -- Remember verdicts: if someone is dead/respawning and gives no signal right now, keep their last known
    -- side for 3 minutes instead of flipping them to "unknown". Entries older than that are dropped.
    local now = tick()
    for pl, r in pairs(res) do
        if r.team ~= nil then
            LockTeamCache.Last[pl.UserId] = {team = r.team, why = r.why, conf = r.conf, t = now}
        else
            local m = LockTeamCache.Last[pl.UserId]
            if m and now - m.t < 180 then r.team, r.why, r.conf = m.team, "remembered " .. tostring(m.why), (m.conf or 0.5) * 0.7 end
        end
    end
    for uid, m in pairs(LockTeamCache.Last) do if now - m.t >= 180 then LockTeamCache.Last[uid] = nil end end
    LockTeamCache.Res, LockTeamCache.Keys, LockTeamCache.Distinct, LockTeamCache.Count = res, keys, distinct, count
end

-- true = teammate, false = enemy, plus a short reason string, plus a confidence 0..1 (3rd value; old callers ignore it).
-- Late joiners / respawning players with no readable signal fall back to memory, squad, then the UnknownTeam setting.
local function LockTeamInfo(pl)
    local L = State.Features.LockOn
    if pl == Players.LocalPlayer then return true, "you", 1 end
    if L.EnemyMarks[pl.UserId] then return false, "marked enemy by you", 1 end
    if L.TeamMarks[pl.UserId] then return true, "marked teammate by you", 1 end
    -- Learned in-game: whoever just damaged you is an enemy (for 60s), whatever the signals say.
    local hurt = L.Hurt[pl.UserId]
    if L.Learn and hurt and hurt > tick() then return false, "hurt you recently", 0.8 end
    LockTeamRefresh()
    local r = LockTeamCache.Res[pl]
    if r and r.team ~= nil then return r.team, r.why, r.conf or 0.5 end
    -- Optional squad detection: someone who keeps staying close to you for a long time is probably on your side.
    if L.Squad and (L.Near[pl.UserId] or 0) >= 25 then return true, "squad: stays near you", 0.45 end
    return L.UnknownTeam == "team", "no team info", 0.1
end

-- Human-readable breakdown of EVERY signal for one player (for the Team report / debugging). Reads the last refresh.
local function LockTeamExplain(pl)
    LockTeamRefresh()
    local lp = Players.LocalPlayer
    local team, why, conf = LockTeamInfo(pl)
    local lines = {("%s -> %s (%s, confidence %d%%)"):format(pl.DisplayName, team and "TEAM" or "ENEMY", why or "?", math.floor((conf or 0) * 100))}
    local keys = LockTeamCache.Keys
    for si, sig in ipairs(TeamSignals) do
        local mine = keys[lp] and keys[lp][si]
        local theirs = keys[pl] and keys[pl][si]
        if mine or theirs then
            lines[#lines + 1] = ("  %s%s: you=%s them=%s [%d values, %d players]%s"):format(sig.name, sig.explicit and "*" or "", tostring(mine), tostring(theirs),
                LockTeamCache.Distinct[si] or 0, LockTeamCache.Count[si] or 0, (mine and theirs) and (mine == theirs and " SAME" or " DIFFERENT") or "")
        end
    end
    return table.concat(lines, "\n")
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

local LockRayParams = RaycastParams.new() -- reused: allocating one per target per scan is wasted work
LockRayParams.FilterType = Enum.RaycastFilterType.Exclude
LockRayParams.RespectCanCollide = true
local function LockVisible(cam, part, tChar)
    local ignore = {tChar}
    if Players.LocalPlayer.Character then ignore[2] = Players.LocalPlayer.Character end
    LockRayParams.FilterDescendantsInstances = ignore
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, part.Position - origin, LockRayParams) == nil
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

    -- AutoRotate is remembered at the moment we START facing (not at toggle time), so a value left over from
    -- another feature (Tornado spin sets it false) can never be "restored" back as the permanent setting.
    local faced, faceHum, faceOld = false, nil, true
    local function releaseFacing()
        if faced then
            faced = false
            local h = faceHum
            faceHum = nil
            if h and h.Parent and not State.Features.Spin.On then pcall(function() h.AutoRotate = faceOld end) end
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
            if faceHum ~= hum then
                releaseFacing() -- respawned onto a new Humanoid: let go of the old one first
                faceHum, faceOld = hum, hum.AutoRotate
                if faceOld == false then faceOld = true end -- never restore a stuck "false"
            end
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
              -- pcall: one bad frame (player leaving mid-loop, Drawing hiccup) must not kill the tags or skip cleanup
              pcall(function()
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
                                local team, why, conf = LockTeamInfo(pl)
                                d.Color = team and GREEN or RED
                                local warnTxt = ""
                                if not team and LockThreat(pl, cam.CFrame.Position) > 0.85 and (head.Position - cam.CFrame.Position).Magnitude < 250 then warnTxt = "  ! FACING YOU" end
                                local guess = (conf and conf < 0.4) and "?" or "" -- low confidence: shown as a guess
                                d.Text = ("%s [%s%s - %s]%s%s"):format(pl.DisplayName, team and "TEAM" or "ENEMY", guess, why or "?", (L.Target == pl) and "  <<< LOCKED" or "", warnTxt)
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
              end)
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
        if not pl.Parent then advance(1) return end -- they left mid-review: move on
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
            local team, why, conf = LockTeamInfo(pl)
            head.Text = ("[%d/%d]  %s  -  currently %s  (%s, %d%% sure)"):format(idx, #list, pl.DisplayName, team and "SAFE" or "ENEMY", why or "?", math.floor((conf or 0) * 100))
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
