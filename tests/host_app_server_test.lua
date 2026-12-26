-- The App Server: publishing, chunked downloads, ownership, and the one
-- question it asks the Bank. Downloads must never reach the Bank at all --
-- carrying them is the whole reason this machine exists.

package.path = "../?.lua;../?/init.lua;" .. package.path

colors = {
    white = 1, orange = 2, magenta = 4, lightBlue = 8,
    yellow = 16, lime = 32, pink = 64, gray = 128,
    lightGray = 256, cyan = 512, purple = 1024, blue = 2048,
    brown = 4096, green = 8192, red = 16384, black = 32768,
}

os.day = function() return 400 end
os.time = function() return 12 end
os.epoch = function() return 1000 end
os.getComputerID = function() return 5 end

local files = {}
local function canonical(path)
    path = tostring(path or ""):gsub("/+", "/"):gsub("/$", "")
    if path:sub(1, 1) ~= "/" then path = "/" .. path end
    return path
end
fs = {
    getDir = function() return "/pumpe" end,
    combine = function(left, right)
        return canonical(tostring(left):gsub("/+$", "") .. "/"
            .. tostring(right):gsub("^/+", ""))
    end,
    exists = function(path) return files[canonical(path)] ~= nil end,
    isDir = function() return false end,
    makeDir = function() end,
    delete = function(path) files[canonical(path)] = nil end,
    open = function(path, mode)
        path = canonical(path)
        if mode and mode:find("r") then
            if not files[path] then return nil end
            return { readAll = function() return files[path] end,
                close = function() end }
        end
        local chunks = {}
        return { write = function(v) chunks[#chunks + 1] = tostring(v) end,
            close = function() files[path] = table.concat(chunks) end }
    end,
}
shell = { getRunningProgram = function() return "/pumpe/app_server.lua" end }
term = { current = function()
    return { getSize = function() return 51, 19 end }
end }
sleep = function() end
peripheral = { getNames = function() return {} end,
    getType = function() return "modem" end }
rednet = { isOpen = function() return true end, open = function() end,
    lookup = function() return 1 end, host = function() end }

local util = require("lib.util")
util.loadTable = function(_, fallback) return util.copy(fallback) end
util.saveTable = function() end
package.loaded["lib.util"] = util

-- The two things the App Server asks the Bank: who a developer is, and --
-- since 9.2 -- who to pay for anything an app sells.
local bankCalls = {}
local ownerSet
package.loaded["lib.net"] = {
    client = function()
        return {
            discover = function() return 1 end,
            request = function(_, action, payload)
                bankCalls[#bankCalls + 1] = action
                if action == "DEV_VERIFY" then
                    if payload.developer_token == "GOOD" then
                        return { name = "Shop Owner",
                            account_id = "ACC000004" }
                    end
                    return nil, "That developer is not registered"
                end
                if action == "APP_OWNER_SET" then
                    ownerSet = payload
                    return { ok = true }
                end
                error("the App Server must not ask the Bank for " .. action)
            end,
        }
    end,
    host = function() end,
    autoUpdate = function() end,
    reply = function() end,
}

PUMPE_TEST_MODE = true
local server = assert(loadfile("../app_server.lua"))()
PUMPE_TEST_MODE = nil
local actions = server.actions

local function rejected(action, expectedCode, payload)
    local ok, result = pcall(action, payload)
    assert(not ok, "request should have been rejected")
    assert(type(result) == "table" and result.code == expectedCode,
        "expected " .. expectedCode .. ", got " .. tostring(result.code))
end

local function readFile(path)
    local handle = assert(io.open(path, "r"))
    local body = handle:read("a")
    handle:close()
    return body
end

local GOOD = { developer_id = "DEV001", developer_token = "GOOD" }
local BODY = "return function(api) return api end\n"

-- Publishing -----------------------------------------------------------------

assert(#actions.APP_LIST().apps == 0, "a fresh store is empty")

rejected(actions.APP_PUBLISH, "DEV_REQUIRED", { name = "Nope", body = BODY })
rejected(actions.APP_PUBLISH, "DEV_UNKNOWN", {
    developer_id = "DEV001", developer_token = "WRONG",
    name = "Nope", body = BODY,
})
rejected(actions.APP_PUBLISH, "APP_INVALID", {
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Broken", body = "this is not lua ===",
})
rejected(actions.APP_PUBLISH, "EMPTY_APP", {
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Empty", body = "",
})

local published = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Notes", description = "Jot things down", body = BODY,
}).app
assert(published.name == "Notes" and published.version == 1)
assert(published.author == "Shop Owner", "the Bank names the author")
assert(published.size == #BODY and published.checksum == util.checksum(BODY))
assert(#actions.APP_LIST().apps == 1)

-- Republishing the same app is an update, not a second copy.
local BODY2 = BODY .. "-- v2\n"
local updated = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    app_id = published.app_id,
    name = "Notes", description = "Jot things down", body = BODY2,
}).app
assert(updated.app_id == published.app_id and updated.version == 2)
assert(#actions.APP_LIST().apps == 1, "still one app in the catalogue")

-- Downloads ------------------------------------------------------------------

local before = #bankCalls
local collected, offset = {}, 0
while offset < updated.size do
    local chunk = actions.APP_CHUNK({
        app_id = updated.app_id, offset = offset, limit = 8,
    })
    assert(#chunk.data > 0, "a chunk must carry something")
    collected[#collected + 1] = chunk.data
    offset = chunk.next_offset
end
assert(table.concat(collected) == BODY2, "the file arrives whole")
assert(#bankCalls == before,
    "downloading must never reach the Bank; that is what this server is for")
assert(actions.APP_INFO({ app_id = updated.app_id }).app.downloads == 1,
    "one download is counted per fetch, not per chunk")

rejected(actions.APP_CHUNK, "NOT_FOUND", { app_id = "NOPE", offset = 0 })

-- Ownership ------------------------------------------------------------------

local OTHER = { developer_id = "DEV002", developer_token = "GOOD" }
-- The Bank vouches for the token, but the app still belongs to whoever
-- published it.
rejected(actions.APP_PUBLISH, "NOT_YOURS", {
    developer_id = OTHER.developer_id, developer_token = OTHER.developer_token,
    app_id = updated.app_id, name = "Stolen", body = BODY,
})
rejected(actions.APP_DELETE, "NOT_YOURS", {
    developer_id = OTHER.developer_id, developer_token = OTHER.developer_token,
    app_id = updated.app_id,
})

assert(actions.APP_DELETE({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    app_id = updated.app_id,
}).removed == updated.app_id)
assert(#actions.APP_LIST().apps == 0, "and it leaves the catalogue")
rejected(actions.APP_INFO, "NOT_FOUND", { app_id = updated.app_id })

-- Apps shipped with the server, 11.1 -------------------------------------------------
-- An App Server offers what is on its own disk, and its disk holds what its
-- role downloads. So an app it ships but never downloads is an app nobody
-- can find in the App Browser -- FoxMail, in 11.0. Every shipped app must
-- be in the role's files.
local update = require("lib.update")
local downloads = {}
for _, path in ipairs(update.rolePaths("apps")) do downloads[path] = true end
for _, shipped in ipairs(server.shipped) do
    assert(downloads[shipped.file], shipped.file .. " is shipped by the App"
        .. " Server but not in the files the apps role downloads")
end
local function listedId(id)
    for _, app in ipairs(actions.APP_LIST().apps) do
        if app.app_id == id then return app end
    end
end
-- Not on disk yet: not listed. Once an update has fetched it, the next
-- start lists it, from PUMPE.
files["/pumpe/company.lua"] = nil
server.seed()
assert(not listedId("COMPANY"), "nothing to offer without the file")
files["/pumpe/company.lua"] = "return function(api) end\n"
server.seed()
local company = listedId("COMPANY")
assert(company and company.name == "Company" and company.author == "FoxyOS",
    "the Company app is in the App Browser, from FoxyOS")
-- FoxyOS 14: INVT, made by Foxy.
files["/pumpe/invt.lua"] = "-- PUMPE APP: INVT\nreturn function(api) end\n"
server.seed()
local invite = listedId("INVT")
assert(invite and invite.name == "INVT" and invite.author == "Foxy",
    "INVT is in the App Browser, by Foxy")
-- FoxyOS 17: an app's icon is listed with it, read from its own file --
-- shipped apps and published ones alike.
local function realFile(name)
    local handle = assert(io.open("../" .. name, "r"))
    local body = handle:read("a")
    handle:close()
    return body
end
files["/pumpe/yap.lua"] = realFile("yap.lua")
server.seed()
local yap = listedId("YAP")
assert(yap and util.validIcon(yap.icon) and yap.icon == util.appIcon(realFile("yap.lua")),
    "Yap! is listed with its icon")
local painted = "eeeeeeee/e000000e/e0eeee0e/e0eeee0e/e000000e/eeeeeeee"
local withIcon = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Painted", description = "Has an icon",
    body = util.withIcon("return function(api) end\n", painted),
}).app
assert(withIcon.icon == painted, "an icon from Icon Creator is listed too")
actions.APP_DELETE({ developer_id = GOOD.developer_id,
    developer_token = GOOD.developer_token, app_id = withIcon.app_id })

-- Games, 12.0 Final ------------------------------------------------------------------
-- An app is for the PUMPE and a game is for a CCG in Home Mode. The App
-- Browser asks with no kind -- as every PUMPE before this release does --
-- and gets apps; the CCG's Game Browser asks for games.
local GAME = "return { new = function() return { score = 0 } end,"
    .. " draw = function() end }\n"
local game = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    kind = "game", name = "Blocks", description = "Stack them", body = GAME,
}).app
assert(game.kind == "game")
local function listed(list, id)
    for _, app in ipairs(list) do
        if app.app_id == id then return app end
    end
end
assert(not listed(actions.APP_LIST().apps, game.app_id),
    "a Pocket's App Browser never lists a game")
assert(not listed(actions.APP_LIST({ kind = "app" }).apps, game.app_id))
local games = actions.APP_LIST({ kind = "game" }).apps
assert(listed(games, game.app_id), "the Game Browser lists it")
for _, entry in ipairs(games) do
    assert(entry.kind == "game", "and nothing but games")
end
assert(not listed(actions.APP_BANKS().apps, game.app_id))
-- What it is was chosen when it first went out.
local again = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    app_id = game.app_id, kind = "app", name = "Blocks", body = GAME .. "-- 2\n",
}).app
assert(again.kind == "game" and again.version == 2,
    "republishing is an update to what it already is")
