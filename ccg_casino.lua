-- CCG Casino, FoxyOS 17.
-- An Advanced Computer with a wireless or Ender modem, an Advanced Monitor,
-- and -- if it is to make a sound -- speakers.
--
-- A casino table: Roulette, Blackjack, Heads or Tails and Poker, dealt by
-- the CCG Server and played from the CCG app. It belongs to a company, and
-- whoever owns the company runs it from the app's My Casino tab: the game,
-- Auto, the dealer, the music. The monitor is only a display -- nothing is
-- pressed on it -- and the computer's own screen is where it is set up: a
-- Foxy sign-in, a company, a name. That name is in the top left corner of
-- the monitor, so a casino with several tables can tell them apart.
--
-- Music: drop .mid files onto this computer's screen and they are kept in
-- its music folder; the app plays them through the speakers, and they go
-- quieter while a game is on. FoxyOS 17: MIDI from the owner's FoxyCloud,
-- and DFPWM -- songs and radios from the Music Library -- while the owner
-- has FoxyCloud+.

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

local TEST_MODE = rawget(_G, "PUMPE_TEST_MODE")
local devicePath = fs.combine(ROOT, "ccg_casino.dat")
local musicDir = fs.combine(ROOT, "music")
local device = util.loadTable(devicePath, {})
local running = true
local screen = term.current()

local ccg = net.client({
    protocol = config.ccg_protocol or "PUMPE_CCG_V1",
    hostname = config.ccg_hostname or "CCG_SERVER",
})
local bank = net.client(config)

local function saveDevice() util.saveTable(devicePath, device) end
local function now() return util.nowMs() end

-- Drawing ------------------------------------------------------------------------------------
-- FoxyOS 19: the letters, boxes and circles are lib/ui's, the same as
-- everywhere else.

local draw = {}

-- Cards: 1..52, rank 2..14 (J Q K A), suit 1..4 (hearts diamonds clubs
-- spades). 0 is face down.
draw.SUITS = { string.char(3), string.char(4), string.char(5), string.char(6) }
draw.RANKS = { [11] = "J", [12] = "Q", [13] = "K", [14] = "A" }
function draw.rankOf(card) return (card - 1) % 13 + 2 end
function draw.suitOf(card) return math.floor((card - 1) / 13) + 1 end
function draw.label(card)
    local rank = draw.rankOf(card)
    return (draw.RANKS[rank] or tostring(rank)), draw.SUITS[draw.suitOf(card)],
        draw.suitOf(card) <= 2 and colors.red or colors.black
end

