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
        Fly = {Enabled = false, Speed = Config.Defaults.FlySpeed, Key = Config.Defaults.FlyKey},
        Noclip = {Enabled = false, Key = Config.Defaults.NoclipKey, OriginalCollisions = {}},
        WalkSpeed = {Enabled = false, Value = Config.Defaults.WalkSpeed, Original = 16},
        JumpPower = {Enabled = false, Value = Config.Defaults.JumpPower, Original = 50, OriginalHeight = 7.2},
        InfJump = {Enabled = false},
        Fling = {Enabled = false, Key = Enum.KeyCode.Unknown, Busy = false, AutoNoclip = false, Gen = 0},
        Troll = {JuggleGen = 0, Juggling = nil, SizeScale = 1, SizeOrig = nil, SizeChar = nil, Raining = false, RainGen = 0, RainFreecam = false},
        Freecam = {Enabled = false, Gen = 0, PrevType = nil, WatchPlayer = nil},
        Reanim = {Enabled = false, Gen = 0, Swarm = {}, Mode = "follow", Folder = nil, CorpseOn = false, CorpseGen = 0, PossessOn = false, PossessGen = 0},
        Telekinesis = {On = false, Gen = 0, Mode = "orbit", Max = 40, Reach = 75, Grabbed = {}, Origins = {}, WordPoints = {}, OwnedOnly = false, StatusLabel = nil},
        Vehicle = {On = false, Gen = 0, Mode = "carry", Seat = nil},
        VisualCombo = {Running = false, Gen = 0, Target = nil},
        Voice = {On = false, Gen = 0, Analyzers = {}, Threshold = 0.05, LastReact = 0, Reacting = false, StatusLabel = nil},
        LockOn = {On = false, Gen = 0, Target = nil, AimPart = nil, Pinned = nil, Part = "Auto", Cam = true, Face = true, Cleanup = nil, IgnoreTeam = true, IgnoreFriends = false, Scan360 = true, Range = 1000, Mode = "Smart", WCenter = 1, WDist = 0.6, WHealth = 0.4, WThreat = 0.5, PingComp = true, Ping = 0, Vel = Vector3.zero, Fov = 900, Wall = false, Smooth = 1, Predict = 0.1, ZoomOnly = false, ZoomFov = 50, Hold = false, Sticky = true, Banned = {}, Info = nil, NextKey = Enum.KeyCode.Unknown, TeamMarks = {}, EnemyMarks = {}, Hurt = {}, Scanning = false, ScanCleanup = nil, OnMarks = nil, Learn = true, Squad = false, Near = {}, UnknownTeam = "enemy", BulletSpeed = 0, EspOn = false, EspGen = 0, EspCleanup = nil},
        Spin = {On = false, Gen = 0, Speed = 30},
        Synth = {On = false, Testing = false, JumpPending = false, JumpBound = false, Gen = 0, Bpm = 120, Pattern = "J.L.J.LL", Slam = 90, StayPut = true, StepLabel = nil},
        BlackHole = {On = false, Gen = 0, Reach = 70, Max = 50, StatusLabel = nil},
        Persist = {On = true},
        Invis = {On = false, Gen = 0, Alpha = 0.45, Real = nil, Ghost = nil},
        Appear = {Theme = "Midnight", Hue = -1, Anim = true, Sound = true, Quick = true, WizDone = false, Favs = "", W = 0, H = 0},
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

-- SETTINGS STORE: one file that remembers your settings between sessions (sliders, keybinds, ESP, FOV circle,
-- trigger bot options). Safe if the executor has no file functions - then nothing is saved.
local STORE_FILE = "judo-hub-settings.json"
State.Store = {}
pcall(function()
    if readfile then
        local ok, raw = pcall(readfile, STORE_FILE)
        if ok and type(raw) == "string" and #raw > 1 then State.Store = game:GetService("HttpService"):JSONDecode(raw) end
    end
end)
if type(State.Store) ~= "table" then State.Store = {} end
State.Store.sliders = type(State.Store.sliders) == "table" and State.Store.sliders or {}
State.Store.keys = type(State.Store.keys) == "table" and State.Store.keys or {}
local storeToken = 0
local function SaveStore()
    storeToken += 1
    local my = storeToken
    task.delay(1, function()
        if my ~= storeToken or not writefile then return end
        pcall(function() writefile(STORE_FILE, game:GetService("HttpService"):JSONEncode(State.Store)) end)
    end)
