local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
    .. ";" .. fs.combine(ROOT, "?/init.lua")

-- Stamped by tools/build_release_manifest.js. A program running beside a
-- config.lua from a different release means a partial install.
local PROGRAM_VERSION = "19.0.0"
local config = require("config")
local util = require("lib.util")
local net = require("lib.net")
local ui = require("lib.ui")

local target = term.current()
local client = net.client(config)
local deviceFile = fs.combine(ROOT, "border_device.dat")
local device = util.loadTable(deviceFile, {})
local running = true
-- 12.0: the owner's main colour, orange unless they chose one.
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end

local function saveDevice()
    util.saveTable(deviceFile, device)
end

local function request(action, payload, silent)
    local result, err, code = client:request(action, payload or {})
    if not result and not silent then ui.networkError(target, err) end
    return result, err, code
end

local function controllerPayload()
    return {
        controller_id = device.controller_id,
        controller_token = device.controller_token,
    }
end

local function setupController()
    local login, overview
    local filled = ui.form(target, { title = "Set up the border", hint = "Whoever owns the country",
        submit = "Next", fields = {
            { id = "name", label = "Foxy Account", mode = "text", maxLength = 20, minLength = 2 },
            { id = "pin", label = "PIN", kind = "integer", mask = true, minLength = 4,
                maxLength = 4 },
        }, check = function(values)
            local why
            login, why = request("LOGIN", { name = values.name, pin = values.pin }, true)
            if not login then return why or "Check the account and PIN", "pin" end
            overview, why = request("CUSTOMS_OVERVIEW", { session_token = login.session_token },
                true)
            if not overview then return why or "The Bank is not answering" end
            if #overview.territories == 0 then
                return "No country yet: create one in MyID on a Pocket"
            end
        end })
    if not filled or not overview then return false end
    local territory = ui.choose(target, { title = "Which country?", hint = "This gate guards it",
        items = overview.territories, row = function(territory)
            return { title = territory.name, avatar = territory.name,
                detail = territory.citizen_count .. (territory.citizen_count == 1 and " citizen"
                    or " citizens"), right = "\16" }
        end })
    if not territory then return false end
    local registered, registerError = request("BORDER_REGISTER", {
        session_token = login.session_token,
        territory_id = territory.territory_id,
        label = "Border #" .. os.getComputerID(),
    }, true)
    if not registered then
        ui.message(target, "error", "Setup failed", registerError or "Try again", 1.2)
        return false
    end
    device = {
        controller_id = registered.controller_id,
        controller_token = registered.controller_token,
        territory_id = registered.territory_id,
        territory_name = registered.territory_name,
        label = registered.label,
    }
    saveDevice()
    ui.message(target, "success", "Border ready", registered.territory_name, 1.2)
    if type(ui.hasMainColor) == "function" and not ui.hasMainColor(ROOT) then
        ui.pickMainColor(target, ROOT, "Border colour")
    end
    return true
end

local function refreshStatus(silent)
    if not device.controller_id or not device.controller_token then return nil end
    local status, err, code = request("BORDER_STATUS", controllerPayload(), true)
    if status then
        device.territory_id = status.territory_id
        device.territory_name = status.territory_name
        device.label = status.label
        saveDevice()
        return status
    end
    if code == "BORDER_AUTH" or code == "BORDER_INACTIVE"
        or code == "TERRITORY_NOT_FOUND" then
        device = {}
        saveDevice()
    elseif not silent then
        ui.networkError(target, err)
    end
    return nil
end

local function authorizationLabel(kind)
    if kind == "citizenship" then return "Citizen" end
    if kind == "free_roam" then return "Free roam" end
    return "Temporary visa"
end

