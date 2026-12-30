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
    CreatePage("Binds") CreatePage("Waypoints") CreatePage("Trolls") CreatePage("Advanced") CreatePage("Diagnostics") CreatePage("TestLab") CreatePage("Guide") -- (reached through State.Pages: no extra locals in this big function)

    -- NAVIGATION: main categories in the sidebar; each one has its pages as pill tabs along the top.
    local CATS = {
        {"Combat",   {{"Aim", "Aim lock"}, {"Teams", "Teams"}, {"Visuals", "ESP & FOV"}, {"Trigger", "Trigger bot"}, {"Dodge", "Dodge"}}},
        {"Movement", {{"Movement", "Move"}, {"Body", "Body"}, {"Waypoints", "Waypoints"}}},
        {"Players",  {{"Players", "Player list"}, {"Target", "Show on a player"}}},
        {"World",    {{"World", "World"}}},
        {"Trolls",   {{"Trolls", "Trolls"}}},
        {"Binds",    {{"Binds", "Binds"}}},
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
        waypoint = "waypoints teleport save spot bookmark checkpoint", waypoints = "waypoint teleport tp save spot glide", bookmark = "waypoint save spot", checkpoint = "waypoint save spot", tp = "teleport waypoint", teleport = "waypoint tp glide teleport style", glide = "waypoint teleport glide speed", death = "death spot waypoint", freecam = "freecam waypoint tp panel", hop = "waypoint tp panel hop",
        dodge = "dodge projectile sidestep", evade = "dodge projectile", projectile = "dodge projectile bullets", reload = "reload hub", smooth = "smoothing", prediction = "lead predict",
    }
    ALIASES.safe = "safe noclip level anti void" ALIASES.void = "safe noclip anti void" ALIASES.wall = "safe noclip noclip wall walk wall noclip walk through walls wall only" ALIASES.level = "safe noclip level safety"
    ALIASES.walls = "wall noclip walk through walls wall only" ALIASES.through = "wall noclip walk through walls" ALIASES.only = "wall noclip wall only"
    ALIASES.hit = "hit indicator hit marker damage" ALIASES.marker = "hit indicator hit marker" ALIASES.damage = "hit indicator damage hit marker" ALIASES.indicator = "hit indicator hit marker"
    ALIASES.bright = "fullbright light dark night fog" ALIASES.light = "fullbright" ALIASES.dark = "fullbright" ALIASES.night = "fullbright" ALIASES.fog = "fullbright"
    ALIASES.horse = "mount fly ride seat vehicle horse noclip" ALIASES.mount = "mount fly ride horse seat vehicle" ALIASES.ride = "mount fly horse vehicle seat"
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
        {"Open Waypoint TP panel", "waypoint tp panel chain hop teleport boxes route location kick freecam glide style death spot keybind more settings", true, function() local w = State.Waypoints if w and w.Panel then w.Panel.Toggle() end end},
        {"Start / stop Waypoint TP chain", "waypoint tp chain start stop run hop glide teleport", true, function() local w = State.Waypoints if w and w.Chain then w.Chain.Toggle() end end},
        {"Route: Go", "route map go start travel points waypoint", true, function() local w = State.Waypoints if w and w.Route then w.Route.Start(1) end end},
        {"Route: Go back", "route map back reverse return points waypoint", true, function() local w = State.Waypoints if w and w.Route then w.Route.Start(-1) end end},
        {"Route: Stop", "route map stop travel", false, function() local w = State.Waypoints if w and w.Route then w.Route.Stop() end end},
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
    safe("Wall noclip toggle", function() -- WALL NOCLIP: engine = Features:ToggleWallNoclip / State.Features.WallNoclip in part 3; settings in the Wall noclip section below
        local WX = State.Features.WallNoclip
        if type(WX) ~= "table" or not Features.ToggleWallNoclip then return end
        UI:CreateToggle(movePage, "WallNoclip", "Wall noclip  (walk through walls only, floors stay solid)", WX.On, function(v) Features:ToggleWallNoclip(v) end)
        local wping = UI:CreateInfo(movePage, "Wall noclip: off")
        UI:CreateInfo(movePage, "Wall noclip = walk or run through walls but never fall through floors (ceilings stay solid unless you allow them). Your collision changes are client-side only: other players just see you walk through the wall, and the game's anti-cheat may notice. Turning it on turns Noclip / Safe noclip off.")
        task.spawn(function()
            while State.Active and wping.Parent do
                pcall(function() wping.Text = "Wall noclip: " .. (WX.On and tostring(WX.Status) or "off") end)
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
        UI:CreateToggle(movePage, "MountNoclip", "Horse noclip (ride or fly your mount through walls)", false, function(v) Features:ToggleMountNoclip(v) end)
        local info = UI:CreateInfo(movePage, "Mounted on: -")
        local own = UI:CreateInfo(movePage, "WASD / joystick + Space up, Shift down (jump is blocked while it flies; turn it off to dismount). Teleports and waypoint glides take your mount with you while 'Move mount with me' is on.")
        task.spawn(function()
            while State.Active and info.Parent do
                pcall(function()
                    info.Text = Mnt.Info() .. "   |   Mount fly: " .. tostring(MFt.Status) .. "   |   Horse noclip: " .. tostring(State.Features.MountNoclip.Status)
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
        local st = State.Store.aim -- the settings store first (memory + cloud), the old file only as a backup
        if type(st) == "table" or readfile then
            local data = type(st) == "table" and st or game:GetService("HttpService"):JSONDecode(readfile(LOCK_FILE))
            for _, k in ipairs(LOCK_KEYS) do if data[k] ~= nil and type(data[k]) == type(L0[k]) then L0[k] = data[k] end end -- same type only (a text Smooth would error later)
            if type(data.NextKey) == "string" and data.NextKey ~= "Z" and Enum.KeyCode[data.NextKey] then L0.NextKey = Enum.KeyCode[data.NextKey] end
            if type(data.Marks) == "table" then for _, id in ipairs(data.Marks) do L0.TeamMarks[id] = true end end
            if type(data.EMarks) == "table" then for _, id in ipairs(data.EMarks) do L0.EnemyMarks[id] = true end end
        end
    end)
    local saveToken = 0
    State.AimToStore = function() -- without the hand-made team marks: those are other players' ids and stay off the cloud
        local t = {NextKey = L0.NextKey.Name}
        for _, k in ipairs(LOCK_KEYS) do t[k] = L0[k] end
        State.Store.aim = t
    end
    local function LockSave()
        saveToken += 1
        local my = saveToken
        task.delay(0.8, function()
            if my ~= saveToken or not State.Active or not State.AimSaveNow then return end
            State.AimToStore()
            SaveStore()
            if not writefile then return end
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
        State.AimToStore()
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

        UI:CreateToggle(visPage, "Fullbright", "Fullbright  (see in the dark, no fog or shadows)", State.Features.Fullbright.On, function(v) Features:ToggleFullbright(v) end)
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
        FEATS[#FEATS + 1] = {"WallNoclip", "Wall noclip"}
        ONLY.WallNoclip = {Range = 1, FloorTol = 1, PassCeilings = 1, PassThinFloors = 1}
        RANGES["WallNoclip.Range"] = {2, 20, 1} RANGES["WallNoclip.FloorTol"] = {0.3, 5, 0.1}
        FEATS[#FEATS + 1] = {"SafeNoclip", "Safe noclip"} -- engine = State.Features.SafeNoclip in part 3; Level + every threshold are saved here
        ONLY.SafeNoclip = {Level = 1, VoidDepth = 1, Grace = 1, HoverHeight = 1, StayOnGround = 1, FlyThroughWalls = 1, DetSpeed = 1, MaxSpeed = 1, DetJump = 1, MaxJump = 1, DetFall = 1, FallBrake = 1, DetStuck = 1, DetRange = 1, MaxRange = 1, DetDamage = 1, AutoOff = 1, OffOnRespawn = 1, NeedGround = 1, ReturnAll = 1, Hud = 1}
        RANGES["SafeNoclip.Level"] = {1, 5, 1} RANGES["SafeNoclip.VoidDepth"] = {10, 300, 5} RANGES["SafeNoclip.Grace"] = {0.2, 3, 0.1} RANGES["SafeNoclip.HoverHeight"] = {3, 8, 0.5}
        FEATS[#FEATS + 1] = {"HitIndicator", "Hit indicator"}
        ONLY.HitIndicator = {ShowFor = 1, MinDamage = 1, Window = 1, ResetAfter = 1, MaxCards = 1, ShowTotal = 1, ShowBar = 1, TickSound = 1, OffX = 1, OffY = 1, Scale = 1}
        RANGES["HitIndicator.ShowFor"] = {0.5, 10, 0.1} RANGES["HitIndicator.MinDamage"] = {0.5, 50, 0.5} RANGES["HitIndicator.Window"] = {0.1, 1.5, 0.05} RANGES["HitIndicator.ResetAfter"] = {1, 30, 1}
        RANGES["HitIndicator.MaxCards"] = {1, 5, 1} RANGES["HitIndicator.OffX"] = {-400, 400, 5} RANGES["HitIndicator.OffY"] = {-200, 600, 5} RANGES["HitIndicator.Scale"] = {0.7, 1.5, 0.05}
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
        UI:CreateInfo(sec, "Each upgrade is its own switch (all seven start OFF; the OP preset turns on 1, 2, 4 and 6). They only change which target YOUR camera follows and how YOUR camera moves; the only thing other players can see is your character turning to face the target. Upgrades 3, 5 and 7 work while the aim lock is ON.")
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

        do -- WALL NOCLIP settings (also listed in Settings > Advanced and remembered)
            local WX = F.WallNoclip
            if type(WX) == "table" then
                local wsec = UI:CreateSection(movePage, "Wall noclip settings", false)
                UI:CreateInfo(wsec, "Wall noclip lets you through walls only. Floors you stand on, steps and (by default) ceilings stay solid, and Terrain is never touched. Client-side: others just see you walk through the wall.")
                C.number(wsec, "WallNoclip", "Range", "Range (parts this close to you can be walked through)", 2, 20, 1, " studs")
                C.number(wsec, "WallNoclip", "FloorTol", "Floor tolerance (surfaces this close to your feet count as floor)", 0.3, 5, 0.1, " studs")
                C.bool(wsec, "WallNoclip", "PassCeilings", "Pass ceilings too (walk up through roofs)", tg("WN_PassCeilings"))
                C.bool(wsec, "WallNoclip", "PassThinFloors", "Pass thin floors you are not standing on (steps, platforms)", tg("WN_PassThinFloors"))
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

        do -- HIT INDICATOR (client-only card, top right; default OFF, auto-remember restores it)
            local H = F.HitIndicator
            if type(H) == "table" and isFn(H.Toggle) then
                local sec = UI:CreateSection(aimPage, "Hit indicator  -  small card top right: avatar, health, damage  (only you see it)", false)
                UI:CreateInfo(sec, "Estimated from the victim's health dropping right after your shot - may include damage from other players. Only you see this icon. It is OFF by default; switch it on here and the hub remembers it. Shown near the aim lock target or inside your crosshair FOV.")
                local obj
                obj = UI:CreateToggle(sec, "HitIndicator", "Hit indicator  (hit marker: avatar, health, damage dealt)", H.On == true, function(on)
                    pcall(H.Toggle, on)
                    obj:Set(H.On == true)
                end)
                C.number(sec, "HitIndicator", "ShowFor", "Hit card: show for", 0.5, 10, 0.1, " s")
                C.number(sec, "HitIndicator", "MinDamage", "Hit card: minimum health drop", 0.5, 50, 0.5, " hp")
                C.number(sec, "HitIndicator", "Window", "Hit card: window after my shot", 0.1, 1.5, 0.05, " s")
                C.number(sec, "HitIndicator", "ResetAfter", "Hit card: reset total after no hits", 1, 30, 1, " s")
                C.number(sec, "HitIndicator", "MaxCards", "Hit card: max cards", 1, 5, 1)
                C.bool(sec, "HitIndicator", "ShowTotal", "Hit card: show the fight total", tg("HI_ShowTotal"))
                C.bool(sec, "HitIndicator", "ShowBar", "Hit card: show the health bar", tg("HI_ShowBar"))
                C.bool(sec, "HitIndicator", "TickSound", "Hit card: play a tick sound (only you hear it)", tg("HI_TickSound"))
                C.number(sec, "HitIndicator", "OffX", "Hit card: position X offset", -400, 400, 5, " px")
                C.number(sec, "HitIndicator", "OffY", "Hit card: position Y offset", -200, 600, 5, " px")
                C.number(sec, "HitIndicator", "Scale", "Hit card: size (100% = compact)", 0.7, 1.5, 0.05, "x")
                local pvB = UI:CreateButton(sec, "Show a sample hit card", Config.Colors.Header)
                table.insert(State.Connections, pvB.MouseButton1Click:Connect(function() pcall(H.Preview) end))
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

    -- ============ WAYPOINTS TAB (Movement > Waypoints): tiny page; click a waypoint -> popup menu asks what to do ============
    safe("Waypoints tab", function()
        local W = State.Waypoints
        local page = State.Pages.Waypoints
        local gui = State.Gui
        if type(W) ~= "table" or not page then return end
        UI:CreateInfo(page, "Save a spot, then click it to teleport, hop, glide, rename or delete it. Everyone sees you move.")
        UI:CreateInfo(page, "Build: Waypoints v6 (live view)")
        local sb = UI:CreateButton(page, "Save waypoint here", Config.Colors.Accent)
        sb.Size, sb.TextSize = UDim2.new(1, -10, 0, 46), 15
        table.insert(State.Connections, sb.MouseButton1Click:Connect(function() W.Save("") end))
        local ob = UI:CreateButton(page, "Open Waypoint TP panel", Config.Colors.Header)
        ob.Size, ob.TextSize = UDim2.new(1, -10, 0, 46), 15
        table.insert(State.Connections, ob.MouseButton1Click:Connect(function() if W.Panel then W.Panel.Toggle() else Notify("Waypoint TP panel is not available in this build", "error") end end))

        -- ----- popup menu (centered, closes on click outside / Escape / Panic) -----
        local ov, menu, popId
        local function pidx() for i, e in ipairs(W.List()) do if e.id == popId then return i, e end end end
        local function close() popId = nil if ov then ov.Visible = false end end
        W.PopupClose = close
        local show
        if gui then
            ov = Create("TextButton", {Name = "WaypointMenu", Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30})
            menu = Create("TextButton", {Parent = ov, Size = UDim2.fromOffset(290, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Config.Colors.Main, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 31})
            Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = menu})
            Create("UIStroke", {Color = Config.Colors.Accent, Thickness = 1.5, Transparency = 0.3, Parent = menu})
            Create("UIListLayout", {Parent = menu, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
            Create("UIPadding", {Parent = menu, PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)})
            table.insert(State.Connections, ov.MouseButton1Click:Connect(close))
            table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input)
                if input.KeyCode == Enum.KeyCode.Escape and ov.Visible then close() end
            end))
            local n = 0
            local function label(text, size, col, bold)
                n += 1
                return Create("TextLabel", {Parent = menu, LayoutOrder = n, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text, TextColor3 = col or Config.Colors.Text, TextSize = size, Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham, TextWrapped = true, ZIndex = 32})
            end
            local function btn(text, col, fn)
                n += 1
                local b = Create("TextButton", {Parent = menu, LayoutOrder = n, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = col or Config.Colors.Header, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, AutoButtonColor = true, ZIndex = 32})
                Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = b})
                b.MouseButton1Click:Connect(fn)
                return b
            end
            local function act(fn) return function() local i = pidx() close() if i then pcall(fn, i) end end end
            show = function(mode)
                for _, c in ipairs(menu:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
                n = 0
                local i, e = pidx()
                if not i then close() return end
                ov.Visible = true
                if mode == "delete" then
                    label(e.name, 15, nil, true)
                    label("Delete " .. e.name .. "?", 13, Config.Colors.TextDark)
                    btn("Yes, delete", Config.Colors.Danger, act(function(k) W.Delete(k) end))
                    btn("No", nil, function() show() end)
                elseif mode == "rename" then
                    label(e.name, 15, nil, true)
                    n += 1
                    local tb = Create("TextBox", {Parent = menu, LayoutOrder = n, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Config.Colors.Header, Text = e.name, PlaceholderText = "new name", PlaceholderColor3 = Config.Colors.TextDark, ClearTextOnFocus = false, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, ZIndex = 32})
                    Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = tb})
                    btn("Save", Config.Colors.Accent, function()
                        local k = pidx()
                        if not k then close() return end
                        if W.Rename(k, tb.Text) then close() else Notify("Type a name first") end
                    end)
                    btn("Back", nil, function() show() end)
                else
                    label(e.name, 15, nil, true)
                    btn("Teleport", Config.Colors.Accent, act(function(k) W.Tp(k, "Instant") end))
                    btn("Hop", nil, act(function(k) W.Hop(k) end))
                    btn("Glide", nil, act(function(k) W.Tp(k, "Glide") end))
                    btn("Rename", nil, function() show("rename") end)
                    btn("Delete", Config.Colors.Danger, function() show("delete") end)
                    btn("Add to chain (Waypoint TP panel)", nil, act(function(k)
                        local P = W.Chain
                        local id = W.List()[k].id
                        if not P then Notify("Waypoint TP is not available in this build", "error") return end
                        if P.Add("tp") then
                            local pl = P.Data()
                            local b = pl.boxes[#pl.boxes]
                            if b then b.to = id end
                            P.Rev += 1
                            SaveStore()
                            Notify("Added to your chain", "success")
                        end
                    end))
                    btn("Cancel", nil, close)
                end
            end
        end

        -- ----- the list: ONE button per waypoint (name + live distance) -----
        local listFrame = Create("Frame", {Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = page})
        Create("UIListLayout", {Parent = listFrame, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
        local labels, shownRev = {}, -1
        local function refresh()
            shownRev = W.Rev
            for _, c in ipairs(listFrame:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            labels = {}
            local list = W.List()
            if #list == 0 then
                Create("TextLabel", {Parent = listFrame, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "No waypoints saved in this game yet.", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
            end
            for i, e in ipairs(list) do
                local b = UI:CreateButton(listFrame, e.name, Config.Colors.Header)
                b.LayoutOrder = i
                b.Size = UDim2.new(1, 0, 0, 38)
                b.TextXAlignment = Enum.TextXAlignment.Left
                Create("UIPadding", {Parent = b, PaddingLeft = UDim.new(0, 12)})
                labels[i] = b
                local id = e.id
                b.MouseButton1Click:Connect(function()
                    if show then popId = id show() else pcall(W.Tp, i) end
                end)
            end
        end
        refresh()
        task.spawn(function()
            while State.Active do
                if page.Visible then
                    pcall(function()
                        if shownRev ~= W.Rev then refresh() end
                        local list = W.List()
                        for i, b in ipairs(labels) do
                            local e = list[i]
                            if e then b.Text = e.name .. (e.dist and ("   -   " .. math.floor(e.dist + 0.5) .. " studs") or "") end
                        end
                    end)
                end
                task.wait(0.4)
            end
        end)
    end)

    -- ============ ROUTE MAP (Movement > Waypoints > "Open route map"): top-down camera, click = next point. Logic: State.Waypoints.Route (part 3) ============
    -- The map camera, dots and lines are only on your screen; travelling moves your real character. Own scope inside safe(): no new BuildUI locals.
    safe("Route map", function()
        local W = State.Waypoints
        local R = type(W) == "table" and W.Route
        local gui, page = State.Gui, State.Pages.Waypoints
        if not (R and gui and page) then return end
        local CAS = game:GetService("ContextActionService")
        local BIND = "JudoRouteMap"
        local open, M = false, {}

        local ob = UI:CreateButton(page, "Open route map (click points without moving)", Config.Colors.Accent)
        ob.Size, ob.TextSize = UDim2.new(1, -10, 0, 46), 15

        local panel = Create("Frame", {Name = "RouteMapPanel", Parent = gui, Size = UDim2.fromOffset(300, 520), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = Config.Colors.Main, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 5})
        Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = panel})
        Create("UIStroke", {Color = Config.Colors.Accent, Thickness = 1.5, Transparency = 0.3, Parent = panel})
        local modal = Create("TextButton", {Name = "ModalUnlock", Parent = panel, Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, Text = "", Modal = false})
        Create("TextLabel", {Parent = panel, Size = UDim2.new(1, -110, 0, 30), Position = UDim2.fromOffset(12, 2), BackgroundTransparency = 1, Text = "Route map", TextColor3 = Config.Colors.Text, TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        local xb = Create("TextButton", {Parent = panel, Size = UDim2.fromOffset(90, 24), Position = UDim2.new(1, -98, 0, 5), BackgroundColor3 = Config.Colors.Danger, Text = "Close map", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = xb})
        local body = Create("ScrollingFrame", {Parent = panel, Size = UDim2.new(1, -16, 1, -44), Position = UDim2.fromOffset(8, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y})
        Create("UIListLayout", {Parent = body, Padding = UDim.new(0, 6)})

        local function click(b, fn) table.insert(State.Connections, b.MouseButton1Click:Connect(function() pcall(fn) end)) end
        local status = UI:CreateInfo(body, "")
        local viewB = UI:CreateButton(body, "View: map from above", Config.Colors.Header)
        click(viewB, function() M.chase = not M.chase M.follow, M.camCF = true, nil end)
        local goB = UI:CreateButton(body, "Go", Config.Colors.Success)
        local backB = UI:CreateButton(body, "Go back", Config.Colors.Header)
        local stopB = UI:CreateButton(body, "Stop", Config.Colors.Danger)
        local loopB = UI:CreateOption(body, "Loop (back and forth): OFF", function()
            local _, cfg = R.Data()
            R.SetCfg("loop", not cfg.loop)
        end)
        click(goB, function() R.Start(1) end)
        click(backB, function() R.Start(-1) end)
        click(stopB, function() R.Stop() end)
        local _, cfg0 = R.Data()
        UI:CreateSlider(body, "Travel speed", 5, 200, cfg0.speed, function(v) R.SetCfg("speed", v) end, function(v) return v .. " st/s" end, true)
        UI:CreateSlider(body, "Hop length", 2, 50, cfg0.hop, function(v) R.SetCfg("hop", v) end, function(v) return v .. " studs" end, true)
        local scanB = UI:CreateButton(body, "Scan map for key places", Config.Colors.Accent)
        click(scanB, function() if R.Scanning then R.Stop() else R.Scan() end end)
        UI:CreateSlider(body, "Scan distance", 200, 3000, R.ScanCfg.Range, function(v) R.ScanCfg.Range = v end, function(v) return v .. " studs" end, true)
        UI:CreateInfo(body, "Points: click the map to add the next one. The box is how many seconds to wait there.")
        local rows = Create("Frame", {Parent = body, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
        Create("UIListLayout", {Parent = rows, Padding = UDim.new(0, 4)})
        UI:CreateInfo(body, "Key places (yellow on the map): click one to add it to the route.")
        local krows = Create("Frame", {Parent = body, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
        Create("UIListLayout", {Parent = krows, Padding = UDim.new(0, 4)})
        click(UI:CreateButton(body, "Forget key places", Config.Colors.Header), R.ClearKeys)
        local undoB = UI:CreateButton(body, "Remove last point", Config.Colors.Header)
        local clearB = UI:CreateButton(body, "Clear all points", Config.Colors.Danger)
        click(undoB, R.Undo)
        local clearAt = -100
        click(clearB, function()
            if os.clock() - clearAt <= 3 then clearAt = -100 clearB.Text = "Clear all points" R.Clear() return end
            clearAt = os.clock()
            clearB.Text = "Click again to clear"
            task.delay(3.1, function() if clearB.Parent and os.clock() - clearAt > 3 then clearB.Text = "Clear all points" end end)
        end)
        UI:CreateInfo(body, "Drag with right mouse or use WASD to move the map, wheel to zoom, C = follow you again (the map follows you by itself when you press Go). Everyone sees your character travel.")

        local function render()
            for _, ch in ipairs(rows:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
            for _, ch in ipairs(krows:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
            for i, k in ipairs(R.Keys()) do
                local kb = Create("TextButton", {Parent = krows, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, Text = "+  " .. k.n, TextColor3 = Color3.fromRGB(255, 210, 90), TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
                Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = kb})
                Create("UIPadding", {PaddingLeft = UDim.new(0, 10), Parent = kb})
                kb.MouseButton1Click:Connect(function() R.AddKey(i) end)
            end
            for i, p in ipairs((R.Data())) do
                local row = Create("Frame", {Parent = rows, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0})
                Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = row})
                Create("TextLabel", {Parent = row, Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Text = "Point " .. i, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
                Create("TextLabel", {Parent = row, Size = UDim2.fromOffset(40, 30), Position = UDim2.new(1, -140, 0, 0), BackgroundTransparency = 1, Text = "wait", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham})
                local tb = Create("TextBox", {Parent = row, Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -96, 0, 4), BackgroundColor3 = Config.Colors.Header, Text = p.w .. " s", ClearTextOnFocus = true, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = tb})
                tb.FocusLost:Connect(function()
                    local v = tonumber(tb.Text:match("%d+%.?%d*") or "")
                    if v then R.SetWait(i, v) end
                    if tb.Parent then tb.Text = p.w .. " s" end
                end)
                local del = Create("TextButton", {Parent = row, Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -32, 0, 4), BackgroundColor3 = Config.Colors.Danger, Text = "X", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = del})
                del.MouseButton1Click:Connect(function() R.Remove(i) end)
            end
        end

        -- dots and lines are drawn on the screen, not in the world: always visible, nothing for clicks to hit
        local function dot(text, color, size)
            local d = Create("TextLabel", {Parent = M.over, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, BorderSizePixel = 0, Text = text, TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.GothamBold, ZIndex = 3})
            Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = d})
            Create("UIStroke", {Color = Color3.new(0, 0, 0), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = d})
            return d
        end
        local function draw(cam)
            local pts = R.Data()
            local prev
            for i, p in ipairs(pts) do
                local v = cam:WorldToViewportPoint(Vector3.new(p.x, p.y, p.z))
                local d = M.dots[i]
                if not d then d = dot(tostring(i), Config.Colors.Accent, 24) M.dots[i] = d end
                d.Visible = v.Z > 0
                d.Position = UDim2.fromOffset(v.X, v.Y)
                d.BackgroundColor3 = (R.Running and R.Target == i) and Config.Colors.Success or Config.Colors.Accent
                if prev then
                    local l = M.lines[i]
                    if not l then
                        l = Create("Frame", {Parent = M.over, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Config.Colors.Accent2, BorderSizePixel = 0, ZIndex = 2})
                        M.lines[i] = l
                    end
                    local dx, dy = v.X - prev.X, v.Y - prev.Y
                    l.Visible = v.Z > 0 and prev.Z > 0
                    l.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 3)
                    l.Position = UDim2.fromOffset((v.X + prev.X) / 2, (v.Y + prev.Y) / 2)
                    l.Rotation = math.deg(math.atan2(dy, dx))
                end
                prev = v
            end
            for i = #pts + 1, R.MaxPoints do
                if M.dots[i] then M.dots[i].Visible = false end
                if M.lines[i] then M.lines[i].Visible = false end
            end
            local ks = R.Keys()
            for i, k in ipairs(ks) do
                local v = cam:WorldToViewportPoint(Vector3.new(k.x, k.y, k.z))
                local d = M.keys[i]
                if not d then
                    d = dot("", Color3.fromRGB(240, 180, 40), 14)
                    d.ZIndex = 2
                    M.keys[i] = d
                    Create("TextLabel", {Name = "N", Parent = d, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.fromOffset(160, 16), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(255, 225, 140), TextStrokeTransparency = 0.2, TextSize = 12, Font = Enum.Font.GothamBold})
                end
                d.Visible = v.Z > 0
                d.Position = UDim2.fromOffset(v.X, v.Y)
                if d.N.Text ~= k.n then d.N.Text = k.n end
            end
            for i = #ks + 1, #M.keys do M.keys[i].Visible = false end
            local _, hrp = GetChar()
            M.me.Visible = hrp ~= nil
            if hrp then
                local v = cam:WorldToViewportPoint(hrp.Position)
                M.me.Visible = v.Z > 0
                M.me.Position = UDim2.fromOffset(v.X, v.Y)
                local tp = R.Running and R.Target and pts[R.Target] -- green line: you -> the point you are heading to
                local tv = tp and cam:WorldToViewportPoint(Vector3.new(tp.x, tp.y, tp.z))
                M.now.Visible = tv ~= nil and tv.Z > 0 and v.Z > 0
                if M.now.Visible then
                    local dx, dy = tv.X - v.X, tv.Y - v.Y
                    M.now.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 4)
                    M.now.Position = UDim2.fromOffset((v.X + tv.X) / 2, (v.Y + tv.Y) / 2)
                    M.now.Rotation = math.deg(math.atan2(dy, dx))
                end
            else
                M.now.Visible = false
            end
        end
        local function overPanel(x, y)
            local ins = game:GetService("GuiService"):GetGuiInset()
            local a, s = panel.AbsolutePosition, panel.AbsoluteSize
            local px, py = x - ins.X, y - ins.Y
            return px >= a.X and px <= a.X + s.X and py >= a.Y and py <= a.Y + s.Y
        end

        local function closeMap()
            if not open then return end
            open = false
            pcall(function() RunService:UnbindFromRenderStep(BIND) end)
            pcall(function() CAS:UnbindAction(BIND .. "Keys") CAS:UnbindAction(BIND .. "Click") end)
            for _, c in ipairs(M.conns) do c:Disconnect() end
            if M.over then M.over:Destroy() M.over = nil end
            panel.Visible, modal.Modal = false, false
            local cam = workspace.CurrentCamera
            if cam then cam.CameraType = M.prevType end
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            if M.wasVisible and State.Active then State.SetVisible(true) end
        end
        W.MapClose = closeMap

        local function openMap()
            local cam = workspace.CurrentCamera
            if open or not cam then return end
            pcall(function() if State.FreecamTP and State.FreecamTP.On then State.FreecamTP.Stop(true) end end)
            if State.Features.Freecam.Enabled then pcall(SetFreecam, false) task.wait(0.1) end -- let the freecam loop hand the camera back first
            if W.Panel then W.Panel.Close() end
            open = true
            M.conns, M.dots, M.lines, M.keys = {}, {}, {}, {}
            M.prevType = cam.CameraType ~= Enum.CameraType.Scriptable and cam.CameraType or Enum.CameraType.Custom
            M.wasVisible = State.Visible
            M.h, M.last = 250, nil
            M.follow, M.chase, M.wasRun, M.back, M.camCF = false, false, false, 22, nil
            local function recenter()
                local _, hrp = GetChar()
                M.c = hrp and hrp.Position or cam.CFrame.Position
            end
            recenter()
            M.over = Create("ScreenGui", {Name = BIND, Parent = gui.Parent, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
            M.me = dot("YOU", Color3.fromRGB(60, 180, 90), 34)
            M.me.TextSize = 11
            M.now = Create("Frame", {Parent = M.over, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(60, 220, 110), BorderSizePixel = 0, ZIndex = 2, Visible = false})
            State.SetVisible(false)
            panel.Size = UDim2.fromOffset(300, math.clamp(gui.AbsoluteSize.Y - 24, 260, 620))
            panel.Visible, modal.Modal = true, true
            render()
            M.rev = R.Rev

            local K = Enum.KeyCode
            -- your character must not walk or shoot while you use the map: these inputs stop here
            CAS:BindActionAtPriority(BIND .. "Keys", function(_, st, input)
                if st == Enum.UserInputState.Begin and input.KeyCode == K.C then recenter() M.follow = true end
                return Enum.ContextActionResult.Sink
            end, false, 10000, K.W, K.A, K.S, K.D, K.Up, K.Down, K.Left, K.Right, K.Space, K.C)
            CAS:BindActionAtPriority(BIND .. "Click", function(_, st)
                if st == Enum.UserInputState.Begin then
                    local loc = UserInputService:GetMouseLocation()
                    if not M.chase and not overPanel(loc.X, loc.Y) then
                        local hit, hd = nil, 16 -- a click on a yellow dot adds that place
                        for i, k in ipairs(R.Keys()) do
                            local v = cam:WorldToViewportPoint(Vector3.new(k.x, k.y, k.z))
                            local ds = (Vector2.new(v.X, v.Y) - Vector2.new(loc.X, loc.Y)).Magnitude
                            if v.Z > 0 and ds < hd then hit, hd = i, ds end
                        end
                        if hit then pcall(R.AddKey, hit) else pcall(R.PlaceFromScreen, loc.X, loc.Y) end
                    end
                end
                return Enum.ContextActionResult.Sink
            end, false, 10000, Enum.UserInputType.MouseButton1)
            table.insert(M.conns, UserInputService.InputChanged:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
                local loc = UserInputService:GetMouseLocation()
                if overPanel(loc.X, loc.Y) then return end
                if M.chase then M.back = math.clamp(M.back * 0.85 ^ input.Position.Z, 8, 120) else M.h = math.clamp(M.h * 0.85 ^ input.Position.Z, 40, 3000) end
            end))
            table.insert(M.conns, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() cam = workspace.CurrentCamera or cam end))

            RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 5, function(dt)
                if not (open and State.Active) then return end
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                local perPx = 2 * M.h * math.tan(math.rad(cam.FieldOfView / 2)) / math.max(cam.ViewportSize.Y, 1) -- studs per pixel at ground level
                local loc = UserInputService:GetMouseLocation()
                if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                    if M.last then
                        local d = loc - M.last
                        M.c -= Vector3.new(d.X, 0, d.Y) * perPx
                        if d.Magnitude > 0 then M.follow = false end -- you took over the map
                    end
                    M.last = loc
                else
                    M.last = nil
                end
                if not UserInputService:GetFocusedTextBox() then
                    local function down(a, b) return (UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b)) and 1 or 0 end
                    local mv = Vector3.new(down(K.D, K.Right) - down(K.A, K.Left), 0, down(K.S, K.Down) - down(K.W, K.Up))
                    local fast = UserInputService:IsKeyDown(K.LeftShift) and 2.5 or 1
                    M.c += mv * (M.h * fast * dt)
                    if mv.Magnitude > 0 then M.follow = false end
                end
                cam.CameraType = Enum.CameraType.Scriptable
                if R.Running and not M.wasRun then M.follow = true end -- Go / Go back / Scan: start following
                M.wasRun = R.Running
                local _, me = GetChar()
                if me and (M.follow or M.chase) then M.c = M.c:Lerp(me.Position, math.min(1, dt * 6)) end -- smooth, so the hops don't shake the view
                if M.chase and me then
                    local look = me.CFrame.LookVector * Vector3.new(1, 0, 1)
                    look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
                    local want = CFrame.lookAt(M.c - look * M.back + Vector3.new(0, M.back * 0.45, 0), M.c + look * 6)
                    M.camCF = M.camCF and M.camCF:Lerp(want, math.min(1, dt * 5)) or want
                    cam.CFrame = M.camCF
                else
                    cam.CFrame = CFrame.new(M.c + Vector3.new(0, M.h, 0)) * CFrame.Angles(-math.pi / 2, 0, 0)
                end
                draw(cam)
                if M.rev ~= R.Rev then M.rev = R.Rev render() end
                local _, cfg = R.Data()
                local extra = ""
                local tp = R.Running and R.Target and (R.Data())[R.Target]
                if tp and me then
                    local left = (Vector3.new(tp.x, tp.y, tp.z) - me.Position).Magnitude
                    if left > 3 then extra = ("\n%d studs left, about %d s"):format(left, math.ceil(left / cfg.speed)) end
                end
                status.Text = "Status: " .. R.Status .. extra
                viewB.Text = M.chase and "View: behind me (click for map)" or "View: map from above (click for behind me)"
                loopB.Text = "Loop (back and forth): " .. (cfg.loop and "ON" or "OFF")
                stopB.Visible = R.Running
                scanB.Text = R.Scanning and "Stop scan" or "Scan map for key places"
            end)
        end
        click(ob, openMap)
        W.MapToggle = function() if open then closeMap() else openMap() end end
        click(xb, closeMap)
        click(UI:CreateButton(page, "Scan map for key places", Config.Colors.Header), function() if R.Scanning then R.Stop() else R.Scan() end end)
        click(UI:CreateButton(page, "Route: Go", Config.Colors.Success), function() R.Start(1) end)
        click(UI:CreateButton(page, "Route: Go back", Config.Colors.Header), function() R.Start(-1) end)
        click(UI:CreateButton(page, "Route: Stop", Config.Colors.Header), function() R.Stop() end)
    end)

    -- SMART HIDE: under the route buttons on the Waypoints page (engine: Features:ToggleSmartHide / State.Features.SmartHide in part 3)
    safe("Smart hide", function()
        local H, page = State.Features.SmartHide, State.Pages.Waypoints
        if not (H and page and Features.ToggleSmartHide) then return end
        UI:CreateToggle(page, "SmartHide", "Smart hide  (body stays inside walls / hills near you)", H.On, function(v) Features:ToggleSmartHide(v) end)
        local info = UI:CreateInfo(page, "Smart hide: off")
        UI:CreateSlider(page, "Hide: how far to look for cover", 8, 60, H.Radius, function(v) H.Radius = v H.SaveCfg() end, function(v) return v .. " studs" end, true)
        UI:CreateSlider(page, "Hide: body speed", 16, 200, H.Speed, function(v) H.Speed = v H.SaveCfg() end, function(v) return v .. " st/s" end, true)
        task.spawn(function()
            while State.Active do
                if page.Visible then info.Text = "Smart hide: " .. H.Status end
                task.wait(0.4)
            end
        end)
    end)

    -- ============ WAYPOINT TP PANEL: its own small draggable window (open from Movement > Waypoints or its key; holds the 'More' settings) ============
    -- Logic lives in State.Waypoints.Chain (part 3). Own scope inside safe(): no new BuildUI locals. Closed by Panic; destroyed with the hub on unload.
    safe("Waypoint TP panel", function()
        local W = State.Waypoints
        local P = type(W) == "table" and W.Chain
        local gui = State.Gui
        if not (P and gui) then return end
        local _, cfg = P.Data()
        local ORANGE = Color3.fromRGB(235, 150, 60)
        local METHODS = {"Here (my position)", "Click in the world", "Freecam TP (fly camera and click)", "Type coordinates"}
        local method = 1

        local panel = Create("Frame", {Name = "WaypointTPPanel", Parent = gui, Size = UDim2.fromOffset(600, 560), BackgroundColor3 = Config.Colors.Main, Visible = false, ZIndex = 5})
        Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = panel})
        Create("UIStroke", {Color = Config.Colors.Accent, Thickness = 1.5, Transparency = 0.3, Parent = panel})
        local modal = Create("TextButton", {Name = "ModalUnlock", Parent = panel, Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, Text = "", Modal = false})
        local function place(x, y)
            local sc = gui.AbsoluteSize
            panel.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(0, sc.X - 120)), math.clamp(y, 0, math.max(0, sc.Y - 40)))
        end
        place(type(cfg.px) == "number" and cfg.px or 60, type(cfg.py) == "number" and cfg.py or 60)

        local bar = Create("Frame", {Parent = panel, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0})
        Create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = bar})
        Create("Frame", {Parent = bar, Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0})
        Create("TextLabel", {Parent = bar, Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = "Waypoint TP", TextColor3 = Config.Colors.Text, TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        local xb = Create("TextButton", {Parent = bar, Size = UDim2.new(0, 26, 0, 22), Position = UDim2.new(1, -32, 0.5, -11), BackgroundColor3 = Config.Colors.Card, Text = "✕", TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold})
        Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = xb})
        local dragging, dStart, sPos
        table.insert(State.Connections, bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, dStart, sPos = true, input.Position, panel.AbsolutePosition - gui.AbsolutePosition
            end
        end))
        table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local dl = input.Position - dStart
                place(sPos.X + dl.X, sPos.Y + dl.Y)
            end
        end))
        table.insert(State.Connections, UserInputService.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                local p = panel.AbsolutePosition - gui.AbsolutePosition -- remember where it was dropped
                cfg.px, cfg.py = math.floor(p.X), math.floor(p.Y)
                SaveStore()
            end
        end))

        local body = Create("ScrollingFrame", {Parent = panel, Size = UDim2.new(1, -16, 1, -40), Position = UDim2.new(0, 8, 0, 34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y})
        Create("UIListLayout", {Parent = body, Padding = UDim.new(0, 6)})
        Create("UIPadding", {Parent = body, PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 4)})
        local function hdr(text)
            return Create("TextLabel", {Parent = body, Size = UDim2.new(1, -10, 0, 20), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
        end
        local function tiny(par, text, x, y, w, col)
            local b = Create("TextButton", {Parent = par, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = col or Config.Colors.Header, Text = text, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = true})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = b})
            return b
        end
        local function small(par, text, x, y, w, h)
            return Create("TextLabel", {Parent = par, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h or 14), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
        end

        -- ===== A) SET A LOCATION =====
        hdr("Set a location")
        local methodB = UI:CreateButton(body, "Set location by:  " .. METHODS[1] .. "   (click to change)", Config.Colors.Header)
        local setB = UI:CreateButton(body, "Set", Config.Colors.Accent)
        local hintL = UI:CreateInfo(body, "")
        local coordRow = Card(body, 38)
        coordRow.Visible = false
        local cbox = {}
        for i, nm in ipairs({"X", "Y", "Z"}) do
            cbox[i] = Create("TextBox", {Parent = coordRow, Size = UDim2.new(0, 100, 0, 26), Position = UDim2.new(0, 10 + (i - 1) * 108, 0.5, -13), BackgroundColor3 = Config.Colors.Header, Text = "", PlaceholderText = nm, PlaceholderColor3 = Config.Colors.TextDark, ClearTextOnFocus = false, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium})
            Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = cbox[i]})
        end
        local csave = SmallButton(coordRow, "Save", Config.Colors.Accent, -70, 60)
        local function applyMethod()
            methodB.Text = "Set location by:  " .. METHODS[method] .. "   (click to change)"
            setB.Visible = method ~= 4
            coordRow.Visible = method == 4
            if method ~= 2 then P.CancelClick(true) end
        end
        table.insert(State.Connections, methodB.MouseButton1Click:Connect(function() method = method % 4 + 1 applyMethod() end))
        table.insert(State.Connections, setB.MouseButton1Click:Connect(function()
            if method == 1 then P.SetHere()
            elseif method == 2 then P.SetClick()
            elseif method == 3 then
                local FT = State.FreecamTP
                if type(FT) ~= "table" then Notify("Freecam TP is not available in this build", "error") return end
                if FT.On then FT.Stop() else FT.Start() end
                local t = State.Toggles.FreecamTP
                if t then t:Set(FT.On) end
            end
        end))
        table.insert(State.Connections, csave.MouseButton1Click:Connect(function()
            if P.SetCoords(cbox[1].Text, cbox[2].Text, cbox[3].Text) then for i = 1, 3 do cbox[i].Text = "" end end
        end))

        -- saved list: name (editable), TP now, delete
        hdr("Saved locations (this game)")
        local listFrame = Create("Frame", {Parent = body, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
        Create("UIListLayout", {Parent = listFrame, Padding = UDim.new(0, 4)})

        -- ===== B) CHAIN OF BOXES =====
        hdr("Chain  -  boxes run left to right")
        local strip = Create("ScrollingFrame", {Parent = body, Size = UDim2.new(1, -10, 0, 264), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X})
        Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = strip})
        Create("UIListLayout", {Parent = strip, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), VerticalAlignment = Enum.VerticalAlignment.Top})
        Create("UIPadding", {Parent = strip, PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6)})

        local refs, picking, shownW, shownP = {}, false, -1, -1
        local render
        local function field(par, w, y, text, i, key, val, step)
            small(par, text, 8, y, w - 16)
            local mb = tiny(par, "-", 8, y + 16, 28)
            local tb = Create("TextBox", {Parent = par, Position = UDim2.fromOffset(40, y + 16), Size = UDim2.fromOffset(w - 80, 24), BackgroundColor3 = Config.Colors.Header, Text = tostring(val), ClearTextOnFocus = false, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium})
            Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = tb})
            local pb = tiny(par, "+", w - 36, y + 16, 28)
            local function cur() local b = P.Data().boxes[i] return b and b[key] or val end
            local function step_(dir)
                if P.SetNum(i, key, cur() + dir * step) then tb.Text = tostring(cur()) end
            end
            mb.MouseButton1Click:Connect(function() step_(-1) end)
            pb.MouseButton1Click:Connect(function() step_(1) end)
            tb.FocusLost:Connect(function()
                if tonumber(tb.Text) ~= cur() and not P.SetNum(i, key, tb.Text) then tb.Text = tostring(cur()) return end
                tb.Text = tostring(cur())
            end)
        end
        local function buildBox(i, b, names)
            local w, h = 168, (b.kind == "time") and 112 or ((b.how == "Hop") and 246 or ((b.how == "Glide") and 204 or 134))
            local bx = Create("Frame", {Parent = strip, Size = UDim2.fromOffset(w, h), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0})
            Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = bx})
            local stroke = Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1.5, Parent = bx})
            Create("TextLabel", {Parent = bx, Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(w - 100, 24), BackgroundTransparency = 1, Text = i .. ".  " .. ((b.kind == "time") and "Time" or "TP"), TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
            local lb, rb, db = tiny(bx, "◀", w - 90, 4, 26), tiny(bx, "▶", w - 61, 4, 26), tiny(bx, "✕", w - 32, 4, 26, Config.Colors.Danger)
            lb.MouseButton1Click:Connect(function() P.Move(i, -1) end)
            rb.MouseButton1Click:Connect(function() P.Move(i, 1) end)
            db.MouseButton1Click:Connect(function() P.Remove(i) end)
            local ref = {b = b, stroke = stroke}
            if b.kind == "time" then
                field(bx, w, 36, "wait (seconds)", i, "secs", b.secs, 1)
            else
                small(bx, "Go to", 8, 34, w - 16)
                local gb = Create("TextButton", {Parent = bx, Position = UDim2.fromOffset(8, 50), Size = UDim2.fromOffset(w - 16, 26), BackgroundColor3 = Config.Colors.Header, Text = (b.to and names[b.to]) or "(pick a location)", TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = gb})
                gb.MouseButton1Click:Connect(function() P.CycleTo(i, 1) end)
                gb.MouseButton2Click:Connect(function() P.CycleTo(i, -1) end)
                small(bx, "How", 8, 82, w - 16)
                local hb = Create("TextButton", {Parent = bx, Position = UDim2.fromOffset(8, 98), Size = UDim2.fromOffset(w - 16, 26), BackgroundColor3 = Config.Colors.Header, Text = b.how, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamBold})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = hb})
                hb.MouseButton1Click:Connect(function() P.CycleHow(i) end)
                if b.how == "Hop" then
                    field(bx, w, 128, "studs per hop", i, "hop", b.hop, 5)
                    field(bx, w, 172, "delay (s)", i, "delay", b.delay, 0.05)
                elseif b.how == "Glide" then
                    field(bx, w, 128, "speed (studs/s)", i, "speed", b.speed, 5)
                end
                ref.note = Create("TextLabel", {Parent = bx, Position = UDim2.fromOffset(8, (b.how == "Hop") and 216 or 174), Size = UDim2.fromOffset(w - 16, 14), BackgroundTransparency = 1, Text = "", TextColor3 = ORANGE, TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, Visible = false})
            end
            refs[i] = ref
        end
        render = function()
            shownW, shownP = W.Rev, P.Rev
            for _, c in ipairs(listFrame:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            for _, c in ipairs(strip:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
            refs = {}
            local list, names = W.List(), {}
            for _, e in ipairs(list) do names[e.id] = e.name end
            if #list == 0 then
                Create("TextLabel", {Parent = listFrame, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "No locations saved in this game yet.", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
            end
            for i, e in ipairs(list) do
                local row = Card(listFrame, 32)
                local nb = Create("TextBox", {Parent = row, Size = UDim2.new(1, -150, 0, 24), Position = UDim2.new(0, 8, 0.5, -12), BackgroundColor3 = Config.Colors.Header, Text = e.name, ClearTextOnFocus = false, TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left})
                Create("UICorner", {CornerRadius = UDim.new(0, 5), Parent = nb})
                Create("UIPadding", {Parent = nb, PaddingLeft = UDim.new(0, 6)})
                local tp = SmallButton(row, "TP now", Config.Colors.Accent, -136, 64)
                local dl = SmallButton(row, "Delete", Config.Colors.Danger, -66, 58)
                nb.FocusLost:Connect(function()
                    if nb.Text ~= e.name and not W.Rename(i, nb.Text) then nb.Text = e.name end
                end)
                tp.MouseButton1Click:Connect(function() pcall(W.Tp, i, "Instant") end)
                dl.MouseButton1Click:Connect(function() W.Delete(i) end)
            end
            local pl = P.Data()
            for i, b in ipairs(pl.boxes) do
                buildBox(i, b, names)
                Create("TextLabel", {Parent = strip, Size = UDim2.fromOffset(24, 120), BackgroundTransparency = 1, Text = "➜", TextColor3 = Config.Colors.Accent, TextSize = 20, Font = Enum.Font.GothamBold})
            end
            local add = Create("Frame", {Parent = strip, Size = UDim2.fromOffset(110, 120), BackgroundTransparency = 1})
            if picking then
                local a = tiny(add, "TP box", 0, 4, 100)
                local t = tiny(add, "Time box", 0, 34, 100)
                local c = tiny(add, "cancel", 0, 64, 100, Config.Colors.Card)
                a.Size, t.Size, c.Size = UDim2.fromOffset(100, 26), UDim2.fromOffset(100, 26), UDim2.fromOffset(100, 22)
                a.MouseButton1Click:Connect(function() picking = false if not P.Add("tp") then render() end end)
                t.MouseButton1Click:Connect(function() picking = false if not P.Add("time") then render() end end)
                c.MouseButton1Click:Connect(function() picking = false render() end)
            else
                local p = tiny(add, "+", 0, 4, 60, Config.Colors.Accent)
                p.Size = UDim2.fromOffset(60, 40)
                p.TextSize = 22
                p.MouseButton1Click:Connect(function() picking = true render() end)
            end
        end

        -- ===== C) SAFETY (collapsed) =====
        local ssec = UI:CreateSection(body, "Safety  -  speed limit against 'moving too fast' kicks", false)
        UI:CreateSlider(ssec, "Max speed (studs/s)", 20, 200, cfg.max, function(v) P.SetCfg("max", v) end, function(v) return v .. " studs/s" end, true)
        local natO = UI:CreateOption(ssec, "Looks natural: " .. (cfg.natural and "ON" or "OFF"), function() P.SetCfg("natural", not cfg.natural) end)
        local landO = UI:CreateOption(ssec, "Land on ground: " .. (cfg.land and "ON" or "OFF"), function() P.SetCfg("land", not cfg.land) end)
        local resO = UI:CreateOption(ssec, "Resume after respawn: " .. (cfg.resume and "ON" or "OFF"), function() P.SetCfg("resume", not cfg.resume) end)
        UI:CreateInfo(ssec, "Every Hop and Glide box is slowed to the max speed above (a box that is too fast turns orange). Looks natural: small random delay changes, tiny height offsets and a slow-down for the last 10 studs. Land on ground: a saved spot floating more than ~4 studs above the ground is brought down onto it (switch OFF for spots saved while flying). Hops always stand on the ground; with no ground below (void / gap) the chain stops. This lowers the chance of a speed kick but cannot guarantee it - games differ. Your real character moves, so everyone sees it.")

        -- ===== bottom row: Loop + Start / Stop (nothing else) =====
        local brow = Create("Frame", {Parent = body, Size = UDim2.new(1, -10, 0, 40), BackgroundTransparency = 1})
        local loopB = Create("TextButton", {Parent = brow, Size = UDim2.new(0.35, -4, 1, 0), BackgroundColor3 = Config.Colors.Header, Text = "Loop: OFF", TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamBold})
        local startB = Create("TextButton", {Parent = brow, Size = UDim2.new(0.65, 0, 1, 0), Position = UDim2.new(0.35, 0, 0, 0), BackgroundColor3 = Config.Colors.Accent, Text = "Start", TextColor3 = Config.Colors.Text, TextSize = 15, Font = Enum.Font.GothamBold})
        Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = loopB})
        Create("UICorner", {CornerRadius = UDim.new(0, 7), Parent = startB})
        local statusL = UI:CreateInfo(body, "idle")
        table.insert(State.Connections, loopB.MouseButton1Click:Connect(function() P.SetLoop(not P.Data().loop) end))
        table.insert(State.Connections, startB.MouseButton1Click:Connect(function() pcall(P.Toggle) end))

        -- ===== D) MORE (collapsed): everything that used to crowd the Waypoints page =====
        local more = UI:CreateSection(body, "More (waypoint settings, Freecam TP, keys)", false)
        W.MoreBody = more
        local styleOpt = UI:CreateOption(more, "Teleport style: " .. W.Style, function()
            W.Style = (W.Style == "Instant") and "Glide" or ((W.Style == "Glide") and "Hops" or "Instant")
            W.SaveCfg()
        end)
        UI:CreateInfo(more, "Hops = string teleport: a quick chain of fixed-length mini teleports straight toward the spot (others see you appear at each hop point).")
        UI:CreateSlider(more, "Glide speed", 50, 500, W.Speed, function(v) W.Speed = v W.SaveCfg() end, function(v) return v .. " studs/s" end, true)
        UI:CreateSlider(more, "Hop distance", 10, 200, math.floor(W.HopDist + 0.5), function(v) W.HopDist = v W.SaveCfg() end, function(v) return v .. " studs" end, true)
        UI:CreateSlider(more, "Hop delay", 0, 500, math.floor(W.HopDelay * 1000 + 0.5), function(v) W.HopDelay = v / 1000 W.SaveCfg() end, function(v) return string.format("%.2f s", v / 1000) end, true)
        UI:CreateToggle(more, "WaypointHopLift", "Hop height lift (raises each hop a little to clear thin walls; not noclip)", W.HopLift, function(v)
            W.HopLift = v and true or false
            State.Toggles.WaypointHopLift:Set(W.HopLift)
            W.SaveCfg()
        end)
        UI:CreateToggle(more, "WaypointAutoDeath", "Auto-save a waypoint on death (\"Death spot\")", W.AutoDeath, function(v)
            W.AutoDeath = v and true or false
            State.Toggles.WaypointAutoDeath:Set(W.AutoDeath)
            W.SaveCfg()
        end)
        local bb = UI:CreateButton(more, "Return to previous spot", Config.Colors.Header)
        table.insert(State.Connections, bb.MouseButton1Click:Connect(function() pcall(W.Back) end))
        local nb2 = UI:CreateButton(more, "TP to next waypoint", Config.Colors.Header)
        table.insert(State.Connections, nb2.MouseButton1Click:Connect(function() pcall(W.Step, 1) end))
        local pb2 = UI:CreateButton(more, "TP to previous waypoint", Config.Colors.Header)
        table.insert(State.Connections, pb2.MouseButton1Click:Connect(function() pcall(W.Step, -1) end))
        local xb2 = UI:CreateButton(more, "Cancel glide", Config.Colors.Header)
        table.insert(State.Connections, xb2.MouseButton1Click:Connect(function() W.Cancel() end))
        local cb = UI:CreateButton(more, "Clear all (this game)", Config.Colors.Danger)
        table.insert(State.Connections, cb.MouseButton1Click:Connect(function() pcall(W.Clear) end))
        local winfo = UI:CreateInfo(more, "")
        UI:CreateKeybind(more, "Save waypoint key", W.Keys.Save, function(k) W.Keys.Save = k W.KeyT = os.clock() end)
        UI:CreateKeybind(more, "Next waypoint key", W.Keys.Next, function(k) W.Keys.Next = k W.KeyT = os.clock() end)
        UI:CreateKeybind(more, "Previous waypoint key", W.Keys.Prev, function(k) W.Keys.Prev = k W.KeyT = os.clock() end)
        UI:CreateKeybind(more, "Return to previous spot key", W.Keys.Back, function(k) W.Keys.Back = k W.KeyT = os.clock() end)
        UI:CreateKeybind(more, "Open / close Waypoint TP panel key", W.Keys.Panel, function(k) W.Keys.Panel = k W.KeyT = os.clock() end)
        UI:CreateKeybind(more, "Start / stop Waypoint TP chain key", W.Keys.Chain, function(k) W.Keys.Chain = k W.KeyT = os.clock() end)

        -- ===== open / close =====
        local api = {}
        function api.Open() panel.Visible = true modal.Modal = true render() end
        function api.Close() panel.Visible = false modal.Modal = false P.CancelClick(true) end
        function api.Toggle() if panel.Visible then api.Close() else api.Open() end end
        W.Panel = api
        table.insert(State.Connections, xb.MouseButton1Click:Connect(api.Close))

        task.spawn(function()
            while State.Active do
                if panel.Visible then
                    pcall(function()
                        if shownW ~= W.Rev or shownP ~= P.Rev then render() end
                        local pl = P.Data()
                        local run = P.Running
                        loopB.Text = "Loop: " .. (pl.loop and "ON" or "OFF")
                        loopB.BackgroundColor3 = pl.loop and Config.Colors.Accent or Config.Colors.Header
                        startB.Text = run and "Stop" or "Start"
                        startB.BackgroundColor3 = run and Config.Colors.Danger or Config.Colors.Accent
                        statusL.Text = P.StatusText()
                        natO.Text = "Looks natural: " .. (cfg.natural and "ON" or "OFF")
                        landO.Text = "Land on ground: " .. (cfg.land and "ON" or "OFF")
                        resO.Text = "Resume after respawn: " .. (cfg.resume and "ON" or "OFF")
                        styleOpt.Text = "Teleport style: " .. W.Style
                        cb.Text = (os.clock() - W.ClearArm <= 3) and "Click again to confirm: clear ALL (this game)" or "Clear all (this game)"
                        winfo.Text = ("%d / 30 saved in this game  |  previous spot: %s  |  %s"):format(#W.List(), W.Prev and "set" or "none", W.Gliding and "gliding..." or "idle")
                        for _, r in pairs(refs) do
                            local slowed, cap = P.Eff(r.b)
                            r.stroke.Color = slowed and ORANGE or Config.Colors.Border
                            if r.note then
                                r.note.Visible = slowed
                                r.note.Text = "slowed to " .. cap .. " studs/s"
                            end
                        end
                        local FT = State.FreecamTP
                        if method == 2 then
                            setB.Text = P.Clicking and "Cancel (waiting for your click)" or "Set  (then click the spot in the world)"
                            hintL.Text = P.Clicking and "click the spot... (ESC cancels)" or ""
                        else
                            setB.Text = (method == 3 and FT and FT.On) and "Stop Freecam TP" or ((method == 3) and "Set  (starts Freecam TP)" or "Set  (save my position)")
                            hintL.Text = (method == 3 and FT and FT.On) and "Freecam TP is on: click marks a spot (saved here as Mark N); middle-click or T teleports there." or ""
                        end
                    end)
                end
                task.wait(0.25)
            end
        end)
    end)


    -- FREECAM TP (now inside the Waypoint TP panel > More): mark spots from freecam and teleport to them (logic: State.FreecamTP in part 3)
    safe("Freecam TP section", function()
        local FT, page = State.FreecamTP, State.Waypoints and State.Waypoints.MoreBody
        if type(FT) ~= "table" or not page then return end
        local fsec = UI:CreateSection(page, "Freecam TP  -  mark spots anywhere from freecam (free cam teleport)", false)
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
            if State.AimSaveNow then State.AimSaveNow() end
            if State.FlushStore then State.FlushStore() end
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
            local keep, keepWL, keepCloud = State.Store.loaderURL, State.Store.wl, State.Store.cloud -- the whitelist protects people: a settings reset never empties it
            for k in pairs(State.Store) do State.Store[k] = nil end
            State.Store.sliders, State.Store.keys, State.Store.sections = {}, {}, {}
            State.Store.loaderURL, State.Store.wl, State.Store.cloud = keep, keepWL, keepCloud
            if State.CloudMark then State.CloudMark() end -- the wipe counts as a change (the cloud copy follows)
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

    -- ---------- CLOUD SAVE: status, toggle, save / load / delete ----------
    safe("Cloud save", function()
        local C = State.Cloud
        if not C then return end
        local sec = UI:CreateSection(settPage, "Cloud save", true)
        local stLbl = UI:CreateInfo(sec, tostring(C.status))
        C.OnStatus = function(t) if stLbl and stLbl.Parent then stLbl.Text = t end end
        C.Toast = function(t) Notify(t) end
        UI:CreateToggle(sec, false, "Cloud save", C.On(), function(on)
            C.cs().on = on and true or false
            C.Set(on and "cloud: switching on ..." or "cloud: off")
            if on then C.nextSync = 0 end
            if State.FlushStore then pcall(State.FlushStore) end -- remember the choice locally
        end)
        local syncLbl = UI:CreateInfo(sec, C.Line and C.Line() or "")
        UI:CreateSlider(sec, "Auto-sync every N minutes", 1, 30, C.Every and C.Every() or 5, function(v)
            if C.Every and v ~= C.Every() then
                C.cs().every = v
                C.hbNext = os.time() + v * 60
                if State.FlushStore then pcall(State.FlushStore) end
            end
        end, function(v) return v .. " min" end, true)
        local saveB = UI:CreateButton(sec, "Save now (Sync now)", Config.Colors.Success)
        table.insert(State.Connections, saveB.MouseButton1Click:Connect(function()
            if State.FlushStore then pcall(State.FlushStore) end
            if C.Every then C.hbNext = os.time() + C.Every() * 60 end
            C.SaveNow()
        end))
        task.spawn(function() -- sync line: refreshed every 15 s, and only while this section is on screen
            while State.Active and syncLbl.Parent do
                task.wait(15)
                pcall(function()
                    if C.Line and sec.Visible and settPage.Visible then syncLbl.Text = C.Line() end
                end)
            end
        end)
        local loadB = UI:CreateButton(sec, "Load from cloud now", Config.Colors.Header)
        table.insert(State.Connections, loadB.MouseButton1Click:Connect(function() C.LoadNow() end))
        UI:CreateInfo(sec, "My cloud ID: u" .. tostring(Players.LocalPlayer.UserId))
        local delB = UI:CreateButton(sec, "Delete my cloud copy", Config.Colors.Danger)
        local delAt = -100
        table.insert(State.Connections, delB.MouseButton1Click:Connect(function()
            if os.clock() - delAt <= 3 then
                delAt = -100
                delB.Text = "Delete my cloud copy"
                C.Delete()
            else
                delAt = os.clock()
                delB.Text = "Click again within 3 s to delete"
                task.delay(3.1, function() if os.clock() - delAt > 3 and delAt > 0 and delB.Parent then delAt = -100 delB.Text = "Delete my cloud copy" end end)
            end
        end))
        UI:CreateInfo(sec, "Settings are saved online under your Roblox ID, so they come back after Roblox closes. Anyone who finds the hub's save link could read or overwrite them. Nothing secret is stored.")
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
        UI:CreateInfo(pg, "Build: Waypoints v6 (live view)")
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
        UI:CreateInfo(secAcc, "Text size changes everything already on screen; items created later (new players joining) use normal size until you move the slider again. Keys: Ctrl+F = search, [ and ] (or Ctrl+Left/Right) = previous/next tab, Ctrl+Up/Down = previous/next category, Ctrl+1..8 = categories, Ctrl+M or double-click the title = maximise, " .. tostring(State.UIKey.Name) .. " = hide window (also closes the Setup Assistant).")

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
                    if okR and type(raw) == "string" and #raw > 2 and type(State.Store.aim) ~= "table" then pack.aim = HttpS:JSONDecode(raw) end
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
            remLbl.Text = "Remembered toggles: " .. tostring(State.RememberCount and State.RememberCount() or 0) .. " (cleared by Panic)  |  settings file: " .. tostring(State.StoreStatus or "?") .. "\n" .. tostring(State.Cloud and State.Cloud.status or "cloud save: not available")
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
            for _, k in ipairs({"R3_Hud", "R3_Markers", "R3_Spectate", "HitIndicator", "Pogo", "Stilts", "Moonwalk", "Copycat"}) do
                if State.Toggles[k] then pcall(function() State.Toggles[k]:Set(false) end) end
            end
            pcall(function() local pn = State.Waypoints and State.Waypoints.Panel if pn then pn.Close() end end) -- close the Waypoint TP panel
            pcall(function() local w = State.Waypoints if w and w.PopupClose then w.PopupClose() end end) -- close the waypoint popup menu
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
            {"you", {"hit indicator", "crosshair", "npc", "practice dumm", "aim ring", "lock sound", "dodge limits", "esp colo", "trigger sound", "esp", "fov", "chams", "tracer", "freecam", "remote spy", "watch values", "spectate", "target list", "markers", "target hud", "dump remotes"}},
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
            if State.Active and not A.WizDone then Notify("Welcome! Everything starts off - turn on what you want; the hub remembers. New here? Press 'Setup Assistant' (bottom-left) for a one-minute guided setup. Nothing is blocking the window.") end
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
        UI:CreateInfo(s4, "Ctrl+F search   |   [ and ]  or  Ctrl+Left / Ctrl+Right  previous / next page   |   Ctrl+Up / Ctrl+Down  previous / next category   |   Ctrl+1..8  jump to a category   |   Ctrl+M  maximise   |   " .. hide .. "  hide / show the window")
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

    -- ============ BINDS (own sidebar category): one place for every key. Any switch or action can get a key; the keys that already existed are mirrored ============
    -- Keys are stored by CreateKeybind in State.Store.keys (memory + cloud), so they come back like every other setting.
    safe("Binds page", function()
        local page = State.Pages.Binds
        if not page then return end
        local F = State.Features
        local map, rows, B = {}, {}, {T = 0}
        UI:CreateInfo(page, "Click a key box, then press the key you want. Escape removes the key. The same key switches a feature on and off.")
        local mine = UI:CreateInfo(page, "")
        local find = UI:CreateTextBox(page, "find something to bind (fly, aim, route ...)")

        local function refreshMine()
            B.T = os.clock()
            local out = {}
            for text, rec in pairs(State.KeyRows) do
                if rec.key ~= Enum.KeyCode.Unknown then out[#out + 1] = rec.key.Name .. " = " .. text end
            end
            table.sort(out)
            mine.Text = #out == 0 and "Your keys: none yet" or ("Your keys:  " .. table.concat(out, "   |   "))
        end
        State.OnKeysChanged = refreshMine
        local function addRow(sec, text, hay, def, cb)
            local kb = UI:CreateKeybind(sec, text, def, cb)
            rows[#rows + 1] = {frame = kb.Frame, hay = (text .. " " .. (hay or "")):lower()}
        end
        local function bindable(sec, text, hay, fire)
            if map[text] then return end
            map[text] = {key = Enum.KeyCode.Unknown, fire = fire}
            addRow(sec, text, hay, Enum.KeyCode.Unknown, function(k) map[text].key = k B.T = os.clock() end)
        end

        -- copy both lists first: building rows below adds to them
        local builtIn, switches, byFrame = {}, {}, {}
        for text, rec in pairs(State.KeyRows) do builtIn[#builtIn + 1] = {text = text, rec = rec} end
        table.sort(builtIn, function(a, b) return a.text < b.text end)
        for name, tg in pairs(State.Toggles) do if type(name) == "string" and tg.Frame then byFrame[tg.Frame] = name end end
        local skip = {Fly = true, Noclip = true, Fling = true, Persist = true} -- the first three already have their own key below
        for _, e in ipairs(State.Registry or {}) do
            local name = e.kind == "CreateToggle" and byFrame[e.inst]
            if name and not skip[name] and not State.IsSettingToggle(name) and not (name:find("^Stab") or name:find("^Dodge") or name:find("^WL") or name:find("^Waypoint") or name:find("^MF_") or name:find("^WN_")) then
                switches[#switches + 1] = {name = name, label = (e.label:gsub("%s*%(.*$", ""))}
            end
        end

        local sAct = UI:CreateSection(page, "Main features and actions", true)
        -- features whose switch is a button: run the same function and keep that button's text right
        local function button(label, hay, fn)
            bindable(sAct, label, hay, function()
                local on = fn()
                for _, e in ipairs(State.Registry or {}) do
                    if e.kind == "CreateButton" and e.label == label and e.inst.Parent then e.inst.Text = label .. ": " .. (on and "ON" or "OFF") end
                end
                Notify(label .. (on and " ON" or " OFF"))
            end)
        end
        button("Aim lock", "aimbot assist", ToggleLockOn)
        button("ESP", "wallhack boxes players", ToggleVisEsp)
        button("FOV circle", "aim", ToggleFovDraw)
        button("Trigger bot", "auto fire shoot", ToggleTrigger)
        button("Projectile dodge", "bullets sidestep", ToggleDodge)
        button("Invisible", "invisibility ghost hide", ToggleInvis)
        button("Freecam", "camera fly look", function() SetFreecam(not F.Freecam.Enabled) return F.Freecam.Enabled end)
        local W = State.Waypoints
        for _, a in ipairs({
            {"Panic: stop everything", "off kill emergency", function() if State.PanicNow then State.PanicNow() end end},
            {"Route: go", "waypoint travel map", function() W.Route.Start(1) end},
            {"Route: go back", "waypoint travel map reverse", function() W.Route.Start(-1) end},
            {"Route: stop", "waypoint travel map", function() W.Route.Stop() end},
            {"Open / close route map", "waypoint points", function() W.MapToggle() end},
            {"Return to last safe spot", "safe net stuck void", function() State.SafeAPI.Return() end},
        }) do bindable(sAct, a[1], a[2], a[3]) end

        local sSw = UI:CreateSection(page, "Switches", true)
        for _, s in ipairs(switches) do
            bindable(sSw, s.label, s.name, function()
                local tg = State.Toggles[s.name]
                if not (tg and type(tg.Callback) == "function") then
                    for _, e in pairs(State.Toggles) do if tg and e.Frame == tg.Frame and type(e.Callback) == "function" then tg = e end end
                end
                if tg and type(tg.Callback) == "function" then -- exactly what a click does
                    tg.Callback(not tg.Active)
                    State.RememberSet(s.name, tg.Active, true)
                end
            end)
        end
        local sOld = UI:CreateSection(page, "Hub, fly, noclip and waypoint keys", true)
        for _, b in ipairs(builtIn) do addRow(sOld, b.text, "", b.rec.key, b.rec.callback) end

        table.insert(State.Connections, find:GetPropertyChangedSignal("Text"):Connect(function()
            local q = find.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
            for _, r in ipairs(rows) do r.frame.Visible = q == "" or r.hay:find(q, 1, true) ~= nil end
        end))
        table.insert(State.Connections, UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe or not State.Active or State.Rebinding or UserInputService:GetFocusedTextBox() then return end
            if input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode == Enum.KeyCode.Unknown then return end
            if os.clock() - B.T < 0.4 then return end -- the key you just bound must not fire right away
            for text, m in pairs(map) do
                if m.key == input.KeyCode then task.spawn(State.SafeCall, "bind " .. text, m.fire) end
            end
        end))
        refreshMine()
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
        local catKeys = {[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8}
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
    if State.CloudFlush then pcall(State.CloudFlush, true) end -- and finish the cloud upload (waits at most 2 s)
    State.Active = false
    -- The __namecall spy hook lives in getgenv and can't be cleanly unhooked; make it inert instead.
    if RemoteFirer and RemoteFirer.Spy then RemoteFirer.Spy.on = false end
    Features:ToggleFly(false)
    pcall(function() Features:ToggleFullbright(false) end) -- the game's own light back
    pcall(function() Features:ToggleMountNoclip(false) end) -- walls solid again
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
    pcall(function() if Features.ToggleSmartHide then Features:ToggleSmartHide(false) end end)
    pcall(function() local w = State.Waypoints if w and w.MapClose then w.MapClose() end end) -- route map: camera and keys back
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
