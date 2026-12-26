local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
    .. ";" .. fs.combine(ROOT, "?/init.lua")

-- Stamped by tools/build_release_manifest.js. A program running beside a
-- config.lua from a different release means a partial install.
local PROGRAM_VERSION = "18.4.1"
local config = require("config")
local util = require("lib.util")
local net = require("lib.net")
local ui = require("lib.ui")

local target = term.current()
local client = net.client(config)
local sessionToken
local organizer
local running = true
local deviceFile = fs.combine(ROOT, "event_kiosk_device.dat")
local device = util.loadTable(deviceFile, { last_name = "" })
-- 12.0: this kiosk's main colour, orange unless its organizer chose one.
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end

-- 12.0: the bar every page ends with. A kiosk has no home screen to go
-- back to, so it is only its three tabs.
local function tabBar(scene, spec)
    ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
end

local function money(value)
    return util.money(value, config.currency)
end

local function request(action, payload, silent)
    payload = payload or {}
    if sessionToken and not payload.session_token then
        payload.session_token = sessionToken
    end
    local result, err, code = client:request(action, payload)
    if not result and not silent then ui.networkError(target, err) end
    if code == "SESSION_EXPIRED" then sessionToken, organizer = nil, nil end
    return result, err, code
end

local function login()
    local result
    local filled = ui.form(target, { title = "Organizer sign in", hint = "Your Foxy Account",
        submit = "Sign in", fields = {
            { id = "name", label = "Name", mode = "text", maxLength = 20,
                value = device.last_name },
            { id = "pin", label = "PIN", kind = "integer", mask = true, minLength = 4,
                maxLength = 4 },
        }, start = device.last_name and device.last_name ~= "" and "pin" or nil,
        check = function(values)
            local why
            result, why = client:request("LOGIN", { name = values.name, pin = values.pin })
            return not result and (why or "The Bank is not answering") or nil
        end })
    if not filled or not result then return false end
    sessionToken = result.session_token
    organizer = result.account
    device.last_name = organizer.name
    util.saveTable(deviceFile, device)
    ui.message(target, "success", "Welcome", organizer.name, 0.8)
    -- Setting up a new kiosk: its colour, once.
    if type(ui.hasMainColor) == "function" and not ui.hasMainColor(ROOT) then
        ui.pickMainColor(target, ROOT, "Kiosk colour")
    end
    return true
end

local function loginScreen()
    while running and not sessionToken do
        local scene = ui.callout(target, { color = ui.theme.accent, big = "Events",
            kicker = "Event Kiosk", title = "Create. Sell. Admit.",
            body = "One terminal for the whole venue.",
            yes = { "login", "Organizer sign in", ui.theme.accent }, no = { "exit", "Close" } })
        local action = scene:wait({ tickRate = 5 })
        if action == "login" then login()
        elseif action == "exit" or action == "__terminate" then running = false end
    end
end

local function addTicketType(event)
    local added
    ui.form(target, { title = "New ticket type", hint = event.title, submit = "Add", fields = {
        { id = "name", label = "Name", mode = "text", maxLength = 28,
            placeholder = "VIP Backstage" },
        { id = "description", label = "What it gets you", mode = "text", maxLength = 60,
            optional = true, placeholder = "Front row and a free drink" },
        { id = "price", label = "Price", kind = "number", maxLength = 12 },
        { id = "quantity", label = "How many there are", kind = "integer", maxLength = 6 },
    }, check = function(values)
        local why
        added, why = request("ADD_TICKET_TYPE", { event_id = event.event_id, name = values.name,
            description = values.description or "", price = tonumber(values.price),
            quantity = tonumber(values.quantity) }, true)
        return not added and (why or "The Bank is not answering") or nil
    end })
    if added then
        ui.message(target, "success", "Ticket type added", event.title, 0.9)
    end
    return added ~= nil
end