local function approvedScreen(result)
    local leaving = result.direction == "exit"
    local body
    if leaving then
        body = result.permanent and "Visit closed. The code rests a while before it works again."
            or "Visit closed. The temporary visa is used up."
    elseif result.permanent then
        body = "May stay for good."
    else
        body = "May stay " .. result.stay_days .. (result.stay_days == 1 and " day" or " days")
            .. ". Leave by day " .. result.due_day .. "."
    end
    -- One colour from across the road, and who it is.
    local function render(seconds)
        return ui.callout(target, { color = ui.theme.success, big = seconds and tostring(seconds)
            or (leaving and "Bye" or "Hello"), kicker = leaving and "Exit approved"
                or "Entry approved", title = result.traveler_name,
            body = authorizationLabel(result.authorization) .. ". " .. body,
            no = not seconds and { "done", "Done" } or nil })
    end

    local signalOk, signalError = pcall(function()
        redstone.setOutput("back", true)
        for remaining = 5, 1, -1 do
            render(remaining)
            sleep(1)
        end
    end)
    pcall(redstone.setOutput, "back", false)
    if not signalOk then
        ui.message(target, "warning",
            result.direction == "exit" and "Exit recorded" or "Entry recorded",
            "Back redstone failed: " .. tostring(signalError), 1.6)
    end

    -- And back to the gate by itself: the next traveller is waiting.
    local action = render():wait({ tickRate = 8 })
    return action
end

local function checkVisa(direction, code)
    local entering = direction == "enter"
    local payload = controllerPayload()
    payload.code = code
    payload.direction = direction
    local result, err = request("BORDER_CHECK", payload, true)
    if not result then
        pcall(redstone.setOutput, "back", false)
        ui.callout(target, { color = ui.theme.danger, big = "No",
            kicker = entering and "Entry denied" or "Exit denied",
            title = err or "Travel document was rejected",
            no = { "done", "Back" } }):wait({ tickRate = 8 })
        return
    end
    approvedScreen(result)
end

-- Proximity Visa. Left on, the gate keeps asking whoever is nearest with a
-- travel document on screen. Accepting runs the ordinary border check, so
-- entry rules are identical to typing the code in.
local function openGate(seconds)
    local ok, err = pcall(function()
        redstone.setOutput("back", true)
        sleep(seconds or 2)
    end)
    pcall(redstone.setOutput, "back", false)
    return ok, err
end

