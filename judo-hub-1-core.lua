-- Judo Hub: fly, noclip, walkspeed, jump power, infinite jump, teleport to player, fling.
-- Written by Judo (Gemini), reviewed and patched by Claude.
-- RightControl hides/shows the window (and frees your mouse while it's open).
-- E = fly, N = noclip, F = touch fling (rebind in the UI).
-- If something goes wrong you get a Roblox popup with the error, and the full details are in the
-- Developer Console (press F9 in game, "Client" tab, look for lines starting with [Judo Hub]).

print("[Judo Hub] script started")

local function JudoMain()

-- SERVICES
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- CONFIG
local Config = {
    WindowSize = Vector2.new(600, 500),
    Colors = {
        Main = Color3.fromRGB(17, 18, 23),
        Secondary = Color3.fromRGB(28, 30, 38),
        Accent = Color3.fromRGB(96, 165, 250),
        Accent2 = Color3.fromRGB(167, 139, 250),
        Text = Color3.fromRGB(244, 245, 250),
        TextDark = Color3.fromRGB(176, 183, 198),
        Header = Color3.fromRGB(36, 39, 50),
        Card = Color3.fromRGB(25, 27, 35),
        CardHover = Color3.fromRGB(31, 34, 44),
        Off = Color3.fromRGB(62, 66, 80),
        Sidebar = Color3.fromRGB(21, 22, 28),
        Border = Color3.fromRGB(42, 45, 55),
        Danger = Color3.fromRGB(240, 90, 90),
        Success = Color3.fromRGB(70, 200, 140)
    },
    Defaults = {
        FlySpeed = 60,
        WalkSpeed = 50,
        JumpPower = 100,
        FlyKey = Enum.KeyCode.Unknown, -- Unknown = unbound
        NoclipKey = Enum.KeyCode.Unknown,
        UIKey = Enum.KeyCode.RightControl
    }
}

-- STATE
local State = {
    Active = true,
    Visible = true,
    Minimized = false,
    CurrentTab = "Movement",
    Connections = {},
    KeysDown = {},
    Toggles = {},
    Pages = {},
    TabBtns = {},
    TabUnderlines = {},
    TabBgs = {},
    Rebinding = false,
    ActiveRebind = nil,
    Features = {
        Fly = {Enabled = false, Speed = Config.Defaults.FlySpeed, Key = Config.Defaults.FlyKey, SprintKey = Enum.KeyCode.LeftShift, SprintMult = 2},
        Noclip = {Enabled = false, Key = Config.Defaults.NoclipKey, OriginalCollisions = {}},
        WalkSpeed = {Enabled = false, Value = Config.Defaults.WalkSpeed, Original = 16},
        JumpPower = {Enabled = false, Value = Config.Defaults.JumpPower, Original = 50, OriginalHeight = 7.2},
        InfJump = {Enabled = false},
        Fling = {Enabled = false, Key = Enum.KeyCode.Unknown, Busy = false, AutoNoclip = false, Gen = 0},
        Troll = {JuggleGen = 0, Juggling = nil, SizeScale = 1, SizeOrig = nil, SizeChar = nil, Raining = false, RainGen = 0, RainFreecam = false, RainSafe = true, RainHold = 1.4},
        Freecam = {Enabled = false, Gen = 0, PrevType = nil, WatchPlayer = nil},
        Reanim = {Enabled = false, Gen = 0, Swarm = {}, Mode = "follow", Folder = nil, CorpseOn = false, CorpseGen = 0, PossessOn = false, PossessGen = 0},
        Telekinesis = {On = false, Gen = 0, Mode = "orbit", Max = 40, Reach = 75, Grabbed = {}, Origins = {}, WordPoints = {}, OwnedOnly = false, StatusLabel = nil, ThrowOnClick = false, ThrowSpeed = 220, ThrowCount = 3},
        Vehicle = {On = false, Gen = 0, Mode = "carry", Seat = nil},
        VisualCombo = {Running = false, Gen = 0, Target = nil, Busy = false},
        Voice = {On = false, Gen = 0, Analyzers = {}, Threshold = 0.05, LastReact = 0, Reacting = false, StatusLabel = nil},
        LockOn = {On = false, Gen = 0, Target = nil, AimPart = nil, Pinned = nil, Part = "Auto", Cam = true, Face = true, Cleanup = nil, IgnoreTeam = true, IgnoreFriends = false, Scan360 = true, Range = 1000, Mode = "Smart", WCenter = 1, WDist = 0.6, WHealth = 0.4, WThreat = 0.5, PingComp = true, Ping = 0, Vel = Vector3.zero, Fov = 900, Wall = false, Smooth = 1, Predict = 0.1, ZoomOnly = false, ZoomFov = 50, Hold = false, Sticky = true, Banned = {}, Info = nil, NextKey = Enum.KeyCode.Unknown, TeamMarks = {}, EnemyMarks = {}, Hurt = {}, Scanning = false, ScanCleanup = nil, OnMarks = nil, Learn = true, Squad = false, Near = {}, UnknownTeam = "enemy", BulletSpeed = 0, EspOn = false, EspGen = 0, EspCleanup = nil},
        Spin = {On = false, Gen = 0, Speed = 30},
        BlackHole = {On = false, Gen = 0, Reach = 70, Max = 50, StatusLabel = nil},
        Persist = {On = true},
        Invis = {On = false, Gen = 0, Alpha = 0.45, Real = nil, Ghost = nil},
        Appear = {Theme = "Midnight", Hue = -1, Anim = true, Sound = true, WizDone = false, Favs = "", W = 0, H = 0},
        Dodge = {On = false, Gen = 0, Level = 1, AutoOn = false, Smart = false, OnlyGuns = false, Cone = 8, GunRange = 250, AimTime = 0.15, SmartTeam = true, Jump = 60, Noclip = 0.35, Mode = "Dash", Speed = 70, Dist = 6, Horizon = 0.7, HitRadius = 5, MinSpeed = 45, MaxSize = 6, Cooldown = 250, Range = 100, Count = 0, Status = nil},
        Esp = {On = false, Gen = 0, Cleanup = nil, AutoOn = false, Chams = true, Arrows = true, Tool = true, Boxes = true, Names = true, Health = true, Dist = true, Tracers = false, EnemiesOnly = true, MaxDist = 1500},
        FovDraw = {On = false, Gen = 0, Cleanup = nil, AutoOn = false, Filled = false, ColorIdx = 1, Thickness = 1, Alpha = 70},
        Trigger = {On = false, Gen = 0, Holding = false, TeamCheck = true, Hold = false, NeedRMB = false, Delay = 40, Rate = 8, MaxDist = 600},
        RemoteFirer = {Selected = nil, Remotes = {}, SigCache = {}, Looping = false, Gen = 0}
    },
    UIKey = Config.Defaults.UIKey,
    ReloadKey = Enum.KeyCode.Unknown,
    Constraints = {},
    Sections = {}
}

-- LOGGING / SAFE CALLS: live on State so they cost no top-level locals. State.Log prints to the F9 console.
do
    State.LogLines = {}
    State.Log = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        local line = table.concat(parts, " ")
        local buf = State.LogLines
        buf[#buf + 1] = line
        if #buf > 200 then table.remove(buf, 1) end
        print("[Judo Hub] " .. line)
    end
    -- State.SafeCall("what I was doing", fn, args...) -> ok, result. An error is warned (with a traceback) instead of thrown.
    State.SafeCall = function(label, fn, ...)
        if type(fn) ~= "function" then return false, "not a function" end
        local ok, a = xpcall(fn, function(e) return debug.traceback(tostring(e), 2) end, ...)
        if not ok then
            warn("[Judo Hub] error in " .. tostring(label) .. ": " .. tostring(a))
            local buf = State.LogLines
            buf[#buf + 1] = "ERROR " .. tostring(label) .. ": " .. tostring(a):sub(1, 200)
            if #buf > 200 then table.remove(buf, 1) end
        end
        return ok, a
    end
end

-- SETTINGS STORE. Solara's file functions may not touch the real workspace folder, so the store lives in
-- getgenv().JudoStore FIRST (survives reloads and teleports for as long as Roblox stays open) and a file
-- (judo-hub-settings.json) is only a best-effort extra for executors where it does work.
local env = (getgenv and getgenv()) or _G
local STORE_FILE = "judo-hub-settings.json"
State.Store = {}
State.StoreFrom = "fresh"
do
    if type(env.JudoStore) == "table" then
        State.Store = env.JudoStore
        State.StoreFrom = "memory"
    elseif readfile then
        for _, path in ipairs({STORE_FILE, "./" .. STORE_FILE}) do
            local ok, raw = pcall(readfile, path)
            if ok and type(raw) == "string" and #raw > 1 then
                local ok2, dec = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
                if ok2 and type(dec) == "table" then
                    State.Store = dec
                    State.StoreFrom = "file"
                    break
                end
            end
        end
    end
end
State.Store.sliders = type(State.Store.sliders) == "table" and State.Store.sliders or {}
State.Store.keys = type(State.Store.keys) == "table" and State.Store.keys or {}
State.Store.sections = type(State.Store.sections) == "table" and State.Store.sections or {}
State.Store.on = type(State.Store.on) == "table" and State.Store.on or {}
env.JudoStore = State.Store
-- AUTO-REMEMBER: which toggles were ON when the hub last ran. State.RememberedOn is the snapshot the restore step (end of BuildUI) uses;
-- State.Store.on is kept up to date by the toggles themselves (RememberSet) and wiped by Panic (ClearRemembered).
State.RememberedOn = {}
for k, v in pairs(State.Store.on) do if v == true and type(k) == "string" then State.RememberedOn[k] = true end end
State.RememberLive = false -- turns true once the restore step has finished (until then only real clicks are recorded)
State.Restoring = false
State.RememberGen = 0
State.StoreStatus = "not saved yet"
-- remember the web loader address too (so Reload / keep-after-teleport still know it if only the file survives)
if type(env.JudoLoaderURL) == "string" and env.JudoLoaderURL ~= "" then
    State.Store.loaderURL = env.JudoLoaderURL
elseif type(State.Store.loaderURL) == "string" and State.Store.loaderURL ~= "" then
    env.JudoLoaderURL = State.Store.loaderURL
end
local SaveStore
do
    local dirty = false
    -- Copy of the store that JSONEncode can always handle: NaN / inf / functions / Instances / Color3 / Vector3 / cycles are dropped,
    -- Enum items become their name, mixed keys become strings. stats.dropped counts what was thrown away.
    local function sanitize(v, depth, seen, stats)
        local t = typeof(v)
        if t == "number" then
            if v ~= v or v == math.huge or v == -math.huge then stats.dropped += 1 return nil end
            return v
        elseif t == "string" then
            if utf8 and utf8.len(v) == nil then stats.dropped += 1 return nil end -- invalid UTF-8 would make JSONEncode fail
            return v
        elseif t == "boolean" then
            return v
        elseif t == "EnumItem" and not stats.strict then
            return v.Name
        elseif t == "table" then
            if depth > 8 or seen[v] then stats.dropped += 1 return nil end
            seen[v] = true
            local out = {}
            local n, cnt = #v, 0
            for _ in pairs(v) do cnt += 1 end
            if n > 0 and cnt == n then -- a clean array: keep it an array
                for i = 1, n do
                    local c = sanitize(v[i], depth + 1, seen, stats)
                    if c ~= nil then out[#out + 1] = c end
                end
            else -- an object (or a mixed / sparse table): every key becomes a string
                for k, x in pairs(v) do
                    local c = sanitize(x, depth + 1, seen, stats)
                    if c ~= nil then out[tostring(k)] = c end
                end
            end
            seen[v] = nil
            return out
        end
        stats.dropped += 1
        return nil
    end
    State.CleanStore = function(tbl, strict) -- strict (cloud): Enum items are dropped instead of turned into names
        local ok, res = pcall(sanitize, tbl, 0, {}, {dropped = 0, strict = strict and true or nil})
        if ok and type(res) == "table" then return res end
        return {}
    end
    local function writeFile()
        dirty = false
        if not writefile then State.StoreStatus = "memory only (this executor has no writefile)" return end
        local stats = {dropped = 0}
        local okC, clean = pcall(sanitize, State.Store, 0, {}, stats)
        if not okC or type(clean) ~= "table" then State.StoreStatus = "save skipped: could not clean the store" return end
        local okE, json = pcall(function() return game:GetService("HttpService"):JSONEncode(clean) end)
        if not okE then State.StoreStatus = "save failed (encode): " .. tostring(json):sub(1, 60) return end
        local okW, werr = pcall(writefile, STORE_FILE, json)
        local okB, back = true, json
        if okW and readfile then okB, back = pcall(readfile, STORE_FILE) end -- Solara reports success without writing anything: check
        if okW and not (okB and back == json) then
            State.StoreStatus = "memory only (this executor says it saved the file, but nothing was written)"
        elseif okW then
            State.StoreStatus = "saved " .. #json .. " bytes" .. (stats.dropped > 0 and (", dropped " .. stats.dropped .. " bad value(s)") or "")
        else
            State.StoreStatus = "save failed (write): " .. tostring(werr):sub(1, 60)
        end
    end
    -- record one toggle as ON / OFF (not while restoring, not after unload); force = a real click, recorded even before the restore step is done
    -- Settings toggles (Advanced page, round controls, aim upgrades) keep their value in their own saved settings; they are not "features that were on".
    State.IsSettingToggle = function(name)
        return type(name) == "string" and (name:find("^Adv_") ~= nil or name:find("^R%d+_") ~= nil or name:find("^AU_") ~= nil)
    end
    do -- old saved lists may contain such names: drop them so they are never replayed
        local on0 = State.Store.on
        if type(on0) == "table" then for k in pairs(on0) do if State.IsSettingToggle(k) then on0[k] = nil end end end
    end
    State.RememberSet = function(name, val, force)
        if not State.Active or State.Restoring or type(name) ~= "string" then return end
        if State.IsSettingToggle(name) then return end
        if not (State.RememberLive or force) then return end
        local st = State.Store
        if type(st.on) ~= "table" then st.on = {} end
        local nv = val and true or nil
        if st.on[name] == nv then return end
        st.on[name] = nv
        SaveStore()
    end
    -- Panic: forget every remembered ON flag (and cancel a restore that is still running)
    State.ClearRemembered = function()
        State.RememberGen += 1
        State.RememberedOn = {}
        State.Store.on = {}
        SaveStore()
    end
    State.RememberCount = function()
        local n = 0
        local on = State.Store.on
        if type(on) == "table" then for _, v in pairs(on) do if v == true then n += 1 end end end
        return n
    end
    SaveStore = function()
        if State.CloudMark then State.CloudMark() end -- cloud save: bump rev, remember there is something to upload
        env.JudoStore = State.Store -- memory copy is updated at once; the file write is debounced
        if dirty then return end
        dirty = true
        task.delay(1, writeFile)
    end
    State.FlushStore = function()
        env.JudoStore = State.Store
        writeFile()
        if State.CloudFlush then pcall(State.CloudFlush) end -- start the cloud upload now (does not wait)
    end
    -- If another part swaps State.Store for a fresh table (the "reset" button), keep the global in step.
    task.spawn(function()
        while State.Active do
            task.wait(1)
            if State.Active and env.JudoStore ~= State.Store then env.JudoStore = State.Store end
        end
    end)
end
-- CLOUD SAVE (the owner's Google Apps Script, or Pantry). Everything lives in State.Cloud / State.Cloud* (no top-level locals).
-- Config: cloud.json next to loader.lua in the repo = {"google":"https://script.google.com/macros/s/<id>/exec"} (used first) or {"pantry":"<id>"}.
-- C.pantry holds the id of whichever one is used; C.google = true means the Apps Script. Basket name = "u" .. UserId (automatic). Only State.Store is uploaded.
do
    local HS = game:GetService("HttpService")
    local EXCL = {loaderURL = true, cloud = true, rev = true, revT = true, wl = true} -- machine-local keys: never uploaded, never replaced by a download
    local CAP = 200000
    local DROPS = {"log", "logs", "profiles", "waypointSeq", "waypoints", "mapRoute", "wptp", "aimprof"} -- least important first, dropped if the payload is too big
    local C = {status = "cloud: checking ...", marks = 0, lastChange = 0, lastUp = 0, nextOk = 0, nextSync = 0, fails = 0, syncFails = 0,
        dirty = false, ready = false, syncing = false, inflight = false, cfgNone = false, done = false, timedOut = false, cloudRev = 0, lastRev = 0}
    State.Cloud = C
    if type(State.Store.cloud) ~= "table" then State.Store.cloud = {} end
    C.cs = function()
        if type(State.Store.cloud) ~= "table" then State.Store.cloud = {} end
        return State.Store.cloud
    end
    C.On = function() return C.cs().on ~= false end -- default ON (when configured)
    C.Writer = function() return request or http_request or (syn and syn.request) or (fluxus and fluxus.request) end
    C.Set = function(text, toast)
        text = tostring(text)
        if C.pantry and #C.pantry > 0 then text = (text:gsub((C.pantry:gsub("%p", "%%%0")), "<id>")) end -- the Pantry id is never shown
        if not C.Writer() and text:sub(1, 6) == "cloud:" then text = text .. " (this executor cannot upload; reading only)" end
        C.status = text
        if State.Log then State.Log(text) end
        if C.OnStatus then pcall(C.OnStatus, text) end
        if toast and C.Toast then pcall(C.Toast, text) end
    end
    C.Url = function()
        if C.google then return "https://script.google.com/macros/s/" .. C.pantry .. "/exec?u=" .. tostring(Players.LocalPlayer.UserId) end
        return "https://getpantry.cloud/apiv1/pantry/" .. C.pantry .. "/basket/u" .. tostring(Players.LocalPlayer.UserId)
    end
    C.Age = function(t)
        local d = os.time() - (tonumber(t) or os.time())
        if d < 60 then return "just now" elseif d < 3600 then return math.floor(d / 60) .. " min ago"
        elseif d < 86400 then return math.floor(d / 3600) .. " h ago" end
        return math.floor(d / 86400) .. " d ago"
    end
    -- ok, status code, body. GET falls back to game:HttpGet (reading only) when the executor has no request function.
    C.Http = function(method, url, body)
        if C.google then return C.GHttp(method, url, body) end
        local req = C.Writer()
        if req then
            local ok, res = pcall(req, {Url = url, Method = method, Headers = {["Content-Type"] = "application/json"}, Body = body})
            if not ok or type(res) ~= "table" then return false, 0, tostring(res) end
            local code = tonumber(res.StatusCode) or 0
            return code >= 200 and code < 300, code, res.Body
        elseif method == "GET" then
            local ok, res = pcall(function() return game:HttpGet(url) end)
            if ok then return true, 200, res end
            local m = tostring(res)
            if m:find("400", 1, true) or m:find("404", 1, true) then return false, 400, m end
            return false, 0, m
        end
        return false, 0, "no request function"
    end
    -- Google Apps Script: always answers 200 + JSON, after a redirect that not every executor follows. So reading goes through game:HttpGet first,
    -- and a save whose answer got lost is checked by reading the copy back.
    C.GRead = function(url)
        url = url .. "&t=" .. os.time() .. math.random(100, 999)
        local ok, res = pcall(function() return game:HttpGet(url) end)
        local okD, d = pcall(function() return HS:JSONDecode(res) end)
        if ok and okD and type(d) == "table" then return d, res end
        local req = C.Writer()
        if not req then return nil end
        for _ = 1, 3 do
            local okR, r = pcall(req, {Url = url, Method = "GET"})
            if not okR or type(r) ~= "table" then return nil end
            local okJ, j = pcall(function() return HS:JSONDecode(r.Body) end)
            if okJ and type(j) == "table" then return j, r.Body end
            local h = type(r.Headers) == "table" and r.Headers or {}
            url = h.Location or h.location
            if type(url) ~= "string" or not url:find("^https://script%.googleusercontent%.com/") then return nil end
        end
        return nil
    end
    C.GHttp = function(method, url, body)
        if method == "GET" then
            local d, text = C.GRead(url)
            if d and type(d.store) == "table" then return true, 200, text end
            if d and d.missing == true then return false, 404, text end
            return false, 0, "no answer"
        end
        local req = C.Writer()
        if not req then return false, 0, "no request function" end
        local del = method == "DELETE"
        local okR, r = pcall(req, {Url = url .. (del and "&op=delete" or ""), Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body or "{}"})
        local okJ, j = pcall(function() return HS:JSONDecode(r.Body) end)
        if okR and okJ and type(j) == "table" and j.ok ~= nil then
            if j.ok == true then return true, 200, r.Body end
            return false, tostring(j.error), r.Body
        end
        local now = C.GRead(url)
        if not now then return false, okR and type(r) == "table" and tonumber(r.StatusCode) or 0, "no answer" end
        if del then return now.missing == true, 0, "" end
        local okS, sent = pcall(function() return HS:JSONDecode(body) end)
        if okS and tonumber(now.rev) == sent.rev and tonumber(now.t) == sent.t then return true, 200, "" end
        return false, okR and type(r) == "table" and tonumber(r.StatusCode) or 0, "not stored"
    end
    -- deterministic text of a cleaned table (sorted keys): used to see whether anything really changed
    C.Canon = function(v, out)
        local t = type(v)
        if t == "table" then
            local items = {}
            for k, x in pairs(v) do items[#items + 1] = {tostring(k), x} end
            table.sort(items, function(a, b) return a[1] < b[1] end)
            out[#out + 1] = "{"
            for _, it in ipairs(items) do out[#out + 1] = #it[1] .. ":" .. it[1] .. "="; C.Canon(it[2], out) end
            out[#out + 1] = "}"
        elseif t == "string" then
            out[#out + 1] = "s" .. #v .. ":" .. v
        else
            out[#out + 1] = t:sub(1, 1) .. tostring(v)
        end
        return ""
    end
    -- should the cloud copy replace the local one? "apply" / "keep" (local is newer and unsynced) / "same"
    C.Decide = function(dRev, dT, base, pend, revT, fresh)
        if fresh then return "apply" end
        if dRev > (base or 0) then
            if pend and (revT or 0) > (dT or 0) then return "keep" end
            return "apply"
        end
        return "same"
    end
    -- payload json, note, signature, rev (nil, reason on failure)
    C.Build = function(peek, same) -- peek: only compute the signature, don't touch the rev. same: heartbeat of unchanged content (keeps the cloud rev, so other PCs see no change)
        local st = State.Store
        local clean = State.CleanStore(st, true)
        for k in pairs(EXCL) do clean[k] = nil end
        local rev = math.max(tonumber(st.rev) or 0, C.lastRev or 0)
        if same then rev = math.max(rev, C.cloudRev or 0)
        elseif rev <= (C.cloudRev or 0) then rev = (C.cloudRev or 0) + 1 end
        if not peek then st.rev, C.lastRev = rev, rev end
        local dropped, i, json = {}, 0, nil
        while true do
            local okE, j = pcall(function() return HS:JSONEncode({v = 1, rev = rev, t = os.time(), store = clean}) end)
            if not okE or type(j) ~= "string" then return nil, "could not encode the settings" end
            if #j <= (C.google and 55000 or CAP) then json = j break end
            i += 1
            while DROPS[i] and clean[DROPS[i]] == nil do i += 1 end
            if not DROPS[i] then return nil, "settings too big (" .. #j .. " bytes)" end
            clean[DROPS[i]] = nil
            dropped[#dropped + 1] = DROPS[i]
        end
        local parts = {}
        C.Canon(clean, parts)
        return json, #dropped > 0 and ("left out " .. table.concat(dropped, "/") .. " (too big)") or nil, table.concat(parts), rev
    end
    -- replace the local sections by the cloud ones (in place), keeping the machine-local keys
    C.Apply = function(data)
        local st = State.Store
        local cs = State.CleanStore(data.store, true)
        local oldUi = st.ui2
        for k in pairs(st) do if not EXCL[k] then st[k] = nil end end
        for k, v in pairs(cs) do if not EXCL[k] then st[k] = v end end
        if type(oldUi) == "table" then -- window position is per machine
            if type(st.ui2) ~= "table" then st.ui2 = {} end
            st.ui2.PX, st.ui2.PY = oldUi.PX, oldUi.PY
        end
        for _, k in ipairs({"sliders", "keys", "sections", "on"}) do
            if type(st[k]) ~= "table" then st[k] = {} end
        end
        State.RememberedOn = {}
        for k, v in pairs(st.on) do if v == true and type(k) == "string" then State.RememberedOn[k] = true end end
        st.rev, st.revT = data.rev, os.time()
        C.lastRev, C.cloudRev = math.max(C.lastRev or 0, data.rev), data.rev
        local c = C.cs()
        c.base, c.pend = data.rev, nil
        C.dirty, C.late = false, nil
        local _, _, sig = C.Build(true)
        C.lastSig = sig
        C.quiet = true
        pcall(SaveStore) -- write the local file / memory copy without counting it as a change
        C.quiet = false
        env.JudoStore = st
    end
    C.SyncFail = function(code)
        C.syncFails += 1
        local wait = ({30, 120, 600})[math.min(C.syncFails, 3)]
        if code == 429 then wait = 900 end
        C.nextSync = os.time() + wait
        C.Set("cloud: unreachable - using local")
    end
    -- mode: "boot" (startup, applies unless it came too late), "manual" (Load from cloud now: always applies), "background"/"probe" (only report)
    C.Sync = function(mode)
        if C.syncing and os.time() - (C.syncAt or 0) < 60 then return end
        C.syncing, C.syncAt = true, os.time()
        local ok, err = pcall(function()
            if mode ~= "boot" and mode ~= "background" then C.cfgNone = false end
            if not C.pantry then
                local lu = env.JudoLoaderURL
                if type(lu) ~= "string" or not lu:find("loader.lua", 1, true) then
                    C.cfgNone = true C.Set("cloud save not set up (local saving only)") return
                end
                local url = (lu:gsub("loader%.lua", "cloud.json"))
                url = url .. (url:find("?", 1, true) and "&" or "?") .. "t=" .. os.time()
                local okG, body = pcall(function() return game:HttpGet(url) end)
                if not okG then
                    if tostring(body):find("404", 1, true) then C.cfgNone = true C.Set("cloud save not set up (local saving only)") return end
                    C.SyncFail() return
                end
                local okJ, cfg = pcall(function() return HS:JSONDecode(body) end)
                local id = okJ and type(cfg) == "table" and type(cfg.google) == "string" and cfg.google:match("/s/([%w%-_]+)/exec")
                C.google = id and true or false
                if not id then id = okJ and type(cfg) == "table" and type(cfg.pantry) == "string" and cfg.pantry:match("^%s*([%w%-_]+)%s*$") end
                if not id or #id > 200 then C.cfgNone = true C.Set("cloud save not set up (local saving only)") return end
                C.pantry = id
            end
            local okH, code, text = C.Http("GET", C.Url())
            if not okH and code ~= 400 and code ~= 404 then C.SyncFail(code) return end
            C.syncFails = 0
            C.ready = true
            if not okH then
                C.cloudRev = 0
                C.Set("cloud: new profile (your first change creates it)", mode == "manual")
                return
            end
            local okD, d = pcall(function() return HS:JSONDecode(text) end)
            if not (okD and type(d) == "table" and type(d.store) == "table" and tonumber(d.rev)) then
                C.cloudRev = 0
                C.Set("cloud: the saved copy is unreadable - keeping local (the next save replaces it)", mode == "manual")
                return
            end
            d.rev = tonumber(d.rev)
            C.cloudRev = d.rev
            local c = C.cs()
            local act = C.Decide(d.rev, tonumber(d.t), c.base, c.pend, tonumber(State.Store.revT), State.StoreFrom == "fresh")
            if mode == "manual" then act = "apply" end
            if act == "apply" then
                if mode == "background" or mode == "probe" or (mode == "boot" and C.timedOut) then
                    C.late = d
                    C.Set("cloud: newer settings found (" .. C.Age(d.t) .. ") - press 'Load from cloud now' to use them")
                else
                    C.Apply(d)
                    C.Set(mode == "manual" and ("cloud: loaded settings from " .. C.Age(d.t) .. " - press 'Reload hub now' to see them")
                        or ("cloud: restored settings from " .. C.Age(d.t)), mode == "manual")
                end
            elseif act == "keep" then
                C.dirty = true
                C.Set("cloud: this PC has newer changes - they will be uploaded")
            else
                local _, _, sig = C.Build(true)
                C.lastSig = sig
                C.Set("cloud: in sync (" .. C.Age(d.t) .. ")")
            end
        end)
        C.syncing = false
        if not ok then C.Set("cloud: error " .. tostring(err):sub(1, 60)) C.nextSync = os.time() + 120 end
        if mode == "boot" then C.done = true end
    end
    C.CanUpload = function()
        return C.pantry and C.ready and C.On() and C.Writer() and not C.late
    end
    C.Upload = function(force, same)
        if C.inflight and os.time() - (C.inflightAt or 0) < 60 then return end
        if not C.CanUpload() then return end
        C.inflight, C.inflightAt = true, os.time()
        local ok, err = pcall(function()
            local json, note, sig, rev = C.Build(false, same)
            if not json then C.Set("cloud: not saved - " .. tostring(note)) C.nextOk = os.time() + 120 return end
            if sig == C.lastSig and not force then
                C.dirty = false C.cs().pend = nil
                return
            end
            local mark = C.marks
            local okP, code = C.Http("POST", C.Url(), json)
            C.lastUp = os.time()
            if okP then
                C.lastSig, C.cloudRev, C.fails = sig, rev, 0
                C.lastOk, C.deleted = os.time(), nil
                local c = C.cs()
                c.base = rev
                if mark == C.marks then C.dirty, c.pend = false, nil end
                local okT, hm = pcall(os.date, "%H:%M")
                C.Set("cloud: saved " .. (okT and hm or "") .. (note and (" - " .. note) or ""))
            else
                C.fails += 1
                local wait = ({30, 120, 600})[math.min(C.fails, 3)]
                if code == 429 then wait = 900 end
                C.nextOk = os.time() + wait
                C.Set("cloud: save failed (" .. (code == 429 and "rate limited" or ("code " .. tostring(code))) .. ") - will retry")
            end
        end)
        C.inflight = false
        if not ok then C.Set("cloud: error " .. tostring(err):sub(1, 60)) C.nextOk = os.time() + 120 end
    end
    -- SaveStore hook: new rev, remember there is something to upload
    State.CloudMark = function()
        if C.quiet then return end
        local st = State.Store
        local r = math.max(tonumber(st.rev) or 0, C.lastRev or 0) + 1
        st.rev, st.revT, C.lastRev = r, os.time(), r
        C.marks += 1
        C.lastChange, C.dirty = os.time(), true
        C.cs().pend = true
    end
    -- FlushStore / teleport / unload: upload now if something changed. wait = block up to 2 s for the upload to finish.
    State.CloudFlush = function(wait)
        if C.dirty and not C.inflight and C.CanUpload() and os.time() - C.lastUp >= 2 then task.spawn(C.Upload) end
        if wait then
            local t0 = os.clock()
            while C.inflight and os.clock() - t0 < 2 do task.wait(0.05) end
        end
    end
    C.SaveNow = function()
        task.spawn(function()
            if C.cfgNone or not C.ready then C.Sync("probe") end
            if C.ready and C.late then C.late = nil end -- the user chose their copy over the newer cloud one
            C.nextOk = 0
            if not C.Writer() then C.Set("cloud: this executor cannot upload; reading only", true) return end
            if not C.pantry then return end
            if not C.On() then C.Set("cloud: the Cloud save toggle is off", true) return end
            C.Upload(true)
            if C.Toast then pcall(C.Toast, C.status) end
        end)
    end
    C.LoadNow = function() task.spawn(C.Sync, "manual") end
    C.Delete = function()
        task.spawn(function()
            if not C.pantry then C.Sync("probe") end
            if not C.pantry then return end
            if not C.Writer() then C.Set("cloud: this executor cannot upload; reading only", true) return end
            local okD, code = C.Http("DELETE", C.Url())
            if okD or code == 400 or code == 404 then
                C.lastSig, C.cloudRev, C.dirty, C.late, C.deleted = nil, 0, false, nil, true -- deleted: the heartbeat must not re-create it
                local c = C.cs()
                c.base, c.pend = nil, nil
                C.Set("cloud: your cloud copy was deleted (the next change creates a new one - switch Cloud save off to stop that)", true)
            else
                C.Set("cloud: delete failed (code " .. tostring(code) .. ")", true)
            end
        end)
    end
    -- HEARTBEAT: every N minutes (setting cloud.every, default 5, 1-30): at most 2 HTTP calls (GET, then POST).
    -- GET first (not POST first) so a copy that another PC changed is never overwritten by a blind upload.
    C.Every = function()
        local n = tonumber(C.cs().every) or 5
        return math.clamp(math.floor(n + 0.5), 1, 30)
    end
    C.Line = function() -- "last sync 3 min ago, next in 2 min" (pure text, no UI work)
        local now = os.time()
        if not C.On() then return "auto-sync is off" end
        if C.cfgNone or not C.pantry then return "auto-sync: cloud save not set up" end
        local last = C.lastOk and ("last sync " .. C.Age(C.lastOk)) or "not synced yet"
        local left = math.max(0, (C.hbNext or now) - now)
        return last .. ", next in " .. (left < 60 and (left .. " s") or (math.ceil(left / 60) .. " min"))
    end
    C.Beat = function()
        if C.beating then return end
        C.beating = true
        local ok, err = pcall(function()
            if not (C.pantry and C.ready and C.On() and C.Writer()) then return end
            local okH, code, text = C.Http("GET", C.Url())
            if not State.Active then return end
            if not okH and code ~= 400 and code ~= 404 then
                C.hbFails = (C.hbFails or 0) + 1
                local wait = ({30, 120, 600})[math.min(C.hbFails, 3)]
                if code == 429 then wait = 900 end
                C.nextOk = os.time() + wait
                C.hbWait = wait
                C.Set("cloud unreachable - will retry")
                return
            end
            C.hbFails = 0
            local c = C.cs()
            if not okH then -- basket missing (deleted / expired): re-create it from the local store
                if C.deleted then return end -- the user deleted it on purpose; the next real change creates a new one
                C.cloudRev, C.lastSig = 0, nil
                C.Upload(true)
                return
            end
            local okD, d = pcall(function() return HS:JSONDecode(text) end)
            if not (okD and type(d) == "table" and type(d.store) == "table" and tonumber(d.rev)) then
                C.cloudRev, C.lastSig = 0, nil
                C.Upload(true) -- unreadable copy: replace it
                return
            end
            d.rev = tonumber(d.rev)
            C.cloudRev = d.rev
            local act = C.Decide(d.rev, tonumber(d.t), c.base, c.pend, tonumber(State.Store.revT), false)
            if act == "apply" then
                if C.dirty or c.pend or C.late then
                    C.late = d -- local has unsynced changes: never overwrite them silently
                    C.Set("cloud: newer settings found (" .. C.Age(d.t) .. ") - press 'Load from cloud now' to use them (or 'Save now' to keep this PC's)")
                else
                    C.Apply(d)
                    C.lastOk = os.time()
                    C.Set("cloud: updated from another PC (" .. C.Age(d.t) .. ") - reload hub to use them")
                    if C.Toast then pcall(C.Toast, "Cloud settings updated - reload hub to use them") end
                end
                return
            end
            if act == "keep" then C.dirty = true end
            if C.late then return end
            if os.time() - (C.lastOk or 0) < 60 and not C.dirty then return end -- synced a moment ago: nothing to refresh
            local _, _, ps = C.Build(true)
            C.Upload(true, ps == C.lastSig and not C.dirty)
        end)
        C.beating = false
        local now = os.time()
        C.hbNext = math.max(now + C.Every() * 60, C.nextOk or 0)
        if not ok then C.Set("cloud: error " .. tostring(err):sub(1, 60)) end
    end
    C.hbGen = (C.hbGen or 0) + 1
    C.hbNext = os.time() + C.Every() * 60
    do
        local my = C.hbGen
        task.spawn(function()
            while State.Active and C.hbGen == my do
                task.wait(5)
                pcall(function()
                    if not State.Active or C.hbGen ~= my or not C.On() then return end
                    if not C.pantry or not C.ready or C.beating or C.inflight or C.syncing then return end
                    if os.time() >= C.hbNext then task.spawn(C.Beat) end
                end)
            end
        end)
    end
    -- one-second scheduler: debounce 6 s, at most one upload per 10 s, backoff after failures, retry the first contact
    task.spawn(function()
        while State.Active do
            task.wait(1)
            pcall(function()
                if not C.On() or not C.pantry and C.cfgNone then return end
                local now = os.time()
                if not C.ready then
                    if not C.syncing and C.done and now >= C.nextSync then task.spawn(C.Sync, "background") end
                    return
                end
                if C.dirty and not C.inflight and C.CanUpload() and now >= C.nextOk and now - C.lastChange >= 6 and now - C.lastUp >= 10 then
                    task.spawn(C.Upload)
                end
            end)
        end
    end)
    if Players.LocalPlayer then
        table.insert(State.Connections, Players.LocalPlayer.OnTeleport:Connect(function(st)
            if st ~= Enum.TeleportState.Failed then pcall(State.CloudFlush, true) end
        end))
    end
    -- startup: ask the cloud. With a memory copy never block more than 3 s; right after Roblox started the cloud is the only copy, so wait up to 10 s
    if C.On() then
        task.spawn(C.Sync, "boot")
        local t0 = os.clock()
        while not C.done and not C.cfgNone and os.clock() - t0 < (State.StoreFrom == "fresh" and C.google and 10 or 3) do task.wait(0.05) end
        if not C.done then
            C.timedOut = true
            C.Set("cloud: slow to answer - using local for now")
        end
    else
        C.done = true
        C.Set("cloud: off")
    end
end
local function StoreLoad(name, tbl, keys)
    local saved = State.Store[name]
    if type(saved) ~= "table" then return end
    for _, k in ipairs(keys) do
        local v = saved[k]
        if v ~= nil and type(v) == type(tbl[k]) then tbl[k] = v end
    end
end
local function StoreSave(name, tbl, keys)
    local t = {}
    for _, k in ipairs(keys) do t[k] = tbl[k] end
    State.Store[name] = t
    SaveStore()
end
local ESP_KEYS = {"Chams", "Arrows", "Tool", "Boxes", "Names", "Health", "Dist", "Tracers", "EnemiesOnly", "AutoOn"}
local FOVD_KEYS = {"AutoOn", "Filled", "ColorIdx"}
local TRIG_KEYS = {"TeamCheck", "Hold", "NeedRMB"}
local PERSIST_KEYS = {"On"}
local APPEAR_KEYS = {"Theme", "Hue", "Anim", "Sound", "WizDone", "Favs", "W", "H"}
local DODGE_KEYS = {"Mode", "Level", "AutoOn", "Smart", "SmartTeam", "OnlyGuns"}
StoreLoad("esp", State.Features.Esp, ESP_KEYS)
StoreLoad("fovd", State.Features.FovDraw, FOVD_KEYS)
StoreLoad("trig", State.Features.Trigger, TRIG_KEYS)
StoreLoad("dodge", State.Features.Dodge, DODGE_KEYS)
StoreLoad("persist", State.Features.Persist, PERSIST_KEYS)
StoreLoad("appear", State.Features.Appear, APPEAR_KEYS)

-- CLEANUP PREVIOUS
-- (env is declared above, next to the settings store)
if env.JudoUnload then
    -- If the old copy's cleanup errors, still load the new one (and remove the old window by name).
    local ok, err = pcall(env.JudoUnload)
    if not ok then warn("[Judo Hub] old copy's cleanup failed: " .. tostring(err)) end
    env.JudoUnload = nil
end
for _, holder in pairs({(gethui and select(2, pcall(gethui))) or nil, Players.LocalPlayer:FindFirstChild("PlayerGui")}) do
    if typeof(holder) == "Instance" then
        for _, name in pairs({"JudoHub", "JudoCursor"}) do
            local old = holder:FindFirstChild(name)
            if old then old:Destroy() end
        end
    end
end

-- UTILITIES
local function Create(class, props)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props) do
        if k == "Parent" then parent = v else inst[k] = v end -- Parent goes LAST: fewer layout/replication updates
    end
    if parent ~= nil then inst.Parent = parent end
    -- A UIListLayout sorts its children BY NAME unless told otherwise, and our controls all share a few
    -- generic names ("Frame", "TextButton"): that is what made a section's content jump ABOVE its header.
    -- Force insertion order: sort by LayoutOrder and number each new child in the order it was added.
    if class == "UIListLayout" and props.SortOrder == nil then
        inst.SortOrder = Enum.SortOrder.LayoutOrder
        local par = inst.Parent
        if par then
            local n = 0
            local function stamp(c)
                if c:IsA("GuiObject") and c.LayoutOrder == 0 then n += 1 c.LayoutOrder = n end
            end
            for _, c in ipairs(par:GetChildren()) do stamp(c) end
            par.ChildAdded:Connect(stamp)
        end
    end
    return inst
end

local function GetChar()
    local char = Players.LocalPlayer.Character
    return char, char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
end

local function SyncToggle(name, val)
    if State.Toggles[name] then State.Toggles[name]:Set(val) end
end

local function Notify(text, kind)
    text = tostring(text)
    local lines = State.LogLines
    if lines then lines[#lines + 1] = "toast: " .. text if #lines > 200 then table.remove(lines, 1) end end
    local holder = State.ToastHolder
    if not holder or not holder.Parent then return end
    local now = tick()
    if State.LastToast == text and now - (State.LastToastAt or 0) < 0.4 then return end -- no duplicate spam
    State.LastToast, State.LastToastAt = text, now
    local live = State.Toasts or {}
    State.Toasts = live
    while #live >= 5 do -- at most 5 on screen: drop the oldest
        local old = table.remove(live, 1)
        if old and old.Parent then old:Destroy() end
    end
    local barColor = (kind == "error" and Config.Colors.Danger) or (kind == "success" and Config.Colors.Success) or Config.Colors.Accent
    -- A card toast with an accent bar; slides in from the right, fades out after ~2.5s.
    local toast = Create("Frame", {
        Parent = holder,
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Config.Colors.Card,
        BorderSizePixel = 0,
        BackgroundTransparency = 1
    })
    table.insert(live, toast)
    Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = toast})
    local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Transparency = 1, Parent = toast})
    local bar = Create("Frame", {Parent = toast, Size = UDim2.new(0, 3, 1, -14), Position = UDim2.new(0, 6, 0, 7), BackgroundColor3 = barColor, BorderSizePixel = 0, BackgroundTransparency = 1})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = bar})
    local label = Create("TextLabel", {
        Parent = toast,
        Size = UDim2.new(1, -24, 1, 0),
        Position = UDim2.new(0, 18, 0, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Config.Colors.Text,
        TextTransparency = 1,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamMedium
    })

    local function fade(to)
        if not toast.Parent then return end
        TweenService:Create(toast, TweenInfo.new(0.25), {BackgroundTransparency = to}):Play()
        TweenService:Create(stroke, TweenInfo.new(0.25), {Transparency = to}):Play()
        TweenService:Create(bar, TweenInfo.new(0.25), {BackgroundTransparency = to}):Play()
        TweenService:Create(label, TweenInfo.new(0.25), {TextTransparency = to}):Play()
    end
    fade(0)
    task.delay(2.5, function()
        fade(1)
        task.wait(0.3)
        for i = #live, 1, -1 do if live[i] == toast then table.remove(live, i) end end
        if toast.Parent then toast:Destroy() end
    end)
end

-- RELOAD: run the newest hub. FIRST choice is the web loader (getgenv().JudoLoaderURL + game:HttpGet), because
-- this executor's file functions may not see the real workspace folder; files are only a fallback. The new copy's
-- startup unloads this one (env.JudoUnload), so it's a clean swap. The new code is compiled FIRST: if it has a
-- syntax error you get a message and keep the working copy running instead of losing the hub.
local RELOAD_PATHS = {"judo-hub.lua", "./judo-hub.lua", "workspace/judo-hub.lua", "JudoHub/judo-hub.lua"} -- first = live link to the project folder
local function ReloadHub()
    local genv = getgenv and getgenv() or {}
    local webErr
    local url = genv.JudoLoaderURL
    if type(url) == "string" and url ~= "" and loadstring then
        local sep = url:find("?", 1, true) and "&" or "?"
        local okh, body = pcall(function() return game:HttpGet(url .. sep .. "t=" .. os.time()) end)
        if okh and type(body) == "string" and #body > 20 then
            local fn, perr = loadstring(body)
            if fn then
                Notify("Reloading from the web ...", "success")
                if State.FlushStore then pcall(State.FlushStore) end
                task.defer(function()
                    local okr, rerr = pcall(fn)
                    if not okr then warn("[Judo Hub] reloaded copy errored: " .. tostring(rerr)) end
                end)
                return
            end
            webErr = "web script has a syntax error: " .. tostring(perr)
        else
            webErr = "download failed: " .. tostring(body)
        end
        warn("[Judo Hub] reload from web failed: " .. webErr)
    end
    if not (readfile and loadstring) then
        Notify(webErr and "Reload failed (see F9 console)" or "No web loader set and no file access - can't reload", "error")
        return
    end
    local src, from
    local why = {}
    for _, path in ipairs(RELOAD_PATHS) do
        -- Don't trust isfile (some executors misreport it): just try readfile and see.
        local okr, data = pcall(readfile, path)
        if okr and type(data) == "string" and #data > 100 then src, from = data, path break end
        why[#why + 1] = path .. " -> " .. (okr and ("empty/" .. type(data)) or tostring(data):sub(1, 60))
    end
    if not src then
        warn("[Judo Hub] reload: could not read the hub file. Tried: " .. table.concat(why, " | "))
        -- Diagnose: can this executor round-trip a file, and what does it see in its workspace?
        if writefile and readfile then
            local okw, werr = pcall(function() writefile("judo-rt.txt", "ok") end)
            local okr2, rd = pcall(function() return readfile("judo-rt.txt") end)
            warn("[Judo Hub] diag: writefile=" .. tostring(okw) .. (okw and "" or (" " .. tostring(werr))) .. " readback=" .. tostring(rd))
        end
        if listfiles then
            local okl, list = pcall(listfiles, "")
            if okl and type(list) == "table" then warn("[Judo Hub] diag: workspace sees: " .. table.concat(list, ", "):sub(1, 400)) else warn("[Judo Hub] diag: listfiles failed: " .. tostring(list)) end
        end
        Notify("Reload: nothing readable (see F9 console)", "error")
        return
    end
    local fn, err = loadstring(src)
    if not fn then
        warn("[Judo Hub] reload failed - syntax error in " .. from .. ": " .. tostring(err))
        Notify("Reload failed: syntax error (kept current hub)", "error")
        return
    end
    Notify("Reloading from " .. from .. " ...", "success")
    if State.FlushStore then pcall(State.FlushStore) end
    task.defer(function() -- defer so this click/keypress finishes before we unload ourselves
        local okr, rerr = pcall(fn)
        if not okr then warn("[Judo Hub] reloaded copy errored: " .. tostring(rerr)) end
    end)
end

-- KEEP AFTER TELEPORT: when the game sends you to another place / server (a TeleportService hop, a lobby ->
-- match jump), the old copy of the hub dies with the old place. Ask the executor to run the hub again as soon as
-- the new place loads. The queued code first restores your settings into getgenv().JudoStore (a snapshot, used only
-- if the executor wiped its globals), then loads the web loader. This cannot survive quitting to the Roblox home
-- screen or closing the game: the executor itself only exists while a game is open.
local function QueueRehub()
    local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not q then State.QueueInfo = "no queue_on_teleport in this executor" return false, State.QueueInfo end
    local genv = getgenv and getgenv() or {}
    local json = ""
    pcall(function() json = game:GetService("HttpService"):JSONEncode(State.CleanStore and State.CleanStore(State.Store) or State.Store) end)
    -- shared prefix: skip if another queued copy already ran in the last 5s (several queue calls must not load the hub twice)
    local prefix = ("local g = (getgenv and getgenv()) or _G if g.JudoQueuedAt and os.time() - g.JudoQueuedAt < 5 then return end g.JudoQueuedAt = os.time() if type(g.JudoStore) ~= 'table' then pcall(function() g.JudoStore = game:GetService('HttpService'):JSONDecode(%q) end) end "):format(json)
    local url = genv.JudoLoaderURL
    if type(url) == "string" and url ~= "" then
        local code = prefix .. ("g.JudoLoaderURL = g.JudoLoaderURL or %q task.wait(3) local ok, err = pcall(function() local f = loadstring(game:HttpGet(%q)) f() end) if not ok then warn('[Judo Hub] rehub failed: ' .. tostring(err)) end"):format(url, url)
        local okq, errq = pcall(q, code)
        if okq then State.RehubQueued = true end
        State.QueueInfo = okq and "queued OK (reloads from the web loader)" or ("queue_on_teleport failed: " .. tostring(errq))
        return okq, State.QueueInfo
    end
    if not readfile then State.QueueInfo = "no web loader set and no readfile in this executor" return false, State.QueueInfo end
    local path
    for _, pth in ipairs(RELOAD_PATHS) do
        local okr, data = pcall(readfile, pth)
        if okr and type(data) == "string" and #data > 100 then path = pth break end
    end
    if not path then State.QueueInfo = "queue_on_teleport exists but there is no web loader and judo-hub.lua can't be read from the workspace" return false, State.QueueInfo end
    local code = prefix .. ("task.wait(3) for _, p in ipairs({%q, 'judo-hub.lua', './judo-hub.lua', 'workspace/judo-hub.lua'}) do local ok, src = pcall(readfile, p) if ok and type(src) == 'string' and #src > 100 then local f = loadstring(src) if f then task.spawn(f) end break end end"):format(path)
    local ok, err = pcall(q, code)
    if ok then State.RehubQueued = true end
    State.QueueInfo = ok and ("queued OK (reads " .. path .. ")") or ("queue_on_teleport failed: " .. tostring(err))
    return ok, State.QueueInfo
end
State.QueueRehub = QueueRehub
-- Remember every game you run the hub in (by universe id) so the autoexec loader also brings it back in the other
-- places / servers of that same game (lobby -> match, reserved servers, ...).
task.delay(4, function() -- deferred: not needed during startup
    if not (writefile and readfile) then return end
    pcall(function()
        local id = tostring(game.GameId)
        if id == "0" then return end
        local ok, cur = pcall(readfile, "judo-allowed.txt")
        cur = (ok and type(cur) == "string") and cur or ""
        if not (("," .. cur .. ","):find("," .. id .. ",", 1, true)) then
            writefile("judo-allowed.txt", cur == "" and id or (cur .. "," .. id))
        end
    end)
end)
task.delay(2.5, function() -- deferred: JSON-encodes the whole store, keep it off the load path
    if State.Features.Persist.On then
        local ok, why = QueueRehub()
        if not ok then warn('[Judo Hub] keep-after-teleport: ' .. tostring(why)) end
    end
end)
if Players.LocalPlayer then
    table.insert(State.Connections, Players.LocalPlayer.OnTeleport:Connect(function(st)
        if State.Features.Persist.On and st ~= Enum.TeleportState.Failed then
            if State.FlushStore then pcall(State.FlushStore) end -- write every setting to disk before this place goes away
            if State.AimSaveNow then pcall(State.AimSaveNow) end
            if not State.RehubQueued then -- already waiting from when the hub loaded: queuing again could load it twice
                local ok, why = QueueRehub()
                if not ok then warn("[Judo Hub] keep-after-teleport: " .. tostring(why)) end
            end
        end
    end))
end

-- UI LIBRARY
local UI = {}

local function Tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- A rounded "card" row that every control (toggle, slider, keybind) sits on.
local function Card(parent, height)
    local f = Create("Frame", {Size = UDim2.new(1, -10, 0, height), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, Parent = parent})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = f})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = f})
    return f
end

local function CardHover(row, hit)
    table.insert(State.Connections, hit.MouseEnter:Connect(function() Tween(row, 0.12, {BackgroundColor3 = Config.Colors.CardHover}) end))
    table.insert(State.Connections, hit.MouseLeave:Connect(function() Tween(row, 0.12, {BackgroundColor3 = Config.Colors.Card}) end))
end

-- Calm every accent colour: blend it toward the card colour so the rainbow of buttons looks like one theme.
local function Tone(c)
    local r = c:Lerp(Config.Colors.Card, 0.45)
    State.ToneList = State.ToneList or {}
    table.insert(State.ToneList, {r, c})
    return r
end

-- Small pill button for rows (player list etc.), right-aligned by x offset from the row's right edge.
local function SmallButton(parent, text, color, x, w)
    local b = Create("TextButton", {Parent = parent, Size = UDim2.new(0, w, 0, 26), Position = UDim2.new(1, x, 0.5, -13), BackgroundColor3 = Tone(color), Text = text, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, AutoButtonColor = true})
    Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = b})
    Create("UIStroke", {Color = color, Thickness = 1, Transparency = 0.5, Parent = b})
    return b
end

-- TOOLTIPS: UI:Tip(someGuiObject, "text") shows a small note under it after hovering ~0.5s. Controls return their
-- row as .Frame (toggle / slider / keybind) so you can do UI:Tip(ret.Frame, "..."). Buttons take a 4th argument.
do
    local tipLbl, tipOrigin
    local tipToken = 0
    function UI:Tip(inst, text)
        if typeof(inst) ~= "Instance" or type(text) ~= "string" or text == "" then return end
        table.insert(State.Connections, inst.MouseEnter:Connect(function()
            tipToken += 1
            local my = tipToken
            task.delay(0.5, function()
                if my ~= tipToken or not State.Active or not inst.Parent then return end
                local gui = inst:FindFirstAncestorOfClass("ScreenGui")
                if not gui then return end
                if not tipLbl or not tipLbl.Parent then
                    tipLbl = Create("TextLabel", {Name = "JudoTip", Parent = gui, Size = UDim2.new(0, 230, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.Gotham, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 200, Visible = false, Text = ""})
                    Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = tipLbl})
                    Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = tipLbl})
                    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = tipLbl})
                    tipOrigin = nil
                end
                tipLbl.Text = text
                tipLbl.Position = UDim2.new(0, 0, 0, 0)
                tipLbl.Visible = true
                if not tipOrigin then
                    RunService.Heartbeat:Wait() -- let the layout settle once, then learn where this gui's (0,0) really is
                    if my ~= tipToken or not tipLbl.Parent then return end
                    tipOrigin = tipLbl.AbsolutePosition
                end
                local target = inst.AbsolutePosition - tipOrigin + Vector2.new(0, inst.AbsoluteSize.Y + 4)
                local gw = gui.AbsoluteSize.X
                tipLbl.Position = UDim2.new(0, math.max(0, math.min(target.X, gw - 240)), 0, math.max(0, target.Y))
            end)
        end))
        table.insert(State.Connections, inst.MouseLeave:Connect(function()
            tipToken += 1
            if tipLbl and tipLbl.Parent then tipLbl.Visible = false end
        end))
    end
