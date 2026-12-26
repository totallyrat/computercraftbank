-- PUMPE EASY DEPLOYMENT
-- This file is intentionally standalone. Everything it installs comes
-- straight from the published release on GitHub.
--
-- 12.0 rebuilt it as a downloader. The PUMPE has the first screen to itself;
-- the down arrow (or simply typing) opens a search of every program, and
-- each one downloads its own files over HTTPS, checked against the release
-- manifest. Nothing is fetched from a Bank Server any more. That is what
-- went wrong in 11.2: a Bank handed every device its copy of this file, and
-- a Bank whose own program sat in that copy's place turned every device it
-- set up into a Bank, whatever was picked.
--
-- A computer boots through its installed copy, which /startup.lua names:
--   installer.lua --boot <program>   update if the release is newer, then start
--   installer.lua --auto <program>   update if the release is newer (lib/net)

local INSTALLER_VERSION = "18.4.1"
local MANIFEST_URL =
    "https://raw.githubusercontent.com/totallyrat/computercraftbank/main/release_manifest.json"
local INSTALL_ROOT = "/pumpe"
local PROTECTED_CODE = "4040"
local HEADER = "-- PUMPE EASY DEPLOYMENT"
local ROLE_MARKER = "-- PUMPE ROLE STARTUP"
local arguments = { ... }
local mode = arguments[1]
local modeProgram = string.lower(tostring(arguments[2] or ""))

-- Where this copy lives. /startup.lua names it, so this is where a computer's
-- programs are: /pumpe on everything Easy Deployment set up, and wherever a
-- Bank built by hand keeps its files. Booting never assumes /pumpe, which is
-- what lets a hand-built Bank update itself and still start.
local function homeDir()
    if type(shell) ~= "table" or type(shell.getRunningProgram) ~= "function" then
        return INSTALL_ROOT
    end
    return fs.getDir(shell.getRunningProgram() or "")
end

-- A Delivery Terminal in Pickup mode faces the public and leaves this file
-- behind. Booting with it, Ctrl+T is ignored from the first moment, before
-- anything below waits on the network: a customer who reboots the counter
-- comes back to the counter, not to a shell beside every locker. Only a
-- Delivery Terminal: a lock another program finds is a leftover.
local function keyboardLocked()
    return mode == "--boot" and modeProgram == "delivery"
        and (fs.exists(fs.combine(homeDir(), "keyboard.lock"))
            or fs.exists(fs.combine(INSTALL_ROOT, "keyboard.lock")))
end
if keyboardLocked() then os.pullEvent = os.pullEventRaw end

-- Every program there is. `words` is what search also looks at, so a kiosk
-- turns up for "shop" and the CCG console for "casino". `code` asks for the
-- operator's code first. `extra` files come with the program.
local PROGRAMS = {
    { id = "pumpe", name = "Pocket", file = "pumpe.lua",
      detail = "The phone: money, friends, apps",
      about = "Money, friends, tickets and travel papers, all in one pocket computer.",
      -- FoxyOS 13: the till is the Company app's Sell tab, so a shop's
      -- checkout is a Pocket too -- on a standing computer, with screens.
      -- FoxyOS 18: and there, the Pocket Desktop, which plays music too.
      words = "phone pocket foxy money wallet apps shop store till pos checkout"
          .. " sell pay kiosk desktop",
      extra = { "lib/desktop.lua", "lib/music.lua", "lib/musicui.lua" } },
    -- FoxyOS 13: merged into the Company app. Still bootable, so a kiosk
    -- that updates can say so and offer to become a Pocket.
    { id = "service", name = "Service Kiosk", file = "service_kiosk.lua",
      detail = "Now the Company app", about = "Merged into the Pocket.",
      hidden = true },
    { id = "delivery", name = "Delivery Terminal", file = "delivery_terminal.lua",
      detail = "Orders and pickup points",
      about = "Packs a shop's orders, or runs a pickup point with lockers.",
      words = "warehouse parcel locker pickup courier orders" },
    { id = "event", name = "Event Kiosk", file = "event_kiosk.lua",
      detail = "Tickets and the door",
      about = "Sells tickets and checks them at the door.",
      words = "tickets door concert show" },
    { id = "border", name = "Border Controller", file = "border_controller.lua",
      detail = "The visa gate",
      about = "Checks visas and opens the gate.",
      words = "visa passport gate travel territory country" },
    { id = "bank", name = "Bank Server", file = "bank_server.lua", code = true,
      detail = "Foxy: the economy itself",
      about = "Foxy's Bank Core: every balance in the world. Needs the operator's code.",
      words = "foxy core server money economy" },
    -- Its Core updates it over the cable, to exactly the release the Core
    -- runs, so booting never updates it from the internet: a Vault ahead of
    -- its Core would be answering another release's questions.
    { id = "vault", name = "Bank Vault", file = "bank_vault.lua", byCore = true,
      detail = "The other half of a Bank",
      about = "Holds history, chats, shops and mail for a Bank. Cable it to the Bank.",
      words = "vault records server pair cable" },
    { id = "tpbank", name = "3rd Party Bank Server", file = "bank_app_server.lua",
      detail = "Hosts somebody's own bank",
      about = "Runs a bank of your own, with its own app on every Pocket.",
      words = "third party bank app server" },
    { id = "admin", name = "Admin Terminal", file = "admin_terminal.lua", code = true,
      detail = "For the government",
      about = "Taxes, Digital IDs and the government's tools. Needs the operator's code.",
      words = "government tax admin myid id" },
    -- FoxyOS 17: the CCG is two. Each is its own download.
    { id = "ccgcasino", name = "CCG Casino", file = "ccg_casino.lua",
      detail = "A casino table, run by a company",
      about = "Roulette, Blackjack, Heads or Tails and Poker. Controlled from the CCG app.",
      words = "ccg casino bet roulette blackjack poker gamble dealer table music",
      extra = { "lib/music.lua" } },
    { id = "ccghome", name = "CCG Home", file = "ccg_home.lua",
      detail = "Free games at home",
      about = "Home Mode: free games for one player, a Pocket as the controller.",
      words = "ccg home game gaming snake arcade" },
    -- Until FoxyOS 17. Still bootable, so a CCG that updates is asked which
    -- of the two it is to be.
    { id = "ccg", name = "CCG", file = "ccg.lua",
      detail = "Now CCG Home or CCG Casino", about = "Split in FoxyOS 17.",
      hidden = true },
    { id = "ccgserver", name = "CCG Server", file = "ccg_server.lua",
      detail = "Runs the games",
      about = "The server the CCG consoles play against.",
      words = "casino bet game server trivia", extra = { "lib/trivia.lua" } },
    { id = "anchor", name = "GPS Anchor", file = "gps_anchor.lua",
      detail = "A positioning beacon",
      about = "One of the four beacons that tell a Pocket where it is.",
      words = "gps location position beacon" },
    { id = "apps", name = "App Server", file = "app_server.lua",
      detail = "Hosts the App Browser",
      about = "Serves the apps every Pocket can download.",
      words = "apps store browser server",
      extra = { "foxy.lua", "buckapp.lua", "revolution.lua", "wc.lua",
          "internet.lua", "shop.lua", "foxmail.lua", "company.lua",
          "brickbreaker.lua", "invt.lua", "yap.lua", "foxycloud.lua", "music.lua",
          "radio.lua", "artists.lua" } },
    { id = "internet", name = "Internet Server", file = "internet_server.lua",
      detail = "Hosts the web",
      about = "Serves the websites and domains of the web.",
      words = "web website internet domain server" },
    -- FoxyOS 16.3: FoxyCloud's storage. Run as many as you like -- five or
    -- more -- and everybody's files are spread across all of them.
    { id = "cloud", name = "Cloud Server", file = "cloud_server.lua",
      detail = "Storage for FoxyCloud",
      about = "Holds pieces of everybody's FoxyCloud files. Run five or more.",
      words = "cloud storage files foxycloud disk server" },
    -- FoxyOS 17: music. One Music Server keeps the library and runs the
    -- radios; a Music Player is a computer with speakers, signed in once.
    { id = "music", name = "Music Server", file = "music_server.lua",
      detail = "The Music Library and radios",
      about = "Keeps every song and runs the radios. Needs the operator's code.",
      words = "music songs radio dfpwm library server", extra = { "lib/music.lua" } },
    { id = "musicplayer", name = "Music Player", file = "music_player.lua",
      detail = "Plays music through speakers",
      about = "Plays the Music Library and the radios. Sign in, add a speaker.",
      words = "music player speaker songs radio dfpwm",
      extra = { "lib/music.lua", "lib/musicui.lua" } },
    -- FoxyOS 18.2: a company's radio station, on a frequency of its own.
    { id = "radio", name = "Radio Broadcaster", file = "radio_broadcaster.lua",
      detail = "Your company's radio station",
      about = "Runs one company's station on its own frequency. Earns from ad breaks.",
      words = "radio broadcaster station frequency fm dj ads company",
      extra = { "lib/music.lua" } },
    -- Retired in 7.1. Still bootable so an installed Tax Controller can say
    -- so instead of failing with an unknown program.
    { id = "tax", name = "Tax Controller", file = "tax_controller.lua",
      detail = "Retired", about = "Retired.", hidden = true },
}

