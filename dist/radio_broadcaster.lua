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
local music = require("lib.music")

-- The Radio Broadcaster, FoxyOS 18.2: an Advanced Computer with a modem that
-- runs one company's radio station, on one frequency. The station itself is
-- the Music Server's -- that is where listeners hear it -- and this decides
-- everything about it: what plays next, the breaks, the ad breaks (which
-- earn the company 25 a listener), the giveaways (paid out of Company Money),
-- its name, colour and frequency.
--
-- A station is on no list. Listeners find it on the Radio app's dial, or hear
-- it advertised. Without Radio+ it plays what is queued here while this
-- computer is on, and static otherwise. Radio+ -- the company's, 100 every 15
-- days out of Company Money, started from the Station page -- keeps it going
-- round the clock on its own, advertises it on the State Radios, lets
-- listeners save it, and makes any .dfpwm dropped on this screen go straight
-- into the playlist (Quick Upload): played once, never kept.

local TEST_MODE = rawget(_G, "PUMPE_TEST_MODE")
local target = term.current()
local dataFile = fs.combine(ROOT, "radio_broadcaster.dat")
local device = util.loadTable(dataFile, {})
local running = true
local CLOUD = config.cloud_protocol or "PUMPE_CLOUD_V1"
local bank = net.client(config)
-- The Music Server, as the Bank names it, like a Music Player finds it.
local server = music.client(config, function()
    local where = bank:request("MUSIC_WHERE", {}, 4)
    if where and where.computer_id then
        device.music_server = where.computer_id
        return where.computer_id
    end
    return device.music_server
end)
local shared = { view = nil, online = false, at = 0, page = "air" }

local function save() util.saveTable(dataFile, device) end
local function say(kind, title, body, seconds)
    ui.message(target, kind, title, body or "", seconds or 1.4)
end

-- The station's own requests: its id and token, which are what it is.
local function ask(action, payload, timeout)
    payload = payload or {}
    payload.station_id, payload.station_token = device.station_id, device.station_token
    return server:request(action, payload, timeout or 5)
end

local function colorOf(name) return music.color(name or device.color) end

-- Block letters ----------------------------------------------------------------------------
-- Three by five, for the frequency on the On Air page and for RADIO.

local font = {
    R = { "###", "# #", "## ", "# #", "# #" }, D = { "## ", "# #", "# #", "# #", "## " },
    I = { "###", " # ", " # ", " # ", "###" }, O = { "###", "# #", "# #", "# #", "###" },
    ["0"] = { "###", "# #", "# #", "# #", "###" }, ["1"] = { " # ", "## ", " # ", " # ", "###" },
    ["2"] = { "###", "  #", "###", "#  ", "###" }, ["3"] = { "###", "  #", " ##", "  #", "###" },
    ["4"] = { "# #", "# #", "###", "  #", "  #" }, ["5"] = { "###", "#  ", "###", "  #", "###" },
    ["6"] = { "###", "#  ", "###", "# #", "###" }, ["7"] = { "###", "  #", " # ", " # ", " # " },
    ["8"] = { "###", "# #", "###", "# #", "###" }, ["9"] = { "###", "# #", "###", "  #", "###" },
    ["."] = { " ", " ", " ", " ", "#" },
}

function font.width(text, scale)
    local total = 0
    for index = 1, #text do
        total = total + #(font[text:sub(index, index)] or font["0"])[1] * scale + scale
    end
    return total - scale
end

function font.draw(t, x, y, text, color, scale)
    for index = 1, #text do
        local glyph = font[text:sub(index, index)] or font["0"]
        for row, line in ipairs(glyph) do
            for column = 1, #line do
                if line:sub(column, column) == "#" then
                    ui.fill(t, x + (column - 1) * scale, y + (row - 1) * scale, scale, scale, color)
                end
            end
        end
        x = x + #glyph[1] * scale + scale
    end
end

-- The start ------------------------------------------------------------------------------------
-- A radio tower in the station's colour sends out three rings; RADIO comes
-- up around it, the tower being its A; one last ring starts small and takes
-- the whole screen; and the colour goes, top to bottom.

local intro = { FRAME = 0.05 }

