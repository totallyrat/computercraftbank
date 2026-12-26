-- For host_paying_test.lua: money spent on the Pocket's own screens, and what
-- the Bank has afterwards.
local p = ...
local function balances() p.bank.sync() return p.bank.balanceOf(p.ana), p.bank.balanceOf(p.kit) end
local function near(value, wanted, what)
    assert(math.abs(value - wanted) < 0.005, what .. ": " .. value .. ", not " .. wanted
        .. "\n" .. p.dump())
end
local function pin() p.press("pin:1") p.type("234") p.tick(1) end
local ana, kit = balances()

-- Foxy Cash: $25 and its 2% fee.
p.home() p.press("open:ext:FOXY") p.press("cash") p.press("pick:ACC000002")
p.type("25") p.enter() p.press("send")
pin()
local now, theirs = balances()
near(now, ana - 25.5, "Ana after sending") near(theirs, kit + 25, "Kit after getting it")
ana = now

-- An order from a shop, to a place typed on its form.
p.press("home") p.press("next") p.press("open:ext:SHOP")
for _, id in ipairs(p.buttons()) do if id:find("^store:") then p.press(id) break end end
p.press("add:1") p.press("basket") p.press("checkout") p.press("pick:1")
p.type("120") p.enter() p.enter() p.type("-340") p.press("submit")
p.press("pay") p.press("pick:1")
pin()
assert(p.has("Order received"), p.dump())
now = balances()
near(now, ana - 25, "Ana after the order")
ana = now

-- A ticket.
local event = assert(p.bank.request("CREATE_EVENT", p.bank.as(p.kit, { title = "Fox Fest",
    description = "Pie", location = "Square", event_day = 320, event_time = "18:30", limit = 4 })))
assert(p.bank.request("ADD_TICKET_TYPE", p.bank.as(p.kit, { event_id = event.event.event_id,
    name = "Entry", description = "", price = 30, quantity = 5 })))
p.open("tickets") p.press("event:" .. event.event.event_id) p.press("join") p.press("plus:1")
p.press("buy")
pin()
p.tick(2)
now = balances()
near(now, ana - 30, "Ana after the ticket")
print("paying: OK")