end

function UI:CreateToggle(parent, featureName, text, default, callback)
    default = default and true or false
    local row = Card(parent, 38)
    Create("TextLabel", {Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = row})
    local box = Create("Frame", {Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -50, 0.5, -10), BackgroundColor3 = default and Config.Colors.Accent or Config.Colors.Off, BorderSizePixel = 0, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = box})
    local dot = Create("Frame", {Size = UDim2.new(0, 14, 0, 14), Position = default and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = Config.Colors.Text, BorderSizePixel = 0, Parent = box})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = dot})

    local obj = {Active = default, Frame = row, Callback = callback}
    function obj:Set(val)
        val = val and true or false
        obj.Active = val
        Tween(box, 0.18, {BackgroundColor3 = val and Config.Colors.Accent or Config.Colors.Off})
        Tween(dot, 0.18, {Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)})
        State.RememberSet(featureName, val) -- auto-remember: every state change of a toggle is recorded
    end

    local hit = Create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = row})
    CardHover(row, hit)
    -- press feedback: the knob squeezes while the mouse is down
    table.insert(State.Connections, hit.MouseButton1Down:Connect(function() Tween(dot, 0.08, {Size = UDim2.new(0, 18, 0, 14)}) end))
    table.insert(State.Connections, hit.MouseButton1Up:Connect(function() Tween(dot, 0.12, {Size = UDim2.new(0, 14, 0, 14)}) end))
    table.insert(State.Connections, hit.MouseLeave:Connect(function() Tween(dot, 0.12, {Size = UDim2.new(0, 14, 0, 14)}) end))
    table.insert(State.Connections, hit.MouseButton1Click:Connect(function()
        if callback then State.SafeCall("toggle " .. tostring(featureName), callback, not obj.Active) end
        State.RememberSet(featureName, obj.Active, true) -- a real click is always recorded
    end))
    State.Toggles[featureName] = obj
    return obj
