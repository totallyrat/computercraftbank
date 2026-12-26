local util = {}

local seeded = false
local WATCHDOG_YIELD_EVENT = "pumpe_work_slice"
local CHECKSUM_SLICE_BYTES = 2048

-- ComputerCraft stops programs which spend too long in Lua without yielding.
-- Queueing our own filtered event guarantees a real scheduler hand-off without
-- consuming input, modem, or timer events meant for the surrounding program.
function util.cooperativeYield()
    if type(os) ~= "table"
        or type(os.queueEvent) ~= "function"
        or type(os.pullEvent) ~= "function" then
        return false
    end
    os.queueEvent(WATCHDOG_YIELD_EVENT)
    os.pullEvent(WATCHDOG_YIELD_EVENT)
    return true
end

local function seedRandom()
    if seeded then return end
    seeded = true
    local seed = os.getComputerID() * 7919
    if os.epoch then
        seed = seed + (os.epoch("utc") % 2147483647)
    else
        seed = seed + math.floor(os.clock() * 100000)
    end
    math.randomseed(seed)
    math.random()
    math.random()
    math.random()
end

function util.nowMs()
    if os.epoch then
        return os.epoch("utc")
    end
    return math.floor(os.clock() * 1000)
end

function util.ingameDay()
    local ok, value = pcall(os.day, "ingame")
    if ok and type(value) == "number" then return value end
    return os.day()
end

function util.ingameTime()
    local ok, value = pcall(os.time, "ingame")
    if ok and type(value) == "number" then return value end
    return os.time()
end

-- A monotonic-enough in-game hour value that survives Bank Server restarts.
-- Unlike checking only os.day(), adding 24 here always means one full
-- Minecraft/ComputerCraft day, even when a bet is won near midnight.
function util.ingameMoment()
    return util.ingameDay() * 24 + util.ingameTime()
end

function util.formatIngameMoment(moment)
    moment = tonumber(moment) or util.ingameMoment()
    local day = math.floor(moment / 24)
    local rawTime = moment - day * 24
    local hour = math.floor(rawTime) % 24
    local minute = math.floor((rawTime - math.floor(rawTime)) * 60 + 0.5)
    if minute >= 60 then
        minute = 0
        hour = hour + 1
        if hour >= 24 then
            hour = 0
            day = day + 1
        end
    end
    return day, string.format("%02d:%02d", hour, minute)
end

function util.clockParts()
    local raw = util.ingameTime()
    local hour = math.floor(raw) % 24
    local minute = math.floor((raw - math.floor(raw)) * 60 + 0.5)
    if minute >= 60 then
        minute = 0
        hour = (hour + 1) % 24
    end
    return hour, minute
end

function util.formatClock(blink)
    local hour, minute = util.clockParts()
    return string.format("%02d%s%02d", hour, blink == false and " " or ":", minute)
end

-- A time as people type it -- 1830, 18:30, 18.30, 830 -- as "18:30", or nil.
function util.clockTime(text)
    local hours, minutes = tostring(text or ""):match("^%s*(%d%d?)[:%.]?(%d%d)%s*$")
    hours, minutes = tonumber(hours), tonumber(minutes)
    if not hours or hours > 23 or minutes > 59 then return nil end
    return string.format("%02d:%02d", hours, minutes)
end

function util.parseEventTime(value)
    if type(value) == "number" then
        return math.max(0, math.min(1439, math.floor(value)))
    end
    local hour, minute = tostring(value or ""):match("^(%d%d?):(%d%d)$")
    hour, minute = tonumber(hour), tonumber(minute)
    if not hour or not minute or hour > 23 or minute > 59 then return nil end
    return hour * 60 + minute
end

function util.eventCountdown(eventDay, eventTime)
    local targetMinute = util.parseEventTime(eventTime)
    if not targetMinute then return "Time TBA", nil end
    local nowHour, nowMinute = util.clockParts()
    local remaining = (tonumber(eventDay) - util.ingameDay()) * 1440
        + targetMinute - (nowHour * 60 + nowMinute)
    if remaining < 0 then return "Started", remaining end
    if remaining == 0 then return "Starting now", remaining end
    local days = math.floor(remaining / 1440)
    local hours = math.floor((remaining % 1440) / 60)
    local minutes = remaining % 60
    if days > 0 then
        return string.format("%dd %02dh %02dm", days, hours, minutes), remaining
    elseif hours > 0 then
        return string.format("%dh %02dm", hours, minutes), remaining
    end
    return string.format("%dm", minutes), remaining
