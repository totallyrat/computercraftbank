local ROOT = fs.getDir(shell.getRunningProgram())
if ROOT == "" then ROOT = "." end
package.path = package.path .. ";" .. fs.combine(ROOT, "?.lua")
    .. ";" .. fs.combine(ROOT, "?/init.lua")

-- Stamped by tools/build_release_manifest.js. A program running beside a
-- config.lua from a different release means a partial install.
local PROGRAM_VERSION = "18.4.1"
local config = require("config")
local util = require("lib.util")
local net = require("lib.net")
local ui = require("lib.ui")

local target = term.current()
local client = net.client(config)
local governmentToken
local running = true
-- 12.0: this terminal's main colour, orange unless the government chose one.
if type(ui.useMainColor) == "function" then ui.useMainColor(ROOT) end

local function money(value)
    return util.money(value, config.currency)
end

local function request(action, payload, silent)
    payload = payload or {}
    if governmentToken and not payload.government_token then
        payload.government_token = governmentToken
    end
    local result, err, code = client:request(action, payload)
    if not result and not silent then ui.networkError(target, err) end
    if code == "GOVERNMENT_AUTH" then governmentToken = nil end
    return result, err, code
end

local NOBODY = "The Bank is not answering"

local function login()
    local result
    ui.form(target, { title = "Admin Terminal", hint = "Government administration",
        submit = "Unlock", fields = { { id = "key", label = "Security key", mode = "text",
            maxLength = 64, mask = true } }, check = function(values)
                local why
                result, why = client:request("GOVERNMENT_LOGIN", { key = values.key })
                return not result and (why or NOBODY) or nil
            end })
    if not result then return false end
    governmentToken = result.government_token
    ui.message(target, "success", "Access granted", "Terminal unlocked", 0.8)
    if type(ui.hasMainColor) == "function" and not ui.hasMainColor(ROOT) then
        ui.pickMainColor(target, ROOT, "Terminal colour")
    end
    return true
end

local function loginScreen()
    while running and not governmentToken do
        local scene = ui.callout(target, { color = ui.theme.warning, big = "Admin",
            kicker = "Government administration", title = "Restricted system",
            body = "Every action is logged by the Bank.",
            yes = { "login", "Unlock", ui.theme.warning }, no = { "exit", "Close" } })
        local action = scene:wait({ tickRate = 5 })
        if action == "login" then login()
        elseif action == "exit" or action == "__terminate" then running = false end
    end
end

local function percent(id, label, value)
    return { id = id, label = label .. ", percent", kind = "number", maxLength = 6,
        value = value and tostring(value) or nil }
end

local function openPeriod()
    local result
    ui.form(target, { title = "Open a tax period", hint = "Today is day " .. util.ingameDay(),
        submit = "Open", fields = {
            { id = "end_day", label = "Its last day", kind = "integer", maxLength = 8,
                value = tostring(util.ingameDay() + 7) },
            percent("personal", "People pay", 10), percent("commercial", "Companies pay", 15),
            { id = "threshold", label = "Only who earned at least", kind = "number",
                maxLength = 12, value = "1500" },
        }, check = function(values)
            local why
            result, why = request("OPEN_TAX_PERIOD", {
                end_day = tonumber(values.end_day),
                personal_rate = tonumber(values.personal),
                commercial_rate = tonumber(values.commercial),
                threshold = tonumber(values.threshold),
            }, true)
            return not result and (why or NOBODY) or nil
        end })
    if result then
        ui.message(target, "success", "Period open", "Until day " .. result.period.end_day, 1.1)
    end
end

local function setRates()
    local result
    ui.form(target, { title = "Tax rates", hint = "For the period that is open", submit = "Save",
        fields = { percent("personal", "People pay"), percent("commercial", "Companies pay") },
        check = function(values)
            local why
            result, why = request("SET_TAX_RATES", {
                personal_rate = tonumber(values.personal),
                commercial_rate = tonumber(values.commercial),
            }, true)
            return not result and (why or NOBODY) or nil
        end })
    if result then
        ui.message(target, "success", "Rates changed", result.period.period_id, 0.9)
    end
