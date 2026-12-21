-- ===== LOCK-ON, TORNADO SPIN, BLACK HOLE =====

-- ===== Round-2 defaults (new settings; every one has a safe default so older saved data still works) =====
do
    local function def(t, k, v) if t[k] == nil then t[k] = v end end
    local L, E, F, T = State.Features.LockOn, State.Features.Esp, State.Features.FovDraw, State.Features.Trigger
    def(L, "Accel", true)          -- bool: use target acceleration in the lead
    def(L, "ProjGravity", 0)       -- 0..1: fraction of workspace gravity that pulls YOUR projectile down (0 = hitscan/straight)
    def(L, "MaxPredict", 1.5)      -- 0.1..3 s: cap on total lead time
    def(L, "SwitchBias", 0.15)     -- 0..0.4: stickiness to the current target (higher = harder to switch away)
    def(L, "MinHold", 0.3)         -- 0..2 s: minimum time on a target before switching to a better one
    def(L, "Retarget", true)       -- bool: while sticky, still switch if another target is clearly better
    def(L, "Humanize", 0)          -- 0..1: human-like aim (softer, ramps in, tiny wobble)
    def(L, "MaxTurn", 0)           -- 0..3000 deg/s: cap on camera turn speed (0 = unlimited)
    def(L, "CoverPenalty", 0.4)    -- 0..2: Smart mode scores targets behind cover worse (only when Wall check is off)
    def(L, "WEasy", 0)             -- 0..1: Smart mode prefers slow/steady targets (easier to hit)
    def(L, "HeadBias", 0)          -- -1..1: Smart mode bonus for aiming at heads
    def(L, "LostGrace", 0.4)       -- 0..2 s: keep aiming where a target was after it ducks out of sight
    def(L, "ReacquireDelay", 0)    -- 0..1 s: pause before locking a new target after losing one
    def(L, "UseProfiles", true)    -- bool: per-weapon tuning from L.Profiles[toolname:lower()]
    def(L, "Profiles", {})         -- table: {BulletSpeed=, Predict=, Smooth=, ProjGravity=, Part=} per held tool name (lowercase)
    def(L, "Acc", Vector3.zero)
    def(L, "AutoPickHurt", false)  -- bool: prefer whoever hurt you most recently (needs "Learn enemies from who hurts me")
    def(L, "HudMax", 6)            -- 3..12: rows in the target list HUD
    def(L, "HudSide", "Right")     -- "Right" | "Left": which screen edge the target list sits on
    def(L, "HudSize", 13)          -- 10..20: text size of the target list
    def(L, "MarkerSecs", 8)        -- 2..30 s: how long last-seen / hit / down markers stay on screen
    def(L, "HudOn", false) def(L, "MarkersOn", false) def(L, "SpectateOn", false) -- runtime state of the client-only extras (do not save)
    def(E, "Perf", "High")         -- "High" | "Balanced" | "Low": how often far players are redrawn
    def(E, "DetailDist", 250)      -- 50..1500: beyond this only box + name are drawn (distance-based detail)
    def(E, "ColorMode", "Team")    -- "Team" | "Health" | "Distance"
    def(E, "CornerBox", false)     -- bool: corner brackets instead of a full box (half the lines)
    def(E, "HpText", false)        -- bool: show health number
    def(E, "VisCheck", false)      -- bool: tint boxes white when the player is in line of sight (throttled raycasts)
    def(E, "ChamsMax", 24)         -- 1..30: Roblox allows ~31 Highlights at once
    def(E, "ArrowRadius", 0.42)    -- 0.25..0.48: off-screen arrow ring size (fraction of screen)
    def(E, "FadeFar", true)        -- bool: far players are drawn fainter
    def(F, "LockColor", true)      -- bool: FOV circle turns yellow while the aim lock holds a target
    def(T, "Jitter", 25)           -- 0..200 ms: random extra reaction time
    def(T, "Burst", 0)             -- 0..20 shots per burst (0 = no burst limit)
    def(T, "BurstPause", 300)      -- 0..2000 ms pause between bursts
    def(T, "HoldBurst", 0)         -- 0..3000 ms: in Hold mode release after this long (0 = continuous)
    def(T, "MinConf", 0.4)         -- 0..0.9: skip targets whose team verdict is a weaker guess than this
    def(T, "HeadOnly", false)      -- bool: only fire when the crosshair is on the head
    -- Per-weapon tuning: hold a tool, tune BulletSpeed / Predict / Smooth / ProjGravity, then call L.SaveProfile().
    -- From then on, whenever that tool is held those values override the global ones. L.ClearProfile() removes it.
    L.SaveProfile = function()
        local ch = Players.LocalPlayer.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not tool then Notify("Hold a tool first to save its aim profile") return false end
        L.Profiles[tool.Name:lower()] = {BulletSpeed = L.BulletSpeed, Predict = L.Predict, Smooth = L.Smooth, ProjGravity = L.ProjGravity}
        L.ForceEval = true
        Notify("Saved aim profile for " .. tool.Name)
        return true
    end
    L.ClearProfile = function()
        local ch = Players.LocalPlayer.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if tool and L.Profiles[tool.Name:lower()] then
            L.Profiles[tool.Name:lower()] = nil
            L.ForceEval = true
            Notify("Cleared aim profile for " .. tool.Name)
            return true
        end
        return false
    end
end

-- Position of a moving target `t` seconds from now (constant acceleration, plus fall if airborne).
local function LockLead(pos, vel, acc, airborne, g, t)
    local p = pos + vel * t + acc * (0.5 * t * t)
    if airborne then p = p - Vector3.new(0, 0.5 * g * t * t, 0) end
    return p
end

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
        for _, ch in ipairs(c:GetChildren()) do
            -- (our own chams are named JudoCham: never read them back as a "team colour")
            if ch:IsA("Highlight") and ch.Name ~= "JudoCham" then return tostring(ch.FillColor) end
        end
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

local TEAM_SIG_WEIGHT = {folder = 2, ['colour tag'] = 2, ['spawn point'] = 2, ['name tag'] = 2, ['body colour'] = 0.5, ['Roblox Team'] = 2, attribute = 2, value = 2} -- everything else weighs 1
-- Explicit signals normally decide alone; if the user's marks prove one wrong often enough its learned weight drops under
-- 1.2 and it becomes an ordinary voter instead. Weights are LEARNED: every time you mark a player by hand, each signal
-- that predicted wrongly loses 25% of its weight and each that was right gains 6% (0.15..3). Saved in judo-teamweights.json.
-- Res[pl] = {team = true/false/nil, why = "signal: value", conf = 0..1}. Keys/Distinct/Count are kept from the last
-- refresh so LockTeamExplain can show every signal. Last remembers verdicts per UserId for respawns.
local LockTeamCache = {At = 0, Fast = 0, N = 0, Res = {}, Last = {}, Keys = {}, Distinct = {}, Count = {}, Usable = {}, W = {}, Right = {}, Wrong = {},
    Marks = nil, Learned = 0, HurtDone = {}, Join = setmetatable({}, {__mode = "k"})}