local function proximityVisaLoop()
    local requestId, status, detail, frame = nil, "Looking", "", 0
    local crossed, count = {}, 0

    local function stop()
        if requestId then
            local payload = controllerPayload()
            payload.request_id = requestId
            request("VISA_SCAN_CANCEL", payload, true)
            requestId = nil
        end
    end

    local function beginScan()
        local payload = controllerPayload()
        payload.position = net.locate(1)
        local started, err = request("VISA_SCAN", payload, true)
        if not started then
            requestId, status = nil, "Not scanning"
            detail = err or "No GPS fix at the gate"
            return
        end
        requestId = started.scan.request_id
        status = started.scan.status == "offered" and "Asking" or "Looking"
        detail = started.scan.target_name or "Nobody nearby with a visa up"
    end

    beginScan()
    while running and device.controller_id do
        local tint = status == "Come through" and ui.theme.success or status == "Refused"
            and ui.theme.danger or status == "Asking" and ui.theme.accent or colors.gray
        local scene = ui.callout(target, { color = tint, frame = frame, big = tostring(count),
            kicker = tostring(device.territory_name or "Country") .. ", through so far",
            title = status, body = detail .. (#crossed > 0 and ("\nLast: " .. table.concat(crossed,
                ", ", 1, math.min(3, #crossed))) or ""), no = { "stop", "Turn off" } })
        frame = frame + 1
        local action = scene:wait({ tickRate = 1 })
        if action == "stop" or action == "__terminate" then
            stop()
            return
        end
        if action == "__tick" then
            net.autoUpdate(config, "border", ROOT, client)
            if not requestId then
                beginScan()
            else
                local payload = controllerPayload()
                payload.request_id = requestId
                local polled = request("VISA_SCAN_STATUS", payload, true)
                local scan = polled and polled.scan
                if not scan then
                    requestId = nil
                elseif scan.status == "accepted" then
                    status, detail, count = "Come through", scan.result or "Traveller through",
                        count + 1
                    table.insert(crossed, 1, scan.result or "Traveller")
                    while #crossed > 6 do table.remove(crossed) end
                    requestId = nil
                    -- Two seconds of gate, as the PUMPE told them to expect.
                    openGate(2)
                elseif scan.status == "rejected" then
                    status, detail = "Refused", scan.result or "Document refused"
                    requestId = nil
                elseif scan.status == "nobody_nearby" then
                    status, detail = "Looking",
                        "Nobody nearby has a visa up"
                    requestId = nil
                else
                    status = "Asking"
                    detail = (scan.target_name or "Someone")
                        .. (scan.distance and ("  " .. scan.distance
                            .. " blocks") or "")
                end
            end
        end
    end
    stop()
end

local function ownerUnlock(reason)
    local pin = ui.pin(target, reason or "Owner PIN", true)
    if not pin then return false end
    local payload = controllerPayload()
    payload.pin = pin
    local result, err = request("BORDER_OWNER_PIN", payload, true)
    if result then return true end
    ui.message(target, "error", "Locked",
        err or "Owner PIN is incorrect", 1.2)
    return false
end

-- 12.0: three tabs -- Gate, Scan, Owner -- with everything on one of them.
-- Anything that changes the controller asks for the territory owner's PIN
-- first.
local function dashboard()
    local function bar(scene, spec)
        ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
    end
    -- Whatever a page does with a tap it does not own.
    local function passOn(action)
        if action == "__terminate" then
            if ownerUnlock("Owner PIN to close") then running = false end
            return "stay"
        end
        if action and action:match("^tab:") then return action end
        return nil
    end
    local function changeTerritory()
        if ownerUnlock("Owner PIN to change")
            and ui.confirm(target, "Change country",
            "Register this computer to a different country?", "Change", "Back") then
            device = {}
            saveDevice()
        end
    end
    local function pickColour()
        if ownerUnlock("Owner PIN") then ui.pickMainColor(target, ROOT, "Border colour") end
    end
    -- FoxyOS 15.1: Beta Updates, the owner's call like the colour.
    local function betaUpdates()
        if ownerUnlock("Owner PIN") then
            ui.betaUpdates(target, ROOT, { kind = "controller", version = config.version })
        end
    end
    local function close()
        if ownerUnlock("Owner PIN to close") then running = false end
    end

    -- FoxyOS 19: the code is typed on the page itself, then which way they
    -- are going. The scan is a switch away.
    local code = ui.field({ mode = "code", maxLength = 8, placeholder = "ABCD2345" })
    code.auto = true
    local function gatePage(spec)
        local ticks = 0
        while running and device.controller_id do
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, device.territory_name or "Country", "Border, day "
                .. util.ingameDay(), util.formatClock())
            local scene = ui.scene(target)
            ui.text(target, 2, 5, "Visa or citizenship code", ui.theme.accent)
            scene:field("code", code, 2, 7, width - 2, 1, true)
            local ready = #code.value == 8
            local half = math.floor((width - 3) / 2)
            local tall = math.max(2, math.min(3, bottom - 10))
            scene:button("enter", 2, 10, half, tall, "Come in", { background = ui.theme.success,
                foreground = colors.black, disabled = not ready })
            scene:button("exit", 3 + half, 10, width - 3 - half, tall, "Leave",
                { background = ui.theme.accent, foreground = ui.theme.accentInk,
                  disabled = not ready })
            if bottom >= 14 + tall - 2 then
                ui.wrappedText(target, 2, 11 + tall, "The traveller finds it in MyID on their"
                    .. " Pocket. Come in opens the gate for five seconds.", width - 2,
                    bottom - 10 - tall, ui.theme.muted)
            end
            bar(scene, spec)
            local action = scene:wait({ tickRate = 1 })
            local passed = passOn(action)
            if passed and passed ~= "stay" then return passed end
            if action == "__tick" or action == "__idle" then
                ticks = ticks + 1
                net.autoUpdate(config, "border", ROOT, client)
                -- The clock moves every second; the Bank is asked every five.
                if ticks % 5 == 0 then refreshStatus(true) end
            elseif (action == "enter" or action == "exit" or action == "submit:code") and ready then
                local typed = code.value
                code.value, code.cursor = "", 0
                checkVisa(action == "exit" and "exit" or "enter", typed)
            end
        end
    end

    local function scanPage(spec)
        while running and device.controller_id do
            local bottom = ui.contentBottom(target)
            local width = target.getSize()
            ui.clear(target)
            ui.header(target, "Scan", device.territory_name or "Country", util.formatClock())
            ui.empty(target, 4, bottom - 3, "Nobody types anything", "The gate asks whoever walks up"
                .. " with a visa or citizenship on their Pocket, and opens for two seconds when"
                .. " they say yes.")
            local scene = ui.scene(target)
            scene:button("proximity", 2, bottom - 2, width - 2, 2, "Turn on",
                { background = ui.theme.accent, foreground = ui.theme.accentInk })
            bar(scene, spec)
            local action = scene:wait({ tickRate = 2 })
            local passed = passOn(action)
            if passed and passed ~= "stay" then return passed end
            if action == "proximity" then
                ui.wipe(target, "Scan")
                proximityVisaLoop()
            elseif action == "__tick" then
                net.autoUpdate(config, "border", ROOT, client)
            end
        end
    end

    local function ownerPage(spec)
        local seen = { offset = 0 }
        while running and device.controller_id do
            local betaOn = util.betaJoined(ROOT)
            ui.clear(target)
            ui.header(target, "Owner", device.label or "Border", util.formatClock())
            local scene = ui.scene(target)
            scene:rows({
                { id = "setup", title = "Change country", detail = "Now "
                    .. tostring(device.territory_name) },
                { id = "color", title = "Main colour", detail = "How this gate looks" },
                { id = "beta", title = "Beta Updates", detail = "Get what is next first",
                    right = betaOn and "On" or "Off", mark = ui.theme.muted,
                    rightInk = betaOn and ui.theme.success or nil },
                { id = "stop", title = "Close", detail = "Stop guarding the border",
                    danger = true },
            }, { state = seen })
            bar(scene, spec)
            local action = scene:wait({ tickRate = 2 })
            local passed = passOn(action)
            if passed and passed ~= "stay" then return passed end
            if action == "setup" then
                changeTerritory()
            elseif action == "color" then
                pickColour()
            elseif action == "beta" then
                betaUpdates()
            elseif action == "stop" then
                close()
            end
        end
    end

    ui.runTabs({
        target = target, title = "Border", subtitle = "Everything here",
        list = { { id = "gate", label = "Gate" }, { id = "scan", label = "Scan" },
            { id = "owner", label = "Owner" } },
        pages = { gate = gatePage, scan = scanPage, owner = ownerPage },
        running = function() return running and device.controller_id ~= nil end,
    })
end

pcall(redstone.setOutput, "back", false)
ui.boot(target, "Border Controller", (ui.osLabel and ui.osLabel(config) or "FoxyOS"))
-- Check for a new release at every restart, straight from the public
-- manifest. The Bank Server no longer has to hold a copy for us.
net.autoUpdate(config, "border", ROOT, client,
    { force = true, programVersion = PROGRAM_VERSION })
client:discover()

while running do
    if not refreshStatus(true) then
        if not setupController() then
            local scene = ui.callout(target, { color = ui.theme.accent, big = "Border",
                kicker = "Border Controller", title = "Not set up yet",
                body = "The owner of a country signs in once, and this computer guards it.",
                yes = { "retry", "Set up", ui.theme.accent }, no = { "stop", "Close" } })
            local action = scene:wait({ tickRate = 2 })
            if action == "retry" then
                setupController()
            elseif action == "__tick" or action == "__idle" then
                net.autoUpdate(config, "border", ROOT, client)
            elseif action == "stop" or action == "__terminate" then
                running = false
            end
        end
    end
    if device.controller_id then dashboard() end
end

pcall(redstone.setOutput, "back", false)
ui.clear(target)
print("Border Controller closed safely.")
