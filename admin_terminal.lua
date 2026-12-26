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

local function login()
    local key = ui.input(target, "Government access", {
        hint = "Enter the controller security key",
        maxLength = 64,
        mask = "*",
    })
    if not key then return false end
    local result, err = client:request("GOVERNMENT_LOGIN", { key = key })
    if not result then
        ui.message(target, "error", "Access denied", err, 1.3)
        return false
    end
    governmentToken = result.government_token
    ui.message(target, "success", "Access granted", "Controller unlocked", 0.8)
    if type(ui.hasMainColor) == "function" and not ui.hasMainColor(ROOT) then
        ui.pickMainColor(target, ROOT, "Terminal colour")
    end
    return true
end

local function loginScreen()
    local width, height = target.getSize()
    while running and not governmentToken do
        ui.clear(target)
        ui.header(target, "Admin Terminal", "Government administration",
            util.formatClock())
        ui.center(target, 6, "Restricted system", ui.theme.warning)
        ui.center(target, 8, "Every action is logged by the bank", ui.theme.muted)
        local scene = ui.scene(target)
        scene:button("login", 4, 11, width - 7, 3, "Unlock controller",
            { background = ui.theme.warning, foreground = colors.black, shadow = true })
        scene:button("exit", 1, height, 6, 1, "Exit",
            { background = ui.theme.panel })
        local action = scene:wait({ tickRate = 0.5 })
        if action == "login" then login()
        elseif action == "exit" or action == "__terminate" then running = false end
    end
end

local function openPeriod()
    local endDay = ui.input(target, "Open tax period", {
        hint = "End day (today " .. util.ingameDay() .. ")",
        mode = "number",
        initial = tostring(util.ingameDay() + 7),
        maxLength = 8,
    })
    if not endDay then return end
    local personal = ui.input(target, "Personal rate", {
        hint = "Percentage, 0-100",
        mode = "number", initial = "10", maxLength = 6,
    })
    if not personal then return end
    local commercial = ui.input(target, "Commercial rate", {
        hint = "Percentage, 0-100",
        mode = "number", initial = "15", maxLength = 6,
    })
    if not commercial then return end
    local threshold = ui.input(target, "Income threshold", {
        hint = "Only qualifying accounts are notified",
        mode = "number", initial = "1500", maxLength = 12,
    })
    if not threshold then return end
    if not ui.confirm(target, "Open period",
        "Until day " .. endDay .. " at " .. personal .. "%", "Open", "Back") then
        return
    end
    local result, err = request("OPEN_TAX_PERIOD", {
        end_day = tonumber(endDay),
        personal_rate = tonumber(personal),
        commercial_rate = tonumber(commercial),
        threshold = tonumber(threshold),
    }, true)
    if result then
        ui.message(target, "success", "Period open",
            result.period.period_id .. " until day " .. result.period.end_day, 1.1)
    else ui.message(target, "error", "Could not open", err, 1.1) end
end

local function setRates()
    local personal = ui.input(target, "New personal rate", {
        hint = "Percentage, 0-100",
        mode = "number", maxLength = 6,
    })
    if not personal then return end
    local commercial = ui.input(target, "New commercial rate", {
        hint = "Percentage, 0-100",
        mode = "number", maxLength = 6,
    })
    if not commercial then return end
    if not ui.confirm(target, "Change rates",
        personal .. "% personal / " .. commercial .. "% company",
        "Apply", "Back") then return end
    local result, err = request("SET_TAX_RATES", {
        personal_rate = tonumber(personal),
        commercial_rate = tonumber(commercial),
    }, true)
    if result then
        ui.message(target, "success", "Rates updated",
            result.period.period_id, 0.9)
    else ui.message(target, "error", "Update failed", err, 1.1) end
end