-- What every program comes with. startup.lua is this file; it is installed
-- as installer.lua beside the program.
local COMMON_FILES = { "startup.lua", "config.lua", "lib/net.lua", "lib/ui.lua",
    "lib/update.lua", "lib/util.lua" }

local function programById(id)
    for _, program in ipairs(PROGRAMS) do
        if program.id == id then return program end
    end
    return nil
end

local function filesFor(program)
    local paths = { program.file }
    for _, path in ipairs(COMMON_FILES) do paths[#paths + 1] = path end
    for _, path in ipairs(program.extra or {}) do paths[#paths + 1] = path end
    return paths
end

local function installPath(path)
    return path == "startup.lua" and "installer.lua" or path
end

-- Drawing --------------------------------------------------------------------

local target = term.current()
-- 12.0: orange, like the fox and like every PUMPE device out of the box.
local theme = {
    background = colors.black, panel = colors.gray, panelAlt = colors.lightGray,
    ink = colors.white, muted = colors.lightGray, accent = colors.orange,
    accentDark = colors.brown, success = colors.lime, warning = colors.yellow,
    danger = colors.red,
}

-- FoxyOS 19: the same softened colours as every Foxy program. This file runs
-- before any of them are here, so it brings its own copy of lib/ui's, and of
-- its rounded buttons.
local PALETTE = {
    [colors.black] = 0x10131A, [colors.gray] = 0x272E3B, [colors.lightGray] = 0x8E99AD,
    [colors.white] = 0xF5F6F8, [colors.orange] = 0xFF9345, [colors.brown] = 0xA65A27,
    [colors.yellow] = 0xFFD166, [colors.lime] = 0x4CD486, [colors.green] = 0x2C9A5E,
    [colors.red] = 0xF0525F,
}
local function palette(on)
    local set = target.setPaletteColour or target.setPaletteColor
    if type(set) ~= "function" then return end
    for color, rgb in pairs(PALETTE) do
        pcall(function()
            if on then set(color, rgb) else set(color, term.nativePaletteColour(color)) end
        end)
    end
end
palette(true)

local function clear()
    target.setBackgroundColor(theme.background)
    target.setTextColor(theme.ink)
    target.clear()
    target.setCursorPos(1, 1)
end

local function fill(x, y, width, height, background)
    local screenWidth, screenHeight = target.getSize()
    width = math.max(0, math.min(width, screenWidth - x + 1))
    height = math.max(0, math.min(height, screenHeight - y + 1))
    if width <= 0 or height <= 0 then return end
    target.setBackgroundColor(background)
    local line = string.rep(" ", width)
    for row = y, y + height - 1 do
        if row >= 1 then
            target.setCursorPos(x, row)
            target.write(line)
        end
    end
end

local function writeAt(x, y, value, foreground, background)
    local screenWidth, screenHeight = target.getSize()
    if x < 1 or x > screenWidth or y < 1 or y > screenHeight then return end
    value = tostring(value or ""):sub(1, screenWidth - x + 1)
    if background then target.setBackgroundColor(background) end
    target.setTextColor(foreground or theme.ink)
    target.setCursorPos(x, y)
    target.write(value)
end

local function truncate(value, width)
    value = tostring(value or "")
    if #value <= width then return value end
    if width <= 2 then return value:sub(1, math.max(0, width)) end
    return value:sub(1, width - 2) .. ".."
end

local function center(y, value, foreground, background)
    local width = target.getSize()
    value = truncate(value, width - 2)
    writeAt(math.floor((width - #value) / 2) + 1, y, value, foreground, background)
end

local function wrapText(value, width)
    local lines, line = {}, ""
    for word in tostring(value or ""):gmatch("%S+") do
        local candidate = line == "" and word or (line .. " " .. word)
        if #candidate <= width then
            line = candidate
        else
            if line ~= "" then lines[#lines + 1] = line end
            line = truncate(word, width)
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

-- One character cell as two by three dots: `on` says which are lit, left to
-- right and top to bottom.
local function dots(x, y, on, color, background)
    local bits, swap = 0, on[6]
    for index = 1, 5 do
        if (on[index] or false) ~= (swap or false) then bits = bits + 2 ^ (index - 1) end
    end
    writeAt(x, y, string.char(128 + bits), swap and background or color,
        swap and color or background)
end

-- Three dots by five, so a page has a title you can read across the room.
local GLYPHS = {
    A = "010101111101101", B = "110101110101110", C = "011100100100011",
    D = "110101101101110", E = "111100110100111", F = "111100110100100",
    G = "011100101101011", H = "101101111101101", I = "111010010010111",
    J = "001001001101010", K = "101101110101101", L = "100100100100111",
    M = "101111111101101", N = "110101101101101", O = "111101101101111",
    P = "111101111100100", Q = "111101101111001", R = "110101110101101",
    S = "011100010001110", T = "111010010010010", U = "101101101101111",
    V = "101101101101010", W = "101101111111101", X = "101101010101101",
    Y = "101101010010010", Z = "111001010100111", ["3"] = "111001011001111",
}

-- `word` as large as fits in `room` cells by `rows`, in the middle of them,
-- on `background`. False when not even the smallest does.
local function wordmark(x, y, room, rows, word, color, background)
    word = string.upper(word)
    local scale
    for size = 1, 4 do
        if (#word * 4 - 1) * size <= room * 2 and 5 * size <= rows * 3 - 3 then scale = size end
    end
    if not scale then return false end
    local left = math.floor((room * 2 - (#word * 4 - 1) * scale) / 2)
    local top = math.floor((rows * 3 - 5 * scale) / 2)
    -- From whole cells, where that costs nothing: its edges stay sharp.
    if scale % 2 == 0 then left = left - left % 2 end
    local function lit(px, py)
        local column, row = math.floor((px - left) / scale), math.floor((py - top) / scale)
        if column < 0 or row < 0 or row > 4 or column % 4 == 3 then return false end
        local glyph = GLYPHS[word:sub(math.floor(column / 4) + 1, math.floor(column / 4) + 1)]
        local at = row * 3 + column % 4 + 1
        return glyph ~= nil and glyph:sub(at, at) == "1"
    end
    for row = 0, rows - 1 do
        for column = 0, room - 1 do
            local px, py = column * 2, row * 3
            dots(x + column, y + row, { lit(px, py), lit(px + 1, py), lit(px, py + 1),
                lit(px + 1, py + 1), lit(px, py + 2), lit(px + 1, py + 2) }, color, background)
        end
    end
    return true
end

-- The coloured band a page opens with, its name written large. Says where
-- the page goes on under it.
local function banner(word, color)
    local width, height = target.getSize()
    local rows = height >= 24 and 7 or height >= 16 and 5 or 3
    fill(1, 1, width, rows, color)
    if not wordmark(2, 1, width - 2, rows, word, colors.black, color) then
        center(math.ceil(rows / 2), word, colors.black, color)
    end
    return rows + 2
end

local function header(title, subtitle)
    local width = target.getSize()
    writeAt(3, 2, truncate(title, width - 4), theme.ink, theme.background)
    writeAt(3, 3, truncate(subtitle or "", width - 4), theme.muted)
end

-- Rounded corners, and a darker edge under it when it is one to press.
local LIPS = { [colors.lime] = colors.green, [colors.orange] = colors.brown,
    [colors.red] = colors.brown, [colors.gray] = colors.gray }
local function box(x, y, width, height, color)
    local lip = height >= 2 and LIPS[color] or nil
    local last, bottom = x + width - 1, y + height - 1
    local black = theme.background
    fill(x + 1, y, width - 2, height, color)
    if lip then
        for column = x, last do
            dots(column, bottom, { column > x, column < last }, lip, black)
        end
        bottom = bottom - 1
    end
    if height == 1 then
        fill(x, y, width, 1, color)
        return
    end
    for row = y, bottom do
        local first, final = row == y, row == bottom
        dots(x, row, { not first, true, true, true, not final or bottom == y, true }, color, black)
        dots(last, row, { true, not first, true, true, true, not final or bottom == y },
            color, black)
    end
end

local function button(buttons, id, x, y, width, height, label, background, foreground)
    background = background or theme.panel
    if background == theme.background then
        fill(x, y, width, height, background)
    else
        box(x, y, width, height, background)
    end
    local face = LIPS[background] and height > 1 and height - 1 or height
    local text = truncate(label, width - 2)
    writeAt(x + math.max(0, math.floor((width - #text) / 2)), y + math.floor((face - 1) / 2),
        text, foreground or theme.ink, background)
    buttons[#buttons + 1] = { id = id, x1 = x, y1 = y,
        x2 = x + width - 1, y2 = y + height - 1 }
end

-- A line of words to press, along the bottom of a page.
local function link(buttons, id, x, label, color)
    local _, height = target.getSize()
    writeAt(x, height, label, color or theme.muted, theme.background)
    buttons[#buttons + 1] = { id = id, x1 = x - 1, y1 = height, x2 = x + #label, y2 = height }
end

-- Waits for a tap on a button or a bound key. `typed`, when given, is what
-- any other printable character means; it comes back with the character.
local function waitForButton(buttons, bindings, typed)
    bindings = bindings or {}
    while true do
        local event = { os.pullEvent() }
        if event[1] == "mouse_click" or event[1] == "monitor_touch" then
            local x, y = event[3], event[4]
            for index = #buttons, 1, -1 do
                local item = buttons[index]
                if x >= item.x1 and x <= item.x2 and y >= item.y1 and y <= item.y2 then
                    return item.id
                end
            end
        elseif event[1] == "key" and bindings[event[2]] then
            return bindings[event[2]]
        elseif event[1] == "char" then
            if bindings[event[2]] then return bindings[event[2]] end
            if typed then return typed, event[2] end
        elseif event[1] == "terminate" then
            return "__terminate"
        end
    end
end

local function message(kind, title, body, duration)
    local width, height = target.getSize()
    local color = kind == "success" and theme.success
        or kind == "error" and theme.danger or theme.warning
    clear()
    local lines = wrapText(body or "", width - 6)
    local y = math.max(2, math.floor((height - 6 - math.min(#lines, 4)) / 2))
    box(math.floor(width / 2) - 3, y, 7, 3, color)
    writeAt(math.floor(width / 2), y + 1, kind == "success" and "\2" or "!", colors.black, color)
    center(y + 4, title, theme.ink, theme.background)
    for index = 1, math.min(#lines, 4) do
        center(y + 5 + index, lines[index], theme.muted, theme.background)
    end
    sleep(duration or 1.4)
end

local function enterKey(key)
    return type(keys) == "table" and (key == keys.enter or key == keys.numPadEnter)
end

-- Files ------------------------------------------------------------------------

local function readFile(path)
    local handle = fs.open(path, "r")
    if not handle then return nil end
    local body = handle.readAll()
    handle.close()
    return body
end

-- True, or nil and why: a full disk throws from write or close, and that
-- is an answer here, not a crash.
local function writeFile(path, body)
    local ok, err = pcall(function()
        local directory = fs.getDir(path)
        if directory ~= "" and not fs.exists(directory) then fs.makeDir(directory) end
        local handle = fs.open(path, "w")
        if not handle then error("Could not write " .. path, 0) end
        handle.write(body)
        handle.close()
    end)
    if ok then return true end
    return nil, tostring(err)
end

local function loadTable(body, name)
    if type(body) ~= "string" then return nil end
    local chunk = load(body, "=" .. (name or "config"), "t", {})
    if not chunk then return nil end
    local ok, value = pcall(chunk)
    if ok and type(value) == "table" then return value end
    return nil
end

local function versionParts(value)
    local major, minor, patch = tostring(value or ""):match("^(%d+)%.(%d+)%.(%d+)")
    if not major then return nil end
    return tonumber(major), tonumber(minor), tonumber(patch)
end

local function newerVersion(candidate, current)
    local a, b, c = versionParts(candidate)
    local x, y, z = versionParts(current)
    if not a or not x then return false end
    if a ~= x then return a > x end
    if b ~= y then return b > y end
    return c > z
end

local function installedVersion(root)
    local installed = loadTable(readFile(fs.combine(root, "config.lua")))
    return installed and tostring(installed.version or "0.0.0") or "0.0.0"
end

-- The program /startup.lua boots into, if Easy Deployment wrote it.
local function installedProgram()
    local body = readFile("/startup.lua")
    local id = body and body:match('--boot",%s*"(%w+)"')
    return id and programById(id) and id or nil
end

-- Ours to replace: missing, this file, or a boot entry this file wrote. By
-- the first line -- a program can mention the markers without being either.
local function ownStartup(body)
    return not body or body:sub(1, #HEADER) == HEADER
        or body:sub(1, #ROLE_MARKER) == ROLE_MARKER
end

local function writeStartup(program)
    if not ownStartup(readFile("/startup.lua")) then
        return false, "Your own /startup.lua was kept"
    end
    local written = writeFile("/startup.lua", ROLE_MARKER .. "\nshell.run(\"/"
        .. fs.combine(INSTALL_ROOT, "installer.lua") .. "\", \"--boot\", \""
        .. program.id .. "\")\n")
    if not written then return false, "/startup.lua could not be written" end
    return true
end

-- The release -------------------------------------------------------------------

local function yieldNow()
    os.queueEvent("pumpe_installer_yield")
    os.pullEvent("pumpe_installer_yield")
end

local function checksum(body)
    local hash = 5381
    for index = 1, #body do
        hash = (hash * 33 + string.byte(body, index)) % 4294967296
        if index % 4096 == 0 then yieldNow() end
    end
    -- By hand, as lib/util does: the proven way on ComputerCraft's Lua.
    local digits = {}
    for index = 8, 1, -1 do
        local digit = hash % 16
        digits[index] = ("0123456789abcdef"):sub(digit + 1, digit + 1)
        hash = math.floor(hash / 16)
    end
    return table.concat(digits)
end

local function httpReady()
    return type(http) == "table" and type(http.get) == "function"
end

local function fetchHttps(url, maximumBytes)
    if not httpReady() then return nil, "HTTP is switched off on this server" end
    local separator = url:find("?", 1, true) and "&" or "?"
    local ok, response, err = pcall(http.get, {
        url = url .. separator .. "pumpe=" .. tostring(os.epoch and os.epoch("utc")
            or os.clock()),
        headers = { ["Cache-Control"] = "no-cache" },
        binary = false, redirect = false, timeout = 10,
    })
    if not ok then return nil, tostring(response) end
    if not response then return nil, tostring(err or "GitHub did not answer") end
    local chunks, length = {}, 0
    while true do
        local chunk = response.read(8192)
        if not chunk then break end
        length = length + #chunk
        if length > maximumBytes then
            response.close()
            return nil, "A download was larger than the release says"
        end
        chunks[#chunks + 1] = chunk
    end
    response.close()
    return table.concat(chunks)
end

local function safePath(path)
    return type(path) == "string" and path ~= "" and path:sub(1, 1) ~= "/"
        and not path:find("..", 1, true) and path:match("^[%w_%-/%.]+$") ~= nil
end

local release = {}

-- The published manifest, read once per run. Every file in it, required or
-- optional, by the path it installs under.
local function readManifest()
    if release.manifest then return release.manifest end
    local body, err = fetchHttps(MANIFEST_URL, 256 * 1024)
    if not body then return nil, err end
    local ok, raw = pcall(textutils.unserializeJSON, body)
    if not ok or type(raw) ~= "table" or raw.schema ~= 1 or raw.channel ~= "stable"
        or not versionParts(raw.version) or type(raw.files) ~= "table" then
        return nil, "The release manifest could not be read"
    end
    local byPath = {}
    for _, key in ipairs({ "files", "extra_files", "optional_files" }) do
        for _, entry in ipairs(type(raw[key]) == "table" and raw[key] or {}) do
            local source = type(entry) == "table" and (entry.source or entry.path)
            if source and safePath(entry.path) and safePath(source)
                and not byPath[entry.path]
                and type(entry.size) == "number" and entry.size >= 1
                and entry.size <= 1024 * 1024 and type(entry.checksum) == "string"
                and entry.checksum:match("^%x%x%x%x%x%x%x%x$") then
                byPath[entry.path] = { path = entry.path, source = source,
                    size = entry.size, checksum = string.lower(entry.checksum) }
            end
        end
    end
    release.manifest = { version = raw.version, label = raw.label, byPath = byPath }
    return release.manifest
end

local function download(entry, version)
    local base = MANIFEST_URL:match("^(https://.*/)[^/]+$")
    local body, err = fetchHttps(base .. entry.source .. "?v=" .. tostring(version),
        entry.size + 1)
    if not body then return nil, err end
    if #body ~= entry.size or checksum(body) ~= entry.checksum then
        return nil, entry.path .. " did not match the release"
    end
    return body
end

local function releaseBytes(program, manifest)
    local total = 0
    for _, path in ipairs(filesFor(program)) do
        local entry = manifest and manifest.byPath[path]
        if not entry then return nil end
        total = total + entry.size
    end
    return total
end

-- Local settings survive a reinstall: a phone keeps its settings, a Bank its
-- government key. Any program but the Bank gets no government key at all.
local function configFor(program, body, existingPath, version)
    local stripped = program.id == "bank" and body
        or (body:gsub('(government_key%s*=%s*)"[^"]*"',
            '%1"CLIENT-NO-GOVERNMENT-ACCESS"', 1))
    local existing = loadTable(readFile(existingPath))
    local defaults = existing and loadTable(body)
    if not defaults then return stripped end
    local resets = type(defaults.config_resets) == "table" and defaults.config_resets or {}
    for key, value in pairs(existing) do
        if key ~= "version" and key ~= "config_resets" and key ~= "release_name"
            and value ~= resets[key] then
            defaults[key] = value
        end
    end
    defaults.version = version
    if program.id ~= "bank" then defaults.government_key = "CLIENT-NO-GOVERNMENT-ACCESS" end
    return "-- FoxyOS configuration. Local settings are kept when it is reinstalled.\n"
        .. "return " .. textutils.serialize(defaults) .. "\n"
end

-- While a download runs: the Pocket's circles, on every device, and a thin
-- bar along the bottom row, side to side.
local downloading = { fraction = 0 }
local function downloadFrame()
    local width, height = target.getSize()
    local filled = math.floor(width * downloading.fraction + 0.5)
    if filled > 0 then fill(1, height, filled, 1, theme.muted) end
end

local function progress(done, total)
    downloading.fraction = math.min(1, done / math.max(1, total))
    downloadFrame()
end

-- One circle opening from the middle in `color`, the bar kept on top: the
-- Pocket's own animation, as lib/ui draws it.
function downloading.wipe(color)
    local width, height = target.getSize()
    local cx, cy = (width + 1) / 2, (height + 1) / 2
    local reach = math.sqrt((width / 2) ^ 2 + (height * 0.75) ^ 2) + 1
    for frame = 1, 7 do
        local radius = reach * frame / 7
        for y = 1, height do
            local dy = (y - cy) * 1.5
            local span = radius * radius - dy * dy
            if span > 0 then
                local half = math.sqrt(span)
                local left = math.max(1, math.ceil(cx - half))
                local right = math.min(width, math.floor(cx + half))
                if right >= left then fill(left, y, right - left + 1, 1, color) end
            end
        end
        downloadFrame()
        sleep(0.05)
    end
end

-- FoxyOS 18.3.1: a few rounds of circles once an update is in, the bar full,
-- the way a Pocket installs.
function downloading.installed()
    downloading.fraction = 1
    for _ = 1, 3 do
        downloading.wipe(theme.accent)
        downloading.wipe(colors.black)
    end
end

-- Runs `work` with the circles going round, where the computer can run two
-- things at once.
local function circling(work)
    if type(parallel) ~= "table" or type(parallel.waitForAny) ~= "function" then
        return work()
    end
    local results = { n = 0 }
    parallel.waitForAny(function() results = table.pack(work()) end, function()
        while true do
            downloading.wipe(theme.accent)
            downloading.wipe(colors.black)
        end
    end)
    return table.unpack(results, 1, results.n)
end

-- Downloads a program's files into `root`, checks every one against the
-- release, then puts them all in place together or none at all.
-- FoxyOS 18.2: asked every time, once it is downloaded and before anything
-- is put in place. Cancel and delete throws the download away.
-- FoxyOS 18.3.1: `auto`, for an update at start-up, is how many seconds there
-- are to say no: nobody answering installs it, counted down on the screen.
-- A first install from Easy Deployment waits for its answer.
local function askInstall(program, manifest, total, auto)
    local width, height = target.getSize()
    clear()
    local y = banner("Foxy", theme.accent)
    center(y, program.name, theme.ink, theme.background)
    center(y + 1, "Ready: v" .. tostring(manifest.version) .. ", "
        .. math.ceil((total or 0) / 1024) .. " KiB", theme.muted)
    local buttons = {}
    button(buttons, "install", 3, height - 5, width - 4, 2, "Install", theme.success, colors.black)
    button(buttons, "cancel", 3, height - 2, width - 4, 2, "Cancel and delete")
    local left = auto
    local function countdown()
        if not left then return end
        local line, room = math.min(y + 3, height - 8), width - 8
        fill(1, line, width, 2, theme.background)
        center(line, "Installs itself in " .. left .. "s", theme.accent)
        fill(5, line + 1, room, 1, theme.panel)
        fill(5, line + 1, math.ceil(room * left / auto), 1, theme.accent)
    end
    countdown()
    local timer = left and os.startTimer(1)
    while true do
        local event = { os.pullEvent() }
        if event[1] == "timer" and event[2] == timer then
            left = left - 1
            if left <= 0 then return true end
            countdown()
            timer = os.startTimer(1)
        end
        if event[1] == "terminate" then return false end
        if event[1] == "mouse_click" or event[1] == "monitor_touch" then
            for _, item in ipairs(buttons) do
                if event[3] >= item.x1 and event[3] <= item.x2 and event[4] >= item.y1
                    and event[4] <= item.y2 then
                    return item.id == "install"
                end
            end
        elseif event[1] == "key" and enterKey(event[2]) then
            return true
        end
    end
end

local function install(program, root, manifest, timeout)
    local entries, total = {}, 0
    for _, path in ipairs(filesFor(program)) do
        local entry = manifest.byPath[path]
        if not entry then return nil, "The release has no " .. path end
        entries[#entries + 1] = entry
        total = total + entry.size
    end
    local free = fs.getFreeSpace(fs.exists(root) and root or "/")
    if type(free) == "number" and free < total + 8192 then
        return nil, "Needs " .. math.ceil((total + 8192 - free) / 1024)
            .. " KiB more free space"
    end
    local staging = fs.combine(root, ".deploy_tmp")
    local backup = fs.combine(root, ".deploy_backup")
    for _, stale in ipairs({ staging, backup }) do
        if fs.exists(stale) then fs.delete(stale) end
    end
    clear()
    local fetched, fetchError = circling(function()
        local done = 0
        for _, entry in ipairs(entries) do
            progress(done, total)
            local body, err = download(entry, manifest.version)
            if body and entry.path == "startup.lua" and body:sub(1, #HEADER) ~= HEADER then
                body, err = nil, "The release's installer is not Easy Deployment"
            end
            if body and entry.path == "config.lua" then
                body = configFor(program, body, fs.combine(root, "config.lua"),
                    manifest.version)
            end
            local written, writeError = false, err
            if body then
                written, writeError = writeFile(fs.combine(staging,
                    installPath(entry.path)), body)
            end
            if not written then
                if fs.exists(staging) then fs.delete(staging) end
                return nil, tostring(writeError or "Download failed")
            end
            done = done + entry.size
        end
        progress(done, total)
        return true
    end)
    if not fetched then return nil, fetchError end
    if not askInstall(program, manifest, total, timeout) then
        if fs.exists(staging) then fs.delete(staging) end
        return nil, "cancelled"
    end

    local moved = {}
    local ok, err = pcall(function()
        for _, entry in ipairs(entries) do
            local name = installPath(entry.path)
            local destination = fs.combine(root, name)
            if fs.exists(destination) then
                local saved = fs.combine(backup, name)
                if not fs.exists(fs.getDir(saved)) then fs.makeDir(fs.getDir(saved)) end
                fs.move(destination, saved)
            end
            if not fs.exists(fs.getDir(destination)) then
                fs.makeDir(fs.getDir(destination))
            end
            fs.move(fs.combine(staging, name), destination)
            moved[#moved + 1] = name
        end
    end)
    if not ok then
        for _, name in ipairs(moved) do
            local destination = fs.combine(root, name)
            if fs.exists(destination) then pcall(fs.delete, destination) end
        end
        for _, entry in ipairs(entries) do
            local name = installPath(entry.path)
            if fs.exists(fs.combine(backup, name)) then
                pcall(fs.move, fs.combine(backup, name), fs.combine(root, name))
            end
        end
    end
    for _, stale in ipairs({ staging, backup }) do
        if fs.exists(stale) then fs.delete(stale) end
    end
    if not ok then return nil, tostring(err) end
    return true
end

-- A newer Easy Deployment replaces this file and restarts, so the menu and
-- every boot run the newest one. Trusts the downloaded file's own version,
-- not the manifest's: a release published with a stale stamp would
-- otherwise install the same file and restart for ever.
local function updateSelf(manifest)
    local entry = manifest and manifest.byPath["startup.lua"]
    if not entry or not newerVersion(manifest.version, INSTALLER_VERSION) then
        return false
    end
    local body = download(entry, manifest.version)
    if not body or body:sub(1, #HEADER) ~= HEADER
        or not newerVersion(body:match('INSTALLER_VERSION = "([%d%.]+)"'),
            INSTALLER_VERSION) then
        return false
    end
    local path = shell.getRunningProgram()
    if not path or path == "" or path:sub(1, 4) == "rom/" then return false end
    local temporary, previous = path .. ".update", path .. ".previous"
    for _, stale in ipairs({ temporary, previous }) do
        if fs.exists(stale) then pcall(fs.delete, stale) end
    end
    local written = writeFile(temporary, body)
    local replaced = written and pcall(function()
        fs.move(path, previous)
        fs.move(temporary, path)
    end)
    if not replaced and fs.exists(previous) and not fs.exists(path) then
        pcall(fs.move, previous, path)
    end
    for _, stale in ipairs({ temporary, previous }) do
        if fs.exists(stale) then pcall(fs.delete, stale) end
    end
    if not replaced then return false end
    message("success", "Easy Deployment updated", "Now v"
        .. body:match('INSTALLER_VERSION = "([%d%.]+)"'), 0.6)
    os.reboot()
    return true
end

-- Asking -------------------------------------------------------------------------

local function operatorCode()
    local width, height = target.getSize()
    local value = ""
    local layout = { { "1", "2", "3" }, { "4", "5", "6" }, { "7", "8", "9" },
        { "C", "0", "\17" } }
    while true do
        clear()
        header("Operator code", "Four digits")
        local buttons = {}
        for index = 1, 4 do
            writeAt(math.floor(width / 2) - 4 + index * 2, 5, "\7",
                index <= #value and theme.accent or theme.panel, theme.background)
        end
        local tall = height >= 19 and 2 or 1
        local keyWidth = math.max(5, math.min(12, math.floor((width - 6) / 3)))
        local left = math.floor((width - (keyWidth * 3 + 2)) / 2) + 1
        for row = 1, 4 do
            for column = 1, 3 do
                local label = layout[row][column]
                button(buttons, "pin:" .. label, left + (column - 1) * (keyWidth + 1),
                    7 + (row - 1) * (tall + 1), keyWidth, tall, label, theme.panel,
                    label:match("%d") and theme.ink or theme.muted)
            end
        end
        writeAt(1, 2, "\17", theme.accent, theme.background)
        buttons[#buttons + 1] = { id = "back", x1 = 1, y1 = 1, x2 = 16, y2 = 3 }
        local bindings = {}
        for digit = 0, 9 do bindings[tostring(digit)] = "pin:" .. digit end
        if type(keys) == "table" then bindings[keys.backspace] = "pin:\17" end
        local action = waitForButton(buttons, bindings)
        if action == "back" or action == "__terminate" then return nil end
        local key = action and action:match("^pin:(.)$")
        if key == "C" then
            value = ""
        elseif key == "\17" then
            value = value:sub(1, -2)
        elseif key then
            value = value .. key
            if #value == 4 then return value end
        end
    end
end

-- Screens --------------------------------------------------------------------------

-- A program's own full screen: the PUMPE's is the first thing anybody sees,
-- and every other program gets the same one from search. Returns "install",
-- "open", "search" (with what was typed), "back", "start" or "exit".
local function programScreen(program, installed, first)
    local width, height = target.getSize()
    clear()
    local top = banner(program.name, theme.accent)
    local compact = height < 16
    local buttonY = height - (compact and 3 or 6)
    if not first and not compact then buttonY = height - 3 end
    for index, line in ipairs(wrapText(program.about, width - 4)) do
        local y = top + index - 1
        if y <= buttonY - 3 then center(y, line, theme.ink, theme.background) end
    end
    local mine = installed == program.id
    local buttons = {}
    button(buttons, mine and "open" or "install", 3, buttonY, width - 4, 2,
        mine and "Open" or "Install", theme.success, colors.black)

    local manifest = release.manifest
    local status
    if mine then
        status = "Installed, v" .. installedVersion(INSTALL_ROOT)
    elseif not httpReady() then
        status = "HTTP is off: nothing can download"
    elseif manifest then
        local bytes = releaseBytes(program, manifest)
        status = "v" .. manifest.version .. (bytes and (", "
            .. math.ceil(bytes / 1024) .. " KiB") or "")
    else
        status = "GitHub cannot be reached right now"
    end
    if first and installed and not mine then
        status = "This computer is a " .. programById(installed).name
    end
    center(buttonY - 2, status, theme.muted, theme.background)

    if first then
        if not compact then
            box(3, height - 3, width - 4, 2, theme.panel)
            writeAt(5, height - 3, "Search programs", theme.muted, theme.panel)
            buttons[#buttons + 1] = { id = "search", x1 = 1, y1 = height - 3, x2 = width,
                y2 = height - 2 }
        else
            link(buttons, "search", math.floor(width / 2) - 2, "Search", theme.accent)
        end
        link(buttons, "exit", 3, "Exit")
        if installed and not mine then
            link(buttons, "start", width - 6, "Start", theme.success)
        end
    else
        link(buttons, "back", 3, "\17 Back", theme.accent)
    end
    if mine then link(buttons, "install", width - 10, "Reinstall") end

    local bindings = {}
    if type(keys) == "table" then
        bindings[keys.enter] = mine and "open" or "install"
        if keys.numPadEnter then bindings[keys.numPadEnter] = bindings[keys.enter] end
        if first then
            bindings[keys.down] = "search"
        else
            bindings[keys.backspace] = "back"
            bindings[keys.up] = "back"
        end
    end
    local action, typed = waitForButton(buttons, bindings, first and "search" or nil)
    if action == "__terminate" then return first and "exit" or "back" end
    return action, typed
end

-- A new world, 12.0 Final ----------------------------------------------------------
-- Nothing is installed here and nothing on the network answers as a Bank:
-- before anybody can have a PUMPE, somebody has to be Foxy. So instead of
-- the PUMPE, the first screen says so and fetches the Bank Server.

local BANK_PROTOCOL = "PUMPE_BANK_V5"

-- True when a Bank answers, false when none does, nil when this computer
-- cannot tell -- no modem, so no network to ask.
local function bankAnswers()
    if type(rednet) ~= "table" or type(peripheral) ~= "table" then return nil end
    local opened = false
    for _, side in ipairs(peripheral.getNames()) do
        if peripheral.getType(side) == "modem" and pcall(rednet.open, side) then
            opened = true
        end
    end
    if not opened then return nil end
    local ok, found = pcall(rednet.lookup, BANK_PROTOCOL)
    if not ok then return nil end
    return found ~= nil
end

-- Returns "bank", "skip" or "exit".
local function welcomeScreen()
    local width, height = target.getSize()
    clear()
    local top = banner("Foxy", theme.accent)
    center(top, "Welcome to Foxy", theme.ink, theme.background)
    local buttonY = height - 5
    local about = wrapText("A new world: no Bank answers here. Make this computer its"
        .. " Bank Server.", width - 4)
    for index, line in ipairs(about) do
        local y = top + 1 + index
        if y <= buttonY - 3 then center(y, line, theme.muted) end
    end
    local buttons = {}
    button(buttons, "bank", 3, buttonY, width - 4, 2, "Get the Bank Server",
        theme.success, colors.black)
    local bank = programById("bank")
    local manifest = release.manifest
    local bytes = manifest and releaseBytes(bank, manifest)
    center(buttonY - 2, not httpReady() and "HTTP is off: nothing can download"
        or manifest and ("v" .. manifest.version
            .. (bytes and (", " .. math.ceil(bytes / 1024) .. " KiB") or ""))
        or "GitHub cannot be reached right now", theme.muted, theme.background)
    button(buttons, "skip", 3, height - 2, width - 4, 2, "Not now")
    local bindings = {}
    if type(keys) == "table" then
        bindings[keys.enter] = "bank"
        if keys.numPadEnter then bindings[keys.numPadEnter] = "bank" end
    end
    local action = waitForButton(buttons, bindings)
    if action == "__terminate" then return "exit" end
    return action
end

-- Every program whose name, description or keywords hold every word typed,
-- best first: a name that starts with it, then a word in the name that does,
-- then anywhere at all. Nothing typed is every program, in the usual order.
local function search(query)
    local results = {}
    for order, program in ipairs(PROGRAMS) do
        if not program.hidden then
            local name = string.lower(program.name)
            local everything = string.lower(program.name .. " " .. program.detail
                .. " " .. (program.words or "") .. " " .. program.id)
            local score = 0
            for word in string.lower(query):gmatch("%S+") do
                if name:sub(1, #word) == word then
                    score = score + 3
                elseif (" " .. name):find(" " .. word, 1, true) then
                    score = score + 2
                elseif everything:find(word, 1, true) then
                    score = score + 1
                else
                    score = nil
                    break
                end
            end
            if score then
                results[#results + 1] = { program = program, score = score,
                    order = order }
            end
        end
    end
    table.sort(results, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.order < b.order
    end)
    return results
end

-- The search box. Results change with every key; up/down move through them,
-- Enter or a tap opens one, and up from the top (or backspace on an empty
-- box) goes back to the PUMPE. Returns a program, "back" or "exit", and
-- what was in the box, so coming back from a program finds it still there.
local function searchScreen(installed, query)
    query = query or ""
    local selected, top = 1, 1
    while true do
        local width, height = target.getSize()
        local results = search(query)
        selected = math.max(1, math.min(selected, #results))
        local rows = height >= 16 and 3 or 1
        local listTop = 8
        local visible = math.max(1, math.floor((height - listTop + 1 + (rows > 1 and 1 or 0))
            / rows))
        if selected < top then top = selected end
        if selected >= top + visible then top = selected - visible + 1 end

        clear()
        header("Every program", #results == 0 and "Nothing matches"
            or #results .. (#results == 1 and " program" or " programs"))
        local hits = {}
        writeAt(1, 2, "\17", theme.accent, theme.background)
        hits[1] = { id = "back", x1 = 1, y1 = 1, x2 = width, y2 = 3 }
        box(2, 5, width - 2, 2, theme.panel)
        local room = width - 7
        local shown = #query > room and query:sub(-room) or query
        writeAt(4, 5, shown == "" and "Type to search" or shown,
            shown == "" and theme.muted or theme.ink, theme.panel)
        fill(4 + #shown, 5, 1, 1, theme.accent)
        if shown == "" then writeAt(4, 5, "T", colors.black, theme.accent) end
        for index = top, math.min(#results, top + visible - 1) do
            local program = results[index].program
            local y = listTop + (index - top) * rows
            local here, on = installed == program.id, index == selected
            local tall = math.min(rows, 2)
            fill(2, y, 1, tall, on and theme.accent or theme.panel)
            local right = here and "Installed" or program.code and "Code" or ""
            writeAt(4, y, truncate(program.name, width - 6 - #right),
                on and theme.accent or theme.ink, theme.background)
            writeAt(width - #right - 1, y, right, here and theme.success or theme.muted)
            if rows > 1 then
                writeAt(4, y + 1, truncate(program.detail, width - 6), theme.muted)
            end
            hits[#hits + 1] = { id = index, x1 = 1, y1 = y, x2 = width,
                y2 = y + tall - 1 }
        end
        if #results > visible then
            local track = height - listTop + 1
            local thumb = math.max(1, math.floor(track * visible / #results))
            fill(width, listTop, 1, track, theme.panel)
            fill(width, listTop + math.floor((track - thumb) * (top - 1)
                / math.max(1, #results - visible) + 0.5), 1, thumb, theme.muted)
        end

        local event = { os.pullEvent() }
        local kind = event[1]
        if kind == "char" or kind == "paste" then
            query, selected, top = query .. event[2], 1, 1
        elseif kind == "key" and type(keys) == "table" then
            local key = event[2]
            if key == keys.backspace then
                if query == "" then return "back", query end
                query, selected, top = query:sub(1, -2), 1, 1
            elseif enterKey(key) then
                if results[selected] then return results[selected].program, query end
            elseif key == keys.down then
                selected = math.min(#results, selected + 1)
            elseif key == keys.up then
                if selected <= 1 then return "back", query end
                selected = selected - 1
            end
        elseif kind == "mouse_scroll" then
            selected = math.max(1, math.min(#results, selected + event[2]))
        elseif kind == "mouse_click" or kind == "monitor_touch" then
            for index = #hits, 1, -1 do
                local hit = hits[index]
                if event[3] >= hit.x1 and event[3] <= hit.x2
                    and event[4] >= hit.y1 and event[4] <= hit.y2 then
                    if hit.id == "back" then return "back", query end
                    return results[hit.id].program, query
                end
            end
        elseif kind == "terminate" then
            return "exit", query
        end
    end
end

-- Installing from the menu: the code where one is needed, the download,
-- the boot entry, and a restart into the program.
local function installChosen(program)
    if program.code then
        local code = operatorCode()
        if not code then return end
        if code ~= PROTECTED_CODE then
            message("error", "Wrong code", "Nothing was installed", 1.4)
            return
        end
    end
    if not httpReady() then
        message("error", "HTTP is off", "Easy Deployment downloads from GitHub."
            .. " Switch http on in ComputerCraft's server config.", 3)
        return
    end
    local manifest, manifestError = readManifest()
    if not manifest then
        message("error", "Release unreachable", manifestError, 2.2)
        return
    end
    local ok, err = install(program, INSTALL_ROOT, manifest)
    if err == "cancelled" then
        message("warning", "Not installed", "The download was deleted", 1.2)
        return
    end
    if not ok then
        message("error", "Install failed", err, 2.4)
        return
    end
    local booting, note = writeStartup(program)
    message("success", program.name .. " is ready", booting
        and ("v" .. manifest.version .. ", starting it now") or note, 1.2)
    if booting then
        os.reboot()
    else
        shell.run(fs.combine(INSTALL_ROOT, program.file))
    end
    return true
end

local function openProgram(program)
    local path = fs.combine(INSTALL_ROOT, program.file)
    if not fs.exists(path) then
        message("error", "Not installed", "Install " .. program.name .. " first", 1.6)
        return false
    end
    clear()
    shell.run("/" .. path)
    return true
end

-- Booting ----------------------------------------------------------------------

-- Starts the program beside this copy, after updating it when the release
-- is newer. /startup.lua is never rewritten here: it already points at this
-- copy, and this copy is wherever the program is.
local function bootProgram(program)
    local home = homeDir()
    local root = fs.exists(fs.combine(home, program.file)) and home or INSTALL_ROOT
    local manifest = httpReady() and readManifest()
    if manifest then
        updateSelf(manifest)
        if (newerVersion(manifest.version, installedVersion(root)) and not program.byCore)
            or not fs.exists(fs.combine(root, program.file)) then
            if install(program, root, manifest, 30) then
                downloading.installed()
                message("success", "Updated to v" .. manifest.version,
                    "Restarting " .. program.name, 0.6)
                os.reboot()
                return
            end
        end
    end
    local path = fs.combine(root, program.file)
    if not fs.exists(path) then
        message("error", "Program missing", "Run Easy Deployment again", 2)
        return
    end
    shell.run("/" .. path)
    -- A locked counter never ends on purpose. If it ended anyway, start
    -- again rather than leave the shell open at a public counter.
    if keyboardLocked() then
        sleep(3)
        os.reboot()
    end
end

if mode == "--auto" then
    -- lib/net asks this when a program cannot update itself. Quietly: only
    -- a newer release is installed, and then the computer restarts into it.
    local program = programById(modeProgram)
    local manifest = program and httpReady() and readManifest()
    if manifest and newerVersion(manifest.version, installedVersion(homeDir())) then
        if install(program, homeDir(), manifest, 30) then
            downloading.installed()
            os.reboot()
            return true
        end
    end
    return false
end

if mode == "--boot" then
    local program = programById(modeProgram)
    if program then return bootProgram(program) end
    message("error", "Unknown program", modeProgram .. ": pick one instead", 2)
end

-- FoxyOS 13: a program asking for another to be installed here -- a Service
-- Kiosk turning itself into a Pocket. Only what anybody may install: a
-- program behind the operator's code still goes through the menu.
if mode == "--install" then
    local program = programById(modeProgram)
    if program and not program.code and not program.hidden then
        if installChosen(program) then return end
    else
        message("error", "Not installed", modeProgram .. ": pick one instead", 2)
    end
end

-- The menu ------------------------------------------------------------------------

do
    local width, height = target.getSize()
    clear()
    local top = math.max(1, math.floor(height / 2) - 4)
    wordmark(1, top, width, 5, "Foxy", theme.accent, theme.background)
    center(top + 6, "Easy Deployment", theme.ink, theme.background)
    center(top + 7, "FoxyOS " .. (INSTALLER_VERSION:match("^(%d+)") or ""), theme.muted)
    if httpReady() and readManifest() then updateSelf(release.manifest) end
end

local pumpe = programById("pumpe")
local screen, chosen, searched = "pumpe", nil, nil
if not installedProgram() then
    local width, height = target.getSize()
    clear()
    wordmark(1, math.max(1, math.floor(height / 2) - 4), width, 5, "Foxy", theme.accent,
        theme.background)
    center(math.max(1, math.floor(height / 2) - 4) + 6, "Looking for a Bank", theme.muted,
        theme.background)
    if bankAnswers() == false then screen = "welcome" end
end
while true do
    local installed = installedProgram()
    local action
    if screen == "welcome" then
        local answer = welcomeScreen()
        if answer == "bank" then
            chosen, action = programById("bank"), "install"
        elseif answer == "exit" then
            action = "exit"
        else
            screen = "pumpe"
        end
    elseif screen == "pumpe" then
        -- Whatever was typed here starts the search.
        action, searched = programScreen(pumpe, installed, true)
        chosen = pumpe
    elseif screen == "search" then
        local found
        found, searched = searchScreen(installed, searched)
        if type(found) == "table" then
            chosen, screen = found, "program"
        else
            action = found
        end
    else
        action = programScreen(chosen, installed, false)
    end
    if action == "exit" then
        break
    elseif action == "search" then
        screen = "search"
    elseif action == "back" then
        screen = screen == "program" and "search" or "pumpe"
    elseif action == "install" then
        if installChosen(chosen) then break end
    elseif action == "open" then
        if openProgram(chosen) then break end
    elseif action == "start" then
        if openProgram(programById(installed)) then break end
    end
end

palette(false)
clear()
print("Easy Deployment closed.")
