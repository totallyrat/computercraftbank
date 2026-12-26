local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
.. ";" .. fs.combine(ROOT, "?/init.lua")



local PROGRAM_VERSION = "19.0.0"
local config = require("config")
local util = require("lib.util")
local net = require("lib.net")
local ui = require("lib.ui")

local target = term.current()
local client = net.client(config)
local sessionToken
local betAccessToken
local account
local running = true
local deviceFile = fs.combine(ROOT, "pumpe_device.dat")
local device = util.loadTable(deviceFile, {
last_name = "",
onboarding_complete = false,


modem_on = true,
update_mode = "ask",
})
if device.onboarding_complete == nil then device.onboarding_complete = false end
if device.modem_on == nil then device.modem_on = true end








device.update_mode = "ask"
device.reminders = device.reminders or {}
device.shortcuts = device.shortcuts or {}




do
local renamed, seen = { bet = "ccg", tax = "myid", customs = "myid" }, {}
for index = #(device.favorites or {}), 1, -1 do
local id = renamed[device.favorites[index]] or device.favorites[index]
if seen[id] then table.remove(device.favorites, index)
else seen[id], device.favorites[index] = true, id end
end
end
for _, item in pairs(device.shortcuts) do
for _, step in ipairs(type(item) == "table" and item.steps or {}) do
if step.app == "bet" then
step.app, step.action = "ccg", "bet"
elseif step.app == "tax" then
step.app, step.action = "myid", "tax"
elseif step.app == "customs" then
step.app = "myid"
step.action = step.action == "territories" and "countries" or "visas"
end
end
end





local function offline() return device.modem_on == false end



if offline() then pcall(net.closeModems) end




local function cachedProfile()
return {
name = device.last_name ~= "" and device.last_name or "Pocket",
offline = true,
}
end




do
local realRequest = client.request



client.request = function(self, action, payload, timeout)
if device.modem_on == false then
return nil, "Modem is off", "MODEM_OFF"
end
return realRequest(self, action, payload, timeout)
end
end



local appsDir = fs.combine(ROOT, "apps")
local appsFile = fs.combine(ROOT, "pumpe_apps.dat")
local installed = util.loadTable(appsFile, { list = {} })
installed.list = installed.list or {}

ui.usePhoneStyle(true)



local hasColors = type(ui.useMainColor) == "function"
if hasColors then ui.useMainColor(ROOT) end

local disableDeviceLock

local favouritesPicker



local appBrowser
local connectedApps
local appSettingsScreen


local agenda



local desk = { screen = target }

local finder = {}

local function request(action, payload, silent)
payload = payload or {}
if sessionToken and not payload.session_token then
payload.session_token = sessionToken
end
local result, err, code = client:request(action, payload)
if not result and not silent then
if code == "MODEM_OFF" then


ui.message(target, "warning", "Modem is off",
"Turn it on in Settings", 1.4)
return result, err, code
end
if code == "SESSION_EXPIRED" then
sessionToken, betAccessToken, account = nil, nil, nil
disableDeviceLock()
end
ui.networkError(target, err)
end
return result, err, code
end

local function saveDevice()
util.saveTable(deviceFile, device)
end




local function present(kind, ref)
if not sessionToken then return end
request("PRESENT",
{ kind = kind, ref = ref, position = net.locate(1) }, true)
end

local function stopPresenting()
if not sessionToken then return end
request("PRESENT", {}, true)
end

local function money(value)
return util.money(value, config.currency)
end

local function refreshSummary(silent)
local result = request("ACCOUNT_SUMMARY", {}, silent)
if result then account = result.account end
return result
end

local function phoneTransition(title, color)
local width, height = target.getSize()
color = color or ui.theme.accentDark
for column = 1, width, 3 do
ui.fill(target, column, 1, math.min(3, width - column + 1),
height, column % 2 == 0 and ui.theme.background or color)
sleep(0.015)
end
ui.clear(target)
ui.center(target, math.floor(height / 2), title or "Pocket", ui.theme.ink)
sleep(0.08)
end








local opening = { spots = {} }
do

local function hash(x, y, seed)
local value = math.sin(x * 12.9898 + y * 78.233 + seed * 37.719) * 43758.5453
return value - math.floor(value)
end





local STYLES = {}
local function near(c, x, y, ox, oy)
local dx, dy = x - ox, (y - oy) * 1.5
return math.sqrt(dx * dx + dy * dy)
end
local function reach(c) return math.sqrt(c.w * c.w + (c.h * 1.5) ^ 2) end
local function front(value, limit, width)
if value <= limit - (width or 1.5) then return 1 end
if value <= limit then return 2 end
return nil
end


function STYLES.ripple(c, x, y, t)
local d, r = near(c, x, y, c.ox, c.oy), t * reach(c)
if t < 1 and math.abs(d - r * 0.55) < 0.8 then return 2 end
return front(d, r, 2)
end

function STYLES.tear(c, x, y, t)
local half = t * (c.h / 2 + 1)
if t > 0.5 and t < 1 and math.abs(y - (c.h + 1) / 2) < 1 then
return x % 2 == 0 and 2 or 1
end
if y <= half or y > c.h - half then return 1 end
end

function STYLES.scan(c, x, y, t)
local edge = t * (c.w + 2)
if t < 1 and x <= edge and y == math.floor(t * c.h) + 1 then return 2 end
return front(x, edge, 1)
end

function STYLES.arcade(c, x, y, t)
local r = hash(math.floor((x - 1) / 2), y, c.seed)
if r < t - 0.18 then return 1 end
if r < t then return 2 end
end

function STYLES.wave(c, x, y, t)
local level = c.h - t * (c.h + 3) + math.sin(x / 2.5 + t * 8) * 1.5
if y > level + 1 then return 1 end
if y > level then return 2 end
end

function STYLES.shake(c, x, y, t)
local jitter = (c.frame % 2 == 0 and 1 or -1) * math.floor((1 - t) * 3)
return front(math.abs(x - c.ox + jitter), t * (c.w + 1), 1)
end

function STYLES.bolt(c, x, y, t)
local zig = ({ 0, 2, 4, 2 })[y % 4 + 1]
return front(x + zig + y * 0.5, t * (c.w + c.h * 0.5 + 6), 2)
end

function STYLES.tiles(c, x, y, t)
local columns = math.ceil(c.w / 6)
local rows = math.ceil(c.h / 4)
if (x - 1) % 6 == 5 or (y - 1) % 4 == 3 then
return t >= 1 and 1 or nil
end
local index = math.floor((y - 1) / 4) * columns + math.floor((x - 1) / 6)
local at = index / (columns * rows)
if at < t - 1 / (columns * rows) then return 1 end
if at < t then return 2 end
end

function STYLES.shutter(c, x, y, t)
local edge = math.min(x - 1, c.w - x, (y - 1) * 1.5, (c.h - y) * 1.5)
return front(edge, t * (c.w / 2 + 1), 1)
end

function STYLES.envelope(c, x, y, t)
return front(y + math.abs(x - c.w / 2) * 0.6, t * (c.h + c.w / 3 + 1), 1.5)
end

function STYLES.awning(c, x, y, t)
local stripe = math.floor((x - 1) / 3) % 2
return front(c.h - y + 1 + stripe * 2, t * (c.h + 3), 1)
end

function STYLES.blinds(c, x, y, t)
return front((y - 1) % 3, t * 3.2, 0.5)
end

function STYLES.radar(c, x, y, t)
local d = near(c, x, y, c.w / 2, c.h / 2)
local r = t * reach(c) / 2 + 1
if d <= r and (y % 2 == 1 or t > 0.5) then
return d > r - 1.5 and 2 or 1
end
end

function STYLES.typewriter(c, x, y, t)
return front((y - 1) * c.w + x, t * c.w * c.h * 1.05, c.w)
end

function STYLES.coin(c, x, y, t)
return front(math.abs(x - c.w / 2), t * (c.w / 2 + 1), 1)
end

function STYLES.spin(c, x, y, t)
local band = ((x + y * 2) % 8) / 8
if band < t - 0.125 then return 1 end
if band < t then return 2 end
end

function STYLES.unfold(c, x, y, t)
return front(math.abs(y - (c.h + 1) / 2) * 1.5, t * (c.h * 0.75 + 1), 1.5)
end

function STYLES.diamond(c, x, y, t)
return front(math.abs(x - c.ox) + math.abs(y - c.oy) * 1.5,
t * (c.w + c.h * 1.5), 2)
end
function STYLES.iris(c, x, y, t)
return front(near(c, x, y, c.w / 2, c.h / 2), t * reach(c) / 2 + 1, 1.5)
end
function STYLES.doors(c, x, y, t)
local half = t * (c.w / 2 + 1)
if x <= half - 1 or x > c.w - half + 1 then return 1 end
if x <= half or x > c.w - half then return 2 end
end
function STYLES.rise(c, x, y, t)
return front(c.h - y + 1, t * (c.h + 1), 1)
end
function STYLES.diagonal(c, x, y, t)
return front(x + y * 1.5, t * (c.w + c.h * 1.5 + 2), 2)
end


function STYLES.bubble(c, x, y, t)
local rise = t * (c.h + 4)
for _, spot in ipairs({ 0.25, 0.6, 0.85 }) do
local d = near(c, x, y, c.w * spot, c.h + 2 - rise * (0.8 + spot * 0.4))
if d <= 2 + t * 6 then return d > 1 + t * 6 and 2 or 1 end
end
return front(c.h - y + 1, rise - 2, 1)
end


function STYLES.dots(c, x, y, t)
if t < 0.5 then
for index = 1, 3 do
if t >= (index - 1) / 6
and near(c, x, y, c.w * index / 4, c.h / 2) <= 1.5 then
return 2
end
end
return nil
end
return front(near(c, x, y, c.w / 2, c.h / 2), (t - 0.5) * 2 * (reach(c) / 2 + 1), 1.5)
end

local BUILT_IN = { friends = "ripple", messages = "bubble", tickets = "tear", myid = "scan",
ccg = "arcade", subs = "wave", reminders = "shake", quick = "bolt",
browser = "tiles", settings = "shutter" }


local SHIPPED = { FOXY = "none", MAIL = "envelope", SHOP = "awning",
COMPANY = "blinds", NET = "radar", WC = "typewriter", BUCK = "coin",
REVO = "spin", INVT = "unfold", YAP = "dots" }
local OTHERS = { "diamond", "iris", "doors", "rise", "diagonal" }