local function revenueScreen()
    local result = request("TAX_OVERVIEW")
    if not result then return end
    local periods, page, blink = result.periods, 1, true
    while true do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Tax revenue", "All declaration periods",
            util.formatClock(blink))
        ui.card(target, 2, 5, width - 2, 3, ui.theme.success)
        ui.text(target, 4, 5, "Total collected", ui.theme.muted, ui.theme.panel)
        ui.text(target, 4, 6, money(result.total_revenue),
            ui.theme.success, ui.theme.panel)
        local pageItems, actualPage, pages = util.page(periods, page, 3)
        page = actualPage
        for index, period in ipairs(pageItems) do
            local y = 9 + (index - 1) * 3
            ui.card(target, 2, y, width - 2, 2,
                period.status == "open" and ui.theme.warning or colors.gray)
            ui.text(target, 4, y, period.period_id .. "  " .. string.upper(period.status),
                ui.theme.ink, ui.theme.panel)
            local detail = period.submitted .. "/" .. period.requested
                .. " filed  " .. money(period.collected)
            ui.text(target, 4, y + 1, detail, ui.theme.muted, ui.theme.panel)
        end
        local scene = ui.scene(target)
        scene:button("back", 1, height, 7, 1, "< Back",
            { background = ui.theme.panel })
        if pages > 1 then
            scene:button("prev", width - 9, height, 4, 1, "<",
                { background = ui.theme.panel, disabled = page <= 1 })
            scene:button("next", width - 4, height, 4, 1, ">",
                { background = ui.theme.panel, disabled = page >= pages })
        end
        local action = scene:wait({ tickRate = 0.5 })
        blink = not blink
        if action == "back" or action == "__terminate" then return
        elseif action == "prev" then page = page - 1
        elseif action == "next" then page = page + 1 end
    end
end

local function stateDeposit()
    local recipient = ui.input(target, "State deposit", {
        hint = "Their Foxy Account name",
        maxLength = 20,
        allowSpace = true,
    })
    if not recipient then return end
    local amount = ui.input(target, "Deposit amount", {
        hint = recipient,
        mode = "number", maxLength = 14,
    })
    if not amount then return end
    local reason = ui.input(target, "Deposit reason", {
        hint = "Shown in the citizen's history",
        maxLength = 60,
        allowSpace = true,
    })
    if not reason then return end
    if not ui.confirm(target, "Authorize deposit",
        money(amount) .. " to " .. recipient, "Deposit", "Back") then return end
    local result, err = request("STATE_DEPOSIT", {
        recipient = recipient,
        amount = tonumber(amount),
        reason = reason,
    }, true)
    if result then
        ui.message(target, "success", "Deposit complete",
            money(result.amount) .. " to " .. result.account.name, 1)
    else ui.message(target, "error", "Deposit failed", err, 1.1) end
end

local function auditCompany()
    local query = ui.input(target, "Audit company", {
        hint = "Exact company name or tax ID",
        maxLength = 30,
        allowSpace = true,
    })
    if not query then return end
    local result, err = request("AUDIT_COMPANY", { query = query }, true)
    if not result then
        ui.message(target, "error", "Not found", err, 1)
        return
    end
    local company = result.company
    local width, height = target.getSize()
    ui.clear(target)
    ui.header(target, "Company audit", company.tax_id, util.formatClock())
    ui.card(target, 3, 5, width - 5, 10,
        company.status == "active" and ui.theme.success or ui.theme.danger)
    ui.text(target, 5, 6, company.name, ui.theme.ink, ui.theme.panel)
    ui.text(target, 5, 8, "Owner  " .. tostring(result.owner_name),
        ui.theme.muted, ui.theme.panel)
    ui.text(target, 5, 10, "Terminals  " .. #company.linked_terminal_ids,
        ui.theme.muted, ui.theme.panel)
    ui.text(target, 5, 12, "Quick items  " .. #company.quick_items,
        ui.theme.muted, ui.theme.panel)
    ui.text(target, 5, 14, "Status  " .. string.upper(company.status),
        company.status == "active" and ui.theme.success or ui.theme.danger,
        ui.theme.panel)
    local scene = ui.scene(target)
    scene:button("back", 1, height, 7, 1, "< Back",
        { background = ui.theme.panel })
    scene:wait()
end