end
State.FlushStore = function()
    if writefile then pcall(function() writefile(STORE_FILE, game:GetService("HttpService"):JSONEncode(State.Store)) end) end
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
local APPEAR_KEYS = {"Theme", "Hue", "Anim", "Sound", "Quick", "WizDone", "Favs", "W", "H"}
local DODGE_KEYS = {"Mode", "Level", "AutoOn", "Smart", "SmartTeam", "OnlyGuns"}
StoreLoad("esp", State.Features.Esp, ESP_KEYS)
StoreLoad("fovd", State.Features.FovDraw, FOVD_KEYS)
StoreLoad("trig", State.Features.Trigger, TRIG_KEYS)
StoreLoad("dodge", State.Features.Dodge, DODGE_KEYS)
StoreLoad("persist", State.Features.Persist, PERSIST_KEYS)
StoreLoad("appear", State.Features.Appear, APPEAR_KEYS)

-- CLEANUP PREVIOUS
local env = (getgenv and getgenv()) or _G
if env.JudoUnload then
    -- If the old copy's cleanup errors, still load the new one (and remove the old window by name).
    local ok, err = pcall(env.JudoUnload)
    if not ok then warn("[Judo Hub] old copy's cleanup failed: " .. tostring(err)) end
    env.JudoUnload = nil
end
for _, holder in pairs({(gethui and gethui()) or nil, Players.LocalPlayer:FindFirstChild("PlayerGui")}) do
    if holder then
        for _, name in pairs({"JudoHub", "JudoCursor"}) do
            local old = holder:FindFirstChild(name)
            if old then old:Destroy() end
        end
    end
end

-- UTILITIES
local function Create(class, props)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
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

local function Notify(text)
    if not State.ToastHolder then return end
    -- A card toast with an accent bar; slides in from the right, fades out after ~2.5s.
    local toast = Create("Frame", {
        Parent = State.ToastHolder,
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Config.Colors.Card,
        BorderSizePixel = 0,
        BackgroundTransparency = 1
    })
    Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = toast})
    local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Transparency = 1, Parent = toast})
    local bar = Create("Frame", {Parent = toast, Size = UDim2.new(0, 3, 1, -14), Position = UDim2.new(0, 6, 0, 7), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, BackgroundTransparency = 1})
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
        TweenService:Create(toast, TweenInfo.new(0.25), {BackgroundTransparency = to}):Play()
        TweenService:Create(stroke, TweenInfo.new(0.25), {Transparency = to}):Play()
        TweenService:Create(bar, TweenInfo.new(0.25), {BackgroundTransparency = to}):Play()
        TweenService:Create(label, TweenInfo.new(0.25), {TextTransparency = to}):Play()
    end
    fade(0)
    task.delay(2.5, function()
        fade(1)
        task.wait(0.3)
        toast:Destroy()
    end)
end

-- RELOAD: re-read judo-hub.lua from the executor's workspace folder and run it. The new copy's startup
-- unloads this one (env.JudoUnload), so it's a clean swap. The new file is compiled FIRST: if it has a
-- syntax error you get a message and keep the working copy running instead of losing the hub.
local RELOAD_PATHS = {"judo-hub.lua", "./judo-hub.lua", "workspace/judo-hub.lua", "JudoHub/judo-hub.lua"} -- first = live link to the project folder
local function ReloadHub()
    local genv = getgenv and getgenv() or {}
    if genv.JudoLoaderURL and loadstring then
        local okh, body = pcall(function() return game:HttpGet(genv.JudoLoaderURL .. "?t=" .. os.time()) end)
        local fn = okh and type(body) == "string" and loadstring(body)
        if fn then
            Notify("Reloading from the web ...")
            task.defer(function() fn() end)
            return
        end
        warn("[Judo Hub] reload from web failed: " .. tostring(body))
    end
    if not (readfile and loadstring) then Notify("This executor can't reload from files") return end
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
        local okw, werr = pcall(function() writefile("judo-rt.txt", "ok") end)
        local okr2, rd = pcall(function() return readfile("judo-rt.txt") end)
        warn("[Judo Hub] diag: writefile=" .. tostring(okw) .. (okw and "" or (" " .. tostring(werr))) .. " readback=" .. tostring(okr2 and rd or rd))
        if listfiles then
            local okl, list = pcall(listfiles, "")
            if okl and type(list) == "table" then warn("[Judo Hub] diag: workspace sees: " .. table.concat(list, ", "):sub(1, 400)) else warn("[Judo Hub] diag: listfiles failed: " .. tostring(list)) end
        end
        Notify("Reload: file not readable (see F9 console)")
        return
    end
    local fn, err = loadstring(src)
    if not fn then
        warn("[Judo Hub] reload failed - syntax error in " .. from .. ": " .. tostring(err))
        Notify("Reload failed: syntax error (kept current hub)")
        return
    end
    Notify("Reloading from " .. from .. " ...")
    task.defer(function() fn() end) -- defer so this click/keypress finishes before we unload ourselves