end

-- A slider. Drag it, CLICK THE NUMBER and type an exact value (Enter to apply), or right-click the bar to reset.
-- fmt(v) formats the number shown; typed numbers are matched against what fmt displays.
function UI:CreateSlider(parent, text, min, max, default, callback, fmt, noSave)
    if max <= min then max = min + 1 end
    local origDefault = math.clamp(math.floor((default or min) + 0.5), min, max)
    local store = State.Store.sliders
    if type(store) ~= "table" then store = {} State.Store.sliders = store end
    local savedV = (not noSave) and store[text]
    if type(savedV) == "number" and savedV >= min and savedV <= max then default = math.floor(savedV) else savedV = nil default = math.clamp(default or min, min, max) end
    local function show(v)
        if fmt then
            local ok, s = pcall(fmt, v)
            if ok then return tostring(s) end
        end
        return tostring(v)
    end
    local row = Card(parent, 54)
    Create("TextLabel", {Size = UDim2.new(1, -112, 0, 20), Position = UDim2.new(0, 12, 0, 6), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
    local valueBox = Create("TextBox", {Size = UDim2.new(0, 90, 0, 20), Position = UDim2.new(1, -102, 0, 6), BackgroundColor3 = Config.Colors.Header, BackgroundTransparency = 1, Text = show(default), PlaceholderText = "type a value", TextColor3 = Config.Colors.Accent, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = valueBox})
    Create("UIPadding", {PaddingRight = UDim.new(0, 5), Parent = valueBox})
    local hit = Create("Frame", {Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 0, 28), BackgroundTransparency = 1, Parent = row})
    local bg = Create("Frame", {Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3), BackgroundColor3 = Config.Colors.Off, BorderSizePixel = 0, Parent = hit})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = bg})
    local frac = (default - min) / (max - min)
    local fill = Create("Frame", {Size = UDim2.new(frac, 0, 1, 0), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, Parent = bg})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = fill})
    Create("UIGradient", {Color = ColorSequence.new(Config.Colors.Accent, Config.Colors.Accent2), Parent = fill})
    local knob = Create("Frame", {Size = UDim2.new(0, 14, 0, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(frac, 0, 0.5, 0), BackgroundColor3 = Config.Colors.Text, BorderSizePixel = 0, ZIndex = 2, Parent = bg})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = knob})

    local lastVal = default
    local function visual(v)
        local pos = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(pos, 0, 1, 0)
        knob.Position = UDim2.new(pos, 0, 0.5, 0)
        valueBox.Text = show(v)
    end
    -- commit: move the bar, remember it, tell the feature (only when the value really changed)
    local function commit(val)
        val = math.clamp(val, min, max)
        visual(val)
        if val == lastVal then return end
        lastVal = val
        if not noSave then
            local s = State.Store.sliders
            if type(s) ~= "table" then s = {} State.Store.sliders = s end
            s[text] = val
            SaveStore()
        end
        if callback then State.SafeCall("slider " .. text, callback, val) end
    end
    -- "type the number you see": find the slider step whose displayed number is closest to what was typed
    local function parseTyped(s)
        local n = tonumber(tostring(s):match("%-?%d+%.?%d*"))
        if not n then return nil end
        if fmt and (max - min) <= 20000 then
            local best, bestD = nil, math.huge
            for r = min, max do
                local sr = tonumber(show(r):match("%-?%d+%.?%d*"))
                if sr then
                    local d = math.abs(sr - n)
                    if d < bestD then best, bestD = r, d if d == 0 then break end end
                end
            end
            if best then return best end
        end
        return math.clamp(math.floor(n + 0.5), min, max)
    end
    table.insert(State.Connections, valueBox.Focused:Connect(function()
        Tween(valueBox, 0.1, {BackgroundTransparency = 0.3})
    end))
    table.insert(State.Connections, valueBox.FocusLost:Connect(function()
        Tween(valueBox, 0.1, {BackgroundTransparency = 1})
        local v = parseTyped(valueBox.Text)
        if v then commit(v) else visual(lastVal) end
        visual(lastVal)
    end))

    local dragging = false
    local function update(input)
        local pos = math.clamp((input.Position.X - bg.AbsolutePosition.X) / math.max(bg.AbsoluteSize.X, 1), 0, 1)
        commit(math.floor(min + (max - min) * pos + 0.5))
    end

    CardHover(row, hit)
    table.insert(State.Connections, hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            Tween(knob, 0.1, {Size = UDim2.new(0, 18, 0, 18)})
            update(input)
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
            commit(origDefault) -- right-click = back to the default
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            Tween(knob, 0.12, {Size = UDim2.new(0, 14, 0, 14)})
        end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input) end
    end))
    if savedV and callback then State.SafeCall("slider " .. text, callback, default) end -- apply the remembered value
    -- Lets other code (presets) move the slider and its number without firing the callback.
    return {Frame = row, Set = function(v)
        v = math.clamp(tonumber(v) or min, min, max)
        lastVal = v
        visual(v)
    end}
end

-- A keybind row. Click it, press a key; Escape = unbind; click it again (or wait 10s) to cancel.
function UI:CreateKeybind(parent, text, default, callback)
    default = default or Enum.KeyCode.Unknown
    local keys = State.Store.keys
    if type(keys) ~= "table" then keys = {} State.Store.keys = keys end
    local sk = keys[text]
    local loadedKey = false
    if type(sk) == "string" then
        local okk, kc = pcall(function() return Enum.KeyCode[sk] end)
        if okk and kc then default = kc loadedKey = true end
    end
    local function keyName(k) return (k == Enum.KeyCode.Unknown) and "none" or k.Name end
    local row = Card(parent, 38)
    Create("TextLabel", {Size = UDim2.new(1, -100, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = row})
    local button = Create("TextButton", {Size = UDim2.new(0, 80, 0, 24), Position = UDim2.new(1, -90, 0.5, -12), BackgroundColor3 = Config.Colors.Header, Text = keyName(default), TextColor3 = Config.Colors.Accent, TextSize = 12, Font = Enum.Font.GothamBold, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = button})
    local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = button})

    local current = default
    local capturing = false
    local token = 0
    local cancel
    local function finish()
        capturing = false
        token += 1
        State.Rebinding = false
        State.ActiveRebind = nil
        if State.CancelRebind == cancel then State.CancelRebind = nil end
        stroke.Color = Config.Colors.Border
    end
    cancel = function()
        button.Text = keyName(current)
        finish()
    end
    -- State.KeyRows[name] = {key, callback, shows}: the same key can be shown in two places (its own page and the Binds page)
    State.KeyRows = State.KeyRows or {}
    local rec = State.KeyRows[text]
    if not rec then rec = {key = default, shows = {}} State.KeyRows[text] = rec end
    rec.key, rec.callback = default, rec.callback or callback
    rec.shows[#rec.shows + 1] = function(k) current = k button.Text = keyName(k) end
    local function assign(key) -- key == nil means "unbind"
        current = key or Enum.KeyCode.Unknown
        finish()
        rec.key = current
        for _, show in ipairs(rec.shows) do show(current) end
        if current ~= Enum.KeyCode.Unknown then
            for other, o in pairs(State.KeyRows) do
                if other ~= text and o.key == current then Notify(current.Name .. " is also used by: " .. other .. " (both will react)") end
            end
        end
        if callback then State.SafeCall("keybind " .. text, callback, current) end
        local ks = State.Store.keys
        if type(ks) ~= "table" then ks = {} State.Store.keys = ks end
        ks[text] = current.Name
        SaveStore()
        if State.OnKeysChanged then pcall(State.OnKeysChanged) end
    end

    table.insert(State.Connections, button.MouseButton1Click:Connect(function()
        if capturing then cancel() return end -- second click = cancel
        if State.CancelRebind then pcall(State.CancelRebind) end -- only one row can listen at a time
        capturing = true
        token += 1
        local my = token
        button.Text = "press a key..."
        stroke.Color = Config.Colors.Accent
        State.Rebinding = true
        State.CancelRebind = cancel
        -- called by the global input handler with the pressed KeyCode, or nil for Escape (= unbind, "Unknown" never matches a real key)
        State.ActiveRebind = function(key) assign(key) end
        task.delay(10, function() if capturing and token == my then cancel() end end)
    end))
    if loadedKey and callback then State.SafeCall("keybind " .. text, callback, default) end -- apply the remembered key
    return {Frame = row, Set = function(k) current = k or Enum.KeyCode.Unknown rec.key = current for _, show in ipairs(rec.shows) do show(current) end end}
end

-- A plain full-width button. Returns the TextButton so the caller can wire .MouseButton1Click. Optional 4th arg = tooltip.
function UI:CreateButton(parent, text, color, tip)
    local btn = Create("TextButton", {Size = UDim2.new(1, -10, 0, 34), BackgroundColor3 = color and Tone(color) or Config.Colors.Header, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextWrapped = true, Parent = parent, AutoButtonColor = true})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = btn})
    Create("UIStroke", {Color = color or Config.Colors.Border, Thickness = 1, Transparency = color and 0.55 or 0.4, Parent = btn})
    if tip then UI:Tip(btn, tip) end
    return btn
end

-- A labelled text box. Returns the TextBox.
function UI:CreateTextBox(parent, placeholder)
    local box = Create("TextBox", {Size = UDim2.new(1, -10, 0, 32), BackgroundColor3 = Config.Colors.Card, Text = "", PlaceholderText = tostring(placeholder or ""), PlaceholderColor3 = Config.Colors.TextDark, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextWrapped = true, Parent = parent})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = box})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = box})
    local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = box})
    table.insert(State.Connections, box.Focused:Connect(function() stroke.Color = Config.Colors.Accent end))
    table.insert(State.Connections, box.FocusLost:Connect(function() stroke.Color = Config.Colors.Border end))
    return box
end

-- An option row: label on the left, a value pill on the right ("ON" lights up). Click anywhere to change it.
-- Pass the text as "Label: Value"; assigning .Text later re-splits it, so old button-style code keeps working.
function UI:CreateOption(parent, text, onClick)
    local row = Card(parent, 36)
    local lbl = Create("TextLabel", {Size = UDim2.new(1, -150, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
    local pill = Create("TextLabel", {Size = UDim2.new(0, 132, 0, 22), Position = UDim2.new(1, -140, 0.5, -11), BackgroundColor3 = Config.Colors.Header, Text = "", TextSize = 11, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = pill})
    local function render(t)
        t = tostring(t)
        local name, val = t:match("^(.-):%s*(.*)$")
        if not name then name, val = t, "" end
        lbl.Text = name
        pill.Text = val
        local on = (val == "ON")
        pill.BackgroundColor3 = on and Config.Colors.Accent or Config.Colors.Header
        pill.TextColor3 = on and Config.Colors.Text or ((val == "OFF") and Config.Colors.TextDark or Config.Colors.Accent)
    end
    render(text)
    local hit = Create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = row})
    CardHover(row, hit)
    if onClick then table.insert(State.Connections, hit.MouseButton1Click:Connect(function(...) State.SafeCall("option " .. tostring(text), onClick, ...) end)) end
    return setmetatable({MouseButton1Click = hit.MouseButton1Click, Frame = row}, {__newindex = function(_, k, v) if k == "Text" then render(v) end end})
end

-- A read-only info/output line. Returns the TextLabel so the caller can set .Text later.
function UI:CreateInfo(parent, text)
    local lbl = Create("TextLabel", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text or "", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = parent})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = lbl})
    return lbl
end

-- A collapsible section. Returns a container frame -- create controls INTO it (UI:CreateButton(section, ...)).
-- Clicking the header shows/hides the group so a big tab stays tidy (and the hub remembers which you closed).
-- Hidden bodies are skipped by the page's UIListLayout, so collapsing actually closes the gap. startOpen defaults to true.
function UI:CreateSection(parent, title, startOpen)
    local open = (startOpen ~= false)
    local savedOpen = State.Store.sections and State.Store.sections[title]
    if type(savedOpen) == "boolean" then open = savedOpen end
    local head = Create("TextButton", {Size = UDim2.new(1, -10, 0, 34), BackgroundColor3 = Config.Colors.Header, Text = "", AutoButtonColor = true, Parent = parent})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = head})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = head})
    local accent = Create("Frame", {Size = UDim2.new(0, 3, 0, 16), Position = UDim2.new(0, 0, 0.5, -8), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, Parent = head})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = accent})
    Create("TextLabel", {Size = UDim2.new(1, -44, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = head})
    local arrow = Create("TextLabel", {Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1, Text = "v", TextColor3 = Config.Colors.TextDark, TextSize = 13, Font = Enum.Font.GothamBold, Parent = head})
    local body = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = open, Parent = parent})
    Create("UIListLayout", {Parent = body, Padding = UDim.new(0, 6)})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = body})
    arrow.Text = body.Visible and "v" or ">"
    local function setOpen(o)
        body.Visible = o
        arrow.Text = o and "v" or ">"
    end
    table.insert(State.Connections, head.MouseButton1Click:Connect(function()
        local o = not body.Visible
        setOpen(o)
        local s = State.Store.sections
        if type(s) ~= "table" then s = {} State.Store.sections = s end
        s[title] = o
        SaveStore()
    end))
    table.insert(State.Sections, {parent = parent, setOpen = setOpen})
    State.SectionBodies = State.SectionBodies or {}
    State.SectionBodies[body] = {setOpen = setOpen, title = title}
    return body
