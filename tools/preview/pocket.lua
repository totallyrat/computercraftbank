-- A Pocket to look at: the real pumpe.lua, lib/ui and apps, signed in against
-- a real Bank Core and Vault with people, chats, a shop, mail and music in
-- it, on a screen that remembers every colour. Drive it with taps and typing
-- and it writes each screen down for tools/preview/render.py to draw.
--
--   cd tests && lua5.3 ../tools/preview/pocket.lua <script.lua> <out.txt> [w h]
--
-- The script is given `p`: p.tap("words on the screen") or p.tap(x, y),
-- p.press("button id"), p.type("text"), p.key(keys.enter), p.scroll(1),
-- p.tick(n), p.app("YAP"), p.home(), p.shot("name").

package.path = "../?.lua;../?/init.lua;" .. package.path
local scriptPath, outPath = arg[1], arg[2]
local WIDTH, HEIGHT = tonumber(arg[3]) or 26, tonumber(arg[4]) or 20
local realLoadfile, realOpen = loadfile, io.open

sleep = function() end
require("config").cloud_chunk_size = 6000
local harness = require("bank_pair_harness")
local bank = harness.pair()
local config, util, net = require("config"), require("lib.util"), require("lib.net")
os.time = function() return 14.4 end
local world = require("cloud_harness").start(harness, bank)
local as = world.as
world.beatAll()
local POCKET, MUSIC_ID = world.pocket, 30

-- People ----------------------------------------------------------------------------------

local ana = bank.register("Ana Fox", "1234")
local kit = bank.register("Kit Wolf", "5678")
local noa = bank.register("Noa Hare", "4321")
local pia = bank.register("Pia Badger", "2222")
local lee = bank.register("Lee Owl", "1111")
bank.fund(ana, 1840)
bank.fund(kit, 900)
bank.fund(noa, 300)
local function try(action, payload)
    local ok, result = pcall(bank.request, action, payload)
    if not ok and os.getenv("PREVIEW_DEBUG") then
        io.stderr:write(action, ": ", type(result) == "table" and tostring(result.message)
            or tostring(result), "\n")
    end
    return ok and result or nil
end
for _, friend in ipairs({ kit, noa, pia }) do
    try("FRIEND_REQUEST", bank.as(ana, { name = friend.name }))
    try("FRIEND_REQUEST", bank.as(friend, { name = "Ana Fox" }))
end
try("FRIEND_REQUEST", bank.as(lee, { name = "Ana Fox" }))

local function chat(who, other, lines)
    local started = try("CHAT_START", bank.as(who, { account_ids = { other.id } }))
    if not started then return end
    local id = started.conversation.conversation_id
    for _, line in ipairs(lines) do
        bank.advanceMs(65000)
        try("CHAT_SEND", bank.as(line[1], { conversation_id = id, body = line[2] }))
    end
    return id
end
local kitChat = chat(ana, kit, {
    { kit, "Hey! Are you coming to the harbour tonight?" },
    { ana, "Yes, after I close the shop. Around 9?" },
    { kit, "Perfect. Bring the boat keys, I left mine at Noa's place" },
    { ana, "Will do" },
    { kit, "Also Pia says she found a whole stack of prismarine under the old bridge" },
})
try("CHAT_REQUEST_MONEY", bank.as(kit, { conversation_id = kitChat, amount = 24 }))
chat(noa, ana, { { noa, "Did you see the new song?" } })
chat(pia, ana, { { pia, "Thanks for the lift yesterday!" }, { ana, "Any time" } })
local group = try("CHAT_START", bank.as(ana, { account_ids = { kit.id, noa.id },
    title = "Harbour crew" }))
if group then
    try("CHAT_SEND", bank.as(noa, { conversation_id = group.conversation.conversation_id,
        body = "Who has the map?" }))
end

-- A company with a shop.
local company = try("COMPANY_CREATE", bank.as(ana, { company_name = "Fox Bakery" }))
local companyId = company and (company.company_id or company.company and company.company.company_id)
if companyId then
    for _, product in ipairs({ { "Sourdough loaf", 6 }, { "Honey bun", 3 }, { "Berry pie", 11 },
        { "Hot cocoa", 4 }, { "Fox cookie", 2 } }) do
        try("COMPANY_PRODUCT_ADD", bank.as(ana, { app_id = "COMPANY", company_id = companyId,
            name = product[1], price = product[2], kind = "one_time" }))
    end
