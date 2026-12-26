-- The Internet app, 12.0: Go, Saved and Recent along the bottom -- no More
-- since 12.0 Final: the address box suggests the sites you know as you
-- type. What you visit and save is kept on the phone; until 12.0 it was
-- forgotten every time the app closed.

package.path = "../?.lua;../?/init.lua;" .. package.path

colors = { white = 1, orange = 2, magenta = 4, lightBlue = 8, yellow = 16,
    lime = 32, pink = 64, gray = 128, lightGray = 256, cyan = 512,
    purple = 1024, blue = 2048, brown = 4096, green = 8192, red = 16384,
    black = 32768 }
os.epoch = os.epoch or function() return 0 end
local phone = require("phone_app_harness")

local visited = {}
local function browse(domain) visited[#visited + 1] = domain end
local kept = {}

-- A first visit: type an address, then save another site for later.
local script = phone.script()
phone.push(script.actions, "__type:address=foxden", "__enter:address")
-- The star beside a visited site keeps it.
phone.push(script.actions, "__type:address=shopland", "__enter:address", "star:1", "tab:saved",
function(seen)
    assert(phone.has(phone.last(seen), "shopland"), "it is on the Saved tab")
    return "home"
end)
phone.run({ file = "../internet.lua", script = script, kept = kept, browse = browse })
assert(visited[1] == "foxden", "Enter goes there")
assert(kept.value.history[2] == "foxden" and kept.value.bookmarks[1] == "shopland",
    "and both lists are kept on the phone")

-- Next time: both are still there, and the address box suggests them.
script = phone.script()
phone.push(script.actions, function(seen)
    assert(phone.has(phone.last(seen), "foxden"), "Go still shows the last visit")
    assert(not phone.has(phone.last(seen), "More"), "three tabs, and no More")
    return "__type:address=sho"
end, function(seen)
    -- Typing suggests the sites you saved or visited.
    assert(phone.has(phone.last(seen), "shopland"), "suggested")
    return "open:1"
end, "tab:saved", "star:1", function(seen)
    assert(phone.has(phone.last(seen), "Nothing saved yet"), "the star takes it off")
    return "tab:go"
end, "clear", "home")
phone.push(script.confirms, true)
phone.run({ file = "../internet.lua", script = script, kept = kept, browse = browse })
assert(visited[3] == "shopland", "a suggestion opens its site")
assert(#kept.value.bookmarks == 0 and #kept.value.history == 0,
    "removed from Saved, and what was visited cleared")

print("host_internet_app_test: OK")