end

-- A dropdown. items is a list of strings; onPick(value) fires on selection. Returns a table with
-- :SetItems(list) so the caller can refill it, :Set(name) to change the shown value without firing onPick,
-- :Close(), .Value (last pick) and .Frame. The open list overlaps whatever's below it; only one is open at a time.
function UI:CreateDropdown(parent, placeholder, onPick)
    local holder = Create("Frame", {Size = UDim2.new(1, -10, 0, 30), BackgroundTransparency = 1, Parent = parent, ZIndex = 2})
    local head = Create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Config.Colors.Card, Text = "  " .. tostring(placeholder), TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder, ZIndex = 2})
    Create("UIPadding", {PaddingRight = UDim.new(0, 26), Parent = head}) -- keep text clear of the arrow
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = head})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = head})
    local arrow = Create("TextLabel", {Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(1, -24, 0, 0), BackgroundTransparency = 1, Text = "v", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.GothamBold, Parent = holder, ZIndex = 3})

    -- The open list floats; ZIndex high so it draws over the detected line and text box.
    local list = Create("Frame", {Size = UDim2.new(1, 0, 0, 0), Position = UDim2.new(0, 0, 0, 32), BackgroundColor3 = Config.Colors.Main, Visible = false, Parent = holder, ZIndex = 5, ClipsDescendants = true})
    Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = list})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = list})
    local scroll = Create("ScrollingFrame", {Size = UDim2.new(1, -4, 1, -4), Position = UDim2.new(0, 2, 0, 2), BackgroundTransparency = 1, ScrollBarThickness = 3, BorderSizePixel = 0, Parent = list, ZIndex = 5, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y})
    Create("UIListLayout", {Parent = scroll, Padding = UDim.new(0, 2)})

    local obj = {Open = false, Frame = holder, Value = nil}
    local function relayout()
        local rows = 0
        for _, c in ipairs(scroll:GetChildren()) do if c:IsA("GuiObject") then rows += 1 end end
        local h = obj.Open and (math.min(math.max(rows, 1), 6) * 26 + 4) or 0
        list.Visible = obj.Open
        list.Size = UDim2.new(1, 0, 0, h)
        -- Grow the holder too: the page's layout then pushes everything below it down, and the
        -- scrolling page can't clip the list (it used to get cut off near the bottom of a tab).
        holder.Size = UDim2.new(1, -10, 0, obj.Open and (34 + h) or 30)
    end
    local function setOpen(o)
        if o and State.OpenDropdown and State.OpenDropdown ~= obj then pcall(State.OpenDropdown.Close, State.OpenDropdown) end
        obj.Open = o
        State.OpenDropdown = o and obj or (State.OpenDropdown ~= obj and State.OpenDropdown or nil)
        arrow.Text = o and "^" or "v"
        relayout()
    end
    function obj:Close() if obj.Open then setOpen(false) end end
    function obj:Set(name)
        obj.Value = name
        head.Text = "  " .. tostring(name)
    end
    table.insert(State.Connections, head.MouseButton1Click:Connect(function() setOpen(not obj.Open) end))

    function obj:SetItems(items)
        for _, c in ipairs(scroll:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
        items = type(items) == "table" and items or {}
        if #items == 0 then
            Create("TextLabel", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "  (nothing to pick yet)", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, Parent = scroll, ZIndex = 5})
        end
        for _, name in ipairs(items) do
            name = tostring(name)
            local picked = (name == obj.Value)
            local row = Create("TextButton", {Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Config.Colors.Header, Text = "  " .. name, TextColor3 = picked and Config.Colors.Accent or Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = scroll, ZIndex = 5})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = row})
            table.insert(State.Connections, row.MouseButton1Click:Connect(function()
                obj.Value = name
                head.Text = "  " .. name
                setOpen(false)
                if onPick then State.SafeCall("dropdown pick", onPick, name) end
            end))
        end
        relayout() -- a list refilled while open resizes at once
    end
    return obj
end

-- FEATURES
local Features = {}

-- Noclip helpers (kept on State so they cost no top-level locals).
-- HrpBlocked(char, cf): would your body at cf be INSIDE solid map geometry? (terrain and other players ignored)
State.HrpBlocked = function(char, cf)
    local op = OverlapParams.new()
    op.FilterType = Enum.RaycastFilterType.Exclude
    op.FilterDescendantsInstances = {char}
    local ok, hits = pcall(function() return workspace:GetPartBoundsInBox(cf, Vector3.new(2.4, 4.4, 1.4), op) end)
    if not ok or type(hits) ~= "table" then return false end
    for _, p in ipairs(hits) do
        local m = p:FindFirstAncestorOfClass("Model")
        if p.CanCollide and not p:IsA("Terrain") and not (m and m:FindFirstChildOfClass("Humanoid")) then
            return true
        end
    end
    return false
end
State.FallY = function()
    local ok, v = pcall(function() return workspace.FallenPartsDestroyHeight end)
    if ok and type(v) == "number" and v > -1e6 then return v end
    return -500
end

-- FRIEND WHITELIST: players listed here (typed names, and optionally your Roblox friends) are never picked or
-- hit by Fling All, Fling, Pin/Juggle, Visual combo, Possess, Telekinesis attack, limb rain/missiles or vehicle yeet.
-- State.Features.Whitelist = {Enabled = true, Friends = false}; names are matched against Name AND DisplayName
-- (case-insensitive). API: State.WLHas(player) -> bool, State.WLToggle(playerOrName) -> now-listed bool,
-- State.WLSetFriends(bool), State.WLSetEnabled(bool), State.WLSetNames("a, b, c"), State.WLText() -> "a, b".
do
    local WL = {Enabled = true, Friends = false}
    State.Features.Whitelist = WL
    local names = {}
    local friendCache = setmetatable({}, {__mode = "k"})
    local function key(x)
        local raw
        if typeof(x) == "Instance" and x:IsA("Player") then raw = x.Name else raw = tostring(x or "") end
        return (raw:match("^%s*(.-)%s*$") or ""):lower()
    end
    local function save()
        local list = {}
        for n in pairs(names) do list[#list + 1] = n end
        table.sort(list)
        State.Store.wl = {names = table.concat(list, ","), friends = WL.Friends, enabled = WL.Enabled}
        SaveStore()
    end
    local function parse(str)
        names = {}
        for part in tostring(str or ""):gmatch("[^,;\n]+") do
            local k = key(part)
            if k ~= "" then names[k] = true end
        end
    end
    local saved = State.Store.wl
    if type(saved) == "table" then
        if type(saved.names) == "string" then parse(saved.names) end
        if type(saved.friends) == "boolean" then WL.Friends = saved.friends end
        if type(saved.enabled) == "boolean" then WL.Enabled = saved.enabled end
    end
    local function isFriend(pl) -- may yield once per player (cached afterwards)
        local c = friendCache[pl]
        if c ~= nil then return c end
        local ok, r = pcall(function() return Players.LocalPlayer:IsFriendsWith(pl.UserId) end)
        if ok then
            friendCache[pl] = (r == true)
            return r == true
        end
        friendCache[pl] = false
        task.delay(15, function() friendCache[pl] = nil end) -- network hiccup: ask again later
        return false
    end
    State.WLHas = function(pl)
        if not WL.Enabled or typeof(pl) ~= "Instance" or pl == Players.LocalPlayer then return false end
        if names[key(pl)] or names[(pl.DisplayName or ""):lower()] then return true end
        if WL.Friends then return isFriend(pl) end
        return false
    end
    State.WLToggle = function(x)
        local k = key(x)
        if k == "" then return false end
        if names[k] then names[k] = nil else names[k] = true end
        save()
        return names[k] == true
    end
    State.WLSetNames = function(str) parse(str) save() end
    State.WLText = function()
        local list = {}
        for n in pairs(names) do list[#list + 1] = n end
        table.sort(list)
        return table.concat(list, ", ")
    end
    State.WLSetFriends = function(v)
        WL.Friends = v and true or false
        save()
        if WL.Friends then -- warm the cache so the first Fling All already knows who your friends are
            task.spawn(function() for _, pl in ipairs(Players:GetPlayers()) do if pl ~= Players.LocalPlayer then isFriend(pl) end end end)
        end
    end
    State.WLSetEnabled = function(v) WL.Enabled = v and true or false save() end
    if WL.Friends then State.WLSetFriends(true) end
end

-- FLY: smooth acceleration + braking (hover when you let go), Shift = 2x boost, leans into movement, and on
-- disable you are stood upright with your speed cancelled (safe landing). The per-frame input code in the main
-- loop still writes State.Constraints.LV.VectorVelocity / AO.CFrame: those two are small proxies that feed the
-- smoother below, the real constraints live in Constraints.RealLV / RealAO. Only your own body moves, so
-- everyone sees it.
function Features:ToggleFly(val)
    val = val and true or false
    local FF = State.Features.Fly
    local C = State.Constraints
    local char, hrp, hum = GetChar()
    -- intact = the constraints still sit in the CURRENT body (after a respawn the old ones are orphaned: rebuild)
    local flyIntact = hrp ~= nil and C.Att ~= nil and C.Att.Parent == hrp and C.RealLV ~= nil and C.RealLV.Parent == hrp
    if val and FF.Enabled and flyIntact then return end
    if not val and not FF.Enabled then return end
    local function teardown()
        local c = State.Constraints
        if c.Conn then pcall(function() c.Conn:Disconnect() end) end
        for _, k in ipairs({"RealLV", "RealAO", "Att"}) do
            if c[k] then pcall(function() c[k]:Destroy() end) end
        end
        State.Constraints = {}
    end
    if not val then
        FF.Enabled = false
        teardown()
        if hrp and hrp.Parent then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            local look = hrp.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.01 then hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat) end -- stand upright
        end
        if hum then
            hum.PlatformStand = false
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) -- lands normally, no stuck ragdoll
        end
        SyncToggle("Fly", false)
        Notify("Fly Disabled")
        return
    end
    if not hrp or not hum then
        if not FF.Enabled then SyncToggle("Fly", false) Notify("Fly: no character yet") end
        return
    end
    teardown() -- stale pieces from before a respawn
    FF.Enabled = true
    local att = Create("Attachment", {Parent = hrp, Name = "JudoFlyAtt"})
    local lv = Create("LinearVelocity", {Parent = hrp, Attachment0 = att, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero, MaxForce = math.huge})
    local ao = Create("AlignOrientation", {Parent = hrp, Attachment0 = att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 60, CFrame = hrp.CFrame})
    local target, smooth = Vector3.zero, Vector3.zero
    local lvProxy = setmetatable({}, {
        __index = function(_, k)
            if k == "VectorVelocity" then return target end
            if k == "Destroy" then return function() pcall(function() lv:Destroy() end) end end
            return lv[k]
        end,
        __newindex = function(_, k, v)
            if k == "VectorVelocity" then target = v else lv[k] = v end
        end,
    })
    local aoProxy = setmetatable({}, {
        __index = function(_, k)
            if k == "Destroy" then return function() pcall(function() ao:Destroy() end) end end
            return ao[k]
        end,
        __newindex = function(_, k, v)
            if k == "CFrame" then
                local lk = v.LookVector
                local flat = Vector3.new(lk.X, 0, lk.Z)
                if flat.Magnitude < 0.01 then flat = hrp.CFrame.LookVector * Vector3.new(1, 0, 1) end
                if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
                local lean = math.clamp(smooth.Magnitude / math.max(FF.Speed, 1), 0, 1) * math.rad(30)
                ao.CFrame = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(-lean, 0, 0)
            else
                ao[k] = v
            end
        end,
    })
    local conn = RunService.Heartbeat:Connect(function(dt)
        if not lv.Parent then return end
        local sk = FF.SprintKey
        local sprint = typeof(sk) == "EnumItem" and sk ~= Enum.KeyCode.Unknown and (State.KeysDown[sk] or UserInputService:IsKeyDown(sk))
        local want = target * (sprint and (tonumber(FF.SprintMult) or 2) or 1)
        local rate = (want.Magnitude > 0.1) and 7 or 10 -- speed up a bit slower than you brake
        smooth = smooth:Lerp(want, 1 - math.exp(-dt * rate))
        if smooth.Magnitude < 0.05 and want.Magnitude < 0.05 then smooth = Vector3.zero end
        lv.VectorVelocity = smooth
    end)
    State.Constraints = {LV = lvProxy, AO = aoProxy, Att = att, RealLV = lv, RealAO = ao, Conn = conn}
    hum.PlatformStand = true
    SyncToggle("Fly", true)
    Notify("Fly Enabled (" .. ((typeof(FF.SprintKey) == "EnumItem" and FF.SprintKey ~= Enum.KeyCode.Unknown) and FF.SprintKey.Name or "no sprint key") .. " = boost)")
end

-- NOCLIP: walk through walls (own body only, others see you pass through). Turning it OFF is safe: if you are
-- inside a wall you are lifted out to the nearest free spot (or put back at your last safe spot), and while it
-- is on a watcher pulls you back from the void if you fall out of the map.
function Features:ToggleNoclip(val)
    val = val and true or false
    local N = State.Features.Noclip
    if val == N.Enabled then return end
    if val then local SX = State.Features.SafeNoclip if SX and SX.On and Features.ToggleSafeNoclip then Features:ToggleSafeNoclip(false) end end -- one noclip at a time
    N.Enabled = val
    N.Gen = (N.Gen or 0) + 1
    local gen = N.Gen
    if not val then
        local moved = false
        local char, hrp = GetChar()
        if char and hrp and hrp.Parent then
            local void = hrp.Position.Y < State.FallY() + 80
            if void and N.LastSafe then
                hrp.CFrame = N.LastSafe moved = true
            elseif State.HrpBlocked(char, hrp.CFrame) then
                for i = 1, 40 do
                    local cf = hrp.CFrame + Vector3.new(0, i * 3, 0)
                    if not State.HrpBlocked(char, cf) then hrp.CFrame = cf moved = true break end
                end
                if not moved and N.LastSafe then hrp.CFrame = N.LastSafe moved = true end
            end
            if moved then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
        end
        for part, canCollide in pairs(N.OriginalCollisions) do
            if part and part.Parent then part.CanCollide = canCollide end
        end
        N.OriginalCollisions = {}
        Notify(moved and "Noclip Disabled (moved you out of the wall)" or "Noclip Disabled")
    else
        Notify("Noclip Enabled")
        local char0, hrp0 = GetChar()
        N.LastSafe = hrp0 and hrp0.CFrame or nil
        task.spawn(function()
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            while State.Active and N.Enabled and N.Gen == gen do
                task.wait(0.2)
                local char, hrp = GetChar()
                if char and hrp and hrp.Parent then
                    if hrp.Position.Y < State.FallY() + 80 and N.LastSafe then
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.CFrame = N.LastSafe
                        Notify("Noclip: pulled you back from the void")
                    else
                        rp.FilterDescendantsInstances = {char}
                        local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -8, 0), rp)
                        if hit and not State.HrpBlocked(char, hrp.CFrame) then N.LastSafe = hrp.CFrame end
                    end
                end
            end
        end)
    end
    SyncToggle("Noclip", val)
end

function Features:ToggleWalkSpeed(val)
    local _, _, hum = GetChar()
    if not hum then State.Features.WalkSpeed.Enabled = val and true or false SyncToggle("WalkSpeed", State.Features.WalkSpeed.Enabled) return end -- applied on respawn
    local wasEnabled = State.Features.WalkSpeed.Enabled
    -- Set the flag BEFORE changing WalkSpeed, so the "game changed my speed" listener doesn't undo a disable.
    State.Features.WalkSpeed.Enabled = val
    if val then
        if not wasEnabled then State.Features.WalkSpeed.Original = hum.WalkSpeed end
        hum.WalkSpeed = State.Features.WalkSpeed.Value
    elseif wasEnabled then
        hum.WalkSpeed = State.Features.WalkSpeed.Original
    end
    SyncToggle("WalkSpeed", val)
end

function Features:ToggleJumpPower(val)
    local _, _, hum = GetChar()
    if not hum then State.Features.JumpPower.Enabled = val and true or false SyncToggle("JumpPower", State.Features.JumpPower.Enabled) return end -- applied on respawn
    local wasEnabled = State.Features.JumpPower.Enabled
    -- Set the flag BEFORE changing values, so the "game changed my jump" listener doesn't undo a disable.
    State.Features.JumpPower.Enabled = val
    if val then
        if not wasEnabled then
            State.Features.JumpPower.Original = hum.JumpPower
            State.Features.JumpPower.OriginalHeight = hum.JumpHeight
            State.Features.JumpPower.OriginalUse = hum.UseJumpPower
        end
        if hum.UseJumpPower then
            hum.JumpPower = State.Features.JumpPower.Value
        else
            hum.JumpHeight = (State.Features.JumpPower.Value^2) / (2 * workspace.Gravity)
        end
    elseif wasEnabled then
        -- Writing JumpPower/JumpHeight silently flips UseJumpPower, so restore ONLY the original mode's value, then the flag.
        local JP = State.Features.JumpPower
        if JP.OriginalUse == false then hum.JumpHeight = JP.OriginalHeight else hum.JumpPower = JP.Original end
        if JP.OriginalUse ~= nil then hum.UseJumpPower = JP.OriginalUse end
    end
    SyncToggle("JumpPower", val)
end

function Features:ToggleFling(val)
    val = val and true or false
    if val == State.Features.Fling.Enabled then return end
    State.Features.Fling.Enabled = val
    if val then
        -- Touch fling needs your body to actually TOUCH people, so it must NOT use noclip
        -- (noclip turns off your collisions, so nothing ever gets hit - that was the bug).
        -- Each enable gets its own number, so a quick off/on can't leave two fling loops running.
        State.Features.Fling.Gen += 1
        local myGen = State.Features.Fling.Gen
        task.spawn(function()
            local function running() return State.Active and State.Features.Fling.Enabled and State.Features.Fling.Gen == myGen end
            local nudge = 0.1
            while running() do
                RunService.Heartbeat:Wait()
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 and not hum.Sit and running() then
                  -- pcall: one bad frame (body destroyed mid-step) must not kill the loop for the rest of the session
                  pcall(function()
                    -- Spike your velocity right after physics (others' collisions with you use this huge value),
                    -- then put it back before your own next physics step so YOU don't get launched.
                    local v = hrp.AssemblyLinearVelocity
                    if v ~= v or v.Magnitude > 250 then v = Vector3.zero end -- never feed a NaN / runaway speed back in
                    hrp.AssemblyLinearVelocity = v * 10000 + Vector3.new(0, 10000, 0)
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 1000000, 0) -- spin-whip: real fling scripts use angular velocities in the millions - this is what makes the hit strong
                    RunService.RenderStepped:Wait()
                    hrp.AssemblyLinearVelocity = v
                    hrp.AssemblyAngularVelocity = Vector3.zero -- stop the spin before your OWN physics step so you don't whirl off
                    RunService.Stepped:Wait()
                    hrp.AssemblyLinearVelocity = v + Vector3.new(0, nudge, 0)
                    nudge = -nudge -- tiny up/down wobble keeps your position updates flowing to the server
                  end)
                end
            end
            -- loop ended (toggled off / unloaded): make sure you are not left spinning
            local _, h = GetChar()
            if h and h.Parent then h.AssemblyAngularVelocity = Vector3.zero end
        end)
        local warnMsg = State.Features.Fly.Enabled and " (turn Fly off or it won't fling)"
            or (State.Features.Noclip.Enabled or (State.Features.SafeNoclip and State.Features.SafeNoclip.On)) and " (turn Noclip off or it won't fling)" or ""
        Notify("Fling Enabled" .. warnMsg)
    else
        Notify("Fling Disabled")
    end
    SyncToggle("Fling", val)
end

local function TeleportTo(p)
    local _, hrp = GetChar()
    local tHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then Notify("You have no character") return end
    if not tHrp then Notify(p.DisplayName .. " has no character") return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    if State.SNCNote then State.SNCNote(1.5) end -- safe noclip: your own teleport, not an anomaly
    hrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 3) -- 3 studs behind them
    Notify("Teleported to " .. p.DisplayName)
end

-- Fling one player: ride them with fling on for up to 3s, then put you back where you were. abort() (optional)
-- is polled each frame so Fling-All can be cancelled mid-way.
local function FlingPlayer(p, abort)
    if p == Players.LocalPlayer then return end
    if State.WLHas(p) then Notify(p.DisplayName .. " is on your friend whitelist - skipped") return end
    if State.Features.Fling.Busy then Notify("Already flinging") return end
    local _, hrp = GetChar()
    local tChar = p.Character
    local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not hrp then Notify("You have no character") return end
    if not tHrp or not tHum then Notify(p.DisplayName .. " has no character") return end

    State.Features.Fling.Busy = true
    local oldCF = hrp.CFrame
    -- Fly's LinearVelocity would cancel the fling's velocity spikes, so pause fly during the fling.
    local wasFlying = State.Features.Fly.Enabled
    if wasFlying then Features:ToggleFly(false) end
    -- Same for noclip: you have to be solid to hit them.
    local wasNoclip = State.Features.Noclip.Enabled
    if wasNoclip then Features:ToggleNoclip(false) end
    local wasEnabled = State.Features.Fling.Enabled
    if not wasEnabled then Features:ToggleFling(true) end
    Notify("Flinging " .. p.DisplayName)
    -- pcall: if anything errors mid-fling, still run the restore code below (otherwise Busy stays
    -- stuck on "Already flinging" and fly/noclip never come back).
    local result = {peak = 0, moved = 0, secs = 0, flung = false}
    local ok, err = pcall(function()
        local start = tick()
        local startPos = tHrp.Position
        local flungAt
        -- Stop early if they leave, die, respawn, you die, get whitelisted, or the script is unloaded / the caller aborts.
        while tick() - start < 3 and State.Active and p.Parent and tHrp.Parent and tHum.Health > 0 and hrp.Parent
            and not State.WLHas(p) and not (abort and abort()) do
            RunService.Heartbeat:Wait()
            local jitter = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)) * 0.1
            hrp.CFrame = tHrp.CFrame * CFrame.new(jitter)
            -- measure what really happened to THEM (their replicated position/speed as your client sees it)
            local sp = tHrp.AssemblyLinearVelocity.Magnitude
            if sp == sp and sp > result.peak then result.peak = sp end
            result.moved = (tHrp.Position - startPos).Magnitude
            if not flungAt and (result.peak > 300 or result.moved > 60) then flungAt = tick() end
            if flungAt and tick() - flungAt > 0.5 then break end -- they are gone: stop riding them into orbit
        end
        result.secs = tick() - start
        result.flung = result.peak > 300 or result.moved > 60
    end)
    if not ok then warn("[Judo Hub] fling error: " .. tostring(err)) end
    pcall(function() if not wasEnabled then Features:ToggleFling(false) end end)
    task.wait(0.1) -- let the fling loop finish its last frame before putting you back
    pcall(function()
        if hrp.Parent then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            hrp.CFrame = oldCF
        end
    end)
    if wasNoclip and State.Active then pcall(function() Features:ToggleNoclip(true) end) end
    if wasFlying and State.Active then pcall(function() Features:ToggleFly(true) end) end
    State.Features.Fling.Busy = false
    State.Features.Fling.LastResult = result
    return result
