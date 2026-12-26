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
local music = require("lib.music")
-- FoxyOS 18.4: the Music app's screens, the same as on a Pocket. 18.4.1: a
-- player updated to 18.4.0 by an older updater never got this file and could
-- not start; without it, it starts anyway and fetches it (net.autoUpdate).
local musicuiFound, musicui = pcall(require, "lib.musicui")
if not musicuiFound then musicui = nil end

-- The Music Player, FoxyOS 17: a computer with speakers that plays the Music
-- Library and the radios. Somebody signs in on it once, with their Foxy
-- name and PIN, and it is theirs: songs from the library count against their
-- day (radios never do), and the Music app on their Pocket can tell it what
-- to play from anywhere.
--
-- It never decides what to play by itself. The Music Server says, and this
-- fetches the song's pieces from the Cloud Servers one ahead of the speaker.
-- A monitor beside it, if there is one, shows what is on -- and during a
-- radio giveaway, the number to call.
--
-- FoxyOS 18, Offline Listening: with FoxyMusic+, songs from the library can
-- be kept on this computer. They play from here -- the Cloud Servers are not
-- asked -- and while the Music Server is off they are what the Library shows,
-- chosen and controlled on this screen.
local target = term.current()
local bank = net.client(config)
local running = true
local CLOUD = config.cloud_protocol or "PUMPE_CLOUD_V1"
local dataFile = fs.combine(ROOT, "music_player_v1.dat")
local state = util.loadTable(dataFile, {})
-- The Music Server is found through the Bank: a name anybody could take.
-- FoxyOS 18: the computer the Bank last named, while the Bank is not
-- answering -- the Music Server goes on without it.
local server = music.client(config, function()
    local where = bank:request("MUSIC_WHERE", {}, 4)
    if where and where.computer_id then
        if state.music_server ~= where.computer_id then
            state.music_server = where.computer_id
            util.saveTable(dataFile, state)
        end
        return where.computer_id
    end
    return state.music_server
end)
-- What the Music Server last said, and what is coming out of the speakers.
local shared = { player = nil, playing = nil, error = nil, seq = nil }
local view = { sort = "new" }

local function save()
    util.saveTable(dataFile, state)
end

local function ask(action, payload, timeout)
    payload = payload or {}
    payload.player_token = state.player_token
    return server:request(action, payload, timeout or 5)
end

local function say(kind, title, body)
    ui.message(target, kind, title, body, 1.6)
end

-- Signing in --------------------------------------------------------------------------

local function signIn()
    while not state.player_token do
        local action = ui.callout(target, { big = "Music", kicker = "Music Player",
            title = "Whose is it?", body = "Sign in with your Foxy Account. Then the Music app"
                .. " on your Pocket can play here too.",
            yes = { "signin", "Sign in" }, no = { "close", "Close" } }):wait()
        if action ~= "signin" then return false end
        local name
        ui.form(target, { title = "Sign in", hint = "Music Player", submit = "Sign in",
            fields = {
                { id = "name", label = "Foxy Account", mode = "text", maxLength = 20 },
                { id = "pin", label = "PIN", kind = "integer", mask = true, minLength = 4,
                    maxLength = 4 },
                { id = "label", label = "Name this player", mode = "text", maxLength = 20,
                    optional = true, placeholder = "Living room" },
            }, check = function(values)
                local session, err = bank:request("LOGIN", { name = values.name,
                    pin = values.pin }, 6)
                if not session then return err or "The Bank did not answer" end
                local label = util.trim(values.label or "")
                local hello, helloError = server:request("MUSIC_HELLO", {
                    session_token = session.session_token,
                    label = label ~= "" and label or (session.account.name .. "'s Player") }, 6)
                if not hello then return helloError or "The Music Server did not answer" end
                name = session.account.name
                state.player_token, state.owner_name = hello.player_token, name
                save()
                shared.player = hello.player
            end })
        if name then say("success", "Signed in", "This Music Player is " .. name .. "'s now") end
    end
    return true
end

-- Playing ------------------------------------------------------------------------------

local speakers = music.speakers()

local function changed()
    os.queueEvent("music_change")
end

-- Offline Listening, FoxyOS 18 -------------------------------------------------------------
-- Songs kept on this computer, by track id. They stay playable while the
-- Music Server is off for OFFLINE_DAYS in-game days after it last said the
-- owner has FoxyMusic+, and go the moment it says they do not.
local OFFLINE_DAYS = 10
local kept = { dir = fs.combine(ROOT, "offline") }
state.offline = type(state.offline) == "table" and state.offline or {}

function kept.path(trackId) return fs.combine(kept.dir, tostring(trackId) .. ".dfpwm") end

function kept.get(trackId)
    local entry = state.offline[tostring(trackId or "")]
    if entry and fs.exists(kept.path(entry.track_id)) then return entry end
    return nil
end