end

-- KEEP AFTER TELEPORT: when the game sends you to another place / server (a TeleportService hop, a lobby ->
-- match jump), the old copy of the hub dies with the old place. Ask the executor to run the hub again as soon as
-- the new place loads. This cannot survive quitting to the Roblox home screen or closing the game: the executor
-- itself only exists while a game is open.
local function QueueRehub()
    local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not q then State.QueueInfo = "no queue_on_teleport in this executor" return false, State.QueueInfo end
    local genv = getgenv and getgenv() or {}
    if genv.JudoLoaderURL then
        local code = ("task.wait(3) local ok, f = pcall(function() return loadstring(game:HttpGet(%q))() end)"):format(genv.JudoLoaderURL)
        local okq, errq = pcall(q, code)
        if okq then State.RehubQueued = true end
        State.QueueInfo = okq and "queued OK (reloads from the web loader)" or ("queue_on_teleport failed: " .. tostring(errq))
        return okq, State.QueueInfo
    end
    if not readfile then State.QueueInfo = "no readfile in this executor" return false, State.QueueInfo end
    local path
    for _, pth in ipairs(RELOAD_PATHS) do
        local okr, data = pcall(readfile, pth)
        if okr and type(data) == "string" and #data > 100 then path = pth break end
    end
    if not path then State.QueueInfo = "queue_on_teleport exists but judo-hub.lua can't be read from the workspace" return false, State.QueueInfo end
    local code = ("task.wait(3) for _, p in ipairs({%q, 'judo-hub.lua', './judo-hub.lua', 'workspace/judo-hub.lua'}) do local ok, src = pcall(readfile, p) if ok and type(src) == 'string' and #src > 100 then local f = loadstring(src) if f then task.spawn(f) end break end end"):format(path)
    local ok, err = pcall(q, code)
    if ok then State.RehubQueued = true end
    State.QueueInfo = ok and ("queued OK (reads " .. path .. ")") or ("queue_on_teleport failed: " .. tostring(err))
    return ok, State.QueueInfo
end
State.QueueRehub = QueueRehub
-- Remember every game you run the hub in (by universe id) so the autoexec loader also brings it back in the other
-- places / servers of that same game (lobby -> match, reserved servers, ...).
task.defer(function()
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
task.defer(function()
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

function UI:CreateToggle(parent, featureName, text, default, callback)
    local row = Card(parent, 38)
    Create("TextLabel", {Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = row})
    local box = Create("Frame", {Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -50, 0.5, -10), BackgroundColor3 = default and Config.Colors.Accent or Config.Colors.Off, BorderSizePixel = 0, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = box})
    local dot = Create("Frame", {Size = UDim2.new(0, 14, 0, 14), Position = default and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = Config.Colors.Text, BorderSizePixel = 0, Parent = box})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = dot})

    local obj = {Active = default}
    function obj:Set(val)
        obj.Active = val
        Tween(box, 0.18, {BackgroundColor3 = val and Config.Colors.Accent or Config.Colors.Off})
        Tween(dot, 0.18, {Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)})
    end

    local hit = Create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = row})
    CardHover(row, hit)
    table.insert(State.Connections, hit.MouseButton1Click:Connect(function() callback(not obj.Active) end))
    State.Toggles[featureName] = obj
end

function UI:CreateSlider(parent, text, min, max, default, callback, fmt, noSave)
    local savedV = (not noSave) and State.Store.sliders[text]
    if type(savedV) == "number" and savedV >= min and savedV <= max then default = math.floor(savedV) else savedV = nil end
    local row = Card(parent, 54)
    Create("TextLabel", {Size = UDim2.new(1, -90, 0, 20), Position = UDim2.new(0, 12, 0, 6), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = row})
    local valueLbl = Create("TextLabel", {Size = UDim2.new(0, 70, 0, 20), Position = UDim2.new(1, -82, 0, 6), BackgroundTransparency = 1, Text = fmt and fmt(default) or tostring(default), TextColor3 = Config.Colors.Accent, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, Parent = row})
    local hit = Create("Frame", {Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 0, 28), BackgroundTransparency = 1, Parent = row})
    local bg = Create("Frame", {Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3), BackgroundColor3 = Config.Colors.Off, BorderSizePixel = 0, Parent = hit})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = bg})
    local frac = (default - min) / (max - min)
    local fill = Create("Frame", {Size = UDim2.new(frac, 0, 1, 0), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, Parent = bg})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = fill})
    Create("UIGradient", {Color = ColorSequence.new(Config.Colors.Accent, Config.Colors.Accent2), Parent = fill})
    local knob = Create("Frame", {Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(frac, -7, 0.5, -7), BackgroundColor3 = Config.Colors.Text, BorderSizePixel = 0, ZIndex = 2, Parent = bg})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = knob})

    local dragging = false
    local function update(input)
        local pos = math.clamp((input.Position.X - bg.AbsolutePosition.X) / math.max(bg.AbsoluteSize.X, 1), 0, 1)
        local val = math.floor(min + (max - min) * pos)
        fill.Size = UDim2.new(pos, 0, 1, 0)
        knob.Position = UDim2.new(pos, -7, 0.5, -7)
        valueLbl.Text = fmt and fmt(val) or tostring(val)
        if not noSave then State.Store.sliders[text] = val SaveStore() end
        callback(val)
    end

    CardHover(row, hit)
    table.insert(State.Connections, hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true update(input) end
    end))
    table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input) end
    end))
    if savedV then pcall(callback, default) end -- apply the remembered value
    -- Lets other code (presets) move the slider and its number without firing the callback.
    return {Set = function(v)
        local pos = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(pos, 0, 1, 0)
        knob.Position = UDim2.new(pos, -7, 0.5, -7)
        valueLbl.Text = fmt and fmt(v) or tostring(v)
    end}