end

-- ===== TROLL PACK: fling-all, juggle, giant/tiny size, limb scatter =====

-- Fling every other player, one after another (you can only be in one spot, so it's sequential).
-- Press the button again while it runs to cancel (you are put back where you started).
local function FlingAll()
    local T = State.Features.Troll
    if T.FlingAllOn then
        T.FlingAllOn = false
        T.FlingAllGen = (T.FlingAllGen or 0) + 1
        Notify("Fling all cancelled")
        return
    end
    T.FlingAllOn = true
    T.FlingAllGen = (T.FlingAllGen or 0) + 1
    local gen = T.FlingAllGen
    local function aborted() return not State.Active or T.FlingAllGen ~= gen end
    task.spawn(function()
        local n = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if aborted() then break end
            if p ~= Players.LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and not State.WLHas(p) then
                while State.Features.Fling.Busy and not aborted() do task.wait(0.1) end
                if aborted() then break end
                -- pcall: one bad target (left mid-fling, etc.) must not wedge FlingAllOn on "running" forever
                local okf, errf = pcall(FlingPlayer, p, aborted)
                if not okf then warn("[Judo Hub] fling-all error: " .. tostring(errf)) end
                n = n + 1
                task.wait(0.25)
            end
        end
        if T.FlingAllGen == gen then T.FlingAllOn = false end
        if not aborted() then Notify(n > 0 and ("Fling all done (" .. n .. " players)") or "Fling all: nobody else to fling") end
    end)
end

-- Juggle: ride on top of a target with the fling velocity-spikes on, so they never get to land.
-- Switching target while juggling hands over smoothly; your fly/noclip/fling/position are restored once at the end.
local function ToggleJuggle(p)
    local T = State.Features.Troll
    if not p or p == Players.LocalPlayer then return false end
    local prev = T.Juggling
    T.JuggleGen += 1
    if prev == p then T.Juggling = nil Notify("Juggle off") return false end
    if State.WLHas(p) then
        T.JuggleGen -= 1 -- undo the bump above: the current juggle (if any) carries on untouched
        Notify(p.DisplayName .. " is on your friend whitelist - skipped")
        return prev ~= nil
    end
    T.Juggling = p
    local myGen = T.JuggleGen
    if not T.Saved then -- first target of this session: remember how to put you back
        local _, hrp0 = GetChar()
        T.Saved = {fly = State.Features.Fly.Enabled, noclip = State.Features.Noclip.Enabled, fling = State.Features.Fling.Enabled, cf = hrp0 and hrp0.CFrame}
        if T.Saved.fly then Features:ToggleFly(false) end
        if T.Saved.noclip then Features:ToggleNoclip(false) end
        if not T.Saved.fling then Features:ToggleFling(true) end
    end
    local saved = T.Saved
    Notify("Juggling " .. p.DisplayName)
    task.spawn(function()
        local wlCheck = 0
        while State.Active and T.Juggling == p and T.JuggleGen == myGen and p.Parent do
            RunService.Heartbeat:Wait()
            if tick() - wlCheck > 1 then -- they were added to the friend whitelist mid-juggle: let them go
                wlCheck = tick()
                if State.WLHas(p) then Notify(p.DisplayName .. " is whitelisted - juggle released") break end
            end
            local _, h = GetChar()
            local tHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if h and tHrp then h.CFrame = tHrp.CFrame end
        end
        if T.JuggleGen ~= myGen and T.Juggling ~= nil then return end -- a newer target took over; it restores at the end
        if T.JuggleGen == myGen then T.Juggling = nil end
        if T.Saved == saved then T.Saved = nil end
        if not State.Active then return end
        pcall(function() if not saved.fling then Features:ToggleFling(false) end end)
        pcall(function() if saved.fly then Features:ToggleFly(true) end end)
        pcall(function() if saved.noclip then Features:ToggleNoclip(true) end end)
        local _, h2 = GetChar()
        if h2 and saved.cf then h2.AssemblyLinearVelocity = Vector3.zero h2.AssemblyAngularVelocity = Vector3.zero h2.CFrame = saved.cf end
    end)
    return true
end

-- Limb scatter: Enabled=false does NOT detach - the parts stay one assembly, so velocity just moves
-- your whole body (that's why it flung you). You must DESTROY the joints so each limb is its own
-- assembly, then every part gets its own full-3D velocity AND 3-axis spin. Reassemble = respawn.
local function ScatterLimbs()
    local char, hrp = GetChar()
    if not char then Notify("No character") return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false) -- stop the Humanoid from re-grabbing the rig
        hum:ChangeState(Enum.HumanoidStateType.Physics)
    end) end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then pcall(function() d:Destroy() end) end
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            d.CanCollide = true
            d.AssemblyLinearVelocity = Vector3.new(math.random(-80, 80), math.random(30, 90), math.random(-80, 80))
            d.AssemblyAngularVelocity = Vector3.new(math.random(-50, 50), math.random(-50, 50), math.random(-50, 50))
        end
    end
    Notify("Limbs scattered - Reassemble (respawn) to reset")
end
local function Reassemble()
    local char = GetChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then hum.Health = 0 end -- cleanest reassembly is a fresh respawn
    Notify("Reassembling...")
end

-- Nearest other player to you (for auto-targeting troll combos).
local function TrollNearest()
    local _, hrp = GetChar()
    if not hrp then return nil end
    local best, bestD = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= Players.LocalPlayer and p.Character and not State.WLHas(p) then
            local h = p.Character:FindFirstChild("HumanoidRootPart")
            if h then
                local d = (h.Position - hrp.Position).Magnitude
                if d < bestD then bestD = d best = p end
            end
        end
    end
    return best
end

-- Limb rain: your scattered limbs are unanchored parts you own, so they fall and collide. TP above
-- the nearest player, scatter, respawn for a fresh set, repeat = a downpour of body parts on them.
-- SAFE LIMB DETACH (for limb rain that does not kill you): joints that touch HumanoidRootPart stay, every
-- other Motor6D is removed so each limb is its own physics piece (others see them fall), and RequiresNeck is
-- switched off so the humanoid does not die from losing its neck. Returns restore(): puts each limb back on its
-- joint (original collision flags too). If anything about the put-back fails you are respawned instead of left broken.
State.LimbDetach = function(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp and hum.Health > 0) then return nil end
    local recs = {}
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Motor6D") and d.Part0 and d.Part1 and d.Part0 ~= hrp and d.Part1 ~= hrp then
            recs[#recs + 1] = {inst = d, Name = d.Name, P0 = d.Part0, P1 = d.Part1, C0 = d.C0, C1 = d.C1, Parent = d.Parent, CC = d.Part1.CanCollide}
        end
    end
    if #recs == 0 then return nil end
    local oldNeck = hum.RequiresNeck
    pcall(function() hum.RequiresNeck = false end)
    for _, r in ipairs(recs) do pcall(function() r.inst:Destroy() end) end
    for _, r in ipairs(recs) do
        pcall(function()
            r.P1.CanCollide = true
            r.P1.AssemblyLinearVelocity = Vector3.new(math.random(-60, 60), math.random(20, 70), math.random(-60, 60))
            r.P1.AssemblyAngularVelocity = Vector3.new(math.random(-40, 40), math.random(-40, 40), math.random(-40, 40))
        end)
    end
    local done = false
    return function()
        if done then return true end
        done = true
        local alive = char.Parent ~= nil and hrp.Parent ~= nil and hum.Parent ~= nil and hum.Health > 0
        if not alive then return false end
        local ok = pcall(function()
            local placed = {[hrp] = true}
            for _ = 1, 12 do -- place limbs outward from the root, parent before child
                local progress = false
                for _, r in ipairs(recs) do
                    if placed[r.P0] and not placed[r.P1] then
                        r.P1.AssemblyLinearVelocity = Vector3.zero
                        r.P1.AssemblyAngularVelocity = Vector3.zero
                        r.P1.CFrame = r.P0.CFrame * r.C0 * r.C1:Inverse()
                        placed[r.P1] = true
                        progress = true
                    end
                end
                if not progress then break end
            end
            for _, r in ipairs(recs) do
                if not placed[r.P1] then error("limb could not be placed") end
            end
            for _, r in ipairs(recs) do
                local m = Instance.new("Motor6D")
                m.Name = r.Name
                m.Part0 = r.P0
                m.Part1 = r.P1
                m.C0 = r.C0
                m.C1 = r.C1
                m.Parent = r.Parent
                r.P1.CanCollide = r.CC
            end
        end)
        pcall(function() hum.RequiresNeck = oldNeck end)
        if not ok then
            pcall(function() hum.Health = 0 end) -- could not put you back together: a clean respawn beats a broken body
            return false
        end
        return true
    end
end

local SetFreecam -- forward-declared here (real definition is below) so ToggleLimbRain can call it
local function ToggleLimbRain()
    local T = State.Features.Troll
    local F = State.Features.Freecam
    T.RainGen += 1
    if T.Raining then
        T.Raining = false
        F.WatchPlayer = nil
        if T.RainFreecam then SetFreecam(false) T.RainFreecam = false end
        Notify("Limb rain off")
        return false
    end
    local target = TrollNearest() -- nil if you're alone; then we rain in place so you can still test it
    T.Raining = true
    local myGen = T.RainGen
    -- Auto-freecam locked on the victim (or you, if solo): lets you SEE it land, and keeps the camera
    -- scriptable through death (which should also kill the respawn white-flash).
    F.WatchPlayer = target or Players.LocalPlayer
    if not F.Enabled then SetFreecam(true) T.RainFreecam = true else T.RainFreecam = false end
    Notify(target and ("Raining limbs on " .. target.DisplayName) or "Raining in place (no one nearby)")
    task.spawn(function()
        while State.Active and T.Raining and T.RainGen == myGen do
            local char, hrp = GetChar()
            if char and hrp then
                if not (target and target.Parent and not State.WLHas(target)) then target = TrollNearest() end -- victim left / got whitelisted: pick the next nearest
                local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if tHrp then hrp.CFrame = tHrp.CFrame * CFrame.new(0, 7, 0) end -- above victim; solo = stay put
                task.wait(0.1)
                if T.RainSafe then
                    -- SAFE MODE: limbs drop off, rain down, then snap back on. You stay alive (no respawn needed).
                    local restore = State.LimbDetach(char)
                    local t0 = tick()
                    local hold = math.clamp(tonumber(T.RainHold) or 1.4, 0.5, 5)
                    repeat task.wait(0.1) until tick() - t0 >= hold or not hrp.Parent or not (State.Active and T.Raining and T.RainGen == myGen)
                    if restore then restore() end
                    task.wait(0.5)
                else
                    ScatterLimbs()
                    task.wait(1.4) -- let the limbs visibly fall and land before respawning (was too fast to see)
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum then hum.Health = 0 end
                    local t0 = tick()
                    repeat task.wait(0.15) until (select(1, GetChar()) ~= char) or (tick() - t0 > 6) or not (T.Raining and T.RainGen == myGen)
                    task.wait(0.6) -- breathing room between downpours
                end
            else
                task.wait(0.4) -- victim gone or respawning; keep trying
            end
        end
        if not T.Raining then -- (a newer rain session that already started owns the camera: leave it alone)
            F.WatchPlayer = nil
            if T.RainFreecam then SetFreecam(false) T.RainFreecam = false end
        end
    end)
    return true
end

-- Limb missiles: same detach as scatter, but aim every part AT the nearest player instead of random.
-- Your own body parts become projectiles. (This also tests whether the detach works at all.)
local function LimbMissiles()
    local char = GetChar()
    if not char then Notify("No character") return end
    local target = TrollNearest()
    local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
        hum:ChangeState(Enum.HumanoidStateType.Physics)
    end) end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then pcall(function() d:Destroy() end) end
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            d.CanCollide = true
            if tHrp then
                local dir = tHrp.Position - d.Position
                dir = (dir.Magnitude > 0) and dir.Unit or Vector3.new(0, 1, 0)
                d.AssemblyLinearVelocity = dir * 260 + Vector3.new(0, 25, 0)
            else
                d.AssemblyLinearVelocity = Vector3.new(math.random(-80, 80), 55, math.random(-80, 80))
            end
            d.AssemblyAngularVelocity = Vector3.new(math.random(-50, 50), math.random(-50, 50), math.random(-50, 50))
        end
    end
    Notify(target and ("Limb missiles -> " .. target.DisplayName) or "No target nearby - scattered")
end

-- Pin nearest: auto-juggle the closest player so they're trapped in place. Press again to release.
local function TogglePinNearest()
    local T = State.Features.Troll
    if T.Juggling then return ToggleJuggle(T.Juggling) end -- someone's pinned -> release them
    local n = TrollNearest()
    if not n then Notify("No one nearby") return false end
    return ToggleJuggle(n)
end

-- POSSESSED BODY (the version EVERYONE sees): stay ALIVE but go limp (PlatformStand), so you keep
-- network ownership of your own assembly. Then physics-drive your floppy body in a swarm around the
-- nearest player. You own it + it's moved by velocity, so the motion replicates (same channel as fling).
local function TogglePossess()
    local R = State.Features.Reanim
    if R.PossessOn then
        R.PossessOn = false
        R.PossessGen += 1
        Notify("Possessed body off")
        return false
    end
    if State.Features.Fly.Enabled then Notify("Turn Fly off first - fly and possess fight over your body") return false end
    R.PossessOn = true
    R.PossessGen += 1
    local gen = R.PossessGen
    Notify("Possessed body ON - your limp body swarms the nearest player (others see it)")
    task.spawn(function()
        local target, tHrp, lastPick = nil, nil, 0
        while State.Active and R.PossessOn and R.PossessGen == gen do
            RunService.Heartbeat:Wait()
            local char, hrp, hum = GetChar()
            if char and hrp and hum and hum.Health > 0 then
                pcall(function() hum.PlatformStand = true end) -- limp but ALIVE -> you keep ownership -> replicates
                local now = tick()
                if now - lastPick > 0.4 or not (tHrp and tHrp.Parent) then -- re-pick the nearest a few times a second
                    lastPick = now
                    target = TrollNearest()
                    tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                end
                if tHrp then
                    local wob = math.sin(now * 2.3)
                    local goal = tHrp.Position + Vector3.new(math.cos(now * 4) * (6 + wob * 2), 4 + wob * 2, math.sin(now * 4) * (6 + wob * 2))
                    local dir = goal - hrp.Position
                    hrp.AssemblyLinearVelocity = (dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 1, 0)) * math.clamp(dir.Magnitude * 6, 20, 150)
                    hrp.AssemblyAngularVelocity = Vector3.new(math.sin(now * 3) * 12, 25, math.cos(now * 2) * 12) -- flailing-corpse look
                else
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 25, 0)
                end
            end
        end
        -- always give your body back (off, Stop-All, or unload)
        local _, h2, hm = GetChar()
        if hm and not State.Features.Fly.Enabled then pcall(function() hm.PlatformStand = false end) end
        if h2 then
            h2.AssemblyAngularVelocity = Vector3.zero h2.AssemblyLinearVelocity = Vector3.zero
            -- the flailing left you tilted: stand upright again (keeps position) and let the humanoid land normally
            pcall(function()
                local lk = h2.CFrame.LookVector
                local flat = Vector3.new(lk.X, 0, lk.Z)
                if flat.Magnitude > 0.01 then h2.CFrame = CFrame.lookAt(h2.Position, h2.Position + flat) end
                if hm and not State.Features.Fly.Enabled then hm:ChangeState(Enum.HumanoidStateType.GettingUp) end
            end)
        end
        if R.PossessGen == gen then R.PossessOn = false end
    end)
    return true
end

-- TELEKINESIS: grab loose unanchored objects near you (the server auto-assigns ownership to whoever's
-- nearest, so these become yours to drive) and puppet them - orbit them around you, or hurl them at the
-- nearest player. Normal props, so velocity/CFrame writes replicate -> everyone sees it. Skips anchored
-- parts, anything in a player's character, and huge map geometry.
local function IsGrabbable(p, myChar)
    if not p:IsA("BasePart") or p.Anchored then return false end
    if myChar and p:IsDescendantOf(myChar) then return false end
    if p.Size.Magnitude > 60 then return false end -- don't try to grab the whole map
    -- A part WELDED to something anchored (a building piece) reports Anchored=false, but writing its CFrame would
    -- shove the whole anchored assembly around locally. Also skip very heavy assemblies (real map props / trains).
    local okA, root = pcall(function() return p.AssemblyRootPart end)
    if okA and root and root.Anchored then return false end
    local okM, mass = pcall(function() return p.AssemblyMass end)
    if okM and type(mass) == "number" and mass > 4000 then return false end
    local m = p:FindFirstAncestorOfClass("Model")
    while m do
        if m:FindFirstChildOfClass("Humanoid") then return false end -- it's somebody's body
        m = m:FindFirstAncestorOfClass("Model")
    end
    return true
end

-- 5x7 pixel font (rows top->bottom, "1" = lit) for Word mode: objects fly to the lit pixels to spell text.
local FONT = {
    ["A"]="01110|10001|10001|11111|10001|10001|10001", ["B"]="11110|10001|10001|11110|10001|10001|11110",
    ["C"]="01110|10001|10000|10000|10000|10001|01110", ["D"]="11110|10001|10001|10001|10001|10001|11110",
    ["E"]="11111|10000|10000|11110|10000|10000|11111", ["F"]="11111|10000|10000|11110|10000|10000|10000",
    ["G"]="01110|10001|10000|10111|10001|10001|01111", ["H"]="10001|10001|10001|11111|10001|10001|10001",
    ["I"]="11111|00100|00100|00100|00100|00100|11111", ["J"]="00111|00010|00010|00010|00010|10010|01100",
    ["K"]="10001|10010|10100|11000|10100|10010|10001", ["L"]="10000|10000|10000|10000|10000|10000|11111",
    ["M"]="10001|11011|10101|10101|10001|10001|10001", ["N"]="10001|11001|10101|10011|10001|10001|10001",
    ["O"]="01110|10001|10001|10001|10001|10001|01110", ["P"]="11110|10001|10001|11110|10000|10000|10000",
    ["Q"]="01110|10001|10001|10001|10101|10010|01101", ["R"]="11110|10001|10001|11110|10100|10010|10001",
    ["S"]="01111|10000|10000|01110|00001|00001|11110", ["T"]="11111|00100|00100|00100|00100|00100|00100",
    ["U"]="10001|10001|10001|10001|10001|10001|01110", ["V"]="10001|10001|10001|10001|10001|01010|00100",
    ["W"]="10001|10001|10001|10101|10101|11011|10001", ["X"]="10001|10001|01010|00100|01010|10001|10001",
    ["Y"]="10001|10001|01010|00100|00100|00100|00100", ["Z"]="11111|00001|00010|00100|01000|10000|11111",
    ["0"]="01110|10001|10011|10101|11001|10001|01110", ["1"]="00100|01100|00100|00100|00100|00100|01110",
    ["2"]="01110|10001|00001|00010|00100|01000|11111", ["3"]="11111|00010|00100|00010|00001|10001|01110",
    ["4"]="00010|00110|01010|10010|11111|00010|00010", ["5"]="11111|10000|11110|00001|00001|10001|01110",
    ["6"]="00110|01000|10000|11110|10001|10001|01110", ["7"]="11111|00001|00010|00100|01000|01000|01000",
    ["8"]="01110|10001|10001|01110|10001|10001|01110", ["9"]="01110|10001|10001|01111|00001|00010|01100",
    ["!"]="00100|00100|00100|00100|00100|00000|00100", ["?"]="01110|10001|00010|00100|00100|00000|00100",
    [" "]="00000|00000|00000|00000|00000|00000|00000",
}