do
    local C = LockTeamCache
    local FILE = "judo-teamweights.json"
    pcall(function()
        if readfile then
            local d = game:GetService("HttpService"):JSONDecode(readfile(FILE))
            if type(d) == "table" then
                for k, v in pairs(d) do if type(k) == "string" and type(v) == "number" and v == v then C.W[k] = math.clamp(v, 0.15, 3) end end
            end
        end
    end)
    C.SigW = function(name) return C.W[name] or TEAM_SIG_WEIGHT[name] or 1 end
    C.SaveW = function()
        if not writefile then return end
        pcall(function() writefile(FILE, game:GetService("HttpService"):JSONEncode(C.W)) end)
    end
    C.ResetW = function() C.W, C.Right, C.Wrong, C.Learned = {}, {}, {}, 0 C.SaveW() C.At = 0 end
    -- Learn from one ground-truth fact (isTeam). strength 1 = a manual mark, <1 = a weak hint (only penalises). Returns names that were wrong.
    C.Learn = function(pl, isTeam, strength, keys, usableArr)
        local lp = Players.LocalPlayer
        local kl, kp = keys[lp], keys[pl]
        if not (kl and kp) then return nil end
        local bad = {}
        for si, sig in ipairs(TeamSignals) do
            local mine, theirs = kl[si], kp[si]
            if mine and theirs and usableArr[si] then
                local w = C.SigW(sig.name)
                if (mine == theirs) == isTeam then
                    C.Right[sig.name] = (C.Right[sig.name] or 0) + 1
                    if strength >= 1 then w = math.min(3, w * 1.06) end
                else
                    C.Wrong[sig.name] = (C.Wrong[sig.name] or 0) + 1
                    w = math.max(0.15, w * (1 - 0.25 * strength))
                    bad[#bad + 1] = sig.name
                end
                C.W[sig.name] = w
            end
        end
        C.Learned += 1
        return bad
    end
    -- React fast to late joiners and team changes: any such event switches the engine to ~3 refreshes/second for a few seconds.
    local function fast(sec) C.At = 0 C.Fast = math.max(C.Fast, tick() + sec) end
    local function watch(pl, initial)
        C.Join[pl] = initial and 0 or tick()
        if not initial then fast(5) end
        table.insert(State.Connections, pl.CharacterAdded:Connect(function() C.Join[pl] = tick() fast(4) end))
        table.insert(State.Connections, pl:GetPropertyChangedSignal("Team"):Connect(function() fast(3) end))
    end
    for _, pl in ipairs(Players:GetPlayers()) do watch(pl, true) end
    table.insert(State.Connections, Players.PlayerAdded:Connect(function(pl) watch(pl, false) end))
    table.insert(State.Connections, Players.PlayerRemoving:Connect(function() fast(2) end))
end

local function LockTeamRefresh()
    local C = LockTeamCache
    local now0 = tick()
    if now0 - C.At < (now0 < C.Fast and 0.3 or 1) then return end
    C.At = now0
    local L = State.Features.LockOn
    local lp = Players.LocalPlayer
    local all = Players:GetPlayers()
    if #all ~= C.N then
        if C.N ~= 0 then C.Fast = math.max(C.Fast, now0 + 3) end
        C.N = #all
    end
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
    local usableArr = {}
    for si, sig in ipairs(TeamSignals) do
        local n, total = distinct[si], count[si]
        local ok = n >= 2
        if ok and total >= 4 and n >= total then ok = false end -- all unique (4+ players): not a team signal
        if ok and not sig.explicit and total >= 3 and n >= total then ok = false end -- implicit: needs at least one repeat
        usableArr[si] = ok
    end
    -- LEARN from marks: a mark that is new or changed since the last refresh tells us who was right. (Not on the very first
    -- refresh = marks loaded from disk, and not when 4+ changed at once = "mark everyone nearby" bulk guesses.)
    do
        local snap, fresh = {}, {}
        for uid in pairs(L.TeamMarks) do snap[uid] = "t" end
        for uid in pairs(L.EnemyMarks) do snap[uid] = "e" end
        local prev = C.Marks
        C.Marks = snap
        if prev then
            for uid, v in pairs(snap) do if prev[uid] ~= v then fresh[#fresh + 1] = uid end end
            if #fresh >= 1 and #fresh <= 3 then
                local names, any = {}, false
                for _, uid in ipairs(fresh) do
                    local pl = Players:GetPlayerByUserId(uid)
                    if pl and pl ~= lp then
                        local bad = C.Learn(pl, snap[uid] == "t", 1, keys, usableArr)
                        if bad then for _, b in ipairs(bad) do names[b] = true end any = true end
                    end
                end
                if any then
                    C.SaveW()
                    local list = {}
                    for b in pairs(names) do list[#list + 1] = b end
                    table.sort(list)
                    if #list > 0 then Notify("Team engine learned from your mark: trusts " .. table.concat(list, ", ") .. " less") end
                end
            end
        end
        -- Weak hint: someone who just hurt you is (probably) an enemy, so signals that called them a teammate lose a little trust (once per hit window).
        for uid, exp in pairs(L.Hurt) do
            if type(exp) == "number" and exp > now0 and (C.HurtDone[uid] or 0) < now0 and not L.TeamMarks[uid] and not L.EnemyMarks[uid] then
                C.HurtDone[uid] = exp
                local pl = Players:GetPlayerByUserId(uid)
                if pl and pl ~= lp then C.Learn(pl, false, 0.3, keys, usableArr) end
            end
        end
    end
    local res = {}
    for _, pl in ipairs(all) do
        if pl ~= lp then
            local verdict, why, conf
            local agreeW, disW, agreeN, disN = 0, 0, {}, {}
            for si, sig in ipairs(TeamSignals) do
                local mine = keys[lp] and keys[lp][si]
                local theirs = keys[pl] and keys[pl][si]
                if mine and theirs and usableArr[si] then
                    local w = C.SigW(sig.name)
                    if sig.explicit and w >= 1.2 then
                        -- a trusted explicit signal decides on its own
                        verdict = (mine == theirs)
                        why = sig.name .. ": " .. theirs .. (verdict and " (same as you)" or (" (you: " .. mine .. ")"))
                        conf = (w >= 1.8) and 0.95 or 0.8
                        break
                    end
                    -- implicit signals (and explicit ones you proved unreliable) vote, weighted; a tie means "can't tell"
                    if mine == theirs then agreeW = agreeW + w agreeN[#agreeN + 1] = sig.name
                    else disW = disW + w disN[#disN + 1] = sig.name end
                end
            end
            if verdict == nil and math.abs(agreeW - disW) >= 1 then -- a lone weak hint (body colour = 0.5) can never decide
                verdict = agreeW > disW
                local hi, lo = math.max(agreeW, disW), math.min(agreeW, disW)
                why = ("vote: %s say %s (%.1f vs %.1f)"):format(table.concat(verdict and agreeN or disN, "+"), verdict and "team" or "enemy", hi, lo)
                -- confidence: how lopsided the vote is, and how much total evidence there was (1 weak vote = ~0.4)
                conf = math.clamp(0.35 + 0.5 * ((hi - lo) / (hi + lo)) + 0.05 * math.min(hi, 3), 0.3, 0.9)
            end
            if verdict == nil then
                local j = C.Join[pl]
                if j and now0 - j < 8 then C.Fast = math.max(C.Fast, now0 + 0.5) end -- newcomer still loading in: keep polling quickly
            end
            res[pl] = {team = verdict, why = why, conf = conf}
        end
    end
    -- Remember verdicts: if someone is dead/respawning and gives no signal right now, keep their last known
    -- side for 3 minutes instead of flipping them to "unknown". Entries older than that are dropped.
    local now = tick()
    for pl, r in pairs(res) do
        if r.team ~= nil then
            C.Last[pl.UserId] = {team = r.team, why = r.why, conf = r.conf, t = now}
        else
            local m = C.Last[pl.UserId]
            if m and now - m.t < 180 then r.team, r.why, r.conf = m.team, "remembered " .. tostring(m.why), (m.conf or 0.5) * 0.7 end
        end
    end
    for uid, m in pairs(C.Last) do if now - m.t >= 180 then C.Last[uid] = nil end end
    C.Res, C.Keys, C.Distinct, C.Count, C.Usable = res, keys, distinct, count, usableArr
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
            lines[#lines + 1] = ("  %s%s: you=%s them=%s [%d values, %d players]%s%s  trust %.2f (%d right / %d wrong)"):format(sig.name, sig.explicit and "*" or "", tostring(mine), tostring(theirs),
                LockTeamCache.Distinct[si] or 0, LockTeamCache.Count[si] or 0, (mine and theirs) and (mine == theirs and " SAME" or " DIFFERENT") or "",
                LockTeamCache.Usable[si] and "" or " (ignored: does not split players into groups)", LockTeamCache.SigW(sig.name), LockTeamCache.Right[sig.name] or 0, LockTeamCache.Wrong[sig.name] or 0)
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
    local which = (L.Prof and L.Prof.Part) or L.Part -- per-weapon profile can force a part
    if which == "Head" then return {head} end
    if which == "Torso" then return {torso} end
    local out = {}
    if head then out[#out + 1] = head end
    if torso then out[#out + 1] = torso end
    return out
end

local LockRayParams = RaycastParams.new() -- reused: allocating one per target per scan is wasted work
LockRayParams.FilterType = Enum.RaycastFilterType.Exclude
LockRayParams.RespectCanCollide = true
local LockVisible
do
    local ign = {} -- reused filter list: no table allocated per raycast
    LockVisible = function(cam, part, tChar)
        ign[1] = tChar
        ign[2] = Players.LocalPlayer.Character
        LockRayParams.FilterDescendantsInstances = ign
        local origin = cam.CFrame.Position
        return workspace:Raycast(origin, part.Position - origin, LockRayParams) == nil
    end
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
    local nowT, hurtPick = tick(), L.AutoPickHurt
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
                                if (not L.Wall) and L.CoverPenalty > 0 and not LockVisible(cam, part, tChar) then score = score + L.CoverPenalty end -- behind cover = worse target
                                if L.WEasy > 0 then
                                    local r = tChar:FindFirstChild("HumanoidRootPart")
                                    if r then score = score + L.WEasy * math.clamp(r.AssemblyLinearVelocity.Magnitude / 40, 0, 1) end
                                end
                                if L.HeadBias ~= 0 and part.Name == "Head" then score = score - L.HeadBias * 0.2 end
                                if pl == L.Target then score = score - L.SwitchBias end -- hysteresis: don't flip-flop between two close targets
                            else
                                if L.Mode == "Crosshair" then score = sd
                                elseif L.Mode == "Health" then score = tHum.Health
                                else score = dist end
                                if pl == L.Target then score = score * (1 - math.min(L.SwitchBias * 1.6, 0.6)) end
                            end
                            if hurtPick then
                                -- "revenge" priority: whoever hurt you most recently (Hurt expiry = hit time + 60s) is a better target
                                local ht = L.Hurt[pl.UserId]
                                if ht and ht > nowT then
                                    local rec = math.clamp((ht - nowT) / 60, 0, 1)
                                    if L.Mode == "Smart" then score = score - 0.8 * rec else score = score * (1 - 0.5 * rec) end
                                end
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
    L.Target, L.AimPart, L.Prof, L.NextAcquire, L.VelTarget = nil, nil, nil, nil, nil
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
            if L.PingComp and now - (L.PingAt or 0) >= 1 then L.PingAt = now L.Ping = LockPing() end -- ping barely changes: ask once a second
            -- Per-weapon tuning: the tool you hold selects a saved profile (see L.SaveProfile).
            if L.UseProfiles then
                local mc = Players.LocalPlayer.Character
                local tool = mc and mc:FindFirstChildOfClass("Tool")
                L.ToolName = tool and tool.Name or nil
                L.Prof = tool and L.Profiles[tool.Name:lower()] or nil
            else
                L.Prof, L.ToolName = nil, nil
            end
            local keepPart = L.Sticky and L.Target and LockKeep(L, cam, L.Target)
            -- Sticky, but still allowed to jump to a clearly better target (hysteresis lives in the scoring), after MinHold.
            local wantPick = not keepPart
            if keepPart and L.Retarget and not L.Pinned and now - (L.PickAt or 0) >= 0.5 and now - (L.AcquiredAt or 0) >= L.MinHold then wantPick = true end
            if not wantPick then
                L.AimPart = keepPart
                L.Lost = nil
            elseif (not keepPart) and now < (L.NextAcquire or 0) then
                L.Target, L.AimPart = nil, nil -- reacquire delay: human-like pause after losing someone
            else
                L.PickAt = now
                local old, oldPart = L.Target, L.AimPart
                local pl, pt = LockPick(L, cam)
                if keepPart then
                    if not pl then pl, pt = old, keepPart end
                    L.Lost = nil
                elseif not pl and old and oldPart and oldPart.Parent and L.Sticky then
                    -- target ducked behind something for a moment: keep aiming where they were for LostGrace seconds
                    L.Lost = L.Lost or now
                    if now - L.Lost < L.LostGrace then pl, pt = old, oldPart end
                else
                    L.Lost = nil
                end
                if pl ~= old then
                    L.AcquiredAt = now
                    if old and not pl then L.NextAcquire = now + L.ReacquireDelay end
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
        local tChar = target.Character
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if not (tHum and tHum.Health > 0) then
            L.Target, L.AimPart = nil, nil
            L.NextAcquire = tick() + L.ReacquireDelay
            hideAll() releaseFacing() return
        end

        local frameNow = tick()
        local dt = math.min(frameNow - (L.LastFrame or frameNow), 0.1)
        L.LastFrame = frameNow
        -- Target motion is measured on the ROOT part (the aim part swings with animations and would fake a velocity).
        -- A fast (tau 0.08s) and a slow (tau 0.35s) velocity are kept; their difference gives acceleration:
        -- for constant acceleration a, fast lags the real speed by a*0.08 and slow by a*0.35, so a = (fast-slow)/0.27.
        local trk = (tChar and tChar:FindFirstChild("HumanoidRootPart")) or part
        local trkPos = trk.Position
        if L.VelTarget ~= target then L.VelTarget = target L.Vel = Vector3.zero L.VelSlow = Vector3.zero L.Acc = Vector3.zero L.LastAimPos = nil end
        if L.LastAimPos and dt > 0.0005 then
            local raw = (trkPos - L.LastAimPos) / dt
            if raw.Magnitude < 250 then -- ignore teleports/respawns
                L.Vel = L.Vel:Lerp(raw, 1 - math.exp(-dt / 0.08))
                L.VelSlow = (L.VelSlow or Vector3.zero):Lerp(raw, 1 - math.exp(-dt / 0.35))
                local a = (L.Vel - L.VelSlow) / 0.27
                a = Vector3.new(a.X, 0, a.Z) -- vertical motion is handled by gravity below
                if a.Magnitude > 60 then a = a.Unit * 60 end
                L.Acc = L.Acc:Lerp(a, 1 - math.exp(-dt / 0.15))
            else
                L.Vel, L.VelSlow, L.Acc = Vector3.zero, Vector3.zero, Vector3.zero
            end
        end
        L.LastAimPos = trkPos
        local off = part.Position - trkPos
        local P = L.Prof -- per-weapon profile (may be nil)
        local predict = (P and P.Predict) or L.Predict
        local bs = (P and P.BulletSpeed) or L.BulletSpeed
        local g = workspace.Gravity
        local pg = ((P and P.ProjGravity) or L.ProjGravity) * g
        local camPos = cam.CFrame.Position
        local vel = L.Vel
        local acc = L.Accel and L.Acc or Vector3.zero
        local airborne = tHum.FloorMaterial == Enum.Material.Air
        local maxT = L.MaxPredict
        -- Lead = fixed delay (your setting + half ping) + projectile flight time, solved by 3 refinements
        -- because the flight time itself depends on where the target will be.
        local aim = part.Position
        local flight = 0
        if predict > 0 or bs > 0 then
            local t0 = predict
            if predict > 0 and L.PingComp then t0 = t0 + L.Ping / 2 end
            local p = trkPos + off
            if bs > 0 then
                for _ = 1, 3 do
                    flight = (LockLead(trkPos, vel, acc, airborne, g, math.min(t0 + flight, maxT)) + off - camPos).Magnitude / bs
                end
            end
            local t = math.min(t0 + flight, maxT)
            if t > 0 then aim = LockLead(trkPos, vel, acc, airborne, g, t) + off else aim = p end
        end
        if pg > 0 and flight > 0 then aim = aim + Vector3.new(0, 0.5 * pg * flight * flight, 0) end -- aim above: the shot will drop
        local hum_ = L.Humanize
        if hum_ > 0 then
            -- tiny slow wobble (about 0.6 stud at 100 studs at full strength), never random-jumpy
            local rel = cam.CFrame
            local dd = math.clamp((aim - camPos).Magnitude, 10, 300)
            local k = hum_ * 0.006 * dd
            aim = aim + rel.RightVector * (math.sin(frameNow * 2.3) * k) + rel.UpVector * (math.sin(frameNow * 3.1 + 1.7) * k)
        end
        local aimV = aim - camPos
        if L.Cam and aimV.Magnitude > 0.05 and aimV.X == aimV.X and aimV.Y == aimV.Y and aimV.Z == aimV.Z and math.abs(aimV.Unit.Y) < 0.9995 then -- (skips NaN and straight up/down, where lookAt is degenerate)
            local want = CFrame.lookAt(camPos, aim)
            local s = L.Smooth
            if (P and P.Smooth) then s = P.Smooth end
            if hum_ > 0 then s = math.min(s, 0.95 - 0.6 * hum_) end
            local alpha = 1
            if s < 0.99 then
                -- frame-rate independent smoothing: same feel at 30 or 240 fps
                alpha = 1 - (1 - math.clamp(s, 0.02, 0.99)) ^ (dt * 60)
            end
            if hum_ > 0 then alpha = alpha * math.clamp((frameNow - (L.AcquiredAt or 0)) / (0.05 + 0.3 * hum_), 0.05, 1) end -- ease in after acquiring
            if L.MaxTurn > 0 and dt > 0 then
                local ang = math.acos(math.clamp(cam.CFrame.LookVector:Dot(want.LookVector), -1, 1))
                if ang > 1e-4 then alpha = math.min(alpha, math.rad(L.MaxTurn) * dt / ang) end
            end
            if alpha >= 0.999 then cam.CFrame = want else cam.CFrame = cam.CFrame:Lerp(want, alpha) end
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
            if frameNow - (L.LabelAt or 0) >= 0.1 or L.LabelFor ~= target then -- text only changes 10x/s: no string built every frame
                L.LabelAt, L.LabelFor = frameNow, target
                L.LabelTxt = ("%s  %d studs  HP %d"):format(target.DisplayName, hrp and math.floor((hrp.Position - part.Position).Magnitude) or 0, math.floor(tHum.Health))
            end
            label.Text = L.LabelTxt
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
    local labels, lastTxt, lastCol = {}, {}, {} -- lastTxt/lastCol: only write a Drawing property when it changed
    local function kill(pl)
        local d = labels[pl]
        if d then pcall(function() d:Remove() end) labels[pl] = nil lastTxt[pl] = nil lastCol[pl] = nil end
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
                                local colNow = team and GREEN or RED
                                if lastCol[pl] ~= colNow then lastCol[pl] = colNow d.Color = colNow end
                                local warnTxt = ""
                                if not team and LockThreat(pl, cam.CFrame.Position) > 0.85 and (head.Position - cam.CFrame.Position).Magnitude < 250 then warnTxt = "  ! FACING YOU" end
                                local guess = (conf and conf < 0.4) and "?" or "" -- low confidence: shown as a guess
                                local txtNow = ("%s [%s%s - %s]%s%s"):format(pl.DisplayName, team and "TEAM" or "ENEMY", guess, why or "?", (L.Target == pl) and "  <<< LOCKED" or "", warnTxt)
                                if lastTxt[pl] ~= txtNow then lastTxt[pl] = txtNow d.Text = txtNow end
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
    local slots, chams, pool = {}, {}, {} -- slots[player] = drawing set; pool = spare sets (Drawing objects are reused, not recreated)
    local holder
    pcall(function() holder = (gethui and gethui()) or game:GetService("CoreGui") end)
    local GREEN, RED, YELLOW = Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 220, 60)
    local BLUE, GREY, DARK, ORANGE = Color3.fromRGB(80, 160, 255), Color3.fromRGB(120, 120, 130), Color3.fromRGB(20, 20, 20), Color3.fromRGB(255, 170, 70)
    local TOPOFF, BOTOFF = Vector3.new(0, 2.8, 0), Vector3.new(0, -3.1, 0)
    local BK = {"b1", "b2", "b3", "b4", "b5", "b6", "b7", "b8"}
    local chamsUsed = 0
    local errs = 0
    local order, orderAt = {}, 0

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
    local function newSlot()
        local d = {}
        for i = 1, 8 do d[BK[i]] = line(1.5) end -- box: 4 lines, or 8 corner segments
        d.name = mk("Text", {Size = 13, Center = true, Outline = true, Transparency = 1, Visible = false})
        d.tool = mk("Text", {Size = 12, Center = true, Outline = true, Transparency = 1, Visible = false})
        d.hpBack = line(4)
        d.hp = line(2)
        d.tracer = line(1)
        d.arrow = mk("Triangle", {Filled = true, Thickness = 1, Transparency = 1, Visible = false})
        if d.hpBack then d.hpBack.Color = DARK end
        return {d = d, c = {}, n = math.random(0, 7), mode = nil, vis = true, visAt = 0}
    end
    -- Only writes a Drawing property when its value really changed (each write crosses into the executor).
    local function put(s, key, prop, val)
        local d = s.d[key]
        if not d then return end
        local ck = s.c[key]
        if not ck then ck = {} s.c[key] = ck end
        if ck[prop] ~= val then
            ck[prop] = val
            d[prop] = val
        end
    end
    local function hideSlot(s) for k in pairs(s.d) do put(s, k, "Visible", false) end end
    local function removeSlot(s) for _, d in pairs(s.d) do pcall(function() d:Remove() end) end end
    local function getSlot(pl)
        local s = table.remove(pool) or newSlot()
        slots[pl] = s
        return s
    end
    local function seg(s, i, a, b, col, tr)
        local k = BK[i]
        put(s, k, "From", a) put(s, k, "To", b) put(s, k, "Color", col) put(s, k, "Transparency", tr) put(s, k, "Visible", true)
    end
    local function setCham(pl, ch, col, vis)
        local h = chams[pl]
        if not vis then if h and h.Enabled then h.Enabled = false end return end -- client-only Highlight: only you see it
        if not h or not h.Parent or h.Adornee ~= ch then
            if h then pcall(function() h:Destroy() end) end
            local ok, hl = pcall(function()
                local x = Instance.new("Highlight")
                x.Name = "JudoCham"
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
        if h then
            if h.FillColor ~= col then h.FillColor = col h.OutlineColor = col end
            if not h.Enabled then h.Enabled = true end
        end
    end
    local function kill(pl)
        local s = slots[pl]
        if s then
            slots[pl] = nil
            hideSlot(s) s.mode = nil
            if #pool < 24 then pool[#pool + 1] = s else removeSlot(s) end
        end
        local h = chams[pl]
        if h then pcall(function() h:Destroy() end) chams[pl] = nil end
    end
    local function cleanup()
        for pl in pairs(slots) do kill(pl) end
        for pl in pairs(chams) do kill(pl) end
        for _, s in ipairs(pool) do removeSlot(s) end
        pool = {}
    end
    E.Cleanup = cleanup

    -- One player, one frame. Called under pcall so a bad player can't stop the others.
    local function update(pl, cam, vp, camCF, lockTarget)
        local ch = pl.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        local s = slots[pl]
        local dist = root and (root.Position - camCF.Position).Magnitude or math.huge
        local team, why, conf = LockTeamInfo(pl)
        if not (hum and root and hum.Health > 0) or dist > E.MaxDist or (E.EnemiesOnly and team) then
            if s and s.mode then hideSlot(s) s.mode = nil end
            setCham(pl, ch, RED, false)
            return
        end
        s = s or getSlot(pl)
        local locked = (lockTarget == pl)
        local teamCol = locked and YELLOW or (team and GREEN or RED)
        -- Chams are counted every frame (players are visited nearest-first, so the cap keeps the closest ones).
        if E.Chams and chamsUsed < E.ChamsMax then
            chamsUsed += 1
            setCham(pl, ch, teamCol, true)
        else
            setCham(pl, ch, teamCol, false)
        end
        -- Performance mode: far players are redrawn less often (and every player is staggered across frames).
        local perf, interval = E.Perf, 1
        if perf == "Balanced" then interval = (dist < 150) and 1 or 2
        elseif perf == "Low" then interval = (dist < 80) and 2 or 4 end
        s.n += 1
        if interval > 1 and s.n % interval ~= 0 then return end

        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        local col = teamCol
        if not locked then
            if E.ColorMode == "Health" then col = RED:Lerp(GREEN, frac)
            elseif E.ColorMode == "Distance" then col = RED:Lerp(BLUE, math.clamp(dist / math.max(E.MaxDist, 1), 0, 1)) end
        end
        local tr = E.FadeFar and math.clamp(1 - 0.55 * dist / math.max(E.MaxDist, 1), 0.4, 1) or 1

        -- Box from just two projected points (head-top / feet) instead of eight corners.
        local rp = root.Position
        local top = cam:WorldToViewportPoint(rp + TOPOFF)
        local bot = cam:WorldToViewportPoint(rp + BOTOFF)
        local cx, cy = (top.X + bot.X) / 2, (top.Y + bot.Y) / 2
        local front = top.Z > 0 and bot.Z > 0
        if not (front and cx >= 0 and cx <= vp.X and cy >= 0 and cy <= vp.Y) then
            -- off-screen (including behind you): edge arrow pointing their way, nothing else
            if s.mode ~= "arrow" then hideSlot(s) s.mode = "arrow" end
            if E.Arrows and s.d.arrow then
                local dir
                if front then
                    dir = Vector2.new(cx - vp.X / 2, cy - vp.Y / 2)
                else
                    local rel = camCF:PointToObjectSpace(rp)
                    dir = Vector2.new(rel.X, rel.Z)
                end
                dir = (dir.Magnitude > 0.01) and dir.Unit or Vector2.new(0, 1)
                local R = math.clamp(E.ArrowRadius, 0.2, 0.49)
                local pos = Vector2.new(vp.X / 2 + dir.X * vp.X * R, vp.Y / 2 + dir.Y * vp.Y * R)
                local sz = math.clamp(16 - dist / 120, 8, 16) -- nearer = bigger arrow
                local perp = Vector2.new(-dir.Y, dir.X)
                put(s, "arrow", "PointA", pos + dir * sz)
                put(s, "arrow", "PointB", pos - dir * sz * 0.6 + perp * sz * 0.6)
                put(s, "arrow", "PointC", pos - dir * sz * 0.6 - perp * sz * 0.6)
                put(s, "arrow", "Color", col)
                put(s, "arrow", "Transparency", tr)
                put(s, "arrow", "Visible", true)
            else
                put(s, "arrow", "Visible", false)
            end
            return
        end

        if s.mode ~= "box" then hideSlot(s) s.mode = "box" end
        local minY, maxY = math.min(top.Y, bot.Y), math.max(top.Y, bot.Y)
        local h = maxY - minY
        local w = h * 0.62
        local minX, maxX = cx - w / 2, cx + w / 2
        local near = dist <= E.DetailDist -- beyond this: box + name only
        local boxCol = col
        if E.VisCheck and near then
            -- line-of-sight tint (raycast at most 4x a second per player): dim = behind cover
            local now = tick()
            if now - s.visAt >= 0.25 then
                s.visAt = now + math.random() * 0.05
                s.vis = LockVisible(cam, root, ch)
            end
            if not s.vis then boxCol = col:Lerp(GREY, 0.55) end
        end
        if E.Boxes then
            local tl, trp, bl, brp = Vector2.new(minX, minY), Vector2.new(maxX, minY), Vector2.new(minX, maxY), Vector2.new(maxX, maxY)
            if E.CornerBox then
                local cl = math.clamp(math.min(w, h) * 0.3, 3, 40)
                local ex, ey = Vector2.new(cl, 0), Vector2.new(0, cl)
                seg(s, 1, tl, tl + ex, boxCol, tr) seg(s, 2, tl, tl + ey, boxCol, tr)
                seg(s, 3, trp, trp - ex, boxCol, tr) seg(s, 4, trp, trp + ey, boxCol, tr)
                seg(s, 5, bl, bl + ex, boxCol, tr) seg(s, 6, bl, bl - ey, boxCol, tr)
                seg(s, 7, brp, brp - ex, boxCol, tr) seg(s, 8, brp, brp - ey, boxCol, tr)
            else
                seg(s, 1, tl, trp, boxCol, tr) seg(s, 2, bl, brp, boxCol, tr)
                seg(s, 3, tl, bl, boxCol, tr) seg(s, 4, trp, brp, boxCol, tr)
                for i = 5, 8 do put(s, BK[i], "Visible", false) end
            end
        else
            for i = 1, 8 do put(s, BK[i], "Visible", false) end
        end
        if E.Names then
            local txt = pl.DisplayName
            if E.Dist then txt = txt .. "  [" .. math.floor(dist) .. "]" end
            if E.HpText then txt = txt .. "  " .. math.floor(hum.Health) .. "hp" end
            if conf and conf < 0.4 and why ~= "no team info" then txt = txt .. " ?" end -- weak team guess
            put(s, "name", "Text", txt)
            put(s, "name", "Color", teamCol) -- name colour always shows team side
            put(s, "name", "Position", Vector2.new(cx, minY - 16))
            put(s, "name", "Transparency", tr)
            put(s, "name", "Visible", true)
        else
            put(s, "name", "Visible", false)
        end
        local tool = (E.Tool and near) and ch:FindFirstChildOfClass("Tool") or nil
        if tool then
            put(s, "tool", "Text", tool.Name)
            put(s, "tool", "Color", team and GREY or ORANGE) -- armed enemy stands out
            put(s, "tool", "Position", Vector2.new(cx, maxY + 2))
            put(s, "tool", "Transparency", tr)
            put(s, "tool", "Visible", true)
        else
            put(s, "tool", "Visible", false)
        end
        if E.Health and near then
            local x = minX - 5
            put(s, "hpBack", "From", Vector2.new(x, maxY + 1)) put(s, "hpBack", "To", Vector2.new(x, minY - 1)) put(s, "hpBack", "Visible", true)
            put(s, "hp", "From", Vector2.new(x, maxY)) put(s, "hp", "To", Vector2.new(x, maxY - h * frac))
            put(s, "hp", "Color", RED:Lerp(GREEN, frac)) put(s, "hp", "Visible", true)
        else
            put(s, "hpBack", "Visible", false) put(s, "hp", "Visible", false)
        end
        if E.Tracers then
            put(s, "tracer", "From", Vector2.new(vp.X / 2, vp.Y)) put(s, "tracer", "To", Vector2.new(cx, maxY))
            put(s, "tracer", "Color", boxCol) put(s, "tracer", "Transparency", tr) put(s, "tracer", "Visible", true)
        else
            put(s, "tracer", "Visible", false)
        end
    end

    task.spawn(function()
        while State.Active and E.On and E.Gen == gen do
            RunService.RenderStepped:Wait()
            local cam = workspace.CurrentCamera
            if cam then
                local vp, camCF = cam.ViewportSize, cam.CFrame
                local lockTarget = State.Features.LockOn.Target
                chamsUsed = 0
                local me = Players.LocalPlayer
                local okL, list = pcall(Players.GetPlayers, Players)
                if okL then
                    -- nearest-first visiting order, rebuilt twice a second (not every frame) so the chams cap favours close players
                    local tnow = tick()
                    if tnow - orderAt > 0.5 or #order ~= #list - 1 then
                        orderAt = tnow
                        local dmap = {}
                        order = {}
                        for _, pl in ipairs(list) do
                            if pl ~= me then
                                local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                                dmap[pl] = r and (r.Position - camCF.Position).Magnitude or 1e9
                                order[#order + 1] = pl
                            end
                        end
                        table.sort(order, function(a, b) return dmap[a] < dmap[b] end)
                    end
                    for _, pl in ipairs(order) do
                        if pl ~= me then
                            local ok, err = pcall(update, pl, cam, vp, camCF, lockTarget)
                            if not ok then
                                errs += 1
                                if errs <= 3 then warn("[Judo Hub] ESP hiccup: " .. tostring(err)) end
                            end
                        end
                    end
                end
                for pl in pairs(slots) do if not pl.Parent then kill(pl) end end
                for pl in pairs(chams) do if not pl.Parent then kill(pl) end end
            end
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
    local LOCKED = Color3.fromRGB(255, 220, 60)
    pcall(function() circle.NumSides = 72 end)
    -- Drawing writes cross into the executor, so only changed properties are written (client-only visual).
    local last = {}
    local function put(prop, v)
        if last[prop] ~= v then last[prop] = v circle[prop] = v end
    end
    local function frame()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local vp = cam.ViewportSize
        local entry = FOV_COLORS[F.ColorIdx] or FOV_COLORS[1]
        local col = entry[2]
        if F.LockColor and State.Features.LockOn.On and State.Features.LockOn.Target then col = LOCKED end -- lock holds someone
        put("Position", Vector2.new(vp.X / 2, vp.Y / 2))
        put("Radius", math.min(State.Features.LockOn.Fov, math.min(vp.X, vp.Y) * 0.5))
        put("Thickness", F.Thickness)
        put("Filled", F.Filled)
        put("Color", col)
        put("Transparency", F.Alpha / 100)
        put("Visible", true)
    end
    task.spawn(function()
        while State.Active and F.On and F.Gen == gen do
            RunService.RenderStepped:Wait()
            pcall(frame)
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
-- it hits is a living ENEMY, wait the reaction delay (+ a little random jitter) and click, or hold the button for
-- automatic weapons. Safety: it never fires when the first thing hit is a teammate (so a teammate standing in the
-- line of fire blocks the shot), when the team verdict is only a weak guess, while the hub is open, while you
-- type, or while you are dead. Bursts and head-only are optional. Clicks are real input - the game sees them.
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
    -- Is this player a safe-to-shoot enemy? Marked/verified enemies pass; teammates and weak guesses don't.
    local function isEnemy(pl)
        if not T.TeamCheck then return true end
        local team, why, conf = LockTeamInfo(pl)
        if team then return false end
        if (conf or 0) < T.MinConf and why ~= "no team info" then return false end -- unsure: don't risk a teammate
        return true
    end
    task.spawn(function()
        local seenAt, seenPl, wait = nil, nil, 0
        local lastShot, shots, pauseUntil, holdStart = 0, 0, 0, 0
        while State.Active and T.On and T.Gen == gen do
            RunService.Heartbeat:Wait()
            pcall(function()
                local function reset() seenAt, seenPl = nil, nil shots = 0 release() end
                -- never fire while the hub window is open (the click would hit your own menu) or while typing
                if State.Visible or UserInputService:GetFocusedTextBox() then reset() return end
                if T.NeedRMB and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then reset() return end
                local cam = workspace.CurrentCamera
                local char = Players.LocalPlayer.Character
                if not (cam and char) then return end
                local myHum = char:FindFirstChildOfClass("Humanoid")
                if not (myHum and myHum.Health > 0) then reset() return end -- dead: never click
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
                local good, hitPl = false, nil
                if res and res.Instance then
                    -- walk up through nested Models (armour, rigs) until one is a player character
                    local model = res.Instance:FindFirstAncestorOfClass("Model")
                    local pl = model and Players:GetPlayerFromCharacter(model)
                    while model and not pl do
                        model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
                        pl = model and Players:GetPlayerFromCharacter(model)
                    end
                    if pl and pl ~= Players.LocalPlayer then
                        local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health > 0 and isEnemy(pl) and ((not T.HeadOnly) or res.Instance.Name == "Head") then
                            good, hitPl = true, pl
                        end
                    end
                end
                if not good then
                    seenAt, seenPl = nil, nil
                    release()
                    return
                end
                local now = tick()
                if seenPl ~= hitPl or not seenAt then
                    -- new target under the crosshair: restart the reaction timer with a fresh random jitter
                    seenAt, seenPl = now, hitPl
                    wait = (T.Delay + math.random() * T.Jitter) / 1000
                    shots = 0
                end
                if now - seenAt < wait or now < pauseUntil then
                    if T.Holding and now < pauseUntil then release() end
                    return
                end
                if T.Hold and mouse1press then
                    if not T.Holding then T.Holding = true holdStart = now pcall(mouse1press) end
                    if T.HoldBurst > 0 and now - holdStart >= T.HoldBurst / 1000 then
                        release()
                        pauseUntil = now + T.BurstPause / 1000 -- burst over: rest before the next one
                    end
                elseif now - lastShot >= 1 / math.max(T.Rate, 1) then
                    lastShot = now
                    click()
                    shots += 1
                    if T.Burst > 0 and shots >= T.Burst then
                        shots = 0
                        pauseUntil = now + T.BurstPause / 1000
                    end
                end
            end)
        end
        release()
    end)
    return true
end

-- ===== CLIENT-ONLY AIM HELPERS (only YOU see these; nothing is sent to the server or other players) =====
--   L.ToggleHud()       target list: nearest enemies with distance / health, the locked one and recent attackers highlighted
--   L.ToggleMarkers()   world markers: "last seen" where an enemy slipped out of sight, "hit you" where an attacker was, "down" where one fell
--   L.ToggleSpectate()  camera follows the locked target (or the nearest enemy) so you can watch them; toggle off to return
--   L.StopExtras()      turns all three off (called on unload)
-- Each returns true when it just turned ON, false when it turned OFF (or could not start).
do
    local L = State.Features.LockOn
    local YELLOW, RED, ORANGE, GREYC = Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 150, 60), Color3.fromRGB(170, 170, 180)
    local function liveParts(pl)
        local ch = pl.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 then return hum, root, ch end
        return nil
    end
    local function isEnemy(pl)
        local team = LockTeamInfo(pl)
        return not team
    end

    -- ---- target list HUD ----
    local hudGen = 0
    L.ToggleHud = function()
        if L.HudOn then
            L.HudOn = false hudGen += 1
            if L.HudCleanup then pcall(L.HudCleanup) L.HudCleanup = nil end
            return false
        end
        if not Drawing then Notify("This executor has no Drawing library") return false end
        L.HudOn = true hudGen += 1
        local gen = hudGen
        local rows = {}
        local function row(i)
            local d = rows[i]
            if not d then
                local ok, o = pcall(function()
                    local t = Drawing.new("Text")
                    t.Outline = true t.Center = false t.Transparency = 1 t.Visible = false
                    return t
                end)
                if not ok then return nil end
                d = o
                rows[i] = d
            end
            return d
        end
        local hudClean = function()
            for i, d in pairs(rows) do pcall(function() d:Remove() end) rows[i] = nil end
        end
        L.HudCleanup = hudClean
        Notify("Target list ON (client-only: only you see it)")
        task.spawn(function()
            while State.Active and L.HudOn and hudGen == gen do
                pcall(function()
                    local cam = workspace.CurrentCamera
                    local me = Players.LocalPlayer
                    local _, myHrp = GetChar()
                    if not (cam and myHrp) then
                        for _, d in pairs(rows) do d.Visible = false end
                        return
                    end
                    local now = tick()
                    local list = {}
                    for _, pl in ipairs(Players:GetPlayers()) do
                        if pl ~= me then
                            local hum, root = liveParts(pl)
                            if hum and isEnemy(pl) then
                                local ht = L.Hurt[pl.UserId]
                                list[#list + 1] = {pl = pl, d = (root.Position - myHrp.Position).Magnitude, hp = hum.Health, hurt = (ht and ht > now) and (ht - now) or 0}
                            end
                        end
                    end
                    -- locked target first, then recent attackers, then nearest
                    local tgt = L.Target
                    table.sort(list, function(a, b)
                        local la, lb = (a.pl == tgt), (b.pl == tgt)
                        if la ~= lb then return la end
                        local ha, hb = a.hurt > 0, b.hurt > 0
                        if ha ~= hb then return ha end
                        return a.d < b.d
                    end)
                    local vp = cam.ViewportSize
                    local size = math.clamp(L.HudSize, 10, 20)
                    local left = (L.HudSide == "Left")
                    local x = left and 12 or math.max(vp.X - 16 - size * 17, 0)
                    local y = vp.Y * 0.28
                    local maxRows = math.clamp(math.floor(L.HudMax), 3, 12)
                    local head = row(0)
                    if head then
                        head.Size = size head.Color = GREYC
                        head.Text = ("TARGETS %d  (only you see this)"):format(#list)
                        head.Position = Vector2.new(x, y) head.Visible = true
                    end
                    for i = 1, 12 do
                        local e = (i <= maxRows) and list[i] or nil
                        if e then
                            local d = row(i)
                            if d then
                                d.Size = size
                                d.Color = (e.pl == tgt) and YELLOW or (e.hurt > 0 and ORANGE or RED)
                                d.Text = ("%s%s  %dm  %dhp%s"):format((e.pl == tgt) and ">> " or "", e.pl.DisplayName, math.floor(e.d), math.floor(e.hp), e.hurt > 0 and "  !hit you" or "")
                                d.Position = Vector2.new(x, y + i * (size + 3))
                                d.Visible = true
                            end
                        elseif rows[i] then
                            rows[i].Visible = false
                        end
                    end
                end)
                task.wait(0.2)
            end
            pcall(hudClean) -- this run's own rows only: a quick off/on must not wipe the new run
        end)
        return true
    end

    -- ---- last-seen / hit / down markers ----
    local mkGen = 0
    L.ToggleMarkers = function()
        if L.MarkersOn then
            L.MarkersOn = false mkGen += 1
            if L.MarkCleanup then pcall(L.MarkCleanup) L.MarkCleanup = nil end
            return false
        end
        if not Drawing then Notify("This executor has no Drawing library") return false end
        L.MarkersOn = true mkGen += 1
        local gen = mkGen
        local marks, texts, track, lastHurt = {}, {}, {}, {} -- marks[key] = {pos, t, label, col}; texts[key] = Drawing
        local function drop(key)
            marks[key] = nil
            local d = texts[key]
            if d then pcall(function() d:Remove() end) texts[key] = nil end
        end
        local markClean = function()
            for k in pairs(texts) do drop(k) end
            for k in pairs(marks) do marks[k] = nil end
        end
        L.MarkCleanup = markClean
        Notify("Markers ON (client-only: only you see them)")
        task.spawn(function()
            local scanAt = 0
            while State.Active and L.MarkersOn and mkGen == gen do
                RunService.RenderStepped:Wait()
                pcall(function()
                    local cam = workspace.CurrentCamera
                    if not cam then return end
                    local now = tick()
                    local life = math.clamp(L.MarkerSecs, 2, 30)
                    -- data update 4x a second (raycasts), drawing every frame
                    if now - scanAt >= 0.25 then
                        scanAt = now
                        local camPos = cam.CFrame.Position
                        local casts = 0
                        for _, pl in ipairs(Players:GetPlayers()) do
                            if pl ~= Players.LocalPlayer then
                                local uid = pl.UserId
                                local hum, root, ch = liveParts(pl)
                                if hum then
                                    if isEnemy(pl) then
                                        local tr = track[uid]
                                        local vis = false
                                        if casts < 10 and (root.Position - camPos).Magnitude <= 800 then
                                            local sp, on = cam:WorldToViewportPoint(root.Position)
                                            if on and sp.Z > 0 then casts += 1 vis = LockVisible(cam, root, ch) end
                                        end
                                        if vis then
                                            track[uid] = {pos = root.Position, t = now}
                                            drop("seen" .. uid)
                                        elseif tr and now - tr.t < life then
                                            marks["seen" .. uid] = {pos = tr.pos, t = tr.t, label = pl.DisplayName .. " last seen", col = YELLOW}
                                        end
                                        local ht = L.Hurt[uid]
                                        if ht and ht ~= lastHurt[uid] then
                                            lastHurt[uid] = ht
                                            if ht > now then marks["hit" .. uid] = {pos = root.Position, t = now, label = pl.DisplayName .. " hit you", col = ORANGE} end
                                        end
                                    end
                                else
                                    local tr = track[uid]
                                    if tr then
                                        track[uid] = nil
                                        drop("seen" .. uid)
                                        if now - tr.t < life then marks["down" .. uid] = {pos = tr.pos, t = now, label = pl.DisplayName .. " down", col = GREYC} end
                                    end
                                end
                            end
                        end
                    end
                    for key, m in pairs(marks) do
                        local age = now - m.t
                        if age > life then
                            drop(key)
                        else
                            local d = texts[key]
                            if not d then
                                local ok, o = pcall(function()
                                    local t = Drawing.new("Text")
                                    t.Size = 13 t.Center = true t.Outline = true t.Visible = false
                                    return t
                                end)
                                if ok then d = o texts[key] = d end
                            end
                            if d then
                                local sp, on = cam:WorldToViewportPoint(m.pos + Vector3.new(0, 2, 0))
                                if on and sp.Z > 0 then
                                    local secs = math.floor(age)
                                    if m.shown ~= secs then m.shown = secs d.Text = ("x %s %ds"):format(m.label, secs) end
                                    d.Color = m.col
                                    d.Transparency = math.clamp(1 - age / life, 0.15, 1)
                                    d.Position = Vector2.new(sp.X, sp.Y)
                                    d.Visible = true
                                else
                                    d.Visible = false
                                end
                            end
                        end
                    end
                end)
            end
            pcall(markClean)
        end)
        return true
    end

    -- ---- spectate camera ----
    local spGen = 0
    local function restoreCam()
        local cam = workspace.CurrentCamera
        local ch = Players.LocalPlayer.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if cam and hum then pcall(function() cam.CameraSubject = hum end) end
    end
    L.ToggleSpectate = function()
        if L.SpectateOn then
            L.SpectateOn = false spGen += 1
            restoreCam()
            return false
        end
        L.SpectateOn = true spGen += 1
        local gen = spGen
        Notify("Spectate ON (client-only camera). If the aim lock camera is on it will fight this - turn its camera off.")
        task.spawn(function()
            while State.Active and L.SpectateOn and spGen == gen do
                pcall(function()
                    local cam = workspace.CurrentCamera
                    if not cam then return end
                    local tgt = L.Target
                    local hum = tgt and liveParts(tgt)
                    if not hum then
                        -- nothing locked: watch the nearest living enemy
                        local _, myHrp = GetChar()
                        local bestD
                        for _, pl in ipairs(Players:GetPlayers()) do
                            if pl ~= Players.LocalPlayer and myHrp then
                                local h, r = liveParts(pl)
                                if h and isEnemy(pl) then
                                    local dd = (r.Position - myHrp.Position).Magnitude
                                    if not bestD or dd < bestD then bestD, hum = dd, h end
                                end
                            end
                        end
                    end
                    if hum then
                        if cam.CameraSubject ~= hum then cam.CameraSubject = hum end
                    else
                        local own = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if own and cam.CameraSubject ~= own then cam.CameraSubject = own end
                    end
                end)
                task.wait(0.15)
            end
            if L.SpectateOn and spGen ~= gen then return end -- a newer toggle owns the camera now
            L.SpectateOn = false
            restoreCam()
        end)
        return true
    end

    L.StopExtras = function()
        if L.HudOn then L.ToggleHud() end
        if L.MarkersOn then L.ToggleMarkers() end
        if L.SpectateOn then L.ToggleSpectate() end
    end
end

local function StopVisuals()
    pcall(State.Features.LockOn.StopExtras)
    StopVisEsp()
    StopFovDraw()
    StopTrigger()
end