end

function UI:CreateKeybind(parent, text, default, callback)
    local sk = State.Store.keys[text]
    local loadedKey = false
    if type(sk) == "string" then
        local okk, kc = pcall(function() return Enum.KeyCode[sk] end)
        if okk and kc then default = kc loadedKey = true end
    end
    local row = Card(parent, 38)
    Create("TextLabel", {Size = UDim2.new(1, -100, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = row})
    local button = Create("TextButton", {Size = UDim2.new(0, 80, 0, 24), Position = UDim2.new(1, -90, 0.5, -12), BackgroundColor3 = Config.Colors.Header, Text = (default == Enum.KeyCode.Unknown) and "none" or default.Name, TextColor3 = Config.Colors.Accent, TextSize = 12, Font = Enum.Font.GothamBold, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = button})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = button})

    table.insert(State.Connections, button.MouseButton1Click:Connect(function()
        button.Text = "press a key..."
        State.Rebinding = true
        State.ActiveRebind = function(key)
            if key then
                button.Text = key.Name
                callback(key)
                State.Store.keys[text] = key.Name SaveStore()
            else
                -- Escape = unbind (no key). "Unknown" never matches a real key press.
                button.Text = "none"
                callback(Enum.KeyCode.Unknown)
                State.Store.keys[text] = "Unknown" SaveStore()
            end
        end
    end))
    if loadedKey then pcall(callback, default) end -- apply the remembered key
end

-- A plain full-width button. Returns the TextButton so the caller can wire .MouseButton1Click.
function UI:CreateButton(parent, text, color)
    local btn = Create("TextButton", {Size = UDim2.new(1, -10, 0, 34), BackgroundColor3 = color and Tone(color) or Config.Colors.Header, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextWrapped = true, Parent = parent, AutoButtonColor = true})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = btn})
    Create("UIStroke", {Color = color or Config.Colors.Border, Thickness = 1, Transparency = color and 0.55 or 0.4, Parent = btn})
    return btn
end

-- A labelled text box. Returns the TextBox.
function UI:CreateTextBox(parent, placeholder)
    local box = Create("TextBox", {Size = UDim2.new(1, -10, 0, 32), BackgroundColor3 = Config.Colors.Card, Text = "", PlaceholderText = placeholder, PlaceholderColor3 = Config.Colors.TextDark, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, TextWrapped = true, Parent = parent})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = box})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = box})
    local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = box})
    table.insert(State.Connections, box.Focused:Connect(function() stroke.Color = Config.Colors.Accent end))
    table.insert(State.Connections, box.FocusLost:Connect(function() stroke.Color = Config.Colors.Border end))
    return box
end

-- A read-only info/output line. Returns the TextLabel so the caller can set .Text later.
-- An option row: label on the left, a value pill on the right ("ON" lights up). Click anywhere to change it.
-- Pass the text as "Label: Value"; assigning .Text later re-splits it, so old button-style code keeps working.
function UI:CreateOption(parent, text, onClick)
    local row = Card(parent, 36)
    local lbl = Create("TextLabel", {Size = UDim2.new(1, -150, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
    local pill = Create("TextLabel", {Size = UDim2.new(0, 132, 0, 22), Position = UDim2.new(1, -140, 0.5, -11), BackgroundColor3 = Config.Colors.Header, Text = "", TextSize = 11, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = pill})
    local function render(t)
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
    if onClick then table.insert(State.Connections, hit.MouseButton1Click:Connect(onClick)) end
    return setmetatable({MouseButton1Click = hit.MouseButton1Click}, {__newindex = function(_, k, v) if k == "Text" then render(v) end end})
end

function UI:CreateInfo(parent, text)
    local lbl = Create("TextLabel", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text or "", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = parent})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = lbl})
    return lbl