-- Turn text into a list of {x, y} target points (centered), one per lit pixel of its letters.
local function BuildWordPoints(text)
    text = tostring(text):upper()
    if #text == 0 then return {} end
    local pts = {}
    local totalW = #text * 6 - 1 -- 5 wide + 1 gap per char
    for ci = 1, #text do
        local g = FONT[text:sub(ci, ci)] or FONT[" "]
        local r = 0
        for rowstr in g:gmatch("[^|]+") do
            r = r + 1
            for c = 1, #rowstr do
                if rowstr:sub(c, c) == "1" then
                    pts[#pts + 1] = {x = (ci - 1) * 6 + (c - 1), y = (7 - r)}
                end
            end
        end
    end
    for _, p in ipairs(pts) do -- center the word around the origin
        p.x = p.x - totalW / 2
        p.y = p.y - 3
    end
    return pts
end

-- Even point on a sphere (fibonacci lattice) - used by Shield mode for uniform debris coverage.
local function FibSpherePoint(i, n)
    local k = i - 1
    local phi = math.acos(1 - 2 * (k + 0.5) / math.max(n, 1))
    local theta = math.pi * (1 + math.sqrt(5)) * k
    return Vector3.new(math.cos(theta) * math.sin(phi), math.cos(phi), math.sin(theta) * math.sin(phi))
end

-- Replication detector: IsNetworkOwner() is callable on the client and true only when YOUR machine owns
-- the part - which is exactly when your physics writes replicate (others see it). False = client-only.
local function IsNetOwned(p)
    -- Try the executor's helper first, then the engine method, then ReceiveAge (0 = we simulate it).
    if isnetworkowner then
        local ok, mine = pcall(isnetworkowner, p)
        if ok then return mine == true end
    end
    local ok, mine = pcall(function() return p:IsNetworkOwner() end)
    if ok then return mine == true end
    local ok2, age = pcall(function() return p.ReceiveAge end)
    if ok2 and type(age) == "number" then return age == 0 end
    return false
end

-- Parts only obey you if YOUR machine simulates them, and the server only hands you parts inside your
-- "simulation radius". Raising it (executor hidden property) is what lets telekinesis grab things that
-- are further away. Returns a function that puts the old values back.
local function BoostSimRadius()
    local lp = Players.LocalPlayer
    if not (sethiddenproperty and gethiddenproperty) then return function() end end
    -- Reference-counted: two overlapping telekinesis loops (quick off/on) must not save each other's boosted value.
    local S = State.SimBoost
    if not S then S = {n = 0} State.SimBoost = S end
    if S.n == 0 then
        S.old1, S.old2 = nil, nil
        pcall(function() S.old1 = gethiddenproperty(lp, "SimulationRadius") end)
        pcall(function() S.old2 = gethiddenproperty(lp, "MaximumSimulationRadius") end)
    end
    S.n = S.n + 1
    pcall(function() sethiddenproperty(lp, "SimulationRadius", 1e8) end)
    pcall(function() sethiddenproperty(lp, "MaximumSimulationRadius", 1e8) end)
    local released = false
    return function()
        if released then return end
        released = true
        S.n = S.n - 1
        if S.n > 0 then return end
        if type(S.old1) == "number" then pcall(function() sethiddenproperty(lp, "SimulationRadius", S.old1) end) end
        if type(S.old2) == "number" then pcall(function() sethiddenproperty(lp, "MaximumSimulationRadius", S.old2) end) end
    end
end

local function ToggleTelekinesis()
    local T = State.Features.Telekinesis
    if T.On then
        T.On = false T.Gen += 1
        T.Grabbed = {} T.Origins = {}
        Notify("Telekinesis off")
        return false
    end
    T.On = true
    T.Gen += 1
    if T.Mode == "return" then T.Mode = "orbit" end -- don't resume mid-cleanup
    local gen = T.Gen
    T.Grabbed = {}
    T.Origins = {}
    local held = {}
    local mouse = Players.LocalPlayer:GetMouse()
    Notify("Telekinesis ON (" .. T.Mode .. ")")
    task.spawn(function()
        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local lastScan, fireIdx, lastFire = 0, 1, 0
        local lastStatus = ""
        local thrown = {} -- part -> time until which it is left alone (it was thrown by a click)
        local restoreSim = BoostSimRadius()
        -- THROW ON CLICK: left click hurls the ThrowCount nearest grabbed objects at your mouse (ThrowSpeed studs/s).
        local clickConn = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            if not (T.ThrowOnClick and T.On and T.Gen == gen and T.Mode ~= "return") then return end
            pcall(function()
                local _, hrpT = GetChar()
                if not hrpT then return end
                local aimT = mouse.Hit and mouse.Hit.Position or (hrpT.Position + hrpT.CFrame.LookVector * 120)
                local cands = {}
                for _, p in ipairs(T.Grabbed) do
                    if p and p.Parent and not p.Anchored and not (thrown[p] and thrown[p] > tick()) then
                        cands[#cands + 1] = {p = p, d = (p.Position - hrpT.Position).Magnitude}
                    end
                end
                table.sort(cands, function(a, b) return a.d < b.d end)
                local speed = math.clamp(tonumber(T.ThrowSpeed) or 220, 20, 600)
                for i = 1, math.min(#cands, math.clamp(tonumber(T.ThrowCount) or 3, 1, 20)) do
                    local p = cands[i].p
                    local dir = aimT - p.Position
                    dir = (dir.Magnitude > 0.1) and dir.Unit or hrpT.CFrame.LookVector
                    p.AssemblyLinearVelocity = dir * speed
                    thrown[p] = tick() + 1.5
                end
            end)
        end)
        State.SafeCall("telekinesis loop", function()
        while State.Active and T.On and T.Gen == gen do
            RunService.Heartbeat:Wait()
            local char, hrp = GetChar()
            if hrp then
                local grabbed, origins, mode = T.Grabbed, T.Origins, T.Mode
                -- SCAN: fast engine spatial query, persistent set, remember each part's home CFrame.
                -- Skip while returning so we don't pick up new junk mid-cleanup.
                if mode ~= "return" and tick() - lastScan > 0.35 then
                    lastScan = tick()
                    params.FilterDescendantsInstances = {char}
                    local hits = workspace:GetPartBoundsInRadius(hrp.Position, T.Reach, params)
                    T.LastHits = #hits
                    for _, p in ipairs(hits) do
                        if #grabbed >= T.Max then break end
                        -- Replicated-only: skip anything we don't own (friends' cars, players, locked parts)
                        -- so telekinesis never wastes effort on client-side-only illusions.
                        -- only the ROOT part of a welded group is grabbed (its CFrame moves the whole group; several parts of
                        -- one assembly each being dragged to a different spot would just fight each other)
                        local isRoot = true
                        pcall(function() local r = p.AssemblyRootPart isRoot = (r == nil or r == p) end)
                        if isRoot and not held[p] and IsGrabbable(p, char) and (not T.OwnedOnly or IsNetOwned(p)) then
                            held[p] = true
                            grabbed[#grabbed + 1] = p
                            origins[p] = p.CFrame
                        end
                    end
                    for i = #grabbed, 1, -1 do -- prune only destroyed / re-anchored parts (keep the set stable & steady)
                        local p = grabbed[i]
                        local drop = (not p) or (not p.Parent) or p.Anchored
                        if not drop and T.OwnedOnly and not IsNetOwned(p) then drop = true end -- (only when detector on)
                        if drop then
                            if p then held[p] = nil origins[p] = nil end
                            table.remove(grabbed, i)
                        end
                    end
                end
                local n = #grabbed
                local t = tick()
                local target = TrollNearest()
                local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                local aim = mouse.Hit and mouse.Hit.Position or (hrp.Position + hrp.CFrame.LookVector * 120)
                local allHome = true
                local ownedCount = 0
                for i, p in ipairs(grabbed) do
                    if p and p.Parent and not p.Anchored then
                        local ownedNow = IsNetOwned(p)
                        if ownedNow then ownedCount = ownedCount + 1 end
                        local thrownUntil = thrown[p]
                        if thrownUntil and thrownUntil <= t then thrown[p] = nil thrownUntil = nil end
                        if thrownUntil then
                            -- in flight after a click-throw: leave it alone so it actually flies
                        elseif T.OwnedOnly and not ownedNow then
                            -- skip: not currently ours this frame, so driving it would be a local-only illusion
                        elseif mode == "attack" then
                            local to = (tHrp and tHrp.Position) or aim
                            local dir = to - p.Position
                            p.AssemblyLinearVelocity = (dir.Magnitude > 0 and dir.Unit or Vector3.new(0, 1, 0)) * 140
                        elseif mode == "cannon" then
                            if i == fireIdx then -- fire one at your mouse target, hard
                                local dir = aim - p.Position
                                p.AssemblyLinearVelocity = (dir.Magnitude > 0 and dir.Unit or hrp.CFrame.LookVector) * 320
                            else -- the rest hover in a cloud behind you, ready
                                local ang = (i / math.max(n, 1)) * math.pi * 2 + t
                                local want = hrp.Position - hrp.CFrame.LookVector * 7 + Vector3.new(math.cos(ang) * 5, 4 + (i % 3) * 1.5, math.sin(ang) * 5)
                                p.AssemblyLinearVelocity = Vector3.zero
                                p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.3)
                            end
                        elseif mode == "vortex" then
                            local ang = (i / math.max(n, 1)) * math.pi * 2 * 4 + t * 3
                            local rise = ((t * 9 + i * 2.5) % 42)
                            local radius = 4 + rise * 0.28
                            local want = hrp.Position + Vector3.new(math.cos(ang) * radius, rise, math.sin(ang) * radius)
                            p.AssemblyLinearVelocity = Vector3.zero
                            p.AssemblyAngularVelocity = Vector3.new(0, 35, 0)
                            p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.35)
                        elseif mode == "shield" then
                            local want = hrp.Position + FibSpherePoint(i, n) * 9 + Vector3.new(0, 1, 0)
                            p.AssemblyLinearVelocity = Vector3.zero
                            p.AssemblyAngularVelocity = Vector3.zero
                            p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.45)
                        elseif mode == "return" then
                            local o = origins[p]
                            if o then
                                p.AssemblyLinearVelocity = Vector3.zero
                                p.CFrame = p.CFrame:Lerp(o, 0.2)
                                if (p.Position - o.Position).Magnitude > 3 then allHome = false end
                            end
                        elseif mode == "word" then
                            local pts = T.WordPoints
                            if pts and #pts > 0 then
                                -- more parts than pixels -> double them up; fewer -> spread across the whole word
                                local idx = (n >= #pts) and (((i - 1) % #pts) + 1) or (math.floor((i - 1) * #pts / n) + 1)
                                local pt = pts[idx]
                                local base = hrp.Position + hrp.CFrame.LookVector * 16 + Vector3.new(0, 9, 0)
                                -- negate x so it reads correctly from the FRONT (the reader's/outside view), not mirrored
                                local want = base + hrp.CFrame.RightVector * (-pt.x * 2.2) + Vector3.new(0, pt.y * 2.2, 0)
                                p.AssemblyLinearVelocity = Vector3.zero
                                p.AssemblyAngularVelocity = Vector3.zero
                                p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.4)
                            end
                        elseif mode == "hold" then
                            -- a blob of objects follows your mouse pointer (clamped to your reach)
                            local hp = aim
                            local off = hp - hrp.Position
                            if off.Magnitude > T.Reach then hp = hrp.Position + off.Unit * T.Reach end
                            local ang = (i / math.max(n, 1)) * math.pi * 2 + t * 2
                            local want = hp + Vector3.new(math.cos(ang) * 3, 3 + (i % 4), math.sin(ang) * 3)
                            p.AssemblyLinearVelocity = Vector3.zero
                            p.AssemblyAngularVelocity = Vector3.zero
                            p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.3)
                        else -- orbit (default): a lively shell of debris around you
                            local ang = (i / math.max(n, 1)) * math.pi * 6 + t * 3
                            local ring = 6 + (i % 5) * 2
                            local height = 2 + ((i * 1.7) % 10)
                            local want = hrp.Position + Vector3.new(math.cos(ang) * ring, height, math.sin(ang) * ring)
                            p.AssemblyLinearVelocity = Vector3.zero
                            p.AssemblyAngularVelocity = Vector3.zero
                            p.CFrame = p.CFrame:Lerp(CFrame.new(want), 0.35)
                        end
                    end
                end
                if mode == "cannon" and t - lastFire > 0.12 then -- cadence of the cannon
                    lastFire = t
                    fireIdx = (n > 0) and ((fireIdx % n) + 1) or 1
                end
                if T.StatusLabel then
                    -- nearby = loose parts the scan found; grabbed = ones we're driving; owned = ones others can see move
                    local txt = ("nearby %d  |  grabbed %d  |  owned (others see) %d%s"):format(
                        T.LastHits or 0, n, ownedCount, T.OwnedOnly and "  [only-owned ON]" or "")
                    if txt ~= lastStatus then lastStatus = txt T.StatusLabel.Text = txt end -- only touch the UI when the numbers change
                end
                if mode == "return" and (allHome or n == 0) then -- cleanup finished
                    for _, p in ipairs(grabbed) do if p then held[p] = nil end end
                    T.Grabbed = {} T.Origins = {} T.Mode = "orbit" T.On = false
                    Notify("Objects returned home")
                end
            end
        end
        end)
        pcall(function() clickConn:Disconnect() end)
        restoreSim() -- put your simulation radius back however the loop ended (also after an error)
        if T.Gen == gen and T.On and State.Active then T.On = false Notify("Telekinesis stopped (error - see F9 console)", "error") end
    end)
    return true
end

-- VEHICLE STEAL: lock the nearest unoccupied Seat/VehicleSeat assembly. If it's unowned (empty, not
-- locked by the game) proximity makes it yours, and physics on its assembly root drives the whole car -
-- so you can carry it off or yeet it, and everyone sees it. Occupied/locked cars stay their owner's.
local function FindNearestVehicle(hrp, range)
    local best, bestD = nil, range
    local me = Players.LocalPlayer.Character
    -- spatial query instead of walking every descendant of workspace (that stalls big maps for a frame)
    local op = OverlapParams.new()
    op.FilterType = Enum.RaycastFilterType.Exclude
    op.FilterDescendantsInstances = me and {me} or {}
    local okQ, hits = pcall(function() return workspace:GetPartBoundsInRadius(hrp.Position, range, op) end)
    if not okQ or type(hits) ~= "table" then return nil end
    for _, d in ipairs(hits) do
        -- empty, unanchored, enabled seats only (an occupied seat belongs to its driver); never your own character's
        if (d:IsA("VehicleSeat") or d:IsA("Seat")) and not d.Anchored and d.Occupant == nil and not d.Disabled then
            local root = d.AssemblyRootPart
            if not (root and root.Anchored) then -- a bench welded to the map is not a car
                local dist = (d.Position - hrp.Position).Magnitude
                if dist < bestD then best, bestD = d, dist end
            end
        end
    end
    return best
end

local function ToggleVehicleSteal()
    local V = State.Features.Vehicle
    if V.On then V.On = false V.Gen += 1 V.Seat = nil Notify("Vehicle steal off") return false end
    local _, hrp = GetChar()
    if not hrp then Notify("No character") return false end
    local seat = FindNearestVehicle(hrp, 150)
    if not seat then Notify("No empty vehicle (Seat) found within 150 studs") return false end
    V.On = true
    V.Gen += 1
    V.Seat = seat
    local gen = V.Gen
    Notify("Stealing vehicle - " .. (V.Mode == "carry" and "carrying it" or "yeeting it"))
    task.spawn(function()
        local lastScan, lostAt, lastOwnCheck, warned = 0, nil, 0, false
        local lastRoot
        while State.Active and V.On and V.Gen == gen do
            RunService.Heartbeat:Wait()
            local _, hrp2 = GetChar()
            local seat2 = V.Seat
            local root0 = seat2 and seat2.Parent and (seat2.AssemblyRootPart or seat2)
            -- someone sat down (never fling a rider!), it got anchored/welded to the map: treat it as lost and look for another
            if seat2 and (seat2.Occupant ~= nil or (root0 and root0.Anchored)) then
                V.Seat = nil seat2 = nil
                if lastRoot and lastRoot.Parent then pcall(function() lastRoot.AssemblyLinearVelocity = Vector3.zero lastRoot.AssemblyAngularVelocity = Vector3.zero end) end
            end
            if hrp2 and seat2 and seat2.Parent and not seat2.Anchored then
                lostAt = nil
                local root = seat2.AssemblyRootPart or seat2
                lastRoot = root
                -- honesty check: if the server still owns the car, only YOU see it move
                if tick() - lastOwnCheck > 1 then
                    lastOwnCheck = tick()
                    local owned = IsNetOwned(root)
                    if not owned and not warned then warned = true Notify("This car isn't yours (server owns it) - only YOU see it move") end
                    if owned and warned then warned = false Notify("Car is yours now - everyone sees it") end
                end
                if V.Mode == "yeet" then
                    local target = TrollNearest()
                    local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    local to = (tHrp and tHrp.Position) or (hrp2.Position + hrp2.CFrame.LookVector * 100 + Vector3.new(0, 40, 0))
                    local dir = to - root.Position
                    root.AssemblyLinearVelocity = (dir.Magnitude > 0 and dir.Unit or Vector3.new(0, 1, 0)) * 260
                else -- carry: spring it to a hover point in front of + above you (damped so it doesn't oscillate)
                    local goal = hrp2.Position + hrp2.CFrame.LookVector * 18 + Vector3.new(0, 10, 0)
                    local v = (goal - root.Position) * 6
                    if v.Magnitude > 220 then v = v.Unit * 220 end
                    root.AssemblyLinearVelocity = v
                    root.AssemblyAngularVelocity = Vector3.new(0, 3, 0)
                end
            elseif hrp2 and tick() - lastScan > 0.5 then
                lastScan = tick() -- throttle: don't walk the whole workspace every frame while the seat is lost
                V.Seat = FindNearestVehicle(hrp2, 150) -- lost it (destroyed/anchored/occupied) - try to re-acquire
                if not V.Seat then
                    lostAt = lostAt or tick()
                    if tick() - lostAt > 4 then V.On = false Notify("Vehicle steal: lost the car, stopped") end
                else
                    lostAt = nil
                end
            end
        end
        -- stopped: a carried car is let go gently (a yeeted one keeps its momentum - that is the joke)
        if lastRoot and lastRoot.Parent and V.Mode == "carry" then
            pcall(function() lastRoot.AssemblyAngularVelocity = Vector3.zero lastRoot.AssemblyLinearVelocity = Vector3.zero end)
        end
        if V.Gen == gen then V.On = false end
    end)
    return true
end

local function LaunchVehicle()
    local V = State.Features.Vehicle
    local seat = V.Seat
    if not (seat and seat.Parent) then
        local _, hrp = GetChar()
        seat = hrp and FindNearestVehicle(hrp, 150)
    end
    if not seat then Notify("No vehicle to launch") return end
    local root = seat.AssemblyRootPart or seat
    root.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), 400, math.random(-20, 20))
    root.AssemblyAngularVelocity = Vector3.new(math.random(-30, 30), math.random(-30, 30), math.random(-30, 30))
    Notify("Vehicle launched skyward!")
end

-- VISUAL COMBO (everyone sees it): a full show on a CHOSEN player, built only from things that
-- replicate - YOUR OWN body (you own it) and contact flings (confirmed to work on others). No spawned
-- parts, no game objects. Three phases: whirlwind (orbit + dive so the fling spikes bat them around),
-- fling barrage (slam them so they rocket), finale juggle-pin (ride on top so they bounce and can't
-- land - that's the "lock"). Restores your fly/noclip/position afterwards.
local function ToggleVisualCombo()
    local VC = State.Features.VisualCombo
    if VC.Running then VC.Running = false VC.Gen += 1 Notify("Combo cancelled") return false end
    if VC.Busy then Notify("Combo is still wrapping up - one second") return false end
    local target = VC.Target
    if target and State.WLHas(target) then Notify(target.DisplayName .. " is on your friend whitelist - skipped") return false end
    if not (target and target.Parent and target.Character) then target = TrollNearest() end
    local tChar = target and target.Character
    local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    local _, hrp = GetChar()
    if not hrp then Notify("You have no character") return false end
    if not (target and tHrp and tHum) then Notify("No target - pick one from the dropdown or stand near a player") return false end
    VC.Running = true
    VC.Busy = true
    VC.Gen += 1
    local gen = VC.Gen
    local oldCF = hrp.CFrame
    local wasFly = State.Features.Fly.Enabled if wasFly then Features:ToggleFly(false) end
    local wasNoclip = State.Features.Noclip.Enabled if wasNoclip then Features:ToggleNoclip(false) end
    local wasFling = State.Features.Fling.Enabled if not wasFling then Features:ToggleFling(true) end
    Notify("FULL COMBO on " .. target.Name)
    task.spawn(function()
        local function alive()
            return State.Active and VC.Running and VC.Gen == gen
                and hrp.Parent and target.Parent and tHrp.Parent and tHum.Health > 0 and not State.WLHas(target)
        end
        pcall(function()
            -- PHASE A: whirlwind - orbit your body around them, pulsing in and out so you keep clipping them.
            local a0 = tick()
            while alive() and tick() - a0 < 3 do
                RunService.Heartbeat:Wait()
                local ang = tick() * 12
                local r = 3 + math.abs(math.sin(tick() * 3)) * 6   -- pulse 3..9 so you repeatedly dive through them
                local y = math.sin(tick() * 5) * 3
                hrp.CFrame = CFrame.new(tHrp.Position + Vector3.new(math.cos(ang) * r, y, math.sin(ang) * r), tHrp.Position)
            end
            -- PHASE B: fling barrage - sit on them with jitter so the velocity spikes rocket them.
            local b0 = tick()
            while alive() and tick() - b0 < 2.5 do
                RunService.Heartbeat:Wait()
                hrp.CFrame = tHrp.CFrame * CFrame.new(Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)) * 0.1)
            end
            -- PHASE C: meteor slam - hover high above them, then crash down onto them.
            local c0 = tick()
            while alive() and tick() - c0 < 1.6 do
                RunService.Heartbeat:Wait()
                local k = tick() - c0
                local h = (k < 0.9) and (10 + k * 25) or math.max(0.5, 32 - (k - 0.9) * 70)
                hrp.CFrame = CFrame.new(tHrp.Position + Vector3.new(0, h, 0))
            end
            -- FINALE: juggle-pin - ride right on top so they bounce in place and can't land (the "lock").
            local f0 = tick()
            while alive() and tick() - f0 < 3.5 do
                RunService.Heartbeat:Wait()
                hrp.CFrame = tHrp.CFrame
            end
        end)
        if not wasFling and State.Active then pcall(function() Features:ToggleFling(false) end) end
        task.wait(0.1)
        pcall(function()
            if hrp.Parent then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = oldCF
            end
        end)
        if wasNoclip and State.Active then pcall(function() Features:ToggleNoclip(true) end) end
        if wasFly and State.Active then pcall(function() Features:ToggleFly(true) end) end
        VC.Running = false
        VC.Busy = false
        Notify("Combo done")
    end)
    return true
end

-- VOICE REACTOR: when another player TALKS in voice chat, your character reacts - TP to them, run a
-- lap around them, then emote. Detection uses the new Audio API: each player's mic is an
-- AudioDeviceInput; we Wire it into an AudioAnalyzer and read RmsLevel (loud = talking). Works ONLY
-- if the game has voice chat on with the Audio API - otherwise there's no mic input to read and the
-- toggle says so. TP/run (your own body) and the emote (a Roblox emote animation) all replicate.
local function GetVoiceAnalyzer(player)
    local V = State.Features.Voice
    local rec = V.Analyzers[player]
    if rec and rec.analyzer and rec.analyzer.Parent then return rec.analyzer end
    local adi = player:FindFirstChildWhichIsA("AudioDeviceInput", true)
    if not adi then return nil end
    local analyzer
    local ok = pcall(function()
        analyzer = Instance.new("AudioAnalyzer")
        analyzer.Parent = adi
        local wire = Instance.new("Wire")
        wire.SourceInstance = adi
        wire.TargetInstance = analyzer
        wire.Parent = analyzer
    end)
    if not ok or not analyzer then return nil end
    V.Analyzers[player] = {analyzer = analyzer}
    return analyzer
end