end

function util.roundMoney(value)
    value = tonumber(value)
    if not value then return nil end
    return math.floor(value * 100 + 0.5) / 100
end

function util.transferBreakdown(value, feeRate)
    local amount = util.roundMoney(value)
    if not amount or amount <= 0 then return nil end
    feeRate = math.max(0, tonumber(feeRate) or 0)
    -- Round fees up to the nearest cent so splitting one transfer into many
    -- tiny transfers cannot avoid the configured percentage fee.
    local fee = math.ceil(amount * feeRate * 100 - 0.000000001) / 100
    return {
        amount = amount,
        fee = fee,
        total = util.roundMoney(amount + fee),
    }
end

function util.dailyLimitRemaining(alreadyUsed, amount, limit)
    alreadyUsed = util.roundMoney(alreadyUsed) or 0
    amount = util.roundMoney(amount)
    limit = util.roundMoney(limit)
    if not amount or amount <= 0 or not limit or limit < 0 then return false, 0 end
    local remaining = util.roundMoney(limit - alreadyUsed - amount)
    return remaining >= 0, math.max(0, remaining)
end

function util.money(value, symbol)
    value = tonumber(value) or 0
    symbol = symbol or "$"
    if value < 0 then return "-" .. util.money(-value, symbol) end
    if math.floor(value) == value then
        return symbol .. tostring(math.floor(value))
    end
    return string.format("%s%.2f", symbol, value)
end

function util.clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function util.trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end

function util.normalName(value)
    return string.lower(util.trim(value))
end

function util.hex32(value)
    value = math.floor(tonumber(value) or 0) % 4294967296
    local alphabet, output = "0123456789abcdef", {}
    for index = 8, 1, -1 do
        local digit = value % 16
        output[index] = alphabet:sub(digit + 1, digit + 1)
        value = math.floor(value / 16)
    end
    return table.concat(output)
end

function util.checksum(body)
    local hash = 5381
    body = tostring(body or "")
    for index = 1, #body do
        hash = (hash * 33 + string.byte(body, index)) % 4294967296
        if index % CHECKSUM_SLICE_BYTES == 0 then
            util.cooperativeYield()
        end
    end
    return util.hex32(hash)
end

function util.hashPin(pin)
    return util.checksum(pin)
end

function util.validPin(pin)
    return type(pin) == "string" and pin:match("^%d%d%d%d$") ~= nil
end