-- A day and a time of day, two fields of a form; `when` says if they show.
local function moment(id, what, day, time, when)
    return { id = id .. "_day", label = what .. ", day (today is " .. util.ingameDay() .. ")",
        kind = "integer", maxLength = 8, value = day and tostring(day) or nil, when = when },
        { id = id .. "_time", label = what .. ", time", mode = "text", maxLength = 5,
            placeholder = "18:30", value = time, when = when }
end

-- Every time in a form written the way the Bank wants it. Nil if they are
-- all good, or what is wrong and where.
local function badTime(values)
    for id, value in pairs(values) do
        if tostring(id):match("_time$") and value then
            local time = util.clockTime(value)
            if not time then return "A time looks like 18:30", id end
            values[id] = time
        end
    end
end

local function later(values) return values.release == "later" end

local function createEvent()
    local made
    local eventDay, eventTime = moment("event", "The event")
    local releaseDay, releaseTime = moment("release", "The sale opens", nil, nil, later)
    ui.form(target, { title = "New event", hint = organizer.name, submit = "Create", fields = {
        { id = "title", label = "Name", mode = "text", maxLength = 40, placeholder = "Fox Fest" },
        { id = "description", label = "What should guests know?", mode = "text", maxLength = 100,
            lines = 2 },
        { id = "location", label = "Where", mode = "text", maxLength = 50,
            placeholder = "The town square" },
        eventDay, eventTime,
        -- FoxyOS 13: when the tickets go on sale, and how many each.
        { id = "release", label = "Tickets go on sale", kind = "choice", value = "now",
            options = { { id = "now", label = "Now" }, { id = "later", label = "Later" } } },
        releaseDay, releaseTime,
        { id = "limit", label = "Tickets for one person, 1-10", kind = "integer", maxLength = 2,
            value = tostring(config.max_ticket_quantity or 5) },
    }, check = function(values)
        local wrong, field = badTime(values)
        if wrong then return wrong, field end
        local why
        made, why = request("CREATE_EVENT", { title = values.title,
            description = values.description, location = values.location,
            event_day = tonumber(values.event_day), event_time = values.event_time,
            release_day = later(values) and tonumber(values.release_day) or nil,
            release_time = later(values) and values.release_time or nil,
            limit = tonumber(values.limit) }, true)
        return not made and (why or "The Bank is not answering") or nil
    end })
    if not made then return nil end
    ui.message(target, "success", "Event created", "Now a ticket for it", 0.9)
    addTicketType(made.event)
    return made.event
end

-- FoxyOS 13: when tickets go on sale, how many each, the presale, and
-- FoxyCloud+ first -- all of it one form since FoxyOS 19.
local function saleScreen(event)
    local function presale(values) return later(values) and values.presale end
    local function plus(values) return later(values) and values.plus end
    local opens, opensAt = moment("release", "The sale opens", event.release_day,
        event.release_time, later)
    local early, earlyAt = moment("presale", "The presale opens", event.presale_day,
        event.presale_time, presale)
    local first, firstAt = moment("plus", "FoxyCloud+ opens", event.plus_day, event.plus_time, plus)
    local saved
    ui.form(target, { title = "Sale", hint = event.title, submit = "Save", fields = {
        { id = "limit", label = "Tickets for one person, 1-10", kind = "integer", maxLength = 2,
            value = tostring(event.limit or 5) },
        { id = "release", label = "Tickets go on sale", kind = "choice",
            value = event.release_day and "later" or "now",
            options = { { id = "now", label = "Now" }, { id = "later", label = "At a time" } } },
        opens, opensAt,
        { id = "presale", label = "Presale, for who you invite", kind = "switch",
            value = event.presale_day ~= nil, when = later },
        early, earlyAt,
        -- FoxyOS 17: FoxyCloud+ members first, before the presale -- or
        -- before the sale when there is none.
        { id = "plus", label = "FoxyCloud+ members first", kind = "switch",
            value = event.plus_day ~= nil, when = later },
        first, firstAt,
    }, check = function(values)
        local wrong, field = badTime(values)
        if wrong then return wrong, field end
        local changes = { event_id = event.event_id, limit = tonumber(values.limit) }
        if later(values) then
            changes.release_day, changes.release_time = tonumber(values.release_day),
                values.release_time
        elseif event.release_day then
            changes.release_day, changes.release_time = util.ingameDay(), util.formatClock()
        end
        if presale(values) then
            changes.presale_day, changes.presale_time = tonumber(values.presale_day),
                values.presale_time
        elseif event.presale_day then
            changes.presale = false
        end
        if plus(values) then
            changes.plus_day, changes.plus_time = tonumber(values.plus_day), values.plus_time
        elseif event.plus_day then
            changes.plus = false
        end
        local why
        saved, why = request("EVENT_SALE", changes, true)
        return not saved and (why or "The Bank is not answering") or nil
    end })
    if saved then ui.message(target, "success", "Sale updated", event.title, 0.9) end
    return saved ~= nil