function opening.style(id)
id = tostring(id or "")
if BUILT_IN[id] then return BUILT_IN[id] end
local appId = id:match("^ext:(.+)$")
if appId and SHIPPED[appId] then return SHIPPED[appId] end
local sum = 0
for index = 1, #id do sum = sum + id:byte(index) * index end
return OTHERS[sum % #OTHERS + 1]
end

function opening.play(id, app)
if opening.style(id) == "none" then return end
local width, height = target.getSize()
local color = app.color or ui.theme.accentDark
local edge = color == colors.white and colors.lightGray or colors.white
local spot = opening.spots[id]
or { math.floor(width / 2), math.floor(height / 2) }
local c = { w = width, h = height, ox = spot[1], oy = spot[2],
seed = #tostring(id), frame = 0 }
local paint = STYLES[opening.style(id)]
for frame = 1, 6 do
c.frame = frame
local t = frame / 6
for y = 1, height do
local start, kind = 1, nil
for x = 1, width + 1 do
local now = x <= width and paint(c, x, y, t) or nil
if now ~= kind then
if kind then
ui.fill(target, start, y, x - start, 1,
kind == 2 and edge or color)
end
start, kind = x, now
end
end
end
sleep(0.05)
end

local middle = math.floor(height / 2)
ui.fill(target, 1, 1, width, height, color)
if app.icon and ui.iconFramed then
ui.iconFramed(target, math.floor(width / 2) - 1, middle - 3, app.icon, nil, color)
elseif app.icon and ui.icon then
ui.icon(target, math.floor(width / 2) - 1, middle - 3, app.icon)
else
ui.fill(target, math.floor(width / 2) - 2, middle - 3, 5, 3, edge)
ui.center(target, middle - 2, tostring(app.glyph or "?"), color, edge)
end
ui.center(target, middle + 1, ui.truncate(app.name or "", width - 2),
ui.inkOn(color), color)
sleep(0.15)
end
end

if rawget(_G, "PUMPE_OPENING_TEST") == true then return opening end

local function preparationAnimation(newAccount)
local width, height = target.getSize()
local stages = {
{
title = "Setting up your",
detail = "Foxy Account",
work = function() saveDevice() end,
},
{
title = "Securing your details",
detail = "Encrypted by your PIN",
work = function() refreshSummary(true) end,
},
{
title = "Preparing your Pocket",
detail = "Installing your apps",
work = function() client:discover() end,
},
}
if not newAccount then
stages[1].title = "Opening your"
stages[1].detail = "Foxy Account"
end
for index, stage in ipairs(stages) do
if stage.work then pcall(stage.work) end
for frame = 1, 4 do
ui.clear(target)
local top = math.max(2, math.floor(height / 2) - 5)
ui.wordmark(target, top, "FOXY", nil, ui.theme.accent)
ui.center(target, top + 7, stage.title, ui.theme.muted)
ui.center(target, top + 8, stage.detail, ui.theme.ink)
ui.progress(target, 4, top + 11, width - 6,
(index - 1) * 4 + frame, #stages * 4,
ui.theme.accent, ui.theme.panel)
sleep(0.07)
end
end
phoneTransition("Ready.", ui.theme.success)
end

local function unlockAnimation()
local width, height = target.getSize()
for row = height, 1, -2 do
ui.fill(target, 1, row, width, math.min(2, height - row + 1),
ui.theme.background)
sleep(0.015)
end
end




local function drawLockScreen(name, prompt, promptColor)
local width, height = target.getSize()
ui.clear(target)
local clock = util.formatClock()
local scale = width >= ui.bigWidth(clock, 2) + 2 and height >= 16 and 2 or 1
ui.big(target, math.floor((width - ui.bigWidth(clock, scale)) / 2) + 2, 4, clock,
ui.theme.accent, scale)
ui.center(target, 5 + scale * 2, "Day " .. util.ingameDay(), ui.theme.muted)
local y = math.floor(height * 0.6)
ui.avatar(target, math.floor((width - 3) / 2) + 1, y, name, ui.theme.panel)
ui.center(target, y + 3, ui.truncate(name, width - 4), ui.theme.ink)
if offline() then ui.center(target, y + 4, "Offline", ui.theme.muted) end
ui.center(target, height - 1, prompt, promptColor or ui.theme.muted)
end



local function lockTouched()
os.startTimer(5)
local event = { os.pullEvent() }
if event[1] == "terminate" then
running = false
return nil
elseif event[1] == "char" then
return event[2]:match("^%d$") or true
elseif event[1] == "mouse_click" or event[1] == "monitor_touch"
or event[1] == "key" and event[2] == keys.enter then
return true
end
return false
end

local function lockScreen(forcePin)
if not account then return end
local wrong
while running and (sessionToken or offline()) do




local function pinRequired()
return not offline() and (forcePin or ui.idleForMs()
>= (tonumber(config.pumpe_pin_seconds) or 120) * 1000)
end
drawLockScreen(account.name, wrong or (pinRequired() and "Type your PIN" or "Tap to open"),
wrong and ui.theme.danger)
local touched = lockTouched()
if touched == nil then return end
if touched and pinRequired() then
local pin = ui.pin(target, "Unlock Pocket", true, touched)
if pin then
local result, err = client:request("LOGIN", {
name = account.name,
pin = pin,
})
if result then
sessionToken = result.session_token
account = result.account
ui.noteActivity()
unlockAnimation()
return
end
wrong = ui.truncate(err or "Incorrect PIN", 24)
else
wrong = nil
end
elseif touched then
ui.noteActivity()
unlockAnimation()
return
end
end
end





local function lockedStart()
local wrong
while running and not sessionToken do
drawLockScreen(device.last_name, wrong or "Type your PIN", wrong and ui.theme.danger)
local touched = lockTouched()
if touched == nil then return false end
if touched then
local pin = ui.pin(target, "Unlock Pocket", true, touched)
wrong = nil
if pin then
local result, err = client:request("LOGIN", {
name = device.last_name, pin = pin })
if result then
sessionToken = result.session_token
account = result.account
ui.noteActivity()
unlockAnimation()
return true
end
wrong = ui.truncate(err or "Incorrect PIN", 24)
end
end
end
return sessionToken ~= nil
end

local watchForUrgentCalls




local canRingAnywhere = type(ui.setBackgroundTask) == "function"

local function enableDeviceLock()
ui.setIdleLock(tonumber(config.pumpe_lock_seconds) or 60, function()
lockScreen(false)
end)


if canRingAnywhere then
ui.setBackgroundTask(
tonumber(config.urgent_ring_poll_seconds) or 3,
function() return watchForUrgentCalls() end)
end
end

disableDeviceLock = function()
ui.setIdleLock(nil)
if canRingAnywhere then ui.setBackgroundTask(nil) end
end




local function pageFooter(scene, page, pages, tabs)
local width, height = scene.width, scene.height
local row = tabs and height - 2 or height
if tabs then
ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
else
scene:button("back", 1, height, 8, 1, "< Home",
{ background = ui.theme.background })
end
if pages and pages > 1 then
scene:button("prev", width - 15, row, 4, 1, "<",
{ background = ui.theme.panel, disabled = page <= 1 })
ui.text(scene.target or target, width - 10, row,
page .. "/" .. pages, ui.theme.muted)
scene:button("next", width - 4, row, 4, 1, ">",
{ background = ui.theme.panel, disabled = page >= pages })
end
end





local GUIDE = {
{ "Your home screen",
"Apps in the grid, favourites in the dock. Search finds anything." },
{ "Your money",
"Foxy is your bank: your balance, Foxy Cash and Foxy Pay." },
{ "Your apps",
"Get more in the App Browser. They update themselves. Your PIN locks"
.. " the phone." },
}





GUIDE.STEPS = 4
GUIDE.icons = { "settings", "ext:FOXY", "browser" }
GUIDE.HELLO = { "Hello", "Hallo", "Hola", "Bonjour", "Ciao", "Hej", "Ola", "Salut" }

function GUIDE.dots(step, y)
local width = target.getSize()
local left = math.floor((width - (GUIDE.STEPS * 3 - 1)) / 2) + 1
for index = 1, GUIDE.STEPS do
ui.text(target, left + (index - 1) * 3, y, "\140\140", index <= step
and ui.theme.accent or ui.theme.panel, ui.theme.background)
end
end


function GUIDE.number()
while running and sessionToken do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Your number", "Step 3 of " .. GUIDE.STEPS, util.formatClock())
ui.big(target, math.floor((width - ui.bigWidth("555-0123")) / 2) + 1, 6, "555-0123",
ui.theme.panel)
ui.empty(target, 9, height - 7, "A number of your own", "So friends can message and call"
.. " you. It is free.")
local scene = ui.scene(target)
scene:button("get", 2, height - 5, width - 2, 2, "Get my number",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
scene:button("later", 2, height - 2, width - 2, 1, "Later, in Messages",
{ background = ui.theme.background, foreground = ui.theme.muted })
GUIDE.dots(3, height)
local action = scene:wait()
if action == "get" then
local got, err = request("PHONE_GET", {}, true)
if got and got.number then
ui.message(target, "success", "Your number", got.number, 2)
else
ui.message(target, "error", "No number yet", err or "Get one in Messages", 1.8)
end
return
elseif action == "later" or action == "__terminate" then
return
end
end
end

function GUIDE.allSet()
while running do
local width, height = target.getSize()
ui.clear(target)
local top = math.max(2, math.floor(height / 2) - 6)
local drawn = ui.wordmark(target, top, "FOXY", nil, ui.theme.accent)
local y = drawn and top + 7 or top + 2
ui.center(target, y, "You're all set", ui.theme.ink)
ui.center(target, y + 2, ui.truncate(account and account.name
or "Your Pocket is ready", width - 2), ui.theme.muted)
local scene = ui.scene(target)
scene:button("start", 2, height - 3, width - 2, 2, "Show me round",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
GUIDE.dots(4, height)
local action = scene:wait()
if action == "start" or action == "__terminate" then return end
end
end



function GUIDE.personalise(fresh)
if hasColors and not ui.hasMainColor(ROOT) then
ui.pickMainColor(target, ROOT, "Make it yours")
if not ui.hasMainColor(ROOT) then ui.saveMainColor(ROOT, ui.mainColor) end
end
if fresh then GUIDE.number() end
GUIDE.allSet()
GUIDE.active = 1
end





GUIDE.tour = {
{ id = "next", title = "Pages", text = "Your apps are on pages. Tap \16 to turn one, or"
.. " scroll." },
{ id = "prev", title = "Alerts", text = "The last page has your notifications."
.. " Tap \17 to go back." },
{ id = "search", title = "Search", text = "Finds any app, action or setting. Tap it." },
{ id = "open:ext:FOXY", title = "Foxy", text = "Your bank: balance, Foxy Cash and"
.. " Foxy Pay. Open it." },
{ id = "edit", title = "Your dock", text = "Favourites, on every page. Tap + to add"
.. " one." },
{ id = "lock", title = "Locking", text = "Lock, down here, locks your Pocket. Your PIN"
.. " opens it. That's it!", info = true },
}

function GUIDE.bubble(scene, step, spot)
local width, height = target.getSize()
local top = (not spot or spot.y1 > height / 2) and 4 or height - 9
local count = GUIDE.active .. "/" .. #GUIDE.tour
scene:hotspot("tour:bubble", 2, top, width - 2, 5)
ui.box(target, 2, top, width - 2, 5, colors.yellow)
ui.text(target, 4, top, ui.truncate(step.title .. " " .. count, width - 11),
colors.black, colors.yellow)
ui.text(target, width - 5, top, "Skip", colors.brown, colors.yellow)
scene:hotspot("tour:skip", width - 6, top, 6, 1)
ui.wrappedText(target, 4, top + 1, step.text, width - 6, step.info and 3 or 4,
colors.black, colors.yellow)
if step.info then
scene:button("tour:done", width - 9, top + 4, 7, 1, "Done",
{ background = colors.black, foreground = colors.yellow })
end
if spot then


local x = math.max(4, math.min(width - 2, math.floor((spot.x1 + spot.x2) / 2)))
if top < spot.y1 and not step.info then
ui.text(target, x, top + 4, "\31", colors.black, colors.yellow)
elseif top > spot.y2 and x > 4 + #step.title + #count + 1 and x < width - 6 then
ui.text(target, x, top, "\30", colors.black, colors.yellow)
end
end
end


function GUIDE.coach(scene)
while GUIDE.active and GUIDE.tour[GUIDE.active] do
local step = GUIDE.tour[GUIDE.active]
local spot
for _, button in ipairs(scene.buttons or {}) do
if button.id == step.id and not spot then spot = button end
end
if spot or step.info then return GUIDE.bubble(scene, step, spot) end
GUIDE.active = GUIDE.active + 1
end
GUIDE.active = nil
end



function GUIDE.filter(action)
local step = GUIDE.active and GUIDE.tour[GUIDE.active]
if not step then
GUIDE.active = nil
return action
end
if action == "tour:skip" then
GUIDE.active = nil
ui.message(target, "success", "Guide skipped", "Settings, How Pocket Works,"
.. " shows it again", 1.6)
return nil
end
if action == step.id or action == "tour:done" then
GUIDE.active = GUIDE.active + 1
if not GUIDE.tour[GUIDE.active] then GUIDE.active = nil end
return action ~= "tour:done" and action or nil
end
if action == nil or action:match("^__") then return action end
return nil
end

local function login()
local result


local filled = ui.form(target, { title = "Sign in", hint = "Your Foxy Account",
submit = "Sign in", cancel = "Back", fields = {
{ id = "name", label = "Account name", value = device.last_name, maxLength = 20 },
{ id = "pin", label = "PIN", kind = "code", maxLength = 4, minLength = 4,
mask = true },
}, check = function(values)
local err
result, err = client:request("LOGIN", { name = values.name, pin = values.pin })
if not result then return err or "Could not sign in", "pin" end
end })
if not filled or not result then return false end
sessionToken = result.session_token
account = result.account
device.last_name = account.name
device.onboarding_complete = true
saveDevice()
preparationAnimation(false)

GUIDE.personalise(false)
enableDeviceLock()
return true
end

local function guideScreen()
local page = 1
while running do
local width, height = target.getSize()
local scene
ui.clear(target)
if page > #GUIDE then

local top = math.max(2, math.floor(height / 2) - 6)
local drawn = ui.wordmark(target, top, "FOXY", nil, ui.theme.accent)
local y = drawn and top + 7 or top + 2
ui.center(target, y, "Welcome to Foxy", ui.theme.ink)
ui.center(target, y + 2, ui.truncate(account and account.name
or "Your Pocket is ready", width - 2), ui.theme.muted)
scene = ui.scene(target)
scene:button("next", 2, height - 2, width - 2, 2, "Start",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
else
local entry = GUIDE[page]
ui.header(target, "How Pocket Works",
"Step " .. page .. " of " .. #GUIDE, util.formatClock())
local icon = finder.icon(GUIDE.icons[page])
if icon then ui.icon(target, math.floor((width - 4) / 2) + 1, 6, icon) end
ui.empty(target, 9, height - 5, entry[1], entry[2])
scene = ui.scene(target)
scene:button("next", 2, height - 3, width - 2, 2, "Next",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
GUIDE.dots(page, height)
if page > 1 then
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
end
end
local action = scene:wait()
if action == "next" then
if page > #GUIDE then return end
page = page + 1
elseif action == "back" then
page = math.max(1, page - 1)
elseif action == "__terminate" then
return
end
end
end

local function createAccount()
local result
local filled = ui.form(target, { title = "New account", hint = "It opens every Foxy app",
submit = "Create", cancel = "Back", fields = {
{ id = "name", label = "Your name", maxLength = 20, placeholder = "Friends see it" },
{ id = "pin", label = "Choose a PIN", kind = "code", maxLength = 4,
minLength = 4, mask = true },
{ id = "again", label = "The same PIN again", kind = "code", maxLength = 4,
minLength = 4, mask = true },
}, check = function(values)
if values.pin ~= values.again then return "The PINs are not the same", "again" end
local err
result, err = client:request("REGISTER", { name = values.name, pin = values.pin })
if not result then return err or "Account not created", "name" end
end })
if not filled or not result then return false end
sessionToken = result.session_token
account = result.account
device.last_name = account.name
device.onboarding_complete = true
saveDevice()
preparationAnimation(true)

GUIDE.personalise(true)
enableDeviceLock()
return true
end



local function welcomeScreen()
local word = 1
while running and not sessionToken do
local width, height = target.getSize()
ui.clear(target)
local top = math.max(2, math.floor(height / 2) - 7)
local drawn = ui.wordmark(target, top, "POCKET", nil, ui.theme.accent)
or ui.wordmark(target, top, "FOXY", nil, ui.theme.accent)
local y = drawn and top + 7 or top + 2
ui.center(target, y, GUIDE.HELLO[word], ui.theme.ink)
ui.center(target, y + 1, ui.truncate("Money, friends, tickets", width - 2),
ui.theme.muted)
local scene = ui.scene(target)
scene:button("create", 2, height - 6, width - 2, 2, "Get started",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
scene:button("login", 2, height - 3, width - 2, 2, device.last_name ~= ""
and ui.truncate("Sign in as " .. device.last_name, width - 4) or "I have an account",
{ background = ui.theme.panel })
GUIDE.dots(1, height)
scene:button("exit", width - 5, 1, 6, 1, "Exit",
{ background = ui.theme.background, foreground = ui.theme.muted })
local action = scene:wait({ tickRate = 1.2 })
if action == "__tick" or action == "__idle" then
word = word % #GUIDE.HELLO + 1
elseif action == "create" or action == "login" then
return action
elseif action == "exit" or action == "__terminate" then
return "exit"
end
end
return "exit"
end

local function welcome()
while running and not sessionToken do
disableDeviceLock()
local action = welcomeScreen()
if action == "login" then
login()
elseif action == "create" then
createAccount()
else
running = false
end
end
end

local function reviewTransfer(quote)
local blink = true
while true do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Send Money", "Review transfer",
util.formatClock(blink))
ui.card(target, 2, 5, width - 2, 9, ui.theme.accent)
ui.text(target, 4, 5, "To", ui.theme.muted, ui.theme.panel)
ui.text(target, 4, 6, ui.truncate(quote.recipient, width - 6),
ui.theme.ink, ui.theme.panel)
ui.text(target, 4, 8, "They receive", ui.theme.muted, ui.theme.panel)
local receiveText = money(quote.amount)
ui.text(target, width - #receiveText - 2, 8, receiveText,
ui.theme.success, ui.theme.panel)
local rate = math.floor((tonumber(config.send_money_fee_rate) or 0.10)
* 100 + 0.5)
ui.text(target, 4, 10, "Fee " .. rate .. "%", ui.theme.muted, ui.theme.panel)
local feeText = money(quote.fee)
ui.text(target, width - #feeText - 2, 10, feeText,
ui.theme.warning, ui.theme.panel)
ui.text(target, 4, 12, "You pay", ui.theme.ink, ui.theme.panel)
local totalText = money(quote.total)
ui.text(target, width - #totalText - 2, 12, totalText,
ui.theme.ink, ui.theme.panel)
ui.center(target, 15, "Daily left: " .. money(quote.daily_remaining),
ui.theme.muted)

local scene = ui.scene(target)
local buttonWidth = math.floor((width - 5) / 2)
scene:button("back", 2, height - 3, buttonWidth, 2, "Back",
{ background = ui.theme.panel })
scene:button("send", width - buttonWidth, height - 3,
buttonWidth, 2, "Send",
{ background = ui.theme.accentDark })
local action = scene:wait({ tickRate = 0.5 })
if action == "send" then return true end
if action == "back" or action == "__terminate" then return false end
blink = not blink
end
end













local eventsScreen
do
local function minutesSeconds(ms)
local seconds = math.max(0, math.floor((ms or 0) / 1000))
return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end


local function badge(event, mine)
local status = mine and mine.status or event.queue_status
if event.sold_out or (mine and mine.sold_out) then
return "Sold out", colors.red
end
if status == "waiting" or status == "shopping" then
return "In the queue", colors.cyan
end
local phase = event.phase or "general"
if phase == "general" then
return "On sale" .. (event.from_price
and (", from " .. money(event.from_price)) or ""), colors.lime
end

local early = event.plus_member and event.plus_day
if early and (phase == "plus" or phase == "presale") then
return "Open for FoxyCloud+", colors.yellow
end
if early and phase == "soon" then
return "FoxyCloud+ day " .. event.plus_day .. " "
.. tostring(event.plus_time), colors.yellow
end
if phase == "presale" and event.invited then
return "Presale open for you", colors.magenta
end
if event.invited and event.presale_day and (phase == "soon" or phase == "plus") then
return "Presale day " .. event.presale_day .. " "
.. tostring(event.presale_time), colors.magenta
end
return "On sale day " .. tostring(event.release_day) .. " "
.. tostring(event.release_time), colors.yellow
end


local function calendar(x, y, day, color)
ui.fill(target, x, y, 6, 1, color)
ui.text(target, x + 1, y, "Day", ui.inkOn(color), color)
ui.fill(target, x, y + 1, 6, 2, ui.theme.panel)
local text = tostring(day or "?")
if ui.bigWidth(text) <= 6 then
ui.big(target, x + math.floor((6 - ui.bigWidth(text)) / 2), y + 1, text, ui.theme.ink)
else
ui.text(target, x + math.max(0, math.floor((6 - #text) / 2)), y + 1, text:sub(1, 6),
ui.theme.ink)
end
end



local function crowd(y, frame, walking, door)
local width = target.getSize()
ui.fill(target, 2, y, width - 2, 1, ui.theme.panel)
ui.fill(target, width - 1, y, 1, 1, door)
local span = width - 5
for index = 0, 4 do
local x
if walking then
x = 3 + (index * 5 + frame) % span
else
x = 3 + index * 5 + ((frame + index) % 3 == 0 and 1 or 0)
end
ui.fill(target, x, y, 1, 1, ui.theme.ink)
end
end

local function leaveQueue(eventId)
request("QUEUE_LEAVE", { event_id = eventId }, true)
end


local function celebrate(event, count)
local width, height = target.getSize()
local top = height - 12
for step = 1, 6 do
ui.clear(target)
local y = math.max(top - 2, height - step * 2)
ui.fill(target, 3, y, width - 4, math.min(8, height - y + 1), colors.white)
sleep(0.04)
end
ui.clear(target)
ui.center(target, 2, "You're going!", ui.theme.success)
ui.fill(target, 3, top - 2, width - 4, 8, colors.white)
ui.fill(target, 3, top + 1, width - 4, 1, colors.lightGray)
ui.center(target, top - 1, ui.truncate(event.title, width - 6),
colors.black, colors.white)
ui.center(target, top, "Day " .. tostring(event.event_day) .. "  "
.. tostring(event.event_time), colors.gray, colors.white)
ui.center(target, top + 3, count .. (count == 1 and " ticket" or " tickets"),
colors.black, colors.white)
ui.center(target, top + 4, "In My tickets", colors.gray, colors.white)
local scene = ui.scene(target)
scene:button("mine", 2, height - 4, width - 2, 2, "See my tickets",
{ background = ui.theme.success, foreground = colors.black })
scene:button("done", 2, height - 1, width - 2, 1, "Done",
{ background = ui.theme.panel })
local action = scene:wait()
return action == "mine" and "tab:mine" or nil
end


local function turnScreen(event, mine)
local details = request("EVENT_DETAILS", { event_id = event.event_id }, true)
local types = details and details.ticket_types or {}
mine = details and details.mine or mine or {}
local endsAt = util.nowMs() + (mine.turn_left_ms or 120000)
local turnMs = mine.turn_ms or 120000
local chosen, scroll, ticks = {}, { offset = 0 }, 0
while running and sessionToken do
ui.noteActivity()
local width, height = target.getSize()
local room = math.max(0, (mine.limit or 1) - (mine.bought or 0))
local count, total = 0, 0
for _, item in ipairs(types) do
local quantity = chosen[item.ticket_type_id] or 0
count, total = count + quantity, total + quantity * item.price
end
local leftMs = endsAt - util.nowMs()
ui.clear(target)
ui.header(target, "Your turn", ui.truncate(event.title, width - 3),
minutesSeconds(leftMs))
ui.progress(target, 2, 4, width - 2, math.max(0, leftMs), turnMs,
leftMs < 30000 and ui.theme.danger or ui.theme.success, ui.theme.panel)
ui.text(target, 2, 5, ui.truncate("Choose up to " .. room
.. (room == 1 and " ticket" or " tickets"), width - 3), ui.theme.muted)
local scene = ui.scene(target)
scene:list({ items = types, top = 7, bottom = height - 4, pitch = 3, gap = 1,
state = scroll, draw = function(item, index, y, wide)
local quantity = chosen[item.ticket_type_id] or 0
local available = item.available_quantity
or (item.total_quantity - item.sold_quantity)
scene:row(nil, 2, y, wide - 11, { title = item.name,
mark = available > 0 and ui.theme.accent or ui.theme.danger,
detail = available <= 0 and "Sold out" or (money(item.price)
.. (available <= 5 and (", " .. available .. " left") or "")) })
scene:button("minus:" .. index, wide - 8, y, 3, 2, "-",
{ background = ui.theme.panel, disabled = quantity <= 0 })
ui.text(target, wide - 4, y, tostring(quantity), quantity > 0
and ui.theme.ink or ui.theme.muted)
scene:button("plus:" .. index, wide - 2, y, 3, 2, "+",
{ background = ui.theme.accent, foreground = ui.theme.accentInk
or colors.black, disabled = count >= room or quantity >= available })
end })
scene:button("buy", 2, height - 2, width - 2, 2,
count > 0 and ("Buy " .. count .. "  " .. money(total))
or "Pick your tickets",
{ background = ui.theme.success, foreground = colors.black,
disabled = count <= 0 })
scene:button("leave", 2, height, width - 2, 1, "Leave the queue",
{ background = ui.theme.background, foreground = ui.theme.muted })
local action = scene:wait({ tickRate = 0.5, flash = false })
if action == "__terminate" then leaveQueue(event.event_id) return nil end
if action == "__tick" then ticks = ticks + 1 end


if (action == "__tick" and ticks % 6 == 0) or leftMs <= 0 then
local polled = request("QUEUE_STATUS", { event_id = event.event_id }, true)
if polled then
mine = polled.queue
if mine.status ~= "shopping" then
ui.message(target, "warning", "Your turn ran out",
"Join the queue again for another", 1.8)
return nil
end
endsAt = util.nowMs() + (mine.turn_left_ms or 0)
end
end
local minus = tonumber(action and action:match("^minus:(%d+)$"))
local plus = tonumber(action and action:match("^plus:(%d+)$"))
if minus and types[minus] then
local id = types[minus].ticket_type_id
chosen[id] = math.max(0, (chosen[id] or 0) - 1)
elseif plus and types[plus] then
local id = types[plus].ticket_type_id
chosen[id] = (chosen[id] or 0) + 1
elseif action == "leave" then
if ui.confirm(target, "Leave the queue?",
"Your turn goes to the next person", "Leave", "Stay") then
leaveQueue(event.event_id)
return nil
end
elseif action == "buy" and count > 0 then
local pin = ui.pin(target, "Pay " .. money(total), true)
if pin then
local got, failure = 0, nil
for _, item in ipairs(types) do
local quantity = chosen[item.ticket_type_id] or 0
if quantity > 0 and not failure then
local result, err = request("BUY_TICKETS", {
event_id = event.event_id,
ticket_type_id = item.ticket_type_id,
quantity = quantity, pin = pin,
}, true)
if result then
got = got + quantity
if account then account.balance = result.balance end
mine = result.queue or mine
else
failure = err
end
end
end
if got > 0 then
if mine.status == "shopping" then leaveQueue(event.event_id) end
if failure then
ui.message(target, "warning", "Not all of them", failure, 1.8)
end
return celebrate(event, got)
end
ui.message(target, "error", "Not bought", failure, 1.8)
end
end
end
return nil
end



local function queueScreen(event, mine)
local frame, firstAhead = 0, nil
while running and sessionToken do
ui.noteActivity()
if mine.status == "shopping" then return turnScreen(event, mine) end
if mine.status ~= "waiting" then
if mine.status == "expired" then
ui.message(target, "warning", "Your turn ran out",
"Join the queue again for another", 1.8)
elseif mine.sold_out then
ui.message(target, "warning", "Sold out",
"Every ticket has gone", 1.8)
elseif mine.status == "left" then
ui.message(target, "warning", "You left the queue",
"Keep the screen open to keep your place", 1.8)
end
return nil
end
local width, height = target.getSize()
ui.clear(target)
local scene = ui.scene(target)
if mine.waiting_room then
local opens = mine.queue_phase == "plus"
and { event.plus_day, event.plus_time }
or mine.queue_phase == "presale"
and { event.presale_day, event.presale_time }
or { event.release_day, event.release_time }
local countdown = opens[1] and util.eventCountdown(opens[1], opens[2])
or "soon"
ui.header(target, "Waiting room", ui.truncate(event.title, width - 3))
ui.center(target, 5, mine.queue_phase == "plus" and "FoxyCloud+ opens in"
or mine.queue_phase == "presale" and "The presale opens in"
or "The sale opens in", ui.theme.muted)
if ui.bigWidth(countdown) <= width - 2 and countdown:match("^[%d:%u ]+$") then
ui.big(target, math.floor((width - ui.bigWidth(countdown)) / 2) + 1, 6,
countdown, ui.theme.warning)
else
ui.center(target, 6, countdown, ui.theme.warning)
end
ui.center(target, 8, "Day " .. tostring(opens[1]) .. "  "
.. tostring(opens[2]), ui.theme.muted)
crowd(10, frame, false, colors.yellow)
ui.center(target, 12, (mine.in_room or 1) .. " waiting with you",
ui.theme.ink)
ui.wrappedText(target, 2, 14, "When it opens, everybody here"
.. " gets a random place in line.", width - 2, 3, ui.theme.muted)
else
local ahead = mine.ahead or 0
firstAhead = math.max(firstAhead or ahead, ahead)
ui.header(target, "In the queue", ui.truncate(event.title, width - 3))
local word = ahead == 0 and "NEXT" or tostring(ahead)
ui.big(target, math.floor((width - ui.bigWidth(word)) / 2) + 1, 4, word,
ahead == 0 and ui.theme.success or ui.theme.accent)
ui.center(target, 6, ahead == 0 and "Any moment now"
or (ahead == 1 and "person ahead of you" or "people ahead of you"),
ui.theme.muted)
ui.progress(target, 3, 8, width - 4, firstAhead - ahead + 1,
firstAhead + 1, colors.cyan, ui.theme.panel)
crowd(10, frame, true, colors.lime)
ui.center(target, 12, "About " .. math.max(1,
math.ceil((mine.wait_ms or 60000) / 60000)) .. " min", ui.theme.ink)
ui.wrappedText(target, 2, 14, "A few people choose at a time,"
.. " " .. minutesSeconds(mine.turn_ms) .. " each.",
width - 2, 2, ui.theme.muted)
end
ui.center(target, height - 3, "Keep this screen open", ui.theme.accent)
scene:button("leave", 2, height - 1, width - 2, 1, "Leave the queue",
{ background = ui.theme.background, foreground = ui.theme.muted })
local action = scene:wait({ tickRate = 0.5, flash = false })
frame = frame + 1
if action == "__terminate" then leaveQueue(event.event_id) return nil end
if action == "leave" then
if ui.confirm(target, "Leave the queue?", "You lose your place",
"Leave", "Stay") then
leaveQueue(event.event_id)
return nil
end
end

if frame % 2 == 0 or action ~= "__tick" then
local polled = request("QUEUE_STATUS", { event_id = event.event_id }, true)
if polled then mine = polled.queue end
end
end
return nil
end


local function eventPage(eventId)
local blink = true
while running and sessionToken do
local details, err = request("EVENT_DETAILS", { event_id = eventId }, true)
if not details then
ui.message(target, "error", "Cannot open it", err, 1.6)
return nil
end
local event, types = details.event, details.ticket_types or {}
event.plus_member = details.plus_member
local mine = details.mine or { status = "none", limit = 5, bought = 0 }
local width, height = target.getSize()
ui.clear(target)
local label, color = badge(event, mine)
ui.header(target, event.title, "In " .. util.eventCountdown(event.event_day,
event.event_time), util.formatClock(blink))
calendar(2, 5, event.event_day, color)
ui.text(target, 9, 5, "At " .. event.event_time, ui.theme.ink)
ui.text(target, 9, 6, ui.truncate(tostring(event.location or ""), width - 9),
ui.theme.muted)
if event.organizer_name then
ui.text(target, 9, 7, ui.truncate("By " .. event.organizer_name,
width - 9), ui.theme.muted)
end
local y = 9
for index, item in ipairs(types) do
if y > height - 7 then break end
local left = item.available_quantity
or (item.total_quantity - item.sold_quantity)
local gone = left <= 0
local few = not gone and left <= math.max(2, item.total_quantity / 5)
local price = gone and "Sold out" or money(item.price)
ui.text(target, 2, y, ui.truncate(item.name, width - #price - 4
- (few and 9 or 0)), gone and ui.theme.muted or ui.theme.ink)
if few then
ui.text(target, width - #price - 9, y, "Few left", ui.theme.warning)
end
ui.text(target, width - #price, y, price, gone and ui.theme.danger
or ui.theme.ink)
y = y + 1
end
if #types == 0 then
ui.text(target, 2, y, "No tickets yet", ui.theme.muted)
end
ui.center(target, height - 5, ui.truncate(label, width - 2), color)
local note
if (event.phase or "general") ~= "general" then
local early = event.plus_member and event.plus_day and event.phase == "soon"
local presale = event.invited and event.phase ~= "presale"
and event.presale_day
note = early and ("FoxyCloud+ in " .. util.eventCountdown(
event.plus_day, event.plus_time))
or presale and ("Presale in " .. util.eventCountdown(
event.presale_day, event.presale_time))
or ("Sale in " .. util.eventCountdown(event.release_day,
event.release_time))
if event.phase == "presale" and not event.invited
and not (event.plus_member and event.plus_day) then
note = "Presale is invite only"
elseif event.phase == "plus" and not event.plus_member then
note = "FoxyCloud+ members first"
end
end
note = note or ("Up to " .. (mine.limit or 5) .. " each"
.. ((mine.bought or 0) > 0 and ("  you have " .. mine.bought) or ""))
ui.center(target, height - 4, ui.truncate(note, width - 2), ui.theme.muted)

local scene = ui.scene(target)
local cta, enabled = "Get tickets", true
if mine.status == "shopping" then
cta = "It's your turn"
elseif mine.status == "waiting" then
cta = "Back to the queue"
elseif event.sold_out or mine.sold_out or #types == 0 then
cta, enabled = event.sold_out and "Sold out" or "Not on sale yet", false
elseif (mine.bought or 0) >= (mine.limit or 5) then
cta, enabled = "You have " .. mine.bought .. " of " .. mine.limit, false
elseif event.plus_member and event.plus_day
and (event.phase == "plus" or event.phase == "presale") then
cta = "Join, FoxyCloud+ early"
elseif event.phase == "presale" and event.invited then
cta = "Join the presale"
elseif (event.phase or "general") ~= "general" then
cta = "Join the waiting room"
end
scene:button("join", 2, height - 2, width - 2, 2, cta,
{ background = ui.theme.success, foreground = colors.black,
disabled = not enabled })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.panel })
local action = scene:wait({ tickRate = 1 })
blink = not blink
if action == "back" or action == "__terminate" then return nil end
if action == "join" then
local joined, joinError = request("QUEUE_JOIN", { event_id = eventId }, true)
if not joined then
ui.message(target, "error", "Cannot join", joinError, 1.8)
else
local switched = queueScreen(event, joined.queue)
if switched then return switched end
end
end
end
return nil
end

function eventsScreen(tabs)
local result = request("LIST_EVENTS")
if not result then return end
local events, state = result.events, { offset = 0 }
for _, event in ipairs(events) do event.plus_member = result.plus_member end
while running and sessionToken do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Events", #events == 0 and "What's on" or (#events .. " coming up"),
util.formatClock())
local scene = ui.scene(target)
if #events == 0 then
ui.empty(target, 5, height - 3, "Nothing coming up", "New events show up here as"
.. " soon as they are planned.")
end
scene:list({ items = events, top = 5, bottom = height - 3, pitch = 4, gap = 1,
state = state, draw = function(event, _, y, wide)
local label, color = badge(event)
calendar(2, y, event.event_day, color)
ui.text(target, 9, y, ui.truncate(event.title, wide - 9), ui.theme.ink)
ui.text(target, 9, y + 1, ui.truncate("In " .. util.eventCountdown(
event.event_day, event.event_time) .. (event.location
and (", " .. event.location) or ""), wide - 9), ui.theme.muted)
ui.text(target, 9, y + 2, ui.truncate(label, wide - 9), color)
scene:hotspot("event:" .. event.event_id, 2, y, wide - 2, 3)
end })
pageFooter(scene, 1, 1, tabs)
local action = scene:wait({ tickRate = 5, flash = false })
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
if action == "back" or action == "__terminate" then return
else
local eventId = action and action:match("^event:(.+)$")
if eventId then
ui.wipe(target, "EVENT")
local switched = eventPage(eventId)
if switched and tabs then return switched end
result = request("LIST_EVENTS", {}, true) or result
events = result.events
for _, event in ipairs(events) do event.plus_member = result.plus_member end
end
end
end
end
end



local function drawTicket(ticket)
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "My ticket", ticket.used and "Already used" or "Hold it up at the door",
util.formatClock())
local top, bottom = 5, math.min(height - 4, 17)
local tear = bottom - 4
ui.box(target, 2, top, width - 2, bottom - top + 1, colors.white)
local lines = ui.wrap(ticket.event_title, width - 6)
for index = 1, math.min(2, #lines) do
ui.text(target, 4, top + index, ui.truncate(lines[index], width - 6), colors.black,
colors.white)
end
local y = top + math.min(2, #lines) + 1
ui.text(target, 4, y, ui.truncate(ticket.ticket_type_name, width - 6), colors.brown,
colors.white)
ui.text(target, 4, y + 1, ui.truncate("Day " .. ticket.event_day .. ", " .. ticket.event_time,
width - 6), colors.gray, colors.white)
ui.text(target, 4, y + 2, ui.truncate(tostring(ticket.location or ""), width - 6),
colors.gray, colors.white)
ui.fill(target, 2, tear, 1, 1, ui.theme.background)
ui.fill(target, width - 1, tear, 1, 1, ui.theme.background)
for x = 4, width - 3, 2 do ui.text(target, x, tear, "-", colors.lightGray, colors.white) end
local code = tostring(ticket.qr_code)
ui.center(target, tear + 1, ticket.used and "Used" or "Entry code",
ticket.used and colors.red or colors.gray, colors.white)
ui.center(target, tear + 2, code:sub(1, 4) .. " " .. code:sub(5, 8), colors.black,
colors.white)
if not ticket.used then
ui.center(target, tear + 3, "In " .. util.eventCountdown(ticket.event_day,
ticket.event_time), colors.green, colors.white)
end
end

local function myTicketsScreen(tabs)
local result = request("MY_TICKETS")
if not result then return end
local tickets = result.tickets
if #tickets == 0 then
if not tabs then
ui.message(target, "info", "No tickets yet",
"Find one under Events", 1.2)
return
end


while true do
local _, height = target.getSize()
ui.clear(target)
ui.header(target, "My tickets", "Nothing yet", util.formatClock())
ui.empty(target, 5, height - 3, "No tickets yet", "Find something to go to under"
.. " Events.")
local scene = ui.scene(target)
ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
local action = scene:wait()
if action == "home" or action == "__terminate"
or (action or ""):match("^tab:") then
return action
end
end
end
local index, blink = 1, true
while true do
local ticket = tickets[index]

if not ticket.used then present("ticket", ticket.ticket_id) end
drawTicket(ticket)
local width, height = target.getSize()
local scene = ui.scene(target)
if tabs then
ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
else
scene:button("back", 1, height, 7, 1, "< Back",
{ background = ui.theme.background })
end
if #tickets > 1 then
local label = index .. " of " .. #tickets
local y = height - 3
ui.center(target, y, label, ui.theme.muted)
if index > 1 then
ui.text(target, 3, y, "\17", ui.theme.accent)
scene:hotspot("prev", 1, y, 8, 1)
end
if index < #tickets then
ui.text(target, width - 2, y, "\16", ui.theme.accent)
scene:hotspot("next", width - 7, y, 8, 1)
end
end
local action = scene:wait({ tickRate = 0.5 })
blink = not blink
if tabs and (action == "home" or (action or ""):match("^tab:")) then
stopPresenting()
return action
end
if action == "back" or action == "__terminate" then
stopPresenting()
return
elseif action == "prev" then index = math.max(1, index - 1)
elseif action == "next" then index = math.min(#tickets, index + 1) end
end
end

local function subscriptionsScreen()
local result = request("LIST_SUBSCRIPTIONS")
if not result then return end
local state = { offset = 0 }
while true do
local items = result.subscriptions
local active, perDay = 0, 0
for _, item in ipairs(items) do
if item.active then
active = active + 1
perDay = perDay + item.amount / math.max(1, tonumber(item.every_days) or 1)
end
end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Subscriptions", active == 0 and "None running"
or (active .. " running"), util.formatClock())
local scene = ui.scene(target)
if #items == 0 then
ui.empty(target, 5, height - 2, "No subscriptions", "Anything you pay for again and"
.. " again is listed here, and stopped here.")
else
ui.text(target, 2, 5, "Together, a day", ui.theme.muted)
local each = ui.amount(math.floor(perDay * 100 + 0.5) / 100, config.currency)
ui.big(target, 2, 6, each, ui.theme.accent)
end
scene:list({ items = items, top = 9, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(item, _, y, room)
scene:row(item.active and "cancel:" .. item.subscription_id or nil, 2, y,
room - 2, { title = item.description, mark = item.active and ui.theme.accent
or ui.theme.muted, ink = not item.active and ui.theme.muted or nil,
detail = item.active and (money(item.amount) .. " "
.. util.everyText(item.every_days)) or "Cancelled",
right = item.active and ("d" .. item.next_charge_day) or "" })
end })
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 10 })
if action == "back" or action == "__terminate" then return end
local id = action and action:match("^cancel:(.+)$")
for _, item in ipairs(id and items or {}) do
if item.subscription_id == id and ui.confirm(target, item.description,
money(item.amount) .. " " .. util.everyText(item.every_days) .. ", next on day "
.. item.next_charge_day .. ". Cancel it and nothing more is charged.",
"Cancel it", "Keep") then
local cancelled, err = request("CANCEL_SUBSCRIPTION",
{ subscription_id = id }, true)
if cancelled then
ui.message(target, "success", "Cancelled", "No more charges", 0.8)
result = request("LIST_SUBSCRIPTIONS", {}, true) or result
else
ui.message(target, "error", "Could not cancel", err)
end
end
end
end
end

local function taxScreen()
local result = request("DECLARATION_STATUS")
if not result then return end
if not result.period then
ui.message(target, "info", "No open period", "Nothing to file right now", 1.1)
return
end
if result.declaration and result.declaration.status == "submitted" then
if (result.declaration.difference or 0) > 0 then
local difference = result.declaration.difference
if ui.confirm(target, "Tax difference due",
"Pay " .. money(difference) .. " now?", "Pay", "Back") then
local pin = ui.pin(target, "Confirm with PIN", true)
if pin then
local settled, err = request("PAY_TAX_DIFFERENCE", {
period_id = result.period.period_id,
pin = pin,
}, true)
if settled then
account.balance = settled.balance
ui.message(target, "success", "Tax settled",
"Paid " .. money(settled.paid), 1)
else
ui.message(target, "error", "Payment failed", err, 1.1)
end
end
end
else
ui.message(target, "success", "Already filed",
"Paid " .. money(result.declaration.declared_amount), 1.2)
end
return
end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Tax", "Period " .. result.period.period_id,
util.formatClock())
ui.text(target, 2, 5, "File it by day", ui.theme.muted)
ui.big(target, 2, 6, tostring(result.period.end_day), ui.theme.warning)
ui.text(target, 2, 9, "Your rate", ui.theme.muted)
local rate = result.period.personal_rate .. "%"
ui.text(target, width - #rate, 9, rate, ui.theme.ink)
ui.wrappedText(target, 2, 11, "Smart Declare works out the exact amount and files it"
.. " for you.", width - 2, 3, ui.theme.muted)
local scene = ui.scene(target)
scene:button("smart", 2, height - 5, width - 2, 2,
result.smart_lifetime and "Smart Declare"
or "Smart Declare, " .. money(config.smart_declare_fee),
{ background = ui.theme.accent, foreground = ui.theme.accentInk or colors.black })
scene:button("declare", 2, height - 2, width - 2, 2, "Type the amount",
{ background = ui.theme.panel })
scene:button("back", 1, height, 7, 1, "< Back",
{ background = ui.theme.background })
local action = scene:wait()
if action == "declare" then
local amountText = ui.input(target, "Tax to pay", {
hint = "What you owe this period",
mode = "number", maxLength = 12,
})
if not amountText then return end
local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return end
local filed, err = request("FILE_DECLARATION", {
period_id = result.period.period_id,
amount = tonumber(amountText),
pin = pin,
}, true)
if filed then
account.balance = filed.balance
ui.message(target, "success", "Declaration filed",
"Paid " .. money(filed.declaration.declared_amount), 1.1)
else ui.message(target, "error", "Filing failed", err, 1.1) end
elseif action == "smart" then
local buyLifetime = false
if not result.smart_lifetime then
buyLifetime = ui.confirm(target, "Smart Declare",
"Lifetime for " .. money(config.lifetime_smart_declare_fee)
.. "? No = one-time", "Lifetime", "One-time")
end
local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return end
local filed, err = request("SMART_DECLARE", {
period_id = result.period.period_id,
buy_lifetime = buyLifetime,
pin = pin,
}, true)
if filed then
account.balance = filed.balance
ui.message(target, "success", "Smart filed",
"Exact tax " .. money(filed.declaration.declared_amount), 1.1)
else ui.message(target, "error", "Filing failed", err, 1.1) end
end
end




local function travelDocumentScreen(documents)
local page = 1
while sessionToken do
local width, height = target.getSize()
local document = documents[page]
if document and document.visa_id then
present("visa", document.visa_id)
end
ui.clear(target)
ui.header(target, "Documents", #documents == 0 and "None yet"
or "Hold it up at the border", util.formatClock())
local scene = ui.scene(target)
if not document then
ui.empty(target, 5, height - 2, "No visas yet", "Ask for one under Visit a country."
.. " It is kept here.")
else
local color = document.permanent and ui.theme.success or colors.purple
local ink = ui.inkOn(color)
local top, bottom = 5, math.min(height - 4, 16)
ui.box(target, 2, top, width - 2, bottom - top + 1, color)
ui.text(target, 4, top + 1, document.kind == "citizenship" and "Citizenship"
or "Visa", ink, color)
for index, line in ipairs(ui.wrap(document.territory_name, width - 6)) do
if index > 2 then break end
ui.text(target, 4, top + 2 + index, line, colors.white, color)
end
local visit = document.visits and document.visits[1]
ui.text(target, 4, bottom - 4, ui.truncate(document.permanent and "Stay for good"
or (tostring(document.duration_days) .. (document.duration_days == 1
and " day" or " days")), width - 6), ink, color)
ui.text(target, 4, bottom - 3, ui.truncate(visit and (visit.permanent
and "You are there" or ("Leave by day " .. visit.due_day))
or document.free_roam and #document.free_roam > 0
and ("Also " .. document.free_roam[1].territory_name)
or tostring(document.status):gsub("^%l", string.upper), width - 6), ink, color)
ui.fill(target, 2, bottom - 1, width - 2, 1, colors.white)
ui.center(target, bottom - 1, document.code, colors.black, colors.white)
end
if #documents > 1 then
ui.center(target, height - 2, page .. " of " .. #documents, ui.theme.muted)
if page > 1 then
ui.text(target, 3, height - 2, "\17", ui.theme.accent)
scene:hotspot("prev", 1, height - 2, 8, 1)
end
if page < #documents then
ui.text(target, width - 2, height - 2, "\16", ui.theme.accent)
scene:hotspot("next", width - 7, height - 2, 8, 1)
end
end
scene:button("back", 1, height, 8, 1, "< Visa",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "prev" then
page = math.max(1, page - 1)
elseif action == "next" then
page = math.min(#documents, page + 1)
elseif action == "back" or action == "__terminate" then
stopPresenting()
return
end
end
end




local function listPage(spec, state)
while true do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, spec.title, spec.hint, util.formatClock())
local scene = ui.scene(target)
if spec.action then scene:action(spec.action[1], spec.action[2]) end
if #spec.items == 0 then
ui.empty(target, 5, height - 2, spec.empty[1], spec.empty[2])
end
scene:list({ items = spec.items, top = 5, bottom = height - (spec.tabs and 3 or 2),
pitch = spec.pitch or 3, gap = 1, state = state, draw = function(item, index, y, room)
spec.draw(scene, item, index, y, room)
end })
pageFooter(scene, 1, 1, spec.tabs)
local action = scene:wait({ tickRate = spec.tick or 10 })
if action ~= "__scroll" and (action ~= "__tick" or spec.tick) then return action end
end
end

local function visaApplicationsScreen(applications)
listPage({ title = "Applications", hint = #applications == 0 and "Nothing sent"
or (#applications .. " sent"), items = applications,
empty = { "No applications", "What you ask for under Visit a country shows here." },
draw = function(scene, item, _, y, room)
local color = item.status == "approved" and ui.theme.success
or item.status == "denied" and ui.theme.danger or ui.theme.warning
scene:row(nil, 2, y, room - 2, { title = item.territory_name, mark = color,
detail = item.requested_days .. (item.requested_days == 1 and " day" or " days")
.. ", asked day " .. item.created_day,
right = item.status == "approved" and "Yes" or item.status == "denied" and "No"
or "Waiting", rightInk = color })
end }, { offset = 0 })
end

local function visaApplyScreen(overview)
local available, state = {}, { offset = 0 }
for _, territory in ipairs(overview.territories or {}) do
if territory.can_apply then available[#available + 1] = territory end
end
while sessionToken do
local action = listPage({ title = "Visit a country", hint = #available .. " to choose from",
items = available, empty = { "Nowhere to ask", "You need no visa, or no country is"
.. " taking visitors." }, draw = function(scene, item, _, y, room)
scene:row("apply:" .. item.territory_id, 2, y, room - 2, { avatar = item.name,
title = item.name, detail = "Ask for a visa", right = "\16" })
end }, state)
local territoryId = action and action:match("^apply:(.+)$")
if not territoryId then return end
for _, territory in ipairs(available) do
if territory.territory_id == territoryId then
local least, most = overview.visa_min_days, overview.visa_max_days
local filled = ui.form(target, { title = territory.name, hint = "Ask for a visa",
submit = "Send", fields = { { id = "days", kind = "integer", maxLength = 2,
label = "How many days, " .. least .. " to " .. most } },
check = function(values)
local days = tonumber(values.days) or 0
if days < least or days > most then
return "From " .. least .. " to " .. most .. " days", "days"
end
end })
if filled and request("VISA_APPLY", { territory_id = territory.territory_id,
requested_days = filled.days }) then
ui.message(target, "success", "Application sent",
"Whoever runs " .. territory.name .. " looks at it", 1.4)
return
end
end
end
end
end

local function visasScreen(tabs)
while sessionToken do
local overview = request("VISA_OVERVIEW")
if not overview then return end
local pending = 0
for _, application in ipairs(overview.applications or {}) do
if application.status == "pending" then pending = pending + 1 end
end
local count = #overview.documents
local action = listPage({ title = "Visas", hint = "Your passport", tabs = tabs, items = {
{ id = "documents", title = "My documents", color = colors.purple,
detail = count == 0 and "None yet" or (count .. " to show at a border") },
{ id = "apply", title = "Visit a country", color = ui.theme.accent,
detail = "Ask for a visa" },
{ id = "applications", title = "Applications", color = ui.theme.warning,
detail = pending == 0 and "None waiting" or (pending .. " waiting") },
}, empty = {}, draw = function(scene, item, _, y, room)
scene:row(item.id, 2, y, room - 2, { title = item.title, detail = item.detail,
mark = item.color, right = "\16" })
end }, { offset = 0 })
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
if action == "documents" then
travelDocumentScreen(overview.documents)
elseif action == "apply" then
visaApplyScreen(overview)
elseif action == "applications" then
visaApplicationsScreen(overview.applications)
elseif action == "back" or action == "__terminate" then
return
end
end
end

local function customsCitizensScreen(territoryId)
local state = { offset = 0 }
while sessionToken do
local detail = request("CUSTOMS_DETAIL", { territory_id = territoryId })
if not detail then return end
local citizens = detail.citizens or {}
local action = listPage({ title = "Citizens", hint = #citizens .. " in "
.. detail.territory.name, items = citizens, action = { "issue", "+ New" },
empty = { "No citizens yet", "A citizen comes and goes as they like, for good." },
draw = function(scene, item, _, y, room)
scene:row(nil, 2, y, room - 2, { avatar = item.name, title = item.name,
detail = tostring(item.code), right = "d" .. item.issued_day })
end }, state)
if action == "back" or action == "__terminate" then return end
if action == "issue" then
local username = ui.input(target, "New citizen", {
hint = "Their Foxy Account name",
maxLength = 20,
minLength = 2,
allowSpace = true,
})
local pin = username and ui.pin(target, "Confirm with PIN", true)
if pin then
local result = request("CUSTOMS_ISSUE_CITIZENSHIP", {
territory_id = territoryId,
username = username,
pin = pin,
})
if result then
ui.message(target, "success", "Now a citizen",
result.citizen_name, 1.1)
end
end
end
end
end

local function customsApplicationsScreen(territoryId)
local state = { offset = 0 }
while sessionToken do
local detail = request("CUSTOMS_DETAIL", { territory_id = territoryId })
if not detail then return end
local pending = {}
for _, application in ipairs(detail.applications or {}) do
if application.status == "pending" then
pending[#pending + 1] = application
end
end
local action = listPage({ title = "Visa requests", hint = #pending .. " waiting",
items = pending, pitch = 6, empty = { "All caught up", "Nobody is asking to visit"
.. " right now." }, draw = function(scene, item, index, y, room)
scene:row(nil, 2, y, room - 2, { avatar = item.applicant_name,
title = item.applicant_name, detail = item.requested_days .. " day stay",
right = "d" .. item.created_day })
local half = math.floor((room - 3) / 2)
scene:button("deny" .. (index > 1 and index or ""), 2, y + 3, half, 2, "Decline",
{ background = ui.theme.panel })
scene:button("approve" .. (index > 1 and index or ""), 3 + half, y + 3,
room - 3 - half, 2, "Approve", { background = ui.theme.success,
foreground = colors.black })
end }, state)
if action == "back" or action == "__terminate" then return end
local word, index = (action or ""):match("^(%a+)(%d*)$")
local application = pending[tonumber(index) or 1]
if application and (word == "approve" or word == "deny") then
local pin = ui.pin(target, "Confirm with PIN", true)
if pin and request("CUSTOMS_REVIEW_APPLICATION", {
application_id = application.application_id,
approved = word == "approve",
pin = pin,
}) then
ui.message(target, word == "approve" and "success" or "warning",
word == "approve" and "Visa approved" or "Visa declined",
application.applicant_name, 1.1)
end
end
end
end

local function customsFreeRoamScreen(territoryId)
local state = { offset = 0 }
while sessionToken do
local detail = request("CUSTOMS_DETAIL", { territory_id = territoryId })
if not detail then return end
local territories = detail.other_territories or {}
local action = listPage({ title = "Free Roam", hint = "Whose visas count here too",
items = territories, empty = { "No other countries", "Free Roam lets in anybody with"
.. " another country's visa." }, draw = function(scene, item, index, y, room)
local on = item.free_roam
scene:row("toggle" .. (index > 1 and index or ""), 2, y, room - 2, {
avatar = item.name, title = item.name,
detail = on and "Let in for good" or "Not let in" })
ui.fill(target, room - 4, y, 4, 1, on and ui.theme.success or ui.theme.panel)
ui.fill(target, on and room - 2 or room - 4, y, 2, 1, ui.theme.ink)
end }, state)
if action == "back" or action == "__terminate" then return end
local index = (action or ""):match("^toggle(%d*)$")
local partner = index and territories[tonumber(index) or 1]
local pin = partner and ui.pin(target, "Confirm with PIN", true)
if pin then
local result = request("CUSTOMS_SET_FREE_ROAM", {
territory_id = territoryId,
source_territory_id = partner.territory_id,
enabled = not partner.free_roam,
pin = pin,
})
if result then
ui.message(target, "success", partner.free_roam and "Free Roam off"
or "Free Roam on", partner.name, 1.1)
end
end
end
end

local function customsTerritoryScreen(territoryId)
while sessionToken do
local detail = request("CUSTOMS_DETAIL", { territory_id = territoryId })
if not detail then return end
local territory = detail.territory
local pending = 0
for _, application in ipairs(detail.applications or {}) do
if application.status == "pending" then pending = pending + 1 end
end
local action = listPage({ title = territory.name, hint = "Your country", items = {
{ id = "applications", title = "Visa requests", color = pending > 0
and ui.theme.warning or colors.purple, detail = pending == 0 and "None waiting"
or (pending .. " waiting for you"), badge = pending },
{ id = "citizens", title = "Citizens", color = ui.theme.success,
detail = territory.citizen_count == 1 and "One citizen"
or (territory.citizen_count .. " citizens") },
{ id = "roam", title = "Free Roam", color = ui.theme.accent,
detail = territory.free_roam_count .. " countries let in" },
}, empty = {}, draw = function(scene, item, _, y, room)
scene:row(item.id, 2, y, room - 2, { title = item.title, detail = item.detail,
mark = item.color, right = "\16", badge = item.badge })
end }, { offset = 0 })
if action == "citizens" then
customsCitizensScreen(territoryId)
elseif action == "applications" then
customsApplicationsScreen(territoryId)
elseif action == "roam" then
customsFreeRoamScreen(territoryId)
elseif action == "back" or action == "__terminate" then
return
end
end
end

local function createTerritory()
local name = ui.input(target, "New country", {
hint = "What is it called?",
maxLength = 24,
minLength = 3,
allowSpace = true,
})
if not name then return end
local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return end
local result = request("CUSTOMS_CREATE_TERRITORY", {
name = name,
pin = pin,
})
if result then
phoneTransition("Country Ready", colors.lightBlue)
ui.message(target, "success", "Country created",
result.territory.name, 1.2)
end
end

local function customsScreen(tabs)
local state = { offset = 0 }
while sessionToken do
local overview = request("CUSTOMS_OVERVIEW")
if not overview then return end
local action = listPage({ title = "Countries", hint = #overview.territories == 0
and "None yet" or "The ones you run", tabs = tabs, items = overview.territories,
action = #overview.territories < overview.maximum_territories
and { "create", "+ New" } or nil,
empty = { "Start a country", "Name it, watch its borders, and choose who gets a"
.. " visa." }, draw = function(scene, item, _, y, room)
scene:row("territory:" .. item.territory_id, 2, y, room - 2, {
avatar = item.name, title = item.name, detail = item.citizen_count
.. (item.citizen_count == 1 and " citizen" or " citizens"),
badge = item.pending_count })
end }, state)
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
local territoryId = action
and action:match("^territory:(.+)$")
if territoryId then
customsTerritoryScreen(territoryId)
elseif action == "create" then
createTerritory()
elseif action == "back" or action == "__terminate" then
return
end
end
end



local ccgApp
do





local ccgClient
local function betRequest(action, payload, silent)
payload = payload or {}
payload.bet_token = betAccessToken
if action:find("^BET_WALLET") or action == "BET_UNLOCK" then
return request(action, payload, silent)
end
if device.modem_on == false then
if not silent then
ui.message(target, "warning", "Modem is off",
"Turn it on in Settings", 1.4)
end
return nil, "Modem is off", "MODEM_OFF"
end
ccgClient = ccgClient or net.client({
protocol = config.ccg_protocol or "PUMPE_CCG_V1",
hostname = config.ccg_hostname or "CCG_SERVER",
})
if sessionToken then payload.session_token = sessionToken end
local result, err, code = ccgClient:request(action, payload)
if not result and not silent then
ui.message(target, "error", "CCG unavailable",
code == "BANK_OFFLINE" and err
or (err or "No CCG Server is running"), 1.8)
end
return result, err, code
end










local casino = {
NAMES = { roulette = "Roulette", blackjack = "Blackjack",
heads_tails = "Heads or Tails", poker = "Poker", trivia = "Trivia" },

SHORT = { roulette = "Roulette", blackjack = "Blackjack", heads_tails = "Coin flip",
poker = "Poker", trivia = "Trivia" },
GAMES = { "roulette", "blackjack", "heads_tails", "poker", "trivia" },
COLORS = { roulette = colors.green, blackjack = colors.blue,
heads_tails = colors.yellow, poker = colors.purple, trivia = colors.cyan },

ANSWERS = { { "A", colors.red, colors.white }, { "B", colors.blue, colors.white },
{ "C", colors.yellow, colors.black }, { "D", colors.green, colors.white } },
SUITS = { string.char(3), string.char(4), string.char(5), string.char(6) },
RANKS = { [11] = "J", [12] = "Q", [13] = "K", [14] = "A" },
WHEEL = { 0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5,
24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26 },
RED = {},
}
for _, number in ipairs({ 1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32,
34, 36 }) do casino.RED[number] = true end

function casino.ease(x)
x = math.max(0, math.min(1, x))
return 1 - (1 - x) ^ 3
end

function casino.pocketColor(number)
if number == 0 then return colors.green end
return casino.RED[number] and colors.red or colors.black
end


function casino.card(x, y, card, small, lit)
local w, h = small and 3 or 5, small and 2 or 4
if card == 0 then
ui.fill(target, x, y, w, h, colors.blue)
ui.text(target, x, y, string.rep("\127", w), colors.lightBlue, colors.blue)
return
end
local rank = (card - 1) % 13 + 2
local suit = math.floor((card - 1) / 13) + 1
local label = casino.RANKS[rank] or tostring(rank)
local ink = suit <= 2 and colors.red or colors.black
local face = lit and colors.yellow or colors.white
ui.fill(target, x, y, w, h, face)
ui.text(target, x, y, label, ink, face)
if small then
ui.text(target, x + w - 1, y + 1, casino.SUITS[suit], ink, face)
else
ui.text(target, x + 2, y + 1, casino.SUITS[suit], ink, face)
ui.text(target, x + w - #label, y + h - 1, label, ink, face)
end
end

function casino.hand(x, y, cards, small, room, litFrom)
local w = small and 3 or 5
local step = w + 1
if #cards > 1 and (#cards - 1) * step + w > room then
step = math.max(1, math.floor((room - w) / (#cards - 1)))
end
for index, card in ipairs(cards) do
casino.card(x + (index - 1) * step, y, card, small, litFrom and index >= litFrom)
end
end


function casino.betWords(bet)
if bet.kind == "straight" then return "Number " .. tostring(bet.pick) end
if bet.kind == "dozen" then return ({ "1-12", "13-24", "25-36" })[bet.pick] or "Dozen" end
if bet.kind == "column" then return "Column " .. tostring(bet.pick) end
if bet.kind == "hand" then return "Hand" end
if bet.kind == "answer" then return "Answer " .. ((casino.ANSWERS[bet.pick] or {})[1] or "?") end
local words = { red = "Red", black = "Black", odd = "Odd", even = "Even",
low = "1-18", high = "19-36", heads = "Heads", tails = "Tails" }
return words[tostring(bet.pick)] or tostring(bet.pick)
end



function casino.ask(code, action, extra)
local payload = extra or {}
payload.code = code
return betRequest(action, payload, true)
end



function casino.band(y, game, left, right)
local width = target.getSize()
local color = casino.COLORS[game] or ui.theme.panel
local ink = ui.inkOn(color)
right = right or ""
ui.box(target, 2, y, width - 2, 4, color)
ui.text(target, 3, y, ui.truncate(left or "", width - 5 - #right), ink, color)
ui.text(target, width - 1 - #right, y, right, ink, color)
ui.big(target, 3, y + 2, casino.SHORT[game] or "", ink)
end


function casino.clock(y, remaining, total)
if not remaining or not total or total <= 0 then return end
local width = target.getSize()
ui.progress(target, 2, y, width - 2, remaining, total, remaining < 5000
and ui.theme.danger or ui.theme.success, ui.theme.panel)
end



function casino.stake(title, wallet, before)
local fields = before or {}
local free = wallet and wallet.available or 0
fields[#fields + 1] = { id = "amount", label = "How much?", kind = "number",
maxLength = 9, value = casino.last }
local values = ui.form(target, { title = title, hint = "Bet Wallet " .. money(free),
submit = "Play", start = #fields, fields = fields, check = function(given)
local amount = tonumber(given.amount) or 0
if amount <= 0 then return "More than nothing", "amount" end
if amount > free then return "Your Bet Wallet has " .. money(free), "amount" end
end })
if not values then return nil end
casino.last = values.amount
return tonumber(values.amount), values
end



function casino.board(wallet, closes)
local bets, state = {}, { offset = 0 }
local stake = ui.field({ mode = "number", maxLength = 7, value = casino.last or "10" })
while running and sessionToken do
local width, height = target.getSize()
local remaining = closes and math.max(0, closes - util.nowMs())
if remaining == 0 then
ui.message(target, "warning", "Too late", "That round is closed", 1.2)
return nil
end
local total = 0
for _, bet in ipairs(bets) do total = total + bet.amount end
local each = tonumber(stake.value) or 0
ui.clear(target)
ui.header(target, "Roulette", (remaining and (math.ceil(remaining / 1000)
.. "s left, ") or "") .. money((wallet and wallet.available or 0) - total)
.. " free", util.formatClock())
local scene = ui.scene(target)
local left = math.max(1, math.floor((width - 26) / 2) + 1)
scene:field("stake", stake, 2, 5, math.max(8, width - 17), 1, true)
for index, chip in ipairs({ "10", "25", "50" }) do
scene:button("chip:" .. chip, width - 19 + index * 5, 5, 4, 1, chip,
{ background = stake.value == chip and ui.theme.accent or ui.theme.panel,
foreground = stake.value == chip and ui.theme.accentInk or nil,
flash = false })
end
local spots = {}
local function spot(kind, pick, x, y, wide, high, label, color, ink)
local on = false
for _, bet in ipairs(bets) do
on = on or bet.kind == kind and bet.pick == pick
end
local shade = on and colors.yellow or color or ui.theme.panel
ui.fill(target, x, y, wide, high, shade)
ui.text(target, x + math.floor((wide - #label) / 2), y + math.floor(high / 2),
label, not on and ink or ui.inkOn(shade), shade)
spots[#spots + 1] = { kind = kind, pick = pick, on = on }
scene:hotspot("spot:" .. #spots, x, y, wide, high)
end
spot("straight", 0, left, 7, 2, 3, "0", colors.green)
for number = 1, 36 do

local column, red = math.floor((number - 1) / 3), casino.RED[number]
spot("straight", number, left + 2 + column * 2, 9 - (number - 1) % 3, 2, 1,
string.format("%2d", number), red and colors.red or ui.theme.panel,
column % 2 == 0 and ui.theme.ink or red and colors.black or ui.theme.muted)
end
local step = height >= 20 and 2 or 1
for row, line in ipairs({
{ { "dozen", 1, "1-12" }, { "dozen", 2, "13-24" }, { "dozen", 3, "25-36" } },
{ { "column", 1, "Col 1" }, { "column", 2, "Col 2" }, { "column", 3, "Col 3" } },
{ { "even", "red", "Red", colors.red }, { "even", "even", "Even" },
{ "even", "low", "1-18" } },
{ { "even", "black", "Black" }, { "even", "odd", "Odd" },
{ "even", "high", "19-36" } },
}) do
for column, at in ipairs(line) do
spot(at[1], at[2], left + (column - 1) * 9, 9 + step * row, 8, 1, at[3], at[4])
end
end
scene:button("place", 2, height - 1, width - 2, 2, #bets == 0 and "Tap where it goes"
or ("Place " .. #bets .. (#bets == 1 and " bet, " or " bets, ") .. money(total)),
{ background = ui.theme.success, foreground = ui.inkOn(ui.theme.success),
disabled = #bets == 0 })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 1 })
if action == "back" or action == "__terminate" then return nil end
if action == "place" then
casino.last = stake.value
return bets
end
local chip = action and action:match("^chip:(%d+)$")
if chip then
stake.value, stake.cursor = chip, #chip
end
local tapped = spots[tonumber(action and action:match("^spot:(%d+)$") or "")]
if tapped and tapped.on then
for index = #bets, 1, -1 do
if bets[index].kind == tapped.kind and bets[index].pick == tapped.pick then
table.remove(bets, index)
end
end
elseif tapped and each <= 0 then
ui.message(target, "warning", "How much?", "Type what each bet is worth", 1.2)
elseif tapped and #bets >= 8 then
ui.message(target, "warning", "Eight bets is the most", nil, 1.2)
elseif tapped then
bets[#bets + 1] = { kind = tapped.kind, pick = tapped.pick, amount = each }
end
end
end


function casino.slip(game, wallet, closes)
if game == "roulette" then return casino.board(wallet, closes) end
if game == "heads_tails" then
local amount, values = casino.stake("Heads or tails?", wallet, { { id = "pick",
label = "The coin lands on", kind = "choice", value = "heads", options = {
{ id = "heads", label = "Heads" }, { id = "tails", label = "Tails" } } } })
return amount and { { kind = "pick", pick = values.pick, amount = amount } } or nil
end
local amount = casino.stake(game == "poker" and "Your ante" or "Your bet", wallet)
return amount and { { kind = "hand", amount = amount } } or nil
end



function casino.outcomeCard(y, result, view, last)
local payout = result and result.payout or 0
local pushed = result and result.pushed or 0
local colour = payout > 0 and ui.theme.success or pushed > 0 and ui.theme.warning
or ui.theme.danger
ui.center(target, y, payout > 0 and "You won" or pushed > 0 and "A tie, back comes"
or "Not this time", ui.theme.ink)
y = ui.centerBig(target, y + 2, payout > 0 and money(payout) or pushed > 0
and money(pushed) or "Lost", colour, nil, 2) + 1
local game, outcome = (last or view).game, (last or view).outcome
local said
if game == "roulette" and type(outcome) == "number" then
said = "The ball: " .. outcome .. (outcome == 0 and ", zero"
or (casino.RED[outcome] and ", red" or ", black"))
elseif game == "heads_tails" and outcome then
said = "The coin: " .. outcome
elseif game == "blackjack" then
local total = last and last.dealer_total or (view.dealer and view.dealer.total)
said = total and ("Dealer: " .. total .. (total > 21 and ", bust" or "")) or nil
elseif game == "poker" then
local hand = last and last.dealer_hand or (view.dealer and view.dealer.hand_name)
said = hand and ("Dealer: " .. hand) or nil
end
if said then ui.center(target, y, said, ui.theme.muted) end
if payout > 0 then ui.center(target, y + 1, "Held for a day", ui.theme.muted) end
return y + 3
end





function casino.trivia(view, me, scene, remaining)
local width, height = target.getSize()
local q = view.question or { text = "", choices = {} }
ui.text(target, 2, 5, ui.truncate((q.topic or "Trivia") .. (q.number
and (", no. " .. q.number) or ""), width - 7), ui.theme.muted)
if remaining and view.phase == "betting" then
local left = math.ceil(remaining / 1000) .. "s"
ui.text(target, width - #left, 5, left,
remaining < 5000 and ui.theme.danger or ui.theme.warning)
end
local lines = ui.wrap(q.text or "", width - 2)
for index = 1, math.min(#lines, 4) do
ui.text(target, 2, 5 + index, lines[index], ui.theme.ink)
end
local run, result = me.run, view.phase == "result" and me.result or nil
local bottom = run and height - 2 or height
local y = 7 + math.min(#lines, 4)
local step = bottom - y >= 9 and 2 or 1
local picked = me.bets and me.bets[1] and me.bets[1].pick
for index = 1, 4 do
local look = casino.ANSWERS[index]
local back, ink = look[2], ui.inkOn(look[2])
if q.answer and q.answer ~= index then back, ink = ui.theme.panel, ui.theme.muted end
ui.fill(target, 2, y, width - 2, 1, back)
ui.text(target, 3, y, ui.truncate(look[1] .. "  " .. (q.choices[index] or ""),
width - 6), ink, back)
if picked == index then ui.text(target, width - 2, y, "\7", ink, back) end
if view.phase == "betting" then
scene:hotspot("answer:" .. index, 2, y, width - 2, step)
end
y = y + step
end
local said, colour
if result and result.ended == "top" then
said, colour = "The top streak! " .. money(result.payout) .. " paid", ui.theme.success
elseif result and result.said == "right" then
said, colour = "Right! Your pot is " .. money(result.pot or 0), ui.theme.success
elseif result and result.said == "wrong" then
said, colour = "Wrong. The pot is gone.", ui.theme.danger
elseif run then
said, colour = run.streak .. " right. The next one makes it "
.. money(run.next_pot), ui.theme.ink
else
said, colour = view.phase == "betting" and "Tap an answer to play. 1.5x if it is"
.. " right, all or nothing." or "You are watching this one", ui.theme.muted
end
ui.wrappedText(target, 2, math.min(y + (step == 2 and 0 or 1), bottom - 1), said,
width - 2, 2, colour)
if run then
local waiting = picked and (view.phase == "playing" or view.phase == "settling")
scene:button("takeit", 2, height - 1, width - 2, 2, "Take " .. money(run.pot),
{ background = ui.theme.success, foreground = ui.inkOn(ui.theme.success),
disabled = waiting })
end
end


function casino.answer(code, me, pick, wallet)
local bet = { kind = "answer", pick = pick }
if not me.run then
bet.amount = casino.stake("Answer " .. casino.ANSWERS[pick][1], wallet)
if not bet.amount then return nil end
end
local placed, err = casino.ask(code, "TABLE_BET", { bets = { bet } })
if not placed then ui.message(target, "error", "Not now", err, 1.6) end
return placed
end



function casino.sit(code, status)
local view, me = status.table, status.me

local polledAt, ticks, counts, fresh, reel, roll = util.nowMs(), 0, {}, {}, 0, 0
local function litFrom(key, cards)
local count = #(cards or {})
if count > (counts[key] or 0) then fresh[key] = { from = (counts[key] or 0) + 1,
at = util.nowMs() } end
counts[key] = count
local mark = fresh[key]
return mark and util.nowMs() - mark.at < 500 and mark.from or nil
end
while running and sessionToken do
if ticks >= 3 then
ticks = 0
local seen, err, errCode = casino.ask(code, "TABLE_STATUS")
if seen then
if seen.table.round ~= view.round then counts, fresh = {}, {} end
status, view, me = seen, seen.table, seen.me
elseif errCode == "TABLE_NOT_FOUND" or errCode == "NOT_JOINED" then
ui.message(target, "warning", "Not at the table", err, 1.4)
return
end
polledAt = util.nowMs()
end
local elapsed = util.nowMs() - polledAt
local function left(field)
return view[field] and math.max(0, view[field] - elapsed) or nil
end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, view.name or "CCG Casino", tostring(view.code) .. ", seat "
.. tostring(me and me.seat or "-"), util.formatClock())
local scene = ui.scene(target)
scene:action("leave", "Leave", { background = ui.theme.panel,
foreground = ui.theme.danger })
local phase = view.phase
me = me or {}
if phase ~= "wheel" and view.game == "trivia" and view.question then
casino.trivia(view, me, scene, left("left_ms"))
elseif phase == "wheel" then
local games = casino.GAMES
local target_
for index, game in ipairs(games) do
if game == view.wheel_target then target_ = index - 1 end
end
local total, remaining = view.phase_ms, left("left_ms")
if total and remaining and target_ then
local spins = total >= 4000 and 3 or 1
local goal = spins * #games + target_
reel = goal * casino.ease(1 - remaining / total)
else
reel = reel + 0.06
end

local middle = math.floor(height / 2) + 1
local at = math.floor(reel)
for offset = -1, 1 do
local game = games[(at + offset) % #games + 1]
if offset == 0 then
casino.band(middle - 1, game, "Next game")
else
ui.center(target, middle + (offset < 0 and -3 or 4),
casino.NAMES[game], ui.theme.muted)
end
end
ui.center(target, height - 1, view.controlled and "The dealer is choosing"
or "The wheel is turning", ui.theme.muted)
elseif phase == "betting" then
local remaining = left("left_ms")
casino.band(5, view.game, "Bets are open", remaining
and math.ceil(remaining / 1000) .. "s" or nil)
casino.clock(10, remaining, view.phase_ms)
if (me.total or 0) > 0 then
ui.text(target, 2, 12, "Your bets", ui.theme.muted)
local total = money(me.total)
ui.text(target, width - #total, 12, total, ui.theme.success)
for index, bet in ipairs(me.bets or {}) do
local y, worth = 12 + index, money(bet.amount)
if y > height - 3 then break end
ui.text(target, 2, y, casino.betWords(bet), ui.theme.ink)
ui.text(target, width - #worth, y, worth, ui.theme.ink)
end
else
ui.wrappedText(target, 2, 12, (remaining and "Bet to play this round."
or "Bet to play. The dealer deals when ready.")
.. (view.game == "roulette" and " Up to eight at once." or ""),
width - 2, 3, ui.theme.muted)
end
scene:button("bet", 2, height - 1, width - 2, 2,
(me.total or 0) > 0 and "Change it" or "Bet",
{ background = ui.theme.success, foreground = ui.inkOn(ui.theme.success) })
elseif phase == "playing" and (view.game == "roulette" or view.game == "heads_tails") then
local progress = view.step_ms and left("step_left_ms")
and (1 - left("step_left_ms") / view.step_ms) or 1
local cx, turn = width / 2 + 0.5, casino.ease(progress) * 14
if view.game == "roulette" then
roll = roll + (1 - casino.ease(progress)) * 1.4 + 0.02
local number = casino.WHEEL[math.floor(roll) % 37 + 1]
local color = number == 0 and colors.green or casino.RED[number] and colors.red
or ui.theme.panel
ui.disc(target, cx, 8.5, 6, 4, color, ui.theme.muted)
ui.centerBig(target, 8, number, colors.white, color, 1)
else
local heads = math.floor(turn) % 2 == 0
local color = heads and colors.yellow or colors.orange
local wide = math.max(0.6, 6 * math.abs(math.cos(turn * math.pi)))
ui.disc(target, cx, 8.5, wide, 4, color, colors.brown)
if wide > 4 then
ui.centerBig(target, 8, heads and "H" or "T", colors.black, color, 1)
end
end
ui.center(target, 14, "No more bets", ui.theme.muted)
for index, bet in ipairs(me.bets or {}) do
local y, worth = 15 + index, money(bet.amount)
if y > height then break end
ui.text(target, 2, y, casino.betWords(bet), ui.theme.ink)
ui.text(target, width - #worth, y, worth, ui.theme.ink)
end
elseif phase == "playing" then
local dealer = view.dealer or { cards = {} }
local mine
for _, player in ipairs(view.players or {}) do if player.me then mine = player end end
ui.text(target, 2, 5, "Dealer", ui.theme.muted)
if dealer.total then ui.text(target, 9, 5, tostring(dealer.total), ui.theme.ink) end
local y = 11
if view.game == "poker" then
casino.hand(2, 6, dealer.cards or {}, true, 8, litFrom("dealer", dealer.cards))
local board = {}
for index = 1, 5 do board[index] = (view.board and view.board.cards[index]) or 0 end
casino.hand(11, 6, board, true, width - 11, litFrom("board", view.board
and view.board.cards))
y = 9
else
casino.hand(2, 6, dealer.cards or {}, false, width - 2,
litFrom("dealer", dealer.cards))
end
local cards = mine and mine.cards or {}
local words = mine and mine.hand_total and tostring(mine.hand_total)
or me.hand_name or ""
if me.status and me.status ~= "playing" then
words = words .. (words ~= "" and ", " or "") .. me.status
end
ui.text(target, 2, y, "You", ui.theme.muted)
ui.text(target, 6, y, ui.truncate(words, width - 10), ui.theme.ink)
casino.hand(2, y + 1, cards, false, width - 2, litFrom("me", cards))
local options = me.options or {}
if #options > 0 then
local each = math.floor((width - 1 - #options) / #options)
for index, option in ipairs(options) do
local colour = (option == "hit" or option == "raise") and ui.theme.success
or option == "fold" and ui.theme.danger or ui.theme.accent
local x = 2 + (index - 1) * (each + 1)
scene:button("act:" .. option, x, height - 1,
index == #options and width - x or each, 2,
(option:gsub("^%l", string.upper)), { background = colour,
foreground = ui.inkOn(colour) })
end
local remaining = left("step_left_ms")
if remaining then
local seconds = math.ceil(remaining / 1000) .. "s"
ui.text(target, width - #seconds, y, seconds, ui.theme.warning)
end
else
ui.center(target, height - 1, (me.total or 0) == 0 and "You are watching this one"
or view.step == "dealer" and "The dealer plays" or "Waiting for the table",
ui.theme.muted)
end
elseif phase == "settling" then
ui.empty(target, 5, height - 1, "Paying out")
elseif phase == "result" then
local y = 6
if (me.total or 0) > 0 or me.result then
y = casino.outcomeCard(5, me.result, view)
else
ui.center(target, y, "You sat this one out", ui.theme.ink)
y = y + 2
end
local winners = {}
for _, winner in ipairs(view.winners or {}) do winners[#winners + 1] = winner.name end
ui.wrappedText(target, 2, y, #winners > 0 and (table.concat(winners, ", ")
.. " won") or "The house won this round", width - 2, 3, ui.theme.muted)
local remaining = left("left_ms")
ui.center(target, height - 2, remaining and ("Next game in "
.. math.ceil(remaining / 1000) .. "s") or "Next game soon", ui.theme.muted)
casino.clock(height - 1, remaining, view.phase_ms)
end

if status.last and phase == "betting" and (me.total or 0) == 0
and status.last.game ~= "trivia" then
local result = status.last.result or {}
local said = (result.payout or 0) > 0 and ("Last round you won " .. money(result.payout))
or (result.pushed or 0) > 0 and "Last round was a tie" or "Last round was lost"
ui.text(target, 2, height - 3, ui.truncate(said, width - 2),
(result.payout or 0) > 0 and ui.theme.success or ui.theme.muted)
end
local action = scene:wait({ tickRate = 0.15 })
if action == "__tick" then ticks = ticks + 1 end
if action == "__terminate" then
casino.ask(code, "TABLE_LEAVE")
running = false
return
elseif action == "leave" then
local done, err = casino.ask(code, "TABLE_LEAVE")
if done then return end
ui.message(target, "warning", "Not yet", err, 1.4)
elseif action == "bet" then
local remaining = left("left_ms")
local bets = casino.slip(view.game, status.wallet,
remaining and util.nowMs() + remaining)
if bets then
local placed, err = casino.ask(code, "TABLE_BET", { bets = bets })
if placed then
status, view, me = placed, placed.table, placed.me
ui.message(target, "success", "Bet placed", money(me.total or 0), 0.8)
else
ui.message(target, "error", "Not placed", err, 1.6)
end
polledAt = util.nowMs()
end
elseif action and action:match("^answer:") then
local placed = casino.answer(code, me, tonumber(action:sub(8)), status.wallet)
if placed then status, view, me = placed, placed.table, placed.me end
polledAt = util.nowMs()
elseif action == "takeit" then
local done, err = casino.ask(code, "TABLE_CASHOUT")
if done then
status, view, me = done, done.table, done.me
local taken = me.taken or {}
ui.message(target, "success", "Taken", (taken.payout or 0) > 0
and (money(taken.payout) .. ", held for a day") or "Your stake is back", 1.4)
else
ui.message(target, "warning", "Not yet", err, 1.4)
end
polledAt = util.nowMs()
elseif action and action:match("^act:") then
local done, err = casino.ask(code, "TABLE_ACT", { action = action:sub(5) })
if done then
status, view, me = done, done.table, done.me
polledAt = util.nowMs()
else
ui.message(target, "error", "Not now", err, 1.2)
end
end
end
end

function casino.play()
local code, joined
ui.form(target, { title = "Sit at a table", hint = "Everything you need, once",
submit = "Sit down", fields = {
{ id = "code", label = "The code on its screen", kind = "code", maxLength = 12 },
{ id = "name", label = "Your name there", maxLength = 14, minLength = 2,
value = ui.truncate(account.name, 14) },
{ id = "pin", label = "Your PIN", kind = "integer", mask = true, minLength = 4,
maxLength = 4 },
}, check = function(values)
local unlocked, unlockError = request("BET_UNLOCK", { pin = values.pin }, true)
if not unlocked then return unlockError or "The Bank is not answering", "pin" end
betAccessToken = unlocked.bet_token
if (unlocked.wallet.available or 0) <= 0 then
ui.message(target, "warning", "Your Bet Wallet is empty",
"Put money in it in Foxy, under Bank", 2)
end
code = string.upper(values.code)
local err
joined, err = casino.ask(code, "TABLE_JOIN", { display_name = values.name })
if not joined then return err or "That table is not answering", "code" end
end })
if not joined then return end
casino.sit(code, joined)
end





function casino.ownerAsk(action, payload)
return betRequest(action, payload or {}, true)
end


function casino.pick(title, items, empty, action)
local tapped = listPage({ title = title, hint = #items .. " to choose from", items = items,
pitch = 2, action = action, empty = { "Nothing here yet", empty },
draw = function(scene, item, index, y, room)
ui.text(target, 2, y, "\7", ui.theme.accent)
ui.text(target, 4, y, ui.truncate(item.label, room - 4), ui.theme.ink)
scene:hotspot("pick:" .. index, 2, y, room - 2, 1)
end }, { offset = 0 })
if action and tapped == action[1] then return { id = action[1] } end
return items[tonumber(tapped and tapped:match("^pick:(%d+)$")) or 0]
end



function casino.sent(sent, sendError, field, name)
if not sent then
ui.message(target, "error", "Not playing", sendError, 1.6)
elseif not (sent.table and sent.table.music and sent.table.music[field]) then
ui.message(target, "error", "Update the CCG Server",
"It needs FoxyOS 17 to play this", 2.2)
else
ui.message(target, "success", "Playing", name, 1)
return true
end
end





function casino.cloudMusic(consoleId)
local listed, err = request("CLOUD_FILES", {}, true)
if not listed then
ui.message(target, "error", "FoxyCloud", err, 1.6)
return
end
local songs = {}
for _, file in ipairs(listed.files or {}) do
if file.kind == "midi" then songs[#songs + 1] = { id = file.file_id, label = file.name } end
end
local song = casino.pick("FoxyCloud", songs, "No MIDI files in your FoxyCloud. Add them"
.. " in the FoxyCloud app.")
if not song then return end
local plan, planError = request("CLOUD_GET", { file_id = song.id, hold = true }, true)
if not plan then
ui.message(target, "error", "Not playing", planError, 1.6)
return
end
casino.sent(casino.ownerAsk("CASINO_CONTROL", { console_id = consoleId, op = "music",
action = "cloud", name = song.label, cloud = { ticket = plan.ticket,
chunks = plan.chunks, hosts = plan.hosts } }), "cloud", song.label)
end




function casino.streamMusic(consoleId, kind)
local music = net.musicApi and net.musicApi(config, function() return sessionToken end,
offline, function()
local where = request("MUSIC_WHERE", {}, true)
return where and where.computer_id or nil
end, desk.musicServer)
if not music then return end
local items, listed, err = {}, nil, nil
if kind == "radio" then
listed, err = music.ask("MUSIC_RADIOS")
for _, radio in ipairs(listed and listed.radios or {}) do
items[#items + 1] = { id = radio.radio_id, label = radio.name }
end
else
listed, err = music.ask("MUSIC_LIBRARY", { per_page = 50 })
for _, track in ipairs(listed and listed.tracks or {}) do
items[#items + 1] = { id = track.track_id, label = track.title .. " - " .. track.artist }
end
end
if not listed then
ui.message(target, "error", "Music Server", err, 1.6)
return
end
local picked = casino.pick(kind == "radio" and "Radios" or "Songs", items, kind == "radio"
and "No radios on the Music Server yet." or "No songs in the Music Library yet.")
if not picked then return end
local grant, grantError = music.ask("MUSIC_GRANT", { kind = kind, id = picked.id,
casino_id = consoleId })
if not grant then
ui.message(target, "error", "Not playing", grantError, 2)
return
end
casino.sent(casino.ownerAsk("CASINO_CONTROL", { console_id = consoleId, op = "music",
action = "stream", grant = grant.grant, kind = grant.kind, name = grant.label }),
"stream", grant.label)
end



function casino.musicPage(consoleId)
local state = { offset = 0 }
while running and sessionToken do
local seen = casino.ownerAsk("CASINO_VIEW", { console_id = consoleId })
if not seen then return end
local view = seen.table
local music, library, features = view.music or {}, view.library or {},
view.features or {}
local width, height = target.getSize()
local volume = music.volume or 5
ui.clear(target)
ui.header(target, "Music", view.name, util.formatClock())
local scene = ui.scene(target)
local problem = tostring(view.music_status or ""):match("^Cannot.*")
ui.box(target, 2, 5, width - 2, 3, ui.theme.panel, { slim = true })
ui.text(target, 4, 6, music.playing and "\14" or "\7", music.playing
and ui.theme.accent or ui.theme.muted, ui.theme.panel)
ui.text(target, 6, 6, ui.truncate(problem or music.playing and tostring(music.track)
or "Nothing playing", width - 8), problem and ui.theme.warning or music.playing
and ui.theme.ink or ui.theme.muted, ui.theme.panel)
local each = math.floor((width - 11) / 3)
for index, key in ipairs({ { "stop", "Stop" }, { "next", "\16\16" }, { "down", "-" },
{ "up", "+" } }) do
local x = index == 1 and 2 or 9 + (index - 2) * (each + 1)
scene:button(key[1], x, 9, index == 1 and 6 or index == 4 and width - x
or each, 2, key[2], { flash = false,
background = ui.theme.panel, disabled = index < 3 and not music.playing
or key[1] == "next" and music.mode == "dfpwm" })
end
ui.text(target, 2, 12, "Volume", ui.theme.muted)
ui.progress(target, 9, 12, width - 9, volume, 10, ui.theme.accent, ui.theme.panel)
local rows = {
{ id = features.dfpwm and "songs" or nil, title = "A song", mark = colors.pink,
right = not features.dfpwm and "Update it" or nil },
{ id = features.dfpwm and "radios" or nil, title = "A radio, live",
mark = colors.pink, right = not features.dfpwm and "Update it" or nil },
{ id = features.cloud_midi and "cloud" or nil, title = "From FoxyCloud",
mark = colors.lightBlue, right = not features.cloud_midi and "Update it" or nil },
}
for index, name in ipairs(library) do
local on = name == music.track and music.playing
rows[#rows + 1] = { id = "play:" .. index, title = name, right = on and "\14" or nil,
ink = on and ui.theme.accent or nil, mark = ui.theme.muted }
end
scene:rows(rows, { top = 14, bottom = height, state = state, slim = true })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 2 })
if action == "back" or action == "__terminate" then return end
local payload = { console_id = consoleId, op = "music" }
local index = tonumber(action and action:match("^play:(%d+)$"))
if action == "cloud" then casino.cloudMusic(consoleId)
elseif action == "songs" then casino.streamMusic(consoleId, "track")
elseif action == "radios" then casino.streamMusic(consoleId, "radio")
elseif index then payload.action, payload.track = "play", library[index]
elseif action == "stop" or action == "next" then payload.action = action
elseif action == "down" or action == "up" then
payload.action = "volume"
payload.volume = volume + (action == "up" and 1 or -1)
end
if payload.action then casino.ownerAsk("CASINO_CONTROL", payload) end
end
end


function casino.control(consoleId)
local data, ticks, state = nil, 2, { offset = 0 }
while running and sessionToken do
if ticks >= 2 then
ticks = 0
local seen, err = casino.ownerAsk("CASINO_VIEW", { console_id = consoleId })
if not seen then
ui.message(target, "error", "CCG Casino", err, 1.4)
return
end
data = seen
end
local view, mine = data.table, data.you_control
local width, height = target.getSize()
ui.clear(target)
ui.header(target, view.name, "Code " .. tostring(view.code) .. ", " .. #(view.players
or {}) .. " playing", util.formatClock())
local phaseWords = { wheel = "Choosing the game", betting = "Bets are open",
playing = "Playing", settling = "Paying out", result = "The result" }
casino.band(5, view.game, phaseWords[view.phase or ""] or "")
local rows, choosing = {}, mine and view.phase == "wheel"
if mine and not choosing then
rows[1] = { id = view.next_label and "next" or nil, title = view.next_label
or "Dealing", strong = view.next_label ~= nil, mark = ui.theme.success }
end
rows[#rows + 1] = { id = "auto", title = "Auto", on = view.auto == true }
rows[#rows + 1] = { id = mine and "release" or "take", title = "Be the dealer",
on = mine == true }
if not mine and view.controlled then
rows[#rows + 1] = { title = tostring(view.controller_name), right = "Dealer",
mark = ui.theme.warning }
end
for _, game in ipairs(casino.GAMES) do
rows[#rows + 1] = { id = "game:" .. game, title = casino.SHORT[game],
mark = casino.COLORS[game], right = not choosing and view.game == game
and "On now" or nil,
rightInk = view.game == game and not choosing and ui.theme.success or nil }
end
rows[#rows + 1] = { id = "music", title = "Music" }
rows[#rows + 1] = { id = "trivia", title = "Trivia questions" }
rows[#rows + 1] = { id = "rename", title = "Name it" }
local scene = ui.scene(target)
scene:rows(rows, { top = 10, bottom = height, state = state, slim = true })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 0.35 })
if action == "__tick" then ticks = ticks + 1 end
if action == "back" or action == "__terminate" then
if mine then casino.ownerAsk("CASINO_CONTROL", { console_id = consoleId, op = "release" }) end
return
end
local payload = { console_id = consoleId }
if action == "auto" then payload.op, payload.on = "auto", not view.auto
elseif action == "take" or action == "release" or action == "next" then payload.op = action
elseif action == "music" then casino.musicPage(consoleId)
elseif action == "trivia" then casino.triviaPage(consoleId)
elseif action == "rename" then
local name = ui.input(target, "Name this table", { initial = view.name,
maxLength = 16, minLength = 2, allowSpace = true })
if name then payload.op, payload.name = "rename", name end
elseif action and action:match("^game:") then
payload.op, payload.game = "game", action:sub(6)
end
if payload.op then
local done, err = casino.ownerAsk("CASINO_CONTROL", payload)
if done then data = done
else ui.message(target, "warning", "Not now", err, 1.2) end
end
end
end



function casino.triviaPage(consoleId)
while running and sessionToken do
local seen, err = casino.ownerAsk("CASINO_VIEW", { console_id = consoleId })
if not seen then
ui.message(target, "error", "CCG Casino", err, 1.4)
return
end
local view = seen.table
if not view.trivia_topics then
ui.message(target, "error", "Update the CCG Server", "It needs FoxyOS 18.1"
.. " for Trivia", 2)
return
end
local trivia = view.trivia or {}
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Trivia", view.name, util.formatClock())
local scene = ui.scene(target)
scene:rows({
{ id = "mode", title = "Trivia Mode", detail = "Nothing but questions",
on = trivia.mode == true, mark = colors.cyan },
{ id = "topic", title = "Asks about", detail = trivia.topic_name or "Every topic" },
{ id = "ours", title = "Our questions", detail = "Your company's own" },
}, { bottom = 13, state = { offset = 0 } })
ui.wrappedText(target, 2, 15, "All or nothing: right makes a player's pot 1.5x,"
.. " wrong loses it.", width - 2, 3, ui.theme.muted)
ui.text(target, 2, height - 1, ui.truncate(tostring(view.trivia_status), width - 2),
ui.theme.muted)
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 3 })
if action == "back" or action == "__terminate" then return end
local payload = { console_id = consoleId, op = "trivia" }
if action == "mode" then
payload.mode = not trivia.mode
elseif action == "topic" then
local items = {}
for _, topic in ipairs(view.trivia_topics) do
items[#items + 1] = { id = topic.id, label = topic.name }
end
local picked = casino.pick("Asks about", items, "")
payload.topic = picked and picked.id
elseif action == "ours" then
casino.questions(view.company_id)
end
if payload.mode ~= nil or payload.topic then
local done, doneError = casino.ownerAsk("CASINO_CONTROL", payload)
if not done then ui.message(target, "warning", "Not now", doneError, 1.4) end
end
end
end



function casino.questions(companyId)
while running and sessionToken do
local list, err = casino.ownerAsk("TRIVIA_QUESTIONS", { company_id = companyId })
if not list then
ui.message(target, "error", "Our questions", err, 1.4)
return
end
local items = {}
for _, question in ipairs(list.questions) do
items[#items + 1] = { id = question.id, label = question.text, question = question }
end
local picked = casino.pick("Our questions", items, "Yours are asked at every table"
.. " your company owns.", { "new", "+ New" })
if not picked then return end
if picked.id == "new" then
casino.editQuestion(companyId, nil)
else
local q = picked.question
local width, height = target.getSize()
ui.clear(target)
ui.header(target, q.topic, "A question of yours", util.formatClock())
local y = 6 + ui.wrappedText(target, 2, 5, q.text, width - 2, 6, ui.theme.ink)
for index, choice in ipairs(q.choices) do
ui.text(target, 2, y, index == 1 and "\7" or "\215", index == 1
and ui.theme.success or ui.theme.danger)
ui.text(target, 4, y, ui.truncate(choice, width - 5), index == 1
and ui.theme.ink or ui.theme.muted)
y = y + 1
end
local scene = ui.scene(target)
scene:action("edit", "Change")
scene:button("delete", 2, height - 1, width - 2, 2, "Delete it",
{ background = ui.theme.background, foreground = ui.theme.danger })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait()
if action == "edit" then
casino.editQuestion(companyId, q)
elseif action == "delete" then
local gone, goneError = casino.ownerAsk("TRIVIA_DELETE", { company_id = companyId,
id = q.id })
if not gone then ui.message(target, "error", "Not deleted", goneError, 1.4) end
end
end
end
end

function casino.editQuestion(companyId, q)
local choices = q and q.choices or {}
local filled = ui.form(target, { title = q and "Edit question" or "New question",
submit = "Save", fields = {
{ id = "text", label = "The question", value = q and q.text, maxLength = 150,
minLength = 3 },
{ id = "right", label = "The right answer", value = choices[1], maxLength = 40 },
{ id = "wrong1", label = "A wrong one", value = choices[2], maxLength = 40 },
{ id = "wrong2", label = "Another wrong one", value = choices[3], maxLength = 40 },
{ id = "wrong3", label = "One more wrong one", value = choices[4], maxLength = 40 },
{ id = "topic", label = "Topic", value = q and q.topic or casino.lastTopic
or "Our questions", maxLength = 16 },
} })
if not filled then return end
local topic, text = filled.topic, filled.text
local answers = { filled.right, filled.wrong1, filled.wrong2, filled.wrong3 }
local saved, err = casino.ownerAsk("TRIVIA_SAVE", { company_id = companyId,
id = q and q.id, topic = topic, text = text, answers = answers })
if saved then
casino.lastTopic = topic
ui.message(target, "success", "Saved", #saved.questions .. " of your own", 1)
else
ui.message(target, "error", "Not saved", err, 1.8)
end
end





function casino.companyMoney(companyId)
while running and sessionToken do
local finances = request("CASINO_FINANCES", {}, true)
local row
for _, entry in ipairs(finances and finances.casinos or {}) do
if entry.company_id == companyId then row = entry end
end
if not row then return end
local width, height = target.getSize()
local inDebt = row.balance < 0
ui.clear(target)
ui.header(target, row.name, inDebt and "On loan" or "Casino money", util.formatClock())
local y = 5
ui.big(target, 2, y, money(row.balance), inDebt and ui.theme.danger or ui.theme.success)
y = y + 3
if inDebt then
ui.wrappedText(target, 2, y, "What it earns pays the loan back first.",
width - 2, 2, ui.theme.muted)
y = y + 3
end
for _, line in ipairs({
{ "Free to take out", money(row.free) }, { "Players lost", money(row.earned) },
{ "Paid out", money(row.paid) }, { "Borrowed, ever", money(row.borrowed) },
{ "Rounds", tostring(row.rounds) } }) do
ui.text(target, 2, y, line[1], ui.theme.muted)
ui.text(target, width - #line[2], y, line[2], ui.theme.ink)
y = y + 1
end
local scene = ui.scene(target)
local half = math.floor((width - 3) / 2)
scene:button("out", 2, height - 1, half, 2, "Take out", { background = ui.theme.success,
foreground = ui.inkOn(ui.theme.success), disabled = (row.free or 0) <= 0 })
scene:button("in", 3 + half, height - 1, width - 3 - half, 2, "Put in",
{ background = ui.theme.panel })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait()
if action == "back" or action == "__terminate" then return end
if action == "out" or action == "in" then
local out = action == "out"
local moved
ui.form(target, { title = out and "Take out" or "Put in",
hint = out and ("Up to " .. money(row.free))
or ("You have " .. money(account.balance)),
submit = out and "Take it" or "Put it in", fields = {
{ id = "amount", label = "How much?", kind = "number", maxLength = 10 },
{ id = "pin", label = "Your PIN", kind = "integer", mask = true,
minLength = 4, maxLength = 4 },
}, check = function(values)
local amount = tonumber(values.amount) or 0
if amount <= 0 then return "More than nothing", "amount" end
local done, err = request(out and "CASINO_CASHOUT" or "CASINO_DEPOSIT",
{ company_id = companyId, amount = amount, pin = values.pin }, true)
if not done then return err or "The Bank is not answering" end
moved = amount
end })
if moved then
ui.message(target, "success", out and "Taken out" or "Put in", money(moved), 1)
refreshSummary(true)
end
end
end
end

function casino.moneyPage()
local state = { offset = 0 }
while running and sessionToken do
local finances, err = request("CASINO_FINANCES", {}, true)
local tapped = listPage({ title = "Casino money", hint = finances and ("Owed "
.. money(finances.owed) .. " of " .. money(finances.credit)) or "Offline",
items = finances and finances.casinos or {}, empty = { finances
and "No casino money yet" or "Offline", finances and "A CCG Casino one of your"
.. " companies owns keeps its money here." or err },
draw = function(scene, row, _, y, room)
local inDebt = row.balance < 0
scene:row("company:" .. row.company_id, 2, y, room - 2, { avatar = row.name,
title = row.name, detail = row.tables .. " tables, " .. row.rounds
.. " rounds", right = money(row.balance),
rightInk = inDebt and ui.theme.danger or ui.theme.success })
end }, state)
local companyId = tapped and tapped:match("^company:(.+)$")
if not companyId then return end
casino.companyMoney(companyId)
end
end


function casino.minePage(spec)
local state = { offset = 0 }
while running and sessionToken do
local listed, err = casino.ownerAsk("CASINO_LIST")
local tables = listed and listed.casinos or {}
local width = target.getSize()
local bottom = ui.contentBottom(target)
ui.clear(target)
ui.header(target, "My Casino", listed and (#tables .. (#tables == 1 and " table"
or " tables")) or "Offline", util.formatClock())
local scene = ui.scene(target)
scene:action("money", "Money", { background = ui.theme.success,
foreground = ui.inkOn(ui.theme.success) })
scene:list({ items = tables, top = 5, bottom = bottom, pitch = 3, gap = 1,
state = state, draw = function(entry, _, y, room)
scene:row("open:" .. entry.console_id, 2, y, room - 2, { title = entry.name,
detail = entry.online and ((entry.game_name or "Starting") .. ", "
.. entry.players .. " playing") or "Offline",
right = entry.online and (entry.controlled and "Dealt" or entry.auto
and "Auto" or "On") or "\16",
rightInk = entry.online and ui.theme.success or nil,
mark = entry.online and (casino.COLORS[entry.game] or ui.theme.accent)
or ui.theme.muted })
end })
if not listed or #tables == 0 then
ui.empty(target, 5, bottom, listed and "No casinos yet" or "Offline", listed
and "Put CCG Casino on a computer with a monitor, for a company you own."
or tostring(err or "The CCG Server is not answering."))
end
ui.tabBar(scene, target, spec.list, spec.active)
local action = scene:wait({ tickRate = 3 })
if action == "money" then
casino.moneyPage()
elseif action and action:match("^open:") then
casino.control(action:sub(6))
elseif not (action or "__"):match("^__") or action == "__terminate" then
return action
end
end
return "home"
end






local HOME_PROTOCOL = "PUMPE_CCG_HOME"
local HOME_NAMES = { snake = "Snake", meteors = "Meteors", simon = "Simon",
["2048"] = "2048" }
local HOME_ORDER = { "snake", "meteors", "simon", "2048" }
ccgApp = function(action)
device.ccg_scores = type(device.ccg_scores) == "table" and device.ccg_scores
or {}

device.ccg_names = type(device.ccg_names) == "table" and device.ccg_names or {}
local home



local function remember(state)
for _, game in ipairs(type(state.games) == "table" and state.games or {}) do
local best = tonumber(game.best) or 0
local id = tostring(game.id)
if not HOME_NAMES[id] and game.label and device.ccg_names[id] == nil then
device.ccg_names[id] = ui.truncate(tostring(game.label), 16)
saveDevice()
end
if best > (device.ccg_scores[id] or 0) then
device.ccg_scores[id] = best
saveDevice()
end
end
end




local function ask(homeAction, payload, timeout)
if not home then return nil, "Not paired", "NOT_PAIRED" end
payload = payload or {}
payload.token = home.token
local result, err, code = home.client:request(homeAction, payload, timeout or 3)
local state = result and (result.screen and result or result.state)
if state and state.screen then
home.state, home.misses = state, 0
remember(state)
elseif code == "NOT_PAIRED" or (not result and not code
and (home.misses or 0) >= 2) then
home = nil
ui.message(target, "warning", "CCG disconnected",
err or "Pair it again with its code", 1.6)
elseif not result and not code then
home.misses = (home.misses or 0) + 1
end
return result, err, code
end

local pairing = ui.field({ mode = "integer", maxLength = 6, placeholder = "123456" })
pairing.auto = true
local function pair()
if device.modem_on == false then
ui.message(target, "warning", "Modem is off", "Turn it on in Settings", 1.4)
return
end
local code = pairing.value
if #code < 6 then
ui.message(target, "warning", "Six digits", "They are on the CCG's screen", 1.4)
return
end
local client = net.client({ protocol = HOME_PROTOCOL,
hostname = "CCGHOME_" .. code })
if not client:discover() then
ui.message(target, "error", "No CCG found",
"Press Home mode on the CCG and check the code", 1.8)
return
end
local result, err = client:request("HOME_PAIR", { code = code,
name = account and account.name or "Player" }, 3)
if not result then
ui.message(target, "error", "Not paired", err or "The CCG did not answer",
1.6)
return
end
pairing.value, pairing.cursor = "", 0
home = { client = client, token = result.token, state = result.state }
remember(result.state)
ui.message(target, "success", "Paired", tostring(result.state.console), 1)
end


local KEYS = {}
if type(keys) == "table" then
KEYS[keys.up or -1], KEYS[keys.down or -2] = "key:up", "key:down"
KEYS[keys.left or -3], KEYS[keys.right or -4] = "key:left", "key:right"
KEYS[keys.space or -5], KEYS[keys.enter or -6] = "key:a", "key:a"
end



local function gameDetail(game)
while running and sessionToken and home do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, tostring(game.name), "By " .. tostring(game.author or "?"),
util.formatClock())
local y = 6 + ui.wrappedText(target, 2, 5, tostring(game.description or ""),
width - 2, height - 10, ui.theme.ink)
ui.text(target, 2, y, "Version " .. tostring(game.version) .. ", "
.. math.ceil((tonumber(game.size) or 0) / 1024) .. " KiB", ui.theme.muted)
local scene = ui.scene(target)
local ready = game.here and not game.update
if ready then
scene:button("remove", 2, height - 4, width - 2, 2, "Take it off the CCG",
{ background = ui.theme.background, foreground = ui.theme.danger })
end
scene:button(ready and "play" or "get", 2, height - 1, width - 2, 2,
ready and "Play" or game.here and "Update it" or "Get it",
{ background = ui.theme.success, foreground = ui.inkOn(ui.theme.success) })
scene:button("back", 1, height, 9, 1, "< Games",
{ background = ui.theme.background })
local pressed = scene:wait()
if pressed == "back" or pressed == "__terminate" then return end
if pressed == "get" then
ui.clear(target)
ui.header(target, tostring(game.name), "By " .. tostring(game.author or "?"))
ui.empty(target, 5, height, "The CCG is fetching it")
local done, err = ask("HOME_GET", { app_id = game.app_id }, 30)
if done then
game.here, game.update = true, false
ui.message(target, "success", "On the CCG", tostring(game.name), 1)
else
ui.message(target, "error", "Not fetched", err, 1.8)
end
elseif pressed == "play" then
ask("HOME_PLAY", { game = game.app_id })
return "played"
elseif pressed == "remove" and ui.confirm(target, "Remove it?",
tostring(game.name) .. " comes off the CCG. Its best score stays.",
"Remove", "Keep") then
local gone, err = ask("HOME_REMOVE", { app_id = game.app_id })
if gone then
game.here, game.update = false, false
return
end
ui.message(target, "error", "Not removed", err, 1.6)
end
end
end

local function gameBrowser()
local listed, err = ask("HOME_BROWSE", {}, 10)
if not listed then
if home then ui.message(target, "error", "No games", err, 1.8) end
return
end
local games, state = listed.games or {}, { offset = 0 }
while running and sessionToken and home do
local tapped = listPage({ title = "Game Browser", hint = #games .. " for the CCG",
items = games, empty = { "No games yet", "One is published from Dev Mode, in"
.. " Settings, as a game." }, draw = function(scene, game, index, y, room)
scene:row("game:" .. index, 2, y, room - 2, { title = tostring(game.name),
detail = tostring(game.description or ""), avatar = tostring(game.name),
right = game.update and "Update" or game.here and "\7" or "Get",
rightInk = ui.theme.accent })
end }, state)
local game = games[tonumber(tapped and tapped:match("^game:(%d+)$") or "")]
if not game or gameDetail(game) == "played" then return end
end
end

local function homePage(spec)
local shown = { offset = 0 }
while running and sessionToken do
local width = target.getSize()
local bottom = ui.contentBottom(target)
ui.clear(target)
local scene = ui.scene(target)
local state = home and home.state
if not state then
ui.header(target, "Home Mode", "Free, on your own CCG",
util.formatClock())
ui.text(target, 2, 5, "The code on the CCG", ui.theme.accent)
scene:field("code", pairing, 2, 7, width - 11, 1, true)
scene:button("pair", width - 7, 7, 7, 1, "Pair", { background = #pairing.value
== 6 and ui.theme.accent or ui.theme.panel, foreground = #pairing.value
== 6 and ui.theme.accentInk or nil })
ui.empty(target, 9, bottom, "Play at home", "Press Home mode on the CCG and"
.. " enter its PIN: it shows a code, and this Pocket is its controller.")
elseif state.screen == "menu" then
ui.header(target, tostring(state.console), "Pick a game", util.formatClock())
scene:action("leave", "Unpair", { background = ui.theme.panel,
foreground = ui.theme.danger })
local rows = {}
for index, game in ipairs(state.games or {}) do
rows[index] = { id = "play:" .. game.id, title = tostring(game.label),
detail = tostring(game.hint or ""), right = (game.best or 0) > 0
and tostring(game.best) or "\16", avatar = tostring(game.label) }
end
rows[#rows + 1] = { id = "browse", title = "More games", avatar = "More",
detail = "From the App Server" }
scene:rows(rows, { bottom = bottom, state = shown })
else
local over = state.screen == "over"
ui.header(target, tostring(state.label), "Best " .. (state.best or 0),
util.formatClock())
scene:action("menu", "Games", { background = ui.theme.panel,
foreground = ui.theme.ink })
ui.centerBig(target, 5, tostring(state.score or 0), over and state.record
and ui.theme.success or ui.theme.ink, nil, 1)
ui.center(target, 7, over and ((state.record and "New best! " or "Game over. ")
.. tostring(state.status or "")) or tostring(state.status or "Playing"),
over and ui.theme.warning or ui.theme.muted)

local pad = math.min(12, math.floor((width - 4) / 3))
local left = math.floor((width - pad * 3 - 2) / 2) + 1
local middle, right = left + pad + 1, left + pad * 2 + 2
local tall = bottom >= 17 and 3 or 2
local function key(id, x, row, label, main)
scene:button("key:" .. id, x, bottom - tall * 3 + row * tall, pad,
tall, label, { flash = false, background = main and ui.theme.accent
or ui.theme.panel, foreground = main and ui.theme.accentInk
or ui.theme.ink })
end
key("up", middle, 0, "\24")
key("left", left, 1, "\27")
key("a", middle, 1, over and "Again" or "A", true)
key("right", right, 1, "\26")
key("down", middle, 2, "\25")
end
ui.tabBar(scene, target, spec.list, spec.active)
local pressed = scene:wait({ tickRate = 0.5, keys = home and KEYS or nil })
if pressed == "home" or pressed == "__terminate"
or (pressed or ""):match("^tab:") then
return pressed
end
local game = (pressed or ""):match("^play:(.+)$")
local key = (pressed or ""):match("^key:(.+)$")
pairing.clock = pressed == "__tick" and (pairing.clock or 0) + 1 or 0
if pressed == "pair" or pressed == "submit:code" then
pair()
elseif pressed == "__tick" then
ask("HOME_STATE")
elseif game then
ask("HOME_PLAY", { game = game })
elseif key and home then
ask("HOME_INPUT", { key = key })
elseif pressed == "menu" then
ask("HOME_MENU")
elseif pressed == "browse" then
gameBrowser()
elseif pressed == "leave" then
ask("HOME_LEAVE")
home = nil
end
end
return "home"
end

local function betPage(spec)
while running and sessionToken do
local width = target.getSize()
local bottom = ui.contentBottom(target)
ui.clear(target)
ui.header(target, "Bet", "At a CCG Casino", util.formatClock())
local scene = ui.scene(target)
for index, game in ipairs(casino.GAMES) do
ui.fill(target, 2, 4 + index, 1, 1, casino.COLORS[game])
ui.text(target, 4, 4 + index, casino.NAMES[game], ui.theme.ink)
end
ui.wrappedText(target, 2, 11, "The table picks the game, and you stay from one"
.. " to the next. What you win is yours after a day.", width - 2,
bottom - 13, ui.theme.muted)
scene:button("join", 2, bottom - 1, width - 2, 2, "Sit at a table",
{ background = ui.theme.success, foreground = ui.inkOn(ui.theme.success) })
ui.tabBar(scene, target, spec.list, spec.active)
local pressed = scene:wait()
if pressed == "join" then
casino.play()
else
return pressed
end
end
return "home"
end

local function scoresPage(spec)
local scores = { offset = 0 }
while running and sessionToken do
ui.clear(target)
ui.header(target, "Scores", "Your best at home", util.formatClock())

local rows = {}
local function add(id, name)
local best = device.ccg_scores[id] or 0
rows[#rows + 1] = { title = name, right = best > 0 and tostring(best) or "-",
rightInk = best > 0 and ui.theme.accent or nil,
mark = best > 0 and ui.theme.accent or ui.theme.muted }
end
for _, id in ipairs(HOME_ORDER) do add(id, HOME_NAMES[id]) end
local fetched = {}
for id, name in pairs(device.ccg_names) do
if (device.ccg_scores[id] or 0) > 0 then fetched[#fetched + 1] = { name, id } end
end
table.sort(fetched, function(a, b) return a[1] < b[1] end)
for _, row in ipairs(fetched) do add(row[2], row[1]) end
local scene = ui.scene(target)
scene:rows(rows, { state = scores })
ui.tabBar(scene, target, spec.list, spec.active)
local pressed = scene:wait()
if pressed ~= "__scroll" then return pressed end
end
return "home"
end

ui.runTabs({
title = "CCG",
list = { { id = "home", label = "Home" }, { id = "bet", label = "Bet" },

{ id = "mine", label = "My Casino", short = "Casino" },
{ id = "scores", label = "Scores" } },
start = (action == "bet" or action == "scores" or action == "mine") and action
or "home",
pages = { home = homePage, bet = betPage, mine = casino.minePage,
scores = scoresPage },
running = function() return running and sessionToken ~= nil end,
})

if home then pcall(ask, "HOME_LEAVE") end
end
end



local conversationScreen

local urgentCallScreen
local appUrgentCall
local inCall = false
local lastBannerId



local function showBanner(item)
local width = target.getSize()
local color = item.kind == "warning" and ui.theme.warning
or item.kind == "urgent" and ui.theme.danger
or item.kind == "money" and ui.theme.success
or ui.theme.accent
ui.fill(target, 1, 1, width, 3, color)


local title = item.app_name
and (ui.truncate(item.app_name, 10) .. "  " .. item.title)
or item.title
ui.text(target, 2, 1, ui.truncate(title, width - 2), colors.black, color)
ui.wrappedText(target, 2, 2, item.body, width - 2, 2, colors.black, color)
sleep(1.6)
end




local function showFullscreenAlert(item)
local shown = 0



local asking = item.security_order


local lookup = item.security_lookup
local question = asking or lookup
while running and shown < (question and 120 or 8) do
local width, height = target.getSize()
ui.fill(target, 1, 1, width, height, ui.theme.accentDark)
ui.center(target, 3, ui.truncate(
tostring(item.app_name or "Notification"):upper(), width - 2),
colors.white, ui.theme.accentDark)
ui.wrappedText(target, 2, 5, item.title, width - 2, 2,
colors.white, ui.theme.accentDark)



ui.wrappedText(target, 2, 8, item.body, width - 2,
height - (question and 14 or 11), colors.white, ui.theme.accentDark)
local scene = ui.scene(target)
if question then
local half = math.floor((width - 3) / 2)
scene:button("mine", 2, height - 5, half, 2, "It's me",
{ background = ui.theme.success, foreground = colors.black })
scene:button("notme", 3 + half, height - 5, width - 3 - half, 2,
"Not me", { background = ui.theme.danger })
end
scene:button("ok", 2, height - 2, width - 2, 2,
asking and "Later, in Foxy" or lookup and "Not now" or "Got it",
{ background = ui.theme.panel })
local action = scene:wait({ tickRate = 1 })
shown = shown + 1
if action == "ok" or action == "__terminate" then return end
if action == "mine" and lookup then
local pin = ui.pin(target, "Your PIN", true)
if pin then
local done, err = request("SECURITY_LOOKUP_CONFIRM",
{ request_id = lookup, pin = pin }, true)
ui.message(target, done and "success" or "error",
done and "Confirmed" or "Not confirmed",
done and "Your orders are on the counter's screen" or err, 1.6)
if done then return end
end
elseif action == "notme" and lookup then
local denied, err = request("SECURITY_LOOKUP_DENY",
{ request_id = lookup }, true)
ui.message(target, denied and "warning" or "error",
denied and "Kept private" or "Not done", denied
and "The counter shows nothing" or err, 2)
if denied then return end
elseif action == "mine" then
local pin = ui.pin(target, "Your PIN", true)
if pin then
local done, err = request("SECURITY_CONFIRM",
{ order_id = asking, pin = pin }, true)
ui.message(target, done and "success" or "error",
done and "Confirmed" or "Not confirmed",
done and "It is coming out now" or err, 1.6)
if done then return end
end
elseif action == "notme" then
local denied, err = request("SECURITY_DENY",
{ order_id = asking }, true)
ui.message(target, denied and "warning" or "error",
denied and "Kept it in" or "Not done", denied
and ("Your new code is " .. tostring(denied.code)) or err,
2.4)
if denied then return end
end
end
end

local function socialAmount(title)
local raw = ui.input(target, title, {
hint = "Amount in " .. config.currency,
mode = "number",
maxLength = 9,
})
if not raw then return nil end
local amount = tonumber(raw)
if not amount or amount <= 0 then
ui.message(target, "warning", "Enter an amount", nil, 1)
return nil
end
return amount
end

local function pickFriend(title, friends, hint)
if #friends == 0 then
ui.message(target, "info", "No friends yet",
"Add someone in the Friends app first", 1.4)
return nil
end
local state = { offset = 0 }
while true do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, title, hint or (#friends .. (#friends == 1 and " friend" or " friends")),
util.formatClock())
local scene = ui.scene(target)
scene:list({ items = friends, top = 5, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(friend, _, y, room)
scene:row("friend:" .. friend.account_id, 2, y, room - 2,
{ avatar = friend.name, title = friend.name, detail = "Foxy Account" })
end })
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return nil end
local id = action and action:match("^friend:(.+)$")
for _, friend in ipairs(id and friends or {}) do
if friend.account_id == id then return friend end
end
end
end


local function friendSearchScreen()
local field = ui.field({ maxLength = 20, placeholder = "Part of their name", focused = true })
local results, asked, state = nil, "", { offset = 0 }
local function look()
asked = util.trim(field.value)
if #asked < 2 then results = nil return end
local found = request("FRIEND_SEARCH", { query = asked }, true)
results = found and found.results or {}
state.offset = 0
end
while true do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Add a friend", results and (#results .. " found") or "Find anybody",
util.formatClock())
local scene = ui.scene(target)
scene:field("query", field, 2, 6, width - 2, 1, true)
if not results then
ui.empty(target, 9, height - 2, "Who is it?", "Two letters of a name is enough.")
elseif #results == 0 then
ui.empty(target, 9, height - 2, "Nobody matched", "Check the spelling, or try a"
.. " shorter part of the name.")
else
scene:list({ items = results, top = 9, bottom = height - 1, pitch = 3, gap = 1,
state = state, draw = function(item, _, y, room)
local can = not item.friend and not item.requested
scene:row(can and "add:" .. item.account_id or nil, 2, y, room - 2, {
avatar = item.name, title = item.name,
detail = item.friend and "Your friend" or item.requested and "Asked"
or item.incoming and "Wants to be friends" or "Tap to add" })
if can then
ui.text(target, room - 5, y, item.incoming and "Accept" or "  Add",
ui.theme.accent)
end
end })
end
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 0.4 })
if action == "back" or action == "__terminate" then return end
field.clock = action == "__tick" and field.clock + 1 or 0
if action == "submit:query" or action == "__tick" and util.trim(field.value) ~= asked
and ui.typingPause() < 1000 then
look()
end
local id = action and action:match("^add:(.+)$")
if id then
local sent = request("FRIEND_REQUEST", { account_id = id })
if sent then
ui.message(target, "success", sent.status == "friends" and "Now friends"
or "Request sent", sent.name, 1.2)
look()
end
end
end
end

local function friendRequestsScreen(incoming)
local state = { offset = 0 }
while #incoming > 0 do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Requests", #incoming .. " waiting", util.formatClock())
local scene = ui.scene(target)
scene:list({ items = incoming, top = 5, bottom = height - 1, pitch = 6, gap = 1,
state = state, draw = function(item, _, y, room)
scene:row(nil, 2, y, room - 2, { avatar = item.name, title = item.name,
detail = "Wants to be friends" })
local half = math.floor((room - 3) / 2)
scene:button("no:" .. item.account_id, 2, y + 3, half, 2, "Decline",
{ background = ui.theme.panel })
scene:button("yes:" .. item.account_id, 3 + half, y + 3, room - 3 - half, 2,
"Accept", { background = ui.theme.success, foreground = colors.black })
end })
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
local yesId = action and action:match("^yes:(.+)$")
local noId = action and action:match("^no:(.+)$")
local id = yesId or noId
if id then
local answered = request("FRIEND_RESPOND", {
account_id = id,
accept = yesId ~= nil,
})
if answered then
ui.message(target, yesId and "success" or "info",
yesId and "Now friends" or "Declined",
answered.name, 1)
local refreshed = request("FRIEND_OVERVIEW", {}, true)
incoming = refreshed and refreshed.incoming or {}
end
end
end
end



local friendPage

local function friendsScreen(tabs)
local overview, state = nil, { offset = 0 }
while true do
overview = overview or request("FRIEND_OVERVIEW")
if not overview then return end
local friends, incoming = overview.friends, overview.incoming
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Friends", #friends .. (#friends == 1 and " friend" or " friends"),
util.formatClock())
local scene = ui.scene(target)
scene:action("add", "+ Add")
local top = 5
if #incoming > 0 then
scene:button("requests", 2, top, width - 2, 2, #incoming == 1
and (ui.truncate(incoming[1].name, width - 14) .. " asked you")
or (#incoming .. " friend requests"),
{ background = ui.theme.warning, foreground = colors.black })
top = top + 3
end
if #friends == 0 then
ui.empty(target, top, height - 3, "No friends yet", "Add somebody to message them,"
.. " call them and send them money.")
end
scene:list({ items = friends, top = top, bottom = height - 3, pitch = 3, gap = 1,
state = state, draw = function(friend, _, y, room)
scene:row("open:" .. friend.account_id, 2, y, room - 2,
{ avatar = friend.name, title = friend.name, detail = "Message, call, pay" })
end })
pageFooter(scene, 1, 1, tabs)
local action = scene:wait({ tickRate = 3 })
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
if action ~= "__scroll" then overview = nil end
if action == "back" or action == "__terminate" then return
elseif action == "add" then friendSearchScreen()
elseif action == "requests" then friendRequestsScreen(incoming)
else
local openId = action and action:match("^open:(.+)$")
for _, friend in ipairs(openId and friends or {}) do
if friend.account_id == openId then friendPage(friend) end
end
end
end
end





local function pendingRequestFor(items, accountId)
for index = #items, 1, -1 do
local item = items[index]
if item.kind == "money_request" and item.status == "pending"
and item.sender_id ~= accountId then
return item
end
end
return nil
end









local chat = { syncTicks = 10 }


function chat.bubble(item, width)
local mine = account and item.sender_id == account.account_id
local textWidth = math.max(6, width - 10)
if item.kind == "system" then
return { system = true, lines = ui.wrap(tostring(item.body or ""), width - 4) }
elseif item.kind == "money_request" then
local lines = { "Asks for " .. money(item.amount) }
if item.body and item.body ~= "" then
for _, line in ipairs(ui.wrap(item.body, textWidth)) do lines[#lines + 1] = line end
end
local state = item.status == "paid" and "Paid"
or item.status == "declined" and "Declined"
or (mine and "Waiting" or nil)
if state then lines[#lines + 1] = state end

return { mine = mine, lines = lines, buttons = item.status == "pending" and not mine
and { { id = "pay:" .. item.seq, label = "Pay", color = ui.theme.success },
{ id = "no:" .. item.seq, label = "No", color = ui.theme.danger } } or nil,
background = item.status == "paid" and ui.theme.success
or item.status == "declined" and ui.theme.panel or ui.theme.warning,
ink = item.status == "declined" and ui.theme.muted or colors.black }
elseif item.kind == "money_sent" then
return { mine = mine, lines = ui.wrap(tostring(item.body or ("sent "
.. money(item.amount))), textWidth), background = ui.theme.success,
ink = colors.black }
end
return { mine = mine, lines = ui.wrap(tostring(item.body or ""), textWidth) }
end



function chat.draw(scene, items, conversation, top, bottom, scroll)
local width = target.getSize()
if #items == 0 then
ui.empty(target, top, bottom, "Say hello", "Just type: it goes in the box below.")
return false
end
local list = {}
for index, item in ipairs(items) do
local bubble = chat.bubble(item, width)

local previous = items[index - 1]
if conversation.kind == "group" and not bubble.mine and not bubble.system
and (not previous or previous.sender_id ~= item.sender_id
or previous.kind == "system") then
bubble.by = item.sender_name
end
list[index] = bubble
end
return ui.bubbles(scene, list, top, bottom, scroll)
end




function chat.moneyTab(conversation, redraw, sync)
local official = conversation.kind == "government"
local amount = ""
local tall = 13
local function paint(scene, rows)
local width, height = target.getSize()
local top = height - rows + 1
ui.fill(target, 1, top, width, rows, ui.theme.panel)
if rows < tall then return end
ui.text(target, 2, top, "Money", ui.theme.muted)
ui.text(target, width - 5, top, "Close", ui.theme.muted)
scene:hotspot("close", width - 6, top, 7, 1)
local shown = (config.currency or "$") .. (amount ~= "" and amount or "0")
ui.big(target, math.floor((width - ui.bigWidth(shown)) / 2) + 1, top + 2, shown,
amount ~= "" and ui.theme.ink or ui.theme.muted)
local keysWide = math.floor((width - 4) / 3)
for row, keysRow in ipairs({ { "1", "2", "3" }, { "4", "5", "6" },
{ "7", "8", "9" }, { ".", "0", "<" } }) do
for column, key in ipairs(keysRow) do
ui.fill(target, 2 + (column - 1) * (keysWide + 1), top + 4 + row, keysWide, 1,
row % 2 == 1 and ui.theme.background or ui.theme.background)
scene:button("key:" .. key, 2 + (column - 1) * (keysWide + 1),
top + 4 + row, keysWide, 1, key == "<" and "\27" or key,
{ background = ui.theme.background, foreground = ui.theme.ink, flash = false })
end
end
if official then
ui.center(target, top + 10, "Only the state sends here",
ui.theme.muted, ui.theme.panel)
else
local half = math.floor((width - 3) / 2)
scene:button("ask", 2, top + 10, half, 2, "Request",
{ background = ui.theme.warning, foreground = colors.black })
scene:button("send", 3 + half, top + 10, width - 3 - half, 2, "Send",
{ background = ui.theme.success, foreground = colors.black })
end
end

for rows = 2, tall, 2 do
redraw()
paint(ui.scene(target), rows)
sleep(0.03)
end
while running do
redraw()
local scene = ui.scene(target)
paint(scene, tall)
local action = scene:wait({ tickRate = 0.5, flash = false,
onChar = function(character)
if character:match("[%d%.]") then return "key:" .. character end
end,
keys = type(keys) == "table" and { [keys.backspace] = "key:<",
[keys.enter] = "ask" } or nil })
local key = action and action:match("^key:(.)$")
if action == "close" or action == "__terminate" or action == "back" then return end
if key == "<" then
amount = amount:sub(1, -2)
elseif key == "." then
if not amount:find(".", 1, true) and #amount < 8 then
amount = (amount == "" and "0" or amount) .. "."
end
elseif key then
if #amount < 9 then amount = amount .. key end
elseif action == "__tick" then
sync()
elseif (action == "ask" or action == "send") and not official then
local value = tonumber(amount)
if not value or value <= 0 then
ui.message(target, "warning", "Type an amount", nil, 0.8)
elseif action == "ask" then
if request("CHAT_REQUEST_MONEY", {
conversation_id = conversation.conversation_id, amount = value,
}) then
sync()
return
end
else
local recipientId
if conversation.kind == "group" then
local overview = request("FRIEND_OVERVIEW", {}, true)
local members = {}
for _, friend in ipairs(overview and overview.friends or {}) do
for _, name in ipairs(conversation.member_names or {}) do
if name == friend.name then members[#members + 1] = friend end
end
end
local chosen = pickFriend("Pay who?", members)
recipientId = chosen and chosen.account_id
end
if conversation.kind ~= "group" or recipientId then
local pin = ui.pin(target, "Send " .. money(value), true)
if pin and request("CHAT_SEND_MONEY", {
conversation_id = conversation.conversation_id,
to_account_id = recipientId, amount = value, pin = pin,
}) then
sync()
return
end
end
end
end
end
end

conversationScreen = function(summary)
local opened = request("CHAT_OPEN", {
conversation_id = summary.conversation_id,
})
if not opened then return end
local items = opened.messages
local conversation = opened.conversation
local nextSeq = opened.next_seq
local scroll, ticks = 0, 0


local field = ui.field({ maxLength = 160, placeholder = "Message", mode = "text" })
field.auto = true
local silent = conversation.kind == "publisher"



local function sync(whole)
local update = request("CHAT_OPEN", {
conversation_id = conversation.conversation_id,
after_seq = whole and 0 or (nextSeq - 1),
}, true)
if not update then return end
local changed = false
if whole then
items = update.messages
else
for _, item in ipairs(update.messages) do
items[#items + 1] = item

if item.kind == "money_sent" or item.kind == "system" then
changed = true
end
end
end
while #items > 60 do table.remove(items, 1) end
nextSeq = update.next_seq
conversation = update.conversation
if changed then sync(true) end
end

local function draw(scene)
local width, height = target.getSize()
ui.clear(target)
ui.header(target, conversation.title, conversation.kind == "group"
and (conversation.member_count .. " people") or silent and "Codes only" or nil,
util.formatClock())
scene = scene or ui.scene(target)
local floor = height - 1
if not silent then
floor = scene:composer(field, { idle = { "money", config.currency or "$" } })
end
return chat.draw(scene, items, conversation, 5, floor, scroll)
end

local function send()
local body = util.trim(field.value)
if body == "" then return end
if request("CHAT_SEND", {
conversation_id = conversation.conversation_id, body = body,
}) then
field.value, field.cursor, field.top = "", 0, 1
end
scroll = 0
sync()
end

while running do
local width, height = target.getSize()
local scene = ui.scene(target)
local more = draw(scene)
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
if scroll > 0 then
ui.text(target, width - 10, 3, "\31 newest", ui.theme.accent)
scene:hotspot("newest", width - 10, 3, 9, 1)
end
local action = scene:wait({ tickRate = 0.5 })
if action == "back" or action == "__terminate" then return end
field.clock = action == "__tick" and field.clock + 1 or 0
local paySeq = tonumber(action and action:match("^pay:(%d+)$"))
local noSeq = tonumber(action and action:match("^no:(%d+)$"))
if action == "send" or action == "submit:message" then
send()
elseif action == "money" then
field.focused = false
chat.moneyTab(conversation, function() draw() end, function() sync(true) end)
scroll = 0
elseif action == "older" then
if more then scroll = math.min(#items - 1, scroll + 1) end
elseif action == "newer" then
scroll = math.max(0, scroll - 1)
elseif action == "newest" then
scroll = 0
elseif paySeq then
for _, item in ipairs(items) do
if item.seq == paySeq then
local pin = ui.pin(target, "Pay " .. money(item.amount), true)
if pin then
local paid = request("CHAT_PAY_REQUEST", {
conversation_id = conversation.conversation_id,
seq = paySeq, pin = pin,
})
if paid then
ui.message(target, "success", "Paid " .. money(paid.quote.amount),
paid.quote.recipient, 1)
end
end
end
end
sync(true)
elseif noSeq then
request("CHAT_DECLINE_REQUEST", {
conversation_id = conversation.conversation_id, seq = noSeq,
})
sync(true)
end


if action == "__tick" and ui.typingPause() == 0 then
ticks = ticks + 1
sync(ticks % chat.syncTicks == 0)
end
end
end


local function newGroupScreen(friends)
if #friends < 2 then
ui.message(target, "info", "Need two friends",
"A group needs at least two other people", 1.4)
return
end
local chosen, chosenIds, state = {}, {}, { offset = 0 }
local field = ui.field({ maxLength = 20, placeholder = "Name the group", focused = true })
while true do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "New group", #chosen == 0 and "Choose two or more"
or (#chosen .. " chosen"), util.formatClock())
local scene = ui.scene(target)
scene:field("title", field, 2, 6, width - 2, 1, true)
scene:list({ items = friends, top = 9, bottom = height - 3, pitch = 3, gap = 1,
state = state, draw = function(friend, _, y, room)
local on = chosenIds[friend.account_id]
scene:row("pick:" .. friend.account_id, 2, y, room - 2, { avatar = friend.name,
title = friend.name, detail = on and "In the group" or "Tap to add",
right = on and "\7" or "", rightInk = ui.theme.success })
end })
scene:button("create", 2, height - 1, width - 2, 2, "Create group",
{ background = ui.theme.accent, foreground = ui.theme.accentInk or colors.black,
disabled = #chosen < 2 })
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 0.5 })
field.clock = action == "__tick" and field.clock + 1 or 0
if action == "back" or action == "__terminate" then return end
if action == "create" or action == "submit:title" and #chosen >= 2 then
local title = util.trim(field.value)
if title == "" then
field.focused = true
ui.message(target, "warning", "Name the group", "Everybody in it sees it", 1.2)
else
local created = request("CHAT_START", {
account_ids = chosen,
title = title,
})
if created then
conversationScreen(created.conversation)
return
end
end
end
local id = action and action:match("^pick:(.+)$")
if id then
if chosenIds[id] then
chosenIds[id] = nil
for index = #chosen, 1, -1 do
if chosen[index] == id then table.remove(chosen, index) end
end
elseif #chosen < 7 then
chosenIds[id] = true
chosen[#chosen + 1] = id
end
end
end
end




local phone = { me = nil }




local function messagesScreen(tabs, which)
local groups = which == "groups"
local list, state = nil, { offset = 0 }
while true do
list = list or request("CHAT_LIST")
if not list then return end
local conversations, unread = {}, 0
for _, item in ipairs(list.conversations) do
if (item.kind == "group") == groups then
conversations[#conversations + 1] = item
unread = unread + (item.unread > 0 and 1 or 0)
end
end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, groups and "Groups" or "Messages", unread > 0 and (unread .. " unread")
or #conversations == 0 and "Nothing yet" or "All read", util.formatClock())
local scene = ui.scene(target)
scene:action(groups and "group" or "new", "+ New")
if #conversations == 0 then
ui.empty(target, 5, height - 3, groups and "No groups yet" or "No chats yet",
groups and "Get a few friends into one chat." or "Start one with a friend.")
end
scene:list({ items = conversations, top = 5, bottom = height - 3, pitch = 3, gap = 1,
state = state, draw = function(item, _, y, room)
scene:row("open:" .. item.conversation_id, 2, y, room - 2, {
avatar = item.title, title = item.title, right = ui.ago(item.last_at),
detail = (groups and item.last_sender and (item.last_sender:match("^%S+")
.. ": ") or "") .. tostring(item.last_preview),
badge = item.unread, strong = item.unread > 0 })
end })
pageFooter(scene, 1, 1, tabs)
local action = scene:wait({ tickRate = 2 })
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
if action ~= "__scroll" then list = nil end
if action == "back" or action == "__terminate" then return
elseif (action == "new" or action == "group") and not phone.ready() then

elseif action == "new" or action == "group" then
local overview = request("FRIEND_OVERVIEW")
if overview then
if action == "new" then
local friend = pickFriend("New chat", overview.friends, "Who with?")
if friend then
local started = request("CHAT_START", {
account_ids = { friend.account_id },
})
if started then conversationScreen(started.conversation) end
end
else
newGroupScreen(overview.friends)
end
end
else
local id = action and action:match("^open:(.+)$")
for _, item in ipairs(id and conversations or {}) do
if item.conversation_id == id then conversationScreen(item) end
end
end
end
end



local function urgentMoneyMenu(call, items)
local pending = pendingRequestFor(items, account.account_id)
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Money", "With " .. call.other_name, util.formatClock())
local scene = ui.scene(target)
local y = 5
if pending then
scene:button("pay", 2, y, width - 2, 2, "Pay " .. money(pending.amount),
{ background = ui.theme.warning, foreground = colors.black })
y = y + 3
end
scene:button("send", 2, y, width - 2, 2, "Send money",
{ background = ui.theme.success, foreground = colors.black })
scene:button("ask", 2, y + 3, width - 2, 2, "Ask for money",
{ background = ui.theme.panel })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
local action = scene:wait()
if action == "send" then
local amount = socialAmount("Send how much?")
if not amount then return end
local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return end
local sent = request("URGENT_SEND_MONEY", {
call_id = call.call_id, amount = amount, pin = pin,
})
if sent then
ui.message(target, "success", "Sent " .. money(sent.quote.amount),
"Fee " .. money(sent.quote.fee), 1.1)
end
elseif action == "ask" then
local amount = socialAmount("Ask for how much?")
if not amount then return end
request("URGENT_REQUEST_MONEY", {
call_id = call.call_id, amount = amount,
})
elseif action == "pay" and pending then
local pin = ui.pin(target, "Pay " .. money(pending.amount), true)
if not pin then return end
local paid = request("URGENT_PAY_REQUEST", {
call_id = call.call_id, seq = pending.seq, pin = pin,
})
if paid then
ui.message(target, "success", "Paid " .. money(paid.quote.amount),
nil, 1.1)
end
end
end

urgentCallScreen = function(call)
inCall = true
local items, nextSeq = {}, 0
local field = ui.field({ maxLength = 160, placeholder = "Say something", mode = "text",
focused = true })
while running do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, call.other_name, call.status == "active" and "Urgent Contact, live"
or call.status, util.formatClock())
local scene = ui.scene(target)
scene:action("hang", "Hang up", { background = ui.theme.danger, foreground = colors.white })
local floor = scene:composer(field, { id = "say", bottom = height - 2, lines = 4,
idle = { "money", config.currency or "$" } })
chat.draw(scene, items, { kind = "urgent" }, 5, floor, 0)
scene:button("save", 2, height, width - 2, 1, call.i_saved
and ("Saved, " .. (call.save_votes or 1) .. " of 2") or "Keep this chat",
{ background = ui.theme.background, foreground = call.i_saved and ui.theme.success
or ui.theme.muted })
local action = scene:wait({ tickRate = 0.4 })
field.clock = action == "__tick" and field.clock + 1 or 0
if action == "hang" or action == "__terminate" then
request("URGENT_END", { call_id = call.call_id }, true)
inCall = false
return
elseif action == "send" or action == "submit:say" then
local body = util.trim(field.value)
if body ~= "" and request("URGENT_SEND", { call_id = call.call_id, body = body }) then
field.value, field.cursor, field.top = "", 0, 1
end
elseif action == "money" then
urgentMoneyMenu(call, items)
elseif action == "save" then
local voted = request("URGENT_SAVE", { call_id = call.call_id })
if voted then call = voted.call end
end
if action ~= "__edit" and (action ~= "__tick" or ui.typingPause() < 900) then
local update = request("URGENT_STATE", {
call_id = call.call_id,
after_seq = nextSeq,
}, true)
if not update then
ui.message(target, "warning", "Urgent Contact ended", nil, 1.2)
inCall = false
return
end
call = update.call
for _, item in ipairs(update.messages) do
items[#items + 1] = item
nextSeq = math.max(nextSeq, item.seq)
end
while #items > 60 do table.remove(items, 1) end
if call.status ~= "active" then
ui.message(target, call.saved and "success" or "info",
call.saved and "Saved to Messages" or "Urgent Contact ended",
call.other_name, 1.4)
inCall = false
return
end
end
end
inCall = false
end


local function incomingCallScreen(call)
inCall = true
local frame = 0
while running do
local width, height = target.getSize()
local scene = ui.callout(target, { name = call.other_name, frame = frame,
color = ui.theme.danger, kicker = call.app_name and ("Calling on " .. call.app_name)
or "Urgent Contact", title = call.other_name, body = "wants to reach you",
yes = { "accept", "Accept" }, no = { "decline", "Decline" } })
local action = scene:wait({ tickRate = 0.5 })
frame = frame + 1
if action == "accept" then
local answered = request("URGENT_ANSWER", {
call_id = call.call_id, accept = true,
})
inCall = false
if answered then urgentCallScreen(answered.call) end
return
elseif action == "decline" or action == "__terminate" then
request("URGENT_ANSWER", { call_id = call.call_id, accept = false },
true)
inCall = false
return
elseif action == "__tick" then
local still = request("URGENT_RING", {}, true)
if not still or not still.call
or still.call.call_id ~= call.call_id then
inCall = false
return
end
end
end
inCall = false
end



local function placeUrgentCall(name, accountId, appId, started)

started = started or request("URGENT_CALL",
{ account_id = accountId, app_id = appId })
if not started then return end
local call = started.call
inCall = true
local frame = 0
while running do
local width, height = target.getSize()
ui.clear(target)
local scene = ui.callout(target, { name = name, frame = frame, kicker = "Calling",
title = name, body = "Waiting for an answer",
no = { "cancel", "Hang up", ui.theme.danger } })
local action = scene:wait({ tickRate = 0.5 })
frame = frame + 1
if action == "cancel" or action == "__terminate" then
request("URGENT_END", { call_id = call.call_id }, true)
inCall = false
return
end
local update = request("URGENT_STATE", { call_id = call.call_id }, true)
if not update then
ui.message(target, "warning", "No answer", name, 1.2)
inCall = false
return
end
call = update.call
if call.status == "active" then
inCall = false
urgentCallScreen(call)
return
elseif call.status ~= "ringing" then
ui.message(target, "info",
call.status == "declined" and "Declined" or "No answer",
name, 1.3)
inCall = false
return
end
end
inCall = false
end

local function urgentScreen()
if not phone.ready() then return end
local overview = request("FRIEND_OVERVIEW")
if not overview then return end
local friend = pickFriend("Urgent Contact", overview.friends,
"Reach a friend now")
if not friend then return end
placeUrgentCall(friend.name, friend.account_id)
phone.refresh()
end

friendPage = function(friend)
while running do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, friend.name, "Your friend", util.formatClock())
local scene = ui.scene(target)
ui.portrait(target, math.floor((width - 8) / 2) + 1, 5, friend.name)
scene:button("chat", 2, 11, width - 2, 2, "Message",
{ background = ui.theme.accent, foreground = ui.theme.accentInk or colors.black })
scene:button("call", 2, 14, width - 2, 2, "Urgent Contact", { background = ui.theme.panel })
scene:button("remove", 2, height - 1, width - 2, 1, "Remove friend",
{ background = ui.theme.background, foreground = ui.theme.danger })
pageFooter(scene, 1, 1)
local action = scene:wait({ tickRate = 10 })
if action == "back" or action == "__terminate" then return
elseif action == "chat" then
local started = request("CHAT_START", { account_ids = { friend.account_id } })
if started then conversationScreen(started.conversation) end
elseif action == "call" and phone.ready() then
placeUrgentCall(friend.name, friend.account_id)
phone.refresh()
elseif action == "remove" and ui.confirm(target, "Remove friend", "Remove "
.. friend.name .. " from your friends? Your messages stay.", "Remove", "Keep") then
request("FRIEND_REMOVE", { account_id = friend.account_id })
return true
end
end
end

function phone.refresh()
phone.me = request("PHONE_ME", {}, true) or phone.me
return phone.me
end

function phone.get()
local got = request("PHONE_GET")
if got then
phone.me = got
ui.message(target, "success", "Your number", got.number, 1.8)
end
return got
end


function phone.ready()
local me = phone.me or phone.refresh()
if not me or me.number then return me ~= nil end
if ui.confirm(target, "Get a number", "Messages and Urgent Contact need a phone"
.. " number of your own. It is free.", "Get one", "Not now") then
return phone.get() ~= nil
end
return false
end

function phone.limit(used, limit)
if limit == nil then return "Unlimited" end
return tostring(used or 0) .. " / " .. tostring(limit)
end


function phone.dial(title)
local typed = ui.input(target, title, { mode = "number", maxLength = 7,
hint = "Seven digits, like 2345678" })
if not typed then return nil end
local digits = typed:gsub("%D", "")
if #digits ~= 7 then
ui.message(target, "error", "Not a number", "Phone numbers have seven digits", 1.4)
return nil
end
return digits:sub(1, 3) .. "-" .. digits:sub(4)
end



function phone.call(number)
if not phone.ready() then return end
number = number or phone.dial("Call a number")
if not number then return end
local who = request("PHONE_LOOKUP", { number = number })
if not who then return end
if who.kind == "radio" and not ui.confirm(target, "Call " .. who.name, "A call is "
.. money(config.phone_call_price or 50) .. ". Every call is one more entry in"
.. " the giveaway.", "Call", "Back") then
return
end
local placed = request("PHONE_CALL", { number = number })
if placed and placed.kind == "person" then
placeUrgentCall(placed.name, nil, nil, placed)
elseif placed and placed.kind == "company" then
ui.message(target, "success", "Called " .. placed.name, placed.message, 1.8)
elseif placed then
ui.message(target, "success", "You're in!", placed.entries .. " entr"
.. (placed.entries == 1 and "y" or "ies") .. " to win on " .. placed.name
.. ". " .. money(placed.price) .. " paid", 2.2)
end
phone.refresh()
end

function phone.text()
if not phone.ready() then return end
local number = phone.dial("Text a number")
if not number then return end
local started = request("CHAT_START", { number = number })
if started then conversationScreen(started.conversation) end
phone.refresh()
end


function phone.screen(tabs)
while true do
local me = phone.refresh()
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Phone", me and me.number and "Your number" or "No number yet",
util.formatClock())
local scene = ui.scene(target)
if me and me.number then
ui.big(target, math.floor((width - ui.bigWidth(me.number)) / 2) + 1, 5, me.number,
ui.theme.accent)
ui.text(target, 2, 9, "Messages today", ui.theme.muted)
local line = phone.limit(me.messages, me.messages_limit)
ui.text(target, width - #line, 9, line, ui.theme.ink)
ui.text(target, 2, 10, "Calls today", ui.theme.muted)
line = phone.limit(me.calls, me.calls_limit)
ui.text(target, width - #line, 10, line, ui.theme.ink)
if me.messages_limit or me.calls_limit then
ui.text(target, 2, 11, ui.truncate("More with FoxyCloud+", width - 2),
ui.theme.muted)
end
local half = math.floor((width - 3) / 2)
scene:button("text", 2, 14, half, 2, "Text",
{ background = ui.theme.accent, foreground = ui.theme.accentInk
or ui.inkOn(ui.theme.accent) })
scene:button("call", 3 + half, 14, width - 3 - half, 2, "Call",
{ background = ui.theme.success, foreground = colors.black })
else
ui.wrappedText(target, 2, 5, "A number of your own lets you send messages and"
.. " make calls, to friends or to any number: a company, or a radio"
.. " giving money away.", width - 2, 6, ui.theme.ink)
scene:button("get", 2, 12, width - 2, 3, "Get a number",
{ background = ui.theme.accent, foreground = ui.theme.accentInk
or ui.inkOn(ui.theme.accent) })
end
pageFooter(scene, 1, 1, tabs)
local action = scene:wait({ tickRate = 5 })
if tabs and (action == "home" or (action or ""):match("^tab:")) then
return action
end
if action == "back" or action == "__terminate" then return
elseif action == "get" then phone.get()
elseif action == "call" then phone.call()
elseif action == "text" then phone.text()
end
end
end






local function portableBasketScreen(offer)
local scroll = { offset = 0 }
while running and sessionToken do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Your basket", offer.merchant, util.formatClock())
local scene = ui.scene(target)
local items = offer.items or {}
scene:list({ items = items, top = 5, bottom = height - 7, pitch = 1, state = scroll,
draw = function(item, _, y, room)
local price = money(item.price * item.quantity)
ui.text(target, 2, y, item.quantity .. "x", ui.theme.muted)
ui.text(target, 5, y, ui.truncate(item.name, room - 7 - #price), ui.theme.ink)
ui.text(target, room - #price, y, price, ui.theme.muted)
end })
if #items == 0 then
ui.empty(target, 5, height - 7, offer.description or "Purchase")
end
local total = ui.amount(offer.amount, config.currency)
ui.text(target, 2, height - 5, "Total", ui.theme.muted)
ui.big(target, width - ui.bigWidth(total), height - 5, total, ui.theme.ink)
scene:button("pay", 2, height - 2, width - 2, 2, "Pay " .. money(offer.amount),
{ background = ui.theme.success, foreground = colors.black })
scene:button("no", 1, height, 10, 1, "< Cancel",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 2 })
if action == "pay" then



local preview = request("FOXY_PAY_PREVIEW",
{ offer_id = offer.offer_id })
if not preview then return end
local pin
if preview.pin_required then
pin = ui.pin(target, "Confirm Foxy Pay", true)
if not pin then return end
end
local paid = request("FOXY_PAY_CONFIRM",
{ offer_id = offer.offer_id, pin = pin })
if paid then
ui.message(target, "success", "Paid " .. money(offer.amount),
offer.merchant, 1.4)
end
return
elseif action == "no" or action == "__terminate" then
request("PROXIMITY_DECLINE", { offer_id = offer.offer_id }, true)
return
end
end
end

local function portableClaimScreen(offer)
inCall = true
local frame = 0
local claimed = false
while running and sessionToken do
local width, height = target.getSize()
local scene = ui.callout(target, { name = offer.merchant, frame = frame,
kicker = claimed and "Ringing up at" or "Are you paying at", title = offer.merchant,
body = claimed and "Your items are being added. The basket shows up here."
or offer.distance and ("This till is " .. offer.distance .. " blocks away.") or "",
yes = not claimed and { "yes", "That's me" } or nil,
no = { "no", claimed and "Cancel" or "Not me" } })
local action = scene:wait({ tickRate = 1 })
frame = frame + 1
if action == "yes" then
local taken, err = request("PROXIMITY_ACCEPT",
{ offer_id = offer.offer_id }, true)
if not taken then
inCall = false
ui.message(target, "error", "Could not take it",
err or "The till moved on", 1.6)
return
end
claimed = true
elseif action == "no" or action == "__terminate" then
request("PROXIMITY_DECLINE", { offer_id = offer.offer_id }, true)
inCall = false
return
elseif action == "__tick" then
local poll = request("PUMPE_POLL", {}, true)
local live = poll and poll.offer
if not live or live.offer_id ~= offer.offer_id then
inCall = false
return
end
if live.status == "offered" and live.code then
inCall = false
portableBasketScreen(live)
return
end
end
end
inCall = false
end

local function proximityOfferScreen(offer)
inCall = true
local frame = 0
while running and sessionToken do
local width, height = target.getSize()
local scene = ui.callout(target, { big = ui.amount(offer.amount, config.currency),
frame = frame, kicker = "Foxy Pay to", title = offer.merchant,
body = offer.description or offer.distance and (offer.distance .. " blocks away")
or "",
yes = { "pay", "Pay " .. money(offer.amount) }, no = { "no", "Not mine" } })
local action = scene:wait({ tickRate = 0.5 })
frame = frame + 1
if action == "pay" then
inCall = false



local preview = request("FOXY_PAY_PREVIEW",
{ offer_id = offer.offer_id })
if preview then
local pin
if preview.pin_required then
pin = ui.pin(target, "Confirm Foxy Pay", true)
if not pin then return end
end
local paid = request("FOXY_PAY_CONFIRM",
{ offer_id = offer.offer_id, pin = pin })
if paid then
ui.message(target, "success", "Paid " .. money(offer.amount),
offer.merchant, 1.4)
end
end
return
elseif action == "no" or action == "__terminate" then
request("PROXIMITY_DECLINE", { offer_id = offer.offer_id }, true)
inCall = false
return
elseif action == "__tick" then

local poll = request("PUMPE_POLL", {}, true)
if not poll or not poll.offer
or poll.offer.offer_id ~= offer.offer_id then
inCall = false
return
end
end
end
inCall = false
end



local function scanScreen(scan)
inCall = true
local frame = 0
local visa = scan.kind == "visa"
local accent = visa and colors.purple or ui.theme.accentDark
while running and sessionToken do
local width, height = target.getSize()
local scene = ui.callout(target, { big = visa and "VISA" or "TICKET", color = accent,
frame = frame, kicker = visa and "Border check" or "Ticket check",
title = scan.detail or "", body = visa and "The gate opens for two seconds, so stand"
.. " close first." or scan.distance and (scan.distance .. " blocks away") or "",
yes = { "yes", visa and "Open the gate" or "Scan my ticket" },
no = { "no", "Not now" } })
local action = scene:wait({ tickRate = 0.5 })
frame = frame + 1
if action == "yes" then
local result, err = request("SCAN_ACCEPT",
{ request_id = scan.request_id }, true)
inCall = false
stopPresenting()
if result then
ui.message(target, "success",
visa and "Gate opening" or "Admitted",
visa and "Walk through now" or "Enjoy the event", 1.5)
else
ui.message(target, "error", "Not accepted",
err or "Try again at the desk", 1.8)
end
return
elseif action == "no" or action == "__terminate" then
request("SCAN_DECLINE", { request_id = scan.request_id }, true)
inCall = false
return
elseif action == "__tick" then

local poll = request("PUMPE_POLL", {}, true)
if not poll or not poll.scan
or poll.scan.request_id ~= scan.request_id then
inCall = false
return
end
end
end
inCall = false
end



local function announcementScreen(item)
inCall = true
while running and sessionToken do
local width, height = target.getSize()
ui.fill(target, 1, 1, width, height, ui.theme.danger)
ui.text(target, 3, 3, "Announcement", colors.white, ui.theme.danger)
ui.fill(target, 3, 4, 12, 1, ui.theme.danger)
local y = 6
for index, line in ipairs(ui.wrap(tostring(item.title), width - 4)) do
if index > 3 then break end
ui.text(target, 3, y, line, colors.white, ui.theme.danger)
y = y + 1
end
ui.text(target, 3, y, string.rep("\140", 4), colors.white, ui.theme.danger)
ui.wrappedText(target, 3, y + 2, item.body or "", width - 4, height - y - 5,
colors.white, ui.theme.danger)
local scene = ui.scene(target)
scene:button("ok", 2, height - 2, width - 2, 2, "Continue",
{ background = colors.white, foreground = colors.black })
local action = scene:wait({ tickRate = 2 })
if action == "ok" or action == "__terminate" then
request("ANNOUNCEMENT_ACK",
{ announcement_id = item.announcement_id }, true)
inCall = false
return
end
end
inCall = false
end








local ringing = { frame = 0 }

function ringing.draw(where, drop)
local call = ringing.call
if not call then return nil end
local dots = ({ "*  ", " * ", "  *" })[ringing.frame % 3 + 1]
return ui.topBanner(where, {
title = ui.truncate(tostring(call.other_name), 14) .. "  " .. dots,
body = call.app_name and ("Calling on " .. call.app_name) or "Urgent Contact",
color = ui.theme.accent,
buttons = { { id = "accept", label = "Accept", color = ui.theme.success },
{ id = "decline", label = "Decline", color = ui.theme.danger } },
}, drop)
end

function ringing.stop()
ringing.call = nil
ui.setOverlay(nil)
end

function ringing.tap(id)
local call = ringing.call
ringing.stop()
if not call then return end
if id == "accept" then
local answered = request("URGENT_ANSWER", { call_id = call.call_id, accept = true })
if answered then urgentCallScreen(answered.call) end
else
request("URGENT_ANSWER", { call_id = call.call_id, accept = false }, true)
end
end

function ringing.start(call)
ringing.call, ringing.frame = call, 0

for step = 1, 4 do
ringing.draw(target, step / 4)
sleep(0.04)
end
local layout = ringing.draw(target, 1)
ui.setOverlay({ target = target, top = layout.top, bottom = layout.bottom,
buttons = layout.buttons, tap = ringing.tap,
draw = function(where) ringing.draw(where, 1) end })
end




function ringing.code(item)
ringing.vercode, ringing.codeAt = item, os.clock()
local function draw(where, drop)
return ui.topBanner(where, {
title = ui.truncate(tostring(item.publisher or item.title or "Code"), 14)
.. "  " .. tostring(item.code),
body = ui.truncate(tostring(item.app_name or "Your") .. " code", 20),
color = ui.theme.accent,
buttons = { { id = "paste", label = "Paste", color = ui.theme.success },
{ id = "close", label = "Close", color = ui.theme.panel } },
}, drop)
end
for step = 1, 4 do
draw(target, step / 4)
sleep(0.04)
end
local layout = draw(target, 1)
ui.setOverlay({ target = target, top = layout.top, bottom = layout.bottom,
buttons = layout.buttons,
draw = function(where) draw(where, 1) end,
tap = function(id)
if id == "paste" and type(ui.paste) == "function" then ui.paste(item.code) end
ringing.vercode = nil
ui.setOverlay(nil)
end })
end

watchForUrgentCalls = function()
if not sessionToken or inCall then return false end

if ringing.vercode and not ringing.call and os.clock() - (ringing.codeAt or 0) > 60 then
ringing.vercode = nil
ui.setOverlay(nil)
end
local poll = request("PUMPE_POLL", { position = net.locate(1) }, true)
if not poll then return false end
local latest = poll.latest
local announcement = poll.announcement
if announcement and announcement.mode == "modal" then
if latest then lastBannerId = latest.notification_id end
announcementScreen(announcement)
return true
end
if poll.scan then
if latest then lastBannerId = latest.notification_id end
scanScreen(poll.scan)
return true
end
if poll.offer then
if latest then lastBannerId = latest.notification_id end
if poll.offer.portable and poll.offer.status ~= "offered" then
portableClaimScreen(poll.offer)
elseif poll.offer.portable then
portableBasketScreen(poll.offer)
else
proximityOfferScreen(poll.offer)
end
return true
end
if poll.call then
if latest then lastBannerId = latest.notification_id end
if type(ui.setOverlay) ~= "function" or type(ui.topBanner) ~= "function" then
incomingCallScreen(poll.call)
return true
end
if ringing.call and ringing.call.call_id == poll.call.call_id then

ringing.frame = ringing.frame + 1
return false
end
ringing.start(poll.call)
return true
end

if ringing.call then
ringing.stop()
return true
end

if latest and latest.notification_id ~= lastBannerId and latest.kind == "vercode"
and latest.code and type(ui.setOverlay) == "function"
and type(ui.topBanner) == "function" then
lastBannerId = latest.notification_id
ringing.code(latest)
return true
end
if latest and latest.notification_id ~= lastBannerId then
lastBannerId = latest.notification_id
if latest.style == "fullscreen" then
showFullscreenAlert(latest)
return true
end
showBanner(latest)
end
return false
end





local function networkScreen()
while running do
local width, height = target.getSize()
local on = device.modem_on ~= false
ui.clear(target)
ui.header(target, "Network", on and "Connected" or "Off",
util.formatClock())
local word = on and "ON" or "OFF"
ui.big(target, math.floor((width - ui.bigWidth(word, 2)) / 2) + 1, 5, word,
on and ui.theme.success or ui.theme.danger, 2)
ui.wrappedText(target, 2, 10, on and "Turned off, your money, messages and anything"
.. " else that needs a server stop. What is on the phone still opens."
or "Your money and messages wait until it is on again. You are still signed in.",
width - 2, 6, ui.theme.muted)
local scene = ui.scene(target)
scene:button("toggle", 2, height - 2, width - 2, 2,
on and "Turn the modem off" or "Turn the modem on",
{ background = on and ui.theme.panel or ui.theme.success,
foreground = on and ui.theme.ink or colors.black })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.panel })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "toggle" then
if on then
if ui.confirm(target, "Turn the modem off",
"Anything needing the Bank stops.", "Turn off",
"Keep on") then
device.modem_on = false
saveDevice()
net.closeModems()





ui.message(target, "warning", "Modem off",
"Your apps still work", 1.4)
return
end
else
device.modem_on = true
saveDevice()
local ok = pcall(net.openModems)
if not ok then
device.modem_on = false
saveDevice()
ui.message(target, "error", "No modem",
"Attach a wireless or Ender modem", 1.8)
else
client:discover()
ui.message(target, "success", "Modem on",
"Back on the network", 1.2)
end
end
end
end
end

local function storageScreen()
local state = { offset = 0 }
while running do
local width, height = target.getSize()
local free = type(fs.getFreeSpace) == "function"
and fs.getFreeSpace(ROOT) or nil
local whole = type(fs.getCapacity) == "function" and fs.getCapacity(ROOT) or nil
local appBytes, apps = 0, {}
for _, entry in ipairs(installed.list) do
local path = fs.combine(appsDir, entry.app_id .. ".lua")
local size = fs.exists(path) and fs.getSize(path) or 0
appBytes = appBytes + size
apps[#apps + 1] = { name = entry.name, id = entry.app_id, size = size }
end
table.sort(apps, function(a, b) return a.size > b.size end)
local function kb(bytes)
if type(bytes) ~= "number" then return "?" end
return math.floor(bytes / 1024) .. " KB"
end
ui.clear(target)
ui.header(target, "Storage", kb(free) .. " free", util.formatClock())
if type(free) == "number" and type(whole) == "number" and whole > 0 then

local wide = width - 2
local used = math.max(1, math.floor(wide * (whole - free) / whole + 0.5))
local byApps = math.min(used, math.floor(wide * appBytes / whole + 0.5))
ui.fill(target, 2, 5, wide, 1, ui.theme.panel)
ui.fill(target, 2, 5, used, 1, ui.theme.muted)
ui.fill(target, 2, 5, byApps, 1, ui.theme.accent)
end
ui.text(target, 2, 6, "\7", ui.theme.accent)
ui.text(target, 4, 6, "Apps " .. kb(appBytes), ui.theme.muted)
local scene = ui.scene(target)
if #apps == 0 then
ui.empty(target, 8, height - 2, "No apps yet", "What you get in the App Browser shows"
.. " here, with what it takes.")
end
scene:list({ items = apps, top = 8, bottom = height - 2, pitch = 3, gap = 1, state = state,
draw = function(entry, _, y, room)
scene:row(nil, 2, y, room - 2, { title = entry.name, right = kb(entry.size),
icon = finder.icon(entry.id), detail = whole and whole > 0
and (math.floor(entry.size / whole * 100 + 0.5) .. "% of the Pocket")
or "Installed" })
end })
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
end
end







local updateDeferred







local prioritize = {}




local function updateInstalled()
if type(ui.pocketInstalling) == "function" then
ui.pocketInstalling(target, 15)
else
ui.updateFrame(target, 1, true, "Restarting")
sleep(0.4)
end
end




local function confirmUpdate(found)
if updateDeferred == found.version then return false end
local size = tonumber(found.bytes)
local wanted = ui.updateReady(target, {
word = "Pocket",
title = found.label or "FoxyOS",
version = found.version,
what = "For this Pocket" .. (size and ("  " .. math.ceil(size / 1024) .. " KiB") or ""),
}, nil, net.AUTO_INSTALL or 30)
if wanted then return true end
updateDeferred = found.version
return false
end








local function checkForUpdate(force, betaOnly)
if device.modem_on == false then return false end
if updateDeferred and not force then return false end
if force then updateDeferred = nil end
local function look(url)
return net.autoUpdate(config, "pumpe", ROOT, client, {
force = force or nil,
programVersion = force and not url and PROGRAM_VERSION or nil,
confirm = confirmUpdate,


repair = force and not url or nil,
target = target,

updating = ui.pocketUpdating,
onInstalled = updateInstalled,
beta = device.beta == true,
manifestUrl = url, channel = url and "beta" or nil,
onSpaceNeeded = function(needed) prioritize.makeRoom(needed) end,
})
end
if not betaOnly and look(nil) then return true end
local betaUrl = tostring(config.beta_manifest_url or "")
if device.beta == true and betaUrl ~= "" then return look(betaUrl) end
return false
end

local function updatesScreen()
while running do
local width, height = target.getSize()
local prioritized = device.prioritize_updates ~= false
ui.clear(target)
ui.header(target, "Updates", "v" .. tostring(config.version),
util.formatClock())
ui.text(target, 2, 5, ui.truncate(tostring(config.release_name
or "FoxyOS"), width - 2), ui.theme.ink)
ui.text(target, 2, 6, ui.truncate(device.modem_on == false
and "Modem off: not looking" or (updateDeferred
and ("v" .. updateDeferred .. " is waiting")
or "Looks every half minute"), width - 2), ui.theme.muted)
ui.wrappedText(target, 2, 8, "A new version installs after " .. (net.AUTO_INSTALL or 30)
.. " seconds unless you say no.", width - 2, 2, ui.theme.muted)
local scene = ui.scene(target)

ui.text(target, 2, 11, "Prioritize Updates", ui.theme.ink)
ui.fill(target, width - 5, 11, 4, 1, prioritized and ui.theme.success or ui.theme.panel)
ui.fill(target, prioritized and width - 3 or width - 5, 11, 2, 1, ui.theme.ink)
ui.wrappedText(target, 2, 12, #(device.prioritized or {}) > 0
and (#device.prioritized .. " app(s) to put back") or
"Apps make room for one that does not fit, and come back.", width - 2, 3,
ui.theme.muted)
scene:hotspot("prioritize", 2, 11, width - 2, 3)
scene:button("check", 2, height - 2, width - 2, 2, "Check now",
{ background = ui.theme.accent, foreground = ui.theme.accentInk or colors.black,
disabled = device.modem_on == false })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.panel })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "prioritize" then
device.prioritize_updates = not prioritized
saveDevice()
ui.message(target, "success", device.prioritize_updates
and "Updates come first" or "Apps stay put",
device.prioritize_updates and "Apps make room, and come back after"
or "A release that does not fit waits", 1.4)
elseif action == "check" then


if not checkForUpdate(true) then
prioritize.restore()
ui.message(target, "info", "Up to date",
"This Pocket is on the newest release", 1.2)
end
end
end
end








local beta = { checked = false }

function beta.isBeta(version)
return tostring(version or ""):match("^%d+%.5%.%d+") ~= nil
end


function beta.look()
beta.checked, beta.seen, beta.why = true, nil, nil
if device.modem_on == false then
beta.why = "The modem is off"
return
end
local url = tostring(config.beta_manifest_url or "")
local okLib, update = pcall(require, "lib.update")
if url == "" or not okLib or type(update) ~= "table"
or type(update.fetchManifest) ~= "function" then
beta.why = "This Pocket cannot read betas"
return
end
local found, err = update.fetchManifest(url, update.PUBLISHED_FILES,
"beta", update.PUBLISHED_OPTIONAL)
if found then beta.seen = found else beta.why = err end
end



function beta.page(spec)
while running do
if not beta.checked then beta.look() end
local width, height = target.getSize()
local joined = device.beta == true
local seen = beta.seen
local newer = seen and net.isNewerVersion(seen.version, config.version)
ui.clear(target)
ui.header(target, "Beta Updates", joined and "Signed up"
or "Not signed up", util.formatClock())
ui.wrappedText(target, 2, 5, "What is coming, before everybody else. It is untested,"
.. " so it can break.", width - 2, 3, ui.theme.muted)
ui.text(target, 2, 9, "On this Pocket", ui.theme.muted)
ui.text(target, 2, 10, ui.truncate(tostring(config.release_name
or "FoxyOS"), width - 2),
beta.isBeta(config.version) and ui.theme.warning or ui.theme.ink)
ui.text(target, 2, 12, "Newest beta", ui.theme.muted)
if seen then
ui.text(target, 2, 13, ui.truncate(tostring(seen.label
or "FoxyOS Beta"), width - 2), ui.theme.ink)
ui.text(target, 2, 14, ui.truncate("Version " .. tostring(seen.version)
.. (newer and "" or seen.version == config.version and ", yours"
or ", older"), width - 2), ui.theme.muted)
else
ui.text(target, 2, 13, "None right now", ui.theme.ink)
ui.text(target, 2, 14, ui.truncate(tostring(beta.why or ""), width - 2),
ui.theme.muted)
end
local scene = ui.scene(target)
local bottom = spec and ui.contentBottom(target) or height - 1
if not joined then
scene:button("join", 2, bottom - 2, width - 2, 2, "Sign up",
{ background = ui.theme.accent, foreground = ui.theme.accentInk })
elseif newer then
scene:button("get", 2, bottom - 2, width - 2, 2,
ui.truncate("Get " .. tostring(seen.label or "the beta"),
width - 4),
{ background = ui.theme.success, foreground = colors.black })
else
scene:button("check", 2, bottom - 2, width - 2, 2, "Check again",
{ background = ui.theme.accentDark,
disabled = device.modem_on == false })
end
if joined then
scene:button("leave", 2, bottom, width - 2, 1, "Leave Beta Updates",
{ background = ui.theme.background, foreground = ui.theme.muted })
end
if spec then
ui.tabBar(scene, target, spec.list, spec.active)
else
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.panel })
end
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "home" or action == "__terminate"
or (action or ""):match("^tab:") then
return action
end
if action == "join" then
if ui.confirm(target, "Sign up?", "Betas come before testing is"
.. " done, so things may break. Leave any time.", "Sign up",
"Back") then
device.beta = true
saveDevice()
beta.look()
ui.message(target, "success", "Signed up",
"Betas show up here first", 1.2)
end
elseif action == "leave" then
local keeping = beta.isBeta(config.version)
if ui.confirm(target, "Leave Beta Updates?", keeping
and "This beta stays until the full release comes out."
or "No more betas on this Pocket.", "Leave", "Stay") then
device.beta = false
saveDevice()
end
elseif action == "check" then
beta.look()
elseif action == "get" then
if not checkForUpdate(true, true) then
ui.message(target, "info", "Not installed",
net.lastUpdateError or "Nothing was changed", 1.6)
beta.look()
end
end
end
end


local developerScreen




local SETTINGS_ACTIONS = {

{ id = "desktop", color = colors.blue, label = "Pocket Desktop", hint = "Apps in windows",
tab = "phone", only = function() return desk.fits() end },
{ id = "color", color = colors.purple, label = "Main colour", hint = "How your Pocket looks",
tab = "phone" },
{ id = "network", color = colors.green, label = "Network", hint = "Modem on or off", tab = "phone" },
{ id = "updates", color = colors.cyan, label = "Updates", hint = "Ask first, or automatic",
tab = "phone" },
{ id = "storage", color = colors.orange, label = "Storage", hint = "What is on this Pocket",
tab = "phone" },

{ id = "beta", label = "Beta Updates", hint = "Try what is next first",
tab = "beta" },
{ id = "apps", color = colors.purple, label = "App Settings", hint = "What apps may do", tab = "apps" },
{ id = "connected", color = colors.blue, label = "Connected Apps", hint = "Who you signed in",
tab = "apps" },
{ id = "dock", color = colors.pink, label = "Edit Your Dock", hint = "Your favourites", tab = "apps" },

{ id = "developer", color = colors.green, label = "Dev Mode", hint = "Publish apps and games",
tab = "apps" },
{ id = "guide", color = colors.cyan, label = "How Pocket Works", hint = "The tour", tab = "account" },
{ id = "logout", label = "Remove account", hint = "Take it off this Pocket",
tab = "account" },
{ id = "close", color = colors.lightGray, label = "Close Pocket", hint = "Stop the program",
tab = "account" },
}





local function settingsScreen(wanted)
local function settingValue(id)
if id == "network" then
return device.modem_on == false and "Off" or "On",
device.modem_on == false
elseif id == "updates" then
return "Ask", false
elseif id == "desktop" then
return device.desktop and "On" or "Off", false
elseif id == "color" then
for _, entry in ipairs(ui.MAIN_COLORS) do
if entry.id == ui.mainColor then return entry.label, false end
end
end
return "", false
end



local function openSetting(id)
if id == "network" then
networkScreen()
if not sessionToken and not offline() then return "exit" end
elseif id == "color" then ui.pickMainColor(target, ROOT)
elseif id == "desktop" then return desk.toggle()
elseif id == "storage" then storageScreen()
elseif id == "updates" then updatesScreen()
elseif id == "apps" then appSettingsScreen()
elseif id == "connected" then connectedApps()
elseif id == "guide" then

if desk.d then
guideScreen()
else
GUIDE.active = 1
return "exit"
end
elseif id == "dock" then favouritesPicker()
elseif id == "developer" then developerScreen()
elseif id == "beta" then beta.page()
elseif id == "logout" then



if ui.confirm(target, "Remove account",
"Take " .. (account and account.name or "this account")
.. " off this Pocket? It will ask who it belongs to next.",
"Remove", "Back") then
sessionToken, betAccessToken, account = nil, nil, nil
device.last_name = ""
device.onboarding_complete = false
saveDevice()
disableDeviceLock()
return "exit"
end
elseif id == "close" then
if ui.confirm(target, "Close Pocket", "Shut down the Pocket app?",
"Close", "Back") then
running = false
return "exit"
end
end
end

if wanted then
for _, item in ipairs(SETTINGS_ACTIONS) do
if item.id == wanted then
openSetting(wanted)
return
end
end
end

local closed, scroll = false, {}
local function page(tabId, title)
return function(spec)
while running and (sessionToken or offline()) and not closed do
if not account then account = cachedProfile() end
local width = target.getSize()
ui.clear(target)
ui.header(target, title, account.name, util.formatClock())
local scene = ui.scene(target)
local y = 5
if tabId == "account" then
ui.portrait(target, 2, y, account.name, ui.theme.accent)
ui.wrappedText(target, 11, y, account.name, width - 11, 2, ui.theme.ink)
ui.text(target, 11, y + 2, account.personal_number and "Personal number"
or "Offline", ui.theme.muted)
ui.text(target, 11, y + 3, ui.truncate(tostring(account.personal_number
or ""), width - 11), ui.theme.ink)
y = y + 5
end


local shown = {}
for _, item in ipairs(SETTINGS_ACTIONS) do
if item.tab == tabId and (not item.only or item.only()) then
shown[#shown + 1] = item
end
end
scroll[tabId] = scroll[tabId] or { offset = 0 }
scene:list({ items = shown, top = y, bottom = ui.contentBottom(target) - 1,
pitch = 3, gap = 1, state = scroll[tabId], draw = function(item, _, at, room)
local danger = item.id == "logout"
local value, warn = settingValue(item.id)
scene:row(item.id, 2, at, room - 2, { title = item.label,
detail = item.hint, mark = danger and ui.theme.danger
or item.color or ui.theme.accent,
ink = danger and ui.theme.danger or ui.theme.ink,
right = value ~= "" and value or "\16",
rightInk = value ~= "" and (warn and ui.theme.warning
or ui.theme.accent) or ui.theme.muted })
end })
ui.tabBar(scene, target, spec.list, spec.active)
local action = scene:wait()
if action == "home" or action == "__terminate"
or (action or ""):match("^tab:") then
return action
end
if action ~= "__scroll" and openSetting(action) == "exit" then
closed = true
return "home"
end
end
return "home"
end
end

ui.runTabs({
title = "Settings",
list = { { id = "phone", label = "Phone" },
{ id = "apps", label = "Apps" },
{ id = "beta", label = "Beta Updates", short = "Beta" },
{ id = "account", label = "Account", short = "Me" } },
pages = { phone = page("phone", "Settings"), apps = page("apps", "Apps"),
beta = function(spec)
if not (running and (sessionToken or offline()) and not closed) then
return "home"
end
return beta.page(spec)
end,
account = page("account", "Account") },
running = function()
return running and (sessionToken or offline()) and not closed
end,
})
end






















local function messagesApp(action)
phone.refresh()
ui.runTabs({
list = { { id = "chats", label = "Chats" }, { id = "groups", label = "Groups" },
{ id = "phone", label = "Phone" } },
color = colors.green,
start = (action == "groups" or action == "phone") and action or "chats",
pages = { chats = function(spec) return messagesScreen(spec, "chats") end,
groups = function(spec) return messagesScreen(spec, "groups") end,
phone = phone.screen },
running = function() return running and sessionToken ~= nil end,
})
end

local function friendsApp(action)
if action == "urgent" then urgentScreen() return end

if action == "messages" then messagesApp() return end
ui.runTabs({
list = { { id = "people", label = "Friends" },
{ id = "urgent", label = "Urgent", short = "SOS" } },
color = colors.cyan,
start = "people",
pages = { people = friendsScreen, urgent = urgentScreen },
once = { urgent = true },
running = function() return running and sessionToken ~= nil end,
})
end

local function ticketsApp(action)
ui.runTabs({
list = { { id = "events", label = "Events" },
{ id = "mine", label = "My tickets", short = "Mine" } },
color = colors.orange,
start = action == "mine" and "mine" or "events",
pages = { events = eventsScreen, mine = myTicketsScreen },
running = function() return running and sessionToken ~= nil end,
})
end





local myIdApp
do
local ID_BLUE = colors.lightBlue

local function signUp(current)
local name = ui.input(target, "Name on your ID", {
hint = "As people know you", initial = current and current.name
or (account and account.name), allowSpace = true,
maxLength = 24, minLength = 2 })
if not name then return end
local pin = ui.pin(target, "Your PIN", true)
if not pin then return end
local asked, err = request("MYID_APPLY", { name = name, pin = pin }, true)
if asked then
ui.message(target, "success", "Asked for",
"The government confirms it at an Admin Terminal", 1.8)
else
ui.message(target, "error", "Not asked for", err, 1.8)
end
end


local function showCode(id)
while running do
local width, height = target.getSize()
ui.fill(target, 1, 1, width, height, ID_BLUE)
local middle = math.floor(height / 2) - 2
ui.portrait(target, math.floor((width - 8) / 2) + 1, middle - 5, id.name, colors.white)
ui.center(target, middle, ui.truncate(id.name, width - 2), colors.black, ID_BLUE)
ui.fill(target, 1, middle + 2, width, 3, colors.white)
ui.center(target, middle + 3, id.code, colors.black, colors.white)
ui.center(target, middle + 6, "MyID code", colors.blue, ID_BLUE)
local scene = ui.scene(target)
scene:button("done", 2, height - 2, width - 2, 2, "Done",
{ background = ui.theme.panel })
local action = scene:wait()
if action == "done" or action == "__terminate" then return end
end
end

local function idPage(spec)
while running and sessionToken do
local status, err = request("MYID_STATUS", {}, true)
local id = status and status.myid
local width = target.getSize()
ui.clear(target)
local bottom = ui.contentBottom(target)
ui.header(target, "Digital ID", account and account.name or "",
util.formatClock())
local scene = ui.scene(target)
if not status then
ui.wrappedText(target, 2, 5, tostring(err or "The Bank is not answering"),
width - 2, 3, ui.theme.muted)
elseif not id then
ui.empty(target, 5, bottom - 3, "No Digital ID yet", "It proves who you are, at a"
.. " till or a door. Visas need one.")
scene:button("signup", 2, bottom - 2, width - 2, 2, "Get a Digital ID",
{ background = ID_BLUE, foreground = colors.black })
else
local active = id.status == "active"
local color = active and ui.theme.success
or id.status == "pending" and ui.theme.warning or ui.theme.danger

ui.box(target, 2, 5, width - 2, 8, ID_BLUE)
ui.portrait(target, 4, 6, id.name, colors.white)
ui.wrappedText(target, 13, 6, id.name, width - 15, 2, colors.black, ID_BLUE)
ui.text(target, 13, 8, "MyID code", colors.blue, ID_BLUE)
ui.text(target, 13, 9, id.code, colors.black, ID_BLUE)
ui.fill(target, 2, 11, width - 2, 1, color)
ui.center(target, 11, active and "Confirmed"
or id.status == "pending" and "Not confirmed yet" or "Refused",
ui.inkOn(color), color)
ui.wrappedText(target, 2, 14, active and ("Since day "
.. tostring(id.confirmed_day))
or id.status == "pending" and "The government looks at it and tells you."
or tostring(id.reason or ""), width - 2, 2, ui.theme.muted)
if active then
scene:button("show", 2, bottom - 2, width - 2, 2, "Show my code",
{ background = ID_BLUE, foreground = colors.black })
elseif id.status ~= "pending" then
scene:button("signup", 2, bottom - 2, width - 2, 2, "Ask again",
{ background = ID_BLUE, foreground = colors.black })
end
end
ui.tabBar(scene, target, spec.list, spec.active, spec.color)
local action = scene:wait({ tickRate = 10 })
if action == "home" or action == "__terminate"
or (action or ""):match("^tab:") then
return action
end
if action == "signup" then
signUp(id)
elseif action == "show" and id then
showCode(id)
end
end
return "home"
end


local function taxPage(spec)
while running and sessionToken do
local filing = request("DECLARATION_STATUS", {}, true)
local demand = request("TAX_DEMAND_STATUS", {}, true)
demand = demand and demand.demand
local width = target.getSize()
ui.clear(target)
ui.header(target, "Tax", filing and filing.period
and ("Period " .. tostring(filing.period.period_id))
or "No open period", util.formatClock())
local scene = ui.scene(target)
local y = 5
if demand then
ui.text(target, 2, y, "Tax demand", ui.theme.warning)
ui.big(target, 2, y + 1, ui.amount(demand.amount, config.currency), ui.theme.ink)
ui.text(target, 2, y + 3, ui.truncate(tostring(demand.reason or ""),
width - 2), ui.theme.muted)
scene:button("demand", 2, y + 5, width - 2, 2, "Pay "
.. money(demand.amount), { background = ui.theme.success,
foreground = colors.black })
y = y + 8
end
local period = filing and filing.period
local filed = filing and filing.declaration
and filing.declaration.status == "submitted"
if not period and not demand then
ui.empty(target, y, ui.contentBottom(target), "Nothing to file",
"You are told when a tax period opens.")
elseif period then
scene:row("file", 2, y, width - 2, { title = "This period",
mark = filed and ui.theme.success or ui.theme.warning, right = "\16",
detail = filed and "Filed" or ("File by day " .. tostring(period.end_day)) })
end
ui.tabBar(scene, target, spec.list, spec.active, spec.color)
local action = scene:wait({ tickRate = 10 })
if action == "home" or action == "__terminate"
or (action or ""):match("^tab:") then
return action
end
if action == "file" then
taxScreen()
elseif action == "demand" and demand then
local pin = ui.pin(target, "Confirm tax payment", true)
if pin then
local paid, err = request("PAY_TAX_DEMAND", { pin = pin }, true)
if paid then
if account then account.balance = paid.balance end
ui.message(target, "success", "Tax settled",
money(demand.amount), 1.4)
else
ui.message(target, "error", "Not paid", err, 1.6)
end
end
end
end
return "home"
end

local PAGES = { id = true, visas = true, tax = true, countries = true }
function myIdApp(action)
ui.runTabs({
list = { { id = "id", label = "ID" },
{ id = "visas", label = "Visas" },
{ id = "tax", label = "Tax" },
{ id = "countries", label = "Countries", short = "Land" } },
color = ID_BLUE,
start = PAGES[action] and action or "id",
pages = { id = idPage, visas = visasScreen, tax = taxPage,
countries = customsScreen },
running = function() return running and sessionToken ~= nil end,
})
end
end






local function saveApps()
util.saveTable(appsFile, installed)
end

local function appPath(appId)
return fs.combine(appsDir, appId .. ".lua")
end

local function installedApp(appId)
for _, entry in ipairs(installed.list) do
if entry.app_id == appId then return entry end
end
return nil
end




local function forgetApp(appId)
for index = #installed.list, 1, -1 do
if installed.list[index].app_id == appId then
table.remove(installed.list, index)
end
end
saveApps()
end



local function removeApp(appId)
forgetApp(appId)
if fs.exists(appPath(appId)) then pcall(fs.delete, appPath(appId)) end
local kept = fs.combine(appsDir, appId .. ".dat")
if fs.exists(kept) then pcall(fs.delete, kept) end
end







local SCOPE_LABELS = {
name = "Your account name",
number = "Your personal number",
friends = "Who your friends are",
balance = "Your balance",
}

local function loginConsent(appName, scopes)
local width, height = target.getSize()

for row = height, 5, -1 do
ui.fill(target, 1, row, width, 1, colors.brown)
sleep(0.012)
end
while running and sessionToken do
ui.fill(target, 1, 1, width, height, colors.brown)
local fox = finder.icon("ext:FOXY")
if fox then ui.icon(target, math.floor((width - 4) / 2) + 1, 3, fox) end
ui.center(target, 6, "Sign in with Foxy", colors.white, colors.brown)
ui.center(target, 7, ui.truncate("to " .. appName, width - 2), colors.orange, colors.brown)
ui.text(target, 3, 9, "It will see", colors.lightGray, colors.brown)
local row = 10
for _, scope in ipairs(scopes) do
if row <= height - 6 then
ui.text(target, 3, row, "\7", colors.orange, colors.brown)
ui.text(target, 5, row,
ui.truncate(SCOPE_LABELS[scope] or scope,
width - 6), colors.white, colors.brown)
row = row + 1
end
end
local scene = ui.scene(target)
scene:button("yes", 2, height - 4, width - 2, 2, ui.truncate("Go on as "
.. account.name, width - 4),
{ background = colors.orange, foreground = colors.black })
scene:button("no", 2, height - 1, width - 2, 1, "Not now",
{ background = colors.brown, foreground = colors.lightGray })
local action = scene:wait({ tickRate = 5 })
if action == "yes" then return true end
if action == "no" or action == "__terminate" then return false end
end
return false
end


local function foxyLogin(appId, spec)
spec = type(spec) == "table" and spec or {}
local scopes = { "name" }
local seen = { name = true }
for _, scope in ipairs(type(spec.scopes) == "table" and spec.scopes or {}) do
if SCOPE_LABELS[scope] and not seen[scope] then
seen[scope] = true
scopes[#scopes + 1] = scope
end
end
local appName = ui.truncate(tostring(spec.name or appId), 18)
local status = request("FOXY_LOGIN_STATUS", { app_id = appId }, true)

if status and status.approved and #(status.scopes or {}) == #scopes then
local same = true
for index, scope in ipairs(scopes) do
if status.scopes[index] ~= scope then same = false end
end
if same then return status.profile end
end
if not loginConsent(appName, scopes) then return nil end
local approved, err = request("FOXY_LOGIN_APPROVE", {
app_id = appId, app_name = appName, scopes = scopes,
}, true)
if not approved then
ui.message(target, "error", "Could not sign in", err, 1.8)
return nil
end
ui.message(target, "success", "Signed in", appName, 0.9)
return approved.profile
end


connectedApps = function()
local state = { offset = 0 }
while running and sessionToken do
local width, height = target.getSize()
local listed = request("FOXY_LOGIN_LIST", {}, true)
local apps = listed and listed.apps or {}
ui.clear(target)
ui.header(target, "Connected Apps", #apps .. " signed in",
util.formatClock())
local scene = ui.scene(target)
if #apps == 0 then
ui.empty(target, 5, height - 2, "Nothing signed in",
"Apps you sign into with Foxy show up here, with what they"
.. " can see.")
end
scene:list({ items = apps, top = 5, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(app, _, y, room)
scene:row("revoke:" .. app.app_id, 2, y, room - 2, { avatar = app.app_name,
title = app.app_name, detail = "Sees " .. #app.scopes
.. (#app.scopes == 1 and " thing" or " things") })
end })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
local appId = action and action:match("^revoke:(.+)$")
if appId then
for _, app in ipairs(apps) do
if app.app_id == appId and ui.confirm(target,
"Sign out of " .. app.app_name,
"It will ask again next time.", "Sign out", "Keep") then
request("FOXY_LOGIN_REVOKE", { app_id = appId }, true)
end
end
end
end
end





local function appPin(appId, reason)
local pin = ui.pin(target, ui.truncate(tostring(reason or "Confirm"), 22),
true)
if not pin then return false end
local ok, err = request("PIN_CHECK", { app_id = appId, pin = pin }, true)
if not ok then
ui.message(target, "error", "Not unlocked", err or "Incorrect PIN", 1.4)
return false
end
return true
end





local function notificationConsent(appName)
appName = ui.truncate(tostring(appName or "That app"), 18)
while running and sessionToken do
local width, height = target.getSize()
local scene = ui.callout(target, { name = appName, title = appName
.. " wants to send you notifications", body = "Change it any time in App"
.. " Settings.", yes = { "yes", "Allow" },
no = { "no", "Not now" } })
local action = scene:wait({ tickRate = 5 })
if action == "yes" then return true end
if action == "no" or action == "__terminate" then return false end
end
return false
end



local function appNotifyPermission(appId, appName, ask)
local current = request("APP_PERMISSION_ASK",
{ app_id = appId, app_name = appName }, true)
local decided = current and current.permission
if decided and decided.notifications ~= "unset" then
return decided.notifications == "granted", decided
end
if not ask then return false, decided end
local allow = notificationConsent(appName)
local answered = request("APP_PERMISSION_ASK", {
app_id = appId, app_name = appName, allow = allow,
}, true)
return allow, answered and answered.permission
end





appUrgentCall = function(entry, spec)
spec = type(spec) == "table" and spec or {}
local accountId = spec.account_id and tostring(spec.account_id) or nil
if not accountId or accountId == "" then
ui.message(target, "warning", "Nobody to call",
"That app did not say who", 1.4)
return false
end
placeUrgentCall(ui.truncate(tostring(spec.name or "Contact"), 18),
accountId, entry.app_id)
return true
end





local function appPermissionScreen(app)
local current = app
while running and sessionToken do
local width, height = target.getSize()
local allowed = current.notifications == "granted"
ui.clear(target)
ui.header(target, current.app_name, "What it may do", util.formatClock())
local scene = ui.scene(target)
local function switch(id, y, title, detail, on, off)
scene:row(not off and id or nil, 2, y, width - 2, { title = title, detail = detail,
ink = off and ui.theme.muted or nil, on = on == true })
end
switch("notify", 5, "Notifications", allowed and "Banners at the top"
or "It cannot interrupt you", allowed)
switch("full", 8, "Fullscreen", not allowed and "Notifications first"
or "Takes over the screen", current.fullscreen, not allowed)
scene:button("forget", 2, height - 2, width - 2, 1, "Forget this app",
{ background = ui.theme.background, foreground = ui.theme.danger })
scene:button("back", 1, height, 8, 1, "< Apps",
{ background = ui.theme.panel })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "notify" then
local set = request("APP_PERMISSION_SET", {
app_id = current.app_id, notifications = not allowed,
}, true)
if set then current = set.permission end
elseif action == "full" then
local set = request("APP_PERMISSION_SET", {
app_id = current.app_id, fullscreen = not current.fullscreen,
}, true)
if set then current = set.permission end
elseif action == "forget" then
if ui.confirm(target, "Forget " .. current.app_name,
"It will ask again next time.", "Forget", "Keep") then
request("APP_PERMISSION_FORGET",
{ app_id = current.app_id }, true)
return
end
end
end
end

appSettingsScreen = function()
local state = { offset = 0 }
while running and sessionToken do
local width, height = target.getSize()
local listed = request("APP_PERMISSION_LIST", {}, true)
local apps = listed and listed.apps or {}
ui.clear(target)
ui.header(target, "App Settings",
#apps == 0 and "Nothing yet" or (#apps .. (#apps == 1 and " app" or " apps")),
util.formatClock())
local scene = ui.scene(target)
if #apps == 0 then
ui.empty(target, 5, height - 2, "No app has asked",
"When one wants to send you notifications it shows up here, and you can change"
.. " your mind at any time.")
end
scene:list({ items = apps, top = 5, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(app, _, y, room)
local allowed = app.notifications == "granted"
scene:row("open:" .. app.app_id, 2, y, room - 2, { avatar = app.app_name,
title = app.app_name, detail = allowed and (app.fullscreen
and "Banners and fullscreen" or "Banners") or app.notifications
== "denied" and "Blocked" or "Not answered",
right = allowed and "\7" or "", rightInk = ui.theme.success })
end })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
do
local appId = action and action:match("^open:(.+)$")
for _, app in ipairs(apps) do
if app.app_id == appId then appPermissionScreen(app) end
end
end
end
end







local function purchaseSheet(quote, appName)
while running and sessionToken do
local width, height = target.getSize()
ui.clear(target)

local every = quote.period and (quote.every_days or 1) or nil
local scene = ui.callout(target, { big = ui.amount(quote.amount, config.currency),
kicker = every and util.everyText(every):gsub("^%l", string.upper) or "In " .. appName,
title = quote.name, body = "To " .. quote.seller .. ", tax " .. money(quote.tax)
.. (every and ". Until you cancel it." or "."),
yes = { "buy", quote.period and "Subscribe" or "Buy" }, no = { "no", "Not now" } })
local action = scene:wait({ tickRate = 5 })
if action == "buy" then return true end
if action == "no" or action == "__terminate" then return false end
end
return false
end

local function appPurchase(entry, spec)
spec = type(spec) == "table" and spec or {}
local productId = tostring(spec.id or spec.product_id or "")
if productId == "" then
ui.message(target, "warning", "Nothing to buy",
"That app did not say what", 1.4)
return false
end
local ask = {
app_id = entry.app_id,
product_id = productId,
name = spec.name or productId,
amount = spec.amount,
period = spec.period,
every_days = spec.every_days,
target = spec.target,
}
local quote, err = request("APP_PURCHASE_QUOTE", ask, true)
if not quote then
ui.message(target, "error", "Cannot buy that", err, 1.8)
return false
end
if not purchaseSheet(quote, entry.name) then return false end
local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return false end
ask.pin = pin
local bought, buyError = request("APP_PURCHASE", ask, true)
if not bought then
ui.message(target, "error", "Not bought", buyError, 2)
return false
end
ui.message(target, "success", quote.period and "Subscribed" or "Bought",
money(bought.paid) .. " paid", 1.2)
refreshSummary(true)
return true
end











local transferIntent, transferMoved














local function appHeader(appId)
local ok, body = pcall(util.readFile, appPath(appId))
return ok and type(body) == "string" and body or nil
end

local function declaredActions(appId)
local body = appHeader(appId)
if not body then return {} end
local found = {}
for line in body:sub(1, 2000):gmatch("[^\r\n]+") do
local id, label, hint = line:match(
"^%-%-%s*PUMPE APP ACTION:%s*([%w_]+)%s*|%s*([^|]+)|?(.*)$")
if id and #found < 8 then
found[#found + 1] = {
id = id,
label = util.trim(label),
hint = util.trim(hint or ""),
}
end
end
return found
end

local function declaredBank(appId)
local body = appHeader(appId)
if not body then return nil end
local name = body:sub(1, 400):match("%-%-%s*PUMPE BANK APP:%s*([^\r\n]+)")
return name and util.trim(name) or nil
end




local function bankList(exceptAppId)
local list = {}
if account and account.bank_account_id and exceptAppId ~= "FOXY" then
list[#list + 1] = {
id = "FOXY",
name = account.bank_name or config.bank_name or "Foxy",
account_id = account.bank_account_id,
balance = account.balance,
open = not account.bank_closed,
}
end
for _, entry in ipairs(installed.list) do



local bankName = entry.app_id ~= exceptAppId and entry.app_id ~= "FOXY"
and (entry.bank_name or declaredBank(entry.app_id)) or nil
if bankName then
list[#list + 1] = {
id = entry.app_id, name = bankName, app = entry.name,
open = true,
}
end
end
return list
end



local function fastTransfer(spec)
if not sessionToken then return nil, "Sign in first" end
local wanted = tostring(spec.account_id or ""):gsub("%D", "")
if #wanted ~= 16 then return nil, "That is not an Account ID" end
local quote, quoteError = request("BANK_TRANSFER_QUOTE",
{ bank_account_id = wanted }, true)
if not quote then return nil, quoteError end

local scene = ui.callout(target, { big = ui.amount(quote.amount, config.currency),
color = ui.theme.warning, kicker = "From " .. (account.bank_name or config.bank_name
or "Foxy") .. " to", title = quote.name .. " at " .. quote.bank_name,
body = "All of it goes, and your Foxy bank closes until you move money back.",
yes = { "go", "Move it all", ui.theme.danger }, no = { "no", "Not now" } })
if scene:wait({ tickRate = 5 }) ~= "go" then return nil, "Cancelled" end

local pin = ui.pin(target, "Confirm with PIN", true)
if not pin then return nil, "Cancelled" end
local moved, moveError, code = request("BANK_TRANSFER_CONFIRM",
{ bank_account_id = quote.bank_account_id, pin = pin }, true)
if not moved then return nil, moveError, code end
refreshSummary(true)
return { moved = moved.moved, bank_name = moved.bank_name }
end






local MAX_APP_STORE_BYTES = 8 * 1024


local webClient

local function appStorePath(appId)
return fs.combine(appsDir, appId .. ".dat")
end

local function appStoreSave(appId, value)
if type(value) ~= "table" then return false end
local body = textutils.serialize(value)
if type(body) ~= "string" or #body > MAX_APP_STORE_BYTES then
return false, "That is too big to keep on the phone"
end
if not fs.exists(appsDir) then fs.makeDir(appsDir) end
local ok = pcall(util.writeFile, appStorePath(appId), body)
return ok == true
end

local function appStoreLoad(appId)
return util.loadTable(appStorePath(appId), {})
end


















local webpage = {}
local webDir = fs.combine(ROOT, "web")



function webpage.sweep()
if fs.exists(webDir) then pcall(fs.delete, webDir) end
end

function webpage.environment(api)
return {
api = api,
assert = assert, error = error, ipairs = ipairs, pairs = pairs,
next = next, pcall = pcall, select = select, tonumber = tonumber,
tostring = tostring, type = type, unpack = unpack,
setmetatable = setmetatable,
math = math, string = string, table = table,
sleep = sleep, colors = colors,
os = { time = os.time, day = os.day, clock = os.clock,
epoch = os.epoch },
}
end



function webpage.ui()
local safe = {}
for key, value in pairs(ui) do
if key ~= "pin" and key ~= "setIdleLock"
and key ~= "setBackgroundTask" then
safe[key] = value
end
end
return safe
end

function webpage.api(domain)
return {
ui = webpage.ui(),
util = util,
target = target,
colors = colors,
money = money, currency = config.currency,
domain = domain,
running = function() return running and sessionToken ~= nil end,










login = function(spec)
spec = type(spec) == "table" and spec or {}
return foxyLogin("WEB-" .. tostring(domain), {
name = tostring(spec.name or domain),
scopes = { "name" },
})
end,







data = function(action, payload)
local verb = string.upper(tostring(action or ""))
if verb ~= "PUT" and verb ~= "LIST" and verb ~= "READ"
and verb ~= "DELETE" and verb ~= "REACT" then
return nil, "A page can PUT, LIST, READ, DELETE or REACT",
"BAD_ACTION"
end
local scoped = {}
for key, value in pairs(type(payload) == "table" and payload
or {}) do
scoped[key] = value
end
scoped.app_id = "WEB-" .. tostring(domain)
scoped.audience = nil
if verb == "PUT" and scoped.private and account then
scoped.audience = { account.account_id }
end
scoped.private = nil
return request("APP_DATA_" .. verb, scoped, true)
end,
}
end




function webpage.run(domain, source)
local path = fs.combine(webDir, tostring(domain) .. ".lua")
if not fs.exists(webDir) then fs.makeDir(webDir) end
if not pcall(util.writeFile, path, source) then
ui.message(target, "error", "No room for it",
"This Pocket has no space to open a page", 2)
return
end
local body = util.readFile(path)
local api = webpage.api(domain)
local built, err = load(tostring(body or ""), "@" .. tostring(domain),
"t", webpage.environment(api))
if not built then
pcall(fs.delete, path)
ui.message(target, "error", "This page is broken",
ui.truncate(tostring(err), 60), 2.4)
return
end
local ok, result = pcall(built)
pcall(fs.delete, path)
if ok and type(result) == "function" then
ok, result = pcall(result, api)
end
if not ok then
ui.message(target, "error",
ui.truncate(tostring(domain), 12) .. " stopped",
ui.truncate(tostring(result), 60), 2.4)
end
end




function webpage.browse(domain)
domain = string.lower(util.trim(tostring(domain or "")))
if domain == "" then return end
if offline() then
ui.message(target, "warning", "Modem is off",
"Turn it on in Settings", 1.4)
return
end



if domain:match("%.shop$") then return webpage.shop(domain) end
webClient = webClient or net.client({
protocol = config.web_protocol or "PUMPE_WEB_V1",
hostname = config.web_hostname or "INTERNET_SERVER",
})
local found, err, code = webClient:request("WEB_SITE",
{ domain = domain }, 6)
if not found then
ui.message(target, "error",
code == "NO_SUCH_DOMAIN" and "No such site" or "Cannot reach it",
err or "No Internet Server is running", 2.4)
return
end
if found.needs_update then
ui.message(target, "warning", ui.truncate(domain, 12),
"Made before the new web. Its owner has to publish it again.",
2.6)
return
end
if found.preparing then
local width, height = target.getSize()
ui.clear(target)
ui.header(target, ui.truncate(domain, 14), "Preparing",
util.formatClock())
ui.empty(target, 5, height - 2, "Not open yet", tostring(found.owner_name
or "Somebody") .. " is still building it. Come back soon.")
local scene = ui.scene(target)
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.panel })
scene:wait({ tickRate = 5 })
return
end
webpage.run(domain, tostring(found.source or ""))
end

local function runInstalledApp(entry, wantedAction)


local loader, loadError
if type(entry.body) == "string" then
loader, loadError = load(entry.body, "@" .. tostring(entry.domain
or entry.app_id), "t")
else
loader, loadError = loadfile(appPath(entry.app_id))
end
if not loader then
ui.message(target, "error", entry.name .. " is damaged",
"Reinstall it from the App Browser", 2)
return
end
local built, factory = pcall(loader)
if not built or type(factory) ~= "function" then
ui.message(target, "error", entry.name .. " will not start",
"That app is not built for this Pocket", 2)
return
end
local ok, err = pcall(factory, {
ui = ui, util = util, target = target, config = config,
colors = colors, money = money, currency = config.currency,



request = function(action, payload, silent)
local scoped = {}
for key, value in pairs(type(payload) == "table" and payload or {}) do
scoped[key] = value
end
scoped.app_id = entry.app_id
return request(action, scoped, silent)
end,
account = function() return account end,
refresh = function() return refreshSummary(true) end,
running = function()
return running and (sessionToken ~= nil or offline())
end,


login = function(spec) return foxyLogin(entry.app_id, spec) end,

pin = function(reason) return appPin(entry.app_id, reason) end,


notifications = {
ask = function()
return (appNotifyPermission(entry.app_id, entry.name, true))
end,
allowed = function()
return (appNotifyPermission(entry.app_id, entry.name, false))
end,
send = function(spec)
spec = type(spec) == "table" and spec or {}
return request("APP_NOTIFY", {
app_id = entry.app_id,
account_id = spec.account_id,
title = spec.title, body = spec.body,
style = spec.style,
}, true)
end,
},

call = function(spec) return appUrgentCall(entry, spec) end,



position = function() return net.locate(1) end,



screens = function()
local found = {}
if type(peripheral) ~= "table" or not peripheral.getNames then
return found
end
for _, name in ipairs(peripheral.getNames()) do
local monitor = peripheral.getType(name) == "monitor"
and peripheral.wrap(name)
if monitor and monitor.isColor and monitor.isColor() then
pcall(monitor.setTextScale, 0.5)
if ui.customerScreen then ui.customerScreen(name) end
local drawable = {}
for _, method in ipairs({ "write", "blit", "clear",
"clearLine", "setCursorPos", "getCursorPos",
"setCursorBlink", "getSize", "isColor", "isColour",
"setTextColor", "setTextColour", "setBackgroundColor",
"setBackgroundColour", "getTextColor", "getTextColour",
"getBackgroundColor", "getBackgroundColour", "scroll" }) do
drawable[method] = monitor[method]
end
found[#found + 1] = drawable
end
end
return found
end,



purchase = function(spec) return appPurchase(entry, spec) end,
entitlements = function()
local owned = request("APP_ENTITLEMENTS",
{ app_id = entry.app_id }, true)
return owned and owned.entitlements or {}
end,
cancel = function(productId)
return request("APP_SUBSCRIPTION_CANCEL", {
app_id = entry.app_id, product_id = tostring(productId or ""),
}, true) ~= nil
end,



banks = function() return bankList(entry.app_id) end,
transfer = function(spec)
return fastTransfer(type(spec) == "table" and spec or {})
end,


handoff = function(spec)
spec = type(spec) == "table" and spec or {}
if transferIntent then return nil, "Already moving money" end
local other = installedApp(tostring(spec.bank or ""))
if not other then return nil, "That bank is not installed" end
transferIntent = {
app_id = other.app_id,
bank_account_id =
tostring(spec.account_id or ""):gsub("%D", ""),
bank_name = tostring(spec.bank_name or "your bank"),
}
transferMoved = nil
local ranOk = pcall(runInstalledApp, other)
transferIntent = nil
local moved = transferMoved
transferMoved = nil
if not ranOk then return nil, "That bank stopped" end
if not moved then return nil, "Nothing was moved" end
return { moved = moved }
end,

intent = function()
if not transferIntent
or transferIntent.app_id ~= entry.app_id then
return nil
end
return {
bank_account_id = transferIntent.bank_account_id,
bank_name = transferIntent.bank_name,
}
end,
transferred = function(amount)
if transferIntent and transferIntent.app_id == entry.app_id then
transferMoved = tonumber(amount) or 0
end
end,



web = function(action, payload)
if offline() then return nil, "Modem is off", "MODEM_OFF" end
webClient = webClient or net.client({
protocol = config.web_protocol or "PUMPE_WEB_V1",
hostname = config.web_hostname or "INTERNET_SERVER",
})
return webClient:request(tostring(action), payload or {}, 6)
end,


browse = function(domain) return webpage.browse(domain) end,




vercode = {
send = function()
return request("VERCODE_SEND", { app_id = entry.app_id }, true)
end,
check = function(code)
return request("VERCODE_CHECK", { app_id = entry.app_id,
code = tostring(code or "") }, true)
end,
ask = function(title)
local sent, sendError = request("VERCODE_SEND",
{ app_id = entry.app_id }, true)
if not sent then return nil, sendError end
for _ = 1, 3 do
local typed = ui.input(target, title or "Your code", {
hint = "From " .. ui.truncate(tostring(sent.publisher), 12)
.. " in Messages", mode = "integer", maxLength = 6 })
if not typed then return nil, "Cancelled" end
local ok, err, code = request("VERCODE_CHECK", {
app_id = entry.app_id, code = typed }, true)
if ok then return true end
ui.message(target, "error", "Not that code", err, 1.2)
if code == "VERCODE_LOCKED" or code == "VERCODE_EXPIRED" then
return nil, err
end
end
return nil, "Too many tries"
end,
},



mail = {
send = function(spec)
spec = type(spec) == "table" and spec or {}
return request("MAIL_APP_SEND", {
app_id = entry.app_id, from = spec.from, to = spec.to,
subject = spec.subject, body = spec.body,
}, true)
end,
},

save = function(value) return appStoreSave(entry.app_id, value) end,
load = function() return appStoreLoad(entry.app_id) end,




bank = function(action, payload)


if offline() then return nil, "Modem is off", "MODEM_OFF" end
local client = net.client({
protocol = config.tpb_protocol or "PUMPE_TPB_V1",
hostname = "TPBANK_" .. entry.app_id,
})
return client:request(tostring(action), payload or {}, 6)
end,



action = function() return wantedAction end,
app_id = entry.app_id,








music = (entry.app_id == "MUSIC" or entry.app_id == "RADIO"
or entry.app_id == "ARTISTS") and net.musicApi
and net.musicApi(config,
function() return sessionToken end, offline, function()
local where = request("MUSIC_WHERE", {}, true)
return where and where.computer_id or nil
end, desk.musicServer) or nil,

musicui = entry.app_id == "MUSIC" and (function()
local found, lib = pcall(require, "lib.musicui")
return found and lib or nil
end)() or nil,
cloud = (entry.app_id == "CLOUD" or entry.app_id == "ARTISTS") and net.cloud
and net.cloud.api
and net.cloud.api(function(action, payload)
local scoped = {}
for key, value in pairs(type(payload) == "table" and payload or {}) do
scoped[key] = value
end
scoped.app_id = entry.app_id
return request(action, scoped, true)
end, config.cloud_protocol or "PUMPE_CLOUD_V1", offline, "/downloads") or nil,


shop_store = entry.shop_store,
domain = entry.domain,


desktop = desk.d and { kiosk = function(on) return desk.d.kiosk(on) end } or nil,
})
if not ok then
ui.message(target, "error", entry.name .. " stopped",
ui.truncate(tostring(err), 60), 2.2)
end
refreshSummary(true)
end





local appClient

local function appServer()
if not appClient then
appClient = net.client({
protocol = config.app_protocol,
hostname = config.app_hostname,
})
end
return appClient
end

local function storeRequest(action, payload, silent, timeout)


if offline() then
if not silent then
ui.message(target, "warning", "Modem is off",
"Turn it on in Settings", 1.4)
end
return nil, "Modem is off", "MODEM_OFF"
end
payload = payload or {}

if action == "APP_LIST" then payload.release = config.version end
local result, err, code = appServer():request(action, payload, timeout)
if not result and not silent then
ui.message(target, "error", "App Server offline",
err or "Nobody is hosting apps", 1.8)
end
return result, err, code
end











function developerScreen()
local devDir = "/apps"
local state = { offset = 0 }
if type(device.published) ~= "table" then
device.published = {}

local old = util.loadTable(fs.combine(ROOT, "service_kiosk_device.dat"), {})
for name, appId in pairs(type(old.published) == "table" and old.published or {}) do
device.published[name] = { id = appId,
kind = (old.published_kinds or {})[name] or "app" }
end
saveDevice()
end
while running and sessionToken do
local mine = request("DEV_MINE", {}, true)
local width, height = target.getSize()
ui.clear(target)
local scene = ui.scene(target)
local files = {}
if mine and mine.developer_id and fs.exists(devDir) and fs.isDir(devDir) then
for _, name in ipairs(fs.list(devDir)) do
if name:sub(-4) == ".lua" and not fs.isDir(fs.combine(devDir, name)) then
files[#files + 1] = name
end
end
table.sort(files)
end
if not mine or not mine.developer_id then
ui.header(target, "Dev Mode", "Apps and games", util.formatClock())
ui.empty(target, 5, height - 5, "Make your own", "Publish apps to the App Browser and"
.. " games to a CCG, as your Foxy Account.")
scene:button("register", 2, height - 3, width - 2, 2, "Become a developer",
{ background = colors.purple, foreground = colors.white })
else
ui.header(target, "Dev Mode", #files .. (#files == 1 and " file in " or " files in ")
.. devDir, util.formatClock())
if #files == 0 then
ui.empty(target, 5, height - 2, "No files yet", "Put a .lua file in " .. devDir
.. ". An app returns a function, a game returns a table.")
end
scene:list({ items = files, top = 5, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(name, index, y, room)
local out = device.published[name]
scene:row("file:" .. index, 2, y, room - 2, { title = name, icon = out
and out.icon, mark = not (out and out.icon) and colors.purple or nil,
detail = out and ((out.kind == "game" and "Game" or "App")
.. ", published") or "Not published",
right = out and "Update" or "Publish", rightInk = ui.theme.accent })
end })
end
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 3 })
if action == "back" or action == "__terminate" then return end
if action == "register" then
local pin = ui.pin(target, "Your PIN", true)
if pin then
local made, err = request("DEV_REGISTER", { pin = pin }, true)
if made then
pcall(fs.makeDir, devDir)
ui.message(target, "success", made.existing and "Welcome back"
or "You're a developer", "Put your app in " .. devDir, 2)
else
ui.message(target, "error", "Not registered", err, 1.8)
end
end
end
local name = files[tonumber(action and action:match("^file:(%d+)$")) or 0]
if name then
local out = device.published[name]
local kind = out and out.kind
out = out or {}
local fields = {
{ id = "title", label = "Name", value = out.title, maxLength = 18, minLength = 2 },
{ id = "about", label = "One line about it", value = out.about, maxLength = 80,
optional = true },
}
if not kind then
table.insert(fields, 1, { id = "kind", label = "It is", kind = "choice",
options = { { id = "app", label = "An app" }, { id = "game",
label = "A CCG game" } } })
end
local filled = ui.form(target, { title = out.id and "Update it" or "Publish it",
hint = name, submit = "Next", fields = fields })
kind = kind or filled and filled.kind
local title, about = filled and filled.title, filled and (filled.about or "")
local body = about and util.readFile(fs.combine(devDir, name))
if about and not body then
ui.message(target, "error", "Cannot read it", name, 1.6)
elseif body then



local icon = out and out.icon or (util.appIcon and util.appIcon(body))
if ui.iconCreator and ui.confirm(target, "Icon", icon
and "Keep its icon, or paint a new one?"
or "Paint the icon it has on the Home Screen?", "Paint",
icon and "Keep" or "Skip") then
icon = ui.iconCreator(target, icon, title) or icon
end
if icon and util.withIcon then body = util.withIcon(body, icon) end
local published, err = storeRequest("APP_PUBLISH", {
developer_id = mine.developer_id,
developer_token = mine.developer_token,
app_id = out and out.id, kind = kind, name = title,
description = about, body = body,
}, true)
if published then
device.published[name] = { id = published.app.app_id,
kind = published.app.kind or kind, icon = icon, title = title,
about = about }
saveDevice()
ui.message(target, "success", kind == "game"
and "In the Game Browser" or "In the App Browser",
title .. "  v" .. tostring(published.app.version), 2)
else
ui.message(target, "error", "Not published", err, 2)
end
end
end
end
end

local function fetchApp(app, progress)
local chunks, offset = {}, 0
local size = tonumber(app.size) or 0
while offset < size do
local chunk, err = storeRequest("APP_CHUNK", {
app_id = app.app_id, offset = offset,
limit = config.app_chunk_size,
}, true)
if not chunk or type(chunk.data) ~= "string" or #chunk.data == 0 then
return nil, err or "The App Server went quiet", "DOWNLOAD"
end
chunks[#chunks + 1] = chunk.data
offset = chunk.next_offset
if progress then progress(offset, size) end
util.cooperativeYield()
end
local body = table.concat(chunks)
if #body ~= size or util.checksum(body) ~= app.checksum then
return nil, "The download was damaged", "DAMAGED"
end
return body
end




local function keepApp(app, body)
if not fs.exists(appsDir) then fs.makeDir(appsDir) end
local path = appPath(app.app_id)
local fresh = path .. ".new"
local roomy, roomError = pcall(util.writeFile, fresh, body)
pcall(fs.delete, fresh)
if not roomy then return false, roomError end
local written, writeError = pcall(util.writeFile, path, body)
if not written then return false, writeError end
local record = {
app_id = app.app_id, name = app.name, version = app.version,
author = app.author, description = app.description,



bank_name = app.bank_name,
actions = declaredActions(app.app_id),

icon = util.appIcon and util.appIcon(body:sub(1, 2000)) or false,
}
for index, entry in ipairs(installed.list) do
if entry.app_id == app.app_id then
installed.list[index] = record
saveApps()
return true
end
end
installed.list[#installed.list + 1] = record
saveApps()
return true
end





prioritize.LAST = { FOXY = 2, MAIL = 1 }
function prioritize.makeRoom(needed)
if device.prioritize_updates == false or type(fs.getFreeSpace) ~= "function" then
return
end
local short = (tonumber(needed) or 0) + 12288 - (fs.getFreeSpace(ROOT) or 0)
if short <= 0 then return end
local candidates = {}
for _, entry in ipairs(installed.list) do
local path = appPath(entry.app_id)
if fs.exists(path) then
candidates[#candidates + 1] = { entry = entry, size = fs.getSize(path) }
end
end
table.sort(candidates, function(a, b)
local lastA, lastB = prioritize.LAST[a.entry.app_id] or 0,
prioritize.LAST[b.entry.app_id] or 0
if lastA ~= lastB then return lastA < lastB end
return a.size > b.size
end)
device.prioritized = device.prioritized or {}
for _, candidate in ipairs(candidates) do
if short <= 0 then break end
local entry = candidate.entry
pcall(fs.delete, appPath(entry.app_id))
for index = #installed.list, 1, -1 do
if installed.list[index].app_id == entry.app_id then
table.remove(installed.list, index)
end
end
device.prioritized[#device.prioritized + 1] = { app_id = entry.app_id,
name = entry.name }
short = short - candidate.size
end
saveApps()
saveDevice()
end




function prioritize.restore(force)
if type(device.prioritized) ~= "table" or #device.prioritized == 0
or offline() then
return {}
end
local now = os.clock()
if not force and prioritize.tried and now - prioritize.tried < 60 then return {} end
prioritize.tried = now
local listed = storeRequest("APP_LIST", {}, true, 2)
if not listed or type(listed.apps) ~= "table" then return {} end
local byId = {}
for _, app in ipairs(listed.apps) do byId[app.app_id] = app end
local waiting, still = {}, {}
for _, wanted in ipairs(device.prioritized) do
local app = byId[wanted.app_id]
if app and not installedApp(app.app_id) then
waiting[#waiting + 1] = app
elseif not app then


still[#still + 1] = wanted
end
end
table.sort(waiting, function(a, b)
local firstA, firstB = prioritize.LAST[a.app_id] or 0, prioritize.LAST[b.app_id] or 0
if firstA ~= firstB then return firstA > firstB end
return (a.size or 0) < (b.size or 0)
end)
local back = {}
for _, app in ipairs(waiting) do
local free = type(fs.getFreeSpace) == "function" and fs.getFreeSpace(ROOT) or math.huge
local body = free >= (app.size or 0) + 16384 and fetchApp(app) or nil
if body and keepApp(app, body) then
back[#back + 1] = tostring(app.name)
else
still[#still + 1] = { app_id = app.app_id, name = app.name }
end
end
device.prioritized = still
saveDevice()
return back
end


local function installApp(app)
local width, height = target.getSize()


local most = tonumber(config.max_apps_installed) or 30
if #installed.list >= most and not installedApp(app.app_id) then
ui.message(target, "warning", most .. " apps is the most",
"Remove an app to add another", 2)
return false
end
ui.clear(target)
ui.header(target, "Installing", app.name, util.formatClock())
local barWidth = width - 6
local body, err, code = fetchApp(app, function(offset, size)
local filled = math.floor(barWidth * offset / math.max(1, size))
ui.fill(target, 4, 11, barWidth, 1, ui.theme.panel)
ui.fill(target, 4, 11, math.max(0, filled), 1, ui.theme.accent)
ui.center(target, 9, math.floor(offset / math.max(1, size) * 100)
.. "%", ui.theme.ink)
end)
if not body then
if code == "DAMAGED" then
ui.message(target, "error", "Download was damaged",
"Nothing was installed", 1.8)
else
ui.message(target, "error", "Download stopped", err, 1.8)
end
return false
end
local kept, keepError = keepApp(app, body)
if not kept then

local free = type(fs.getFreeSpace) == "function" and fs.getFreeSpace(ROOT) or nil
if free and free < #body + 8192 then
ui.message(target, "error", "No room on this Pocket",
"Remove something first", 1.8)
else
ui.message(target, "error", "Could not save it", ui.truncate(tostring(keepError
or "The file could not be written"), 60), 2.4)
end
return false
end

if beta.isBeta(config.version) and beta.APP_FILES[app.app_id] then
pcall(beta.syncApps)
end

ui.clear(target)
ui.header(target, "Installed", app.name, util.formatClock())
local midX, midY = math.floor(width / 2) - 2, 10
for step = 1, 5 do
if step <= 2 then
ui.fill(target, midX + step - 1, midY + step - 1, 1, 1,
ui.theme.success)
else
ui.fill(target, midX + step - 1, midY + 4 - step, 1, 1,
ui.theme.success)
end
sleep(0.07)
end
ui.center(target, midY + 4, "Ready on your Home Screen", ui.theme.muted)
sleep(0.8)
return true
end

local function appDetail(app, mine)
while running do
local width, height = target.getSize()
local here = installedApp(app.app_id)
ui.clear(target)
ui.header(target, app.name, "By " .. (app.author or "Unknown"),
util.formatClock())
local icon = app.icon or (here and here.icon) or nil
if icon and ui.icon then ui.icon(target, 2, 5, icon) end
local left = icon and ui.icon and 8 or 2
ui.text(target, left, 5, "Version " .. tostring(app.version), ui.theme.ink)
ui.text(target, left, 6, math.ceil((app.size or 0) / 1024) .. " KiB"
.. (here and here.version == app.version and ", installed" or here
and ", update ready" or ""), ui.theme.muted)
ui.wrappedText(target, 2, 8, app.description or "No description", width - 2,
height - 14, ui.theme.ink)
local scene = ui.scene(target)
if here and here.version == app.version then
scene:button("open", 2, height - 4, width - 2, 2, "Open",
{ background = ui.theme.success, foreground = colors.black })
scene:button("remove", 2, height - (mine and 2 or 1), width - 2, 1,
"Remove from this Pocket",
{ background = ui.theme.background, foreground = ui.theme.muted })
else
scene:button("get", 2, height - (mine and 4 or 2), width - 2, 2,
here and "Update" or "Get", { background = ui.theme.accent,
foreground = ui.theme.accentInk or colors.black })
end
if mine then
scene:button("unpublish", 2, height - 1, width - 2, 1, "Delete from the store",
{ background = ui.theme.background, foreground = ui.theme.danger })
end
scene:button("back", 1, height, 8, 1, "< Apps",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "get" then
local fresh = not here
if installApp(app) then

if fresh then opening.pop = "ext:" .. tostring(app.app_id) end
return true
end
elseif action == "open" then
runInstalledApp(here)
elseif action == "remove" then
if ui.confirm(target, "Remove " .. app.name,
"It stays in the store.", "Remove", "Keep") then
removeApp(app.app_id)
return true
end
elseif action == "unpublish" then
if ui.confirm(target, "Delete " .. app.name,
"Nobody will be able to download it.", "Delete", "Keep") then
local gone, err = storeRequest("APP_DELETE", {
app_id = app.app_id,
developer_id = mine.developer_id,
developer_token = mine.developer_token,
}, true)
if gone then
removeApp(app.app_id)
ui.message(target, "success", "Deleted", app.name, 1.2)
return true
end
ui.message(target, "error", "Not deleted", err, 1.8)
end
end
end
end







function webpage.shop(domain)
local found, err, code = request("SHOP_SITE", { domain = domain }, true)
if not found then
ui.message(target, "error", code == "NO_SUCH_SITE" and "No such shop"
or "Cannot reach it", err or "The Bank did not answer", 2)
return
end
if not found.open then
ui.message(target, "error", ui.truncate(tostring(found.company_name
or domain), 20) .. " is closed", "Come back soon", 2)
return
end
local body
if installedApp("SHOP") then body = util.readFile(appPath("SHOP")) end
if not body then
local info = storeRequest("APP_INFO", { app_id = "SHOP" }, true)
body = info and info.app and fetchApp(info.app)
end
if not body then
ui.message(target, "error", "Cannot open it",
"No App Server is running", 2)
return
end
opening.play("ext:SHOP", { color = colors[tostring(found.color)]
or colors.orange, glyph = "$", name = found.domain })
runInstalledApp({ app_id = "SHOP", name = tostring(found.company_name
or domain), body = body, shop_store = found.company_id,
domain = found.domain })
end




function webpage.retireShopApps()
local retired, saved = 0, {}
for index = #installed.list, 1, -1 do
local entry = installed.list[index]
local companyId = tostring(entry.app_id):match("^SA%-(.+)$")
if companyId then
local site = not offline() and request("SHOP_SITE",
{ company_id = companyId }, true) or nil
removeApp(entry.app_id)
retired = retired + 1
if site and site.domain then saved[#saved + 1] = site.domain end
end
end
if retired == 0 then return end
if #saved > 0 then
local internet = appStoreLoad("NET")
internet.bookmarks = type(internet.bookmarks) == "table"
and internet.bookmarks or {}
for _, domain in ipairs(saved) do
local known = false
for _, mark in ipairs(internet.bookmarks) do
if mark == domain then known = true end
end
if not known then table.insert(internet.bookmarks, 1, domain) end
end
appStoreSave("NET", internet)
end
ui.message(target, "success", "Shop Apps are websites now", #saved > 0
and (table.concat(saved, ", ") .. " saved in Internet")
or "Find the stores in Shop", 2.4)
end





beta.APP_FILES = { FOXY = "foxy.lua", MAIL = "foxmail.lua", COMPANY = "company.lua",
SHOP = "shop.lua", NET = "internet.lua", WC = "wc.lua", INVT = "invt.lua",
BUCK = "buckapp.lua", REVO = "revolution.lua", YAP = "yap.lua",
CLOUD = "foxycloud.lua", MUSIC = "music.lua", RADIO = "radio.lua",
ARTISTS = "artists.lua" }



function beta.manifest()
if not beta.isBeta(config.version) or offline() then return nil end
local okLib, update = pcall(require, "lib.update")
local url = tostring(config.beta_manifest_url or "")
if not okLib or type(update) ~= "table" or url == "" then return nil end
local manifest = update.fetchManifest(url, update.PUBLISHED_FILES, "beta",
update.PUBLISHED_OPTIONAL)
if not manifest or manifest.version ~= config.version then return nil end
return manifest, update, url
end




function beta.fetchApp(appId)
local manifest, update, url = beta.manifest()
if not manifest then return nil end
for _, file in ipairs(manifest.files) do
if file.path == beta.APP_FILES[appId] then
local body = update.fetchFile(url, file, manifest.version)
if type(body) ~= "string" then return nil end
return body, { app_id = appId, author = "Foxy",
name = body:match("^%-%- PUMPE APP: ([^\n]+)") or appId }, file.checksum
end
end
end

function beta.syncApps()
local manifest, update, url = beta.manifest()
if not manifest then return end
local byPath = {}
for _, file in ipairs(manifest.files) do byPath[file.path] = file end
local changed = false
for _, entry in ipairs(installed.list) do
local file = byPath[beta.APP_FILES[entry.app_id] or ""]
if file and (entry.beta ~= config.version or entry.beta_sum ~= file.checksum) then
local body = update.fetchFile(url, file, manifest.version)
if body and pcall(util.writeFile, appPath(entry.app_id), body) then
entry.beta, entry.beta_sum = config.version, file.checksum
entry.actions = declaredActions(entry.app_id)
entry.icon = util.appIcon and util.appIcon(body:sub(1, 2000)) or false
changed = true
end
end
end
if changed then saveApps() end
end









appBrowser = function(wanted)

local mine = request("DEV_MINE", {}, true)
local everything, reload = {}, true
local latest, trending = {}, {}
local turn = { latest = 1, trending = 1 }


local PALETTE = { colors.orange, colors.purple, colors.lime, colors.pink,
colors.lightBlue, colors.yellow }
local function appColor(app)
local sum = 0
for index = 1, #tostring(app.app_id) do
sum = sum + tostring(app.app_id):byte(index) * index
end
return PALETTE[sum % #PALETTE + 1]
end

local function fetchList()
local listed = storeRequest("APP_LIST", {}, true)
everything = {}
for _, app in ipairs(listed and listed.apps or {}) do
if not app.shop_app and not tostring(app.app_id):match("^SA%-") then
everything[#everything + 1] = app
end
end
latest, trending = {}, {}
for index, app in ipairs(everything) do
latest[index], trending[index] = app, app
end
table.sort(latest, function(a, b)
if (a.added or 0) ~= (b.added or 0) then
return (a.added or 0) > (b.added or 0)
end
return (a.published_day or 0) > (b.published_day or 0)
end)
table.sort(trending, function(a, b)
if (a.trending or 0) ~= (b.trending or 0) then
return (a.trending or 0) > (b.trending or 0)
end
return (a.downloads or 0) > (b.downloads or 0)
end)
while #latest > 5 do table.remove(latest) end
while #trending > 5 do table.remove(trending) end
turn.latest, turn.trending = 1, 1
reload = false
end

local function openDetail(app)
local developer = mine and mine.developer_id and account
and app.author == account.name and mine or nil
if appDetail(app, developer) then reload = true end
end


local function explore(filter)
local field = ui.field({ value = filter or "", maxLength = 20,
placeholder = "Search apps", focused = true })
local state = { offset = 0 }
while running do
if opening.pop then return "home" end
if reload then fetchList() end
local apps = {}
local needle = string.lower(util.trim(field.value))
for _, app in ipairs(everything) do
if needle == ""
or string.lower(tostring(app.name)):find(needle, 1, true)
or string.lower(tostring(app.description or ""))
:find(needle, 1, true) then
apps[#apps + 1] = app
end
end
table.sort(apps, function(a, b)
return string.lower(tostring(a.name)) < string.lower(tostring(b.name))
end)
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "All apps", needle ~= "" and (#apps .. " found")
or (#apps .. " apps"), util.formatClock())
local scene = ui.scene(target)
scene:field("find", field, 2, 6, width - 2, 1, true)
if #apps == 0 then
ui.empty(target, 9, height - 2, needle ~= "" and "Nothing matches"
or "Nothing published yet", needle ~= "" and "Try a shorter word."
or "Apps come from the App Server. Publish one from Dev Mode.")
end
scene:list({ items = apps, top = 9, bottom = height - 2, pitch = 3, gap = 1,
state = state, draw = function(app, _, y, room)
local here = installedApp(app.app_id)
local icon = app.icon or here and here.icon
scene:row("open:" .. app.app_id, 2, y, room - 2, { title = app.name,
icon = icon, avatar = not icon and app.name or nil,
detail = app.description or "", right = here and (here.version
== app.version and "\7" or "Update") or "Get",
rightInk = here and here.version == app.version and ui.theme.success
or ui.theme.accent })
end })
scene:button("back", 1, height, 8, 1, "< Back",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 0.5 })
field.clock = action == "__tick" and field.clock + 1 or 0
if action == "back" or action == "__terminate" then return action end
local id = action and action:match("^open:(.+)$")
for _, app in ipairs(apps) do
if app.app_id == id then openDetail(app) break end
end
end
end



local function card(app, left, top, chip)
local width = target.getSize()
local x1, x2, cw = 2, width - 1, width - 2
local function fill(x, y, w, h, color)
local a, b = math.max(x, x1), math.min(x + w - 1, x2)
if b >= a then ui.fill(target, a, y, b - a + 1, h, color) end
end
local function text(x, y, value, color)
value = tostring(value or "")
local a, b = math.max(x, x1), math.min(x + #value - 1, x2)
if b >= a then
ui.text(target, a, y, value:sub(a - x + 1, b - x + 1), color,
ui.theme.panel)
end
end
fill(left, top, cw, 4, ui.theme.panel)
local here = installedApp(app.app_id)
local icon = app.icon or here and here.icon
fill(left, top, 6, 4, appColor(app))
if left == 2 then
if icon then
ui.icon(target, left + 1, top + 1, icon)
else
ui.big(target, left + 2, top + 1, tostring(app.name):match("%w") or "?",
ui.inkOn(appColor(app)))
end
end
text(left + 7, top, ui.truncate(app.name, cw - 8 - (chip and #chip + 1 or 0)),
ui.theme.ink)
local about = ui.wrap(app.description or "", cw - 8)
text(left + 7, top + 1, about[1] or "", ui.theme.muted)
text(left + 7, top + 2, ui.truncate(about[2] or "", cw - 8), ui.theme.muted)
local state = here and (here.version == app.version and "Open" or "Update")
or "Get"
text(left + 7, top + 3, state .. " \16", ui.theme.accent)
if chip then text(left + cw - #chip - 1, top, chip, ui.theme.warning) end
end

local function chipOf(kind, index)
return kind == "trending" and ("#" .. index) or (index == 1 and "New" or nil)
end


local function slide(list, kind, top, from, to, direction)
local width = target.getSize()
local cw = width - 2
for frame = 1, 4 do
local shift = math.floor(cw * frame / 4)
card(list[from], 2 - shift * direction, top, chipOf(kind, from))
card(list[to], 2 + (cw - shift) * direction, top, chipOf(kind, to))
sleep(0.04)
end
card(list[to], 2, top, chipOf(kind, to))
end

local function carousel(scene, kind, label, list, top)
local width = target.getSize()
ui.text(target, 2, top, label, ui.theme.ink)
local at = turn[kind]
for index = 1, #list do
ui.text(target, 3 + #label + index, top, "\7", index == at and ui.theme.accent
or ui.theme.panel)
end
if #list > 1 then
ui.text(target, width - 5, top, "\17   \16", ui.theme.accent)
scene:hotspot(kind .. ":prev", width - 6, top, 3, 1)
scene:hotspot(kind .. ":next", width - 3, top, 3, 1)
end
card(list[at], 2, top + 1, chipOf(kind, at))
scene:hotspot(kind .. ":open", 2, top + 1, width - 2, 4)
end

local function step(kind, list, top, direction)
if #list < 2 then return end
local from = turn[kind]
local to = (from - 1 + direction) % #list + 1
turn[kind] = to
slide(list, kind, top + 1, from, to, direction)
end

if wanted then
if explore(wanted ~= "search" and util.trim(wanted) or nil) == "__terminate" then return end
end

local ticks = 0
while running do

if opening.pop then return end
if reload then fetchList() end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "App Browser", #everything .. " apps",
util.formatClock())
local scene = ui.scene(target)
scene:action("explore", "All apps")
if #everything == 0 then
ui.empty(target, 5, height - 2, "Nothing published yet", "Apps come from the App"
.. " Server. Is one running?")
else
carousel(scene, "latest", "Latest", latest, 5)
carousel(scene, "trending", "Trending", trending, 11)
end
ui.fill(target, 2, height - 2, width - 2, 1, ui.theme.panel)
ui.text(target, 3, height - 2, "Search apps", ui.theme.muted, ui.theme.panel)
scene:hotspot("find", 2, height - 2, width - 2, 1)
scene:button("back", 1, height, 8, 1, "< Home",
{ background = ui.theme.background })
scene:button("refresh", width - 8, height, 9, 1, "Refresh",
{ background = ui.theme.background, foreground = ui.theme.muted })
local action = scene:wait({ tickRate = 3 })
if action == "back" or action == "__terminate" then return end
local kind, verb = (action or ""):match("^(%a+):(%a+)$")
if action == "__tick" then

ticks = ticks + 1
if ticks % 2 == 1 then step("latest", latest, 5, 1)
else step("trending", trending, 11, 1) end
elseif action == "refresh" then reload = true
elseif action == "explore" or action == "find" then
if explore(nil) == "__terminate" then return end
elseif kind == "latest" or kind == "trending" then
local list = kind == "latest" and latest or trending
local top = kind == "latest" and 5 or 11
if verb == "open" and list[turn[kind]] then
openDetail(list[turn[kind]])
elseif verb == "next" then step(kind, list, top, 1)
elseif verb == "prev" then step(kind, list, top, -1)
end
end
end
end








local APPS = {


messages = { name = "Messages", glyph = "\"", color = colors.green,
icon = "dddddddd/d000000d/d000000d/d000000d/dd0ddddd/dddddddd",
open = messagesApp, actions = {
{ id = "chats", label = "Chats", hint = "One to one" },
{ id = "groups", label = "Group Chats", hint = "Everybody at once" },
{ id = "phone", label = "Phone", hint = "Your number, call any number" },
} },
friends = { name = "Friends", glyph = "@", color = colors.cyan,
icon = "99999999/99009999/99009909/99999999/90000009/90000009",
open = friendsApp, actions = {
{ id = "people", label = "Friends", hint = "Add or find someone" },
{ id = "urgent", label = "Urgent Contact",
hint = "Reach a friend fast" },
} },
tickets = { name = "Tickets", glyph = "#", color = colors.orange,
icon = "11111111/10000001/11000011/11000011/10000001/11111111",
open = ticketsApp, actions = {
{ id = "events", label = "Browse Events", hint = "What is on" },
{ id = "mine", label = "My Tickets", hint = "What you hold" },
} },

myid = { name = "MyID", glyph = "I", color = colors.lightBlue,
icon = "33333333/30000003/30330303/30330303/30000003/33333333",
open = myIdApp, actions = {
{ id = "id", label = "Digital ID", hint = "Your MyID Code" },
{ id = "visas", label = "My Visas", hint = "Travel papers" },
{ id = "tax", label = "Tax", hint = "File tax, pay a demand" },
{ id = "countries", label = "Countries", hint = "Land you run" },
} },

ccg = { name = "CCG", glyph = "?", color = colors.magenta,
icon = "22222222/20000002/20200202/20000002/20200202/22222222", actions = {
{ id = "home", label = "Home Mode", hint = "Play free on your CCG" },
{ id = "bet", label = "Bet", hint = "Sit at a CCG Casino" },
{ id = "mine", label = "My Casino", hint = "Run your company's CCG Casinos" },
{ id = "scores", label = "CCG scores", hint = "Your best at home" },
} },
subs = { name = "Subs", glyph = "~", color = colors.magenta,
icon = "aaaaaaaa/aa00000a/aaaaa0aa/aa0aaaaa/a00000aa/aaaaaaaa" },
browser = { name = "Apps", glyph = "+", color = colors.blue,
icon = "bbbbbbbb/b00bb00b/b00bb00b/bbbbbbbb/b00bb00b/b00bb00b", actions = {
{ id = "search", label = "Search apps", hint = "Find something new" },
} },
reminders = { name = "Reminders", glyph = "!", color = colors.yellow,
icon = "444cc444/44cccc44/44cccc44/4cccccc4/44444444/444cc444",
actions = {
{ id = "new", label = "New reminder", hint = "Something later" },
} },
quick = { name = "Quick", glyph = "&", color = colors.lime,
icon = "55550055/55500555/55000055/55500555/55005555/55055555", actions = {
{ id = "new", label = "New QuickAction", hint = "A few steps in a row" },
} },
settings = { name = "Settings", glyph = "*", color = colors.gray,
icon = "88088088/80000008/80088008/80088008/80000008/88088088" },
}
local APP_ORDER = {
"friends", "messages", "tickets", "myid", "ccg", "subs",
"reminders", "quick", "browser", "settings",
}



local EXTRA_COLORS = {
colors.orange, colors.purple, colors.lime, colors.pink,
colors.lightBlue, colors.yellow,
}

local function refreshInstalledApps()
for id in pairs(APPS) do
if id:sub(1, 4) == "ext:" or id:sub(1, 6) == "quick:" then
APPS[id] = nil
end
end
for index = #APP_ORDER, 1, -1 do
local id = APP_ORDER[index]
if id:sub(1, 4) == "ext:" or id:sub(1, 6) == "quick:" then
table.remove(APP_ORDER, index)
end
end



for index, item in ipairs(device.shortcuts or {}) do
if item.on_home then
local id = "quick:" .. index
APPS[id] = {
name = item.name,
glyph = string.upper(tostring(item.name):sub(1, 1)),
color = colors.lime,
open = function() agenda.run(item) end,
}
table.insert(APP_ORDER, #APP_ORDER - 1, id)
end
end
for index, entry in ipairs(installed.list) do
local id = "ext:" .. entry.app_id


if not entry.actions then
entry.actions = declaredActions(entry.app_id)
saveApps()
end

if entry.icon == nil then
entry.icon = util.appIcon
and util.appIcon((appHeader(entry.app_id) or ""):sub(1, 2000)) or false
saveApps()
end
APPS[id] = {
name = entry.name,
glyph = string.upper(entry.name:sub(1, 1)),
icon = entry.icon or nil,
color = entry.icon and ui.iconEdge and ui.iconEdge(entry.icon)
or entry.app_id == "YAP" and colors.cyan
or entry.app_id == "CLOUD" and colors.lightBlue
or EXTRA_COLORS[(index - 1) % #EXTRA_COLORS + 1],
actions = entry.actions,
open = function(action) runInstalledApp(entry, action) end,
}
table.insert(APP_ORDER, #APP_ORDER - 1, id)
end
end
local DOCK_SLOTS = 4

local function appBadge(id, poll)

if id == "messages" and (poll.unread_messages or 0) > 0 then
return poll.unread_messages
end
if id == "friends" and (poll.friend_requests or 0) > 0 then
return poll.friend_requests
end
return nil
end

local function badgeText(count)
return count > 9 and "9+" or (" " .. count)
end



local FAVOURITE_SLOTS = DOCK_SLOTS



local DOCK_FIRST = { "messages", "ext:FOXY", "ext:MUSIC", "browser", "friends", "settings" }
local function favouriteIds()
local chosen = {}
for _, id in ipairs(device.favorites and #device.favorites > 0 and device.favorites
or DOCK_FIRST) do
if APPS[id] and #chosen < FAVOURITE_SLOTS then
chosen[#chosen + 1] = id
end
end
return chosen
end

favouritesPicker = function()
local state = { offset = 0 }
while running do
local width, height = target.getSize()
local chosen, lookup = favouriteIds(), {}
for index, id in ipairs(chosen) do lookup[id] = index end
ui.clear(target)
ui.header(target, "Your dock",
#chosen .. " of " .. FAVOURITE_SLOTS .. " places taken",
util.formatClock())
local scene = ui.scene(target)
scene:list({ items = APP_ORDER, top = 5, bottom = height - 5, pitch = 3, gap = 1,
state = state, draw = function(id, _, y, room)
local on, app = lookup[id], APPS[id]
scene:row("pick:" .. id, 2, y, room - 2, { title = app.name, icon = app.icon,
detail = on and "In the dock" or #chosen < FAVOURITE_SLOTS and "Tap to add"
or "The dock is full", ink = not on and #chosen >= FAVOURITE_SLOTS
and ui.theme.muted or nil, right = on and "\7" or "",
rightInk = ui.theme.success })
end })

ui.fill(target, 1, height - 3, width, 3, ui.theme.panel)
for slot = 1, FAVOURITE_SLOTS do
local x = 3 + (slot - 1) * 6
local id = chosen[slot]
if id and APPS[id].icon then
ui.icon(target, x, height - 3, APPS[id].icon)
scene:hotspot("pick:" .. id, x, height - 3, 5, 3)
else
ui.text(target, x + 1, height - 2, "+", ui.theme.muted, ui.theme.panel)
end
end
scene:button("back", 1, height, 10, 1, "< Done",
{ background = ui.theme.background })
local action = scene:wait({ tickRate = 10 })
if action == "back" or action == "__terminate" then return end
local id = action and action:match("^pick:(.+)$")
if id and APPS[id] then


device.favorites = chosen
if lookup[id] then
table.remove(device.favorites, lookup[id])
elseif #chosen < FAVOURITE_SLOTS then
device.favorites[#device.favorites + 1] = id
end
saveDevice()
end
end
end










local function homeLayout(width, height)
local columns = width >= 40 and 5 or 3
local cell = math.max(4, math.floor((width + 1) / columns))
local dockY = height - 2
local top = 4
local rows = math.max(1, math.floor((dockY - 2 - top) / 3))
return {
columns = columns,
rows = rows,
perPage = columns * rows,
cell = cell,
iconWidth = math.max(3, cell - 1),
left = math.max(1, math.floor((width + 1 - cell * columns) / 2) + 1),
top = top,
dividerY = dockY - 2,
dockY = dockY,
listBottom = dockY - 3,


dotsY = height,
navY = height,
}
end



local SHORT_NAMES = { reminders = "Remind", ["ext:CLOUD"] = "Cloud", ["ext:ARTISTS"] = "Artists",
["ext:WC"] = "Websites", ["ext:NET"] = "Internet", ["ext:BRICKS"] = "Bricks",
["ext:REVO"] = "Revolut" }
local function captionOf(id, app, room)
local name = tostring(app.name)
if #name <= room then return name end
if SHORT_NAMES[id] and #SHORT_NAMES[id] <= room then return SHORT_NAMES[id] end
local first = name:match("^%S+")
return #first <= room and first or name:sub(1, room)
end



local function drawIcon(scene, action, app, x, y, layout, badge)
local id = action:match("^open:(.+)$") or ""
local iconWidth = tonumber(ui.ICON_WIDTH) or 4
local iconX = x + math.floor((layout.iconWidth - iconWidth) / 2)
if app.icon and ui.icon then
ui.icon(target, iconX, y, app.icon)
scene:hotspot(action, x, y, layout.iconWidth, 2)
else
scene:button(action, iconX, y, iconWidth, 2, app.glyph,
{ background = app.color, foreground = ui.inkOn(app.color) })
scene:hotspot(action, x, y, layout.iconWidth, 2)
end
opening.spots[id] = { x + math.floor(layout.iconWidth / 2), y + 1 }
if badge then
local text = badgeText(badge)
ui.text(target, iconX + iconWidth - 1, y, text, colors.white, ui.theme.danger)
end
local name = captionOf(id, app, layout.iconWidth)
local nameX = math.max(1, math.min(scene.width - #name + 1,
x + math.floor((layout.iconWidth - #name) / 2)))
ui.text(target, nameX, y + 2, name, ui.theme.muted, ui.theme.background)
scene:hotspot(action, nameX, y + 2, #name, 1)
end



function opening.popIn(app, x, y, layout)
local width = layout.iconWidth
local mid = x + math.floor(width / 2)
local colour = app.color or ui.theme.accent
for _, size in ipairs({ { 1, 1 }, { 3, 1 }, { width, 1 }, { width + 2, 2 } }) do
ui.fill(target, math.max(1, x - 1), y, width + 2, 2, ui.theme.background)
ui.fill(target, math.max(1, mid - math.floor(size[1] / 2)), y + (size[2] == 1 and 1 or 0),
size[1], size[2], colour)
sleep(0.07)
end
ui.fill(target, math.max(1, x - 1), y, width + 2, 2, ui.theme.background)
end



local function drawDock(scene, layout, poll, width)
ui.fill(target, 2, layout.dividerY, width - 2, 1, ui.theme.panel)
ui.text(target, 3, layout.dividerY, ui.truncate("Search", width - 4), ui.theme.muted,
ui.theme.panel)
scene:hotspot("search", 2, layout.dividerY, width - 2, 1)
local iconWidth = tonumber(ui.ICON_WIDTH) or 4
local chosen = favouriteIds()
local step = math.min(8, math.floor((width - 4) / FAVOURITE_SLOTS))
local left = math.floor((width - (step * FAVOURITE_SLOTS - (step - iconWidth))) / 2) + 1
for slot = 1, FAVOURITE_SLOTS do
local x = left + (slot - 1) * step
local id = chosen[slot]
if id then
if APPS[id].icon and ui.icon then
ui.icon(target, x, layout.dockY, APPS[id].icon)
scene:hotspot("open:" .. id, x, layout.dockY, iconWidth, 2)
else
scene:button("open:" .. id, x, layout.dockY, iconWidth, 2, APPS[id].glyph,
{ background = APPS[id].color, foreground = ui.inkOn(APPS[id].color) })
end
opening.spots[id] = opening.spots[id]
or { x + math.floor(iconWidth / 2), layout.dockY + 1 }
local badge = appBadge(id, poll)
if badge then
ui.text(target, x + iconWidth - 1, layout.dockY, badgeText(badge),
colors.white, ui.theme.danger)
end
else
scene:button("edit", x, layout.dockY, iconWidth, 2, "+",
{ background = ui.theme.panel, foreground = ui.theme.muted })
end
end
end

local function alertColor(item)
return item.kind == "warning" and ui.theme.warning
or item.kind == "urgent" and ui.theme.danger
or item.kind == "money" and ui.theme.success
or ui.theme.accent
end




local function notificationDetail(item)
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Notification",
"Day " .. tostring(item.created_day or "?") .. "  "
.. tostring(item.created_time or ""), util.formatClock())
local y = 5
for index, line in ipairs(ui.wrap(tostring(item.title or ""), width - 2)) do
if index > 3 then break end
ui.text(target, 2, y, line, ui.theme.ink)
y = y + 1
end
ui.fill(target, 2, y, 4, 1, ui.theme.background)
ui.text(target, 2, y, string.rep("\140", 4), alertColor(item))
ui.wrappedText(target, 2, y + 2, item.body, width - 2, height - y - 4, ui.theme.muted)
local scene = ui.scene(target)
scene:button("back", 1, height, 10, 1, "< Alerts",
{ background = ui.theme.panel })
scene:wait()
end

local function drawAlertsPage(scene, items, state, width, layout)
if #items == 0 then
ui.empty(target, 4, layout.navY - 2, "Nothing new", "What your apps, friends and bank"
.. " have to say lands here.")
return
end
scene:list({ items = items, top = 5, bottom = layout.navY - 3, pitch = 3, gap = 1, state = state,
draw = function(item, index, y, room)
scene:row("note:" .. index, 2, y, room - 2, {
title = tostring(item.title):gsub("^Message from ", ""),
detail = ui.wrap(item.body, 200)[1], right = ui.truncate(tostring(item.created_time
or ""), 5), mark = item.read and ui.theme.panel or alertColor(item),
ink = item.read and ui.theme.muted or ui.theme.ink })
end })
local unread = false
for _, item in ipairs(items) do unread = unread or not item.read end
if unread then
scene:button("markread", 2, layout.navY - 1, width - 2, 1, "Mark all read",
{ background = ui.theme.panel })
end
end


















local function ensureFoxy()
local missing = {}
for _, appId in ipairs({ "FOXY", "MAIL" }) do
if not installedApp(appId) then missing[appId] = true end
end
device.included = type(device.included) == "table" and device.included or {}
local wanted = {}
for _, appId in ipairs({ "YAP", "CLOUD", "MUSIC", "RADIO", "ARTISTS" }) do
if not device.included[appId] and installedApp(appId) then
device.included[appId] = true
saveDevice()
end
if not device.included[appId] then wanted[#wanted + 1] = appId end
end
if next(missing) == nil and #wanted == 0 then return end
local listed = storeRequest("APP_LIST", {}, true)
local room = (tonumber(config.max_apps_installed) or 30) - #installed.list
for _, app in ipairs(listed and listed.apps or {}) do



if missing[app.app_id] and (app.app_id == "FOXY" or room > 0) then
if installApp(app) then room = room - 1 end
end
end
local brought
for _, appId in ipairs(wanted) do
if room <= 0 then break end
local body, app, sum
if beta.isBeta(config.version) then
body, app, sum = beta.fetchApp(appId)
else
for _, listedApp in ipairs(listed and listed.apps or {}) do
if listedApp.app_id == appId then app = listedApp end
end
body = app and fetchApp(app)
end
if body and keepApp(app, body) then
local entry = installedApp(appId)
if entry and sum then
entry.beta, entry.beta_sum = config.version, sum
saveApps()
end
device.included[appId] = true
saveDevice()
room = room - 1
brought = brought and (brought:gsub(" and ", ", ") .. " and "
.. tostring(app.name or appId)) or tostring(app.name or appId)
end
end
return brought
end






local APP_CHECK_MS = 10 * 60 * 1000
local appsCheckedAt
local function updateApps(force)
if offline() or #installed.list == 0 then return {} end
local now = os.clock() * 1000
if not force and appsCheckedAt and now - appsCheckedAt < APP_CHECK_MS then
return {}
end
appsCheckedAt = now


local listed = storeRequest("APP_LIST", {}, true, 2)
local updated = {}
local onBeta = beta.isBeta(config.version)
for _, app in ipairs(listed and listed.apps or {}) do
local here = installedApp(app.app_id)



local pinned = here and here.beta and onBeta
local leftBeta = here and here.beta and not onBeta
if here and app.kind ~= "game" and not pinned
and (here.version ~= app.version or leftBeta) then
local width = target.getSize()
ui.fill(target, 1, 1, width, 1, ui.theme.accent)
ui.text(target, 2, 1, ui.truncate("Updating " .. tostring(app.name),
width - 2), ui.theme.accentInk or colors.black, ui.theme.accent)
local body = fetchApp(app)
if body and keepApp(app, body) then
updated[#updated + 1] = tostring(app.name)
end
end
end
return updated
end







local function openApp(id, action)
local app = APPS[id]
if not app or not app.open then return false end

if desk.d then return desk.open(id, action) end
opening.play(id, app)
app.open(action)
refreshInstalledApps()
refreshSummary(true)
return true
end





function finder.everything()
local found = {}
for _, id in ipairs(APP_ORDER) do
local app = APPS[id]
if app then
found[#found + 1] = { label = app.name, hint = "Open the app",
kind = "App", app = id }
for _, item in ipairs(app.actions or {}) do
found[#found + 1] = { label = item.label, app = id,
hint = item.hint ~= "" and item.hint or app.name,
kind = app.name, action = item.id }
end
end
end
for _, item in ipairs(SETTINGS_ACTIONS) do
if not item.only or item.only() then
found[#found + 1] = { label = item.label, hint = item.hint,
kind = "Settings", app = "settings", action = item.id }
end
end
return found
end




function finder.match(items, typed)
local wanted = string.lower(util.trim(tostring(typed or "")))
if wanted == "" then return {} end
local hits = {}
for _, item in ipairs(items) do
local at = string.lower(item.label):find(wanted, 1, true)
if at then
item.rank = at == 1 and 1 or 2
hits[#hits + 1] = item
elseif string.lower(item.hint or ""):find(wanted, 1, true) then
item.rank = 3
hits[#hits + 1] = item
end
end
table.sort(hits, function(a, b)
if a.rank ~= b.rank then return a.rank < b.rank end
return a.label < b.label
end)
return hits
end






function finder.pick(title, hint, keep, elsewhere)
local everything, hits = {}, {}
for _, entry in ipairs(finder.everything()) do
if not keep or keep(entry) then everything[#everything + 1] = entry end
end
local field, asked = ui.field({ maxLength = 24, placeholder = hint, focused = true }), nil
local state = { offset = 0 }
while running do
local typed = util.trim(field.value)
if typed ~= asked then
asked, hits = typed, finder.match(everything, typed)
state.offset = 0
end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, title, typed == "" and "Apps, actions, settings"
or (#hits .. (#hits == 1 and " match" or " matches")), util.formatClock())
local scene = ui.scene(target)
scene:field("query", field, 2, 6, width - 2, 1, true)
if typed == "" then
ui.empty(target, 9, height - 3, "Just start typing", "An app, a setting, or something"
.. " an app can do.")
elseif #hits == 0 then
ui.empty(target, 9, height - 4, "Nothing here matches", elsewhere
and "The App Browser might have it." or "Try another word.")
end
scene:list({ items = hits, top = 9, bottom = height - (elsewhere and 4 or 1), pitch = 3,
gap = 1, state = state, draw = function(hit, index, y, room)
scene:row("hit:" .. index, 2, y, room - 2, { title = hit.label,
icon = hit.icon or finder.icon(hit.app), detail = hit.hint
and hit.hint ~= "" and hit.hint or hit.kind })
end })
if elsewhere then
scene:button("store", 2, height - 2, width - 2, 2, "Try the App Browser",
{ background = ui.theme.panel, disabled = typed == "" })
end
scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
local action = scene:wait({ tickRate = 0.5 })
field.clock = action == "__tick" and field.clock + 1 or 0
if action == "back" or action == "__terminate" then return nil end
if action == "store" then return nil, typed end
local index = action == "submit:query" and 1
or tonumber(action and action:match("^hit:(%d+)$"))
if index and hits[index] then return hits[index] end
end
end


function finder.icon(appId)
return appId and APPS[appId] and APPS[appId].icon or nil
end

function finder.screen()
local picked, typed = finder.pick("Search", "Search", nil, true)
if picked then openApp(picked.app, picked.action)
elseif typed then openApp("browser", typed) end
end







agenda = {}

function agenda.save()
device.reminders = device.reminders or {}
device.shortcuts = device.shortcuts or {}
saveDevice()
end

function agenda.dueAt(day, hour)
return day * 24 + hour
end




function agenda.hour()
if type(util.ingameTime) ~= "function" then return 0 end
return tonumber(util.ingameTime()) or 0
end

function agenda.now()
return util.ingameDay() * 24 + agenda.hour()
end

function agenda.whenText(day, hour)
local today = util.ingameDay()
local when = string.format("%02d:00", math.floor(hour))
if day == today then return "Today " .. when end
if day == today + 1 then return "Tomorrow " .. when end
return "Day " .. day .. " " .. when
end




function agenda.run(item)
local index = 1
while index <= #(item.steps or {}) do
local step = item.steps[index]
local after = item.steps[index + 1]
local times = (after and after.kind == "repeat")
and math.max(1, math.min(10, tonumber(after.times) or 1)) or 1
if step.kind ~= "repeat" then
for _ = 1, times do
if step.kind == "open" then
openApp(step.app, step.action)
elseif step.kind == "notify" then
showBanner({ kind = "info", app_name = item.name,
title = item.name, body = tostring(step.text or "") })
end
end
end
index = index + ((after and after.kind == "repeat") and 2 or 1)
end
end



function agenda.tick()
local now, today = agenda.now(), util.ingameDay()
local changed = false
for _, item in ipairs(device.reminders or {}) do
if not item.done and now >= agenda.dueAt(item.day, item.hour) then
item.done = true
changed = true
local note = { kind = "warning", app_name = "Reminder",
title = "Reminder", body = tostring(item.text or "") }
if item.style == "alert" then
showFullscreenAlert(note)
else
showBanner(note)
end
end
end
for _, item in ipairs(device.shortcuts or {}) do
if item.trigger == "auto" and item.last_day ~= today
and agenda.hour() >= (item.hour or 8) then
item.last_day = today
changed = true
agenda.run(item)
end
end
if changed then agenda.save() end
end


function agenda.newReminder()
local filled = ui.form(target, { title = "New reminder", submit = "Remind me", fields = {
{ id = "text", label = "Remind me to", maxLength = 60, placeholder = "Water the wheat" },
{ id = "hours", label = "In how many hours", kind = "integer", maxLength = 3, value = "1" },
{ id = "style", label = "How it arrives", kind = "choice", options = {
{ id = "banner", label = "Banner" }, { id = "alert", label = "Full screen" } } },
}, check = function(values)
local hours = tonumber(values.hours) or 0
if hours < 1 or hours > 240 then return "From 1 to 240 hours", "hours" end
end })
if not filled then return end
local due = agenda.now() + tonumber(filled.hours)
device.reminders = device.reminders or {}
device.reminders[#device.reminders + 1] = {
text = filled.text,
day = math.floor(due / 24),
hour = math.floor(due % 24),
style = filled.style,
}
agenda.save()
end

function agenda.reminders(wanted)
if wanted == "new" then agenda.newReminder() return end
local state = { offset = 0 }
while running do
device.reminders = device.reminders or {}
local list = device.reminders
local waiting = 0
for _, item in ipairs(list) do if not item.done then waiting = waiting + 1 end end
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Reminders", waiting == 0 and "Nothing waiting" or (waiting .. " waiting"),
util.formatClock())
local scene = ui.scene(target)
scene:action("new", "+ New")
if #list == 0 then
ui.empty(target, 5, height - 2, "Nothing to remember", "Add one, and this Pocket tells"
.. " you when it is time.")
end
scene:list({ items = list, top = 5, bottom = height - 2, pitch = 3, gap = 1, state = state,
draw = function(item, index, y, room)
scene:row("item:" .. index, 2, y, room - 2, { title = item.text,
mark = item.done and ui.theme.muted or ui.theme.accent,
ink = item.done and ui.theme.muted or ui.theme.ink,
detail = (item.done and "Done" or agenda.whenText(item.day, item.hour))
.. (item.style == "alert" and ", full screen" or "") })
end })
scene:button("back", 1, height, 8, 1, "< Home", { background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "new" then
agenda.newReminder()
else
local index = tonumber(action and action:match("^item:(%d+)$"))
if index and list[index] and ui.confirm(target, "Remove this?", list[index].text,
"Remove", "Keep") then
table.remove(list, index)
agenda.save()
end
end
end
end



function agenda.edit(item)
local state = { offset = 0 }
while running do
local width, height = target.getSize()
ui.clear(target)
ui.header(target, item.name, #item.steps == 0 and "No steps yet"
or (#item.steps .. (#item.steps == 1 and " step" or " steps")), util.formatClock())
local scene = ui.scene(target)
scene:action("add", "+ Step")
if #item.steps == 0 then
ui.empty(target, 5, height - 7, "What should it do?", "Open something in an app, or"
.. " tell you something.")
end
scene:list({ items = item.steps, top = 5, bottom = height - 7, pitch = 3, gap = 1,
state = state, draw = function(step, index, y, room)
scene:row("step:" .. index, 2, y, room - 2, {
icon = step.kind == "open" and finder.icon(step.app) or nil,
mark = step.kind ~= "open" and ui.theme.accent or nil,
title = step.kind == "open" and tostring(step.label or "Open an app")
or step.kind == "notify" and tostring(step.text or "")
or ("Repeat " .. tostring(step.times or 1) .. " times"),
detail = step.kind == "open" and "Opens it" or step.kind == "notify"
and "Tells you" or "The step above" })
end })
scene:button("when", 2, height - 5, width - 2, 2, item.trigger == "auto"
and ("Every day at " .. string.format("%02d:00", item.hour)) or "When I tap it",
{ background = item.trigger == "auto" and ui.theme.success or ui.theme.panel,
foreground = item.trigger == "auto" and colors.black or ui.theme.ink })
scene:button("home", 2, height - 2, width - 2, 2,
item.on_home and "On the Home Screen" or "Not on the Home Screen",
{ background = item.on_home and ui.theme.success or ui.theme.panel,
foreground = item.on_home and colors.black or ui.theme.ink })
scene:button("back", 1, height, 8, 1, "< Done", { background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then
agenda.save()
return
end
local step = tonumber(action and action:match("^step:(%d+)$"))
if action == "add" then
agenda.addStep(item)
elseif step then
if ui.confirm(target, "Take it out?", "This step of " .. item.name .. ".",
"Remove", "Keep") then table.remove(item.steps, step) end
elseif action == "when" then
local filled = ui.form(target, { title = "When it runs", submit = "Save", fields = {
{ id = "trigger", label = "Run it", kind = "choice", value = item.trigger,
options = { { id = "demand", label = "When I tap" },
{ id = "auto", label = "Every day" } } },
{ id = "hour", label = "At what hour, 0 to 23", kind = "integer", maxLength = 2,
value = tostring(item.hour or 8),
when = function(values) return values.trigger == "auto" end },
}, check = function(values)
if values.trigger == "auto" and (tonumber(values.hour) or 24) > 23 then
return "From 0 to 23", "hour"
end
end })
if filled then
item.trigger = filled.trigger
item.hour = tonumber(filled.hour) or 8
item.last_day = util.ingameDay()
end
elseif action == "home" then
item.on_home = not item.on_home
refreshInstalledApps()
end
agenda.save()
end
end



function agenda.addStep(item)
local options = { { id = "open", label = "Open" }, { id = "notify", label = "Tell me" } }
local last = item.steps[#item.steps]
if last and last.kind ~= "repeat" then
options[#options + 1] = { id = "repeat", label = "Again" }
end
local filled = ui.form(target, { title = "New step", submit = "Add", fields = {
{ id = "kind", label = "What it does", kind = "choice", options = options },
{ id = "text", label = "What it says", maxLength = 60,
when = function(values) return values.kind == "notify" end },
{ id = "times", label = "The last step, how often", kind = "integer", maxLength = 2,
value = "2", when = function(values) return values.kind == "repeat" end },
} })
if not filled then return end
if filled.kind == "open" then
local pick = agenda.pickAction()
if pick then item.steps[#item.steps + 1] = pick end
elseif filled.kind == "notify" then
item.steps[#item.steps + 1] = { kind = "notify", text = filled.text }
else
item.steps[#item.steps + 1] = { kind = "repeat",
times = math.max(2, math.min(10, tonumber(filled.times) or 2)) }
end
end




function agenda.pickAction()
local hit = finder.pick("Which action?", "Tickets, updates..", function(entry)
return entry.action ~= nil
end)
return hit and { kind = "open", app = hit.app, action = hit.action, label = hit.label } or nil
end

function agenda.quick(wanted)
local function make()
local name = ui.input(target, "New QuickAction", {
hint = "What is it called?", maxLength = 18, allowSpace = true, minLength = 1 })
if not name then return end
device.shortcuts = device.shortcuts or {}
local made = { name = util.trim(name), steps = {}, trigger = "demand", hour = 8 }
device.shortcuts[#device.shortcuts + 1] = made
agenda.save()
agenda.edit(made)
end
if wanted == "new" then make() return end
local state = { offset = 0 }
while running do
device.shortcuts = device.shortcuts or {}
local list = device.shortcuts
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "QuickActions", #list == 0 and "A few taps in one" or (#list .. " saved"),
util.formatClock())
local scene = ui.scene(target)
scene:action("new", "+ New")
if #list == 0 then
ui.empty(target, 5, height - 2, "No QuickActions yet", "A few things in a row, done"
.. " with one tap or by themselves every day.")
end
scene:list({ items = list, top = 5, bottom = height - 2, pitch = 3, gap = 1, state = state,
draw = function(item, index, y, room)
scene:row("run:" .. index, 2, y, room - 9, { title = item.name,
mark = ui.theme.accent, detail = #item.steps .. (#item.steps == 1 and " step, "
or " steps, ") .. (item.trigger == "auto"
and string.format("%02d:00", item.hour) or "tap") })
scene:button("edit:" .. index, room - 6, y, 6, 2, "Edit",
{ background = ui.theme.panel })
end })
scene:button("back", 1, height, 8, 1, "< Home", { background = ui.theme.background })
local action = scene:wait({ tickRate = 5 })
if action == "back" or action == "__terminate" then return end
if action == "new" then
make()
else
local run = tonumber(action and action:match("^run:(%d+)$"))
local edit = tonumber(action and action:match("^edit:(%d+)$"))
if run and list[run] then
agenda.run(list[run])
elseif edit and list[edit] then
if ui.confirm(target, list[edit].name, "Edit it, or delete it?",
"Edit", "Delete") then
agenda.edit(list[edit])
else
table.remove(list, edit)
agenda.save()
refreshInstalledApps()
end
end
end
end
end




function desk.startApps()
APPS.ccg.open = ccgApp
APPS.subs.open = subscriptionsScreen
APPS.settings.open = settingsScreen
APPS.browser.open = appBrowser
APPS.reminders.open = agenda.reminders
APPS.quick.open = agenda.quick
local includedOk, included = pcall(ensureFoxy)

pcall(webpage.retireShopApps)
pcall(beta.syncApps)

local restoredOk, restored = pcall(prioritize.restore, true)
refreshInstalledApps()
if restoredOk and #restored > 0 then
showBanner({ title = #restored == 1 and "App is back"
or (#restored .. " apps are back"), body = table.concat(restored, ", ") })
elseif includedOk and included then
local several = included:find(" and ", 1, true)
showBanner({ title = several and "New apps are here" or (included .. " is here"),
body = several and included or "New on your Pocket, by Foxy" })
end
end

local function mainMenu()
desk.startApps()

local blink, tick, page = true, 0, 1
local poll = request("PUMPE_POLL", {}, true) or {}
lastBannerId = poll.latest and poll.latest.notification_id or lastBannerId
local alerts, alertsLoaded, alertList = {}, false, { offset = 0 }
refreshSummary(offline())
enableDeviceLock()


while running and (sessionToken or offline()) and not desk.wanted() do
if not account then account = cachedProfile() end
local width, height = target.getSize()
local layout = homeLayout(width, height)

local pages = math.max(1, math.ceil(#APP_ORDER / layout.perPage)) + 1
for index, id in ipairs(APP_ORDER) do
if id == opening.pop then page = math.ceil(index / layout.perPage) end
end
page = math.max(1, math.min(page, pages))
local onAlerts = page == pages
local unread = poll.unread_notifications or 0


if not onAlerts then
alertsLoaded = false
elseif not alertsLoaded then
local loaded = request("NOTIFICATIONS", {}, true)
alerts = loaded and loaded.notifications or {}
alertsLoaded = true
end

ui.clear(target)
if onAlerts then
ui.header(target, "Notifications",
unread > 0 and (unread .. " unread") or "All caught up",
util.formatClock(blink))
else





local balance = offline() and "Offline" or ui.amount(account.balance, config.currency)
ui.text(target, 2, 1, util.formatClock(), ui.theme.muted)
ui.text(target, 2, 2, ui.truncate(account.name, width - #balance - 3), ui.theme.ink)
ui.text(target, width - #balance, 2, balance, offline() and ui.theme.muted
or ui.theme.accent)
end

local scene = ui.scene(target)
if not onAlerts and unread > 0 then
local waiting = " " .. (unread > 99 and "99+" or unread) .. " new "
ui.text(target, width - #waiting, 1, waiting, ui.theme.accentInk
or ui.inkOn(ui.theme.accent), ui.theme.accent)
scene:hotspot("alerts", width - #waiting, 1, #waiting, 1)
end
if onAlerts then
drawAlertsPage(scene, alerts, alertList, width, layout)
else
local first = (page - 1) * layout.perPage

opening.spots = {}
for slot = 1, layout.perPage do
local id = APP_ORDER[first + slot]
if id then
local column = (slot - 1) % layout.columns
local row = math.floor((slot - 1) / layout.columns)
local x = layout.left + column * layout.cell
+ math.floor((layout.cell - layout.iconWidth) / 2)

if id == opening.pop then
opening.popIn(APPS[id], x, layout.top + row * 3, layout)
end
drawIcon(scene, "open:" .. id, APPS[id], x, layout.top + row * 3,
layout, appBadge(id, poll))
end
end
drawDock(scene, layout, poll, width)
end



local dotsX = math.floor((width - (pages * 2 - 1)) / 2) + 1
for dot = 1, pages do
ui.text(target, dotsX + (dot - 1) * 2, layout.navY, "\7", dot == page
and ui.theme.accent or dot == pages and unread > 0 and ui.theme.danger
or ui.theme.panelAlt)
scene:hotspot("page:" .. dot, dotsX + (dot - 1) * 2, layout.navY, 2, 1)
end
ui.text(target, 2, layout.navY, "Lock", ui.theme.muted)
scene:hotspot("lock", 1, layout.navY, 6, 1)
if page > 1 then
ui.text(target, dotsX - 3, layout.navY, "\17", ui.theme.muted)
scene:hotspot("prev", dotsX - 4, layout.navY, 3, 1)
end
if page < pages then
ui.text(target, dotsX + pages * 2 + 1, layout.navY, "\16", ui.theme.muted)
scene:hotspot("next", dotsX + pages * 2, layout.navY, 3, 1)
end
opening.pop = nil

GUIDE.coach(scene)

local action = scene:wait({ tickRate = 0.5 })
if GUIDE.active or action == "tour:skip" or action == "tour:done" then
action = GUIDE.filter(action)
end
blink = not blink
local toPage = tonumber(action and action:match("^page:(%d+)$"))
if action == "prev" then
page, alertList.offset = math.max(1, page - 1), 0
elseif action == "next" then
page, alertList.offset = math.min(pages, page + 1), 0
elseif action == "alerts" then
page, alertList.offset = pages, 0
elseif toPage then
page, alertList.offset = toPage, 0
elseif action == "search" then finder.screen()
elseif action == "lock" then lockScreen(true)
elseif action == "edit" then favouritesPicker()
elseif action == "markread" then
request("MARK_NOTIFICATIONS_READ", {}, true)
for _, item in ipairs(alerts) do item.read = true end
poll.unread_notifications = 0
elseif action == "__terminate" then
running = false
else
local note = tonumber(action and action:match("^note:(%d+)$"))
local id = action and action:match("^open:(.+)$")
if note and alerts[note] then
notificationDetail(alerts[note])
elseif id and APPS[id] and APPS[id].open then
opening.play(id, APPS[id])
APPS[id].open()
refreshInstalledApps()
refreshSummary(true)
end
end

if action == "__tick" or action == "__idle" or action == "__wake" then
tick = tick + 1
agenda.tick()
checkForUpdate(false)
local back = prioritize.restore()
if #back > 0 then
refreshInstalledApps()
showBanner({ title = #back == 1 and "App is back"
or (#back .. " apps are back"), body = table.concat(back, ", ") })
end
local updated = updateApps(false)
if #updated > 0 then
refreshInstalledApps()
showBanner({ title = #updated == 1 and "App updated"
or (#updated .. " apps updated"),
body = table.concat(updated, ", ") })
end
end

if tick % 6 == 0 or (action ~= "__tick" and action ~= "__idle") then
poll = request("PUMPE_POLL", {}, true) or poll
if poll.balance and account then account.balance = poll.balance end
if not sessionToken and not offline() then return end
end
end
end







function desk.lib()
local ok, loaded = pcall(require, "lib.desktop")
return ok and type(loaded) == "table" and loaded or nil
end

function desk.fits()
local lib = desk.lib()
return lib ~= nil and lib.fits(desk.screen)
end

function desk.wanted()
return device.desktop == true and desk.fits()
end


function desk.offer()
if device.desktop ~= nil or not desk.fits() then return end
device.desktop = ui.confirm(target, "Pocket Desktop", "This screen is bigger than a"
.. " Pocket's. Use it as a desktop, with every app in a window? Settings"
.. " can change it later.", "Desktop", "Phone")
saveDevice()
end



function desk.toggle()
device.desktop = not device.desktop
saveDevice()
if not device.desktop and desk.d then desk.d.leave("phone") end
if device.desktop and not desk.d then return "exit" end
end



function desk.musicServer(id)
if id and id ~= device.music_server then
device.music_server = id
saveDevice()
end
return device.music_server
end

function desk.open(id, action)
local app = APPS[id]
if not app or not app.open or not desk.d then return false end
desk.d.open(function()
app.open(action)
refreshInstalledApps()
refreshSummary(true)
end, { id = id, title = app.name })
return true
end



function desk.home(d)
desk.d = d
desk.startApps()
local page, tick = 1, 0
local poll = request("PUMPE_POLL", {}, true) or {}
while running and (sessionToken or offline()) and desk.d == d do
if not account then account = cachedProfile() end
local width, height = target.getSize()
desk.unread = poll.unread_notifications or 0
ui.clear(target)
local who = ui.truncate(account.name, width - 20)
ui.text(target, 2, 1, who, ui.theme.ink, ui.theme.background)
ui.text(target, 4 + #who, 1, offline() and "Offline" or money(account.balance),
offline() and ui.theme.warning or ui.theme.accent, ui.theme.background)
local scene = ui.scene(target)
local rows = math.max(1, math.floor((height - 2) / 3))

local columns = math.max(1, math.floor((width - 2) / 9))
local cell = math.min(12, math.floor((width - 2) / columns))
local per = rows * columns
local pages = math.max(1, math.ceil(#APP_ORDER / per))
for index, id in ipairs(APP_ORDER) do
if id == opening.pop then page = math.ceil(index / per) end
end
page = math.max(1, math.min(page, pages))
for slot = 1, per do
local id = APP_ORDER[(page - 1) * per + slot]
if id and APPS[id] then
local x, y = 2 + math.floor((slot - 1) / rows) * cell, 3 + ((slot - 1) % rows) * 3
if id == opening.pop then
opening.popIn(APPS[id], x, y, { iconWidth = 8 })
end
drawIcon(scene, "open:" .. id, APPS[id], x, y, { iconWidth = 8, cell = cell },
appBadge(id, poll))
end
end
opening.pop = nil
if pages > 1 then
local dots = 2 * pages - 1
for index = 1, pages do
ui.text(target, width - dots + (index - 1) * 2, 1, "\7", index == page
and ui.theme.ink or ui.theme.panel)
end
scene:hotspot("page", width - dots - 1, 1, dots + 2, 2)
end
local action = scene:wait({ tickRate = 5 })
local id = action and action:match("^open:(.+)$")
if id then
desk.open(id)
elseif action == "page" then
page = page % pages + 1
elseif action == "__tick" or action == "__wake" then
tick = tick + 1
agenda.tick()
checkForUpdate(false)
local back = prioritize.restore()
local updated = updateApps(false)
if #back > 0 or #updated > 0 then refreshInstalledApps() end
poll = request("PUMPE_POLL", {}, true) or poll
if poll.balance and account then account.balance = poll.balance end
if not sessionToken and not offline() then return end
end
end
end


function desk.alerts()
local state = { offset = 0 }
while running and (sessionToken or offline()) do
local loaded = request("NOTIFICATIONS", {}, true)
local items = loaded and loaded.notifications or {}
local unread = 0
for _, item in ipairs(items) do
if not item.read then unread = unread + 1 end
end
local action
repeat
local width, height = target.getSize()
ui.clear(target)
ui.header(target, "Notifications", unread > 0 and (unread .. " unread")
or "All caught up", util.formatClock())
local scene = ui.scene(target)
drawAlertsPage(scene, items, state, width, { navY = height + 1 })
action = scene:wait({ tickRate = 15 })
until action ~= "__scroll"
local note = tonumber(action and action:match("^note:(%d+)$"))
if note and items[note] then
notificationDetail(items[note])
elseif action == "markread" then
request("MARK_NOTIFICATIONS_READ", {}, true)
end
end
end

function desk.menu()
local unread = desk.unread or 0
return {
{ id = "search", label = "Search" },
{ id = "alerts", label = unread > 0 and ("Notifications (" .. unread .. ")")
or "Notifications" },
{ id = "settings", label = "Settings" },
{ id = "lock", label = "Lock" },
{ id = "phone", label = "Phone layout" },
{ id = "close", label = "Close Pocket" },
}
end

function desk.choose(id, d)
if id == "search" then
d.open(function() finder.screen() end, { id = "search", title = "Search" })
elseif id == "alerts" then
d.open(desk.alerts, { id = "alerts", title = "Notifications" })
elseif id == "settings" then
desk.open("settings")
elseif id == "lock" then
d.modal(function() lockScreen(true) end)
elseif id == "phone" then
device.desktop = false
saveDevice()
d.leave("phone")
elseif id == "close" then
d.open(function()
if ui.confirm(target, "Close Pocket", "Shut down the Pocket app?", "Close", "Back") then
running = false
d.leave("close")
end
end, { id = "close", title = "Close Pocket" })
end
end





function desk.musicSetup()
if desk.music ~= nil then return desk.music end
local ok, lib = pcall(require, "lib.music")
if not ok or type(lib) ~= "table" or not lib.engine or not net.musicApi then
desk.music = false
return false
end
local function where()
local found = request("MUSIC_WHERE", {}, true)
return desk.musicServer(found and found.computer_id or nil)
end
local client = lib.client(config, where)
desk.music = { lib = lib,
api = net.musicApi(config, function() return sessionToken end, offline, where,
desk.musicServer) }
desk.music.engine = lib.engine({
request = function(action, payload, timeout)
if offline() then return nil, "Modem is off", "MODEM_OFF" end
return client:request(action, payload, timeout)
end,
token = function()
local mine = device.desktop_player
return type(mine) == "table" and account and mine.account_id == account.account_id
and mine.token or nil
end,
keep = function(token)
device.desktop_player = token and account
and { token = token, account_id = account.account_id } or nil
saveDevice()
end,
speakers = lib.speakers, protocol = config.cloud_protocol,
})
return desk.music
end

function desk.musicPoll()
local m = desk.musicSetup()
if not m or offline() or not sessionToken or not account then
desk.now = nil
return
end
if #m.lib.speakers() > 0 then
if not m.engine.token() then
m.engine.signIn(sessionToken, account.name .. "'s Desktop")
end
m.engine.tick(PROGRAM_VERSION)
local player = m.engine.player
desk.now = player and player.now and { title = player.now.title,
paused = player.paused, own = true } or nil
else
local listed = m.api.ask("MUSIC_PLAYERS")
local pick
for _, player in ipairs(listed and listed.players or {}) do
if player.online and player.now and not pick then pick = player end
end
desk.now = pick and { title = pick.now.title, paused = pick.paused,
player_id = pick.player_id } or nil
end
end

function desk.musicTap(part)
if part == "open" then
if not desk.open("ext:MUSIC") then
ui.message(target, "warning", "Music", "Get the Music app first", 1.4)
end
return
end
local m = desk.musicSetup()
if not m or not desk.now then return end
local command = part == "next" and "next" or (desk.now.paused and "resume" or "pause")
if desk.now.own then
m.engine.control(command)
else
m.api.ask("MUSIC_CONTROL", { player_id = desk.now.player_id, command = command })
end
desk.musicPoll()
end


function desk.pause(seconds)
local timer = os.startTimer(seconds)
repeat
local _, id = os.pullEvent("timer")
until id == timer
end



function desk.musicLoop()
while desk.d do
pcall(desk.musicPoll)
desk.pause(desk.now and desk.now.own and 1 or 3)
end
end

function desk.audioLoop()
while desk.d do
local m = desk.musicSetup()
if m and m.engine.token() and #m.lib.speakers() > 0 then
if not pcall(m.engine.step) then desk.pause(2) end
else
desk.pause(3)
end
end
end





function desk.run()
local lib = desk.lib()
if not lib or not lib.fits(desk.screen) then return "phone" end
ui.setIdleLock(nil)
local why = lib.run({
screen = desk.screen, ui = ui,
setTarget = function(t) target = t end,
home = desk.home,
menu = desk.menu,
choose = desk.choose,
music = { status = function() return desk.now end,
tap = function(part) desk.musicTap(part) end },
services = { desk.musicLoop, desk.audioLoop },
lock = { seconds = tonumber(config.pumpe_lock_seconds) or 60,
run = function() lockScreen(false) end },
clock = function() return util.formatClock() end,
running = function() return running and (sessionToken ~= nil or offline()) end,
})
desk.d, desk.now = nil, nil
target = desk.screen
local m = desk.music
if m and m.lib then m.lib.stop(m.lib.speakers()) end
if sessionToken then enableDeviceLock() end
return why
end



if rawget(_G, "PUMPE_DESK_TEST") == true then
return { desk = desk, device = device, mainMenu = mainMenu, guide = GUIDE,
welcome = welcome, tour = guideScreen,

sheets = { offer = proximityOfferScreen, claim = portableClaimScreen, scan = scanScreen,
basket = portableBasketScreen, announcement = announcementScreen,
incoming = incomingCallScreen, login = loginConsent, purchase = purchaseSheet,
permission = appPermissionScreen, notification = notificationDetail },
signOut = function() sessionToken, account = nil, nil end,
opening = opening, openApp = openApp, signIn = function(name, pin)
local result = client:request("LOGIN", { name = name, pin = pin })
sessionToken, account = result and result.session_token, result and result.account
return result
end }
end







pcall(webpage.sweep)

if type(ui.pocketStart) == "function" then



ui.pocketStart(target, beta.isBeta(config.version)
and (tostring(config.release_name or config.version):gsub("^FoxyOS ", ""))
or config.version)
elseif type(ui.splash) == "function" then

ui.splash(target, "POCKET", ui.osLabel and ui.osLabel(config) or "FoxyOS",
{ footnote = "v" .. config.version, blinks = 0, hold = 2 })
else
ui.boot(target, "Pocket", "FoxyOS")
end


checkForUpdate(true)
local online = client:discover()
if not online then
ui.message(target, "error", "Bank offline", "Check your wireless modem", 1.5)
end

while running do


if not sessionToken and not offline() then


if device.onboarding_complete and device.last_name ~= "" then
lockedStart()
else
welcome()
end


if sessionToken and hasColors and not ui.hasMainColor(ROOT) then
ui.pickMainColor(target, ROOT, "Pick your colour")
if not ui.hasMainColor(ROOT) then ui.saveMainColor(ROOT, ui.mainColor) end
end
end
if sessionToken or offline() then

desk.offer()
if desk.wanted() then desk.run() else mainMenu() end
end
end

ui.clear(target)
print("Pocket closed.")