local VOICE_EMOTES = {"wave", "point", "dance", "dance2", "dance3", "laugh", "cheer"}
-- Go CRAZY on whoever's talking: TP in, then fire a shuffled mix of moves - whirlwind orbit, fling
-- barrage, emote spam, zigzag sprint, jump-spam on their head, giant/tiny size flip - a different
-- combo every time. All your own body + contact flings + Roblox emotes, so everyone sees it.
local function ReactToSpeaker(player)
    local V = State.Features.Voice
    if V.Reacting then return end
    V.Reacting = true
    task.spawn(function()
        local _, hrp, hum = GetChar()
        local tChar = player.Character
        local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
        if not (hrp and tHrp and hum) then V.Reacting = false return end
        local wasSpeed = hum.WalkSpeed
        local homeCF = hrp.CFrame -- you are put back here when the show is over
        local wasFly = State.Features.Fly.Enabled if wasFly then Features:ToggleFly(false) end
        local wasNoclip = State.Features.Noclip.Enabled if wasNoclip then Features:ToggleNoclip(false) end
        -- a whitelisted friend who talks still gets the show (TP, laps, emotes) but WITHOUT the fling spikes
        local wasFling = State.Features.Fling.Enabled
        local friendly = State.WLHas(player)
        if friendly and wasFling then Features:ToggleFling(false) end
        if not friendly and not wasFling then Features:ToggleFling(true) end
        local function tpos() local c = player.Character and player.Character:FindFirstChild("HumanoidRootPart") return c and c.Position end
        local function run_for(sec, fn)
            local t0 = tick()
            while State.Active and V.On and hrp.Parent and tick() - t0 < sec do -- stop if YOUR body dies/respawns
                RunService.Heartbeat:Wait()
                local p = tpos() if p then fn(p) else break end
            end
        end
        local function emote() pcall(function() hum:PlayEmote(VOICE_EMOTES[math.random(#VOICE_EMOTES)]) end) end

        -- All the moves write to hrp - if you die mid-reaction those writes throw, so pcall the whole
        -- block and ALWAYS run the restore + clear V.Reacting below (else the reactor wedges silently).
        pcall(function()
        if hrp.Parent then hrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 5) end -- TP in on the talker

        local moves = {
            function() -- whirlwind orbit (fling spikes bat them around)
                run_for(1.6, function(p)
                    local a = tick() * 14
                    local r = 2 + math.abs(math.sin(tick() * 3)) * 6
                    hrp.CFrame = CFrame.new(p + Vector3.new(math.cos(a) * r, math.sin(tick() * 5) * 3, math.sin(a) * r), p)
                end)
            end,
            function() -- fling barrage (sit on them + jitter)
                run_for(1.3, function(p) hrp.CFrame = CFrame.new(p) * CFrame.new(Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)) * 0.1) end)
            end,
            function() -- emote spam
                for _ = 1, 3 do emote() task.wait(0.45) end
            end,
            function() -- zigzag sprint around them
                hum.WalkSpeed = 90
                run_for(1.6, function(p) hum:MoveTo(p + Vector3.new(math.random(-12, 12), 0, math.random(-12, 12))) end)
                hum.WalkSpeed = wasSpeed
            end,
            function() -- jump-spam on their head
                run_for(1.3, function(p) hrp.CFrame = CFrame.new(p + Vector3.new(0, 4, 0)) hum.Jump = true end)
            end,
        }
        -- shuffle, then run a random handful in random order
        for i = #moves, 2, -1 do local j = math.random(i) moves[i], moves[j] = moves[j], moves[i] end
        local n = math.random(3, 5)
        for i = 1, n do
            if not (State.Active and V.On and hrp.Parent) then break end
            emote() -- sprinkle an emote between moves
            moves[i]()
        end
        emote()
        end) -- end pcall around the moves

        -- restore (each step pcall'd so a destroyed instance can't skip the V.Reacting reset below)
        if State.Active then
            if friendly then
                if wasFling then pcall(function() Features:ToggleFling(true) end) end
            elseif not wasFling then
                pcall(function() Features:ToggleFling(false) end)
            end
        end
        task.wait(0.1)
        pcall(function() if hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.zero hrp.AssemblyAngularVelocity = Vector3.zero end end)
        pcall(function() hum.WalkSpeed = wasSpeed end)
        pcall(function() if hrp.Parent and State.Active then hrp.CFrame = homeCF end end)
        if wasNoclip and State.Active then pcall(function() Features:ToggleNoclip(true) end) end
        if wasFly and State.Active then pcall(function() Features:ToggleFly(true) end) end
        task.wait(0.4)
        V.Reacting = false
    end)
end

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
            for pl, rec in pairs(V.Analyzers) do -- forget players who left
                if not pl.Parent then
                    if rec.analyzer then pcall(function() rec.analyzer:Destroy() end) end
                    V.Analyzers[pl] = nil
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

-- ===== SHOW-OFF PACK (all built from YOUR OWN body / animator, so friends in your game SEE them) =====
-- Each one: Features:ToggleX(val) (val nil = flip) -> returns the new on/off state, is undone cleanly on off /
-- unload / respawn, and costs almost nothing per frame. State.FunStopAll() switches all four off.
do
    local LP = Players.LocalPlayer
    State.Features.Pogo = {On = false, Gen = 0, Power = 70, Cooldown = 0.25}
    State.Features.Stilts = {On = false, Gen = 0, Height = 12, Hum = nil, Orig = nil}
    State.Features.Moonwalk = {On = false, Gen = 0, Turn = 0.35, Hum = nil, Orig = nil}
    State.Features.Copycat = {On = false, Gen = 0, Target = nil, Range = 80, Active = {}, Failed = {}}

    -- POGO: you bounce like a spring every time you land (a velocity kick on your own body: everyone sees it).
    function Features:TogglePogo(val)
        local P = State.Features.Pogo
        if val == nil then val = not P.On end
        val = val and true or false
        if val == P.On then return P.On end
        P.On = val
        P.Gen += 1
        SyncToggle("Pogo", val)
        if not val then Notify("Pogo off") return false end
        local gen = P.Gen
        Notify("Pogo ON - you bounce on every landing")
        task.spawn(function()
            local last = 0
            while State.Active and P.On and P.Gen == gen do
                RunService.Heartbeat:Wait()
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 and not hum.Sit and not State.Features.Fly.Enabled
                    and hum.FloorMaterial ~= Enum.Material.Air then
                    local now = tick()
                    if now - last > math.clamp(tonumber(P.Cooldown) or 0.25, 0.1, 1) then
                        last = now
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                        local v = hrp.AssemblyLinearVelocity
                        hrp.AssemblyLinearVelocity = Vector3.new(v.X, math.clamp(tonumber(P.Power) or 70, 10, 300), v.Z)
                    end
                end
            end
        end)
        return true
    end

    -- STILTS: raises your Humanoid HipHeight, so you walk around tall on invisible legs (others see you hovering
    -- up there with dangling legs). HipHeight goes back to its original value on off / respawn / unload.
    local function stiltsRestore()
        local S = State.Features.Stilts
        if S.Hum and S.Hum.Parent and type(S.Orig) == "number" then pcall(function() S.Hum.HipHeight = S.Orig end) end
        S.Hum, S.Orig = nil, nil
    end
    function Features:ToggleStilts(val)
        local S = State.Features.Stilts
        if val == nil then val = not S.On end
        val = val and true or false
        if val == S.On then return S.On end
        S.On = val
        S.Gen += 1
        SyncToggle("Stilts", val)
        if not val then stiltsRestore() Notify("Stilts off") return false end
        stiltsRestore()
        local gen = S.Gen
        Notify("Stilts ON - tall on invisible legs (others see it)")
        task.spawn(function()
            while State.Active and S.On and S.Gen == gen do
                local _, _, hum = GetChar()
                if hum then
                    if S.Hum ~= hum then stiltsRestore() S.Hum = hum S.Orig = hum.HipHeight end
                    local want = S.Orig + math.clamp(tonumber(S.Height) or 12, 0, 40)
                    if math.abs(hum.HipHeight - want) > 0.05 then hum.HipHeight = want end
                end
                task.wait(0.2)
            end
            if S.Gen == gen then stiltsRestore() end -- ended by unload (a manual off already restored)
        end)
        return true
    end

    -- MOONWALK: you face BACKWARDS while you walk (AutoRotate off + your body turned to look the other way).
    local function moonRestore()
        local M = State.Features.Moonwalk
        if M.Hum and M.Hum.Parent and M.Orig ~= nil then pcall(function() M.Hum.AutoRotate = M.Orig end) end
        M.Hum, M.Orig = nil, nil
    end
    function Features:ToggleMoonwalk(val)
        local M = State.Features.Moonwalk
        if val == nil then val = not M.On end
        val = val and true or false
        if val == M.On then return M.On end
        M.On = val
        M.Gen += 1
        SyncToggle("Moonwalk", val)
        if not val then moonRestore() Notify("Moonwalk off") return false end
        moonRestore()
        local gen = M.Gen
        Notify("Moonwalk ON - you glide backwards (others see it)")
        task.spawn(function()
            while State.Active and M.On and M.Gen == gen do
                local dt = RunService.Heartbeat:Wait()
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 then
                    if M.Hum ~= hum then moonRestore() M.Hum = hum M.Orig = hum.AutoRotate end
                    if hum.AutoRotate then hum.AutoRotate = false end
                    local md = hum.MoveDirection
                    if md.Magnitude > 0.1 and not hum.Sit and not State.Features.Fly.Enabled then
                        local back = Vector3.new(-md.X, 0, -md.Z)
                        if back.Magnitude > 0.01 then
                            local pos = hrp.Position
                            -- frame-rate independent turn (Turn = fraction per 1/60 s)
                            local a = 1 - (1 - math.clamp(tonumber(M.Turn) or 0.35, 0.05, 0.99)) ^ (math.clamp(tonumber(dt) or 1 / 60, 0.001, 0.1) * 60)
                            hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(pos, pos + back), a)
                        end
                    end
                end
            end
            if M.Gen == gen then moonRestore() end
        end)
        return true
    end

    -- COPYCAT: while the player you copy STANDS STILL, whatever animations they play (emotes, dances) are played
    -- on your own character too (own animator = replicated, everyone sees both of you dance). Target = the
    -- player in State.Features.Copycat.Target, else the nearest player within Range studs. Stops when they move.
    local function copyStop()
        local C = State.Features.Copycat
        for id, tr in pairs(C.Active) do
            pcall(function() tr:Stop(0.2) end)
            pcall(function() tr:Destroy() end)
            C.Active[id] = nil
        end
        C.Failed = {}
    end
    function Features:ToggleCopycat(val, target)
        local C = State.Features.Copycat
        if target ~= nil then C.Target = target end
        if val == nil then val = not C.On end
        val = val and true or false
        if val == C.On then return C.On end
        C.On = val
        C.Gen += 1
        SyncToggle("Copycat", val)
        if not val then copyStop() Notify("Copycat off") return false end
        copyStop()
        local gen = C.Gen
        Notify("Copycat ON - copy the emotes of whoever stands near you")
        task.spawn(function()
            local curAnimator
            while State.Active and C.On and C.Gen == gen do
                task.wait(0.2)
                local _, hrp, hum = GetChar()
                local animator = hum and hum:FindFirstChildOfClass("Animator")
                if animator ~= curAnimator then copyStop() curAnimator = animator end -- respawned: old tracks are gone
                if animator and hrp and hum.Health > 0 then
                    local src = C.Target
                    if not (typeof(src) == "Instance" and src.Parent == Players and src ~= LP and src.Character) then
                        src = nil
                        local bd = tonumber(C.Range) or 80
                        for _, pl in ipairs(Players:GetPlayers()) do
                            local h = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                            if h then
                                local d = (h.Position - hrp.Position).Magnitude
                                if d < bd then bd = d src = pl end
                            end
                        end
                    end
                    local sHum = src and src.Character and src.Character:FindFirstChildOfClass("Humanoid")
                    local sAnim = sHum and sHum:FindFirstChildOfClass("Animator")
                    local want = {}
                    if sAnim and sHum.Health > 0 and not sHum.Sit and sHum.MoveDirection.Magnitude < 0.1 then
                        local own = {} -- animations YOUR animator already plays by itself (idle...): never double them
                        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
                            local a = tr.Animation
                            if a and C.Active[a.AnimationId] == nil then own[a.AnimationId] = true end
                        end
                        for _, sTr in ipairs(sAnim:GetPlayingAnimationTracks()) do
                            local a = sTr.Animation
                            local id = a and a.AnimationId
                            if id and id ~= "" and sTr.WeightTarget > 0.05 and not own[id] and not C.Failed[id] then want[id] = sTr end
                        end
                    end
                    for id, tr in pairs(C.Active) do
                        if not want[id] then
                            pcall(function() tr:Stop(0.25) end)
                            pcall(function() tr:Destroy() end)
                            C.Active[id] = nil
                        end
                    end
                    for id, sTr in pairs(want) do
                        if not C.Active[id] then
                            local ok = pcall(function()
                                local a = Instance.new("Animation")
                                a.AnimationId = id
                                local tr = animator:LoadAnimation(a)
                                tr.Priority = Enum.AnimationPriority.Action
                                tr.Looped = sTr.Looped
                                tr:Play(0.2)
                                pcall(function() tr.TimePosition = sTr.TimePosition end)
                                C.Active[id] = tr
                            end)
                            if not ok then C.Failed[id] = true end
                        end
                    end
                end
            end
            if C.Gen == gen then copyStop() end
        end)
        return true
    end

    -- ===== ROUND 5 SHOW-OFF ADDITIONS (own body only: everyone sees them) =====
    State.Features.Hover = {On = false, Gen = 0, Height = 8, Bob = 1.2, LV = nil, Att = nil}
    State.Features.Satellite = {On = false, Gen = 0, Radius = 10, Speed = 1.2, Height = 3, Target = nil, ReturnHome = true}
    State.Features.Conga = {On = false, Gen = 0, Gap = 5, Target = nil, Range = 300}

    -- nearest other player, friends included (these three are friendly moves). maxD optional.
    local function nearestAny(hrp, maxD)
        local best, bd = nil, maxD or math.huge
        for _, pl in ipairs(Players:GetPlayers()) do
            local h = pl ~= LP and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
            if h then
                local d = (h.Position - hrp.Position).Magnitude
                if d < bd then bd, best = d, pl end
            end
        end
        return best
    end
    local function validSrc(pl)
        return typeof(pl) == "Instance" and pl.Parent == Players and pl ~= LP and pl.Character ~= nil
            and pl.Character:FindFirstChild("HumanoidRootPart") ~= nil
    end

    -- HOVER: you float above the ground, gently bobbing, and can still walk around (a vertical-only LinearVelocity,
    -- so sideways walking stays yours). Off = you drop back down (no fall damage in Roblox, no teleport).
    local function hoverClean()
        local H = State.Features.Hover
        if H.LV then pcall(function() H.LV:Destroy() end) end
        if H.Att then pcall(function() H.Att:Destroy() end) end
        H.LV, H.Att = nil, nil
    end
    function Features:ToggleHover(val)
        local H = State.Features.Hover
        if val == nil then val = not H.On end
        val = val and true or false
        if val == H.On then return H.On end
        if val and State.Features.Fly.Enabled then
            Notify("Turn Fly off first - hover and fly fight over your body")
            SyncToggle("Hover", false)
            return false
        end
        H.On = val
        H.Gen += 1
        SyncToggle("Hover", val)
        hoverClean()
        if not val then Notify("Hover off") return false end
        local gen = H.Gen
        Notify("Hover ON - you float and bob, walk around freely (others see it)")
        task.spawn(function()
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            local groundY
            while State.Active and H.On and H.Gen == gen do
                RunService.Heartbeat:Wait()
                local char, hrp, hum = GetChar()
                if char and hrp and hum and hum.Health > 0 then
                    if not (H.LV and H.LV.Parent == hrp) then -- first frame, or you respawned: rebuild in the new body
                        hoverClean()
                        H.Att = Create("Attachment", {Name = "JudoHoverAtt", Parent = hrp})
                        H.LV = Create("LinearVelocity", {Name = "JudoHoverLV", Attachment0 = H.Att, VelocityConstraintMode = Enum.VelocityConstraintMode.Line, LineDirection = Vector3.new(0, 1, 0), LineVelocity = 0, RelativeTo = Enum.ActuatorRelativeTo.World, MaxForce = math.huge, Parent = hrp})
                    end
                    H.LV.Enabled = not (hum.Sit or State.Features.Fly.Enabled)
                    rp.FilterDescendantsInstances = {char}
                    local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -80, 0), rp)
                    if hit then groundY = hit.Position.Y elseif not groundY then groundY = hrp.Position.Y - 3 end
                    local want = groundY + 3 + math.clamp(tonumber(H.Height) or 8, 1, 40) + math.sin(tick() * 2) * math.clamp(tonumber(H.Bob) or 1.2, 0, 5)
                    H.LV.LineVelocity = math.clamp((want - hrp.Position.Y) * 5, -50, 50)
                end
            end
            if H.Gen == gen then hoverClean() end -- ended by unload (a manual off already cleaned up)
        end)
        return true
    end

    -- SATELLITE: you orbit a player (the chosen one, else the nearest) at Radius studs, facing them, with a little
    -- wave in height. Pure CFrame on your own body, no touching: friendly. Off = you are put back where you started.
    function Features:ToggleSatellite(val, target)
        local S = State.Features.Satellite
        if target ~= nil then S.Target = target end
        if val == nil then val = not S.On end
        val = val and true or false
        if val == S.On then return S.On end
        if val and State.Features.Fly.Enabled then
            Notify("Turn Fly off first - satellite and fly fight over your body")
            SyncToggle("Satellite", false)
            return false
        end
        S.On = val
        S.Gen += 1
        SyncToggle("Satellite", val)
        if not val then Notify("Satellite off") return false end
        local gen = S.Gen
        Notify("Satellite ON - you orbit the nearest player (others see it)")
        task.spawn(function()
            local home, ang, src, lastPick = nil, 0, nil, 0
            while State.Active and S.On and S.Gen == gen do
                local dt = RunService.Heartbeat:Wait()
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 and not hum.Sit and not State.Features.Fly.Enabled then
                    home = home or hrp.CFrame
                    local tgt = S.Target
                    if not validSrc(tgt) then
                        if not validSrc(src) and tick() - lastPick > 0.5 then lastPick = tick() src = nearestAny(hrp) end
                        tgt = src
                    end
                    local tHrp = validSrc(tgt) and tgt.Character:FindFirstChild("HumanoidRootPart")
                    if tHrp then
                        ang = ang + math.clamp(tonumber(S.Speed) or 1.2, 0.2, 6) * math.clamp(tonumber(dt) or 1 / 60, 0.001, 0.1)
                        local r = math.clamp(tonumber(S.Radius) or 10, 6, 40) -- never closer than 6: no touching
                        local c = tHrp.Position
                        local pos = c + Vector3.new(math.cos(ang) * r, math.clamp(tonumber(S.Height) or 3, 0, 20) + math.sin(ang * 2) * 1.5, math.sin(ang) * r)
                        hrp.CFrame = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                    end
                end
            end
            if not S.On and home and S.ReturnHome then -- (a newer session that already started owns your body: leave it alone)
                local _, h2 = GetChar()
                if h2 then h2.AssemblyLinearVelocity = Vector3.zero h2.AssemblyAngularVelocity = Vector3.zero h2.CFrame = home end
            end
        end)
        return true
    end

    -- CONGA: you walk after a player (the chosen one, else the nearest) like a conga line - you keep Gap studs behind
    -- them and jump when they jump. Uses the normal Humanoid walking (MoveTo), so the walk animation replicates.
    function Features:ToggleConga(val, target)
        local C = State.Features.Conga
        if target ~= nil then C.Target = target end
        if val == nil then val = not C.On end
        val = val and true or false
        if val == C.On then return C.On end
        C.On = val
        C.Gen += 1
        SyncToggle("Conga", val)
        if not val then
            local _, h0, hm0 = GetChar()
            if h0 and hm0 then pcall(function() hm0:MoveTo(h0.Position) end) end -- stop walking
            Notify("Conga off")
            return false
        end
        local gen = C.Gen
        Notify("Conga ON - you follow the nearest player (others see it)")
        task.spawn(function()
            local src, lastPick = nil, 0
            while State.Active and C.On and C.Gen == gen do
                task.wait(0.1)
                local _, hrp, hum = GetChar()
                if hrp and hum and hum.Health > 0 and not hum.Sit and not State.Features.Fly.Enabled then
                    local tgt = C.Target
                    if not validSrc(tgt) then
                        if not validSrc(src) and tick() - lastPick > 0.5 then lastPick = tick() src = nearestAny(hrp, tonumber(C.Range) or 300) end
                        tgt = src
                    end
                    if validSrc(tgt) then
                        local tHrp = tgt.Character:FindFirstChild("HumanoidRootPart")
                        local tHum = tgt.Character:FindFirstChildOfClass("Humanoid")
                        local gap = math.clamp(tonumber(C.Gap) or 5, 2, 30)
                        local dist = (tHrp.Position - hrp.Position).Magnitude
                        if dist > gap + 1.5 then
                            hum:MoveTo(tHrp.Position - tHrp.CFrame.LookVector * gap)
                        else
                            hum:MoveTo(hrp.Position) -- close enough: stand still
                        end
                        if tHum and dist < gap + 8 and tHum:GetState() == Enum.HumanoidStateType.Jumping then hum.Jump = true end
                    end
                end
            end
            if not C.On and State.Active then
                local _, h2, hm2 = GetChar()
                if h2 and hm2 then pcall(function() hm2:MoveTo(h2.Position) end) end
            end
        end)
        return true
    end

    -- Switch every show-off move off (also called by Panic and unload). Panic cancels a running multiplayer test too;
    -- the test itself calls this with keepTest = true.
    State.FunStopAll = function(keepTest)
        if State.TrollCycle then pcall(State.TrollCycle.StopAll) end -- the auto player-cycling trolls first, so nothing restarts them
        for _, n in ipairs({"Pogo", "Stilts", "Moonwalk", "Copycat", "Hover", "Satellite", "Conga"}) do
            if State.Features[n] and State.Features[n].On then pcall(Features["Toggle" .. n], Features, false) end
        end
        if not keepTest and State.StopMultiTest then pcall(State.StopMultiTest) end
    end
end