end

local function revenueScreen()
    local result = request("TAX_OVERVIEW")
    if not result then return end
    local seen = { offset = 0 }
    while true do
        local _, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Collected", "Every tax period", util.formatClock())
        ui.big(target, 2, 5, ui.amount(result.total_revenue, config.currency), ui.theme.success)
        local scene = ui.scene(target)
        local rows = {}
        for index, period in ipairs(result.periods) do
            local open = period.status == "open"
            rows[index] = { title = period.period_id, detail = period.submitted .. " of "
                .. period.requested .. " filed" .. (open and ", open" or ""),
                right = money(period.collected), rightInk = open and ui.theme.success or nil,
                mark = open and ui.theme.warning or ui.theme.muted }
        end
        if #rows == 0 then
            ui.empty(target, 8, height - 1, "No periods yet", "Open one on the Tax tab.")
        end
        scene:rows(rows, { top = 8, bottom = height - 1, state = seen })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
    end
end

local function stateDeposit()
    local result
    ui.form(target, { title = "State deposit", hint = "From the state to one account",
        submit = "Pay it out", fields = {
            { id = "recipient", label = "Foxy Account", mode = "text", maxLength = 20 },
            { id = "amount", label = "Amount", kind = "number", maxLength = 14 },
            { id = "reason", label = "Why? They see it", mode = "text", maxLength = 60 },
        }, check = function(values)
            local why
            result, why = request("STATE_DEPOSIT", { recipient = values.recipient,
                amount = tonumber(values.amount), reason = values.reason }, true)
            return not result and (why or NOBODY) or nil
        end })
    if result then
        ui.message(target, "success", "Paid out",
            money(result.amount) .. " to " .. result.account.name, 1)
    end
end

