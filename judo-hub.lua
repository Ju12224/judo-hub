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
        RemoteFirer = {Selected = nil, Remotes = {}, SigCache = {}, Looping = false, Gen = 0}
    },
    UIKey = Config.Defaults.UIKey,
    ReloadKey = Enum.KeyCode.Unknown,
    Constraints = {},
    Sections = {}
}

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
local function Tone(c) return c:Lerp(Config.Colors.Card, 0.45) end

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

function UI:CreateSlider(parent, text, min, max, default, callback, fmt)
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
    -- Lets other code (presets) move the slider and its number without firing the callback.
    return {Set = function(v)
        local pos = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(pos, 0, 1, 0)
        knob.Position = UDim2.new(pos, -7, 0.5, -7)
        valueLbl.Text = fmt and fmt(v) or tostring(v)
    end}
end

function UI:CreateKeybind(parent, text, default, callback)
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
            else
                -- Escape = unbind (no key). "Unknown" never matches a real key press.
                button.Text = "none"
                callback(Enum.KeyCode.Unknown)
            end
        end
    end))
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
                if mine and theirs and (sig.explicit or distinct[si] >= 2) then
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
    params.FilterDescendantsInstances = {Players.LocalPlayer.Character, tChar}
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
    local oldAuto = hum0 and hum0.AutoRotate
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
            fovCircle.Visible = active and (L.Mode == "Crosshair" or L.Mode == "Smart") and not L.Pinned and not L.Scan360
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