end

-- A collapsible section. Returns a container frame -- create controls INTO it (UI:CreateButton(section, ...)).
-- Clicking the header shows/hides the group so a big tab stays tidy. Hidden bodies are skipped by the
-- page's UIListLayout, so collapsing actually closes the gap. startOpen defaults to true.
function UI:CreateSection(parent, title, startOpen)
    local head = Create("TextButton", {Size = UDim2.new(1, -10, 0, 34), BackgroundColor3 = Config.Colors.Header, Text = "", AutoButtonColor = true, Parent = parent})
    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = head})
    Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = head})
    local accent = Create("Frame", {Size = UDim2.new(0, 3, 0, 16), Position = UDim2.new(0, 0, 0.5, -8), BackgroundColor3 = Config.Colors.Accent, BorderSizePixel = 0, Parent = head})
    Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = accent})
    Create("TextLabel", {Size = UDim2.new(1, -44, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = head})
    local arrow = Create("TextLabel", {Size = UDim2.new(0, 24, 1, 0), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1, Text = "v", TextColor3 = Config.Colors.TextDark, TextSize = 13, Font = Enum.Font.GothamBold, Parent = head})
    local body = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = (startOpen ~= false), Parent = parent})
    Create("UIListLayout", {Parent = body, Padding = UDim.new(0, 6)})
    Create("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = body})
    arrow.Text = body.Visible and "v" or ">"
    local function setOpen(o)
        body.Visible = o
        arrow.Text = o and "v" or ">"
    end
    table.insert(State.Connections, head.MouseButton1Click:Connect(function() setOpen(not body.Visible) end))
    table.insert(State.Sections, {parent = parent, setOpen = setOpen})
    State.SectionBodies = State.SectionBodies or {}
    State.SectionBodies[body] = {setOpen = setOpen, title = title}
    return body
end

-- A dropdown. items is a list of strings; onPick(value) fires on selection. Returns a table with
-- :SetItems(list) so the caller can refill it. The open list overlaps whatever's below it.
function UI:CreateDropdown(parent, placeholder, onPick)
    local holder = Create("Frame", {Size = UDim2.new(1, -10, 0, 30), BackgroundTransparency = 1, Parent = parent, ZIndex = 2})
    local head = Create("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Config.Colors.Card, Text = "  " .. placeholder, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder, ZIndex = 2})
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

    local obj = {Open = false, Frame = holder}
    local function setOpen(o)
        obj.Open = o
        list.Visible = o
        arrow.Text = o and "^" or "v"
        local rows = #scroll:GetChildren() - 1 -- minus the UIListLayout
        local h = o and math.min(rows, 6) * 26 + 4 or 0
        list.Size = UDim2.new(1, 0, 0, h)
        -- Grow the holder too: the page's layout then pushes everything below it down, and the
        -- scrolling page can't clip the list (it used to get cut off near the bottom of a tab).
        holder.Size = UDim2.new(1, -10, 0, o and (34 + h) or 30)
    end
    table.insert(State.Connections, head.MouseButton1Click:Connect(function() setOpen(not obj.Open) end))

    function obj:SetItems(items)
        for _, c in pairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
        for _, name in ipairs(items) do
            local row = Create("TextButton", {Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Config.Colors.Header, Text = "  " .. name, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, Parent = scroll, ZIndex = 5})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = row})
            table.insert(State.Connections, row.MouseButton1Click:Connect(function()
                head.Text = "  " .. name
                setOpen(false)
                onPick(name)
            end))
        end
    end
    return obj
end

-- FEATURES
local Features = {}