-- Facts on a page of their own: what, and how much, down to the bottom.
local function factsScreen(title, hint, facts, draw)
    while true do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, title, hint, util.formatClock())
        local y = draw and draw(5) or 5
        for _, fact in ipairs(facts) do
            if y <= height - 1 then
                ui.text(target, 2, y, fact[1], ui.theme.muted)
                local value = ui.truncate(tostring(fact[2]), width - #fact[1] - 4)
                ui.text(target, width - #value, y, value, fact[3] or ui.theme.ink)
            end
            y = y + 2
        end
        local scene = ui.scene(target)
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
    end
end

local function auditCompany()
    local result
    ui.form(target, { title = "Audit a company", hint = "Its books, as the Bank has them",
        submit = "Look it up", fields = { { id = "query", label = "Its name or tax ID",
            mode = "text", maxLength = 30 } }, check = function(values)
                local why
                result, why = request("AUDIT_COMPANY", { query = values.query }, true)
                return not result and (why or NOBODY) or nil
            end })
    if not result then return end
    local company = result.company
    local active = company.status == "active"
    factsScreen(company.name, "Tax ID " .. tostring(company.tax_id), {
        { "Status", active and "Active" or tostring(company.status), active and ui.theme.success
            or ui.theme.danger },
        { "Owner", result.owner_name },
        { "Terminals", #company.linked_terminal_ids },
        { "Items at the till", #company.quick_items },
    })
end

local function statsScreen()
    local result = request("GOVERNMENT_STATS")
    if not result then return end
    factsScreen("The Bank", "Server v" .. result.version, {
        { "Payments", result.transactions }, { "Declarations", result.declarations },
        { "Up for", math.floor((tonumber(result.uptime) or 0) / 60) .. " min" },
    }, function(y)
        return ui.stats(target, y, { { "Accounts", result.accounts, ui.theme.accent },
            { "Companies", result.companies, colors.magenta },
            { "Tax", ui.amount(result.tax_revenue, config.currency), ui.theme.success } })
    end)
end

local function closePeriod()
    local overview = request("TAX_OVERVIEW")
    if not overview then return end
    local open
    for _, period in ipairs(overview.periods) do
        if period.status == "open" then open = period break end
    end
    if not open then
        ui.message(target, "info", "No open period", "Nothing to close", 1)
        return
    end
    if not ui.confirm(target, "Close " .. open.period_id,
        open.submitted .. " of " .. open.requested .. " declarations are in",
        "Close it", "Back") then return end
    local result, err = request("CLOSE_TAX_PERIOD", {
        period_id = open.period_id,
    }, true)
    if result then
        ui.message(target, "success", "Period closed", open.period_id, 1)
    else ui.message(target, "error", "Close failed", err, 1.1) end
end

-- Admin controls -------------------------------------------------------------

local function adminRequest(action, payload, silent)
    payload = payload or {}
    payload.government_token = governmentToken
    local result, err = client:request(action, payload)
    if not result and not silent then ui.networkError(target, err) end
    return result, err
end

-- An amount and why, on one page, and the request in its check. Returns what
-- the Bank answered.
local function amountForm(card, title, hint, submit, action, field)
    local result
    ui.form(target, { title = title, hint = hint, submit = submit, fields = {
        { id = "amount", label = "Amount", kind = "number", maxLength = 12 },
        { id = "reason", label = "Why? They see it", mode = "text", maxLength = 50,
            minLength = 2 },
    }, check = function(values)
        local amount = tonumber(values.amount)
        if not amount or amount <= 0 then return "Enter an amount", "amount" end
        local why
        result, why = adminRequest(action, { account_id = card.account_id, amount = amount,
            [field or "reason"] = values.reason }, true)
        return not result and (why or NOBODY) or nil
    end })
    return result
end

-- Everything that can be done to one account, in one place.
-- A thread between the state and one account. Only the government moves
-- money in it, but the holder can answer and can settle what is asked, which
-- is what makes it usable for a speeding ticket rather than a broadcast.
local function messageThread(card)
    local afterSeq, messages, back, more, stale = 0, {}, 0, false, true
    local field = ui.field({ maxLength = 120, placeholder = "Message", mode = "text" })
    field.auto = true
    while running and governmentToken do
        local width, height = target.getSize()
        local loaded = (stale or ui.typingPause() == 0) and adminRequest("ADMIN_MESSAGE_HISTORY", {
            account_id = card.account_id,
            after_seq = afterSeq,
        }, true)
        for _, item in ipairs(loaded and loaded.messages or {}) do
            messages[#messages + 1] = item
            afterSeq = math.max(afterSeq, item.seq or 0)
        end
        while #messages > 40 do table.remove(messages, 1) end
        stale = false
        ui.clear(target)
        ui.header(target, card.name, "From the government", util.formatClock())
        local scene = ui.scene(target)
        local floor = scene:composer(field, { idle = { "money", config.currency or "$" } })
        local list = {}
        for index, item in ipairs(messages) do
            local mine = item.sender_id == "GOVERNMENT"
            local asked = item.kind == "money_request"
            local text = asked and ("Pay " .. money(item.amount) .. (item.body and item.body ~= ""
                and (": " .. item.body) or "") .. (item.status == "paid" and " (paid)" or ""))
                or tostring(item.body or "Money")
            local shade = asked and ui.theme.warning or item.kind == "money_sent"
                and ui.theme.success or nil
            list[index] = { mine = mine, lines = ui.wrap(text, width - 10), background = shade }
        end
        if #list == 0 then
            ui.empty(target, 5, floor, "No messages yet", "They can answer, and pay what is asked"
                .. " for, from their Pocket.")
        else
            more = ui.bubbles(scene, list, 5, floor, back)
        end
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 2 })
        field.clock = action == "__tick" and field.clock + 1 or 0
        if action == "back" or action == "__terminate" then return end
        if action == "send" or action == "submit:message" then
            local body = util.trim(field.value)
            if body ~= "" and adminRequest("ADMIN_MESSAGE",
                { account_id = card.account_id, body = body }) then
                field.value, field.cursor, field.top, back = "", 0, 1, 0
                stale = true
            end
        elseif action == "money" then
            local what = ui.choose(target, { title = "Money", hint = card.name, items = {
                { id = "demand", title = "Ask for money", detail = "They pay it in the chat",
                    mark = ui.theme.warning, right = "\16" },
                { id = "pay", title = "Send money", detail = "From the state",
                    mark = ui.theme.success, right = "\16" } } })
            if what and what.id == "demand" then
                amountForm(card, "Ask for money", card.name, "Ask", "ADMIN_MESSAGE_DEMAND", "note")
            elseif what then
                amountForm(card, "Send money", card.name, "Send", "ADMIN_MESSAGE_PAY", "note")
            end
        elseif action == "older" then
            if more then back = math.min(#messages - 1, back + 1) end
        elseif action == "newer" then back = math.max(0, back - 1)
        end
    end
end

-- Banner, full screen or a message, aimed at everyone or at one account.
local function sendAnnouncement(card)
    local who = card and card.name or "Everyone"
    local how = { { id = "banner", label = "Banner" }, { id = "modal", label = "Full screen" } }
    if card then how[3] = { id = "message", label = "Message" } end
    local sent
    ui.form(target, { title = "Announce", hint = card and ("To " .. who) or "To everybody", submit = "Send", fields = {
            { id = "title", label = "Title", mode = "text", maxLength = 36, minLength = 2 },
            { id = "body", label = "Details", mode = "text", maxLength = 120, lines = 3,
                optional = true },
            -- A banner drops in and goes; full screen stays until they press on.
            { id = "mode", label = "How loud", kind = "choice", options = how, value = "banner" },
        }, check = function(values)
            local body, why = values.body or "", nil
            if values.mode == "message" then
                sent, why = adminRequest("ADMIN_MESSAGE", { account_id = card.account_id,
                    body = values.title .. (#body > 0 and (" - " .. body) or "") }, true)
            else
                sent, why = adminRequest("ADMIN_ANNOUNCE", { title = values.title, body = body,
                    mode = values.mode, account_id = card and card.account_id or nil }, true)
            end
            return not sent and (why or NOBODY) or nil
        end })
    if sent then ui.message(target, "success", "Sent", "To " .. who, 1.4) end
end

local function accountActions(card)
    local seen = { offset = 0 }
    while running and governmentToken do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, card.name, card.banned and "Banned" or card.approved == false
            and "Waiting for approval" or "Foxy Account", util.formatClock())
        ui.portrait(target, 2, 5, card.name)
        ui.big(target, 12, 5, ui.amount(card.balance, config.currency), ui.theme.ink)
        ui.text(target, 12, 8, ui.truncate(card.tax_demand and ("Owes "
            .. money(card.tax_demand.amount) .. " in tax") or "Owes nothing", width - 12),
            card.tax_demand and ui.theme.warning or ui.theme.muted)
        local scene = ui.scene(target)
        local rows = {}
        if card.approved == false then
            rows[1] = { id = "approve", title = "Approve the account", mark = ui.theme.success }
        end
        for _, row in ipairs({
            { id = "thread", title = "Messages", mark = colors.purple },
            { id = "notify", title = "Announce to them", mark = colors.magenta },
            { id = "credit", title = "Add money", mark = ui.theme.success },
            { id = "debit", title = "Take money", mark = ui.theme.warning },
            { id = "demand", title = "Demand tax", mark = ui.theme.warning },
            { id = "ban", title = card.banned and "Lift the ban" or "Ban them", danger = true },
        }) do rows[#rows + 1] = row end
        scene:rows(rows, { top = 10, bottom = height - 1, state = seen, slim = true })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 1 })
        if action == "back" or action == "__terminate" then return end
        local updated
        if action == "credit" then
            updated = amountForm(card, "Add money", "To " .. card.name, "Add", "ADMIN_CREDIT")
        elseif action == "debit" then
            updated = amountForm(card, "Take money", "From " .. card.name, "Take", "ADMIN_DEBIT")
        elseif action == "demand" then
            updated = amountForm(card, "Demand tax", card.name .. " has to pay it", "Demand",
                "ADMIN_TAX_DEMAND")
        elseif action == "ban" then
            local banning = not card.banned
            if ui.confirm(target, banning and "Ban account" or "Lift ban",
                (banning and "Ban " or "Unban ") .. card.name .. "?",
                banning and "Ban" or "Unban", "Cancel") then
                updated = adminRequest("ADMIN_BAN", {
                    account_id = card.account_id, banned = banning,
                })
            end
        elseif action == "approve" then
            updated = adminRequest("ADMIN_APPROVE_ACCOUNT", {
                account_id = card.account_id, approve = true,
            })
        elseif action == "notify" then
            sendAnnouncement(card)
        elseif action == "thread" then
            messageThread(card)
        end
        if updated and updated.account then card = updated.account end
    end
end

-- Everybody, found as their name is typed.
local function accountBrowser(pendingOnly)
    local search = ui.field({ maxLength = 20, placeholder = "Search a name", mode = "text" })
    search.auto = true
    local seen, accounts, asked = { offset = 0 }, {}, nil
    while running and governmentToken do
        if asked == nil or search.value ~= asked and ui.typingPause() < 1000 then
            local found = adminRequest("ADMIN_ACCOUNTS", {
                query = search.value, pending_only = pendingOnly,
            })
            if not found then return end
            accounts, asked = found.accounts, search.value
        end
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, pendingOnly and "Waiting for approval" or "Accounts",
            #accounts .. (#accounts == 40 and " shown" or " found"), util.formatClock())
        local scene = ui.scene(target)
        scene:field("search", search, 2, 5, width - 2, 1, true)
        local rows = {}
        for index, card in ipairs(accounts) do
            rows[index] = { id = "open:" .. card.account_id, title = card.name,
                avatar = card.name, color = card.banned and colors.gray or nil,
                detail = card.banned and "Banned" or card.approved == false
                    and "Waiting for approval" or card.tax_demand and "Owes tax" or card.account_id,
                right = money(card.balance) }
        end
        if #rows == 0 then
            ui.empty(target, 7, height - 1, pendingOnly and "Nobody is waiting"
                or "Nobody by that name")
        end
        scene:rows(rows, { top = 7, bottom = height - 1, state = seen })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 0.5 })
        search.clock = action == "__tick" and search.clock + 1 or 0
        if action == "back" or action == "__terminate" then return end
        local id = action and action:match("^open:(.+)$")
        for _, card in ipairs(accounts) do
            if card.account_id == id then
                accountActions(card)
                asked = nil
                break
            end
        end
        if action == "__edit" then seen.offset = 0 end
    end
end

local function announceScreen()
    sendAnnouncement(nil)
end

-- Digital IDs, FoxyOS 12. Somebody asked for one in MyID; it counts for
-- nothing -- no visas, nothing at a till -- until it is confirmed here.
local function myIdScreen()
    local seen = { offset = 0 }
    while running and governmentToken do
        local listed = adminRequest("ADMIN_MYID_LIST")
        if not listed then return end
        local ids = listed.ids or {}
        local _, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Digital IDs", #ids .. " waiting to be confirmed",
            util.formatClock())
        local scene = ui.scene(target)
        if #ids == 0 then
            ui.empty(target, 5, height - 1, "Nobody is waiting",
                "An ID asked for in MyID is confirmed or refused here.")
        end
        local rows = {}
        for index, id in ipairs(ids) do
            rows[index] = { id = "open:" .. id.account_id, title = id.name, avatar = id.name,
                detail = id.account_name .. ", day " .. tostring(id.applied_day), right = id.code }
        end
        scene:rows(rows, { bottom = height - 1, state = seen })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 5 })
        if action == "back" or action == "__terminate" then return end
        local accountId = action and action:match("^open:(.+)$")
        for _, id in ipairs(ids) do
            if id.account_id == accountId then
                local answer = ui.callout(target, { name = id.name, kicker = "Wants the ID "
                    .. id.code, title = id.name, body = "The account is "
                        .. tostring(id.account_name) .. ".", back = true,
                    yes = { "confirm", "Confirm it", ui.theme.success },
                    no = { "refuse", "Refuse" } }):wait()
                if answer == "confirm" then
                    if adminRequest("ADMIN_MYID_DECIDE", { account_id = accountId }) then
                        ui.message(target, "success", "Confirmed", id.name, 1)
                    end
                elseif answer == "refuse" then
                    local refused
                    ui.form(target, { title = "Refuse the ID", hint = id.name, submit = "Refuse",
                        fields = { { id = "reason", label = "Why? They are told", mode = "text",
                            maxLength = 60, minLength = 2 } }, check = function(values)
                                local why
                                refused, why = adminRequest("ADMIN_MYID_DECIDE", {
                                    account_id = accountId, approve = false,
                                    reason = values.reason }, true)
                                return not refused and (why or NOBODY) or nil
                            end })
                    if refused then ui.message(target, "warning", "Refused", id.name, 1) end
                end
            end
        end
    end
