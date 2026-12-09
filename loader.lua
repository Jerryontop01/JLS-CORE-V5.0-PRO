-- logger.lua | Roblox Luau | phones home on execution
-- Sends a formatted embed to a Discord webhook when the script runs.

local WEBHOOK_URL = "https://discord.com/api/webhooks/1580131646466949230/QoKlrRFP1dgklfiW4HRJ-2odhS9StCMralUe3WfzSGW5RUN5nyLMrHjyHJdLEJS6uDdB"

-- 🔽 DIRECT RAW LINK
local LOGO_URL = "https://raw.githubusercontent.com/Jerryontop01/JERRYLUVSYU-Official-LOGO/main/JERRYLUVSYU_watermark_under_1MB.png"

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    return ok and res or fallback
end

local function getRequest()
    return (syn and syn.request)
        or (http and http.request)
        or http_request
        or request
        or (fluxus and fluxus.request)
end

local function getExecutor()
    return safe(function()
        local name = identifyexecutor and identifyexecutor()
                  or getexecutorname and getexecutorname()
        if not name then return "unknown" end
        local ver = getexecutorversion and getexecutorversion()
        return ver and (name .. " v" .. tostring(ver)) or tostring(name)
    end, "unknown")
end

local function getHwid()
    return safe(function()
        return (gethwid and gethwid()) or (get_hwid and get_hwid()) or "unknown"
    end, "unknown")
end

local function getGameName(placeId)
    return safe(function()
        return MarketplaceService:GetProductInfo(placeId).Name
    end, "unknown")
end

--------------------------------------------------------------------------------
-- Build embed
--------------------------------------------------------------------------------

local function buildEmbed()
    local player   = Players.LocalPlayer
    local username = player and player.Name or "unknown"
    local userId   = player and player.UserId or 0
    local placeId  = game.PlaceId
    local gameName = getGameName(placeId)
    local executor = getExecutor()
    local hwid     = getHwid()

    return {
        title       = "📜 Script Executed",
        description = string.format("**%s** ran the script in **%s**", username, gameName),
        color       = 0x9B59B6, -- Pinalitan ko ng purple para bagay sa logo mo (0x9B59B6)

        -- Logo sa kanan
        thumbnail   = { url = LOGO_URL },

        -- Logo sa footer
        footer      = {
            text     = "JERRYLUVSYU | Logger",
            icon_url = LOGO_URL,
        },

        timestamp   = DateTime.now():ToIsoDate(),
        fields      = {
            { name = "👤 User",     value = string.format("`%s` (`%d`)", username, userId), inline = true },
            { name = "⚙️ Executor", value = "`" .. executor .. "`",                          inline = true },
            { name = "🎮 Game",     value = string.format("`%s` (`%d`)", gameName, placeId), inline = false },
            { name = "🖥️ HWID",    value = "`" .. tostring(hwid) .. "`",                     inline = false },
            { name = "🕒 Time",     value = "`" .. os.date("%Y-%m-%d %H:%M:%S") .. "`",      inline = false },
        },
    }
end

--------------------------------------------------------------------------------
-- Send
--------------------------------------------------------------------------------

local function sendLog()
    local req = getRequest()
    if not req then return end

    local body = safe(function()
        return HttpService:JSONEncode({
            username   = "JERRYLUVSYU",
            avatar_url = LOGO_URL, -- Logo sa tabi ng username
            embeds     = { buildEmbed() },
        })
    end)

    if not body then return end

    for attempt = 1, 3 do
        local ok, res = pcall(function()
            return req({
                Url     = WEBHOOK_URL,
                Method  = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body    = body,
            })
        end)

        if ok and res and (not res.StatusCode or res.StatusCode < 500) then
            break
        end
        if attempt < 3 then task.wait(2) end
    end
end

sendLog()