end

-- The presale and who is invited. Invites go out as FoxMail from the
-- organizer's own address; a tap on a name takes the invite back.
local function presaleScreen(event)
    if not event.presale_day then
        ui.message(target, "warning", "No presale yet", "Turn it on under Sale", 1.8)
        return
    end
    local listed = request("EVENT_INVITES", { event_id = event.event_id }, true)
    local invites, seen = listed and listed.invites or {}, { offset = 0 }
    while running and sessionToken do
        local _, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Invited", #invites .. " for the presale, day " .. event.presale_day
            .. " " .. event.presale_time, util.formatClock())
        local scene = ui.scene(target)
        scene:action("add", "Invite")
        if #invites == 0 then
            ui.empty(target, 5, height - 1, "Nobody invited yet",
                "They get a FoxMail, and may buy before everybody else.")
        end
        scene:list({ items = invites, top = 5, bottom = height - 1, pitch = 3, gap = 1,
            state = seen, draw = function(invite, index, y, room)
                scene:row("invite:" .. index, 2, y, room - 2, { avatar = invite.name,
                    title = invite.name, detail = invite.address
                        or "No FoxMail, told on their Pocket", right = "\215" })
            end })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
        if action == "add" then
            local sent
            ui.form(target, { title = "Invite", hint = event.title, submit = "Send", fields = {
                { id = "who", label = "Their name or FoxMail address", mode = "text",
                    maxLength = 32, minLength = 2, placeholder = "kit.wolf@foxy.com" } },
                check = function(values)
                    local why
                    sent, why = request("EVENT_INVITE", { event_id = event.event_id,
                        who = values.who }, true)
                    return not sent and (why or "The Bank is not answering") or nil
                end })
            if sent then
                invites = sent.invites
                ui.message(target, "success", sent.invite.mailed and "Invite mailed"
                    or "Invited", sent.invite.name, 1)
            end
        else
            local invite = invites[tonumber(action and action:match("^invite:(%d+)$")) or 0]
            if invite and ui.confirm(target, "Take back invite",
                invite.name .. " loses their presale place", "Take back", "Keep") then
                local result, err = request("EVENT_UNINVITE", { event_id = event.event_id,
                    account_id = invite.account_id }, true)
                if result then invites = result.invites
                else ui.message(target, "error", "Not changed", err, 1.4) end
            end
        end
    end
end

local function saleLine(event)
    local phase = event.phase or "general"
    if phase == "general" then return "On sale", ui.theme.success end
    if phase == "presale" then return "Presale open", ui.theme.success end
    if phase == "plus" then return "Open for FoxyCloud+", colors.yellow end
    local line = "On sale day " .. tostring(event.release_day) .. " " .. tostring(event.release_time)
    if event.presale_day then
        line = line .. ", presale day " .. event.presale_day .. " " .. event.presale_time
    end
    if event.plus_day then
        line = line .. ", FoxyCloud+ day " .. event.plus_day .. " " .. tostring(event.plus_time)
    end
    return line, colors.yellow