function util.randomString(length, alphabet)
    seedRandom()
    alphabet = alphabet or "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    local out = {}
    for i = 1, length do
        local index = math.random(1, #alphabet)
        out[i] = alphabet:sub(index, index)
    end
    return table.concat(out)
end

function util.token(prefix)
    return (prefix or "TOK") .. "_" .. util.randomString(24)
end

function util.copy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local result = {}
    seen[value] = result
    for key, item in pairs(value) do
        result[util.copy(key, seen)] = util.copy(item, seen)
    end
    return result
end

function util.sortedValues(map, predicate, sorter)
    local values = {}
    for _, value in pairs(map or {}) do
        if not predicate or predicate(value) then
            values[#values + 1] = value
        end
    end
    table.sort(values, sorter)
    return values
end

function util.safeText(value, maxLength)
    local text = tostring(value or ""):gsub("[%c]", " ")
    if maxLength and #text > maxLength then
        text = text:sub(1, maxLength)
    end
    return text
end

function util.readFile(path)
    if not fs.exists(path) or fs.isDir(path) then return nil end
    local handle = fs.open(path, "r")
    if not handle then return nil end
    local body = handle.readAll()
    handle.close()
    return body
end

function util.writeFile(path, body)
    local directory = fs.getDir(path)
    if directory ~= "" and not fs.exists(directory) then
        fs.makeDir(directory)
    end
    local handle = assert(fs.open(path, "w"))
    handle.write(body)
    handle.close()
end

function util.loadTable(path, fallback)
    local body = util.readFile(path)
    if not body then return util.copy(fallback) end
    local ok, value = pcall(textutils.unserialize, body)
    if ok and type(value) == "table" then return value end
    return util.copy(fallback)
end

function util.saveTable(path, value)
    local temp = path .. ".tmp"
    util.writeFile(temp, textutils.serialize(value, { compact = true }))
    if fs.exists(path) then fs.delete(path) end
    fs.move(temp, path)
end

function util.page(items, page, pageSize)
    pageSize = math.max(1, pageSize or 5)
    local pages = math.max(1, math.ceil(#items / pageSize))
    page = util.clamp(page or 1, 1, pages)
    local output = {}
    local first = (page - 1) * pageSize + 1
    local last = math.min(#items, first + pageSize - 1)
    for i = first, last do output[#output + 1] = items[i] end
    return output, page, pages
end

-- The Account ID, and the one rule that keeps a transfer between banks safe.
-- This lives in util rather than a library of its own because every bank on
-- the network needs it -- Foxy and every third-party bank -- and a brand new
-- lib/ file would be downloaded by nobody: an updater fetches the shared
-- files it was built knowing about, so a Bank updating into 9.0 would land
-- without it and fail to load. Two implementations of "apply this transfer
-- once" is two chances to create money out of nothing, so there is one.
util.ledger = {}

-- Sixteen digits: four naming the bank, twelve naming the account in it.
util.ledger.LENGTH = 16
util.ledger.BANK_DIGITS = 4

function util.ledger.clean(value)
    return (tostring(value or ""):gsub("%D", ""))
end

function util.ledger.valid(accountId)
    accountId = util.ledger.clean(accountId)
    return #accountId == util.ledger.LENGTH and accountId or nil
end

-- Shown in groups so it can be read off one screen and typed into another.
function util.ledger.format(accountId)
    accountId = tostring(accountId or "")
    if #accountId ~= util.ledger.LENGTH then return accountId end
    return accountId:sub(1, 4) .. " " .. accountId:sub(5, 8) .. " "
        .. accountId:sub(9, 12) .. " " .. accountId:sub(13, 16)
end

function util.ledger.bankOf(accountId)
    accountId = util.ledger.valid(accountId)
    return accountId and accountId:sub(1, util.ledger.BANK_DIGITS) or nil
end

function util.ledger.hostFor(bankCode)
    return "LEDGER_" .. tostring(bankCode)
end

-- A bank's four digits, derived from its name so the same bank always gets
-- the same code without anybody having to keep a register. 0001 is Foxy's
-- and is never handed out to anybody else.
function util.ledger.codeFor(name)
    local hash = tonumber(util.checksum(tostring(name or "")):sub(1, 6), 16)
    local code = string.format("%04d", (hash or 0) % 10000)
    if code == "0001" then code = "0002" end
    return code
end

function util.ledger.newId(bankCode, taken)
    local id
    repeat
        id = tostring(bankCode) .. util.randomString(12, "0123456789")
    until not (taken or {})[id]
    return id
end

-- Apply once, however many times it arrives ------------------------------------
-- A transfer that is retried after a lost reply must not be credited twice,
-- and one that never arrived must not be silently assumed. Both banks keep
-- the same record and answer the same question about it.

function util.ledger.applied(store, transferId)
    return store[tostring(transferId or "")]
end

-- Runs `apply` only the first time this id is seen, and returns what
-- happened along with whether it had already been done.
function util.ledger.applyOnce(store, transferId, amount, apply, now)
    transferId = tostring(transferId or "")
    local already = store[transferId]
    if already then return already.amount, true end
    apply()
    store[transferId] = { amount = amount, at = now or util.nowMs() }
    return amount, false
end

-- The record only has to outlive the sender's retries.
function util.ledger.forget(store, olderThanMs, now)
    local cutoff = (now or util.nowMs()) - (olderThanMs or 24 * 60 * 60 * 1000)
    for id, entry in pairs(store) do
        if (entry.at or 0) < cutoff then store[id] = nil end
    end
end

-- What an unanswered transfer means -------------------------------------------
-- A reply carrying a code means the far bank spoke and refused, so nothing
-- was applied there and the money can safely go back. No code means nobody
-- answered, and the transfer might have landed or might not: giving the
-- money back on that guess is exactly how it gets created twice over. That
-- case is parked and settled later by asking.
function util.ledger.outcome(credited, err, code)
    if credited then return "sent" end
    if code then return "refused", err, code end
    return "unknown", err
end

-- FoxyOS 15.1: Beta Updates on every device. A beta is numbered half way
-- to the release it comes before (FoxyOS 16 Beta is 15.5), so a minor
-- version of 5 is a beta wherever it turns up. Signing a device up is a
-- file of its own beside its programs, so an update -- which rewrites
-- config.lua -- never takes the choice away.
function util.isBetaVersion(value)
    return tostring(value or ""):match("^%d+%.5%.%d+") ~= nil
end

local function betaFile(root)
    return fs.combine(root or "/pumpe", "beta_updates.dat")
end

function util.betaJoined(root)
    if type(fs) ~= "table" then return false end
    local saved = util.loadTable(betaFile(root), {})
    return type(saved) == "table" and saved.joined == true
end

function util.setBetaJoined(root, joined)
    util.saveTable(betaFile(root), { joined = joined == true })
end

-- Subscriptions, FoxyOS 16.3: charged every 1, 2, 5, 10 or 15 days rather
-- than only every day. What a request asked for, as a number of days this
-- release allows, or nil. "day" is how a daily one was asked for before.
function util.billingDays(value, allowed)
    if value == "day" then return 1 end
    local days = math.floor(tonumber(value) or 0)
    for _, choice in ipairs(type(allowed) == "table" and allowed
        or { 1, 2, 5, 10, 15 }) do
        if days == choice then return days end
    end
    return nil
end

-- "a day", "every 5 days": how often, after an amount.
function util.everyText(days)
    days = math.floor(tonumber(days) or 1)
    if days <= 1 then return "a day" end
    return "every " .. days .. " days"
end

-- A file's size the way FoxyCloud shows it: 512 B, 4.2 KB, 100 KB.
function util.sizeText(bytes)
    bytes = math.max(0, math.floor(tonumber(bytes) or 0))
    if bytes < 1024 then return bytes .. " B" end
    local kb = bytes / 1024
    if kb >= 1024 then
        local mb = kb / 1024
        if mb >= 100 or mb == math.floor(mb) then return math.floor(mb + 0.5) .. " MB" end
        return string.format("%.1f MB", mb)
    end
    if kb >= 100 or kb == math.floor(kb) then
        return math.floor(kb + 0.5) .. " KB"
    end
    return string.format("%.1f KB", kb)
end

-- App icons, FoxyOS 17: eight pixels across by six down, a colour in each,
-- written as six rows of eight colour digits (0-f, as blit takes them)
-- joined by "/". An app carries its own in its file, on a line of its own:
--     -- PUMPE APP ICON: 11ffff11/11111111/...
function util.validIcon(icon)
    if type(icon) ~= "string" or #icon ~= 53 then return false end
    local rows = 0
    for row in (icon .. "/"):gmatch("([^/]*)/") do
        if not row:match("^[0-9a-f]+$") or #row ~= 8 then return false end
        rows = rows + 1
    end
    return rows == 6
end

-- FoxyOS 18.3: a cover -- a song's, a radio's, a playlist's -- is drawn the
-- way an icon is, bigger. FoxyOS 18.4: square, 12x12 pixels, 6x4 cells.
function util.validCover(cover)
    if type(cover) ~= "string" or #cover ~= 12 * 12 + 11 then return false end
    local rows = 0
    for row in (cover .. "/"):gmatch("([^/]*)/") do
        if not row:match("^[0-9a-f]+$") or #row ~= 12 then return false end
        rows = rows + 1
    end
    return rows == 12
end

function util.appIcon(body)
    local icon = tostring(body or ""):match("%-%-%s*PUMPE APP ICON:%s*([0-9a-f/]+)")
    return util.validIcon(icon) and icon or nil
end

-- The app's file with this icon in it: in place of the one it had, or as a
-- comment line near the top -- under the app's own "-- PUMPE APP:" line, if
-- it starts with one -- where the Pocket reads its header. A comment changes
-- nothing about the program.
function util.withIcon(body, icon)
    body = tostring(body or "")
    if not util.validIcon(icon) then return body end
    local line = "-- PUMPE APP ICON: " .. icon
    local replaced, count = body:gsub("%-%-%s*PUMPE APP ICON:[^\n]*", line, 1)
    if count > 0 then return replaced end
    local first, rest = body:match("^(%-%-%s*PUMPE[^\n]*\n)(.*)$")
    if first then return first .. line .. "\n" .. rest end
    return line .. "\n" .. body
end

return util
