-- PUMPE APP: Radio
-- PUMPE APP ICON: a0aaaa0a/0aa00aa0/0aa44aa0/a0a44a0a/aa4aa4aa/a4aaaa4a
-- PUMPE APP ACTION: dial | Dial | Turn the dial, find a station
-- PUMPE APP ACTION: favorites | Favorites | State Radios, Featured, saved
--
-- Radio, by Foxy, FoxyOS 18.2: the radio, out of the Music app and on a dial
-- of its own.
--
--   Dial       87.5 to 108.0, a tenth at a time, a whole one, or anywhere
--              along the slider. Between stations is static; landing on one
--              shows it and the Music Player starts playing it. Radio
--              Broadcasters -- companies' stations -- are only found here.
--   Favorites  the State Radios, today's Featured station, and the Radio+
--              stations you saved. Only a station with Radio+ can be saved;
--              any other has to be found on the dial each time.
--
-- What you hear comes out of the Music Player you choose, as in the Music app.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local music = api.music
    local LOW, HIGH = 875, 1080
    local COLORS = { red = colors.red, orange = colors.orange, yellow = colors.yellow,
        lime = colors.lime, green = colors.green, cyan = colors.cyan,
        lightBlue = colors.lightBlue, blue = colors.blue, purple = colors.purple,
        magenta = colors.magenta, pink = colors.pink, brown = colors.brown,
        white = colors.white, lightGray = colors.lightGray }
    local kept = type(api.load) == "function" and api.load() or {}
    local state = { frequency = tonumber(kept.frequency) or 984, saved = kept.saved or {},
        player_id = kept.player_id, players = nil, tuned = nil }

    local function running() return api.running() end
    local function ask(action, payload) return music.ask(action, payload or {}) end
    local function said(kind, title, body, seconds)
        ui.message(target, kind, title, body or "", seconds or 1.4)
    end
    local function colorOf(name) return COLORS[tostring(name or "")] or colors.orange end
    local function label(frequency)
        return string.format("%d.%d", math.floor(frequency / 10), frequency % 10)
    end
    local function keep()
        if type(api.save) == "function" then
            pcall(api.save, { frequency = state.frequency, saved = state.saved,
                player_id = state.player_id })
        end
    end

    -- Big digits, three by five.
    local DIGITS = {
        ["0"] = { "###", "# #", "# #", "# #", "###" }, ["1"] = { " # ", "## ", " # ", " # ", "###" },
        ["2"] = { "###", "  #", "###", "#  ", "###" }, ["3"] = { "###", "  #", " ##", "  #", "###" },
        ["4"] = { "# #", "# #", "###", "  #", "  #" }, ["5"] = { "###", "#  ", "###", "  #", "###" },
        ["6"] = { "###", "#  ", "###", "# #", "###" }, ["7"] = { "###", "  #", " # ", " # ", " # " },
        ["8"] = { "###", "# #", "###", "# #", "###" }, ["9"] = { "###", "# #", "###", "  #", "###" },
        ["."] = { " ", " ", " ", " ", "#" },
    }
    local function bigWidth(text)
        local total = 0
        for index = 1, #text do total = total + #DIGITS[text:sub(index, index)][1] + 1 end
        return total - 1
    end
    local function big(y, text, color)
        local width = target.getSize()
        local x = math.floor((width - bigWidth(text)) / 2) + 1
        for index = 1, #text do
            local glyph = DIGITS[text:sub(index, index)]
            for row, line in ipairs(glyph) do
                for column = 1, #line do
                    if line:sub(column, column) == "#" then
                        ui.fill(target, x + column - 1, y + row - 1, 1, 1, color)
                    end
                end
            end
            x = x + #glyph[1] + 1
        end
    end

    -- Music Players ----------------------------------------------------------------------------

    local function refreshPlayers()
        local listed = ask("MUSIC_PLAYERS")
        if not listed then return nil end
        state.players = listed.players
        local chosen
        for _, player in ipairs(state.players) do
            if player.player_id == state.player_id then chosen = player end
        end
        if not chosen then
            for _, player in ipairs(state.players) do
                if not chosen or (player.online and not chosen.online) then chosen = player end
            end
        end
        state.player_id = chosen and chosen.player_id or nil
        return chosen
    end

    local function current()
        for _, player in ipairs(state.players or {}) do
            if player.player_id == state.player_id then return player end
        end
        return nil
    end

    local function choosePlayer()
        refreshPlayers()
        local items, list = state.players or {}, { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Plays on", #items .. (#items == 1 and " Music Player"
                or " Music Players"), util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = items, top = 5, bottom = height - 2, pitch = 3, gap = 1,
                state = list, draw = function(player, _, y, room)
                    local on = player.player_id == state.player_id
                    scene:row("player:" .. player.player_id, 2, y, room - 2, {
                        title = player.label, detail = player.online and "On" or "Off",
                        mark = player.online and ui.theme.success or ui.theme.panel,
                        right = on and "\7" or nil, rightInk = colors.orange,
                        ink = on and colors.orange or nil })
                end })
            if #items == 0 then
                ui.empty(target, 5, height - 2, "No Music Player yet", "Put a speaker beside a"
                    .. " computer, run Easy Deployment, choose Music Player and sign in on it.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            local id = action and action:match("^player:(.+)$")
            if id then
                state.player_id = id
                keep()
                return
            end
        end
    end

    local function control(command, extra)
        if not current() then refreshPlayers() end
        if not state.player_id then return nil, "No Music Player" end
        local payload = extra or {}
        payload.command, payload.player_id = command, state.player_id
        return ask("MUSIC_CONTROL", payload)
    end

    -- Tuning: what is there, and the Music Player following.
    local function tune(frequency, quiet)
        state.frequency = math.max(LOW, math.min(HIGH, frequency))
        keep()
        local tuned = ask("MUSIC_TUNE", { frequency = state.frequency })
        state.tuned = tuned and tuned.station or nil
        local played, err = control("tune", { frequency = state.frequency })
        if not played and not quiet and err then said("warning", "Not playing", err, 1.2) end
        return tuned
    end

    local function isSaved(stationId)
        for index, id in ipairs(state.saved) do
            if id == stationId then return index end
        end
        return nil
    end

    local function callIn(number)
        local price = api.config and api.config.phone_call_price or 50
        if not ui.confirm(target, "Call " .. number, "A call is " .. util.money(price,
            api.config and api.config.currency or "$") .. ". Every call is one more entry.",
            "Call", "Back") then return end
        local placed, err = api.request("PHONE_CALL", { number = number }, true)
        if placed then said("success", "You're in", "Good luck") else said("error", "No", err) end
    end

    -- The dial ---------------------------------------------------------------------------------------

    local function dialPage(tabs)
        if not state.players then refreshPlayers() end
        local polled = 0
        while running() do
            if util.nowMs() - polled > 2500 then
                local tuned = ask("MUSIC_TUNE", { frequency = state.frequency })
                state.tuned = tuned and tuned.station or nil
                state.reachable = tuned ~= nil
                polled = util.nowMs()
            end
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            local player = current()
            ui.header(target, "Radio", player and ("On " .. player.label .. " \31")
                or "No Music Player \31", util.formatClock())
            local scene = ui.scene(target)
            scene:hotspot("player", 1, 3, width, 1)
            local found = state.tuned
            local tint = found and colorOf(found.color) or ui.theme.muted
            big(5, label(state.frequency), tint)
            if found then
                local on = isSaved(found.station_id)
                local ink = ui.inkOn(tint)
                ui.box(target, 2, 11, width - 2, 2, tint)
                ui.text(target, 3, 11, ui.truncate(found.name .. (found.plus and "  Radio+" or ""),
                    width - 7), ink, tint)
                ui.text(target, 3, 12, ui.truncate(not found.on_air and "Off the air"
                    or found.giveaway and ("Giveaway! " .. found.giveaway.number)
                    or found.now and (found.now.title .. (found.now.artist and (" - "
                        .. found.now.artist) or "")) or "Static", width - 4), ink, tint)
                if found.plus then
                    ui.text(target, width - 3, 11, "\3", on and ink or ui.lipOf(tint), tint)
                    scene:hotspot("save", width - 5, 11, 4, 2)
                end
            else
                ui.center(target, 11, state.reachable and "Static" or "Offline", state.reachable
                    and ui.theme.muted or ui.theme.warning)
                ui.center(target, 12, state.reachable and "Nobody here" or "No Music Server",
                    ui.theme.muted)
            end
            if found and found.giveaway then
                scene:action("call", "Call in", { background = colors.yellow,
                    foreground = colors.black })
            end
            -- The slider: tap anywhere along it.
            local barW = width - 2
            local at = math.floor((state.frequency - LOW) / (HIGH - LOW) * (barW - 1) + 0.5)
            ui.fill(target, 2, 14, barW, 2, ui.theme.panel)
            for column = 0, barW - 1 do
                local frequency = LOW + math.floor(column * (HIGH - LOW) / (barW - 1) + 0.5)
                if column == at then
                    ui.fill(target, 2 + column, 14, 1, 2, tint == ui.theme.muted and colors.orange
                        or tint)
                else
                    ui.text(target, 2 + column, 14, column % 5 == 0 and "\149" or "'",
                        ui.theme.muted, ui.theme.panel)
                end
                scene:hotspot("dial:" .. frequency, 2 + column, 14, 1, 2)
            end
            local quarter = math.floor((width - 5) / 4)
            local steps = { { "down10", "\17\17" }, { "down", "\17" }, { "up", "\16" },
                { "up10", "\16\16" } }
            for index, step in ipairs(steps) do
                scene:button(step[1], 2 + (index - 1) * (quarter + 1), bottom - 1, index == 4
                    and (width - 2 - 3 * (quarter + 1)) or quarter, 2, step[2],
                    { background = ui.theme.panel, flash = false })
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 1 })
            if action == "home" or action == "__terminate" or (action or ""):match("^tab:") then
                return action
            end
            local moves = { down10 = -10, down = -1, up = 1, up10 = 10 }
            local dialed = tonumber(action and action:match("^dial:(%d+)$"))
            if moves[action] or dialed then
                local frequency = dialed or state.frequency + moves[action]
                if frequency < LOW then frequency = HIGH end
                if frequency > HIGH then frequency = LOW end
                tune(frequency)
                polled = util.nowMs()
            elseif action == "save" and found then
                local index = isSaved(found.station_id)
                if index then table.remove(state.saved, index)
                elseif #state.saved < 20 then state.saved[#state.saved + 1] = found.station_id end
                keep()
            elseif action == "call" and found and found.giveaway then
                callIn(found.giveaway.number)
            elseif action == "player" then
                choosePlayer()
            end
        end
    end

    -- Favorites --------------------------------------------------------------------------------------
    -- One list, scrolled: the State Radios, Featured, and the stations you saved.

    local function favoritesPage(tabs)
        local list = { offset = 0 }
        if not state.players then refreshPlayers() end
        while running() do
            local listed, err = ask("MUSIC_FAVORITES", { saved = state.saved })
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Favorites", "Tap one to play it", util.formatClock())
            local scene = ui.scene(target)
            local rows = {}
            for _, saved in ipairs(listed and listed.saved or {}) do
                rows[#rows + 1] = { id = "station:" .. saved.station_id, radio = saved,
                    line = saved.label .. ", " .. (saved.now and saved.now.title or "static"),
                    saved = true }
            end
            for _, radio in ipairs(listed and listed.radios or {}) do
                rows[#rows + 1] = { id = "radio:" .. radio.radio_id, radio = radio, kind = "State",
                    line = radio.giveaway and ("Giveaway! " .. radio.giveaway.number)
                        or radio.now and radio.now.title or "Off air" }
            end
            local featured = listed and listed.featured
            if featured then
                table.insert(rows, 1, { id = "station:" .. featured.station_id, radio = featured,
                    kind = "Today", line = featured.label .. ", " .. (featured.now
                        and featured.now.title or "static") })
            end
            scene:list({ items = rows, top = 5, bottom = bottom, pitch = 3, gap = 1, state = list,
                draw = function(row, _, y, room)
                    scene:row(row.id, 2, y, room - 2, { avatar = row.radio.name,
                        color = colorOf(row.radio.color), title = row.radio.name,
                        detail = row.line, right = row.kind or "\3", rightInk = row.saved
                            and colors.red or ui.theme.muted })
                    if row.saved then
                        scene:hotspot("forget:" .. row.radio.station_id, room - 3, y, 4, 1)
                    end
                end })
            if not listed then
                ui.empty(target, 5, bottom, "Offline", tostring(err
                    or "The Music Server is not running"))
            elseif #rows == 0 then
                ui.empty(target, 5, bottom, "No stations yet", "Find one on the dial, and tap its"
                    .. " heart.")
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 3 })
            if action == "home" or action == "__terminate" or (action or ""):match("^tab:") then
                return action
            end
            local radioId = action and action:match("^radio:(.+)$")
            local stationId = action and action:match("^station:(.+)$")
            local forget = action and action:match("^forget:(.+)$")
            if forget and isSaved(forget) then
                table.remove(state.saved, isSaved(forget))
                keep()
            elseif radioId or stationId then
                local played, playError = control(radioId and "radio" or "station",
                    radioId and { radio_id = radioId } or { station_id = stationId })
                if played then
                    if played.player.frequency then state.frequency = played.player.frequency end
                    keep()
                    said("success", "Playing", played.player.radio and played.player.radio.name
                        or nil, 0.8)
                else
                    said("error", "Not playing", playError or "Choose a Music Player first", 1.6)
                end
            end
        end
    end

    local wanted = type(api.action) == "function" and api.action() or nil
    ui.runTabs({
        target = target,
        list = { { id = "dial", label = "Dial" }, { id = "favorites", label = "Favorites",
            short = "Favs" } },
        color = colors.orange,
        start = wanted == "favorites" and "favorites" or "dial",
        pages = { dial = dialPage, favorites = favoritesPage },
        running = running,
    })
end