function Features:ToggleFly(val)
    -- Already in the requested state? (After a respawn the old constraints are gone, so check they're still parented.)
    local flyIntact = State.Constraints.Att ~= nil and State.Constraints.Att.Parent ~= nil
    if val and State.Features.Fly.Enabled and flyIntact then return end
    if not val and not State.Features.Fly.Enabled then return end
    State.Features.Fly.Enabled = val
    local char, hrp, hum = GetChar()
    if not val then
        if State.Constraints.LV then State.Constraints.LV:Destroy() end
        if State.Constraints.AO then State.Constraints.AO:Destroy() end
        if State.Constraints.Att then State.Constraints.Att:Destroy() end
        State.Constraints = {}
        if hum then hum.PlatformStand = false end
        SyncToggle("Fly", false)
        Notify("Fly Disabled")
        return
    end
    if not hrp or not hum then return end
    local att = Create("Attachment", {Parent = hrp, Name = "JudoFlyAtt"})
    local lv = Create("LinearVelocity", {Parent = hrp, Attachment0 = att, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector, RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero, MaxForce = math.huge})
    local ao = Create("AlignOrientation", {Parent = hrp, Attachment0 = att, Mode = Enum.OrientationAlignmentMode.OneAttachment, RigidityEnabled = false, MaxTorque = math.huge, Responsiveness = 200, CFrame = hrp.CFrame})
    State.Constraints = {LV = lv, AO = ao, Att = att}
    hum.PlatformStand = true
    SyncToggle("Fly", true)
    Notify("Fly Enabled")
end

function Features:ToggleNoclip(val)
    if val == State.Features.Noclip.Enabled then return end
    State.Features.Noclip.Enabled = val
    if not val then
        for part, canCollide in pairs(State.Features.Noclip.OriginalCollisions) do
            if part and part.Parent then part.CanCollide = canCollide end
        end
        State.Features.Noclip.OriginalCollisions = {}
        Notify("Noclip Disabled")
    else
        Notify("Noclip Enabled")
    end
    SyncToggle("Noclip", val)
end

function Features:ToggleWalkSpeed(val)
    local _, _, hum = GetChar()
    if not hum then return end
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
    if not hum then return end
    local wasEnabled = State.Features.JumpPower.Enabled
    -- Set the flag BEFORE changing values, so the "game changed my jump" listener doesn't undo a disable.
    State.Features.JumpPower.Enabled = val
    if val then
        if not wasEnabled then
            State.Features.JumpPower.Original = hum.JumpPower
            State.Features.JumpPower.OriginalHeight = hum.JumpHeight
        end
        if hum.UseJumpPower then
            hum.JumpPower = State.Features.JumpPower.Value
        else
            hum.JumpHeight = (State.Features.JumpPower.Value^2) / (2 * workspace.Gravity)
        end
    elseif wasEnabled then
        hum.JumpPower = State.Features.JumpPower.Original
        hum.JumpHeight = State.Features.JumpPower.OriginalHeight
    end
    SyncToggle("JumpPower", val)
end

function Features:ToggleFling(val)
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
                local _, hrp = GetChar()
                if hrp and running() then
                    -- Spike your velocity right after physics (others' collisions with you use this huge value),
                    -- then put it back before your own next physics step so YOU don't get launched.
                    local v = hrp.AssemblyLinearVelocity
                    hrp.AssemblyLinearVelocity = v * 10000 + Vector3.new(0, 10000, 0)
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 1000000, 0) -- spin-whip: real fling scripts use angular velocities in the millions - this is what makes the hit strong
                    RunService.RenderStepped:Wait()
                    hrp.AssemblyLinearVelocity = v
                    hrp.AssemblyAngularVelocity = Vector3.zero -- stop the spin before your OWN physics step so you don't whirl off
                    RunService.Stepped:Wait()
                    hrp.AssemblyLinearVelocity = v + Vector3.new(0, nudge, 0)
                    nudge = -nudge -- tiny up/down wobble keeps your position updates flowing to the server
                end
            end
        end)
        local warnMsg = State.Features.Fly.Enabled and " (turn Fly off or it won't fling)"
            or State.Features.Noclip.Enabled and " (turn Noclip off or it won't fling)" or ""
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
    hrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 3) -- 3 studs behind them
    Notify("Teleported to " .. p.DisplayName)
end

local function FlingPlayer(p)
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
    local ok, err = pcall(function()
        local start = tick()
        -- Stop early if they leave, die, respawn, or the script is unloaded.
        while tick() - start < 3 and State.Active and p.Parent and tHrp.Parent and tHum.Health > 0 and hrp.Parent do
            RunService.Heartbeat:Wait()
            local jitter = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)) * 0.1
            hrp.CFrame = tHrp.CFrame * CFrame.new(jitter)
        end
    end)
    if not ok then warn("[Judo Hub] fling error: " .. tostring(err)) end
    if not wasEnabled then Features:ToggleFling(false) end
    task.wait(0.1) -- let the fling loop finish its last frame before putting you back
    if hrp.Parent then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = oldCF
    end
    if wasNoclip and State.Active then Features:ToggleNoclip(true) end
    if wasFlying and State.Active then Features:ToggleFly(true) end
    State.Features.Fling.Busy = false
end

-- ===== TROLL PACK: fling-all, juggle, giant/tiny size, limb scatter =====