end

local function analyticsScreen(event)
    local ticks, seen = 0, { offset = 0 }
    while running and sessionToken do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, event.title, "Starts in "
            .. util.eventCountdown(event.event_day, event.event_time), util.formatClock())
        local scene = ui.scene(target)
        scene:action("add", "+ Ticket")
        local sold, capacity, revenue = 0, 0, 0
        for _, ticketType in ipairs(event.ticket_types or {}) do
            sold = sold + ticketType.sold_quantity
            capacity = capacity + ticketType.total_quantity
            revenue = revenue + ticketType.sold_quantity * ticketType.price
        end
        local amount = ui.amount(revenue, config.currency)
        ui.big(target, 2, 5, amount, ui.theme.success)
        local x = 4 + ui.bigWidth(amount)
        if width - x >= 10 then
            ui.text(target, x, 5, sold .. " of " .. capacity .. " sold", ui.theme.ink)
            ui.progress(target, x, 6, width - x, sold, math.max(1, capacity),
                ui.theme.success, ui.theme.panel)
        end
        -- FoxyOS 13: where the sale stands, and the queue.
        local line, color = saleLine(event)
        ui.text(target, 2, 8, ui.truncate(line, width - 2), color)
        ui.text(target, 2, 9, ui.truncate((event.waiting or 0) .. " in line, "
            .. (event.shopping or 0) .. " choosing, " .. (event.limit or "?") .. " each",
            width - 2), ui.theme.muted)
        local types = event.ticket_types or {}
        if #types == 0 then
            ui.empty(target, 11, height - 3, "No tickets yet", "Add one, and people can buy it.")
        end
        scene:list({ items = types, top = 11, bottom = height - 3, pitch = 2, gap = 1,
            state = seen, draw = function(ticketType, _, y, room)
                local gone = ticketType.sold_quantity >= ticketType.total_quantity
                scene:row(nil, 2, y, room - 2, { slim = true, title = ticketType.name,
                    mark = gone and ui.theme.danger or ui.theme.accent,
                    right = (gone and "Sold out, " or "") .. ticketType.sold_quantity .. " of "
                        .. ticketType.total_quantity .. (width >= 40 and "  "
                            .. money(ticketType.price) or "") })
            end })
        local half = math.floor((width - 3) / 2)
        scene:button("sale", 2, height - 1, half, 2, "Sale", { background = ui.theme.panel })
        scene:button("presale", 3 + half, height - 1, width - 3 - half, 2, "Invited"
            .. ((event.invited_count or 0) > 0 and ("  " .. event.invited_count) or ""),
            { background = ui.theme.panel })
        scene:button("back", 1, height, 1, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 0.5 })
        if action == "back" or action == "__terminate" then return end
        local changed = action ~= "__tick"
        if action == "add" then
            addTicketType(event)
        elseif action == "sale" then
            saleScreen(event)
        elseif action == "presale" then
            presaleScreen(event)
        else
            -- The queue moves on its own; a look every few seconds.
            ticks = ticks + 1
            changed = ticks % 10 == 0
        end
        if changed then
            local refreshed = request("MY_EVENTS", {}, true)
            for _, candidate in ipairs(refreshed and refreshed.events or {}) do
                if candidate.event_id == event.event_id then event = candidate end
            end
        end
    end
end

local function eventRow(event)
    local sold, capacity = 0, 0
    for _, ticketType in ipairs(event.ticket_types or {}) do
        sold, capacity = sold + ticketType.sold_quantity, capacity + ticketType.total_quantity
    end
    local open = event.status == "active"
    return { title = event.title, avatar = event.title,
        color = not open and colors.gray or nil,
        detail = open and ("In " .. util.eventCountdown(event.event_day, event.event_time))
            or "Over", right = capacity > 0 and (sold .. " of " .. capacity) or "No tickets" }
