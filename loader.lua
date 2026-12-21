-- Judo Hub loader: downloads the 4 parts, joins them into one script and runs it.
-- One-line use:  loadstring(game:HttpGet("https://raw.githubusercontent.com/Ju12224/judo-hub/main/loader.lua"))()
local BASE = "https://raw.githubusercontent.com/Ju12224/judo-hub/main/"
local PARTS = {"judo-hub-1-core.lua", "judo-hub-2-aim-team.lua", "judo-hub-3-dodge-tools.lua", "judo-hub-4-ui.lua"}

-- wait for the game and the local player: right after a teleport they can be missing for a moment
if not game:IsLoaded() then game.Loaded:Wait() end
repeat task.wait() until game:GetService("Players").LocalPlayer
local function tell(msg)
    warn("[Judo loader] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {Title = "Judo Hub", Text = msg, Duration = 8})
    end)
end

local genv = getgenv and getgenv() or _G
genv.JudoLoaderURL = BASE .. "loader.lua" -- the hub uses this to reload itself and to come back after a server hop

local bust = "?t=" .. tostring(os.time()) -- skip any cached copy
local chunks = {}
for i, name in ipairs(PARTS) do
    local body
    for attempt = 1, 3 do
        local ok, res = pcall(function() return game:HttpGet(BASE .. name .. bust) end)
        if ok and type(res) == "string" and #res > 100 then body = res break end
        task.wait(0.5)
    end
    if not body then
        tell("could not download " .. name .. " - check your connection")
        return
    end
    chunks[i] = body
end

local fn, err = loadstring(table.concat(chunks, "\n"))
if not fn then
    tell("the downloaded script has an error (see F9): " .. tostring(err):sub(1, 120))
    warn("[Judo loader] " .. tostring(err))
    return
end
local okRun, runErr = pcall(fn)
if not okRun then tell("the hub crashed while starting (see F9): " .. tostring(runErr):sub(1, 120)) warn("[Judo loader] " .. tostring(runErr)) end
