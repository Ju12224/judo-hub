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
    def(T, "Sound", false)         -- bool: soft tick sound each time the trigger bot fires (client-only)
    -- Round-5 polish: aim ring / target label options (index = position in FOV_COLORS, 1..#FOV_COLORS)
    def(L, "RingOn", true)         -- bool: ring around the aim point
    def(L, "RingSize", 22)         -- 8..60 px: ring radius
    def(L, "RingThick", 2)         -- 1..5: ring line thickness
    def(L, "RingColorIdx", 2)      -- 1..#FOV_COLORS: ring / dot colour (2 = Red)
    def(L, "DotOn", true)          -- bool: dot at the aim point
    def(L, "LabelOn", true)        -- bool: "name / studs / HP" label under the ring
    def(L, "LabelSize", 14)        -- 10..20: label text size
    def(L, "LockSound", false)     -- bool: play a short sound when the lock grabs a new target (client-only)
    def(L, "LockSoundKind", "Ping") -- "Ping" | "Click" | "Snap"
    def(L, "LockSoundVol", 0.5)    -- 0..1
    -- ESP colours (index into FOV_COLORS) and look
    def(E, "TeamColor", 3)         -- 1..#FOV_COLORS: teammates (3 = Green)
    def(E, "EnemyColor", 2)        -- 1..#FOV_COLORS: enemies (2 = Red)
    def(E, "LockedColor", 6)       -- 1..#FOV_COLORS: the aim-locked target (6 = Yellow)
    def(E, "TextSize", 13)         -- 10..20: name text size
    def(E, "Thickness", 1.5)       -- 1..4: box / tracer line thickness
    def(E, "ChamFill", 0.65)       -- 0..1: chams fill transparency (1 = outline only)
    -- Crosshair overlay (its own feature: State.Features.Crosshair.Toggle())
    local X = State.Features.Crosshair
    if not X then X = {} State.Features.Crosshair = X end
    def(X, "On", false) def(X, "Gen", 0) def(X, "Cleanup", nil)
    def(X, "AutoOn", false)        -- bool: start with the hub
    def(X, "Style", "Cross")       -- "Cross" | "X" | "Dot" | "Circle"
    def(X, "Size", 8)              -- 2..40 px: arm length / circle radius
    def(X, "Gap", 4)               -- 0..20 px: empty space in the middle (Cross / X)
    def(X, "Thickness", 1)         -- 1..4
    def(X, "ColorIdx", 3)          -- 1..#FOV_COLORS (3 = Green)
    def(X, "Alpha", 100)           -- 10..100 %
    def(X, "Outline", true)        -- bool: black outline so it shows on any background
    def(X, "CenterDot", false)     -- bool: extra dot in the middle
    def(X, "TargetColor", true)    -- bool: turns red while the aim lock holds a target
    -- Offline practice dummies (client-only rigs; State.Features.Dummy.Toggle() / .Stop() / .Kill())
    local D = State.Features.Dummy
    if not D then D = {} State.Features.Dummy = D end
    def(D, "On", false) def(D, "Gen", 0) def(D, "Status", "off")
    def(D, "Count", 3)             -- 1..6 dummies
    def(D, "Radius", 45)           -- 15..120 studs: how far from you they roam
    def(D, "Speed", 12)            -- 0..30 studs/s walking speed
    def(D, "Behave", "Mixed")      -- "Mixed" | "Wander" | "Strafe" | "Stand"
    def(D, "FaceMe", true)         -- bool: dummies turn to face you when standing / strafing
    def(D, "Shoot", false)         -- bool: they throw harmless client-only orbs at you (to test Dodge)
    def(D, "ShotSpeed", 70)        -- 20..150 studs/s orb speed
    def(D, "ShotEvery", 3)         -- 1..10 s between orbs per dummy
    def(D, "Tools", true)          -- bool: every second dummy holds a "Practice Blaster" tool (ESP tool label)
    def(D, "Respawn", true)        -- bool: dummies die and respawn now and then (tests death / respawn handling)
    def(D, "RespawnSecs", 25)      -- 8..120 s: average time between deaths
    def(D, "AloneOnly", true)      -- bool: only run while you are the only player in the server
    -- NPC targets: real Humanoid models in the world that are not players (e.g. Workspace.Dummy, a monster).
    local N = State.Features.Npc
    if not N then N = {} State.Features.Npc = N end
    def(N, "Include", false)       -- bool: master switch "Include NPCs" (default OFF)
    def(N, "Aim", true)            -- bool: aim lock may pick NPCs (when Include is on)
    def(N, "Esp", true)            -- bool: ESP / team tags draw NPCs
    def(N, "Trigger", true)        -- bool: trigger bot fires at NPCs
    def(N, "Hud", true)            -- bool: target list HUD / markers / spectate include NPCs
    def(N, "Filter", "")           -- string: only NPCs whose model name contains this (case-insensitive; "" = all)
    def(N, "Count", 0)             -- (read-only) NPCs currently tracked
    def(E, "NpcColor", 7)          -- 1..#FOV_COLORS: NPC colour in ESP (7 = Cyan)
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

-- Colour list shared by FOV circle, aim ring, crosshair and ESP colour options (index = setting value). Only ever append.
local FOV_COLORS = {
    {"White", Color3.fromRGB(255, 255, 255)}, {"Red", Color3.fromRGB(255, 70, 70)}, {"Green", Color3.fromRGB(80, 255, 120)},
    {"Blue", Color3.fromRGB(80, 160, 255)}, {"Purple", Color3.fromRGB(190, 120, 255)}, {"Yellow", Color3.fromRGB(255, 220, 60)},
    {"Cyan", Color3.fromRGB(70, 235, 235)}, {"Orange", Color3.fromRGB(255, 150, 60)}, {"Pink", Color3.fromRGB(255, 130, 200)},
}

-- ===== TARGET ROSTER (State.AimX) =====
-- Everything that scans "who can I target" goes through AimX.All(kind): real players, plus (client-side only) practice dummies
-- and optional NPCs. Dummies/NPCs are plain tables shaped like a Player (Character, DisplayName, UserId (negative), Parent) and are
-- tracked in AimX.IsD (dummy) / AimX.IsN (npc) sets. NEVER read a custom field off a real Player instance (it throws): use the sets.
do
    local AX = State.AimX
    if not AX then AX = {} State.AimX = AX end
    AX.Dummies = {}                                   -- active practice dummy objects
    AX.Npcs = {}                                      -- tracked NPC objects
    AX.IsD = setmetatable({}, {__mode = "k"})
    AX.IsN = setmetatable({}, {__mode = "k"})
    AX.ByModel = setmetatable({}, {__mode = "k"})    -- character model -> dummy/npc object
    AX.NpcOf = setmetatable({}, {__mode = "k"})
    AX.DC = setmetatable({}, {__mode = "k"})         -- Drawing property cache for AX.Put
    local real = Players:GetPlayers()
    local ver, lastSync = 0, 0
    local mc = {}
    AX.Bump = function() ver += 1 end
    table.insert(State.Connections, Players.PlayerAdded:Connect(function(pl)
        if not table.find(real, pl) then real[#real + 1] = pl end
        ver += 1
    end))
    table.insert(State.Connections, Players.PlayerRemoving:Connect(function(pl)
        local i = table.find(real, pl)
        if i then table.remove(real, i) end
        ver += 1
    end))
    -- Is the NPC feature allowed for this kind ("aim" | "esp" | "trigger" | "hud")?
    AX.NpcOn = function(kind)
        local N = State.Features.Npc
        if not N.Include then return false end
        if kind == "aim" then return N.Aim elseif kind == "esp" then return N.Esp elseif kind == "trigger" then return N.Trigger end
        return N.Hud
    end
    -- Array of targetable "players". Shared/cached: callers must only read it.
    AX.All = function(kind)
        local t = os.clock()
        if t - lastSync > 3 then
            lastSync = t
            local g = Players:GetPlayers()
            if #g ~= #real then real = g ver += 1 end
        end
        local nd = #AX.Dummies
        local nn = (#AX.Npcs > 0 and AX.NpcOn(kind)) and #AX.Npcs or 0
        if nd + nn == 0 then return real end
        local key = kind or "x"
        local c = mc[key]
        if not c then c = {v = -1, f = false, a = {}} mc[key] = c end
        if c.v ~= ver or c.f ~= (nn > 0) then
            c.v, c.f = ver, (nn > 0)
            local a = {}
            for i = 1, #real do a[#a + 1] = real[i] end
            for i = 1, nd do a[#a + 1] = AX.Dummies[i] end
            if nn > 0 then for i = 1, #AX.Npcs do a[#a + 1] = AX.Npcs[i] end end
            c.a = a
        end
        return c.a
    end
    -- Player (or dummy/NPC object) that owns a character model, or nil. NPC use depends on the kind flag.
    AX.PlayerOf = function(model, kind)
        local o = AX.ByModel[model]
        if o then
            if AX.IsN[o] and not AX.NpcOn(kind) then return nil end
            return o
        end
        return Players:GetPlayerFromCharacter(model)
    end
    -- Velocity of a target's root: real physics velocity for players/NPCs, tracked velocity for anchored dummies.
    AX.Vel = function(pl, hrp)
        if AX.IsD[pl] then return pl.Vel or Vector3.zero end
        return hrp.AssemblyLinearVelocity
    end
    -- Write a Drawing property only when it changed (each write crosses into the executor).
    AX.Put = function(d, k, v)
        local c = AX.DC[d]
        if not c then c = {} AX.DC[d] = c end
        if c[k] ~= v then c[k] = v d[k] = v end
    end
    AX.Col = function(idx, fallback)
        local e = FOV_COLORS[idx]
        return e and e[2] or fallback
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
    if State.AimX.IsD[pl] or State.AimX.IsN[pl] then return false end -- practice dummies / NPCs have no friends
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
    -- Practice dummies and NPCs are never part of the team engine: always a (test) enemy.
    local AX = State.AimX
    if AX.IsD[pl] then return false, "practice dummy", 1 end
    if AX.IsN[pl] then return false, "NPC", 1 end
    -- Learned in-game: whoever just damaged you is an enemy (for 60s), whatever the signals say.
    local hurt = L.Hurt[pl.UserId]
    if L.Learn and hurt and hurt > tick() then return false, "hurt you recently", 0.8 end
    LockTeamRefresh()
    local r = LockTeamCache.Res[pl]
    if r == nil and pl.Parent then
        -- joined since the last refresh: read them now instead of calling a brand-new teammate "no team info" for up to a second
        LockTeamCache.At = 0
        LockTeamRefresh()
        r = LockTeamCache.Res[pl]
    end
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

-- ===== AIM UPGRADES (State.AimU) =====
-- Seven separate toggles (all fields live on State.Features.LockOn, so Settings > Advanced lists and saves them):
--   SmartScore, MoveLearn, AutoCal, CurveAim, RecoilComp, VisRay, AutoTune.  Runtime state lives in State.AimU (not in L, so it never shows as a setting).
-- Everything here only changes YOUR camera / which target is picked; the character-facing of the lock is the only part other players can see.
do
    local AU = {}
    State.AimU = AU
    local L0 = State.Features.LockOn
    local function def(k, v) if L0[k] == nil then L0[k] = v end end
    def("SmartScore", false)    -- 1: weighted target score with a switch margin (applies when "Target by" = SMART)
    def("SSMargin", 0.25)       --    a rival must beat the current target by this fraction before the lock switches
    def("SSPreset", "Balanced") --    Balanced | Threat | Closest
    def("MoveLearn", false)     -- 2: learn strafe / stop-and-go patterns and lead the next reversal
    def("MLConf", 0.55)         --    confidence needed before the learned pattern replaces straight-line lead
    def("MLMemory", 4)          --    seconds of movement remembered per target
    def("AutoCal", false)       -- 3: measure projectile speed / drop from your own shots (needs the lock ON)
    def("CurveAim", false)      -- 4: human-curve camera path instead of the plain smoothing
    def("CurveStyle", "Snappy") --    Smooth | Snappy | Pro
    def("CurveReactMs", 60)     --    reaction delay (ms) when a NEW target is acquired
    def("CurveArc", 0.35)       --    0..1 size of the small sideways arc
    def("RecoilComp", false)    -- 5: counter camera kick while you fire (camera only)
    def("RcStrength", 70)       --    0..100 % of the measured kick that is countered
    def("RcRecovery", 0.4)      --    0..1 how softly the counter is applied (0 = instantly)
    def("VisRay", false)        -- 6: raycast visibility per body part, pick the part by preference
    def("VrPart", "Head")       --    Head | Torso | Exposed   (used when "Aim at" is Auto)
    def("VrBudget", 6)          --    max raycasts per frame (results cached 0.1 s)
    def("AutoTune", false)      -- 7: track lock stats and suggest settings every 60 s of activity
    def("ATApply", false)       --    apply the suggestion automatically

    AU.rays = 6
    AU.St = {Cal = "calibration: off", Tune = "auto-tune: off", Move = "movement learning: waiting for a target"}
    AU.CalStats = {}
    AU.Sug = nil
    local function auSet(k, v)
        local C = State.AdvCore
        local ok = false
        if C and C.set then ok = pcall(C.set, "LockOn", k, v) end
        if not ok then L0[k] = v end
    end

    -- ---------- 1. SMART TARGET SCORE (higher = better) ----------
    local WP = {
        Balanced = {c = 0.30, d = 0.20, h = 0.15, a = 0.15, v = 0.15, r = 0.05},
        Threat = {c = 0.15, d = 0.15, h = 0.05, a = 0.40, v = 0.10, r = 0.15},
        Closest = {c = 0.15, d = 0.50, h = 0.05, a = 0.05, v = 0.15, r = 0.10},
    }
    AU.Score = function(L, pl, tChar, tHum, sd, dist, myPos, vis, nowT)
        local w = WP[L.SSPreset] or WP.Balanced
        local c = 1 - math.min(sd / math.max(L.Fov, 1), 1)
        local d = 1 / (1 + dist / 60)
        local h = 1 - math.clamp(tHum.Health / math.max(tHum.MaxHealth, 1), 0, 1)
        local a = 0
        local hrp = tChar:FindFirstChild("HumanoidRootPart")
        if hrp then
            local to = myPos - hrp.Position
            local m = to.Magnitude
            if m > 1 then a = math.clamp((hrp.CFrame.LookVector:Dot(to / m) - 0.5) / 0.5, 0, 1) end -- are they looking toward me (within ~60 deg)
        end
        local r = 0
        local ht = L.Hurt[pl.UserId]
        if ht and ht > nowT then r = math.clamp((ht - nowT) / 60, 0, 1) end -- hurt me recently (needs "Learn enemies from who hurts me")
        return w.c * c + w.d * d + w.h * h + w.a * a + w.v * (vis and 1 or 0) + w.r * r
    end

    -- ---------- 6. VISIBILITY RAYCAST ----------
    local vrParams = RaycastParams.new()
    vrParams.FilterType = Enum.RaycastFilterType.Exclude
    vrParams.RespectCanCollide = true -- non-collidable parts never block
    local vrIgn = {}
    local vrCache = setmetatable({}, {__mode = "k"}) -- player -> {char, v = {partName = bool}, t = {partName = time}}
    AU.Ray = function(cam, part, tChar)
        vrIgn[1] = Players.LocalPlayer.Character or tChar
        vrIgn[2] = tChar
        for i = #vrIgn, 3, -1 do vrIgn[i] = nil end
        vrParams.FilterDescendantsInstances = vrIgn
        local origin = cam.CFrame.Position
        local delta = part.Position - origin
        for _ = 1, 4 do
            local res = workspace:Raycast(origin, delta, vrParams)
            if not res then return true end
            local inst = res.Instance
            if inst.Transparency > 0.9 or inst:FindFirstAncestorOfClass("Accessory") then
                vrIgn[#vrIgn + 1] = inst -- see-through / hat: look past it
                vrParams.FilterDescendantsInstances = vrIgn
            else
                return false
            end
        end
        return false
    end
    -- true / false, or nil when unknown (no raycast budget left and nothing cached)
    AU.PartVisible = function(cam, pl, tChar, part)
        local now = os.clock()
        local e = vrCache[pl]
        if not e or e.char ~= tChar then e = {char = tChar, v = {}, t = {}} vrCache[pl] = e end
        local name = part.Name
        local tt = e.t[name]
        if tt and now - tt <= 0.1 then return e.v[name] end
        if AU.rays > 0 then
            AU.rays -= 1
            local v = AU.Ray(cam, part, tChar)
            e.v[name], e.t[name] = v, now
            return v
        end
        return e.v[name] -- stale value (or nil)
    end
    local LIMB15 = {"LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"}
    local LIMB6 = {"Left Arm", "Right Arm", "Left Leg", "Right Leg"}
    local ord, visf = {}, {}
    local function addOrd(p) if p and p:IsA("BasePart") then ord[#ord + 1] = p end end
    -- Returns the part to aim at plus whether it is visible. nil = nothing visible and the Wall check is on.
    AU.Select = function(L, cam, pl, tChar)
        local head = tChar:FindFirstChild("Head")
        local torso = tChar:FindFirstChild("UpperTorso") or tChar:FindFirstChild("Torso")
        local which = (L.Prof and L.Prof.Part) or L.Part
        local pref = (which == "Head" or which == "Torso") and which or L.VrPart
        for i = #ord, 1, -1 do ord[i] = nil end
        -- "Aim at" = Head / Torso is an explicit choice (old behaviour: that part only); only Auto may fall back to other parts
        local explicit = (which == "Head" and head) or (which == "Torso" and torso)
        if explicit then
            addOrd(explicit)
        else
            if pref == "Torso" then addOrd(torso) addOrd(head) else addOrd(head) addOrd(torso) end
            addOrd(tChar:FindFirstChild("HumanoidRootPart"))
            local limbs = (torso and torso.Name == "UpperTorso") and LIMB15 or LIMB6
            for i = 1, #limbs do addOrd(tChar:FindFirstChild(limbs[i])) end
        end
        local n = #ord
        if n == 0 then return nil, false end
        local first = ord[1]
        if pref == "Exposed" then
            local nVis, sum = 0, Vector3.zero
            for i = 1, n do
                local v = AU.PartVisible(cam, pl, tChar, ord[i])
                if v == nil then v = true end -- unknown (no budget): assume visible
                visf[i] = v
                if v then nVis += 1 sum = sum + ord[i].Position end
            end
            if nVis == 0 then
                if L.Wall then return nil, false end
                return first, false
            end
            local c = sum / nVis
            local best, bd
            for i = 1, n do
                if visf[i] then
                    local d = (ord[i].Position - c).Magnitude
                    if not bd or d < bd then best, bd = ord[i], d end
                end
            end
            return best, true
        end
        for i = 1, n do
            local v = AU.PartVisible(cam, pl, tChar, ord[i])
            if v == nil then v = true end
            if v then return ord[i], true end
        end
        if L.Wall then return nil, false end
        return first, false -- walls allowed: aim at the preferred part anyway
    end

    -- ---------- 2. MOVEMENT LEARNING ----------
    -- Lateral (sideways, relative to the line of sight) velocity of the target is sampled 20x/s into a 60-sample ring.
    -- It is reduced to three states (left / still / right) with hysteresis. State changes give durations; if the durations of each
    -- state repeat (strafe, stop-and-go) and the next-state history is consistent, confidence is high and the lead follows the
    -- predicted reversals instead of a straight line.
    local MLD = setmetatable({}, {__mode = "k"})
    local function newML(now)
        return {last = now, sampleAt = 0, i = 0, tt = {}, lv = {}, ls = {}, state = 0, start = now, pend = 0, pendN = 0, init = false,
            nextOf = {}, hit = 0, miss = 0, durs = {}, dmean = {}, amp = {}, conf = 0, cAt = 0, lat = Vector3.new(1, 0, 0)}
    end
    AU.MLFeed = function(L, target, trkPos, camPos, now)
        local mem = math.clamp(L.MLMemory, 1, 10)
        local d = MLD[target]
        if not d or now - d.last > mem * 1.5 + 1 then d = newML(now) MLD[target] = d end
        local dirv = Vector3.new(trkPos.X - camPos.X, 0, trkPos.Z - camPos.Z)
        if dirv.Magnitude < 1 then return d end
        d.lat = Vector3.new(0, 1, 0):Cross(dirv.Unit)
        d.last = now
        if now - (AU.VelSince or 0) < 0.3 or now - d.sampleAt < 0.05 then return d end -- velocity still settling after a target switch / 20 Hz sampling
        d.sampleAt = now
        local lat = L.Vel:Dot(d.lat)
        local ns = d.state
        if lat > 3 then ns = 1 elseif lat < -3 then ns = -1 elseif math.abs(lat) < 1.8 then ns = 0 end
        d.i = d.i % 60 + 1
        d.tt[d.i], d.lv[d.i], d.ls[d.i] = now, lat, ns
        if ns ~= d.state then
            if d.pend == ns then d.pendN += 1 else d.pend, d.pendN = ns, 1 end
            if d.pendN >= 2 then -- two samples in a row: a real change
                local prev = d.state
                local tStart = now - 0.05
                if d.init then
                    local list = d.durs[prev]
                    if not list then list = {} d.durs[prev] = list end
                    list[#list + 1] = {tStart, tStart - d.start}
                    if #list > 8 then table.remove(list, 1) end
                    if d.nextOf[prev] ~= nil then
                        if d.nextOf[prev] == ns then d.hit += 1 else d.miss += 1 end
                        if d.hit + d.miss > 12 then d.hit *= 0.7 d.miss *= 0.7 end
                    end
                end
                d.nextOf[prev] = ns
                d.state, d.start, d.init, d.pendN = ns, tStart, true, 0
            end
        else
            d.pendN = 0
        end
        if now - d.cAt >= 0.1 then
            d.cAt = now
            local tmin = now - mem
            local totalN, dev = 0, 0
            for st = -1, 1 do
                local list = d.durs[st]
                d.dmean[st] = nil
                if list then
                    local n, sum = 0, 0
                    for k = 1, #list do local e = list[k] if e[1] >= tmin then n += 1 sum += e[2] end end
                    if n > 0 then
                        local m = sum / n
                        d.dmean[st] = m
                        totalN += n
                        if n >= 2 and m > 0.01 then
                            local ad = 0
                            for k = 1, #list do local e = list[k] if e[1] >= tmin then ad += math.abs(e[2] - m) end end
                            dev += ad / m
                        end
                    end
                end
            end
            local sa, na = {[-1] = 0, [0] = 0, [1] = 0}, {[-1] = 0, [0] = 0, [1] = 0}
            for k = 1, 60 do
                local tk = d.tt[k]
                if tk and tk >= tmin then local s = d.ls[k] sa[s] += d.lv[k] na[s] += 1 end
            end
            for st = -1, 1 do d.amp[st] = na[st] > 0 and sa[st] / na[st] or nil end
            local timing = math.clamp(1 - 2 * dev / math.max(totalN, 1), 0, 1)
            local cons = (d.hit + 1) / (d.hit + d.miss + 2)
            local strong = math.max(math.abs(d.amp[-1] or 0), math.abs(d.amp[1] or 0)) > 4
            d.conf = (d.init and strong and totalN >= 3) and (timing * math.min(1, totalN / 5) * cons) or 0
        end
        return d
    end
    -- Sideways displacement (studs, along d.lat) expected over the next T seconds, following the learned state sequence; nil if unknown.
    AU.MLLateral = function(d, now, T)
        local st = d.state
        local m = d.dmean[st]
        if not m then return nil end
        local rem = math.max(m - (now - d.start), 0.03)
        local x = 0
        for _ = 1, 6 do
            local dt = math.min(T, rem)
            x += (d.amp[st] or 0) * dt
            T -= dt
            if T <= 1e-4 then return x end
            st = d.nextOf[st]
            if st == nil then return nil end
            rem = d.dmean[st]
            if not rem then return nil end
        end
        return x
    end

    -- ---------- 4. HUMAN-CURVE AIM ----------
    -- Speed follows an ease-in-out profile over the remaining angle, with a small sideways arc that returns to zero on arrival.
    -- The step is clamped to the remaining angle, so the camera can never pass the target. Returns the new CFrame, or nil while the
    -- reaction delay of a freshly acquired target is running.
    local CS = {E0 = 0, Arc = 0, Seq = 0, Stamp = nil, React = 0}
    AU.CS = CS
    AU.Curve = function(L, cam, want, dt, now)
        local cur = cam.CFrame
        local cl, wl = cur.LookVector, want.LookVector
        local e = math.acos(math.clamp(cl:Dot(wl), -1, 1))
        if L.AcquiredAt ~= CS.Stamp then
            CS.Stamp = L.AcquiredAt
            CS.E0, CS.Arc = 0, 0
            CS.Seq += 1
            local ms = math.clamp(L.CurveReactMs, 0, 800)
            if L.CurveStyle == "Pro" then
                local h = math.sin(CS.Seq * 12.9898) * 43758.5453
                ms = ms * (0.8 + 0.4 * (h - math.floor(h))) -- fixed per acquisition, never random between frames
            end
            CS.React = ms / 1000
        end
        if now - (L.AcquiredAt or 0) < CS.React then return nil end
        if e < 1e-4 then return want end
        local style = L.CurveStyle
        local D = (style == "Snappy" and 0.12) or (style == "Pro" and 0.2) or 0.3 -- seconds to cross a big angle
        local tau = (style == "Snappy" and 0.012) or (style == "Pro" and 0.02) or 0.035 -- follow time constant once close
        local arcK = (style == "Snappy" and 0.5) or (style == "Pro" and 1) or 0.7
        local step, delta = 0, 0
        if e <= 0.035 then -- within ~2 degrees: plain soft tracking, arc fades out
            CS.E0 = 0
            step = e * (1 - math.exp(-dt / tau))
            local na = CS.Arc * math.exp(-dt / 0.05)
            delta = na - CS.Arc
            CS.Arc = na
        else
            if CS.E0 == 0 or e > CS.E0 then CS.E0 = e end
            local p = math.clamp(1 - e / CS.E0, 0, 1)
            step = (CS.E0 / D) * (0.25 + 1.2 * math.sin(math.pi * p)) * dt -- ease in / out, never stalls (0.25 floor)
            local amp = math.min(math.clamp(L.CurveArc, 0, 1) * arcK * 0.1 * CS.E0, 0.07)
            local na = ((CS.Seq % 2 == 0) and 1 or -1) * amp * math.sin(math.pi * p)
            delta = na - CS.Arc
            CS.Arc = na
        end
        step = math.min(step, e) -- never past the target
        if L.MaxTurn > 0 then step = math.min(step, math.rad(L.MaxTurn) * dt) end
        local axis = cl:Cross(wl)
        local newDir
        if axis.Magnitude < 1e-4 then
            if cl:Dot(wl) > 0 then return want end
            axis = cur.UpVector -- exactly behind: turn around the vertical
        end
        local ax = axis.Unit
        newDir = CFrame.fromAxisAngle(ax, step):VectorToWorldSpace(cl)
        if delta ~= 0 then newDir = newDir + ax * delta end
        if newDir.Magnitude < 1e-4 or newDir.X ~= newDir.X or newDir.Y ~= newDir.Y or newDir.Z ~= newDir.Z then return want end
        newDir = newDir.Unit
        if math.abs(newDir.Y) > 0.9995 then return want end
        return CFrame.lookAt(cur.Position, cur.Position + newDir)
    end

    -- ---------- 5. RECOIL COMPENSATION ----------
    -- While you fire (left mouse held with a tool) the camera change since the end of OUR last frame, on frames where your mouse did not
    -- move, is treated as kick and countered (Strength %), softly (Recovery). Camera only; the game's own camera script may still overwrite it.
    local R = {pp = 0, py = 0}
    AU.R = R
    local function pitchYaw(cf)
        local lv = cf.LookVector
        return math.asin(math.clamp(lv.Y, -1, 1)), math.atan2(-lv.X, -lv.Z)
    end
    AU.Firing = function(now)
        if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then R.fireEnd = now + 0.12 end
        if now > (R.fireEnd or 0) then return false end
        if now - (R.toolAt or 0) > 0.25 then
            R.toolAt = now
            local ch = Players.LocalPlayer.Character
            R.tool = (ch and ch:FindFirstChildOfClass("Tool")) ~= nil
        end
        return R.tool == true
    end
    AU.Recoil = function(L, cam)
        local now = os.clock()
        local dt = math.min(now - (R.at or now), 0.1)
        R.at = now
        local cf = cam.CFrame
        local pitch, yaw = pitchYaw(cf)
        local s = math.clamp(L.RcStrength, 0, 100) / 100
        if AU.Firing(now) then
            if R.lp and s > 0 and UserInputService:GetMouseDelta().Magnitude < 0.5 then
                local dp, dy = pitch - R.lp, yaw - R.ly
                if dy > math.pi then dy -= 2 * math.pi elseif dy < -math.pi then dy += 2 * math.pi end
                if math.abs(dp) < 0.1 and math.abs(dy) < 0.1 then
                    R.pp = math.clamp(R.pp - dp * s, -0.35, 0.35)
                    R.py = math.clamp(R.py - dy * s, -0.35, 0.35)
                end
            end
        else
            R.pp, R.py = 0, 0
        end
        if math.abs(R.pp) > 1e-6 or math.abs(R.py) > 1e-6 then
            local f = 1 - math.exp(-dt / (0.005 + 0.25 * math.clamp(L.RcRecovery, 0, 1)))
            local ap, ay = R.pp * f, R.py * f
            R.pp -= ap
            R.py -= ay
            local rot = cf.Rotation
            if ay ~= 0 then rot = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), ay) * rot end
            if ap ~= 0 then rot = CFrame.fromAxisAngle(rot.RightVector, ap) * rot end
            if math.abs(rot.LookVector.Y) < 0.98 then cam.CFrame = CFrame.new(cf.Position) * rot end
        end
    end

    -- ---------- 3. AUTO BULLET CALIBRATION ----------
    -- On a shot (mouse down with a tool) for 0.3 s every new BasePart in workspace that is near the tool and not part of a character is
    -- sampled 5x over ~0.16 s. If it really moves (> 20 studs/s) the speed (and, from its physics velocity, the drop) is averaged into
    -- L.Profiles[tool]. Hitscan weapons create nothing that moves, so nothing is measured and nothing is said.
    AU.Measure = function(L, sh, inst, gen)
        local sm = {}
        for i = 1, 5 do
            if not (State.Active and L.On and L.Gen == gen and inst.Parent and not sh.done) then return end
            sm[#sm + 1] = {t = os.clock(), p = inst.Position, v = inst.AssemblyLinearVelocity}
            if i < 5 then task.wait(0.04) end
        end
        if sh.done or #sm < 4 then return end
        local first, last = sm[1], sm[#sm]
        local span = last.t - first.t
        if span < 0.08 or (last.p - first.p).Magnitude < 3 then return end
        local physSum, physN = 0, 0
        for i = 1, #sm do local m = sm[i].v.Magnitude if m >= 20 then physSum += m physN += 1 end end
        local speed, gfrac
        if physN >= 3 then
            speed = physSum / physN
            local ay = (last.v.Y - first.v.Y) / span
            if ay <= 0 then gfrac = math.clamp(-ay / math.max(workspace.Gravity, 1), 0, 1) end
        else
            speed = (last.p - first.p).Magnitude / span -- anchored / CFrame-moved projectile: speed only, no drop
        end
        if not (speed >= 20 and speed <= 5000) then return end
        local key = sh.tool.Name:lower()
        local cs = AU.CalStats[key]
        if cs and cs.n >= 3 and math.abs(speed - cs.s) > 0.5 * cs.s then return end -- outlier (some other moving part)
        sh.done = true
        if not cs then cs = {n = 0, s = speed, g = 0, gn = 0} AU.CalStats[key] = cs end
        cs.n += 1
        cs.s += (speed - cs.s) / math.min(cs.n, 20)
        if gfrac then cs.gn += 1 cs.g += (gfrac - cs.g) / math.min(cs.gn, 20) end
        local P = L.Profiles[key]
        if type(P) ~= "table" then P = {} L.Profiles[key] = P end
        P.BulletSpeed = math.floor(cs.s + 0.5)
        if cs.gn > 0 then P.ProjGravity = math.floor(cs.g * 100 + 0.5) / 100 end
        AU.CalN = (AU.CalN or 0) + 1
        L.ForceEval = true
        AU.St.Cal = ("calibrated %d shot%s  (%s: %d studs/s%s%s)"):format(cs.n, cs.n == 1 and "" or "s", sh.tool.Name, P.BulletSpeed,
            P.ProjGravity and (", drop " .. P.ProjGravity) or "", L.UseProfiles and "" or " - turn on 'Use saved per-weapon profiles'")
        if not AU.CalSaving then
            AU.CalSaving = true
            task.delay(2, function()
                AU.CalSaving = false
                pcall(function()
                    local C = State.AdvCore
                    if C and C.copy then State.Store.aimprof = C.copy(L.Profiles) SaveStore() end
                end)
            end)
        end
    end
    AU.Candidate = function(L, sh, inst, gen)
        local ch = Players.LocalPlayer.Character
        if not ch or inst:IsDescendantOf(ch) or inst:FindFirstAncestorOfClass("Tool") or inst.Name:sub(1, 4) == "Judo" then return end
        local m = inst:FindFirstAncestorOfClass("Model")
        if m and (State.AimX.PlayerOf(m, "aim") or m:FindFirstChildOfClass("Humanoid")) then return end -- someone's body
        local handle = sh.tool:FindFirstChild("Handle")
        local ref = (handle and handle:IsA("BasePart")) and handle.Position or (ch.PrimaryPart and ch.PrimaryPart.Position)
        if not ref or (inst.Position - ref).Magnitude > 14 then return end
        sh.n += 1
        if sh.n > 4 then return end
        task.spawn(function() pcall(AU.Measure, L, sh, inst, gen) end)
    end
    AU.OnFire = function(L, gen)
        local ch = Players.LocalPlayer.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not tool then return end
        if L.AutoTune and L.Target and AU.ActiveNow then
            local T = AU.T
            T.shots += 1
            local w = AU.WeaponStat(tool.Name:lower())
            w.shots += 1
        end
        if L.AutoCal then AU.Shot = {t = os.clock(), tool = tool, n = 0, done = false} end
    end
    -- Called once per lock start: owns every connection of the upgrades; the returned function disconnects all of them.
    AU.Start = function(L, gen)
        local S = {conns = {}}
        AU.S = S
        AU.Shot = nil
        S.conns[#S.conns + 1] = UserInputService.InputBegan:Connect(function(input)
            if not (State.Active and L.On and L.Gen == gen) then return end
            local ut = input.UserInputType
            if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then pcall(AU.OnFire, L, gen) end
        end)
        S.ensure = function() -- 10x/s: the (busy) workspace listener only exists while AutoCal is ON
            if L.AutoCal and not S.calConn then
                if (AU.CalN or 0) == 0 then AU.St.Cal = "calibrated 0 shots - fire a projectile weapon (hitscan weapons stay silent)" end
                S.calConn = workspace.DescendantAdded:Connect(function(inst)
                    local sh = AU.Shot
                    if not sh then return end
                    if os.clock() - sh.t > 0.3 then AU.Shot = nil return end
                    if sh.done or not inst:IsA("BasePart") then return end
                    pcall(AU.Candidate, L, sh, inst, gen)
                end)
            elseif (not L.AutoCal) and S.calConn then
                S.calConn:Disconnect() S.calConn = nil AU.Shot = nil
                AU.St.Cal = "calibration: off"
            end
        end
        S.stop = function()
            for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
            S.conns = {}
            if S.calConn then pcall(function() S.calConn:Disconnect() end) S.calConn = nil end
            AU.Shot = nil
            if AU.S == S then AU.S = nil end
        end
        return S
    end

    -- ---------- 7. AUTO-TUNE STATS ----------
    -- Counts only what can be measured on your side: time with a target, time the camera is within ~2 degrees of the aim point,
    -- time to acquire a target, and how many times YOU clicked while locked. No hit claims.
    local T = {active = 0, held = 0, aligned = 0, shots = 0, acqN = 0, acqSum = 0, W = {}, Wins = 0}
    AU.T = T
    AU.WeaponStat = function(key)
        local w = T.W[key]
        if not w then w = {held = 0, aligned = 0, shots = 0} T.W[key] = w end
        return w
    end
    AU.Suggest = function(L)
        local aligned = T.held > 0 and T.aligned / T.held or 0
        local acq = T.acqN > 0 and T.acqSum / T.acqN or nil
        local sug
        if T.held < 4 then
            sug = {text = "not enough time on targets in this window to suggest anything"}
        elseif aligned < 0.55 then
            if L.CurveAim then
                if L.CurveStyle ~= "Snappy" then sug = {k = "CurveStyle", v = "Snappy", text = ("you trail the target (%d%% on target): curve style Snappy"):format(math.floor(aligned * 100))}
                elseif L.CurveReactMs > 0 then sug = {k = "CurveReactMs", v = math.max(0, L.CurveReactMs - 30), text = ("you trail the target (%d%% on target): reaction delay %d ms"):format(math.floor(aligned * 100), math.max(0, L.CurveReactMs - 30))} end
            else
                sug = {k = "Smooth", v = math.min(1, math.floor((L.Smooth + 0.15) * 100 + 0.5) / 100), text = ("you trail the target (%d%% on target): raise Smooth to %.2f"):format(math.floor(aligned * 100), math.min(1, L.Smooth + 0.15))}
            end
        elseif acq and acq > 0.7 and L.ReacquireDelay > 0.1 then
            sug = {k = "ReacquireDelay", v = math.max(0, math.floor((L.ReacquireDelay - 0.1) * 100 + 0.5) / 100), text = ("slow to pick targets (%.2f s): lower the pause before locking"):format(acq)}
        elseif aligned > 0.95 and (not L.CurveAim) and L.Smooth > 0.85 then
            sug = {k = "Smooth", v = 0.6, text = ("on target %d%% of the time, very robotic: lower Smooth to 0.60"):format(math.floor(aligned * 100))}
        end
        if not sug or not sug.k then
            AU.Sug = nil
            AU.St.Tune = ("auto-tune window done: %s"):format(sug and sug.text or "settings look balanced, no change suggested")
        elseif L.ATApply then
            auSet(sug.k, sug.v)
            AU.Sug = nil
            AU.St.Tune = "auto-tune applied: " .. sug.text
        else
            AU.Sug = sug
            AU.St.Tune = "auto-tune suggestion: " .. sug.text .. "  (press Apply suggestion)"
        end
        T.Wins += 1
        T.active, T.held, T.aligned, T.shots, T.acqN, T.acqSum = 0, 0, 0, 0, 0, 0
    end
    AU.Apply = function()
        local s = AU.Sug
        if not (s and s.k) then return false end
        auSet(s.k, s.v)
        AU.St.Tune = "auto-tune applied: " .. s.text
        AU.Sug = nil
        return true
    end

    -- every frame after the step (also when the step returned early)
    AU.Post = function(L)
        local now = os.clock()
        if L.RecoilComp then
            local cam = workspace.CurrentCamera
            if cam then R.lp, R.ly = pitchYaw(cam.CFrame) end
        else
            R.lp = nil
        end
        local dtp = math.min(now - (T.at or now), 0.1)
        T.at = now
        if not L.AutoTune then
            if AU.St.Tune ~= "auto-tune: off" and not AU.Sug then AU.St.Tune = "auto-tune: off" end
            return
        end
        if AU.ActiveNow then
            T.active += dtp
            if L.Target and L.AimPart then
                T.held += dtp
                local w = AU.WeaponStat(AU.ToolKey or "(none)")
                w.held += dtp
                if AU.AlignedNow then T.aligned += dtp w.aligned += dtp end
                if AU.SeekFrom then
                    T.acqN += 1
                    T.acqSum += math.min(now - AU.SeekFrom, 5)
                    AU.SeekFrom = nil
                end
            else
                AU.SeekFrom = AU.SeekFrom or now
            end
            if T.active >= 60 then pcall(AU.Suggest, L) end
            if now - (AU.TuneTxtAt or 0) >= 1 and T.active > 0 then
                AU.TuneTxtAt = now
                if T.active < 60 and not AU.Sug then
                    AU.St.Tune = ("auto-tune: %d/60 s active | on target %d%% | acquire %s | your clicks while locked %d"):format(
                        math.floor(T.active), math.floor(T.held > 0 and T.aligned / T.held * 100 or 0), T.acqN > 0 and ("%.2f s"):format(T.acqSum / T.acqN) or "-", T.shots)
                end
            end
        else
            AU.SeekFrom = nil
        end
    end
    -- 10x/s with the target evaluation
    AU.Tick = function(L)
        if AU.S then AU.S.ensure() end
        local ch = Players.LocalPlayer.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        AU.ToolKey = tool and tool.Name:lower() or nil
    end
    AU.Reset = function()
        MLD = setmetatable({}, {__mode = "k"})
        vrCache = setmetatable({}, {__mode = "k"})
        CS.Stamp, CS.E0, CS.Arc = nil, 0, 0
        R.pp, R.py, R.lp, R.at, R.fireEnd = 0, 0, nil, nil, nil
        AU.VelSince, AU.SeekFrom, AU.ActiveNow, AU.AlignedNow, AU.Shot = nil, nil, false, false, nil
        T.at = nil
        AU.St.Move = "movement learning: waiting for a target"
    end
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
    local closing = math.clamp(State.AimX.Vel(pl, hrp):Dot(dir) / 20, 0, 1)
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
    local AX = State.AimX
    local pool = (L.Pinned and L.Pinned.Parent) and {L.Pinned} or AX.All("aim")
    local best, bestPart, bestScore
    local nowT, hurtPick = tick(), L.AutoPickHurt
    local coverBudget = 16 -- extra "is it behind cover" raycasts allowed per scan (keeps big servers cheap)
    local AU = State.AimU
    local vr = L.VisRay and AU ~= nil
    local ss = L.SmartScore and L.Mode == "Smart" and AU ~= nil
    local curScore, curPart
    local np = #pool
    local rot = 0
    if vr and np > 1 then AU.Rot = ((AU.Rot or 0) + 1) % np rot = AU.Rot end -- rotate the start so the raycast budget is shared fairly
    for ii = 1, np do
        local pl = pool[(ii - 1 + rot) % np + 1]
        if L.Pinned == pl or LockAllowed(L, pl) then
            local tChar = pl.Character
            local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if tHum and tHum.Health > 0 then
                local plist, vrVis
                if vr then
                    -- cheap pre-check (no raycast) so players far outside the circle cost nothing
                    local skip = false
                    local rp = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Head")
                    if rp and L.Pinned ~= pl then
                        if L.Scan360 then
                            skip = (rp.Position - cam.CFrame.Position).Magnitude > L.Range + 5
                        else
                            local sp0, on0 = cam:WorldToViewportPoint(rp.Position)
                            skip = not (on0 and sp0.Z > 0 and (L.Mode == "Distance" or L.Mode == "Health" or (Vector2.new(sp0.X, sp0.Y) - center).Magnitude <= L.Fov + 150))
                        end
                    end
                    if skip then
                        plist = {}
                    else
                        local sel, vv = AU.Select(L, cam, pl, tChar)
                        plist, vrVis = sel and {sel} or {}, vv
                    end
                else
                    plist = LockParts(L, tChar)
                end
                for _, part in ipairs(plist) do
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
                        if vr or (not L.Wall) or LockVisible(cam, part, tChar) then
                            local score
                            local dist = (part.Position - cam.CFrame.Position).Magnitude
                            if ss then
                                -- Smart target score: higher = better, stored negated so "lower wins" still holds; the switch margin is applied after the loop
                                local vis = true
                                if vr then vis = (vrVis ~= false)
                                elseif (not L.Wall) and L.CoverPenalty > 0 and coverBudget > 0 then coverBudget -= 1 vis = LockVisible(cam, part, tChar) end
                                score = -AU.Score(L, pl, tChar, tHum, sd, dist, myPos, vis, nowT)
                            elseif L.Mode == "Smart" then
                                -- lower = better: near the crosshair, close, low health, and dangerous to me
                                score = L.WCenter * (sd / math.max(L.Fov, 1)) + L.WDist * (dist / 300)
                                    + L.WHealth * (tHum.Health / math.max(tHum.MaxHealth, 1)) - L.WThreat * LockThreat(pl, myPos)
                                if vr then
                                    if L.CoverPenalty > 0 and not L.Wall and vrVis == false then score = score + L.CoverPenalty end -- (visibility already measured per part)
                                elseif (not L.Wall) and L.CoverPenalty > 0 and coverBudget > 0 then
                                    coverBudget -= 1
                                    if not LockVisible(cam, part, tChar) then score = score + L.CoverPenalty end -- behind cover = worse target
                                end
                                if L.WEasy > 0 then
                                    local r = tChar:FindFirstChild("HumanoidRootPart")
                                    if r then score = score + L.WEasy * math.clamp(AX.Vel(pl, r).Magnitude / 40, 0, 1) end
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
                                    if ss then score = score - 0.3 * rec elseif L.Mode == "Smart" then score = score - 0.8 * rec else score = score * (1 - 0.5 * rec) end
                                end
                            end
                            if pl == L.Target and (not curScore or score < curScore) then curScore, curPart = score, part end
                            if not bestScore or score < bestScore then best, bestPart, bestScore = pl, part, score end
                        end
                    end
                end
            end
        end
    end
    -- Smart target score switch margin: keep the current target unless a rival scores more than current * (1 + margin)
    if ss and best and L.Target and best ~= L.Target and curScore and bestScore then
        if -bestScore <= -curScore * (1 + math.max(L.SSMargin, 0)) then return L.Target, curPart end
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
    local AU = State.AimU
    local vr = L.VisRay and AU ~= nil
    local plist
    if vr then
        local sel = AU.Select(L, cam, pl, tChar) -- per-part raycast (cached 0.1 s, budgeted); nil = hidden and the Wall check is on
        plist = sel and {sel} or {}
    else
        plist = LockParts(L, tChar)
    end
    for _, part in ipairs(plist) do
        local sp, on = cam:WorldToViewportPoint(part.Position)
        local pinned = (L.Pinned == pl)
        local inFov = pinned or (L.Scan360 and (part.Position - cam.CFrame.Position).Magnitude <= L.Range * 1.1) or (on and sp.Z > 0 and (L.Mode == "Distance" or L.Mode == "Health" or (Vector2.new(sp.X, sp.Y) - center).Magnitude <= L.Fov * 1.4))
        if inFov and (vr or (not L.Wall) or LockVisible(cam, part, tChar)) then return part end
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
    local AX = State.AimX
    local put = AX.Put -- cached Drawing writes: nothing is written unless the value changed
    -- Optional "lock grabbed a target" sound (client-only Sound in SoundService).
    local lockSnd, lockSndAt = nil, 0
    local SND = {Ping = "rbxasset://sounds/electronicpingshort.wav", Click = "rbxasset://sounds/switch.wav", Snap = "rbxasset://sounds/snap.mp3"}
    local function playLockSound()
        local t = tick()
        if t - lockSndAt < 0.25 then return end
        lockSndAt = t
        pcall(function()
            if not (lockSnd and lockSnd.Parent) then
                lockSnd = Instance.new("Sound")
                lockSnd.Name = "JudoLockSound"
                lockSnd.Parent = game:GetService("SoundService")
            end
            lockSnd.SoundId = SND[L.LockSoundKind] or SND.Ping
            lockSnd.Volume = math.clamp(L.LockSoundVol, 0, 1)
            lockSnd:Play()
        end)
    end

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
        if ring then put(ring, "Visible", false) end
        if dot then put(dot, "Visible", false) end
        if label then put(label, "Visible", false) end
        L.LastAimPos = nil -- no target: the next target must not inherit a stale position (fake velocity)
    end
    local AU = State.AimU
    local auS
    if AU then
        pcall(AU.Reset)
        local okS, sObj = pcall(AU.Start, L, gen)
        if okS then auS = sObj end
    end
    L.Cleanup = function()
        if auS then pcall(auS.stop) auS = nil end -- aim upgrades: every connection they own (input, projectile listener)
        if AU then pcall(AU.Reset) end
        for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
        drawings = {}
        if lockSnd then pcall(function() lockSnd:Destroy() end) lockSnd = nil end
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
        AU.ActiveNow, AU.AlignedNow = false, false
        AU.rays = math.clamp(math.floor(L.VrBudget), 1, 40) -- raycast budget for this frame (visibility upgrade)
        -- 5. recoil compensation (camera only): runs before the aim so the lock starts from the corrected camera
        if L.RecoilComp and hum and hum.Health > 0 and not L.SpectateOn and not (State.Features.Freecam and State.Features.Freecam.Enabled) then AU.Recoil(L, cam) end

        -- Activation gates: hold-RMB mode and "only while zoomed in" (binoculars/scope lower the FOV).
        local active = true
        if L.Hold and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then active = false end
        if L.ZoomOnly and cam.FieldOfView > L.ZoomFov then active = false end
        if fovCircle then
            local showFov = active and (L.Mode == "Crosshair" or L.Mode == "Smart") and not L.Pinned and not L.Scan360 and not State.Features.FovDraw.On
            if showFov then
                put(fovCircle, "Radius", L.Fov)
                put(fovCircle, "Position", LockCenter(cam))
            end
            put(fovCircle, "Visible", showFov)
        end
        if not active then
            L.Target, L.AimPart = nil, nil
            hideAll() releaseFacing()
            if L.Info and tick() - lastEval > 0.3 then lastEval = tick() L.Info.Text = "idle (waiting for " .. (L.ZoomOnly and "zoom" or "hold RMB") .. ")" end
            return
        end
        -- Your own character is dead / respawning: nothing to aim from, and the death camera is not ours to move.
        if not hum or hum.Health <= 0 then
            L.Target, L.AimPart = nil, nil
            hideAll() releaseFacing()
            return
        end
        AU.ActiveNow = true -- (auto-tune stats count only frames where the lock is really running)
        -- Spectate and the hub's freecam own the camera: don't fight them (aiming data / ring still update).
        local camFree = not L.SpectateOn and not (State.Features.Freecam and State.Features.Freecam.Enabled)
        -- The pinned player left the server: drop the pin instead of keeping a dead reference around.
        if L.Pinned and not L.Pinned.Parent then
            L.Pinned = nil
            Notify("Pinned player left - auto targeting")
        end

        -- Re-evaluate the target 10x a second (raycasts aren't free).
        local now = tick()
        if L.ForceEval or now - lastEval >= 0.1 then
            L.ForceEval = false
            lastEval = now
            AU.Tick(L)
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
                    if pl and L.LockSound then playLockSound() end
                end
                L.Target, L.AimPart = pl, pt
            end
            if L.Info then
                local txt = L.Target and ("target: " .. L.Target.DisplayName .. (L.Pinned and " (pinned)" or "")) or "no enemy in view"
                if L.Info.Text ~= txt then L.Info.Text = txt end
            end
        end

        local target, part = L.Target, L.AimPart
        if not (target and part and part.Parent) then
            if target then L.ForceEval = true end -- the part vanished (respawn / destroyed): re-pick next frame, not in 0.1s
            L.Target, L.AimPart = nil, nil
            hideAll() releaseFacing()
            return
        end
        local tChar = target.Character
        local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
        if not (tHum and tHum.Health > 0 and part:IsDescendantOf(tChar)) then
            L.Target, L.AimPart = nil, nil
            L.NextAcquire = tick() + L.ReacquireDelay
            L.ForceEval = (tHum ~= nil and tHum.Health > 0) -- a respawned character with the old part: re-pick at once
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
        if L.VelTarget ~= target then L.VelTarget = target L.Vel = Vector3.zero L.VelSlow = Vector3.zero L.Acc = Vector3.zero L.LastAimPos = nil AU.VelSince = frameNow end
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
        local airborne
        if AX.IsD[target] then airborne = target.Air == true else airborne = tHum.FloorMaterial == Enum.Material.Air end
        local maxT = L.MaxPredict
        -- Lead = fixed delay (your setting + half ping) + projectile flight time, solved by 3 refinements
        -- because the flight time itself depends on where the target will be.
        local aim = part.Position
        local flight = 0
        local leadT = 0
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
            leadT = t
            if t > 0 then aim = LockLead(trkPos, vel, acc, airborne, g, t) + off else aim = p end
        end
        if pg > 0 and flight > 0 then aim = aim + Vector3.new(0, 0.5 * pg * flight * flight, 0) end -- aim above: the shot will drop
        -- 2. movement learning: when a strafe / stop-and-go pattern is confident, swap the straight-line sideways lead for the predicted reversals
        if L.MoveLearn then
            local d = AU.MLFeed(L, target, trkPos, camPos, frameNow)
            if d and leadT > 0.01 and d.conf >= L.MLConf then
                local x = AU.MLLateral(d, frameNow, leadT)
                if x then
                    local xs = d.lat:Dot(aim - (trkPos + off)) -- what the straight-line lead assumed
                    aim = aim + d.lat * math.clamp((x - xs) * math.min(1, d.conf + 0.15), -12, 12)
                    AU.MLUsedAt = frameNow
                end
            end
            if d and frameNow - (AU.StAt or 0) >= 0.5 then
                AU.StAt = frameNow
                AU.St.Move = (d.conf >= L.MLConf and "movement learning: pattern locked on " or "movement learning: watching ") .. target.DisplayName .. (" (confidence %d%%)"):format(math.floor(d.conf * 100))
            end
        end
        local hum_ = L.Humanize
        if hum_ > 0 then
            -- tiny slow wobble (about 0.6 stud at 100 studs at full strength), never random-jumpy
            local rel = cam.CFrame
            local dd = math.clamp((aim - camPos).Magnitude, 10, 300)
            local k = hum_ * 0.006 * dd
            aim = aim + rel.RightVector * (math.sin(frameNow * 2.3) * k) + rel.UpVector * (math.sin(frameNow * 3.1 + 1.7) * k)
        end
        local aimV = aim - camPos
        if L.Cam and camFree and aimV.Magnitude > 0.05 and aimV.X == aimV.X and aimV.Y == aimV.Y and aimV.Z == aimV.Z and math.abs(aimV.Unit.Y) < 0.9995 then -- (skips NaN and straight up/down, where lookAt is degenerate)
            local want = CFrame.lookAt(camPos, aim)
            if L.CurveAim then
                -- 4. human-curve path (replaces the plain smoothing below while ON; nil = reaction delay of a new target)
                local cf = AU.Curve(L, cam, want, dt, frameNow)
                if cf then cam.CFrame = cf end
            else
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
            end -- CurveAim off: the original smoothing above is untouched
        end
        if aimV.Magnitude > 0.05 and cam.CFrame.LookVector:Dot(aimV.Unit) > 0.9994 then AU.AlignedNow = true end -- within ~2 degrees (auto-tune stat)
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
        local rcol = AX.Col(L.RingColorIdx, RED)
        if ring then
            local rs = L.RingOn and show
            if rs then
                put(ring, "Radius", math.clamp(L.RingSize, 8, 60))
                put(ring, "Thickness", math.clamp(L.RingThick, 1, 5))
                put(ring, "Color", rcol)
                ring.Position = pos -- (moves every frame: written directly)
            end
            put(ring, "Visible", rs)
        end
        if dot then
            local ds = L.DotOn and show
            if ds then put(dot, "Color", rcol) dot.Position = pos end
            put(dot, "Visible", ds)
        end
        if label and not L.LabelOn then
            put(label, "Visible", false)
        elseif label then
            if frameNow - (L.LabelAt or 0) >= 0.1 or L.LabelFor ~= target then -- text only changes 10x/s: no string built every frame
                L.LabelAt, L.LabelFor = frameNow, target
                L.LabelTxt = ("%s  %d studs  HP %d"):format(target.DisplayName, hrp and math.floor((hrp.Position - part.Position).Magnitude) or 0, math.floor(tHum.Health))
            end
            put(label, "Size", math.clamp(L.LabelSize, 10, 20))
            put(label, "Text", show and L.LabelTxt or ("<< " .. L.LabelTxt))
            if show then
                label.Position = pos + Vector2.new(0, 28)
            else
                -- target is off-screen (behind you in 360 mode): park the label at the screen edge pointing their way
                local rel = cam.CFrame:PointToObjectSpace(aim)
                local dir = Vector2.new(rel.X, -rel.Y)
                if dir.Magnitude < 0.01 then dir = Vector2.new(0, 1) end
                local vp = cam.ViewportSize
                label.Position = LockCenter(cam) + dir.Unit * (math.min(vp.X, vp.Y) * 0.4)
            end
            put(label, "Visible", true)
        end
    end

    -- The per-frame work is wrapped in pcall: one bad frame (a player leaving mid-scan, a missing part...)
    -- can no longer kill the lock - it logs, drops the target and carries on next frame.
    local function runStep()
        L.LastTick = tick()
        local ok, err = pcall(step)
        if AU then pcall(AU.Post, L) end -- recoil baseline (camera after OUR writes) + auto-tune stats; also after early returns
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
    local AX = State.AimX
    local lastKey, txtAt = {}, {} -- per player: what the text was built from / when its text was last rebuilt
    local function frame()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local me, camPos, tnow = Players.LocalPlayer, cam.CFrame.Position, tick()
        for _, pl in ipairs(AX.All("esp")) do
            if pl ~= me then
                local ch = pl.Character
                local head = ch and ch:FindFirstChild("Head")
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if head and hum and hum.Health > 0 then
                    local sp, on = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 2, 0))
                    local d = labels[pl]
                    if not d then
                        d = Drawing.new("Text")
                        d.Size = 13 d.Center = true d.Outline = true d.Transparency = 1 d.Visible = false
                        labels[pl] = d
                    end
                    if on and sp.Z > 0 then
                        -- text is rebuilt at most 4x a second (and only if something in it changed): no string work every frame
                        if tnow - (txtAt[pl] or 0) >= 0.25 then
                            txtAt[pl] = tnow
                            local team, why, conf = LockTeamInfo(pl)
                            local warn = (not team) and LockThreat(pl, camPos) > 0.85 and (head.Position - camPos).Magnitude < 250
                            local locked = (L.Target == pl)
                            local low = (conf ~= nil and conf < 0.4)
                            local k = lastKey[pl]
                            if not k then k = {} lastKey[pl] = k end
                            if k.team ~= team or k.why ~= why or k.low ~= low or k.locked ~= locked or k.warn ~= warn or k.dn ~= pl.DisplayName then
                                k.team, k.why, k.low, k.locked, k.warn, k.dn = team, why, low, locked, warn, pl.DisplayName
                                local tag = AX.IsN[pl] and "NPC" or (team and "TEAM" or "ENEMY")
                                d.Text = ("%s [%s%s - %s]%s%s"):format(pl.DisplayName, tag, low and "?" or "", why or "?", locked and "  <<< LOCKED" or "", warn and "  ! FACING YOU" or "")
                                local colNow = AX.IsN[pl] and AX.Col(State.Features.Esp.NpcColor, RED) or (team and GREEN or RED)
                                if lastCol[pl] ~= colNow then lastCol[pl] = colNow d.Color = colNow end
                            end
                        end
                        d.Position = Vector2.new(sp.X, sp.Y)
                        d.Visible = true
                    else
                        d.Visible = false
                    end
                else
                    kill(pl) lastKey[pl] = nil txtAt[pl] = nil
                end
            end
        end
        for pl in pairs(labels) do if not pl.Parent then kill(pl) lastKey[pl] = nil txtAt[pl] = nil end end
    end
    task.spawn(function()
        while State.Active and L.EspOn and L.EspGen == gen do
            RunService.RenderStepped:Wait()
            pcall(frame) -- one bad frame (player leaving mid-loop, Drawing hiccup) must not kill the tags or skip cleanup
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
    local AX = State.AimX
    local cTeam, cEnemy, cLock, cNpc = GREEN, RED, YELLOW, YELLOW -- re-read from the colour settings every frame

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
        put(s, k, "From", a) put(s, k, "To", b) put(s, k, "Color", col) put(s, k, "Transparency", tr) put(s, k, "Thickness", E.Thickness) put(s, k, "Visible", true)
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
                x.FillTransparency = math.clamp(E.ChamFill, 0, 1)
                x.OutlineTransparency = 0
                x.Adornee = ch
                x.Parent = holder or ch
                return x
            end)
            h = ok and hl or nil
            chams[pl] = h
        end
        if h then
            local ft = math.clamp(E.ChamFill, 0, 1)
            if h.FillTransparency ~= ft then h.FillTransparency = ft end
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
        local isNpc = AX.IsN[pl] == true
        if not (hum and root and hum.Health > 0) or dist > E.MaxDist or (E.EnemiesOnly and team) then
            if s and s.mode then hideSlot(s) s.mode = nil end
            setCham(pl, ch, RED, false)
            return
        end
        s = s or getSlot(pl)
        local locked = (lockTarget == pl)
        local teamCol = locked and cLock or (isNpc and cNpc or (team and cTeam or cEnemy))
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
            elseif E.ColorMode == "Distance" then col = cEnemy:Lerp(BLUE, math.clamp(dist / math.max(E.MaxDist, 1), 0, 1)) end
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
            put(s, "name", "Size", math.clamp(E.TextSize, 10, 20))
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
            put(s, "tracer", "Thickness", E.Thickness)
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
                cTeam, cEnemy = AX.Col(E.TeamColor, GREEN), AX.Col(E.EnemyColor, RED)
                cLock, cNpc = AX.Col(E.LockedColor, YELLOW), AX.Col(E.NpcColor, YELLOW)
                local okL, list = pcall(AX.All, "esp")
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
        if why == "no team info" then
            -- a player who only just joined / respawned has no readable signals yet: don't shoot until they have had a few seconds to load
            local j = LockTeamCache.Join[pl]
            if j and j > 0 and tick() - j < 4 then return false end
        end
        return true
    end
    local AX = State.AimX
    local filt, filtChar = {}, nil
    local seenAt, seenPl, wait = nil, nil, 0
    local lastShot, shots, pauseUntil, holdStart = 0, 0, 0, 0
    local tickSnd
    local function tickSound()
        pcall(function()
            if not (tickSnd and tickSnd.Parent) then
                tickSnd = Instance.new("Sound")
                tickSnd.Name = "JudoTriggerTick"
                tickSnd.SoundId = "rbxasset://sounds/switch.wav"
                tickSnd.Volume = 0.25
                tickSnd.Parent = game:GetService("SoundService")
            end
            tickSnd:Play()
        end)
    end
    local function reset() seenAt, seenPl = nil, nil shots = 0 release() end
    local function frame()
        -- never fire while the hub window is open (the click would hit your own menu) or while typing
        if State.Visible or UserInputService:GetFocusedTextBox() then reset() return end
        if T.NeedRMB and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then reset() return end
        local cam = workspace.CurrentCamera
        local char = Players.LocalPlayer.Character
        if not (cam and char) then reset() return end
        local myHum = char:FindFirstChildOfClass("Humanoid")
        if not (myHum and myHum.Health > 0) then reset() return end -- dead: never click
        if filtChar ~= char then filtChar = char filt[1] = char params.FilterDescendantsInstances = filt end -- (no new table every frame)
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
            -- walk up through nested Models (armour, rigs) until one is a player character / practice dummy / NPC
            local model = res.Instance:FindFirstAncestorOfClass("Model")
            local pl = model and AX.PlayerOf(model, "trigger")
            while model and not pl do
                model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
                pl = model and AX.PlayerOf(model, "trigger")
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
            release() -- a held button must not carry over onto a different target
        end
        if now - seenAt < wait or now < pauseUntil then
            if T.Holding and now < pauseUntil then release() end
            return
        end
        if T.Hold and mouse1press then
            if not T.Holding then T.Holding = true holdStart = now pcall(mouse1press) if T.Sound then tickSound() end end
            if T.HoldBurst > 0 and now - holdStart >= T.HoldBurst / 1000 then
                release()
                pauseUntil = now + T.BurstPause / 1000 -- burst over: rest before the next one
            end
        elseif now - lastShot >= 1 / math.max(T.Rate, 1) then
            lastShot = now
            click()
            if T.Sound then tickSound() end
            shots += 1
            if T.Burst > 0 and shots >= T.Burst then
                shots = 0
                pauseUntil = now + T.BurstPause / 1000
            end
        end
    end
    task.spawn(function()
        while State.Active and T.On and T.Gen == gen do
            RunService.Heartbeat:Wait()
            pcall(frame)
        end
        release()
        if tickSnd then pcall(function() tickSnd:Destroy() end) end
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
                    for _, pl in ipairs(State.AimX.All("hud")) do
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
        local scanAt = 0
        local function markFrame()
                    local cam = workspace.CurrentCamera
                    if not cam then return end
                    local now = tick()
                    local life = math.clamp(L.MarkerSecs, 2, 30)
                    -- data update 4x a second (raycasts), drawing every frame
                    if now - scanAt >= 0.25 then
                        scanAt = now
                        local camPos = cam.CFrame.Position
                        local casts = 0
                        local present = {}
                        for _, pl in ipairs(State.AimX.All("hud")) do
                            if pl ~= Players.LocalPlayer then
                                local uid = pl.UserId
                                present[uid] = true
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
                        for uid in pairs(track) do if not present[uid] then track[uid] = nil end end -- left the server: forget them
                        for uid in pairs(lastHurt) do if not present[uid] then lastHurt[uid] = nil end end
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
                                    d.Transparency = math.floor(math.clamp(1 - age / life, 0.15, 1) * 20) / 20
                                    d.Position = Vector2.new(sp.X, sp.Y)
                                    d.Visible = true
                                else
                                    d.Visible = false
                                end
                            end
                        end
                    end
        end
        task.spawn(function()
            while State.Active and L.MarkersOn and mkGen == gen do
                RunService.RenderStepped:Wait()
                pcall(markFrame)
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
                        for _, pl in ipairs(State.AimX.All("hud")) do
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

-- ===== NPC TARGETS (generic: any Humanoid model that is not a player and not you) =====
-- Switch on State.Features.Npc.Include. NPCs become extra "players" for aim lock / ESP / trigger / HUD (each with its own
-- sub-switch), always counted as enemies, labelled "[NPC] name" and coloured with Esp.NpcColor. Nothing is sent anywhere.
do
    local AX, N = State.AimX, State.Features.Npc
    local pend, scanned, lastFilter, seq = {}, false, nil, 0
    local function accept(model)
        if AX.NpcOf[model] or AX.ByModel[model] then return false end
        if not model:IsDescendantOf(workspace) then return false end
        local lpc = Players.LocalPlayer.Character
        if lpc and (model == lpc or model:IsDescendantOf(lpc)) then return false end
        if Players:GetPlayerFromCharacter(model) then return false end
        if model:FindFirstAncestorOfClass("Model") and AX.NpcOf[model:FindFirstAncestorOfClass("Model")] then return false end
        local nm = model.Name
        if nm:sub(1, 4) == "Judo" then return false end -- this hub's own clones / dummies
        local inv = State.Features.Invis
        if inv and (model == inv.Ghost or model == inv.Real) then return false end
        local f = N.Filter
        if type(f) == "string" and f ~= "" and not nm:lower():find(f:lower(), 1, true) then return false end
        return model:FindFirstChild("HumanoidRootPart") ~= nil
    end
    local function remove(n)
        local i = table.find(AX.Npcs, n)
        if i then table.remove(AX.Npcs, i) end
        local m = n.Character
        if m then AX.NpcOf[m] = nil AX.ByModel[m] = nil end
        n.Parent, n.Character = nil, nil
        AX.Bump()
        N.Count = #AX.Npcs
    end
    local function consider(hum)
        local model = hum.Parent
        if not (model and model:IsA("Model")) then return true end -- not a rig: forget it
        if #AX.Npcs >= 40 then return true end
        if not accept(model) then return AX.NpcOf[model] ~= nil or AX.ByModel[model] ~= nil or not model:IsDescendantOf(workspace) end
        seq += 1
        local n = {Name = model.Name, DisplayName = "[NPC] " .. model.Name, UserId = -1000 - seq, Character = model, Parent = true, Vel = Vector3.zero}
        AX.IsN[n] = true
        AX.NpcOf[model] = n
        AX.ByModel[model] = n
        AX.Npcs[#AX.Npcs + 1] = n
        AX.Bump()
        N.Count = #AX.Npcs
        return true
    end
    AX.ClearNpcs = function()
        for i = #AX.Npcs, 1, -1 do remove(AX.Npcs[i]) end
        pend, scanned = {}, false
    end
    table.insert(State.Connections, workspace.DescendantAdded:Connect(function(d)
        if N.Include and d.ClassName == "Humanoid" then pend[d] = tick() end
    end))
    local function sweep()
        if not N.Include then
            if #AX.Npcs > 0 or scanned then AX.ClearNpcs() end
            return
        end
        local filt = type(N.Filter) == "string" and N.Filter:lower() or ""
        if filt ~= lastFilter then lastFilter = filt scanned = false end
        if not scanned then
            scanned = true
            local all = workspace:GetDescendants() -- one full scan when switched on; later changes arrive through DescendantAdded
            for i = 1, #all do
                local d = all[i]
                if d.ClassName == "Humanoid" then pend[d] = tick() end
                if i % 4000 == 0 then task.wait() end
            end
        end
        local now = tick()
        for hum, t0 in pairs(pend) do
            local done = hum.Parent == nil or consider(hum)
            -- a rig that is still being built (no root yet) is retried for 10 s
            if done or now - t0 > 10 then pend[hum] = nil end
        end
        -- drop NPCs that were removed, became players, or no longer match the filter
        for i = #AX.Npcs, 1, -1 do
            local n = AX.Npcs[i]
            local m = n.Character
            local keep = m and m.Parent and m:IsDescendantOf(workspace) and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")
                and not Players:GetPlayerFromCharacter(m)
            if keep and filt ~= "" and not m.Name:lower():find(filt, 1, true) then keep = false end
            if not keep then remove(n) end
        end
    end
    task.spawn(function()
        while State.Active do
            task.wait(1)
            if State.Active then pcall(sweep) end
        end
    end)
end

-- ===== OFFLINE PRACTICE DUMMIES (client-only; only you see them) =====
-- Toggle: State.Features.Dummy.Toggle()   Stop: .Stop()   Kill the nearest one (test death handling): .Kill()
-- Rigs live in their own workspace folder "JudoPracticeDummies" that is created locally, so the server and other players never see
-- it. They are anchored rigs moved by this script, labelled "PRACTICE DUMMY - only you see this", always test ENEMIES (never part of
-- the team engine), and are removed by Stop / Panic / unload / another player joining (when AloneOnly). Optionally they throw
-- harmless client-only orbs at you so Dodge can be tested.
do
    local AX, D = State.AimX, State.Features.Dummy
    local FOLDER = "JudoPracticeDummies"
    local folder
    local orbs = {}
    local rayP = RaycastParams.new()
    rayP.FilterType = Enum.RaycastFilterType.Exclude
    rayP.RespectCanCollide = true
    local rayList = {}
    local COLS = {Color3.fromRGB(235, 120, 90), Color3.fromRGB(110, 170, 235), Color3.fromRGB(150, 220, 130), Color3.fromRGB(230, 200, 100), Color3.fromRGB(190, 140, 230), Color3.fromRGB(240, 150, 200)}
    local MIXED = {"Wander", "Strafe", "Stand", "Wander", "Strafe", "Stand"}

    local function groundY(x, z, aroundY)
        rayList[1] = folder
        rayList[2] = Players.LocalPlayer.Character
        rayP.FilterDescendantsInstances = rayList
        local r = workspace:Raycast(Vector3.new(x, aroundY + 25, z), Vector3.new(0, -90, 0), rayP)
        return r and r.Position.Y or nil
    end
    local function mkPart(model, name, size, off, col)
        local p = Instance.new("Part")
        p.Name, p.Size, p.Anchored, p.CanCollide, p.CanTouch = name, size, true, false, false
        p.Material = Enum.Material.SmoothPlastic
        p.Color = col
        p.CFrame = CFrame.new(off)
        p.Parent = model
        return p
    end
    local function buildRig(d, cf)
        local col = COLS[(d.Index - 1) % #COLS + 1]
        local model = Instance.new("Model")
        model.Name = "JudoDummy" .. d.Index
        local root = mkPart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, col)
        root.Transparency = 1
        mkPart(model, "UpperTorso", Vector3.new(2, 2.2, 1), Vector3.new(0, 1.1, 0), col)
        local head = mkPart(model, "Head", Vector3.new(1.6, 1, 1), Vector3.new(0, 2.7, 0), Color3.fromRGB(240, 220, 190))
        mkPart(model, "LeftArm", Vector3.new(0.8, 2.2, 0.8), Vector3.new(-1.4, 1.1, 0), col)
        mkPart(model, "RightArm", Vector3.new(0.8, 2.2, 0.8), Vector3.new(1.4, 1.1, 0), col)
        mkPart(model, "LeftLeg", Vector3.new(0.9, 3, 0.9), Vector3.new(-0.5, -1.5, 0), col)
        mkPart(model, "RightLeg", Vector3.new(0.9, 3, 0.9), Vector3.new(0.5, -1.5, 0), col)
        local hum = Instance.new("Humanoid")
        hum.MaxHealth = 100
        hum.Health = math.random(60, 100)
        hum.WalkSpeed = 0
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        pcall(function() hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end)
        hum.Parent = model
        local bb = Instance.new("BillboardGui")
        bb.Name = "JudoDummyTag"
        bb.Size = UDim2.fromOffset(220, 22)
        bb.StudsOffset = Vector3.new(0, 1.6, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = 400
        local tl = Instance.new("TextLabel")
        tl.Size = UDim2.fromScale(1, 1)
        tl.BackgroundTransparency = 1
        tl.Text = "PRACTICE DUMMY - only you see this"
        tl.TextColor3 = Color3.fromRGB(255, 255, 255)
        tl.TextStrokeTransparency = 0
        tl.TextSize = 12
        tl.Font = Enum.Font.GothamBold
        tl.Parent = bb
        bb.Parent = head
        if D.Tools and d.Index % 2 == 0 then
            local tool = Instance.new("Tool")
            tool.Name = "Practice Blaster"
            tool.RequiresHandle = false
            tool.CanBeDropped = false
            tool.Parent = model
        end
        model.PrimaryPart = root
        model:PivotTo(cf)
        model.Parent = folder
        d.Character, d.Root, d.Hum = model, root, hum
        AX.ByModel[model] = d
        return model
    end
    local function freeRig(d)
        local m = d.Character
        if m then
            AX.ByModel[m] = nil
            pcall(function() m:Destroy() end)
        end
        d.Character, d.Root, d.Hum = nil, nil, nil
        d.Vel, d.Air = Vector3.zero, false
    end
    local function spawnRig(d, center)
        local ang = math.random() * math.pi * 2
        local r = math.max(15, D.Radius * (0.4 + 0.6 * math.random()))
        local x, z = center.X + math.cos(ang) * r, center.Z + math.sin(ang) * r
        local gy = groundY(x, z, center.Y)
        local y = (gy or (center.Y - 3)) + 3
        d.Pos, d.Y, d.GY, d.GAt = Vector3.new(x, y, z), y, gy, 0
        d.Face = Vector3.new(center.X - x, 0, center.Z - z)
        d.Mode = (D.Behave == "Mixed" or D.Behave == nil) and MIXED[(d.Index - 1) % #MIXED + 1] or D.Behave
        d.Way, d.Wait, d.Dir, d.FlipAt = nil, math.random() * 1.5, (math.random() < 0.5) and 1 or -1, 0
        d.Dist = math.clamp(D.Radius * (0.35 + 0.4 * math.random()), 15, D.Radius)
        d.SpeedMul = 0.7 + 0.5 * math.random()
        d.HopAt, d.HopT = tick() + 2 + math.random() * 3, nil
        d.ShootAt = tick() + 1 + math.random() * (D.ShotEvery or 3)
        d.DieAt = D.Respawn and (tick() + math.max(8, D.RespawnSecs) * (0.6 + 0.8 * math.random())) or math.huge
        d.DeadUntil, d.RespawnAt, d.LastHop = nil, nil, nil
        d.Vel, d.Air = Vector3.zero, false
        buildRig(d, CFrame.lookAt(d.Pos, d.Pos + (d.Face.Magnitude > 0.1 and d.Face or Vector3.new(0, 0, -1))))
    end

    local function killRig(d, now)
        local m, h = d.Character, d.Hum
        if not (m and h) then return end
        pcall(function() h.Health = 0 end)
        for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Transparency = 0.6 end end
        d.DeadUntil = now + 1.5
        d.Vel = Vector3.zero
    end

    local function removeDummy(d)
        freeRig(d)
        d.Parent = nil
        AX.IsD[d] = nil
        local i = table.find(AX.Dummies, d)
        if i then table.remove(AX.Dummies, i) end
        AX.Bump()
    end
    local function addDummy()
        local idx = 1
        local used = {}
        for _, x in ipairs(AX.Dummies) do used[x.Index] = true end
        while used[idx] do idx += 1 end
        local d = {Index = idx, Name = "JudoDummy" .. idx, DisplayName = "Practice Dummy " .. idx .. " (only you)", UserId = -idx, Parent = folder, Vel = Vector3.zero, Air = false}
        AX.IsD[d] = true
        AX.Dummies[#AX.Dummies + 1] = d
        d.RespawnAt = 0 -- spawned on the next step
        AX.Bump()
        return d
    end

    local function fireOrb(d, root, me, now)
        if #orbs >= 12 then return end
        local p = Instance.new("Part")
        p.Name = "JudoDummyOrb"
        p.Shape = Enum.PartType.Ball
        p.Size = Vector3.new(1.2, 1.2, 1.2)
        p.Material = Enum.Material.Neon
        p.Color = Color3.fromRGB(255, 140, 40)
        p.Anchored, p.CanCollide, p.CanTouch = true, false, false
        local from = root.Position + Vector3.new(0, 1.5, 0)
        local aimAt = me + Vector3.new((math.random() - 0.5) * 6, (math.random() - 0.5) * 2, (math.random() - 0.5) * 6)
        local dir = aimAt - from
        if dir.Magnitude < 1 then return end
        p.CFrame = CFrame.new(from)
        p.Parent = folder
        orbs[#orbs + 1] = {p = p, v = dir.Unit * math.clamp(D.ShotSpeed, 20, 150), t = now}
    end

    local function step(dt, now)
        local lp = Players.LocalPlayer
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local me = myHrp and myHrp.Position
        local R = math.clamp(D.Radius, 15, 120)
        for _, d in ipairs(AX.Dummies) do
            local m = d.Character
            if not m then
                -- (re)spawn once the respawn timer is up and we know where you are
                if me and d.RespawnAt and now >= d.RespawnAt then spawnRig(d, me) end
            elseif not (m.Parent and d.Root and d.Root.Parent) then
                freeRig(d) d.RespawnAt = now + 1 -- something destroyed the rig: build a fresh one
            elseif d.DeadUntil then
                if now >= d.DeadUntil then freeRig(d) d.DeadUntil = nil d.RespawnAt = now + 2 end
            elseif now >= d.DieAt then
                killRig(d, now)
            elseif me then
                local pos = d.Pos
                local flatToMe = Vector3.new(me.X - pos.X, 0, me.Z - pos.Z)
                local distMe = flatToMe.Magnitude
                local speed = D.Speed * d.SpeedMul
                local mode = d.Mode
                if D.Behave ~= "Mixed" and D.Behave ~= nil then mode = D.Behave end
                local vel = Vector3.zero
                local standing = true
                if mode == "Wander" then
                    if d.Wait > 0 then
                        d.Wait -= dt
                    else
                        if not d.Way or (Vector3.new(d.Way.X - pos.X, 0, d.Way.Z - pos.Z)).Magnitude < 2 then
                            if d.Way then d.Way = nil d.Wait = 0.5 + math.random() * 1.5
                            else
                                local a = math.random() * math.pi * 2
                                local r = 12 + math.random() * (R - 12)
                                d.Way = Vector3.new(me.X + math.cos(a) * r, 0, me.Z + math.sin(a) * r)
                            end
                        end
                        if d.Way then
                            local to = Vector3.new(d.Way.X - pos.X, 0, d.Way.Z - pos.Z)
                            if to.Magnitude > 0.1 then vel = to.Unit * speed standing = false end
                        end
                    end
                elseif mode == "Strafe" then
                    if now >= d.FlipAt then d.Dir = -d.Dir d.FlipAt = now + 0.5 + math.random() * 1.1 end
                    if distMe > 0.1 then
                        local radial = flatToMe.Unit
                        local tang = Vector3.new(-radial.Z, 0, radial.X) * d.Dir
                        local push = math.clamp((distMe - d.Dist) * 0.8, -speed, speed)
                        vel = tang * speed + radial * push
                        standing = false
                    end
                end
                if vel.Magnitude > speed + 4 then vel = vel.Unit * (speed + 4) end
                -- keep to the leash around you
                if distMe > R + 15 and distMe > 0.1 then vel = flatToMe.Unit * speed d.Way = nil standing = false end
                local nx, nz = pos.X + vel.X * dt, pos.Z + vel.Z * dt
                -- ground (re-read 5x a second): never walk off a ledge into the void
                if now - d.GAt > 0.2 then
                    d.GAt = now
                    local gy = groundY(nx, nz, d.Y)
                    if gy and gy + 3 < d.Y - 14 or (not gy and (vel.X ~= 0 or vel.Z ~= 0)) then
                        nx, nz = pos.X, pos.Z -- would fall: stay and pick another waypoint
                        d.Way, d.Wait = nil, 0.3
                        vel = Vector3.zero
                    elseif gy then
                        d.GY = gy
                    end
                end
                -- hopping (airborne test) except for the pure "Stand" setting
                local hop = 0
                if D.Behave ~= "Stand" then
                    if d.HopT then
                        local k = (now - d.HopT) / 0.7
                        if k >= 1 then d.HopT = nil d.HopAt = now + 2.5 + math.random() * 3 else hop = 4 * math.sin(math.pi * k) end
                    elseif now >= d.HopAt then
                        d.HopT = now
                    end
                end
                d.Air = hop > 0.05
                local wantY = (d.GY or (me.Y - 3)) + 3
                d.Y = d.Y + (wantY - d.Y) * math.min(1, dt * 12)
                local newPos = Vector3.new(nx, d.Y + hop, nz)
                local sdt = math.max(dt, 1 / 240)
                d.Vel = (newPos - Vector3.new(pos.X, d.Pos.Y + (d.LastHop or 0), pos.Z)) / sdt
                d.LastHop = hop
                d.Pos = Vector3.new(nx, d.Y, nz)
                -- facing: toward you when standing / strafing (so "facing you" checks can be tested), else the way it walks
                local face = d.Face
                if D.FaceMe and (standing or mode == "Strafe") then
                    if flatToMe.Magnitude > 0.1 then face = flatToMe end
                elseif vel.Magnitude > 0.5 then
                    face = Vector3.new(vel.X, 0, vel.Z)
                end
                d.Face = face
                if face.Magnitude < 0.01 then face = Vector3.new(0, 0, -1) end
                m:PivotTo(CFrame.lookAt(newPos, newPos + Vector3.new(face.X, 0, face.Z)))
                -- orbs
                if D.Shoot and now >= d.ShootAt then
                    d.ShootAt = now + math.max(1, D.ShotEvery) * (0.7 + 0.6 * math.random())
                    if distMe <= 90 then fireOrb(d, d.Root, me, now) end
                end
            end
        end
        -- move / expire orbs
        for i = #orbs, 1, -1 do
            local o = orbs[i]
            local p = o.p
            if not p.Parent or now - o.t > 2.5 or (me and (p.Position - me).Magnitude < 1.5) then
                pcall(function() p:Destroy() end)
                table.remove(orbs, i)
            else
                p.CFrame = CFrame.new(p.Position + o.v * dt)
            end
        end
    end

    D.Stop = function()
        local was = D.On
        D.On = false
        D.Gen += 1
        for i = #AX.Dummies, 1, -1 do removeDummy(AX.Dummies[i]) end
        AX.Dummies = {}
        for _, o in ipairs(orbs) do pcall(function() o.p:Destroy() end) end
        orbs = {}
        if folder then pcall(function() folder:Destroy() end) folder = nil end
        AX.DummyFolder = nil
        D.Status = "off"
        AX.Bump()
        return was
    end
    D.Kill = function()
        local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local best, bd
        for _, d in ipairs(AX.Dummies) do
            if d.Character and not d.DeadUntil then
                local dd = me and (d.Root.Position - me.Position).Magnitude or 0
                if not bd or dd < bd then best, bd = d, dd end
            end
        end
        if best then best.DieAt = 0 return true end
        return false
    end
    D.Toggle = function()
        if D.On then D.Stop() Notify("Practice dummies off") return false end
        if D.AloneOnly and #Players:GetPlayers() > 1 then
            Notify("Practice dummies only run when you are alone in the server (turn off 'Only when alone' to allow it)")
            return false
        end
        for _, c in ipairs(workspace:GetChildren()) do -- leftovers from an older hub load
            if c.Name == FOLDER then pcall(function() c:Destroy() end) end
        end
        folder = Instance.new("Folder")
        folder.Name = FOLDER
        folder.Parent = workspace
        AX.DummyFolder = folder
        D.On = true
        D.Gen += 1
        local gen = D.Gen
        D.Status = "starting"
        Notify("Practice dummies ON - client-only, only you see them")
        task.spawn(function()
            local last, syncAt, aloneAt = tick(), 0, 0
            while State.Active and D.On and D.Gen == gen do
                RunService.Heartbeat:Wait()
                local now = tick()
                local dt = math.min(now - last, 0.1)
                last = now
                local ok, err = pcall(function()
                    if now - syncAt >= 0.5 then
                        syncAt = now
                        local want = math.clamp(math.floor(D.Count), 1, 6)
                        while #AX.Dummies < want do addDummy() end
                        while #AX.Dummies > want do removeDummy(AX.Dummies[#AX.Dummies]) end
                        D.Status = #AX.Dummies .. " dummies (only you see them)"
                    end
                    if D.AloneOnly and now - aloneAt >= 1 then
                        aloneAt = now
                        if #Players:GetPlayers() > 1 then
                            D.Stop()
                            Notify("Practice dummies removed: another player joined")
                            return
                        end
                    end
                    if D.On and D.Gen == gen then step(dt, now) end
                end)
                if not ok then warn("[Judo Hub] practice dummy hiccup: " .. tostring(err)) task.wait(0.5) end
            end
            if D.Gen == gen then D.Stop() end -- hub unloading: never leave rigs behind
        end)
        return true
    end
end

-- ===== CROSSHAIR OVERLAY (client-only Drawing; Style / size / gap / thickness / colour / alpha / outline) =====
do
    local X, AX = State.Features.Crosshair, State.AimX
    X.Stop = function()
        X.On = false
        X.Gen += 1
        if X.Cleanup then pcall(X.Cleanup) X.Cleanup = nil end
    end
    X.Toggle = function()
        if X.On then X.Stop() return false end
        if not Drawing then Notify("This executor has no Drawing library") return false end
        X.On = true
        X.Gen += 1
        local gen = X.Gen
        local all = {}
        local function mk(kind, props)
            local ok, d = pcall(function()
                local o = Drawing.new(kind)
                for k, v in pairs(props) do o[k] = v end
                return o
            end)
            if ok then all[#all + 1] = d return d end
            return nil
        end
        local BLACK = Color3.fromRGB(0, 0, 0)
        -- outlines first so the coloured shapes draw on top of them
        local outL, arms = {}, {}
        for i = 1, 4 do outL[i] = mk("Line", {Thickness = 3, Color = BLACK, Transparency = 1, Visible = false}) end
        local circOut = mk("Circle", {NumSides = 48, Filled = false, Thickness = 3, Color = BLACK, Transparency = 1, Visible = false})
        local dotOut = mk("Circle", {NumSides = 16, Filled = true, Color = BLACK, Transparency = 1, Visible = false})
        for i = 1, 4 do arms[i] = mk("Line", {Thickness = 1, Transparency = 1, Visible = false}) end
        local circ = mk("Circle", {NumSides = 48, Filled = false, Thickness = 1, Transparency = 1, Visible = false})
        local dot = mk("Circle", {NumSides = 16, Filled = true, Transparency = 1, Visible = false})
        X.Cleanup = function()
            for _, d in ipairs(all) do pcall(function() d:Remove() end) end
            all = {}
        end
        local put = AX.Put
        local CROSS = {Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0)}
        local s2 = 0.70710678
        local DIAG = {Vector2.new(-s2, -s2), Vector2.new(s2, -s2), Vector2.new(-s2, s2), Vector2.new(s2, s2)}
        local function frame()
            local cam = workspace.CurrentCamera
            if not cam then return end
            local vp = cam.ViewportSize
            local c = Vector2.new(vp.X / 2, vp.Y / 2)
            local style = X.Style
            local size = math.clamp(X.Size, 2, 40)
            local gap = math.clamp(X.Gap, 0, 20)
            local th = math.clamp(X.Thickness, 1, 4)
            local alpha = math.clamp(X.Alpha / 100, 0.1, 1)
            local LK = State.Features.LockOn
            local col = AX.Col(X.ColorIdx, Color3.fromRGB(80, 255, 120))
            if X.TargetColor and LK.On and LK.Target then col = AX.Col(2, col) end
            local lines = (style == "Cross" or style == "X")
            local dirs = (style == "X") and DIAG or CROSS
            for i = 1, 4 do
                local a, o = arms[i], outL[i]
                if a then
                    if lines then
                        local dir = dirs[i]
                        put(a, "From", c + dir * gap) put(a, "To", c + dir * (gap + size))
                        put(a, "Color", col) put(a, "Thickness", th) put(a, "Transparency", alpha)
                    end
                    put(a, "Visible", lines)
                end
                if o then
                    local ov = lines and X.Outline
                    if ov then
                        local dir = dirs[i]
                        put(o, "From", c + dir * (gap - 1)) put(o, "To", c + dir * (gap + size + 1))
                        put(o, "Thickness", th + 2) put(o, "Transparency", alpha)
                    end
                    put(o, "Visible", ov)
                end
            end
            local showCirc = (style == "Circle")
            if circ then
                if showCirc then
                    put(circ, "Position", c) put(circ, "Radius", size) put(circ, "Color", col) put(circ, "Thickness", th) put(circ, "Transparency", alpha)
                end
                put(circ, "Visible", showCirc)
            end
            if circOut then
                local ov = showCirc and X.Outline
                if ov then put(circOut, "Position", c) put(circOut, "Radius", size + 1) put(circOut, "Thickness", th + 2) put(circOut, "Transparency", alpha) end
                put(circOut, "Visible", ov)
            end
            local showDot = (style == "Dot") or X.CenterDot
            local dr = (style == "Dot") and math.max(1.5, size / 4) or 1.5
            if dot then
                if showDot then put(dot, "Position", c) put(dot, "Radius", dr) put(dot, "Color", col) put(dot, "Transparency", alpha) end
                put(dot, "Visible", showDot)
            end
            if dotOut then
                local ov = showDot and X.Outline
                if ov then put(dotOut, "Position", c) put(dotOut, "Radius", dr + 1) put(dotOut, "Transparency", alpha) end
                put(dotOut, "Visible", ov)
            end
        end
        task.spawn(function()
            while State.Active and X.On and X.Gen == gen do
                pcall(frame)
                task.wait(0.1) -- the crosshair only moves when the window is resized or the colour changes: 10 checks a second is plenty
            end
            for _, d in ipairs(all) do pcall(function() d:Remove() end) end
            all = {}
        end)
        return true
    end
end

-- ===== HIT INDICATOR (client-only card, top right; only YOU see it) =====
-- State.Features.HitIndicator: Toggle(on) / Stop() / Preview() / TestOn() / TestOff(). No new top-level locals: everything lives in this block.
-- A "hit" is an ESTIMATE: you fired (left mouse down / tool Activated / trigger bot click), then a living target near your aim (the aim lock
-- target, or anyone within the crosshair FOV) lost >= MinDamage health within Window seconds. The hub cannot see the server's damage events,
-- so damage from other players in that window can be counted too. Healing is ignored; teammates are ignored when the aim lock ignores teams.
-- HealthChanged connections are made lazily (only for targets near your aim when you fire), pooled per Humanoid, Gen-guarded and removed on
-- toggle off / Panic / unload (StopVisuals).
;(function()
    local HI = State.Features.HitIndicator
    if type(HI) ~= "table" then HI = {} State.Features.HitIndicator = HI end
    local DEF = {On = false, Gen = 0, Hits = 0, ShowFor = 2.5, MinDamage = 1, Window = 0.5, ResetAfter = 6, MaxCards = 3, ShowTotal = true, ShowBar = true, TickSound = false, OffX = 0, OffY = 0, Scale = 1}
    for k, v in pairs(DEF) do if HI[k] == nil then HI[k] = v end end

    local gui, holder, holderScale, snd, inputConn
    local pool, cards, fights, thumbs, toolConns = {}, {}, {}, {}, {}
    local poolN, thumbN, lastFire, seq = 0, 0, -1e9, 0
    local WHITE = Color3.fromRGB(240, 240, 248)

    local function N(k, d, lo, hi)
        local v = HI[k]
        if type(v) ~= "number" or v ~= v then v = d end
        return math.clamp(v, lo, hi)
    end
    local function fmt(x)
        if type(x) ~= "number" or x ~= x then x = 0 end
        local s = string.format("%.1f", x)
        if s:sub(-2) == ".0" then s = s:sub(1, -3) end
        return s
    end
    local function mk(class, props, parent)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function roster()
        local ok, r = pcall(State.AimX.All, "hud")
        if ok and type(r) == "table" then return r end
        return Players:GetPlayers()
    end
    local function parts(pl)
        local ch = pl.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local root = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head"))
        return hum, root
    end
    -- is this target near my aim? (the aim lock target, or inside the crosshair FOV on screen)
    local function isNear(pl, root)
        local L = State.Features.LockOn
        if L.Target == pl then return true end
        local cam = workspace.CurrentCamera
        if not (cam and root) then return false end
        local sp, on = cam:WorldToViewportPoint(root.Position)
        if not (on and sp.Z > 0) then return false end
        local c
        if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
            local vp = cam.ViewportSize
            c = Vector2.new(vp.X / 2, vp.Y / 2)
        else
            c = UserInputService:GetMouseLocation()
        end
        local rad = math.clamp(tonumber(L.Fov) or 300, 40, 350) -- the FOV setting, capped so a huge FOV does not count the whole screen
        return (Vector2.new(sp.X, sp.Y) - c).Magnitude <= rad
    end

    local function ensureGui()
        if gui and gui.Parent then return true end
        local ok = pcall(function()
            local g = Instance.new("ScreenGui")
            gui = g
            g.Name = "JudoHitIndicator"
            g.ResetOnSpawn = false
            g.IgnoreGuiInset = true
            g.DisplayOrder = 48
            g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            local h = mk("Frame", {Name = "Cards", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(180, 10), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(1, -12, 0, 250)}, g)
            mk("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right}, h)
            holderScale = mk("UIScale", {}, h)
            holder = h
            g.Parent = (gethui and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")
        end)
        if not ok then
            if gui then pcall(function() gui:Destroy() end) end
            gui, holder, holderScale = nil, nil, nil
            return false
        end
        return true
    end
    -- top right, under the Roblox player list; below the Target HUD when that is shown on the right
    local function place()
        if not (gui and gui.Parent and holder and holderScale) then return end
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local L = State.Features.LockOn
        local y = 250
        if L.HudOn and L.HudSide ~= "Left" then
            local rows = math.clamp(math.floor(tonumber(L.HudMax) or 6), 3, 12)
            local size = math.clamp(tonumber(L.HudSize) or 13, 10, 20)
            y = math.max(y, math.floor(vp.Y * 0.28 + (rows + 2) * (size + 3)))
        end
        local pos = UDim2.new(1, -12 + N("OffX", 0, -600, 600), 0, y + N("OffY", 0, -300, 800))
        if holder.Position ~= pos then holder.Position = pos end
        local s = N("Scale", 1, 0.7, 1.5)
        if holderScale.Scale ~= s then holderScale.Scale = s end
    end

    local function removeCard(c, quick)
        if cards[c.uid] == c then cards[c.uid] = nil end
        local f = c.frame
        pcall(function() TweenService:Create(f, TweenInfo.new(quick and 0.1 or 0.3), {GroupTransparency = 1}):Play() end)
        task.delay(quick and 0.15 or 0.35, function() pcall(function() f:Destroy() end) end)
    end
    local EDGE = Color3.fromRGB(255, 170, 60)
    local function buildCard(pl, uid)
        local bar = HI.ShowBar ~= false
        local h = bar and 52 or 44
        local f = mk("CanvasGroup", {Name = "Hit", Size = UDim2.fromOffset(180, h), BackgroundColor3 = Color3.fromRGB(16, 16, 22), BackgroundTransparency = 0.25, BorderSizePixel = 0, GroupTransparency = 0.5}, holder)
        mk("UICorner", {CornerRadius = UDim.new(0, 6)}, f)
        local edge = mk("Frame", {Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = EDGE, BorderSizePixel = 0}, f)
        local sc = mk("UIScale", {Scale = 0.8}, f)
        local av = mk("ImageLabel", {Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(7, (h - 40) / 2), BackgroundColor3 = Color3.fromRGB(45, 45, 58), BorderSizePixel = 0, Image = ""}, f)
        mk("UICorner", {CornerRadius = UDim.new(0, 5)}, av)
        local ph = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = uid < 0 and "NPC" or "?", TextColor3 = Color3.fromRGB(170, 170, 185), TextSize = 11, Font = Enum.Font.GothamBold}, av)
        local nm = mk("TextLabel", {Position = UDim2.fromOffset(53, 3), Size = UDim2.new(1, -112, 0, 15), BackgroundTransparency = 1, Text = tostring(pl.DisplayName or pl.Name), TextColor3 = WHITE, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeTransparency = 0.6, TextStrokeColor3 = Color3.fromRGB(0, 0, 0)}, f)
        local hpT = mk("TextLabel", {Position = UDim2.new(1, -60, 0, 3), Size = UDim2.fromOffset(54, 15), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(225, 225, 235), TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.6, TextStrokeColor3 = Color3.fromRGB(0, 0, 0)}, f)
        local tag = mk("TextLabel", {Position = UDim2.new(1, -78, 0, 3), Size = UDim2.fromOffset(72, 15), BackgroundTransparency = 1, Text = "ELIMINATED", TextColor3 = Color3.fromRGB(255, 70, 70), TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.5, TextStrokeColor3 = Color3.fromRGB(0, 0, 0), Visible = false}, f)
        local fill
        if bar then
            local bg = mk("Frame", {Position = UDim2.fromOffset(53, 21), Size = UDim2.new(1, -61, 0, 6), BackgroundColor3 = Color3.fromRGB(50, 50, 62), BorderSizePixel = 0}, f)
            mk("UICorner", {CornerRadius = UDim.new(1, 0)}, bg)
            fill = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 110), BorderSizePixel = 0}, bg)
            mk("UICorner", {CornerRadius = UDim.new(1, 0)}, fill)
        end
        local dmgT = mk("TextLabel", {Position = UDim2.fromOffset(53, bar and 31 or 23), Size = UDim2.new(1, -59, 0, 15), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(255, 205, 100), TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6, TextStrokeColor3 = Color3.fromRGB(0, 0, 0)}, f)
        local cached = thumbs[uid]
        if cached then
            av.Image = cached
            ph.Visible = false
        elseif uid > 0 then
            task.spawn(function()
                local okT, img = pcall(function() return (Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)) end)
                if okT and type(img) == "string" and img ~= "" then
                    thumbN += 1
                    if thumbN > 80 then thumbs = {} thumbN = 1 end
                    thumbs[uid] = img
                    if av.Parent then av.Image = img ph.Visible = false end
                end
            end)
        end
        return {uid = uid, frame = f, sc = sc, nm = nm, tag = tag, edge = edge, fill = fill, hpT = hpT, dmgT = dmgT, seq = 0, exp = 0, dmgV = 0, totV = 0}
    end
    local function refreshCard(c)
        local hum = c.hum
        if hum and hum.Parent then c.lastHp, c.lastMx = hum.Health, math.max(hum.MaxHealth, 1) end
        local hp, mx = c.lastHp or 0, c.lastMx or 100
        local frac = math.clamp(hp / mx, 0, 1)
        local dead = hp <= 0
        if c.fill then
            c.fill.Size = UDim2.fromScale(frac, 1)
            c.fill.BackgroundColor3 = Color3.fromHSV(frac * 0.33, 0.75, 0.95)
        end
        c.hpT.Text = fmt(math.max(hp, 0)) .. "/" .. fmt(mx)
        c.hpT.Visible = not dead
        c.dmgT.Text = "Dmg " .. fmt(c.dmgV) .. (HI.ShowTotal ~= false and (" / Total " .. fmt(c.totV)) or "")
        c.tag.Visible = dead
        c.edge.BackgroundColor3 = dead and Color3.fromRGB(255, 60, 60) or EDGE
        c.nm.Size = dead and UDim2.new(1, -134, 0, 15) or UDim2.new(1, -112, 0, 15)
    end
    local function showCard(pl, hum, dmg, total)
        if not ensureGui() then return end
        place()
        local uid = pl.UserId
        local c = cards[uid]
        if not c then
            local okB, nc = pcall(buildCard, pl, uid)
            if not okB or not nc then return end
            c = nc
            cards[uid] = c
        end
        seq += 1
        c.hum, c.seq, c.dmgV, c.totV, c.exp = hum, seq, dmg, total, os.clock() + N("ShowFor", 2.5, 0.5, 15)
        c.frame.LayoutOrder = -seq -- newest on top
        refreshCard(c)
        c.sc.Scale = 0.8
        c.frame.GroupTransparency = 0.5
        pcall(function()
            TweenService:Create(c.sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
            TweenService:Create(c.frame, TweenInfo.new(0.12), {GroupTransparency = 0}):Play()
        end)
        local n = 0
        for _ in pairs(cards) do n += 1 end
        local maxC = math.floor(N("MaxCards", 3, 1, 8))
        while n > maxC do
            local oldest
            for _, x in pairs(cards) do
                if x ~= c and (not oldest or x.seq < oldest.seq) then oldest = x end
            end
            if not oldest then break end
            removeCard(oldest, true)
            n -= 1
        end
    end
    local function tickSnd()
        pcall(function()
            if not (snd and snd.Parent) then
                snd = Instance.new("Sound")
                snd.Name = "JudoHitTick"
                snd.SoundId = "rbxasset://sounds/switch.wav"
                snd.Volume = 0.3
                snd.Parent = game:GetService("SoundService")
            end
            snd:Play()
        end)
    end

    local function hit(e, dmg, now)
        local pl = e.pl
        local uid = pl.UserId
        local f = fights[uid]
        if not f or now - f.t > N("ResetAfter", 6, 1, 60) then
            f = {total = 0, t = now}
            fights[uid] = f
        end
        f.total += dmg
        f.t = now
        HI.Hits += 1
        showCard(pl, e.hum, dmg, f.total)
        if HI.TickSound == true then tickSnd() end
    end
    local function firing(now)
        return now - lastFire <= N("Window", 0.5, 0.1, 3) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    end
    local function onHealth(e, h)
        if not HI.On then return end
        local drop = e.last - h
        e.last = h
        if drop <= 0 or drop < N("MinDamage", 1, 0.1, 100) then return end -- healing / tiny change
        local now = os.clock()
        if not firing(now) then return end
        if not (now - e.nearT <= N("Window", 0.5, 0.1, 3) + 0.4) then
            local _, root = parts(e.pl)
            if not isNear(e.pl, root) then return end -- not near my aim: someone else's damage
        end
        if State.Features.LockOn.IgnoreTeam ~= false then
            local okT, team = pcall(LockTeamInfo, e.pl)
            if okT and team then return end
        end
        hit(e, drop, now)
    end
    -- called when I fire (and while the button is held): connect HealthChanged for targets near my aim
    local function arm()
        if not HI.On then return end
        local me = Players.LocalPlayer
        local now = os.clock()
        local list = roster()
        for i = 1, #list do
            local pl = list[i]
            if pl ~= me then
                local hum, root = parts(pl)
                if hum and hum.Health > 0 and isNear(pl, root) then
                    local e = pool[hum]
                    if e then
                        e.nearT, e.used = now, now
                    elseif poolN < 40 then
                        e = {pl = pl, hum = hum, last = hum.Health, nearT = now, used = now}
                        e.conn = hum.HealthChanged:Connect(function(h) onHealth(e, h) end)
                        pool[hum] = e
                        poolN += 1
                    end
                end
            end
        end
    end
    local function fired()
        if not HI.On or State.Visible then return end
        lastFire = os.clock()
        arm()
    end
    local function sweep(now)
        for h, e in pairs(pool) do
            if (not h.Parent) or e.pl.Character ~= h.Parent or now - e.used > 20 then
                pcall(function() e.conn:Disconnect() end)
                pool[h] = nil
                poolN -= 1
            end
        end
        local keep = N("ResetAfter", 6, 1, 60) + 10
        for uid, f in pairs(fights) do
            if now - f.t > keep then fights[uid] = nil end
        end
        local ch = Players.LocalPlayer.Character
        if ch then
            for _, t in ipairs(ch:GetChildren()) do
                if t:IsA("Tool") and not toolConns[t] then toolConns[t] = t.Activated:Connect(fired) end
            end
        end
        for t, cn in pairs(toolConns) do
            if t.Parent ~= ch then
                pcall(function() cn:Disconnect() end)
                toolConns[t] = nil
            end
        end
    end
    local function step(now, doSweep)
        if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and not State.Visible then arm() end -- held fire
        if doSweep then sweep(now) end
        if gui then place() end
        for _, c in pairs(cards) do
            if now >= c.exp then removeCard(c) else refreshCard(c) end
        end
    end
    local function cleanup()
        if inputConn then pcall(function() inputConn:Disconnect() end) inputConn = nil end
        for h, e in pairs(pool) do pcall(function() e.conn:Disconnect() end) pool[h] = nil end
        poolN = 0
        for t, cn in pairs(toolConns) do pcall(function() cn:Disconnect() end) toolConns[t] = nil end
        for k in pairs(cards) do cards[k] = nil end
        for k in pairs(fights) do fights[k] = nil end
        if gui then
            pcall(function() gui:Destroy() end)
            gui, holder, holderScale = nil, nil, nil
        end
        if snd then pcall(function() snd:Destroy() end) snd = nil end
    end

    function HI.Stop()
        local was = HI.On == true
        HI.On = false
        HI.Gen += 1
        cleanup()
        return was
    end
    function HI.Toggle(on)
        if on == nil then on = not HI.On end
        on = on and true or false
        if on == (HI.On == true) then return HI.On == true end
        if not on then HI.Stop() return false end
        HI.On = true
        HI.Gen += 1
        local gen = HI.Gen
        lastFire = -1e9
        inputConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 then fired() end
        end)
        Notify("Hit indicator ON (client-only: estimated from health drops after your shots, only you see it)")
        task.spawn(function()
            local lastSweep = 0
            while State.Active and HI.On and HI.Gen == gen do
                task.wait(0.1)
                if not (State.Active and HI.On and HI.Gen == gen) then break end
                local now = os.clock()
                local doSweep = now - lastSweep >= 1
                if doSweep then lastSweep = now end
                pcall(step, now, doSweep)
            end
            if HI.Gen == gen then HI.On = false cleanup() end -- unload (or an error): this run still owns the cleanup
        end)
        return true
    end
    -- show a sample card using my own character (needs the indicator on)
    function HI.Preview()
        if not HI.On then Notify("Turn the hit indicator on first") return false end
        local me = Players.LocalPlayer
        local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
        if not hum then return false end
        showCard(me, hum, 12, 36)
        return true
    end
    function HI.TestOn() HI.Toggle(true) return HI.Preview() end
    function HI.TestOff() HI.Stop() return true end
end)()

local function StopVisuals()
    pcall(function() State.Features.HitIndicator.Stop() end)
    pcall(State.Features.LockOn.StopExtras)
    pcall(State.Features.Dummy.Stop)
    pcall(State.Features.Crosshair.Stop)
    pcall(State.AimX.ClearNpcs)
    StopVisEsp()
    StopFovDraw()
    StopTrigger()
end
