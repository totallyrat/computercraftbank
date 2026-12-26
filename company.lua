-- PUMPE APP: Company
-- PUMPE APP ICON: bbbbbbbb/b000000b/b0b00b0b/b000000b/b0b00b0b/b00bb00b
-- PUMPE APP ACTION: companies | My companies | Start and run your companies
-- PUMPE APP ACTION: delivery | Delivery Mode | What is out for delivery
-- PUMPE APP ACTION: sell | Point of Sale | Sell at your till
-- PUMPE APP ACTION: till | Till mode | The till, full screen, never locks
--
-- Running a company from your pocket, new in 11.1.
--
-- Everything to manage a company is here: starting one, its products, its
-- online store, and what its pickup points sell on the spot. FoxyOS 13
-- moved the Service Kiosk in too, as the Sell tab: the till.
--
-- And Delivery Mode: a Delivery Terminal cut down to the road. It lists
-- what is out for delivery, with the courier's code for a parcel going to
-- a pickup point, or where a home delivery is going and how far it is.
--
-- Only the owner sees a company here. The Bank checks, on every request,
-- that the person asking owns the company named.
--
-- FoxyOS 18.2: Company Money, the Money tab. Everything the company takes --
-- its till, its store, its CCG Casinos, its radio's ad breaks -- is its own,
-- not its owner's, until the owner pays it out: to themselves or anybody,
-- with their PIN. It pays CCG wins, radio giveaways and Radio+.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local money = api.money

    local ACCENT = colors.cyan
    local currency = api.currency or "$"
    -- FoxyOS 14: Till mode has a tab of its own, so it is the first thing
    -- you see rather than something to find.
    local TABS = { { id = "companies", label = "Companies" },
        { id = "till", label = "Till mode", short = "Till" },
        { id = "delivery", label = "Delivery" } }
    -- 12.0 Final: three, all on the bar. Pickup points are part of the
    -- store, so they open from the Store tab.
    -- FoxyOS 13: Sell is the Service Kiosk, moved in, and comes first.
    local COMPANY_TABS = { { id = "sell", label = "Sell" },
        { id = "products", label = "Items" },
        { id = "store", label = "Store" },
        -- FoxyOS 18.2: the company's own money, on the bar. Discounts went
        -- into the Store tab, beside pickup points: four is all a bar holds
        -- before it has to hide some under More.
        { id = "money", label = "Money" } }
    local STORE_COLORS = { "orange", "red", "lime", "green", "cyan",
        "lightBlue", "blue", "purple", "magenta", "pink", "yellow", "brown",
        "gray" }

    local function running() return api.running() end
    local function ask(action, payload)
        return api.request(action, payload or {}, true)
    end
    local function failed(title, err)
        ui.message(target, "error", title, err or "The Bank is not answering",
            1.8)
    end

    local function backButton(scene, label)
        scene:button("back", 1, scene.height, 8, 1, label or "< Back",
            { background = ui.theme.background })
    end

    -- One list, for every choice made in this app. Returns the chosen item,
    -- or nil for back. An item is { label, id, detail, color, danger }.
    local function choose(title, subtitle, items, labelOf)
        local state = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, title, subtitle, util.formatClock())
            local scene = ui.scene(target)
            local tall = false
            for _, item in ipairs(items) do tall = tall or item.detail ~= nil end
            scene:list({ items = items, top = 5, bottom = height - 2, pitch = tall and 3 or 2,
                gap = 1, state = state, draw = function(item, index, y, room)
                    scene:row("pick:" .. index, 2, y, room - 2, { title = labelOf(item),
                        detail = item.detail, slim = not tall, right = "\16",
                        mark = item.danger and ui.theme.danger or item.color or ACCENT,
                        ink = item.danger and ui.theme.danger or nil })
                end })
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return nil end
            local index = tonumber(action and action:match("^pick:(%d+)$"))
            if index and items[index] then return items[index] end
        end
    end

    local function option(label, id, detail, color, danger)
        return { label = label, id = id, detail = detail, color = color, danger = danger }
    end
    -- A number to start a text box with: 12, not 12.0.
    local function plain(value)
        value = tonumber(value) or 0
        if value == math.floor(value) then return string.format("%d", value) end
        return tostring(value)
    end
    local function labelOf(item) return item.label end

    -- FoxyOS 17: a subscription is charged every 1, 2, 5, 10 or 15 days, not
    -- only daily. Products made before say nothing, which is every day.
    local PERIODS = { 1, 2, 5, 10, 15 }
    local function every(days)
        days = tonumber(days) or 1
        return days <= 1 and "a day" or ("every " .. days .. " days")
    end
    local function per(days, short)
        days = tonumber(days) or 1
        if short then return days <= 1 and "/d" or ("/" .. days .. "d") end
        return days <= 1 and "/day" or ("/" .. days .. " days")
    end
    local function periodChoices()
        local choices = {}
        for _, days in ipairs(PERIODS) do
            choices[#choices + 1] = { id = tostring(days), label = days == 1 and "Every day"
                or ("Every " .. days .. " days") }
        end
        return choices
    end

    -- Products ---------------------------------------------------------------------

    -- FoxyOS 19: a product is one page to fill in, new or not. What the Bank
    -- says no to is said on that page, with everything typed still there.
    local function productForm(company, item)
        local fields = {
            { id = "name", label = "Name", maxLength = 20, value = item and item.name },
            { id = "price", label = "Price", kind = "number", maxLength = 9,
                value = item and plain(item.price) },
        }
        if not item then
            fields[3] = { id = "kind", label = "Paid", kind = "choice", options = {
                { id = "one_time", label = "Once" },
                { id = "subscription", label = "Regularly" } } }
        end
        if not item or item.kind == "subscription" then
            -- New subscribers get the new period; nobody's bill changes.
            fields[#fields + 1] = { id = "every", label = "How often", kind = "choice",
                options = periodChoices(), value = item and tostring(item.every_days or 1),
                when = not item and function(values) return values.kind == "subscription" end
                    or nil }
        end
        if item and item.kind ~= "subscription" then
            fields[#fields + 1] = { id = "blurb", label = "Shop app line",
                maxLength = 40, lines = 2, optional = true, value = item.blurb }
        end
        local done
        local filled = ui.form(target, { title = item and "Change it" or "New item",
            submit = item and "Save" or "Add it", fields = fields,
            check = function(values)
                local price = tonumber(values.price)
                if not price then return "A price is a number", "price" end
                local daily = (item and item.kind or values.kind) == "subscription"
                local payload = { company_id = company.company_id, name = values.name,
                    price = price, every_days = daily and tonumber(values.every) or nil }
                if item then
                    payload.item_id = item.item_id
                    if not daily and values.blurb ~= (item.blurb or "") then
                        payload.blurb = values.blurb
                    end
                else
                    payload.kind = values.kind
                end
                local err
                done, err = ask(item and "COMPANY_PRODUCT_SET" or "COMPANY_PRODUCT_ADD", payload)
                if not done then return err or "The Bank is not answering" end
            end })
        if not filled then return end
        ui.message(target, "success", item and "Saved" or "Added", done.item.name .. "  "
            .. money(done.item.price) .. (done.item.kind == "subscription"
                and per(done.item.every_days) or ""), 1.2)
        return done.item
    end

    local function productPage(company, item)
        while running() do
            local width, height = target.getSize()
            local daily = item.kind == "subscription"
            ui.clear(target)
            ui.header(target, item.name, daily and ("Charged " .. every(item.every_days))
                or "Paid once", util.formatClock())
            local scene = ui.scene(target)
            scene:action("edit", "Change", { background = ACCENT, foreground = colors.black })
            ui.big(target, 2, 5, ui.amount(item.price, currency), ui.theme.ink)
            scene:row("favorite", 2, 8, width - 2, { title = "Favourite", detail =
                "First on the till", mark = colors.yellow, on = item.favorite == true })
            if not daily then
                scene:row("online", 2, 11, width - 2, { title = "In the Shop app",
                    detail = item.blurb and item.blurb ~= "" and item.blurb
                        or "Anybody can order it", mark = ACCENT, on = item.online == true })
            end
            scene:button("delete", 2, height - 2, width - 2, 1, "Delete it",
                { background = ui.theme.background, foreground = ui.theme.danger })
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "edit" then
                item = productForm(company, item) or item
            elseif action == "favorite" or action == "online" then
                local done, err = ask("COMPANY_PRODUCT_SET", { company_id = company.company_id,
                    item_id = item.item_id, [action] = not item[action] })
                if done then item = done.item else failed("Not changed", err) end
            elseif action == "delete" and ui.confirm(target, "Delete it?",
                item.name .. " goes from every till and the Shop app.", "Delete",
                "Keep") then
                local gone, err = ask("COMPANY_PRODUCT_REMOVE", {
                    company_id = company.company_id, item_id = item.item_id })
                if gone then return end
                failed("Not deleted", err)
            end
        end
    end

    local function productsPage(company)
        local list = { offset = 0 }
        while running() do
            local state, err = ask("COMPANY_STATE",
                { company_id = company.company_id })
            if not state then failed("Cannot open it", err) return "home" end
            local products = state.products or {}
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, company.name, #products .. (#products == 1 and " item"
                or " items"), util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = products, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = list, draw = function(item, index, y, room)
                    local daily = item.kind == "subscription"
                    local where = daily and ("Charged " .. every(item.every_days))
                        or item.online and "Till and Shop app" or "At the till"
                    scene:row("item:" .. index, 2, y, room - 2, { title = item.name,
                        detail = (item.favorite and "\3 " or "") .. where,
                        right = money(item.price), rightInk = ui.theme.ink,
                        mark = daily and colors.purple or item.online and ACCENT
                            or ui.theme.muted })
                end })
            if #products == 0 then
                ui.empty(target, 5, bottom, "No items yet", "What you add shows on every till,"
                    .. " and can go in the Shop app.")
            end
            scene:action("add", "+ Add", { background = ACCENT, foreground = colors.black })
            ui.tabBar(scene, target, COMPANY_TABS, "products", ACCENT)
            local action = scene:wait()
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            if action == "add" then
                productForm(company)
            else
                local index = tonumber(action and action:match("^item:(%d+)$"))
                if index and products[index] then
                    productPage(company, products[index])
                end
            end
        end
        return "home"
    end

    -- Pickup points, and selling at them ------------------------------------------------

    local function addOffer(company, point, offer)
        local state = ask("COMPANY_STATE", { company_id = company.company_id })
        local name, price = offer and offer.name, offer and offer.price
        if not offer then
            local choices = {}
            for _, item in ipairs(state and state.products or {}) do
                if item.kind ~= "subscription" then
                    choices[#choices + 1] = { label = item.name, detail = money(item.price)
                        .. " at the till", item = item }
                end
            end
            choices[#choices + 1] = option("Something else", "other", "Only sold here",
                ui.theme.muted)
            local chosen = choose("Sell what?", point.name, choices, labelOf)
            if not chosen then return end
            if chosen.item then name, price = chosen.item.name, chosen.item.price end
        end
        local saved
        local filled = ui.form(target, { title = "Sell here", hint = point.name,
            submit = "Put on sale", start = name and "item" or nil, fields = {
                { id = "name", label = "Name", maxLength = 20, minLength = 2, value = name },
                { id = "item", label = "The game's name for it", placeholder = "oak_log",
                    mode = "email", maxLength = 48, minLength = 2, value = offer and offer.item },
                { id = "count", label = "How many a sale", kind = "integer", maxLength = 3,
                    value = plain(offer and offer.count or 1) },
                { id = "price", label = "Price here", kind = "number", maxLength = 9,
                    value = price and plain(price) or nil },
            }, check = function(values)
                local err
                saved, err = ask("STORE_OFFER_SET", { company_id = company.company_id,
                    point_id = point.point_id, offer_id = offer and offer.offer_id,
                    name = values.name, item = values.item, count = tonumber(values.count),
                    price = tonumber(values.price) })
                if not saved then return err or "The Bank is not answering" end
            end })
        if not filled then return end
        ui.message(target, "success", "On sale", saved.offer.count .. " "
            .. saved.offer.name .. " for " .. money(saved.offer.price), 1.4)
    end

    local function pointScreen(company, pointId)
        local list = { offset = 0 }
        while running() do
            local listed, err = ask("STORE_POINTS",
                { company_id = company.company_id })
            local point
            for _, entry in ipairs(listed and listed.points or {}) do
                if entry.point_id == pointId then point = entry end
            end
            if not point then return failed("Cannot open it", err) end
            local width, height = target.getSize()
            local offers = point.offers or {}
            ui.clear(target)
            ui.header(target, point.name, point.open and "Store open"
                or "Store closed", util.formatClock())
            local scene = ui.scene(target)
            scene:action("add", "+ Sell", { background = ACCENT, foreground = colors.black })
            scene:row("open", 2, 5, width - 2, { title = "Store here", detail =
                "Buy it and take it away", mark = ui.theme.success, on = point.open == true })
            scene:list({ items = offers, top = 8, bottom = height - 2, pitch = 2, gap = 1,
                state = list, draw = function(offer, index, y, room)
                    scene:row("offer:" .. index, 2, y, room - 2, { slim = true,
                        title = offer.count .. " " .. offer.name, right = money(offer.price),
                        rightInk = ui.theme.ink, mark = ACCENT })
                end })
            if #offers == 0 then
                ui.empty(target, 8, height - 2, "Nothing on sale", "Sell what is in the lockers:"
                    .. " people buy it here and take it at once.")
            end
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "open" then
                local done, openError = ask("STORE_OPEN", {
                    company_id = company.company_id, point_id = pointId,
                    open = not point.open })
                if not done then failed("Not changed", openError) end
            elseif action == "add" then
                if #offers >= (listed.max_offers or 12) then
                    ui.message(target, "info", "That is all it holds", "Stop selling"
                        .. " something first", 1.6)
                else
                    addOffer(company, point)
                end
            else
                local index = tonumber(action and action:match("^offer:(%d+)$"))
                local offer = index and offers[index]
                if offer then
                    local chosen = choose(offer.name, offer.count .. " for "
                        .. money(offer.price), { option("Change it", "edit"),
                        option("Stop selling it", "remove", nil, nil, true) }, labelOf)
                    if chosen and chosen.id == "edit" then
                        addOffer(company, point, offer)
                    elseif chosen and chosen.id == "remove" then
                        local gone, goneError = ask("STORE_OFFER_REMOVE", {
                            company_id = company.company_id,
                            point_id = pointId, offer_id = offer.offer_id })
                        if not gone then failed("Not removed", goneError) end
                    end
                end
            end
        end
    end

    -- 12.0 Final: under the Store tab, beside the switch that lets buyers
    -- choose them at checkout -- everything about pickup in one place.
    local function pointsPage(company)
        local list = { offset = 0 }
        while running() do
            local state, err = ask("COMPANY_STATE",
                { company_id = company.company_id })
            local listed, listError = ask("STORE_POINTS",
                { company_id = company.company_id })
            if not state or not listed then
                failed("Cannot open it", err or listError)
                return
            end
            local settings = state.settings
            local points = listed.points or {}
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Pickup points", #points .. (#points == 1 and " point"
                or " points"), util.formatClock())
            local scene = ui.scene(target)
            scene:row("pickup", 2, 5, width - 2, { title = "Buyers pick up",
                detail = "Offered at checkout", mark = ui.theme.success,
                on = settings.pickup == true })
            scene:list({ items = points, top = 8, bottom = height - 2, pitch = 3, gap = 1,
                state = list, draw = function(point, index, y, room)
                    scene:row("point:" .. index, 2, y, room - 2, { title = point.name,
                        detail = point.open and ("Selling " .. #point.offers
                            .. (#point.offers == 1 and " thing" or " things"))
                            or "Parcels only", right = "\16",
                        mark = point.open and ACCENT or ui.theme.muted })
                end })
            if #points == 0 then
                ui.empty(target, 8, height - 2, "No pickup points", "Make one on a Delivery"
                    .. " Terminal of this company, under Setup.")
            end
            backButton(scene, "< Store")
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "pickup" then
                local saved, saveError = ask("COMPANY_SHOP_SETUP", {
                    company_id = company.company_id, pickup = not settings.pickup })
                if not saved then failed("Not changed", saveError) end
            end
            local slot = tonumber(action and action:match("^point:(%d+)$"))
            if slot and points[slot] then
                pointScreen(company, points[slot].point_id)
            end
        end
    end

    -- The online store -------------------------------------------------------------

    -- Shop Websites, FoxyOS 15 -----------------------------------------------------------
    -- The store's address on the web: name.shop. Anybody types it into the
    -- Internet app and the store opens as itself. It replaced Shop Apps,
    -- which cost every Pocket that installed one about 27 KB.
    local function squash(name)
        return (string.lower(tostring(name or "")):gsub("[^%w%-]", "")):sub(1, 20)
    end

    local function shopSitePage(company, state)
        local site = state.shop_site
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Shop Website", site and "On the web"
                or "Your store on the web", util.formatClock())
            local scene = ui.scene(target)
            ui.box(target, 2, 5, width - 2, 5, colors.lime)
            if site then
                ui.center(target, 6, "Your address", colors.black, colors.lime)
                ui.center(target, 8, ui.truncate(site.domain, width - 6), colors.black, colors.lime)
                ui.wrappedText(target, 2, 11, "Typed into Internet, it opens your store.",
                    width - 2, 2, ui.theme.muted)
                scene:button("visit", 2, height - 5, width - 2, 2, "Open it",
                    { background = colors.lime, foreground = colors.black })
                scene:button("rename", 2, height - 3, width - 2, 1, "Change the address",
                    { background = ui.theme.background, foreground = ui.theme.ink })
                scene:button("down", 2, height - 2, width - 2, 1, "Take it down",
                    { background = ui.theme.background, foreground = ui.theme.danger })
            else
                local likely = squash(company.name)
                ui.center(target, 7, (likely ~= "" and likely or "store") .. ".shop", colors.black,
                    colors.lime)
                ui.wrappedText(target, 2, 11, "An address of your own. Typed into Internet, it"
                    .. " opens your store.", width - 2, 4, ui.theme.muted)
                scene:button("make", 2, height - 3, width - 2, 2, "Choose an address",
                    { background = colors.lime, foreground = colors.black })
            end
            backButton(scene, "< Store")
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            local payload
            if action == "make" or action == "rename" then
                local typed = ui.input(target, "Address", {
                    hint = "Letters, numbers and dashes",
                    mode = "domain", maxLength = 20, minLength = 3,
                    initial = site and (site.domain:gsub("%.shop$", ""))
                        or squash(company.name) })
                if typed then payload = { site = typed } end
            elseif action == "visit" then
                if type(api.browse) == "function" then
                    api.browse(site.domain)
                else
                    ui.message(target, "info", "Not on this Pocket",
                        "Update the Pocket to open it", 1.6)
                end
            elseif action == "down" and ui.confirm(target, "Take it down?",
                site.domain .. " stops opening your store", "Remove", "Keep") then
                payload = { enabled = false }
            end
            if payload then
                payload.company_id = company.company_id
                local saved, err = ask("COMPANY_SHOP_SITE", payload)
                if not saved then
                    failed("Not changed", err)
                else
                    site = saved.shop_site
                    ui.message(target, "success", site and "On the web" or "Taken down",
                        site and site.domain or company.name, 1.6)
                end
            end
        end
    end

    -- FoxyOS 18.2: sales and codes open from the Store tab; written below.
    local discountsPage

    local function storePage(company)
        local list = { offset = 0 }
        while running() do
            local state, err = ask("COMPANY_STATE",
                { company_id = company.company_id })
            if not state then failed("Cannot open it", err) return "home" end
            local settings = state.settings
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Online store", (settings.open and "Open" or "Closed")
                .. ((state.held or 0) > 0 and (", " .. money(state.held) .. " held") or ""),
                util.formatClock())
            local scene = ui.scene(target)
            scene:action("open", settings.open and "Close" or "Open", { background =
                settings.open and ui.theme.panel or ui.theme.success,
                foreground = settings.open and ui.theme.ink or colors.black })
            local offers = {}
            if (settings.sale or 0) > 0 then offers[1] = settings.sale .. "% off" end
            local codes = 0
            for _ in pairs(settings.codes or {}) do codes = codes + 1 end
            if codes > 0 then offers[#offers + 1] = codes .. (codes == 1 and " code"
                or " codes") end
            if settings.free_shipping then offers[#offers + 1] = "free delivery" end
            local entries = {
                { "look", "How it looks", settings.tagline ~= "" and settings.tagline
                    or "Colour and tagline", colors[settings.color] or ACCENT },
                { "rules", "Delivery, returns", (settings.home and ("Home "
                    .. ((settings.fee or 0) > 0 and money(settings.fee) or "free"))
                    or "No home delivery") .. ", " .. tostring(settings.return_days or 5)
                    .. "d", ACCENT },
                { "points", "Pickup points", settings.pickup and "On" or "Off", colors.purple },
                -- FoxyOS 18.2: sales and codes, here rather than on the bar.
                { "deals", "Sales and codes", #offers > 0 and table.concat(offers, ", ")
                    or "None right now", colors.yellow },
                -- FoxyOS 15: the store's address on the web.
                { "shopsite", "On the web", state.shop_site and state.shop_site.domain
                    or "Get an address", colors.lime },
                -- FoxyOS 17: a phone number customers can call.
                { "phone", "Phone", state.phone or "Get a number", colors.green },
            }
            scene:list({ items = entries, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = list, draw = function(entry, _, y, room)
                    scene:row(entry[1], 2, y, room - 2, { title = entry[2], detail = entry[3],
                        mark = entry[4], right = "\16" })
                end })
            ui.tabBar(scene, target, COMPANY_TABS, "store", ACCENT)
            local action = scene:wait()
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            local change
            -- What the Bank said, in the form it was sent from.
            local function setup(fields)
                fields.company_id = company.company_id
                local saved, saveError = ask("COMPANY_SHOP_SETUP", fields)
                return not saved and (saveError or "The Bank is not answering") or nil
            end
            if action == "open" then
                change = { open = not settings.open }
            elseif action == "look" then
                local shades = {}
                for index, name in ipairs(STORE_COLORS) do
                    shades[index] = { id = name, color = colors[name], label = (name:gsub("%u",
                        function(letter) return " " .. letter:lower() end)
                        :gsub("^%l", string.upper)) }
                end
                ui.form(target, { title = "How it looks", submit = "Save", fields = {
                    { id = "color", label = "Colour", kind = "choice", options = shades,
                        value = settings.color },
                    { id = "tagline", label = "Tagline", maxLength = 40, lines = 2,
                        optional = true, placeholder = "Under the name",
                        value = settings.tagline } },
                    start = "tagline", check = function(values)
                        return setup({ color = values.color, tagline = values.tagline })
                    end })
            elseif action == "rules" then
                local hours = tostring(state.store.confirm_hours or 2)
                ui.form(target, { title = "Delivery and returns", submit = "Save", fields = {
                    { id = "home", label = "Deliver to homes", kind = "switch",
                        value = settings.home == true },
                    { id = "fee", label = "Delivery fee", kind = "number", maxLength = 4,
                        value = plain(settings.fee), when = function(values)
                            return values.home end },
                    { id = "days", label = "Days to return it", kind = "integer",
                        maxLength = 2, value = plain(settings.return_days or 5) },
                    { id = "cancel", label = "Cancel within " .. hours .. "h", kind = "switch",
                        value = settings.cancel == true } },
                    check = function(values)
                        return setup({ home = values.home, fee = tonumber(values.fee) or 0,
                            return_days = tonumber(values.days) or 0,
                            cancel = values.cancel })
                    end })
            elseif action == "points" then
                pointsPage(company)
            elseif action == "deals" then
                if discountsPage(company) == "home" then return "home" end
            elseif action == "shopsite" then
                shopSitePage(company, state)
            elseif action == "phone" then
                local got, phoneError = ask("COMPANY_PHONE", { company_id = company.company_id })
                if got then
                    ui.message(target, "success", company.name .. ": " .. got.phone,
                        "When someone calls it you are told who, and their number", 2.2)
                else
                    failed("No number", phoneError)
                end
            end
            if change then
                change.company_id = company.company_id
                local saved, saveError = ask("COMPANY_SHOP_SETUP", change)
                if not saved then failed("Not changed", saveError) end
            end
        end
        return "home"
    end

    -- Discounts, 12.0 ---------------------------------------------------------------
    -- A sale takes a percentage off everything; free delivery can start at an
    -- amount; and codes are what a buyer types at checkout. The Bank works
    -- out every price from these, so a phone never says what a thing costs.

    local function describeCode(code)
        local parts = {}
        if (code.percent or 0) > 0 then
            parts[#parts + 1] = code.percent .. "% off"
        elseif (code.amount or 0) > 0 then
            parts[#parts + 1] = money(code.amount) .. " off"
        end
        if code.free_shipping then
            parts[#parts + 1] = #parts > 0 and "+ free delivery" or "Free delivery"
        end
        local used = tostring(code.uses or 0)
        if (code.max_uses or 0) > 0 then used = used .. "/" .. code.max_uses end
        return table.concat(parts, " ") .. ", used " .. used
    end

    local function newCode(company)
        local function kindIs(...)
            local wanted = { ... }
            return function(values)
                for _, kind in ipairs(wanted) do if values.kind == kind then return true end end
                return false
            end
        end
        local filled = ui.form(target, { title = "New code", hint = "Typed at checkout",
            submit = "Add it", fields = {
                { id = "code", label = "Code", placeholder = "3 to 12, like SPRING",
                    maxLength = 12, minLength = 3 },
                { id = "kind", label = "What it takes off", kind = "choice", options = {
                    { id = "percent", label = "%" }, { id = "amount", label = "Amount" },
                    { id = "free", label = "Delivery" } } },
                { id = "percent", label = "Percent", kind = "integer", maxLength = 3,
                    when = kindIs("percent") },
                { id = "amount", label = "Amount", kind = "number", maxLength = 7,
                    when = kindIs("amount") },
                { id = "ship", label = "Free delivery too", kind = "switch",
                    when = kindIs("percent", "amount") },
                { id = "uses", label = "How many uses", kind = "integer", maxLength = 5,
                    optional = true, placeholder = "No limit" },
            }, check = function(values)
                local made, err = ask("COMPANY_SHOP_CODE", { company_id = company.company_id,
                    code = values.code,
                    percent = values.kind == "percent" and tonumber(values.percent) or nil,
                    amount = values.kind == "amount" and tonumber(values.amount) or nil,
                    free_shipping = values.kind == "free" or values.ship == true,
                    max_uses = tonumber(values.uses) or 0 })
                if not made then return err or "The Bank is not answering" end
            end })
        if filled then
            ui.message(target, "success", "Code added", string.upper(filled.code), 1.2)
        end
    end

    local function editCode(company, code)
        local chosen = choose(code.code, describeCode(code), {
            option(code.active and "Switch it off" or "Switch it on", "toggle"),
            option("Remove it", "remove", nil, nil, true) }, labelOf)
        if not chosen then return end
        if chosen.id == "remove" and not ui.confirm(target, "Remove it?",
            code.code .. " stops working at checkout.", "Remove", "Keep") then
            return
        end
        local done, err = ask("COMPANY_SHOP_CODE", { company_id = company.company_id,
            code = code.code, op = chosen.id })
        if not done then failed("Not changed", err) end
    end

    function discountsPage(company)
        local list = { offset = 0 }
        while running() do
            local state, err = ask("COMPANY_STATE",
                { company_id = company.company_id })
            if not state then failed("Cannot open it", err) return "home" end
            local settings = state.settings
            local codes = {}
            for _, code in pairs(settings.codes or {}) do codes[#codes + 1] = code end
            table.sort(codes, function(a, b) return a.code < b.code end)
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Offers", #codes .. (#codes == 1 and " code"
                or " codes"), util.formatClock())
            local scene = ui.scene(target)
            scene:action("add", "+ Code", { background = ACCENT, foreground = colors.black })
            local onSale = (settings.sale or 0) > 0
            local ship = not settings.free_shipping and "no free delivery"
                or (settings.free_over or 0) > 0 and ("free delivery "
                    .. money(settings.free_over) .. "+") or "free delivery"
            scene:row("sale", 2, 5, width - 2, { title = onSale and (settings.sale
                .. "% off everything") or "No sale on", detail = string.upper(ship:sub(1, 1))
                .. ship:sub(2), right = "\16", mark = (onSale or settings.free_shipping)
                    and ui.theme.success or ui.theme.muted })
            scene:list({ items = codes, top = 8, bottom = height - 2, pitch = 3, gap = 1,
                state = list, draw = function(code, index, y, room)
                    scene:row("code:" .. index, 2, y, room - 2, { title = code.code,
                        detail = describeCode(code), right = code.active and "On" or "Off",
                        rightInk = code.active and ui.theme.success or ui.theme.muted,
                        ink = not code.active and ui.theme.muted or nil,
                        mark = code.active and ACCENT or ui.theme.muted })
                end })
            if #codes == 0 then
                ui.empty(target, 8, height - 2, "No codes yet", "Typed at checkout, a code takes"
                    .. " some off, or delivers free.")
            end
            backButton(scene, "< Store")
            local action = scene:wait()
            if action == "__terminate" then return "home" end
            if action == "back" then return nil end
            if action == "sale" then
                ui.form(target, { title = "Sale", hint = "On everything you sell",
                    submit = "Save", fields = {
                        { id = "sale", label = "Percent off", kind = "integer", maxLength = 2,
                            placeholder = "0 for no sale", optional = true,
                            value = onSale and plain(settings.sale) or nil },
                        { id = "ship", label = "Free delivery", kind = "choice", options = {
                            { id = "off", label = "Off" }, { id = "always", label = "Always" },
                            { id = "over", label = "Over" } },
                            value = not settings.free_shipping and "off"
                                or (settings.free_over or 0) > 0 and "over" or "always" },
                        { id = "over", label = "Free from", kind = "number", maxLength = 7,
                            value = (settings.free_over or 0) > 0 and plain(settings.free_over)
                                or nil, when = function(values) return values.ship == "over" end },
                    }, check = function(values)
                        local saved, saveError = ask("COMPANY_SHOP_SETUP", {
                            company_id = company.company_id, sale = tonumber(values.sale) or 0,
                            free_shipping = values.ship ~= "off",
                            free_over = values.ship == "over" and tonumber(values.over) or 0 })
                        if not saved then return saveError or "The Bank is not answering" end
                    end })
            elseif action == "add" then
                newCode(company)
            else
                local index = tonumber(action and action:match("^code:(%d+)$"))
                if index and codes[index] then editCode(company, codes[index]) end
            end
        end
        return "home"
    end

    -- Sell: the till, FoxyOS 13 ---------------------------------------------------------
    -- The Service Kiosk, moved into the Company app. On the Pocket itself it
    -- sells on the spot; on a standing computer running the Pocket it spreads
    -- out into a receipt and a wall of products, and every colour monitor
    -- beside it faces the customer: what they are buying, the code to pay,
    -- and the thank you. The device is one of the company's tills on the Bank,
    -- so every way a kiosk took money works the same here.

    local till = { carts = {} }

    -- The till this device is for the company: kept in the app's own corner
    -- of the phone, and recognised by the Bank when it comes back.
    function till.start(company)
        local kept = type(api.load) == "function" and api.load() or {}
        kept.tills = type(kept.tills) == "table" and kept.tills or {}
        local mine = kept.tills[company.company_id] or {}
        local got, err = ask("COMPANY_TILL", { company_id = company.company_id,
            till_id = mine.id, till_token = mine.token })
        if not got then return nil, err end
        kept.tills[company.company_id] = { id = got.till_id, token = got.till_token }
        kept.last = company.company_id
        if type(api.save) == "function" then api.save(kept) end
        till.carts[company.company_id] = till.carts[company.company_id] or {}
        return {
            id = got.till_id, token = got.till_token, name = got.name,
            company = company, cart = till.carts[company.company_id],
            products = {}, category = "favorites", page = 1,
            screens = type(api.screens) == "function" and api.screens() or {},
            view = { mode = "idle", data = {}, frame = 0 },
        }
    end

    -- A Bank call as this till.
    function till.ask(desk, action, payload)
        payload = payload or {}
        payload.terminal_id, payload.terminal_token = desk.id, desk.token
        return api.request(action, payload, true)
    end

    function till.refresh(desk)
        local state = ask("COMPANY_STATE", { company_id = desk.company.company_id })
        if state then desk.products = state.products or {} end
        -- Favourites first, if there are any.
        if not desk.looked then
            desk.looked = true
            desk.category = "items"
            for _, product in ipairs(desk.products) do
                if product.favorite then desk.category = "favorites" end
            end
        end
        return state ~= nil
    end

    function till.shelf(desk)
        local shown = {}
        for _, product in ipairs(desk.products) do
            local daily = product.kind == "subscription"
            if (desk.category == "favorites" and product.favorite)
                or (desk.category == "items" and not daily)
                or (desk.category == "subs" and daily) then
                shown[#shown + 1] = product
            end
        end
        table.sort(shown, function(a, b) return a.name < b.name end)
        return shown
    end

    -- The basket, sorted, with its total and whether it is daily.
    -- FoxyOS 17: and, for subscriptions, every how many days.
    function till.basket(desk)
        local items, total, kind, days = {}, 0, nil, nil
        for _, entry in pairs(desk.cart) do
            if (entry.quantity or 0) > 0 then
                items[#items + 1] = { item_id = entry.item_id, name = entry.name,
                    price = entry.price, quantity = entry.quantity,
                    kind = entry.kind }
                total = total + entry.price * entry.quantity
                kind = kind or entry.kind
                days = days or (entry.kind == "subscription" and (entry.every_days or 1)) or nil
            end
        end
        table.sort(items, function(a, b) return a.name < b.name end)
        return items, util.roundMoney(total) or 0, kind or "one_time", days or 1
    end

    function till.clear(desk)
        for key in pairs(desk.cart) do desk.cart[key] = nil end
    end

    -- One more of something. A basket is paid once, or every so many days,
    -- so adding something paid another way asks before it starts again.
    function till.add(desk, item)
        local items, _, kind, days = till.basket(desk)
        local itemDays = item.kind == "subscription" and (item.every_days or 1) or nil
        if #items > 0 and (kind ~= item.kind
            or (itemDays and itemDays ~= days)) then
            if not ui.confirm(target, "New basket?", item.kind == "subscription"
                and ("Things paid " .. every(itemDays) .. " are sold on their own")
                or ("This basket is paid " .. every(days)),
                "Start over", "Keep") then return end
            till.clear(desk)
        end
        local entry = desk.cart[item.item_id] or { item_id = item.item_id,
            name = item.name, price = item.price, kind = item.kind,
            every_days = itemDays, quantity = 0 }
        entry.quantity = entry.quantity + 1
        desk.cart[item.item_id] = entry
    end

    -- The customer's screens ---------------------------------------------------------

    function till.paintOne(desk, screen)
        local width, height = screen.getSize()
        local mode, data = desk.view.mode, desk.view.data or {}
        local frame = desk.view.frame or 0
        local white, dark, quiet = ui.theme.ink, ui.theme.background, ui.theme.muted
        ui.clear(screen, dark)
        local middle = math.max(1, math.floor(height / 2))
        local function title(text, color)
            ui.fill(screen, 1, 1, width, math.min(height >= 11 and 3 or 1, height), color)
            ui.center(screen, height >= 11 and 2 or 1, ui.truncate(text,
                math.max(1, width - 2)), dark, color)
        end
        if mode == "idle" then
            -- The name as large as it goes, on a band that breathes.
            local band = height >= 11 and 6 or 3
            local top = math.max(1, middle - math.floor(band / 2) - 1)
            ui.fill(screen, 1, top, width, math.min(band, height), ACCENT)
            ui.centerBig(screen, top + math.floor((band - 2) / 2), desk.name, dark, ACCENT)
            if top + band + 1 <= height then
                ui.center(screen, top + band + 1, ui.truncate("Welcome", width), white, dark)
            end
            local dots = math.min(5, math.floor(width / 3))
            if top + band + 3 <= height then
                for dot = 1, dots do
                    ui.text(screen, math.floor(width / 2) - dots + dot * 2, top + band + 3, "\7",
                        dot == frame % dots + 1 and ACCENT or quiet, dark)
                end
            end
        elseif mode == "cart" then
            title(data.kind == "subscription" and ("Paid " .. every(data.every_days))
                or "Your order", ACCENT)
            local items = data.items or {}
            local first = height >= 11 and 5 or 2
            local foot = height >= 11 and 4 or 2
            local rows = math.max(1, height - foot - first + 1)
            local row = first
            for index = math.max(1, #items - rows + 1), #items do
                local item = items[index]
                local price = money(item.price * item.quantity)
                local priceX = math.max(3, width - #price)
                ui.text(screen, 2, row, ui.truncate(item.quantity .. "x " .. item.name,
                    math.max(1, priceX - 3)), white, dark)
                ui.text(screen, priceX, row, price, quiet, dark)
                row = row + 1
            end
            local total = money(data.total or 0)
            if height >= 11 and ui.bigWidth(ui.amount(data.total or 0, currency)) <= width - 9 then
                local big = ui.amount(data.total or 0, currency)
                ui.fill(screen, 1, height - 3, width, 4, ui.theme.panel)
                ui.text(screen, 2, height - 2, "Total", quiet, ui.theme.panel)
                ui.big(screen, width - ui.bigWidth(big), height - 2, big, white)
            else
                ui.fill(screen, 1, height, width, 1, ui.theme.panel)
                ui.text(screen, 2, height, "Total", white, ui.theme.panel)
                ui.text(screen, math.max(2, width - #total), height, total,
                    ui.theme.success, ui.theme.panel)
            end
        elseif mode == "nearby" then
            title("Foxy Pay", ACCENT)
            local y = ui.centerBig(screen, math.max(3, middle - 2), ui.amount(data.amount or 0,
                currency), white, dark)
            ui.center(screen, math.min(height, y + 1), ui.truncate(data.name or "Come closer",
                width - 2), ACCENT, dark)
            if y + 2 <= height then
                ui.center(screen, y + 2, ui.truncate("Check your Pocket", width), quiet, dark)
            end
        elseif mode == "code" then
            title("Type this in your bank", ACCENT)
            local code = tostring(data.code or "------")
            local y = ui.centerBig(screen, math.max(3, middle - 2), code, white, dark)
            ui.center(screen, math.min(height, y + 1), money(data.amount or 0)
                .. (data.kind == "subscription" and per(data.every_days) or ""), ACCENT, dark)
            if y + 2 <= height then
                ui.center(screen, y + 2, data.left or "", quiet, dark)
            end
        elseif mode == "paid" then
            ui.fill(screen, 1, 1, width, height, ui.theme.success)
            local y = ui.centerBig(screen, math.max(1, middle - 2), ui.amount(data.amount or 0,
                currency), dark, ui.theme.success)
            ui.center(screen, math.min(height, y + 1), data.kind == "subscription"
                and "Active" or "Paid", dark, ui.theme.success)
            if height >= 8 and y + 2 <= height then
                ui.center(screen, y + 2, ui.truncate("Thank you" .. (data.payer
                    and (", " .. data.payer) or ""), width - 2), dark, ui.theme.success)
            end
        else
            title("Not charged", ui.theme.danger)
            ui.center(screen, math.max(3, middle), "Nothing paid", white, dark)
        end
    end

    function till.paint(desk)
        for _, screen in ipairs(desk.screens) do pcall(till.paintOne, desk, screen) end
    end

    function till.show(desk, mode, data)
        desk.view = { mode = mode, data = data or {}, frame = 0 }
        till.paint(desk)
    end

    -- What the customer sees between sales: the basket, or the welcome.
    function till.resting(desk)
        local items, total, kind, days = till.basket(desk)
        if #items > 0 then
            desk.view.mode, desk.view.data = "cart", { items = items, total = total,
                kind = kind, every_days = days }
        elseif desk.view.mode ~= "idle" then
            desk.view.mode, desk.view.data = "idle", {}
        end
    end

    -- Taking the money ------------------------------------------------------------------

    function till.paid(desk, amount, payer, kind)
        till.show(desk, "paid", { amount = amount, payer = payer, kind = kind })
        local width, height = target.getSize()
        for step = 1, 4 do
            ui.clear(target, ui.theme.success)
            local y = ui.centerBig(target, math.floor(height / 2) - 2, ui.amount(amount, currency),
                colors.black, ui.theme.success)
            ui.center(target, y + 1, kind == "subscription" and "Active" or "Paid",
                colors.black, ui.theme.success)
            ui.center(target, y + 2, ui.truncate(payer or "Customer", width - 2),
                colors.black, ui.theme.success)
            if step % 2 == 0 then
                ui.center(target, y + 4, "\3", colors.black, ui.theme.success)
            end
            sleep(0.15)
        end
        ui.message(target, "success", kind == "subscription" and "Subscription on"
            or "Paid " .. money(amount), payer or "Customer", 1)
        till.clear(desk)
        till.show(desk, "idle")
    end

    function till.gone(desk, title, body)
        till.show(desk, "cancelled")
        ui.message(target, "warning", title, body, 1.4)
        till.show(desk, "idle")
    end

    function till.describe(items)
        local names = {}
        for index, item in ipairs(items) do
            if index <= 3 then names[#names + 1] = item.name end
        end
        return #names > 0 and table.concat(names, ", ") or "Sale"
    end

    -- Waits on a Foxy Pay offer to whoever is nearest, or the one customer
    -- this sale was rung up for. True once paid.
    function till.waitOffer(desk, offer, amount, kind)
        local frame = 0
        while running() do
            local waiting = offer.status == "offered" or offer.status == "claiming"
                or offer.status == "claimed"
            desk.view.frame = frame
            till.show(desk, "nearby", { amount = amount, name = offer.target_name })
            local scene = ui.callout(target, { color = offer.target_name and ACCENT
                or ui.theme.warning, big = ui.amount(amount, currency), frame = frame,
                kicker = offer.portable and "Sent to" or "Offered to",
                title = offer.target_name or (offer.status == "nobody_nearby"
                    and "Nobody nearby" or "Looking"),
                body = waiting and ("Waiting for their Pocket" .. (offer.distance and (", "
                    .. offer.distance .. " blocks away") or "")) or "Ask them to come closer.",
                no = { "cancel", "Cancel" } })
            local action = scene:wait({ tickRate = 0.6, flash = false })
            frame = frame + 1
            if action == "cancel" or action == "__terminate" then
                till.ask(desk, "PROXIMITY_CANCEL", { offer_id = offer.offer_id })
                if desk.customer and desk.customer.offer_id == offer.offer_id then
                    desk.customer = nil
                end
                till.gone(desk, "Cancelled", "Nothing was charged")
                return false
            end
            local polled = till.ask(desk, "PROXIMITY_STATUS", { offer_id = offer.offer_id })
            if polled then offer = polled.offer end
            if offer.status == "paid" then
                if desk.customer and desk.customer.offer_id == offer.offer_id then
                    desk.customer = nil
                end
                till.paid(desk, amount, offer.target_name, kind)
                return true
            end
            if offer.status == "expired" or offer.status == "cancelled" then
                desk.customer = nil
                till.gone(desk, "Sale ended", "They did not confirm")
                return false
            end
        end
        return false
    end

    -- A code for somebody who banks somewhere else: they type it into their
    -- bank's app. True once paid.
    function till.waitCode(desk, created, kind)
        local deadline = util.nowMs() + (tonumber(created.expires_at)
            and math.max(0, created.expires_at - util.nowMs()) or 300000)
        local frame = 0
        while running() do
            local seconds = math.max(0, math.floor((deadline - util.nowMs()) / 1000))
            local left = string.format("%d:%02d left", math.floor(seconds / 60), seconds % 60)
            desk.view.frame = frame
            till.show(desk, "code", { amount = created.amount, code = created.code,
                kind = kind, every_days = created.every_days, left = left })
            local scene = ui.callout(target, { color = ACCENT, big = created.code,
                kicker = "Typed in their bank", title = money(created.amount)
                    .. (kind == "subscription" and per(created.every_days) or ""),
                body = "Waiting" .. string.rep(".", frame % 4) .. string.rep(" ", 3 - frame % 4)
                    .. "  " .. left, no = { "cancel", "Cancel the code" } })
            local action = scene:wait({ tickRate = 0.6, flash = false })
            frame = frame + 1
            if action == "cancel" or action == "__terminate" then
                till.ask(desk, "CANCEL_CODE", { code = created.code })
                till.gone(desk, "Cancelled", "Nothing was charged")
                return false
            end
            local status = till.ask(desk, "CODE_STATUS", { code = created.code })
            if status and status.status == "paid" then
                till.paid(desk, created.amount, status.payer, status.kind or kind)
                return true
            end
            if (status and (status.status == "expired" or status.status == "cancelled"))
                or seconds <= 0 then
                till.gone(desk, "Code expired", "Nothing was charged")
                return false
            end
        end
        return false
    end

    -- Charge: the customer this sale was rung up for, or whoever is nearest
    -- with Foxy, or a code for another bank.
    function till.charge(desk)
        local items, total, kind, days = till.basket(desk)
        if total <= 0 then
            ui.message(target, "warning", "Nothing to charge", "Add something first", 1.2)
            return
        end
        local payload = { amount = total, items = items, purchase_type = kind,
            every_days = kind == "subscription" and days or nil,
            description = till.describe(items) }
        if desk.customer then
            payload.offer_id = desk.customer.offer_id
            local sent, err = till.ask(desk, "PROXIMITY_BILL", payload)
            if not sent then return failed("Not sent", err) end
            return till.waitOffer(desk, sent.offer, total, kind)
        end
        local how = choose("Charge " .. money(total), till.describe(items), {
            option("Foxy Pay", "nearby", "The nearest Pocket", colors.orange),
            option("Another bank", "code", "They type a pay code"),
        }, labelOf)
        if not how then return end
        if how.id == "nearby" then
            local position = type(api.position) == "function" and api.position()
            if not position then
                return failed("No GPS here", "Foxy Pay finds people with GPS anchors")
            end
            payload.position = position
            local created, err = till.ask(desk, "PROXIMITY_OFFER", payload)
            if not created then return failed("Not offered", err) end
            return till.waitOffer(desk, created.offer, total, kind)
        end
        local created, err = till.ask(desk, "CREATE_PAY_CODE", payload)
        if not created then return failed("No code", err) end
        return till.waitCode(desk, created, kind)
    end

    -- Portable: find the customer first, ring them up after. They say yes
    -- on their own Pocket, then again to pay.
    function till.findCustomer(desk)
        local position = type(api.position) == "function" and api.position()
        if not position then
            return failed("No GPS here", "Foxy Pay finds people with GPS anchors")
        end
        local created, err = till.ask(desk, "PROXIMITY_CLAIM", { position = position,
            description = "Sale at " .. desk.name })
        if not created then return failed("Cannot look", err) end
        local offer, frame = created.offer, 0
        while running() do
            local ready = offer.status == "claimed"
            local scene = ui.callout(target, { color = ready and ui.theme.success
                or offer.target_name and ui.avatarColor(offer.target_name) or ui.theme.warning,
                name = offer.target_name or "?", frame = not ready and frame or nil,
                kicker = ready and "Ready" or offer.target_name and "Asking" or "Looking",
                title = offer.target_name or "Nobody nearby", body = offer.target_name
                    and "They say yes on their Pocket, and you ring them up."
                    or "Ask them to come closer.", no = { "cancel", "Cancel" } })
            local action = scene:wait({ tickRate = 0.6, flash = false })
            frame = frame + 1
            if action == "cancel" or action == "__terminate" then
                till.ask(desk, "PROXIMITY_CANCEL", { offer_id = offer.offer_id })
                return
            end
            local polled = till.ask(desk, "PROXIMITY_STATUS", { offer_id = offer.offer_id })
            if not polled then return end
            offer = polled.offer
            if offer.status == "claimed" then
                desk.customer = offer
                ui.message(target, "success", "Customer ready",
                    tostring(offer.target_name), 1)
                return
            end
        end
    end

    -- Tools: what a kiosk's own tab held that still belongs at a till.
    function till.tools(desk)
        while running() do
            local items = {
                option("Another amount", "custom", "Not on the list"),
                option("Check a MyID", "myid", "Is it really them?", colors.lime),
                option("Customer screens", "screens", #desk.screens > 0 and (#desk.screens
                    .. " on") or "A colour monitor", colors.purple),
            }
            -- FoxyOS 14: from a Sell tab, Till mode is one tap away.
            if not desk.mode then table.insert(items, option("Till mode", "tillmode",
                "Full screen, for a counter", colors.yellow)) end
            local item = choose("Till", desk.name, items, labelOf)
            if not item then return end
            if item.id == "tillmode" then return "tillmode" end
            if item.id == "myid" then
                if ui.myIdVerifier then
                    ui.myIdVerifier(target, function(code)
                        return api.request("MYID_VERIFY", { code = code }, true)
                    end)
                end
            elseif item.id == "screens" then
                desk.screens = type(api.screens) == "function" and api.screens() or {}
                till.show(desk, "idle")
                ui.message(target, "info", #desk.screens .. " customer screens",
                    #desk.screens > 0 and "Showing the welcome"
                        or "Attach a colour monitor to this computer", 1.6)
            elseif item.id == "custom" then
                till.custom(desk)
                return
            end
        end
    end

    -- An amount typed in, sold once or daily.
    function till.custom(desk)
        local filled = ui.form(target, { title = "Another amount", submit = "Add it", fields = {
            { id = "amount", label = "Amount", kind = "number", maxLength = 10 },
            { id = "kind", label = "Paid", kind = "choice", options = {
                { id = "one_time", label = "Once" }, { id = "subscription", label = "Daily" } } } },
            check = function(values)
                local typed = util.roundMoney(tonumber(values.amount))
                if not typed or typed <= 0 then return "More than nothing", "amount" end
            end })
        if not filled then return end
        local amount = util.roundMoney(tonumber(filled.amount))
        local daily = filled.kind == "subscription"
        till.custom_count = (till.custom_count or 0) + 1
        till.add(desk, { item_id = "custom:" .. till.custom_count,
            name = daily and "Daily amount" or "Amount", price = amount,
            kind = daily and "subscription" or "one_time" })
    end

    -- The basket on its own, for a narrow screen.
    function till.basketSheet(desk)
        local state = { offset = 0 }
        while running() do
            local items, total, kind, days = till.basket(desk)
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Basket", kind == "subscription" and ("Paid " .. every(days))
                or "Paid once", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = items, top = 5, bottom = height - 6, pitch = 2, gap = 1,
                state = state, draw = function(item, index, y, room)
                    ui.text(target, 2, y, ui.truncate(item.name, room - 12), ui.theme.ink)
                    local count = tostring(item.quantity)
                    scene:button("less:" .. index, room - 9, y, 3, 1, "-",
                        { background = ui.theme.panel })
                    ui.text(target, room - 4 - #count, y, count, ui.theme.ink)
                    scene:button("more:" .. index, room - 3, y, 3, 1, "+",
                        { background = ACCENT, foreground = colors.black })
                end })
            if #items == 0 then
                ui.empty(target, 5, height - 6, "The basket is empty", "Tap what they are buying.")
            end
            local sum = ui.amount(total, currency)
            ui.text(target, 2, height - 4, "Total", ui.theme.muted)
            ui.big(target, width - ui.bigWidth(sum), height - 4, sum, ui.theme.ink)
            scene:button("clear", 2, height - 1, 9, 2, "Clear",
                { background = ui.theme.panel, foreground = ui.theme.danger,
                    disabled = #items == 0 })
            scene:button("back", 12, height - 1, width - 12, 2, "Done",
                { background = ACCENT, foreground = colors.black })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "clear" and ui.confirm(target, "Clear basket?",
                "Everything comes out", "Clear", "Keep") then
                till.clear(desk)
            end
            local less = tonumber(action and action:match("^less:(%d+)$"))
            local more = tonumber(action and action:match("^more:(%d+)$"))
            local item = items[less or more or 0]
            if item then
                local entry = desk.cart[item.item_id]
                entry.quantity = entry.quantity + (more and 1 or -1)
                if entry.quantity <= 0 then desk.cart[item.item_id] = nil end
            end
            till.resting(desk)
            till.paint(desk)
        end
    end

    local CATEGORIES = { { "favorites", "Favs" }, { "items", "Items" },
        { "subs", "Subs" } }

    -- The tab itself.
    -- Leaving Till mode is the owner's to do: it asks for the PIN, so a
    -- customer at a standing till cannot walk off with the Pocket behind it.
    function till.leave()
        if type(api.pin) == "function" then return api.pin("Leave till mode") == true end
        return ui.confirm(target, "Leave till mode?", "Back to the Company app",
            "Leave", "Stay")
    end

    -- `tillMode`: FoxyOS 14. The till fills the screen with no tabs, keeps
    -- the Pocket from locking while it is open, and asks for the PIN to
    -- leave. Without it, Sell is a tab like the others and the Pocket locks
    -- as it always does.
    -- FoxyOS 18: Till mode runs on the Pocket Desktop only, which gives the
    -- till the whole screen and keeps it there (api.desktop.kiosk).
    local sellPage
    local function sellLoop(company, tillMode)
        local desk, err = till.start(company)
        while running() and not desk do
            local width = target.getSize()
            ui.clear(target)
            local _, height = target.getSize()
            ui.header(target, company.name, tillMode and "Till mode" or "Sell",
                util.formatClock())
            local scene = ui.scene(target)
            ui.empty(target, 5, height - 3, "Not a till yet", tostring(err
                or "The Bank is not answering") .. ". The Bank Server needs FoxyOS 13 or newer.")
            if tillMode then
                backButton(scene)
            else
                ui.tabBar(scene, target, COMPANY_TABS, "sell", ACCENT)
            end
            local action = scene:wait()
            if action == "home" or action == "back" or action == "__terminate" then
                return "home"
            end
            if action and action:match("^tab:") then return action end
        end
        till.refresh(desk)
        till.show(desk, "idle")
        desk.mode = tillMode
        local ticks = 0
        while running() do
            -- Till mode keeps the Pocket awake: a till at a counter is used
            -- by customers, not its owner, and locking it would hide it.
            if tillMode and type(ui.noteActivity) == "function" then
                ui.noteActivity()
            end
            local width, height = target.getSize()
            local wide = width >= 40
            local items, total, kind, days = till.basket(desk)
            local shelf = till.shelf(desk)
            local bottom = tillMode and height or ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, desk.name, desk.customer
                and ("For " .. tostring(desk.customer.target_name))
                or tillMode and "Till mode"
                or #desk.screens > 0 and (#desk.screens .. (#desk.screens == 1
                    and " customer screen" or " customer screens")) or "Till",
                util.formatClock())
            local scene = ui.scene(target)
            if tillMode then
                scene:action("exit", "Exit", { background = ui.theme.panel,
                    foreground = ui.theme.ink })
            else
                scene:action("tools", "More", { background = ui.theme.panel,
                    foreground = ui.theme.ink })
            end

            -- The receipt: a column on a wide screen, a bar on a narrow one.
            local shelfX, shelfWidth = 2, width - 2
            local sum = ui.amount(total, currency)
            if wide then
                local receiptWidth = math.max(18, math.min(24, math.floor(width * 0.4)))
                shelfX, shelfWidth = receiptWidth + 4, width - receiptWidth - 4
                ui.fill(target, 1, 4, receiptWidth + 2, bottom - 3, ui.theme.panel)
                ui.text(target, 2, 5, desk.customer and ui.truncate(
                    tostring(desk.customer.target_name), receiptWidth - 10)
                    or "Basket", desk.customer and ui.theme.success or ui.theme.ink,
                    ui.theme.panel)
                scene:button("customer", receiptWidth - 7, 5, 10, 1,
                    desk.customer and "Drop" or "Customer", { background = ui.theme.panel,
                        foreground = desk.customer and ui.theme.danger or ACCENT })
                local rows = bottom - 13
                local first = math.max(1, #items - rows + 1)
                for index = first, #items do
                    local item = items[index]
                    local y = 7 + index - first
                    local price = money(item.price * item.quantity)
                    ui.text(target, 2, y, ui.truncate(item.quantity .. "x " .. item.name,
                        receiptWidth - #price - 1), ui.theme.ink, ui.theme.panel)
                    ui.text(target, receiptWidth - #price + 2, y, price, ui.theme.muted,
                        ui.theme.panel)
                    -- One fewer: the line itself is the button.
                    scene:hotspot("less:" .. index, 2, y, receiptWidth, 1)
                end
                if #items == 0 then
                    ui.wrappedText(target, 2, 7, "Tap what they are buying. Tap it here to take"
                        .. " one off.", receiptWidth, 4, ui.theme.muted, ui.theme.panel)
                end
                ui.text(target, 2, bottom - 5, kind == "subscription"
                    and ("Total" .. per(days, true)) or "Total", ui.theme.muted, ui.theme.panel)
                if ui.bigWidth(sum) <= receiptWidth - 8 then
                    ui.big(target, receiptWidth + 2 - ui.bigWidth(sum), bottom - 5, sum,
                        ui.theme.ink)
                else
                    ui.text(target, receiptWidth + 2 - #sum, bottom - 5, sum, ui.theme.ink,
                        ui.theme.panel)
                end
                scene:button("clear", 2, bottom - 1, 7, 2, "Clear",
                    { background = ui.theme.background, foreground = #items > 0
                        and ui.theme.danger or ui.theme.muted, disabled = #items == 0 })
                scene:button("charge", 10, bottom - 1, receiptWidth - 8, 2, "Charge",
                    { background = ui.theme.success, foreground = colors.black,
                      disabled = total <= 0 })
            end

            -- What to show, then what there is of it.
            local x = shelfX
            for _, entry in ipairs(CATEGORIES) do
                local active = desk.category == entry[1]
                if active then ui.fill(target, x, 5, #entry[2] + 2, 1, ACCENT) end
                ui.text(target, x + 1, 5, entry[2], active and colors.black or ui.theme.muted,
                    active and ACCENT or nil)
                scene:hotspot("cat:" .. entry[1], x, 5, #entry[2] + 2, 1)
                x = x + #entry[2] + 3
            end
            if tillMode then
                scene:button("tools", shelfX + shelfWidth - 6, 5, 6, 1, "More",
                    { background = ui.theme.background, foreground = ui.theme.accent })
            end
            local function priceOf(product)
                return money(product.price) .. (product.kind == "subscription"
                    and per(product.every_days, true) or "")
            end
            local function inBasket(product)
                return desk.cart[product.item_id] and desk.cart[product.item_id].quantity or 0
            end
            local shelfBottom = wide and bottom or bottom - 4
            if #shelf == 0 then
                local words = desk.category == "favorites" and { "No favourites",
                    "Switch some on, under Items." } or desk.category == "subs"
                    and { "No subscriptions", "Add one, under Items." }
                    or { "Nothing to sell yet", "Add it, under Items." }
                local y = math.floor((7 + shelfBottom) / 2)
                ui.text(target, shelfX + math.max(0, math.floor((shelfWidth - #words[1]) / 2)), y,
                    words[1], ui.theme.ink)
                ui.text(target, shelfX + math.max(0, math.floor((shelfWidth - #words[2]) / 2)),
                    y + 1, ui.truncate(words[2], shelfWidth), ui.theme.muted)
            elseif wide then
                -- Tiles, as many across as read well.
                local columns = math.max(2, math.floor((shelfWidth + 1) / 16))
                local tileWidth = math.floor((shelfWidth - (columns - 1)) / columns)
                local rows = math.max(1, math.floor((shelfBottom - 6) / 4))
                local perPage = rows * columns
                local pages = math.max(1, math.ceil(#shelf / perPage))
                desk.page = math.max(1, math.min(desk.page, pages))
                for slot = 1, perPage do
                    local index = (desk.page - 1) * perPage + slot
                    local product = shelf[index]
                    if not product then break end
                    local count = inBasket(product)
                    local label = ui.truncate(product.name, tileWidth - 2) .. "\n"
                        .. ui.truncate(priceOf(product) .. (count > 0 and ("  x" .. count) or ""),
                            tileWidth - 2)
                    scene:button("product:" .. index, shelfX + (slot - 1) % columns
                        * (tileWidth + 1), 7 + math.floor((slot - 1) / columns) * 4, tileWidth, 3,
                        label, { background = count > 0 and ACCENT
                                or product.kind == "subscription" and colors.purple
                                or ui.theme.panel,
                            foreground = count > 0 and colors.black or ui.theme.ink })
                end
                if pages > 1 then
                    scene:button("prev", shelfX + shelfWidth - 10, shelfBottom, 4, 1, "\17",
                        { background = ui.theme.panel, disabled = desk.page <= 1 })
                    ui.text(target, shelfX + shelfWidth - 5, shelfBottom, tostring(desk.page),
                        ui.theme.muted)
                    scene:button("next", shelfX + shelfWidth - 4, shelfBottom, 4, 1, "\16",
                        { background = ui.theme.panel, disabled = desk.page >= pages })
                end
            else
                -- On a Pocket, a list: a name is worth more than a tile.
                desk.list = desk.list or { offset = 0 }
                scene:list({ items = shelf, top = 7, bottom = shelfBottom, pitch = 2, gap = 1,
                    state = desk.list, draw = function(product, index, y, room)
                        local count = inBasket(product)
                        scene:row("product:" .. index, 2, y, room - 2, { slim = true,
                            title = (count > 0 and (count .. "x ") or "") .. product.name,
                            right = priceOf(product), rightInk = count > 0 and ACCENT
                                or ui.theme.muted, mark = count > 0 and ACCENT
                                or product.kind == "subscription" and colors.purple
                                or ui.theme.panel, ink = count > 0 and ACCENT or nil })
                    end })
                local count = 0
                for _, item in ipairs(items) do count = count + item.quantity end
                ui.text(target, 2, bottom - 2, ui.truncate(desk.customer and
                    tostring(desk.customer.target_name) or count == 0 and "Tap to add"
                    or (count .. (count == 1 and " item" or " items")), width - 13), desk.customer
                    and ui.theme.success or ui.theme.muted)
                scene:button("customer", width - 10, bottom - 2, 10, 1,
                    desk.customer and "Drop" or "Customer", { background = ui.theme.background,
                        foreground = desk.customer and ui.theme.danger or ACCENT })
                scene:button("basket", 2, bottom - 1, 9, 2, "Basket",
                    { background = ui.theme.panel, disabled = count == 0 })
                scene:button("charge", 12, bottom - 1, width - 12, 2,
                    total > 0 and ("Charge " .. sum) or "Charge",
                    { background = ui.theme.success, foreground = colors.black,
                      disabled = total <= 0 })
            end
            if not tillMode then
                ui.tabBar(scene, target, COMPANY_TABS, "sell", ACCENT)
            end
            till.resting(desk)
            desk.view.frame = ticks
            till.paint(desk)

            local action = scene:wait({ tickRate = 0.5, flash = false })
            -- In Till mode the only way out is Exit, and the PIN. Even a
            -- terminate asks: a keyboard at the counter is the customer's too.
            if tillMode and (action == "exit" or action == "__terminate") then
                if till.leave() then action = "home" else action = nil end
            end
            if action == "home" or action == "__terminate"
                or (action and action:match("^tab:")) then
                -- Leaving the till lets go of a customer it found, rather
                -- than leave them waiting on their Pocket until it times out.
                if desk.customer then
                    till.ask(desk, "PROXIMITY_CANCEL", { offer_id = desk.customer.offer_id })
                    desk.customer = nil
                end
                till.show(desk, "idle")
                return action:match("^tab:") and action or "home"
            end
            if action == "__tick" then
                ticks = ticks + 1
                if ticks % 60 == 0 then till.refresh(desk) end
            elseif action == "charge" then
                till.charge(desk)
            elseif action == "customer" then
                if desk.customer then
                    if ui.confirm(target, "Drop customer?", "Let "
                        .. tostring(desk.customer.target_name) .. " go", "Drop", "Keep") then
                        till.ask(desk, "PROXIMITY_CANCEL",
                            { offer_id = desk.customer.offer_id })
                        desk.customer = nil
                    end
                else
                    till.findCustomer(desk)
                end
            elseif action == "basket" then
                till.basketSheet(desk)
            elseif action == "clear" then
                till.clear(desk)
            elseif action == "tools" then
                if till.tools(desk) == "tillmode" then
                    -- Till mode on top of the tab; back here once it is left.
                    sellPage(company, true)
                    till.show(desk, "idle")
                end
            elseif action == "prev" then
                desk.page = desk.page - 1
            elseif action == "next" then
                desk.page = desk.page + 1
            else
                local category = action and action:match("^cat:(.+)$")
                local productIndex = tonumber(action and action:match("^product:(%d+)$"))
                local less = tonumber(action and action:match("^less:(%d+)$"))
                if category then
                    desk.category, desk.page, desk.list = category, 1, nil
                elseif productIndex and shelf[productIndex] then
                    local product = shelf[productIndex]
                    till.add(desk, { item_id = product.item_id, name = product.name,
                        price = product.price, kind = product.kind == "subscription"
                            and "subscription" or "one_time", every_days = product.every_days })
                elseif less and items[less] then
                    local entry = desk.cart[items[less].item_id]
                    entry.quantity = entry.quantity - 1
                    if entry.quantity <= 0 then desk.cart[items[less].item_id] = nil end
                end
            end
        end
        return "home"
    end

    -- Company Money --------------------------------------------------------------

    local KINDS = { sale = "Till", store = "Store", casino = "CCG Casino", ads = "Ad breaks",
        giveaway = "Giveaway", radio_plus = "Radio+", pay = "Paid", added = "Put in",
        refund = "Refund" }

    local function moneyPage(company)
        local state = { offset = 0 }
        while running() do
            local held, err = ask("COMPANY_MONEY", { company_id = company.company_id })
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Company Money", company.name, util.formatClock())
            local scene = ui.scene(target)
            if held then
                ui.big(target, 2, 5, ui.amount(held.balance, currency), held.balance < 0
                    and ui.theme.danger or ui.theme.ink)
                local facts = held.loan > 0 and (money(held.loan)
                    .. " loan, paid back first") or held.reserved > 0
                    and (money(held.reserved) .. " held for giveaways")
                    or held.radio_plus and ("Radio+ to day " .. tostring(
                        held.radio_plus.next_charge_day) .. (held.radio_plus.cancelled
                            and ", then off" or "")) or "All of it is free to use"
                ui.text(target, 2, 7, ui.truncate(facts, width - 2), held.loan > 0
                    and ui.theme.warning or ui.theme.muted)
                scene:list({ items = held.log, top = 9, bottom = bottom - 4, pitch = 1,
                    state = state, draw = function(entry, _, y, room)
                        local amount = (entry.amount >= 0 and "+" or "") .. money(entry.amount)
                        ui.text(target, 2, y, ui.truncate((KINDS[entry.kind] or entry.kind)
                            .. " " .. (entry.label or ""), room - 3 - #amount), ui.theme.ink)
                        ui.text(target, room - #amount, y, amount, entry.amount >= 0
                            and ui.theme.success or ui.theme.danger)
                    end })
                if #held.log == 0 then
                    ui.empty(target, 9, bottom - 4, "Nothing in or out yet", "Sales, casino wins"
                        .. " and ad breaks show here.")
                end
                local half = math.floor((width - 3) / 2)
                scene:button("pay", 2, bottom - 2, half, 2, "Pay out", { background = ACCENT,
                    foreground = colors.black })
                scene:button("add", 3 + half, bottom - 2, width - 3 - half, 2, "Put in",
                    { background = ui.theme.panel })
            else
                ui.empty(target, 5, bottom, "Offline", tostring(err
                    or "The Bank is not answering."))
            end
            ui.tabBar(scene, target, COMPANY_TABS, "money", ACCENT)
            local action = scene:wait()
            if action == "pay" or action == "add" then
                local paying = action == "pay"
                local fields = {
                    { id = "amount", label = "How much", kind = "number", maxLength = 9 },
                    { id = "pin", label = "Your PIN", kind = "integer", mask = true,
                        maxLength = 4, minLength = 4 },
                }
                if paying then
                    table.insert(fields, 1, { id = "to", label = "Pay who",
                        placeholder = "A Foxy name", maxLength = 20, minLength = 2 })
                end
                local done
                local filled = ui.form(target, { title = paying and "Pay out" or "Put in",
                    hint = paying and (money(held.free) .. " free") or "From your account",
                    submit = paying and "Pay" or "Put in", fields = fields,
                    check = function(values)
                        local amount = tonumber(values.amount)
                        if not amount or amount <= 0 then return "How much?", "amount" end
                        local why
                        done, why = ask(paying and "COMPANY_MONEY_PAY" or "COMPANY_MONEY_ADD",
                            { company_id = company.company_id, to = values.to, amount = amount,
                                pin = values.pin })
                        if not done then return why or "The Bank is not answering" end
                    end })
                if filled then
                    ui.message(target, "success", paying and ("Paid " .. done.to) or "Put in",
                        money(tonumber(filled.amount)), 1.2)
                end
            else
                return action
            end
        end
    end

    local function companyScreen(company, first)
        local tab = first or "sell"
        while running() do
            local switched
            if tab == "sell" then
                switched = sellPage(company)
            elseif tab == "store" then
                switched = storePage(company)
            elseif tab == "discounts" then
                switched = discountsPage(company)
            elseif tab == "money" then
                switched = moneyPage(company)
            else
                switched = productsPage(company)
            end
            local nextTab = type(switched) == "string"
                and switched:match("^tab:(.+)$")
            if not nextTab then return end
            tab = nextTab
        end
    end

    -- Your companies ---------------------------------------------------------------

    local function startCompany()
        local made
        if not ui.form(target, { title = "New company", submit = "Start it", fields = {
            { id = "name", label = "Its name", maxLength = 28, minLength = 2 } },
            check = function(values)
                local err
                made, err = ask("COMPANY_CREATE", { company_name = values.name })
                if not made then return err or "The Bank is not answering" end
            end }) then return nil end
        ui.message(target, "success", "Company started", made.company.name,
            1.4)
        return made.company
    end

    local function companiesPage()
        local state = { offset = 0 }
        while running() do
            local listed, err = ask("COMPANY_LIST")
            local companies = listed and listed.companies or {}
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Companies", listed and (#companies .. " yours")
                or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = companies, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(company, index, y, room)
                    scene:row("company:" .. index, 2, y, room - 2, { avatar = company.name,
                        title = company.name, detail = company.products
                            .. (company.products == 1 and " item, " or " items, ")
                            .. (company.open and "store open" or "store closed"), right = "\16" })
                end })
            if #companies == 0 then
                ui.empty(target, 5, bottom, listed and "Start a company" or "Offline",
                    listed and "Sell at your own till, in the Shop app and at pickup points."
                        or tostring(err or "The Bank is not answering."))
            end
            if listed then
                scene:action("start", "+ New", { background = ACCENT, foreground = colors.black })
            end
            ui.tabBar(scene, target, TABS, "companies", ACCENT)
            local action = scene:wait()
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            if action == "start" then
                local made = startCompany()
                if made then companyScreen(made) end
            else
                local index = tonumber(action
                    and action:match("^company:(%d+)$"))
                if index and companies[index] then
                    companyScreen(companies[index])
                end
            end
        end
        return "home"
    end

    -- Delivery Mode --------------------------------------------------------------------

    -- Which way, roughly: north is -z in Minecraft, east is +x.
    local function heading(dx, dz)
        local ns = dz < -math.abs(dx) / 2 and "N"
            or dz > math.abs(dx) / 2 and "S" or ""
        local ew = dx > math.abs(dz) / 2 and "E"
            or dx < -math.abs(dz) / 2 and "W" or ""
        return ns .. ew
    end

    local function howFar(delivery)
        local here = api.position and api.position()
        if not here or not delivery.x or not delivery.z then return nil end
        local dx, dz = delivery.x - here.x, delivery.z - here.z
        local distance = math.floor(math.sqrt(dx * dx + dz * dz) + 0.5)
        if distance <= 3 then return "You are here" end
        return distance .. " blocks " .. heading(dx, dz)
    end

    local function where(delivery)
        return tostring(delivery.x) .. " " .. tostring(delivery.y) .. " "
            .. tostring(delivery.z)
    end

    local function onTheRoad()
        local listed = ask("COMPANY_LIST")
        if not listed then return nil end
        local orders = {}
        for _, company in ipairs(listed.companies or {}) do
            local out = ask("DELIVERY_OUT", { company_id = company.company_id })
            for _, order in ipairs(out and out.orders or {}) do
                orders[#orders + 1] = order
            end
        end
        table.sort(orders, function(a, b) return a.order_id < b.order_id end)
        return orders, #(listed.companies or {})
    end

    local function deliveryScreen(order)
        local delivery = order.delivery or {}
        local pickup = delivery.kind == "pickup"
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, tostring(order.buyer_name), order.order_id .. ", "
                .. tostring(order.company_name), util.formatClock())
            local far = howFar(delivery)
            ui.box(target, 2, 5, width - 2, 5, pickup and colors.purple or ACCENT)
            local back = pickup and colors.purple or ACCENT
            local ink = ui.inkOn(back)
            ui.text(target, 4, 5, ui.truncate(pickup and "Delivery code"
                or tostring(delivery.label or "Home"), width - 6), ink, back)
            if pickup then
                ui.big(target, 4, 6, tostring(order.delivery_code or "?"), ink)
                ui.text(target, 4, 9, ui.truncate("At " .. tostring(
                    delivery.point_name), width - 6), ink, back)
            else
                ui.text(target, 4, 7, ui.truncate(where(delivery), width - 6), ink, back)
                ui.text(target, 4, 9, ui.truncate(far or "No GPS here", width - 6), ink, back)
            end
            local lines = order.lines or {}
            for index, line in ipairs(lines) do
                if index > 3 then break end
                local last = index == 3 and #lines > 3
                ui.text(target, 2, 10 + index, ui.truncate(last and ("and " .. (#lines - 2)
                    .. " more") or (line.quantity .. "x " .. line.name), width - 2), ui.theme.ink)
            end
            local scene = ui.scene(target)
            if pickup then
                ui.wrappedText(target, 2, 15, (far and (far .. ". ") or "") .. "Type the code at"
                    .. " the pickup point, and put the parcel in its chest.", width - 2,
                    3, ui.theme.muted)
            else
                scene:button("done", 2, height - 3, width - 2, 2, "Delivered",
                    { background = ui.theme.success, foreground = colors.black })
            end
            backButton(scene)
            local action = scene:wait({ tickRate = 2 })
            if action == "back" or action == "__terminate" then return end
            if action == "done" then
                local filled = ui.form(target, { title = "Delivered?", hint =
                    tostring(order.buyer_name) .. " is told", submit = "It is there",
                    cancel = "Not yet", fields = { { id = "note", label = "A note for them",
                        placeholder = "Left by the door", maxLength = 40, lines = 2,
                        optional = true } }, check = function(values)
                        local finished, err = ask("DELIVERY_DONE", {
                            company_id = order.company_id, order_id = order.order_id,
                            note = values.note })
                        if not finished then return err or "The Bank is not answering" end
                    end })
                if filled then
                    ui.message(target, "success", "Delivered",
                        tostring(order.buyer_name) .. " has been told", 1.4)
                    return
                end
            end
        end
    end

    local function deliveryPage()
        local state = { offset = 0 }
        while running() do
            local orders, owned = onTheRoad()
            local bottom = ui.contentBottom(target)
            local list = orders or {}
            ui.clear(target)
            ui.header(target, "Delivery", orders and (#list
                .. " to deliver") or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = list, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(order, index, y, room)
                    local delivery = order.delivery or {}
                    local pickup = delivery.kind == "pickup"
                    scene:row("order:" .. index, 2, y, room - 2, {
                        title = tostring(order.buyer_name), right = "\16",
                        detail = pickup and ("Code " .. tostring(order.delivery_code) .. ", "
                            .. tostring(delivery.point_name)) or ("To " .. where(delivery)),
                        mark = pickup and colors.purple or ACCENT })
                end })
            if #list == 0 then
                ui.empty(target, 5, bottom, not orders and "Offline" or owned == 0
                    and "No company yet" or "Nothing to deliver", not orders
                    and "The Bank is not answering. Trying again." or owned == 0
                    and "Start one on the Companies tab." or "Orders come here when a Delivery"
                        .. " Terminal sends them out.")
            end
            ui.tabBar(scene, target, TABS, "delivery", ACCENT)
            local action = scene:wait({ tickRate = 5 })
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            local index = tonumber(action and action:match("^order:(%d+)$"))
            if index and list[index] then deliveryScreen(list[index]) end
        end
        return "home"
    end

    sellPage = function(company, tillMode)
        if not tillMode then return sellLoop(company, false) end
        local desktop = api.desktop
        if not (desktop and desktop.kiosk) then
            ui.message(target, "warning", "Till mode", "It needs the Pocket Desktop:"
                .. " on a computer, turn it on in Settings", 2.6)
            return "home"
        end
        desktop.kiosk(true)
        local ok, result = pcall(sellLoop, company, true)
        desktop.kiosk(false)
        if not ok then error(result, 0) end
        return result
    end

    -- Till mode, FoxyOS 14 --------------------------------------------------------------

    -- The till this device last sold at, or the only company there is.
    local function lastTill(companies)
        local kept = type(api.load) == "function" and api.load() or {}
        local pick = #companies == 1 and companies[1] or nil
        for _, company in ipairs(companies) do
            if company.company_id == kept.last then pick = company end
        end
        return pick
    end

    local function tillPage()
        while running() do
            local listed, err = ask("COMPANY_LIST")
            local companies = listed and listed.companies or {}
            local pick = lastTill(companies)
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Till mode", pick and pick.name
                or "Your till, full screen", util.formatClock())
            local scene = ui.scene(target)
            local bottom = ui.contentBottom(target)
            -- FoxyOS 18: on the Pocket Desktop, and nowhere else.
            local words = #companies == 0 and (listed and "Start a company first, on Companies."
                or tostring(err or "The Bank is not answering."))
                or api.desktop and "The till fills the screen and stays awake. Leaving asks for"
                    .. " your PIN, and every colour monitor faces the customer."
                or "It runs on the Pocket Desktop: on a computer, turn that on in Settings."
            ui.empty(target, 5, bottom - 4, #companies == 0 and (listed and "No company yet"
                or "Offline") or api.desktop and "A till for your counter"
                or "Not on a Pocket", words)
            if #companies > 0 then
                if pick then
                    if #companies > 1 then
                        scene:button("other", 2, bottom - 4, width - 2, 1, "Another company",
                            { background = ui.theme.background, foreground = ui.theme.accent })
                    end
                    scene:button("start", 2, bottom - 2, width - 2, 2, "Start till mode",
                        { background = colors.lime, foreground = colors.black,
                            disabled = not api.desktop })
                else
                    scene:button("other", 2, bottom - 2, width - 2, 2, "Choose a company",
                        { background = colors.lime, foreground = colors.black })
                end
            end
            ui.tabBar(scene, target, TABS, "till", ACCENT)
            local action = scene:wait()
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            if action == "start" and pick then
                sellPage(pick, true)
            elseif action == "other" then
                local chosen = choose("Till mode", "Which company?", companies,
                    function(company) return company.name end)
                if chosen then sellPage(chosen, true) end
            end
        end
        return "home"
    end

    -- Starting -----------------------------------------------------------------------

    local wanted = type(api.action) == "function" and api.action() or nil
    -- FoxyOS 13: Point of Sale opens the till this device last sold at, or
    -- the only company there is. FoxyOS 14: Till mode does the same, full
    -- screen. A standing computer opens straight onto it.
    if wanted == "sell" or wanted == "till" then
        local listed = ask("COMPANY_LIST")
        local pick = lastTill(listed and listed.companies or {})
        if pick and wanted == "till" then
            sellPage(pick, true)
        elseif pick then
            companyScreen(pick, "sell")
        end
    end
    local tab = wanted == "delivery" and "delivery"
        or (wanted == "till" and "till") or "companies"
    while running() do
        local switched
        if tab == "delivery" then
            switched = deliveryPage()
        elseif tab == "till" then
            switched = tillPage()
        else
            switched = companiesPage()
        end
        local nextTab = type(switched) == "string"
            and switched:match("^tab:(.+)$")
        if not nextTab then return end
        tab = nextTab
    end
end
