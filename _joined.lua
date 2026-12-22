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
        FovDraw = {On = false, Gen = 0, Cleanup = nil, AutoOn = true, Filled = false, ColorIdx = 1, Thickness = 1, Alpha = 70},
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
        elseif t == "string" or t == "boolean" then
            return v
        elseif t == "EnumItem" then
            return v.Name
        elseif t == "table" then
            if depth > 8 or seen[v] then stats.dropped += 1 return nil end
            seen[v] = true
            local out = {}
            local n = #v
            if n > 0 then
                for i = 1, n do
                    local c = sanitize(v[i], depth + 1, seen, stats)
                    if c ~= nil then out[#out + 1] = c end
                end
            else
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
    State.CleanStore = function(tbl)
        local ok, res = pcall(sanitize, tbl, 0, {}, {dropped = 0})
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
        if okW then
            State.StoreStatus = "saved " .. #json .. " bytes" .. (stats.dropped > 0 and (", dropped " .. stats.dropped .. " bad value(s)") or "")
        else
            State.StoreStatus = "save failed (write): " .. tostring(werr):sub(1, 60)
        end
    end
    -- record one toggle as ON / OFF (not while restoring, not after unload); force = a real click, recorded even before the restore step is done
    State.RememberSet = function(name, val, force)
        if not State.Active or State.Restoring or type(name) ~= "string" then return end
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
        env.JudoStore = State.Store -- memory copy is updated at once; the file write is debounced
        if dirty then return end
        dirty = true
        task.delay(1, writeFile)
    end
    State.FlushStore = function()
        env.JudoStore = State.Store
        writeFile()
    end
    -- If another part swaps State.Store for a fresh table (the "reset" button), keep the global in step.
    task.spawn(function()
        while State.Active do
            task.wait(1)
            if State.Active and env.JudoStore ~= State.Store then env.JudoStore = State.Store end
        end
    end)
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
    local function assign(key) -- key == nil means "unbind"
        current = key or Enum.KeyCode.Unknown
        button.Text = keyName(current)
        finish()
        if callback then State.SafeCall("keybind " .. text, callback, current) end
        local ks = State.Store.keys
        if type(ks) ~= "table" then ks = {} State.Store.keys = ks end
        ks[text] = current.Name
        SaveStore()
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
    return {Frame = row, Set = function(k) current = k or Enum.KeyCode.Unknown button.Text = keyName(current) end}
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
    def("SmartScore", true)     -- 1: weighted target score with a switch margin (applies when "Target by" = SMART)
    def("SSMargin", 0.25)       --    a rival must beat the current target by this fraction before the lock switches
    def("SSPreset", "Balanced") --    Balanced | Threat | Closest
    def("MoveLearn", true)      -- 2: learn strafe / stop-and-go patterns and lead the next reversal
    def("MLConf", 0.55)         --    confidence needed before the learned pattern replaces straight-line lead
    def("MLMemory", 4)          --    seconds of movement remembered per target
    def("AutoCal", false)       -- 3: measure projectile speed / drop from your own shots (needs the lock ON)
    def("CurveAim", true)       -- 4: human-curve camera path instead of the plain smoothing
    def("CurveStyle", "Snappy") --    Smooth | Snappy | Pro
    def("CurveReactMs", 60)     --    reaction delay (ms) when a NEW target is acquired
    def("CurveArc", 0.35)       --    0..1 size of the small sideways arc
    def("RecoilComp", false)    -- 5: counter camera kick while you fire (camera only)
    def("RcStrength", 70)       --    0..100 % of the measured kick that is countered
    def("RcRecovery", 0.4)      --    0..1 how softly the counter is applied (0 = instantly)
    def("VisRay", true)         -- 6: raycast visibility per body part, pick the part by preference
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
        if pref == "Torso" then addOrd(torso) addOrd(head) else addOrd(head) addOrd(torso) end
        addOrd(tChar:FindFirstChild("HumanoidRootPart"))
        local limbs = (torso and torso.Name == "UpperTorso") and LIMB15 or LIMB6
        for i = 1, #limbs do addOrd(tChar:FindFirstChild(limbs[i])) end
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

local function StopVisuals()
    pcall(State.Features.LockOn.StopExtras)
    pcall(State.Features.Dummy.Stop)
    pcall(State.Features.Crosshair.Stop)
    pcall(State.AimX.ClearNpcs)
    StopVisEsp()
    StopFovDraw()
    StopTrigger()
end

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

-- UI BUILD
local function BuildUI()
    local parent = (gethui and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")
    local gui = Create("ScreenGui", {Name = "JudoHub", Parent = parent, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50})
    State.Gui = gui
    -- Every risky block runs through safe(): an error is printed to F9 and the REST of the UI still builds.
    -- (An uncaught error in the middle of BuildUI used to leave a window with no page selected = an empty dark box.)
    State.UIErrors = {}
    local function safe(name, fn, ...)
        local ok, err = xpcall(fn, debug.traceback, ...)
        if not ok then
            State.UIErrors[#State.UIErrors + 1] = name
            warn("[Judo Hub] UI block '" .. name .. "' failed (the rest of the hub still works):\n" .. tostring(err))
        end
        return ok
    end

    State.ToastHolder = Create("Frame", {Name = "Toasts", Parent = gui, Size = UDim2.new(0, 260, 1, -20), Position = UDim2.new(1, -274, 0, 10), BackgroundTransparency = 1})
    Create("UIListLayout", {Parent = State.ToastHolder, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 5)})

    local main = Create("Frame", {Name = "Main", Parent = gui, Size = UDim2.new(0, Config.WindowSize.X, 0, Config.WindowSize.Y), Position = UDim2.new(0.5, -Config.WindowSize.X/2, 0.5, -Config.WindowSize.Y/2), BackgroundColor3 = Config.Colors.Main, BorderSizePixel = 0, ClipsDescendants = true})
    -- Mouse unlock: a Modal button frees the cursor in first person / shift-lock while the window is open.
    local modalBtn = Create("TextButton", {Name = "ModalUnlock", Parent = main, Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, Text = "", Modal = true})
    State.UpdateModal = function() modalBtn.Modal = State.Visible and not State.Minimized end
    -- Some games (shooters, custom cameras) re-lock the mouse and hide the cursor every frame, which beats Modal.
    -- While the window is open, free and show the cursor after the game's own camera code has run.
    -- Our own cursor: some games hide the real one or swap in a blank image, so draw a dot that always shows
    -- exactly where you're clicking. Separate ScreenGui with IgnoreGuiInset so it lines up with the real mouse.
    local cursorGui = Create("ScreenGui", {Name = "JudoCursor", Parent = gui.Parent, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000000})
    State.CursorGui = cursorGui
    local cursor = Create("Frame", {Name = "Cursor", Parent = cursorGui, Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Visible = false, Active = false, ZIndex = 100})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = cursor})
    Create("UIStroke", {Color = Color3.fromRGB(0, 0, 0), Thickness = 2, Parent = cursor})

    pcall(function() RunService:UnbindFromRenderStep("JudoMouseUnlock") end) -- in case an old copy left one behind
    local lastCX, lastCY = -1, -1 -- (cursor position cache: a new UDim2 is only built when the mouse really moved)
    RunService:BindToRenderStep("JudoMouseUnlock", Enum.RenderPriority.Last.Value + 1, function()
        local open = State.Active and State.Visible and not State.Minimized
        if cursor.Visible ~= open then cursor.Visible = open end
        if open then
            local loc = UserInputService:GetMouseLocation()
            if loc.X ~= lastCX or loc.Y ~= lastCY then
                lastCX, lastCY = loc.X, loc.Y
                cursor.Position = UDim2.fromOffset(lastCX, lastCY)
            end
        end
        if open then
            if State.SavedMouseIcon == nil then State.SavedMouseIcon = UserInputService.MouseIconEnabled end
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        elseif State.SavedMouseIcon ~= nil then
            UserInputService.MouseIconEnabled = State.SavedMouseIcon -- give the game its cursor setting back
            State.SavedMouseIcon = nil
        end
    end)
    Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = main})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = main})

    local TB, SB = 38, 140 -- title bar height, sidebar width

    local titleBar = Create("Frame", {Name = "TitleBar", Parent = main, Size = UDim2.new(1, 0, 0, TB), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0})
    Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = titleBar})
    Create("Frame", {Parent = titleBar, Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, -10), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0}) -- squares off the bottom corners
    local accentBar = Create("Frame", {Parent = titleBar, Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0})
    Create("UIGradient", {Color = ColorSequence.new(Config.Colors.Accent, Config.Colors.Accent2), Parent = accentBar})
    Create("TextLabel", {Parent = titleBar, Size = UDim2.new(0, 90, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1, Text = "Judo Hub", TextColor3 = Config.Colors.Text, TextSize = 16, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
    Create("TextLabel", {Parent = titleBar, Size = UDim2.new(0, 200, 1, 0), Position = UDim2.new(0, 106, 0, 1), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})

    local function TitleButton(text, x, hoverColor)
        local b = Create("TextButton", {Parent = titleBar, Size = UDim2.new(0, 26, 0, 24), Position = UDim2.new(1, x, 0.5, -13), BackgroundColor3 = Config.Colors.Card, Text = text, TextColor3 = Config.Colors.Text, TextSize = 14, Font = Enum.Font.GothamBold, AutoButtonColor = false})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = b})
        table.insert(State.Connections, b.MouseEnter:Connect(function() Tween(b, 0.12, {BackgroundColor3 = hoverColor}) end))
        table.insert(State.Connections, b.MouseLeave:Connect(function() Tween(b, 0.12, {BackgroundColor3 = Config.Colors.Card}) end))
        return b
    end
    local close = TitleButton("X", -34, Config.Colors.Danger)
    table.insert(State.Connections, close.MouseButton1Click:Connect(env.JudoUnload))
    local min = TitleButton("-", -66, Config.Colors.Off)

    -- Left sidebar with the tab buttons, a divider, and a footer hint.
    local sidebar = Create("Frame", {Name = "Sidebar", Parent = main, Size = UDim2.new(0, SB, 1, -TB), Position = UDim2.new(0, 0, 0, TB), BackgroundColor3 = Config.Colors.Sidebar, BorderSizePixel = 0})
    Create("UIPadding", {Parent = sidebar, PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
    Create("UIListLayout", {Parent = sidebar, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
    local divider = Create("Frame", {Parent = main, Size = UDim2.new(0, 1, 1, -TB), Position = UDim2.new(0, SB, 0, TB), BackgroundColor3 = Config.Colors.Border, BorderSizePixel = 0})
    local content = Create("Frame", {Name = "Content", Parent = main, Size = UDim2.new(1, -SB - 1, 1, -TB), Position = UDim2.new(0, SB + 1, 0, TB), BackgroundTransparency = 1})
    local pageTitle = Create("TextLabel", {Parent = content, Size = UDim2.new(1, -28, 0, 30), Position = UDim2.new(0, 16, 0, 8), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Text, TextSize = 19, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})

    table.insert(State.Connections, min.MouseButton1Click:Connect(function()
        State.Minimized = not State.Minimized
        Tween(main, 0.25, {Size = UDim2.new(0, Config.WindowSize.X, 0, State.Minimized and TB or Config.WindowSize.Y)})
        State.UpdateModal()
        sidebar.Visible, divider.Visible, content.Visible = not State.Minimized, not State.Minimized, not State.Minimized
        for name, page in pairs(State.Pages) do page.Visible = (not State.Minimized and State.CurrentTab == name) end
        if State.OnMinimize then pcall(State.OnMinimize, State.Minimized) end
    end))

    local dragging, dragStart, startPos
    table.insert(State.Connections, titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            -- double-click on the empty part of the title bar = maximise / restore (State.ToggleMax is set up later; clicks on buttons/search don't count)
            local now = os.clock()
            if State.ToggleMax and State.LastTitleClick and now - State.LastTitleClick < 0.4 and not (State.TitleCtl and State.TitleCtl(input.Position)) then
                State.LastTitleClick = nil
                dragging = false
                pcall(State.ToggleMax)
                return
            end
            State.LastTitleClick = now
            dragging = true
            dragStart = input.Position
            startPos = main.AbsolutePosition - gui.AbsolutePosition -- where the window is now, in pixels
        end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            -- Keep at least 60px of the title bar on screen so the window can't be lost off the edge.
            local screen = gui.AbsoluteSize
            local x = math.clamp(startPos.X + delta.X, 60 - Config.WindowSize.X, screen.X - 60)
            local y = math.clamp(startPos.Y + delta.Y, 0, screen.Y - TB)
            main.Position = UDim2.fromOffset(x, y)
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and State.SaveWin then pcall(State.SaveWin) end -- remember where the window was dropped
            dragging = false
        end
    end))

    local function CreatePage(name)
        local page = Create("ScrollingFrame", {Name = name, Parent = content, Size = UDim2.new(1, -16, 1, -50), Position = UDim2.new(0, 8, 0, 46), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ElasticBehavior = Enum.ElasticBehavior.Never, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarImageColor3 = Config.Colors.Off, Visible = false, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0)})
        Create("UIListLayout", {Parent = page, Padding = UDim.new(0, 6)})
        Create("UIPadding", {Parent = page, PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 4)})
        State.Pages[name] = page
        return page
    end

    local movePage = CreatePage("Movement")
    local playerPage = CreatePage("Players")
    local testPage = CreatePage("Testing")
    local aimPage = CreatePage("Aim")
    local teamPage = CreatePage("Teams")
    local visPage = CreatePage("Visuals")
    local trigPage = CreatePage("Trigger")
    local dodgePage = CreatePage("Dodge")
    local favPage = CreatePage("Favorites")
    local appearPage = CreatePage("Appearance")
    local targetPage = CreatePage("Target")
    local worldPage = CreatePage("World")
    local bodyPage = CreatePage("Body")
    local settPage = CreatePage("Settings")
    CreatePage("Waypoints") CreatePage("Trolls") CreatePage("Advanced") CreatePage("Diagnostics") CreatePage("TestLab") CreatePage("Guide") -- (reached through State.Pages: no extra locals in this big function)

    -- NAVIGATION: 6 main categories in the sidebar; each one has its pages as pill tabs along the top.
    local CATS = {
        {"Combat",   {{"Aim", "Aim lock"}, {"Teams", "Teams"}, {"Visuals", "ESP & FOV"}, {"Trigger", "Trigger bot"}, {"Dodge", "Dodge"}}},
        {"Movement", {{"Movement", "Move"}, {"Body", "Body"}, {"Waypoints", "Waypoints"}}},
        {"Players",  {{"Players", "Player list"}, {"Target", "Show on a player"}}},
        {"World",    {{"World", "World"}}},
        {"Trolls",   {{"Trolls", "Trolls"}}},
        {"Tools",    {{"Favorites", "Favorites"}, {"Testing", "Testing"}, {"TestLab", "Test Lab"}, {"Guide", "Quick start"}}},
        {"Settings", {{"Settings", "Settings"}, {"Appearance", "Appearance"}, {"Advanced", "Advanced"}, {"Diagnostics", "Info"}}},
    }
    local PageCat = {}
    for ci, c in ipairs(CATS) do for _, sp in ipairs(c[2]) do PageCat[sp[1]] = ci end end
    State.Cats, State.PageCat, State.LastSub, State.SubPills = CATS, PageCat, {}, {}

    local subBar = Create("Frame", {Name = "SubTabs", Parent = content, Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0, 12, 0, 40), BackgroundTransparency = 1, Visible = false})
    Create("UIListLayout", {Parent = subBar, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})

    local SwitchTab
    local pillOrder = 0
    for _, c in ipairs(CATS) do
        for _, sp in ipairs(c[2]) do
            pillOrder += 1
            local pill = Create("TextButton", {Name = "Pill_" .. sp[1], LayoutOrder = pillOrder, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Config.Colors.Card, Text = sp[2], TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.GothamMedium, AutoButtonColor = false, Visible = false, Parent = subBar})
            Create("UIPadding", {Parent = pill, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})
            Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = pill})
            State.SubPills[sp[1]] = pill
            table.insert(State.Connections, pill.MouseButton1Click:Connect(function() SwitchTab(sp[1]) end))
        end
    end

    -- name = any page name ("Aim", "Teams", "Movement" ...): selects its category and shows that page.
    SwitchTab = function(name)
        local ci = PageCat[name] or 1
        local cat = CATS[ci]
        local multi = #cat[2] > 1
        State.CurrentTab, State.CurrentCat = name, ci
        State.LastSub[ci] = name
        pageTitle.Text = cat[1]
        subBar.Visible = multi
        for pname, pill in pairs(State.SubPills) do
            pill.Visible = (PageCat[pname] == ci)
            local on = (pname == name)
            pill.BackgroundColor3 = on and Config.Colors.Accent or Config.Colors.Card
            pill.TextColor3 = on and Config.Colors.Text or Config.Colors.TextDark
        end
        for k, v in pairs(State.Pages) do
            local show = (k == name and not State.Minimized)
            v.Visible = show
            if show then
                v.Position = UDim2.new(0, 8, 0, multi and 74 or 46)
                v.Size = UDim2.new(1, -16, 1, multi and -78 or -50)
            end
        end
        for cname, lbl in pairs(State.TabBtns) do
            local on = (cname == cat[1])
            lbl.TextColor3 = on and Config.Colors.Text or Config.Colors.TextDark
            State.TabUnderlines[cname].Visible = on
            Tween(State.TabBgs[cname], 0.15, {BackgroundTransparency = on and 0 or 1})
        end
    end

    local function CreateTabBtn(name, order)
        local btn = Create("TextButton", {Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Config.Colors.Header, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = sidebar})
        Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = btn})
        local bar = Create("Frame", {Size = UDim2.new(0, 3, 0, 18), Position = UDim2.new(0, 3, 0.5, -9), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, Visible = false, Parent = btn})
        Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = bar})
        local lbl = Create("TextLabel", {Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 16, 0, 0), BackgroundTransparency = 1, Text = name, TextColor3 = Config.Colors.TextDark, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn})
        State.TabBtns[name] = lbl
        State.TabUnderlines[name] = bar
        State.TabBgs[name] = btn
        table.insert(State.Connections, btn.MouseEnter:Connect(function() if CATS[State.CurrentCat or 1][1] ~= name then Tween(btn, 0.1, {BackgroundTransparency = 0.6}) end end))
        table.insert(State.Connections, btn.MouseLeave:Connect(function() if CATS[State.CurrentCat or 1][1] ~= name then Tween(btn, 0.1, {BackgroundTransparency = 1}) end end))
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function()
            local ci = 1
            for i, c in ipairs(CATS) do if c[1] == name then ci = i end end
            SwitchTab(State.LastSub[ci] or CATS[ci][2][1][1])
        end))
    end

    for i, c in ipairs(CATS) do CreateTabBtn(c[1], i) end
    -- Select a page RIGHT AWAY: whatever fails later, the window always shows a real page (never an empty box).
    safe("first page", SwitchTab, "Aim")

    safe("Search", function() -- (own scope: keeps this function under Luau's 200-locals limit)
    -- SMART SEARCH: remembers every control as it is built; typing in the title-bar box finds settings by name,
    -- by section/tab name, by nicknames ("aimbot", "wallhack", "hotkey"...) and by loose spelling, then jumps to it.
    State.SectionBodies = State.SectionBodies or {}
    State.Registry = {}
    for _, fname in ipairs({"CreateToggle", "CreateSlider", "CreateKeybind", "CreateOption", "CreateButton", "CreateDropdown", "CreateTextBox", "CreateSection"}) do
        local orig = UI[fname]
        local textArg = (fname == "CreateToggle") and 2 or 1 -- which extra argument holds the label
        UI[fname] = function(self, parent, ...)
            local before = #parent:GetChildren()
            local ret = orig(self, parent, ...)
            local label = select(textArg, ...)
            local inst = parent:GetChildren()[before + 1]
            if type(label) == "string" and inst then
                local full = label
                label = label:match("^(.-):%s") or label
                local ent = {kind = fname, inst = inst, label = label, body = (fname == "CreateSection") and ret or nil}
                -- remember how to move + apply a slider later (profile loading): its text key, range, default and callback
                if fname == "CreateSlider" and type(ret) == "table" and type(ret.Set) == "function" and select(7, ...) ~= true then
                    ent.slider = {text = full, set = ret.Set, min = select(2, ...), max = select(3, ...), def = select(4, ...), cb = select(5, ...)}
                end
                table.insert(State.Registry, ent)
            end
            return ret
        end
    end

    State.LoadSliders = function()
        local store = type(State.Store.sliders) == "table" and State.Store.sliders or {}
        for _, e in ipairs(State.Registry or {}) do
            local sl = e.slider
            if sl and e.inst and e.inst.Parent and type(sl.min) == "number" and type(sl.max) == "number" then
                local v, target = store[sl.text], nil
                if type(v) == "number" and v >= sl.min and v <= sl.max then target = math.floor(v)
                elseif type(sl.def) == "number" then target = math.clamp(math.floor(sl.def + 0.5), sl.min, sl.max) end
                if target then
                    pcall(sl.set, target)
                    if type(sl.cb) == "function" then State.SafeCall("slider " .. tostring(sl.text), sl.cb, target) end
                end
            end
        end
    end

    local ALIASES = {
        aimbot = "aim lock target", assist = "aim lock", lockon = "aim lock", wallhack = "esp chams boxes walls", esp = "esp chams boxes tracers",
        triggerbot = "trigger bot fire", autofire = "trigger bot", fov = "fov circle", crosshair = "fov crosshair circle",
        team = "team enemy teammate ignore marks", friends = "friends ignore", hotkey = "key keybind", bind = "keybind key", keys = "keybind",
        speed = "speed walk fly", walk = "walkspeed speed", jump = "jump power", fly = "fly", noclip = "noclip walls",
        color = "color colour", colour = "color colour", theme = "accent color appearance", save = "save settings reset",
        invisible = "invisibility hide ghost", ghost = "invisibility invisible", hide = "invisibility", gun = "dodge smart weapon trigger", scope = "zoom binoculars",
        compact = "compact layout", text = "text size accessibility", font = "text size", export = "backup export import", import = "backup export import", backup = "export import settings",
        setup = "setup assistant wizard", wizard = "setup assistant", shortcut = "keybind key", resize = "window size reset", opacity = "window opacity", scale = "ui scale",
        waypoint = "waypoints teleport save spot bookmark checkpoint", waypoints = "waypoint teleport tp save spot glide", bookmark = "waypoint save spot", checkpoint = "waypoint save spot", tp = "teleport waypoint", teleport = "waypoint tp glide teleport style", glide = "waypoint teleport glide speed", death = "death spot waypoint",
        dodge = "dodge projectile sidestep", evade = "dodge projectile", projectile = "dodge projectile bullets", reload = "reload hub", smooth = "smoothing", prediction = "lead predict",
    }
    ALIASES.safe = "safe noclip level anti void" ALIASES.void = "safe noclip anti void" ALIASES.wall = "safe noclip noclip wall walk" ALIASES.level = "safe noclip level safety"
    ALIASES.horse = "mount fly ride seat vehicle" ALIASES.mount = "mount fly ride horse seat vehicle" ALIASES.ride = "mount fly horse vehicle seat"
    ALIASES.vehicle = "mount fly vehicle seat ride" ALIASES.seat = "mount fly seat ride" ALIASES.horsefly = "mount fly horse"
    local searchBox = Create("TextBox", {Name = "Search", Parent = titleBar, Size = UDim2.new(1, -290, 0, 24), Position = UDim2.new(0, 132, 0.5, -13), BackgroundColor3 = Config.Colors.Card, Text = "", PlaceholderText = "Search settings...  (try: aimbot, esp, color, key)", PlaceholderColor3 = Config.Colors.TextDark, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.Gotham, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left})
    Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = searchBox})
    Create("UIPadding", {Parent = searchBox, PaddingLeft = UDim.new(0, 8)})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = searchBox})
    local panel = Create("ScrollingFrame", {Name = "SearchResults", Parent = main, Size = UDim2.new(0, 340, 0, 0), Position = UDim2.new(0, 132, 0, TB + 2), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 200})
    Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = panel})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = panel})
    Create("UIListLayout", {Parent = panel, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder})
    Create("UIPadding", {Parent = panel, PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)})

    local function resolve(e)
        if e.info then return e.info end
        local info = {secs = {}, section = ""}
        local node = e.inst.Parent
        while node do
            local sb = State.SectionBodies[node]
            if sb then
                info.secs[#info.secs + 1] = sb
                if info.section == "" then info.section = sb.title end
            end
            for k, v in pairs(State.Pages) do if v == node then info.page, info.pname = v, k end end
            if info.page then break end
            node = node.Parent
        end
        if info.pname then
            local ci = PageCat[info.pname]
            info.cat = CATS[ci][1]
            for _, sp in ipairs(CATS[ci][2]) do if sp[1] == info.pname then info.pageLabel = sp[2] end end
        end
        e.info = info
        return info
    end

    local function matchScore(e, tokens)
        local info = resolve(e)
        if not info.page then return 0 end
        local label = e.label:lower()
        local hay = label .. " " .. (info.section or ""):lower() .. " " .. (info.pageLabel or ""):lower() .. " " .. (info.cat or ""):lower()
        local total = 0
        if e.kind == "CreateSection" then total = total - 15 end
        for _, tk in ipairs(tokens) do
            local alts = {tk}
            local al = ALIASES[tk]
            if al then for w in al:gmatch("%S+") do alts[#alts + 1] = w end end
            local best = 0
            for i, w in ipairs(alts) do
                local pos = hay:find(w, 1, true)
                if pos then
                    local sc = (i == 1 and 100 or 40) - math.min(pos, 60) * 0.3
                    if label:find(w, 1, true) then sc = sc + 30 end
                    if sc > best then best = sc end
                elseif i == 1 and #w >= 3 then -- loose spelling: letters appear in order
                    local at = 1
                    for ch in w:gmatch(".") do
                        local f = hay:find(ch, at, true)
                        if not f then at = nil break end
                        at = f + 1
                    end
                    if at and best < 15 then best = 15 end
                end
            end
            if best == 0 then return 0 end
            if label:sub(1, #tk) == tk then best = best + 25 end -- label starts with what you typed
            total = total + best
        end
        return math.max(total, 1)
    end

    -- current value of a control (for the results list): ON/OFF for toggles, the number/word for sliders and options
    local function curVal(e)
        local inst = e.inst
        if not inst or not inst.Parent then return nil end
        if e.kind == "CreateToggle" then
            for _, c in ipairs(inst:GetChildren()) do
                if c:IsA("Frame") and c.Size.X.Offset == 38 then return (c.BackgroundColor3 == Config.Colors.Accent) and "ON" or "OFF" end
            end
        elseif e.kind == "CreateOption" or e.kind == "CreateSlider" then
            local n = 0
            for _, c in ipairs(inst:GetChildren()) do
                if c:IsA("TextLabel") then
                    n += 1
                    if n == 2 and c.Text ~= "" then return c.Text end
                end
            end
        end
        return nil
    end

    local function flash(inst)
        if not inst or not inst:IsA("GuiObject") then return end
        local old = inst.BackgroundColor3
        Tween(inst, 0.15, {BackgroundColor3 = Config.Colors.Accent})
        task.delay(0.5, function() if inst.Parent then Tween(inst, 0.4, {BackgroundColor3 = old}) end end)
        -- plus an accent outline that stays about 2.5 s, so the found control is easy to spot on a busy page
        local ring = Create("UIStroke", {Name = "JudoFind", Color = Config.Colors.Accent, Thickness = 2, Transparency = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inst})
        task.delay(1.6, function() if ring.Parent then Tween(ring, 0.9, {Transparency = 1}) end end)
        task.delay(2.6, function() if ring.Parent then ring:Destroy() end end)
    end

    -- SEARCH ACTIONS: typing "panic", "maximise", "reload"... offers the action itself as a result (Enter runs the top one,
    -- except the disruptive ones marked noEnter, which need a click).
    local ACT_LIST = {
        {"Panic: stop everything", "panic stop freeze emergency kill off", false, function() if State.PanicNow then State.PanicNow() else pcall(StopAll) end end},
        {"Play / stop waypoint route", "play route waypoint waypoints run path patrol loop stop", true, function() local w = State.Waypoints if w then w.RouteToggle() end end},
        {"Play / stop block script", "script blocks scratch macro loop automation play stop run hops hop string teleport", true, function() local w = State.Waypoints if w and w.BlockToggle then w.BlockToggle() end end},
        {"Hide the window", "hide close window", false, function() if State.SetVisible then State.SetVisible(false) end end},
        {"Maximise / restore the window", "maximise maximize restore fullscreen big window", false, function() if State.ToggleMax then State.ToggleMax() end end},
        {"Reset window size and position", "reset window size position center centre", false, function() if State.ResetWin then State.ResetWin() end end},
        {"Open the Test Lab", "test lab tests self selftest", false, function() SwitchTab("TestLab") end},
        {"Open the Quick start guide", "quick start guide help how tutorial learn", false, function() SwitchTab("Guide") end},
        {"Open the Info page", "info diagnostics log errors status", false, function() SwitchTab("Diagnostics") end},
        {"Reload the hub", "reload restart refresh hub", true, function() ReloadHub() end},
        {"Unload the hub (closes it completely)", "unload exit quit close hub remove", true, function() if env.JudoUnload then env.JudoUnload() end end},
    }
    local ACT = {}
    for i, a in ipairs(ACT_LIST) do ACT[i] = {kind = "Action", label = a[1], hay = (a[1] .. " " .. a[2]):lower(), noEnter = a[3], act = a[4]} end
    local function actScore(a, tokens)
        local total = 0
        for _, tk in ipairs(tokens) do
            if #tk < 2 then return 0 end
            local pos = a.hay:find(tk, 1, true)
            if not pos then return 0 end
            total = total + 90 - math.min(pos, 60) * 0.3
            if a.hay:sub(1, #tk) == tk then total = total + 25 end
        end
        return total + 70 -- actions rank above plain settings with the same word
    end
    local function hexOf(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
    local function esc(x) return (x:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
    -- label with the part you typed picked out in the accent colour (RichText)
    local function hl(text, tokens)
        local low = text:lower()
        for _, tk in ipairs(tokens) do
            local a, b = low:find(tk, 1, true)
            if a then return esc(text:sub(1, a - 1)) .. '<font color="' .. hexOf(Config.Colors.Accent) .. '"><b>' .. esc(text:sub(a, b)) .. "</b></font>" .. esc(text:sub(b + 1)) end
        end
        return esc(text)
    end

    local function goTo(e)
        if e.act then -- an action, not a setting
            searchBox.Text = ""
            panel.Visible = false
            State.SafeCall("search action", e.act)
            return
        end
        local info = resolve(e)
        if not info.page then return end
        searchBox.Text = ""
        panel.Visible = false
        SwitchTab(info.pname)
        for _, sc in ipairs(info.secs) do sc.setOpen(true) end
        if e.body and State.SectionBodies[e.body] then State.SectionBodies[e.body].setOpen(true) end
        task.spawn(function()
            RunService.Heartbeat:Wait()
            RunService.Heartbeat:Wait()
            local page = info.page
            local y = e.inst.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y
            local want = Vector2.new(0, math.max(0, y - 24))
            if State.Features.Appear.Anim then Tween(page, 0.3, {CanvasPosition = want}) else page.CanvasPosition = want end -- smooth scroll
            flash(e.inst)
        end)
    end

    State.Resolve, State.GoTo, State.SearchPanel = resolve, goTo, panel
    local lastResults, searchToken = {}, 0
    local lastRows, selIdx = {}, 1
    local function paintSel() -- highlight the row Enter would open; keep it inside the visible part of the list
        for i, r in ipairs(lastRows) do
            if r.Parent then r.BackgroundColor3 = (i == selIdx) and Config.Colors.Header or Config.Colors.Card end
        end
        local top, vh, cy = (selIdx - 1) * 38, panel.Size.Y.Offset, panel.CanvasPosition.Y
        if top < cy then cy = top elseif top + 46 > cy + vh then cy = top + 46 - vh end
        panel.CanvasPosition = Vector2.new(0, math.max(0, cy))
    end
    local function runSearch()
        for _, c in ipairs(panel:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
        local q = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if #q == 0 then panel.Visible = false lastResults = {} lastRows = {} return end
        local tokens = {}
        for w in q:gmatch("%S+") do tokens[#tokens + 1] = w end
        local scored = {}
        for _, e in ipairs(State.Registry) do
            if e.inst and e.inst.Parent then
                local sc = matchScore(e, tokens)
                if sc > 0 then scored[#scored + 1] = {e = e, s = sc} end
            end
        end
        for _, a in ipairs(ACT) do
            local sc = actScore(a, tokens)
            if sc > 0 then scored[#scored + 1] = {e = a, s = sc} end
        end
        table.sort(scored, function(a, b) return a.s > b.s end)
        lastResults, lastRows, selIdx = {}, {}, 1
        local n = math.min(#scored, 14)
        for i = 1, n do
            local e = scored[i].e
            lastResults[i] = e
            local isAct = e.kind == "Action"
            local info = (not isAct) and resolve(e) or nil
            local row = Create("TextButton", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Config.Colors.Card, Text = "", AutoButtonColor = true, ZIndex = 201, Parent = panel})
            Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = row})
            lastRows[i] = row
            local val = isAct and "RUN" or curVal(e)
            if val then Create("TextLabel", {Size = UDim2.new(0, 96, 0, 18), Position = UDim2.new(1, -104, 0, 2), BackgroundTransparency = 1, Text = val, TextColor3 = Config.Colors.Accent, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row}) end
            Create("TextLabel", {Size = UDim2.new(1, val and -112 or -10, 0, 18), Position = UDim2.new(0, 8, 0, 2), BackgroundTransparency = 1, Text = hl(e.label, tokens), RichText = true, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row})
            Create("TextLabel", {Size = UDim2.new(1, -10, 0, 14), Position = UDim2.new(0, 8, 0, 20), BackgroundTransparency = 1, Text = isAct and (e.noEnter and "Action  >  click to run" or "Action  >  Enter or click to run") or ((info.cat or "") .. "  >  " .. (info.pageLabel or "") .. ((info.section ~= "" and info.section ~= e.label) and ("  >  " .. info.section) or "")), TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row})
            row.MouseButton1Click:Connect(function() goTo(e) end)
        end
        if n == 0 then
            Create("TextLabel", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Nothing found - try another word", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, ZIndex = 202, Parent = panel})
            n = 1
        end
        panel.Size = UDim2.new(0, 340, 0, math.min(n, 8) * 38 + 8)
        panel.CanvasPosition = Vector2.new(0, 0)
        panel.Visible = true
        if #lastRows > 0 then paintSel() end
    end
    table.insert(State.Connections, searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        searchToken += 1
        local my = searchToken
        task.delay(0.1, function() if my == searchToken then runSearch() end end)
    end))
    table.insert(State.Connections, searchBox.FocusLost:Connect(function(enter)
        if enter then
            local pick = lastResults[selIdx] or lastResults[1]
            if pick and not pick.noEnter then goTo(pick) end
        end
    end))
    -- Up / Down choose a result while the search box has focus, Esc clears and leaves it
    table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input)
        if not State.Active or #lastResults == 0 or not panel.Visible or not searchBox:IsFocused() then return end
        local kc = input.KeyCode
        if kc == Enum.KeyCode.Down then selIdx = selIdx % #lastResults + 1 paintSel()
        elseif kc == Enum.KeyCode.Up then selIdx = (selIdx - 2) % #lastResults + 1 paintSel()
        elseif kc == Enum.KeyCode.Escape then searchBox.Text = "" searchBox:ReleaseFocus() end
    end))
    State.SearchBox = searchBox
    end) -- search scope


    -- PLAYERS / MOVEMENT / TARGET / WORLD / BODY tools: one protected block (own scope = fewer BuildUI locals; an error here can't stop the later tabs)
    safe("Players, Movement and troll tools", function()
    -- PLAYERS PAGE: fling toggle + one row per player with TP and Fling buttons
    UI:CreateToggle(playerPage, "Fling", "Fling (Touch)", State.Features.Fling.Enabled, function(v) Features:ToggleFling(v) end)
    UI:CreateKeybind(playerPage, "Fling Bind", State.Features.Fling.Key, function(k) State.Features.Fling.Key = k end)
    local playerList = Create("Frame", {Parent = playerPage, Size = UDim2.new(1, -10, 0, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y})
    Create("UIListLayout", {Parent = playerList, Padding = UDim.new(0, 5)})

    -- Tone() (part 1) records one entry per coloured button, so every player-list rebuild used to grow State.ToneList forever.
    State.PruneTones = function()
        local seen, out = {}, {}
        for _, t in ipairs(State.ToneList or {}) do
            local key = tostring(t[1]) .. "|" .. tostring(t[2])
            if not seen[key] then seen[key] = true out[#out + 1] = t end
        end
        State.ToneList = out
    end
    local function UpdatePlayerList()
        if not State.Active then return end
        for _, v in pairs(playerList:GetChildren()) do if v:IsA("Frame") then v:Destroy() end end
        for _, p in pairs(Players:GetPlayers()) do
            if p == Players.LocalPlayer or not p.Parent then continue end
            local row = Create("Frame", {Parent = playerList, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0})
            Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = row})
            Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = row})
            Create("TextLabel", {Parent = row, Size = UDim2.new(1, -190, 0, 20), Position = UDim2.new(0, 12, 0, 6), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
            Create("TextLabel", {Parent = row, Size = UDim2.new(1, -190, 0, 16), Position = UDim2.new(0, 12, 0, 25), BackgroundTransparency = 1, Text = "@" .. p.Name, TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
            local PURPLE, ORANGE = Color3.fromRGB(167, 100, 200), Color3.fromRGB(230, 140, 50)
            local jg = SmallButton(row, "Juggle", PURPLE, -176, 58)
            local tp = SmallButton(row, "TP", Config.Colors.Accent, -112, 48)
            local fl = SmallButton(row, "Fling", Config.Colors.Danger, -58, 50)
            -- These die with the row when the list rebuilds, so they don't need to go in State.Connections.
            tp.MouseButton1Click:Connect(function() TeleportTo(p) end)
            fl.MouseButton1Click:Connect(function() FlingPlayer(p) end)
            jg.MouseButton1Click:Connect(function()
                local on = ToggleJuggle(p)
                jg.Text = on and "Stop" or "Juggle"
                jg.BackgroundColor3 = Tone(on and ORANGE or PURPLE)
            end)
        end
        pcall(State.PruneTones)
    end
    -- Deferred: during PlayerRemoving the leaving player is still in GetPlayers().
    table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.defer(UpdatePlayerList) end))
    table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.defer(UpdatePlayerList) end))
    UpdatePlayerList()

    -- Features use ":" methods, so wrap them (passing Features.ToggleFly directly would shift the arguments).
    local lpId = Players.LocalPlayer
    local ownGame = (game.PlaceId == 76267176182227) -- SKINWALKER HUNT (your test game)
    UI:CreateInfo(movePage, "THIS client: " .. lpId.DisplayName .. " (@" .. lpId.Name .. ")\nPlace " .. tostring(game.PlaceId) .. (ownGame and "   [YOUR GAME - ok to troll]" or "   [!! NOT your test game !!]"))
    local freecamBtnM = UI:CreateButton(movePage, "Freecam: OFF  (watch chaos - hold RMB to look)", Color3.fromRGB(80, 90, 115))
    table.insert(State.Connections, freecamBtnM.MouseButton1Click:Connect(function()
        SetFreecam(not State.Features.Freecam.Enabled)
        freecamBtnM.Text = State.Features.Freecam.Enabled and "Freecam: ON  (WASD+Q/E move, hold RMB look)" or "Freecam: OFF  (watch chaos - hold RMB to look)"
    end))
    UI:CreateToggle(movePage, "Fly", "Fly", State.Features.Fly.Enabled, function(v) Features:ToggleFly(v) end)
    UI:CreateKeybind(movePage, "Fly Bind", State.Features.Fly.Key, function(k) State.Features.Fly.Key = k end)
    UI:CreateSlider(movePage, "Fly Speed", 10, 300, State.Features.Fly.Speed, function(v) State.Features.Fly.Speed = v end)
    UI:CreateToggle(movePage, "Noclip", "Noclip", State.Features.Noclip.Enabled, function(v) Features:ToggleNoclip(v) end)
    UI:CreateKeybind(movePage, "Noclip Bind", State.Features.Noclip.Key, function(k) State.Features.Noclip.Key = k end)
    safe("Safe noclip toggle", function() -- SAFE NOCLIP: engine = Features:ToggleSafeNoclip / State.SafeNoclipAPI in part 3; settings + levels are in the Safe noclip section below
        local SX = State.Features.SafeNoclip
        if type(SX) ~= "table" or not Features.ToggleSafeNoclip then return end
        UI:CreateToggle(movePage, "SafeNoclip", "Safe noclip  (noclip safe: stays on the floor, anti-void wall walk)", SX.On, function(v) Features:ToggleSafeNoclip(v) end)
        local ping = UI:CreateInfo(movePage, "Safety ping: off")
        UI:CreateInfo(movePage, "Safe noclip = noclip that checks the ground every frame and puts you back if you would fall out of the map. Other players SEE you walk through walls, and every safety return is a real teleport they see too; the game may still kill or kick you for illegal movement, so safe means safe against falling out of the map, not undetectable. Level and thresholds: Safe noclip section below.")
        task.spawn(function()
            while State.Active and ping.Parent do
                pcall(function() ping.Text = "Safety ping: " .. (SX.On and tostring(SX.Status) or (State.SafeNoclipAPI.LevelTag() .. " | off")) end)
                task.wait(0.3)
            end
        end)
    end)
    UI:CreateToggle(movePage, "WalkSpeed", "WalkSpeed", State.Features.WalkSpeed.Enabled, function(v) Features:ToggleWalkSpeed(v) end)
    UI:CreateSlider(movePage, "Speed Value", 16, 200, State.Features.WalkSpeed.Value, function(v) State.Features.WalkSpeed.Value = v if State.Features.WalkSpeed.Enabled then Features:ToggleWalkSpeed(true) end end)
    UI:CreateToggle(movePage, "JumpPower", "Jump Power", State.Features.JumpPower.Enabled, function(v) Features:ToggleJumpPower(v) end)
    UI:CreateSlider(movePage, "Jump Value", 50, 300, State.Features.JumpPower.Value, function(v) State.Features.JumpPower.Value = v if State.Features.JumpPower.Enabled then Features:ToggleJumpPower(true) end end)
    UI:CreateToggle(movePage, "InfJump", "Infinite Jump", State.Features.InfJump.Enabled, function(v) State.Features.InfJump.Enabled = v SyncToggle("InfJump", v) end)
    safe("Mount fly toggle", function() -- MOUNT FLY (horse fly): engine = State.Mount / Features:ToggleMountFly in part 3
        local MFt, Mnt = State.Features.MountFly, State.Mount
        if type(MFt) ~= "table" or type(Mnt) ~= "table" or not Features.ToggleMountFly then return end
        UI:CreateToggle(movePage, "MountFly", "Mount fly (fly a horse / seat / vehicle you are riding)", MFt.On, function(v) Features:ToggleMountFly(v) end)
        local info = UI:CreateInfo(movePage, "Mounted on: -")
        local own = UI:CreateInfo(movePage, "WASD / joystick + Space up, Shift down (jump is blocked while it flies; turn it off to dismount). Teleports and waypoint glides take your mount with you while 'Move mount with me' is on.")
        task.spawn(function()
            while State.Active and info.Parent do
                pcall(function()
                    info.Text = Mnt.Info() .. "   |   Mount fly: " .. tostring(MFt.Status)
                    own.Text = "Network ownership: " .. Mnt.Owner() .. ". The mount only moves for other players if YOUR client owns it; a server-controlled one can snap back."
                end)
                task.wait(0.5)
            end
        end)
    end)

    -- TROLL PAGES (your own game + friends): split into Target (effects on another player), World
    -- (grab/throw map objects), and Body (your own character). Each gets its own intro, a collapse-all,
    -- and a STOP-ALL panic button. Freecam is on the Movement tab.
    local function trollPageHeader(page, intro)
        UI:CreateInfo(page, intro)
        local allOpen = true
        local collapseBtn = UI:CreateButton(page, "Collapse all sections", Config.Colors.Secondary)
        table.insert(State.Connections, collapseBtn.MouseButton1Click:Connect(function()
            allOpen = not allOpen
            for _, s in ipairs(State.Sections) do if s.parent == page then s.setOpen(allOpen) end end
            collapseBtn.Text = allOpen and "Collapse all sections" or "Expand all sections"
        end))
        local panicBtn = UI:CreateButton(page, "STOP ALL troll loops  (panic)", Config.Colors.Danger)
        table.insert(State.Connections, panicBtn.MouseButton1Click:Connect(function()
            if State.PanicNow then State.PanicNow() else StopAll() if State.FunStopAll then pcall(State.FunStopAll) end end
        end))
    end
    trollPageHeader(targetPage, "TARGET a player. Everything here is visible to everyone. Tap a section header to expand/collapse.")
    trollPageHeader(worldPage, "WORLD objects - grab & throw the map's loose parts and vehicles. Tap a section header to expand/collapse.")
    trollPageHeader(bodyPage, "YOUR BODY - possess or scatter your own character. Tap a section header to expand/collapse.")

    -- VISUAL COMBO (everyone sees it): pick a target, then whirlwind -> fling barrage -> juggle-pin,
    -- all from your OWN body + contact flings, so it replicates. Open by default.
    local secCombo = UI:CreateSection(targetPage, "Visual combo  -  full show on a player", true)
    UI:CreateInfo(secCombo, "Pick a target, then FULL COMBO: your body whirlwinds around them, flings them, then juggle-pins them so they can't land. Built from your own body + flings, so EVERYONE sees it. No target picked = nearest player.")
    local comboTargetLabel = UI:CreateInfo(secCombo, "target: nearest player")
    local comboDrop = UI:CreateDropdown(secCombo, "pick target player", function(name)
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer and (pl.DisplayName .. " (@" .. pl.Name .. ")") == name then
                State.Features.VisualCombo.Target = pl
                comboTargetLabel.Text = "target: " .. pl.Name
                return
            end
        end
    end)
    local function refreshComboTargets()
        local items = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer then table.insert(items, pl.DisplayName .. " (@" .. pl.Name .. ")") end
        end
        comboDrop:SetItems(items)
    end
    refreshComboTargets()
    table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.defer(refreshComboTargets) end))
    table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.defer(refreshComboTargets) end))
    local comboRefresh = UI:CreateButton(secCombo, "Refresh target list", Config.Colors.Secondary)
    table.insert(State.Connections, comboRefresh.MouseButton1Click:Connect(refreshComboTargets))
    local comboBtn = UI:CreateButton(secCombo, "FULL COMBO on target", Color3.fromRGB(150, 30, 160))
    table.insert(State.Connections, comboBtn.MouseButton1Click:Connect(function()
        local on = ToggleVisualCombo()
        comboBtn.Text = on and "COMBO RUNNING (click to cancel)" or "FULL COMBO on target"
        if on then
            task.spawn(function()
                while State.Active and State.Features.VisualCombo.Running do RunService.Heartbeat:Wait() end
                comboBtn.Text = "FULL COMBO on target"
            end)
        end
    end))

    -- VOICE REACTOR: react when another player talks in voice chat. Collapsed by default.
    local secVoice = UI:CreateSection(targetPage, "Voice reactor  -  react when someone talks", false)
    UI:CreateInfo(secVoice, "When another player TALKS in voice chat, you TP to them, run a lap around them, then emote. Needs the game to have voice chat on (Audio API) - if there's no mic input it'll say so. Raise the threshold if it triggers on background noise, lower it if it never fires.")
    local voiceStatus = UI:CreateInfo(secVoice, "off")
    State.Features.Voice.StatusLabel = voiceStatus
    local voiceBtn = UI:CreateButton(secVoice, "Voice reactor: OFF", Color3.fromRGB(40, 120, 110))
    table.insert(State.Connections, voiceBtn.MouseButton1Click:Connect(function()
        local on = ToggleVoiceReact()
        voiceBtn.Text = on and "Voice reactor: ON" or "Voice reactor: OFF"
        if not on and voiceStatus then voiceStatus.Text = "off" end
    end))
    UI:CreateSlider(secVoice, "Talk threshold (x100)", 1, 30, 5, function(v) State.Features.Voice.Threshold = v / 100 end)

    -- REANIMATION (headline feature): die, then puppet your body parts. Open by default.
    local secReanim = UI:CreateSection(bodyPage, "Possessed body", true)
    UI:CreateInfo(secReanim, "Stay alive but limp, then your body swarms the nearest player. You keep ownership, so everyone sees it.")
    local possessBtn = UI:CreateButton(secReanim, "Possessed body: OFF", Color3.fromRGB(190, 30, 60))
    table.insert(State.Connections, possessBtn.MouseButton1Click:Connect(function()
        local on = TogglePossess()
        possessBtn.Text = on and "Possessed body: ON" or "Possessed body: OFF"
    end))

    -- TELEKINESIS (grab loose map objects - works in ANY server, friends see it). Collapsed by default.
    local secTele = UI:CreateSection(worldPage, "Telekinesis  -  grab & throw map objects", false)
    UI:CreateInfo(secTele, "Grabs loose unanchored objects near you (yours by proximity, friends see it).\nOrbit = swirl around you | Vortex = tornado | Shield = debris sphere | Cannon = fire at your mouse | Attack = swarm nearest.")
    local teleBtn = UI:CreateButton(secTele, "Telekinesis: OFF", Color3.fromRGB(60, 150, 140))
    table.insert(State.Connections, teleBtn.MouseButton1Click:Connect(function()
        local on = ToggleTelekinesis()
        teleBtn.Text = on and "Telekinesis: ON" or "Telekinesis: OFF"
    end))
    local TK_MODES = {"orbit", "vortex", "shield", "cannon", "attack", "hold"}
    local TK_LABELS = {orbit = "Orbit", vortex = "Vortex (tornado)", shield = "Shield (sphere)", cannon = "Cannon (aim w/ mouse)", attack = "Attack nearest", hold = "Hold (follows your mouse)"}
    local teleModeBtn = UI:CreateButton(secTele, "TK mode: Orbit", Color3.fromRGB(40, 120, 150))
    table.insert(State.Connections, teleModeBtn.MouseButton1Click:Connect(function()
        local T = State.Features.Telekinesis
        local idx = 1
        for i, m in ipairs(TK_MODES) do if m == T.Mode then idx = i break end end
        T.Mode = TK_MODES[(idx % #TK_MODES) + 1]
        teleModeBtn.Text = "TK mode: " .. (TK_LABELS[T.Mode] or T.Mode)
    end))
    local teleOwnBtn = UI:CreateButton(secTele, "Replicated only (others see): OFF", Color3.fromRGB(70, 80, 90))
    table.insert(State.Connections, teleOwnBtn.MouseButton1Click:Connect(function()
        local T = State.Features.Telekinesis
        T.OwnedOnly = not T.OwnedOnly
        teleOwnBtn.Text = T.OwnedOnly and "Replicated only (others see): ON" or "Replicated only (others see): OFF"
    end))
    State.Features.Telekinesis.StatusLabel = UI:CreateInfo(secTele, "turn Telekinesis ON to see: nearby / grabbed / owned counts")
    local wordBox = UI:CreateTextBox(secTele, "word to spell (A-Z 0-9)")
    local spellBtn = UI:CreateButton(secTele, "Spell word with objects", Color3.fromRGB(150, 110, 60))
    table.insert(State.Connections, spellBtn.MouseButton1Click:Connect(function()
        local T = State.Features.Telekinesis
        local w = wordBox.Text
        if not w or #w == 0 then Notify("Type a word first") return end
        if not T.On then ToggleTelekinesis() teleBtn.Text = "Telekinesis: ON" end
        T.WordPoints = BuildWordPoints(w)
        T.Mode = "word"
        teleModeBtn.Text = "TK mode: Word (" .. w:upper() .. ")"
        Notify("Spelling: " .. w:upper() .. " - fly in front to read it")
    end))
    local teleReturnBtn = UI:CreateButton(secTele, "Return objects (undo the mess)", Color3.fromRGB(90, 90, 110))
    table.insert(State.Connections, teleReturnBtn.MouseButton1Click:Connect(function()
        local T = State.Features.Telekinesis
        if T.On then T.Mode = "return" teleModeBtn.Text = "TK mode: Returning..." Notify("Flying objects back home...") else Notify("Telekinesis isn't on") end
    end))
    UI:CreateSlider(secTele, "TK reach", 20, 200, 75, function(v) State.Features.Telekinesis.Reach = v end)
    UI:CreateSlider(secTele, "TK max objects", 5, 100, 40, function(v) State.Features.Telekinesis.Max = v end)

    -- VEHICLE STEAL (grab & yeet cars - works when the car is unowned/empty). Collapsed by default.
    local secVeh = UI:CreateSection(worldPage, "Vehicle steal  -  grab & yeet cars", false)
    UI:CreateInfo(secVeh, "Locks the nearest unoccupied Seat/car within 150 studs. If it's unowned (empty, not game-locked) it becomes yours - Carry it off or Yeet it at the nearest player, and everyone sees it. Occupied cars stay theirs.")
    local vehBtn = UI:CreateButton(secVeh, "Steal nearest vehicle: OFF", Color3.fromRGB(150, 90, 40))
    table.insert(State.Connections, vehBtn.MouseButton1Click:Connect(function()
        local on = ToggleVehicleSteal()
        vehBtn.Text = on and "Steal nearest vehicle: ON" or "Steal nearest vehicle: OFF"
    end))
    local vehModeBtn = UI:CreateButton(secVeh, "Veh mode: Carry", Color3.fromRGB(120, 80, 50))
    table.insert(State.Connections, vehModeBtn.MouseButton1Click:Connect(function()
        State.Features.Vehicle.Mode = (State.Features.Vehicle.Mode == "carry") and "yeet" or "carry"
        vehModeBtn.Text = "Veh mode: " .. (State.Features.Vehicle.Mode == "carry" and "Carry" or "Yeet at nearest")
    end))
    local vehLaunchBtn = UI:CreateButton(secVeh, "Launch vehicle (skyward)", Color3.fromRGB(180, 70, 40))
    table.insert(State.Connections, vehLaunchBtn.MouseButton1Click:Connect(function() LaunchVehicle() end))

    -- FLING & PIN (crowd control). Collapsed by default.
    local secFling = UI:CreateSection(targetPage, "Fling & Pin", false)
    local flingAllBtn = UI:CreateButton(secFling, "Fling ALL players", Color3.fromRGB(200, 50, 50))
    table.insert(State.Connections, flingAllBtn.MouseButton1Click:Connect(function()
        FlingAll()
        local Tr = State.Features.Troll
        flingAllBtn.Text = Tr.FlingAllOn and 'Fling ALL: running (click to cancel)' or 'Fling ALL players'
        if Tr.FlingAllOn then
            task.spawn(function()
                while State.Active and Tr.FlingAllOn do task.wait(0.3) end
                flingAllBtn.Text = 'Fling ALL players'
            end)
        end
    end))
    UI:CreateInfo(secFling, "Pin nearest: trap the closest player (auto-juggle). Press again to release.")
    local pinBtn = UI:CreateButton(secFling, "Pin nearest (trap)", Color3.fromRGB(60, 110, 160))
    table.insert(State.Connections, pinBtn.MouseButton1Click:Connect(function()
        local on = TogglePinNearest()
        pinBtn.Text = on and "Release (pinned)" or "Pin nearest (trap)"
    end))

    -- LIMBS (rip your parts off + throw them). Collapsed by default.
    local secLimbs = UI:CreateSection(bodyPage, "Limbs  -  scatter / rain / missiles", false)
    UI:CreateInfo(secLimbs, "Scatter: rip your limbs off across the map. Rain/missiles: hurl your parts at the nearest player.")
    local scatterBtn = UI:CreateButton(secLimbs, "Limb scatter", Color3.fromRGB(120, 60, 120))
    table.insert(State.Connections, scatterBtn.MouseButton1Click:Connect(function() ScatterLimbs() end))
    local reassembleBtn = UI:CreateButton(secLimbs, "Reassemble (respawn)")
    table.insert(State.Connections, reassembleBtn.MouseButton1Click:Connect(function() Reassemble() end))
    local rainBtn = UI:CreateButton(secLimbs, "Limb rain: OFF", Color3.fromRGB(150, 40, 90))
    table.insert(State.Connections, rainBtn.MouseButton1Click:Connect(function()
        local on = ToggleLimbRain()
        rainBtn.Text = on and "Limb rain: ON (nearest)" or "Limb rain: OFF"
    end))
    local missileBtn = UI:CreateButton(secLimbs, "Limb missiles (at nearest)", Color3.fromRGB(180, 70, 40))
    table.insert(State.Connections, missileBtn.MouseButton1Click:Connect(function() LimbMissiles() end))
    end) -- players / movement / troll tools

    safe("Aim tab", function() -- aim tab scope (keeps the builder under Luau's 200-locals limit)
    -- AIM LOCK 2.0: auto-targets enemies only (team check), FOV circle, wall check, smoothing, prediction.
    UI:CreateInfo(aimPage, "AIM LOCK  -  on/off, presets, who it targets and how it moves. Teams, ESP & FOV and the trigger bot are the other tabs along the top. Everything is saved.")
    local secLock = UI:CreateSection(aimPage, "Lock  -  on / off & status", true)
    local secPresets = UI:CreateSection(aimPage, "Presets  -  one-click setups", true)
    local secTargeting = UI:CreateSection(aimPage, "Targeting  -  who it picks", true)
    local secFeel = UI:CreateSection(aimPage, "Feel  -  smoothing, lead, camera", true)
    local secSmart = UI:CreateSection(aimPage, "Smart scoring  -  what matters most", false)
    local secTeam = UI:CreateSection(teamPage, "Detection & marks  -  who is on your side", true)
    local secPin = UI:CreateSection(teamPage, "Pin  -  force one player", false)
    UI:CreateInfo(secLock, "Picks the best ENEMY for you (your team is ignored), turns your character to face them (everyone sees that) and locks your camera. Ring, FOV circle and distance are only on your screen. Your settings are saved and survive reloads.")
    local L0 = State.Features.LockOn

    -- Saved settings (survive F6 reloads / re-injecting). Silent if the executor has no file functions.
    local LOCK_FILE = "judo-aimlock.json"
    local LOCK_KEYS = {"IgnoreTeam", "IgnoreFriends", "Mode", "Part", "Wall", "Sticky", "ZoomOnly", "Hold", "Cam", "Face", "Fov", "Smooth", "Predict", "BulletSpeed", "ZoomFov", "WCenter", "WDist", "WHealth", "WThreat", "PingComp", "Scan360", "Range", "UnknownTeam", "Learn", "Squad"}
    pcall(function()
        if readfile then
            local data = game:GetService("HttpService"):JSONDecode(readfile(LOCK_FILE))
            for _, k in ipairs(LOCK_KEYS) do if data[k] ~= nil and type(data[k]) == type(L0[k]) then L0[k] = data[k] end end -- same type only (a text Smooth would error later)
            if type(data.NextKey) == "string" and data.NextKey ~= "Z" and Enum.KeyCode[data.NextKey] then L0.NextKey = Enum.KeyCode[data.NextKey] end
            if type(data.Marks) == "table" then for _, id in ipairs(data.Marks) do L0.TeamMarks[id] = true end end
            if type(data.EMarks) == "table" then for _, id in ipairs(data.EMarks) do L0.EnemyMarks[id] = true end end
        end
    end)
    local saveToken = 0
    local function LockSave()
        saveToken += 1
        local my = saveToken
        task.delay(0.8, function()
            if my ~= saveToken or not writefile then return end
            pcall(function()
                local data = {NextKey = L0.NextKey.Name, Marks = {}, EMarks = {}}
                for _, k in ipairs(LOCK_KEYS) do data[k] = L0[k] end
                for id in pairs(L0.TeamMarks) do table.insert(data.Marks, id) end
                for id in pairs(L0.EnemyMarks) do table.insert(data.EMarks, id) end
                writefile(LOCK_FILE, game:GetService("HttpService"):JSONEncode(data))
            end)
        end)
    end

    if not ({Smart = 1, Crosshair = 1, Distance = 1, Health = 1})[L0.Mode] then L0.Mode = "Smart" end
    if not ({Auto = 1, Head = 1, Torso = 1})[L0.Part] then L0.Part = "Auto" end
    State.AimSaveNow = function()
        if not writefile then return end
        pcall(function()
            local data = {NextKey = L0.NextKey.Name, Marks = {}, EMarks = {}}
            for _, k in ipairs(LOCK_KEYS) do data[k] = L0[k] end
            for id in pairs(L0.TeamMarks) do table.insert(data.Marks, id) end
            for id in pairs(L0.EnemyMarks) do table.insert(data.EMarks, id) end
            writefile(LOCK_FILE, game:GetService("HttpService"):JSONEncode(data))
        end)
    end
    L0.Info = UI:CreateInfo(secLock, "off")
    local espBtn = UI:CreateButton(secLock, "Show TEAM / ENEMY tags on players: OFF", Color3.fromRGB(40, 140, 110))
    table.insert(State.Connections, espBtn.MouseButton1Click:Connect(function()
        espBtn.Text = "Show TEAM / ENEMY tags on players: " .. (ToggleLockEsp() and "ON" or "OFF")
    end))
    local lockBtn = UI:CreateButton(secLock, "Aim lock: OFF", Color3.fromRGB(190, 40, 60))
    table.insert(State.Connections, lockBtn.MouseButton1Click:Connect(function()
        local on = ToggleLockOn()
        lockBtn.Text = on and "Aim lock: ON (click to release)" or "Aim lock: OFF"
        if on then
            task.spawn(function()
                while State.Active and State.Features.LockOn.On do RunService.Heartbeat:Wait() end
                lockBtn.Text = "Aim lock: OFF"
                if L0.Info then L0.Info.Text = "off" end
            end)
        end
    end))
    local syncList = {} -- functions that refresh a control after a preset changes the settings
    local function onoff(v) return v and "ON" or "OFF" end
    local function cycleBtn(textFn, onClick, sec)
        local b
        b = UI:CreateOption(sec or secLock, textFn(), function() onClick() b.Text = textFn() LockSave() end)
        syncList[#syncList + 1] = function() b.Text = textFn() end
        return b
    end
    local AIM_FMT = {
        Smooth = function(v) return v >= 100 and "snap" or (v .. "%") end,
        Predict = function(v) return (v / 100) .. " s" end,
        BulletSpeed = function(v) return v == 0 and "off" or (v .. " st/s") end,
        Range = function(v) return v .. " studs" end,
        Fov = function(v) return v .. " px" end,
        ZoomFov = function(v) return v .. " deg" end,
        WCenter = function(v) return (v / 10) .. "x" end, WDist = function(v) return (v / 10) .. "x" end,
        WHealth = function(v) return (v / 10) .. "x" end, WThreat = function(v) return (v / 10) .. "x" end,
    }
    local function aimSlider(sec, text, min, max, key, scale)
        local function cur() return math.clamp(math.floor(L0[key] * scale + 0.5), min, max) end
        local sl = UI:CreateSlider(sec, text, min, max, cur(), function(v) L0[key] = v / scale LockSave() end, AIM_FMT[key], true)
        syncList[#syncList + 1] = function() sl.Set(cur()) end
    end
    cycleBtn(function() return "360 scan (find enemies all around you): " .. onoff(L0.Scan360) end, function() L0.Scan360 = not L0.Scan360 end, secTargeting)
    aimSlider(secTargeting, "360 scan range (studs)", 20, 1000, "Range", 1)
    cycleBtn(function() return "Ignore my team: " .. onoff(L0.IgnoreTeam) end, function() L0.IgnoreTeam = not L0.IgnoreTeam end, secTargeting)
    cycleBtn(function() return "Ignore Roblox friends: " .. onoff(L0.IgnoreFriends) end, function() L0.IgnoreFriends = not L0.IgnoreFriends end, secTargeting)
    local modeNames = {Smart = "SMART (weighted score)", Crosshair = "Crosshair (closest to center)", Distance = "Distance (nearest to me)", Health = "Lowest health"}
    cycleBtn(function() return "Target by: " .. modeNames[L0.Mode] end, function() L0.Mode = ({Smart = "Crosshair", Crosshair = "Distance", Distance = "Health", Health = "Smart"})[L0.Mode] or "Smart" end, secTargeting)
    cycleBtn(function() return "Aim at: " .. (L0.Part == "Auto" and "Auto (head/torso)" or L0.Part) end, function() L0.Part = ({Auto = "Head", Head = "Torso", Torso = "Auto"})[L0.Part] or "Auto" end, secTargeting)
    cycleBtn(function() return "Wall check (only visible targets): " .. onoff(L0.Wall) end, function() L0.Wall = not L0.Wall end, secTargeting)
    cycleBtn(function() return "Sticky lock (keep target): " .. onoff(L0.Sticky) end, function() L0.Sticky = not L0.Sticky end, secTargeting)
    cycleBtn(function() return "Only while zoomed in (binoculars/scope): " .. onoff(L0.ZoomOnly) end, function() L0.ZoomOnly = not L0.ZoomOnly end, secTargeting)
    cycleBtn(function() return "Hold right mouse to lock: " .. onoff(L0.Hold) end, function() L0.Hold = not L0.Hold end, secTargeting)
    cycleBtn(function() return "Camera lock: " .. onoff(L0.Cam) end, function() L0.Cam = not L0.Cam end, secFeel)
    cycleBtn(function() return "Turn my character to face them: " .. onoff(L0.Face) end, function() L0.Face = not L0.Face end, secFeel)
    UI:CreateInfo(secSmart, "SMART mode scores every enemy: closeness to your crosshair, distance, how hurt they are, and how threatening they are to YOU (facing you / running at you). Lowest score wins. Tune what matters:")
    aimSlider(secSmart, "Smart: prefer near my crosshair", 0, 20, "WCenter", 10)
    aimSlider(secSmart, "Smart: prefer close to me", 0, 20, "WDist", 10)
    aimSlider(secSmart, "Smart: prefer low health", 0, 20, "WHealth", 10)
    aimSlider(secSmart, "Smart: prefer threats to me", 0, 20, "WThreat", 10)
    cycleBtn(function() return "Ping compensation for lead: " .. onoff(L0.PingComp) end, function() L0.PingComp = not L0.PingComp end, secFeel)
    aimSlider(secTargeting, "FOV circle size (pixels)", 50, 900, "Fov", 1)
    aimSlider(secFeel, "Smoothing (100 = instant snap)", 2, 100, "Smooth", 100)
    aimSlider(secFeel, "Lead / prediction (seconds)", 0, 60, "Predict", 100)
    aimSlider(secFeel, "Bullet speed for lead (studs/s, 0 = off)", 0, 2000, "BulletSpeed", 1)
    aimSlider(secTargeting, "Zoomed-in means camera FOV below", 10, 69, "ZoomFov", 1)
    UI:CreateKeybind(secTargeting, "Skip current target", L0.NextKey, function(k) L0.NextKey = k LockSave() end)

    -- Team tools: the engine reads every team signal it can find; these let you see and override it.
    local myTeamLabel = UI:CreateInfo(secTeam, "")
    local markLabel = UI:CreateInfo(secTeam, "")
    local function markedNames(tbl)
        local n = {}
        for _, pl in ipairs(Players:GetPlayers()) do if tbl[pl.UserId] then n[#n + 1] = pl.Name end end
        return #n > 0 and table.concat(n, ", ") or "nobody"
    end
    local function refreshTeamInfo()
        LockTeamCache.At = 0 -- force a fresh read
        LockTeamRefresh()
        -- Which signal is doing the work? Count the reasons the engine gave (without the value part).
        local counts, best, bestN = {}, nil, 0
        for _, r in pairs(LockTeamCache.Res) do
            if r.why then
                local name = r.why:match("^(.-):") or r.why
                counts[name] = (counts[name] or 0) + 1
                if counts[name] > bestN then best, bestN = name, counts[name] end
            end
        end
        myTeamLabel.Text = best and ("team detection: using '" .. best .. "' (" .. bestN .. " players read)") or "team detection: no team info found in this game - use the marks below"
        markLabel.Text = "teammates: " .. markedNames(L0.TeamMarks) .. "  |  enemies: " .. markedNames(L0.EnemyMarks)
    end
    cycleBtn(function() return "Players with no team info count as: " .. (L0.UnknownTeam == "team" and "TEAMMATES" or "ENEMIES") end, function() L0.UnknownTeam = (L0.UnknownTeam == "team") and "enemy" or "team" end, secTeam)
    cycleBtn(function() return "Learn enemies from who hurts me: " .. onoff(L0.Learn) end, function() L0.Learn = not L0.Learn end, secTeam)

    cycleBtn(function() return "Squad detection (players who stay near me = team): " .. onoff(L0.Squad) end, function() L0.Squad = not L0.Squad end, secTeam)
    task.spawn(function()
        while State.Active do
            task.wait(1)
            local _, hrp = GetChar()
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer then
                    local c = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
                    local near = hrp and c and (c.Position - hrp.Position).Magnitude <= 40
                    local v = L0.Near[pl.UserId] or 0
                    L0.Near[pl.UserId] = near and math.min(v + 1, 60) or math.max(v - 0.5, 0)
                end
            end
        end
    end)

    -- Learn from damage: when your health drops, the game's "creator" tag (set by most weapon scripts) names
    -- the attacker. Also reset the team cache the moment anyone's team changes, so verdicts never go stale.
    local function watchMyHealth(char)
        local hum = char:WaitForChild("Humanoid", 5)
        if not hum then return end
        local last = hum.Health
        table.insert(State.Connections, hum.HealthChanged:Connect(function(hp)
            if hp < last - 0.5 and L0.Learn then
                local tag = hum:FindFirstChild("creator")
                local who = tag and tag.Value
                if typeof(who) == "Instance" then
                    local pl = who:IsA("Player") and who or Players:GetPlayerFromCharacter(who)
                    if pl and pl ~= Players.LocalPlayer and not L0.TeamMarks[pl.UserId] then
                        if not (L0.Hurt[pl.UserId] and L0.Hurt[pl.UserId] > tick()) then Notify("Learned enemy: " .. pl.DisplayName .. " hurt you") end
                        L0.Hurt[pl.UserId] = tick() + 60
                    end
                end
            end
            last = hp
        end))
    end
    local function watchPlayer(pl)
        table.insert(State.Connections, pl:GetPropertyChangedSignal("Team"):Connect(function() LockTeamCache.At = 0 end))
        table.insert(State.Connections, pl.CharacterAdded:Connect(function() LockTeamCache.At = 0 end))
    end
    for _, pl in ipairs(Players:GetPlayers()) do watchPlayer(pl) end
    table.insert(State.Connections, Players.PlayerAdded:Connect(watchPlayer))
    if Players.LocalPlayer.Character then task.spawn(watchMyHealth, Players.LocalPlayer.Character) end
    table.insert(State.Connections, Players.LocalPlayer.CharacterAdded:Connect(function(c) task.spawn(watchMyHealth, c) end))

    local reportBtn = UI:CreateButton(secTeam, "Team report (who is team / enemy and why)", Color3.fromRGB(40, 140, 110))
    table.insert(State.Connections, reportBtn.MouseButton1Click:Connect(function()
        LockTeamCache.At = 0
        local lines = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer then
                local team, why = LockTeamInfo(pl)
                lines[#lines + 1] = ("%s: %s (%s)"):format(pl.Name, team and "TEAM" or "ENEMY", why)
            end
        end
        for _, l in ipairs(lines) do warn("[Judo Hub] " .. l) end
        Notify(#lines > 0 and ("Team report printed to the F9 console (" .. #lines .. " players)") or "No other players")
        refreshTeamInfo()
    end))
    local markDrop
    markDrop = UI:CreateDropdown(secTeam, "mark a player: team -> enemy -> clear (click again)", function(name)
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer and (pl.DisplayName .. " (@" .. pl.Name .. ")") == name then
                local id = pl.UserId
                if L0.TeamMarks[id] then
                    L0.TeamMarks[id] = nil L0.EnemyMarks[id] = true
                    Notify(pl.DisplayName .. ": marked ENEMY")
                elseif L0.EnemyMarks[id] then
                    L0.EnemyMarks[id] = nil
                    Notify(pl.DisplayName .. ": mark cleared (auto)")
                else
                    L0.TeamMarks[id] = true
                    Notify(pl.DisplayName .. ": marked TEAMMATE")
                end
                refreshTeamInfo() LockSave()
                return
            end
        end
    end)
    local nearBtn = UI:CreateButton(secTeam, "Mark everyone within 40 studs as my team", Config.Colors.Header)
    table.insert(State.Connections, nearBtn.MouseButton1Click:Connect(function()
        local _, hrp = GetChar()
        if not hrp then return end
        local n = 0
        for _, pl in ipairs(Players:GetPlayers()) do
            local c = pl ~= Players.LocalPlayer and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
            if c and (c.Position - hrp.Position).Magnitude <= 40 then L0.TeamMarks[pl.UserId] = true L0.EnemyMarks[pl.UserId] = nil n += 1 end
        end
        Notify("Marked " .. n .. " nearby player(s) as teammates")
        refreshTeamInfo() LockSave()
    end))
    local prevOnMarks = L0.OnMarks -- part 2 may have set its own hook: keep it working
    L0.OnMarks = function()
        if type(prevOnMarks) == "function" then pcall(prevOnMarks) end
        refreshTeamInfo() LockSave()
    end
    local scanBtn = UI:CreateButton(secTeam, "Review team: freecam each player (SPACE = enemy, T = safe)", Color3.fromRGB(40, 140, 110))
    table.insert(State.Connections, scanBtn.MouseButton1Click:Connect(function()
        local on = StartTeamScan()
        scanBtn.Text = on and "Reviewing... (Esc to finish)" or "Review team: freecam each player (SPACE = enemy, T = safe)"
        if on then
            task.spawn(function()
                while State.Active and L0.Scanning do task.wait(0.3) end
                scanBtn.Text = "Review team: freecam each player (SPACE = enemy, T = safe)"
            end)
        end
    end))
    local clearMarks = UI:CreateButton(secTeam, "Clear all marks", Config.Colors.Header)
    table.insert(State.Connections, clearMarks.MouseButton1Click:Connect(function() L0.TeamMarks = {} L0.EnemyMarks = {} refreshTeamInfo() LockSave() end))

    local pinLabel = UI:CreateInfo(secPin, "pinned: nobody (auto)")
    local lockDrop = UI:CreateDropdown(secPin, "pin a specific player (ignores team)", function(name)
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer and (pl.DisplayName .. " (@" .. pl.Name .. ")") == name then
                L0.Pinned = pl
                pinLabel.Text = "pinned: " .. pl.Name
                return
            end
        end
    end)
    local function refreshLockTargets()
        local items = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer then table.insert(items, pl.DisplayName .. " (@" .. pl.Name .. ")") end
        end
        lockDrop:SetItems(items)
        markDrop:SetItems(items)
        refreshTeamInfo()
    end
    refreshLockTargets()
    table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.defer(refreshLockTargets) end))
    table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.defer(refreshLockTargets) end))
    local unpinBtn = UI:CreateButton(secPin, "Clear pin (back to auto)", Config.Colors.Header)
    table.insert(State.Connections, unpinBtn.MouseButton1Click:Connect(function() L0.Pinned = nil pinLabel.Text = "pinned: nobody (auto)" end))
    task.spawn(function() while State.Active do refreshTeamInfo() task.wait(3) end end)

    -- PRESETS: one click sets everything, then every button and slider is refreshed to match.
    local PRESETS = {
        {"Max power  (through walls, 360, instant snap)", {Scan360 = true, Range = 1000, Mode = "Smart", Part = "Auto", Wall = false, Sticky = true, Fov = 900, Smooth = 1, Predict = 0.1, BulletSpeed = 0, PingComp = true, Cam = true, Face = true, ZoomOnly = false, Hold = false, IgnoreTeam = true}},
        {"Legit  (smooth, small circle, no walls)", {Scan360 = false, Range = 300, Mode = "Crosshair", Part = "Torso", Wall = true, Sticky = true, Fov = 200, Smooth = 0.12, Predict = 0.05, PingComp = true, Cam = true, Face = false, ZoomOnly = false, Hold = true, IgnoreTeam = true}},
        {"Scope / binoculars  (only when zoomed in)", {Scan360 = false, Range = 600, Mode = "Crosshair", Part = "Head", Wall = false, Sticky = true, Fov = 500, Smooth = 0.35, Predict = 0.1, PingComp = true, Cam = true, Face = true, ZoomOnly = true, ZoomFov = 50, Hold = false, IgnoreTeam = true}},
        {"Defender  (threats first, close range)", {Scan360 = true, Range = 250, Mode = "Smart", Part = "Torso", Wall = true, Sticky = true, Fov = 900, Smooth = 0.5, Predict = 0.05, PingComp = true, Cam = true, Face = true, ZoomOnly = false, Hold = false, IgnoreTeam = true, WCenter = 0.4, WDist = 1.2, WHealth = 0.3, WThreat = 1.6}},
    }
    -- OP preset: switches ON the four default-on upgrades (smart score, movement learning, human curve, visibility rays) with strong
    -- values and leaves calibration / recoil / auto-tune exactly as they are. (Always the LAST entry, so the old preset numbers stay.)
    PRESETS[#PRESETS + 1] = {"OP preset  (smart score + learning + curve + visibility)", {Mode = "Smart", Sticky = true, Wall = false, PingComp = true, Cam = true, Face = true, Scan360 = true, Range = 1000,
        SmartScore = true, SSMargin = 0.2, SSPreset = "Balanced", MoveLearn = true, MLConf = 0.5, MLMemory = 5,
        CurveAim = true, CurveStyle = "Snappy", CurveReactMs = 0, CurveArc = 0.2, VisRay = true, VrPart = "Head", VrBudget = 10}}
    local AUK = {SmartScore = 1, SSMargin = 1, SSPreset = 1, MoveLearn = 1, MLConf = 1, MLMemory = 1, CurveAim = 1, CurveStyle = 1, CurveReactMs = 1, CurveArc = 1, VisRay = 1, VrPart = 1, VrBudget = 1}
    local function applyPresetTable(pr)
        local C = State.AdvCore
        for k, v in pairs(pr[2]) do
            -- the upgrade settings go through the Advanced core so they are remembered and every slider / toggle follows
            if AUK[k] and C and C.set then pcall(C.set, "LockOn", k, v) else L0[k] = v end
        end
        for _, f in ipairs(syncList) do pcall(f) end
        if State.AdvRefresh then pcall(State.AdvRefresh) end
        LockSave()
    end
    UI:CreateInfo(secPresets, "A preset changes many settings at once. You can still tweak anything after.")
    for _, pr in ipairs(PRESETS) do
        local pb = UI:CreateButton(secPresets, pr[1], Config.Colors.Header)
        table.insert(State.Connections, pb.MouseButton1Click:Connect(function()
            applyPresetTable(pr)
            Notify("Preset applied: " .. (pr[1]:match("^(.-)%s%s") or pr[1]))
        end))
    end

    State.ApplyPreset = function(i)
        local pr = PRESETS[i]
        if not pr then return end
        applyPresetTable(pr)
    end
    State.AimSync = function()
        for _, f in ipairs(syncList) do pcall(f) end
        LockSave()
    end
    end) -- aim tab scope

    -- VISUALS PAGE: ESP + FOV circle (drawn on your screen only), plus the Trigger bot page.
    safe("ESP, FOV, Trigger", function()
        local E, F, T = State.Features.Esp, State.Features.FovDraw, State.Features.Trigger
        if type(F.ColorIdx) ~= "number" or F.ColorIdx ~= math.floor(F.ColorIdx) or not FOV_COLORS[F.ColorIdx] then F.ColorIdx = 1 end
        UI:CreateInfo(visPage, "VISUALS  -  drawn on YOUR screen only. Everything here saves automatically and comes back next time.")
        local function onoffText(label, v) return label .. ": " .. (v and "ON" or "OFF") end
        local function visToggle(sec, tbl, name, keys, key, label)
            local b
            b = UI:CreateOption(sec, onoffText(label, tbl[key]), function()
                tbl[key] = not tbl[key]
                b.Text = onoffText(label, tbl[key])
                StoreSave(name, tbl, keys)
            end)
        end

        local secEsp = UI:CreateSection(visPage, "ESP  -  see players through walls", true)
        local espBtn2 = UI:CreateButton(secEsp, "ESP: OFF", Color3.fromRGB(40, 140, 110))
        table.insert(State.Connections, espBtn2.MouseButton1Click:Connect(function()
            local on = ToggleVisEsp()
            espBtn2.Text = on and "ESP: ON (click to turn off)" or "ESP: OFF"
            E.AutoOn = on
            StoreSave("esp", E, ESP_KEYS)
        end))
        visToggle(secEsp, E, "esp", ESP_KEYS, "Chams", "Chams (glow through walls)")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Arrows", "Off-screen arrows")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Boxes", "Boxes")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Tool", "Held weapon name")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Names", "Names")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Health", "Health bars")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Dist", "Distance in name")
        visToggle(secEsp, E, "esp", ESP_KEYS, "Tracers", "Tracer lines")
        visToggle(secEsp, E, "esp", ESP_KEYS, "EnemiesOnly", "Enemies only (hide teammates)")
        UI:CreateSlider(secEsp, "ESP max distance", 100, 3000, E.MaxDist, function(v) E.MaxDist = v end, function(v) return v .. " studs" end)
        UI:CreateInfo(secEsp, "Colors: green = teammate, red = enemy, yellow = who your aim lock is on. Team colors come from the team engine (Combat > Teams). Only drawn on your screen.")

        local secFov = UI:CreateSection(visPage, "FOV circle  -  show the aim lock's reach", true)
        local fovBtn = UI:CreateButton(secFov, "FOV circle: OFF", Color3.fromRGB(40, 140, 110))
        table.insert(State.Connections, fovBtn.MouseButton1Click:Connect(function()
            local on = ToggleFovDraw()
            fovBtn.Text = on and "FOV circle: ON (click to turn off)" or "FOV circle: OFF"
            F.AutoOn = on
            StoreSave("fovd", F, FOVD_KEYS)
        end))
        local colorBtn = UI:CreateButton(secFov, "Circle color: " .. FOV_COLORS[F.ColorIdx][1], Config.Colors.Header)
        table.insert(State.Connections, colorBtn.MouseButton1Click:Connect(function()
            F.ColorIdx = F.ColorIdx % #FOV_COLORS + 1
            colorBtn.Text = "Circle color: " .. FOV_COLORS[F.ColorIdx][1]
            StoreSave("fovd", F, FOVD_KEYS)
        end))
        visToggle(secFov, F, "fovd", FOVD_KEYS, "Filled", "Filled circle")
        UI:CreateSlider(secFov, "Line thickness", 1, 6, F.Thickness, function(v) F.Thickness = v end)
        UI:CreateSlider(secFov, "Opacity", 10, 100, F.Alpha, function(v) F.Alpha = v end, function(v) return v .. "%" end)
        UI:CreateInfo(secFov, "The circle's size is the FOV slider in Combat > Aim lock > Targeting. It only limits the aim lock when '360 scan' is OFF - with 360 scan on, the lock looks everywhere.")

        -- TRIGGER BOT (end of the Aim tab)
        local secTrig = UI:CreateSection(trigPage, "Trigger bot  -  auto-fire on enemies", true)
        UI:CreateInfo(secTrig, "Clicks for you the moment your crosshair is on a living ENEMY (teammates are skipped). It never fires while the hub window is open. Only use it in your own game / with friends.")
        local trigBtn = UI:CreateButton(secTrig, "Trigger bot: OFF", Color3.fromRGB(190, 40, 60))
        table.insert(State.Connections, trigBtn.MouseButton1Click:Connect(function()
            local on = ToggleTrigger()
            trigBtn.Text = on and "Trigger bot: ON (click to turn off)" or "Trigger bot: OFF"
        end))
        visToggle(secTrig, T, "trig", TRIG_KEYS, "TeamCheck", "Skip teammates")
        visToggle(secTrig, T, "trig", TRIG_KEYS, "Hold", "Hold the button (automatic weapons)")
        visToggle(secTrig, T, "trig", TRIG_KEYS, "NeedRMB", "Only while holding right mouse")
        UI:CreateSlider(secTrig, "Reaction delay", 0, 300, T.Delay, function(v) T.Delay = v end, function(v) return v .. " ms" end)
        UI:CreateSlider(secTrig, "Shots per second", 1, 20, T.Rate, function(v) T.Rate = v end, function(v) return v .. "/s" end)
        UI:CreateSlider(secTrig, "Max range", 50, 2000, T.MaxDist, function(v) T.MaxDist = v end, function(v) return v .. " studs" end)

        -- bring back what was on last time
        local okE, onE = pcall(function() return E.AutoOn and ToggleVisEsp() end)
        if okE and onE then espBtn2.Text = "ESP: ON (click to turn off)" elseif not okE then warn("[Judo Hub] ESP auto-start failed: " .. tostring(onE)) end
        local okF, onF = pcall(function() return F.AutoOn and ToggleFovDraw() end)
        if okF and onF then fovBtn.Text = "FOV circle: ON (click to turn off)" elseif not okF then warn("[Judo Hub] FOV circle auto-start failed: " .. tostring(onF)) end
    end)

    -- STABILIZER page section (moves only your own character, so other players see the results)
    safe("Stabilizer", function()
        local Z = Stabilizer
        local sec = UI:CreateSection(bodyPage, "Stabilizer  -  anti-void, anti-fling, rescue from walls", true)
        UI:CreateInfo(sec, "Keeps your own character safe: puts you back on solid ground if you fall into the void, stops sudden huge speeds (someone flinging you), and lifts you out of walls. It only moves your own character, so other players see it too. It pauses while invisibility, fly, noclip, fling, spin or dodge is on.")
        local statusLbl = UI:CreateInfo(sec, "off")
        local btn = UI:CreateButton(sec, "Stabilizer: OFF", Color3.fromRGB(40, 140, 110))
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function()
            local on = ToggleStabilizer()
            btn.Text = on and "Stabilizer: ON (click to turn off)" or "Stabilizer: OFF"
            if on then
                task.spawn(function()
                    while State.Active and Z.On do
                        statusLbl.Text = tostring(Z.Status ~= "" and Z.Status or "on") .. ("  |  saves %d, flings stopped %d, rescues %d"):format(Z.Saves, Z.Flings, Z.Rescues)
                        task.wait(0.5)
                    end
                    btn.Text = "Stabilizer: OFF"
                    statusLbl.Text = "off"
                end)
            end
        end))
        UI:CreateToggle(sec, "StabVoid", "Anti-void (return to safe ground)", Z.AntiVoid, function(on) Z.AntiVoid = on State.Toggles.StabVoid:Set(on) end)
        UI:CreateToggle(sec, "StabFling", "Anti-fling (cap extreme speed)", Z.AntiFling, function(on) Z.AntiFling = on State.Toggles.StabFling:Set(on) end)
        UI:CreateToggle(sec, "StabRescue", "Rescue from walls", Z.Rescue, function(on) Z.Rescue = on State.Toggles.StabRescue:Set(on) end)
        UI:CreateSlider(sec, "Max speed before anti-fling", 80, 400, Z.MaxSpeed, function(v) Z.MaxSpeed = v end, function(v) return v .. " st/s" end)
    end)

    -- INVISIBILITY page section
    safe("Invisibility", function()
        local I = State.Features.Invis
        local sec = UI:CreateSection(bodyPage, "Invisibility  -  hide from other players", true)
        UI:CreateInfo(sec, "Moves your real body under the map where nobody can see it, and you control a see-through copy that only you see. Other players see you vanish. While hidden you can't use tools or touch game objects, and a game that checks where players are may react. Use only in your own game / with friends.")
        local btn = UI:CreateButton(sec, "Invisible: OFF", Color3.fromRGB(40, 140, 110))
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function()
            local on = ToggleInvis()
            btn.Text = on and "Invisible: ON (click to come back)" or "Invisible: OFF"
            if on then
                task.spawn(function()
                    while State.Active and I.On do task.wait(0.3) end
                    btn.Text = "Invisible: OFF"
                end)
            end
        end))
        UI:CreateSlider(sec, "Your copy: how see-through (0 = solid)", 0, 90, math.clamp(math.floor(I.Alpha * 100 + 0.5), 0, 90), function(v) I.Alpha = v / 100 end, function(v) return v .. "%" end)
        UI:CreateInfo(sec, "Only changes the copy YOU see - other players never see the copy. It applies the next time you turn invisibility on.")
    end)

    -- PROJECTILE DODGE page
    safe("Dodge", function()
        local D = State.Features.Dodge
        D.Level = math.clamp(math.floor(tonumber(D.Level) or 1), 1, 3) -- a damaged saved value can't break the level label
        if D.Mode ~= "Dash" and D.Mode ~= "Blink" then D.Mode = "Dash" end
        local sec = UI:CreateSection(dodgePage, "Projectile dodge  -  sidestep incoming shots", true)
        UI:CreateInfo(sec, "Watches for fast-moving parts (bullets, arrows, thrown objects) that are heading at you and sidesteps just before they arrive. It cannot dodge instant-hit weapons - there is no projectile to see. Dodging moves your REAL character, so other players see every sidestep (levels 2-3 also pass through walls and launch you, which looks odd to them). Only use it in your own game / with friends.")
        D.Status = UI:CreateInfo(sec, "off")
        local btn = UI:CreateButton(sec, "Projectile dodge: OFF", Color3.fromRGB(40, 140, 110))
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function()
            local on = ToggleDodge()
            D.AutoOn = on
            StoreSave("dodge", D, DODGE_KEYS)
            btn.Text = on and "Projectile dodge: ON (click to turn off)" or "Projectile dodge: OFF"
        end))
        local okD, onD = pcall(function() return D.AutoOn and ToggleDodge() end) -- it was on last time
        if okD and onD then btn.Text = "Projectile dodge: ON (click to turn off)" elseif not okD then warn("[Judo Hub] dodge auto-start failed: " .. tostring(onD)) end
        UI:CreateToggle(sec, "DodgeSmart", "Smart detect: dodge when a gun is aimed at me", D.Smart, function(on) D.Smart = on State.Toggles.DodgeSmart:Set(on) StoreSave("dodge", D, DODGE_KEYS) end)
        UI:CreateInfo(sec, "Dodges when another player holding a tool points their head at you with a clear line of sight. It uses the Level below, so level 3 does the wild moves. Works for instant-hit guns. (It only reacts to the direction they face, so a very quick flick can slip past.)")
        local lvlOpt
        lvlOpt = UI:CreateOption(sec, "Level: " .. DODGE_LEVELS[D.Level], function()
            D.Level = D.Level % 3 + 1
            lvlOpt.Text = "Level: " .. DODGE_LEVELS[D.Level]
            StoreSave("dodge", D, DODGE_KEYS)
        end)
        UI:CreateInfo(sec, "1 = normal walking/hopping only. 2 = also slips through walls for a moment and springs higher than a normal jump. 3 = all out: big random blinks, launches and wall-passing, anything to not get hit.")
        State.DodgeSync = function() lvlOpt.Text = "Level: " .. DODGE_LEVELS[D.Level] end
        local modeOpt
        modeOpt = UI:CreateOption(sec, "Level 1 style: " .. D.Mode, function()
            D.Mode = (D.Mode == "Dash") and "Blink" or "Dash"
            modeOpt.Text = "Level 1 style: " .. D.Mode
            StoreSave("dodge", D, DODGE_KEYS)
        end)
        UI:CreateInfo(sec, "Level 1 only: Dash = a quick slide. Blink = a tiny instant hop (can look like teleporting).")
        UI:CreateSlider(sec, "Dash speed", 30, 150, D.Speed, function(v) D.Speed = v end, function(v) return v .. " st/s" end)
        UI:CreateToggle(sec, "DodgeOnlyGuns", "Smart: only weapons it recognises as guns", D.OnlyGuns, function(on) D.OnlyGuns = on State.Toggles.DodgeOnlyGuns:Set(on) StoreSave("dodge", D, DODGE_KEYS) end)
        UI:CreateInfo(sec, "It reads every held tool - its name, barrel attachment, fire sounds, flashes, ammo/damage values and range - to decide if it is a gun, where it points, and whether it is firing right now. Off (the default) = every held tool counts as a gun. Turn it on to only react to tools that look like guns.")
        local scanBtn = UI:CreateButton(sec, "Scan everyone's weapons (see F9 console)", Config.Colors.Accent)
        table.insert(State.Connections, scanBtn.MouseButton1Click:Connect(function()
            local lines = DodgeWeaponReport()
            Notify(#lines == 1 and lines[1] or (#lines .. " weapons scanned - open F9"))
        end))
        UI:CreateSlider(sec, "Smart: aim cone", 2, 25, D.Cone, function(v) D.Cone = v end, function(v) return v .. " deg" end)
        UI:CreateSlider(sec, "Smart: aimed-at time before dodging", 0, 100, math.floor(D.AimTime * 100), function(v) D.AimTime = v / 100 end, function(v) return (v / 100) .. " s" end)
        UI:CreateSlider(sec, "Smart: gun range", 50, 600, D.GunRange, function(v) D.GunRange = v end, function(v) return v .. " studs" end)
        UI:CreateToggle(sec, "DodgeSmartTeam", "Smart: ignore my teammates", D.SmartTeam, function(on) D.SmartTeam = on State.Toggles.DodgeSmartTeam:Set(on) StoreSave("dodge", D, DODGE_KEYS) end)
        UI:CreateSlider(sec, "Jump boost (levels 2-3)", 30, 150, D.Jump, function(v) D.Jump = v end, function(v) return v .. " st/s" end)
        UI:CreateSlider(sec, "Wall-pass time (levels 2-3)", 15, 100, math.floor(D.Noclip * 100), function(v) D.Noclip = v / 100 end, function(v) return (v / 100) .. " s" end)
        UI:CreateSlider(sec, "Blink distance", 3, 14, D.Dist, function(v) D.Dist = v end, function(v) return v .. " studs" end)
        UI:CreateSlider(sec, "React window (how early it dodges)", 200, 1500, math.floor(D.Horizon * 1000), function(v) D.Horizon = v / 1000 end, function(v) return v .. " ms" end)
        UI:CreateSlider(sec, "Danger zone around you", 2, 12, D.HitRadius, function(v) D.HitRadius = v end, function(v) return v .. " studs" end)
        UI:CreateSlider(sec, "Ignore parts slower than", 20, 300, D.MinSpeed, function(v) D.MinSpeed = v end, function(v) return v .. " st/s" end)
        UI:CreateSlider(sec, "Ignore parts bigger than", 1, 20, D.MaxSize, function(v) D.MaxSize = v end, function(v) return v .. " studs" end)
        UI:CreateSlider(sec, "Time between dodges", 100, 800, D.Cooldown, function(v) D.Cooldown = v end, function(v) return v .. " ms" end)
        UI:CreateSlider(sec, "Scan range", 40, 200, D.Range, function(v) D.Range = v end, function(v) return v .. " studs" end)
    end)

    -- ============ ADVANCED CORE: shared by the dedicated round-2 controls and the Settings > Advanced page ============
    -- Every value changed through this core is remembered in State.Store.adv[feature][field] (memory first, file as a bonus).
    safe("Advanced core", function()
        local FEATS = {{"LockOn", "Aim lock"}, {"Esp", "ESP"}, {"FovDraw", "FOV circle"}, {"Trigger", "Trigger bot"}, {"Dodge", "Dodge"}, {"Invis", "Invisibility"}, {"Stabilizer", "Stabilizer"}, {"Spin", "Tornado spin"}, {"BlackHole", "Black hole"}, {"Fly", "Fly extras"}, {"Telekinesis", "Telekinesis"}, {"Troll", "Limb rain"}, {"Pogo", "Pogo"}, {"Stilts", "Stilts"}, {"Moonwalk", "Moonwalk"}, {"Copycat", "Copycat"}, {"Follow", "Follow / Orbit"}, {"Npc", "NPC targets"}, {"Crosshair", "Crosshair"}, {"Dummy", "Practice dummies"}, {"DodgeTrainer", "Dodge trainer"}, {"SafeNet", "Safe net"}}
        local SKIP = {Orig = 1, Hum = 1, HudOn = 1, MarkersOn = 1, SpectateOn = 1, Misses = 1, AdaptH = 1, Testing = 1, On = 1, Gen = 1, Target = 1, Status = 1, Count = 1, Cleanup = 1, Info = 1, Holding = 1, Scanning = 1, ScanCleanup = 1, Ping = 1, Vel = 1, Pinned = 1, AimPart = 1, Real = 1, Ghost = 1, EspOn = 1, EspGen = 1, EspCleanup = 1, Hurt = 1, Near = 1, Banned = 1, Saves = 1, Flings = 1, Rescues = 1, Safe = 1, Enabled = 1, Busy = 1, Running = 1, Selected = 1, AutoOn = 1, Level = 1, ForceEval = 1, LastSafe = 1, Saved = 1, FlingAllOn = 1}
        local ENUMS = {
            LockOn = {HudSide = {"Right", "Left"}, Mode = {"Smart", "Crosshair", "Distance", "Health"}, Part = {"Auto", "Head", "Torso"}, UnknownTeam = {"enemy", "team"}},
            Dodge = {Mode = {"Dash", "Blink"}},
            Esp = {Perf = {"High", "Balanced", "Low"}, ColorMode = {"Team", "Health", "Distance"}},
            BlackHole = {Mode = {"Orbit", "Vortex", "Ring", "Pulse"}},
            Follow = {Mode = {"Follow", "Orbit"}},
            Crosshair = {Style = {"Cross", "X", "Dot", "Circle"}},
            Dummy = {Behave = {"Mixed", "Wander", "Strafe", "Stand"}},
        }
        ENUMS.LockOn.LockSoundKind = {"Ping", "Click", "Snap"}
        ENUMS.LockOn.SSPreset = {"Balanced", "Threat", "Closest"}
        ENUMS.LockOn.CurveStyle = {"Smooth", "Snappy", "Pro"}
        ENUMS.LockOn.VrPart = {"Head", "Torso", "Exposed"}
        -- features where only a few named fields are shown / saved (the rest are the feature's own runtime state)
        local ONLY = {
            Fly = {SprintMult = 1}, Telekinesis = {ThrowOnClick = 1, ThrowSpeed = 1, ThrowCount = 1}, Troll = {RainSafe = 1, RainHold = 1},
            Follow = {Mode = 1, Dist = 1, Radius = 1, Speed = 1, Height = 1},
            Npc = {Include = 1, Aim = 1, Esp = 1, Trigger = 1, Hud = 1, Filter = 1},
            Crosshair = {AutoOn = 1, Style = 1, Size = 1, Gap = 1, Thickness = 1, ColorIdx = 1, Alpha = 1, Outline = 1, CenterDot = 1, TargetColor = 1},
            Dummy = {Count = 1, Radius = 1, Speed = 1, Behave = 1, FaceMe = 1, Shoot = 1, ShotSpeed = 1, ShotEvery = 1, Tools = 1, Respawn = 1, RespawnSecs = 1, AloneOnly = 1},
            DodgeTrainer = {Speed = 1, Interval = 1, Count = 1, Spread = 1, Dist = 1, HitRadius = 1, Rounds = 1, Hud = 1},
            SafeNet = {Enabled = 1, Auto = 1, StopMoves = 1},
        }
        -- settings whose names the generic filter would hide (Count / Enabled / AutoOn / ...Idx): allowed per feature
        local OKF = {SafeNoclip = {Level = 1}, Dummy = {Count = 1}, DodgeTrainer = {Count = 1}, SafeNet = {Enabled = 1}, Crosshair = {AutoOn = 1, ColorIdx = 1}, LockOn = {RingColorIdx = 1}}
        -- slider ranges for settings with fixed limits: {lo, hi, step}
        local NC = #FOV_COLORS
        local RANGES = {
            ["Dodge.MaxParts"] = {150, 1500, 10},
            ["DodgeTrainer.Speed"] = {40, 200, 5}, ["DodgeTrainer.Interval"] = {1, 10, 1}, ["DodgeTrainer.Count"] = {1, 5, 1}, ["DodgeTrainer.Spread"] = {0, 40, 1},
            ["DodgeTrainer.Dist"] = {25, 95, 1}, ["DodgeTrainer.HitRadius"] = {1.5, 5, 0.1}, ["DodgeTrainer.Rounds"] = {0, 200, 1},
            ["Crosshair.Size"] = {2, 40, 1}, ["Crosshair.Gap"] = {0, 20, 1}, ["Crosshair.Thickness"] = {1, 4, 1}, ["Crosshair.ColorIdx"] = {1, NC, 1}, ["Crosshair.Alpha"] = {10, 100, 5},
            ["Dummy.Count"] = {1, 6, 1}, ["Dummy.Radius"] = {15, 120, 1}, ["Dummy.Speed"] = {0, 30, 1}, ["Dummy.ShotSpeed"] = {20, 150, 5}, ["Dummy.ShotEvery"] = {1, 10, 1}, ["Dummy.RespawnSecs"] = {8, 120, 1},
            ["LockOn.RingSize"] = {8, 60, 1}, ["LockOn.RingThick"] = {1, 5, 1}, ["LockOn.RingColorIdx"] = {1, NC, 1}, ["LockOn.LabelSize"] = {10, 20, 1}, ["LockOn.LockSoundVol"] = {0, 1, 0.05},
            ["LockOn.SSMargin"] = {0, 1, 0.01}, ["LockOn.MLConf"] = {0.2, 0.95, 0.05}, ["LockOn.MLMemory"] = {1, 10, 0.5},
            ["LockOn.CurveReactMs"] = {0, 400, 10}, ["LockOn.CurveArc"] = {0, 1, 0.05}, ["LockOn.RcStrength"] = {0, 100, 5}, ["LockOn.RcRecovery"] = {0, 1, 0.05},
            ["LockOn.VrBudget"] = {1, 40, 1},
            ["Esp.TeamColor"] = {1, NC, 1}, ["Esp.EnemyColor"] = {1, NC, 1}, ["Esp.LockedColor"] = {1, NC, 1}, ["Esp.NpcColor"] = {1, NC, 1},
            ["Esp.TextSize"] = {10, 20, 1}, ["Esp.Thickness"] = {1, 4, 0.5}, ["Esp.ChamFill"] = {0, 1, 0.05},
        }
        local SKIPF = {}
        FEATS[#FEATS + 1] = {"MountFly", "Mount fly"}
        ONLY.MountFly = {Speed = 1, VSpeed = 1, Smooth = 1, KeepUpright = 1, Hover = 1, DismountStops = 1, Arm = 1, MoveWith = 1}
        RANGES["MountFly.Speed"] = {10, 300, 5} RANGES["MountFly.VSpeed"] = {5, 200, 5} RANGES["MountFly.Smooth"] = {0, 0.95, 0.05}
        FEATS[#FEATS + 1] = {"SafeNoclip", "Safe noclip"} -- engine = State.Features.SafeNoclip in part 3; Level + every threshold are saved here
        ONLY.SafeNoclip = {Level = 1, VoidDepth = 1, Grace = 1, HoverHeight = 1, StayOnGround = 1, FlyThroughWalls = 1, DetSpeed = 1, MaxSpeed = 1, DetJump = 1, MaxJump = 1, DetFall = 1, FallBrake = 1, DetStuck = 1, DetRange = 1, MaxRange = 1, DetDamage = 1, AutoOff = 1, OffOnRespawn = 1, NeedGround = 1, ReturnAll = 1, Hud = 1}
        RANGES["SafeNoclip.Level"] = {1, 5, 1} RANGES["SafeNoclip.VoidDepth"] = {10, 300, 5} RANGES["SafeNoclip.Grace"] = {0.2, 3, 0.1} RANGES["SafeNoclip.HoverHeight"] = {3, 8, 0.5}
        RANGES["SafeNoclip.MaxSpeed"] = {30, 400, 5} RANGES["SafeNoclip.MaxJump"] = {30, 1000, 10} RANGES["SafeNoclip.FallBrake"] = {20, 200, 5} RANGES["SafeNoclip.MaxRange"] = {500, 20000, 100} RANGES["SafeNoclip.AutoOff"] = {0, 600, 5}
        -- Settings some features only create when they first run: create them now (same defaults as part 3) so they can be shown and saved.
        local SEEDS = {
            Dodge = {WorldSounds = true, Hitscan = true, Adaptive = true, AvoidHazards = true, PingComp = true, Learning = true, DrawDebug = false, SoundRange = 180, ReplayMax = 40, MaxParts = 500, IgnoreFalling = true, PauseOnChaos = true},
            Invis = {UnequipTools = true, FollowTeleport = true, KeepOnRespawn = false, ResetOnGhostDeath = true},
            Spin = {Wave = false, Bob = false, BobHeight = 2.5},
            BlackHole = {Mode = "Orbit", Radius = 6, Spin = 28, Toss = true},
            Pogo = {Power = 70, Cooldown = 0.25}, Stilts = {Height = 12}, Moonwalk = {Turn = 0.35}, Copycat = {Range = 80},
        }
        -- Every on-screen control of a setting registers a refresh function here, so a change made in ONE place moves the others.
        local HOOKS, owner = {}, "page"
        local ORIG, APPLIED = {}, {}
        local function feat(n)
            local t = State.Features[n]
            if type(t) == "table" then return t end
            if n == "DodgeTrainer" or n == "SafeNet" then
                local z = State[n]
                if type(z) == "table" then return z end
            end
            if n == "Follow" then
                local okF, z = pcall(function() return State.FollowAPI.State end)
                if okF and type(z) == "table" then return z end
            end
            if n == "Stabilizer" then
                local okS, z = pcall(function() return Stabilizer end)
                if okS and type(z) == "table" then return z end
            end
            return nil
        end
        local function isField(name, v, fname)
            local tv = type(v)
            if tv ~= "number" and tv ~= "boolean" and tv ~= "string" then return false end
            if fname and OKF[fname] and OKF[fname][name] and type(name) == "string" and (tv == "boolean" or (tv == "number" and v == v and math.abs(v) ~= math.huge)) then return true end
            if type(name) ~= "string" or SKIP[name] then return false end
            if fname and SKIPF[fname] and SKIPF[fname][name] then return false end
            if fname and ONLY[fname] and not ONLY[fname][name] then return false end
            if name:find("^Last") or name:find("^_") or name:find("Label$") or name:find("Gen$") or name:find("Idx$") or name:find("Index$") or name:find("Token$") or name:find("Cleanup$") or name:find("Name$") or name:find("%lAt$") then return false end
            if tv == "number" and (v ~= v or math.abs(v) == math.huge) then return false end
            return true
        end
        local function fieldsOf(fname)
            local t, out = feat(fname), {}
            if t then for k, v in pairs(t) do if isField(k, v, fname) then out[#out + 1] = k end end end
            table.sort(out)
            return out
        end
        local function advStore(fname)
            local a = State.Store.adv
            if type(a) ~= "table" then a = {} State.Store.adv = a end
            local f = a[fname]
            if type(f) ~= "table" then f = {} a[fname] = f end
            return f
        end
        local function origOf(fname, field, cur)
            ORIG[fname] = ORIG[fname] or {}
            if ORIG[fname][field] == nil then ORIG[fname][field] = cur end
            return ORIG[fname][field]
        end
        local function applySaved(fname)
            local t = feat(fname)
            local a = State.Store.adv
            local saved = type(a) == "table" and a[fname]
            if not t or type(saved) ~= "table" then return end
            for field, v in pairs(saved) do
                local key = fname .. "." .. tostring(field)
                if t[field] ~= nil and not APPLIED[key] then
                    if isField(field, t[field], fname) and type(t[field]) == type(v) then
                        origOf(fname, field, t[field]) -- remember the startup value BEFORE overwriting it
                        t[field] = v
                    end
                    APPLIED[key] = true
                end
            end
        end
        local function setField(fname, field, val)
            local t = feat(fname)
            if not t then return end
            t[field] = val
            local o = ORIG[fname] and ORIG[fname][field]
            local st = advStore(fname)
            if o ~= nil and val == o then st[field] = nil else st[field] = val end
            SaveStore()
            if fname == "LockOn" and State.AimSync then pcall(State.AimSync) end
            if fname == "Dodge" and State.DodgeSync then pcall(State.DodgeSync) end
            for _, h in ipairs(HOOKS) do if h[1] == fname and h[2] == field then pcall(h[3]) end end -- one source of truth: the feature table
        end
        local function hook(fname, field, fn) HOOKS[#HOOKS + 1] = {fname, field, fn, owner} return fn end
        local function refreshAll() for _, h in ipairs(HOOKS) do pcall(h[3]) end end
        local function dropOwner(o) for i = #HOOKS, 1, -1 do if HOOKS[i][4] == o then table.remove(HOOKS, i) end end end
        local function r6(x) return math.floor(x * 1000000 + 0.5) / 1000000 end
        local STEPS = {1, 0.5, 0.1, 0.05, 0.01, 0.005, 0.001}
        -- Sliders are whole numbers, so a decimal setting becomes "slider position x step". lo/hi/step are optional (auto = 0.1x..4x of the startup value).
        local function addNumber(sec, fname, field, label, lo, hi, step, unit)
            local t = feat(fname)
            if not t or type(t[field]) ~= "number" then return nil end
            local orig = origOf(fname, field, t[field])
            if not lo and RANGES[fname .. "." .. field] then
                local rg = RANGES[fname .. "." .. field]
                lo, hi, step = rg[1], rg[2], rg[3]
            end
            if not lo then
                if orig == 0 then
                    lo, hi = 0, 100
                else
                    lo, hi = orig * 0.1, orig * 4
                    if lo > hi then lo, hi = hi, lo end
                end
            end
            if not step then
                if orig == math.floor(orig) and math.abs(orig) >= 5 then
                    step = 1
                else
                    step = 0.001
                    for _, s in ipairs(STEPS) do if (hi - lo) / s >= 60 then step = s break end end
                end
            end
            local smin, smax = math.floor(lo / step + 0.5), math.floor(hi / step + 0.5)
            local d0 = math.floor(orig / step + 0.5)
            local cur = math.floor(t[field] / step + 0.5) -- the value right now (a saved one may lie outside the guessed range)
            if d0 < smin then smin = d0 end
            if d0 > smax then smax = d0 end
            if cur < smin then smin = cur end
            if cur > smax then smax = cur end
            if smax <= smin then smax = smin + 1 end
            local dec = (step >= 1 and 0) or (step >= 0.1 and 1) or (step >= 0.01 and 2) or 3
            local fmtStr = "%." .. dec .. "f"
            unit = unit or ""
            local isCol = (hi == NC and lo == 1 and field:find("Color") ~= nil)
            local sl = UI:CreateSlider(sec, label, smin, smax, d0, function(v)
                setField(fname, field, (step >= 1) and (v * step) or r6(v * step))
            end, function(v)
                if isCol then local cc = FOV_COLORS[math.floor(v * step + 0.5)] if cc then return cc[1] end end
                return string.format(fmtStr, v * step) .. unit
            end, true)
            if cur ~= d0 then sl.Set(cur) end
            return hook(fname, field, function()
                local v = t[field]
                if type(v) == "number" then sl.Set(math.floor(v / step + 0.5)) end
            end)
        end
        local function addBool(sec, fname, field, label, key)
            local t = feat(fname)
            if not t or type(t[field]) ~= "boolean" then return nil end
            origOf(fname, field, t[field])
            local tgl
            tgl = UI:CreateToggle(sec, key, label, t[field], function(on)
                setField(fname, field, on and true or false)
                if tgl then tgl:Set(on) end
            end)
            return hook(fname, field, function() if tgl and type(t[field]) == "boolean" then tgl:Set(t[field]) end end)
        end
        local function addEnum(sec, fname, field, label, list)
            local t = feat(fname)
            if not t or type(t[field]) ~= "string" then return nil end
            origOf(fname, field, t[field])
            local o
            o = UI:CreateOption(sec, label .. ": " .. t[field], function()
                local idx = 0
                for i, v in ipairs(list) do if v == t[field] then idx = i end end
                setField(fname, field, list[idx % #list + 1])
                o.Text = label .. ": " .. t[field]
            end)
            return hook(fname, field, function() if type(t[field]) == "string" then o.Text = label .. ": " .. t[field] end end)
        end
        -- free text setting: a labelled text box (Enter / click away applies it)
        local function addText(sec, fname, field, label)
            local t = feat(fname)
            if not t or type(t[field]) ~= "string" then return nil end
            origOf(fname, field, t[field])
            UI:CreateInfo(sec, label .. "  (type a new value, then press Enter)")
            local box = UI:CreateTextBox(sec, label)
            box.Text = t[field]
            table.insert(State.Connections, box.FocusLost:Connect(function()
                local s = tostring(box.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if #s > 60 then s = s:sub(1, 60) end
                if s ~= "" and s ~= t[field] then setField(fname, field, s) end
                box.Text = tostring(t[field])
            end))
            return hook(fname, field, function() if type(t[field]) == "string" and not box:IsFocused() then box.Text = t[field] end end)
        end
        local function deep(v, d)
            local tv = type(v)
            if tv == "number" or tv == "boolean" or tv == "string" then return v end
            if tv ~= "table" or d > 6 then return nil end
            local o = {}
            for k, x in pairs(v) do
                local tk = type(k)
                if tk == "string" or tk == "number" then
                    local c = deep(x, d + 1)
                    if c ~= nil then o[k] = c end
                end
            end
            return o
        end
        State.AdvCore = {FEATS = FEATS, ENUMS = ENUMS, orig = ORIG, feat = feat, isField = isField, fields = fieldsOf, store = advStore, set = setField, number = addNumber, bool = addBool, enum = addEnum, text = addText, refresh = refreshAll, dropOwner = dropOwner, setOwner = function(o) owner = o end, copy = function(v) return deep(v, 0) end}
        State.AdvRefresh = refreshAll
        for fname, defaults in pairs(SEEDS) do
            local t = feat(fname)
            if t then for k, v in pairs(defaults) do if t[k] == nil then t[k] = v end end end
        end
        for _, fe in ipairs(FEATS) do applySaved(fe[1]) end
        -- per-weapon aim profiles survive reloads through the store
        local L = State.Features.LockOn
        if type(L) == "table" and type(L.Profiles) == "table" and type(State.Store.aimprof) == "table" then
            for k, v in pairs(State.Store.aimprof) do
                if type(k) == "string" and type(v) == "table" and L.Profiles[k] == nil then
                    local clean = {} -- only plain numbers for the known keys: a damaged / imported store can't break the aim math
                    for _, pk in ipairs({"BulletSpeed", "Predict", "Smooth", "ProjGravity"}) do
                        if type(v[pk]) == "number" and v[pk] == v[pk] and math.abs(v[pk]) < 1e6 then clean[pk] = v[pk] end
                    end
                    if type(v.Part) == "string" then clean.Part = v.Part end
                    L.Profiles[k] = clean
                end
            end
        end
    end)

    -- ============ ROUND-2 CONTROLS on the Aim / ESP & FOV / Trigger pages ============
    safe("Round-2 controls", function()
        local C = State.AdvCore
        if not C then return end
        local function tg(n) return "R2_" .. n end
        do -- AIM LOCK
            local sec = UI:CreateSection(aimPage, "Aim extras  -  lead, switching, humanize", false)
            UI:CreateInfo(sec, "Fine tuning for the aim lock. The aim camera only moves YOUR screen; other players see your character turn to face the target (that part is visible to everyone). Values are remembered.")
            C.bool(sec, "LockOn", "Accel", "Lead: use target acceleration", tg("Accel"))
            C.number(sec, "LockOn", "ProjGravity", "Projectile drop compensation (0 = straight shots)", 0, 1, 0.01)
            C.number(sec, "LockOn", "MaxPredict", "Max lead time", 0.1, 3, 0.05, " s")
            C.number(sec, "LockOn", "SwitchBias", "Target stickiness (higher = harder to switch)", 0, 0.4, 0.01)
            C.number(sec, "LockOn", "MinHold", "Minimum time on a target", 0, 2, 0.05, " s")
            C.bool(sec, "LockOn", "Retarget", "Switch if another target is clearly better", tg("Retarget"))
            C.number(sec, "LockOn", "Humanize", "Humanize (0 = robotic, 1 = soft and wobbly)", 0, 1, 0.05)
            C.number(sec, "LockOn", "MaxTurn", "Max camera turn speed (0 = unlimited)", 0, 3000, 10, " deg/s")
            C.number(sec, "LockOn", "CoverPenalty", "Smart: penalty for targets behind cover", 0, 2, 0.05)
            C.number(sec, "LockOn", "WEasy", "Smart: prefer slow / steady targets", 0, 1, 0.05)
            C.number(sec, "LockOn", "HeadBias", "Smart: head bonus (-1 body .. +1 head)", -1, 1, 0.05)
            C.number(sec, "LockOn", "LostGrace", "Keep aiming where a target ducked out of sight", 0, 2, 0.05, " s")
            C.number(sec, "LockOn", "ReacquireDelay", "Pause before locking a new target", 0, 1, 0.05, " s")
            C.bool(sec, "LockOn", "UseProfiles", "Use saved per-weapon profiles", tg("UseProfiles"))
            UI:CreateInfo(sec, "Per-weapon profile: hold a tool, tune bullet speed / lead / smoothing / drop, then save. Whenever that tool is held its values replace the global ones.")
            local sp = UI:CreateButton(sec, "Save aim profile for the tool I'm holding", Config.Colors.Accent)
            table.insert(State.Connections, sp.MouseButton1Click:Connect(function()
                local L = State.Features.LockOn
                if type(L.SaveProfile) ~= "function" then Notify("Weapon profiles aren't available in this build") return end
                local okP, res = pcall(L.SaveProfile)
                if okP and res then State.Store.aimprof = C.copy(L.Profiles) SaveStore() end
            end))
            local cp = UI:CreateButton(sec, "Clear the profile of the tool I'm holding", Config.Colors.Header)
            table.insert(State.Connections, cp.MouseButton1Click:Connect(function()
                local L = State.Features.LockOn
                if type(L.ClearProfile) ~= "function" then Notify("Weapon profiles aren't available in this build") return end
                local okP, res = pcall(L.ClearProfile)
                if okP then
                    if res then State.Store.aimprof = C.copy(L.Profiles) SaveStore() else Notify("No saved profile for the tool you're holding") end
                end
            end))
        end
        do -- ESP and FOV circle
            local sec = UI:CreateSection(visPage, "ESP extras  -  performance, colors, detail (only you see this)", false)
            UI:CreateInfo(sec, "All of this is drawn on YOUR screen only; other players never see ESP or the FOV circle.")
            C.enum(sec, "Esp", "Perf", "Performance (how often far players redraw)", C.ENUMS.Esp.Perf)
            C.enum(sec, "Esp", "ColorMode", "Color players by", C.ENUMS.Esp.ColorMode)
            C.bool(sec, "Esp", "CornerBox", "Corner brackets instead of full boxes", tg("CornerBox"))
            C.bool(sec, "Esp", "HpText", "Show health number", tg("HpText"))
            C.bool(sec, "Esp", "VisCheck", "Tint boxes white when in line of sight", tg("VisCheck"))
            C.bool(sec, "Esp", "FadeFar", "Fade far players", tg("FadeFar"))
            C.number(sec, "Esp", "DetailDist", "Full detail within", 50, 1500, 10, " studs")
            C.number(sec, "Esp", "ChamsMax", "Max glow outlines at once", 1, 30, 1)
            C.number(sec, "Esp", "ArrowRadius", "Off-screen arrow ring size", 0.25, 0.48, 0.01)
            C.bool(sec, "FovDraw", "LockColor", "FOV circle turns yellow while locked on", tg("LockColor"))
        end
        do -- TRIGGER
            local sec = UI:CreateSection(trigPage, "Trigger extras  -  bursts, jitter, accuracy", false)
            UI:CreateInfo(sec, "The clicks are real, so other players see the shots your tool fires. The settings themselves are on your side only.")
            C.number(sec, "Trigger", "Jitter", "Random extra reaction time", 0, 200, 1, " ms")
            C.number(sec, "Trigger", "Burst", "Shots per burst (0 = no limit)", 0, 20, 1)
            C.number(sec, "Trigger", "BurstPause", "Pause between bursts", 0, 2000, 10, " ms")
            C.number(sec, "Trigger", "HoldBurst", "Hold mode: release after (0 = never)", 0, 3000, 10, " ms")
            C.number(sec, "Trigger", "MinConf", "Skip uncertain team verdicts below", 0, 0.9, 0.05)
            C.bool(sec, "Trigger", "HeadOnly", "Only fire when aimed at the head", tg("HeadOnly"))
        end
    end)

    -- ============ AIM UPGRADES: seven separate toggles (engine = State.AimU in part 2; every setting is a LockOn field, so it also shows in Settings > Advanced and is remembered) ============
    safe("Aim upgrades", function()
        local C, AU = State.AdvCore, State.AimU
        if not (C and AU) then return end
        local function tg(n) return "AU_" .. n end
        local sec = UI:CreateSection(aimPage, "Aim upgrades  -  seven separate toggles", true)
        UI:CreateInfo(sec, "Each upgrade is its own switch (1, 2, 4, 6 start ON; 3, 5, 7 start OFF). They only change which target YOUR camera follows and how YOUR camera moves; the only thing other players can see is your character turning to face the target. Upgrades 3, 5 and 7 work while the aim lock is ON.")
        local function setT(l, t) if l.Text ~= t then l.Text = t end end
        -- 1
        C.bool(sec, "LockOn", "SmartScore", "1. Smart target score", tg("SmartScore"))
        UI:CreateInfo(sec, "Scores each enemy on closeness to your crosshair, distance, low health, whether they look toward you, visibility and 'hurt me recently'. Sticky: keeps the current target until a rival scores clearly higher. Used when 'Target by' is SMART. (Damage you dealt cannot be seen from here, so it is not scored.)")
        C.number(sec, "LockOn", "SSMargin", "Switch margin (rival must beat current by)", 0, 1, 0.01)
        C.enum(sec, "LockOn", "SSPreset", "Weights preset", C.ENUMS.LockOn.SSPreset)
        -- 2
        C.bool(sec, "LockOn", "MoveLearn", "2. Movement learning", tg("MoveLearn"))
        local lblMove = UI:CreateInfo(sec, "Learns strafe / stop-and-go from the target's recent sideways speed and leads the next reversal instead of a straight line. Only used once it is confident; needs lead (Predict or bullet speed) above 0.")
        C.number(sec, "LockOn", "MLConf", "Confidence needed", 0.2, 0.95, 0.05)
        C.number(sec, "LockOn", "MLMemory", "Memory", 1, 10, 0.5, " s")
        -- 3
        C.bool(sec, "LockOn", "AutoCal", "3. Auto bullet calibration", tg("AutoCal"))
        local lblCal = UI:CreateInfo(sec, "When you click with a tool and a fast part appears near it, measures its speed (and drop, if it is physics-driven) and saves the average to that weapon's profile. Hitscan weapons show nothing, so it stays silent. Needs the lock ON and real-game testing.")
        -- 4
        C.bool(sec, "LockOn", "CurveAim", "4. Human-curve aim", tg("CurveAim"))
        UI:CreateInfo(sec, "Camera follows an eased curve with a small sideways arc and a reaction delay on each NEW target, never past the target. Replaces the plain Smoothing slider while ON (OFF = your old smoothing, unchanged). Your character still turns to face the target at once.")
        C.enum(sec, "LockOn", "CurveStyle", "Style", C.ENUMS.LockOn.CurveStyle)
        C.number(sec, "LockOn", "CurveReactMs", "Reaction delay on a new target", 0, 400, 10, " ms")
        C.number(sec, "LockOn", "CurveArc", "Arc size", 0, 1, 0.05)
        -- 5
        C.bool(sec, "LockOn", "RecoilComp", "5. Recoil compensation", tg("RecoilComp"))
        UI:CreateInfo(sec, "While you hold fire with a tool, counters camera kick that did not come from your mouse. Camera only. Experimental: some games rebuild the camera every frame and may fight it.")
        C.number(sec, "LockOn", "RcStrength", "Strength", 0, 100, 5, " %")
        C.number(sec, "LockOn", "RcRecovery", "Recovery (0 = instant, 1 = soft)", 0, 1, 0.05)
        -- 6
        C.bool(sec, "LockOn", "VisRay", "6. Visibility raycast", tg("VisRay"))
        UI:CreateInfo(sec, "Raycasts from your camera to head, torso, root and limbs (ignores you, hats, see-through and non-solid parts) and aims at a part you can actually see. Walls: with the 'Wall check' setting ON hidden players are skipped; OFF still aims through walls at your preferred part.")
        C.enum(sec, "LockOn", "VrPart", "Part preference (when 'Aim at' is Auto)", C.ENUMS.LockOn.VrPart)
        C.number(sec, "LockOn", "VrBudget", "Max raycasts per frame (cached 0.1 s)", 1, 40, 1)
        -- 7
        C.bool(sec, "LockOn", "AutoTune", "7. Auto-tune stats", tg("AutoTune"))
        local lblTune = UI:CreateInfo(sec, "Counts, on your side only: time on a target, time aimed within 2 degrees, time to acquire, and your own clicks while locked (no hit claims). Every 60 s of lock activity it suggests a setting.")
        local ap = UI:CreateButton(sec, "Apply suggestion", Config.Colors.Accent)
        table.insert(State.Connections, ap.MouseButton1Click:Connect(function()
            local okA, res = pcall(AU.Apply)
            Notify((okA and res) and "Suggestion applied" or "No suggestion waiting")
        end))
        C.bool(sec, "LockOn", "ATApply", "Apply suggestions automatically", tg("ATApply"))
        task.spawn(function()
            while State.Active and sec.Parent do
                pcall(function()
                    setT(lblMove, "2. " .. AU.St.Move)
                    setT(lblCal, "3. " .. AU.St.Cal)
                    setT(lblTune, "7. " .. AU.St.Tune)
                end)
                task.wait(0.5)
            end
        end)
    end)

    safe("Spin, Black hole", function()
    -- TORNADO SPIN: your character spins fast (root rotation replicates).
    local secSpin = UI:CreateSection(bodyPage, "Tornado spin", true)
    UI:CreateInfo(secSpin, "Spins your whole character. Everyone sees it. Turn Fly off first.")
    local spinBtn = UI:CreateButton(secSpin, "Tornado spin: OFF", Color3.fromRGB(60, 130, 190))
    table.insert(State.Connections, spinBtn.MouseButton1Click:Connect(function()
        local on = ToggleSpin()
        spinBtn.Text = on and "Tornado spin: ON" or "Tornado spin: OFF"
    end))
    UI:CreateSlider(secSpin, "Spin speed (deg per frame)", 5, 90, 30, function(v) State.Features.Spin.Speed = v end)

    -- BLACK HOLE: loose map objects spiral in around you (only parts you simulate replicate).
    local secHole = UI:CreateSection(worldPage, "Black hole  -  pull objects into orbit", false)
    UI:CreateInfo(secHole, "Loose objects near you spiral in and orbit you at ~6 studs. Only parts your machine owns move for everyone - the count below shows how many.")
    State.Features.BlackHole.StatusLabel = UI:CreateInfo(secHole, "turn Black hole ON to see counts")
    local holeBtn = UI:CreateButton(secHole, "Black hole: OFF", Color3.fromRGB(70, 50, 150))
    table.insert(State.Connections, holeBtn.MouseButton1Click:Connect(function()
        local on = ToggleBlackHole()
        holeBtn.Text = on and "Black hole: ON" or "Black hole: OFF"
    end))
    UI:CreateSlider(secHole, "Reach (studs)", 20, 150, 70, function(v) State.Features.BlackHole.Reach = v end)
    UI:CreateSlider(secHole, "Max objects", 5, 100, 50, function(v) State.Features.BlackHole.Max = v end)
    end) -- spin / black hole

    -- ============ ROUND-3 CONTROLS: extras for parts 1-3 (each block only builds if its feature exists in this build) ============
    safe("Round-3 controls", function()
        local C = State.AdvCore
        if not C then return end
        local F = State.Features
        local function tg(n) return "R3_" .. n end
        local function isFn(x) return type(x) == "function" end
        local function playerItems()
            local items = {}
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer then items[#items + 1] = pl.DisplayName .. " (@" .. pl.Name .. ")" end
            end
            return items
        end
        local function playerFor(label)
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer and (pl.DisplayName .. " (@" .. pl.Name .. ")") == label then return pl end
            end
            return nil
        end
        local pickers = {}
        local function newPicker(sec, placeholder, onPick)
            local dd = UI:CreateDropdown(sec, placeholder, onPick)
            dd:SetItems(playerItems())
            pickers[#pickers + 1] = dd
            return dd
        end
        local function refillPickers() for _, dd in ipairs(pickers) do pcall(dd.SetItems, dd, playerItems()) end end
        table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.defer(refillPickers) end))
        table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.defer(refillPickers) end))
        -- a toggle row that follows a feature's own On flag (the feature may refuse to start)
        local function flagToggle(sec, key, label, tbl, flag, fnCall)
            local obj
            obj = UI:CreateToggle(sec, key, label, tbl[flag] == true, function(on)
                if (tbl[flag] == true) ~= on then pcall(fnCall, on) end
                obj:Set(tbl[flag] == true)
            end)
            return obj
        end

        do -- DODGE extras
            local D = F.Dodge
            local sec = UI:CreateSection(dodgePage, "Dodge extras  -  detectors, learning, replay", false)
            UI:CreateInfo(sec, "Dodging moves your REAL body, so everyone sees the dodges. The detector settings, the learning and the debug lines are on your side only.")
            C.bool(sec, "Dodge", "Hitscan", "Watch for instant-hit guns (tracers, shot sounds, flashes)", tg("Hitscan"))
            C.bool(sec, "Dodge", "WorldSounds", "Also listen to shot sounds from the world (not tied to a player)", tg("WorldSounds"))
            C.bool(sec, "Dodge", "Adaptive", "Learn how early to dodge from being hit", tg("Adaptive"))
            C.bool(sec, "Dodge", "AvoidHazards", "Never dodge onto lava / kill bricks", tg("AvoidHazards"))
            C.bool(sec, "Dodge", "PingComp", "React earlier by my ping", tg("DPing"))
            C.bool(sec, "Dodge", "Learning", "Remember projectile types", tg("Learning"))
            C.bool(sec, "Dodge", "DrawDebug", "Draw red debug lines to incoming parts (only you see them)", tg("DrawDebug"))
            C.number(sec, "Dodge", "SoundRange", "How far a shot sound counts", 40, 400, 10, " studs")
            C.number(sec, "Dodge", "ReplayMax", "Replay log length", 10, 100, 1, " entries")
            local out = UI:CreateInfo(sec, "Replay / learned / self-check results show here.")
            local shown = {}
            local function run(title, fnName)
                local api = State.DodgeAPI
                if type(api) ~= "table" or not isFn(api[fnName]) then out.Text = "Not available in this build." return end
                local okA, res = pcall(api[fnName])
                if not okA then out.Text = "Failed: " .. tostring(res):sub(1, 140) return end
                local lines = {}
                if type(res) == "table" then for i, l in ipairs(res) do if i > 40 then break end lines[#lines + 1] = tostring(l):sub(1, 170) end end
                shown = lines
                out.Text = title .. "\n" .. (#lines > 0 and table.concat(lines, "\n") or "(nothing yet)")
            end
            local b1 = UI:CreateButton(sec, "Self-check detectors (reports what they saw in the last 10 s)", Config.Colors.Accent)
            table.insert(State.Connections, b1.MouseButton1Click:Connect(function() run("SELF-CHECK", "SelfCheck") end))
            local b2 = UI:CreateButton(sec, "Show dodge replay log", Config.Colors.Header)
            table.insert(State.Connections, b2.MouseButton1Click:Connect(function() run("REPLAY", "Replay") end))
            local b3 = UI:CreateButton(sec, "Show learned projectiles", Config.Colors.Header)
            table.insert(State.Connections, b3.MouseButton1Click:Connect(function() run("LEARNED", "Learned") end))
            local b4 = UI:CreateButton(sec, "Copy the text above to the clipboard", Config.Colors.Header)
            table.insert(State.Connections, b4.MouseButton1Click:Connect(function()
                if type(setclipboard) ~= "function" then Notify("No clipboard in this executor") return end
                Notify(pcall(setclipboard, table.concat(shown, "\n")) and "Text copied" or "Clipboard copy failed")
            end))
            local b5 = UI:CreateButton(sec, "Clear replay and learned data", Config.Colors.Danger)
            table.insert(State.Connections, b5.MouseButton1Click:Connect(function()
                local api = State.DodgeAPI
                if type(api) == "table" and isFn(api.Clear) then pcall(api.Clear) shown = {} out.Text = "cleared" Notify("Dodge data cleared") end
            end))
        end

        do -- INVISIBILITY extras
            local I = F.Invis
            if type(I) == "table" then
                local sec = UI:CreateSection(bodyPage, "Invisibility extras", false)
                UI:CreateInfo(sec, "EVERYONE sees you vanish (your real body is parked and a held tool goes back to your backpack). The see-through copy, camera and the status line below exist only on your screen.")
                C.bool(sec, "Invis", "UnequipTools", "Put my held tool away while hidden", tg("UnequipTools"))
                C.bool(sec, "Invis", "FollowTeleport", "If the game teleports my body, move the copy too", tg("FollowTeleport"))
                C.bool(sec, "Invis", "KeepOnRespawn", "Hide again automatically after I respawn", tg("KeepOnRespawn"))
                local st = UI:CreateInfo(sec, tostring(I.Status or "not hidden"))
                I.StatusLabel = st
            end
        end

        do -- TORNADO SPIN extras
            if type(F.Spin) == "table" then
                local sec = UI:CreateSection(bodyPage, "Tornado spin extras  (everyone sees these)", false)
                UI:CreateInfo(sec, "Your real character does this, so EVERYONE sees it.")
                C.bool(sec, "Spin", "Wave", "Wave: spin back and forth like a drunk top", tg("Wave"))
                C.bool(sec, "Spin", "Bob", "Bob up and down while spinning", tg("Bob"))
                C.number(sec, "Spin", "BobHeight", "Bob height", 0.5, 8, 0.5, " studs")
            end
        end

        do -- BLACK HOLE extras
            if type(F.BlackHole) == "table" then
                local sec = UI:CreateSection(worldPage, "Black hole extras", false)
                UI:CreateInfo(sec, "Only parts your machine owns move for everyone; the pattern and radius are your settings.")
                C.enum(sec, "BlackHole", "Mode", "Pattern", C.ENUMS.BlackHole.Mode)
                C.number(sec, "BlackHole", "Radius", "Orbit radius", 2, 30, 1, " studs")
                C.number(sec, "BlackHole", "Spin", "Swirl speed", 5, 80, 1)
                C.bool(sec, "BlackHole", "Toss", "Toss parts outward when it stops", tg("Toss"))
            end
        end

        do -- FLY extras
            local FL = F.Fly
            if type(FL) == "table" then
                local sec = UI:CreateSection(movePage, "Fly extras", false)
                if typeof(FL.SprintKey) == "EnumItem" then
                    UI:CreateKeybind(sec, "Fly sprint key (hold to boost)", FL.SprintKey, function(k) FL.SprintKey = k end)
                end
                C.number(sec, "Fly", "SprintMult", "Sprint speed multiplier", 1.5, 6, 0.1, "x")
            end
        end

        do -- MOUNT FLY settings (also listed in Settings > Advanced and remembered)
            local MFt = F.MountFly
            if type(MFt) == "table" then
                local sec = UI:CreateSection(movePage, "Mount fly settings", false)
                UI:CreateInfo(sec, "Sit on a horse / seat / vehicle, then switch Mount fly on. Other players only see the mount move if your client owns its physics (the status line under the toggle says whether it looks like it does).")
                C.number(sec, "MountFly", "Speed", "Speed", 10, 300, 5, " st/s")
                C.number(sec, "MountFly", "VSpeed", "Vertical speed", 5, 200, 5, " st/s")
                C.number(sec, "MountFly", "Smooth", "Smoothing (0 = snappy, 0.95 = floaty)", 0, 0.95, 0.05)
                C.bool(sec, "MountFly", "KeepUpright", "Keep upright (face the camera, no tipping)", tg("MF_KeepUpright"))
                C.bool(sec, "MountFly", "Hover", "Hover when idle (cancel gravity)", tg("MF_Hover"))
                C.bool(sec, "MountFly", "DismountStops", "Dismount stops fly (auto off when you leave the seat)", tg("MF_DismountStops"))
                C.bool(sec, "MountFly", "Arm", "Arm until mounted (stay on and start when you mount)", tg("MF_Arm"))
                C.bool(sec, "MountFly", "MoveWith", "Move mount with me (teleports / glides take the mount too)", tg("MF_MoveWith"))
            end
        end

        do -- SAFE NOCLIP: level control + settings (also listed in Settings > Advanced and remembered)
            local SX, SA = F.SafeNoclip, State.SafeNoclipAPI
            if type(SX) == "table" and type(SA) == "table" then
                local sec = UI:CreateSection(movePage, "Safe noclip  -  safety level and thresholds", true)
                C.number(sec, "SafeNoclip", "Level", "Safety level  (1 Light, 2 Basic, 3 Balanced, 4 Strict, 5 Paranoid)", 1, 5, 1)
                local nameLbl = UI:CreateInfo(sec, "")
                local descLbl = UI:CreateInfo(sec, "")
                local seen = SX.Level
                local function lvl() return math.clamp(math.floor(tonumber(SX.Level) or 3), 1, 5) end
                local function applyLevel(n) -- picking a level writes its preset into every individual setting (saved through the Advanced core)
                    n = math.clamp(math.floor(tonumber(n) or 3), 1, 5)
                    seen = n
                    for k, v in pairs(SA.Levels[n].f) do C.set("SafeNoclip", k, v) end
                    C.set("SafeNoclip", "Level", n)
                end
                local function refreshText()
                    local n = lvl()
                    nameLbl.Text = "Level " .. n .. ": " .. SA.Levels[n].name .. (SA.IsCustom() and "   -   Custom (you changed individual settings)" or "")
                    descLbl.Text = SA.Levels[n].desc
                end
                refreshText()
                UI:CreateInfo(sec, "Quick set:")
                local row = Create("Frame", {Size = UDim2.new(1, -10, 0, 30), BackgroundTransparency = 1, Parent = sec})
                Create("UIListLayout", {Parent = row, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
                for i = 1, 5 do
                    local b = Create("TextButton", {Size = UDim2.new(0.2, -4, 1, 0), BackgroundColor3 = Config.Colors.Header, Text = SA.Levels[i].name, TextColor3 = Config.Colors.Text, TextSize = 11, Font = Enum.Font.GothamMedium, LayoutOrder = i, Parent = row})
                    Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = b})
                    table.insert(State.Connections, b.MouseButton1Click:Connect(function() applyLevel(i) refreshText() end))
                end
                task.spawn(function() -- a level picked on the slider (or in Settings > Advanced) applies its preset here
                    while State.Active and nameLbl.Parent do
                        pcall(function()
                            if SX.Level ~= seen then applyLevel(SX.Level) end
                            refreshText()
                        end)
                        task.wait(0.25)
                    end
                end)
                UI:CreateInfo(sec, "Each level sets the thresholds below; you can still change any of them (the label then says Custom). Your noclip and every safety return are real moves of your character, so other players see them.")
                C.number(sec, "SafeNoclip", "VoidDepth", "Void depth: no ground within this = ground lost", 10, 300, 5, " studs")
                C.number(sec, "SafeNoclip", "Grace", "Grace period before pulling you back", 0.2, 3, 0.1, " s")
                C.bool(sec, "SafeNoclip", "StayOnGround", "Stay on ground (do not sink into the floor)", tg("SN_StayOnGround"))
                C.number(sec, "SafeNoclip", "HoverHeight", "Hover height (soft ground range)", 3, 8, 0.5, " studs")
                C.bool(sec, "SafeNoclip", "FlyThroughWalls", "Fly through walls (lets you go below the floor)", tg("SN_FlyThroughWalls"))
                C.bool(sec, "SafeNoclip", "DetSpeed", "Detect speed spikes", tg("SN_DetSpeed"))
                C.number(sec, "SafeNoclip", "MaxSpeed", "Max speed", 30, 400, 5, " st/s")
                C.bool(sec, "SafeNoclip", "DetJump", "Detect sudden position jumps", tg("SN_DetJump"))
                C.number(sec, "SafeNoclip", "MaxJump", "Max jump in one frame", 30, 1000, 10, " studs")
                C.bool(sec, "SafeNoclip", "DetFall", "Brake rapid falls with no ground", tg("SN_DetFall"))
                C.number(sec, "SafeNoclip", "FallBrake", "Fall brake speed", 20, 200, 5, " st/s")
                C.bool(sec, "SafeNoclip", "DetStuck", "Detect being stuck inside terrain / big solids", tg("SN_DetStuck"))
                C.bool(sec, "SafeNoclip", "DetRange", "Detect leaving the map range", tg("SN_DetRange"))
                C.number(sec, "SafeNoclip", "MaxRange", "Max range from your start spot", 500, 20000, 100, " studs")
                C.bool(sec, "SafeNoclip", "DetDamage", "Turn off after 3 damage ticks in 3 s inside walls", tg("SN_DetDamage"))
                C.number(sec, "SafeNoclip", "AutoOff", "Auto turn off after (0 = never)", 0, 600, 5, " s")
                C.bool(sec, "SafeNoclip", "OffOnRespawn", "Turn off on respawn", tg("SN_OffOnRespawn"))
                C.bool(sec, "SafeNoclip", "NeedGround", "Paranoid: noclip pauses without ground within 12 studs", tg("SN_NeedGround"))
                C.bool(sec, "SafeNoclip", "ReturnAll", "Paranoid: return to ground memory on any anomaly", tg("SN_ReturnAll"))
                C.bool(sec, "SafeNoclip", "Hud", "Show the safety ping on screen (small HUD label)", tg("SN_Hud"))
            end
        end

        do -- TELEKINESIS + LIMB RAIN extras
            if type(F.Telekinesis) == "table" and F.Telekinesis.ThrowSpeed ~= nil then
                local sec = UI:CreateSection(worldPage, "Telekinesis throw  (objects you own fly for everyone)", false)
                C.bool(sec, "Telekinesis", "ThrowOnClick", "Left click hurls grabbed objects at my mouse", tg("ThrowOnClick"))
                C.number(sec, "Telekinesis", "ThrowSpeed", "Throw speed", 20, 600, 10, " st/s")
                C.number(sec, "Telekinesis", "ThrowCount", "Objects per throw", 1, 20, 1)
            end
            if type(F.Troll) == "table" and F.Troll.RainHold ~= nil then
                local sec = UI:CreateSection(targetPage, "Limb rain safety", false)
                UI:CreateInfo(sec, "Limb rain uses your own character's parts, so everyone sees it.")
                C.bool(sec, "Troll", "RainSafe", "Safe mode: put my character back to safety between drops", tg("RainSafe"))
                C.number(sec, "Troll", "RainHold", "Hold time per drop", 0.5, 5, 0.1, " s")
            end
        end

        do -- AIM extras: HUD / markers / spectate (client only)
            local L = F.LockOn
            if type(L) == "table" and isFn(L.ToggleHud) then
                local sec = UI:CreateSection(aimPage, "Target HUD, markers, spectate  -  only you see this", false)
                UI:CreateInfo(sec, "All three are drawn on YOUR screen only. Spectate moves your camera to follow the target, which fights the aim-lock camera: turn Aim lock OFF before using it.")
                flagToggle(sec, "R3_Hud", "Target list HUD (nearest enemies, locked one highlighted)", L, "HudOn", function() return L.ToggleHud() end)
                flagToggle(sec, "R3_Markers", "World markers (last seen / hit you / down)", L, "MarkersOn", function() return L.ToggleMarkers() end)
                flagToggle(sec, "R3_Spectate", "Spectate the target (camera follows them)", L, "SpectateOn", function(on)
                    if on and L.On then Notify("Spectate fights the aim-lock camera - turn Aim lock off first if the view jumps") end
                    return L.ToggleSpectate()
                end)
                local stopB = UI:CreateButton(sec, "Turn all three off", Config.Colors.Header)
                table.insert(State.Connections, stopB.MouseButton1Click:Connect(function()
                    if isFn(L.StopExtras) then pcall(L.StopExtras) end
                    for _, k in ipairs({"R3_Hud", "R3_Markers", "R3_Spectate"}) do if State.Toggles[k] then State.Toggles[k]:Set(false) end end
                end))
                C.bool(sec, "LockOn", "AutoPickHurt", "Prefer whoever hurt me most recently (needs 'Learn enemies from who hurts me')", tg("AutoPickHurt"))
                C.number(sec, "LockOn", "HudMax", "HUD rows", 3, 12, 1)
                C.enum(sec, "LockOn", "HudSide", "HUD side", C.ENUMS.LockOn.HudSide)
                C.number(sec, "LockOn", "HudSize", "HUD text size", 10, 20, 1)
                C.number(sec, "LockOn", "MarkerSecs", "Markers stay for", 2, 30, 1, " s")
            end
        end

        do -- TEAMS: learned weights
            local sec = UI:CreateSection(teamPage, "Learned team weights  -  how much each signal is trusted", false)
            UI:CreateInfo(sec, "The team engine learns which signals (team name, color, spawn, tag...) are right in this game. Pick a player to see every signal, what it says and its trust. Only you see this.")
            local out = UI:CreateInfo(sec, "pick a player below")
            newPicker(sec, "explain a player's team verdict", function(label)
                local pl = playerFor(label)
                if not pl then return end
                local okE, txt = pcall(function() return LockTeamExplain(pl) end)
                out.Text = okE and tostring(txt):sub(1, 1500) or "could not explain (see F9)"
            end)
            local rb = UI:CreateButton(sec, "Reset learned team weights", Config.Colors.Danger)
            table.insert(State.Connections, rb.MouseButton1Click:Connect(function()
                local okR = pcall(function() LockTeamCache.ResetW() end)
                Notify(okR and "Learned team weights reset" or "Can't reset: not available in this build")
            end))
        end

        do -- WHITELIST (players the troll tools skip)
            local WL = F.Whitelist
            if type(WL) == "table" and isFn(State.WLSetEnabled) then
                local sec = UI:CreateSection(playerPage, "Whitelist  -  players your troll tools skip", true)
                UI:CreateInfo(sec, "Listed players are skipped by your fling, juggle, limb rain, combo and other player-targeting tools. Matches Name and DisplayName. It is saved and kept when you reset settings.")
                local label
                local function refreshWL()
                    local names = {}
                    for _, pl in ipairs(Players:GetPlayers()) do
                        if pl ~= Players.LocalPlayer and isFn(State.WLHas) then
                            local okH, has = pcall(State.WLHas, pl)
                            if okH and has then names[#names + 1] = pl.DisplayName end
                        end
                    end
                    local txt = isFn(State.WLText) and select(2, pcall(State.WLText)) or ""
                    label.Text = "protected right now: " .. (#names > 0 and table.concat(names, ", ") or "nobody") .. "\nlist: " .. ((type(txt) == "string" and txt ~= "") and txt or "(empty)")
                end
                local t1
                t1 = UI:CreateToggle(sec, "WLEnabled", "Whitelist enabled", WL.Enabled ~= false, function(on) pcall(State.WLSetEnabled, on) t1:Set(on) end)
                if isFn(State.WLSetFriends) then
                    local t2
                    t2 = UI:CreateToggle(sec, "WLFriends", "Treat my Roblox friends as protected", WL.Friends == true, function(on)
                        pcall(State.WLSetFriends, on) t2:Set(on) refreshWL()
                    end)
                end
                label = UI:CreateInfo(sec, "")
                if isFn(State.WLToggle) then
                    newPicker(sec, "pick a player to add / remove", function(lbl)
                        local pl = playerFor(lbl)
                        if not pl then return end
                        local okT, listed = pcall(State.WLToggle, pl)
                        Notify(pl.DisplayName .. (okT and listed and " added to the whitelist" or " removed from the whitelist"))
                        refreshWL()
                    end)
                end
                if isFn(State.WLSetNames) then
                    local box = UI:CreateTextBox(sec, "names, comma separated (Name or DisplayName)")
                    box.Text = isFn(State.WLText) and tostring(select(2, pcall(State.WLText)) or "") or ""
                    table.insert(State.Connections, box.FocusLost:Connect(function()
                        pcall(State.WLSetNames, tostring(box.Text or ""):sub(1, 400))
                        if isFn(State.WLText) then local okX, tx = pcall(State.WLText) if okX then box.Text = tostring(tx) end end
                        refreshWL()
                    end))
                end
                refreshWL()
                table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.delay(1, refreshWL) end))
                table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.delay(0.5, refreshWL) end))
            end
        end

        do -- SHOW-OFF MOVES (own body: everyone sees them)
            if isFn(Features.TogglePogo) or isFn(Features.ToggleStilts) or isFn(Features.ToggleMoonwalk) or isFn(Features.ToggleCopycat) then
                local sec = UI:CreateSection(movePage, "Show-off moves  -  EVERYONE sees these (your own character)", false)
                UI:CreateInfo(sec, "Pogo, stilts, moonwalk and copycat all use your own real character, so every player sees them. Nothing here is client-only.")
                local keys = {}
                local function fun(key, label, feat, fnName, withTarget)
                    local T = F[feat]
                    if type(T) ~= "table" or not isFn(Features[fnName]) then return end
                    keys[#keys + 1] = key
                    local obj
                    obj = UI:CreateToggle(sec, key, label, T.On == true, function(on)
                        if withTarget then
                            local tgt = withTarget()
                            if on and not tgt then Notify("Pick a player to copy first") obj:Set(false) return end
                            pcall(Features[fnName], Features, on, tgt)
                        else
                            pcall(Features[fnName], Features, on)
                        end
                        obj:Set(T.On == true)
                    end)
                end
                fun("Pogo", "Pogo (bounce on every landing)", "Pogo", "TogglePogo")
                C.number(sec, "Pogo", "Power", "Pogo power", 10, 300, 5)
                C.number(sec, "Pogo", "Cooldown", "Pogo time between bounces", 0.1, 1, 0.05, " s")
                fun("Stilts", "Stilts (walk tall)", "Stilts", "ToggleStilts")
                C.number(sec, "Stilts", "Height", "Stilt height", 0, 40, 1, " studs")
                fun("Moonwalk", "Moonwalk (glide backwards)", "Moonwalk", "ToggleMoonwalk")
                C.number(sec, "Moonwalk", "Turn", "Moonwalk turn speed", 0.05, 1, 0.05)
                local ccTarget
                if type(F.Copycat) == "table" and isFn(Features.ToggleCopycat) then
                    newPicker(sec, "copycat: pick the player to copy", function(lbl) ccTarget = playerFor(lbl) end)
                    fun("Copycat", "Copycat (mirror that player's moves)", "Copycat", "ToggleCopycat", function() return ccTarget end)
                    C.number(sec, "Copycat", "Range", "Copycat range", 10, 300, 5, " studs")
                end
                local stopB = UI:CreateButton(sec, "Stop all show-off moves", Config.Colors.Danger)
                table.insert(State.Connections, stopB.MouseButton1Click:Connect(function()
                    if isFn(State.FunStopAll) then pcall(State.FunStopAll) end
                    for _, k in ipairs(keys) do if State.Toggles[k] then State.Toggles[k]:Set(false) end end
                end))
            end
        end

        do -- FOLLOW / ORBIT a player (own real character: everyone sees it)
            local api = State.FollowAPI
            if type(api) == "table" and isFn(api.Toggle) and type(api.State) == "table" then
                local Z = api.State
                local sec = UI:CreateSection(targetPage, "Follow / Orbit a player  -  EVERYONE sees you do it", false)
                UI:CreateInfo(sec, "Your own real character walks after (Follow) or circles (Orbit) the picked player. Handy for testing in your own game.")
                local pickLbl = UI:CreateInfo(sec, "target: " .. ((type(Z.Name) == "string" and Z.Name ~= "") and Z.Name or "nobody"))
                newPicker(sec, "pick a player to follow", function(lbl)
                    local pl = playerFor(lbl)
                    if pl and isFn(api.Set) then pcall(api.Set, "Name", pl.Name) pickLbl.Text = "target: " .. pl.Name end
                end)
                C.enum(sec, "Follow", "Mode", "Mode", C.ENUMS.Follow.Mode)
                C.number(sec, "Follow", "Dist", "Follow distance", 2, 40, 1, " studs")
                C.number(sec, "Follow", "Radius", "Orbit radius", 3, 80, 1, " studs")
                C.number(sec, "Follow", "Speed", "Orbit speed (negative = other way)", -6, 6, 0.25, " rad/s")
                C.number(sec, "Follow", "Height", "Orbit height", -5, 30, 1, " studs")
                local fb = UI:CreateButton(sec, "Start following / orbiting", Config.Colors.Accent)
                local fst = UI:CreateInfo(sec, "off")
                table.insert(State.Connections, fb.MouseButton1Click:Connect(function()
                    if (type(Z.Name) ~= "string" or Z.Name == "") and not Z.On then Notify("Pick a player first") return end
                    pcall(api.Toggle, Z.Name)
                    fb.Text = Z.On and "Stop following / orbiting" or "Start following / orbiting"
                end))
                task.spawn(function()
                    while State.Active do
                        task.wait(0.5)
                        if targetPage.Visible then
                            fst.Text = tostring(Z.Status or "off")
                            fb.Text = Z.On and "Stop following / orbiting" or "Start following / orbiting"
                        end
                    end
                end)
            end
        end
    end)

    -- ============ ROUND-6 CONTROLS: round-5 additions (each part only builds if its feature exists) ============
    safe("Round-6 controls", function()
        local C = State.AdvCore
        if not C then return end
        local F = State.Features
        local function tg(n) return "R6_" .. n end
        local function isFn(x) return type(x) == "function" end
        local function poll(page, dt, fn)
            task.spawn(function()
                while State.Active do
                    if page.Visible then pcall(fn) end
                    task.wait(dt)
                end
            end)
        end
        -- a toggle that follows a feature's own On flag (the feature may refuse to start)
        local function flagTgl(sec, key, label, tbl, flag, fnCall, page)
            local obj
            obj = UI:CreateToggle(sec, key, label, tbl[flag] == true, function(on)
                if (tbl[flag] == true) ~= on then pcall(fnCall) end
                obj:Set(tbl[flag] == true)
            end)
            poll(page, 1, function() if obj.Active ~= (tbl[flag] == true) then obj:Set(tbl[flag] == true) end end)
            return obj
        end

        safe("R6 NPC targets", function()
            local N = F.Npc
            if type(N) ~= "table" or N.Include == nil then return end
            local sec = UI:CreateSection(aimPage, "NPC targets  -  only you see this", false)
            UI:CreateInfo(sec, "Treat non-player characters (monsters, training dummies placed in the map) as extra targets. Only your own aim, ESP and trigger read them; nothing is sent to anyone and the NPCs are never touched.")
            C.bool(sec, "Npc", "Include", "Include NPCs as targets (master switch)", tg("NpcInclude"))
            C.bool(sec, "Npc", "Aim", "Aim lock may pick NPCs", tg("NpcAim"))
            C.bool(sec, "Npc", "Esp", "ESP draws NPCs", tg("NpcEsp"))
            C.bool(sec, "Npc", "Trigger", "Trigger bot fires at NPCs", tg("NpcTrigger"))
            C.bool(sec, "Npc", "Hud", "Target list and markers include NPCs", tg("NpcHud"))
            C.text(sec, "Npc", "Filter", "Only NPCs whose name contains (blank = all)")
            C.number(sec, "Esp", "NpcColor", "NPC colour in ESP")
            local cnt = UI:CreateInfo(sec, "NPCs tracked right now: 0")
            poll(aimPage, 1, function() cnt.Text = "NPCs tracked right now: " .. tostring(N.Count or 0) end)
        end)

        safe("R6 aim ring", function()
            local L = F.LockOn
            if type(L) ~= "table" or L.RingOn == nil then return end
            local sec = UI:CreateSection(aimPage, "Aim ring, label and lock sound  -  only you see/hear this", false)
            UI:CreateInfo(sec, "The ring, dot and name label are drawn on your screen only. The lock sound plays on your machine only.")
            C.bool(sec, "LockOn", "RingOn", "Aim ring around the target", tg("RingOn"))
            C.number(sec, "LockOn", "RingSize", "Ring size", nil, nil, nil, " px")
            C.number(sec, "LockOn", "RingThick", "Ring thickness")
            C.number(sec, "LockOn", "RingColorIdx", "Ring and dot colour")
            C.bool(sec, "LockOn", "DotOn", "Aim ring: centre dot", tg("DotOn"))
            C.bool(sec, "LockOn", "LabelOn", "Aim ring: name / studs / HP label", tg("LabelOn"))
            C.number(sec, "LockOn", "LabelSize", "Label text size")
            C.bool(sec, "LockOn", "LockSound", "Lock sound when a new target is grabbed", tg("LockSound"))
            C.enum(sec, "LockOn", "LockSoundKind", "Lock sound kind", C.ENUMS.LockOn.LockSoundKind)
            C.number(sec, "LockOn", "LockSoundVol", "Lock sound volume")
        end)

        safe("R6 ESP look + trigger sound", function()
            if type(F.Esp) == "table" and F.Esp.TeamColor ~= nil then
                local sec = UI:CreateSection(visPage, "ESP colours and look  -  only you see this", false)
                C.number(sec, "Esp", "TeamColor", "Teammate colour")
                C.number(sec, "Esp", "EnemyColor", "Enemy colour")
                C.number(sec, "Esp", "LockedColor", "Aim-locked target colour")
                C.number(sec, "Esp", "NpcColor", "NPC colour")
                C.number(sec, "Esp", "TextSize", "Name text size")
                C.number(sec, "Esp", "Thickness", "Box / tracer line thickness")
                C.number(sec, "Esp", "ChamFill", "Chams fill (1 = outline only)")
            end
            if type(F.Trigger) == "table" and F.Trigger.Sound ~= nil then
                local sec = UI:CreateSection(trigPage, "Trigger sound  -  only you hear this", false)
                C.bool(sec, "Trigger", "Sound", "Trigger sound: soft tick each time it fires", tg("TrigSound"))
            end
        end)

        safe("R6 crosshair", function()
            local X = F.Crosshair
            if type(X) ~= "table" or not isFn(X.Toggle) then return end
            local sec = UI:CreateSection(visPage, "Crosshair  -  only you see it", false)
            UI:CreateInfo(sec, "A crosshair drawn on your own screen (needs the executor's Drawing library). Nobody else sees it.")
            flagTgl(sec, tg("CrossOn"), "Crosshair: show it", X, "On", function() return X.Toggle() end, visPage)
            C.bool(sec, "Crosshair", "AutoOn", "Crosshair: start with the hub", tg("CrossAuto"))
            C.enum(sec, "Crosshair", "Style", "Crosshair style", C.ENUMS.Crosshair.Style)
            C.number(sec, "Crosshair", "Size", "Crosshair size", nil, nil, nil, " px")
            C.number(sec, "Crosshair", "Gap", "Crosshair gap", nil, nil, nil, " px")
            C.number(sec, "Crosshair", "Thickness", "Crosshair thickness")
            C.number(sec, "Crosshair", "ColorIdx", "Crosshair colour")
            C.number(sec, "Crosshair", "Alpha", "Crosshair opacity", nil, nil, nil, " %")
            C.bool(sec, "Crosshair", "Outline", "Crosshair: black outline", tg("CrossOutline"))
            C.bool(sec, "Crosshair", "CenterDot", "Crosshair: centre dot", tg("CrossDot"))
            C.bool(sec, "Crosshair", "TargetColor", "Crosshair: turns red while Aim lock holds a target", tg("CrossTarget"))
        end)

        safe("R6 practice dummies", function()
            local D = F.Dummy
            if type(D) ~= "table" or not isFn(D.Toggle) then return end
            local sec = UI:CreateSection(testPage, "Practice dummies  -  only you see them", false)
            UI:CreateInfo(sec, "Fake targets made on YOUR screen only: nobody else sees them and the server never knows. Use them to try Aim lock, ESP, Trigger bot and Dodge with nobody else in the game.")
            flagTgl(sec, tg("DummyOn"), "Practice dummies: spawn them", D, "On", function() return D.Toggle() end, testPage)
            local st = UI:CreateInfo(sec, "status: " .. tostring(D.Status or "off"))
            poll(testPage, 1, function() st.Text = "status: " .. tostring(D.Status or "off") end)
            C.number(sec, "Dummy", "Count", "How many dummies")
            C.number(sec, "Dummy", "Radius", "Roam radius", nil, nil, nil, " studs")
            C.number(sec, "Dummy", "Speed", "Walk speed", nil, nil, nil, " st/s")
            C.enum(sec, "Dummy", "Behave", "Behaviour", C.ENUMS.Dummy.Behave)
            C.bool(sec, "Dummy", "FaceMe", "Dummies face me", tg("DummyFace"))
            C.bool(sec, "Dummy", "Shoot", "Dummies throw harmless test orbs at me (to test Dodge)", tg("DummyShoot"))
            C.number(sec, "Dummy", "ShotSpeed", "Orb speed", nil, nil, nil, " st/s")
            C.number(sec, "Dummy", "ShotEvery", "Seconds between orbs", nil, nil, nil, " s")
            C.bool(sec, "Dummy", "Tools", "Every second dummy holds a practice tool", tg("DummyTools"))
            C.bool(sec, "Dummy", "Respawn", "Dummies die and respawn now and then", tg("DummyRespawn"))
            C.number(sec, "Dummy", "RespawnSecs", "Average time between deaths", nil, nil, nil, " s")
            C.bool(sec, "Dummy", "AloneOnly", "Only run while I am alone in the server", tg("DummyAlone"))
            local kb = UI:CreateButton(sec, "Kill the nearest dummy (test death handling)", Config.Colors.Header)
            table.insert(State.Connections, kb.MouseButton1Click:Connect(function() if isFn(D.Kill) then pcall(D.Kill) end end))
            local sb = UI:CreateButton(sec, "Remove all dummies", Config.Colors.Danger)
            table.insert(State.Connections, sb.MouseButton1Click:Connect(function() if isFn(D.Stop) then pcall(D.Stop) end end))
        end)

        safe("R6 dodge limits + trainer", function()
            if type(F.Dodge) == "table" and F.Dodge.MaxParts ~= nil then
                local sec = UI:CreateSection(dodgePage, "Dodge limits and filters  -  detector settings, only you", false)
                C.number(sec, "Dodge", "MaxParts", "Parts looked at per scan")
                C.bool(sec, "Dodge", "IgnoreFalling", "Ignore falling debris (rain, leaves)", tg("IgnoreFalling"))
                C.bool(sec, "Dodge", "PauseOnChaos", "Pause projectile dodge while my black hole / telekinesis / limb rain runs", tg("PauseChaos"))
            end
            if type(F.Invis) == "table" and F.Invis.ResetOnGhostDeath ~= nil then
                local sec = UI:CreateSection(bodyPage, "Invisibility  -  respawn handling", false)
                C.bool(sec, "Invis", "ResetOnGhostDeath", "Reset my real body too when my see-through copy dies (so I respawn)", tg("GhostReset"))
            end
            local T = State.DodgeTrainer
            if type(T) ~= "table" then return end
            local sec = UI:CreateSection(dodgePage, "Dodge trainer  -  fake test shots (shots: only you; Dodge moves: everyone)", false)
            UI:CreateInfo(sec, "Slow orange test shots fly at you on YOUR screen only; each is graded PASS if it missed you. Dodge itself moves your real body, so others see the dodges. Try it with Dodge OFF first for a baseline.")
            local function trainerFlip()
                local g = getgenv and getgenv() or _G
                local list = type(g) == "table" and g.JudoTests
                if type(list) == "table" then
                    for _, e in ipairs(list) do
                        if type(e) == "table" and e[1] == "DodgeTrainer" and isFn(e[2]) then return pcall(e[2]) end
                    end
                end
                Notify("Dodge trainer can't be started from here in this build")
                return false
            end
            local tb = UI:CreateButton(sec, "Dodge trainer: OFF", Color3.fromRGB(200, 120, 50))
            table.insert(State.Connections, tb.MouseButton1Click:Connect(function()
                if T.On and isFn(State.DodgeTrainerStop) then pcall(State.DodgeTrainerStop) else trainerFlip() end
            end))
            poll(dodgePage, 0.5, function() tb.Text = T.On and "Dodge trainer: ON (click to stop)" or "Dodge trainer: OFF" end)
            T.StatusLabel = UI:CreateInfo(sec, tostring(T.Status or "off"))
            C.number(sec, "DodgeTrainer", "Speed", "Shot speed", nil, nil, nil, " st/s")
            C.number(sec, "DodgeTrainer", "Interval", "Seconds between waves", nil, nil, nil, " s")
            C.number(sec, "DodgeTrainer", "Count", "Shots per wave")
            C.number(sec, "DodgeTrainer", "Spread", "Fan spread", nil, nil, nil, " deg")
            C.number(sec, "DodgeTrainer", "Dist", "Start distance", nil, nil, nil, " studs")
            C.number(sec, "DodgeTrainer", "HitRadius", "Hit radius", nil, nil, nil, " studs")
            C.number(sec, "DodgeTrainer", "Rounds", "Waves then stop (0 = until I stop it)")
            C.bool(sec, "DodgeTrainer", "Hud", "Show the score panel", tg("TrainerHud"))
        end)

        safe("R6 safe net", function()
            local SA = State.SafeAPI
            if type(SA) ~= "table" or type(State.SafeNet) ~= "table" then return end
            local sec = UI:CreateSection(movePage, "Safe net  -  put me back on a safe spot (everyone sees me move)", false)
            UI:CreateInfo(sec, "The hub remembers recent safe spots. Return moves your real body back to the newest one; press it again within 12 s to go to an older one. Auto mode only acts when something is clearly wrong (void fall, absurd speed, stuck in a wall).")
            local rb = UI:CreateButton(sec, "Return to my last safe spot", Config.Colors.Accent)
            table.insert(State.Connections, rb.MouseButton1Click:Connect(function()
                if not isFn(SA.Return) then return end
                local ok, a, b = pcall(SA.Return)
                Notify(ok and tostring(b or (a and "Returned" or "Nothing to return to")) or "Return failed")
            end))
            local cb = UI:CreateButton(sec, "Check now (fix void / wall / stuck)", Config.Colors.Header)
            table.insert(State.Connections, cb.MouseButton1Click:Connect(function() if isFn(SA.Check) then pcall(SA.Check, true) end end))
            local st = UI:CreateInfo(sec, "status: -")
            poll(movePage, 1, function() if isFn(SA.Status) then st.Text = "status: " .. tostring(SA.Status()) end end)
            C.bool(sec, "SafeNet", "Enabled", "Safe net on", tg("SafeEnabled"))
            C.bool(sec, "SafeNet", "Auto", "Safe net acts by itself when something is clearly wrong", tg("SafeAuto"))
            C.bool(sec, "SafeNet", "StopMoves", "Safe net also stops Fly / Spin when it acts", tg("SafeStop"))
        end)
    end)

    -- ============ WAYPOINTS TAB (Movement > Waypoints) ============
    safe("Waypoints tab", function()
        local W = State.Waypoints
        local page = State.Pages.Waypoints
        if type(W) ~= "table" or not page then return end
        local sec = UI:CreateSection(page, "Waypoints  -  save spots and teleport back to them", true)
        UI:CreateInfo(sec, "Your character position replicates: EVERYONE sees you teleport or glide. Waypoints are saved per game and survive reloads and restarts (max 30 per game).")
        local nameBox = UI:CreateTextBox(sec, "Name for Save / Rename  (blank Save = Spot N)")
        local sb = UI:CreateButton(sec, "Save waypoint here", Config.Colors.Accent)
        table.insert(State.Connections, sb.MouseButton1Click:Connect(function()
            if W.Save(nameBox.Text) then nameBox.Text = "" end
        end))
        local bb = UI:CreateButton(sec, "Return to previous spot", Config.Colors.Header)
        table.insert(State.Connections, bb.MouseButton1Click:Connect(function() pcall(W.Back) end))
        local nb = UI:CreateButton(sec, "TP to next waypoint", Config.Colors.Header)
        table.insert(State.Connections, nb.MouseButton1Click:Connect(function() pcall(W.Step, 1) end))
        local pb = UI:CreateButton(sec, "TP to previous waypoint", Config.Colors.Header)
        table.insert(State.Connections, pb.MouseButton1Click:Connect(function() pcall(W.Step, -1) end))
        local xb = UI:CreateButton(sec, "Cancel glide", Config.Colors.Header)
        table.insert(State.Connections, xb.MouseButton1Click:Connect(function() W.Cancel() end))
        local cb = UI:CreateButton(sec, "Clear all (this game)", Config.Colors.Danger)
        table.insert(State.Connections, cb.MouseButton1Click:Connect(function() pcall(W.Clear) end))
        local info = UI:CreateInfo(sec, "")

        local ssec = UI:CreateSection(page, "Waypoint settings", true)
        local styleOpt = UI:CreateOption(ssec, "Teleport style: " .. W.Style, function()
            W.Style = (W.Style == "Instant") and "Glide" or ((W.Style == "Glide") and "Hops" or "Instant")
            W.SaveCfg()
        end)
        UI:CreateInfo(ssec, "Hops = string teleport: a quick chain of fixed-length mini teleports straight toward the spot (others see you appear at each hop point).")
        UI:CreateSlider(ssec, "Glide speed", 50, 500, W.Speed, function(v) W.Speed = v W.SaveCfg() end, function(v) return v .. " studs/s" end, true)
        UI:CreateSlider(ssec, "Hop distance", 10, 200, math.floor(W.HopDist + 0.5), function(v) W.HopDist = v W.SaveCfg() end, function(v) return v .. " studs" end, true)
        UI:CreateSlider(ssec, "Hop delay", 0, 500, math.floor(W.HopDelay * 1000 + 0.5), function(v) W.HopDelay = v / 1000 W.SaveCfg() end, function(v) return string.format("%.2f s", v / 1000) end, true)
        UI:CreateToggle(ssec, "WaypointHopLift", "Hop height lift (raises each hop a little to clear thin walls; not noclip)", W.HopLift, function(v)
            W.HopLift = v and true or false
            State.Toggles.WaypointHopLift:Set(W.HopLift)
            W.SaveCfg()
        end)
        UI:CreateToggle(ssec, "WaypointAutoDeath", "Auto-save a waypoint on death (\"Death spot\")", W.AutoDeath, function(v)
            W.AutoDeath = v and true or false
            State.Toggles.WaypointAutoDeath:Set(W.AutoDeath)
            W.SaveCfg()
        end)
        UI:CreateKeybind(ssec, "Save waypoint key", W.Keys.Save, function(k) W.Keys.Save = k W.KeyT = os.clock() end)
        UI:CreateKeybind(ssec, "Next waypoint key", W.Keys.Next, function(k) W.Keys.Next = k W.KeyT = os.clock() end)
        UI:CreateKeybind(ssec, "Previous waypoint key", W.Keys.Prev, function(k) W.Keys.Prev = k W.KeyT = os.clock() end)
        UI:CreateKeybind(ssec, "Return to previous spot key", W.Keys.Back, function(k) W.Keys.Back = k W.KeyT = os.clock() end)

        local lsec = UI:CreateSection(page, "Saved waypoints (this game)", true)
        local listFrame = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = lsec})
        Create("UIListLayout", {Parent = listFrame, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
        local labels, shownRev = {}, -1
        local refreshRoute
        local function refresh()
            shownRev = W.Rev
            if refreshRoute then refreshRoute() end
            for _, c in ipairs(listFrame:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            labels = {}
            for i, e in ipairs(W.List()) do
                local row = Card(listFrame, 36)
                row.LayoutOrder = i
                labels[i] = {Create("TextLabel", {Parent = row, Size = UDim2.new(1, -236, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1, Text = e.name, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}), e.name}
                local hpb = SmallButton(row, "Hop", Config.Colors.Header, -222, 42) -- quick action: string teleport (hops) to this waypoint
                UI:Tip(hpb, "Hop to waypoint (string TP): fixed-length hops toward it; others see you appear at each hop point")
                hpb.MouseButton1Click:Connect(function() pcall(W.Hop, i) end)
                local tpb = SmallButton(row, "TP", Config.Colors.Accent, -176, 40)
                local rnb = SmallButton(row, "Rename", Config.Colors.Header, -132, 56)
                local dlb = SmallButton(row, "Delete", Config.Colors.Danger, -72, 62)
                tpb.MouseButton1Click:Connect(function() pcall(W.Tp, i) end)
                rnb.MouseButton1Click:Connect(function()
                    if not W.Rename(i, nameBox.Text) then Notify("Type the new name in the name box first") return end
                    nameBox.Text = ""
                end)
                dlb.MouseButton1Click:Connect(function() W.Delete(i) end)
            end
        end
        refresh()
        -- ----- ROUTE -----
        local rsec = UI:CreateSection(page, "Route  -  play waypoints in order", true)
        UI:CreateInfo(rsec, "Honest note: a route moves your real character, so other players see you move along it. Steps point at waypoints by id (renaming is safe; a deleted waypoint is skipped). The route stops on death unless 'Resume after respawn' is on, and on Panic.")
        local slotBtn = UI:CreateButton(rsec, "Route slot: Route 1  (click to switch)", Config.Colors.Header)
        table.insert(State.Connections, slotBtn.MouseButton1Click:Connect(function() W.RouteSlot() refresh() end))
        local renSlot = UI:CreateButton(rsec, "Rename this route slot (uses the name box above)", Config.Colors.Header)
        table.insert(State.Connections, renSlot.MouseButton1Click:Connect(function()
            if W.RouteRename(nameBox.Text) then nameBox.Text = "" else Notify("Type the new route name in the name box first") end
        end))
        local pickId
        local function pickEntry()
            local list = W.List()
            for _, e in ipairs(list) do if e.id == pickId then return e, list end end
            return list[1], list
        end
        local pickOpt = UI:CreateOption(rsec, "Waypoint to add: -", function()
            local cur, list = pickEntry()
            if not cur then return end
            for i, e in ipairs(list) do if e.id == cur.id then pickId = list[i % #list + 1].id end end
        end)
        local addB = UI:CreateButton(rsec, "Add waypoint to route", Config.Colors.Accent)
        table.insert(State.Connections, addB.MouseButton1Click:Connect(function()
            local cur = pickEntry()
            if not cur then Notify("Save a waypoint first") return end
            W.RouteAdd(cur.id) refresh()
        end))
        local addAllB = UI:CreateButton(rsec, "Add all waypoints", Config.Colors.Header)
        table.insert(State.Connections, addAllB.MouseButton1Click:Connect(function() W.RouteAddAll() refresh() end))
        local clrRB = UI:CreateButton(rsec, "Clear route", Config.Colors.Danger)
        table.insert(State.Connections, clrRB.MouseButton1Click:Connect(function() W.RouteClear() refresh() end))
        local stepFrame = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = rsec})
        Create("UIListLayout", {Parent = stepFrame, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
        refreshRoute = function()
            for _, c in ipairs(stepFrame:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            local names = {}
            for _, e in ipairs(W.List()) do names[e.id] = e.name end
            for i, s in ipairs(W.RouteSteps()) do
                local row = Card(stepFrame, 66)
                row.LayoutOrder = i
                Create("TextLabel", {Parent = row, Size = UDim2.new(1, -212, 0, 26), Position = UDim2.new(0, 10, 0, 5), BackgroundTransparency = 1, Text = i .. ". " .. (names[s.id] or "(deleted waypoint)"), TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
                local ub = SmallButton(row, "Move up", Config.Colors.Header, -200, 58)
                ub.Position = UDim2.new(1, -200, 0, 5)
                local db = SmallButton(row, "Move down", Config.Colors.Header, -136, 70)
                db.Position = UDim2.new(1, -136, 0, 5)
                local rb = SmallButton(row, "Remove", Config.Colors.Danger, -62, 56)
                rb.Position = UDim2.new(1, -62, 0, 5)
                Create("TextLabel", {Parent = row, Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(0, 10, 0, 35), BackgroundTransparency = 1, Text = "Wait after arriving (s):", TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
                local mb = SmallButton(row, "-", Config.Colors.Header, 0, 28)
                mb.Position = UDim2.new(0, 142, 0, 35)
                local box = Create("TextBox", {Parent = row, Size = UDim2.new(0, 50, 0, 26), Position = UDim2.new(0, 174, 0, 35), BackgroundColor3 = Config.Colors.Header, Text = tostring(s.wait), TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.Code, ClearTextOnFocus = false})
                Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = box})
                local pb2 = SmallButton(row, "+", Config.Colors.Header, 0, 28)
                pb2.Position = UDim2.new(0, 228, 0, 35)
                local sbtn = SmallButton(row, "Style: " .. s.style, Config.Colors.Header, 0, 124)
                sbtn.Position = UDim2.new(0, 262, 0, 35)
                ub.MouseButton1Click:Connect(function() W.RouteMove(i, -1) refresh() end)
                db.MouseButton1Click:Connect(function() W.RouteMove(i, 1) refresh() end)
                rb.MouseButton1Click:Connect(function() W.RouteRemove(i) refresh() end)
                mb.MouseButton1Click:Connect(function() W.RouteWait(i, s.wait - 1) refresh() end)
                pb2.MouseButton1Click:Connect(function() W.RouteWait(i, s.wait + 1) refresh() end)
                sbtn.MouseButton1Click:Connect(function() W.RouteStyle(i) refresh() end)
                box.FocusLost:Connect(function()
                    if not W.RouteWait(i, box.Text) then box.Text = tostring(s.wait) end
                    refresh()
                end)
            end
        end
        refreshRoute()
        local playB = UI:CreateButton(rsec, "Play route", Config.Colors.Accent)
        table.insert(State.Connections, playB.MouseButton1Click:Connect(function() pcall(W.RouteToggle) end))
        local routeStatus = UI:CreateInfo(rsec, "route: idle")
        local rOpts = {}
        for _, o in ipairs({{"loop", "Loop route"}, {"pingpong", "Ping-pong (forward then back)"}, {"random", "Random order"}, {"nearest", "Start from nearest step"}, {"resume", "Resume after respawn"}}) do
            rOpts[#rOpts + 1] = {o[1], o[2], UI:CreateOption(rsec, o[2] .. ": OFF", function()
                local d0 = W.RouteData()
                W.RouteSet(o[1], not d0[o[1]])
            end)}
        end
        UI:CreateSlider(rsec, "Global speed multiplier (glide speed and waits)", 25, 400, math.floor(W.RouteData().mult * 100 + 0.5), function(v) W.RouteSet("mult", v / 100) end, function(v) return string.format("%.2fx", v / 100) end, true)
        UI:CreateKeybind(rsec, "Play / stop route key", W.Keys.Route, function(k) W.Keys.Route = k W.KeyT = os.clock() end)
        task.spawn(function()
            while State.Active do
                if page.Visible then
                    pcall(function()
                        if shownRev ~= W.Rev then refresh() end
                        local list = W.List()
                        for i, l in ipairs(labels) do
                            local e = list[i]
                            if e then l[1].Text = e.name .. (e.dist and ("   " .. math.floor(e.dist + 0.5) .. " studs") or "") end
                        end
                        styleOpt.Text = "Teleport style: " .. W.Style
                        cb.Text = (os.clock() - W.ClearArm <= 3) and "Click again to confirm: clear ALL (this game)" or "Clear all (this game)"
                        local rdn = W.RouteData()
                        slotBtn.Text = "Route slot: " .. rdn.slots[rdn.cur].name .. "  (click to switch)"
                        local pe = pickEntry()
                        pickOpt.Text = "Waypoint to add: " .. (pe and pe.name or "none saved")
                        playB.Text = W.Route.Playing and "Stop route" or "Play route"
                        routeStatus.Text = "route: " .. tostring(W.Route.Status)
                        for _, o in ipairs(rOpts) do o[3].Text = o[2] .. ": " .. (rdn[o[1]] and "ON" or "OFF") end
                        info.Text = ("%d / 30 saved in this game  |  previous spot: %s  |  %s"):format(#list, W.Prev and "set" or "none", W.Gliding and "gliding..." or "idle")
                    end)
                end
                task.wait(0.4)
            end
        end)
    end)

    -- ============ BLOCK SCRIPT EDITOR (Movement > Waypoints): Scratch-like stack of coloured blocks ============
    safe("Block script editor", function()
        local W = State.Waypoints
        local BR = W and W.Blocks
        local page = State.Pages.Waypoints
        if not (BR and page) then return end
        local CATCOL = {motion = Color3.fromRGB(70, 125, 215), control = Color3.fromRGB(228, 150, 50), looks = Color3.fromRGB(155, 95, 205), events = Color3.fromRGB(218, 182, 52)}
        local WHITE = Color3.fromRGB(255, 255, 255)
        local sec = UI:CreateSection(page, "Block script  -  Scratch-like macro: blocks, loops, automation", true)
        UI:CreateInfo(sec, "Stack blocks that run top to bottom (3 slots per game, saved). GO TO / TELEPORT move your real character, so EVERYONE sees you move (Hops: they see you appear at each hop point). SAY / NOTIFY is only you. TURN uses the same click path as the hub's switches. Every value is editable; changes apply on the next loop while it plays.")
        local slotBtn = UI:CreateButton(sec, "Script slot", Config.Colors.Header)
        local nameBox = UI:CreateTextBox(sec, "Type a new slot name, then press Rename")
        local renB = UI:CreateButton(sec, "Rename this slot", Config.Colors.Header)
        local playB = UI:CreateButton(sec, "Play script", Config.Colors.Accent)
        local statusL = UI:CreateInfo(sec, "status: idle")
        local checkL = UI:CreateInfo(sec, "")
        local addB = UI:CreateButton(sec, "+ Add block (end of script)", Config.Colors.Accent)
        local addNote = UI:CreateInfo(sec, "")
        local chooser = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = sec})
        Create("UIGridLayout", {Parent = chooser, CellSize = UDim2.new(0.5, -4, 0, 30), CellPadding = UDim2.new(0, 6, 0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
        local listFrame = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sec})
        Create("UIListLayout", {Parent = listFrame, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder})
        local target = {lp = {}, pos = nil}
        local rows = setmetatable({}, {__mode = "k"})
        local shownRev, shownW, lastCur = -1, -1, nil
        local render
        local curRow, cx, cy = nil, 12, 4

        local function sub(lp, v)
            local o = {}
            for q, x in ipairs(lp) do o[q] = x end
            o[#o + 1] = v
            return o
        end
        local function fmt(v) return tostring(math.floor(v * 100 + 0.5) / 100) end
        local function lbl(text, w)
            local l = Create("TextLabel", {Parent = curRow, Size = UDim2.new(0, w, 0, 24), Position = UDim2.new(0, cx, 0, cy), BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
            cx += w + 2
            return l
        end
        local function btn(text, w, fn)
            local b = Create("TextButton", {Parent = curRow, Size = UDim2.new(0, w, 0, 24), Position = UDim2.new(0, cx, 0, cy), BackgroundColor3 = Config.Colors.Header, Text = text, TextColor3 = Config.Colors.Text, TextSize = 11, Font = Enum.Font.GothamMedium, AutoButtonColor = true, TextTruncate = Enum.TextTruncate.AtEnd})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = b})
            if fn then b.MouseButton1Click:Connect(function() pcall(fn) render() end) end
            cx += w + 4
            return b
        end
        local function tbox(text, w, ph, cb)
            local t = Create("TextBox", {Parent = curRow, Size = UDim2.new(0, w, 0, 24), Position = UDim2.new(0, cx, 0, cy), BackgroundColor3 = Config.Colors.Card, Text = text, PlaceholderText = ph or "", PlaceholderColor3 = Config.Colors.TextDark, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.Code, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = t})
            t.FocusLost:Connect(function() pcall(cb, t.Text) render() end)
            cx += w + 4
            return t
        end
        -- editable number: [-] [type any number] [+]; optional fields show "auto" when empty (= use the Waypoint settings)
        local function numf(lp, i, b, key, w, opt)
            local v = b[key]
            btn("-", 20, function() BR.Step(lp, i, key, -1) end)
            tbox(v ~= nil and fmt(v) or "", w or 44, opt and "auto" or "", function(txt) BR.Set(lp, i, key, txt) end)
            btn("+", 20, function() BR.Step(lp, i, key, 1) end)
        end

        local function newRow(depth, h, col)
            local indent = (depth - 1) * 16
            local wrap = Create("Frame", {Size = UDim2.new(1, -10, 0, h), BackgroundTransparency = 1, Parent = listFrame})
            local row = Create("Frame", {Size = UDim2.new(1, -indent, 1, 0), Position = UDim2.new(0, indent, 0, 0), BackgroundColor3 = col:Lerp(Config.Colors.Card, 0.6), BorderSizePixel = 0, Parent = wrap})
            Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = row})
            local stroke = Create("UIStroke", {Color = col, Thickness = 1, Parent = row})
            Create("Frame", {Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0, Parent = row})
            return wrap, row, stroke
        end
        local function capRow(text, depth, col, order)
            local wrap, row = newRow(depth, 20, col)
            wrap.LayoutOrder = order
            Create("TextLabel", {Parent = row, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        end

        render = function()
            shownRev, shownW, lastCur = BR.Rev, W.Rev, nil
            for _, c in ipairs(listFrame:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            rows = setmetatable({}, {__mode = "k"})
            local _, slot = BR.Data()
            local names = {}
            for _, e in ipairs(W.List()) do names[e.id] = e.name end
            local lo, k = 0, 0
            local renderList
            renderList = function(list, lp, depth)
                for i, b in ipairs(list) do
                    k += 1
                    lo += 1
                    local num = k
                    local def = BR.Types[b.t]
                    local col = CATCOL[def.cat]
                    local isGo = (b.t == "go")
                    local warn, sev = BR.Warn(b)
                    local bottom, bcol = warn, (sev == "err") and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(215, 215, 150)
                    if not bottom and def.c and b.collapsed then
                        local hid = BR.CountAll(b.body or {}) + (b.hasElse and BR.CountAll(b.ebody or {}) or 0)
                        bottom, bcol = "collapsed: " .. hid .. " block(s) hidden", Color3.fromRGB(215, 215, 150)
                    end
                    local h = (isGo and 90 or 60) + (bottom and 16 or 0)
                    local wrap, row, stroke = newRow(depth, h, col)
                    wrap.LayoutOrder = lo
                    rows[b] = {stroke = stroke, row = row, base = row.BackgroundColor3, col = col}
                    curRow, cx, cy = row, 12, 4
                    lbl(num .. ".", 24)
                    if b.t == "go" then
                        lbl("GO TO", 42)
                        local wtxt
                        if (b.wp or 0) > 0 then wtxt = names[b.wp] or "(deleted waypoint)"
                        elseif b.pos then wtxt = ("Here: %d, %d, %d"):format(b.pos.x, b.pos.y, b.pos.z)
                        else wtxt = "(choose a spot)" end
                        btn(wtxt, 128, function() BR.Cycle(lp, i, "wp") end)
                        btn("Style: " .. tostring(b.style), 86, function() BR.Cycle(lp, i, "style") end)
                        btn(b.arrive == false and "Don't wait" or "Wait to arrive", 92, function() BR.Flip(lp, i, "arrive") end)
                        cx, cy = 12, 32
                        lbl("speed", 34) numf(lp, i, b, "speed", 38, true)
                        lbl("hop", 24) numf(lp, i, b, "hopd", 34, true)
                        lbl("delay", 32) numf(lp, i, b, "hopt", 38, true)
                        if b.pos then btn("Recapture", 62, function() BR.Recapture(lp, i) end) end
                    elseif b.t == "wait" then
                        lbl("WAIT", 36)
                        numf(lp, i, b, "a", 46)
                        if b.rnd then lbl("to", 14) numf(lp, i, b, "b", 46) end
                        lbl("s", 10)
                        btn(b.rnd and "Random: ON" or "Random: OFF", 86, function() BR.Flip(lp, i, "rnd") end)
                    elseif b.t == "repeat" then
                        lbl("REPEAT", 52)
                        numf(lp, i, b, "n", 46)
                        lbl("times", 34)
                        btn(b.inf and "Forever: ON" or "Forever: OFF", 90, function() BR.Flip(lp, i, "inf") end)
                    elseif b.t == "forever" then
                        lbl("FOREVER (auto 0.05 s yield if no wait inside)", 300)
                    elseif b.t == "if" then
                        local near = (b.cond == "near")
                        lbl("IF", 16)
                        btn(near and "nearest player" or "my health", 96, function() BR.Cycle(lp, i, "cond") end)
                        btn(near and ((b.cmp == "above") and "farther than" or "within") or ((b.cmp == "above") and "above" or "below"), 78, function() BR.Cycle(lp, i, "cmp") end)
                        numf(lp, i, b, "n", 42)
                        lbl(near and "studs THEN" or "% THEN", 66)
                    elseif b.t == "toggle" then
                        lbl("TURN", 34)
                        tbox(tostring(b.name or ""), 140, "feature name (type part of it)", function(txt) BR.Set(lp, i, "name", txt) end)
                        btn(">", 22, function() BR.Cycle(lp, i, "name") end)
                        btn(tostring(b.mode):upper(), 64, function() BR.Cycle(lp, i, "mode") end)
                    elseif b.t == "say" then
                        lbl("SAY", 28)
                        tbox(tostring(b.text or ""), 260, "text (only you see it)", function(txt) BR.Set(lp, i, "text", txt) end)
                    elseif b.t == "stop" then
                        lbl("STOP SCRIPT", 100)
                    elseif b.t == "tpp" then
                        lbl("TP TO PLAYER", 88)
                        btn(tostring(b.mode), 70, function() BR.Cycle(lp, i, "mode") end)
                        if b.mode == "name" then tbox(tostring(b.name or ""), 96, "player name", function(txt) BR.Set(lp, i, "name", txt) end) end
                        btn("Style: " .. tostring(b.style), 86, function() BR.Cycle(lp, i, "style") end)
                    elseif b.t == "alive" then
                        lbl("WAIT UNTIL I'M ALIVE", 160)
                    end
                    -- action line
                    cx, cy = 12, isGo and 62 or 32
                    btn("Up", 28, function() BR.Move(lp, i, -1) end)
                    btn("Dn", 28, function() BR.Move(lp, i, 1) end)
                    btn("Del", 32, function() BR.Remove(lp, i) end)
                    btn("+ below", 52, function()
                        target = {lp = lp, pos = i + 1}
                        addNote.Text = "Adding below block " .. num .. " - pick a type"
                        chooser.Visible = true
                    end)
                    btn("Dup", 32, function() BR.Dup(lp, i) end)
                    if def.c then
                        btn("+ in", 34, function()
                            target = {lp = sub(lp, i), pos = nil}
                            addNote.Text = "Adding inside block " .. num .. " - pick a type"
                            chooser.Visible = true
                        end)
                        btn(b.collapsed and "Open" or "Fold", 38, function() BR.Flip(lp, i, "collapsed") end)
                    end
                    if b.t == "if" then
                        btn(b.hasElse and "Else: ON" or "Else: OFF", 60, function() BR.Flip(lp, i, "hasElse") end)
                    end
                    tbox(tostring(b.note or ""), 96, "label / note", function(txt) BR.Set(lp, i, "note", txt) end)
                    if bottom then
                        Create("TextLabel", {Parent = row, Size = UDim2.new(1, -20, 0, 14), Position = UDim2.new(0, 12, 1, -17), BackgroundTransparency = 1, Text = bottom, TextColor3 = bcol, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd})
                    end
                    if def.c then
                        if b.collapsed then
                            k += BR.CountAll(b.body or {}) + (b.hasElse and BR.CountAll(b.ebody or {}) or 0)
                        else
                            renderList(b.body or {}, sub(lp, i), depth + 1)
                            if b.t == "if" and b.hasElse then
                                lo += 1
                                capRow("ELSE", depth, col, lo)
                                renderList(b.ebody or {}, sub(lp, -i), depth + 1)
                            end
                            lo += 1
                            capRow("END " .. def.label:lower(), depth, col, lo)
                        end
                    end
                end
            end
            renderList(slot.blocks, {}, 1)
            if #slot.blocks == 0 then
                Create("TextLabel", {Parent = listFrame, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "(no blocks yet - press + Add block)", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
            end
        end

        -- chooser: one coloured button per block type
        for idx, o in ipairs(BR.Order) do
            local tkey = (o[1] == "ifhp" or o[1] == "ifnear") and "if" or o[1]
            local cb = UI:CreateButton(chooser, o[2], CATCOL[BR.Types[tkey].cat])
            cb.LayoutOrder = idx
            table.insert(State.Connections, cb.MouseButton1Click:Connect(function()
                BR.Add(o[1], target.lp, target.pos)
                chooser.Visible = false
                addNote.Text = ""
                render()
            end))
        end
        table.insert(State.Connections, addB.MouseButton1Click:Connect(function()
            target = {lp = {}, pos = nil}
            addNote.Text = chooser.Visible and "" or "Adding at the end of the script - pick a type"
            chooser.Visible = not chooser.Visible
        end))
        table.insert(State.Connections, slotBtn.MouseButton1Click:Connect(function() BR.Slot() render() end))
        table.insert(State.Connections, renB.MouseButton1Click:Connect(function()
            if BR.Rename(nameBox.Text) then nameBox.Text = "" else Notify("Type the new slot name in the box first") end
        end))
        table.insert(State.Connections, playB.MouseButton1Click:Connect(function() pcall(BR.Toggle) end))

        local resumeOpt = UI:CreateOption(sec, "Resume after respawn: ON", function() local d = BR.Data() BR.Opt("resume", not d.resume) end)
        local loadOpt = UI:CreateOption(sec, "Run on load: OFF", function() local d = BR.Data() BR.Opt("runOnLoad", not d.runOnLoad) end)
        UI:CreateKeybind(sec, "Play / stop block script key", W.Keys.Block, function(kc) W.Keys.Block = kc W.KeyT = os.clock() end)

        local pasteBox = UI:CreateTextBox(sec, "Script text: Copy fills this box; paste a script here, then press Paste script")
        local copyB = UI:CreateButton(sec, "Copy script as text", Config.Colors.Header)
        table.insert(State.Connections, copyB.MouseButton1Click:Connect(function()
            local s = BR.Export()
            if not s then Notify("Could not export the script", "error") return end
            pasteBox.Text = s
            local sc = setclipboard or toclipboard
            if sc then pcall(sc, s) Notify("Script copied as text (also in the box)") else Notify("Script text is in the box - copy it from there") end
        end))
        local pasteB = UI:CreateButton(sec, "Paste script (replaces this slot)", Config.Colors.Header)
        table.insert(State.Connections, pasteB.MouseButton1Click:Connect(function()
            local ok, info = BR.Import(pasteBox.Text)
            if ok then Notify("Script pasted: " .. tostring(info) .. " blocks", "success") pasteBox.Text = "" render()
            else Notify("Paste failed: " .. tostring(info), "error") end
        end))
        local clearArm = 0
        local clrB = UI:CreateButton(sec, "Clear this slot", Config.Colors.Danger)
        table.insert(State.Connections, clrB.MouseButton1Click:Connect(function()
            if os.clock() - clearArm <= 3 then clearArm = 0 BR.Clear() render() else clearArm = os.clock() Notify("Click Clear again within 3 s to empty this slot") end
        end))
        render()

        task.spawn(function()
            while State.Active do
                if page.Visible then
                    pcall(function()
                        if shownRev ~= BR.Rev or shownW ~= W.Rev then render() end
                        local d, slot = BR.Data()
                        slotBtn.Text = "Script slot " .. d.active .. ": " .. slot.name .. "  (click to switch)"
                        playB.Text = BR.Playing and "Stop script" or "Play script"
                        statusL.Text = "status: " .. tostring(BR.Status)
                        local n, msgs = BR.Check()
                        checkL.Text = (n == 0) and ("Checks: OK  (" .. BR.CountAll(slot.blocks) .. " / 120 blocks)") or ("Problems (" .. n .. "): " .. table.concat(msgs, "; "))
                        resumeOpt.Text = "Resume after respawn: " .. (d.resume and "ON" or "OFF")
                        loadOpt.Text = "Run on load: " .. (d.runOnLoad and "ON" or "OFF")
                        local cur = BR.Playing and BR.Cur or nil
                        if cur ~= lastCur then
                            local a, b2 = rows[lastCur], rows[cur]
                            if a then a.stroke.Thickness, a.stroke.Color, a.row.BackgroundColor3 = 1, a.col, a.base end
                            if b2 then b2.stroke.Thickness, b2.stroke.Color, b2.row.BackgroundColor3 = 3, WHITE, b2.col:Lerp(WHITE, 0.2) end
                            lastCur = cur
                        end
                    end)
                end
                task.wait(0.25)
            end
        end)
    end)

    -- FREECAM TP (Movement > Waypoints): mark spots from freecam and teleport to them (logic: State.FreecamTP in part 3)
    safe("Freecam TP section", function()
        local FT, page = State.FreecamTP, State.Pages.Waypoints
        if type(FT) ~= "table" or not page then return end
        local fsec = UI:CreateSection(page, "Freecam TP  -  mark spots anywhere from freecam (free cam teleport)", true)
        UI:CreateInfo(fsec, "Honest note: the freecam camera and the markers are only YOU (client-side). Marks are saved as normal waypoints (\"Mark N\", this game). Teleporting moves your REAL character, so everyone sees it.")
        UI:CreateInfo(fsec, "Click = mark the spot under the mouse | right-click a marker = remove | middle click or the key below = TP there | Enter = TP to the last mark | Backspace = undo last mark. Hold RMB and drag to look around.")
        local ftT = UI:CreateToggle(fsec, "FreecamTP", "Freecam TP mode (mark spots, TP from freecam)", false, function(v)
            if v then FT.Start() else FT.Stop() end
            State.Toggles.FreecamTP:Set(FT.On)
            -- never auto-restore into freecam: forget the remembered ON flag (a click records it just after this runs)
            task.defer(function() local on = State.Store.on if type(on) == "table" and on.FreecamTP then on.FreecamTP = nil SaveStore() end end)
        end)
        local function onoff(b) return b and "ON" or "OFF" end
        local mo, so, wo, lo
        mo = UI:CreateOption(fsec, "Mark on click: " .. onoff(FT.MarkClick), function() FT.MarkClick = not FT.MarkClick mo.Text = "Mark on click: " .. onoff(FT.MarkClick) FT.SaveCfg() end)
        so = UI:CreateOption(fsec, "Snap to ground: " .. onoff(FT.Snap), function() FT.Snap = not FT.Snap so.Text = "Snap to ground: " .. onoff(FT.Snap) FT.SaveCfg() end)
        wo = UI:CreateOption(fsec, "Show markers: " .. onoff(FT.Markers), function() FT.Markers = not FT.Markers wo.Text = "Show markers: " .. onoff(FT.Markers) FT.SaveCfg() end)
        lo = UI:CreateOption(fsec, "Leave freecam after TP: " .. onoff(FT.Leave), function() FT.Leave = not FT.Leave lo.Text = "Leave freecam after TP: " .. onoff(FT.Leave) FT.SaveCfg() end)
        UI:CreateSlider(fsec, "Max mark distance", 100, 2000, FT.MaxDist, function(v) FT.MaxDist = v FT.SaveCfg() end, function(v) return v .. " studs" end, true)
        UI:CreateKeybind(fsec, "Freecam TP: TP to mouse point key", FT.Key, function(k) FT.Key = k FT.KeyT = os.clock() end)
    end)

    -- TESTING PAGE: simple flow is Refresh -> Find levers -> set a number on each named lever.
    -- Finds ANY lever a game exposes (money, health, speed, ammo, score, size...), not just speed.
    safe("Testing page", function() -- (own scope: ~36 locals no longer count against BuildUI's 200 limit)
    local rfIntro = UI:CreateInfo(testPage, "1) Refresh   2) Find levers   3) set a number on each lever below.\nFinds money / health / speed / ammo / whatever the game exposes.")
    local rfRefresh = UI:CreateButton(testPage, "Refresh remotes")
    local rfDetected = UI:CreateInfo(testPage, "Pick a remote above.")
    local rfBox = UI:CreateTextBox(testPage, "arguments, e.g.  mychar, 100")
    local rfFire = UI:CreateButton(testPage, "Fire", Config.Colors.Accent)
    local rfOutput = UI:CreateInfo(testPage, "")
    -- Keywords you can type in the args box: me, mychar, myhrp, mousehit, mousepos, mousetarget,
    -- @PlayerName, @PlayerName.char, numbers, "text", true/false/nil, workspace.Thing paths.
    local rfKeys = UI:CreateInfo(testPage, "keywords: me  mychar  myhrp  mousehit  mousepos  mousetarget  @Name  @Name.char")

    local rfSpy = UI:CreateButton(testPage, "Remote Spy: OFF", Color3.fromRGB(70, 40, 120))
    local rfDump = UI:CreateButton(testPage, "Dump remotes to file (for Claude)", Color3.fromRGB(40, 90, 120))
    local rfUseful = UI:CreateButton(testPage, "Useful only: ON", Config.Colors.Secondary)
    local rfAutoOP = UI:CreateButton(testPage, "Auto OP (blast payload)", Color3.fromRGB(150, 90, 0))
    local rfLoop = UI:CreateButton(testPage, "Loop Fire: OFF", Config.Colors.Secondary)
    local rfWatch = UI:CreateButton(testPage, "Watch values: OFF", Color3.fromRGB(30, 100, 70))
    local rfDiscover = UI:CreateButton(testPage, "Find levers (test all)", Color3.fromRGB(110, 60, 120))
    local rfLeversInfo = UI:CreateInfo(testPage, "Levers appear here after Find levers. Set a number, hit Set & hold.")
    local rfLevers = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = testPage})
    Create("UIListLayout", {Parent = rfLevers, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
    local rfAdvanced = UI:CreateButton(testPage, "Advanced (manual firer): OFF", Config.Colors.Secondary)
    local rfWatchInfo = UI:CreateInfo(testPage, "")
    local usefulOnly = true
    local OP_VALUE = "1000000000"  -- the "overpowered" number Auto OP drops into payload slots
    local DISCOVER_VALUE = "999"   -- gentler probe for Find-levers, so the scan doesn't fling you to orbit
    -- Per-type starting value for a lever row: blast money/damage/score, keep movement modest so you
    -- don't rocket off the map, and fall back to a big generic number for anything unrecognised.
    local function leverDefault(meaning)
        if meaning == "MOVEMENT SPEED" or meaning == "jump power" or meaning == "size/scale" then return "150" end
        if meaning == "HEALTH" then return "1000" end
        if meaning == "stamina/energy" then return "9999" end
        return "1000000000"
    end

    local rfDropdown = UI:CreateDropdown(testPage, "(no remote selected)", function(name)
        local entry
        for _, e in ipairs(State.Features.RemoteFirer.Remotes) do if e.display == name then entry = e break end end
        if not entry then return end
        State.Features.RemoteFirer.Selected = entry
        rfDetected.Text = "detecting arguments..."
        rfOutput.Text = ""
        task.spawn(function()
            local args, note = RemoteFirer.DetectSignature(entry.inst)
            if args then
                local cleaned, nPlaceholder = RemoteFirer.CleanArgs(args)
                local extra = (nPlaceholder > 0)
                    and ("\n" .. nPlaceholder .. " slot(s) were placeholder names (no real value in the code) - set them.")
                    or ""
                rfDetected.Text = entry.inst.ClassName .. "  (" .. note .. ")\nargs: (" .. args .. ")" .. extra
                -- Pre-fill with the cleaned version (placeholders -> 0) so it's editable and fireable.
                if not rfBox.Text:match("%S") then rfBox.Text = cleaned end
            else
                rfDetected.Text = entry.inst.ClassName .. "  -  " .. note
            end
        end)
    end)
    -- UIListLayout orders by LayoutOrder, so set it so the dropdown sits right under the intro.
    -- SIMPLE (always visible): refresh -> find levers -> named lever rows -> status.
    rfIntro.LayoutOrder = 1
    rfRefresh.LayoutOrder = 2
    rfDiscover.LayoutOrder = 3
    rfLeversInfo.LayoutOrder = 4
    rfLevers.LayoutOrder = 5
    rfWatchInfo.LayoutOrder = 6
    rfOutput.LayoutOrder = 7
    rfAdvanced.LayoutOrder = 8
    -- ADVANCED (hidden until the toggle is on): the raw manual firer.
    rfSpy.LayoutOrder = 9
    rfUseful.LayoutOrder = 10
    rfDropdown.Frame.LayoutOrder = 11
    rfDetected.LayoutOrder = 12
    rfBox.LayoutOrder = 13
    rfFire.LayoutOrder = 14
    rfAutoOP.LayoutOrder = 15
    rfLoop.LayoutOrder = 16
    rfWatch.LayoutOrder = 17
    rfKeys.LayoutOrder = 18

    -- One named lever row: [label] [number box] [Set & hold]. "Set & hold" re-fires the lever's remote
    -- with your number every frame, so it sticks even against a game that resets it. One at a time.
    local leverSeen = {}
    local function addLeverRow(meaning, label, inst, template)
        local key = meaning or label
        if leverSeen[key] then return end
        leverSeen[key] = true
        local short = label:gsub("^.-([^%.]+)$", "%1")
        local nameTxt = meaning and (meaning .. "  (" .. short .. ")") or label
        local row = Create("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, Parent = rfLevers})
        Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = row})
        Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = row})
        Create("UIPadding", {Parent = row, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6)})
        Create("UIListLayout", {Parent = row, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder})
        Create("TextLabel", {Size = UDim2.new(1, -200, 1, 0), BackgroundTransparency = 1, Text = nameTxt, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Parent = row})
        local box = Create("TextBox", {Size = UDim2.new(0, 80, 0, 26), BackgroundColor3 = Config.Colors.Header, Text = leverDefault(meaning), TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.Code, ClearTextOnFocus = false, LayoutOrder = 2, Parent = row})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = box})
        local btn = Create("TextButton", {Size = UDim2.new(0, 96, 0, 26), BackgroundColor3 = Tone(Config.Colors.Accent), Text = "Set & hold", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextWrapped = true, LayoutOrder = 3, Parent = row})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = btn})
        local running, gen = false, 0
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function()
            if running then
                running = false gen = gen + 1
                btn.Text = "Set & hold" btn.BackgroundColor3 = Tone(Config.Colors.Accent)
                return
            end
            running = true gen = gen + 1 local myGen = gen
            btn.Text = "STOP" btn.BackgroundColor3 = Tone(Config.Colors.Danger)
            task.spawn(function()
                while State.Active and running and gen == myGen do
                    local opStr = RemoteFirer.CleanArgs(template, box.Text, true)
                    local packed = RemoteFirer.ParseArgs(opStr)
                    pcall(RemoteFirer.Fire, inst, packed)
                    RunService.Heartbeat:Wait()
                end
            end)
        end))
    end
    local function clearLevers()
        for _, c in ipairs(rfLevers:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        for k in pairs(leverSeen) do leverSeen[k] = nil end
    end

    -- Advanced toggle: hide the raw manual firer by default; reveal it on demand.
    local advancedSet = {rfSpy, rfUseful, rfDropdown.Frame, rfDetected, rfBox, rfFire, rfAutoOP, rfLoop, rfWatch, rfKeys}
    local advancedOn = false
    local function setAdvanced(on)
        advancedOn = on
        for _, o in ipairs(advancedSet) do o.Visible = on end
        rfAdvanced.Text = on and "Advanced (manual firer): ON" or "Advanced (manual firer): OFF"
    end
    setAdvanced(false)
    table.insert(State.Connections, rfAdvanced.MouseButton1Click:Connect(function() setAdvanced(not advancedOn) end))

    -- Fill the dropdown from the last scan, honouring the "Useful only" filter.
    -- Useful only -> hide Roblox's built-ins (score 0); off -> show everything, still ranked.
    local function buildList()
        local items, useful = {}, 0
        for _, e in ipairs(State.Features.RemoteFirer.Remotes) do
            if e.score == 2 then useful = useful + 1 end
            if (not usefulOnly) or e.score >= 1 then table.insert(items, e.display) end
        end
        rfDropdown:SetItems(items)
        rfRefresh.Text = ("Refresh remotes (%d shown, %d flagged *)"):format(#items, useful)
    end

    local function refresh()
        rfRefresh.Text = "Scanning..."
        task.spawn(function()
            RemoteFirer.Enumerate()
            buildList()
        end)
    end
    table.insert(State.Connections, rfRefresh.MouseButton1Click:Connect(refresh))
    table.insert(State.Connections, rfUseful.MouseButton1Click:Connect(function()
        usefulOnly = not usefulOnly
        rfUseful.Text = usefulOnly and "Useful only: ON" or "Useful only: OFF (all)"
        buildList()
    end))

    -- Remote Spy toggle. ON hooks the game's own remote calls and logs the REAL args it sends -
    -- then picking a remote shows "LIVE from spy" with real values instead of decompiled guesses.
    -- Needs a hook-capable executor (Xeno); on Solara it reports that it can't and stays on decompile.
    local spyUpdater = nil
    table.insert(State.Connections, rfSpy.MouseButton1Click:Connect(function()
        if RemoteFirer.Spy.on then
            RemoteFirer.StopSpy()
            rfSpy.Text = "Remote Spy: OFF (" .. RemoteFirer.SpyCount() .. " caught)"
            if spyUpdater then task.cancel(spyUpdater) spyUpdater = nil end
            return
        end
        local ok, note = RemoteFirer.StartSpy()
        if not ok then
            rfSpy.Text = "Remote Spy: n/a"
            rfOutput.Text = "Remote Spy: " .. note
            return
        end
        rfOutput.Text = "Remote Spy: " .. note
        -- While on, keep the button's live count ticking so you can see captures roll in.
        spyUpdater = task.spawn(function()
            while State.Active and RemoteFirer.Spy.on do
                rfSpy.Text = "Remote Spy: ON (" .. RemoteFirer.SpyCount() .. " caught)"
                task.wait(0.4)
            end
        end)
    end))

    -- Dump everything to a JSON file Claude can read off disk (inventory + scores + best-known args).
    table.insert(State.Connections, rfDump.MouseButton1Click:Connect(function()
        rfDump.Text = "Dumping..."
        task.spawn(function()
            local ok, note = RemoteFirer.DumpToFile()
            rfDump.Text = "Dump remotes to file (for Claude)"
            rfOutput.Text = ok and ("Dumped -> workspace/judo-remotes.json\n" .. note) or ("Dump failed: " .. tostring(note))
        end)
    end))

    -- Value Watcher: snapshot your stats, then show what moves when you fire a remote. No hooks needed.
    local watchUpdater = nil
    table.insert(State.Connections, rfWatch.MouseButton1Click:Connect(function()
        if RemoteFirer.Watch.base then
            RemoteFirer.Watch.base = nil
            rfWatch.Text = "Watch values: OFF"
            rfWatchInfo.Text = ""
            if watchUpdater then task.cancel(watchUpdater) watchUpdater = nil end
            return
        end
        local base = RemoteFirer.Snapshot()
        RemoteFirer.Watch.base = base
        local n = 0 for _ in pairs(base) do n = n + 1 end
        local ws = base["Humanoid.WalkSpeed"]
        rfWatch.Text = "Watch values: ON (armed)"
        rfWatchInfo.Text = "armed: " .. n .. " values tracked"
            .. (ws and (", WalkSpeed=" .. tostring(ws)) or "")
            .. "\nnow Fire / Auto OP / Loop a remote and watch what changes"
        watchUpdater = task.spawn(function()
            while State.Active and RemoteFirer.Watch.base do
                local b = RemoteFirer.Watch.base
                local now = RemoteFirer.Snapshot()
                local changes = {}
                for k, v in pairs(now) do
                    if b[k] == nil then
                        b[k] = v -- lazy-baseline values that appear after arming (survives respawn / late load)
                    elseif b[k] ~= v then
                        table.insert(changes, {label = k, from = b[k], to = v})
                    end
                end
                table.sort(changes, function(a, c) return a.label < c.label end)
                if #changes > 0 then
                    local lines = {}
                    for i = 1, math.min(#changes, 8) do
                        local c = changes[i]
                        local mean = RemoteFirer.Describe(c.label)
                        lines[i] = c.label .. ":  " .. tostring(c.from) .. " -> " .. tostring(c.to)
                            .. (mean and ("   [" .. mean .. "]") or "")
                    end
                    rfWatch.Text = "Watch values: ON (" .. #changes .. " changed)"
                    rfWatchInfo.Text = table.concat(lines, "\n")
                end
                task.wait(0.2)
            end
        end)
    end))

    -- Find levers (test all): fire every remote with a gentle probe and report what each one changes,
    -- translated to plain English via the dictionary. Discovers OP remotes by effect, not name.
    local discoverTask = nil
    table.insert(State.Connections, rfDiscover.MouseButton1Click:Connect(function()
        if discoverTask then -- already running -> stop
            State.Features.RemoteFirer.DiscoverStop = true
            return
        end
        local list = {}
        for _, e in ipairs(State.Features.RemoteFirer.Remotes) do
            if (not usefulOnly) or e.score >= 1 then table.insert(list, e) end
        end
        if #list == 0 then rfOutput.Text = "No remotes - hit Refresh first." return end
        State.Features.RemoteFirer.DiscoverStop = false
        clearLevers()
        rfDiscover.Text = "Find levers: STOP (scanning...)"
        rfWatchInfo.Text = "scanning " .. #list .. " remotes (duds skip fast)..."
        local hits = 0
        discoverTask = task.spawn(function()
            RemoteFirer.Discover({
                list = list,
                probe = DISCOVER_VALUE,
                shouldStop = function() return (not State.Active) or State.Features.RemoteFirer.DiscoverStop end,
                onProgress = function(i, total, name)
                    rfDiscover.Text = ("Find levers: STOP (%d/%d)"):format(i, total)
                end,
                onHit = function(rec)
                    for _, c in ipairs(rec.changes) do
                        addLeverRow(c.meaning, c.label, rec.inst, rec.template)
                        hits = hits + 1
                    end
                    rfWatchInfo.Text = hits .. " lever(s) found - set a number and Set & hold:"
                end,
            })
            rfDiscover.Text = "Find levers (test all)"
            if hits == 0 then rfWatchInfo.Text = "scan done - nothing moved. Turn Advanced on + Useful only OFF to test everything, or play the game a bit first so remotes have detectable args."
            else rfWatchInfo.Text = hits .. " lever(s) found - set a number on each and Set & hold." end
            discoverTask = nil
        end)
    end))

    -- One fire with the current box args. Returns a short status string.
    local function fireOnce()
        local sel = State.Features.RemoteFirer.Selected
        if not sel then return "Pick a remote first." end
        local packed, warns = RemoteFirer.ParseArgs(rfBox.Text)
        local ok, res = RemoteFirer.Fire(sel.inst, packed)
        local w = (#warns > 0) and ("\n(" .. table.concat(warns, "; ") .. ")") or ""
        return (ok and ("OK -> " .. tostring(res)) or ("ERROR: " .. tostring(res))) .. w
    end

    table.insert(State.Connections, rfFire.MouseButton1Click:Connect(function()
        rfOutput.Text = fireOnce()
    end))

    -- Auto OP: detect the args, KEEP real literals (keys/flags like 1055299), and drop a huge value
    -- into every payload slot (the variable args), then fire. One click to see if a remote lets you
    -- blow a value past normal limits. Turn Loop Fire on first to hold it against a game that resets.
    table.insert(State.Connections, rfAutoOP.MouseButton1Click:Connect(function()
        local sel = State.Features.RemoteFirer.Selected
        if not sel then rfOutput.Text = "Pick a remote first." return end
        rfOutput.Text = "Auto OP: detecting..."
        task.spawn(function()
            local args = RemoteFirer.DetectSignature(sel.inst)
            if not args then
                rfOutput.Text = "Auto OP: couldn't read the args from the client code.\nType a payload in the box and Fire."
                return
            end
            local opStr, nReplaced = RemoteFirer.CleanArgs(args, OP_VALUE, true)
            rfBox.Text = opStr
            if nReplaced == 0 then
                rfOutput.Text = "Auto OP: every arg is a fixed literal - nothing to blast.\nKept: (" .. opStr .. "). Edit manually if you want."
                return
            end
            local status = fireOnce()
            rfOutput.Text = ("Auto OP: kept keys, set %d slot(s) to %s, fired.\n%s\nTip: flip Loop Fire ON to hold it."):format(nReplaced, OP_VALUE, status)
        end)
    end))

    -- Loop Fire: re-fire the selected remote every frame with whatever's CURRENTLY in the box,
    -- so it out-races a game that re-sets the value each frame (e.g. the stamina speed remote).
    -- Edit the box while it's looping and the new value takes effect live.
    local function setLoop(on)
        if on == State.Features.RemoteFirer.Looping then return end
        State.Features.RemoteFirer.Looping = on
        rfLoop.Text = on and "Loop Fire: ON (fighting)" or "Loop Fire: OFF"
        rfLoop.BackgroundColor3 = on and Color3.fromRGB(200, 50, 50) or Config.Colors.Secondary
        if on then
            if not State.Features.RemoteFirer.Selected then
                rfOutput.Text = "Pick a remote first."
                State.Features.RemoteFirer.Looping = false
                rfLoop.Text = "Loop Fire: OFF"
                rfLoop.BackgroundColor3 = Config.Colors.Secondary
                return
            end
            State.Features.RemoteFirer.Gen += 1
            local myGen = State.Features.RemoteFirer.Gen
            task.spawn(function()
                local count, lastShow, lastStatus = 0, 0, ""
                while State.Active and State.Features.RemoteFirer.Looping and State.Features.RemoteFirer.Gen == myGen do
                    lastStatus = fireOnce()
                    count += 1
                    if tick() - lastShow > 0.25 then -- don't spam the label every frame
                        rfOutput.Text = "looping: " .. count .. " fires\n" .. lastStatus
                        lastShow = tick()
                    end
                    RunService.Heartbeat:Wait()
                end
            end)
        end
    end
    table.insert(State.Connections, rfLoop.MouseButton1Click:Connect(function()
        setLoop(not State.Features.RemoteFirer.Looping)
    end))

    refresh() -- fill the dropdown once when the UI builds
    end) -- testing page

    -- ---------- SETTINGS > ADVANCED: every number / on-off setting of the combat features, auto-listed ----------
    safe("Advanced page", function()
        local C = State.AdvCore
        local pg = State.Pages.Advanced
        if not C or not pg then return end
        local build
        local builtCount = 0
        local function countFields()
            local n = 0
            for _, fe in ipairs(C.FEATS) do n += #C.fields(fe[1]) end
            return n
        end
        build = function()
            for _, c in ipairs(pg:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            for i = #State.Sections, 1, -1 do if State.Sections[i].parent == pg then table.remove(State.Sections, i) end end
            -- forget everything that belonged to the old controls (hooks, search entries, section bodies, tone colours)
            C.dropOwner("adv")
            for i = #(State.Registry or {}), 1, -1 do local e = State.Registry[i] if e.inst and not e.inst.Parent then table.remove(State.Registry, i) end end
            for body in pairs(State.SectionBodies or {}) do if not body.Parent then State.SectionBodies[body] = nil end end
            C.setOwner("adv")
            local okB, errB = pcall(function()
            UI:CreateInfo(pg, "ADVANCED  -  every number and on/off setting of Aim lock, ESP, FOV circle, Trigger bot, Dodge, Invisibility and the Stabilizer, listed automatically (new settings appear by themselves). Changes apply instantly and are remembered. If you also change the same setting on its own page, press Rescan to refresh the sliders here. Search (Ctrl+F) finds these too.")
            local rescan = UI:CreateButton(pg, "Rescan for new settings", Config.Colors.Header)
            table.insert(State.Connections, rescan.MouseButton1Click:Connect(function()
                local okR = pcall(build)
                Notify(okR and "Advanced page rebuilt" or "Advanced page rebuild failed (see F9)")
            end))
            for _, fe in ipairs(C.FEATS) do
                local fname, title = fe[1], fe[2]
                local t = C.feat(fname)
                local list = t and C.fields(fname) or {}
                if #list > 0 then
                    local sec = UI:CreateSection(pg, title .. "  -  " .. #list .. " settings", false)
                    local mine = {}
                    for _, field in ipairs(list) do
                        local v = t[field]
                        local label = (field:gsub("(%l)(%u)", "%1 %2")) .. "  (" .. title .. ")"
                        local ap
                        if type(v) == "number" then
                            ap = C.number(sec, fname, field, label)
                        elseif type(v) == "boolean" then
                            ap = C.bool(sec, fname, field, label, "Adv_" .. fname .. "_" .. field)
                        else
                            local en = C.ENUMS[fname] and C.ENUMS[fname][field]
                            if en then ap = C.enum(sec, fname, field, label, en)
                            else ap = C.text(sec, fname, field, label) end
                        end
                        if ap then mine[#mine + 1] = ap end
                    end
                    local rb = UI:CreateButton(sec, "Reset the " .. title .. " values above to their startup values", Config.Colors.Danger)
                    table.insert(State.Connections, rb.MouseButton1Click:Connect(function()
                        local tt = C.feat(fname)
                        if not tt then return end
                        for field, val in pairs(C.orig[fname] or {}) do tt[field] = val end
                        local st = C.store(fname)
                        for k in pairs(st) do st[k] = nil end
                        SaveStore()
                        C.refresh() -- every control of these settings (this page AND the feature pages) shows the startup values again
                        if fname == "LockOn" and State.AimSync then pcall(State.AimSync) end
                        if fname == "Dodge" and State.DodgeSync then pcall(State.DodgeSync) end
                        Notify(title .. ": advanced values reset")
                    end))
                end
            end
            end) -- pcall: a failure part-way leaves a shorter page, never a broken window
            C.setOwner("page")
            if not okB then
                warn("[Judo Hub] Advanced page build error: " .. tostring(errB))
                State.UIErrors[#State.UIErrors + 1] = "Advanced page (partial)"
            end
            builtCount = countFields()
            pcall(State.PruneTones)
            if State.AddBadges then pcall(State.AddBadges) end
        end
        build()
        -- settings that only appear later (created when a feature first runs) are picked up once, a few seconds after startup
        local myGui = State.Gui
        local function lateRescan(tries)
            if not (State.Active and State.Gui == myGui and pg.Parent) then return end
            if countFields() == builtCount then return end
            if pg.Visible and tries < 4 then -- don't rebuild under the user's hands: try again in a few seconds
                task.delay(5, function() lateRescan(tries + 1) end)
                return
            end
            pcall(build)
        end
        task.delay(3, function() lateRescan(0) end)
    end)

    -- ---------- SETTINGS ----------
    safe("Settings", function()
        local srcText = ({memory = "this Roblox session's memory (the hub was reloaded)", file = "the file judo-hub-settings.json", fresh = "nothing yet (first run, defaults in use)"})[State.StoreFrom] or tostring(State.StoreFrom)
        UI:CreateInfo(settPage, "SETTINGS  -  loaded from: " .. srcText .. ".")
        UI:CreateToggle(settPage, "Persist", "Keep hub after teleport / server hop", State.Features.Persist.On, function(on)
            State.Features.Persist.On = on
            State.Toggles.Persist:Set(on)
            StoreSave("persist", State.Features.Persist, PERSIST_KEYS)
            if on then
                local ok, why = QueueRehub()
                Notify(ok and "Hub will come back after a teleport" or ("Can't keep: " .. tostring(why)))
            end
        end)
        local chkBtn = UI:CreateButton(settPage, "Check keep-after-teleport (shows what works)", Config.Colors.Header)
        table.insert(State.Connections, chkBtn.MouseButton1Click:Connect(function()
            local ok, info = QueueRehub()
            local autoexec = "unknown"
            if isfile then pcall(function() autoexec = tostring(isfile("../autoexec/judo-autoload.lua") or isfile("autoexec/judo-autoload.lua")) end) end
            warn("[Judo Hub] keep-after-teleport: " .. tostring(info) .. " | autoexec loader visible from workspace: " .. autoexec)
            Notify(ok and "Queued - the hub should come back after a teleport" or ("Won't come back: " .. tostring(info)))
        end))
        UI:CreateInfo(settPage, "Keeps the hub with you when a game sends you to another place or server. It cannot stay when you quit to the Roblox home screen or close the game - the executor only runs while a game is open, so inject again after rejoining.")
        UI:CreateInfo(settPage, "Where settings are kept: always in memory (getgenv().JudoStore), which survives hub reloads and teleports for as long as Roblox stays open. If this executor lets scripts write files, they are ALSO written to judo-hub-settings.json (best effort - not every executor can). Use Export in Settings > Appearance > Backup for a copy that outlives Roblox.")
        local saveBtn = UI:CreateButton(settPage, "Save all settings now", Config.Colors.Success)
        table.insert(State.Connections, saveBtn.MouseButton1Click:Connect(function()
            if State.FlushStore then State.FlushStore() end
            if State.AimSaveNow then State.AimSaveNow() end
            local fileOk = false
            if writefile and readfile then
                local okR, raw = pcall(readfile, "judo-hub-settings.json")
                fileOk = okR and type(raw) == "string" and #raw > 2
            end
            Notify(fileOk and "Settings saved (memory + file judo-hub-settings.json)" or "Settings saved in memory (kept until Roblox closes). No readable file here, so use Export in Appearance > Backup for a permanent copy")
        end))
        local resetBtn = UI:CreateButton(settPage, "Reset saved settings (back to defaults)", Config.Colors.Danger)
        table.insert(State.Connections, resetBtn.MouseButton1Click:Connect(function()
            -- clear the SAME table in place: sliders/keybinds already built keep working and the global JudoStore follows
            local keep, keepWL = State.Store.loaderURL, State.Store.wl -- the whitelist protects people: a settings reset never empties it
            for k in pairs(State.Store) do State.Store[k] = nil end
            State.Store.sliders, State.Store.keys, State.Store.sections = {}, {}, {}
            State.Store.loaderURL, State.Store.wl = keep, keepWL
            env.JudoStore = State.Store
            State.AimSaveNow = nil -- don't let the unload re-save the old aim settings
            if writefile then
                pcall(writefile, "judo-hub-settings.json", "{}")
                pcall(writefile, "judo-aimlock.json", "{}")
            end
            Notify("Saved settings wiped (memory + file). Reload the hub to get the defaults on screen")
        end))
        UI:CreateKeybind(settPage, "Toggle UI", State.UIKey, function(k) State.UIKey = k end)
        UI:CreateKeybind(settPage, "Reload hub from file", State.ReloadKey, function(k) State.ReloadKey = k end)
        UI:CreateInfo(settPage, "Reload swaps in the newest hub (from the web loader, or judo-hub.lua in your workspace folder if the executor has one). If the new code has an error, your current hub keeps running.")
        local reloadBtn = UI:CreateButton(settPage, "Reload hub now", Config.Colors.Success)
        table.insert(State.Connections, reloadBtn.MouseButton1Click:Connect(function() ReloadHub() end))
        local unloadBtn = UI:CreateButton(settPage, "Unload Script", Config.Colors.Danger)
        table.insert(State.Connections, unloadBtn.MouseButton1Click:Connect(env.JudoUnload))
    end)

    -- ---------- PROFILES: 3 slots, kept in memory (getgenv().JudoProfiles) ----------
    safe("Profiles", function()
        local C = State.AdvCore
        local sec = UI:CreateSection(settPage, "Profiles  -  3 named quick save slots (kept in memory)", false)
        UI:CreateInfo(sec, "A profile is a snapshot of your remembered settings (sliders, keybinds, extras) plus the Aim / ESP / FOV / Trigger / Dodge values. Slots live in memory, so they survive hub reloads and teleports but NOT closing Roblox (use Export for that). Loading a slot moves the sliders and switches right away; a few appearance settings may need Reload hub. Type a name first if you want one.")
        env.JudoProfiles = type(env.JudoProfiles) == "table" and env.JudoProfiles or {}
        local P = env.JudoProfiles
        local nameBox = UI:CreateTextBox(sec, "profile name (used by the next Save button you press)")
        local loadBtns = {}
        local function loadText(slot)
            local sn = P[slot]
            if type(sn) ~= "table" then return "Load slot " .. slot .. " (empty)" end
            return "Load slot " .. slot .. ": " .. tostring(sn.name or "unnamed"):sub(1, 24) .. " (saved " .. tostring(sn.at) .. ")"
        end
        for slot = 1, 3 do
            local saveB = UI:CreateButton(sec, "Save current settings to slot " .. slot, Config.Colors.Header)
            local loadB = UI:CreateButton(sec, loadText(slot), Config.Colors.Header)
            loadBtns[slot] = loadB
            table.insert(State.Connections, saveB.MouseButton1Click:Connect(function()
                if not C then Notify("Profiles need the Advanced core (it failed to build)") return end
                if State.FlushStore then pcall(State.FlushStore) end
                local okT, at = pcall(os.date, "%H:%M")
                local nm = tostring(nameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                local snap = {at = okT and at or "?", name = (nm ~= "" and nm:sub(1, 30)) or ("Slot " .. slot), store = C.copy(State.Store) or {}, feats = {}}
                snap.store.loaderURL = nil
                for _, fe in ipairs(C.FEATS) do
                    local t = C.feat(fe[1])
                    if t then
                        local o = {}
                        for _, k in ipairs(C.fields(fe[1])) do o[k] = t[k] end
                        snap.feats[fe[1]] = o
                    end
                end
                P[slot] = snap
                loadB.Text = loadText(slot)
                Notify("Saved profile '" .. snap.name .. "' to slot " .. slot)
            end))
            table.insert(State.Connections, loadB.MouseButton1Click:Connect(function()
                local snap = P[slot]
                if type(snap) ~= "table" or not C then Notify("Slot " .. slot .. " is empty") return end
                local keepURL, keepWL = State.Store.loaderURL, State.Store.wl -- the loader address and the whitelist are never replaced by a profile
                local newStore = C.copy(snap.store) or {}
                for k in pairs(State.Store) do State.Store[k] = nil end
                for k, v in pairs(newStore) do State.Store[k] = v end
                for _, k in ipairs({"sliders", "keys", "sections"}) do
                    if type(State.Store[k]) ~= "table" then State.Store[k] = {} end
                end
                State.Store.loaderURL, State.Store.wl = keepURL, keepWL
                for fname, fields in pairs(type(snap.feats) == "table" and snap.feats or {}) do
                    local t = C.feat(fname)
                    if t and type(fields) == "table" then
                        for k, v in pairs(fields) do
                            if C.isField(k, t[k], fname) and type(t[k]) == type(v) then t[k] = v end
                        end
                    end
                end
                if State.AimSync then pcall(State.AimSync) end
                if State.DodgeSync then pcall(State.DodgeSync) end
                if State.LoadSliders then pcall(State.LoadSliders) end -- ordinary sliders jump to the profile's positions (and apply them)
                pcall(C.refresh) -- Advanced / extras controls re-read the feature values
                SaveStore()
                Notify("Loaded profile '" .. tostring(snap.name or slot) .. "' (slot " .. slot .. ")")
            end))
        end
    end)

    -- ---------- INFO PAGE: live status, executor functions, errors, what changed ----------
    safe("Diagnostics", function()
        local pg = State.Pages.Diagnostics
        local ge = (getgenv and getgenv()) or {}
        local startedAt = tick()
        UI:CreateInfo(pg, "INFO  -  what this hub is running on, whether anything failed to build, and what's new.")
        local secLive = UI:CreateSection(pg, "Live status", true)
        local live = UI:CreateInfo(secLive, "measuring...")
        local function has(n)
            if ge[n] ~= nil then return true end
            local okG, v = pcall(function() return _G[n] end)
            return okG and v ~= nil
        end
        local exName = "unknown"
        if type(identifyexecutor) == "function" then
            local okE, a, b = pcall(identifyexecutor)
            if okE and a then exName = tostring(a) .. (b and (" " .. tostring(b)) or "") end
        elseif type(getexecutorname) == "function" then
            local okE, a = pcall(getexecutorname)
            if okE and a then exName = tostring(a) end
        end
        local frames, lastT, fps = 0, tick(), 0
        table.insert(State.Connections, RunService.Heartbeat:Connect(function() frames += 1 end))
        task.spawn(function()
            while State.Active do
                task.wait(1)
                local now = tick()
                fps = frames / math.max(now - lastT, 0.001)
                frames, lastT = 0, now
                if pg.Visible then
                    local ping = "?"
                    pcall(function() ping = tostring(math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)) .. " ms" end)
                    local url = type(ge.JudoLoaderURL) == "string" and ge.JudoLoaderURL or "(none - Reload falls back to files)"
                    live.Text = ("FPS %d  |  ping %s  |  players %d  |  hub uptime %d min\nExecutor: %s\nPlace %s  |  settings loaded from: %s\nLoader URL: %s"):format(math.floor(fps + 0.5), ping, #Players:GetPlayers(), math.floor((now - startedAt) / 60), exName, tostring(game.PlaceId), tostring(State.StoreFrom), url:sub(1, 90))
                end
            end
        end)

        local secEnv = UI:CreateSection(pg, "Executor functions", false)
        local present, missing = {}, {}
        for _, n in ipairs({"Drawing", "loadstring", "getgenv", "gethui", "writefile", "readfile", "isfile", "setclipboard", "queue_on_teleport", "request", "hookfunction", "getconnections", "newcclosure", "firetouchinterest", "fireclickdetector", "fireproximityprompt", "sethiddenproperty", "setsimulationradius", "getnilinstances", "mousemoverel", "identifyexecutor"}) do
            if has(n) then present[#present + 1] = n else missing[#missing + 1] = n end
        end
        local okH = pcall(function() return game.HttpGet ~= nil end)
        table.insert(okH and present or missing, "game:HttpGet")
        UI:CreateInfo(secEnv, "Available: " .. table.concat(present, ", "))
        UI:CreateInfo(secEnv, "Missing: " .. (#missing > 0 and table.concat(missing, ", ") or "none") .. "\n(features that need a missing function turn themselves off or say so)")

        local secErr = UI:CreateSection(pg, "Build errors and log", false)
        local errLbl = UI:CreateInfo(secErr, "")
        local function refreshErr()
            local lines = {}
            if #State.UIErrors == 0 then lines[1] = "UI blocks that failed to build: none" else lines[1] = "UI blocks that failed to build: " .. table.concat(State.UIErrors, ", ") .. "  (details in F9)" end
            local buf = State.LogLines or {}
            for i = math.max(1, #buf - 11), #buf do lines[#lines + 1] = tostring(buf[i]):sub(1, 140) end
            errLbl.Text = table.concat(lines, "\n")
        end
        refreshErr()
        local rb = UI:CreateButton(secErr, "Refresh", Config.Colors.Header)
        table.insert(State.Connections, rb.MouseButton1Click:Connect(refreshErr))
        local cb = UI:CreateButton(secErr, "Copy the whole log", Config.Colors.Header)
        table.insert(State.Connections, cb.MouseButton1Click:Connect(function()
            local okT, txt = pcall(function()
                local parts = {}
                for _, l in ipairs(State.LogLines or {}) do parts[#parts + 1] = tostring(l) end
                return "UI errors: " .. table.concat(State.UIErrors, ", ") .. "\n" .. table.concat(parts, "\n")
            end)
            txt = okT and txt or "(log could not be read)"
            if type(setclipboard) == "function" then
                Notify(pcall(setclipboard, txt) and "Log copied" or "Clipboard copy failed")
            else
                warn(txt)
                Notify("No clipboard here - log printed to F9")
            end
        end))

        local secNew = UI:CreateSection(pg, "What changed in this build", true)
        UI:CreateInfo(secNew, "- Settings: kept in memory first (survives reloads and teleports while Roblox is open); the file is only a bonus.\n- Settings > Advanced: every number / on-off setting of the combat features, auto-listed, searchable and saved.\n- Settings > Profiles: 3 save slots.\n- Aim extras, ESP extras, Trigger extras: lead and switching, humanize, per-weapon profiles, ESP performance and color modes, trigger bursts.\n- Telekinesis has a Hold mode (objects follow your mouse); Fling ALL can be cancelled by pressing it again.\n- Toasts no longer pile up; colors follow meaning.\n- This Info page.")
    end)


    -- ============ POLISH: themes, scale/opacity/resize, favorites, animations, setup assistant ============
    local A = State.Features.Appear
    local ScaleObj = Create("UIScale", {Parent = main, Scale = 1})
    local userScale = 1
    -- extra UI preferences (compact mode, text size, last page) live in their own settings slot
    local U2_KEYS = {"Last", "Compact", "Text", "PX", "PY"}
    local U2 = {Last = "Aim", Compact = false, Text = 100, PX = -1, PY = -1} -- PX/PY = remembered window position (-1 = centre)
    pcall(StoreLoad, "ui2", U2, U2_KEYS)
    local function C3(r, g, b) return Color3.fromRGB(r, g, b) end
    local THEMES = {
        {"Midnight", {Main = C3(17, 18, 23), Secondary = C3(28, 30, 38), Accent = C3(96, 165, 250), Accent2 = C3(167, 139, 250), Text = C3(244, 245, 250), TextDark = C3(176, 183, 198), Header = C3(36, 39, 50), Card = C3(25, 27, 35), CardHover = C3(31, 34, 44), Off = C3(62, 66, 80), Sidebar = C3(21, 22, 28), Border = C3(42, 45, 55)}},
        {"Graphite", {Main = C3(22, 22, 24), Secondary = C3(33, 33, 36), Accent = C3(160, 168, 184), Accent2 = C3(110, 118, 134), Header = C3(44, 44, 48), Card = C3(29, 29, 32), CardHover = C3(37, 37, 41), Off = C3(70, 70, 76), Sidebar = C3(18, 18, 20), Border = C3(50, 50, 55)}},
        {"Violet", {Main = C3(18, 15, 26), Secondary = C3(30, 25, 43), Accent = C3(168, 110, 255), Accent2 = C3(236, 120, 220), Header = C3(42, 35, 60), Card = C3(26, 21, 38), CardHover = C3(34, 28, 50), Off = C3(66, 58, 88), Sidebar = C3(14, 11, 21), Border = C3(52, 44, 74)}},
        {"Crimson", {Main = C3(22, 14, 16), Secondary = C3(36, 22, 26), Accent = C3(240, 84, 100), Accent2 = C3(255, 150, 90), Header = C3(52, 32, 37), Card = C3(30, 19, 22), CardHover = C3(40, 25, 29), Off = C3(80, 56, 62), Sidebar = C3(17, 10, 12), Border = C3(64, 38, 44)}},
        {"Emerald", {Main = C3(13, 22, 19), Secondary = C3(20, 36, 30), Accent = C3(52, 211, 153), Accent2 = C3(96, 200, 250), Header = C3(28, 52, 43), Card = C3(17, 30, 25), CardHover = C3(22, 40, 33), Off = C3(52, 80, 70), Sidebar = C3(10, 17, 14), Border = C3(34, 60, 50)}},
        {"Ocean", {Main = C3(12, 19, 30), Secondary = C3(18, 30, 48), Accent = C3(56, 189, 248), Accent2 = C3(99, 102, 241), Header = C3(26, 44, 70), Card = C3(15, 26, 41), CardHover = C3(20, 34, 54), Off = C3(52, 70, 98), Sidebar = C3(9, 15, 24), Border = C3(32, 52, 80)}},
        {"Snow", {Main = C3(240, 242, 247), Secondary = C3(226, 230, 238), Accent = C3(59, 130, 246), Accent2 = C3(139, 92, 246), Text = C3(24, 27, 36), TextDark = C3(88, 96, 112), Header = C3(214, 219, 230), Card = C3(250, 251, 253), CardHover = C3(238, 241, 247), Off = C3(176, 183, 198), Sidebar = C3(232, 235, 242), Border = C3(205, 211, 222)}},
    }
    local ACCENTS = {{"Theme default", -1}, {"Blue", 212}, {"Cyan", 188}, {"Green", 150}, {"Lime", 90}, {"Yellow", 48}, {"Orange", 26}, {"Red", 356}, {"Pink", 322}, {"Purple", 268}}

    local function buildColors(name, hue)
        local base
        for _, t in ipairs(THEMES) do if t[1] == name then base = t[2] end end
        base = base or THEMES[1][2]
        local out = {Danger = Config.Colors.Danger, Success = Config.Colors.Success}
        for k, v in pairs(THEMES[1][2]) do out[k] = base[k] or v end
        if hue and hue >= 0 then
            out.Accent = Color3.fromHSV(hue / 360, 0.62, 1)
            out.Accent2 = Color3.fromHSV(((hue + 40) % 360) / 360, 0.5, 1)
        end
        return out
    end

    -- Re-colour everything that already exists: every colour that equals an OLD theme colour becomes the NEW one.
    local function ApplyColors(newC)
        local list = {}
        for k, v in pairs(newC) do
            local old = Config.Colors[k]
            if old and old ~= v then list[#list + 1] = {old, v} end
        end
        pcall(State.PruneTones)
        for _, t in ipairs(State.ToneList or {}) do list[#list + 1] = {t[1], t[2]:Lerp(newC.Card, 0.45), t} end
        local function map(c) for _, p in ipairs(list) do if p[1] == c then return p[2] end end end
        local function fix(d)
            if d:IsA("GuiObject") then
                local n = map(d.BackgroundColor3)
                if n then d.BackgroundColor3 = n end
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    n = map(d.TextColor3)
                    if n then d.TextColor3 = n end
                    if d:IsA("TextBox") then n = map(d.PlaceholderColor3) if n then d.PlaceholderColor3 = n end end
                end
                if d:IsA("ScrollingFrame") then n = map(d.ScrollBarImageColor3) if n then d.ScrollBarImageColor3 = n end end
            elseif d:IsA("UIStroke") then
                local n = map(d.Color)
                if n then d.Color = n end
            elseif d:IsA("UIGradient") then
                local ks = d.Color.Keypoints
                if #ks == 2 then
                    local a, b = map(ks[1].Value), map(ks[2].Value)
                    if a or b then d.Color = ColorSequence.new(a or ks[1].Value, b or ks[2].Value) end
                end
            end
        end
        for _, d in ipairs(gui:GetDescendants()) do pcall(fix, d) end
        for _, p in ipairs(list) do if p[3] then p[3][1] = p[2] end end -- tone entries now hold their new colour
        for k, v in pairs(newC) do Config.Colors[k] = v end
    end
    local function ApplyTheme(name, hue)
        if name ~= nil then A.Theme = name end
        if hue ~= nil then A.Hue = hue end
        ApplyColors(buildColors(A.Theme, A.Hue))
        StoreSave("appear", A, APPEAR_KEYS)
    end
    State.ApplyTheme = ApplyTheme

    -- Opacity: fade every panel background (text stays solid).
    local ORIG = setmetatable({}, {__mode = "k"})
    local function ApplyAlpha(a)
        local skip = {}
        for _, b in pairs(State.TabBgs) do skip[b] = true end
        local function one(d)
            if skip[d] or not d:IsA("GuiObject") then return end
            local o = ORIG[d]
            if o == nil then o = d.BackgroundTransparency ORIG[d] = o end
            if o < 0.99 then d.BackgroundTransparency = 1 - (1 - o) * a end
        end
        one(main)
        for _, d in ipairs(main:GetDescendants()) do one(d) end
    end

    -- Resize grip (bottom-right corner).
    local grip, rs
    safe("Resize grip", function()
    grip = Create("TextButton", {Name = "ResizeGrip", Parent = main, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -20, 1, -20), BackgroundTransparency = 1, Text = "◢", TextColor3 = Config.Colors.TextDark, TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 50})
    table.insert(State.Connections, grip.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            rs = {p = i.Position, w = main.AbsoluteSize.X, h = main.AbsoluteSize.Y}
        end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(i)
        if rs and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local sc = math.max(ScaleObj.Scale, 0.1)
            local w = math.clamp((rs.w + (i.Position.X - rs.p.X)) / sc, 460, 1200)
            local h = math.clamp((rs.h + (i.Position.Y - rs.p.Y)) / sc, 360, 900)
            main.Size = UDim2.fromOffset(w, h)
            Config.WindowSize = Vector2.new(w, h)
            State.WinMax = false
        end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(i)
        if rs and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            rs = nil
            A.W, A.H = math.floor(Config.WindowSize.X), math.floor(Config.WindowSize.Y)
            StoreSave("appear", A, APPEAR_KEYS)
        end
    end))
    end) -- resize grip
    -- Saved window size, then shrink to fit the screen (a 600x500 window is taller than a small Roblox window).
    local function fitToScreen()
        local w, h = Config.WindowSize.X, Config.WindowSize.Y
        if A.W >= 460 and A.H >= 360 then
            w, h = A.W, A.H
        else -- nothing saved yet: use a roomier default on a big screen (small screens keep 600x500, then shrink to fit below)
            local okV, vp = pcall(function() return workspace.CurrentCamera.ViewportSize end)
            if okV and vp and vp.X >= 1100 and vp.Y >= 700 then
                w, h = math.clamp(math.floor(vp.X * 0.52), 640, 900), math.clamp(math.floor(vp.Y * 0.68), 520, 720)
            end
        end
        local sz = gui.AbsoluteSize
        if sz.X > 200 and sz.Y > 200 then
            w = math.clamp(w, 380, math.max(380, sz.X - 24))
            h = math.clamp(h, 300, math.max(300, sz.Y - 24))
        end
        local resized = (math.abs(main.Size.X.Offset - w) > 1 or math.abs(main.Size.Y.Offset - h) > 1)
        Config.WindowSize = Vector2.new(w, h)
        if not State.Minimized then main.Size = UDim2.fromOffset(w, h) end
        if resized then main.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2) end
        if U2.PX >= 0 and U2.PY >= 0 and sz.X > 200 and sz.Y > 200 then -- remembered position (kept on-screen)
            main.Position = UDim2.fromOffset(math.clamp(U2.PX, 0, math.max(0, sz.X - w)), math.clamp(U2.PY, 0, math.max(0, sz.Y - h)))
            return
        end
        local ap = main.AbsolutePosition - gui.AbsolutePosition
        if sz.X > 200 and (ap.X > sz.X - 80 or ap.X < 80 - w or ap.Y > sz.Y - 40 or ap.Y < -4) then
            main.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2) -- window was off-screen: put it back in the middle
        end
    end
    safe("fit window", fitToScreen)

    -- Animations: window pops in/out, pages slide in.
    State.SetVisible = function(v)
        State.Visible = v
        State.UpdateModal()
        if not A.Anim then main.Visible = v ScaleObj.Scale = userScale return end
        if v then
            main.Visible = true
            ScaleObj.Scale = userScale * 0.93
            Tween(ScaleObj, 0.18, {Scale = userScale})
        else
            Tween(ScaleObj, 0.12, {Scale = userScale * 0.93})
            task.delay(0.13, function()
                if not State.Visible then main.Visible = false end
                ScaleObj.Scale = userScale
            end)
        end
    end
    do
        local baseSwitch = SwitchTab
        SwitchTab = function(name)
            local prevTab = State.CurrentTab
            baseSwitch(name)
            if prevTab ~= name and State.Pages[name] then State.Pages[name].CanvasPosition = Vector2.new(0, 0) end -- a page you open always starts at the top
            if name == "Advanced" or name == "Aim" or name == "Visuals" or name == "Trigger" or name == "Dodge" or name == "Body" or name == "World" or name == "Movement" then
                if State.AdvRefresh then pcall(State.AdvRefresh) end -- the page you open always shows the feature's real current values
            end
            pcall(function()
                local pg = State.Pages[name]
                if A.Anim and pg and pg.Visible then
                    local target = pg.Position
                    pg.Position = target + UDim2.fromOffset(0, 12)
                    Tween(pg, 0.16, {Position = target})
                end
                if U2 and State.PageCat[name] and name ~= "Favorites" then
                    U2.Last = name
                    StoreSave("ui2", U2, U2_KEYS)
                end
            end)
        end
    end

    -- Click sound anywhere on the window.
    safe("Click sound", function()
        local clickSnd = Create("Sound", {Name = "JudoClick", Parent = gui, SoundId = "rbxassetid://6895079853", Volume = 0.3})
        table.insert(State.Connections, UserInputService.InputBegan:Connect(function(i)
            if A.Sound and State.Visible and i.UserInputType == Enum.UserInputType.MouseButton1 then
                local ap, as = main.AbsolutePosition, main.AbsoluteSize
                local p = i.Position
                if p.X >= ap.X and p.X <= ap.X + as.X and p.Y >= ap.Y and p.Y <= ap.Y + as.Y + 40 then pcall(function() clickSnd:Play() end) end
            end
        end))
    end)

    -- ---------- APPEARANCE PAGE ----------
    safe("Appearance", function()
        UI:CreateInfo(appearPage, "APPEARANCE  -  everything here applies instantly and is remembered. Drag the little corner at the bottom-right of the window to resize it.")
        local secTheme = UI:CreateSection(appearPage, "Theme and accent color", true)
        for _, t in ipairs(THEMES) do
            local b = UI:CreateButton(secTheme, t[1], t[2].Accent)
            table.insert(State.Connections, b.MouseButton1Click:Connect(function() ApplyTheme(t[1]) Notify("Theme: " .. t[1]) end))
        end
        local accIdx = 1
        for i, a in ipairs(ACCENTS) do if a[2] == A.Hue then accIdx = i end end
        local accOpt
        accOpt = UI:CreateOption(secTheme, "Accent color: " .. ACCENTS[accIdx][1], function()
            accIdx = accIdx % #ACCENTS + 1
            accOpt.Text = "Accent color: " .. ACCENTS[accIdx][1]
            ApplyTheme(nil, ACCENTS[accIdx][2])
        end)
        local secWin = UI:CreateSection(appearPage, "Window", true)
        UI:CreateSlider(secWin, "UI scale", 70, 140, 100, function(v)
            userScale = v / 100
            ScaleObj.Scale = userScale
        end, function(v) return v .. "%" end)
        UI:CreateSlider(secWin, "Window opacity", 35, 100, 100, function(v) if v < 100 or next(ORIG) then ApplyAlpha(v / 100) end end, function(v) return v .. "%" end)
        local rb = UI:CreateButton(secWin, "Reset window size and position", Config.Colors.Header)
        State.ResetWin = function()
            State.WinMax = false
            Config.WindowSize = Vector2.new(600, 500)
            main.Size = UDim2.fromOffset(600, 500)
            main.Position = UDim2.new(0.5, -300, 0.5, -250)
            A.W, A.H = 0, 0
            U2.PX, U2.PY = -1, -1
            pcall(fitToScreen)
            main.Position = UDim2.new(0.5, -Config.WindowSize.X / 2, 0.5, -Config.WindowSize.Y / 2)
            StoreSave("appear", A, APPEAR_KEYS)
            StoreSave("ui2", U2, U2_KEYS)
        end
        table.insert(State.Connections, rb.MouseButton1Click:Connect(State.ResetWin))
        local secFx = UI:CreateSection(appearPage, "Effects and helpers", true)
        local function flag(text, key, after)
            local o
            o = UI:CreateOption(secFx, text .. ": " .. (A[key] and "ON" or "OFF"), function()
                A[key] = not A[key]
                o.Text = text .. ": " .. (A[key] and "ON" or "OFF")
                StoreSave("appear", A, APPEAR_KEYS)
                if after then after() end
            end)
        end
        flag("Animations", "Anim")
        flag("Click sounds", "Sound")

        -- Compact mode + text size (accessibility). Text size scales every label that exists when you move the slider.
        local TS_ORIG = setmetatable({}, {__mode = "k"})
        local tsToken = 0
        State.ApplyTextSize = function(pct)
            U2.Text = pct
            local m = pct / 100
            for _, d in ipairs(main:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    local o = TS_ORIG[d]
                    if not o then o = d.TextSize TS_ORIG[d] = o end
                    d.TextSize = math.max(8, math.floor(o * m + 0.5))
                end
            end
        end
        local hiddenInfo = {}
        State.SetCompact = function(on)
            U2.Compact = on and true or false
            local pad = on and 2 or 6
            local holders = {}
            for _, pg in pairs(State.Pages) do holders[#holders + 1] = pg end
            for body in pairs(State.SectionBodies or {}) do holders[#holders + 1] = body end
            for _, h in ipairs(holders) do
                local l = h:FindFirstChildOfClass("UIListLayout")
                if l then l.Padding = UDim.new(0, pad) end
                for _, c in ipairs(h:GetChildren()) do
                    if c:IsA("TextLabel") and c.AutomaticSize == Enum.AutomaticSize.Y and #c.Text > 90 and on then
                        c.Visible = false hiddenInfo[c] = true
                    end
                end
            end
            if not on then for c in pairs(hiddenInfo) do c.Visible = true end hiddenInfo = {} end
            StoreSave("ui2", U2, U2_KEYS)
        end
        local secAcc = UI:CreateSection(appearPage, "Layout and text size", true)
        local compactOpt
        compactOpt = UI:CreateOption(secAcc, "Compact mode (tight spacing, long help text hidden): " .. (U2.Compact and "ON" or "OFF"), function()
            State.SetCompact(not U2.Compact)
            compactOpt.Text = "Compact mode (tight spacing, long help text hidden): " .. (U2.Compact and "ON" or "OFF")
        end)
        UI:CreateSlider(secAcc, "Text size", 80, 140, U2.Text, function(v)
            tsToken += 1
            local my = tsToken
            task.delay(0.12, function() if my == tsToken and State.Active then pcall(State.ApplyTextSize, v) StoreSave("ui2", U2, U2_KEYS) end end)
        end, function(v) return v .. "%" end, true)
        UI:CreateInfo(secAcc, "Text size changes everything already on screen; items created later (new players joining) use normal size until you move the slider again. Keys: Ctrl+F = search, [ and ] (or Ctrl+Left/Right) = previous/next tab, Ctrl+Up/Down = previous/next category, Ctrl+1..6 = categories, Ctrl+M or double-click the title = maximise, " .. tostring(State.UIKey.Name) .. " = hide window (also closes the Setup Assistant).")

        -- Backup: copy every remembered setting as text, paste it back later (or on another account).
        local secBk = UI:CreateSection(appearPage, "Backup  -  export / import settings", false)
        UI:CreateInfo(secBk, "Export copies all your remembered settings (sliders, keybinds, ESP, FOV circle, trigger, dodge, appearance, aim lock) to the clipboard as text. Paste it into the box and press Import to restore it. Reload the hub after importing.")
        local HttpS = game:GetService("HttpService")
        local exportBtn = UI:CreateButton(secBk, "Export settings to clipboard", Config.Colors.Header)
        table.insert(State.Connections, exportBtn.MouseButton1Click:Connect(function()
            local okE, txt = pcall(function()
                if State.FlushStore then State.FlushStore() end
                local pack = {}
                for k, v in pairs(State.Store) do pack[k] = v end
                pack.loaderURL = nil
                if State.AimSaveNow then State.AimSaveNow() end
                if readfile then
                    local okR, raw = pcall(readfile, "judo-aimlock.json")
                    if okR and type(raw) == "string" and #raw > 2 then pack.aim = HttpS:JSONDecode(raw) end
                end
                return "JUDOHUB1:" .. HttpS:JSONEncode(pack)
            end)
            if not okE then Notify("Export failed (see F9)") warn("[Judo Hub] export: " .. tostring(txt)) return end
            if setclipboard then
                local okC = pcall(setclipboard, txt)
                Notify(okC and ("Settings copied (" .. #txt .. " characters)") or "Clipboard copy failed - text printed to F9")
                if not okC then warn(txt) end
            else
                warn("[Judo Hub] this executor has no setclipboard - copy your settings from here:\n" .. txt)
                Notify("No clipboard in this executor - settings printed to F9")
            end
        end))
        local importBox = UI:CreateTextBox(secBk, "paste exported settings here")
        local importBtn = UI:CreateButton(secBk, "Import pasted settings", Config.Colors.Header)
        table.insert(State.Connections, importBtn.MouseButton1Click:Connect(function()
            local raw = tostring(importBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if #raw > 300000 then Notify("Import failed: that text is far too big to be a Judo Hub export") return end
            if raw:sub(1, 9) ~= "JUDOHUB1:" then Notify("That isn't exported Judo Hub text") return end
            local okD, dec = pcall(function() return HttpS:JSONDecode(raw:sub(10)) end)
            if not okD or type(dec) ~= "table" then Notify("Import failed: text is damaged") return end
            local n = 0
            local cp = State.AdvCore and State.AdvCore.copy
            for _, k in ipairs({"sliders", "keys", "sections", "esp", "fovd", "trig", "dodge", "persist", "appear", "ui2", "adv", "aimprof", "aim", "wl"}) do
                if type(dec[k]) == "table" then
                    local clean = cp and cp(dec[k]) or dec[k] -- plain-data copy (numbers / text / true-false / tables only)
                    if type(clean) == "table" then State.Store[k] = clean n += 1 end
                end
            end
            if type(dec.aim) == "table" and writefile then pcall(function() writefile("judo-aimlock.json", HttpS:JSONEncode(dec.aim)) end) n += 1 end
            if State.FlushStore then State.FlushStore() end
            State.AimSaveNow = nil -- don't let the unload overwrite the imported aim settings
            importBox.Text = ""
            Notify("Imported " .. n .. " group(s) - press Reload hub to apply")
        end))
    end)

    -- ---------- FAVORITES (click the small star in the corner of any setting) ----------
    safe("Favorites", function()
        local favList = {}
        for k in tostring(A.Favs):gmatch("[^|]+") do favList[#favList + 1] = k end
        local isFav = {}
        for _, k in ipairs(favList) do isFav[k] = true end
        local gold = Color3.fromRGB(250, 204, 21)
        local byKey = {}
        UI:CreateInfo(favPage, "FAVORITES  -  click the small star in the top-left corner of any setting to pin a shortcut to it here. Click a shortcut to jump straight to that setting.")
        local rowsHolder = Create("Frame", {Name = "FavRows", Parent = favPage, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
        Create("UIListLayout", {Parent = rowsHolder, Padding = UDim.new(0, 5)})
        local function save()
            A.Favs = table.concat(favList, "|")
            StoreSave("appear", A, APPEAR_KEYS)
        end
        local function rebuild()
            for _, c in ipairs(rowsHolder:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
            local shown = 0
            for _, k in ipairs(favList) do
                local e = byKey[k]
                if e and e.inst and e.inst.Parent then
                    shown += 1
                    local info = State.Resolve(e)
                    local b = Create("TextButton", {LayoutOrder = shown, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Config.Colors.Card, Text = "", AutoButtonColor = true, Parent = rowsHolder})
                    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = b})
                    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = b})
                    Create("TextLabel", {Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 10, 0, 2), BackgroundTransparency = 1, Text = e.label, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = b})
                    Create("TextLabel", {Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 10, 0, 20), BackgroundTransparency = 1, Text = (info.cat or "") .. "  >  " .. (info.pageLabel or ""), TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, Parent = b})
                    table.insert(State.Connections, b.MouseButton1Click:Connect(function() State.GoTo(e) end))
                end
            end
            if shown == 0 then
                Create("TextLabel", {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "No favorites yet - click a star on any setting.", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, Parent = rowsHolder})
            end
        end
        for _, e in ipairs(State.Registry or {}) do
            if e.kind ~= "CreateSection" and e.inst and e.inst.Parent then
                local info = State.Resolve(e)
                if info.page and info.pname ~= "Favorites" then
                    local key = info.pname .. ">" .. e.label
                    if not byKey[key] then
                        byKey[key] = e
                        local star = Create("TextButton", {Name = "FavStar", Parent = e.inst, Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 1, 0, 1), BackgroundTransparency = 1, Text = isFav[key] and "★" or "☆", TextColor3 = isFav[key] and gold or Config.Colors.TextDark, TextTransparency = isFav[key] and 0 or 0.5, TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 5})
                        table.insert(State.Connections, star.MouseButton1Click:Connect(function()
                            if isFav[key] then
                                isFav[key] = nil
                                for i, k in ipairs(favList) do if k == key then table.remove(favList, i) break end end
                            else
                                isFav[key] = true
                                favList[#favList + 1] = key
                            end
                            star.Text = isFav[key] and "★" or "☆"
                            star.TextColor3 = isFav[key] and gold or Config.Colors.TextDark
                            star.TextTransparency = isFav[key] and 0 or 0.5
                            save()
                            rebuild()
                        end))
                    end
                end
            end
        end
        rebuild()
    end)

    -- ---------- SETUP ASSISTANT ----------
    safe("Setup assistant", function()
        local D = State.Features.Dodge
        local P = State.Features.Persist
        local function setOn(tbl, fn, want)
            if (tbl.On and true or false) ~= want then pcall(fn) end
        end
        local function keepVis(E, F)
            StoreSave("esp", E, ESP_KEYS)
            StoreSave("fovd", F, FOVD_KEYS)
        end
        local function dodgeLevel(n)
            return function()
                D.Level = n
                setOn(D, ToggleDodge, true)
                D.AutoOn = true
                StoreSave("dodge", D, DODGE_KEYS)
                if State.DodgeSync then State.DodgeSync() end
            end
        end
        local function visChoice(espOn, fovOn)
            return function()
                local E, F = State.Features.Esp, State.Features.FovDraw
                setOn(E, ToggleVisEsp, espOn)
                setOn(F, ToggleFovDraw, fovOn)
                E.AutoOn, F.AutoOn = espOn, fovOn
                keepVis(E, F)
            end
        end
        local steps = {
            {title = "Welcome", text = "I'll walk you through the main settings in about a minute. Every answer is applied right away, you can change anything later, and you can skip any step. After a choice I'll suggest related things to look at."},
            {title = "How do you want to play?", text = "This sets up the aim lock. Pick the feel you want.", choices = {
                {"Legit", "Smooth and subtle, small circle, no walls", function() State.ApplyPreset(2) end, "Legit keeps movement human. You can fine-tune smoothing and the circle in Aim lock.", "Aim"},
                {"Balanced", "Threats first, close range, 360 scan", function() State.ApplyPreset(4) end, "Balanced picks whoever is most dangerous. Smart scoring weights are in Aim lock.", "Aim"},
                {"Max power", "Instant snap through walls, 360 scan", function() State.ApplyPreset(1) end, "Max power ignores walls. If it grabs teammates, check the next step and Combat > Teams.", "Teams"},
                {"Scope / binoculars", "Only locks while you are zoomed in", function() State.ApplyPreset(3) end, "This only works while zoomed in - the zoom threshold is in Aim lock.", "Aim"},
            }},
            {title = "Aim lock", text = "Do you want the aim lock running now?", choices = {
                {"Turn it on", "Starts locking right away", function() setOn(State.Features.LockOn, ToggleLockOn, true) end, nil, nil},
                {"Leave it off", "Turn it on yourself later", function() setOn(State.Features.LockOn, ToggleLockOn, false) end, nil, nil},
            }},
            {title = "Teams", text = "Who should the aim lock avoid?", choices = {
                {"Ignore my teammates", "Recommended - uses the smart team detection", function() State.Features.LockOn.IgnoreTeam = true State.AimSync() end, "Check who it thinks is on your side in Teams, and mark anyone it gets wrong.", "Teams"},
                {"Target everyone", "No team check at all", function() State.Features.LockOn.IgnoreTeam = false State.AimSync() end, nil, nil},
                {"I'll review players myself", "Starts the free-camera team review", function() State.Features.LockOn.IgnoreTeam = true State.AimSync() pcall(StartTeamScan) end, "Space marks an enemy, T marks safe, Esc finishes.", "Teams"},
            }},
            {title = "Seeing players", text = "ESP draws boxes, names and health on your screen only. The FOV circle shows the aim area.", choices = {
                {"ESP only", "", visChoice(true, false), "Colors, boxes and arrows are in Combat > ESP & FOV.", "Visuals"},
                {"FOV circle only", "", visChoice(false, true), "The circle's color and thickness are in Combat > ESP & FOV.", "Visuals"},
                {"Both", "", visChoice(true, true), "Both come back on automatically next time.", "Visuals"},
                {"Neither", "", visChoice(false, false), nil, nil},
            }},
            {title = "Projectile dodge", text = "Sidesteps incoming shots. Higher levels move more wildly.", choices = {
                {"Off", "", function() setOn(D, ToggleDodge, false) D.AutoOn = false StoreSave("dodge", D, DODGE_KEYS) end, nil, nil},
                {"Level 1", "Normal walking and hopping only", dodgeLevel(1), "Level 1 can also use Blink instead of Dash in the Dodge tab.", "Dodge"},
                {"Level 2", "Also passes through walls and jumps higher", dodgeLevel(2), "Tune the jump boost and wall-pass time in the Dodge tab.", "Dodge"},
                {"Level 3", "All out - does anything to dodge", dodgeLevel(3), "Level 3 is the most obvious to other players.", "Dodge"},
            }},
            {title = "Smart detect", text = "Dodge when another player points a tool at you, even for instant-hit guns.", choices = {
                {"On", "Uses the level you picked", function() D.Smart = true if State.Toggles.DodgeSmart then State.Toggles.DodgeSmart:Set(true) end StoreSave("dodge", D, DODGE_KEYS) end, "Aim cone and range are in the Dodge tab. It needs Projectile dodge switched on.", "Dodge"},
                {"Off", "", function() D.Smart = false if State.Toggles.DodgeSmart then State.Toggles.DodgeSmart:Set(false) end StoreSave("dodge", D, DODGE_KEYS) end, nil, nil},
            }},
            {title = "Look and feel", text = "Pick a theme. Accent color, size and opacity are in Settings > Appearance.", build = function()
                local out = {}
                for _, t in ipairs(THEMES) do
                    out[#out + 1] = {t[1], "", function() ApplyTheme(t[1]) end, "More options (accent color, scale, opacity) live in Settings > Appearance.", "Appearance"}
                end
                return out
            end},
            {title = "Keep it after teleporting", text = "When a game sends you to another server, the hub can reload itself.", choices = {
                {"Yes", "Recommended", function() P.On = true if State.Toggles.Persist then State.Toggles.Persist:Set(true) end StoreSave("persist", P, PERSIST_KEYS) end, "This only works while a game is open - after quitting you inject again.", "Settings"},
                {"No", "", function() P.On = false if State.Toggles.Persist then State.Toggles.Persist:Set(false) end StoreSave("persist", P, PERSIST_KEYS) end, nil, nil},
            }},
            {title = "All set", text = "Your choices are saved. A few things worth knowing:", finish = true, build = function()
                return {
                    {"Search (top bar)", "Type any word - aimbot, esp, color, key - and jump to the setting", nil, nil, nil},
                    {"Favorites", "Click the small star on any setting to pin it", nil, "Favorites shows everything you starred.", "Favorites"},
                    {"Review the team list", "Make sure everyone is marked correctly", nil, "Teams lets you mark anyone it got wrong.", "Teams"},
                }
            end},
        }

        -- The backdrop starts BELOW the title bar, so the window's own X / minimise buttons are never covered.
        local overlay = Create("Frame", {Name = "Assistant", Parent = main, Size = UDim2.new(1, 0, 1, -TB), Position = UDim2.new(0, 0, 0, TB), BackgroundColor3 = Config.Colors.Main, BorderSizePixel = 0, Visible = false, ZIndex = 300})
        State.AssistOverlay = overlay
        local barBg = Create("Frame", {Parent = overlay, Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Config.Colors.Off, BorderSizePixel = 0})
        local bar = Create("Frame", {Parent = barBg, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0})
        Create("UIGradient", {Color = ColorSequence.new(Config.Colors.Accent, Config.Colors.Accent2), Parent = bar})
        local stepLbl = Create("TextLabel", {Parent = overlay, Size = UDim2.new(1, -40, 0, 16), Position = UDim2.new(0, 20, 0, 16), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Accent, TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        local titleLbl = Create("TextLabel", {Parent = overlay, Size = UDim2.new(1, -40, 0, 30), Position = UDim2.new(0, 20, 0, 34), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Text, TextSize = 22, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        local descLbl = Create("TextLabel", {Parent = overlay, Size = UDim2.new(1, -40, 0, 44), Position = UDim2.new(0, 20, 0, 68), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.TextDark, TextSize = 13, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true})
        local list = Create("ScrollingFrame", {Parent = overlay, Size = UDim2.new(1, -40, 1, -250), Position = UDim2.new(0, 20, 0, 118), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y})
        Create("UIListLayout", {Parent = list, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
        local tipCard = Create("Frame", {Parent = overlay, Size = UDim2.new(1, -40, 0, 46), Position = UDim2.new(0, 20, 1, -122), BackgroundColor3 = Config.Colors.Header, BorderSizePixel = 0, Visible = false})
        Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = tipCard})
        Create("UIStroke", {Color = Config.Colors.Accent, Thickness = 1, Transparency = 0.5, Parent = tipCard})
        local tipLbl = Create("TextLabel", {Parent = tipCard, Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true})
        local tipOpen = Create("TextButton", {Parent = tipCard, Size = UDim2.new(0, 86, 0, 28), Position = UDim2.new(1, -96, 0.5, -14), BackgroundColor3 = Config.Colors.Accent, Text = "Open", TextColor3 = Color3.fromRGB(12, 14, 20), TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = true})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = tipOpen})
        local function navBtn(text, xs, xo, w, accent)
            local b = Create("TextButton", {Parent = overlay, Size = UDim2.new(0, w, 0, 34), Position = UDim2.new(xs, xo, 1, -52), BackgroundColor3 = accent and Config.Colors.Accent or Config.Colors.Card, Text = text, TextColor3 = accent and Color3.fromRGB(12, 14, 20) or Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = true})
            Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = b})
            return b
        end
        local backB = navBtn("Back", 0, 20, 90)
        local skipB = navBtn("Skip step", 0.5, -50, 100)
        local nextB = navBtn("Next", 1, -130, 110, true)
        local closeB = Create("TextButton", {Parent = overlay, Size = UDim2.new(0, 80, 0, 24), Position = UDim2.new(1, -96, 0, 10), BackgroundColor3 = Config.Colors.Header, Text = "Close  X", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = true})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = closeB})

        local cur, tipTarget = 1, nil
        local show
        -- Everything inside the overlay must draw ABOVE its dark backdrop (which has a high ZIndex): give each
        -- descendant a ZIndex above the backdrop, a little higher the deeper it is nested.
        local function lift()
            for _, d in ipairs(overlay:GetDescendants()) do
                if d:IsA("GuiObject") then
                    local depth, n = 0, d.Parent
                    while n and n ~= overlay do depth += 1 n = n.Parent end
                    d.ZIndex = 301 + depth
                end
            end
        end
        local function closeAssistant() overlay.Visible = false end
        local function finish()
            A.WizDone = true
            StoreSave("appear", A, APPEAR_KEYS)
            closeAssistant()
            Notify("Setup done - everything is saved")
        end
        show = function(i)
            cur = math.clamp(i, 1, #steps)
            local st = steps[cur]
            stepLbl.Text = ("STEP %d OF %d"):format(cur, #steps)
            Tween(bar, 0.25, {Size = UDim2.new(cur / #steps, 0, 1, 0)})
            titleLbl.Text = st.title
            descLbl.Text = st.text
            tipCard.Visible = false
            tipTarget = nil
            for _, c in ipairs(list:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
            local choices = st.build and st.build() or st.choices or {}
            local buttons = {}
            for n, ch in ipairs(choices) do
                local tall = ch[2] ~= ""
                local b = Create("TextButton", {LayoutOrder = n, Size = UDim2.new(1, 0, 0, tall and 46 or 34), BackgroundColor3 = Config.Colors.Card, Text = "", AutoButtonColor = true, Parent = list})
                Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = b})
                local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = b})
                Create("TextLabel", {Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 12, 0, tall and 5 or 7), BackgroundTransparency = 1, Text = ch[1], TextColor3 = Config.Colors.Text, TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, Parent = b})
                if tall then
                    Create("TextLabel", {Size = UDim2.new(1, -20, 0, 16), Position = UDim2.new(0, 12, 0, 25), BackgroundTransparency = 1, Text = ch[2], TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, Parent = b})
                end
                buttons[n] = stroke
                table.insert(State.Connections, b.MouseButton1Click:Connect(function()
                    if ch[3] then
                        local ok, err = pcall(ch[3])
                        if not ok then warn("[Judo Hub] assistant: " .. tostring(err)) end
                    end
                    for k, sk in ipairs(buttons) do
                        sk.Color = (k == n) and Config.Colors.Accent or Config.Colors.Border
                        sk.Thickness = (k == n) and 2 or 1
                    end
                    if ch[4] then
                        tipLbl.Text = ch[4]
                        tipTarget = ch[5]
                        tipOpen.Visible = ch[5] ~= nil
                        tipCard.Visible = true
                    else
                        tipCard.Visible = false
                    end
                end))
            end
            lift()
            backB.Visible = cur > 1
            skipB.Visible = cur < #steps and #choices > 0
            nextB.Text = st.finish and "Finish" or (cur == 1 and "Start" or "Next")
        end
        table.insert(State.Connections, backB.MouseButton1Click:Connect(function() show(cur - 1) end))
        table.insert(State.Connections, skipB.MouseButton1Click:Connect(function() show(cur + 1) end))
        table.insert(State.Connections, nextB.MouseButton1Click:Connect(function()
            if steps[cur].finish then finish() else show(cur + 1) end
        end))
        table.insert(State.Connections, closeB.MouseButton1Click:Connect(closeAssistant))
        table.insert(State.Connections, tipOpen.MouseButton1Click:Connect(function()
            if tipTarget then
                local pg = tipTarget
                closeAssistant()
                SwitchTab(pg)
            end
        end))

        local assistBtn
        assistBtn = Create("TextButton", {Name = "AssistBtn", Parent = main, Size = UDim2.new(0, SB - 16, 0, 36), Position = UDim2.new(0, 8, 1, -46), BackgroundColor3 = Config.Colors.Accent, Text = "Setup Assistant", TextColor3 = Color3.fromRGB(12, 14, 20), TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = true})
        Create("UICorner", {CornerRadius = UDim.new(0, 9), Parent = assistBtn})
        Create("UIGradient", {Color = ColorSequence.new(Config.Colors.Accent, Config.Colors.Accent2), Rotation = 20, Parent = assistBtn})
        local function openAssistant(fromStart)
            -- only show the dark backdrop if the first step really built; otherwise the window would be a black wall
            local ok, err = pcall(show, fromStart and 1 or cur)
            if ok then
                overlay.Visible = true
            else
                overlay.Visible = false
                warn("[Judo Hub] setup assistant failed: " .. tostring(err))
                Notify("Setup assistant failed (see F9) - the rest of the hub is fine")
            end
        end
        table.insert(State.Connections, assistBtn.MouseButton1Click:Connect(function() openAssistant(A.WizDone) end))
        State.OpenAssistant = openAssistant
        State.AssistBtn = assistBtn
        -- Anything that could cover the window can always be dismissed: the window key / Close button / this watchdog.
        State.CloseOverlays = function()
            local was = overlay.Visible
            overlay.Visible = false
            if State.SearchPanel then State.SearchPanel.Visible = false end
            return was
        end
        task.spawn(function()
            while State.Active do
                task.wait(0.4)
                -- An open backdrop with no content (or a hidden/minimised window) is hidden automatically.
                if overlay.Visible and (State.Minimized or not State.Visible or titleLbl.Text == "" or descLbl.Text == "") then
                    overlay.Visible = false
                end
            end
        end)
        -- (no auto-open: press "Setup Assistant" when you want it)
    end)
    State.OnMinimize = function(min)
        if grip then grip.Visible = not min end
        if State.AssistBtn then State.AssistBtn.Visible = not min end
        if min and State.AssistOverlay then State.AssistOverlay.Visible = false end
    end

    -- apply saved look last, now that everything exists
    if A.Theme ~= "Midnight" or A.Hue >= 0 then safe("saved theme", function() ApplyColors(buildColors(A.Theme, A.Hue)) end) end
    if U2.Compact and State.SetCompact then safe("compact mode", State.SetCompact, true) end
    if U2.Text ~= 100 and State.ApplyTextSize then safe("text size", State.ApplyTextSize, U2.Text) end

    -- Keyboard helpers (used by the key handler below)
    State.StepTab = function(d)
        local ci = State.CurrentCat or 1
        local subs = CATS[ci][2]
        local idx = 1
        for i, sp in ipairs(subs) do if sp[1] == State.CurrentTab then idx = i end end
        SwitchTab(subs[(idx - 1 + d) % #subs + 1][1])
    end
    State.GoCat = function(i)
        local c = CATS[i]
        if c then SwitchTab(State.LastSub[i] or c[2][1][1]) end
    end

    -- Toasts: part 1's Notify already dedupes, caps the stack and logs. This thin wrapper only picks a colour kind from the
    -- wording (green = on/saved, red = off/failed) when the caller didn't give one, and passes everything else through.
    safe("Toasts", function()
        local baseNotify = Notify
        Notify = function(text, kind)
            if kind == nil then
                local low = tostring(text):lower()
                if low:find("disabled") or low:find("fail") or low:find("can't") or low:find("cannot") or low:find("error") or low:find("no character") or low:find("won't") or low:find("%f[%a]off%f[%A]") then kind = "error"
                elseif low:find("enabled") or low:find("saved") or low:find("applied") or low:find("done") or low:find("copied") or low:find("imported") or low:find("loaded") or low:find("%f[%a]on%f[%A]") then kind = "success" end
            end
            return baseNotify(text, kind)
        end
    end)

    -- ---------- INFO PAGE extras: what is running, session log, badge legend ----------
    safe("Info extras", function()
        local pg = State.Pages.Diagnostics
        if not pg then return end
        local function isFn(x) return type(x) == "function" end
        local sec = UI:CreateSection(pg, "What is running", true)
        local lbl = UI:CreateInfo(sec, "press Refresh")
        local remLbl = UI:CreateInfo(sec, "Remembered toggles: 0 (cleared by Panic)")
        local function refreshRem()
            remLbl.Text = "Remembered toggles: " .. tostring(State.RememberCount and State.RememberCount() or 0) .. " (cleared by Panic)  |  settings file: " .. tostring(State.StoreStatus or "?")
        end
        refreshRem()
        task.spawn(function() while State.Active do task.wait(2) pcall(refreshRem) end end)
        local function refreshLoops()
            pcall(refreshRem)
            local api = State.LoopAPI
            if type(api) ~= "table" or not isFn(api.Status) then lbl.Text = "Loop overview isn't available in this build." return end
            local okS, lines = pcall(api.Status)
            if okS and type(lines) == "table" then
                local out = {}
                for i, l in ipairs(lines) do if i > 30 then break end out[#out + 1] = tostring(l):sub(1, 160) end
                lbl.Text = table.concat(out, "\n")
            else
                lbl.Text = "Could not read the loop list (see F9)."
            end
        end
        local rb = UI:CreateButton(sec, "Refresh the list", Config.Colors.Header)
        table.insert(State.Connections, rb.MouseButton1Click:Connect(refreshLoops))
        local sb = UI:CreateButton(sec, "Stop everything that is running (same as PANIC)", Config.Colors.Danger)
        table.insert(State.Connections, sb.MouseButton1Click:Connect(function()
            local api = State.LoopAPI
            if type(api) == "table" and isFn(api.StopAll) then pcall(api.StopAll) else pcall(StopAll) end
            if State.FunStopAll then pcall(State.FunStopAll) end
            if State.ClearRemembered then pcall(State.ClearRemembered) end
            task.delay(0.3, refreshLoops)
        end))
        local secLog = UI:CreateSection(pg, "Session log", false)
        local logLbl = UI:CreateInfo(secLog, "press Show")
        local showB = UI:CreateButton(secLog, "Show the last 20 log lines", Config.Colors.Header)
        table.insert(State.Connections, showB.MouseButton1Click:Connect(function()
            local api = State.SessionAPI
            if type(api) ~= "table" or not isFn(api.Dump) then logLbl.Text = "Session log isn't available in this build." return end
            local okD, lines = pcall(api.Dump, 20)
            local out = {}
            if okD and type(lines) == "table" then for _, l in ipairs(lines) do out[#out + 1] = tostring(l):sub(1, 150) end end
            logLbl.Text = #out > 0 and table.concat(out, "\n") or "(empty)"
        end))
        local copyB = UI:CreateButton(secLog, "Copy the whole session log", Config.Colors.Header)
        table.insert(State.Connections, copyB.MouseButton1Click:Connect(function()
            local api = State.SessionAPI
            if type(api) ~= "table" or not isFn(api.Copy) then Notify("Session log isn't available in this build") return end
            local okC, ok2, msg = pcall(api.Copy)
            Notify(okC and ok2 and tostring(msg or "Log copied") or ("Can't copy: " .. tostring(okC and msg or ok2)))
        end))
        local secKey = UI:CreateSection(pg, "Who can see what  -  the small badges", true)
        UI:CreateInfo(secKey, "EVERYONE (orange): the effect uses your real character or the shared world, so every player sees it.\nONLY YOU (green): drawn or done on your own screen; other players cannot see it.\nMIXED (yellow): the settings and camera are yours, but the result (a turning character, real clicks) can be seen.\nBadges are a guide based on the feature's type - when in doubt, test with ONE friend first.")
    end)

    -- ---------- PANIC: always visible (title bar), calls the same stop-everything logic ----------
    safe("Panic bar", function()
        local function panic()
            State.SafeCall("panic", function() StopAll() end)
            if State.FunStopAll then pcall(State.FunStopAll) end
            pcall(function() local LX = State.Features.LockOn if type(LX.StopExtras) == "function" then LX.StopExtras() end end)
            for _, k in ipairs({"R3_Hud", "R3_Markers", "R3_Spectate", "Pogo", "Stilts", "Moonwalk", "Copycat"}) do
                if State.Toggles[k] then pcall(function() State.Toggles[k]:Set(false) end) end
            end
            if State.ClearRemembered then pcall(State.ClearRemembered) end -- a panic must not be undone by the next load
        end
        State.PanicNow = panic
        local pb = Create("TextButton", {Name = "PanicBtn", Parent = titleBar, Size = UDim2.new(0, 58, 0, 24), Position = UDim2.new(1, -130, 0.5, -13), BackgroundColor3 = Color3.fromRGB(190, 45, 55), Text = "PANIC", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = true, ZIndex = 5})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = pb})
        table.insert(State.Connections, pb.MouseButton1Click:Connect(panic))
    end)

    -- ---------- "WHO CAN SEE THIS" badges next to features ----------
    safe("Badges", function()
        local BADGE = {
            everyone = {text = "EVERYONE", col = Color3.fromRGB(235, 150, 60), w = 62},
            you = {text = "ONLY YOU", col = Color3.fromRGB(70, 190, 130), w = 58},
            mixed = {text = "MIXED", col = Color3.fromRGB(225, 200, 70), w = 46},
        }
        -- first matching rule wins; every word is matched at the START of a word in the lowercase label
        local RULES = {
            {"mixed", {"dodge trainer"}},
            {"you", {"crosshair", "npc", "practice dumm", "aim ring", "lock sound", "dodge limits", "esp colo", "trigger sound", "esp", "fov", "chams", "tracer", "freecam", "remote spy", "watch values", "spectate", "target list", "markers", "target hud", "dump remotes"}},
            {"everyone", {"fling", "tornado", "spin", "black hole", "telekinesis", "juggle", "limb", "reanim", "vehicle", "fly", "noclip", "walkspeed", "jump power", "infinite jump", "dodge", "invisib", "teleport", "possess", "corpse", "swarm", "stabiliz", "anti-void", "anti-fling", "safe net", "rescue", "hear test", "loop fire", "auto op", "pogo", "stilts", "moonwalk", "copycat", "hover", "satellite", "conga", "follow", "orbit", "visual combo", "voice"}},
            {"mixed", {"aim", "lock", "trigger"}},
        }
        local PAGES = {Aim = 1, Teams = 1, Visuals = 1, Trigger = 1, Dodge = 1, Movement = 1, Players = 1, Target = 1, World = 1, Body = 1, Testing = 1, Advanced = 1, Trolls = 1}
        local function classify(label)
            local low = tostring(label):lower()
            for _, r in ipairs(RULES) do
                for _, w in ipairs(r[2]) do
                    local pat = "%f[%w]" .. w:gsub("[%-%.%(%)%%%+%*%?%[%^%$]", "%%%0")
                    if low:find(pat) then return r[1] end
                end
            end
            return nil
        end
        State.AddBadges = function()
            for _, e in ipairs(State.Registry or {}) do
                if not e.badged and e.inst and e.inst.Parent and (e.kind == "CreateToggle" or e.kind == "CreateSection" or e.kind == "CreateButton") then
                    e.badged = true
                    local info = State.Resolve and State.Resolve(e)
                    local okPage = info and info.pname and PAGES[info.pname]
                    local isOnOff = e.kind == "CreateButton" and e.inst:IsA("TextButton") and e.inst.Text:find(": O[NF]") ~= nil
                    if okPage and (e.kind ~= "CreateButton" or isOnOff) then
                        local kind = classify(e.label)
                        if kind then
                            local b = BADGE[kind]
                            local y, xo = 0.5, -56
                            if e.kind == "CreateSection" then xo = -34 elseif e.kind == "CreateButton" then xo = -8 end
                            local lbl = Create("TextLabel", {Name = "JudoBadge", Parent = e.inst, Size = UDim2.fromOffset(b.w, 13), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, y, 0), BackgroundColor3 = b.col, BackgroundTransparency = 0.2, Text = b.text, TextColor3 = Color3.fromRGB(12, 14, 20), TextSize = 9, Font = Enum.Font.GothamBold, ZIndex = 6, Active = false})
                            Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = lbl})
                        end
                    end
                end
            end
        end
        State.AddBadges()
    end)

    -- ---------- FIRST-RUN WELCOME: a toast and a gentle glow on the Setup Assistant button; never a blocking window ----------
    safe("Welcome", function()
        local btn = State.AssistBtn
        if not btn or A.WizDone then return end
        task.delay(1.5, function()
            if State.Active and not A.WizDone then Notify("Welcome! New here? Press 'Setup Assistant' (bottom-left) for a one-minute guided setup. Nothing is blocking the window.") end
        end)
        local glow = Create("UIStroke", {Color = Color3.fromRGB(255, 255, 255), Thickness = 2, Transparency = 0.8, Parent = btn})
        task.spawn(function()
            for _ = 1, 10 do
                if not State.Active or A.WizDone or not btn.Parent then break end
                Tween(glow, 0.6, {Transparency = 0.05})
                task.wait(0.7)
                Tween(glow, 0.6, {Transparency = 0.8})
                task.wait(0.7)
            end
            if glow.Parent then glow:Destroy() end
        end)
    end)

    -- ---------- WINDOW UX: remembered position, double-click-to-maximise ----------
    safe("Window UX", function()
        State.SaveWin = function() -- called when a title-bar drag ends
            if State.WinMax or State.Minimized then return end
            local p = main.AbsolutePosition - gui.AbsolutePosition
            U2.PX, U2.PY = math.max(0, math.floor(p.X)), math.max(0, math.floor(p.Y))
            StoreSave("ui2", U2, U2_KEYS)
        end
        State.TitleCtl = function(pos) -- is this point on a title-bar button / the search box? (those don't count as "empty title bar")
            for _, c in ipairs(titleBar:GetChildren()) do
                if (c:IsA("TextButton") or c:IsA("TextBox")) and c.Visible then
                    local ap, as = c.AbsolutePosition, c.AbsoluteSize
                    if pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y then return true end
                end
            end
            return false
        end
        State.ToggleMax = function()
            if State.Minimized then return end
            if not State.WinMax then
                local p = main.AbsolutePosition - gui.AbsolutePosition
                State.PreMax = {w = Config.WindowSize.X, h = Config.WindowSize.Y, x = p.X, y = p.Y}
                local sz, sc = gui.AbsoluteSize, math.max(ScaleObj.Scale, 0.1)
                local w, h = math.clamp((sz.X - 24) / sc, 460, 1600), math.clamp((sz.Y - 24) / sc, 360, 1000)
                Config.WindowSize = Vector2.new(w, h)
                State.WinMax = true
                Tween(main, 0.2, {Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(12, 12)})
            else
                local pm = State.PreMax or {w = 600, h = 500, x = 100, y = 60}
                State.WinMax = false
                Config.WindowSize = Vector2.new(pm.w, pm.h)
                Tween(main, 0.2, {Size = UDim2.fromOffset(pm.w, pm.h), Position = UDim2.fromOffset(pm.x, pm.y)})
            end
        end
    end)

    -- ---------- TEST LAB: run the self-test hook (getgenv().JudoTests = list of {name, on, off}) one feature at a time ----------
    safe("Test Lab", function()
        local pg = State.Pages.TestLab
        if not pg then return end
        local genv = (getgenv and getgenv()) or _G
        UI:CreateInfo(pg, "TEST LAB  -  runs the hub's built-in self-tests ONE feature at a time: switch it ON, wait a moment, switch it OFF, then mark PASS (no errors) or FAIL (with the error). For your own game only. 'Run ALL' finishes with the same stop-everything as PANIC, so don't start it while something you care about is running. A single 'Run' only toggles that one feature on and off (if it was already ON it ends OFF).")
        local sum = UI:CreateInfo(pg, "")
        local bAll = UI:CreateButton(pg, "Run ALL tests, then stop everything", Config.Colors.Accent, "Runs every test below one after another, then does what PANIC does so nothing is left switched on.")
        local bCancel = UI:CreateButton(pg, "Cancel the run (after the current test)", Config.Colors.Danger)
        local bRefresh = UI:CreateButton(pg, "Reload the test list", Config.Colors.Header, "Re-reads the list of tests, in case the hub was updated while open.")
        local rowsF = Create("Frame", {Name = "LabRows", Parent = pg, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
        Create("UIListLayout", {Parent = rowsF, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
        local bCopy = UI:CreateButton(pg, "Copy the report", Config.Colors.Header)
        local out = Create("TextBox", {Name = "LabReport", Parent = pg, Size = UDim2.new(1, -10, 0, 60), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, Text = "", PlaceholderText = "the report appears here - click it, Ctrl+A, Ctrl+C to copy (or use the button above)", PlaceholderColor3 = Config.Colors.TextDark, TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, TextEditable = false})
        Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = out})
        Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = out})

        local res, rows, busy, cancel = {}, {}, false, false
        local runList
        local function list() local t = genv.JudoTests return type(t) == "table" and t or {} end
        local function nameOf(t) return type(t) == "table" and tostring(t[1]) or "?" end
        local function colFor(st)
            if st == "PASS" then return Config.Colors.Success elseif st == "FAIL" then return Config.Colors.Danger elseif st == "RUN" then return Config.Colors.Accent end
            return Config.Colors.TextDark
        end
        local function setStat(name, st)
            local r = rows[name]
            if r and r.Parent then r.Text = st r.TextColor3 = colFor(st) end
        end
        local function report()
            local lines, p, f, n = {}, 0, 0, 0
            for _, t in ipairs(list()) do
                n += 1
                local name = nameOf(t)
                local r = res[name]
                if r then
                    if r.ok then p += 1 else f += 1 end
                    lines[#lines + 1] = (r.ok and "PASS  " or "FAIL  ") .. name .. (r.msg ~= "" and ("  - " .. r.msg) or "")
                else
                    lines[#lines + 1] = "----  " .. name .. "  (not run)"
                end
            end
            local head = p .. " PASS, " .. f .. " FAIL, " .. (n - p - f) .. " not run (of " .. n .. ")"
            sum.Text = (n == 0) and "No self-test hook found (getgenv().JudoTests is missing or empty)." or head
            out.Text = "Judo Hub test report - " .. head .. "\n" .. table.concat(lines, "\n")
            return head
        end
        local function restoreAll() -- the same "stop everything" the Info page and PANIC use
            local api = State.LoopAPI
            if type(api) == "table" and type(api.StopAll) == "function" then pcall(api.StopAll) else pcall(StopAll) end
            if State.FunStopAll then pcall(State.FunStopAll) end
        end
        local function runOne(t)
            local name = nameOf(t)
            setStat(name, "RUN")
            if type(t) ~= "table" or type(t[2]) ~= "function" or type(t[3]) ~= "function" then
                res[name] = {ok = false, msg = "bad test entry (needs name, on, off)"}
            else
                local t0, errs = os.clock(), {}
                local ok1, e1 = pcall(t[2])
                if not ok1 then errs[#errs + 1] = "on: " .. tostring(e1) end
                task.wait(0.4)
                local ok2, e2 = pcall(t[3]) -- always switch it off again, even if ON failed
                if not ok2 then errs[#errs + 1] = "off: " .. tostring(e2) end
                task.wait(0.2)
                local good = ok1 and ok2
                local msg = good and (string.format("%.1fs", os.clock() - t0)) or table.concat(errs, " | "):gsub("%s+", " "):sub(1, 110)
                res[name] = {ok = good, msg = msg}
            end
            setStat(name, res[name].ok and "PASS" or "FAIL")
        end
        runList = function(only)
            if busy then Notify("A test is already running") return end
            busy, cancel = true, false
            task.spawn(function()
                local okRun, err = pcall(function()
                    local items = {}
                    if only then items[1] = only else for _, t in ipairs(list()) do items[#items + 1] = t end end
                    for _, t in ipairs(items) do
                        if cancel or not State.Active or not pg.Parent then break end
                        runOne(t)
                        report()
                    end
                end)
                if not okRun then warn("[Judo Hub] Test Lab error: " .. tostring(err)) end
                if not only then restoreAll() end
                busy = false
                if pg.Parent then Notify("Test Lab: " .. report()) end
            end)
        end
        local function rebuild()
            for _, c in ipairs(rowsF:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
            rows = {}
            for i, t in ipairs(list()) do
                local name = nameOf(t)
                local row = Create("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, Parent = rowsF})
                Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = row})
                Create("TextLabel", {Size = UDim2.new(1, -170, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1, Text = name, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
                local st = Create("TextLabel", {Size = UDim2.new(0, 56, 1, 0), Position = UDim2.new(1, -140, 0, 0), BackgroundTransparency = 1, Text = "-", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.GothamBold, Parent = row})
                local rb = Create("TextButton", {Size = UDim2.new(0, 70, 0, 22), Position = UDim2.new(1, -78, 0.5, -11), BackgroundColor3 = Config.Colors.Header, Text = "Run", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, AutoButtonColor = true, Parent = row})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = rb})
                rows[name] = st
                local r0 = res[name]
                if r0 then st.Text = r0.ok and "PASS" or "FAIL" st.TextColor3 = colFor(st.Text) end
                table.insert(State.Connections, rb.MouseButton1Click:Connect(function() runList(t) end))
            end
            report()
        end
        table.insert(State.Connections, bAll.MouseButton1Click:Connect(function() runList(nil) end))
        table.insert(State.Connections, bCancel.MouseButton1Click:Connect(function() if busy then cancel = true Notify("Cancelling after the current test") end end))
        table.insert(State.Connections, bRefresh.MouseButton1Click:Connect(function() if not busy then rebuild() end end))
        table.insert(State.Connections, bCopy.MouseButton1Click:Connect(function()
            if setclipboard then
                Notify(pcall(setclipboard, out.Text) and "Report copied" or "Clipboard copy failed")
            else
                warn(out.Text)
                Notify("No clipboard here - report printed to F9")
            end
        end))
        rebuild()
    end)

    -- ---------- QUICK START GUIDE + plain-English glossary ----------
    safe("Quick start", function()
        local pg = State.Pages.Guide
        if not pg then return end
        local hide = tostring(State.UIKey and State.UIKey.Name or "RightControl")
        UI:CreateInfo(pg, "QUICK START  -  the one-minute tour. Nothing runs until YOU switch it on, and PANIC (title bar) stops everything at once.")
        local s1 = UI:CreateSection(pg, "1. Move around the window", true)
        UI:CreateInfo(s1, "- Drag the title bar to move it; double-click the title bar (or Ctrl+M) to maximise / restore.\n- Drag the little corner at the bottom-right to resize. Size and position are remembered.\n- Left side = categories. The pills under the page title = the pages inside a category.\n- " .. hide .. " hides / shows the window. The '-' button shrinks it to just the title bar.")
        local s2 = UI:CreateSection(pg, "2. Find anything fast", true)
        UI:CreateInfo(s2, "- Click the search box (or Ctrl+F) and type a word: aimbot, esp, color, key, speed...\n- Up / Down picks a result, Enter opens it, Esc clears. The control you opened is outlined for a couple of seconds.\n- Typing an action runs it: panic, maximise, reload, test lab.\n- Click the small star in the corner of any setting to pin it on the Favorites page.")
        local s3 = UI:CreateSection(pg, "3. Turn something on", true)
        UI:CreateInfo(s3, "- Combat > Aim lock: switch it on, then tune Targeting and Movement below it. ESP & FOV and Trigger bot are pages next to it.\n- Settings > Setup Assistant walks you through the basics. Settings > Profiles saves 3 full setups.\n- The small coloured badges say who can see an effect: EVERYONE, ONLY YOU or MIXED. When unsure, test with ONE friend first.")
        local s4 = UI:CreateSection(pg, "4. Keyboard", false)
        UI:CreateInfo(s4, "Ctrl+F search   |   [ and ]  or  Ctrl+Left / Ctrl+Right  previous / next page   |   Ctrl+Up / Ctrl+Down  previous / next category   |   Ctrl+1..6  jump to a category   |   Ctrl+M  maximise   |   " .. hide .. "  hide / show the window")
        local s5 = UI:CreateSection(pg, "5. If something goes wrong", false)
        UI:CreateInfo(s5, "- PANIC stops every running feature.\n- Settings > Info lists UI blocks that failed to build (should say none) and what is running.\n- Tools > Test Lab runs every feature on and off and reports PASS / FAIL you can copy.\n- Settings > Appearance > Reset window size and position fixes a window that went off-screen.\n- Press F9 in Roblox for the full console log. 'Reload hub' restarts the hub.")
        local s6 = UI:CreateSection(pg, "Plain-English glossary", false)
        UI:CreateInfo(s6, "FOV circle: a circle on your screen; features that use it only look at players inside it. Smaller = more precise.\nESP: extra markers (boxes, names, health, lines) drawn on YOUR screen so you can see players through walls.\nChams: a coloured see-through glow on players.\nTracer: a line from the screen to a player.\nTrigger bot: clicks for you when your crosshair is on a valid target.\nSmoothing: how gradually your aim moves toward its target. Higher = slower and softer.\nPrediction / lead: aiming where a moving player is going to be, not where they are now.\nHumanize: tiny random wobble so movement looks less robotic.\nSticky lock: keep the current target until it is gone, instead of re-choosing constantly.\nWall check: only pick targets you could actually see.\nDodge: sidestep incoming projectiles automatically.\nStabilizer: keeps your character steady when the game shoves or spins it.\nNoclip: walk through walls and objects.\nProfile: one of 3 save slots holding a whole setup.")
        local gT = UI:CreateButton(pg, "Open the Test Lab", Config.Colors.Header)
        table.insert(State.Connections, gT.MouseButton1Click:Connect(function() SwitchTab("TestLab") end))
        local gA = UI:CreateButton(pg, "Open Aim lock", Config.Colors.Header)
        table.insert(State.Connections, gA.MouseButton1Click:Connect(function() SwitchTab("Aim") end))
    end)

    -- ---------- TOOLTIPS in plain English (hover a setting ~0.5 s). First matching rule wins; only controls that exist get one. ----------
    safe("Tooltips", function()
        local TIPS = {
            {"%f[%a]fov%f[%A]", "FOV = a circle on your screen. Only players inside it are considered; a smaller circle is more precise."},
            {"smooth", "Smoothing = how gradually the aim moves. Higher = slower, softer movement."},
            {"predict", "Prediction = aim where a moving player is GOING to be, not where they are now."},
            {"%f[%a]lead%f[%A]", "Lead = aim a little ahead of a moving player so shots land."},
            {"humaniz", "Humanize = tiny random wobble and delays so the movement looks less robotic."},
            {"sticky", "Sticky = keep the current target until it is gone, instead of re-choosing every moment."},
            {"wall check", "Only pick targets you could actually see (not behind walls)."},
            {"%f[%d]360", "Looks for players all around you, not only in front of the camera."},
            {"chams", "Chams = a coloured see-through glow on players. Drawn on YOUR screen only."},
            {"tracer", "Tracers = lines from the screen to each player. Only you see them."},
            {"%f[%a]esp%f[%A]", "ESP = extra markers (boxes, names, health) so you can see players through walls. Only you see them."},
            {"burst", "Burst = several quick shots in a row each time it fires."},
            {"trigger", "Trigger bot = clicks for you when your crosshair is on a valid target."},
            {"dodge", "Dodge = sidestep incoming projectiles automatically."},
            {"stabiliz", "Stabilizer = keeps your character steady when the game pushes or spins it."},
            {"invisib", "Invisibility changes how your character looks to everyone - test with ONE friend first."},
            {"safe noclip", "Safe noclip = noclip that keeps you on the floor and puts you back if you would fall out of the map. Others see you walk through walls and see its returns as teleports."},
            {"noclip", "Noclip = walk through walls and objects. Other players see you do it."},
            {"anti%-void", "Brings you back up if you fall out of the map."},
            {"%f[%a]bind%f[%A]", "Click, then press the key you want. Esc clears it."},
            {"per%-weapon", "Remembers separate aim settings for each weapon you hold."},
            {"profile", "A profile = one of 3 save slots that holds a whole setup."},
        }
        local function pick(label)
            local low = label:lower()
            for _, t in ipairs(TIPS) do
                if low:find(t[1]) then return t[2] end
            end
            return nil
        end
        State.AddTips = function() -- safe to call again after new controls appear (already-tipped ones are skipped)
            for _, e in ipairs(State.Registry or {}) do
                if not e.tipped and e.kind ~= "CreateSection" and e.inst and e.inst.Parent then
                    e.tipped = true
                    local tip = pick(e.label)
                    if tip then
                        UI:Tip(e.inst, tip)
                        for _, c in ipairs(e.inst:GetChildren()) do -- rows are covered by an invisible click button: tip that too
                            if c:IsA("TextButton") and c.Text == "" then UI:Tip(c, tip) break end
                        end
                    end
                end
            end
        end
        State.AddTips()
    end)

    -- ---------- HOVER / SATELLITE / CONGA (round 5: your own body, so EVERYONE sees them; PANIC stops them) ----------
    safe("Hover, Satellite, Conga", function()
        local F = State.Features
        if Features.ToggleHover and F.Hover then
            UI:CreateToggle(movePage, "Hover", "Hover (float and bob)", F.Hover.On, function(v) Features:ToggleHover(v) end)
            UI:CreateSlider(movePage, "Hover height", 1, 40, math.floor(tonumber(F.Hover.Height) or 8), function(v) F.Hover.Height = v end)
            UI:CreateSlider(movePage, "Hover bob (x10)", 0, 50, math.floor((tonumber(F.Hover.Bob) or 1.2) * 10 + 0.5), function(v) F.Hover.Bob = v / 10 end)
        end
        local hasSat, hasCon = Features.ToggleSatellite and F.Satellite, Features.ToggleConga and F.Conga
        if not (hasSat or hasCon) then return end
        local sec = UI:CreateSection(targetPage, "Satellite and Conga  -  orbit / follow a player", true)
        UI:CreateInfo(sec, "Both move YOUR OWN character, so EVERYONE sees them. Pick a player below (empty = nearest player), then switch on. Satellite circles them; Conga follows them in a line. PANIC stops both.")
        local lbl = UI:CreateInfo(sec, "target: nearest player")
        local picked
        local drop = UI:CreateDropdown(sec, "pick target player", function(name)
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer and (pl.DisplayName .. " (@" .. pl.Name .. ")") == name then
                    picked = pl
                    lbl.Text = "target: " .. pl.Name
                    if hasSat then F.Satellite.Target = pl end
                    if hasCon then F.Conga.Target = pl end
                    return
                end
            end
        end)
        local function refreshTargets()
            local items = {}
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= Players.LocalPlayer then items[#items + 1] = pl.DisplayName .. " (@" .. pl.Name .. ")" end
            end
            drop:SetItems(items)
            if picked and not picked.Parent then picked = nil lbl.Text = "target: nearest player" end
        end
        refreshTargets()
        table.insert(State.Connections, Players.PlayerAdded:Connect(function() task.defer(refreshTargets) end))
        table.insert(State.Connections, Players.PlayerRemoving:Connect(function() task.defer(refreshTargets) end))
        local function tgt() return (picked and picked.Parent) and picked or nil end
        if hasSat then
            UI:CreateToggle(sec, "Satellite", "Satellite (orbit the player)", F.Satellite.On, function(v) Features:ToggleSatellite(v, tgt()) end)
            UI:CreateSlider(sec, "Orbit radius", 6, 40, math.floor(tonumber(F.Satellite.Radius) or 10), function(v) F.Satellite.Radius = v end)
            UI:CreateSlider(sec, "Orbit speed (x10)", 2, 60, math.floor((tonumber(F.Satellite.Speed) or 1.2) * 10 + 0.5), function(v) F.Satellite.Speed = v / 10 end)
            UI:CreateSlider(sec, "Orbit height", 0, 20, math.floor(tonumber(F.Satellite.Height) or 3), function(v) F.Satellite.Height = v end)
            local rh
            do -- remembered choice (was memory-only)
                local ms = State.Store.misc
                if type(ms) == "table" and type(ms.SatReturnHome) == "boolean" then F.Satellite.ReturnHome = ms.SatReturnHome end
            end
            rh = UI:CreateOption(sec, "Return to my start spot when off: " .. (F.Satellite.ReturnHome ~= false and "ON" or "OFF"), function()
                F.Satellite.ReturnHome = not (F.Satellite.ReturnHome ~= false)
                if type(State.Store.misc) ~= "table" then State.Store.misc = {} end
                State.Store.misc.SatReturnHome = F.Satellite.ReturnHome and true or false
                SaveStore()
                rh.Text = "Return to my start spot when off: " .. (F.Satellite.ReturnHome and "ON" or "OFF")
            end)
        end
        if hasCon then
            UI:CreateToggle(sec, "Conga", "Conga (follow the player)", F.Conga.On, function(v) Features:ToggleConga(v, tgt()) end)
            UI:CreateSlider(sec, "Conga gap (studs)", 2, 30, math.floor(tonumber(F.Conga.Gap) or 5), function(v) F.Conga.Gap = v end)
            UI:CreateSlider(sec, "Conga range (studs)", 50, 1000, math.floor(tonumber(F.Conga.Range) or 300), function(v) F.Conga.Range = v end)
        end
    end)

    -- ---------- TEST LAB: multiplayer test (needs a friend in the server) ----------
    safe("Multiplayer test", function()
        local pg = State.Pages.TestLab
        if not pg or not State.RunMultiTest then return end
        local sec = UI:CreateSection(pg, "Multiplayer test  -  needs a friend in the server", true)
        UI:CreateInfo(sec, "Runs a labelled sequence of features on the nearest non-whitelisted player. YOUR screen can only measure some things (distance, speed, objects you own); only your friend can confirm what really replicates, so the report ends with questions to ask them. Press the button again (or PANIC) to stop; everything is switched off and you are put back at your start spot.")
        local full = false
        local fullOpt
        fullOpt = UI:CreateOption(sec, "Full test (longer, more features): OFF", function()
            full = not full
            fullOpt.Text = "Full test (longer, more features): " .. (full and "ON" or "OFF")
        end)
        local status = UI:CreateInfo(sec, "idle")
        if State.Features.MultiTest then State.Features.MultiTest.StatusLabel = status end
        local run = UI:CreateButton(sec, "Run multiplayer test (nearest non-whitelisted player)", Config.Colors.Accent)
        table.insert(State.Connections, run.MouseButton1Click:Connect(function()
            local okC, ok, msg = pcall(State.RunMultiTest, {Full = full})
            if not okC then status.Text = "error: " .. tostring(ok):sub(1, 120) elseif ok == false and msg then status.Text = tostring(msg) end
        end))
        local stop = UI:CreateButton(sec, "Stop the multiplayer test", Config.Colors.Danger)
        table.insert(State.Connections, stop.MouseButton1Click:Connect(function() if State.StopMultiTest then pcall(State.StopMultiTest) end end))
        local copy = UI:CreateButton(sec, "Copy the multiplayer report", Config.Colors.Header)
        table.insert(State.Connections, copy.MouseButton1Click:Connect(function()
            local txt = State.MultiTestText and State.MultiTestText() or ""
            if txt == "" then Notify("No multiplayer report yet - run the test first") return end
            if setclipboard then
                Notify(pcall(setclipboard, txt) and "Report copied" or "Clipboard copy failed")
            else
                warn(txt)
                Notify("No clipboard here - report printed to F9")
            end
        end))
    end)

    -- ============ TROLLS PAGE: every troll = one ON/OFF switch (the older pages stay as the advanced place) ============
    safe("Trolls page", function()
        local pg, F, TC = State.Pages.Trolls, State.Features, State.TrollCycle
        if not pg or not TC then return end
        local Tr, VC = F.Troll, F.VisualCombo
        local refreshers = {}
        local function refreshAll() for _, f in ipairs(refreshers) do pcall(f) end end
        local function isPl(p) return typeof(p) == "Instance" and p.Parent == Players and p ~= Players.LocalPlayer end
        local function btn(text, color, fn)
            local b = UI:CreateButton(pg, text, color)
            table.insert(State.Connections, b.MouseButton1Click:Connect(function() State.SafeCall("trolls: " .. text, fn) refreshAll() end))
            return b
        end
        -- one switch; oldKey = the SyncToggle name the older page uses, so both switches always show the same state
        local function row(key, label, oldKey, get, set)
            local function on() local okG, v = pcall(get) return okG and v == true end
            local obj
            obj = UI:CreateToggle(pg, "Troll_" .. key, label, on(), function(v) pcall(set, v) obj:Set(on()) end)
            local old = oldKey and State.Toggles[oldKey]
            if old then
                State.Toggles[oldKey] = {Frame = old.Frame, Active = obj.Active, Set = function(self, v) pcall(old.Set, old, v) obj:Set(v) self.Active = obj.Active end}
            end
            refreshers[#refreshers + 1] = function() local w = on() if obj.Active ~= w then obj:Set(w) end end
        end
        local function flip(fn, get) return function(v) if (get() == true) ~= v then fn() end end end

        UI:CreateInfo(pg, "One switch per troll. Every one uses your real character or parts you own, so everyone in the server sees it. The older pages (Players, Target, World, Body, Movement) are the advanced place for exact targets and settings.")
        btn("STOP ALL TROLLS", Config.Colors.Danger, function()
            if State.PanicNow then State.PanicNow() else pcall(StopAll) if State.FunStopAll then pcall(State.FunStopAll) end end
            TC.StopAll()
        end)
        UI:CreateInfo(pg, "Whitelisted friends are never trolled.")
        btn("Open the whitelist", Config.Colors.Header, function()
            for _, e in ipairs(State.Registry or {}) do
                if e.kind == "CreateSection" and type(e.label) == "string" and e.label:find("^Whitelist") and State.GoTo then State.GoTo(e) return end
            end
            SwitchTab("Players")
        end)

        row("Fling", "Fling (touch)", "Fling", function() return F.Fling.Enabled end, function(v) Features:ToggleFling(v) end)
        row("FlingAll", "Fling ALL players", nil, function() return Tr.FlingAllOn end, flip(FlingAll, function() return Tr.FlingAllOn end))
        row("Spin", "Tornado spin", nil, function() return F.Spin.On end, flip(ToggleSpin, function() return F.Spin.On end))
        row("Pogo", "Pogo", "Pogo", function() return F.Pogo.On end, function(v) Features:TogglePogo(v) end)
        row("Stilts", "Stilts", "Stilts", function() return F.Stilts.On end, function(v) Features:ToggleStilts(v) end)
        row("Moonwalk", "Moonwalk", "Moonwalk", function() return F.Moonwalk.On end, function(v) Features:ToggleMoonwalk(v) end)
        row("Hover", "Hover", "Hover", function() return F.Hover.On end, function(v) Features:ToggleHover(v) end)
        row("Possess", "Possessed body", nil, function() return F.Reanim.PossessOn end, flip(TogglePossess, function() return F.Reanim.PossessOn end))
        btn("Limb scatter: Scatter now", Color3.fromRGB(120, 60, 120), ScatterLimbs)
        btn("Limb scatter: Reassemble (respawn)", nil, Reassemble)
        row("LimbRain", "Limb rain", nil, function() return Tr.Raining end, flip(ToggleLimbRain, function() return Tr.Raining end))
        btn("Limb missiles: fire at the nearest player", Color3.fromRGB(180, 70, 40), LimbMissiles)
        row("Telekinesis", "Telekinesis", nil, function() return F.Telekinesis.On end, flip(ToggleTelekinesis, function() return F.Telekinesis.On end))
        row("BlackHole", "Black hole", nil, function() return F.BlackHole.On end, flip(ToggleBlackHole, function() return F.BlackHole.On end))
        row("Vehicle", "Vehicle steal", nil, function() return F.Vehicle.On end, flip(ToggleVehicleSteal, function() return F.Vehicle.On end))
        row("Voice", "Voice reactor", nil, function() return F.Voice.On end, flip(ToggleVoiceReact, function() return F.Voice.On end))

        -- target-based trolls: no target picked on the older pages = they go from player to player by themselves
        UI:CreateInfo(pg, "The next six go from player to player on their own (nearest first, then round-robin; you, whitelisted, dead and gone players are skipped). A target you pick on the older pages always wins and stays on that player.")
        UI:CreateSlider(pg, "Seconds per player", 3, 60, TC.Seconds(), function(v) TC.SetSeconds(v) end)
        local status = UI:CreateInfo(pg, TC.Status())
        row("Pin", "Pin (juggle a player)", nil, function() return TC.IsOn("Pin") or Tr.Juggling ~= nil end, function(v)
            if v then
                if not Tr.Juggling and not TC.IsOn("Pin") then TC.Start("Pin") end
            elseif TC.IsOn("Pin") then TC.Stop("Pin")
            elseif Tr.Juggling then ToggleJuggle(Tr.Juggling) end
        end)
        row("Combo", "Visual combo (full show)", nil, function() return TC.IsOn("Combo") or VC.Running end, function(v)
            if v then
                if not VC.Running and not TC.IsOn("Combo") then
                    if isPl(VC.Target) then ToggleVisualCombo() else TC.Start("Combo") end
                end
            elseif TC.IsOn("Combo") then TC.Stop("Combo")
            elseif VC.Running then ToggleVisualCombo() end
        end)
        local function follower(key, label, method)
            row(key, label, key, function() return TC.IsOn(key) or F[key].On end, function(v)
                local S = F[key]
                if v then
                    if not S.On and not TC.IsOn(key) then
                        if isPl(S.Target) then Features[method](Features, true) else TC.Start(key) end
                    end
                elseif TC.IsOn(key) then TC.Stop(key)
                elseif S.On then Features[method](Features, false) end
            end)
        end
        follower("Satellite", "Satellite (orbit a player)", "ToggleSatellite")
        follower("Conga", "Conga (follow a player)", "ToggleConga")
        follower("Copycat", "Copycat (mirror a player's emotes)", "ToggleCopycat")
        row("Follow", "Follow / Orbit a player", nil, function()
            local api = State.FollowAPI
            return TC.IsOn("Follow") or (type(api) == "table" and api.State.On)
        end, function(v)
            local api = State.FollowAPI
            if type(api) ~= "table" then Notify("Follow / Orbit is not in this build") return end
            local Z = api.State
            if v then
                if not Z.On and not TC.IsOn("Follow") then
                    if Z.Find(Z.Name) then api.Toggle(Z.Name) else TC.Start("Follow") end
                end
            elseif TC.IsOn("Follow") then TC.Stop("Follow")
            elseif Z.On then api.Toggle() end
        end)

        task.spawn(function()
            while State.Active do
                task.wait(0.4)
                if pg.Visible then
                    refreshAll()
                    status.Text = TC.Status()
                end
            end
        end)
    end)

    safe("late registry pass", function() -- controls added by the blocks above: badges + tooltips too
        if State.AddBadges then State.AddBadges() end
        if State.AddTips then State.AddTips() end
    end)

    -- ---------- AUTO-REMEMBER: switch back on what was ON last time (no setting; Panic clears the memory) ----------
    safe("Restore remembered toggles", function()
        local gen = State.RememberGen
        local names = {}
        for name, v in pairs(State.RememberedOn or {}) do if v == true then names[#names + 1] = name end end
        table.sort(names)
        task.delay(2, function()
            local okR, errR = pcall(function()
                if #names == 0 or not State.Active or gen ~= State.RememberGen then return end
                local t0 = os.clock() -- wait (up to 10s) for the character, features need a body
                while State.Active and os.clock() - t0 < 10 do
                    local ch, hrp, hum = GetChar()
                    if ch and hrp and hum then break end
                    task.wait(0.25)
                end
                State.Restoring = true -- the restore itself is not recorded
                local n = 0
                for _, name in ipairs(names) do
                    if not State.Active or gen ~= State.RememberGen then break end
                    local tg = State.Toggles[name]
                    -- no callback = the Trolls page wrapper of an older switch; its Troll_ switch restores the feature
                    if tg and tg.Active ~= true and type(tg.Callback) == "function" then
                        State.SafeCall("restore " .. name, tg.Callback, true) -- exactly what a click does
                        task.wait(0.1)
                        if tg.Active == true then
                            n += 1
                        elseif type(State.Store.on) == "table" then
                            State.Store.on[name] = nil -- it refused (e.g. needed a target): forget it instead of retrying forever
                        end
                    end
                end
                if n > 0 and State.Active and gen == State.RememberGen then
                    Notify("Restored " .. n .. " features you had on")
                end
            end)
            State.Restoring = false
            if State.Active then State.RememberLive = true end
            if not okR then warn("[Judo Hub] restore failed: " .. tostring(errR)) end
        end)
    end)

    -- Final safety net: if some block failed, say so; make sure a real page and the window are showing.
    State.Visible, State.Minimized = true, false
    main.Visible = true
    local startPage = (U2.Last and State.Pages[U2.Last] and State.PageCat[U2.Last] and U2.Last ~= "Favorites") and U2.Last or "Aim"
    if not safe("select page", SwitchTab, startPage) then safe("select page (fallback)", SwitchTab, "Aim") end
    if #State.UIErrors > 0 then
        task.delay(1, function() Notify("UI: " .. #State.UIErrors .. " block(s) failed to build (" .. table.concat(State.UIErrors, ", "):sub(1, 60) .. ") - details in F9") end)
    end
end

-- INPUT/KEYBINDS
table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gpe)
    if State.Rebinding then
        -- Only keyboard keys can be bound (a mouse click would bind "Unknown", which matches every click).
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Escape then State.ActiveRebind(nil) else State.ActiveRebind(input.KeyCode) end
        State.Rebinding = false return
    end
    if gpe or UserInputService:GetFocusedTextBox() then return end
    State.KeysDown[input.KeyCode] = true
    if input.KeyCode == Enum.KeyCode.Unknown then return end -- mouse clicks etc. report Unknown: never match an unbound hotkey
    if State.Visible and not State.Minimized and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
        local kc = input.KeyCode
        local catKeys = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6}
        if kc == Enum.KeyCode.F and State.SearchBox then
            task.defer(function() State.SearchBox:CaptureFocus() end)
            return
        elseif catKeys[kc] and State.GoCat then
            pcall(State.GoCat, catKeys[kc])
            return
        elseif (kc == Enum.KeyCode.Up or kc == Enum.KeyCode.Down) and State.GoCat and State.Cats then
            -- Ctrl+Up / Ctrl+Down: previous / next sidebar category
            pcall(State.GoCat, ((State.CurrentCat or 1) - 1 + (kc == Enum.KeyCode.Down and 1 or -1)) % #State.Cats + 1)
            return
        elseif (kc == Enum.KeyCode.Left or kc == Enum.KeyCode.Right) and State.StepTab then
            pcall(State.StepTab, kc == Enum.KeyCode.Right and 1 or -1) -- Ctrl+Left / Ctrl+Right: previous / next page tab
            return
        elseif kc == Enum.KeyCode.M and State.ToggleMax then
            pcall(State.ToggleMax) -- Ctrl+M: maximise / restore
            return
        end
    end
    if State.Visible and not State.Minimized and State.StepTab and (input.KeyCode == Enum.KeyCode.LeftBracket or input.KeyCode == Enum.KeyCode.RightBracket) then
        pcall(State.StepTab, input.KeyCode == Enum.KeyCode.RightBracket and 1 or -1)
        return
    end
    if input.KeyCode == State.UIKey then
        if State.CloseOverlays and State.Visible and State.CloseOverlays() then return end -- first press just closes a covering panel
        if State.SetVisible then
            State.SetVisible(not State.Visible)
        else
            State.Visible = not State.Visible
            State.Gui.Main.Visible = State.Visible
            State.UpdateModal()
        end
    elseif input.KeyCode == State.Features.Fly.Key then
        Features:ToggleFly(not State.Features.Fly.Enabled)
    elseif input.KeyCode == State.Features.Noclip.Key then
        Features:ToggleNoclip(not State.Features.Noclip.Enabled)
    elseif input.KeyCode == State.Features.Fling.Key then
        Features:ToggleFling(not State.Features.Fling.Enabled)
    elseif input.KeyCode == State.ReloadKey then
        ReloadHub()
    elseif input.KeyCode == State.Features.LockOn.NextKey and State.Features.LockOn.On then
        LockSwitch()
    end
end))

table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input) State.KeysDown[input.KeyCode] = nil end))
table.insert(State.Connections, UserInputService.WindowFocusReleased:Connect(function() State.KeysDown = {} end))
table.insert(State.Connections, UserInputService.JumpRequest:Connect(function()
    if State.Features.InfJump.Enabled then
        local _, _, hum = GetChar()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

-- Noclip part cache: list the character's parts once (and when parts are added/removed),
-- instead of scanning every descendant every frame.
local noclipCache = {Char = nil, Parts = {}, Conns = {}}
local function GetNoclipParts(char)
    if noclipCache.Char ~= char then
        for _, conn in ipairs(noclipCache.Conns) do conn:Disconnect() end
        noclipCache.Char, noclipCache.Parts, noclipCache.Conns = char, {}, {}
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BasePart") then table.insert(noclipCache.Parts, v) end
        end
        local function rebuild() noclipCache.Char = nil end -- rebuilt on the next frame
        table.insert(noclipCache.Conns, char.DescendantAdded:Connect(function(v) if v:IsA("BasePart") then rebuild() end end))
        table.insert(noclipCache.Conns, char.DescendantRemoving:Connect(function(v) if v:IsA("BasePart") then rebuild() end end))
    end
    return noclipCache.Parts
end
State.NoclipCache = noclipCache

-- MAIN LOOP
table.insert(State.Connections, RunService.Stepped:Connect(function()
    if not (State.Features.Noclip.Enabled or State.Features.Fly.Enabled) then return end -- nothing to do: skip the character lookups
    local char, hrp, hum = GetChar()
    if not char then return end
    if State.Features.Noclip.Enabled then
        for _, v in ipairs(GetNoclipParts(char)) do
            if v.CanCollide then
                State.Features.Noclip.OriginalCollisions[v] = true
                v.CanCollide = false
            end
        end
    end
    if State.Features.Fly.Enabled and hrp and State.Constraints.LV then
        local cam = workspace.CurrentCamera
        local moveDir = Vector3.zero
        if State.KeysDown[Enum.KeyCode.W] then moveDir += cam.CFrame.LookVector end
        if State.KeysDown[Enum.KeyCode.S] then moveDir -= cam.CFrame.LookVector end
        if State.KeysDown[Enum.KeyCode.A] then moveDir -= cam.CFrame.RightVector end
        if State.KeysDown[Enum.KeyCode.D] then moveDir += cam.CFrame.RightVector end
        if State.KeysDown[Enum.KeyCode.Space] then moveDir += Vector3.new(0, 1, 0) end
        if State.KeysDown[Enum.KeyCode.LeftControl] then moveDir -= Vector3.new(0, 1, 0) end
        if moveDir.Magnitude > 0 then
            State.Constraints.LV.VectorVelocity = moveDir.Unit * State.Features.Fly.Speed
        else
            State.Constraints.LV.VectorVelocity = Vector3.zero
        end
        State.Constraints.AO.CFrame = cam.CFrame
    end
end))

local function onChar(newChar)
    local hum = newChar:WaitForChild("Humanoid", 10)
    if hum then
        State.Features.WalkSpeed.Original = hum.WalkSpeed
        State.Features.JumpPower.Original = hum.JumpPower
        State.Features.JumpPower.OriginalHeight = hum.JumpHeight
        task.wait(0.2)
        if State.Features.WalkSpeed.Enabled then hum.WalkSpeed = State.Features.WalkSpeed.Value end
        if State.Features.JumpPower.Enabled then 
            if hum.UseJumpPower then hum.JumpPower = State.Features.JumpPower.Value else hum.JumpHeight = (State.Features.JumpPower.Value^2)/(2*workspace.Gravity) end
        end
        if State.Features.Fly.Enabled then Features:ToggleFly(true) end
        table.insert(State.Connections, hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            if State.Features.WalkSpeed.Enabled and math.abs(hum.WalkSpeed - State.Features.WalkSpeed.Value) > 0.1 then hum.WalkSpeed = State.Features.WalkSpeed.Value end
        end))
        -- Same for jump: if the game resets it while Jump Power is on, put ours back.
        local function reapplyJump()
            if not State.Features.JumpPower.Enabled then return end
            local v = State.Features.JumpPower.Value
            if hum.UseJumpPower then
                if math.abs(hum.JumpPower - v) > 0.1 then hum.JumpPower = v end
            else
                local h = (v^2) / (2 * workspace.Gravity)
                if math.abs(hum.JumpHeight - h) > 0.1 then hum.JumpHeight = h end
            end
        end
        table.insert(State.Connections, hum:GetPropertyChangedSignal("JumpPower"):Connect(reapplyJump))
        table.insert(State.Connections, hum:GetPropertyChangedSignal("JumpHeight"):Connect(reapplyJump))
    end
end
table.insert(State.Connections, Players.LocalPlayer.CharacterAdded:Connect(onChar))
local c = Players.LocalPlayer.Character
if c then task.spawn(onChar, c) end -- don't freeze the script while it waits for the Humanoid

-- CLEANUP
env.JudoUnload = function()
    if State.FlushStore then pcall(State.FlushStore) end -- don't lose a setting changed in the last second
    State.Active = false
    -- The __namecall spy hook lives in getgenv and can't be cleanly unhooked; make it inert instead.
    if RemoteFirer and RemoteFirer.Spy then RemoteFirer.Spy.on = false end
    Features:ToggleFly(false)
    Features:ToggleNoclip(false)
    pcall(function() Features:ToggleSafeNoclip(false) end) -- collisions back, HUD label removed
    Features:ToggleWalkSpeed(false)
    Features:ToggleJumpPower(false)
    Features:ToggleFling(false)
    pcall(StopLockOn) pcall(StopLockEsp) pcall(StopTeamScan) pcall(StopVisuals) pcall(StopDodge) pcall(StopInvis)
    pcall(function() if State.TrollCycle then State.TrollCycle.StopAll() end end) -- auto player-cycling trolls
    if State.FunStopAll then pcall(State.FunStopAll) end
    pcall(function() local LX = State.Features.LockOn if type(LX.StopExtras) == "function" then LX.StopExtras() end end)
    pcall(function() local FZ = State.FollowAPI and State.FollowAPI.State if type(FZ) == "table" then FZ.On = false FZ.Gen = (FZ.Gen or 0) + 1 end end)
    -- every Gen-guarded loop: switch it off and bump its Gen so it exits on its next frame
    pcall(function()
        for _, n in ipairs({"Telekinesis", "Vehicle", "Voice", "Spin", "BlackHole"}) do
            local x = State.Features[n]
            if x then x.On = false x.Gen = (x.Gen or 0) + 1 end
        end
        local Tr = State.Features.Troll
        if Tr then Tr.Raining = false Tr.RainGen = (Tr.RainGen or 0) + 1 Tr.FlingAllOn = false Tr.FlingAllGen = (Tr.FlingAllGen or 0) + 1 end
        if Stabilizer then Stabilizer.On = false Stabilizer.Gen = (Stabilizer.Gen or 0) + 1 end
    end)
    pcall(function() if State.FreecamTP then State.FreecamTP.Stop(true) end end) -- Freecam TP markers + HUD
    if State.Features.Freecam and State.Features.Freecam.Enabled then pcall(SetFreecam, false) end
    for _, conn in pairs(State.Connections) do if conn then conn:Disconnect() end end
    if State.NoclipCache then
        for _, conn in ipairs(State.NoclipCache.Conns) do conn:Disconnect() end
    end
    pcall(function() RunService:UnbindFromRenderStep("JudoMouseUnlock") end)
    if State.SavedMouseIcon ~= nil then UserInputService.MouseIconEnabled = State.SavedMouseIcon end
    if State.CursorGui then State.CursorGui:Destroy() end
    if State.Gui then State.Gui:Destroy() end
    env.JudoUnload = nil
end

BuildUI()
do -- identity detector: so you know WHICH client/account/game the hub just loaded into (main vs alt)
    local lp = Players.LocalPlayer
    local own = (game.PlaceId == 76267176182227) and "YOUR GAME" or "NOT your test game"
    print("[Judo Hub] running as " .. lp.Name .. " (" .. lp.DisplayName .. ") | PlaceId " .. tostring(game.PlaceId) .. " [" .. own .. "]")
end
print("[Judo Hub] loaded OK - press RightControl if you don't see the window")
end -- JudoMain

-- Run everything, and if any line errors, say so instead of failing silently.
local ok, err = xpcall(JudoMain, debug.traceback)
if not ok then
    warn("[Judo Hub] ERROR:\n" .. tostring(err))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Judo Hub error",
            Text = tostring(err):sub(1, 180) .. " (press F9 for the full error)",
            Duration = 20,
        })
    end)
end
