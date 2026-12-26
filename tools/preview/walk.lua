-- Taps, types and scrolls at random through a real screen, looking for
-- anything that stops. Not a test of what a page says, only that no order of
-- taps breaks one. For tools/preview/pocket.lua, from tests/:
--
--   WALK="app|YAP|1|500" lua5.3 ../tools/preview/pocket.lua \
--       ../tools/preview/walk.lua /dev/null 26 20
--
-- WALK is kind|name|seed|steps: app|<App ID>, open|<built-in app>, home|,
-- desk| or prog|<a device below>.
local p = ...
local ui = require("lib.ui")
local message = ui.message
ui.message = function(target, kind, title, body, ...)
  if tostring(title):find(" stopped$") then _G.WALK_CRASH = tostring(title) .. ": " .. tostring(body) end
  return message(target, kind, title, body, ...)
end
local kind, name, seed, steps = (os.getenv("WALK") or ""):match("^(%w+)|([%w_:]*)|(%d+)|(%d+)$")
math.randomseed(tonumber(seed)); steps = tonumber(steps)
local WORDS = { "hello", "Ana Fox", "Kit Wolf", "12", "1234", "0", "-5", "99999999", "1200", "50", "kit@foxy.com",
  "a very long piece of text that goes on and on well past the width of any box", "\"", "%s", "Rye bread", "" }