local function statsScreen()
    local result = request("GOVERNMENT_STATS")
    if not result then return end
    local width, height = target.getSize()
    ui.clear(target)
    ui.header(target, "Bank statistics", "Server v" .. result.version,
        util.formatClock())
    local values = {
        { "ACCOUNTS", result.accounts, ui.theme.accent },
        { "COMPANIES", result.companies, colors.magenta },
        { "TRANSACTIONS", result.transactions, ui.theme.success },
        { "DECLARATIONS", result.declarations, ui.theme.warning },
        { "Tax revenue", money(result.tax_revenue), ui.theme.success },
        { "UPTIME", result.uptime .. "s", ui.theme.accent },
    }
    local cardWidth = math.floor((width - 5) / 2)
    for index, item in ipairs(values) do
        local column = (index - 1) % 2
        local row = math.floor((index - 1) / 2)
        local x = 2 + column * (cardWidth + 1)
        local y = 5 + row * 4
        ui.card(target, x, y, cardWidth, 3, item[3])
        ui.text(target, x + 2, y, item[1], ui.theme.muted, ui.theme.panel)
        ui.text(target, x + 2, y + 1, tostring(item[2]),
            ui.theme.ink, ui.theme.panel, cardWidth - 3)
    end
    local scene = ui.scene(target)
    scene:button("back", 1, height, 7, 1, "< Back",
        { background = ui.theme.panel })
    scene:wait()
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
        open.submitted .. "/" .. open.requested .. " declarations filed",
        "Close", "Back") then return end
    local result, err = request("CLOSE_TAX_PERIOD", {
        period_id = open.period_id,
    }, true)
    if result then
        ui.message(target, "success", "Period closed", open.period_id, 1)
    else ui.message(target, "error", "Close failed", err, 1.1) end
end

local function systemScreen()
    local width, height = target.getSize()
    ui.clear(target)
    ui.header(target, "System control", "Tax Controller v" .. config.version,
        util.formatClock())
    ui.card(target, 3, 6, width - 5, 7, ui.theme.accent)
    ui.text(target, 5, 7, "Secure session active", ui.theme.success, ui.theme.panel)
    ui.text(target, 5, 9, "Protocol " .. config.protocol, ui.theme.muted, ui.theme.panel)
    ui.text(target, 5, 11, "Computer #" .. os.getComputerID(),
        ui.theme.muted, ui.theme.panel)
    local scene = ui.scene(target)
    scene:button("back", 1, height, 7, 1, "< Back",
        { background = ui.theme.panel })
    scene:wait()
end

-- Admin controls -------------------------------------------------------------

local function adminRequest(action, payload, silent)
    payload = payload or {}
    payload.government_token = governmentToken
    local result, err = client:request(action, payload)
    if not result and not silent then ui.networkError(target, err) end
    return result, err
end

local function amountPrompt(title, hint)
    local raw = ui.input(target, title, {
        hint = hint, mode = "number", maxLength = 12,
    })
    if not raw then return nil end
    local amount = tonumber(raw)
    if not amount or amount <= 0 then
        ui.message(target, "warning", "Enter an amount", nil, 1.2)
        return nil
    end
    return amount
end

local function reasonPrompt(title)
    return ui.input(target, title, {
        hint = "Shown to the account holder",
        maxLength = 50, allowSpace = true, minLength = 2,
    })
end

