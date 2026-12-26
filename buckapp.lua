-- PUMPE BANK APP: BuckApp
-- PUMPE APP ICON: dddddddd/d000000d/d00dd00d/d00dd00d/d000000d/dddddddd
-- PUMPE APP ACTION: send | Send money | Pay somebody at BuckApp
-- PUMPE APP ACTION: id | My Account ID | Sixteen digits
--
-- BuckApp used to be the icon on every PUMPE. In 9.0 it left the home screen
-- and became a bank of its own: its own server, its own accounts, its own
-- logins. Nothing here touches your Foxy Account.
--
-- The line at the top of this file is the whole of how a bank app registers
-- itself. A 3rd Party Bank Server reads it, lists BuckApp as something it
-- could host, and hosts it when told to.
--
-- Everything below talks to that server through api.bank, which can only
-- reach the server hosting this app.

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local colors, money = api.colors, api.money

    local BUCK = colors.green
    local session, me

    local function running() return api.running() end

    local function ask(action, payload)
        local result, err, code = api.bank(action, payload or {})
        return result, err, code
    end

    -- Signing in ---------------------------------------------------------------
    -- Its own name and PIN. A Foxy Account is not a BuckApp account, which is
    -- rather the point of banking somewhere else.

    local function refresh()
        if not session then return nil end
        local summary = ask("TPB_SUMMARY", { session_token = session })
        if summary then me = summary.account end
        return me
    end

    -- One form: the name and the PIN, and what is wrong with them said in it.
    local function signIn(opening)
        local pins = { id = "pin", label = opening and "Choose a PIN" or "PIN", kind = "integer",
            mask = true, minLength = 4, maxLength = 4 }
        local fields = { { id = "name", label = opening and "Account name" or "Your name here",
            maxLength = 20, minLength = 2, mode = "text" }, pins }
        if opening then
            fields[3] = { id = "again", label = "The PIN once more", kind = "integer", mask = true,
                minLength = 4, maxLength = 4 }
        end
        local result
        local filled = ui.form(target, { title = opening and "New account" or "Sign in",
            hint = "Not your Foxy Account", submit = opening and "Open" or "Sign in", fields = fields,
            check = function(values)
                if opening and values.again ~= values.pin then
                    return "The PINs do not match", "again"
                end
                local why
                result, why = ask(opening and "TPB_REGISTER" or "TPB_LOGIN",
                    { name = values.name, pin = values.pin })
                return not result and (why or "The bank did not answer") or nil
            end })
        if not filled or not result then return false end
        session, me = result.session_token, result.account
        ui.message(target, "success", opening and "Account opened" or "Welcome back", me.name, 1)
        return true
    end

    local function welcome()
        while running() and not session do
            local width, height = target.getSize()
            local info = ask("TPB_INFO")
            ui.clear(target)
            ui.header(target, "BuckApp", info and info.bank_name
                or "Offline", util.formatClock())
            local scene = ui.scene(target)
            if not info then
                ui.empty(target, 5, height - 1, "No BuckApp bank", "Set its server up in Easy"
                    .. " Deployment: Bank Server, then 3rd Party.")
            else
                ui.icon(target, 2, 5, "dddddddd/d000000d/d00dd00d/d00dd00d/d000000d/dddddddd")
                local x = 3 + ui.ICON_WIDTH
                ui.text(target, x, 5, "Your other bank", ui.theme.ink)
                ui.text(target, x, 6, info.accounts .. (info.accounts == 1 and " account"
                    or " accounts"), ui.theme.muted)
                ui.text(target, x, 7, "Bank " .. tostring(info.bank_code), ui.theme.muted)
                ui.wrappedText(target, 2, 10, "A bank of its own, with its own login. Money comes"
                    .. " in from Foxy by Account ID.", width - 2, 4, ui.theme.ink)
                scene:button("open", 2, height - 5, width - 2, 2, "Open an account",
                    { background = BUCK, foreground = colors.black })
                scene:button("in", 2, height - 2, width - 2, 2, "Sign in",
                    { background = ui.theme.panel })
            end
            scene:button("back", 1, height, 8, 1, "< Home", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return false end
            if action == "open" then signIn(true)
            elseif action == "in" then signIn(false) end
        end
        return session ~= nil
    end

    -- Money ---------------------------------------------------------------------

    local function sendMoney()
        local sent
        local filled = ui.form(target, { title = "Send money", hint = money(me.balance) .. " here",
            submit = "Send", fields = {
                { id = "name", label = "To, by BuckApp name", maxLength = 20, mode = "text" },
                { id = "amount", label = "Amount", kind = "number", maxLength = 9,
                    placeholder = "0" },
                { id = "pin", label = "Your PIN", kind = "integer", mask = true, minLength = 4,
                    maxLength = 4 },
            }, check = function(values)
                local amount = tonumber(values.amount)
                if not amount or amount <= 0 then return "How much?", "amount" end
                local why
                sent, why = ask("TPB_SEND", { session_token = session, recipient = values.name,
                    amount = amount, pin = values.pin })
                return not sent and (why or "The bank did not answer") or nil
            end })
        if not filled or not sent then return end
        ui.message(target, "success", "Sent", money(tonumber(filled.amount)) .. " to "
            .. filled.name, 1.2)
        refresh()
    end

    -- `prefilled` is Fast Bank Transfer: the phone already knows where the
    -- money is going, so the only thing left to ask for is the PIN.
    local function transferOut(prefilled)
        local quote, err
        if prefilled then
            quote, err = ask("TPB_TRANSFER_QUOTE", { session_token = session,
                bank_account_id = prefilled })
            if not quote then
                ui.message(target, "error", "Cannot send there", err, 2)
                return
            end
        else
            local typed = ui.form(target, { title = "Move money out", hint = "All of it, in one go",
                submit = "Next", fields = { { id = "id", label = "Their Account ID", mode = "number",
                    maxLength = 19, minLength = 16, placeholder = "16 digits, any bank" } },
                check = function(values)
                    quote, err = ask("TPB_TRANSFER_QUOTE", { session_token = session,
                        bank_account_id = values.id })
                    return not quote and (err or "The bank did not answer") or nil
                end })
            if not typed or not quote then return end
        end
        if not ui.confirm(target, "Move " .. money(quote.amount),
            "All of it goes to " .. quote.name .. " at " .. quote.bank_name
                .. ".", "Move it", "Keep") then
            return
        end
        local pin = ui.pin(target, "Confirm with PIN", true)
        if not pin then return end
        local moved, moveError, code = ask("TPB_TRANSFER_CONFIRM", {
            session_token = session, bank_account_id = quote.bank_account_id,
            pin = pin })
        if not moved then
            ui.message(target,
                code == "TRANSFER_PENDING" and "warning" or "error",
                code == "TRANSFER_PENDING" and "Held safely" or "Not moved",
                moveError, 2.4)
            return
        end
        ui.message(target, "success", "Moved to " .. moved.bank_name,
            money(moved.moved) .. " transferred", 2)
        refresh()
        return moved.moved
    end

    -- The phone opened BuckApp because the money it is holding is wanted
    -- somewhere else. BuckApp is the only one that can let it go, so it does
    -- that here and reports back what went.
    local function fulfilIntent()
        if type(api.intent) ~= "function" then return false end
        local intent = api.intent()
        if not intent then return false end
        if not refresh() then return false end
        local moved = transferOut(intent.bank_account_id)
        if moved and type(api.transferred) == "function" then
            api.transferred(moved)
        end
        return true
    end

    local function historyScreen()
        local list = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            local listed = ask("TPB_HISTORY", { session_token = session })
            local items = listed and listed.transactions or {}
            ui.clear(target)
            ui.header(target, "Activity", money(me.balance) .. " now", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = items, top = 5, bottom = height - 1, pitch = 3, gap = 1,
                state = list, draw = function(item, index, y, room)
                    local out = (item.amount or 0) < 0
                    scene:row("entry:" .. index, 2, y, room - 2, { title = item.counterparty or "-",
                        avatar = item.counterparty or "-", detail = item.time or "",
                        right = (out and "" or "+") .. money(item.amount),
                        rightInk = out and ui.theme.ink or BUCK })
                end })
            if #items == 0 then
                ui.empty(target, 5, height - 1, "Nothing yet", "What comes in and goes out is"
                    .. " listed here.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
        end
    end

    -- Sixteen digits in fours, big enough to read out to somebody.
    local function accountIdScreen()
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "My Account ID", me.bank_name, util.formatClock())
            ui.box(target, 2, 5, width - 2, 5, BUCK)
            local ink = ui.inkOn(BUCK)
            ui.center(target, 6, me.formatted:sub(1, 9), ink, BUCK)
            ui.center(target, 8, me.formatted:sub(11), ink, BUCK)
            ui.wrappedText(target, 2, 12, "Give this to Foxy, or any other bank, to have money"
                .. " sent here.", width - 2, 4, ui.theme.muted)
            local scene = ui.scene(target)
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
        end
    end

    -- The app ---------------------------------------------------------------------

    if not welcome() then return end
    if fulfilIntent() then return end

    local wanted = type(api.action) == "function" and api.action() or nil
    if wanted and refresh() then
        local jump = { send = sendMoney, id = accountIdScreen }
        if jump[wanted] then
            jump[wanted]()
            return
        end
    end

    -- 11.0: Money and Account along the bottom, like every app.
    local TABS = { { id = "money", label = "Money" },
        { id = "account", label = "Account" } }
    local tab = "money"
    while running() and session do
        local width, height = target.getSize()
        if not refresh() then
            ui.message(target, "error", "BuckApp offline",
                "Its Bank Server stopped answering", 2)
            return
        end
        ui.clear(target)
        ui.header(target, "BuckApp", me.name, util.formatClock())
        local ink = ui.inkOn(BUCK)
        ui.box(target, 2, 5, width - 2, 5, BUCK)
        ui.text(target, 3, 5, "Balance", ink, BUCK)
        ui.big(target, 3, 7, ui.amount(me.balance, api.currency), ink)
        local scene = ui.scene(target)
        local bottom = ui.contentBottom(target)
        if tab == "money" then
            if (me.balance or 0) == 0 then
                ui.wrappedText(target, 2, 11, "Empty. Bring money over from Foxy with your Account"
                    .. " ID, on Account.", width - 2, 3, ui.theme.muted)
            else
                scene:row("history", 2, 12, width - 2, { title = "Activity",
                    detail = "What came and went", mark = BUCK, right = "\16" })
            end
            scene:button("send", 2, bottom - 1, width - 2, 2, "Send money",
                { background = BUCK, foreground = colors.black, disabled = (me.balance or 0) <= 0 })
        else
            scene:row("id", 2, 11, width - 2, { slim = true, title = "My Account ID", mark = BUCK,
                right = "\16" })
            scene:row("history", 2, 13, width - 2, { slim = true, title = "Activity", mark = BUCK,
                right = "\16" })
            scene:row("move", 2, 15, width - 2, { slim = true, title = "Move money out",
                mark = BUCK, right = "\16" })
            scene:row("out", 2, 17, width - 2, { slim = true, title = "Sign out",
                mark = ui.theme.danger, ink = ui.theme.danger })
        end
        ui.tabBar(scene, target, TABS, tab, BUCK)
        local action = scene:wait({ tickRate = 5 })
        if action == "home" or action == "__terminate" then return end
        local picked = (action or ""):match("^tab:(.+)$")
        if picked then tab = picked
        elseif action == "send" then sendMoney()
        elseif action == "history" then historyScreen()
        elseif action == "id" then accountIdScreen()
        elseif action == "move" then transferOut()
        elseif action == "out" then session, me = nil, nil return end
    end
end