end

-- 12.0: the Events tab.
local function myEvents(spec)
    local result = request("MY_EVENTS")
    if not result then return "tab:home" end
    local events, seen = result.events, { offset = 0 }
    while running and sessionToken do
        ui.clear(target)
        ui.header(target, "My events", #events .. (#events == 1 and " event" or " events"),
            util.formatClock())
        local scene = ui.scene(target)
        local bottom = ui.contentBottom(target)
        scene:action("create", "Create")
        if #events == 0 then
            ui.empty(target, 5, bottom, "No events yet", "Create one, add tickets, and it is in"
                .. " everybody's Events app.")
        end
        scene:list({ items = events, top = 5, bottom = bottom, pitch = 3, gap = 1, state = seen,
            draw = function(event, _, y, room)
                scene:row("event:" .. event.event_id, 2, y, room - 2, eventRow(event))
            end })
        tabBar(scene, spec)
        local action = scene:wait({ tickRate = 5 })
        if action == "__terminate" then running = false return nil end
        if action and action:match("^tab:") then return action end
        if action == "__tick" then
            net.autoUpdate(config, "event", ROOT, client)
        else
            local id = action and action:match("^event:(.+)$")
            if action == "create" then
                local made = createEvent()
                id = made and made.event_id
                result = request("MY_EVENTS", {}, true) or result
                events = result.events
            end
            for _, event in ipairs(events) do
                if event.event_id == id then
                    ui.wipe(target, event.title)
                    analyticsScreen(event)
                    result = request("MY_EVENTS", {}, true) or result
                    events = result.events
                    break
                end
            end
        end
    end
    return nil
end

local function ticketResultScreen(result)
    local ticket, event, ticketType = result.ticket, result.event, result.ticket_type
    local scene = ui.callout(target, { color = result.valid and ui.theme.success
        or ui.theme.danger, big = result.valid and "Yes" or "No", kicker = event.title,
        title = result.holder, body = ticketType.name .. (ticket.used and (". Used on day "
            .. tostring(ticket.used_day) .. " at " .. tostring(ticket.used_time)) or ""),
        yes = result.valid and { "admit", "Let them in", ui.theme.success } or nil,
        no = { "cancel", "Back" } })
    local action = scene:wait()
    if action == "admit" then
        local used, err = request("MARK_TICKET_USED", {
            ticket_id = ticket.ticket_id,
        }, true)
        if used then
            ui.message(target, "success", "Guest admitted",
                result.holder .. " - " .. ticketType.name, 1.2)
        else ui.message(target, "error", "Could not admit", err, 1.1) end
    end
end

local function verifyTicket(code)
    local result, err = request("VERIFY_TICKET", { code = code }, true)
    if result then ticketResultScreen(result)
    else ui.message(target, "error", "Ticket rejected", err, 1.2) end
end

