-- PUMPE APP: Shop
-- PUMPE APP ICON: eeeeeeee/ee0ee0ee/e000000e/e000000e/e000000e/eeeeeeee
-- PUMPE APP ACTION: delivery | My deliveries | Where my orders are
-- PUMPE APP ACTION: stores | Browse stores | Order something home
--
-- Ordering from a store without walking to it. New in 10.2.
--
-- A store is a company that opened one from its Service Kiosk, in its own
-- colours. A basket goes to the buyer's door -- wherever they give the
-- coordinates of -- or to one of the store's pickup points, where the code
-- this app shows opens the locker.
--
-- Places are kept on this phone and nowhere else. Where somebody lives is
-- theirs to keep: the Bank sees an address once, on the order it belongs
-- to.
--
-- Paying is Foxy with the Foxy PIN, or any other bank by its Account ID and
-- that bank's own PIN. The Account ID is remembered for next time; the PIN
-- never is.
--
-- The Delivery page is live. It asks again every few seconds while it is
-- open, and every step the store takes arrives as a notification as well.

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local colors, money = api.colors, api.money

    local SHOP = colors.orange
    local currency = api.currency or "$"
    -- The store colours dark enough for white writing; the rest take black.
    local DARK = { red = true, green = true, blue = true, purple = true,
        brown = true, gray = true }
    local MAX_PLACES = 6
    -- One way back, in one look, for every page here.
    local function backButton(scene)
        scene:button("back", 1, scene.height, 8, 1, "< Back", { background = ui.theme.background })
    end
    local WORDS = {
        open = "On its way", done = "Delivered", collected = "Collected",
        cancelled = "Cancelled",
    }
    local RETURN_WORDS = {
        requested = "Return asked for", refunded = "Return refunded",
        declined = "Return declined",
    }

    local saved = type(api.load) == "function" and api.load() or {}
    saved.places = type(saved.places) == "table" and saved.places or {}

    local function running() return api.running() end
    local function ask(action, payload, silent)
        return api.request(action, payload or {}, silent)
    end
    local function keep()
        if type(api.save) == "function" then api.save(saved) end
    end

    -- A store's colour, and the colour that reads on it.
    local function paint(colorName)
        local background = colors[tostring(colorName or "")] or SHOP
        return background, DARK[colorName] and colors.white or colors.black
    end

    -- In-game hours, said the way a person would: "1h 40m", "4d 3h".
    local function span(hours)
        local minutes = math.max(0, math.floor((tonumber(hours) or 0) * 60))
        if minutes >= 1440 then
            return math.floor(minutes / 1440) .. "d "
                .. math.floor((minutes % 1440) / 60) .. "h"
        elseif minutes >= 60 then
            return math.floor(minutes / 60) .. "h " .. (minutes % 60) .. "m"
        end
        return minutes .. "m"
    end

    -- What a store promises. Short enough for a pocket screen's line, or in
    -- full where it can wrap.
    local function terms(store, full)
        local days, hours = tostring(store.return_days or 5),
            tostring(store.confirm_hours or 2)
        if full then
            return "Returns within " .. days .. " days of arriving"
                .. (store.cancel and ("; cancel within " .. hours .. "h")
                    or "; no cancelling")
        end
        return store.cancel and ("Returns " .. days .. "d, cancel " .. hours .. "h")
            or ("Returns within " .. days .. " days")
    end

    -- 12.0: what a store has on, in a few words, or nil.
    local function offers(store)
        local parts = {}
        if (tonumber(store.sale) or 0) > 0 then
            parts[#parts + 1] = store.sale .. "% off all"
        end
        if store.free_shipping and store.home then
            parts[#parts + 1] = (tonumber(store.free_over) or 0) > 0
                and ("free delivery " .. money(store.free_over) .. "+")
                or "free delivery"
        end
        if #parts == 0 then return nil end
        local text = table.concat(parts, ", ")
        return string.upper(text:sub(1, 1)) .. text:sub(2)
    end

    local function where(delivery)
        delivery = delivery or {}
        local spot = delivery.x and (delivery.x .. " " .. delivery.y .. " "
            .. delivery.z) or "no coordinates"
        if delivery.kind == "pickup" then
            return tostring(delivery.point_name or "Pickup point"), spot
        end
        return tostring(delivery.label or "Home"), spot
    end

    -- One list screen for every choice: a store, a place, a way to pay.
    -- Each option is { label, detail, color, id, right }.
    local function choose(title, subtitle, options, tabs)
        local state = tabs and tabs.state or { offset = 0 }
        while running() do
            local _, height = target.getSize()
            local bottom = tabs and ui.contentBottom(target) or height - 2
            ui.clear(target)
            ui.header(target, title, subtitle, util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = options, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(option, index, y, room)
                    scene:row("pick:" .. index, 2, y, room - 2, { title = option.label,
                        detail = option.detail, right = option.right or "\16",
                        rightInk = option.rightInk or ui.theme.muted,
                        avatar = option.avatar, color = option.color,
                        mark = not option.avatar and (option.color or ui.theme.muted) or nil })
                end })
            if #options == 0 then
                local empty = tabs and tabs.empty or { "Nothing here yet" }
                ui.empty(target, 5, bottom, empty[1], empty[2])
            end
            if tabs then
                if tabs.action then scene:action(tabs.action[1], tabs.action[2],
                    { background = SHOP, foreground = colors.black }) end
                tabs.draw(scene)
            else
                backButton(scene)
            end
            local action = scene:wait(tabs and tabs.tick
                and { tickRate = tabs.tick } or nil)
            if action == "back" or action == "__terminate" then return nil end
            if action == "__tick" or action == "home" or (action and action:match("^tab:")) then
                return action
            elseif tabs and tabs.action and action == tabs.action[1] then
                return { id = action }
            end
            local index = tonumber(action and action:match("^pick:(%d+)$"))
            if index and options[index] then return options[index] end
        end
        return nil
    end

    -- Places -----------------------------------------------------------------------

    -- FoxyOS 19: where, on one page -- filled in from GPS when the anchors
    -- reach, typed when not -- and a name to keep it under. Nil when the
    -- buyer backed out.
    local function findPlace(naming)
        local fix = type(api.position) == "function" and api.position() or nil
        local full = #saved.places >= MAX_PLACES
        local function whole(axis)
            return fix and tostring(math.floor(fix[axis])) or nil
        end
        local fields = {
            { id = "x", label = "X", kind = "integer", maxLength = 8, value = whole("x") },
            { id = "y", label = "Y", kind = "integer", maxLength = 8, value = whole("y") or "64" },
            { id = "z", label = "Z", kind = "integer", maxLength = 8, value = whole("z") },
        }
        if not full then
            fields[4] = { id = "label", label = "Keep it as", placeholder = "Home, Farm, Shop",
                maxLength = 12, optional = not naming,
                value = #saved.places == 0 and "Home" or nil }
        end
        local filled = ui.form(target, { title = "A place", submit = naming and "Keep" or "Use it",
            hint = fix and "Filled in from GPS" or "The numbers on F3", fields = fields,
            check = function(values)
                for _, axis in ipairs({ "x", "y", "z" }) do
                    if not tonumber(values[axis]) then return "A whole number", axis end
                end
            end })
        if not filled then return nil end
        local spot = { x = math.floor(tonumber(filled.x)), y = math.floor(tonumber(filled.y)),
            z = math.floor(tonumber(filled.z)) }
        if filled.label and filled.label ~= "" then
            spot.label = filled.label
            table.insert(saved.places, spot)
            keep()
        end
        return spot
    end

    -- Delivery ---------------------------------------------------------------------

    local function sorted(orders)
        table.sort(orders, function(a, b)
            if (a.status == "open") ~= (b.status == "open") then
                return a.status == "open"
            end
            return tostring(a.order_id) > tostring(b.order_id)
        end)
        return orders
    end

    -- One order, live. The store moves it along and this page follows.
    local function orderPage(orderId)
        local state = { offset = 0 }
        while running() do
            local width, height = target.getSize()
            local got = ask("SHOP_ORDER", { order_id = orderId }, true)
            local order = got and got.order
            ui.clear(target)
            local scene = ui.scene(target)
            if not order then
                ui.header(target, "Order", orderId, util.formatClock())
                ui.empty(target, 5, height - 2, "Offline", "The Bank is not answering. Trying"
                    .. " again by itself.")
            else
                local background, foreground = paint(order.color)
                ui.header(target, order.company_name,
                    "Order " .. order.order_id, util.formatClock())
                -- The stage, in the store's colours.
                ui.box(target, 2, 5, width - 2, 2, background)
                ui.text(target, 4, 5, ui.truncate(WORDS[order.status]
                    or order.status, width - 6), foreground, background)
                ui.text(target, 4, 6, ui.truncate(order.stage or "",
                    width - 6), foreground, background)
                local top = 8
                local place, spot = where(order.delivery)
                if order.delivery.kind == "pickup" and order.status == "open" then
                    local code = tostring(order.code or "------")
                    ui.big(target, 2, top, code, ui.theme.accent)
                    -- 11.1: at the counter, the code asks Foxy first.
                    local check = order.security and order.security.status
                    local word = check == "asked" and "Check Foxy" or check == "confirmed"
                        and "Confirmed" or order.stocked and "Ready" or "Not yet"
                    ui.text(target, width - #word, top, word, check == "asked"
                        and ui.theme.warning or order.stocked and ui.theme.success
                        or ui.theme.muted)
                    ui.text(target, width - 11, top + 1, "Pickup code", ui.theme.muted)
                    top = top + 3
                end
                -- Everything else, in one list to scroll.
                local rows = { { place, spot, ui.theme.ink } }
                for _, line in ipairs(order.lines or {}) do
                    rows[#rows + 1] = { line.quantity .. "x " .. line.name, nil, ui.theme.ink }
                end
                rows[#rows + 1] = { "Paid " .. money(order.total), tostring(order.paid_with or ""),
                    ui.theme.ink }
                if (tonumber(order.discount) or 0) > 0 then
                    rows[#rows + 1] = { "Saved " .. money(order.discount), order.promo,
                        ui.theme.success }
                end
                if order.note then rows[#rows + 1] = { order.note, nil, ui.theme.accent } end
                rows[#rows + 1] = { "", nil }
                local history = order.history or {}
                for index = #history, 1, -1 do
                    local step = history[index]
                    rows[#rows + 1] = { "\7 " .. tostring(step.label), tostring(step.time),
                        index == #history and ui.theme.ink or ui.theme.muted }
                end
                scene:list({ items = rows, top = top, bottom = height - 3, pitch = 1,
                    state = state, draw = function(row, _, y, room)
                        local right = ui.truncate(row[2] or "", 12)
                        ui.text(target, 2, y, ui.truncate(row[1], room - 3 - #right), row[3])
                        ui.text(target, room - #right, y, right, ui.theme.muted)
                    end })
            end
            local request = order and order.return_request
            if order and order.cancellable then
                scene:button("cancel", 2, height - 1, width - 2, 1,
                    ui.truncate("Cancel it, for " .. span(order.confirms_in)
                        .. " more", width - 4), { background = ui.theme.background,
                            foreground = ui.theme.danger })
            elseif order and order.returnable then
                scene:button("return", 2, height - 1, width - 2, 1,
                    ui.truncate("Send it back, for " .. span(order.returns_left),
                        width - 4), { background = ui.theme.background,
                            foreground = ui.theme.muted })
            elseif request then
                ui.text(target, 2, height - 1, ui.truncate((RETURN_WORDS[
                    request.status] or "Return") .. (request.answer
                    and (": " .. request.answer) or ""), width - 2),
                    request.status == "declined" and ui.theme.warning
                        or ui.theme.accent)
            end
            backButton(scene)
            local action = scene:wait({ tickRate = 4 })
            if action == "back" or action == "__terminate" then return end
            if action == "cancel" and order and ui.confirm(target,
                "Cancel this order?", money(order.total)
                    .. " comes back to you, and the store is told.",
                "Cancel", "Keep") then
                local done, err = ask("SHOP_CANCEL", { order_id = orderId },
                    true)
                if done then
                    ui.message(target, "success", "Cancelled", money(
                        done.refunded) .. " back to " .. tostring(done.to), 2)
                else
                    ui.message(target, "error", "Not cancelled", err, 2)
                end
            elseif action == "return" and order then
                local reason = ui.input(target, "Why send it back?", {
                    hint = "The store sees this", maxLength = 40,
                    allowSpace = true, minLength = 2 })
                if reason then
                    local asked, err = ask("SHOP_RETURN",
                        { order_id = orderId, reason = reason }, true)
                    if asked then
                        ui.message(target, "success", "Return asked for",
                            "You are refunded once the store has it back", 2.4)
                    else
                        ui.message(target, "error", "Not asked", err, 2)
                    end
                end
            end
        end
    end

    local function deliveryPage(tabs)
        while running() do
            local listed = ask("SHOP_ORDERS", {}, true)
            local options, open = {}, 0
            for _, order in ipairs(sorted(listed and listed.orders or {})) do
                if order.status == "open" then open = open + 1 end
                local background = paint(order.color)
                if order.status ~= "open" then background = ui.theme.panel end
                local request = order.return_request
                options[#options + 1] = { id = order.order_id,
                    label = tostring(order.company_name),
                    detail = request and (RETURN_WORDS[request.status]
                        or "Return") or tostring(order.stage),
                    avatar = tostring(order.company_name), color = background,
                    right = order.status == "open" and "\7" or "\16",
                    rightInk = order.status == "open" and ui.theme.success or nil }
            end
            tabs.empty = listed and { "Nothing ordered yet", "Find something in Stores." }
                or { "Offline", "The Bank is not answering." }
            tabs.tick = 5
            local picked = choose("Delivery", listed and (open
                .. " on the way") or "Offline", options, tabs)
            tabs.tick = nil
            if type(picked) == "table" then
                orderPage(picked.id)
            elseif picked ~= "__tick" then
                return picked
            end
        end
    end

    -- Checkout ---------------------------------------------------------------------

    local function chooseDelivery(store, points)
        local options = {}
        if store.home then
            for _, place in ipairs(saved.places) do
                options[#options + 1] = { kind = "home", place = place,
                    label = place.label or "Home",
                    detail = place.x .. " " .. place.y .. " " .. place.z,
                    color = colors.lime }
            end
            options[#options + 1] = { kind = "new",
                label = #saved.places > 0 and "Somewhere else" or "My address",
                detail = "GPS or coordinates", color = SHOP, right = "+" }
        end
        if store.pickup then
            for _, point in ipairs(points or {}) do
                options[#options + 1] = { kind = "pickup", point = point,
                    label = "Pickup: " .. point.name,
                    detail = point.x and (point.x .. " " .. point.y .. " "
                        .. point.z .. "  no fee") or "No delivery fee",
                    color = colors.purple }
            end
        end
        local chosen = choose("Deliver to", store.home and (store.fee or 0) > 0
            and ("Home delivery " .. money(store.fee)) or "Where should it go?",
            options)
        if not chosen then return nil end
        if chosen.kind == "pickup" then
            return { kind = "pickup", point_id = chosen.point.point_id },
                chosen.label
        end
        local spot = chosen.place
        if chosen.kind == "new" then
            spot = findPlace()
            if not spot then return nil end
        end
        return { kind = "home", x = spot.x, y = spot.y, z = spot.z,
            label = spot.label or "Home" }, (spot.label or "Home")
    end

    -- Foxy, or another bank by its Account ID.
    local function choosePayer(total)
        local me = api.account() or {}
        local options = { { id = "foxy", label = "Foxy",
            detail = "Balance " .. money(me.balance or 0), color = SHOP,
            ink = colors.black } }
        options[2] = { id = "other", label = "Another bank",
            detail = saved.bank_account_id and ("ID " .. saved.bank_account_id)
                or "Account ID and its PIN" }
        local chosen = choose("Pay with", money(total), options)
        if not chosen then return nil end
        if chosen.id == "foxy" then return { foxy = true } end
        if total ~= math.floor(total) then
            ui.message(target, "warning", "Whole amounts only",
                "Another bank pays whole amounts. Use Foxy", 2)
            return nil
        end
        local typed = ui.input(target, "Account ID", {
            hint = "Sixteen digits, from your bank", mode = "integer",
            maxLength = 16, minLength = 16, initial = saved.bank_account_id })
        if not typed then return nil end
        return { bank_account_id = typed }
    end

    -- 12.0: the last look before paying. The Bank prices the basket --
    -- the sale, a code if one is typed, and delivery, free or not -- and
    -- this shows what it said. Returns the quote and the code, or nil.
    local function review(store, items, delivery, label, subtotal)
        local code
        while running() do
            local quote = ask("SHOP_QUOTE", { company_id = store.company_id,
                items = items, delivery_kind = delivery.kind, code = code }, true)
            if not quote then
                -- A Bank from before 12.0 has no quotes, and no codes.
                local fee = delivery.kind == "home" and (store.fee or 0) or 0
                quote = { subtotal = subtotal, discount = 0, fee = fee,
                    total = util.roundMoney(subtotal + fee), old = true }
            end
            if quote.code_error then
                ui.message(target, "warning", "Code not taken", quote.code_error, 2)
                code = nil
            else
                local width, height = target.getSize()
                local background, foreground = paint(store.color)
                ui.clear(target)
                ui.header(target, "Checkout", store.name, util.formatClock())
                local scene = ui.scene(target)
                local rows = { { "To", label }, { "Items", money(quote.subtotal) } }
                if (quote.sale or 0) > 0 then
                    rows[#rows + 1] = { "Sale", "-" .. money(quote.sale) }
                end
                if quote.promo then
                    rows[#rows + 1] = { ui.truncate("Code " .. quote.promo, width - 12),
                        "-" .. money(quote.code_discount or 0) }
                end
                rows[#rows + 1] = { "Delivery", quote.fee_waived and "Free"
                    or (quote.fee > 0 and money(quote.fee) or "None") }
                for index, row in ipairs(rows) do
                    local right = ui.truncate(row[2], width - 4 - #row[1])
                    ui.text(target, 2, 4 + index, row[1], ui.theme.muted)
                    ui.text(target, width - #right, 4 + index, right, ui.theme.ink)
                end
                local y = 6 + #rows
                local total = quote.total > 0 and ui.amount(quote.total, currency) or "FREE"
                ui.text(target, 2, y, "Total", ui.theme.muted)
                ui.big(target, width - ui.bigWidth(total), y, total, ui.theme.ink)
                ui.wrappedText(target, 2, y + 3, terms(store, true) .. ".",
                    width - 2, math.max(1, height - 4 - y - 3), ui.theme.muted)
                if not quote.old then
                    scene:button("code", 2, height - 4, width - 2, 1,
                        ui.truncate(code and ("Code " .. code .. ", change it")
                            or "I have a discount code", width - 4),
                        { background = ui.theme.background, foreground = ui.theme.accent })
                end
                scene:button("pay", 2, height - 2, width - 2, 2, quote.total > 0
                    and ("Pay " .. money(quote.total)) or "Order it",
                    { background = background, foreground = foreground })
                backButton(scene)
                local action = scene:wait()
                if action == "back" or action == "__terminate" then return nil end
                if action == "pay" then return quote, code end
                if action == "code" then
                    local typed = ui.input(target, "Discount code", {
                        hint = "Empty for none", mode = "text", maxLength = 12,
                        minLength = 0, initial = code })
                    if typed then
                        typed = string.upper(util.trim(typed))
                        code = typed ~= "" and typed or nil
                    end
                end
            end
        end
        return nil
    end

    -- Returns the order id when an order was placed.
    local function checkout(store, points, basket, subtotal)
        local delivery, label = chooseDelivery(store, points)
        if not delivery then return nil end
        local items = {}
        for _, line in ipairs(basket) do
            items[#items + 1] = { item_id = line.item_id,
                quantity = line.quantity }
        end
        local quote, code = review(store, items, delivery, label, subtotal)
        if not quote then return nil end
        local total = quote.total
        -- Nothing to pay is Foxy's to confirm: no other bank is asked for
        -- nothing.
        local payer = { foxy = true }
        if total > 0 then
            payer = choosePayer(total)
            if not payer then return nil end
        end
        local pin = ui.pin(target, payer.foxy and "Foxy PIN"
            or "Your bank's PIN", true)
        if not pin then return nil end
        ui.clear(target)
        ui.center(target, 9, total > 0 and "Paying..." or "Ordering...", ui.theme.ink)
        local placed, err = ask("SHOP_CHECKOUT", {
            company_id = store.company_id, items = items,
            delivery = delivery, bank_account_id = payer.bank_account_id,
            pin = pin, code = code }, true)
        if not placed then
            ui.message(target, "error", "Not ordered", err, 2.4)
            return nil
        end
        if payer.bank_account_id then
            saved.bank_account_id = payer.bank_account_id
            keep()
        end
        ui.message(target, "success", "Ordered", delivery.kind == "pickup"
            and ("Your code is " .. tostring(placed.code))
            or ((placed.total or 0) > 0 and (money(placed.total) .. " paid."
                .. " Follow it in Delivery") or "Free. Follow it in Delivery"), 2)
        if type(api.refresh) == "function" then api.refresh() end
        return placed.order_id
    end

    -- A store --------------------------------------------------------------------------

    local function basketScreen(store, points, basket)
        local state = { offset = 0 }
        while running() do
            local width, height = target.getSize()
            local background, foreground = paint(store.color)
            local subtotal = 0
            for _, line in ipairs(basket) do
                subtotal = util.roundMoney(subtotal + line.price * line.quantity)
            end
            ui.clear(target)
            ui.header(target, "Basket", store.name, util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = basket, top = 5, bottom = height - 7, pitch = 2, gap = 1,
                state = state, draw = function(line, index, y, room)
                    ui.text(target, 2, y, ui.truncate(line.name, room - 12), ui.theme.ink)
                    local count = tostring(line.quantity)
                    scene:button("less:" .. index, room - 9, y, 3, 1, "-",
                        { background = ui.theme.panel })
                    ui.text(target, room - 4 - #count, y, count,
                        ui.theme.ink)
                    scene:button("more:" .. index, room - 3, y, 3, 1, "+",
                        { background = background, foreground = foreground })
                end })
            if #basket == 0 then
                ui.empty(target, 5, height - 7, "The basket is empty", "Go back and tap what you"
                    .. " want.")
            end
            local sum = ui.amount(subtotal, currency)
            ui.text(target, 2, height - 5, "Items", ui.theme.muted)
            if store.home and (store.fee or 0) > 0 then
                ui.text(target, 2, height - 4, "+ " .. money(store.fee) .. " home",
                    ui.theme.muted)
            end
            ui.big(target, width - ui.bigWidth(sum), height - 5, sum, ui.theme.ink)
            scene:button("checkout", 2, height - 2, width - 2, 2, "Checkout",
                { background = background, foreground = foreground,
                    disabled = #basket == 0 })
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return nil end
            local less = tonumber(action and action:match("^less:(%d+)$"))
            local more = tonumber(action and action:match("^more:(%d+)$"))
            if less and basket[less] then
                basket[less].quantity = basket[less].quantity - 1
                if basket[less].quantity <= 0 then table.remove(basket, less) end
            elseif more and basket[more] then
                basket[more].quantity = math.min(20, basket[more].quantity + 1)
            elseif action == "checkout" and #basket > 0 then
                local orderId = checkout(store, points, basket, subtotal)
                if orderId then return orderId end
            end
        end
        return nil
    end

    local function storePage(companyId)
        local got = ask("SHOP_STORE", { company_id = companyId })
        if not got then return nil end
        local store, products, points = got.store, got.products or {},
            got.points or {}
        local basket, state = {}, { offset = 0 }
        while running() do
            local width, height = target.getSize()
            local background, foreground = paint(store.color)
            local count, sum = 0, 0
            for _, line in ipairs(basket) do
                count = count + line.quantity
                sum = util.roundMoney(sum + line.price * line.quantity)
            end
            ui.clear(target)
            ui.header(target, store.name,
                store.tagline ~= "" and store.tagline or "Online store",
                util.formatClock())
            -- What it has on, in its colour; what it promises, under that.
            local top, onOffer = 5, offers(store)
            if onOffer then
                ui.fill(target, 1, top, width, 1, background)
                ui.text(target, 2, top, ui.truncate(onOffer, width - 2), foreground,
                    background)
                top = top + 1
            end
            ui.text(target, 2, top, ui.truncate(terms(store), width - 2),
                ui.theme.muted)
            local scene = ui.scene(target)
            if #products == 0 then
                ui.empty(target, top + 2, height - 2, "Nothing for sale yet")
            end
            scene:list({ items = products, top = top + 2, bottom = count > 0 and height - 4
                or height - 2, pitch = 3, gap = 1, state = state,
                draw = function(item, index, y, room)
                    local inBasket = 0
                    for _, line in ipairs(basket) do
                        if line.item_id == item.item_id then inBasket = line.quantity end
                    end
                    scene:row("add:" .. index, 2, y, room - 2, { title = item.name,
                        detail = inBasket > 0 and (inBasket .. " in your basket")
                            or item.blurb or "Tap to add", right = money(item.price),
                        rightInk = ui.theme.ink, mark = inBasket > 0 and background
                            or ui.theme.panel })
                end })
            if count > 0 then
                scene:button("basket", 2, height - 2, width - 2, 2, "Basket, " .. count .. "   "
                    .. money(sum), { background = background, foreground = foreground })
            end
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then
                if count == 0 or ui.confirm(target, "Leave the store?",
                    "The basket is emptied.", "Leave", "Stay") then
                    return nil
                end
            elseif action == "basket" and count > 0 then
                local orderId = basketScreen(store, points, basket)
                if orderId then return orderId end
            else
                local index = tonumber(action and action:match("^add:(%d+)$"))
                local item = index and products[index]
                if item then
                    local line
                    for _, existing in ipairs(basket) do
                        if existing.item_id == item.item_id then line = existing end
                    end
                    if line then
                        line.quantity = math.min(20, line.quantity + 1)
                    elseif #basket >= 10 then
                        ui.message(target, "info", "Basket is full",
                            "Ten different things at most", 1.4)
                    else
                        basket[#basket + 1] = { item_id = item.item_id,
                            name = item.name, price = item.price,
                            quantity = 1 }
                    end
                end
            end
        end
        return nil
    end

    -- FoxyOS 19: the search box is on the page; what it finds is under it.
    local function storesPage(tabs)
        local field = ui.field({ maxLength = 16, placeholder = "Search stores", mode = "text" })
        field.auto = true
        local state, asked, listed = { offset = 0 }, nil, nil
        while running() do
            local query = util.trim(field.value)
            -- Asked once the typing pauses: what is typed while the Bank
            -- answers would be lost.
            if asked == nil or query ~= asked and ui.typingPause() < 1000 then
                asked, listed = query, ask("SHOP_LIST", { query = query }, true)
                state.offset = 0
            end
            local stores = listed and listed.stores or {}
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Shop", listed and (#stores .. (#stores == 1 and " store"
                or " stores")) or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:field("search", field, 2, 6, width - 2, 1, true)
            scene:list({ items = stores, top = 9, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(store, _, y, room)
                    scene:row("store:" .. store.company_id, 2, y, room - 2, { avatar = store.name,
                        color = (paint(store.color)), title = store.name,
                        detail = offers(store) or (store.tagline ~= "" and store.tagline)
                            or (store.products .. (store.products == 1 and " product"
                                or " products")), right = "\16" })
                end })
            if #stores == 0 then
                ui.empty(target, 9, bottom, not listed and "Offline" or query ~= ""
                    and "Nothing matches" or "No stores yet", not listed
                    and "The Bank is not answering." or query ~= "" and "Try a shorter word."
                    or "Open one in the Company app.")
            end
            tabs.draw(scene)
            local action = scene:wait({ tickRate = field.focused and 0.5 or 5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "__tick" and not field.focused then asked = nil end
            local id = (action or ""):match("^store:(.+)$")
            if id then
                local placed = storePage(id)
                if placed then
                    orderPage(placed)
                    return "tab:delivery"
                end
            end
        end
    end

    local function placesPage(tabs)
        while running() do
            local options = {}
            for index, place in ipairs(saved.places) do
                options[#options + 1] = { id = index,
                    label = place.label or "Place",
                    detail = place.x .. " " .. place.y .. " " .. place.z, color = colors.lime }
            end
            tabs.action = #saved.places < MAX_PLACES and { "__add", "+ Add" } or nil
            tabs.empty = { "No places yet", "Keep your home here and ordering is one tap. Only"
                .. " this Pocket knows them." }
            local picked = choose("Places", #saved.places .. " of "
                .. MAX_PLACES .. " kept", options, tabs)
            tabs.action = nil
            if type(picked) ~= "table" then return picked end
            if picked.id == "__add" then
                findPlace(true)
            elseif ui.confirm(target, "Forget " .. tostring(picked.label)
                .. "?", "It is only on this phone, so it is gone for good.",
                "Forget", "Keep") then
                table.remove(saved.places, picked.id)
                keep()
            end
        end
    end

    -- The tab bar ------------------------------------------------------------------

    -- The tab bar every app uses since 11.0, which Shop's was the model
    -- for. It also gives the app a way home: the top-left mark.
    local tab = "stores"
    local TABS = { { id = "stores", label = "Stores" },
        { id = "delivery", label = "Delivery" },
        { id = "places", label = "Places" } }
    local tabs = {}
    function tabs.draw(scene)
        ui.tabBar(scene, target, TABS, tab, SHOP)
    end

    -- FoxyOS 14: a Shop App was this app locked to one store. FoxyOS 15
    -- made them Shop Websites: name.shop opens this app, locked to the store
    -- at that address, and the address is shown where the tagline was --
    -- the page's address bar. Its first tab is the store's own front door,
    -- in the store's colours.
    local only = type(api.shop_store) == "string" and api.shop_store or nil
    local address = type(api.domain) == "string" and api.domain or nil
    if only then TABS[1] = { id = "stores", label = "Store" } end
    local function frontDoor()
        while running() do
            local got, err = ask("SHOP_STORE", { company_id = only }, true)
            local store = got and got.store
            local width, height = target.getSize()
            local background, foreground = paint(store and store.color or "orange")
            ui.clear(target)
            ui.header(target, ui.truncate(store and store.name or "Store", width - 9),
                ui.truncate(address or (store and (store.tagline ~= "" and store.tagline
                    or "Online store") or "Closed"), width - 3), util.formatClock())
            local scene = ui.scene(target)
            local bottom = ui.contentBottom(target)
            if store then
                ui.fill(target, 1, 5, width, 6, background)
                local initials = ui.truncate(store.name, 10)
                if ui.bigWidth(initials) <= width - 4 then
                    ui.big(target, math.floor((width - ui.bigWidth(initials)) / 2) + 1, 7,
                        initials, foreground)
                else
                    ui.center(target, 7, ui.truncate(store.name, width - 2), foreground, background)
                end
                ui.center(target, 9, ui.truncate(offers(store) or (store.products
                    .. (store.products == 1 and " product" or " products")), width - 2), foreground, background)
                ui.wrappedText(target, 2, 12, terms(store, true) .. ".", width - 2, 3,
                    ui.theme.muted)
                scene:button("shop", 2, bottom - 2, width - 2, 2, "Come in",
                    { background = background, foreground = foreground })
            else
                ui.empty(target, 5, bottom, "Closed for now", tostring(err or "This store is not"
                    .. " open."))
            end
            tabs.draw(scene)
            local action = scene:wait({ tickRate = 10 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "shop" then
                local placed = storePage(only)
                if placed then
                    orderPage(placed)
                    return "tab:delivery"
                end
            end
        end
    end

    -- Opened from search by name: straight to what was asked for.
    local wanted = type(api.action) == "function" and api.action()
    if wanted == "delivery" or wanted == "stores" then tab = wanted end

    while running() do
        local switched
        if tab == "delivery" then
            switched = deliveryPage(tabs)
        elseif tab == "places" then
            switched = placesPage(tabs)
        elseif only then
            switched = frontDoor()
        else
            switched = storesPage(tabs)
        end
        -- "home", or anything that is not a tab, leaves the app.
        local nextTab = type(switched) == "string"
            and switched:match("^tab:(.+)$")
        if not nextTab then return end
        tab = nextTab
    end
end