-- ===== TROLL AUTO-CYCLE (the simple "Trolls" page) =====
-- Target-based trolls (Pin = juggle, Visual combo, Satellite, Conga, Copycat, Follow/Orbit) can run WITHOUT a chosen target:
-- State.TrollCycle.Start(kind) picks a player (nearest first), and every Seconds() seconds moves on to the next one, round-robin
-- over the live player list. It skips you, whitelisted players (State.WLHas), dead / character-less players and players who left;
-- newcomers are added to the end of the round. It only drives the existing per-feature start/stop code (ToggleJuggle,
-- ToggleVisualCombo, Features:ToggleSatellite/Conga/Copycat, State.FollowAPI) - one Gen-guarded loop per kind (runs[kind] is the guard).
-- kinds: "Pin" (alias "Juggle"), "Combo" (alias "VisualCombo"), "Satellite", "Conga", "Copycat", "Follow".
-- API (dot calls): Start(kind) -> bool | Stop(kind) | IsOn(kind) | SetSeconds(n) (3..60) | Seconds() | StopAll() | Status() -> text.
-- A feature stopped by anything else (Panic, its old page, another feature) ends its cycle too. FunStopAll / unload call StopAll.
do
    local LP = Players.LocalPlayer
    local TC = {}
    State.TrollCycle = TC
    local secs = 10
    local runs = {}
    local ALIAS = {Juggle = "Pin", VisualCombo = "Combo", Orbit = "Follow", ["Follow/Orbit"] = "Follow"}
    local K = {}

    local function eligible(p)
        if typeof(p) ~= "Instance" or not p:IsA("Player") or p.Parent ~= Players or p == LP then return false end
        if State.WLHas then
            local okW, w = pcall(State.WLHas, p)
            if okW and w then return false end
        end
        local ch = p.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart") ~= nil
    end

    K.Pin = {label = "Pin",
        begin = function(p)
            local T = State.Features.Troll
            if T.Juggling == p then return true end
            ToggleJuggle(p) -- a different current target is handed over smoothly (no restore between players)
            return T.Juggling == p
        end,
        gen = function() return State.Features.Troll.JuggleGen end,
        on = function(p) return State.Features.Troll.Juggling == p end,
        release = function(p, run)
            local T = State.Features.Troll
            if not run.external and T.Juggling == p then ToggleJuggle(p) end -- same player again = release (restores fly/noclip/spot)
        end}

    K.Combo = {label = "Visual combo",
        begin = function(p, run)
            local VC = State.Features.VisualCombo
            if VC.Running then VC.Running = false VC.Gen += 1 end -- end the previous player's show; it puts you back first
            local t0 = tick()
            while VC.Busy and tick() - t0 < 4 and State.Active and runs.Combo == run do task.wait(0.1) end
            if VC.Busy or runs.Combo ~= run or not eligible(p) then return false end
            VC.Target = p
            return ToggleVisualCombo() == true
        end,
        gen = function() return State.Features.VisualCombo.Gen end,
        on = function() return State.Features.VisualCombo.Running == true end,
        release = function(p, run)
            local VC = State.Features.VisualCombo
            if VC.Target == p then VC.Target = nil end
            if not run.external and VC.Running then VC.Running = false VC.Gen += 1 end
        end}

    local function follower(label, feat, method) -- Satellite / Conga / Copycat: the loop reads .Target every tick, so switching = set Target
        return {label = label,
            begin = function(p)
                local S = State.Features[feat]
                if S.On then S.Target = p return true end
                Features[method](Features, true, p)
                return S.On == true
            end,
            gen = function() return State.Features[feat].Gen end,
            on = function() return State.Features[feat].On == true end,
            release = function(p, run)
                local S = State.Features[feat]
                if S.Target == p then S.Target = nil end
                if not run.external and S.On then Features[method](Features, false) end
            end}
    end
    K.Satellite = follower("Satellite", "Satellite", "ToggleSatellite")
    K.Conga = follower("Conga", "Conga", "ToggleConga")
    K.Copycat = follower("Copycat", "Copycat", "ToggleCopycat")

    K.Follow = {label = "Follow/Orbit",
        init = function(run)
            local api = State.FollowAPI
            run.name = type(api) == "table" and api.State.Name or nil
        end,
        begin = function(p)
            local api = State.FollowAPI
            if type(api) ~= "table" or type(api.Toggle) ~= "function" or type(api.State) ~= "table" then return false end
            api.Set("Name", p.Name)
            if api.State.On then return true end -- already following: only the name changes, the loop re-finds it
            api.Toggle(p.Name)
            return api.State.On == true
        end,
        gen = function() local api = State.FollowAPI return type(api) == "table" and api.State.Gen or 0 end,
        on = function() local api = State.FollowAPI return type(api) == "table" and api.State.On == true end,
        release = function(p, run)
            local api = State.FollowAPI
            if type(api) ~= "table" then return end
            local Z = api.State
            if not run.external and Z.On then api.Toggle() end
            if run.name ~= nil and Z.Name == p.Name then api.Set("Name", run.name) end -- give a manual pick back (only if it is still ours)
        end}
    for k, d in pairs(K) do d.kind = k end

    -- next eligible player after the current one (round-robin); newcomers join the end, leavers drop out of the list
    local function pickNext(run)
        local order, seen = run.order, run.seen
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not seen[p] then seen[p] = true order[#order + 1] = p end
        end
        local keep, ni = {}, 0
        for i, p in ipairs(order) do
            if p.Parent == Players then
                keep[#keep + 1] = p
                if i <= run.i then ni += 1 end
            else
                seen[p] = nil
            end
        end
        run.order, run.i = keep, ni
        local n = #keep
        for step = 1, n do
            local idx = (run.i + step - 1) % n + 1
            local p = keep[idx]
            if p ~= run.cur and eligible(p) then run.i = idx return p end
        end
        return nil
    end

    local function seed(run) -- everyone but you, nearest first (the ones that cannot be measured go last)
        local _, hrp = GetChar()
        local list, any = {}, false
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local d = math.huge
                if eligible(p) then
                    any = true
                    local h = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if h and hrp then d = (h.Position - hrp.Position).Magnitude end
                end
                list[#list + 1] = {p = p, d = d}
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        for _, e in ipairs(list) do run.order[#run.order + 1] = e.p run.seen[e.p] = true end
        return any
    end

    local function cycleLoop(kind, run)
        local def = K[kind]
        local function alive() return State.Active and runs[kind] == run end
        local function launch(p) -- start / hand over to p; true when it is running
            local keep = (p == run.cur)
            local okc, res = pcall(def.begin, p, run)
            if not alive() then
                if okc and res then pcall(def.release, p, run) end -- stopped while starting: put it back
                return false
            end
            if okc and res then
                run.cur, run.t0, run.gen, run.fails = p, tick(), def.gen(), 0
                if not keep then run.slot0 = tick() end
                return true
            end
            run.fails += 1
            return false
        end
        while alive() do
            local p = run.cur
            if run.fails >= 2 or run.quick >= 5 then
                Notify(def.label .. ": could not keep it running - turned off")
                TC.Stop(kind)
                return
            end
            local _, myHrp, myHum = GetChar()
            local me = myHrp ~= nil and myHum ~= nil and myHum.Health > 0
            if not p then
                local nxt = pickNext(run)
                if nxt then
                    run.idle = nil
                    launch(nxt)
                else
                    run.idle = run.idle or tick()
                    if tick() - run.idle > 8 then Notify("no players to troll") TC.Stop(kind) return end
                end
            elseif def.gen() ~= run.gen then -- something else stopped / restarted the feature: this cycle is over
                run.external = true
                TC.Stop(kind)
                return
            elseif not eligible(p) then -- left, died, no character, or got whitelisted: move on now
                local nxt = pickNext(run)
                if nxt then
                    launch(nxt)
                else -- nobody else: let go (never fall back to "nearest", that could be a whitelisted friend) and wait for someone
                    pcall(def.release, p, run)
                    run.cur, run.idle = nil, tick()
                end
            elseif not def.on(p, run) then -- the feature ended by itself (a combo finished, a juggle dropped)
                if tick() - run.t0 < 1.5 then run.quick += 1 else run.quick = 0 end
                if tick() - run.slot0 >= secs then launch(pickNext(run) or p) else launch(p) end
            else
                if tick() - run.t0 > 1.5 then run.quick = 0 end
                if not me then
                    run.slot0 = tick() -- you are dead / respawning: do not burn the player's time
                elseif tick() - run.slot0 >= secs then
                    local nxt = pickNext(run)
                    if nxt then launch(nxt) else run.slot0 = tick() end
                end
            end
            task.wait(0.25)
        end
    end

    function TC.Start(kind)
        kind = ALIAS[kind] or kind
        local def = K[kind]
        if not def or not State.Active then return false end
        if runs[kind] then return true end
        local run = {kind = kind, order = {}, seen = {}, i = 0, fails = 0, quick = 0, t0 = tick(), slot0 = tick()}
        runs[kind] = run
        local okS, any = pcall(seed, run)
        if runs[kind] ~= run then return false end -- stopped while we looked
        if not (okS and any) then
            runs[kind] = nil
            Notify("no players to troll")
            SyncToggle("Troll_" .. kind, false)
            return false
        end
        if def.init then pcall(def.init, run) end
        task.spawn(cycleLoop, kind, run)
        return true
    end

    function TC.Stop(kind)
        kind = ALIAS[kind] or kind
        local run = runs[kind]
        if not run then return false end
        runs[kind] = nil
        local p = run.cur
        run.cur = nil
        if p and K[kind] then pcall(K[kind].release, p, run) end
        SyncToggle("Troll_" .. kind, false)
        return true
    end

    function TC.IsOn(kind) return runs[ALIAS[kind] or kind] ~= nil end
    function TC.SetSeconds(n) secs = math.clamp(math.floor((tonumber(n) or 10) + 0.5), 3, 60) return secs end
    function TC.Seconds() return secs end
    function TC.StopAll()
        local ks = {}
        for k in pairs(runs) do ks[#ks + 1] = k end
        for _, k in ipairs(ks) do pcall(TC.Stop, k) end
    end
    function TC.Status()
        local parts = {}
        for kind, run in pairs(runs) do
            local p = run.cur
            parts[#parts + 1] = K[kind].label .. ": " .. (p and ((p.DisplayName or p.Name) .. " (" .. math.max(0, math.ceil(secs - (tick() - run.slot0))) .. "s)") or "looking for a player ...")
        end
        table.sort(parts)
        return #parts > 0 and ("auto-cycling  -  " .. table.concat(parts, "   |   ")) or "auto-cycling: nothing running"
    end
end

-- ===== MULTIPLAYER TEST HELPER (for the owner, own game only) =====
-- State.RunMultiTest({Target = player?, Full = bool?}) -> ok, message. Needs at least one other (non-whitelisted) player.
-- Picks the nearest one (or opts.Target), then runs a LABELLED sequence on them, measuring what it can on YOUR client
-- (distance / speed / height / whether you own the grabbed objects) and logging one line per step to the F9 console
-- and State.LogLines as "[Judo Hub] [MPTEST] <step> PASS|FAIL|SKIP <note>". Own-body moves cannot be verified from
-- your side (only the friend can see them), so the final lines list what to ASK the friend. Panic / State.StopMultiTest()
-- aborts at once; everything is switched off and you are put back at your start spot (fly/noclip restored).
-- Calling RunMultiTest while it runs stops it (so one UI button can toggle). Status text -> MT.StatusLabel (optional TextLabel).
-- State.MultiTestText() = the report lines joined by newlines.
do
    local LP = Players.LocalPlayer
    local MT = {Running = false, Abort = false, Gen = 0, Report = {}, Summary = "", StatusLabel = nil, Target = nil}
    State.Features.MultiTest = MT
    local function setStatus(t)
        if MT.StatusLabel then pcall(function() MT.StatusLabel.Text = t end) end
    end
    State.MultiTestText = function() return table.concat(MT.Report, "\n") end
    State.StopMultiTest = function()
        if not MT.Running then return false end
        MT.Abort = true
        setStatus("stopping ...")
        return true
    end
    State.RunMultiTest = function(opts)
        opts = type(opts) == "table" and opts or {}
        if MT.Running then
            if not MT.Abort then State.StopMultiTest() Notify("Multi-test: stopping ...") end
            return false, "already running (stop requested)"
        end
        local _, hrp0, hum0 = GetChar()
        if not (hrp0 and hum0 and hum0.Health > 0) then
            State.Log("[MPTEST] you have no living character")
            Notify("Multi-test: you have no living character")
            return false, "no character"
        end
        local target = opts.Target
        if target ~= nil and (typeof(target) ~= "Instance" or target.Parent ~= Players or target == LP) then target = nil end
        if target and State.WLHas(target) then State.Log("[MPTEST] chosen target is on the friend whitelist - picking someone else") target = nil end
        target = target or TrollNearest()
        if not target then
            local others = #Players:GetPlayers() - 1
            local msg = (others <= 0) and "nobody else is in the server - join with a friend or alt, then run it again"
                or "everyone else is whitelisted or has no character yet - nothing to test on"
            State.Log("[MPTEST] " .. msg)
            Notify("Multi-test: " .. msg)
            setStatus(msg)
            return false, msg
        end
        MT.Running, MT.Abort = true, false
        MT.Gen += 1
        MT.Target = target
        MT.Report = {}
        local gen = MT.Gen
        local full = opts.Full == true
        task.spawn(function()
            local pass, fail, skip = 0, 0, 0
            local function alive() return State.Active and MT.Running and not MT.Abort and MT.Gen == gen end
            local function me() local _, h, hm = GetChar() return h, hm end
            local function tparts()
                local c = target.Character
                return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
            end
            local function pause(sec)
                local t0 = tick()
                while alive() and tick() - t0 < sec do RunService.Heartbeat:Wait() end
                return alive()
            end
            local function sample(sec, fn)
                local t0 = tick()
                while alive() and tick() - t0 < sec do
                    RunService.Heartbeat:Wait()
                    local h, hm = me()
                    local th = tparts()
                    if h and hm then fn(h, hm, th) end
                end
                return alive()
            end
            local function result(name, status, note)
                if status == "PASS" then pass += 1 elseif status == "FAIL" then fail += 1 else status = "SKIP" skip += 1 end
                local line = ("%-24s %s  %s"):format(name, status, note or "")
                MT.Report[#MT.Report + 1] = line
                State.Log("[MPTEST] " .. line)
            end
            local steps = {}
            local function add(name, fn) steps[#steps + 1] = {name, fn} end
            local function groundBelow(h)
                local rp = RaycastParams.new()
                rp.FilterType = Enum.RaycastFilterType.Exclude
                rp.FilterDescendantsInstances = {h.Parent}
                local hit = workspace:Raycast(h.Position, Vector3.new(0, -120, 0), rp)
                return hit and hit.Position.Y
            end

            add("teleport next to target", function(h, hm, tHrp)
                h.CFrame = tHrp.CFrame * CFrame.new(0, 0, 6)
                h.AssemblyLinearVelocity = Vector3.zero
                if not pause(0.5) then return "SKIP", "stopped" end
                local h2 = me()
                local d = h2 and (h2.Position - tHrp.Position).Magnitude or 1e9
                return d < 15 and "PASS" or "FAIL", ("now %.1f studs from them"):format(d)
            end)
            add("pogo 2s", function(h)
                local y0, rise = h.Position.Y, 0
                Features:TogglePogo(true)
                sample(2, function(hh) rise = math.max(rise, hh.Position.Y - y0) end)
                Features:TogglePogo(false)
                return rise > 4 and "PASS" or "FAIL", ("max rise %.1f studs (own body: friend should see bouncing)"):format(rise)
            end)
            add("stilts 1.5s", function(h, hm)
                local o = hm.HipHeight
                Features:ToggleStilts(true)
                pause(1.5)
                local lift = hm.HipHeight - o
                Features:ToggleStilts(false)
                return lift > 4 and "PASS" or "FAIL", ("HipHeight +%.1f"):format(lift)
            end)
            add("moonwalk 1.6s", function(h, hm)
                local p0 = h.Position
                Features:ToggleMoonwalk(true)
                hm:MoveTo(p0 + h.CFrame.LookVector * 16)
                pause(1.6)
                local h2 = me()
                Features:ToggleMoonwalk(false)
                if not h2 then return "SKIP", "no body" end
                local mv = h2.Position - p0
                mv = Vector3.new(mv.X, 0, mv.Z)
                pcall(function() hm:MoveTo(h2.Position) end)
                if mv.Magnitude < 2 then return "SKIP", "could not walk (blocked?)" end
                local dot = h2.CFrame.LookVector:Dot(mv.Unit)
                return dot < -0.2 and "PASS" or "FAIL", ("facing/walk dot %.2f (negative = backwards)"):format(dot)
            end)
            add("hover 2s", function(h)
                Features:ToggleHover(true)
                pause(2)
                local h2 = me()
                local g = h2 and groundBelow(h2)
                local height = (h2 and g) and (h2.Position.Y - g) or 0
                Features:ToggleHover(false)
                pause(0.8)
                if not g then return "SKIP", "no ground found under you" end
                return height > 5 and "PASS" or "FAIL", ("%.1f studs above ground"):format(height)
            end)
            add("satellite 3s", function()
                local sum, n = 0, 0
                Features:ToggleSatellite(true, target)
                sample(3, function(hh, _, th) if th then sum += (hh.Position - th.Position).Magnitude n += 1 end end)
                Features:ToggleSatellite(false)
                pause(0.3)
                local avg = n > 0 and sum / n or 0
                local r = State.Features.Satellite.Radius
                return (n > 0 and math.abs(avg - r) < 6) and "PASS" or "FAIL", ("avg orbit distance %.1f (radius %.0f)"):format(avg, tonumber(r) or 0)
            end)
            add("conga 4s", function(h, hm, tHrp)
                h.CFrame = tHrp.CFrame * CFrame.new(0, 0, 20)
                h.AssemblyLinearVelocity = Vector3.zero
                pause(0.3)
                Features:ToggleConga(true, target)
                local best = 1e9
                sample(4, function(hh, _, th) if th then best = math.min(best, (hh.Position - th.Position).Magnitude) end end)
                Features:ToggleConga(false)
                local gap = State.Features.Conga.Gap
                return best < gap + 8 and "PASS" or "FAIL", ("closest approach %.1f studs (gap %.0f)"):format(best, tonumber(gap) or 0)
            end)
            add("telekinesis orbit 3s", function()
                local T = State.Features.Telekinesis
                if T.On then return "SKIP", "telekinesis is already on - left alone" end
                local oldMode = T.Mode
                T.Mode = "orbit"
                ToggleTelekinesis()
                pause(3)
                local grabbed, owned = 0, 0
                for _, p in ipairs(T.Grabbed) do
                    grabbed += 1
                    if IsNetOwned(p) then owned += 1 end
                end
                if T.On then ToggleTelekinesis() end
                if oldMode ~= "return" then T.Mode = oldMode end
                if grabbed == 0 then return "SKIP", "no loose unanchored parts within reach" end
                return owned > 0 and "PASS" or "FAIL", ("grabbed %d, you own %d (only owned ones move for others)"):format(grabbed, owned)
            end)
            add("possess 2.5s", function(h, hm, tHrp)
                local R = State.Features.Reanim
                if R.PossessOn then return "SKIP", "possess already on" end
                h.CFrame = tHrp.CFrame * CFrame.new(0, 0, 18)
                TogglePossess()
                local best = 1e9
                sample(2.5, function(hh, _, th) if th then best = math.min(best, (hh.Position - th.Position).Magnitude) end end)
                if R.PossessOn then TogglePossess() end
                pause(0.4)
                return best < 14 and "PASS" or "FAIL", ("closest approach %.1f studs"):format(best)
            end)
            add("touch fling", function()
                local r = FlingPlayer(target, function() return not alive() end)
                if not r then return "SKIP", "fling did not start (busy / whitelisted / no body)" end
                local note = ("their peak speed %.0f studs/s, moved %.0f studs in %.1fs (as your client sees it)"):format(r.peak, r.moved, r.secs)
                return r.flung and "PASS" or "FAIL", note
            end)
            add("pin / juggle 3s", function(h, hm, tHrp)
                local T = State.Features.Troll
                if T.Juggling then return "SKIP", "someone is already pinned" end
                if not ToggleJuggle(target) then return "SKIP", "juggle refused" end
                local maxD, y0, ySpan = 0, tHrp.Position.Y, 0
                sample(3, function(hh, _, th)
                    if th then
                        maxD = math.max(maxD, (hh.Position - th.Position).Magnitude)
                        ySpan = math.max(ySpan, math.abs(th.Position.Y - y0))
                    end
                end)
                if T.Juggling == target then ToggleJuggle(target) end
                local t0 = tick()
                while T.Saved and tick() - t0 < 2 do task.wait(0.1) end -- let it put you back
                return maxD < 8 and "PASS" or "FAIL", ("you stayed within %.1f studs of them; their height changed %.1f"):format(maxD, ySpan)
            end)
            if full then
                add("visual combo (full)", function()
                    local VC = State.Features.VisualCombo
                    if VC.Running or VC.Busy then return "SKIP", "combo already running" end
                    VC.Target = target
                    if not ToggleVisualCombo() then return "SKIP", "combo refused to start" end
                    local t0 = tick()
                    while (VC.Running or VC.Busy) and alive() and tick() - t0 < 25 do task.wait(0.2) end
                    if VC.Running then ToggleVisualCombo() end
                    return (tick() - t0 < 25) and "PASS" or "FAIL", ("took %.1fs"):format(tick() - t0)
                end)
            end

            -- ---- run ----
            local home = hrp0.CFrame
            local wasFly, wasNoclip = State.Features.Fly.Enabled, State.Features.Noclip.Enabled
            if wasFly then Features:ToggleFly(false) end
            if wasNoclip then Features:ToggleNoclip(false) end
            State.FunStopAll(true)
            State.Log(("[MPTEST] START on %s (%d steps%s) - Panic stops it"):format(target.Name, #steps, full and ", full" or ""))
            Notify("Multi-test on " .. target.DisplayName .. " - Panic stops it")
            for i, st in ipairs(steps) do
                if not alive() then break end
                local name = st[1]
                setStatus(("[%d/%d] %s ..."):format(i, #steps, name))
                local tHrp, tHum = tparts()
                local h, hm = me()
                if not (target.Parent and tHrp and tHum and tHum.Health > 0) then
                    result(name, "SKIP", "target left / died / is respawning")
                elseif State.WLHas(target) then
                    result(name, "SKIP", "target was added to the friend whitelist")
                elseif not (h and hm and hm.Health > 0) then
                    result(name, "SKIP", "you died / are respawning")
                else
                    local ok, status, note = pcall(st[2], h, hm, tHrp, tHum)
                    if ok then result(name, status, note) else result(name, "FAIL", "script error: " .. tostring(status):sub(1, 120)) end
                end
            end

            -- ---- cleanup (always, also after Stop / Panic / unload) ----
            local aborted = not alive()
            pcall(function() State.FunStopAll(true) end)
            pcall(function() local T = State.Features.Troll if T.Juggling then ToggleJuggle(T.Juggling) end end)
            pcall(function() if State.Features.VisualCombo.Running then ToggleVisualCombo() end end)
            pcall(function() if State.Features.Reanim.PossessOn then TogglePossess() end end)
            pcall(function() if State.Features.Telekinesis.On then ToggleTelekinesis() end end)
            task.wait(0.4)
            if State.Active then
                pcall(function()
                    local h = me()
                    if h then h.AssemblyLinearVelocity = Vector3.zero h.AssemblyAngularVelocity = Vector3.zero h.CFrame = home end
                end)
                if wasNoclip then pcall(function() Features:ToggleNoclip(true) end) end
                if wasFly then pcall(function() Features:ToggleFly(true) end) end
            end
            MT.Summary = ("Multi-test on %s: %d PASS / %d FAIL / %d SKIP%s"):format(target.Name, pass, fail, skip, aborted and " (stopped early)" or "")
            State.Log("[MPTEST] " .. MT.Summary)
            if not aborted then
                State.Log("[MPTEST] ASK YOUR FRIEND (only they can confirm what replicates): did you see me teleport next to you, bounce (pogo), grow tall (stilts), walk backwards, float (hover), circle you, follow you, objects orbiting me, me fly into you, me stuck on top of you?")
            end
            MT.Report[#MT.Report + 1] = MT.Summary
            setStatus(MT.Summary)
            if State.Active then Notify(MT.Summary, fail == 0 and "success" or "error") end
            MT.Running = false
        end)
        return true, "started on " .. target.Name
    end
end

-- ===== LOAD-TIME HELPERS for the UI (part 4) =====
-- State.OnFirstShow(guiObject, fn): runs fn once, deferred, the first time guiObject is Visible (immediately if it already
-- is). Build a heavy tab's controls inside fn so they do not cost startup time.
-- State.Slice(budgetSeconds?): call inside a long build loop; it yields one frame whenever ~12 ms were used since the last
-- yield, so building many controls never freezes the game for one long frame.
do
    State.OnFirstShow = function(gui, fn)
        if typeof(gui) ~= "Instance" or type(fn) ~= "function" then return end
        local fired = false
        local function fire() if fired then return end fired = true task.defer(State.SafeCall, "lazy build", fn) end
        if gui.Visible then fire() return end
        local conn
        conn = gui:GetPropertyChangedSignal("Visible"):Connect(function()
            if gui.Visible then
                if conn then conn:Disconnect() end
                fire()
            end
        end)
        table.insert(State.Connections, conn)
    end
    State.Slice = function(budget)
        local now = os.clock()
        local s = State.SliceT
        if not s then State.SliceT = now return end
        if now - s > (tonumber(budget) or 0.012) then
            task.wait()
            State.SliceT = os.clock()
        end
    end
end
