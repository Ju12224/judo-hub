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

    -- NAVIGATION: 6 main categories in the sidebar; each one has its pages as pill tabs along the top.
    local CATS = {
        {"Combat",   {{"Aim", "Aim lock"}, {"Teams", "Teams"}, {"Visuals", "ESP & FOV"}, {"Trigger", "Trigger bot"}, {"Dodge", "Dodge"}}},
        {"Movement", {{"Movement", "Move"}, {"Body", "Body"}}},
        {"Players",  {{"Players", "Player list"}, {"Target", "Show on a player"}}},
        {"World",    {{"World", "World"}}},
        {"Tools",    {{"Favorites", "Favorites"}, {"Testing", "Testing"}}},
        {"Settings", {{"Settings", "Settings"}, {"Appearance", "Appearance"}}},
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
                label = label:match("^(.-):%s") or label
                table.insert(State.Registry, {kind = fname, inst = inst, label = label, body = (fname == "CreateSection") and ret or nil})
            end
            return ret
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
        setup = "setup assistant wizard", wizard = "setup assistant", quick = "quick bar", shortcut = "keybind key", resize = "window size reset", opacity = "window opacity", scale = "ui scale",
        dodge = "dodge projectile sidestep", evade = "dodge projectile", projectile = "dodge projectile bullets", sound = "synthblox sound beat", beat = "synthblox beat", reload = "reload hub", smooth = "smoothing", prediction = "lead predict",
    }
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
    end

    local function goTo(e)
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
            page.CanvasPosition = Vector2.new(0, math.max(0, y - 24))
            flash(e.inst)
        end)
    end

    State.Resolve, State.GoTo, State.SearchPanel = resolve, goTo, panel
    local lastResults, searchToken = {}, 0
    local function runSearch()
        for _, c in ipairs(panel:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
        local q = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if #q == 0 then panel.Visible = false lastResults = {} return end
        local tokens = {}
        for w in q:gmatch("%S+") do tokens[#tokens + 1] = w end
        local scored = {}
        for _, e in ipairs(State.Registry) do
            if e.inst and e.inst.Parent then
                local sc = matchScore(e, tokens)
                if sc > 0 then scored[#scored + 1] = {e = e, s = sc} end
            end
        end
        table.sort(scored, function(a, b) return a.s > b.s end)
        lastResults = {}
        local n = math.min(#scored, 14)
        for i = 1, n do
            local e = scored[i].e
            lastResults[i] = e
            local info = resolve(e)
            local row = Create("TextButton", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Config.Colors.Card, Text = "", AutoButtonColor = true, ZIndex = 201, Parent = panel})
            Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = row})
            local val = curVal(e)
            if val then Create("TextLabel", {Size = UDim2.new(0, 96, 0, 18), Position = UDim2.new(1, -104, 0, 2), BackgroundTransparency = 1, Text = val, TextColor3 = Config.Colors.Accent, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row}) end
            Create("TextLabel", {Size = UDim2.new(1, val and -112 or -10, 0, 18), Position = UDim2.new(0, 8, 0, 2), BackgroundTransparency = 1, Text = e.label, TextColor3 = Config.Colors.Text, TextSize = 13, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row})
            Create("TextLabel", {Size = UDim2.new(1, -10, 0, 14), Position = UDim2.new(0, 8, 0, 20), BackgroundTransparency = 1, Text = (info.cat or "") .. "  >  " .. (info.pageLabel or "") .. ((info.section ~= "" and info.section ~= e.label) and ("  >  " .. info.section) or ""), TextColor3 = Config.Colors.TextDark, TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row})
            row.MouseButton1Click:Connect(function() goTo(e) end)
        end
        if n == 0 then
            Create("TextLabel", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Nothing found - try another word", TextColor3 = Config.Colors.TextDark, TextSize = 12, Font = Enum.Font.Gotham, ZIndex = 202, Parent = panel})
            n = 1
        end
        panel.Size = UDim2.new(0, 340, 0, math.min(n, 8) * 38 + 8)
        panel.Visible = true
    end
    table.insert(State.Connections, searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        searchToken += 1
        local my = searchToken
        task.delay(0.1, function() if my == searchToken then runSearch() end end)
    end))
    table.insert(State.Connections, searchBox.FocusLost:Connect(function(enter)
        if enter and lastResults[1] then goTo(lastResults[1]) end
    end))
    State.SearchBox = searchBox
    end) -- search scope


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

    State.ApplyPreset = function(i)
        local pr = PRESETS[i]
        if not pr then return end
        for k, v in pairs(pr[2]) do L0[k] = v end
        for _, f in ipairs(syncList) do pcall(f) end
        LockSave()
    end
    State.AimSync = function()
        for _, f in ipairs(syncList) do pcall(f) end
        LockSave()
    end
    end) -- aim tab scope

    -- VISUALS PAGE: ESP + FOV circle (drawn on your screen only), plus the Trigger bot page.
    safe("ESP, FOV, Trigger", function()
        local E, F, T = State.Features.Esp, State.Features.FovDraw, State.Features.Trigger
        if not FOV_COLORS[F.ColorIdx] then F.ColorIdx = 1 end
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
    UI:CreateInfo(settPage, "Settings save by themselves a moment after every change. These buttons save or wipe them right now.")
    local saveBtn = UI:CreateButton(settPage, "Save all settings now", Config.Colors.Success)
    table.insert(State.Connections, saveBtn.MouseButton1Click:Connect(function()
        if not writefile then Notify("This executor can't save files") return end
        if State.FlushStore then State.FlushStore() end
        if State.AimSaveNow then State.AimSaveNow() end
        Notify("Settings saved")
    end))
    local resetBtn = UI:CreateButton(settPage, "Reset saved settings (back to defaults)", Config.Colors.Danger)
    table.insert(State.Connections, resetBtn.MouseButton1Click:Connect(function()
        if not writefile then Notify("This executor can't save files") return end
        pcall(writefile, "judo-hub-settings.json", "{}")
        pcall(writefile, "judo-aimlock.json", "{}")
        State.FlushStore = nil -- don't let the unload re-save the old values
        State.AimSaveNow = nil
        State.Store = {sliders = {}, keys = {}}
        Notify("Saved settings wiped - reload the hub to get the defaults")
    end))
    UI:CreateKeybind(settPage, "Toggle UI", State.UIKey, function(k) State.UIKey = k end)
    UI:CreateKeybind(settPage, "Reload hub from file", State.ReloadKey, function(k) State.ReloadKey = k end)
    UI:CreateInfo(settPage, "Reload swaps in the newest judo-hub.lua from your workspace folder - no need to touch Solara again. If the new file has an error, your current hub keeps running.")
    local reloadBtn = UI:CreateButton(settPage, "Reload hub now", Config.Colors.Success)
    table.insert(State.Connections, reloadBtn.MouseButton1Click:Connect(function() ReloadHub() end))
    local unloadBtn = UI:CreateButton(settPage, "Unload Script", Config.Colors.Danger)
    table.insert(State.Connections, unloadBtn.MouseButton1Click:Connect(env.JudoUnload))

    -- ============ POLISH: themes, scale/opacity/resize, favorites, quick bar, animations, setup assistant ============
    local A = State.Features.Appear
    local ScaleObj = Create("UIScale", {Parent = main, Scale = 1})
    local userScale = 1
    -- extra UI preferences (compact mode, text size, last page) live in their own settings slot
    local U2_KEYS = {"Last", "Compact", "Text"}
    local U2 = {Last = "Aim", Compact = false, Text = 100}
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
        if A.W >= 460 and A.H >= 360 then w, h = A.W, A.H end
        local sz = gui.AbsoluteSize
        if sz.X > 200 and sz.Y > 200 then
            w = math.clamp(w, 380, math.max(380, sz.X - 24))
            h = math.clamp(h, 300, math.max(300, sz.Y - 24))
        end
        local resized = (math.abs(main.Size.X.Offset - w) > 1 or math.abs(main.Size.Y.Offset - h) > 1)
        Config.WindowSize = Vector2.new(w, h)
        if not State.Minimized then main.Size = UDim2.fromOffset(w, h) end
        if resized then main.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2) end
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
            baseSwitch(name)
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
        table.insert(State.Connections, rb.MouseButton1Click:Connect(function()
            Config.WindowSize = Vector2.new(600, 500)
            main.Size = UDim2.fromOffset(600, 500)
            main.Position = UDim2.new(0.5, -300, 0.5, -250)
            A.W, A.H = 0, 0
            pcall(fitToScreen)
            main.Position = UDim2.new(0.5, -Config.WindowSize.X / 2, 0.5, -Config.WindowSize.Y / 2)
            StoreSave("appear", A, APPEAR_KEYS)
        end))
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
        flag("Quick bar (top of screen)", "Quick", function() if State.QuickBar then State.QuickBar.Visible = A.Quick end end)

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
        UI:CreateInfo(secAcc, "Text size changes everything already on screen; items created later (new players joining) use normal size until you move the slider again. Keys: Ctrl+F = search, [ and ] = previous/next tab, Ctrl+1..6 = categories, " .. tostring(State.UIKey.Name) .. " = hide window (also closes the Setup Assistant).")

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
            local raw = importBox.Text or ""
            raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
            if raw:sub(1, 9) ~= "JUDOHUB1:" then Notify("That isn't exported Judo Hub text") return end
            local okD, dec = pcall(function() return HttpS:JSONDecode(raw:sub(10)) end)
            if not okD or type(dec) ~= "table" then Notify("Import failed: text is damaged") return end
            local n = 0
            for _, k in ipairs({"sliders", "keys", "esp", "fovd", "trig", "dodge", "persist", "appear", "ui2"}) do
                if type(dec[k]) == "table" then State.Store[k] = dec[k] n += 1 end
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

    -- ---------- QUICK BAR ----------
    safe("Quick bar", function()
        local qb = Create("Frame", {Name = "QuickBar", Parent = gui, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, -160, 0, 8), BackgroundColor3 = Config.Colors.Secondary, BorderSizePixel = 0, Visible = A.Quick})
        State.QuickBar = qb
        Create("UICorner", {CornerRadius = UDim.new(0, 9), Parent = qb})
        Create("UIStroke", {Color = Config.Colors.Border, Thickness = 1, Parent = qb})
        Create("UIPadding", {Parent = qb, PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3)})
        Create("UIListLayout", {Parent = qb, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center})
        local handle = Create("TextLabel", {LayoutOrder = 0, Size = UDim2.fromOffset(16, 24), BackgroundTransparency = 1, Text = "::", TextColor3 = Config.Colors.TextDark, TextSize = 14, Font = Enum.Font.GothamBold, Parent = qb})
        local items = {
            {"Aim", function() return State.Features.LockOn.On end, ToggleLockOn},
            {"ESP", function() return State.Features.Esp.On end, ToggleVisEsp},
            {"FOV", function() return State.Features.FovDraw.On end, ToggleFovDraw},
            {"Trigger", function() return State.Features.Trigger.On end, ToggleTrigger},
            {"Dodge", function() return State.Features.Dodge.On end, ToggleDodge},
            {"Invis", function() return State.Features.Invis.On end, ToggleInvis},
        }
        local pills = {}
        for i, it in ipairs(items) do
            local b = Create("TextButton", {LayoutOrder = i, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Config.Colors.Card, Text = it[1], TextColor3 = Config.Colors.Text, TextSize = 12, Font = Enum.Font.GothamMedium, AutoButtonColor = false, Parent = qb})
            Create("UIPadding", {Parent = b, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)})
            Create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = b})
            pills[i] = b
            table.insert(State.Connections, b.MouseButton1Click:Connect(function()
                local ok, on = pcall(it[3])
                if ok and it[1] == "Dodge" then State.Features.Dodge.AutoOn = on and true or false StoreSave("dodge", State.Features.Dodge, DODGE_KEYS) end
            end))
        end
        task.spawn(function()
            while State.Active do
                for i, it in ipairs(items) do
                    local okq, on = pcall(it[2])
                    if okq and pills[i].Parent then
                        pills[i].BackgroundColor3 = on and Config.Colors.Accent or Config.Colors.Card
                        pills[i].TextColor3 = on and Color3.fromRGB(12, 14, 20) or Config.Colors.Text
                    end
                end
                task.wait(0.3)
            end
        end)
        local qd, qs, qp
        table.insert(State.Connections, handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                qd, qs, qp = true, i.Position, qb.AbsolutePosition - gui.AbsolutePosition
            end
        end))
        table.insert(State.Connections, UserInputService.InputChanged:Connect(function(i)
            if qd and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - qs
                qb.Position = UDim2.fromOffset(qp.X + d.X, qp.Y + d.Y)
            end
        end))
        table.insert(State.Connections, UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then qd = false end
        end))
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
                {"Turn it on", "Starts locking right away", function() setOn(State.Features.LockOn, ToggleLockOn, true) end, "You can also flip it from the Quick bar at the top of the screen.", nil},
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
                    {"Quick bar", "The buttons at the top of your screen flip Aim, ESP, FOV, Trigger and Dodge", nil, nil, nil},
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

    -- Toasts: colour by meaning (green = on/saved, red = off/failed), no duplicates, at most 5 on screen, a timer line.
    safe("Toasts", function()
        local oldNotify = Notify
        local lastText, lastAt = nil, 0
        Notify = function(text)
            text = tostring(text)
            if text == lastText and tick() - lastAt < 0.4 then return end
            lastText, lastAt = text, tick()
            local holder = State.ToastHolder
            if not holder or not holder.Parent then return end
            local okT = pcall(function()
                local kids = {}
                for _, c in ipairs(holder:GetChildren()) do if c:IsA("Frame") then kids[#kids + 1] = c end end
                while #kids >= 5 do table.remove(kids, 1):Destroy() end
                local low = text:lower()
                local col = Config.Colors.Accent
                if low:find("enabled") or low:find("saved") or low:find("applied") or low:find("done") or low:find("copied") or low:find("imported") or low:find("%f[%a]on%f[%A]") then col = Config.Colors.Success end
                if low:find("disabled") or low:find("fail") or low:find("can't") or low:find("cannot") or low:find("error") or low:find("no character") or low:find("won't") or low:find("%f[%a]off%f[%A]") then col = Config.Colors.Danger end
                local life = math.clamp(1.8 + #text / 35, 2.2, 5)
                local toast = Create("Frame", {Parent = holder, Size = UDim2.new(1, 0, 0, #text > 42 and 54 or 40), BackgroundColor3 = Config.Colors.Card, BorderSizePixel = 0, BackgroundTransparency = 1})
                Create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = toast})
                local stroke = Create("UIStroke", {Color = col, Thickness = 1, Transparency = 1, Parent = toast})
                local bar = Create("Frame", {Parent = toast, Size = UDim2.new(0, 3, 1, -14), Position = UDim2.new(0, 6, 0, 7), BackgroundColor3 = col, BorderSizePixel = 0, BackgroundTransparency = 1})
                Create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = bar})
                local timer = Create("Frame", {Parent = toast, Size = UDim2.new(1, -20, 0, 2), Position = UDim2.new(0, 10, 1, -4), BackgroundColor3 = col, BorderSizePixel = 0, BackgroundTransparency = 1})
                local label = Create("TextLabel", {Parent = toast, Size = UDim2.new(1, -28, 1, -6), Position = UDim2.new(0, 18, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = Config.Colors.Text, TextTransparency = 1, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium})
                local function fade(to)
                    Tween(toast, 0.25, {BackgroundTransparency = to})
                    Tween(stroke, 0.25, {Transparency = to == 0 and 0.4 or 1})
                    Tween(bar, 0.25, {BackgroundTransparency = to})
                    Tween(timer, 0.25, {BackgroundTransparency = to == 0 and 0.4 or 1})
                    Tween(label, 0.25, {TextTransparency = to})
                end
                fade(0)
                Tween(timer, life, {Size = UDim2.new(0, 0, 0, 2)})
                task.delay(life, function()
                    if not toast.Parent then return end
                    fade(1)
                    task.wait(0.3)
                    toast:Destroy()
                end)
            end)
            if not okT then pcall(oldNotify, text) end
        end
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
    Features:ToggleWalkSpeed(false)
    Features:ToggleJumpPower(false)
    Features:ToggleFling(false)
    pcall(StopLockOn) pcall(StopLockEsp) pcall(StopTeamScan) pcall(StopVisuals) pcall(StopDodge) pcall(StopInvis)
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
