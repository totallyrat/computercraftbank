-- PUMPE APP: Foxy
-- PUMPE APP ICON: 10111101/10011001/10000001/10f00f01/10000001/11000011
-- PUMPE APP ACTION: bank | Foxy Bank | Your balance and accounts
-- PUMPE APP ACTION: cash | Foxy Cash | Send money to a friend
-- PUMPE APP ACTION: wallet | Bet Wallet | Game money
-- PUMPE APP ACTION: activity | Activity | What you have spent
-- PUMPE APP ACTION: id | Account ID | Your sixteen digits
-- PUMPE APP ACTION: security | Foxy Security | Confirm it is you at a pickup
-- The Foxy Account and the bank behind it, in one place. Downloaded from the
-- App Server rather than shipped with the PUMPE, so it can move faster than
-- the phone underneath it.
--
-- An app is one file returning one function. Everything it is allowed to do
-- arrives in `api`; it never sees the session token.

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local money, request = api.money, api.request
    local colors = api.colors

    local FOX = colors.orange
    local currency = api.currency or "$"
    local INK = colors.white
    local TABS = { { id = "bank", label = "Bank" },
        { id = "security", label = "Security", short = "Safe" },
        { id = "account", label = "Account", short = "Me" } }

    local function running()
        return api.running()
    end

    -- Animations ------------------------------------------------------------
    -- FoxyOS 15: Foxy opens straight onto what it was opened for. The
    -- wordmark that swept in first is gone; the Bank's card drops in instead,
    -- once each time Foxy is opened (see dropCard).

    local function progressPulse(row, label)
        local width = target.getSize()
        local barWidth = width - 6
        for step = 1, barWidth do
            ui.fill(target, 4, row, barWidth, 1, ui.theme.panel)
            ui.fill(target, 4, row, step, 1, FOX)
            ui.center(target, row - 2, label, INK, ui.theme.background)
            sleep(0.012)
        end
    end

    -- The card ----------------------------------------------------------------

    -- Twelve digits that read like a card rather than an account id: a
    -- Foxy prefix, your personal number, then the tail of your account.
    local function cardNumber(overview)
        local personal = tostring(overview.personal_number or ""):gsub("%D", "")
        local account = tostring(overview.card_id or ""):gsub("%D", "")
        local raw = "40" .. personal .. account:sub(-5)
        while #raw < 12 do raw = raw .. "0" end
        raw = raw:sub(1, 12)
        return table.concat({
            raw:sub(1, 4), raw:sub(5, 8), raw:sub(9, 12),
        }, " ")
    end

    -- `clip` is the first row the card may draw on: it slides down from
    -- under the header rather than over it. FoxyOS 19: what is on the account
    -- is on the card, big, where the eye goes first.
    local CARD = 6
    local function drawCard(overview, y, clip)
        local width = target.getSize()
        local cardWidth = width - 2
        clip = clip or 1
        local top = math.max(y, clip)
        if y >= clip then
            ui.box(target, 2, y, cardWidth, CARD, colors.brown)
        elseif y + CARD - 1 >= top then
            ui.fill(target, 2, top, cardWidth, y + CARD - top, colors.brown)
        end
        local function at(row, x, text, color)
            if row >= clip then ui.text(target, x, row, text, color, colors.brown) end
        end
        at(y, 4, "FOXY", FOX)
        at(y, cardWidth - 2, "\7\7", colors.yellow)
        if y + 2 >= clip then
            local balance = ui.amount(overview.balance, currency)
            if ui.bigWidth(balance) > cardWidth - 4 then
                at(y + 2, 4, money(overview.balance), INK)
            else
                ui.big(target, 4, y + 2, balance, INK)
            end
        end
        at(y + CARD - 1, 4, cardNumber(overview), colors.lightGray)
        at(y + CARD - 1, cardWidth - 5, ui.truncate(tostring(overview.personal_number or ""), 5),
            FOX)
    end

    -- FoxyOS 15: the card comes down from the top, eases in, dips a row and
    -- settles -- two seconds from start to finish. Once each time Foxy is
    -- opened: back on the Bank from another tab, it is simply there.
    local cardDropped = false
    local function dropCard(overview, rest)
        local width = target.getSize()
        local frames = 40
        for frame = 1, frames do
            local t = frame / frames
            local fall
            if t < 0.7 then
                fall = 1 - (1 - t / 0.7) ^ 3
            else
                fall = 1 + math.sin((t - 0.7) / 0.3 * math.pi) * 0.15
            end
            local y = math.floor(rest - CARD + CARD * fall + 0.5)
            ui.fill(target, 1, rest, width, CARD, ui.theme.background)
            drawCard(overview, y, rest)
            sleep(0.05)
        end
        ui.fill(target, 1, rest, width, CARD, ui.theme.background)
        drawCard(overview, rest)
        cardDropped = true
    end

    -- Moving money between your own accounts -----------------------------------

    local function amountPrompt(title, hint)
        local raw = ui.input(target, title, {
            hint = hint, mode = "number", maxLength = 12,
        })
        if not raw then return nil end
        local amount = tonumber(raw)
        if not amount or amount <= 0 then
            ui.message(target, "error", "Not an amount", "Try again", 1)
            return nil
        end
        return amount
    end

    -- Rows to pick from: { id, name, detail, right, avatar, mark }. Returns
    -- the id, or nil. `empty` is { title, words } for when there are none.
    local function choose(title, hint, options, empty, back)
        local state = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, title, hint, util.formatClock())
            local scene = ui.scene(target)
            if #options == 0 and empty then
                ui.empty(target, 5, height - 2, empty[1], empty[2])
            end
            scene:list({ items = options, top = 5, bottom = height - 2, pitch = 3, gap = 1,
                state = state, draw = function(option, _, y, room)
                    scene:row(option.id and ("pick:" .. option.id), 2, y, room - 2, {
                        title = option.name, detail = option.detail, right = option.right,
                        rightInk = option.rightInk, avatar = option.avatar,
                        mark = option.mark })
                end })
            scene:button("back", 1, height, 8, 1, back or "< Bank",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return nil end
            local id = action and action:match("^pick:(.+)$")
            if id then return id end
        end
    end

    local function pickAccount(title, options)
        local rows = {}
        for index, option in ipairs(options) do
            rows[index] = { id = option.id, name = option.name, detail = money(option.balance),
                mark = option.id == "main" and FOX or ui.theme.muted }
        end
        return choose(title, "Where to?", rows)
    end

    local function moveMoney(overview, fromId, fromName, available)
        local options = {}
        if fromId ~= "main" then
            options[#options + 1] = { id = "main", name = "Main account",
                balance = overview.balance }
        end
        for _, pot in ipairs(overview.pots) do
            if pot.pot_id ~= fromId then
                options[#options + 1] = { id = pot.pot_id, name = pot.name,
                    balance = pot.balance }
            end
        end
        if #options == 0 then
            ui.message(target, "info", "Nowhere to move it",
                "Make another account first", 1.4)
            return false
        end
        local toId = pickAccount("Move from " .. fromName, options)
        if not toId then return false end
        local amount = amountPrompt("How much?",
            money(available) .. " available")
        if not amount then return false end
        local moved, err = request("FOXY_POT_MOVE", {
            from_pot = fromId, to_pot = toId, amount = amount,
        }, true)
        if not moved then
            ui.message(target, "error", "Could not move it", err, 1.6)
            return false
        end
        ui.clear(target)
        ui.header(target, "Moving", fromName, util.formatClock())
        progressPulse(11, money(amount))
        ui.message(target, "success", "Moved " .. money(amount),
            fromName .. " to your other account", 1.2)
        return true
    end

    local function potScreen(overview, pot)
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, pot.name, "Foxy account", util.formatClock())
            ui.box(target, 2, 5, width - 2, 5, ui.theme.panel)
            ui.text(target, 4, 5, "On this account", ui.theme.muted, ui.theme.panel)
            ui.big(target, 4, 7, ui.amount(pot.balance, currency), INK)
            local scene = ui.scene(target)
            scene:button("move", 2, 12, width - 2, 2, "Move money",
                { background = FOX, foreground = colors.black })
            scene:button("close", 2, height - 2, width - 2, 1, "Close this account",
                { background = ui.theme.background, foreground = ui.theme.danger })
            scene:button("back", 1, height, 8, 1, "< Bank",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            if action == "move" then
                if moveMoney(overview, pot.pot_id, pot.name, pot.balance) then
                    return
                end
            elseif action == "close" then
                if ui.confirm(target, "Close account",
                    money(pot.balance) .. " goes back to Main.",
                    "Close", "Keep") then
                    request("FOXY_POT_CLOSE", { pot_id = pot.pot_id }, true)
                    return
                end
            end
        end
    end

    -- Foxy Cash ---------------------------------------------------------------

    local function foxyCash(overview)
        local friends = request("FRIEND_OVERVIEW", {}, true)
        local list = friends and friends.friends or {}
        local options = {}
        for _, friend in ipairs(list) do
            options[#options + 1] = { id = friend.account_id, name = friend.name,
                avatar = friend.name, detail = "There in a second" }
        end
        local chosen = choose("Foxy Cash", "Send to a friend", options, { "Friends only",
            "Foxy Cash only reaches your friends. Add somebody in Friends first." })
        if not chosen then return end
        local amount = amountPrompt("Send how much?", "No daily limit")
        if not amount then return end
        local quote, quoteError = request("FOXY_CASH_QUOTE",
            { account_id = chosen, amount = amount }, true)
        if not quote then
            ui.message(target, "error", "Cannot send that", quoteError, 1.8)
            return
        end
        local scene = ui.callout(target, { big = ui.amount(quote.amount, currency), color = FOX,
            kicker = "Foxy Cash to", title = quote.recipient, body = quote.fee > 0
                and ("You pay " .. money(quote.total) .. ". " .. money(quote.fee) .. " is the fee, "
                    .. math.floor(quote.fee_rate * 100) .. "%.") or "No fee.",
            yes = { "send", "Send now" }, no = { "back", "Not now" } })
        if scene:wait() ~= "send" then return end
        local pin = ui.pin(target, "Confirm Foxy Cash", true)
        if not pin then return end
        local sent, sendError = request("FOXY_CASH_SEND",
            { account_id = chosen, amount = amount, pin = pin }, true)
        if not sent then
            ui.message(target, "error", "Not sent", sendError, 1.8)
            return
        end
        -- The money "flies" across before the receipt lands.
        local width = target.getSize()
        ui.clear(target)
        ui.header(target, "Foxy Cash", quote.recipient, util.formatClock())
        for step = 1, width - 4 do
            ui.fill(target, 2, 10, width - 2, 1, ui.theme.background)
            ui.text(target, 1 + step, 10, "$", FOX, ui.theme.background)
            sleep(0.015)
        end
        ui.message(target, "success", "Sent " .. money(sent.amount),
            quote.recipient .. " has it now", 1.4)
    end

    -- The bank ----------------------------------------------------------------

    -- The bank itself -------------------------------------------------------
    -- Until 9.4 all of this was a Bank tab built into the PUMPE, beside Foxy
    -- rather than inside it, so your money lived in two places on the same
    -- phone. It lives here now: one account, one app.

    -- Screens inside the bank go back to the bank, not to the Home Screen.
    local function bankFooter(scene, page, pages)
        local width, height = scene.width, scene.height
        scene:button("back", 1, height, 8, 1, "< Bank",
            { background = ui.theme.background })
        if pages and pages > 1 then
            scene:button("prev", width - 15, height, 4, 1, "<",
                { background = ui.theme.panel, disabled = page <= 1 })
            ui.text(scene.target, width - 10, height,
                page .. "/" .. pages, ui.theme.muted)
            scene:button("next", width - 4, height, 4, 1, ">",
                { background = ui.theme.panel, disabled = page >= pages })
        end
    end

    local function heldReleaseText(hold)
        if hold.status ~= "holding" then return "Released" end
        return "Day " .. tostring(hold.release_day or "?")
            .. " " .. tostring(hold.release_time or "")
    end

    local accountIdScreen

    -- Cashing out at a kiosk ----------------------------------------------
    -- The one code a Foxy account still uses. A withdrawal is a kiosk
    -- handing you money, which is the opposite of paying, so it survived
    -- 9.4 where Code Pay did not. Paying a kiosk is Foxy Pay: stand in
    -- front of it and it finds you.
    local function withdrawScreen()
        while running() do
            local code = ui.input(target, "Cash out", {
                hint = "Withdrawal code from the kiosk",
                mode = "code", maxLength = 8,
            })
            if not code then return end
            local preview, previewError =
                request("PAY_CODE_PREVIEW", { code = code })
            if not preview then
                ui.message(target, "error", "Bad code", previewError, 2.2)
            elseif preview.kind ~= "withdrawal" then
                ui.message(target, "warning", "That is a payment",
                    "Stand at the kiosk and pay with Foxy Pay instead", 2.6)
            else
                local scene = ui.callout(target, { big = ui.amount(preview.amount, currency),
                    color = ui.theme.success, kicker = "You get this from",
                    title = preview.merchant, body = preview.description or "Kiosk withdrawal",
                    yes = { "take", "Take " .. money(preview.amount) },
                    no = { "back", "Not now" } })
                local action = scene:wait({ tickRate = 5 })
                if action == "back" or action == "__terminate" then return end
                if action == "take" then
                    local pin
                    if preview.pin_required then
                        pin = ui.pin(target, "Confirm", true)
                        if not pin then return end
                    end
                    local took, takeError = request("PAY_CODE_CONFIRM",
                        { code = code, pin = pin })
                    if took then
                        api.refresh()
                        ui.message(target, "success", "Received",
                            money(preview.amount) .. " from "
                                .. preview.merchant, 1.8)
                        return
                    end
                    ui.message(target, "error", "Not taken", takeError, 2.4)
                end
            end
        end
    end

    local function historyScreen()
        local result = request("HISTORY")
        if not result then return end
        -- FoxyOS 19: a list, where it was one payment a page. Tap one for all
        -- of what it says.
        local items, state = result.transactions, { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Activity", #items .. (#items == 1 and " payment" or " payments"),
                util.formatClock())
            local scene = ui.scene(target)
            if #items == 0 then
                ui.empty(target, 5, height - 2, "Nothing yet", "What comes in and goes out shows"
                    .. " up here.")
            end
            scene:list({ items = items, top = 5, bottom = height - 2, pitch = 3, gap = 1,
                state = state, draw = function(tx, index, y, room)
                    local into = tx.amount >= 0
                    scene:row("tx:" .. index, 2, y, room - 2, { title = (into and "+" or "-")
                            .. money(math.abs(tx.amount)), ink = into and ui.theme.success or nil,
                        right = "Day " .. tostring(tx.day), rightInk = ui.theme.muted,
                        detail = tostring(tx.description or ""), mark = into and ui.theme.success
                            or ui.theme.muted })
                end })
            bankFooter(scene)
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            local tx = items[tonumber((action or ""):match("^tx:(%d+)$")) or 0]
            if tx then
                ui.callout(target, { big = (tx.amount >= 0 and "+" or "-")
                        .. ui.amount(math.abs(tx.amount), currency),
                    color = tx.amount >= 0 and ui.theme.success or ui.theme.panel,
                    kicker = "Day " .. tostring(tx.day) .. ", " .. tostring(tx.time),
                    title = "", body = tostring(tx.description or ""),
                    no = { "back", "Back" } }):wait()
            end
        end
    end

    local function betHoldingScreen(holds)
        local pending = {}
        for _, hold in ipairs(holds or {}) do
            if hold.status == "holding" then
                pending[#pending + 1] = { name = money(hold.amount), mark = colors.purple,
                    detail = "Yours " .. string.lower(heldReleaseText(hold)),
                    right = ui.truncate(hold.game_name or "CCG", 10) }
            end
        end
        choose("Holding", "Wins wait here for a day", pending, { "Nothing is waiting",
            "What you win on a CCG is held for one day, then it is yours." }, "< Wallet")
    end

    local function betActivityScreen(items)
        local rows = {}
        for index, item in ipairs(items or {}) do
            local into = (item.amount or 0) >= 0
            rows[index] = { name = (into and "+" or "-") .. money(math.abs(item.amount or 0)),
                detail = tostring(item.description or ""), right = "Day " .. tostring(item.day or "?"),
                rightInk = ui.theme.muted, mark = into and ui.theme.success or ui.theme.muted }
        end
        choose("Bet activity", #rows .. " so far", rows, { "Nothing yet",
            "What you bet and win on a CCG shows up here." }, "< Wallet")
    end

    local function betWalletMove(action, available)
        local adding = action == "BET_WALLET_DEPOSIT"
        local amountText = ui.input(target,
            adding and "Add to Bet Wallet" or "Send to Foxy Account", {
                hint = "Available " .. money(available),
                mode = "number",
                maxLength = 12,
            })
        if not amountText then return nil end
        local amount = tonumber(amountText)
        if not amount or amount <= 0 then
            ui.message(target, "error", "Invalid Amount", "Enter a number above zero")
            return nil
        end
        local pin = ui.pin(target, "Confirm with PIN", true)
        if not pin then return nil end
        local result, err = request(action, { amount = amount, pin = pin }, true)
        if result then
            api.refresh()
            ui.message(target, "success",
                adding and "Money added" or "Money transferred",
                money(amount), 0.9)
            return result.wallet
        end
        ui.message(target, "error", "Transfer failed", err, 1.1)
        return nil
    end

    local function betWalletScreen()
        local result = request("BET_WALLET_SUMMARY")
        if not result then return end
        local wallet = result.wallet
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Bet Wallet", "CCG game balance", util.formatClock())
            ui.box(target, 2, 5, width - 2, 5, colors.purple)
            ui.text(target, 4, 5, "To play with", colors.white, colors.purple)
            ui.big(target, 4, 7, ui.amount(wallet.available, currency), INK)
            local scene = ui.scene(target)
            local half = math.floor((width - 3) / 2)
            scene:button("add", 2, 11, half, 2, "Add",
                { background = ui.theme.success, foreground = colors.black })
            scene:button("withdraw", 3 + half, 11, width - 3 - half, 2, "Take out",
                { background = ui.theme.panel })
            scene:row("holding", 2, 14, width - 2, { title = "Holding for a day",
                right = money(wallet.held), detail = (wallet.hold_count or 0) == 0
                    and "Nothing is waiting" or (wallet.hold_count .. " waiting"),
                mark = ui.theme.warning })
            scene:row("activity", 2, 17, width - 2, { title = "Activity", right = "\16",
                detail = "What you bet and won", mark = ui.theme.muted })
            scene:button("back", 1, height, 8, 1, "< Bank",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 1 })
            if action == "add" then
                wallet = betWalletMove("BET_WALLET_DEPOSIT",
                    api.account().balance)
                    or wallet
            elseif action == "withdraw" then
                wallet = betWalletMove("BET_WALLET_WITHDRAW", wallet.available)
                    or wallet
            elseif action == "holding" then
                betHoldingScreen(wallet.holds)
            elseif action == "activity" then
                betActivityScreen(wallet.activity)
            elseif action == "__tick" then
                local refreshed = request("BET_WALLET_SUMMARY", {}, true)
                if refreshed then wallet = refreshed.wallet end
            elseif action == "back" or action == "__terminate" then
                return
            end
        end
    end

    local function bankTransferScreen(identity)
        local typed = ui.input(target, "Their Account ID", {
            hint = "16 digits from the other bank",
            mode = "number", maxLength = 19, allowSpace = true,
        })
        if not typed then return false end
        local quote, err = request("BANK_TRANSFER_QUOTE",
            { bank_account_id = typed }, true)
        if not quote then
            ui.message(target, "error", "Cannot send there", err, 2)
            return false
        end

        -- Everything moves, and this account closes behind it. Said plainly,
        -- before the PIN rather than after.
        local scene = ui.callout(target, { big = ui.amount(quote.amount, currency),
            color = ui.theme.warning, kicker = "Move your money to", title = quote.name .. " at "
                .. quote.bank_name, body = "All of it goes, and your bank here closes until you"
                .. " transfer money back.", yes = { "go", "Move it all", ui.theme.danger },
            no = { "no", "Keep it here" } })
        if scene:wait({ tickRate = 5 }) ~= "go" then return false end

        local pin = ui.pin(target, "Confirm with PIN", true)
        if not pin then return false end
        local moved, moveError, code = request("BANK_TRANSFER_CONFIRM", {
            bank_account_id = quote.bank_account_id, pin = pin,
        }, true)
        if not moved then
            ui.message(target, code == "TRANSFER_PENDING" and "warning" or "error",
                code == "TRANSFER_PENDING" and "Held safely" or "Not moved",
                moveError, 2.4)
            return false
        end
        ui.message(target, "success", "Moved to " .. moved.bank_name,
            money(moved.moved) .. " transferred", 2)
        api.refresh()
        return true
    end

    accountIdScreen = function()
        while running() do
            local width, height = target.getSize()
            local identity = request("BANK_IDENTITY", {}, true)
            if not identity then return end
            ui.clear(target)
            ui.header(target, "Account ID", identity.bank_name,
                util.formatClock())
            -- Two halves, so all sixteen digits are readable at a glance.
            ui.box(target, 2, 5, width - 2, 7, ui.theme.panel)
            ui.big(target, 4, 6, identity.formatted:sub(1, 9), INK)
            ui.big(target, 4, 9, identity.formatted:sub(11), INK)
            local scene = ui.scene(target)
            if identity.bank_closed then
                ui.wrappedText(target, 2, 13, "Your money is at "
                    .. tostring(identity.moved_to_name or "another bank")
                    .. ". Transfer it back from there.", width - 2, 3,
                    ui.theme.warning)
            else
                ui.wrappedText(target, 2, 13, "Give it to another bank to have"
                    .. " money sent here.", width - 2, 3, ui.theme.muted)
                scene:button("move", 2, height - 3, width - 2, 2, "Move to another bank",
                    { background = ui.theme.panel })
            end
            scene:button("back", 1, height, 8, 1, "< Back",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            if action == "move" then
                if bankTransferScreen(identity) then return end
            end
        end
    end

    -- Fast Bank Transfer -------------------------------------------------------
    -- Foxy cannot reach into another bank and take money out; the bank
    -- holding it is the only one that can let it go. So this opens that
    -- bank, with this account's own ID as the destination, and waits to be
    -- told what arrived.
    local function bringMoneyIn(preferredName)
        if type(api.banks) ~= "function" or type(api.handoff) ~= "function" then
            ui.message(target, "info", "Not on this Pocket",
                "This phone is on an older release", 1.8)
            return false
        end
        local identity = request("BANK_IDENTITY", {}, true)
        if not identity then return false end
        local banks = {}
        for _, bank in ipairs(api.banks() or {}) do
            if bank.id ~= "FOXY" then banks[#banks + 1] = bank end
        end
        -- Coming home from a named bank: go straight there rather than
        -- asking which of them it was.
        if preferredName then
            for _, bank in ipairs(banks) do
                if bank.name == preferredName then banks = { bank } break end
            end
        end
        if #banks == 0 then
            ui.message(target, "info", "No other bank here",
                preferredName and ("Install " .. preferredName .. " first")
                    or "Nothing else holds money for you", 2.2)
            return false
        end

        local choice = banks[1]
        if #banks > 1 then
            local rows = {}
            for index, bank in ipairs(banks) do
                rows[index] = { id = tostring(index), name = bank.name, avatar = bank.name,
                    detail = "Move everything here" }
            end
            choice = banks[tonumber(choose("Bring it home", "From which bank?", rows)) or 0]
            if not choice then return false end
        end

        local moved, err = api.handoff({
            bank = choice.id,
            account_id = identity.bank_account_id,
            bank_name = identity.bank_name or "Foxy",
        })
        if not moved then
            ui.message(target, "warning", "Nothing moved",
                err or "That bank would not release it", 2.2)
            return false
        end
        api.refresh()
        ui.message(target, "success", "Back at Foxy",
            money(moved.moved) .. " arrived", 2)
        return true
    end

    local function bankScreen()
        local state = { offset = 0 }
        while running() do
            -- An account whose money has moved to another bank keeps its
            -- Foxy identity and its friends, but there is nothing here to
            -- show. Say where it went, and offer the way back.
            local here = api.account()
            if here.bank_closed then
                local width, height = target.getSize()
                ui.clear(target)
                ui.header(target, "Foxy Bank", "Closed", util.formatClock())
                ui.empty(target, 5, height - 7, "Your money is at "
                    .. tostring(here.moved_to_name or "another bank"), "Transfer it back to use"
                    .. " this account again.")
                local closed = ui.scene(target)
                closed:button("bringback", 2, height - 7, width - 2, 2,
                    "Bring it back here",
                    { background = FOX, foreground = colors.black })
                closed:button("id", 2, height - 4, width - 2, 2,
                    "Show my Account ID", { background = ui.theme.panel })
                ui.tabBar(closed, target, TABS, "bank", FOX)
                local closedAction = closed:wait({ tickRate = 5 })
                if closedAction == "bringback" then
                    bringMoneyIn(here.moved_to_name)
                elseif closedAction == "id" then accountIdScreen()
                elseif closedAction == "home" or closedAction == "__terminate"
                    or (closedAction or ""):match("^tab:") then
                    return closedAction
                end
            else
            local overview = request("FOXY_OVERVIEW", {}, true)
            if not overview then return end
            local width = target.getSize()
            ui.clear(target)
            ui.header(target, "Foxy Bank", overview.saved > 0 and (money(overview.saved)
                .. " saved") or overview.name, util.formatClock())
            if cardDropped then drawCard(overview, 5) end

            -- What is done most, right under the card; the rest in a list.
            local scene = ui.scene(target)
            local y = 6 + CARD
            local each = math.floor((width - 14) / 2)
            scene:button("cash", 2, y, each, 1, "Send",
                { background = FOX, foreground = colors.black })
            scene:button("main", 3 + each, y, each, 1, "Move", { background = ui.theme.panel })
            scene:button("cashout", 4 + each * 2, y, width - 4 - each * 2, 1, "Cash out",
                { background = ui.theme.panel })
            local rows = {}
            -- A tax demand is not a menu item you can ignore: it comes
            -- first, and while one is open the account cannot spend.
            local demand = request("TAX_DEMAND_STATUS", {}, true)
            demand = demand and demand.demand or nil
            if demand then
                rows[#rows + 1] = { "demand", "Tax demand", money(demand.amount),
                    ui.theme.warning }
            end
            for _, pot in ipairs(overview.pots) do
                rows[#rows + 1] = { "pot:" .. pot.pot_id, pot.name, money(pot.balance), FOX }
            end
            rows[#rows + 1] = { "activity", "Activity", "\16", ui.theme.success }
            rows[#rows + 1] = { "wallet", "Bet Wallet", "\16", colors.purple }
            rows[#rows + 1] = { "new", "New account", "+", ui.theme.muted }
            rows[#rows + 1] = { "bringin", "Bring money in", "\16", ui.theme.muted }
            rows[#rows + 1] = { "id", "Account ID", "\16", ui.theme.muted }
            scene:list({ items = rows, top = y + 2, bottom = ui.contentBottom(target), pitch = 1,
                state = state, draw = function(row, _, at, room)
                    ui.text(target, 2, at, "\149", row[4])
                    ui.text(target, 4, at, ui.truncate(row[2], room - 5 - #row[3]), INK)
                    ui.text(target, room - #row[3], at, row[3], row[1] == "demand"
                        and ui.theme.warning or ui.theme.muted)
                    scene:hotspot(row[1], 2, at, room - 2, 1)
                end })
            ui.tabBar(scene, target, TABS, "bank", FOX)
            -- The rest of the page is already there when the card comes down.
            if not cardDropped then dropCard(overview, 5) end
            local action = scene:wait({ tickRate = 5 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            elseif action == "cash" then foxyCash(overview)
            elseif action == "demand" then
                -- FoxyOS 12: tax demands are MyID's, with the rest of what
                -- the government asks of you.
                ui.message(target, "warning", "Pay it in MyID",
                    "Tax demands are in MyID on your Pocket now. Until it is"
                        .. " paid, this account cannot spend.", 3)
            elseif action == "wallet" then betWalletScreen()
            elseif action == "activity" then historyScreen()
            elseif action == "cashout" then withdrawScreen()
            elseif action == "bringin" then bringMoneyIn()
            elseif action == "id" then accountIdScreen()
            elseif action == "main" then
                moveMoney(overview, "main", "Main account", overview.balance)
            elseif action == "new" then
                local name = ui.input(target, "New account", {
                    hint = "Savings, Rent, Holiday...",
                    maxLength = 18, allowSpace = true, minLength = 2,
                })
                if name then
                    local made, err = request("FOXY_POT_CREATE",
                        { name = name }, true)
                    if made then
                        ui.message(target, "success", "Account opened",
                            name, 1.1)
                    else
                        ui.message(target, "error", "Not opened", err, 1.6)
                    end
                end
            else
                local potId = action and action:match("^pot:(.+)$")
                for _, pot in ipairs(overview.pots) do
                    if pot.pot_id == potId then
                        potScreen(overview, pot)
                        break
                    end
                end
            end
            end
        end
    end

    -- Foxy Security, 11.1 ---------------------------------------------------------
    -- A parcel waiting at a pickup point opens to its code -- and since 11.1
    -- only once the buyer says, here and with their PIN, that it is them at
    -- the counter. The question also pops up on the PUMPE the moment it is
    -- asked; this tab is where it waits if that was missed, and where a
    -- parcel can be confirmed ahead of time.

    local function confirmWithPin(parcel, ahead)
        local pin = ui.pin(target, "Your PIN", true)
        if not pin then return end
        local done, err = request("SECURITY_CONFIRM",
            { order_id = parcel.order_id, pin = pin }, true)
        if not done then
            ui.message(target, "error", "Not confirmed", err, 1.8)
        elseif done.answered then
            ui.message(target, "success", "Confirmed",
                "It is coming out now", 1.6)
        else
            ui.message(target, "success", "Pre-confirmed",
                ahead and "For " .. ahead .. " minutes" or "Go and get it", 1.8)
        end
    end

    local function securityAnswer(parcel, minutes)
        local status = parcel.security and parcel.security.status
        local where = tostring(parcel.company_name) .. " at "
            .. tostring(parcel.point_name)
        if status == "asked" then
            if ui.confirm(target, "Is this you?", "Somebody is collecting your "
                .. where .. " right now.", "It's me", "Not me") then
                confirmWithPin(parcel)
            else
                local denied = request("SECURITY_DENY",
                    { order_id = parcel.order_id }, true)
                if denied and denied.code then
                    ui.message(target, "warning", "Kept it in",
                        "Your new code is " .. denied.code, 2.4)
                end
            end
        elseif status == "confirmed" then
            if ui.confirm(target, "Take it back?", "Right now your code opens "
                .. where .. " without asking you.", "Take back", "Keep") then
                request("SECURITY_DENY", { order_id = parcel.order_id }, true)
            end
        elseif ui.confirm(target, "Pre-confirm?", "For " .. minutes
            .. " minutes, whoever types your code at " .. where
            .. " gets it without asking you.", "Confirm", "Back") then
            confirmWithPin(parcel, minutes)
        end
    end

    local function securityScreen()
        local state = { offset = 0 }
        while running() do
            local listed = request("SECURITY_LIST", {}, true)
            local parcels = listed and listed.parcels or {}
            local minutes = math.floor((listed and listed.preconfirm_ms
                or 1800000) / 60000)
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Foxy Security", listed and (#parcels == 0 and "Your parcels"
                or #parcels .. " to pick up") or "Offline", util.formatClock())
            local scene = ui.scene(target)
            if #parcels == 0 then
                ui.empty(target, 5, bottom, listed and "Nothing to pick up" or "Offline",
                    listed and "At a pickup point, whoever types your code is checked with you"
                        .. " here first." or "The Bank is not answering.")
            end
            scene:list({ items = parcels, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(parcel, index, y, room)
                    local status = parcel.security and parcel.security.status
                    local left = parcel.security and math.ceil(
                        (parcel.security.expires_in_ms or 0) / 60000) or 0
                    local color = status == "asked" and ui.theme.warning
                        or status == "confirmed" and ui.theme.success or ui.theme.muted
                    scene:row("parcel:" .. index, 2, y, room - 2, { mark = color,
                        title = tostring(parcel.company_name), right = status == "asked" and "!"
                            or status == "confirmed" and (left .. "m") or "\16", rightInk = color,
                        detail = status == "asked" and "Somebody is there now"
                            or tostring(parcel.point_name) })
                end })
            ui.tabBar(scene, target, TABS, "security", FOX)
            local action = scene:wait({ tickRate = 3 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            local slot = tonumber(action and action:match("^parcel:(%d+)$"))
            if slot and parcels[slot] then
                securityAnswer(parcels[slot], minutes)
            end
        end
    end

    -- Your account ------------------------------------------------------------

    local function accountScreen()
        while running() do
            local account = api.account()
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Your Account", account.name, util.formatClock())
            ui.portrait(target, 2, 5, account.name)
            ui.wrappedText(target, 11, 5, account.name, width - 11, 2, INK)
            ui.text(target, 11, 7, "Personal number", ui.theme.muted)
            ui.text(target, 11, 8, tostring(account.personal_number), FOX)
            local scene = ui.scene(target)
            scene:row("name", 2, 11, width - 2, { title = "Change your name", right = "\16",
                detail = "What everybody sees", mark = FOX })
            scene:row("pin", 2, 14, width - 2, { title = "Change your PIN", right = "\16",
                detail = "Only you know it", mark = ui.theme.danger })
            ui.text(target, 2, 17, "Account " .. tostring(account.account_id), ui.theme.muted)
            ui.tabBar(scene, target, TABS, "account", FOX)
            local action = scene:wait({ tickRate = 5 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "name" then
                local filled = ui.form(target, { title = "Change your name", submit = "Change",
                    fields = { { id = "name", label = "New name", value = account.name,
                            maxLength = 20, minLength = 2 },
                        { id = "pin", label = "Your PIN", kind = "integer", mask = true,
                            maxLength = 4, minLength = 4 } },
                    check = function(values)
                        local ok, err = request("FOXY_SET_ACCOUNT",
                            { name = values.name, pin = values.pin }, true)
                        return not ok and tostring(err or "Not changed") or nil
                    end })
                if filled then
                    api.refresh()
                    ui.message(target, "success", "Name changed", filled.name, 1.2)
                end
            elseif action == "pin" then
                local digits = { kind = "integer", mask = true, maxLength = 4, minLength = 4 }
                local function field(id, label)
                    local made = { id = id, label = label }
                    for key, value in pairs(digits) do made[key] = value end
                    return made
                end
                local filled = ui.form(target, { title = "Change your PIN", submit = "Change",
                    fields = { field("pin", "Now"), field("fresh", "New PIN"),
                        field("again", "New PIN again") },
                    check = function(values)
                        if values.again ~= values.fresh then
                            return "The two do not match", "again"
                        end
                        local ok, err = request("FOXY_SET_ACCOUNT",
                            { pin = values.pin, new_pin = values.fresh }, true)
                        return not ok and tostring(err or "Not changed") or nil, "pin"
                    end })
                if filled then
                    ui.message(target, "success", "PIN changed", "Use it from now on", 1.4)
                end
            end
        end
    end

    -- Home --------------------------------------------------------------------

    -- Opened by name from search or a QuickAction: go straight to the thing
    -- that was asked for, and close when it is done. Nobody who searched for
    -- "Foxy Cash" wanted two taps of Foxy's front door first.
    local wanted = type(api.action) == "function" and api.action() or nil
    -- A tab is a place, not an errand: it opens with the tabs working,
    -- where 11.x closed Foxy the moment another tab was tapped.
    local startTab = (wanted == "bank" or wanted == "security"
        or wanted == "account") and wanted or nil
    if wanted and not startTab then
        local jump = {
            cash = function()
                local overview = request("FOXY_OVERVIEW", {}, true)
                if overview then foxyCash(overview) end
            end,
            wallet = betWalletScreen,
            activity = historyScreen,
            id = accountIdScreen,
        }
        if jump[wanted] then
            jump[wanted]()
            return
        end
    end

    -- 11.0: Bank and Account along the bottom, the way every app is laid
    -- out now. Foxy opens on the bank, which is what it is opened for.
    local tab = startTab or "bank"
    while running() do
        local switched
        if tab == "account" then
            switched = accountScreen()
        elseif tab == "security" then
            switched = securityScreen()
        else
            switched = bankScreen()
        end
        local nextTab = type(switched) == "string"
            and switched:match("^tab:(.+)$")
        if not nextTab then return end
        tab = nextTab
    end
end