-- Fling every other player, one after another (you can only be in one spot, so it's sequential).
local function FlingAll()
    task.spawn(function()
        for _, p in ipairs(Players:GetPlayers()) do
            if not State.Active then break end
            if p ~= Players.LocalPlayer and p.Character then FlingPlayer(p) end
        end
    end)
end

-- Juggle: ride on top of a target with the fling velocity-spikes on, so they never get to land.
local function ToggleJuggle(p)
    local T = State.Features.Troll
    T.JuggleGen += 1
    if T.Juggling == p then T.Juggling = nil Notify("Juggle off") return false end
    T.Juggling = p
    local myGen = T.JuggleGen
    local wasFly = State.Features.Fly.Enabled if wasFly then Features:ToggleFly(false) end
    local wasNoclip = State.Features.Noclip.Enabled if wasNoclip then Features:ToggleNoclip(false) end
    local wasFling = State.Features.Fling.Enabled if not wasFling then Features:ToggleFling(true) end
    Notify("Juggling " .. p.DisplayName)
    task.spawn(function()
        local _, hrp = GetChar()
        local oldCF = hrp and hrp.CFrame
        while State.Active and T.Juggling == p and T.JuggleGen == myGen and p.Parent do
            RunService.Heartbeat:Wait()
            local _, h = GetChar()
            local tHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if h and tHrp then h.CFrame = tHrp.CFrame end
        end
        if not wasFling and State.Active then Features:ToggleFling(false) end
        if wasFly and State.Active then Features:ToggleFly(true) end
        if wasNoclip and State.Active then Features:ToggleNoclip(true) end
        local _, h2 = GetChar()
        if h2 and oldCF then h2.AssemblyLinearVelocity = Vector3.zero h2.CFrame = oldCF end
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
        if p ~= Players.LocalPlayer and p.Character then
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
                local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if tHrp then hrp.CFrame = tHrp.CFrame * CFrame.new(0, 7, 0) end -- above victim; solo = stay put
                task.wait(0.1)
                ScatterLimbs()
                task.wait(1.4) -- let the limbs visibly fall and land before respawning (was too fast to see)
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum.Health = 0 end
                local t0 = tick()
                repeat task.wait(0.15) until (select(1, GetChar()) ~= char) or (tick() - t0 > 6) or not (T.Raining and T.RainGen == myGen)
                task.wait(0.6) -- breathing room between downpours
            else
                task.wait(0.4) -- victim gone or respawning; keep trying
            end
        end
        F.WatchPlayer = nil
        if T.RainFreecam then SetFreecam(false) T.RainFreecam = false end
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
        local char = GetChar()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum.PlatformStand = false end) end
        Notify("Possessed body off")
        return false
    end
    R.PossessOn = true
    R.PossessGen += 1
    local gen = R.PossessGen
    Notify("Possessed body ON - your limp body swarms the nearest player")
    task.spawn(function()
        while State.Active and R.PossessOn and R.PossessGen == gen do
            RunService.Heartbeat:Wait()
            local char, hrp = GetChar()
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hrp and hum then
                pcall(function() hum.PlatformStand = true end) -- limp but ALIVE -> you keep ownership -> replicates
                local target = TrollNearest()
                local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if tHrp then
                    local goal = tHrp.Position + Vector3.new(math.cos(tick() * 4) * 6, 4, math.sin(tick() * 4) * 6)
                    local dir = goal - hrp.Position
                    hrp.AssemblyLinearVelocity = (dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 1, 0)) * math.clamp(dir.Magnitude * 6, 20, 150)
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 25, 0) -- spin for the flailing-corpse look
                else
                    hrp.AssemblyAngularVelocity = Vector3.new(0, 25, 0)
                end
            end
        end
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
    local old1, old2
    pcall(function() old1 = gethiddenproperty(lp, "SimulationRadius") end)
    pcall(function() old2 = gethiddenproperty(lp, "MaximumSimulationRadius") end)
    pcall(function() sethiddenproperty(lp, "SimulationRadius", 1e8) end)
    pcall(function() sethiddenproperty(lp, "MaximumSimulationRadius", 1e8) end)
    return function()
        if old1 then pcall(function() sethiddenproperty(lp, "SimulationRadius", old1) end) end
        if old2 then pcall(function() sethiddenproperty(lp, "MaximumSimulationRadius", old2) end) end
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
        local restoreSim = BoostSimRadius()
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
                        if not held[p] and IsGrabbable(p, char) and (not T.OwnedOnly or IsNetOwned(p)) then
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
                        if T.OwnedOnly and not ownedNow then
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
                    T.StatusLabel.Text = ("nearby %d  |  grabbed %d  |  owned (others see) %d%s"):format(
                        T.LastHits or 0, n, ownedCount, T.OwnedOnly and "  [only-owned ON]" or "")
                end
                if mode == "return" and (allHome or n == 0) then -- cleanup finished
                    for _, p in ipairs(grabbed) do if p then held[p] = nil end end
                    T.Grabbed = {} T.Origins = {} T.Mode = "orbit" T.On = false
                    Notify("Objects returned home")
                end
            end
        end
        restoreSim() -- put your simulation radius back however the loop ended
    end)
    return true