-- A card 5 wide and 4 tall, or 3 by 2 when `small`. `fresh` lights it: it has
-- just been dealt.
function draw.card(target, x, y, card, small, fresh)
    local w, h = small and 3 or 5, small and 2 or 4
    if card == 0 then
        ui.box(target, x, y, w, h, colors.blue)
        if small then
            ui.text(target, x + 1, y, "\127", colors.lightBlue, colors.blue)
        else
            ui.text(target, x + 1, y + 1, "\127\127\127", colors.lightBlue, colors.blue)
            ui.text(target, x + 1, y + 2, "\127\127\127", colors.lightBlue, colors.blue)
        end
        return
    end
    local rank, suit, ink = draw.label(card)
    local face = fresh and colors.yellow or colors.white
    if small then
        ui.fill(target, x, y, w, h, face)
        ui.text(target, x, y, rank, ink, face)
        ui.text(target, x + w - 1, y + 1, suit, ink, face)
    else
        ui.box(target, x, y, w, h, face)
        ui.text(target, x + 1, y, rank, ink, face)
        ui.text(target, x + 2, y + 1, suit, ink, face)
        ui.text(target, x + 2, y + 2, suit, ink, face)
        ui.text(target, x + w - 1 - #rank, y + h - 1, rank, ink, face)
    end
end

-- A row of cards, overlapping when there is not room for them side by side.
function draw.hand(target, x, y, cards, small, room, freshFrom)
    local w = small and 3 or 5
    local step = w + 1
    if #cards > 1 and (#cards - 1) * step + w > room then
        step = math.max(1, math.floor((room - w) / (#cards - 1)))
    end
    for index, card in ipairs(cards) do
        draw.card(target, x + (index - 1) * step, y, card, small,
            freshFrom and index >= freshFrom)
    end
end

function draw.money(value)
    return util.money(value or 0, config.currency)
end

-- The colours of the games, on the wheel and in their headers.
draw.GAME = {
    roulette = { color = colors.green, ink = colors.black, mark = "0-36", short = "Roulette" },
    blackjack = { color = colors.blue, ink = colors.white, mark = "21", short = "Blackjack" },
    heads_tails = { color = colors.yellow, ink = colors.black, mark = "H-T", short = "Coin",
        long = "Heads or tails" },
    poker = { color = colors.purple, ink = colors.white, mark = "A-K", short = "Poker" },
    trivia = { color = colors.cyan, ink = colors.black, mark = "A-D", short = "Trivia" },
}
function draw.game(id) return draw.GAME[id] or draw.GAME.roulette end

-- FoxyOS 18.1: Trivia's four answers, each in its own colour.
draw.ANSWERS = {
    { letter = "A", color = colors.red, ink = colors.white },
    { letter = "B", color = colors.blue, ink = colors.white },
    { letter = "C", color = colors.yellow, ink = colors.black },
    { letter = "D", color = colors.green, ink = colors.black },
}

-- Roulette's wheel, in the order the pockets go round it (single zero).
draw.WHEEL = { 0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5,
    24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26 }
draw.RED = {}
for _, number in ipairs({ 1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32,
    34, 36 }) do draw.RED[number] = true end
function draw.pocketColor(number)
    if number == 0 then return colors.green end
    return draw.RED[number] and colors.red or colors.black
end

-- Easing: fast, then slowing to a stop.
function draw.easeOut(x)
    x = math.max(0, math.min(1, x))
    return 1 - (1 - x) ^ 3
end

-- Sound -------------------------------------------------------------------------------------
-- Every speaker attached, taking turns, so more notes can sound at once: a
-- speaker plays a handful a tick. Game sounds are short note patterns, each
-- note at a time after the event, played by soundLoop.

local sound = { speakers = {}, at = 1, queue = {} }

function sound.find()
    sound.speakers = {}
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "speaker" then
            sound.speakers[#sound.speakers + 1] = peripheral.wrap(name)
        end
    end
    return #sound.speakers
end

function sound.note(instrument, volume, pitch)
    local count = #sound.speakers
    if count == 0 then return false end
    local speaker = sound.speakers[sound.at]
    sound.at = sound.at % count + 1
    local ok, played = pcall(speaker.playNote, instrument,
        math.max(0, math.min(3, volume)), math.max(0, math.min(24, math.floor(pitch + 0.5))))
    return ok and played ~= false
end

-- { milliseconds after, instrument, volume, pitch }
sound.EFFECTS = {
    wheel = { { 0, "pling", 1, 10 }, { 120, "pling", 1, 14 }, { 240, "pling", 1, 17 } },
    stop = { { 0, "bell", 1.6, 12 }, { 150, "bell", 1.6, 16 }, { 300, "bell", 1.8, 19 } },
    bets_open = { { 0, "chime", 1.2, 12 }, { 100, "chime", 1.2, 16 }, { 200, "chime", 1.2, 19 } },
    chip = { { 0, "hat", 1.4, 20 }, { 70, "hat", 1.2, 15 }, { 130, "hat", 1, 18 } },
    deal = { { 0, "snare", 0.7, 22 } },
    card = { { 0, "snare", 0.7, 22 } },
    spin = { { 0, "basedrum", 1.2, 6 } },
    flip = { { 0, "bell", 1.2, 20 }, { 100, "bell", 1, 24 } },
    reveal = { { 0, "chime", 1.3, 14 }, { 120, "chime", 1.3, 19 } },
    bust = { { 0, "bass", 1.6, 6 }, { 180, "bass", 1.6, 2 } },
    sit = { { 0, "pling", 1, 16 }, { 90, "pling", 1, 21 } },
    control = { { 0, "bit", 1, 12 }, { 100, "bit", 1, 17 } },
    win = { { 0, "bell", 2, 6 }, { 130, "bell", 2, 10 }, { 260, "bell", 2, 13 },
        { 390, "bell", 2.4, 18 }, { 520, "chime", 2, 18 } },
    lose = { { 0, "bass", 1.6, 10 }, { 220, "bass", 1.6, 7 }, { 440, "bass", 1.8, 3 } },
    tick = { { 0, "hat", 0.8, 14 } },
}

function sound.effect(name)
    local effect = sound.EFFECTS[name]
    if not effect or #sound.speakers == 0 then return end
    local at = now()
    for _, step in ipairs(effect) do
        sound.queue[#sound.queue + 1] = { at = at + step[1], instrument = step[2],
            volume = step[3], pitch = step[4] }
    end
end

-- Music: MIDI ---------------------------------------------------------------------------------
-- A Standard MIDI File, read into a list of notes: when (seconds), which of
-- the speaker's instruments, its pitch (the speaker's 0 to 24) and how loud.
-- General MIDI's instruments go to the nearest the speaker has; channel 10
-- is drums. A note out of an instrument's two octaves is moved by octaves
-- into them, so a tune keeps its shape.

local midi = { MAX_NOTES = 40000 }

-- The MIDI note each instrument's pitch 0 is.
midi.BASE = { harp = 54, bass = 30, didgeridoo = 30, guitar = 42, flute = 66, bell = 78,
    chime = 78, xylophone = 78, iron_xylophone = 54, cow_bell = 66, bit = 54, banjo = 54,
    pling = 54, basedrum = 54, snare = 54, hat = 54 }

function midi.instrument(program, channel, note)
    if channel == 9 then
        if note == 35 or note == 36 or note == 41 or note == 43 or note == 45 then
            return "basedrum", 6
        elseif note == 38 or note == 40 or note == 37 or note == 39 then
            return "snare", 12
        end
        return "hat", 18
    end
    local group = math.floor(program / 8)
    local names = { [0] = "harp", "bell", "flute", "guitar", "bass", "flute", "harp", "bit",
        "flute", "flute", "bit", "pling", "chime", "banjo", "iron_xylophone", "snare" }
    if program == 13 then return "xylophone" end
    return names[group] or "harp"
end

function midi.parse(data, yield)
    local pos = 1
    local function byte()
        local value = data:byte(pos)
        if not value then error("the file ends early", 0) end
        pos = pos + 1
        return value
    end
    local function u16() return byte() * 256 + byte() end
    local function u32() return u16() * 65536 + u16() end
    local function varlen()
        local value = 0
        for _ = 1, 4 do
            local b = byte()
            value = value * 128 + b % 128
            if b < 128 then return value end
        end
        return value
    end
    if data:sub(1, 4) ~= "MThd" then error("that is not a MIDI file", 0) end
    pos = 5
    local headerLength = u32()
    local _, tracks, division = u16(), u16(), u16()
    pos = 9 + headerLength
    if division >= 32768 or division == 0 then division = 96 end
    local events, tempos = {}, { { tick = 0, us = 500000 } }
    for _ = 1, tracks do
        if pos > #data - 8 then break end
        if data:sub(pos, pos + 3) ~= "MTrk" then break end
        pos = pos + 4
        local stop = u32() + pos
        local tick, channelStatus, programs = 0, nil, {}
        while pos < stop do
            tick = tick + varlen()
            local status = data:byte(pos)
            if not status then break end
            if status >= 128 then
                pos = pos + 1
                if status < 240 then channelStatus = status end
            else
                status = channelStatus
                if not status then break end
            end
            if status == 255 then
                local kind = byte()
                local length = varlen()
                if kind == 81 and length == 3 then
                    tempos[#tempos + 1] = { tick = tick,
                        us = data:byte(pos) * 65536 + data:byte(pos + 1) * 256 + data:byte(pos + 2) }
                end
                pos = pos + length
                if kind == 47 then break end
            elseif status == 240 or status == 247 then
                pos = pos + varlen()
            else
                local kind, channel = math.floor(status / 16), status % 16
                if kind == 9 then
                    local note, velocity = byte(), byte()
                    if velocity > 0 and #events < midi.MAX_NOTES then
                        events[#events + 1] = { tick = tick, channel = channel, note = note,
                            velocity = velocity, program = programs[channel] or 0 }
                    end
                elseif kind == 12 then
                    programs[channel] = byte()
                elseif kind == 13 then
                    pos = pos + 1
                elseif kind >= 8 then
                    pos = pos + 2
                end
            end
            if yield and #events % 500 == 0 then yield() end
        end
        pos = stop
    end
    table.sort(tempos, function(a, b) return a.tick < b.tick end)
    table.sort(events, function(a, b) return a.tick < b.tick end)
    -- Ticks to seconds, through every change of tempo.
    local notes, tempoAt, seconds, lastTick, us = {}, 1, 0, 0, tempos[1].us
    for _, event in ipairs(events) do
        while tempos[tempoAt + 1] and tempos[tempoAt + 1].tick <= event.tick do
            local nextTempo = tempos[tempoAt + 1]
            seconds = seconds + (nextTempo.tick - lastTick) * us / division / 1000000
            lastTick, us, tempoAt = nextTempo.tick, nextTempo.us, tempoAt + 1
        end
        local when = seconds + (event.tick - lastTick) * us / division / 1000000
        local instrument, fixed = midi.instrument(event.program, event.channel, event.note)
        local pitch = fixed or (event.note - (midi.BASE[instrument] or 54))
        while pitch < 0 do pitch = pitch + 12 end
        while pitch > 24 do pitch = pitch - 12 end
        notes[#notes + 1] = { t = when, instrument = instrument, pitch = pitch,
            loud = event.velocity / 127 }
    end
    return notes
end

-- The songs this computer has.
function midi.library()
    local names = {}
    if fs.exists(musicDir) and fs.isDir(musicDir) then
        for _, name in ipairs(fs.list(musicDir)) do
            if name:lower():match("%.midi?$") then names[#names + 1] = name end
        end
    end
    table.sort(names)
    return names
end

function midi.notes(data)
    local ok, notes = pcall(midi.parse, data or "", function()
        os.queueEvent("ccg_midi_yield")
        os.pullEvent("ccg_midi_yield")
    end)
    if not ok then return nil, tostring(notes) end
    return notes
end

function midi.load(name)
    local path = fs.combine(musicDir, fs.getName(tostring(name or "")))
    if not fs.exists(path) then return nil, "No such song here" end
    local file = fs.open(path, "rb")
    if not file then return nil, "Cannot read it" end
    local data = file.readAll()
    file.close()
    return midi.notes(data)
end

-- FoxyOS 17: a song in the owner's FoxyCloud, fetched from the Cloud Servers
-- with the ticket My Casino sent, and kept only in memory.
function midi.fromCloud(plan)
    if not (net.cloud and net.cloud.get) then return nil, "This console needs an update" end
    local data, err = net.cloud.get(plan, config.cloud_protocol or "PUMPE_CLOUD_V1")
    if not data then return nil, err end
    return midi.notes(data)
end

-- The display ----------------------------------------------------------------------------------
-- The monitor shows the table as the CCG Server last described it, moving
-- on between polls: the wheel turns, the ball runs, the coin flips, all
-- worked out from how far into each step the table is. Drawn into a hidden
-- window and shown whole, so nothing flickers.

local show = { table = nil, at = 0, online = false, seq = nil, reel = 0, roll = 0,
    counts = {}, fresh = {}, ticked = nil, frame = 0 }

-- Milliseconds left of a timed part of the view, as of now.
function show.left(view, field)
    local left = view and view[field]
    if not left then return nil end
    return math.max(0, left - (now() - show.at))
end

function show.progress(view, leftField, totalField)
    local left, total = show.left(view, leftField), view and view[totalField]
    if not left or not total or total <= 0 then return nil end
    return 1 - left / total
end

-- A tick each time something passes the pointer, at most every 40ms.
function show.tickAt(position)
    local whole = math.floor(position)
    if show.ticked ~= whole then
        show.ticked = whole
        if not show.lastTick or now() - show.lastTick > 40 then
            show.lastTick = now()
            sound.note("hat", 0.7, 16)
        end
    end
end

-- The table's name, and what else is going on: its dealer, and its music.
-- `look` is the colour of the game that is on, across the top.
function show.header(t, view, look)
    local width = t.getSize()
    local back, ink = look and look.color or ui.theme.background, look and look.ink
        or ui.theme.ink
    ui.fill(t, 1, 1, width, 1, back)
    local right = view.controlled and ("Dealer " .. tostring(view.controller_name)) or ""
    local music = view.music
    if music and music.playing and music.track then
        right = "\14 " .. ui.truncate(music.track:gsub("%.midi?$", ""), 14)
            .. (right ~= "" and "  " or "") .. right
    end
    local name = ui.truncate(view.name or "CCG Casino", math.floor(width / 2))
    right = ui.truncate(right, math.max(0, width - 4 - #name))
    ui.text(t, 2, 1, name, ink, back)
    ui.text(t, width - #right, 1, right, look and look.ink or ui.theme.muted, back)
end

-- The game that is on, across the top in its own colour: big where there is
-- the height for it. Returns the first free row.
function show.band(t, view, tall, words)
    local width, height = t.getSize()
    local look = draw.game(view.game)
    local name = words or look.long or look.short
    if tall and height >= 22 and ui.bigWidth(name) <= width - 4 then
        ui.fill(t, 1, 1, width, 5, look.color)
        ui.centerBig(t, 3, name, look.ink, look.color, 1)
        show.header(t, view, look)
        return 7
    end
    ui.fill(t, 1, 1, width, 2, look.color)
    ui.center(t, 2, ui.truncate(name, width - 2), look.ink, look.color)
    show.header(t, view, look)
    return 4
end

-- The code, as big as there is room for, and what it is for.
function show.code(t, y, view, most)
    ui.center(t, y, "Join in the CCG app", ui.theme.muted)
    return ui.centerBig(t, y + 2, view.code or "", ui.theme.ink, nil, most or 2) + 1
end

function show.footer(t, view)
    local width, height = t.getSize()
    ui.fill(t, 1, height, width, 1, ui.theme.panel)
    local code = tostring(view.code)
    ui.text(t, 2, height, "Join in the CCG app: ", ui.theme.muted, ui.theme.panel)
    ui.text(t, math.min(23, width - #code), height, code, ui.theme.ink, ui.theme.panel)
    if view.round and view.round > 0 then
        local round = "Round " .. view.round
        if 24 + #code + #round < width then
            ui.text(t, width - #round, height, round, ui.theme.muted, ui.theme.panel)
        end
    end
end

-- How long is left, as a bar that runs out and turns red.
function show.clock(t, y, view)
    local left = show.left(view, "left_ms")
    if not left or not view.phase_ms then return false end
    local width = t.getSize()
    local wide = math.min(width - 4, 60)
    ui.progress(t, math.floor((width - wide) / 2) + 1, y, wide, left, view.phase_ms,
        left < 5000 and ui.theme.danger or ui.theme.success, ui.theme.panel)
    return true
end

-- Who is at the table, in one column or two, down to the footer: `words` says
-- what goes beside a name, and its colour.
function show.people(t, y, bottom, players, words)
    local width = t.getSize()
    local columns = width >= 56 and 2 or 1
    local each = math.floor((width - 1 - columns) / columns)
    local tall = bottom - y + 1 >= 3 * math.ceil(#players / columns) - 1
        and bottom - y + 1 >= 2
    local pitch = tall and 3 or 1
    for index, player in ipairs(players) do
        local x = 2 + (index - 1) % columns * (each + 1)
        local top = y + math.floor((index - 1) / columns) * pitch
        if top + (tall and 1 or 0) > bottom then break end
        local said, color = words(player)
        local ink = player.playing and ui.theme.ink or ui.theme.muted
        if tall then
            ui.avatar(t, x, top, player.name)
            ui.text(t, x + 4, top, ui.truncate(player.name, each - 5), ink)
            ui.text(t, x + 4, top + 1, ui.truncate(said, each - 5), color or ui.theme.muted)
        else
            local name = ui.truncate(player.name, 14)
            ui.text(t, x, top, name, ink)
            said = ui.truncate(said, math.max(1, each - #name - 2))
            ui.text(t, x + each - 1 - #said, top, said, color or ui.theme.muted)
        end
    end
end

function show.tile(t, x, y, w, h, game, lit)
    local look = draw.game(game)
    local color = lit and look.color or ui.theme.panel
    local ink = lit and look.ink or ui.theme.muted
    ui.box(t, x, y, w, h, color)
    local middle = y + math.floor((h - 1) / 2)
    if h >= 7 and ui.bigWidth(look.mark) <= w - 2 then
        ui.big(t, x + math.floor((w - ui.bigWidth(look.mark)) / 2), middle - 2, look.mark, ink)
        middle = middle + 1
    end
    local name = ui.truncate(look.short, w - 2)
    ui.text(t, x + math.floor((w - #name) / 2), middle, name, ink, color)
end

-- The game wheel: the four games going by, stopping on the next. In Auto it
-- spins for five seconds and slows to a stop; waiting for the dealer, it
-- turns slowly until they pick.
function show.wheel(t, view)
    local width, height = t.getSize()
    local games = view.games or { "roulette", "blackjack", "heads_tails", "poker" }
    local progress = show.progress(view, "left_ms", "phase_ms")
    local target
    for index, game in ipairs(games) do
        if game == view.wheel_target then target = index - 1 end
    end
    local p
    if progress and target then
        if show.spin ~= view.seq then
            show.spin, show.spinFrom = view.seq, show.reel
            local turns = (view.phase_ms or 0) >= 4000 and 3 or 1
            local base = (math.floor(show.reel / #games) + turns) * #games
            show.spinTo = base + target
        end
        p = show.spinFrom + (show.spinTo - show.spinFrom) * draw.easeOut(progress)
    else
        show.spin = nil
        p = show.reel + (target and 0 or 0.04)
    end
    show.reel = p
    show.tickAt(p)
    local tileW = math.max(11, math.min(22, math.floor((width - 6) / 3)))
    local tileH = math.max(3, math.min(9, height - 14))
    -- In the middle of a tall screen, the code under it.
    local y = math.max(6, math.floor((height - tileH - 8) / 2))
    local center = math.floor(width / 2) + 1
    for k = -3, 3 do
        local index = math.floor(p) + k
        local game = games[index % #games + 1]
        local x = center - math.floor(tileW / 2) + math.floor((index - p) * (tileW + 2) + 0.5)
        show.tile(t, x, y, tileW, tileH, game, math.abs(index - p) < 0.5)
    end
    ui.text(t, center, y - 1, "\31", ui.theme.ink)
    ui.text(t, center, y + tileH, "\30", ui.theme.ink)
    local caption
    if progress and progress >= 1 or (progress and not show.left(view, "left_ms")) then
        caption = "Next: " .. ((view.names or {})[view.wheel_target] or "")
    elseif progress then
        caption = "The next game is"
    else
        caption = "The dealer picks the game"
    end
    ui.center(t, y - 3, caption, ui.theme.ink)
    if height - (y + tileH + 1) >= 8 then show.code(t, y + tileH + 2, view, 2) end
end

-- Bets open: the game, the big code, the clock, and who is in.
function show.betting(t, view)
    local width, height = t.getSize()
    local y = show.band(t, view, true)
    y = show.code(t, y, view, height >= 32 and 3 or 2)
    local left = show.left(view, "left_ms")
    if show.clock(t, y, view) then y = y + 1 end
    ui.center(t, y, left and ("Place your bets, " .. math.ceil(left / 1000) .. "s")
        or view.controlled and "Place your bets. The dealer deals when ready"
        or "Place your bets", ui.theme.ink)
    show.people(t, y + 2, height - 1, view.players or {}, function(player)
        if not player.playing then return "Looking on" end
        return draw.money(player.total) .. "  " .. show.betWords(player), ui.theme.success
    end)
end

-- A player's bets in a few words: red, 17, 1-12, heads.
function show.betWords(player)
    local words = {}
    for _, bet in ipairs(player.bets or {}) do
        if bet.kind == "straight" then words[#words + 1] = tostring(bet.pick)
        elseif bet.kind == "dozen" then words[#words + 1] = ({ "1-12", "13-24", "25-36" })[bet.pick]
        elseif bet.kind == "column" then words[#words + 1] = "column " .. tostring(bet.pick)
        elseif bet.kind == "answer" then
            words[#words + 1] = (draw.ANSWERS[bet.pick] or {}).letter or "?"
        elseif bet.pick then words[#words + 1] = tostring(bet.pick) end
    end
    return table.concat(words, " ")
end

-- Roulette: the pockets go by under the ball, and slow to the one it lands in.
function show.roulette(t, view, settled)
    local width, height = t.getSize()
    local landing
    for index, number in ipairs(draw.WHEEL) do
        if number == view.outcome then landing = index - 1 end
    end
    local p = show.roll
    local progress = show.progress(view, "step_left_ms", "step_ms")
    if view.step == "spin" and landing and progress then
        if show.rollSpin ~= view.seq then
            show.rollSpin, show.rollFrom = view.seq, show.roll
            local base = (math.floor(show.roll / 37) + 4) * 37
            show.rollTo = base + landing
        end
        p = show.rollFrom + (show.rollTo - show.rollFrom) * draw.easeOut(progress)
        show.tickAt(p)
    elseif settled and landing then
        p = math.floor(show.roll / 37) * 37 + landing
        if show.rollTo then p = show.rollTo end
    else
        p = show.roll + 0.15
    end
    show.roll = p
    local y = show.band(t, view, true) + 1
    y = y + math.max(0, math.min(6, math.floor((height - y - 19) / 2)))
    local pocketW = 5
    local center = math.floor(width / 2) + 1
    for k = -math.ceil(width / pocketW / 2) - 1, math.ceil(width / pocketW / 2) + 1 do
        local index = math.floor(p) + k
        local number = draw.WHEEL[index % 37 + 1]
        local x = center - 2 + math.floor((index - p) * pocketW + 0.5)
        local colour = draw.pocketColor(number)
        if colour == colors.black then colour = ui.theme.panel end
        ui.fill(t, x, y, pocketW - 1, 3, colour)
        local label = tostring(number)
        ui.text(t, x + math.floor((pocketW - #label) / 2), y + 1, label, colors.white, colour)
    end
    ui.text(t, center, y - 1, "\31", ui.theme.ink)
    ui.text(t, center, y + 3, "\30", ui.theme.ink)
    y = y + 5
    if settled and view.outcome then
        local number = view.outcome
        local colour = draw.pocketColor(number)
        if colour == colors.black then colour = ui.theme.panel end
        local words = number == 0 and "Zero" or ((draw.RED[number] and "Red" or "Black")
            .. ", " .. (number % 2 == 1 and "odd" or "even"))
        local scale = height - y >= 13 and 2 or 1
        local wide, tall = ui.bigWidth(tostring(number), scale) + 6, scale == 2 and 6 or 4
        if height - y >= 9 then
            ui.box(t, center - math.floor(wide / 2), y, wide, tall, colour)
            ui.big(t, center - math.floor(wide / 2) + 3, y + 1, tostring(number), colors.white,
                scale)
            y = y + tall + 1
        else words = number .. ". " .. words end
        ui.center(t, y, words, ui.theme.ink)
    else
        ui.center(t, y, "No more bets", ui.theme.muted)
    end
end

-- Heads or Tails: a coin turning over and over, landing on its face.
function show.coin(t, view, settled)
    local width, height = t.getSize()
    local face, squash = view.outcome or "heads", 1
    local progress = show.progress(view, "step_left_ms", "step_ms")
    if view.step == "flip" and progress and view.outcome then
        local halves = view.outcome == "heads" and 14 or 15
        local angle = draw.easeOut(progress) * halves * math.pi
        squash = math.abs(math.cos(angle))
        face = math.floor(angle / math.pi + 0.5) % 2 == 0 and "heads" or "tails"
        local flips = math.floor(angle / math.pi)
        if show.flips ~= flips then show.flips = flips sound.note("bell", 0.6, 20) end
    elseif not settled then
        squash = math.abs(math.cos(now() / 300))
    end
    local top = show.band(t, view, true)
    local radius = math.max(2.5, math.min((height - top - 6) / 2, 9))
    local cx, cy = math.floor(width / 2) + 1, top + radius
    -- Its edge, then its face: a cell is half as wide again as it is tall.
    local wide = radius * 1.5 * squash
    ui.disc(t, cx, cy, wide, radius, face == "heads" and colors.yellow or ui.theme.panel,
        face == "heads" and colors.orange or ui.theme.muted)
    if squash > 0.55 then
        local scale = radius >= 7 and 3 or radius >= 4 and 2 or 1
        ui.big(t, cx - scale, math.floor(cy - scale * 5 / 6 + 0.5), face == "heads" and "H" or "T",
            face == "heads" and colors.black or ui.theme.ink, scale)
    end
    if settled then
        ui.center(t, math.floor(cy + radius) + 2, face == "heads" and "Heads" or "Tails",
            ui.theme.ink)
    end
end

-- Blackjack and Poker: the dealer at the top, the players along the bottom.
-- A card that has just appeared is lit for a moment, with a flick of sound.
function show.freshFrom(key, cards)
    local count = #(cards or {})
    local before = show.counts[key] or 0
    show.counts[key] = count
    if count > before then
        show.fresh[key] = { from = before + 1, at = now() }
        if before > 0 or key == "dealer" then sound.note("snare", 0.6, 22) end
    end
    local fresh = show.fresh[key]
    if fresh and now() - fresh.at < 450 then return fresh.from end
    return nil
end

function show.status(player, settled)
    local result = settled and player.result
    if result then
        if (result.payout or 0) > 0 then
            return "Wins " .. draw.money(result.payout), ui.theme.success
        end
        if (result.pushed or 0) > 0 then return "Push", ui.theme.warning end
        return "Loses", ui.theme.danger
    end
    local words = { bust = "Bust", blackjack = "Blackjack", stood = "Stands", doubled = "Doubled",
        raised = "Raised", checked = "Checked", folded = "Folded", playing = "" }
    return words[player.status or ""] or (player.playing and draw.money(player.total)
        or "Looking on"), player.status == "bust" and ui.theme.danger or ui.theme.muted
end

function show.cards(t, view, settled)
    local width, height = t.getSize()
    local small = width < 46 or height < 22
    local cardH = small and 2 or 4
    local top = show.band(t, view, height >= 36)
    -- The dealer.
    local dealer = view.dealer or { cards = {} }
    ui.text(t, 2, top, "Dealer", ui.theme.muted)
    if dealer.total then
        ui.text(t, 9, top, tostring(dealer.total), dealer.total > 21 and ui.theme.danger
            or ui.theme.ink)
    elseif dealer.hand_name then
        ui.text(t, 9, top, dealer.hand_name, ui.theme.ink)
    end
    draw.hand(t, 2, top + 1, dealer.cards or {}, small, math.floor(width / 2) - 3,
        show.freshFrom("dealer", dealer.cards))
    -- Poker: the board, beside the dealer.
    if view.board then
        local boardX = math.floor(width / 2) + 1
        ui.text(t, boardX, top, width - boardX > 32 and "Board, ties go to the dealer" or "Board",
            ui.theme.muted)
        local board = {}
        for index = 1, 5 do board[index] = view.board.cards[index] or 0 end
        draw.hand(t, boardX, top + 1, board, small, width - boardX,
            show.freshFrom("board", view.board.cards))
    end
    -- The players: in columns, as many as fit, each on a panel of their own.
    local players = {}
    for _, player in ipairs(view.players or {}) do
        if player.playing then players[#players + 1] = player end
    end
    top = top + cardH + 2
    local columns = math.max(1, math.min(4, math.floor(width / (small and 14 or 24))))
    local panelW = math.floor((width - 1) / columns)
    local panelH = cardH + 3
    for index, player in ipairs(players) do
        local column = (index - 1) % columns
        local row = math.floor((index - 1) / columns)
        local x, y = 2 + column * panelW, top + row * (panelH + 1)
        if y + panelH - 1 >= height then break end
        ui.box(t, x, y, panelW - 1, panelH, ui.theme.panel)
        ui.text(t, x + 1, y, ui.truncate(player.name, panelW - 3), ui.theme.ink, ui.theme.panel)
        local words, colour = show.status(player, settled)
        local extra = player.hand_total and (tostring(player.hand_total) .. " ") or ""
        if player.hand_name and settled then extra = player.hand_name .. " " end
        ui.text(t, x + 1, y + 1, ui.truncate(extra .. words, panelW - 3), colour, ui.theme.panel)
        draw.hand(t, x + 1, y + 2, player.cards or {}, small, panelW - 3,
            show.freshFrom("p" .. player.seat, player.cards))
    end
    if #players == 0 then ui.center(t, top + 1, "Nobody is playing", ui.theme.muted) end
end

-- Trivia, FoxyOS 18.1: the question, its four answers in their colours, and
-- the right one lit when it is shown. Who is playing, for how much and on
-- what streak -- but never who chose what until the answer is out.
function show.trivia(t, view, settled)
    local width, height = t.getSize()
    local q = view.question or { text = "...", choices = {} }
    local y = show.band(t, view, false, (q.topic or "Trivia") .. (q.number
        and (", question " .. q.number) or ""))
    -- On a wall the question is written big, when it is made of letters that can be.
    local large = height >= 34 and not (q.text or ""):find("[^%w%s%$%-%+%%/%?%.,:!']")
        and ui.wrap(q.text or "", math.floor((width - 4) / 2)) or {}
    if #large > 0 and #large <= 3 then
        y = y + 1
        for _, line in ipairs(large) do y = ui.centerBig(t, y, line, ui.theme.ink, nil, 1) + 1 end
    else
        local lines = ui.wrap(q.text or "", width - 4)
        for index = 1, math.min(#lines, height >= 26 and 5 or 4) do
            ui.center(t, y, lines[index], ui.theme.ink)
            y = y + 1
        end
    end
    y = y + 1
    -- The answers, two by two, as tall as there is room for.
    local tileW = math.floor((width - 3) / 2)
    local tileH = math.max(1, math.min(height >= 34 and 5 or 3,
        math.floor((height - 5 - y) / 2)))
    local shown = q.answer
    for index = 1, 4 do
        local answer = draw.ANSWERS[index]
        local x = index % 2 == 1 and 2 or 3 + tileW
        local top = y + (index > 2 and tileH + 1 or 0)
        local color, ink = answer.color, answer.ink
        if shown and shown ~= index then color, ink = ui.theme.panel, ui.theme.muted end
        if tileH > 1 then ui.box(t, x, top, tileW, tileH, color)
        else ui.fill(t, x, top, tileW, 1, color) end
        local count = q.counts and q.counts[index] and q.counts[index] > 0
            and tostring(q.counts[index]) or ""
        local label = answer.letter .. " " .. ui.truncate(q.choices[index] or "",
            tileW - 4 - #count - (shown == index and 2 or 0))
        if shown == index then label = "\16 " .. label end
        local middle = top + math.floor((tileH - 1) / 2)
        ui.text(t, x + 1, middle, label, ink, color)
        if count ~= "" then ui.text(t, x + tileW - #count - 1, middle, count, ink, color) end
    end
    y = y + tileH * 2 + 2
    if view.phase == "betting" then
        local left = show.left(view, "left_ms")
        if y < height and show.clock(t, y, view) then y = y + 1 end
        ui.center(t, y, ui.truncate("Answer in the CCG app" .. (left and (", "
            .. math.ceil(left / 1000) .. "s") or ""), width - 2), ui.theme.ink)
        ui.center(t, y + 1, ui.truncate("Code " .. tostring(view.code)
            .. ". All or nothing, 1.5x a right answer", width - 2), ui.theme.muted)
        show.people(t, y + 3, height - 1, view.players or {}, function(player)
            local streak = player.pot and (player.streak .. " right, " .. draw.money(player.pot))
            return (streak or (player.playing and "" or "Looking on"))
                .. (player.playing and (streak and "  In" or "In") or ""),
                player.playing and ui.theme.success or nil
        end)
    elseif not settled and y < height - 1 then
        ui.center(t, y, shown and ("The answer: " .. (draw.ANSWERS[shown] or {}).letter or "?")
            or "The answer is", ui.theme.ink)
    end
end

-- Who won, under whichever game it was.
function show.winners(t, view)
    local width, height = t.getSize()
    local winners = view.winners or {}
    local trivia = view.game == "trivia"
    local color = #winners > 0 and ui.theme.success or ui.theme.panel
    local ink = #winners > 0 and ui.inkOn(color) or ui.theme.ink
    local tall = height >= 22
    local y = height - (tall and 4 or 2)
    ui.fill(t, 1, y, width, tall and 4 or 2, color)
    if tall then y = y + 1 end
    if #winners == 0 then
        ui.center(t, y, trivia and "Nobody got it" or "The house wins", ink, color)
    else
        local words = {}
        for _, winner in ipairs(winners) do
            -- Trivia: a streak and what it is worth now, not a payout.
            words[#words + 1] = winner.name .. (trivia
                and (" " .. tostring(winner.streak or 1) .. "x " .. draw.money(winner.payout))
                or (" +" .. draw.money(winner.payout)))
        end
        ui.center(t, y, ui.truncate(table.concat(words, "   "), width - 2), ink, color)
    end
    local left = show.left(view, "left_ms")
    ui.center(t, y + 1, left and ((trivia and "Next question in " or "Next game in ")
        .. math.ceil(left / 1000) .. "s")
        or (view.controlled and "The dealer starts the next game" or ""),
        #winners > 0 and ink or ui.theme.muted, color)
end

-- Everything on the monitor, once a frame.
function show.render(t)
    local width, height = t.getSize()
    ui.fill(t, 1, 1, width, height, colors.black)
    local view = show.table
    if not device.console_id or not view then
        local middle = math.max(2, math.floor(height / 2) - 3)
        middle = ui.centerBig(t, middle, "CCG", ui.theme.danger, nil, 2) + 1
        ui.center(t, middle, ui.truncate(device.console_id and (device.name or "CCG Casino")
            or "CCG Casino", width - 2), ui.theme.ink)
        ui.center(t, middle + 1, not device.console_id and "Set me up on the computer"
            or show.online and "One moment" or "Looking for the CCG Server", ui.theme.muted)
        return
    end
    show.header(t, view)
    local phase = view.phase
    local settled = phase == "settling" or phase == "result"
    if phase == "wheel" then
        show.wheel(t, view)
    elseif view.game == "trivia" and view.question then
        show.trivia(t, view, settled)
    elseif phase == "betting" then
        show.betting(t, view)
    elseif view.game == "roulette" then
        show.roulette(t, view, settled)
    elseif view.game == "heads_tails" then
        show.coin(t, view, settled)
    else
        show.cards(t, view, settled)
    end
    if phase == "result" then show.winners(t, view) end
    if phase ~= "betting" and not (phase == "wheel" and height >= 26) then show.footer(t, view) end
    if not show.online then
        ui.fill(t, width - 9, 2, 9, 1, ui.theme.danger)
        ui.text(t, width - 8, 2, "Offline", ui.inkOn(ui.theme.danger), ui.theme.danger)
    end
end

-- The computer's own screen -------------------------------------------------------------------
-- Setting the table up: sign in with Foxy, choose one of your companies,
-- name it. FoxyOS 18.1: then it is the table's controls -- everything My
-- Casino has but the money -- behind its owner's PIN. Like a Pocket it locks
-- after a minute untouched (ccg_console_lock_seconds), hands the dealer back
-- and signs out; locked, it shows the time and the code, and takes no files.

local console = { dropped = nil, session = nil, owner = nil, mine = false }

function console.ask(action, payload, timeout)
    local result, err, code = ccg:request(action, payload or {}, timeout or 5)
    return result, err, code
end

function console.setup()
    local action = ui.callout(screen, { color = ui.theme.danger, big = "CCG",
        kicker = "CCG Casino", title = "Whose table is this?",
        body = "It belongs to a company. Its owner signs in once, and runs it from here or"
            .. " from My Casino in the CCG app.",
        yes = { "start", "Set it up", ui.theme.danger } }):wait()
    if action == "__terminate" then running = false return end
    if action ~= "start" then return end
    local session, owned, name
    ui.form(screen, { title = "Set up the table", hint = "Whoever owns the company",
        submit = "Next", fields = {
            { id = "name", label = "Foxy Account", mode = "text", maxLength = 20 },
            { id = "pin", label = "PIN", kind = "integer", maxLength = 4, minLength = 4, mask = true },
        }, check = function(values)
            local signed, err = bank:request("LOGIN", { name = values.name, pin = values.pin }, 6)
            if not signed then return err or "The Bank is not answering" end
            local companies, why = console.ask("CASINO_COMPANIES",
                { session_token = signed.session_token })
            if not companies then return why or "The CCG Server is not answering" end
            if #companies.companies == 0 then
                return "Start a company in the Company app first"
            end
            session, owned, name = signed.session_token, companies, values.name
        end })
    if not session then return end
    local company = #owned.companies == 1 and owned.companies[1]
        or ui.choose(screen, { title = "Which company?", hint = "The table is its",
            items = owned.companies, row = function(entry)
                return { title = entry.name, avatar = entry.name, right = "\16" }
            end })
    if not company then return end
    local made
    ui.form(screen, { title = "Name the table", hint = company.name, submit = "Open the table",
        fields = { { id = "name", label = "Shown at the top of its screen", mode = "text",
            maxLength = 16, minLength = 2, value = "Table 1" } }, check = function(values)
                local why
                made, why = console.ask("CASINO_REGISTER", { session_token = session,
                    company_id = company.company_id, name = values.name })
                return not made and (why or "The CCG Server is not answering") or nil
            end })
    if not made then
        pcall(bank.request, bank, "LOGOUT", { session_token = session }, 2)
        return
    end
    -- Whose PIN unlocks it: the owner who set it up, already signed in.
    device = { console_id = made.console_id, console_token = made.console_token,
        code = made.code, name = made.name, company_name = made.company_name,
        owner_name = owned.name or name }
    saveDevice()
    console.opened(session)
    ui.message(screen, "success", made.name, "Code " .. made.code .. ". It locks after a"
        .. " minute; your PIN opens it.", 2.2)
end

-- Unlocked: signed in as the owner, until a minute goes by untouched.
function console.opened(session)
    console.session = session
    ui.setIdleLock(tonumber(config.ccg_console_lock_seconds) or 60, function() console.lock() end)
end

-- Locking: the dealer back to the table, and signed out.
function console.lock()
    ui.setIdleLock(nil)
    local session = console.session
    console.session = nil
    if session then
        if console.mine then
            console.ask("CASINO_CONTROL", { console_id = device.console_id, session_token = session,
                op = "release" }, 3)
        end
        pcall(bank.request, bank, "LOGOUT", { session_token = session }, 2)
    end
    console.owner, console.mine = nil, false
end

-- The table as its owner sees it, and whether they are the dealer. Looking
-- keeps the dealer theirs, as it does in My Casino.
function console.look()
    local result, err, code = console.ask("CASINO_VIEW", { console_id = device.console_id,
        session_token = console.session }, 3)
    if result then console.owner, console.mine = result.table, result.you_control == true end
    return result, err, code
end

function console.control(op, extra)
    local payload = extra or {}
    payload.op, payload.console_id, payload.session_token = op, device.console_id, console.session
    local result, err, code = console.ask("CASINO_CONTROL", payload, 5)
    if result then console.owner, console.mine = result.table, result.you_control == true end
    return result, err, code
end

-- The PIN of the table's owner. A table set up before 18.1 does not know
-- who that is: it asks once, and keeps the name the CCG Server agrees owns it.
function console.unlock()
    local name = device.owner_name
    local pin
    if name then
        pin = ui.pin(screen, "Unlock " .. ui.truncate(device.name or "table", 12), true)
    else
        local values = ui.form(screen, { title = "Unlock " .. (device.name or "the table"),
            hint = "Whoever owns " .. (device.company_name or "this table"), submit = "Unlock",
            fields = { { id = "name", label = "Foxy Account", mode = "text", maxLength = 20 },
                { id = "pin", label = "PIN", kind = "integer", maxLength = 4, minLength = 4,
                    mask = true } } })
        name, pin = values and values.name, values and values.pin
    end
    if not pin then return false end
    local signed, err = bank:request("LOGIN", { name = name, pin = pin }, 6)
    if not signed then
        ui.message(screen, "error", "Still locked", err or "Incorrect PIN", 1.2)
        return false
    end
    console.session = signed.session_token
    local seen, seenError, code = console.look()
    -- Off the network the Bank's word on the PIN is enough -- for the owner
    -- this table already knows. Anybody else waits for the CCG Server.
    if not seen and (code or not device.owner_name) then
        pcall(bank.request, bank, "LOGOUT", { session_token = console.session }, 2)
        console.session = nil
        ui.message(screen, "error", "Still locked", code == "NOT_YOURS"
            and "Only the owner of this table can open it" or (seenError or "No CCG Server"), 1.6)
        return false
    end
    if not device.owner_name then
        device.owner_name = name
        saveDevice()
    end
    console.opened(console.session)
    return true
end

-- The lock screen: the time, the table and its code, and how to open it.
function console.drawLock(blink)
    local width, height = screen.getSize()
    ui.clear(screen)
    ui.text(screen, 2, 1, ui.truncate(device.company_name or "CCG Casino", width - 4),
        ui.theme.muted)
    local y = ui.centerBig(screen, math.max(3, math.floor(height / 2) - 5),
        util.formatClock():gsub(" ", ":"), ui.theme.accent, nil, 2) + 2
    ui.center(screen, y, ui.truncate(device.name or "CCG Casino", width - 4), ui.theme.ink)
    local view = show.table
    local now = not show.online and "Looking for the CCG Server"
        or (view and view.game_name and (view.game_name .. ", round " .. tostring(view.round or 0)))
        or "Connected"
    ui.center(screen, y + 1, ui.truncate("Code " .. tostring(device.code or "-") .. ". " .. now,
        width - 2), ui.theme.muted)
    if console.dropped then
        ui.center(screen, y + 3, ui.truncate(console.dropped, width - 2), ui.theme.muted)
    end
    local wide = math.min(width - 4, 24)
    ui.scene(screen):button("unlock", math.floor((width - wide) / 2) + 1, height - 2, wide, 2,
        "PIN to unlock", { background = ui.theme.accent, foreground = ui.inkOn(ui.theme.accent) })
end

function console.lockScreen()
    ui.setIdleLock(nil)
    local blink = true
    while running and device.console_id and not console.session do
        console.drawLock(blink)
        local timer = os.startTimer(0.5)
        local event = { os.pullEvent() }
        if event[1] == "timer" and event[2] == timer then
            blink = not blink
        elseif event[1] == "terminate" then
            running = false
        elseif event[1] == "mouse_click" or event[1] == "key" or event[1] == "char" then
            console.unlock()
        end
    end
end

-- What the table is doing, in a few words.
function console.doing(view)
    if not view then return show.online and "Waiting for the table" or "CCG Server offline" end
    local words = { wheel = "The wheel is turning", betting = "Bets are open",
        playing = "Playing", settling = "Paying out", result = "Next one soon" }
    local left = show.left(show.table, "left_ms")
    return (words[view.phase] or tostring(view.phase))
        .. (left and view.phase == "betting" and (", " .. math.ceil(left / 1000) .. "s") or "")
end

console.TABS = { { id = "table", label = "Table" }, { id = "games", label = "Games" },
    { id = "music", label = "Music" }, { id = "more", label = "More" } }
console.tab, console.seen, console.pages = "table", {}, {}

-- What is on, big in its own colour, and who deals.
function console.pages.table(scene, view, live, width)
    local look = draw.game(live.game)
    ui.box(screen, 2, 5, width - 2, 4, look.color)
    ui.text(screen, 3, 5, console.doing(live), look.ink, look.color)
    local round = "Round " .. tostring(live.round or 0)
    ui.text(screen, width - 1 - #round, 5, round, look.ink, look.color)
    ui.big(screen, 3, 7, look.long and ui.bigWidth(look.long) <= width - 4 and look.long
        or look.short, look.ink)
    local rows = {
        { id = "auto", title = "Auto", detail = "It deals by itself, game after game",
            on = view.auto == true },
        { id = "dealer", title = "Be the dealer", detail = console.mine and "You are"
            or view.controller_name and (view.controller_name .. " is") or "Nobody is",
            on = console.mine },
    }
    if console.mine then
        table.insert(rows, 1, { id = "next", title = view.next_label or "Nothing to do now",
            detail = "Your move", mark = ui.theme.success, strong = true })
    end
    scene:rows(rows, { top = 10, state = console.seen.table })
end

-- The games, the one that is on lit; and Trivia Mode.
function console.pages.games(scene, view)
    local rows = {}
    for _, game in ipairs(view.games or {}) do
        local look = draw.game(game)
        rows[#rows + 1] = { id = "game:" .. game, title = look.long or look.short,
            mark = look.color, right = view.game == game and "On now" or "\16",
            rightInk = view.game == game and ui.theme.success or nil, slim = true }
    end
    local trivia = view.trivia or {}
    rows[#rows + 1] = { id = "trivia", title = "Trivia Mode, nothing but questions",
        on = trivia.mode == true, slim = true }
    rows[#rows + 1] = { id = "topic", title = "Questions about", slim = true,
        right = ui.truncate(trivia.topic_name or "Every topic", 20) .. " \16" }
    scene:rows(rows, { state = console.seen.games, slim = true })
end

function console.pages.music(scene, view, _, width)
    local music = view.music or {}
    local playing = music.playing and music.track
    ui.box(screen, 2, 5, width - 2, 4, ui.theme.panel)
    ui.text(screen, 4, 6, "\14", playing and ui.theme.accent or ui.theme.muted, ui.theme.panel)
    ui.text(screen, 6, 6, ui.truncate(playing and tostring(music.track):gsub("%.midi?$", "")
        or "Nothing is playing", width - 8), ui.theme.ink, ui.theme.panel)
    ui.text(screen, 6, 7, #midi.library() .. " songs here, more in My Casino", ui.theme.muted,
        ui.theme.panel)
    local half = math.floor((width - 3) / 2)
    scene:button("music:next", 2, 10, half, 2, playing and "Next song" or "Play",
        { background = ui.theme.accent, foreground = ui.inkOn(ui.theme.accent) })
    scene:button("music:stop", 3 + half, 10, width - 3 - half, 2, "Stop",
        { disabled = not playing })
    local volume = tonumber(music.volume) or 5
    ui.text(screen, 2, 13, "Volume", ui.theme.muted)
    scene:button("music:down", 10, 13, 3, 1, "-", {})
    ui.progress(screen, 14, 13, width - 18, volume, 10, ui.theme.accent, ui.theme.panel)
    scene:button("music:up", width - 3, 13, 3, 1, "+", {})
    ui.wrappedText(screen, 2, 15, console.dropped or "Drop .mid files on this computer for"
        .. " music, or a .txt of questions: Question | right | wrong | wrong | wrong", width - 2, 2,
        console.dropped and ui.theme.success or ui.theme.muted)
end

function console.pages.more(scene, view)
    scene:rows({
        { id = "speakers", title = "Speakers", detail = "Look for them again, and try them",
            right = tostring(#sound.speakers) },
        { id = "color", title = "Main colour", detail = "How this computer looks" },
        { id = "beta", title = "Beta Updates", detail = "Get what is next first",
            right = util.betaJoined(ROOT) and "On" or "Off" },
        { id = "lock", title = "Lock", detail = "It locks by itself after a minute" },
        { id = "unlink", title = "Unlink the table", detail = "It leaves the company",
            danger = true },
    }, { state = console.seen.more })
end

function console.controls()
    local width = screen.getSize()
    local view = console.owner
    ui.clear(screen)
    ui.header(screen, device.name or "CCG Casino", (device.company_name or "") .. ", code "
        .. tostring(device.code or "-") .. ", v" .. PROGRAM_VERSION, util.formatClock())
    local scene = ui.scene(screen)
    console.seen[console.tab] = console.seen[console.tab] or { offset = 0 }
    if view or console.tab == "more" then
        console.pages[console.tab](scene, view, show.table or view, width)
    else
        ui.empty(screen, 5, ui.contentBottom(screen), "The CCG Server is not answering",
            "The table's controls come back when it does.")
    end
    ui.tabBar(scene, screen, console.TABS, console.tab, nil, { home = false })
    local action = scene:wait({ tickRate = 1 })
    console.act(action, view)
end

-- One press on the controls.
function console.act(action, view)
    local result, err = true, nil
    if action == "__terminate" then
        running = false
    elseif action:match("^tab:") then
        console.tab = action:sub(5)
    elseif action == "__tick" or action == "__wake" or action == "__idle" then
        if console.session then console.look() end
    elseif action == "lock" then
        console.lock()
    elseif action == "speakers" then
        ui.message(screen, "success", sound.find() .. " speakers", "Found and in use", 1.2)
        sound.effect("win")
    elseif action == "color" then
        ui.pickMainColor(screen, ROOT, "Table colour")
    elseif action == "beta" then
        ui.betaUpdates(screen, ROOT, { kind = "CCG Casino", version = config.version })
    elseif action == "unlink" then
        console.unlink()
    elseif not view then
        return
    elseif action == "auto" then
        result, err = console.control("auto", { on = not view.auto })
    elseif action == "dealer" then
        result, err = console.control(console.mine and "release" or "take")
    elseif action == "next" then
        if not console.mine then
            result, err = nil, "Be the dealer first"
        elseif view.next_label then
            result, err = console.control("next")
        end
    elseif action:match("^game:") then
        result, err = console.control("game", { game = action:sub(6) })
    elseif action == "trivia" then
        result, err = console.control("trivia", { mode = not (view.trivia or {}).mode })
    elseif action == "topic" then
        local topic = ui.choose(screen, { title = "Questions about", hint = "In Trivia",
            items = view.trivia_topics or {}, row = function(entry)
                local now = entry.id == (view.trivia or {}).topic
                return { title = entry.name, right = now and "Now" or "\16",
                    rightInk = now and ui.theme.success or nil }
            end })
        if topic then result, err = console.control("trivia", { topic = topic.id }) end
    elseif action:match("^music:") then
        local music, what = view.music or {}, action:sub(7)
        if what == "stop" then
            result, err = console.control("music", { action = "stop" })
        elseif what == "next" then
            result, err = console.control("music", { action = "next" })
        else
            result, err = console.control("music", { action = "volume",
                volume = (music.volume or 5) + (what == "up" and 1 or -1) })
        end
    end
    if not result then ui.message(screen, "error", "Not done", err or "No answer", 1.4) end
end

function console.unlink()
    if not ui.confirm(screen, "Unlink?", "This table leaves its company."
        .. " Set it up again to use it.", "Unlink", "Back") then return end
    local done, err = console.ask("CASINO_UNLINK", { console_id = device.console_id,
        console_token = device.console_token })
    if done or err == "This CCG Casino is not registered" then
        console.lock()
        device = {}
        saveDevice()
        show.table = nil
    else
        ui.message(screen, "error", "Not unlinked", err, 2)
    end
end

-- Running ------------------------------------------------------------------------------------

local loops = {}

function loops.screen()
    while running do
        if not device.console_id then
            console.setup()
        elseif not console.session then
            console.lockScreen()
        else
            console.controls()
        end
    end
end

-- Asking the CCG Server what to show, three times a second.
function loops.poll()
    local libraryAt, updatedAt, lastLibrary = 0, now(), nil
    while running do
        if device.console_id then
            -- FoxyOS 17: what this console can play, and how it is going, so
            -- My Casino can say so rather than leave the owner guessing.
            local payload = { console_id = device.console_id, console_token = device.console_token,
                version = PROGRAM_VERSION,
                features = { cloud_midi = true, dfpwm = console.musiclib() ~= nil },
                music_status = console.musicStatus }
            local library = midi.library()
            local joined = table.concat(library, "|")
            if joined ~= lastLibrary or now() - libraryAt > 30000 then
                payload.library, lastLibrary, libraryAt = library, joined, now()
            end
            local result, err = ccg:request("CASINO_TICK", payload, 2)
            if result then
                local view = result.table
                -- The sounds of whatever happened since the last look.
                for _, event in ipairs(view.events or {}) do
                    if show.seq and event.seq > show.seq then sound.effect(event.kind) end
                end
                show.seq = view.seq
                if view.round ~= (show.table and show.table.round) then
                    show.counts, show.fresh = {}, {}
                end
                show.table, show.at, show.online = view, now(), true
                local music = view.music or {}
                if music.seq ~= console.musicSeq then
                    console.musicSeq = music.seq
                    console.music = { track = music.track, playing = music.playing,
                        volume = music.volume or 5, cloud = music.cloud, stream = music.stream }
                    os.queueEvent("ccg_music")
                end
                if console.music then console.music.volume = music.volume or 5 end
            else
                show.online = false
                if err == "This CCG Casino is not registered" then
                    console.lock()
                    device = {}
                    saveDevice()
                    show.table = nil
                end
            end
        end
        if now() - updatedAt > 60000 then
            updatedAt = now()
            net.autoUpdate(config, "ccgcasino", ROOT, nil)
        end
        sleep(0.3)
    end
end

-- The monitor, about twelve times a second.
function loops.display()
    local monitor = console.monitor
    local buffer, bufferW, bufferH
    while running do
        local width, height = monitor.getSize()
        if not buffer or width ~= bufferW or height ~= bufferH then
            buffer = window.create(monitor, 1, 1, width, height, false)
            bufferW, bufferH = width, height
        end
        local ok, err = pcall(show.render, buffer)
        if not ok then
            buffer.setBackgroundColor(colors.black)
            buffer.clear()
            buffer.setCursorPos(1, 1)
            buffer.setTextColor(colors.red)
            buffer.write(ui.truncate(tostring(err), width))
        end
        buffer.setVisible(true)
        buffer.setVisible(false)
        sleep(0.08)
    end
end

-- Notes queued by game sounds, each at its moment.
function loops.sound()
    while running do
        local at, waiting = now(), {}
        for _, note in ipairs(sound.queue) do
            if note.at <= at then
                sound.note(note.instrument, note.volume, note.pitch)
            else
                waiting[#waiting + 1] = note
            end
        end
        sound.queue = waiting
        sleep(0.05)
    end
end

-- Files dropped onto this computer's screen, while it is unlocked: MIDI
-- files go in the music folder, and FoxyOS 18.1 a .txt is the company's own
-- Trivia questions, one a line (Question | right | wrong | wrong | wrong, a
-- "# Topic" line for the ones after it).
function console.dropped_files(files)
    if not console.session then return "Unlock this table to add files." end
    local kept, questions = {}, nil
    for _, file in ipairs(files) do
        local name = fs.getName(tostring(file.getName and file.getName() or ""))
        if name:lower():match("%.midi?$") then
            local body = file.readAll()
            if not fs.exists(musicDir) then fs.makeDir(musicDir) end
            local out = fs.open(fs.combine(musicDir, name), "wb")
            if out and body then
                out.write(body)
                out.close()
                kept[#kept + 1] = name
            end
        elseif name:lower():match("%.txt$") then
            local result, err = console.ask("TRIVIA_IMPORT", { console_id = device.console_id,
                session_token = console.session, text = file.readAll() or "" }, 8)
            questions = result and ("Added " .. result.added .. " questions"
                .. (#(result.problems or {}) > 0 and (". " .. #result.problems .. " lines were not: "
                    .. result.problems[1]) or ".")) or ("Questions not added: " .. tostring(err))
        end
    end
    if questions then return questions end
    return #kept > 0 and ("Added " .. table.concat(kept, ", ") .. ".")
        or "Only .mid files (music) and .txt files (questions)."
end

function loops.drop()
    while running do
        local _, transfer = os.pullEvent("file_transfer")
        local ok, files = pcall(function() return transfer.getFiles() end)
        local done, said = pcall(console.dropped_files, ok and files or {})
        for _, file in ipairs(ok and files or {}) do pcall(file.close) end
        console.dropped = done and said or ("Could not add that: " .. tostring(said))
        os.queueEvent("ccg_dropped")
    end
end

-- The music: the song the app chose, round and round, quieter while a game
-- is on, until it is stopped or changed.

-- How loud, now: the owner's volume, and quieter while a game is on.
function console.level()
    local level = ((console.music and console.music.volume) or 5) / 10 * 3
    local phase = show.table and show.table.phase
    if phase and phase ~= "wheel" then level = level * 0.35 end
    return level
end

-- Waits `seconds`, or less if the owner chooses something else. True when
-- they did.
function console.waitOrChange(seconds, seq)
    local timer = os.startTimer(seconds)
    while true do
        local event, id = os.pullEvent()
        if event == "ccg_music" and console.musicSeq ~= seq then return true end
        if event == "timer" and id == timer then return console.musicSeq ~= seq end
    end
end

-- lib/music came with FoxyOS 17.0. A console updated by an updater from
-- before it does not have it until its next check fetches what its role
-- lacks, so it is loaded when it is first wanted -- and asked again until it
-- is there -- rather than stopping the console from starting.
function console.musiclib()
    if not console.loadedMusic then
        local ok, lib = pcall(require, "lib.music")
        if ok and type(lib) == "table" then console.loadedMusic = lib end
    end
    return console.loadedMusic
end

-- FoxyOS 17: a song or a radio from the Music Library, as DFPWM, through the
-- speakers. The console holds a grant for it, never the owner's session; the
-- Music Server checks the owner still has FoxyCloud+ every time it is asked.
function console.stream(want, seq)
    local musiclib = console.musiclib()
    if not musiclib then return nil, "This CCG Casino is still updating", "UPDATING" end
    console.musicClient = console.musicClient or musiclib.client(config)
    local answer, err, code = console.musicClient:request("MUSIC_STREAM",
        { grant = want.stream.grant }, 6)
    if not answer then return nil, err, code end
    console.musicStatus = (answer.mode == "radio" and answer.radio and (answer.radio.name .. ": ")
        or "") .. tostring(answer.item and answer.item.title)
    local startedAt = now()
    local finished, playError, playCode
    parallel.waitForAny(function()
        finished, playError, playCode = musiclib.play(answer.plan, sound.speakers, {
            offset_ms = answer.offset_ms, protocol = config.cloud_protocol, volume = console.level })
    end, function()
        repeat os.pullEvent("ccg_music") until console.musicSeq ~= seq
    end)
    if not finished then
        musiclib.stop(sound.speakers)
        if playError then return nil, playError, playCode end
        return true
    end
    -- A radio's next item starts when this one has been heard to the end.
    if answer.mode == "radio" and answer.item then
        local wait = (startedAt + answer.item.length_ms - (answer.offset_ms or 0) - now()) / 1000
        if wait > 0 then console.waitOrChange(wait, seq) end
    end
    return true
end

-- A song that will not play is tried again a few times -- a Cloud Server
-- can be out of reach for a moment -- before the console gives up on it.
function console.failed(want, seq, err, code)
    console.failures = (console.failSeq == seq and console.failures or 0) + 1
    console.failSeq = seq
    console.musicStatus = "Cannot play: " .. tostring(err or "no answer")
    if code == "NEEDS_PLUS" or code == "NO_GRANT" or console.failures >= 5 then
        want.playing = false
        return
    end
    console.waitOrChange(10 + console.failures * 5, seq)
end

function loops.music()
    local cached = {}
    while running do
        local want = console.music
        if not (want and want.playing and want.track) then
            if want and not want.playing and not (console.musicStatus or ""):match("^Cannot") then
                console.musicStatus = nil
            end
            os.pullEvent("ccg_music")
        elseif want.stream then
            local seq = console.musicSeq
            local ok, err, code = console.stream(want, seq)
            if not ok and console.musicSeq == seq then console.failed(want, seq, err, code) end
        else
            local seq = console.musicSeq
            -- FoxyOS 17: a song from FoxyCloud is fetched into memory and
            -- played from there; nothing of it is written to this disk.
            local key = (want.cloud and "cloud:" or "") .. want.track
            local notes = cached[key]
            if not notes then
                local err
                if want.cloud then
                    notes, err = midi.fromCloud(want.cloud)
                else
                    notes, err = midi.load(want.track)
                end
                if notes then
                    cached = { [key] = notes }
                elseif console.musicSeq == seq then
                    console.failed(want, seq, err)
                end
            end
            if notes and #notes > 0 then
                console.musicStatus = want.track
                local start, index = now() / 1000, 1
                while running and console.musicSeq == seq and index <= #notes do
                    local at = now() / 1000 - start
                    local master = console.level()
                    while index <= #notes and notes[index].t <= at + 0.03 do
                        local note = notes[index]
                        if master > 0 then
                            sound.note(note.instrument, math.max(0.05, master * note.loud), note.pitch)
                        end
                        index = index + 1
                    end
                    sleep(0.05)
                end
                if console.musicSeq == seq then sleep(1) end
            elseif notes then
                want.playing = false
            end
        end
    end
end

if TEST_MODE == "ccg_casino" then
    return { draw = draw, show = show, midi = midi, sound = sound, console = console,
        device = device }
end

-- Starting -----------------------------------------------------------------------------------

local function findMonitor()
    for _, name in ipairs(peripheral.getNames()) do
        if peripheral.getType(name) == "monitor" then
            local monitor = peripheral.wrap(name)
            if monitor and type(monitor.isColor) == "function" and monitor.isColor() then
                pcall(monitor.setTextScale, 0.5)
                return monitor, name
            end
        end
    end
end

local monitorName
console.monitor, monitorName = findMonitor()
if not console.monitor then
    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.red)
    term.clear()
    term.setCursorPos(1, 2)
    print("CCG Casino needs an Advanced Monitor. Attach one and restart.")
    return
end
net.updateTarget = console.monitor
-- Only a display: a tap on it presses nothing, least of all a button on
-- this computer's own screen.
if type(ui.customerScreen) == "function" then ui.customerScreen(monitorName) end
net.openModems()
sound.find()
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end
net.autoUpdate(config, "ccgcasino", ROOT, nil, { force = true, programVersion = PROGRAM_VERSION })
sound.effect("bets_open")
parallel.waitForAny(loops.screen, loops.poll, loops.display, loops.sound, loops.drop, loops.music)
console.monitor.setBackgroundColor(colors.black)
console.monitor.clear()