-- An app published with no kind is an app, as before.
local plain = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Plain", body = BODY,
}).app
assert(plain.kind == "app" and listed(actions.APP_LIST().apps, plain.app_id))

-- Brick Breaker ships with the server, as a game.
files["/pumpe/brickbreaker.lua"] = readFile("../brickbreaker.lua")
server.seed()
local bricks = listed(actions.APP_LIST({ kind = "game" }).apps, "BRICKS")
assert(bricks and bricks.name == "Brick Breaker" and bricks.author == "FoxyOS",
    "Brick Breaker is in the Game Browser, from FoxyOS")
assert(not listed(actions.APP_LIST().apps, "BRICKS"))

-- FoxyOS 14.1, for the App Browser's front page in 15 ---------------------------
-- Latest is the newest apps, numbered as they first arrive: an update keeps
-- its place. Trending is the last week of downloads, a week of in-game days.
local function entry(appId)
    return listed(actions.APP_LIST().apps, appId)
end
local newest = actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    name = "Fresh", body = BODY,
}).app
assert(newest.added and newest.added > entry(plain.app_id).added,
    "a new app is newer than every app before it")
local notesAdded = entry(plain.app_id).added
actions.APP_PUBLISH({
    developer_id = GOOD.developer_id, developer_token = GOOD.developer_token,
    app_id = plain.app_id, name = "Plain", body = BODY .. "-- v2\n",
})
assert(entry(plain.app_id).added == notesAdded, "an update is not a new app")
assert(entry(newest.app_id).trending == 0, "nobody has it yet")
local function download(appId, day)
    os.day = function() return day end
    actions.APP_CHUNK({ app_id = appId, offset = 0, limit = 10 })
    -- Later pieces of the same download are not more downloads.
    actions.APP_CHUNK({ app_id = appId, offset = 10, limit = 10 })