-- A screen cell is about half again as tall as it is wide: a ring is drawn
-- with that in mind, or it would be an egg.
function intro.ring(t, cx, cy, radius, color, filled)
    local width, height = t.getSize()
    for y = 1, height do
        local dy = (y - cy) * 1.5
        for x = 1, width do
            local distance = math.sqrt((x - cx) ^ 2 + dy * dy)
            if (filled and distance <= radius) or (not filled and math.abs(distance - radius) < 0.6) then
                ui.fill(t, x, y, 1, 1, color)
            end
        end
    end
end

-- The tower: an A of lattice, a bar across it, and a light on top.
function intro.tower(t, cx, top, height, lit)
    local half = math.max(2, math.floor(height * 0.45))
    for row = 0, height - 1 do
        local spread = math.floor(row * half / math.max(1, height - 1) + 0.5)
        ui.fill(t, cx - spread, top + row, 1, 1, colors.lightGray)
        ui.fill(t, cx + spread, top + row, 1, 1, colors.lightGray)
        if row == math.floor(height * 0.6) then
            ui.fill(t, cx - spread, top + row, spread * 2 + 1, 1, colors.lightGray)
        elseif row % 3 == 1 and spread >= 2 then
            ui.fill(t, cx, top + row, 1, 1, colors.gray)
        end
    end
    ui.fill(t, cx, top - 1, 1, 1, lit)
end

-- Where everything goes on this screen: RADIO at twice the size where it
-- fits, the tower as tall as the letters.
function intro.layout(t)
    local width, height = t.getSize()
    local scale = (width >= 46 and height >= 16) and 2 or 1
    local letterH = 5 * scale
    local towerW = math.floor(letterH * 0.45) * 2 + 1
    local total = font.width("R", scale) + scale + towerW + scale + font.width("DIO", scale)
    local x = math.max(1, math.floor((width - total) / 2) + 1)
    local top = math.max(2, math.floor((height - letterH) / 2) + 1)
    local towerX = x + font.width("R", scale) + scale + math.floor(towerW / 2)
    return { scale = scale, top = top, x = x, towerX = towerX, letterH = letterH,
        towerW = towerW, width = width, height = height }
end

function intro.frame(t, at, color, rings, letters)
    ui.fill(t, 1, 1, at.width, at.height, colors.black)
    for _, ring in ipairs(rings) do
        intro.ring(t, at.towerX, at.top - 1, ring, ring > at.width * 0.4 and colors.gray or color)
    end
    intro.tower(t, at.towerX, at.top, at.letterH, color)
    if letters >= 1 then font.draw(t, at.x, at.top, "R", colors.white, at.scale) end
    local after = at.towerX + math.floor(at.towerW / 2) + 1 + at.scale
    local word = ("DIO"):sub(1, math.max(0, letters - 1))
    if word ~= "" then font.draw(t, after, at.top, word, colors.white, at.scale) end
end