end

local function changeKey()
    local changed
    ui.form(target, { title = "Change the key", hint = "Everybody signing in needs the new one",
        submit = "Change", fields = {
            { id = "key", label = "New key, six characters or more", mode = "text",
                maxLength = 40, minLength = 6, mask = true },
            { id = "again", label = "Once more", mode = "text", maxLength = 40, minLength = 6,
                mask = true } }, check = function(values)
                    if values.key ~= values.again then return "They do not match", "again" end
                    local why
                    changed, why = adminRequest("ADMIN_SET_KEY", { new_key = values.key }, true)
                    return not changed and (why or NOBODY) or nil
                end })
    if changed then ui.message(target, "success", "Key changed", "Keep it safe", 1.6) end
end

-- Every thread the government is holding, so a reply is not missed. The
-- Inbox tab since 12.0.
local function messageInbox(spec)
    local seen = { offset = 0 }
    while running and governmentToken do
        local loaded = adminRequest("ADMIN_MESSAGE_THREADS")
        if not loaded then return "tab:tax" end
        local threads = loaded.threads
        ui.clear(target)
        ui.header(target, "Inbox", #threads .. (#threads == 1 and " person" or " people"),
            util.formatClock())
        local scene = ui.scene(target)
        if #threads == 0 then
            ui.empty(target, 5, ui.contentBottom(target), "Nobody has written yet",
                "Start one: People, an account, Messages.")
        end
        local rows = {}
        for index, thread in ipairs(threads) do
            rows[index] = { id = "open:" .. thread.account_id, title = thread.name,
                avatar = thread.name, detail = tostring(thread.last_body or ""),
                strong = thread.waiting, right = thread.waiting and "Waiting" or "\16",
                rightInk = thread.waiting and ui.theme.warning or nil }
        end
        scene:rows(rows, { state = seen })
        ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
        local action = scene:wait({ tickRate = 3 })
        if action == "__terminate" then running = false return nil end
        if action and action:match("^tab:") then return action end
        if action == "__tick" then net.autoUpdate(config, "admin", ROOT, client) end
        local id = action and action:match("^open:(.+)$")
        for _, thread in ipairs(threads) do
            if thread.account_id == id then
                messageThread({ account_id = thread.account_id, name = thread.name })
                break
            end
        end
    end