-- Everything that can be done to one account, in one place.
-- A thread between the state and one account. Only the government moves
-- money in it, but the holder can answer and can settle what is asked, which
-- is what makes it usable for a speeding ticket rather than a broadcast.
local function messageThread(card)
    local afterSeq, messages, blink = 0, {}, true
    while running and governmentToken do
        local width, height = target.getSize()
        local loaded = adminRequest("ADMIN_MESSAGE_HISTORY", {
            account_id = card.account_id,
            after_seq = afterSeq,
        }, true)
        if loaded then
            for _, item in ipairs(loaded.messages) do
                messages[#messages + 1] = item
                afterSeq = math.max(afterSeq, item.seq or 0)
            end
            while #messages > 40 do table.remove(messages, 1) end
        end
        ui.clear(target)
        ui.header(target, "Government message", card.name,
            util.formatClock(blink))
        local row, bottom = 5, height - 6
        local first = math.max(1, #messages - (bottom - row))
        for index = first, #messages do
            local item = messages[index]
            if row > bottom then break end
            local mine = item.sender_id == "GOVERNMENT"
            local label
            if item.kind == "money_request" then
                label = "ASKED " .. money(item.amount)
                    .. (item.status == "paid" and " - Paid" or "")
            elseif item.kind == "money_sent" then
                label = item.body or "money"
            else
                label = item.body or ""
            end
            ui.text(target, 2, row,
                ui.truncate((mine and "Gov  " or (card.name .. "  ")) .. label,
                    width - 3),
                item.kind == "money_request" and ui.theme.warning
                    or mine and ui.theme.accent or ui.theme.ink)
            row = row + 1
        end
        if #messages == 0 then
            ui.center(target, 9, "No messages yet", ui.theme.muted)
        end
        local scene = ui.scene(target)
        local buttonWidth = math.floor((width - 5) / 3)
        scene:button("say", 2, height - 4, buttonWidth, 3, "Write",
            { background = ui.theme.accentDark })
        scene:button("demand", 3 + buttonWidth, height - 4, buttonWidth, 3,
            "Ask for money", { background = ui.theme.warning,
                foreground = colors.black })
        scene:button("pay", 4 + buttonWidth * 2, height - 4, buttonWidth, 3,
            "Send money", { background = ui.theme.success,
                foreground = colors.black })
        scene:button("back", 1, height, 8, 1, "< Back",
            { background = ui.theme.panel })
        local action = scene:wait({ tickRate = 2 })
        blink = not blink
        if action == "back" or action == "__terminate" then return end
        if action == "say" then
            local body = ui.input(target, "Message", {
                hint = "To " .. card.name, maxLength = 120,
                allowSpace = true, minLength = 1,
            })
            if body then
                adminRequest("ADMIN_MESSAGE",
                    { account_id = card.account_id, body = body })
            end
        elseif action == "demand" then
            local amount = amountPrompt("Ask for money",
                card.name .. " can settle this in the chat")
            if amount then
                local reason = reasonPrompt("What for")
                if reason then
                    adminRequest("ADMIN_MESSAGE_DEMAND", {
                        account_id = card.account_id,
                        amount = amount, note = reason,
                    })
                end
            end
        elseif action == "pay" then
            local amount = amountPrompt("Send money", "Paid to " .. card.name)
            if amount then
                local reason = reasonPrompt("What for")
                if reason then
                    adminRequest("ADMIN_MESSAGE_PAY", {
                        account_id = card.account_id,
                        amount = amount, note = reason,
                    })
                end
            end
        end
    end
end

-- Banner, full screen or a message, aimed at everyone or at one account.
local function sendAnnouncement(card)
    local who = card and card.name or "Everyone"
    local title = ui.input(target, "Announcement", {
        hint = who .. " will see this", maxLength = 36,
        allowSpace = true, minLength = 2,
    })
    if not title then return end
    local body = ui.input(target, "Details", {
        hint = "The line underneath", maxLength = 120,
        allowSpace = true, minLength = 0,
    })
    if not body then return end
    local width, height = target.getSize()
    ui.clear(target)
    ui.header(target, "How loud?", who .. "  -  " .. title, util.formatClock())
    local scene = ui.scene(target)
    scene:button("banner", 2, 5, width - 2, 4,
        "BANNER\nDrops in, then goes away",
        { background = ui.theme.accentDark })
    scene:button("modal", 2, 10, width - 2, 4,
        "FULL SCREEN\nStays until they press Continue",
        { background = ui.theme.danger })
    if card then
        scene:button("message", 2, 15, width - 2, 3,
            "TEXT MESSAGE\nThey can answer", { background = colors.purple })
    end
    scene:button("back", 1, height, 8, 1, "< Back",
        { background = ui.theme.panel })
    local action = scene:wait()
    if action == "message" and card then
        if adminRequest("ADMIN_MESSAGE",
            { account_id = card.account_id, body = title
                .. (#body > 0 and (" - " .. body) or "") }) then
            messageThread(card)
        end
        return
    end
    if action ~= "banner" and action ~= "modal" then return end
    if adminRequest("ADMIN_ANNOUNCE", {
        title = title, body = body, mode = action,
        account_id = card and card.account_id or nil,
    }) then
        ui.message(target, "success", "Announced", who .. "  -  " .. title, 1.4)
    end
end

local function accountActions(card)
    while running and governmentToken do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, card.name,
            money(card.balance) .. (card.banned and "  Banned" or ""),
            util.formatClock())
        if card.approved == false then
            ui.text(target, 2, 4, "Waiting for approval", ui.theme.warning)
        end
        if card.tax_demand then
            ui.text(target, 2, 5, "Demand " .. money(card.tax_demand.amount),
                ui.theme.warning)
        end
        local scene = ui.scene(target)
        local items = {
            { "credit", "Add money", ui.theme.success },
            { "debit", "Remove money", ui.theme.warning },
            { "demand", "Tax demand", ui.theme.accentDark },
            { "ban", card.banned and "UNBAN" or "BAN", ui.theme.danger },
            { "notify", "Announce to them", colors.magenta },
            { "thread", "MESSAGES", colors.purple },
        }
        if card.approved == false then
            items[#items + 1] = { "approve", "APPROVE", ui.theme.success }
        end
        local buttonWidth = math.floor((width - 5) / 2)
        for index, item in ipairs(items) do
            local column = (index - 1) % 2
            local row = math.floor((index - 1) / 2)
            scene:button(item[1], 2 + column * (buttonWidth + 1),
                7 + row * 3, buttonWidth, 2, item[2], {
                    background = item[3],
                    foreground = item[1] == "credit" and colors.black
                        or colors.white,
                })
        end
        scene:button("back", 1, height, 8, 1, "< Back",
            { background = ui.theme.panel })
        local action = scene:wait({ tickRate = 1 })
        if action == "back" or action == "__terminate" then return end
        local updated
        if action == "credit" then
            local amount = amountPrompt("Add money", "Credited to " .. card.name)
            if amount then
                local reason = reasonPrompt("REASON")
                if reason then
                    updated = adminRequest("ADMIN_CREDIT", {
                        account_id = card.account_id,
                        amount = amount, reason = reason,
                    })
                end
            end
        elseif action == "debit" then
            local amount = amountPrompt("Remove money", "Taken from " .. card.name)
            if amount then
                local reason = reasonPrompt("REASON")
                if reason then
                    updated = adminRequest("ADMIN_DEBIT", {
                        account_id = card.account_id,
                        amount = amount, reason = reason,
                    })
                end
            end
        elseif action == "demand" then
            local amount = amountPrompt("Tax demand", "They must pay this")
            if amount then
                local reason = reasonPrompt("What for")
                if reason then
                    updated = adminRequest("ADMIN_TAX_DEMAND", {
                        account_id = card.account_id,
                        amount = amount, reason = reason,
                    })
                end
            end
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

local function accountBrowser(pendingOnly)
    local query = ""
    if not pendingOnly then
        -- Blank lists everyone; cancelling goes back.
        query = ui.input(target, "Find account", {
            hint = "Leave blank to list everyone",
            maxLength = 20, allowSpace = true, minLength = 0,
        })
        if not query then return end
    end
    local page = 1
    while running and governmentToken do
        local found = adminRequest("ADMIN_ACCOUNTS", {
            query = query, pending_only = pendingOnly,
        })
        if not found then return end
        local accounts = found.accounts
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, pendingOnly and "Pending approval" or "Accounts",
            #accounts .. " found", util.formatClock())
        if #accounts == 0 then
            ui.center(target, 9, "Nobody matched", ui.theme.muted)
        end
        local scene = ui.scene(target)
        local pageItems, actualPage, pages = util.page(accounts, page, 5)
        page = actualPage
        for index, card in ipairs(pageItems) do
            local suffix = card.banned and "  BANNED"
                or card.approved == false and "  PENDING" or ""
            scene:button("open:" .. card.account_id, 2, 4 + (index - 1) * 2,
                width - 2, 2,
                ui.truncate(card.name .. "  " .. money(card.balance) .. suffix,
                    width - 4),
                { background = card.banned and ui.theme.danger
                    or card.approved == false and ui.theme.warning
                    or ui.theme.panel,
                  foreground = card.approved == false and colors.black
                    or colors.white })
        end
        scene:button("back", 1, height, 8, 1, "< Back",
            { background = ui.theme.panel })
        if pages > 1 then
            scene:button("prev", width - 15, height, 4, 1, "<",
                { background = ui.theme.panel, disabled = page <= 1 })
            scene:button("next", width - 4, height, 4, 1, ">",
                { background = ui.theme.panel, disabled = page >= pages })
        end
        local action = scene:wait({ tickRate = 1 })
        if action == "back" or action == "__terminate" then return
        elseif action == "prev" then page = page - 1
        elseif action == "next" then page = page + 1
        else
            local id = action and action:match("^open:(.+)$")
            for _, card in ipairs(accounts) do
                if card.account_id == id then accountActions(card) end
            end
        end
    end
end

local function announceScreen()
    sendAnnouncement(nil)
end

-- Digital IDs, FoxyOS 12. Somebody asked for one in MyID; it counts for
-- nothing -- no visas, nothing at a till -- until it is confirmed here.
local function myIdScreen()
    local page = 1
    while running and governmentToken do
        local listed = adminRequest("ADMIN_MYID_LIST")
        if not listed then return end
        local ids = listed.ids or {}
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Digital IDs", #ids .. " waiting to be confirmed",
            util.formatClock())
        if #ids == 0 then
            ui.center(target, 9, "Nobody is waiting", ui.theme.muted)
        end
        local scene = ui.scene(target)
        local pageItems, actualPage, pages = util.page(ids, page, 5)
        page = actualPage
        for index, id in ipairs(pageItems) do
            scene:button("open:" .. id.account_id, 2, 4 + (index - 1) * 3, width - 2, 2,
                ui.truncate(id.name .. "  " .. id.code, width - 4) .. "\n"
                    .. ui.truncate("Account " .. id.account_name .. ", day "
                        .. tostring(id.applied_day), width - 4),
                { background = ui.theme.panel })
        end
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.panel })
        if pages > 1 then
            scene:button("prev", width - 15, height, 4, 1, "<",
                { background = ui.theme.panel, disabled = page <= 1 })
            scene:button("next", width - 4, height, 4, 1, ">",
                { background = ui.theme.panel, disabled = page >= pages })
        end
        local action = scene:wait({ tickRate = 5 })
        if action == "back" or action == "__terminate" then return
        elseif action == "prev" then page = page - 1
        elseif action == "next" then page = page + 1
        else
            local accountId = action and action:match("^open:(.+)$")
            for _, id in ipairs(ids) do
                if id.account_id == accountId then
                    if ui.confirm(target, "Confirm this ID?", id.name .. " ("
                        .. id.account_name .. ") as " .. id.code, "Confirm", "Refuse") then
                        if adminRequest("ADMIN_MYID_DECIDE", { account_id = accountId }) then
                            ui.message(target, "success", "Confirmed", id.name, 1)
                        end
                    else
                        local reason = ui.input(target, "Why refuse it?", {
                            hint = "They are told this", maxLength = 60,
                            allowSpace = true, minLength = 2 })
                        if reason and adminRequest("ADMIN_MYID_DECIDE", {
                            account_id = accountId, approve = false, reason = reason }) then
                            ui.message(target, "warning", "Refused", id.name, 1)
                        end
                    end
                end
            end
        end
    end
end

local function controlsScreen()
    while running and governmentToken do
        local settings = adminRequest("ADMIN_SETTINGS")
        if not settings then return end
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Controls", "Government settings", util.formatClock())
        ui.text(target, 2, 5, "Account approval: "
            .. (settings.account_approval and "On" or "Off"),
            settings.account_approval and ui.theme.success or ui.theme.muted)
        ui.text(target, 2, 6, "Waiting: " .. settings.pending_approvals,
            settings.pending_approvals > 0 and ui.theme.warning or ui.theme.muted)
        local scene = ui.scene(target)
        local buttonWidth = math.floor((width - 5) / 2)
        local items = {
            { "toggle", settings.account_approval
                and "Approval off" or "Approval on", ui.theme.accentDark },
            { "pending", "PENDING " .. settings.pending_approvals,
                ui.theme.warning },
            { "key", "Change key", ui.theme.panel },
            { "back", "< Back", ui.theme.panel },
        }
        for index, item in ipairs(items) do
            local column = (index - 1) % 2
            local row = math.floor((index - 1) / 2)
            scene:button(item[1], 2 + column * (buttonWidth + 1),
                9 + row * 3, buttonWidth, 2, item[2], {
                    background = item[3],
                    foreground = item[1] == "pending" and colors.black
                        or colors.white,
                })
        end
        local action = scene:wait({ tickRate = 1 })
        if action == "back" or action == "__terminate" then return
        elseif action == "toggle" then
            adminRequest("ADMIN_SET_APPROVAL",
                { enabled = not settings.account_approval })
        elseif action == "pending" then
            accountBrowser(true)
        elseif action == "key" then
            local key = ui.input(target, "New government key", {
                hint = "At least six characters",
                maxLength = 40, minLength = 6, allowSpace = true,
            })
            if key and ui.confirm(target, "Change key",
                "Everyone signing in here will need the new key.",
                "Change", "Cancel") then
                if adminRequest("ADMIN_SET_KEY", { new_key = key }) then
                    ui.message(target, "success", "Key changed",
                        "Keep it safe", 1.6)
                end
            end
        end
    end
end

-- Every thread the government is holding, so a reply is not missed. The
-- Inbox tab since 12.0.
local function messageInbox(spec)
    local page = 1
    while running and governmentToken do
        local loaded = adminRequest("ADMIN_MESSAGE_THREADS")
        if not loaded then return "tab:tax" end
        local threads = loaded.threads
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Government messages", #threads .. " threads",
            util.formatClock())
        local scene = ui.scene(target)
        local per = math.max(1, math.floor((ui.contentBottom(target) - 3) / 3))
        local pageItems, actualPage, pages = util.page(threads, page, per)
        page = actualPage
        if #threads == 0 then
            ui.center(target, 9, "No threads yet", ui.theme.muted)
            ui.center(target, 11, "Start one from an account", ui.theme.muted)
        end
        for index, thread in ipairs(pageItems) do
            scene:button("open:" .. thread.account_id, 2, 4 + (index - 1) * 3,
                width - 2, 2,
                thread.name .. "\n" .. ui.truncate(thread.last_body, width - 6),
                {
                    background = thread.waiting and ui.theme.warning
                        or ui.theme.panel,
                    foreground = thread.waiting and colors.black or colors.white,
                })
        end
        if pages > 1 then
            scene:button("prev", width - 12, 2, 4, 1, "<",
                { background = ui.theme.panel, disabled = page <= 1 })
            ui.text(target, width - 7, 2, page .. "/" .. pages, ui.theme.muted)
            scene:button("next", width - 3, 2, 3, 1, ">",
                { background = ui.theme.panel, disabled = page >= pages })
        end
        ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
        local action = scene:wait({ tickRate = 3 })
        if action == "__terminate" then running = false return nil end
        if action and action:match("^tab:") then return action end
        if action == "__tick" then
            net.autoUpdate(config, "admin", ROOT, client)
        elseif action == "prev" then page = page - 1
        elseif action == "next" then page = page + 1
        else
            local id = action and action:match("^open:(.+)$")
            for _, thread in ipairs(threads) do
                if thread.account_id == id then
                    messageThread({ account_id = thread.account_id,
                        name = thread.name })
                    break
                end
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
        open = { "Open period", "Start a tax period", function() openPeriod() end, true },
        rates = { "Set rates", "Tax rates by kind", function() setRates() end, true },
        close = { "Close period", "Collect and close", function() closePeriod() end, true },
        deposit = { "State deposit", "Move state money", function() stateDeposit() end, true },
        revenue = { "REVENUE", "What came in", function() revenueScreen() end },
        audit = { "Audit company", "One company's books", function() auditCompany() end },
        accounts = { "Find account", "Search every account", function() accountBrowser(false) end },
        pending = { "PENDING", "Waiting for approval", function() accountBrowser(true) end },
        announce = { "ANNOUNCE", "To every Pocket", function() announceScreen() end },
        controls = { "CONTROLS", "Approval and the key", function() controlsScreen() end },
        stats = { "Bank stats", "Totals across the bank", function() statsScreen() end },
        system = { "SYSTEM", "This terminal", function() systemScreen() end },
        myid = { "Digital IDs", "Confirm or refuse", function() myIdScreen() end },
        color = { "Main colour", "How this terminal looks",
            function() ui.pickMainColor(target, ROOT, "Terminal colour") end },
        -- FoxyOS 15.1.
        beta = { "Beta Updates", "Get what is next first",
            function() ui.betaUpdates(target, ROOT, { kind = "terminal",
                version = config.version }) end },
        lock = { "LOCK", "Sign the key out", function() governmentToken = nil end },
    }
    local function run(id)
        local entry = ACTIONS[id]
        if not entry then return end
        entry[3]()
        if entry[4] and governmentToken then
            stats = request("GOVERNMENT_STATS", {}, true) or stats
        end
    end
    -- A page of big buttons: the dashboard's old grid, split by what it is for.
    local function grid(title, ids, withRevenue)
        return function(spec)
            local blink, tick = true, 0
            while running and governmentToken do
                local width = target.getSize()
                ui.clear(target)
                ui.header(target, title, "Government administration",
                    util.formatClock(blink))
                local top = 5
                if withRevenue then
                    ui.card(target, 2, 5, width - 2, 3, ui.theme.success)
                    ui.text(target, 4, 5, "Tax revenue", ui.theme.muted, ui.theme.panel)
                    ui.text(target, 4, 6, money(stats.tax_revenue), ui.theme.success,
                        ui.theme.panel)
                    ui.text(target, width - 13, 6, stats.accounts .. " citizens",
                        ui.theme.muted, ui.theme.panel)
                    top = 9
                end
                local scene = ui.scene(target)
                local buttonWidth = math.floor((width - 5) / 2)
                for index, id in ipairs(ids) do
                    local column = (index - 1) % 2
                    local row = math.floor((index - 1) / 2)
                    local y = top + row * 3
                    if y + 1 <= ui.contentBottom(target) then
                        local label = ACTIONS[id][1]
                        if id == "pending" and stats.pending_approvals then
                            label = label .. " " .. stats.pending_approvals
                        end
                        local background = id == "open" and ui.theme.warning
                            or id == "close" and ui.theme.danger
                            or (id == "deposit" or id == "accounts") and ui.theme.accent
                            or ui.theme.panel
                        scene:button(id, 2 + column * (buttonWidth + 1), y, buttonWidth, 2,
                            label, { background = background,
                                foreground = ui.inkOn(background) })
                    end
                end
                ui.tabBar(scene, target, spec.list, spec.active, nil, { home = false })
                local action = scene:wait({ tickRate = 0.5 })
                blink = not blink
                tick = tick + 1
                if action == "__terminate" then running = false return nil end
                if action and action:match("^tab:") then return action end
                if action == "__tick" then
                    net.autoUpdate(config, "admin", ROOT, client)
                    -- Every five seconds, not twice a second.
                    if tick % 10 == 0 then
                        stats = request("GOVERNMENT_STATS", {}, true) or stats
                    end
                else
                    run(action)
                end
            end
        end
    end

    ui.runTabs({
        target = target, title = "Admin", subtitle = "Every control",
        list = { { id = "tax", label = "Tax" }, { id = "people", label = "People" },
            { id = "inbox", label = "Inbox" }, { id = "system", label = "System" } },
        pages = {
            tax = grid("TAX", { "open", "rates", "close", "deposit", "revenue", "audit" },
                true),
            people = grid("PEOPLE", { "accounts", "pending", "myid", "announce",
                "stats" }),
            inbox = messageInbox,
            system = grid("SYSTEM", { "controls", "system", "color", "beta", "lock" }),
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
