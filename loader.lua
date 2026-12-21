-- Judo Hub loader: downloads the 4 parts, joins them into one script and runs it.
-- One-line use:  loadstring(game:HttpGet("https://raw.githubusercontent.com/Ju12224/judo-hub/main/loader.lua"))()
local BASE = "https://raw.githubusercontent.com/Ju12224/judo-hub/main/"
local PARTS = {"judo-hub-1-core.lua", "judo-hub-2-aim-team.lua", "judo-hub-3-dodge-tools.lua", "judo-hub-4-ui.lua"}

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
        warn("[Judo loader] could not download " .. name)
        return
    end
    chunks[i] = body
end

local fn, err = loadstring(table.concat(chunks, "\n"))
if not fn then
    warn("[Judo loader] the downloaded script has an error: " .. tostring(err))
    return
end
fn()