end

-- VEHICLE STEAL: lock the nearest unoccupied Seat/VehicleSeat assembly. If it's unowned (empty, not
-- locked by the game) proximity makes it yours, and physics on its assembly root drives the whole car -
-- so you can carry it off or yeet it, and everyone sees it. Occupied/locked cars stay their owner's.
local function FindNearestVehicle(hrp, range)
    local best, bestD = nil, range
    for _, d in ipairs(workspace:GetDescendants()) do
        if (d:IsA("VehicleSeat") or d:IsA("Seat")) and not d.Anchored then
            local dist = (d.Position - hrp.Position).Magnitude
            if dist < bestD then best, bestD = d, dist end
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
    if not seat then Notify("No vehicle (Seat) found within 150 studs") return false end
    V.On = true
    V.Gen += 1
    V.Seat = seat
    local gen = V.Gen
    Notify("Stealing vehicle - " .. (V.Mode == "carry" and "carrying it" or "yeeting it"))
    task.spawn(function()
        local lastScan = 0
        while State.Active and V.On and V.Gen == gen do
            RunService.Heartbeat:Wait()
            local _, hrp2 = GetChar()
            local seat2 = V.Seat
            if hrp2 and seat2 and seat2.Parent and not seat2.Anchored then
                local root = seat2.AssemblyRootPart or seat2
                if V.Mode == "yeet" then
                    local target = TrollNearest()
                    local tHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    local to = (tHrp and tHrp.Position) or (hrp2.Position + hrp2.CFrame.LookVector * 100 + Vector3.new(0, 40, 0))
                    local dir = to - root.Position
                    root.AssemblyLinearVelocity = (dir.Magnitude > 0 and dir.Unit or Vector3.new(0, 1, 0)) * 260
                else -- carry: spring it to a hover point in front of + above you
                    local goal = hrp2.Position + hrp2.CFrame.LookVector * 18 + Vector3.new(0, 10, 0)
                    local v = (goal - root.Position) * 6
                    if v.Magnitude > 220 then v = v.Unit * 220 end
                    root.AssemblyLinearVelocity = v
                    root.AssemblyAngularVelocity = Vector3.new(0, 3, 0)
                end
            elseif hrp2 and tick() - lastScan > 0.5 then
                lastScan = tick() -- throttle: don't walk the whole workspace every frame while the seat is lost
                V.Seat = FindNearestVehicle(hrp2, 150) -- lost it (destroyed/anchored) - try to re-acquire
            end
        end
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
    local target = VC.Target
    if not (target and target.Parent and target.Character) then target = TrollNearest() end
    local tChar = target and target.Character
    local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    local _, hrp = GetChar()
    if not hrp then Notify("You have no character") return false end
    if not (target and tHrp and tHum) then Notify("No target - pick one from the dropdown or stand near a player") return false end
    VC.Running = true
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
                and hrp.Parent and target.Parent and tHrp.Parent and tHum.Health > 0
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
            -- FINALE: juggle-pin - ride right on top so they bounce in place and can't land (the "lock").
            local f0 = tick()
            while alive() and tick() - f0 < 3.5 do
                RunService.Heartbeat:Wait()
                hrp.CFrame = tHrp.CFrame
            end
        end)
        if not wasFling and State.Active then Features:ToggleFling(false) end
        task.wait(0.1)
        if hrp.Parent then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            hrp.CFrame = oldCF
        end
        if wasNoclip and State.Active then Features:ToggleNoclip(true) end
        if wasFly and State.Active then Features:ToggleFly(true) end
        VC.Running = false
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
        local wasFly = State.Features.Fly.Enabled if wasFly then Features:ToggleFly(false) end
        local wasNoclip = State.Features.Noclip.Enabled if wasNoclip then Features:ToggleNoclip(false) end
        local wasFling = State.Features.Fling.Enabled if not wasFling then Features:ToggleFling(true) end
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
        if not wasFling and State.Active then pcall(function() Features:ToggleFling(false) end) end
        task.wait(0.1)
        pcall(function() if hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.zero hrp.AssemblyAngularVelocity = Vector3.zero end end)
        pcall(function() hum.WalkSpeed = wasSpeed end)
        if wasNoclip and State.Active then pcall(function() Features:ToggleNoclip(true) end) end
        if wasFly and State.Active then pcall(function() Features:ToggleFly(true) end) end
        task.wait(0.4)
        V.Reacting = false
    end)
end