function kept.list()
    local list = {}
    for id in pairs(state.offline) do list[#list + 1] = kept.get(id) end
    table.sort(list, function(a, b) return a.title:lower() < b.title:lower() end)
    return list
end

function kept.bytes()
    local total = 0
    for _, entry in pairs(state.offline) do total = total + (tonumber(entry.size) or 0) end
    return total
end

function kept.allowed()
    return state.offline_day ~= nil and util.ingameDay() - state.offline_day <= OFFLINE_DAYS
end

function kept.remove(trackId)
    local entry = state.offline[tostring(trackId or "")]
    if not entry then return end
    pcall(fs.delete, kept.path(entry.track_id))
    state.offline[entry.track_id] = nil
    save()
end

function kept.clear()
    for id in pairs(state.offline) do pcall(fs.delete, kept.path(id)) end
    state.offline, state.offline_day = {}, nil
    save()
end

-- What the Music Server says of the owner's plan, every tick. Only a plain no
-- takes the songs away: a Music Server from before FoxyOS 18 says nothing.
function kept.heard(player)
    if type(player) ~= "table" then return end
    if player.offline == true and state.offline_day ~= util.ingameDay() then
        state.offline_day = util.ingameDay()
        save()
    elseif player.offline == false and (state.offline_day or next(state.offline)) then
        kept.clear()
    end
end

-- Keeps a song from the library, piece by piece -- a ticket that runs out
-- part way is asked for again -- with `progress(done, total)` as it goes.
function kept.download(trackId, progress)
    local got, err, code = ask("MUSIC_DOWNLOAD", { track_id = trackId }, 8)
    if not got then return nil, err, code end
    local track = got.track
    local most = tonumber(config.music_offline_bytes) or 16 * 1024 * 1024
    local before = state.offline[track.track_id]
    if kept.bytes() - (before and before.size or 0) + track.size > most then
        return nil, "Offline songs are full (" .. util.sizeText(most) .. "). Remove some first",
            "FULL"
    end
    if fs.getFreeSpace(ROOT) < track.size + 100 * 1024 then
        return nil, "This computer's disk is full", "FULL"
    end
    fs.makeDir(kept.dir)
    local path = kept.path(track.track_id)
    local part = path .. ".part"
    if fs.exists(part) then fs.delete(part) end
    local handle = fs.open(part, "wb")
    if not handle then return nil, "Cannot write to this computer", "DISK" end
    local index, plan, again = 1, got.plan, false
    while index <= #plan.chunks do
        local data, pieceError, pieceCode = music.piece(plan, index, CLOUD)
        if not data and pieceCode == "BAD_TICKET" and not again then
            again = true
            local renewed = ask("MUSIC_DOWNLOAD", { track_id = trackId }, 8)
            plan = renewed and renewed.plan or plan
        elseif not data then
            handle.close()
            fs.delete(part)
            return nil, pieceError, pieceCode
        else
            handle.write(data)
            if progress then progress(index, #plan.chunks) end
            index, again = index + 1, false
        end
    end
    handle.close()
    if fs.exists(path) then fs.delete(path) end
    fs.move(part, path)
    state.offline[track.track_id] = { track_id = track.track_id, title = track.title,
        artist = track.artist, uploader_name = track.uploader_name, size = track.size,
        length_ms = track.length_ms or music.lengthMs(track.size), kept_day = util.ingameDay() }
    save()
    return state.offline[track.track_id]
end

-- Playing what is kept from this screen alone, while the Music Server is off:
-- a queue, where in it, and a seq of its own, so the speakers stop at once
-- when it changes.
function kept.play(trackId, queue)
    local list, at = {}, 1
    for _, id in ipairs(queue or { trackId }) do
        if kept.get(id) then
            list[#list + 1] = id
            if id == trackId then at = #list end
        end
    end
    shared.here = { queue = list, index = at, offset_ms = 0, paused = false,
        seq = ((shared.here and shared.here.seq) or 0) + 1 }
    changed()
end

function kept.control(command)
    local here = shared.here
    if not here then return end
    if command == "stop" then
        shared.here = nil
    elseif command == "pause" then
        here.paused = true
        here.offset_ms = shared.playing and util.nowMs() - shared.playing.started
            or here.offset_ms
    elseif command == "resume" then
        here.paused = false
    elseif command == "next" or command == "previous" then
        here.index, here.offset_ms = math.max(1, here.index + (command == "next" and 1 or -1)), 0
        if here.index > #here.queue then shared.here = nil end
    end
    here.seq = here.seq + 1
    changed()
end

-- What is playing here, the way the Music Server describes a player.
function kept.view()
    local here = shared.here or {}
    local entry = kept.get((here.queue or {})[here.index or 1])
    return { mode = "offline", label = "Offline", paused = here.paused == true,
        volume = state.volume or 2, now = entry and { title = entry.title,
            artist = entry.artist, uploader_name = entry.uploader_name,
            length_ms = entry.length_ms, label = "OFFLINE" } }
end

-- Asks the Music Server what this player should be doing, and says where it
-- is in the song.
local function tickOnce()
    local position
    if shared.playing then position = util.nowMs() - shared.playing.started end
    local answer, _, code = ask("MUSIC_TICK", { position_ms = position,
        play_no = shared.playing and shared.playing.play_no, version = PROGRAM_VERSION }, 3)
    if answer then
        -- Told to play something else from the Music app: that takes over
        -- from songs playing here while it was off.
        if shared.here and shared.server_seq and answer.player.seq ~= shared.server_seq then
            shared.here = nil
        end
        shared.player, shared.server_seq = answer.player, answer.player.seq
        shared.misses, shared.server_down = 0, false
        kept.heard(answer.player)
        if (shared.here and "H" .. shared.here.seq or shared.player.seq) ~= shared.seq then
            changed()
        end
    elseif not code then
        -- Three ticks unanswered: the Music Server is off.
        shared.misses = (shared.misses or 0) + 1
        if shared.misses >= 3 and not shared.server_down then
            shared.server_down = true
            changed()
        end
    elseif code == "NOT_A_PLAYER" then
        -- Signed out from somewhere else.
        state.player_token = nil
        save()
        shared.player = nil
        running = false
        changed()
    end
end

local function tickLoop()
    while running do
        tickOnce()
        sleep(1)
    end
end

local function idle(player)
    return not player or player.mode == "idle" or player.paused
end

local function waitFor(seconds, stop)
    local timer = os.startTimer(seconds)
    repeat
        local event, id = os.pullEvent()
    until (event == "timer" and id == timer) or (event == "music_change" and stop())
end

-- What the speakers should be following: songs played here, or the Music
-- Server's player.
local function seqNow()
    if shared.here then return "H" .. shared.here.seq end
    return shared.player and shared.player.seq
end

local function moved()
    return seqNow() == nil or seqNow() ~= shared.seq
end

-- A song kept here, played from here.
local function playKept()
    local here = shared.here
    local entry = kept.get(here.queue[here.index])
    shared.seq = seqNow()
    if not entry or not kept.allowed() then
        shared.here, shared.playing = nil, nil
        shared.error = entry and ("FoxyMusic+ was last confirmed over " .. OFFLINE_DAYS
            .. " days ago") or nil
        return
    end
    if here.paused or #speakers == 0 then
        shared.playing = nil
        waitFor(2, function() return true end)
        return
    end
    shared.error = nil
    shared.playing = { item = entry, mode = "offline", started = util.nowMs()
        - (here.offset_ms or 0) }
    local finished, playError
    parallel.waitForAny(function()
        finished, playError = music.play(music.keptPlan(kept.path(entry.track_id), entry.size),
            speakers, { offset_ms = here.offset_ms,
                volume = function() return state.volume or 2 end })
    end, function()
        repeat os.pullEvent("music_change") until moved()
    end)
    if finished then
        here.index, here.offset_ms = here.index + 1, 0
        if here.index > #here.queue then shared.here, shared.playing = nil, nil end
    else
        music.stop(speakers)
        if playError then
            shared.error = playError
            kept.control("next")
        end
    end
end

-- One song, or one radio item, from asking what to play to its end -- or to
-- being told to do something else, which stops the speakers at once.
local function audioStep()
    local player = shared.player
    speakers = music.speakers()
    if shared.here then return playKept() end
    if idle(player) or #speakers == 0 or shared.server_down then
        shared.playing = nil
        shared.seq = player and player.seq
        waitFor(2, function() return true end)
        return
    end
    local stream, err, code = ask("MUSIC_STREAM", {}, 8)
    if not stream then
        shared.playing, shared.error = nil, err
        shared.seq = player.seq
        if code ~= "PAUSED" and code ~= "IDLE" and code ~= "MUSIC_LIMIT" then
            sleep(2)
        else
            waitFor(30, function() return true end)
        end
        return
    end
    shared.error = nil
    shared.seq = stream.seq
    local streamAt = util.nowMs()
    if stream.mode == "static" then
        -- FoxyOS 18.2: between stations on the dial, or a station with
        -- nothing on. Asked again when it runs out, or when tuned elsewhere.
        shared.playing = { mode = "static", station = stream.station, started = streamAt }
        parallel.waitForAny(function()
            music.static(speakers, stream.length_ms or 5000,
                shared.player and shared.player.volume or 2)
        end, function()
            repeat os.pullEvent("music_change") until moved()
        end)
        return
    end
    shared.playing = { item = stream.item, mode = stream.mode, play_no = stream.play_no,
        radio = stream.radio, started = streamAt - (stream.offset_ms or 0) }
    -- A song kept here plays from here, counted all the same.
    local plan = stream.plan
    local entry = stream.mode == "library" and stream.item and kept.get(stream.item.track_id)
    if entry and entry.size == stream.item.size then
        plan = music.keptPlan(kept.path(entry.track_id), entry.size)
    end
    local finished, playError
    parallel.waitForAny(function()
        finished, playError = music.play(plan, speakers, {
            offset_ms = stream.offset_ms, protocol = CLOUD,
            volume = function() return shared.player and shared.player.volume or 2 end })
    end, function()
        repeat os.pullEvent("music_change") until moved()
    end)
    if finished and stream.mode == "radio" then
        -- Everything is with the speakers: the radio's next item starts when
        -- this one is heard to the end.
        local wait = (streamAt + stream.item.length_ms - (stream.offset_ms or 0)
            - util.nowMs()) / 1000
        if wait > 0 then waitFor(wait, moved) end
    elseif finished then
        local nextUp = ask("MUSIC_NEXT", { play_no = stream.play_no })
        if nextUp then
            shared.player = nextUp.player
            shared.seq = nextUp.player.seq
        end
    elseif playError then
        shared.error = playError
        music.stop(speakers)
        sleep(2)
    else
        music.stop(speakers)
    end
end

local function audioLoop()
    while running do audioStep() end
end

-- The monitor -----------------------------------------------------------------------------

local function monitor()
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "monitor" then return peripheral.wrap(name) end
    end
    return nil
end

-- What is on, big enough to read from across a room: the cover as large as
-- the monitor takes, the title in big letters where it fits.
local function drawMonitor()
    local screen = monitor()
    if not screen then return end
    pcall(screen.setTextScale, 0.5)
    local width, height = screen.getSize()
    local player = shared.here and kept.view() or shared.player
    local now, radio = player and player.now, player and player.radio
    local band = radio and music.color(radio.color) or ui.theme.accent
    ui.clear(screen, ui.theme.background)
    local top, bottom = 2, height - 1
    if radio then
        local ink = ui.inkOn(band)
        ui.fill(screen, 1, 1, width, 2, band)
        ui.text(screen, 2, 1, ui.truncate(radio.name, width - 7), ink, band)
        ui.text(screen, width - 4, 1, "Live", ink, band)
        if radio.number then ui.text(screen, 2, 2, "Call " .. radio.number, ink, band) end
        top = 4
    end
    local giveaway = radio and radio.giveaway
    if giveaway then
        local high = height >= 16 and 5 or 2
        bottom = height - high - 1
        ui.fill(screen, 1, height - high + 1, width, high, colors.yellow)
        if high == 5 then
            ui.center(screen, height - 4, "Giveaway! Call", colors.black, colors.yellow)
            ui.centerBig(screen, height - 2, giveaway.number, colors.black, colors.yellow, 1)
            ui.center(screen, height, music.clock(giveaway.closes_in_ms) .. " left",
                colors.black, colors.yellow)
        else
            ui.center(screen, height - 1, "Giveaway! Call " .. giveaway.number, colors.black,
                colors.yellow)
            ui.center(screen, height, music.clock(giveaway.closes_in_ms) .. " left",
                colors.black, colors.yellow)
        end
    end
    if not now then
        ui.center(screen, math.floor((top + bottom) / 2), player and player.paused and "Paused"
            or "Nothing playing", ui.theme.muted)
        return
    end
    local room = bottom - top + 1
    local beside = width >= 50 and room < 30 or room < 12
    -- How big the cover can be, the words under it or beside it.
    local scale = 0
    for size = 1, 6 do
        local high = ui.COVER_HEIGHT * size + (beside and 0 or 7)
        local wide = ui.COVER_WIDTH * size + (beside and 20 or 0)
        if high <= room and wide <= width - 2 and (size == 1 or not beside
            or ui.COVER_WIDTH * size <= width * 0.45) then scale = size end
    end
    local coverW, coverH = ui.COVER_WIDTH * scale, ui.COVER_HEIGHT * scale
    local cover = now.cover or (radio and radio.cover)
    local position = shared.playing and (util.nowMs() - shared.playing.started)
        or now.position_ms or 0
    local length = math.max(1, now.length_ms or 1)
    if beside then
        local y = top + math.floor((room - math.max(coverH, 5)) / 2)
        if scale > 0 then ui.cover(screen, 2, y, cover, scale) end
        local x = scale > 0 and coverW + 4 or 2
        local wide = width - x
        local line = y + math.max(0, math.floor((coverH - 6) / 2))
        if now.label then
            ui.text(screen, x, line, ui.truncate(now.label, wide), colors.yellow)
            line = line + 1
        end
        local large = ui.bigWidth(now.title, 2) <= wide and room >= 12 and 2
            or ui.bigWidth(now.title) <= wide and 1
        if large then
            ui.big(screen, x, line, now.title, ui.theme.ink, large)
            line = line + 2 * large + 1
        else
            line = line + ui.wrappedText(screen, x, line, now.title, wide, 2, ui.theme.ink)
        end
        ui.text(screen, x, line, ui.truncate(now.artist or "", wide), ui.theme.muted)
        if line + 2 <= bottom then
            ui.progress(screen, x, line + 2, wide, position, length, band, ui.theme.panel)
        end
    else
        local y = top + math.floor((room - coverH - 7) / 2)
        if scale > 0 then
            ui.cover(screen, math.floor((width - coverW) / 2) + 1, y, cover, scale)
            y = y + coverH + 1
        end
        if now.label then
            ui.center(screen, y, ui.truncate(now.label, width - 2), colors.yellow)
        end
        y = ui.centerBig(screen, y + 1, now.title, ui.theme.ink, nil, 1)
        ui.center(screen, y + 1, ui.truncate(now.artist or "", width - 2), ui.theme.muted)
        ui.progress(screen, 2, y + 3, width - 2, position, length, band, ui.theme.panel)
    end
end

local function monitorLoop()
    while running do
        pcall(drawMonitor)
        sleep(1)
    end
end

-- The screen ------------------------------------------------------------------------------

local function control(command, extra)
    local payload = extra or {}
    payload.command = command
    local answer, err = ask("MUSIC_CONTROL", payload)
    if not answer then
        say("error", "Music Server", err or "The Music Server did not answer")
        return nil
    end
    shared.player = answer.player
    changed()
    return answer.player
end

local function header(subtitle)
    ui.clear(target)
    ui.header(target, "Music Player", subtitle, util.formatClock())
end

-- FoxyOS 18.4: opened from the top of every page, with the artist a tap from
-- their profile and a heart for Favorites.
local function nowPage(app)
    while running do
        local here = shared.here ~= nil
        local player = here and kept.view() or shared.player or {}
        local now, radio = player.now, player.radio
        local width = target.getSize()
        ui.clear(target)
        local scene = ui.scene(target)
        local top, last = app:chrome(scene, "Now Playing", { back = true,
            subtitle = player.label or state.owner_name })
        local tint = radio and music.color(radio.color) or ui.theme.accent
        local volume = tonumber(player.volume) or 2
        if now or radio then
            -- FoxyOS 19: the cover twice the size, and the title in big
            -- letters when it fits beside it.
            local scale = width >= 40 and 2 or 1
            ui.cover(target, 2, top, now and now.cover or (radio and radio.cover), scale)
            local x = 2 + ui.COVER_WIDTH * scale + 2
            local room, y = width - x, top
            if radio then
                ui.box(target, x, y, room, 2, tint, { lip = ui.lipOf(tint) })
                ui.text(target, x + 1, y, ui.truncate(radio.name .. (radio.number
                    and ("  " .. radio.number) or ""), room - 7), ui.inkOn(tint), tint)
                ui.text(target, width - 5, y, "Live", ui.inkOn(tint), tint)
                y = y + 3
            end
            if now and now.label then
                ui.text(target, x, y, ui.truncate(now.label, room), colors.yellow)
                y = y + 1
            end
            if now and ui.bigWidth(now.title) <= room then
                ui.big(target, x, y, now.title, ui.theme.ink)
                y = y + 3
            else
                y = y + ui.wrappedText(target, x, y, now and now.title or "Off the air", room, 2,
                    ui.theme.ink)
            end
            if now then
                ui.text(target, x, y, ui.truncate(now.artist or "", room), ui.theme.muted)
                scene:hotspot("by:now", x, y, room, 1)
                y = y + 1
                if now.uploader_name and not radio then
                    ui.text(target, x, y, ui.truncate("From " .. now.uploader_name, room),
                        ui.theme.muted)
                    y = y + 1
                end
            end
            if now and now.kind == "song" and now.track_id and not radio and not here then
                local loved = app:loved(now.track_id)
                ui.text(target, x, y, loved and "\3 Loved" or "\3 Love it",
                    loved and colors.red or ui.theme.muted)
                scene:hotspot("heart", x, y, 9, 1)
            elseif radio and radio.giveaway then
                ui.box(target, x, top + 6, room, 2, colors.yellow,
                    { lip = ui.lipOf(colors.yellow) })
                ui.text(target, x + 1, top + 6, ui.truncate((room >= 40 and "Giveaway! " or "") .. "Call "
                    .. radio.giveaway.number .. ", " .. music.clock(radio.giveaway.closes_in_ms)
                    .. " left", room - 2), colors.black, colors.yellow)
            elseif radio and radio.winner and radio.winner.name then
                ui.text(target, x, top + 7, ui.truncate(radio.winner.name .. " won "
                    .. util.money(radio.winner.prize, config.currency), room), colors.yellow)
            elseif radio and radio.special then
                ui.text(target, x, top + 7, ui.truncate(radio.special, room), ui.theme.accent)
            end
            if now then
                local position = shared.playing and (util.nowMs() - shared.playing.started)
                    or now.position_ms or 0
                position = math.max(0, math.min(now.length_ms or 0, position))
                local total, at = music.clock(now.length_ms), last - 5
                ui.text(target, 2, at, music.clock(position), ui.theme.muted)
                ui.progress(target, 8, at, width - 14, position,
                    math.max(1, now.length_ms or 1), tint, ui.theme.panel)
                ui.text(target, width - #total, at, total, ui.theme.muted)
            end
        elseif shared.server_down then
            ui.empty(target, top, last - 4, "The Music Server is off", next(state.offline)
                and "The songs you downloaded are on the Music tab"
                or "Songs you download with FoxyMusic+ play even then")
        else
            ui.empty(target, top, last - 4, player.notice or "Nothing playing",
                "Pick a song on Music, or a station on Radio")
        end
        local warning = shared.error and tostring(shared.error)
            or #speakers == 0 and "No speaker attached: put one beside this computer"
        if warning then
            ui.center(target, last - 3, ui.truncate(warning, width - 2), ui.theme.warning)
        else
            ui.center(target, last - 3, "Volume " .. math.floor(volume / 3 * 100 + 0.5) .. "%",
                ui.theme.muted)
        end
        local live, idle = player.mode == "radio" or player.mode == "station",
            player.mode == nil or player.mode == "idle"
        local buttons = {
            { "previous", "\17\17", live or idle },
            { player.paused and "resume" or "pause", player.paused and "\16" or "||", idle },
            { "next", "\16\16", live or idle }, { "stop", "Stop", idle },
            { "quieter", "-", player.mode == nil }, { "louder", "+", player.mode == nil },
        }
        local each = math.floor((width - 1) / #buttons)
        for index, button in ipairs(buttons) do
            scene:button(button[1], 2 + (index - 1) * each, last - 1, each - 1, 2, button[2],
                { background = index == 2 and ui.theme.accent or ui.theme.panel,
                    foreground = index == 2 and ui.inkOn(ui.theme.accent) or ui.theme.ink,
                    disabled = button[3] })
        end
        local action = scene:wait({ tickRate = 1, scroll = true })
        if action == "back" or musicui.leaving(action) then return action end
        if action == "__terminate" then return "stop" end
        local step = (action == "louder" and 0.5) or (action == "quieter" and -0.5) or nil
        if action == "by:now" and now then
            local result = app:credits(now)
            if musicui.leaving(result) then return result end
        elseif action == "heart" and now then
            app:heart(now)
        elseif step and here then
            state.volume = math.max(0, math.min(3, volume + step))
            save()
        elseif step then
            control("volume", { volume = math.max(0, math.min(3, volume + step)) })
        elseif action and action ~= "now" and not action:match("^__") then
            if here then kept.control(action) else control(action) end
        end
    end
end

-- Pieces of a song going up or coming down, big enough to see from the sofa.
local function working(title, name)
    return function(done, total)
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, title, name, util.formatClock())
        local y = math.floor(height / 2) - 2
        ui.centerBig(target, y, math.floor(done / math.max(1, total) * 100) .. "%",
            ui.theme.accent, nil, 2)
        ui.progress(target, 4, y + 5, width - 6, done, total, ui.theme.accent, ui.theme.panel)
    end
end

-- Keeping a song here, with how far along it is.
local function download(track)
    local show = working("Downloading", track.title)
    show(0, 1)
    local entry, err = kept.download(track.track_id, show)
    if entry then
        say("success", "Downloaded", entry.title .. " plays even when the Music Server is off")
    else
        say("error", "Not downloaded", err)
    end
end

-- FoxyOS 18.4: every song as a list, and the songs downloaded here -- from
-- Me, and the Music tab itself while the Music Server is off. FoxyOS 19: one
-- list that goes on as it is scrolled, with the search on the page.
local SORTS = { { "new", "Newest" }, { "title", "A to Z" }, { "popular", "Popular" },
    { "kept", "Downloaded" } }
local function libraryPage(app)
    local block = musicui.block
    local down = shared.server_down
    local page, pages, songs = 1, 1, {}
    local field = not down and ui.field({ maxLength = 20, mode = "text",
        placeholder = "Search songs" }) or nil
    if field then field.auto = true end
    local function lines(from)
        local list = {}
        for index = from, #songs do list[#list + 1] = block.song("all", index, songs) end
        return list
    end
    local function fetch()
        local listed = ask("MUSIC_LIBRARY", { query = field and util.trim(field.value) or "",
            sort = view.sort, page = page, per_page = 40 })
        if not listed then return false end
        pages = listed.pages
        local from = #songs + 1
        for _, track in ipairs(listed.tracks) do songs[#songs + 1] = track end
        return from
    end
    local function chips()
        return { kind = "text", height = 2, draw = function(_, scene, y)
            local x = 2
            for _, sort in ipairs(SORTS) do
                if sort[1] ~= "kept" or next(state.offline)
                    or (shared.player and shared.player.offline) then
                    local on = view.sort == sort[1]
                    ui.text(target, x, y, sort[2], on and ui.theme.accent or ui.theme.muted)
                    if on then
                        ui.text(target, x, y + 1, string.rep("\131", #sort[2]), ui.theme.accent)
                    end
                    scene:hotspot("sort:" .. sort[1], x, y, #sort[2] + 1, 2)
                    app.handlers["sort:" .. sort[1]] = function()
                        view.sort = sort[1]
                        return "refresh"
                    end
                    x = x + #sort[2] + 2
                end
            end
        end }
    end
    return app:feed({ title = down and "Downloaded" or "Every song", back = not down,
        tab = down and "music" or nil, subtitle = down and "The Music Server is off" or nil,
        field = field, over = function()
            if shared.server_down ~= down then return "tab:music" end
        end, build = function()
            page, pages, songs = 1, 1, {}
            local list = down and {} or { chips() }
            if down or view.sort == "kept" then
                local words = field and util.trim(field.value):lower() or ""
                for _, track in ipairs(kept.list()) do
                    if (track.title .. " " .. track.artist):lower():find(words, 1, true) then
                        songs[#songs + 1] = track
                    end
                end
                if #songs == 0 then
                    list[#list + 1] = block.text(words ~= "" and "No songs match that"
                        or shared.player and shared.player.offline
                        and "Nothing downloaded yet. Tap \25 beside a song to keep it here."
                        or "Nothing downloaded. Offline Listening comes with FoxyMusic+.")
                end
            else
                if not fetch() then return list, "The Music Server is not answering" end
                if #songs == 0 then
                    list[#list + 1] = block.text(util.trim(field.value) ~= ""
                        and "No songs match that"
                        or "The library is empty. Upload the first song!")
                end
            end
            for _, line in ipairs(lines(1)) do list[#list + 1] = line end
            return list
        end, more = function()
            if down or view.sort == "kept" or page >= pages then return nil end
            page = page + 1
            local from = fetch()
            return from and lines(from) or nil
        end })
end

-- FoxyOS 18.2: the Radio app, on a computer. FoxyOS 19: the dial on the left,
-- and on the right the State Radios, today's Featured station and the Radio+
-- stations saved on this player.
local dial = { LOW = 875, HIGH = 1080, list = { offset = 0 } }

function dial.label(frequency)
    return string.format("%d.%d", math.floor(frequency / 10), frequency % 10)
end

function dial.saved(stationId)
    for index, id in ipairs(state.saved_stations or {}) do
        if id == stationId then return index end
    end
end

-- The dial in a column `room` wide: the frequency, what is on it, the slider
-- and the steps.
function dial.draw(scene, x, y, room, bottom, frequency, found, reachable)
    local tint = found and music.color(found.color) or ui.theme.muted
    local words = dial.label(frequency)
    local scale = ui.bigWidth(words, 2) <= room and bottom - y >= 13 and 2 or 1
    ui.big(target, x + math.floor((room - ui.bigWidth(words, scale)) / 2), y, words,
        found and tint or ui.theme.ink, scale)
    y = y + 2 * scale + 1
    if found then
        local ink, saved = ui.inkOn(tint), dial.saved(found.station_id)
        ui.box(target, x, y, room, 3, tint)
        ui.text(target, x + 1, y, ui.truncate(found.name, room - 4), ink, tint)
        ui.text(target, x + 1, y + 1, ui.truncate(found.now and found.now.title
            or (found.on_air and "Static" or "Off the air"), room - 2), ink, tint)
        ui.text(target, x + 1, y + 2, ui.truncate(found.now and found.now.artist or "",
            room - 2), ink, tint)
        if found.plus then
            ui.text(target, x + room - 2, y, "\3", saved and ink or ui.lipOf(tint), tint)
            scene:hotspot("save", x + room - 4, y, 4, 2)
        end
    else
        local line = reachable and "Static. Nobody here" or "No Music Server"
        ui.text(target, x + math.floor((room - #line) / 2), y + 1, line, reachable
            and ui.theme.muted or ui.theme.warning)
    end
    y = bottom - 4
    local at = math.floor((frequency - dial.LOW) / (dial.HIGH - dial.LOW) * (room - 1) + 0.5)
    ui.fill(target, x, y, room, 2, ui.theme.panel)
    for column = 0, room - 1 do
        local value = dial.LOW + math.floor(column * (dial.HIGH - dial.LOW) / (room - 1) + 0.5)
        if column == at then
            ui.fill(target, x + column, y, 1, 2, found and tint or ui.theme.accent)
        else
            ui.text(target, x + column, y, column % 5 == 0 and "\149" or "'", ui.theme.muted,
                ui.theme.panel)
        end
        scene:hotspot("dial:" .. value, x + column, y, 1, 2)
    end
    local quarter = math.floor((room - 3) / 4)
    for index, step in ipairs({ { "down10", "\17\17" }, { "down", "\17" }, { "up", "\16" },
        { "up10", "\16\16" } }) do
        scene:button(step[1], x + (index - 1) * (quarter + 1), bottom - 1,
            index == 4 and (room - 3 * (quarter + 1)) or quarter, 2, step[2],
            { background = ui.theme.panel, flash = false })
    end
end

local function radioPage(app)
    local tuned, favorites, asked = nil, nil, 0
    while running do
        local width = target.getSize()
        local player = shared.player or {}
        local frequency = player.frequency or state.frequency or 984
        if util.nowMs() - asked > 2500 then
            tuned = ask("MUSIC_TUNE", { frequency = frequency })
            favorites = ask("MUSIC_FAVORITES", { saved = state.saved_stations or {} })
            asked = util.nowMs()
        end
        ui.clear(target)
        local scene = ui.scene(target)
        local top, bottom = app:chrome(scene, "Radio", { tab = "radio" })
        local found = tuned and tuned.station
        local wide = width >= 46
        local room = wide and math.floor(width / 2) - 2 or width - 2
        dial.draw(scene, 2, top, room, bottom, frequency, found, tuned ~= nil)
        if wide then
            local rows, x = {}, room + 4
            local function station(entry, id, kind)
                rows[#rows + 1] = { id = id, name = entry.name, color = music.color(entry.color),
                    kind = kind, line = entry.giveaway and ("Giveaway! " .. entry.giveaway.number)
                        or entry.now and entry.now.title or "Off the air" }
            end
            for _, radio in ipairs(favorites and favorites.radios or {}) do
                station(radio, "radio:" .. radio.radio_id, "State")
            end
            if favorites and favorites.featured then
                station(favorites.featured, "station:" .. favorites.featured.station_id, "Today")
            end
            for _, saved in ipairs(favorites and favorites.saved or {}) do
                station(saved, "station:" .. saved.station_id, "\3")
            end
            scene:list({ items = rows, top = top, bottom = bottom, pitch = 3, gap = 1,
                state = dial.list, draw = function(row, _, y, across)
                    scene:row(row.id, x, y, across - x, { avatar = row.name, color = row.color,
                        title = row.name, detail = row.line, right = row.kind,
                        rightInk = row.kind == "\3" and colors.red or ui.theme.muted })
                end })
            if #rows == 0 then
                ui.wrappedText(target, x, top, favorites and "No stations yet. Save the ones you"
                    .. " find with their heart." or "The Music Server is not answering",
                    width - x, 4, ui.theme.muted)
            end
        end
        local action = scene:wait({ tickRate = 1 })
        if musicui.leaving(action) then return action end
        if action == "__terminate" then return "stop" end
        if action == "now" then
            local result = nowPage(app)
            if musicui.leaving(result) then return result end
        end
        local moves = { down10 = -10, down = -1, up = 1, up10 = 10 }
        local dialed = tonumber(action and action:match("^dial:(%d+)$"))
        local radioId = action and action:match("^radio:(.+)$")
        local stationId = action and action:match("^station:(.+)$")
        if moves[action] or dialed then
            local value = dialed or frequency + moves[action]
            if value < dial.LOW then value = dial.HIGH end
            if value > dial.HIGH then value = dial.LOW end
            state.frequency = value
            save()
            control("tune", { frequency = value })
            asked = 0
        elseif action == "save" and found then
            state.saved_stations = state.saved_stations or {}
            local index = dial.saved(found.station_id)
            if index then table.remove(state.saved_stations, index)
            elseif #state.saved_stations < 20 then
                state.saved_stations[#state.saved_stations + 1] = found.station_id
            end
            save()
            asked = 0
        elseif radioId then
            control("radio", { radio_id = radioId })
            asked = 0
        elseif stationId then
            control("station", { station_id = stationId })
            asked = 0
        end
    end
end

-- FoxyOS 18.4: every song has a genre -- one there is, or a new one.
local function chooseGenre()
    local listed = ask("MUSIC_GENRES", {})
    local genres = listed and listed.genres or {}
    while running do
        local picked = ui.choose(target, { title = "Its genre", hint = "One there is, or a new one",
            items = genres, more = { id = "new", label = "New" },
            empty = { "No genres yet", "Make the first one." }, row = function(genre)
                return { slim = true, title = genre.name, mark = ui.avatarColor(genre.name),
                    right = genre.songs .. (genre.songs == 1 and " song" or " songs") }
            end })
        if not picked then return nil end
        if picked ~= "new" then return picked.name end
        local typed = ui.input(target, "New genre", { maxLength = 16, minLength = 2,
            mode = "text", placeholder = "Lo-fi, Sea Shanty..." })
        if typed and #util.trim(typed) >= 2 then return util.trim(typed) end
    end
end

-- Uploading a song dropped on this screen, or kept on a disk.
local function uploadBody(name, body)
    local values = ui.form(target, { title = "Upload a song", hint = name, submit = "Next",
        fields = {
            { id = "title", label = "Title", mode = "text", maxLength = 28,
                value = music.titleFrom(name) },
            { id = "artist", label = "Artist, or artists: Ana, Kit & Noa", mode = "text",
                maxLength = 40 },
        } })
    if not values then return end
    local genre = chooseGenre()
    if not genre then return end
    local show = working("Uploading", values.title)
    show(0, 1)
    local began, err = ask("MUSIC_UPLOAD_BEGIN", { title = values.title, artist = values.artist,
        size = #body, genre = genre }, 8)
    if not began then
        say("error", "Not uploaded", err)
        return
    end
    local ok, putError = music.upload(began.plan, body, CLOUD, show)
    if not ok then
        say("error", "Not uploaded", putError)
        return
    end
    local done, doneError = ask("MUSIC_UPLOAD_DONE", { upload_id = began.upload_id }, 8)
    if done then
        say("success", "In the library", done.track.title .. ", credited to "
            .. tostring(done.track.uploader_name))
    else
        say("error", "Not uploaded", doneError)
    end
end

local function diskSongs()
    local found = {}
    for _, name in ipairs(fs.list("/")) do
        if name:match("^disk%d*$") and fs.isDir("/" .. name) then
            for _, file in ipairs(fs.list("/" .. name)) do
                if music.isAudio(file) then found[#found + 1] = "/" .. name .. "/" .. file end
            end
        end
    end
    table.sort(found)
    return found
end

-- Signing out: this Music Player stops being anybody's.
local function signOut()
    if not ui.confirm(target, "Sign out", "This Music Player stops being yours and goes"
        .. " quiet. Songs downloaded on it go too.", "Sign out", "Stay") then return nil end
    ask("MUSIC_BYE", {})
    kept.clear()
    shared.here = nil
    state.player_token, state.owner_name = nil, nil
    save()
    running = false
    changed()
    return "stop"
end

-- FoxyOS 18.4: from Me.
local function uploadPage(app)
    local me, list = nil, { offset = 0 }
    while running do
        local width = target.getSize()
        me = me or ask("MUSIC_ME", {})
        ui.clear(target)
        local scene = ui.scene(target)
        local top, last = app:chrome(scene, "Upload a song", { back = true })
        ui.box(target, 2, top, width - 2, 5, ui.theme.panel)
        ui.center(target, top + 1, "Drop a .dfpwm file here", ui.theme.ink, ui.theme.panel)
        ui.center(target, top + 2, "or put a disk of them in a drive", ui.theme.muted,
            ui.theme.panel)
        ui.center(target, top + 3, "Songs are DFPWM1a, and credited to you", ui.theme.muted,
            ui.theme.panel)
        local y = top + 6
        local function fact(label, value)
            ui.text(target, 2, y, label, ui.theme.muted)
            value = ui.truncate(value, width - #label - 4)
            ui.text(target, width - #value, y, value, ui.theme.ink)
            y = y + 1
        end
        if me then
            fact("Uploads today", me.uploads_limit and (me.uploads .. " of " .. me.uploads_limit)
                or "No limit")
            fact("Songs played today", me.plays_limit and (me.plays .. " of " .. me.plays_limit)
                or "No limit")
        end
        if next(state.offline) then
            fact("Kept on this computer", #kept.list() .. " songs, "
                .. util.sizeText(kept.bytes()))
        end
        local songs, rows = diskSongs(), {}
        for index, path in ipairs(songs) do
            rows[index] = { id = "disk:" .. index, title = path:gsub("^/", ""), right = "\24" }
        end
        scene:rows(rows, { top = y + 1, bottom = last, state = list, slim = true })
        local action = scene:wait({ files = true, tickRate = 5 })
        if action == "back" or musicui.leaving(action) then return action end
        if action == "__terminate" then return "stop" end
        if action == "now" then
            local result = nowPage(app)
            if musicui.leaving(result) then return result end
        end
        local diskIndex = tonumber(action and action:match("^disk:(%d+)$"))
        if action == "__files" then
            local ok, files = pcall(function() return scene.dropped.getFiles() end)
            for _, file in ipairs(ok and files or {}) do
                local name = file.getName and file.getName() or "song.dfpwm"
                local body = file.readAll and file.readAll() or ""
                pcall(file.close)
                if music.isAudio(name) then
                    uploadBody(name, body)
                else
                    say("error", "Not a song", "Songs are .dfpwm files")
                end
            end
            me = nil
        elseif diskIndex and songs[diskIndex] then
            local file = fs.open(songs[diskIndex], "rb")
            local body = file and file.readAll() or ""
            if file then file.close() end
            uploadBody(songs[diskIndex], body)
            me = nil
        elseif action == "__tick" then
            me = nil
        end
    end
end

-- FoxyOS 18.4: the Music app's tabs -- Music, Search, Me -- and the Radio
-- tab of its own. What is playing is along the top: Now Playing is a tap away.
local function screenLoop()
    while running and not musicui do
        header("Finishing the update")
        ui.empty(target, 5, select(2, target.getSize()) - 1, "Nearly there", "Part of FoxyOS "
            .. tostring(config.version) .. " is not on this Music Player yet. It is being"
            .. " fetched, and the player restarts when it is here.")
        sleep(5)
    end
    if not running then return end
    local app
    app = musicui.new({
        ui = ui, util = util, colors = colors, target = target, accent = ui.theme.accent,
        running = function() return running end,
        ask = function(action, payload) return ask(action, payload) end,
        nowPage = nowPage,
        current = function()
            local player = shared.here and kept.view() or shared.player
            local now = player and player.now
            if not now then
                return { where = shared.server_down and "The Music Server is off"
                    or "Nothing playing" }
            end
            return { title = now.title, artist = now.artist, paused = player.paused }
        end,
        play = function(trackId, queue, playlistId)
            -- With the Music Server off, what plays is what is kept here.
            if shared.server_down then
                if kept.allowed() then
                    kept.play(trackId, queue)
                    return true
                end
                say("error", "Not confirmed", "FoxyMusic+ has to be confirmed by the Music"
                    .. " Server at least every " .. OFFLINE_DAYS .. " days")
                return false
            end
            return control("play", { track_id = trackId, queue = queue,
                playlist_id = playlistId }) ~= nil
        end,
        -- + queues a song; an arrow keeps one here (FoxyMusic+), a dot is one kept.
        marks = function(track)
            local list = shared.server_down and {} or { { key = "add", label = "+" } }
            local canKeep = not shared.server_down and shared.player and shared.player.offline
            if canKeep or kept.get(track.track_id) then
                list[#list + 1] = { key = "keep", label = kept.get(track.track_id) and "\7" or "\25" }
            end
            return list
        end,
        mark = function(key, track)
            if key == "add" then
                if control("add", { track_id = track.track_id }) then
                    say("success", "Queued", track.title .. " is up next")
                end
            elseif kept.get(track.track_id) then
                if ui.confirm(target, "Remove download", track.title .. " stays in the library.",
                    "Remove", "Keep") then kept.remove(track.track_id) end
            else
                download(track)
            end
        end,
        meButtons = {
            { id = "downloads", label = "Every song", run = libraryPage },
            { id = "upload", label = "Upload a song", run = uploadPage },
            { id = "signout", label = "Sign out", run = function() return signOut() end },
        },
        tabs = { { id = "radio", label = "Radio", page = radioPage } },
        offline = function() return shared.server_down end,
        offlinePage = libraryPage,
    })
    app:run("music")
    running = false
end

local function updateLoop()
    while running do
        net.autoUpdate(config, "musicplayer", ROOT, nil,
            { programVersion = PROGRAM_VERSION })
        sleep(15)
    end
end

if rawget(_G, "PUMPE_TEST_MODE") == "music_player" then
    return { state = state, shared = shared, kept = kept, signIn = signIn, tickOnce = tickOnce,
        audioStep = audioStep, screenLoop = screenLoop, drawMonitor = drawMonitor,
        stop = function() running = false end, running = function() return running end }
end

if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end
ui.boot(target, "Music Player", (ui.osLabel and ui.osLabel(config) or "FoxyOS"))
net.autoUpdate(config, "musicplayer", ROOT, nil,
    { force = true, programVersion = PROGRAM_VERSION })
net.openModems()

while true do
    running = true
    if not signIn() then break end
    parallel.waitForAny(tickLoop, audioLoop, monitorLoop, screenLoop, updateLoop)
    music.stop(speakers)
    if state.player_token then break end
end
ui.clear(target)
print("Music Player stopped.")