-- Proximity ticket scanning. Turn it on at the door and the Bank asks
-- whoever is nearest with a ticket for this event on their screen. Nobody
-- reads out an eight character code.
local function pickScanEvent()
    local result = request("MY_EVENTS")
    if not result then return nil end
    local open = {}
    for _, event in ipairs(result.events) do
        if event.status == "active" then open[#open + 1] = event end
    end
    if #open == 0 then
        ui.message(target, "info", "No open events",
            "Create an event first", 1.4)
        return nil
    end
    if #open == 1 then return open[1] end
    return (ui.choose(target, { title = "Scan", hint = "Which event is this door for?",
        items = open, row = eventRow }))
end

local function proximityScan()
    local event = pickScanEvent()
    if not event then return end
    local requestId, status, detail, frame = nil, "Starting", "", 0
    local admitted, count = {}, 0

    local function stop()
        if requestId then
            request("TICKET_SCAN_CANCEL", { request_id = requestId }, true)
            requestId = nil
        end
    end

    local function beginScan()
        local started, err = request("TICKET_SCAN", {
            event_id = event.event_id,
            position = net.locate(1),
        }, true)
        if not started then
            requestId, status, detail = nil, "Not scanning", err or "Try again"
            return
        end
        requestId = started.scan.request_id
        status = started.scan.status == "offered" and "Asking" or "Looking"
        detail = started.scan.target_name or "Nobody nearby yet"
    end

    beginScan()
    while running and sessionToken do
        local tint = status == "Come in" and ui.theme.success or status == "Refused"
            and ui.theme.danger or status == "Asking" and ui.theme.accent or colors.gray
        local scene = ui.callout(target, { color = tint, frame = frame, big = tostring(count),
            kicker = event.title .. ", let in so far", title = status, body = detail .. (#admitted > 0 and ("\nLast: "
                    .. table.concat(admitted, ", ", 1, math.min(3, #admitted))) or ""),
            no = { "stop", "Stop scanning" } })
        frame = frame + 1
        local action = scene:wait({ tickRate = 1 })
        if action == "stop" or action == "__terminate" then
            stop()
            return
        end
        if action == "__tick" then
            if not requestId then
                beginScan()
            else
                local polled = request("TICKET_SCAN_STATUS",
                    { request_id = requestId }, true)
                local scan = polled and polled.scan
                if not scan then
                    requestId = nil
                elseif scan.status == "accepted" then
                    status, detail, count = "Come in", scan.result or "Guest admitted", count + 1
                    table.insert(admitted, 1, scan.result or "Guest")
                    while #admitted > 6 do table.remove(admitted) end
                    requestId = nil
                elseif scan.status == "rejected" then
                    status, detail = "Refused", scan.result or "Ticket refused"
                    requestId = nil
                elseif scan.status == "nobody_nearby" then
                    status, detail = "Looking",
                        "Nobody nearby has a ticket up"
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

-- 12.0: three tabs -- Home, Events, Door -- with everything on one of them.
local function dashboard()
    local stats = request("EVENT_DASHBOARD")
    if not stats then return end
    local function homePage(spec)
        local ticks, seen = 0, { offset = 0 }
        while running and sessionToken do
            ui.clear(target)
            ui.header(target, "Event Kiosk", organizer.name, util.formatClock())
            local y = ui.stats(target, 5, {
                { "Open", stats.active_events, ui.theme.accent },
                { "Sold", stats.tickets_sold, colors.magenta },
                { "Earned", ui.amount(stats.revenue, config.currency), ui.theme.success } })
            local scene = ui.scene(target)
            local betaOn = util.betaJoined(ROOT)
            scene:list({ items = {
                { id = "create", title = "Create an event", mark = ui.theme.accent,
                    right = "\16" },
                { id = "color", title = "Main colour", mark = ui.theme.muted, right = "\16" },
                -- FoxyOS 15.1: Beta Updates.
                { id = "beta", title = "Beta Updates", mark = ui.theme.muted,
                    right = betaOn and "On" or "Off",
                    rightInk = betaOn and ui.theme.success or nil },
                { id = "logout", title = "Log out", mark = ui.theme.warning },
                { id = "exit", title = "Close the kiosk", mark = ui.theme.danger,
                    ink = ui.theme.danger } }, top = y, bottom = ui.contentBottom(target),
                pitch = 2, gap = 1, state = seen, draw = function(row, _, at, room)
                    row.slim = true
                    scene:row(row.id, 2, at, room - 2, row)
                end })
            tabBar(scene, spec)
            local action = scene:wait({ tickRate = 1 })
            ticks = ticks + 1
            -- The Bank is asked for fresh numbers every five seconds, or right
            -- after they changed.
            local refresh = false
            if action == "__terminate" then running = false return nil end
            if action and action:match("^tab:") then return action end
            if action == "__tick" then
                net.autoUpdate(config, "event", ROOT, client)
                refresh = ticks % 5 == 0
            elseif action == "create" then
                local made = createEvent()
                if made then analyticsScreen(made) end
                refresh = true
            elseif action == "color" then
                ui.pickMainColor(target, ROOT, "Kiosk colour")
            elseif action == "beta" then
                ui.betaUpdates(target, ROOT, { kind = "kiosk", version = config.version })
            elseif action == "logout" then
                if ui.confirm(target, "Log out", "End organizer session?", "Log out",
                    "Back") then
                    sessionToken, organizer = nil, nil
                    return nil
                end
            elseif action == "exit" then
                running = false
                return nil
            end
            if refresh and sessionToken then
                stats = request("EVENT_DASHBOARD", {}, true) or stats
            end
        end
    end
    -- FoxyOS 19: the code is typed on the page itself; the two other ways in
    -- are under it.
    local code = ui.field({ mode = "code", maxLength = 8, placeholder = "ABCD2345" })
    local function doorPage(spec)
        local seen = { offset = 0 }
        code.auto = true
        while running and sessionToken do
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "At the door", organizer.name, util.formatClock())
            local scene = ui.scene(target)
            ui.text(target, 2, 5, "The guest's entry code", ui.theme.accent)
            local check = math.max(9, math.floor(width / 4))
            scene:field("code", code, 2, 7, width - check - 3, 1, true)
            scene:button("verify", width - check, 7, check, 2, "Check",
                { background = ui.theme.accent, foreground = ui.theme.accentInk,
                  disabled = #code.value < 8 })
            scene:list({ items = {
                { id = "scan", title = "Scan who walks up", detail = "Asks the Pocket nearest to"
                    .. " the door", mark = colors.purple, right = "\16" },
                -- FoxyOS 12: somebody says their MyID Code at the door.
                { id = "myid", title = "MyID verifier", detail = "Who somebody really is",
                    mark = colors.lightBlue, right = "\16" } }, top = 10, bottom = bottom,
                pitch = 3, gap = 1, state = seen, draw = function(row, _, y, room)
                    scene:row(row.id, 2, y, room - 2, row)
                end })
            tabBar(scene, spec)
            local action = scene:wait({ tickRate = 1 })
            if action == "__terminate" then running = false return nil end
            if action and action:match("^tab:") then return action end
            if action == "verify" or action == "submit:code" then
                if #code.value == 8 then
                    local typed = code.value
                    code.value, code.cursor = "", 0
                    verifyTicket(typed)
                end
            elseif action == "scan" then
                ui.wipe(target)
                proximityScan()
            elseif action == "myid" then
                ui.myIdVerifier(target, function(typed)
                    return request("MYID_VERIFY", { code = typed }, true)
                end)
            elseif action == "__tick" then
                net.autoUpdate(config, "event", ROOT, client)
            end
        end
    end
    ui.runTabs({
        target = target, title = "Event Kiosk", subtitle = "Everything here",
        list = { { id = "home", label = "Home" }, { id = "events", label = "Events" },
            { id = "door", label = "Door" } },
        pages = { home = homePage, events = myEvents, door = doorPage },
        running = function() return running and sessionToken ~= nil end,
    })
end

ui.boot(target, "Event Kiosk", (ui.osLabel and ui.osLabel(config) or "FoxyOS"))
-- Check for a new release at every restart, straight from the public
-- manifest. The Bank Server no longer has to hold a copy for us.
net.autoUpdate(config, "event", ROOT, client,
    { force = true, programVersion = PROGRAM_VERSION })
if not client:discover() then
    ui.message(target, "error", "Bank offline", "Check the modem", 1.4)
end

while running do
    if not sessionToken then loginScreen() end
    if sessionToken then dashboard() end
end

ui.clear(target)
print("Event Kiosk closed.")
