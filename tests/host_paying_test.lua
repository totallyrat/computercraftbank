-- FoxyOS 19: Foxy Cash, a shop order and a ticket, paid for by tapping through
-- the real screens; the Bank has to agree to the cent.
local pipe = assert(io.popen("lua5.3 ../tools/preview/pocket.lua ../tools/preview/paying.lua"
    .. " /dev/null 26 20 2>&1"))
local said = pipe:read("a")
pipe:close()
assert(said:find("paying: OK", 1, true), said:sub(1, 2000))
print("host_paying_test: OK")