local trail = {}
local function note(text) trail[#trail + 1] = text if #trail > 14 then table.remove(trail, 1) end end

local prep, SETUPS = {}, {}
do local net = require("lib.net") local raw = net.receive
  net.receive = function(...) local a, b, c = raw(...) if not a and coroutine.isyieldable() then coroutine.yield() end return a, b, c end
  if rednet then local rr = rednet.receive rednet.receive = function(...) local a, b, c = nil if rr then a, b, c = rr(...) end if not a and coroutine.isyieldable() then coroutine.yield() end return a, b, c end end
end
local util = require("lib.util")
local function chest(items) return { "minecraft:chest", { list = function() return items end, size = function() return 27 end,
  pushItems = function() return 1 end, getItemDetail = function(n) return items[n] end } } end
function SETUPS.admin() p.program("admin_terminal.lua", { files = { ["main_color.dat"] = { color = "orange" } } }) p.press("login") p.type("TESTKEY") p.enter() p.tick(1) end
function SETUPS.border() if not prep.b then prep.b = true p.bank.request("CUSTOMS_CREATE_TERRITORY", p.bank.as(p.kit, { name = "Foxland", pin = "5678" })) end
  p.program("border_controller.lua", { files = {} }) pcall(p.press, "retry") p.type("Kit Wolf") p.key("tab") p.type("5678") p.enter() p.tick(1) pcall(p.press, "pick:1") end
function SETUPS.home() local mon = p.monitor(51, 19) mon.setTextScale = function() end p.program("ccg_home.lua", { attached = { top = { "monitor", mon } } }) end
function SETUPS.casino() local mon = p.monitor(57, 24) mon.setTextScale = function() end p.program("ccg_casino.lua", { attached = { top = { "monitor", mon } } }) end
function SETUPS.radio() p.program("radio_broadcaster.lua", {}) end
function SETUPS.cloud() p.program("cloud_server.lua", { id = 84 }) p.tick(2) p.type("4040") pcall(p.press, "submit") end
function SETUPS.tpb() p.program("bank_app_server.lua", { id = 85 }) end
function SETUPS.apps() p.program("app_server.lua", { id = 86 }) end
function SETUPS.ccgserver() p.program("ccg_server.lua", { id = 87 }) end
function SETUPS.internet() p.program("internet_server.lua", { id = 88 }) end
function SETUPS.service() p.program("service_kiosk.lua", {}) end
function SETUPS.ccg() p.program("ccg.lua", { id = 89 }) end
function SETUPS.pocket() ui.usePhoneStyle(true) prep.n = (prep.n or 0) + 1 p.program("pumpe.lua", { id = 100 + prep.n, before = function() ui.usePhoneStyle(true) end }) end
function SETUPS.gps() p.program("gps_anchor.lua", { id = 82 }) end

local function dtprep() if prep.dt then return prep.dt end
local st = p.store
p.order(p.ana, "1234", { 1, 3 }, "home") p.order(p.ana, "1234", { 2 }, "pickup") p.order(p.ana, "1234", { 5, 1, 4 }, "home")
local set = { app_id = "COMPANY", company_id = st.id, point_id = st.depot.terminal_id }
local function put(extra) local t = {} for k, v in pairs(set) do t[k] = v end for k, v in pairs(extra) do t[k] = v end return t end
for _, o in ipairs({ { "Oak planks", "minecraft:oak_planks", 16, 4 }, { "Bread", "minecraft:bread", 1, 2 }, { "Torches", "minecraft:torch", 8, 1 } }) do
  pcall(function() end) p.try("offer", function() assert(p.bank.request("STORE_OFFER_SET", p.bank.as(p.kit, put({ name = o[1], item = o[2], count = o[3], price = o[4] })))) end) end
p.try("open", function() p.bank.request("STORE_OPEN", p.bank.as(p.kit, put({ open = true }))) end)
local dev = { terminal_id = st.depot.terminal_id, terminal_token = st.depot.terminal_token, name = "Warehouse" }
local attached = { chest_0 = chest({}), chest_1 = chest({ { name = "minecraft:oak_planks", count = 64 } }), chest_2 = chest({ { name = "minecraft:bread", count = 5 } }), chest_3 = chest({}) }
prep.dt = { dev, attached } return prep.dt end
function SETUPS.delivery() local d = dtprep() p.program("delivery_terminal.lua", { device = d[1], attached = d[2] }) p.tick(2) end
function SETUPS.pickup() local d = dtprep() d[1].mode = "pickup" d[1].pickup = { name = "Spawn Lockers", pin_hash = util.hashPin("9999"), hatch = "chest_0", side = "none", misses = 0 }
  p.program("delivery_terminal.lua", { device = d[1], attached = d[2] }) p.tick(2) end
function SETUPS.newterminal() local d = dtprep() p.program("delivery_terminal.lua", { attached = d[2] }) p.tick(2) end

local function ekprep() if prep.ek then return end prep.ek = true
local function make(title, day, types)
  local e = p.try("event", function() return assert(p.bank.request("CREATE_EVENT", p.bank.as(p.ana, { title = title, description = "Foxes, music and pie", location = "Town square", event_day = day, event_time = "18:30", limit = 4 }))) end)
  if not e then return end
  for _, t in ipairs(types) do assert(p.bank.request("ADD_TICKET_TYPE", p.bank.as(p.ana, { event_id = e.event.event_id, name = t[1], description = "", price = t[2], quantity = t[3] }))) end
end
make("Fox Fest", 320, { { "Entry", 5, 100 }, { "VIP Backstage", 40, 10 } }) make("Harbour Night", 330, { { "Entry", 12, 30 } })
end
function SETUPS.event() ekprep() p.program("event_kiosk.lua", { device = { last_name = "Ana Fox" }, files = { ["main_color.dat"] = { color = "orange" } } }) p.press("login") p.type("1234") p.enter() p.tick(1) end

local wall, box
local function mpprep() if prep.mp then return end prep.mp = true
wall = p.monitor(57, 24) wall.setTextScale = function() end
box = { playAudio = function() return false end, stop = function() end, playNote = function() return true end }
local util = require("lib.util")
local ids, cover = {}, nil
for id, track in pairs(p.server.state.tracks) do ids[#ids + 1] = id end
table.sort(ids)
cover = ("1111ffff1111/111ffffff111/11ffeeeeff11/1ffeeeeeeff1/ffee4444eeff/ffee4444eeff/ffee4444eeff/ffee4444eeff/1ffeeeeeeff1/11ffeeeeff11/111ffffff111/1111ffff1111")
for _, track in pairs(p.server.state.tracks) do track.cover = cover track.length_ms = 154000 end
local r = p.music(p.server.radio.create, "Foxy FM", "lime") r.songs = { ids[1] } r.frequency = 984 r.number = "0800 984"
end
function SETUPS.player() mpprep() p.program("music_player.lua", { id = 70, files = { ["main_color.dat"] = { color = "pink" } }, attached = { left = { "speaker", box }, top = { "monitor", wall } } }) if not pcall(p.press, "signin") then return end p.type("Ana Fox") p.key("tab") p.type("1234") p.press("submit") p.tick(2) end

function SETUPS.station()
  if not prep.R then
    local cover = ("1111ffff1111/111ffffff111/11ffeeeeff11/1ffeeeeeeff1/ffee4444eeff/ffee4444eeff/ffee4444eeff/ffee4444eeff/1ffeeeeeeff1/11ffeeeeff11/111ffffff111/1111ffff1111")
    PUMPE_TEST_MODE = "radio_broadcaster" p.program("radio_broadcaster.lua", {}) ui.usePhoneStyle(false)
    prep.R = assert(loadfile("../radio_broadcaster.lua"))() PUMPE_TEST_MODE = nil
    local R = prep.R local d = R.device()
p.try("setup", function() p.run(function() R.setup.run() end) p.shot("setup") p.press("start") p.shot("sign") p.press("cancel") p.run(function() R.setup.look("Fox Media", "orange") end) p.shot("look") p.run(function() R.setup.pickFrequency(984) end) p.tick(1) p.shot("frequency") end)
d.station_id, d.station_token, d.company_name = "S1", "T", "Fox Media"
R.shared.online, R.shared.at = true, util.nowMs()
local tracks = {}
for i, t in ipairs({ { "Fox Trot", "Ana Fox" }, { "Night Run", "Kit & Noa Hare" }, { "Harbour Lights", "Noa Hare" }, { "Redstone Heart", "Kit" }, { "Prismarine", "Pia Badger" }, { "Long Way Home Again", "Ana Fox" }, { "Lo-fi Mine", "Kit" }, { "Sea Shanty", "Pia" }, { "Last", "Pia" } }) do tracks[i] = { track_id = "T" .. i, title = t[1], artist = t[2], length_ms = 100000 + i * 9000 } end
R.shared.view = { name = "Fox Media", label = "98.5", color = "orange", on_air = true, listeners = 3, plus = true, featured = true, cover = cover, frequency = 985, loop = true, number = "0800 985",
  now = { title = "Fox Trot", artist = "Ana Fox", position_ms = 42000, length_ms = 154000 }, pools = { song = { "T2", "T3" } },
  playlist = { { type = "song", title = "Night Run", entry_id = "1" }, { type = "ads", title = "2 ads", entry_id = "2" }, { type = "giveaway", title = "Win big", prize = 200, entry_id = "3" }, { type = "clip", title = "Hello Fox Town", entry_id = "4" }, { type = "break", title = "Station jingle", entry_id = "5" } } }
R.shared.library = { kind = "song", query = "", page = 1, pages = 1, tracks = tracks }
  end
  p.run(function() prep.R.loops.screen() end)
end
function SETUPS.console()
  if not prep.T then
    PUMPE_TEST_MODE = "ccg_casino" p.program("ccg_casino.lua", {})
    local T = assert(loadfile("../ccg_casino.lua"))() PUMPE_TEST_MODE = nil
    T.device.console_id, T.device.name, T.device.code, T.device.company_name = "C1", "Table 1", "482913", "Lucky Fox"
    local c, show = T.console, T.show

    prep.T = T
local v = { name = "Table 1", code = "482913", round = 12, auto = true, players = {}, left_ms = 14000, phase_ms = 20000, seq = 1, phase = "betting", game = "roulette", next_label = "Spin",
    games = { "roulette", "blackjack", "heads_tails", "poker", "trivia" }, music = { playing = true, track = "Fox Trot.mid", volume = 6 }, trivia = { mode = false, topic_name = "Minecraft", topic = "minecraft" }, trivia_topics = { { id = "all", name = "Every topic" }, { id = "minecraft", name = "Minecraft" } } }

    show.table, show.at, show.online = v, util.nowMs(), true
    c.look = function() end c.control = function() return true end
    c.owner, c.session, c.mine = v, "S", true
  end
  p.run(function() while true do prep.T.console.controls() end end)
end
function SETUPS.music()
p.screen(p.MUSIC, function() ui.serverTabs({ target = term.current(), title = "Music Server", subtitle = "v19.0.0", version = "19.0.0", files = true,
    cards = function() return { { "Tracks", 12, ui.theme.accent }, { "Radios", 2, colors.magenta }, { "Playing", 3, ui.theme.success } } end,
    lines = function() return { { "Server", "MUS00001" }, { "Bank", "Connected", colors.lime }, { "Cloud Servers", "2" }, { "Library", "14.2 MB" }, { "Streams", "3" }, { "Ana's Den", "Fox Trot", ui.theme.success }, { "Town square", "Off", ui.theme.muted } } end,
    pages = { p.server.admin.libraryPage(), p.server.admin.radiosPage() }, root = "/x", colorTitle = "Server colour",
    actions = { { id = "stop", label = "Stop the server", hint = "Players and radios go quiet", color = ui.theme.danger, run = function() end } },
    activity = { { time = "14:20", text = "Registered as MUS00001", color = colors.lime }, { time = "14:21", text = "Ana Fox uploaded Fox Trot" } }, running = function() return true end }) end)

end

local function open()
  if kind == "prog" then
    local ok, why = pcall(assert(SETUPS[name], "no such device: " .. name))
    if not ok then print("CRASH setting up " .. name .. ": " .. tostring(why):sub(1, 900)) os.exit(0) end
  elseif kind == "app" then p.app(name) elseif kind == "open" then p.open(name)
  elseif kind == "home" then p.home() elseif kind == "desk" then p.desktop() end
end
local seen = {}
local function step()
  local roll = math.random(100)
  local buttons = p.buttons()
  if roll <= 62 and #buttons > 0 then
    local id = buttons[math.random(#buttons)]
    if math.random(3) > 1 then -- prefer ones pressed least
      for _ = 1, 6 do local other = buttons[math.random(#buttons)] if (seen[other] or 0) < (seen[id] or 0) then id = other end end
    end
    if id == "logout" or id == "erase" or id == "lock" then return end
    seen[id] = (seen[id] or 0) + 1
    note("press " .. id)
    local ok, why = pcall(p.press, id)
    if not ok then if tostring(why):find("no button", 1, true) then note("(covered)") else error(why, 0) end end
  elseif roll <= 82 then
    local word = WORDS[math.random(#WORDS)] note("type " .. word:sub(1, 12)) p.type(word)
    if math.random(2) == 1 and not p.stopped() then note("enter") p.enter() end
  elseif roll <= 88 then
    local list = { "enter", "backspace", "up", "down", "left", "right", "tab", "home", "delete", "pageDown" }
    list["end"] = nil
    local k = list[math.random(#list)] if keys[k] then note("key " .. k) p.key(k) end
  elseif roll <= 92 then note("wheel") p.scroll(math.random(2) == 1 and 1 or -1)
  elseif roll <= 96 then local x, y = math.random(26), math.random(19) note("click " .. x .. "," .. y) p.click(x, y)
  else note("tick") p.tick(math.random(3)) end
end
open()
local found, starts = {}, 0
for index = 1, steps do
  if p.stopped() then note("(reopen)") starts = starts + 1 open() end
  local ok, why = pcall(step)
  local crashed = _G.WALK_CRASH _G.WALK_CRASH = nil
  -- Typing on after a tap closed it is the walk's doing, not a crash.
  if not ok and tostring(why):find("the Pocket has stopped", 1, true) then ok = true end
  if not ok or crashed then
    local text = tostring(crashed or why)
    local key = text:match("[%w_/%.]+%.lua:%d+: [^\n]*") or text:sub(1, 120)
    if not found[key] then found[key] = true
      print(("CRASH %s/%s step %d: %s\n   after: %s"):format(kind, name, index, text:sub(1, 700), table.concat(trail, " > "))) end
    open()
  end
end
local n = 0 for _ in pairs(seen) do n = n + 1 end
print(("done %s/%s: %d different buttons, %d reopens"):format(kind, name, n, starts))