-- TORNADO SPIN: spin your whole character around fast. Your root part's rotation replicates, so
-- everyone sees it. (Turn Fly off - fly's own alignment fights the spin.)
local function ToggleSpin()
    local S = State.Features.Spin
    if S.On then S.On = false S.Gen += 1 Notify("Tornado spin off") return false end
    S.On = true
    S.Gen += 1
    local gen = S.Gen
    local _, _, hum0 = GetChar()
    local oldAuto = hum0 and hum0.AutoRotate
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
    pcall(StopLockOn) pcall(StopLockEsp) pcall(StopTeamScan)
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

-- UI BUILD
local function BuildUI()
    local parent = (gethui and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")
    local gui = Create("ScreenGui", {Name = "JudoHub", Parent = parent, ResetOnSpawn = false})
    State.Gui = gui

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
    RunService:BindToRenderStep("JudoMouseUnlock", Enum.RenderPriority.Last.Value + 1, function()
        local open = State.Active and State.Visible and not State.Minimized
        cursor.Visible = open
        if open then
            local loc = UserInputService:GetMouseLocation()
            cursor.Position = UDim2.fromOffset(loc.X, loc.Y)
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
    Create("TextLabel", {Parent = titleBar, Size = UDim2.new(0, 200, 1, 0), Position = UDim2.new(0, 106, 0, 1), BackgroundTransparency = 1, Text = "drag me  -  RightCtrl hides", TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})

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
    end))

    local dragging, dragStart, startPos
    table.insert(State.Connections, titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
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
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))

    local function CreatePage(name)
        local page = Create("ScrollingFrame", {Name = name, Parent = content, Size = UDim2.new(1, -16, 1, -50), Position = UDim2.new(0, 8, 0, 46), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Config.Colors.Off, Visible = false, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0)})
        Create("UIListLayout", {Parent = page, Padding = UDim.new(0, 6)})
        Create("UIPadding", {Parent = page, PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 4)})
        State.Pages[name] = page
        return page
    end

    local movePage = CreatePage("Movement")
    local playerPage = CreatePage("Players")
    local testPage = CreatePage("Testing")
    local aimPage = CreatePage("Aim")
    local targetPage = CreatePage("Target")
    local worldPage = CreatePage("World")
    local bodyPage = CreatePage("Body")
    local settPage = CreatePage("Settings")

    local function SwitchTab(name)
        State.CurrentTab = name
        pageTitle.Text = name
        for k, v in pairs(State.Pages) do v.Visible = (k == name and not State.Minimized) end
        for k, v in pairs(State.TabBtns) do
            local on = (k == name)
            v.TextColor3 = on and Config.Colors.Text or Config.Colors.TextDark
            State.TabUnderlines[k].Visible = on
            Tween(State.TabBgs[k], 0.15, {BackgroundTransparency = on and 0 or 1})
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
        table.insert(State.Connections, btn.MouseEnter:Connect(function() if State.CurrentTab ~= name then Tween(btn, 0.1, {BackgroundTransparency = 0.6}) end end))
        table.insert(State.Connections, btn.MouseLeave:Connect(function() if State.CurrentTab ~= name then Tween(btn, 0.1, {BackgroundTransparency = 1}) end end))
        table.insert(State.Connections, btn.MouseButton1Click:Connect(function() SwitchTab(name) end))
    end

    local tabOrder = {"Movement", "Aim", "Players", "Target", "World", "Body", "Testing", "Settings"}
    for i, name in ipairs(tabOrder) do CreateTabBtn(name, i) end

    -- PLAYERS PAGE: fling toggle + one row per player with TP and Fling buttons
    UI:CreateToggle(playerPage, "Fling", "Fling (Touch)", State.Features.Fling.Enabled, function(v) Features:ToggleFling(v) end)
    UI:CreateKeybind(playerPage, "Fling Bind", State.Features.Fling.Key, function(k) State.Features.Fling.Key = k end)
    local playerList = Create("Frame", {Parent = playerPage, Size = UDim2.new(1, -10, 0, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y})
    Create("UIListLayout", {Parent = playerList, Padding = UDim.new(0, 5)})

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
    UI:CreateToggle(movePage, "WalkSpeed", "WalkSpeed", State.Features.WalkSpeed.Enabled, function(v) Features:ToggleWalkSpeed(v) end)
    UI:CreateSlider(movePage, "Speed Value", 16, 200, State.Features.WalkSpeed.Value, function(v) State.Features.WalkSpeed.Value = v if State.Features.WalkSpeed.Enabled then Features:ToggleWalkSpeed(true) end end)
    UI:CreateToggle(movePage, "JumpPower", "Jump Power", State.Features.JumpPower.Enabled, function(v) Features:ToggleJumpPower(v) end)
    UI:CreateSlider(movePage, "Jump Value", 50, 300, State.Features.JumpPower.Value, function(v) State.Features.JumpPower.Value = v if State.Features.JumpPower.Enabled then Features:ToggleJumpPower(true) end end)
    UI:CreateToggle(movePage, "InfJump", "Infinite Jump", State.Features.InfJump.Enabled, function(v) State.Features.InfJump.Enabled = v SyncToggle("InfJump", v) end)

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
        table.insert(State.Connections, panicBtn.MouseButton1Click:Connect(function() StopAll() end))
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
    local TK_MODES = {"orbit", "vortex", "shield", "cannon", "attack"}
    local TK_LABELS = {orbit = "Orbit", vortex = "Vortex (tornado)", shield = "Shield (sphere)", cannon = "Cannon (aim w/ mouse)", attack = "Attack nearest"}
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
    table.insert(State.Connections, flingAllBtn.MouseButton1Click:Connect(function() FlingAll() end))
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

    -- AIM LOCK 2.0: auto-targets enemies only (team check), FOV circle, wall check, smoothing, prediction.
    UI:CreateInfo(aimPage, "AIM  -  everything for the aim lock. Sections: Lock (on/off), Targeting (who and where), Feel (how it moves), Smart scoring, Teams (who is on your side), Pin. Settings are saved.")
    local secLock = UI:CreateSection(aimPage, "Lock  -  on / off & status", true)
    local secPresets = UI:CreateSection(aimPage, "Presets  -  one-click setups", true)
    local secTargeting = UI:CreateSection(aimPage, "Targeting  -  who it picks", true)
    local secFeel = UI:CreateSection(aimPage, "Feel  -  smoothing, lead, camera", true)
    local secSmart = UI:CreateSection(aimPage, "Smart scoring  -  what matters most", false)
    local secTeam = UI:CreateSection(aimPage, "Teams  -  who is on your side", true)
    local secPin = UI:CreateSection(aimPage, "Pin  -  force one player", false)
    UI:CreateInfo(secLock, "Picks the best ENEMY for you (your team is ignored), turns your character to face them (everyone sees that) and locks your camera. Ring, FOV circle and distance are only on your screen. Your settings are saved and survive reloads.")
    local L0 = State.Features.LockOn

    -- Saved settings (survive F6 reloads / re-injecting). Silent if the executor has no file functions.
    local LOCK_FILE = "judo-aimlock.json"
    local LOCK_KEYS = {"IgnoreTeam", "IgnoreFriends", "Mode", "Part", "Wall", "Sticky", "ZoomOnly", "Hold", "Cam", "Face", "Fov", "Smooth", "Predict", "BulletSpeed", "ZoomFov", "WCenter", "WDist", "WHealth", "WThreat", "PingComp", "Scan360", "Range", "UnknownTeam", "Learn", "Squad"}
    pcall(function()
        if readfile then
            local data = game:GetService("HttpService"):JSONDecode(readfile(LOCK_FILE))
            for _, k in ipairs(LOCK_KEYS) do if data[k] ~= nil then L0[k] = data[k] end end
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
        local b = UI:CreateButton(sec or secLock, textFn(), Config.Colors.Header)
        table.insert(State.Connections, b.MouseButton1Click:Connect(function() onClick() b.Text = textFn() LockSave() end))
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
        local sl = UI:CreateSlider(sec, text, min, max, cur(), function(v) L0[key] = v / scale LockSave() end, AIM_FMT[key])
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
    L0.OnMarks = function() refreshTeamInfo() LockSave() end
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
    UI:CreateInfo(secPresets, "A preset changes many settings at once. You can still tweak anything after.")
    for _, pr in ipairs(PRESETS) do
        local pb = UI:CreateButton(secPresets, pr[1], Config.Colors.Header)
        table.insert(State.Connections, pb.MouseButton1Click:Connect(function()
            for k, v in pairs(pr[2]) do L0[k] = v end
            for _, f in ipairs(syncList) do pcall(f) end
            LockSave()
            Notify("Preset applied: " .. (pr[1]:match("^(.-)%s%s") or pr[1]))
        end))
    end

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

    -- SYNTHBLOX: beat sequencer. Friends' own games play your jump/landing sounds from your body.
    local secSynth = UI:CreateSection(bodyPage, "SynthBlox  -  beat sequencer (drums)", false)
    UI:CreateInfo(secSynth, "Your friends' games play your character's sounds when your state changes, so jump and landing hits on a beat are heard by everyone nearby. Rhythm and loudness are yours; pitch is not (their game sets it). Test with ONE friend first.\nPattern: J = jump hit, L = landing hit, . = rest. Two steps per beat.")
    UI:CreateInfo(secSynth, "STEP 1 - can your alt hear you at all? Stand ~10 studs from your alt, press the button, and have them say what they hear and when. You'll see each hit announced on the right (3 real-jump hits, 3 forced-state jump hits, 4 quiet landings, 4 loud landings).")
    local testBtn = UI:CreateButton(secSynth, "Run hear test (for your alt)", Color3.fromRGB(40, 140, 110))
    table.insert(State.Connections, testBtn.MouseButton1Click:Connect(function() SoundTest() end))
    local synthBox = UI:CreateTextBox(secSynth, "pattern, e.g.  J.L.J.LL")
    synthBox.Text = State.Features.Synth.Pattern
    table.insert(State.Connections, synthBox.FocusLost:Connect(function()
        local p = synthBox.Text:upper():gsub("[^JL%.]", "")
        if #p == 0 then p = "J.L." end
        State.Features.Synth.Pattern = p
        synthBox.Text = p
    end))
    State.Features.Synth.StepLabel = UI:CreateInfo(secSynth, "stopped")
    local synthBtn = UI:CreateButton(secSynth, "SynthBlox: OFF", Color3.fromRGB(180, 80, 150))
    table.insert(State.Connections, synthBtn.MouseButton1Click:Connect(function()
        local on = ToggleSynth()
        synthBtn.Text = on and "SynthBlox: ON (click to stop)" or "SynthBlox: OFF"
        if on then
            task.spawn(function()
                while State.Active and State.Features.Synth.On do RunService.Heartbeat:Wait() end
                synthBtn.Text = "SynthBlox: OFF"
            end)
        end
    end))
    UI:CreateSlider(secSynth, "Tempo (BPM) - raise until hits drop", 40, 240, 120, function(v) State.Features.Synth.Bpm = v end)
    UI:CreateSlider(secSynth, "Landing hit strength (louder = faster fall)", 40, 130, 90, function(v) State.Features.Synth.Slam = v end)
    local stayBtn = UI:CreateButton(secSynth, "Stay in place on jump hits: ON", Config.Colors.Header)
    table.insert(State.Connections, stayBtn.MouseButton1Click:Connect(function()
        local S = State.Features.Synth
        S.StayPut = not S.StayPut
        stayBtn.Text = "Stay in place on jump hits: " .. (S.StayPut and "ON" or "OFF")
    end))

    -- TESTING PAGE: simple flow is Refresh -> Find levers -> set a number on each named lever.
    -- Finds ANY lever a game exposes (money, health, speed, ammo, score, size...), not just speed.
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

    UI:CreateKeybind(settPage, "Toggle UI", State.UIKey, function(k) State.UIKey = k end)
    UI:CreateKeybind(settPage, "Reload hub from file", State.ReloadKey, function(k) State.ReloadKey = k end)
    UI:CreateInfo(settPage, "Reload swaps in the newest judo-hub.lua from your workspace folder - no need to touch Solara again. If the new file has an error, your current hub keeps running.")
    local reloadBtn = UI:CreateButton(settPage, "Reload hub now", Config.Colors.Success)
    table.insert(State.Connections, reloadBtn.MouseButton1Click:Connect(function() ReloadHub() end))
    local unloadBtn = UI:CreateButton(settPage, "Unload Script", Config.Colors.Danger)
    table.insert(State.Connections, unloadBtn.MouseButton1Click:Connect(env.JudoUnload))

    SwitchTab("Movement")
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
    if input.KeyCode == State.UIKey then
        State.Visible = not State.Visible
        State.Gui.Main.Visible = State.Visible
        State.UpdateModal()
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
    State.Active = false
    -- The __namecall spy hook lives in getgenv and can't be cleanly unhooked; make it inert instead.
    if RemoteFirer and RemoteFirer.Spy then RemoteFirer.Spy.on = false end
    Features:ToggleFly(false)
    Features:ToggleNoclip(false)
    Features:ToggleWalkSpeed(false)
    Features:ToggleJumpPower(false)
    Features:ToggleFling(false)
    pcall(StopLockOn) pcall(StopLockEsp) pcall(StopTeamScan)
    pcall(function() RunService:UnbindFromRenderStep("JudoSynthJump") end)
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