end

-- Kit's store, with a till and a pickup point.
local kitStore = { items = {} }
do
    local function terminal(name)
        local made = try("KIOSK_REGISTER", { name = name })
        local function as(extra)
            local payload = { terminal_id = made.terminal_id, terminal_token = made.terminal_token }
            for key, value in pairs(extra or {}) do payload[key] = value end
            return payload
        end
        local owner = try("KIOSK_OWNER_LOGIN", as({ name = "Kit Wolf", pin = "5678" }))
        return as, owner and owner.owner_session
    end
    local till, session = terminal("Wolf Goods Till")
    local made = try("CREATE_COMPANY", till({ owner_session = session,
        company_name = "Wolf Goods" }))
    local id = made and made.company.company_id
    try("LINK_TERMINAL", till({ owner_session = session, company_id = id }))
    for _, item in ipairs({ { "Oak lamp", 20, "Bright, and it does not burn" },
        { "Wool rug", 35, "Three by two" }, { "Copper kettle", 14, "Sings when it boils" },
        { "Fishing rod", 9 }, { "Winter coat", 60, "Wolf-warm" } }) do
        local added = try("ADD_PRODUCT", till({ name = item[1], price = item[2],
            kind = "one_time" }))
        if added then
            kitStore.items[#kitStore.items + 1] = added.item.item_id
            try("SHOP_PRODUCT", till({ item_id = added.item.item_id, online = true,
                blurb = item[3] }))
        end
    end
    try("SHOP_SETUP", till({ color = "cyan", tagline = "Lamps, rugs, warm things", home = true,
        pickup = true, fee = 5, open = true }))
    local depot, depotSession = terminal("Warehouse")
    try("LINK_TERMINAL", depot({ owner_session = depotSession, company_id = id }))
    try("PICKUP_REGISTER", depot({ name = "Spawn Lockers", x = 10, y = 64, z = -20 }))
    kitStore.id, kitStore.till, kitStore.depot = id, till(), depot()
    kitStore.till.name, kitStore.depot.name = "Wolf Goods Till", "Warehouse"
end

-- Music -----------------------------------------------------------------------------------------

-- The server's own screen is made before the Pocket's: calls go on to it.
local serverScreen = setmetatable({}, { __index = function(_, method)
    return function(...) return term.current()[method](...) end
end })
local oldCurrent, oldUi, ui = term.current, package.loaded["lib.ui"], nil
term.current = function() return serverScreen end
package.loaded["lib.ui"] = setmetatable({}, { __index = function(_, key) return ui[key] end })
local server = world.attach(MUSIC_ID, "music_server.lua", config.music_protocol, "music_server")
term.current, package.loaded["lib.ui"] = oldCurrent, oldUi
local registered = bank.core.actions.MUSIC_SERVER_REGISTER({ code = "4040" }, MUSIC_ID)
server.state.server_token, server.state.server_id = registered.server_token,
    registered.server_id
as(MUSIC_ID, server.background.step)
world.beatAll()
for index, song in ipairs({ { "Harbour Lights", "Noa Hare", "Lo-fi" },
    { "Fox Trot", "Ana Fox", "Swing" }, { "Night Run", "Kit & Noa Hare", "Synthwave" },
    { "Prismarine", "Pia Badger", "Lo-fi" }, { "Redstone Heart", "Kit", "Synthwave" } }) do
    as(MUSIC_ID, server.library.import, { title = song[1], artist = song[2], kind = "song",
        genre = song[3], uploader_name = "Foxy Records" }, string.rep("s", 6000 * index))
end

-- The Pocket ------------------------------------------------------------------------------------

local APPS = {
    { "FOXY", "Foxy", "foxy.lua" }, { "MAIL", "FoxMail", "foxmail.lua" },
    { "YAP", "Yap!", "yap.lua" }, { "CLOUD", "FoxyCloud", "foxycloud.lua" },
    { "MUSIC", "Music", "music.lua" }, { "RADIO", "Radio", "radio.lua" },
    { "ARTISTS", "Music for Artists", "artists.lua" }, { "COMPANY", "Company", "company.lua" },
    { "SHOP", "Shop", "shop.lua" }, { "INVT", "INVT", "invt.lua" },
    { "NET", "Internet", "internet.lua" }, { "WC", "Website Crafter", "wc.lua" },
}
local bodies, list = {}, {}
for _, app in ipairs(APPS) do
    local handle = assert(realOpen("../" .. app[3], "rb"))
    bodies["pumpe/apps/" .. app[1] .. ".lua"] = handle:read("a")
    handle:close()
    list[#list + 1] = { app_id = app[1], name = app[2], version = "1", author = "Foxy",
        description = app[2] }
end
world.disks.pumpe = { files = bodies, dirs = { ["pumpe/apps"] = true }, capacity = 50000000 }
local loadTable = util.loadTable
util.loadTable = function(path, fallback)
    if tostring(path):find("pumpe_apps.dat", 1, true) then return { list = list } end
    return loadTable(path, fallback)
end
loadfile = function(path, ...)
    local key = tostring(path):gsub("^/+", "")
    if bodies[key] then return load(bodies[key], "@" .. path, ...) end
    return realLoadfile(path, ...)
end

local screen = dofile("screen_harness.lua")
local display = screen.terminal(WIDTH, HEIGHT)
window = dofile("window_stub.lua")
parallel = { waitForAny = function(first) first() end }
local timers, queued = {}, {}
os.startTimer = function() timers[#timers + 1] = #timers + 1 return #timers end
os.cancelTimer = function() end
os.queueEvent = function(...) queued[#queued + 1] = table.pack(...) end
os.pullEventRaw = coroutine.yield
os.pullEvent = function(filter)
    local event
    repeat
        event = table.pack(coroutine.yield(filter))
        if event[1] == "terminate" then error("Terminated", 0) end
    until not filter or event[1] == filter
    return table.unpack(event, 1, event.n)
end
local current = display
term = { current = function() return current end,
    redirect = function(to) local before = current current = to return before end }
shell = { getRunningProgram = function() return "/pumpe/pumpe.lua" end }
http = nil

ui = dofile("../lib/ui.lua")
package.loaded["lib.ui"] = ui
local latest
local Scene = getmetatable(ui.scene(display)).__index
local realWait = Scene.wait
Scene.wait = function(self, ...)
    latest = self
    return realWait(self, ...)
end
PUMPE_DESK_TEST = true
local pocket = as(POCKET, assert(realLoadfile("../pumpe.lua")))
PUMPE_DESK_TEST = nil
assert(as(POCKET, pocket.signIn, "Ana Fox", "1234"), "signed in")
pocket.device.onboarding_complete, pocket.device.desktop = true, false
pocket.device.guide_done, pocket.device.guide_seen = true, true
-- Already signed up to Yap!, so its pages can be looked at.
do
    local load = util.loadTable
    util.loadTable = function(path, fallback)
        if tostring(path):match("YAP%.dat$") then return { verified = { [ana.id] = true } } end
        return load(path, fallback)
    end
end
for _, who in ipairs({ ana, kit, noa, pia, lee }) do
    try("FOXY_LOGIN_APPROVE", bank.as(who, { app_id = "YAP", app_name = "Yap!",
        scopes = { "name", "friends" } }))
end
for who, name in pairs({ [ana] = "ana.fox", [kit] = "kit.wolf", [noa] = "noa" }) do
    try("MAIL_CLAIM", bank.as(who, { name = name }))
end
try("MAIL_SEND", bank.as(kit, { from = "kit.wolf@foxy.com", to = "ana.fox@foxy.com",
    subject = "The bridge", body = "Hi Ana! The bridge is finished and the town would like to pay"
        .. " you for the wood. Can you come by before noon? Bring the receipt, and a hat, it is"
        .. " very windy up there." }))
try("MAIL_SEND", bank.as(noa, { from = "noa@foxy.com", to = "ana.fox@foxy.com",
    subject = "Saddle", body = "Is it still for sale?" }))
try("MAIL_SEND", bank.as(ana, { from = "ana.fox@foxy.com", to = "noa@foxy.com",
    subject = "Re: Saddle", body = "Yes!" }))
local function yap(who, body, collection, parent)
    bank.advanceMs(70000)
    local made = try("APP_DATA_PUT", bank.as(who, { app_id = "YAP", collection = collection or "posts",
        parent = parent, data = { body = body } }))
    return made and made.record and made.record.id or made and made.id
end
local cake = yap(kit, "Cake at the bakery until noon. Bring your own plate, we ran out again")
yap(noa, "Any left?", "comments", cake)
yap(pia, "I took the last two, sorry not sorry", "comments", cake)
yap(lee, "The bridge is finished!")
yap(noa, "Does anybody have a spare saddle? I will trade three diamonds or a very good dog")
yap(ana, "Shop opens tomorrow")
try("APP_DATA_REACT", bank.as(ana, { app_id = "YAP", collection = "posts", id = cake, on = true }))
pocket.device.included = { YAP = true, CLOUD = true, MUSIC = true, RADIO = true, ARTISTS = true }

-- What apps keep on the phone, kept for as long as the preview runs.
local kept, realRead, realWrite, realExists = {}, util.readFile, util.writeFile, fs.exists
util.writeFile = function(path, body)
    if tostring(path):match("%.dat$") then kept[path] = body return end
    return realWrite(path, body)
end
util.readFile = function(path)
    if kept[path] then return kept[path] end
    return realRead(path)
end
fs.exists = function(path) return kept[path] ~= nil or realExists(path) end
textutils = textutils or {}
textutils.serialize = textutils.serialize or function(value)
    local function put(item)
        if type(item) ~= "table" then
            return type(item) == "string" and string.format("%q", item) or tostring(item)
        end
        local parts = {}
        for key, entry in pairs(item) do parts[#parts + 1] = "[" .. put(key) .. "]=" .. put(entry) end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return put(value)
end
textutils.unserialize = textutils.unserialize or function(body)
    local made = load("return " .. tostring(body))
    return made and made()
end
world.beatAll()
as(MUSIC_ID, server.background.step)
local p = { bank = bank, world = world, server = server, pocket = pocket, ui = ui,
    ana = ana, kit = kit, noa = noa, pia = pia, lee = lee, display = display,
    company_id = companyId, kit_chat = kitChat, store = kitStore, try = try }
-- Somebody orders from Kit's store: which items, and "home" or "pickup".
function p.order(who, pin, items, kind)
    local lines = {}
    for _, index in ipairs(items) do
        lines[#lines + 1] = { item_id = kitStore.items[index], quantity = 1 }
    end
    return try("SHOP_CHECKOUT", bank.as(who, { company_id = kitStore.id, items = lines, pin = pin,
        delivery = kind == "pickup" and { kind = "pickup", point_id = kitStore.depot.terminal_id }
            or { kind = "home", label = "Home", x = 120, y = 70, z = -340 } }))
end
-- A Music Player of Ana's; p.player("play", track number) and the rest.
local PLAYER_ID = 41
function p.player(command, extra)
    if not p.hello then
        p.hello = as(PLAYER_ID, net.ask, MUSIC_ID, config.music_protocol, "MUSIC_HELLO",
            { session_token = ana.token, label = "Ana's Den" }, 3)
    end
    if not command then return end
    local payload = extra or {}
    payload.player_token, payload.command = p.hello.player_token, command
    local done, why = as(PLAYER_ID, net.ask, MUSIC_ID, config.music_protocol, "MUSIC_CONTROL",
        payload, 3)
    if done and (command == "play" or command == "radio") then
        as(PLAYER_ID, net.ask, MUSIC_ID, config.music_protocol, "MUSIC_STREAM",
            { player_token = p.hello.player_token }, 3)
    end
    return done, why
end
function p.music(fn, ...) return as(MUSIC_ID, fn, ...) end
local driver, dead
local out = assert(realOpen(outPath, "w"))

local RUNNING = POCKET
local function send(...)
    local event = table.pack(...)
    while event do
        assert(not dead, "the Pocket has stopped")
        local ok, why = as(RUNNING, coroutine.resume, driver, table.unpack(event, 1, event.n))
        if not ok then error(debug.traceback(driver, tostring(why)), 0) end
        if coroutine.status(driver) == "dead" then dead = true return end
        event = table.remove(queued, 1)
    end
end
local function start(fn)
    driver, dead = coroutine.create(fn), false
    send()
end
function p.home() start(function() pocket.mainMenu() end) end
-- The Home Screen is what reads the installed apps, so it is drawn once first.
local function ready()
    if not latest then p.home() end
end
function p.app(id, action)
    ready()
    start(function() pocket.openApp("ext:" .. id, action) end)
end
function p.open(id, action)
    ready()
    start(function() pocket.openApp(id, action) end)
end
-- A screen of another device that is already up: p.screen(id, function).
function p.screen(id, fn)
    RUNNING = id
    start(fn)
end
p.MUSIC = MUSIC_ID
-- The Pocket Desktop: run it at 51 19, then tap and type on the whole screen.
function p.desktop()
    window = window or dofile("window_stub.lua")
    pocket.device.desktop = true
    start(function() pocket.desk.run() end)
end
-- Another device: its whole program, on a computer of its own. options: id,
-- device (what it has saved), files, attached ({ name = { type, object } }),
-- term (its own screen, if not the preview's), before(). A monitor is made
-- with p.monitor(width, height), and p.shot takes one to draw instead.
function p.monitor(width, height)
    local monitor = screen.terminal(width, height)
    return monitor
end
function p.program(file, options)
    options = options or {}
    local id, name = options.id or 60, file:gsub("%.lua$", "")
    local root = "/" .. name
    local looping = 0
    package.loaded["cc.audio.dfpwm"] = { make_decoder = function()
        return function() return {} end
    end }
    RUNNING = id
    ui.usePhoneStyle(false)
    shell = { getRunningProgram = function() return root .. "/" .. file end,
        run = function() end }
    parallel = { waitForAny = function(...)
        local loops = { ... }
        local waiting = {}
        for index, loop in ipairs(loops) do waiting[index] = coroutine.create(loop) end
        local event = { n = 0 }
        while true do
            for _, loop in ipairs(waiting) do
                if coroutine.status(loop) == "suspended" then
                    looping = looping + 1
                    local ok, why = coroutine.resume(loop, table.unpack(event, 1, event.n))
                    looping = looping - 1
                    if not ok then error(debug.traceback(loop, tostring(why)), 0) end
                    if coroutine.status(loop) == "dead" then return end
                end
            end
            event = table.pack(coroutine.yield())
        end
    end }
    parallel.waitForAll = parallel.waitForAny
    redstone = { setOutput = function() end, getInput = function() return false end }
    local attached = options.attached or {}
    peripheral = {
        getNames = function()
            local names = { "back" }
            for side in pairs(attached) do names[#names + 1] = side end
            table.sort(names)
            return names
        end,
        getType = function(side)
            return side == "back" and "modem" or attached[side] and attached[side][1]
        end,
        wrap = function(side) return attached[side] and attached[side][2] end,
        isPresent = function(side) return side == "back" or attached[side] ~= nil end,
        getMethods = function(side)
            local names = {}
            for method in pairs(attached[side] and attached[side][2] or {}) do
                names[#names + 1] = method
            end
            return names
        end,
        call = function(side, method, ...) return attached[side][2][method](...) end,
        find = function(kind)
            for _, given in pairs(attached) do if given[1] == kind then return given[2] end end
        end,
    }
    -- What it has saved: the harness keeps tables nowhere, so they are kept here.
    local saved, loadTable, saveTable = {}, util.loadTable, util.saveTable
    util.loadTable = function(path, fallback)
        if saved[path] ~= nil then return util.copy(saved[path]) end
        return loadTable(path, fallback)
    end
    util.saveTable = function(path, value)
        saved[path] = util.copy(value)
        return saveTable(path, value)
    end
    if options.device then
        util.saveTable(root .. "/" .. name .. "_device.dat", options.device)
    end
    for path, value in pairs(options.files or {}) do util.saveTable(root .. "/" .. path, value) end
    os.getComputerID = function() return id end
    current = display
    -- Animations pass at once; a loop that sleeps between rounds waits its turn,
    -- and so does everything in a program made of loops.
    sleep = function(seconds)
        if (tonumber(seconds) or 0) < 5 and looping == 0 then return end
        local timer = os.startTimer(seconds)
        repeat local event, which = os.pullEvent("timer") until which == timer
    end
    if options.before then options.before() end
    start(function() assert(realLoadfile("../" .. file))(table.unpack(options.args or {})) end)
end
function p.stopped() return dead end
function p.has(what) return display.find(what) ~= nil end
function p.dump() return display.dump() end
function p.run(fn) start(fn) end
function p.click(x, y) send("mouse_click", 1, x, y) end
function p.tap(what, y)
    if y then return p.click(what, y) end
    local x, row = display.find(what)
    assert(x, "not on the screen: " .. tostring(what) .. "\n" .. display.dump())
    p.click(x, row)
end
function p.press(id)
    for index = #latest.buttons, 1, -1 do
        local button = latest.buttons[index]
        if button.id == id then
            for y = button.y1, button.y2 do
                for x = button.x1, button.x2 do
                    if latest:hit(x, y) == id then return p.click(x, y) end
                end
            end
        end
    end
    local shown = {}
    for _, button in ipairs(latest.buttons) do shown[#shown + 1] = tostring(button.id) end
    error("no button " .. id .. ". There is: " .. table.concat(shown, ", ") .. "\n"
        .. display.dump(), 2)
end
function p.buttons()
    local shown = {}
    for _, button in ipairs(latest.buttons) do shown[#shown + 1] = tostring(button.id) end
    return shown
end
function p.type(text) for index = 1, #text do send("char", text:sub(index, index)) end end
function p.key(code) send("key", type(code) == "string" and keys[code] or code, false) end
function p.enter() p.key(keys.enter) end
function p.scroll(direction) send("mouse_scroll", direction, 5, 8) end
function p.tick(count)
    for _ = 1, count or 1 do
        bank.advanceMs(500)
        local due = timers
        timers = {}
        for _, id in ipairs(due) do if not dead then send("timer", id) end end
    end
end
local HEX = "0123456789abcdef"
local function hex(color)
    local at = math.floor(math.log(color or 1, 2) + 0.5) + 1
    return HEX:sub(at, at)
end
-- One screen, written down: its name, its size, then for each row the
-- characters as hex and the two colours of every cell.
function p.shot(name, onto)
    local display = onto or display
    local WIDTH, HEIGHT = display.getSize()
    local palette = {}
    for index = 0, 15 do
        palette[index + 1] = string.format("%06x", display.palette[2 ^ index] or 0)
    end
    out:write("PALETTE ", table.concat(palette, " "), "\n")
    out:write("SHOT ", name, "\n", WIDTH, " ", HEIGHT, "\n")
    local lines = display.lines()
    for y = 1, HEIGHT do
        local chars, fores, backs = {}, {}, {}
        for x = 1, WIDTH do
            chars[x] = string.format("%02x", lines[y]:byte(x))
            fores[x], backs[x] = hex(display.foreAt(x, y) or 1), hex(display.backAt(x, y) or 32768)
        end
        out:write(table.concat(chars), " ", table.concat(fores), " ", table.concat(backs), "\n")
    end
end
-- p.try("name", fn): a part of the script that may fail without ending the
-- rest; where it got to is drawn as "name: stopped".
function p.try(name, fn)
    local ok, why = pcall(fn)
    if not ok then
        io.stderr:write(name, ": ", tostring(why):sub(1, 900), "\n")
        p.shot(name .. ": stopped")
    end
end
local ok, why = pcall(assert(realLoadfile(scriptPath)), p)
if not ok then io.stderr:write("preview stopped: ", tostring(why), "\n") p.shot("STOPPED") end
out:close()