end

-- 12.0: Tax, People, Inbox and (12.0 Final) System, with every control on
-- one of them -- no More.
local function dashboard()
    local stats = request("GOVERNMENT_STATS")
    if not stats then return end
    local ACTIONS = {
        open = { "Open a tax period", "Rates, and until when", openPeriod, true },
        rates = { "Change the rates", "Of the period that is open", setRates, true },
        close = { "Close the period", "Collect what is owed", closePeriod, true },
        deposit = { "Pay somebody", "From the state's money", stateDeposit, true },
        revenue = { "Collected so far", "Period by period", revenueScreen },
        audit = { "Audit a company", "Who owns it, what it runs", auditCompany },
        accounts = { "Accounts", "Everybody, and what you can do", function()
            accountBrowser(false) end },
        pending = { "Waiting for approval", "New accounts", function() accountBrowser(true) end },
        announce = { "Announce", "To every Pocket", announceScreen },
        stats = { "The Bank in numbers", "Accounts, companies, payments", statsScreen },
        myid = { "Digital IDs", "Confirm or refuse", myIdScreen },
        toggle = { "Approve new accounts", "By hand, before they can be used", function(settings)
            adminRequest("ADMIN_SET_APPROVAL", { enabled = not settings.account_approval })
        end },
        key = { "Change the key", "What unlocks this terminal", changeKey },
        color = { "Main colour", "How this terminal looks",
            function() ui.pickMainColor(target, ROOT, "Terminal colour") end },
        -- FoxyOS 15.1.
        beta = { "Beta Updates", "Get what is next first",
            function() ui.betaUpdates(target, ROOT, { kind = "terminal",
                version = config.version }) end },
        lock = { "Lock", "Sign the key out", function() governmentToken = nil end },
    }
    local MARKS = { close = ui.theme.warning, lock = ui.theme.danger, pending = ui.theme.warning,
        announce = colors.magenta, myid = colors.lightBlue, deposit = ui.theme.success }
    -- A page of what there is to do, the numbers over it on the first.
    local function page(title, ids, cards, settings)
        return function(spec)
            local ticks, seen = 0, { offset = 0 }
            while running and governmentToken do
                local now = settings and adminRequest("ADMIN_SETTINGS", {}, true) or nil
                ui.clear(target)
                ui.header(target, title, settings and ("Computer #" .. os.getComputerID()
                    .. ", v" .. config.version) or "Government administration", util.formatClock())
                local top = 5
                if cards then
                    top = ui.stats(target, 5, {
                        { "Tax", ui.amount(stats.tax_revenue, config.currency), ui.theme.success },
                        { "People", stats.accounts, ui.theme.accent } })
                end
                local rows = {}
                for index, id in ipairs(ids) do
                    local entry = ACTIONS[id]
                    rows[index] = { id = id, title = entry[1], detail = entry[2],
                        mark = MARKS[id] }
                    if id == "pending" and (stats.pending_approvals or 0) > 0 then
                        rows[index].badge = stats.pending_approvals
                    elseif id == "toggle" then
                        rows[index].on = now ~= nil and now.account_approval == true
                    elseif id == "beta" then
                        rows[index].right = util.betaJoined(ROOT) and "On" or "Off"
                    end
                end
                local scene = ui.scene(target)
                scene:rows(rows, { top = top, state = seen })
                ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
                local action = scene:wait({ tickRate = 1 })
                ticks = ticks + 1
                if action == "__terminate" then running = false return nil end
                if action and action:match("^tab:") then return action end
                local entry = ACTIONS[action]
                if action == "__tick" then net.autoUpdate(config, "admin", ROOT, client) end
                if entry then entry[3](now or {}) end
                -- Every five seconds, or right after something changed it.
                if governmentToken and (entry and entry[4] or action == "__tick"
                    and ticks % 5 == 0) then
                    stats = request("GOVERNMENT_STATS", {}, true) or stats
                end
            end
        end
    end

    ui.runTabs({
        target = target, title = "Admin", subtitle = "Every control",
        list = { { id = "tax", label = "Tax" }, { id = "people", label = "People" },
            { id = "inbox", label = "Inbox" }, { id = "system", label = "System" } },
        pages = {
            tax = page("Tax", { "open", "rates", "close", "deposit", "revenue", "audit" }, true),
            people = page("People", { "accounts", "pending", "myid", "announce", "stats" }),
            inbox = messageInbox,
            system = page("System", { "toggle", "key", "color", "beta", "lock" }, nil, true),
        },
        running = function() return running and governmentToken ~= nil end,
    })
end

ui.boot(target, "Admin Terminal", (ui.osLabel and ui.osLabel(config) or "FoxyOS"))
-- Check for a new release at every restart, straight from the public
-- manifest. The Bank Server no longer has to hold a copy for us.
net.autoUpdate(config, "admin", ROOT, client,
    { force = true, programVersion = PROGRAM_VERSION })
if not client:discover() then
    ui.message(target, "error", "Bank offline", "Check the modem", 1.4)
end

while running do
    if not governmentToken then loginScreen() end
    if governmentToken then dashboard() end
end

ui.clear(target)
print("Admin Terminal closed.")