end
download(newest.app_id, 400)
download(newest.app_id, 403)
download(newest.app_id, 406)
download(plain.app_id, 406)
os.day = function() return 406 end
assert(entry(newest.app_id).trending == 3, "three this week: "
    .. tostring(entry(newest.app_id).trending))
assert(entry(plain.app_id).trending == 1)
os.day = function() return 408 end
assert(entry(newest.app_id).trending == 2, "a download older than a week stops counting")
download(newest.app_id, 420)
assert(server.state.apps[newest.app_id].daily[400] == nil,
    "and is forgotten, so the record stays small")
assert(entry(newest.app_id).trending == 1 and entry(plain.app_id).trending == 0)
os.day = function() return 400 end

-- FoxyOS 19: a Pocket still on 18 is told of the version it already has, and
-- one on 19 of the new one.
do
    local yap = server.state.apps.YAP
    local function told(release)
        for _, app in ipairs(actions.APP_LIST({ release = release }).apps) do
            if app.app_id == "YAP" then return app.version end
        end
    end
    local was = yap.version
    yap.before_19, yap.checksum = nil, "another"
    server.seed()
    yap = server.state.apps.YAP
    assert(yap.version == was + 1 and yap.before_19 == was, "a release brings a new Yap!")
    assert(told(nil) == was and told("18.4.1") == was, "a Pocket on 18 keeps the one it has")
    assert(told("19.0.0") == was + 1 and told("20.1.0") == was + 1, "one on 19 fetches it")
    yap.checksum = "another"
    server.seed()
    assert(server.state.apps.YAP.before_19 == was and told(nil) == was
        and told("19.1.0") == was + 2, "also after the next release")
end

print("host_app_server_test: OK")

-- 9.2: publishing is when the Bank is told who owns an app, because it is
-- the only moment anybody knows both the app id and the developer. Without
-- it an app can sell things and nobody is paid.
assert(ownerSet and ownerSet.app_id and ownerSet.app_name,
    "publishing tells the Bank who owns the app")
assert(ownerSet.developer_token == "GOOD",
    "and proves it with the developer's own token")
