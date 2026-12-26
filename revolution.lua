-- PUMPE BANK APP: Revolution
-- PUMPE APP ICON: aa000aaa/aa0aa0aa/aa000aaa/aa00aaaa/aa0a0aaa/aa0aa0aa
-- PUMPE BANK CLEARING: 1
-- PUMPE BANK FEE: 0
-- PUMPE APP ACTION: take | Take a payment | Charge somebody nearby
-- PUMPE APP ACTION: bring | Bring money in | Move an account here
-- PUMPE APP ACTION: id | My Account ID | Sixteen digits
--
-- A bank for people who take money on their phone.
--
-- The three lines above are the whole of how a bank registers itself and its
-- terms. A 3rd Party Bank Server reads them and enforces them: no fee on
-- anything, and one in-game hour before money is spendable. Revolution is
-- slower than Foxy on purpose and free where Foxy charges ten per cent --
-- which is the trade it offers somebody taking payments all day.
--
-- Take is the reason the app exists. Open a charge, hold the phone out, and
-- whoever is standing in front of you pays it from theirs.

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local colors, money = api.colors, api.money

    local REVO = colors.purple
    local INK = ui.inkOn(REVO)
    local session, me

    local function running() return api.running() end
    local function ask(action, payload) return api.bank(action, payload or {}) end

    local function refresh()
        if not session then return nil end
        local summary = ask("TPB_SUMMARY", { session_token = session })
        if summary then me = summary.account end
        return me
    end

    -- Defined with Fast Bank Transfer below; the welcome screen offers it
    -- first. 12.0: declared here, or the call above it reached a global that
    -- does not exist and opening an account stopped the app.
    local bringMoneyIn

    -- Signing in ---------------------------------------------------------------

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
            hint = opening and "The name people pay" or "Not your Foxy Account", submit = opening and "Open" or "Sign in", fields = fields,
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
        return true
    end

    local function welcome()
        while running() and not session do
            local width, height = target.getSize()
            local info = ask("TPB_INFO")
            ui.clear(target)
            ui.header(target, "Revolution", info and "Take payments free"
                or "Offline", util.formatClock())
            local scene = ui.scene(target)
            if not info then
                ui.empty(target, 5, height - 1, "No Revolution bank", "Set its server up in Easy"
                    .. " Deployment: Bank Server, then 3rd Party.")
            else
                ui.big(target, 2, 5, "0%", REVO)
                local x = 3 + ui.bigWidth("0%")
                ui.text(target, x, 5, "fees on", ui.theme.ink)
                ui.text(target, x, 6, "everything", ui.theme.ink)
                ui.wrappedText(target, 2, 8, "Take payments in person and keep all of it. Money"
                    .. " clears in one hour.", width - 2, 4, ui.theme.muted)
                scene:button("open", 2, height - 5, width - 2, 2, "Open an account",
                    { background = REVO, foreground = INK })
                scene:button("in", 2, height - 2, width - 2, 2, "Sign in",
                    { background = ui.theme.panel })
            end
            scene:button("back", 1, height, 8, 1, "< Home", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return false end
            if action == "open" then
                -- Opening an account is the moment somebody wants their
                -- money here, so this is where it is offered.
                if signIn(true) then bringMoneyIn() end
            elseif action == "in" then signIn(false) end
        end
        return session ~= nil
    end

    -- Taking a payment ------------------------------------------------------------
    -- The reason for the app. Open a charge and wait; the Bank Server tells
    -- whoever is standing nearby that it is there.

    local function takeScreen()
        local wanted = ui.form(target, { title = "Take a payment", hint = "You keep all of it",
            submit = "Next", fields = {
                { id = "amount", label = "Amount", kind = "number", maxLength = 9,
                    placeholder = "0" },
                { id = "note", label = "What for", maxLength = 30, mode = "text", optional = true },
            }, check = function(values)
                local amount = tonumber(values.amount)
                return not (amount and amount > 0) and "How much?" or nil, "amount"
            end })
        if not wanted then return end
        local amount, note = tonumber(wanted.amount), wanted.note
        local position = api.position()
        if not position then
            ui.message(target, "error", "No position",
                "This needs GPS anchors on the network", 2.2)
            return
        end
        local opened, err = ask("TPB_CHARGE_OPEN", {
            session_token = session, amount = amount, note = note or "",
            position = position,
        })
        if not opened then
            ui.message(target, "error", "Not opened", err, 2)
            return
        end

        local chargeId = opened.charge.charge_id
        local frame = 0
        while running() do
            local width, height = target.getSize()
            local status = ask("TPB_CHARGE_STATUS", {
                session_token = session, charge_id = chargeId })
            if not status then
                ui.message(target, "warning", "Charge ended",
                    "It was not paid", 1.6)
                return
            end
            local charge = status.charge
            if charge.status == "paid" then
                ui.message(target, "success", "Paid by " .. charge.paid_by,
                    charge.clears and ("Clears day " .. charge.clears.day
                        .. " " .. charge.clears.time)
                        or money(charge.amount), 2.4)
                refresh()
                return
            end
            ui.clear(target)
            ui.header(target, "Hold it out", "Next to whoever pays", util.formatClock())
            ui.box(target, 2, 5, width - 2, 7, REVO)
            ui.centerBig(target, 6, ui.amount(amount, api.currency), INK, REVO)
            for dot = 1, 3 do
                ui.text(target, math.floor(width / 2) - 3 + dot * 2, 10, "\7", frame % 3 + 1 == dot
                    and INK or ui.lipOf(REVO), REVO)
            end
            ui.wrappedText(target, 2, 13, (note and note ~= "" and note .. ". " or "")
                .. "They pay it from Revolution, under Pay.", width - 2, 3, ui.theme.muted)
            local scene = ui.scene(target)
            scene:button("cancel", 2, height - 2, width - 2, 2, "Stop",
                { background = ui.theme.panel })
            local action = scene:wait({ tickRate = 1 })
            frame = frame + 1
            if action == "cancel" or action == "__terminate" then
                ask("TPB_CHARGE_CANCEL", { session_token = session,
                    charge_id = chargeId })
                return
            end
        end
    end

    -- Paying somebody --------------------------------------------------------------

    local function payScreen()
        local position = api.position()
        if not position then
            ui.message(target, "error", "No position",
                "This needs GPS anchors on the network", 2.2)
            return
        end
        while running() do
            local width, height = target.getSize()
            local found = ask("TPB_CHARGE_NEARBY", {
                session_token = session, position = position })
            local charge = found and found.charge
            ui.clear(target)
            ui.header(target, "Pay", charge and "Someone nearby"
                or "Nobody nearby", util.formatClock())
            local scene = ui.scene(target)
            if charge then
                ui.box(target, 2, 5, width - 2, 7, REVO)
                ui.text(target, 3, 5, ui.truncate(charge.to_name, width - 4), INK, REVO)
                ui.big(target, 3, 7, ui.amount(charge.amount, api.currency), INK)
                ui.text(target, 3, 10, ui.truncate(charge.note ~= "" and charge.note or "No note",
                    width - 4), INK, REVO)
                ui.text(target, 3, 11, charge.distance .. (charge.distance == 1 and " block away"
                    or " blocks away"), INK, REVO)
                scene:button("pay", 2, height - 2, width - 2, 2, "Pay " .. money(charge.amount),
                    { background = ui.theme.success, foreground = colors.black })
            else
                ui.empty(target, 5, height - 4, "Looking...", "Stand next to somebody taking a"
                    .. " payment on Revolution.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 2 })
            if action == "back" or action == "__terminate" then return end
            if action == "pay" and charge then
                local pin = ui.pin(target, "Pay " .. money(charge.amount),
                    true)
                if pin then
                    local paid, err = ask("TPB_CHARGE_PAY", {
                        session_token = session,
                        charge_id = charge.charge_id, pin = pin })
                    if paid then
                        ui.message(target, "success", "Paid",
                            money(paid.paid) .. " to " .. charge.to_name, 1.6)
                        refresh()
                        return
                    end
                    ui.message(target, "error", "Not paid", err, 2)
                end
            end
        end
    end

    -- Paying a shop ------------------------------------------------------------------
    -- A Foxy kiosk prints a code, and since 9.4 that is how an account here
    -- buys from one: Foxy accounts pay those in person with Foxy Pay
    -- instead, so the code is ours. The bank does the three-step settle;
    -- this screen only shows what is being bought before the PIN.

    local function codePayScreen()
        while running() do
            local quote
            local typed = ui.form(target, { title = "Pay a till", hint = "Its screen shows a code",
                submit = "Next", fields = { { id = "code", label = "The code", mode = "code",
                    maxLength = 8, minLength = 3 } },
                check = function(values)
                    local why
                    quote, why = ask("TPB_PAY_CODE_QUOTE", { session_token = session,
                        code = values.code })
                    return not quote and (why or "The bank did not answer") or nil
                end })
            if not typed then return end
            if quote then
                local width, height = target.getSize()
                ui.clear(target)
                ui.header(target, "Pay a till", quote.merchant, util.formatClock())
                ui.box(target, 2, 5, width - 2, 4, REVO)
                ui.centerBig(target, 5, ui.amount(quote.total, api.currency), INK, REVO)
                ui.wrappedText(target, 2, 10, quote.description or "Purchase", width - 2, 2,
                    ui.theme.ink)
                local function line(y, label, value)
                    ui.text(target, 2, y, label, ui.theme.muted)
                    ui.text(target, width - #value, y, value, ui.theme.ink)
                end
                line(13, "Price", money(quote.amount))
                line(14, "Fee", money(quote.fee))
                local scene = ui.scene(target)
                scene:button("pay", 2, height - 2, width - 2, 2, "Pay " .. money(quote.total),
                    { background = ui.theme.success, foreground = colors.black })
                scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
                local action = scene:wait({ tickRate = 5 })
                if action == "back" or action == "__terminate" then return end
                if action == "pay" then
                    local pin = ui.pin(target,
                        "Pay " .. money(quote.total), true)
                    if pin then
                        local paid, payError = ask("TPB_PAY_CODE", {
                            session_token = session, code = quote.code,
                            pin = pin })
                        if paid then
                            ui.message(target, "success", "Paid",
                                money(paid.paid) .. " to " .. paid.merchant,
                                1.8)
                            refresh()
                            return
                        end
                        ui.message(target, "error", "Not paid", payError, 2.4)
                    end
                end
            end
        end
    end

    -- Everything else ----------------------------------------------------------------

    local function pendingScreen()
        local list = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Clearing", money(me.pending) .. ", an hour each",
                util.formatClock())
            local scene = ui.scene(target)
            local items = me.pending_items or {}
            scene:list({ items = items, top = 5, bottom = height - 1, pitch = 3, gap = 1,
                state = list, draw = function(item, index, y, room)
                    scene:row("item:" .. index, 2, y, room - 2, { title = item.description ~= ""
                        and item.description or "Payment", mark = REVO,
                        detail = "Day " .. tostring(item.clears_day) .. ", "
                            .. tostring(item.clears_time), right = money(item.amount),
                        rightInk = ui.theme.ink })
                end })
            if #items == 0 then
                ui.empty(target, 5, height - 1, "Nothing clearing", "Money that comes in is yours"
                    .. " to spend an in-game hour later.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            if action == "__tick" then refresh() end
        end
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
            "All cleared money goes to " .. quote.name .. " at " .. quote.bank_name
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

    -- Fast Bank Transfer -------------------------------------------------------
    -- Two halves of one idea. Coming in, the phone is asked where else its
    -- owner keeps money and moves the account it holds itself; Revolution
    -- only ever names its own Account ID as the destination. Going out, the
    -- phone opens this app because the money is here, and here is the only
    -- place that can authorise it leaving.

    function bringMoneyIn()
        if type(api.banks) ~= "function" or not me then return end
        local list = { offset = 0 }
        while running() do
            local banks = {}
            for _, bank in ipairs(api.banks() or {}) do
                if bank.open ~= false then banks[#banks + 1] = bank end
            end
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Bring it over", me.name, util.formatClock())
            local scene = ui.scene(target)
            if #banks == 0 then
                ui.empty(target, 5, height - 1, "Nowhere to bring it", "Nothing else on this Pocket"
                    .. " holds money for you.")
            else
                ui.wrappedText(target, 2, 5, "All of an account moves here in one go, and that bank"
                    .. " closes behind it.", width - 2, 4, ui.theme.muted)
            end
            scene:list({ items = banks, top = 10, bottom = height - 1, pitch = 3, gap = 1,
                state = list, draw = function(bank, index, y, room)
                    scene:row("bank:" .. index, 2, y, room - 2, { avatar = bank.name,
                        title = bank.name, detail = bank.balance and money(bank.balance)
                            or "Open it to move", right = "\16" })
                end })
            scene:button("back", 1, height, 8, 1, "< Skip", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            local pick = tonumber(action and action:match("^bank:(%d+)$"))
            local bank = pick and banks[pick]
            if bank then
                local moved, err
                if bank.id == "FOXY" then
                    moved, err = api.transfer({
                        account_id = me.bank_account_id,
                        bank_name = "Revolution",
                    })
                elseif type(api.handoff) == "function" then
                    moved, err = api.handoff({
                        bank = bank.id,
                        account_id = me.bank_account_id,
                        bank_name = "Revolution",
                    })
                end
                if moved then
                    refresh()
                    ui.message(target, "success", "It is here",
                        money(moved.moved) .. " arrived", 2)
                    return
                end
                ui.message(target, "warning", "Nothing moved",
                    err or "That bank would not release it", 2)
            end
        end
    end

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

    -- Sixteen digits in fours, big enough to read out to somebody.
    local function accountIdScreen()
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "My Account ID", "Revolution", util.formatClock())
            ui.box(target, 2, 5, width - 2, 5, REVO)
            local ink = ui.inkOn(REVO)
            ui.center(target, 6, me.formatted:sub(1, 9), ink, REVO)
            ui.center(target, 8, me.formatted:sub(11), ink, REVO)
            ui.wrappedText(target, 2, 12, "Give this to Foxy, or any other bank, to have money"
                .. " sent here.", width - 2, 4, ui.theme.muted)
            local scene = ui.scene(target)
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
        end
    end

    -- The app ------------------------------------------------------------------------

    if not welcome() then return end
    -- The phone opened this app with one job to do: push what it is holding
    -- back where it came from, and say how much went.
    if fulfilIntent() then return end

    -- Or opened by name from search. Do that one thing and close.
    local wanted = type(api.action) == "function" and api.action() or nil
    if wanted and refresh() then
        local jump = { take = takeScreen, bring = bringMoneyIn,
            id = accountIdScreen }
        if jump[wanted] then
            jump[wanted]()
            return
        end
    end

    -- 11.0: three tabs along the bottom instead of seven buttons in a
    -- grid. Take is what Revolution is for, so it opens there.
    local TABS = { { id = "take", label = "Take" }, { id = "pay", label = "Pay" },
        { id = "account", label = "Account" } }
    local tab = "take"
    while running() and session do
        local width, height = target.getSize()
        if not refresh() then
            ui.message(target, "error", "Revolution offline",
                "Its Bank Server stopped answering", 2)
            return
        end
        ui.clear(target)
        ui.header(target, "Revolution", me.name, util.formatClock())
        ui.box(target, 2, 5, width - 2, 5, REVO)
        ui.text(target, 3, 5, "To spend", INK, REVO)
        ui.big(target, 3, 7, ui.amount(me.balance, api.currency), INK)
        local clearing = (me.pending or 0) > 0 and ("+" .. money(me.pending)) or ""
        ui.text(target, width - 1 - #clearing, 5, clearing, INK, REVO)
        local scene = ui.scene(target)
        local bottom = ui.contentBottom(target)
        if tab == "take" then
            scene:row("clearing", 2, 12, width - 2, { title = "Clearing", mark = REVO,
                detail = (me.pending or 0) > 0 and "An hour after it came" or "Nothing on its way",
                right = "\16" })
            scene:button("take", 2, bottom - 1, width - 2, 2, "Take a payment",
                { background = REVO, foreground = INK })
        elseif tab == "pay" then
            scene:row("pay", 2, 11, width - 2, { title = "Somebody nearby",
                detail = "Taking on Revolution", mark = ui.theme.success, right = "\16" })
            scene:row("code", 2, 14, width - 2, { title = "A till, by code",
                detail = "Any Foxy shop", mark = colors.blue, right = "\16" })
        else
            scene:row("id", 2, 11, width - 2, { slim = true, title = "My Account ID", mark = REVO,
                right = "\16" })
            scene:row("bring", 2, 13, width - 2, { slim = true, title = "Bring money in",
                mark = REVO, right = "\16" })
            scene:row("move", 2, 15, width - 2, { slim = true, title = "Move money out",
                mark = REVO, right = "\16" })
        end
        ui.tabBar(scene, target, TABS, tab, REVO)
        local action = scene:wait({ tickRate = 5 })
        if action == "home" or action == "__terminate" then return end
        local picked = (action or ""):match("^tab:(.+)$")
        if picked then tab = picked
        elseif action == "take" then takeScreen()
        elseif action == "pay" then payScreen()
        elseif action == "code" then codePayScreen()
        elseif action == "clearing" then pendingScreen()
        elseif action == "id" then accountIdScreen()
        elseif action == "bring" then bringMoneyIn()
        elseif action == "move" then transferOut() end
    end
end
