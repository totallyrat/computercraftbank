-- FoxyOS 19: every app and every device's screens, tapped and typed at random
-- against a real Bank (tools/preview/walk.lua). Nothing may stop.

local walks = {}
for _, id in ipairs({ "FOXY", "SHOP", "MUSIC", "YAP", "NET", "COMPANY", "WC", "RADIO", "MAIL",
    "INVT", "CLOUD", "ARTISTS" }) do walks[#walks + 1] = { "app|" .. id, 26, 20 } end
for _, id in ipairs({ "settings", "messages", "friends", "ccg", "quick", "myid", "tickets" }) do
    walks[#walks + 1] = { "open|" .. id, 26, 20 }
end
walks[#walks + 1] = { "home|", 26, 20 }
walks[#walks + 1] = { "desk|", 51, 19 }
for _, name in ipairs({ "admin", "border", "home", "casino", "console", "radio", "station", "cloud",
    "apps", "internet", "delivery", "pickup", "event", "player", "music" }) do
    walks[#walks + 1] = { "prog|" .. name, 51, 19 }
end
for _, walk in ipairs(walks) do
    local pipe = assert(io.popen(("WALK='%s|7|250' lua5.3 ../tools/preview/pocket.lua"
        .. " ../tools/preview/walk.lua /dev/null %d %d 2>&1"):format(walk[1], walk[2], walk[3])))
    local said = pipe:read("a")
    pipe:close()
    assert(said:find("done ", 1, true) and not said:find("CRASH", 1, true),
        walk[1] .. " stopped:\n" .. said:sub(1, 1500))
end
print("host_ui_walk_test: OK (" .. #walks .. " screens)")