function intro.play(t, colorName)
    local color = colorOf(colorName)
    local at = intro.layout(t)
    -- Three rings, one after another.
    for step = 0, 26 do
        local rings = {}
        for ring = 0, 2 do
            local radius = (step - ring * 6) * 1.4
            if radius > 0 and radius < at.width * 0.6 then rings[#rings + 1] = radius end
        end
        intro.frame(t, at, color, rings, 0)
        sleep(intro.FRAME)
    end
    -- RADIO, a letter at a time, the tower already standing as its A.
    for letters = 1, 4 do
        intro.frame(t, at, color, {}, letters)
        sleep(intro.FRAME * 3)
    end
    sleep(0.4)
    -- One big ring: small, then everything.
    local most = math.sqrt(at.width ^ 2 + (at.height * 1.5) ^ 2) + 2
    for step = 1, 14 do
        intro.frame(t, at, color, {}, 4)
        intro.ring(t, at.towerX, at.top - 1, most * (step / 14) ^ 2, color, true)
        sleep(intro.FRAME)
    end
    ui.fill(t, 1, 1, at.width, at.height, color)
    sleep(0.15)
    -- The colour goes, top to bottom.
    for row = 1, at.height do
        ui.fill(t, 1, row, at.width, 1, ui.theme.background)
        sleep(0.025)
    end
end

-- Setting it up -------------------------------------------------------------------------------------

local setup = {}

-- The dial: tap along it, or step a tenth or a whole one at a time; whether
-- it is free is the Music Server's to say.
function setup.pickFrequency(current, mine)
    local frequency = current or 984
    while running do
        local width, height = target.getSize()
        local tuned = server:request("MUSIC_TUNE", { frequency = frequency }, 3)
        local holder = tuned and tuned.station
        local free = tuned and (not holder or holder.station_id == mine)
        ui.clear(target)
        ui.header(target, "Frequency", "Where listeners find you", util.formatClock())
        local tall = height >= 18 and 2 or 1
        ui.centerBig(target, 5, string.format("%d.%d", math.floor(frequency / 10),
            frequency % 10), colorOf(device.color), nil, tall)
        ui.center(target, 6 + 2 * tall, not tuned and "The Music Server is not answering"
            or free and "Free" or ("Taken by " .. holder.name), free and ui.theme.success
            or ui.theme.danger)
        local scene = ui.scene(target)
        ui.dial(scene, 2, height - 7, width - 2, frequency, colorOf(device.color))
        scene:button("pick", 2, height - 1, width - 2, 2, "Use this one", {
            background = ui.theme.success, foreground = ui.inkOn(ui.theme.success),
            disabled = not free })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return nil end
        if action == "pick" then return frequency end
        frequency = ui.dialed(action, frequency) or frequency
    end
end

-- The company's owner signs in; this computer keeps the station, not them.
-- `check(session)`, on a page of its own, may still say what is wrong.
function setup.signIn(name, check)
    if name then
        local pin = ui.pin(target, "PIN for " .. ui.truncate(name, 14), true)
        if not pin then return nil end
        local signed, err = bank:request("LOGIN", { name = name, pin = pin }, 6)
        if not signed then
            say("error", "Not signed in", err, 1.6)
            return nil
        end
        return signed.session_token, name
    end
    local session
    ui.form(target, { title = "Set up a station", hint = "Whoever owns the company",
        submit = "Next", fields = {
            { id = "name", label = "Foxy Account", mode = "text", maxLength = 20 },
            { id = "pin", label = "PIN", kind = "integer", mask = true, minLength = 4,
                maxLength = 4 },
        }, check = function(values)
            local signed, err = bank:request("LOGIN", { name = values.name, pin = values.pin }, 6)
            if not signed then return err or "The Bank is not answering" end
            local why = check and check(signed.session_token)
            if why then
                setup.signOut(signed.session_token)
                return why
            end
            session, name = signed.session_token, values.name
        end })
    if not session then return nil end
    return session, name
end

function setup.signOut(session)
    pcall(bank.request, bank, "LOGOUT", { session_token = session }, 2)
end

-- Its name, and its colour: the band on listeners' screens.
function setup.look(name, color)
    local options = {}
    for index, id in ipairs(music.COLORS) do
        options[index] = { id = id, label = id:sub(1, 1):upper() .. id:sub(2) }
    end
    return ui.form(target, { title = "The station", hint = "What listeners see",
        submit = "Next", fields = {
            { id = "name", label = "Name", mode = "text", maxLength = 20, minLength = 2,
                value = name },
            { id = "color", label = "Colour", kind = "choice", options = options, value = color },
        } })
end

function setup.run()
    local action = ui.callout(target, { big = "Radio", kicker = "Radio Broadcaster",
        title = "A station of your own", body = "For one of your companies, on a frequency of"
            .. " its own. Listeners find it on the Radio app's dial.",
        yes = { "start", "Set it up" } }):wait()
    if action == "__terminate" then running = false return end
    if action ~= "start" then return end
    local owned
    local session, name = setup.signIn(nil, function(token)
        local err
        owned, err = server:request("STATION_COMPANIES", { session_token = token }, 6)
        if not owned then return err or "The Music Server is not answering" end
        if #owned.companies == 0 then return "Start a company in the Company app first" end
    end)
    if not session then return end
    local company = #owned.companies == 1 and owned.companies[1]
        or ui.choose(target, { title = "Which company?", hint = "The station is its",
            items = owned.companies, row = function(entry)
                return { title = entry.name, avatar = entry.name,
                    right = entry.radio_plus and "Radio+ \16" or "\16" }
            end })
    if not company then
        setup.signOut(session)
        return
    end
    local values = setup.look(company.name, "orange")
    local stationName, color = values and values.name, values and values.color
    device.color = color
    local frequency = color and setup.pickFrequency(984)
    if not frequency then
        setup.signOut(session)
        return
    end
    local made, madeError = server:request("STATION_REGISTER", { session_token = session,
        company_id = company.company_id, name = stationName, color = color,
        frequency = frequency }, 6)
    setup.signOut(session)
    if not made then
        say("error", "Not set up", madeError, 2.4)
        return
    end
    device = { station_id = made.station_id, station_token = made.station_token,
        company_id = company.company_id, company_name = company.name, owner_name = name,
        color = color, music_server = device.music_server }
    save()
    shared.view = made.station
    intro.play(target, color)
end

-- Keeping in touch ------------------------------------------------------------------------------------
-- Asked every few seconds: what is on, what is queued. It is also what keeps
-- a station without Radio+ on the air.

function shared.refresh()
    local answer, err, code = ask("STATION_VIEW", {}, 4)
    if answer then
        shared.view, shared.online, shared.at = answer.station, true, util.nowMs()
        device.color = answer.station.color
    else
        shared.online = false
        if code == "STATION_AUTH" then
            device = { music_server = device.music_server }
            save()
            shared.view = nil
        end
    end
    return answer, err, code
end

function shared.edit(op, extra)
    local payload = extra or {}
    payload.op = op
    local answer, err = ask("STATION_EDIT", payload, 5)
    if answer then
        shared.view, shared.at = answer.station, util.nowMs()
        return true
    end
    say("error", "Not done", err, 1.6)
    return false
end

-- The pages ------------------------------------------------------------------------------------------

local pages = { library = { kind = "song", field = ui.field({ maxLength = 20, mode = "text",
    placeholder = "Search the library" }), mode = "playlist", picked = {},
    list = { offset = 0 } }, queue = { offset = 0 }, settings = { offset = 0 } }
pages.library.field.auto = true
local TYPES = { song = { "Song", colors.orange }, ["break"] = { "Break", colors.lightBlue },
    ads = { "Ads", colors.yellow }, giveaway = { "Giveaway", colors.lime },
    clip = { "Upload", colors.pink } }
pages.TABS = { { id = "air", label = "On air" }, { id = "list", label = "Playlist" },
    { id = "add", label = "Add" }, { id = "station", label = "Station" } }
pages.KINDS = { { id = "song", label = "Songs" }, { id = "host", label = "Breaks" },
    { id = "ad", label = "Ads" }, { id = "giveaway", label = "Giveaways" } }

-- The name and the frequency along the top, the tabs along the bottom.
function pages.frame(scene)
    local view = shared.view or {}
    ui.header(target, view.name or "Radio", (view.label or "") .. (device.company_name
        and (", " .. device.company_name) or ""), util.formatClock())
    ui.tabBar(scene, target, pages.TABS, shared.page, colorOf(view.color), { home = false })
end

function pages.air(scene)
    local width = target.getSize()
    local bottom = ui.contentBottom(target)
    local view = shared.view
    if not view then
        ui.empty(target, 5, bottom, shared.online and "One moment"
            or "Looking for the Music Server")
        return
    end
    local tint, now = colorOf(view.color), view.now
    local scale = width >= 40 and bottom >= 16 and 2 or 1
    ui.cover(target, 2, 5, now and now.cover or view.cover, scale)
    local x = 2 + ui.COVER_WIDTH * scale + 2
    local room = width - x
    local good = view.on_air and not view.static
    local said = not view.on_air and "Off the air" or view.static and "Static" or "On air"
    local color = good and ui.theme.success or ui.theme.warning
    ui.box(target, x, 5, #said + 2, 2, color, { lip = ui.lipOf(color) })
    ui.text(target, x + 1, 5, said, ui.inkOn(color), color)
    local heard = view.listeners .. " listening"
    if #said + #heard + 4 <= room then
        ui.text(target, width - #heard, 5, heard, ui.theme.muted)
    end
    local line = 8
    if now then
        if now.label then
            ui.text(target, x, line - 1, ui.truncate(now.label, room), colors.yellow)
        end
        ui.text(target, x, line, ui.truncate(now.title, room), ui.theme.ink)
        ui.text(target, x, line + 1, ui.truncate(now.artist or "", room), ui.theme.muted)
    else
        ui.wrappedText(target, x, line, view.on_air and "Queue something, or listeners hear static."
            or "Switch this computer on to be on the air, or get Radio+.", room, 2,
            ui.theme.muted)
    end
    local plus = (view.plus and "Radio+" or "") .. (view.featured and (view.plus
        and ", featured today" or "Featured today") or "")
    local note, ink = plus, tint
    if view.giveaway then
        note, ink = "Giveaway! Call " .. tostring(view.giveaway.number) .. ", "
            .. music.clock(view.giveaway.closes_in_ms), colors.yellow
    elseif view.winner and view.winner.name then
        note, ink = view.winner.name .. " won " .. util.money(view.winner.prize or 0,
            config.currency), ui.theme.success
    elseif view.last_ad then
        note, ink = "Last ads " .. util.money(view.last_ad.paid or 0, config.currency)
            .. (view.last_ad.too_soon and ", too soon" or ""), ui.theme.muted
    end
    local under = 6 + ui.COVER_HEIGHT * scale
    ui.text(target, x, 11, ui.truncate(note, room), ink)
    if now then
        local at = math.min(now.length_ms, math.max(0, (now.position_ms or 0)
            + (util.nowMs() - shared.at)))
        local total = music.clock(now.length_ms)
        ui.text(target, 2, under, music.clock(at), ui.theme.muted)
        ui.progress(target, 8, under, width - 14, at, now.length_ms, tint, ui.theme.panel)
        ui.text(target, width - #total, under, total, ui.theme.muted)
    end
    local nextUp = view.playlist[1]
    ui.text(target, x, 12, ui.truncate(nextUp and ("Next: " .. nextUp.title)
        or (view.plus and "Next: what Radio+ picks" or "Next: nothing queued"), room),
        ui.theme.muted)
    local third = math.floor((width - 4) / 3)
    scene:button("skip", 2, bottom - 1, third, 2, "Skip", { disabled = not now })
    scene:button("loop", 3 + third, bottom - 1, third, 2, "Loop " .. (view.loop and "on"
        or "off"), { background = view.loop and tint or ui.theme.panel,
            foreground = view.loop and ui.inkOn(tint) or nil })
    scene:button("tab:add", 4 + third * 2, bottom - 1, width - 4 - third * 2, 2, "Add",
        { background = ui.theme.success, foreground = ui.inkOn(ui.theme.success) })
end

-- What is queued, in order. Beside each: play it next, up, down, away.
function pages.list(scene)
    local bottom = ui.contentBottom(target)
    local view = shared.view or { playlist = {} }
    if #view.playlist == 0 then
        ui.empty(target, 5, bottom, "Nothing queued", "Add songs, breaks, ads and giveaways"
            .. (view.plus and ", or drop a .dfpwm file on this screen. Radio+ plays on by itself"
                .. " when this runs out." or ". With Radio+ the station plays on by itself when"
                .. " this runs out."))
        return
    end
    scene:action("clear", "Clear", { background = ui.theme.panel, foreground = ui.theme.danger })
    scene:list({ items = view.playlist, top = 5, bottom = bottom, pitch = 3, gap = 1,
        state = pages.queue, draw = function(entry, index, y, room)
            local kind = TYPES[entry.type] or { "?", ui.theme.muted }
            ui.fill(target, 2, y, 1, 2, kind[2])
            ui.text(target, 4, y, ui.truncate(entry.title, room - 20), ui.theme.ink)
            ui.text(target, 4, y + 1, ui.truncate((index == 1 and "Next, " or "") .. kind[1]
                .. (entry.prize and (", " .. util.money(entry.prize, config.currency)) or ""),
                room - 20), ui.theme.muted)
            for at, icon in ipairs({ { "next", "\16", ui.theme.success }, { "up", "\24" },
                { "down", "\25" }, { "remove", "\215", ui.theme.danger } }) do
                scene:button(icon[1] .. ":" .. entry.entry_id, room - 19 + at * 4, y, 3, 2,
                    icon[2], { foreground = icon[3], flash = false })
            end
        end })
end

-- The Music Library, by kind, to add from -- or, with Radio+, to choose what
-- the station picks from by itself.
function pages.add(scene)
    local width = target.getSize()
    local bottom = ui.contentBottom(target)
    local state, view = pages.library, shared.view or {}
    local picks = view.plus and state.mode == "pool" and state.kind ~= "giveaway"
    ui.filters(scene, 5, "kind", pages.KINDS, state.kind)
    scene:field("search", state.field, 2, 8, width - 2, 1, true)
    local query, listed = util.trim(state.field.value), shared.library
    if not listed or listed.kind ~= state.kind
        or (listed.query ~= query and ui.typingPause() < 1000) then
        local answer = ask("STATION_LIBRARY", { kind = state.kind, query = query, page = 1,
            per_page = 40 }, 4)
        listed = { kind = state.kind, query = query, page = 1, pages = answer and answer.pages
            or 1, tracks = answer and answer.tracks or {} }
        shared.library = listed
        state.list.offset = 0
    end
    local top = 11
    if view.plus and state.kind ~= "giveaway" then
        scene:row("mode", 2, top, width - 2, { slim = true, title = "Radio+ picks from these",
            on = picks, mark = colorOf(view.color) })
        top = top + 2
    end
    local count = 0
    for _ in pairs(state.picked) do count = count + 1 end
    if count > 0 and not picks then
        scene:button("adbreak", 2, bottom - 1, width - 2, 2, "Add the ad break, " .. count
            .. (count == 1 and " ad" or " ads"), { background = ui.theme.success,
                foreground = ui.inkOn(ui.theme.success) })
        bottom = bottom - 2
    end
    local pool = {}
    for _, id in ipairs(((view.pools or {})[state.kind]) or {}) do pool[id] = true end
    local fits = scene:list({ items = listed.tracks, top = top, bottom = bottom, pitch = 1,
        state = state.list, draw = function(track, _, y, room)
            local marked
            if picks then marked = pool[track.track_id] == true
            elseif state.kind == "ad" then marked = state.picked[track.track_id] == true end
            local right = music.clock(track.length_ms)
            local ink = marked and ui.theme.accent or ui.theme.ink
            local half = math.floor((room - 12) * 0.6)
            ui.text(target, 2, y, marked == nil and "+" or marked and "\7" or "\183",
                marked == false and ui.theme.muted or ui.theme.accent)
            ui.text(target, 4, y, ui.truncate(track.title, half - 1), ink)
            ui.text(target, 4 + half, y, ui.truncate(track.artist or "", room - 12 - half),
                ui.theme.muted)
            ui.text(target, room - #right - 1, y, right, ui.theme.muted)
            scene:hotspot("track:" .. track.track_id, 1, y, room - 1, 1)
        end })
    -- More of a long library, once the end of what is here is in sight.
    if listed.page < listed.pages and state.list.offset + fits >= #listed.tracks - 2 then
        local answer = ask("STATION_LIBRARY", { kind = state.kind, query = listed.query,
            page = listed.page + 1, per_page = 40 }, 4)
        listed.page = listed.page + 1
        for _, track in ipairs(answer and answer.tracks or {}) do
            listed.tracks[#listed.tracks + 1] = track
        end
    end
    if #listed.tracks == 0 then
        ui.center(target, top + 1, "Nothing like that in the Music Library", ui.theme.muted)
    end
end

function pages.station(scene)
    local view = shared.view or {}
    scene:rows({
        { id = "plus", title = "Radio+", strong = not view.plus, mark = colorOf(view.color),
            detail = view.plus and "On round the clock, Quick Upload, saveable"
                or "On round the clock, " .. util.money(tonumber(config.radio_plus_price) or 100,
                    config.currency) .. " " .. util.everyText(tonumber(config.radio_plus_days)
                    or 15), right = view.plus and "On" or nil },
        { id = "look", title = "Name and colour", detail = view.name },
        { id = "frequency", title = "Frequency", detail = view.label },
        { id = "cover", title = "Cover", detail = view.cover
            and "Beside every Now Playing" or "None yet" },
        { id = "money", title = "Company money", detail = "What pays for prizes and Radio+" },
        { title = "Phone number", detail = "For giveaways", right = view.number or "Not yet" },
        { id = "beta", title = "Beta Updates", detail = "This is v" .. PROGRAM_VERSION,
            right = util.betaJoined(ROOT) and "On" or "Off" },
        { id = "unlink", title = "Off the air for good",
            detail = "The station and its frequency go", danger = true },
    }, { state = pages.settings })
end

-- Doing what was pressed ------------------------------------------------------------------------------

local act = {}

-- The owner's PIN for the company's money: signed in for one request.
function act.asOwner(action, extra)
    local session = setup.signIn(device.owner_name)
    if not session then return nil end
    extra = extra or {}
    extra.session_token, extra.company_id, extra.app_id = session, device.company_id, "RADIO"
    local answer, err = bank:request(action, extra, 6)
    setup.signOut(session)
    if not answer then say("error", "Not done", err, 2) end
    return answer
end

function act.plus()
    local view = shared.view or {}
    if view.plus then
        if ui.confirm(target, "Radio+", "Stop Radio+ at the end of the days paid for?",
            "Stop it", "Keep it") then
            if act.asOwner("RADIO_PLUS_CANCEL") then say("success", "Radio+", "Ends on its day") end
        end
        return
    end
    if not ui.confirm(target, "Radio+", util.money(tonumber(config.radio_plus_price) or 100,
        config.currency) .. " every " .. (tonumber(config.radio_plus_days) or 15)
        .. " days, out of " .. tostring(device.company_name) .. "'s Company Money.",
        "Get it", "Not now") then return end
    if act.asOwner("RADIO_PLUS_START") then
        say("success", "Radio+", "On round the clock", 1.6)
        shared.refresh()
    end
end

function act.track(trackId)
    local state = pages.library
    if state.mode == "pool" and state.kind ~= "giveaway" and (shared.view or {}).plus then
        return shared.edit("pool", { kind = state.kind, track_id = trackId })
    end
    if state.kind == "song" then
        if shared.edit("add", { type = "song", track_id = trackId }) then say("success", "Queued", nil, 0.6) end
    elseif state.kind == "host" then
        if shared.edit("add", { type = "break", track_id = trackId }) then say("success", "Queued", nil, 0.6) end
    elseif state.kind == "ad" then
        state.picked[trackId] = (not state.picked[trackId]) or nil
    elseif state.kind == "giveaway" then
        local queued
        ui.form(target, { title = "A giveaway", hint = "The first caller drawn wins it",
            submit = "Queue it", fields = { { id = "prize", label = "Prize, out of Company Money",
                kind = "integer", maxLength = 7 } }, check = function(values)
                    local prize = tonumber(values.prize) or 0
                    if prize < 1 then return "At least 1", "prize" end
                    local answer, err = ask("STATION_EDIT", { op = "add", type = "giveaway",
                        track_id = trackId, prize = prize }, 5)
                    if not answer then return err or "The Music Server is not answering" end
                    shared.view, shared.at, queued = answer.station, util.nowMs(), prize
                end })
        if queued then
            say("success", "Giveaway queued", util.money(queued, config.currency), 0.9)
        end
    end
end

function act.press(action)
    local view = shared.view or {}
    local id = action and action:match("^[a-z]+:(.+)$")
    if action:match("^tab:") then
        shared.page = action:sub(5)
    elseif action == "skip" then
        shared.edit("skip")
    elseif action == "loop" then
        shared.edit("loop", { on = not view.loop })
    elseif action:match("^next:") or action:match("^up:") or action:match("^down:")
        or action:match("^remove:") then
        shared.edit(action:match("^([a-z]+):"), { entry_id = id })
    elseif action == "clear" then
        if ui.confirm(target, "Clear?", "Everything queued goes.", "Clear", "Back") then
            shared.edit("clear")
        end
    elseif action:match("^kind:") then
        pages.library.kind, pages.library.picked = id, {}
    elseif action == "mode" then
        pages.library.mode = pages.library.mode == "pool" and "playlist" or "pool"
    elseif action:match("^track:") then
        act.track(id)
    elseif action == "adbreak" then
        local ids = {}
        for trackId in pairs(pages.library.picked) do ids[#ids + 1] = trackId end
        table.sort(ids)
        if shared.edit("add", { type = "ads", track_ids = ids }) then
            pages.library.picked = {}
            say("success", "Ad break queued", #ids .. " ads", 0.8)
        end
    elseif action == "look" then
        local values = setup.look(view.name, view.color)
        if values and values.name ~= view.name then shared.edit("rename", { name = values.name }) end
        if values and values.color ~= view.color
            and shared.edit("color", { color = values.color }) then
            device.color = values.color
            save()
        end
    elseif action == "cover" then
        local cover = ui.iconCreator(target, view.cover, view.name, "cover")
        if cover then shared.edit("cover", { cover = cover }) end
    elseif action == "frequency" then
        local frequency = setup.pickFrequency(view.frequency, view.station_id)
        if frequency then shared.edit("frequency", { frequency = frequency }) end
    elseif action == "plus" then
        act.plus()
    elseif action == "money" then
        local money = act.asOwner("COMPANY_MONEY")
        if money then
            say("info", "Company money", util.money(money.free, config.currency) .. " free of "
                .. util.money(money.balance, config.currency), 2.4)
        end
    elseif action == "beta" then
        ui.betaUpdates(target, ROOT, { kind = "Radio Broadcaster", version = config.version })
    elseif action == "unlink" then
        if ui.confirm(target, "Off air for good?", "The station, its playlist and its frequency"
            .. " go. Listeners who saved it lose it.", "Go off air", "Back") then
            local done, err = ask("STATION_UNLINK", {}, 5)
            if done then
                device = { music_server = device.music_server }
                save()
                shared.view = nil
            else
                say("error", "Still on air", err, 1.6)
            end
        end
    end
end

-- Quick Upload: .dfpwm files dropped on this screen, with Radio+.
function act.dropped(files)
    if not (shared.view or {}).plus then return "Quick Upload comes with Radio+" end
    local added, problem = {}, nil
    for _, file in ipairs(files) do
        local name = fs.getName(tostring(file.getName and file.getName() or ""))
        if music.isAudio(name) then
            local body = file.readAll() or ""
            local began, err = ask("STATION_UPLOAD_BEGIN", { size = #body,
                title = music.titleFrom(name) }, 6)
            local ok = began and music.upload(began.plan, body, CLOUD)
            local done = ok and ask("STATION_UPLOAD_DONE", { upload_id = began.upload_id }, 6)
            if done then
                shared.view = done.station
                added[#added + 1] = music.titleFrom(name)
            else
                problem = err or "It did not reach the Cloud Servers"
            end
        else
            problem = name .. " is not a .dfpwm file"
        end
    end
    if #added > 0 then return "Queued " .. table.concat(added, ", ") end
    return problem or "Nothing to add"
end

-- Running --------------------------------------------------------------------------------------------

local loops = {}

function loops.screen()
    while running do
        if not device.station_id then
            setup.run()
        else
            local scene = ui.scene(target)
            ui.clear(target)
            pages.frame(scene)
            pages[shared.page](scene)
            local field = shared.page == "add" and pages.library.field or nil
            local action = scene:wait({ tickRate = field and field.focused and 0.5 or 1,
                files = true })
            if field then field.clock = action == "__tick" and field.clock + 1 or 0 end
            if action == "__terminate" then
                running = false
            elseif action == "__files" then
                local ok, files = pcall(function() return scene.dropped.getFiles() end)
                local done, said = pcall(act.dropped, ok and files or {})
                for _, file in ipairs(ok and files or {}) do pcall(file.close) end
                say(done and tostring(said):find("^Queued") and "success" or "warning",
                    "Quick Upload", tostring(said), 1.8)
            elseif action and not action:match("^__") then
                act.press(action)
            end
        end
    end
end

-- Every few seconds, whatever the screen is doing: what is on, and staying
-- on the air.
function loops.beat()
    local updatedAt = util.nowMs()
    while running do
        if device.station_id then pcall(shared.refresh) end
        if util.nowMs() - updatedAt > 60000 then
            updatedAt = util.nowMs()
            net.autoUpdate(config, "radio", ROOT, nil)
        end
        sleep(3)
    end
end

if TEST_MODE == "radio_broadcaster" then
    return { intro = intro, font = font, setup = setup, shared = shared, pages = pages,
        act = act, loops = loops, device = function() return device end,
        stop = function() running = false end, go = function() running = true end }
end

net.openModems()
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end
net.autoUpdate(config, "radio", ROOT, nil, { force = true, programVersion = PROGRAM_VERSION })
intro.play(target, device.color or "orange")
parallel.waitForAny(loops.screen, loops.beat)
ui.clear(target)
