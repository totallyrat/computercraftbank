-- PUMPE APP: INVT
-- PUMPE APP ICON: cccccccc/c000000c/c000000c/c00cc00c/c000000c/cccccccc
-- PUMPE APP ACTION: feed | What's on | Events you can go to
-- PUMPE APP ACTION: new | New event | Invite people to something
-- PUMPE APP ACTION: tickets | My INVT tickets | The tickets you hold
--
-- INVT, by Foxy, FoxyOS 14: invitations and small events. A party among
-- friends, a café's quiz night -- one price (free is a price), a number of
-- spots, and no queue. The Tickets app is still there for the big ones.
--
-- A public event is in everybody's feed; a private one reaches only the
-- people its host invited, as friends or by FoxMail address. Up to ten
-- tickets an account, and yours are behind the ticket at the top of the
-- feed. You sign in with Foxy; the Bank keeps the events and moves the
-- money, from the buyer straight to the host.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local money = api.money
    local PINK, DEEP, PAPER = colors.pink, colors.magenta, colors.white

    local TABS = { { id = "feed", label = "Events" }, { id = "tickets", label = "Tickets" } }

    local function running() return api.running() end
    local function backButton(scene)
        scene:button("back", 1, scene.height, 8, 1, "< Back", { background = ui.theme.background })
    end
    local function ask(action, payload)
        return api.request(action, payload or {}, true)
    end
    local function failed(title, err)
        ui.message(target, "error", title, err or "The Bank is not answering", 1.8)
    end
    local function pause(seconds)
        if type(sleep) == "function" then sleep(seconds) end
    end
    local function when(event)
        return "Day " .. tostring(event.day) .. "  " .. tostring(event.time)
    end
    local function price(event)
        return (event.price or 0) > 0 and money(event.price) or "Free"
    end

    -- Shapes ---------------------------------------------------------------------------

    -- A ticket: paper with a notch either side and a perforated stub on the
    -- right.
    local function ticket(x, y, width, height, color)
        ui.box(target, x, y, width, height, color)
        local middle = y + math.floor(height / 2)
        ui.fill(target, x, middle, 1, 1, ui.theme.background)
        ui.fill(target, x + width - 1, middle, 1, 1, ui.theme.background)
        for row = y, y + height - 1 do
            ui.text(target, x + width - 6, row, "\149", color == PAPER and colors.lightGray
                or DEEP, color)
        end
    end

    -- A leaf off a calendar: the day it is on, in four columns and two rows.
    local function leaf(x, y, event, color)
        ui.fill(target, x, y, 5, 1, color)
        ui.fill(target, x, y + 1, 5, 1, PAPER)
        ui.text(target, x + 1, y, "DAY", ui.inkOn(color), color)
        local day = tostring(event.day):sub(-5)
        ui.text(target, x + math.floor((5 - #day + 1) / 2), y + 1, day, colors.black, PAPER)
    end

    -- An envelope opens, and INVT comes out of it.
    local function intro()
        local width, height = target.getSize()
        local left, envelopeWidth = math.floor(width / 2) - 7, 15
        for step = 1, 4 do
            ui.clear(target)
            local y = height - step * 3 + 1
            ui.fill(target, left, y, envelopeWidth, math.min(6, height - y + 1), PINK)
            for row = 0, math.min(2, height - y) do
                ui.fill(target, left + row, y + row, envelopeWidth - row * 2, 1, DEEP)
            end
            pause(0.04)
        end
        local base = height - 12
        for step = 1, 3 do
            ui.fill(target, left + 2, base - step * 2, envelopeWidth - 4, step * 2, PAPER)
            pause(0.05)
        end
        ui.center(target, base - 4, "INVT", DEEP, PAPER)
        pause(0.25)
    end

    -- A blank ticket `rows` tall rising from the bottom of the screen to
    -- `top`; whatever is written on it lands once it is there.
    local function rise(top, rows)
        local width, height = target.getSize()
        for step = 1, 4 do
            ui.clear(target)
            local y = math.max(top, height - math.floor((height - top) * step / 4))
            ticket(2, y, width - 2, math.min(rows, height - y + 1), PAPER)
            pause(0.03)
        end
    end

    -- A stamp landing on whatever is on the screen.
    local function stamp(word, color)
        local width, height = target.getSize()
        local middle = math.floor(height / 2)
        for step = 1, 2 do
            local inset = 3 - step
            ui.fill(target, 3 + inset, middle - 2 + inset, width - 4 - inset * 2,
                5 - inset * 2, color)
            pause(0.05)
        end
        ui.fill(target, 5, middle - 1, width - 8, 3, PAPER)
        ui.center(target, middle, word, color, PAPER)
        pause(0.5)
    end

    -- One list of choices. Returns the chosen item, or nil.
    local function pick(title, subtitle, items, draw)
        local state = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, title, subtitle, util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = items, top = 5, bottom = height - 2, pitch = 3, gap = 1,
                state = state, draw = function(item, index, y, room)
                    scene:row("pick:" .. index, 2, y, room - 2, draw(item))
                end })
            if #items == 0 then ui.empty(target, 5, height - 2, "Nobody here yet") end
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return nil end
            local index = tonumber(action and action:match("^pick:(%d+)$"))
            if index and items[index] then return items[index] end
        end
    end

    -- Your tickets: the drawer ---------------------------------------------------------

    local function ticketScreen(item)
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Ticket", "Show it at the door", util.formatClock())
            ticket(2, 5, width - 2, 11, PAPER)
            local room = width - 11
            local lines = ui.wrap(item.title, room)
            for index = 1, math.min(2, #lines) do
                ui.text(target, 4, 5 + index, ui.truncate(lines[index], room), colors.black, PAPER)
            end
            ui.text(target, 4, 8, ui.truncate(when(item), room), colors.gray, PAPER)
            ui.big(target, 4, 10, item.code, item.used and colors.lightGray or DEEP)
            ui.text(target, 4, 13, ui.truncate("By " .. tostring(item.host_name), room),
                colors.gray, PAPER)
            ui.text(target, 4, 14, item.used and "Checked in" or "Good for one", item.used
                and colors.red or colors.gray, PAPER)
            local scene = ui.scene(target)
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
        end
    end

    local function ticketsPage()
        local state = { offset = 0 }
        while running() do
            local got, err = ask("INVT_TICKETS")
            local tickets = got and got.tickets or {}
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Your tickets", got and (#tickets .. (#tickets == 1 and " ticket"
                or " tickets")) or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = tickets, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(item, index, y, room)
                    ticket(2, y, room - 2, 2, item.used and colors.lightGray or PAPER)
                    ui.text(target, 4, y, ui.truncate(item.title, room - 12), colors.black,
                        item.used and colors.lightGray or PAPER)
                    ui.text(target, 4, y + 1, ui.truncate(when(item), room - 12), colors.gray,
                        item.used and colors.lightGray or PAPER)
                    ui.text(target, room - 4, y, item.code:sub(1, 3), DEEP, item.used
                        and colors.lightGray or PAPER)
                    ui.text(target, room - 4, y + 1, item.code:sub(4, 6), DEEP, item.used
                        and colors.lightGray or PAPER)
                    scene:hotspot("ticket:" .. index, 2, y, room - 2, 2)
                end })
            if #tickets == 0 then
                ui.empty(target, 5, bottom, got and "No tickets yet" or "Offline", got
                    and "Find something to go to, under Events." or tostring(err
                        or "The Bank is not answering."))
            end
            ui.tabBar(scene, target, TABS, "tickets", PINK)
            local action = scene:wait({ tickRate = 10 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then return action end
            local index = tonumber(action and action:match("^ticket:(%d+)$"))
            if index and tickets[index] then ticketScreen(tickets[index]) end
        end
    end

    -- Getting tickets ------------------------------------------------------------------

    -- How many, then the PIN when it costs something. A ticket prints out of
    -- a slot when it works.
    local function getTickets(event)
        local room = math.min((event.limit or 10) - (event.mine or 0), event.left or 0)
        if room <= 0 then
            return ui.message(target, "warning", event.left == 0 and "Full" or "That's the most",
                event.left == 0 and "No spots left" or "Ten tickets an account", 1.4)
        end
        local count = 1
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "How many?", event.title, util.formatClock())
            local number = tostring(count)
            ui.big(target, math.floor((width - ui.bigWidth(number, 2)) / 2) + 1, 7, number,
                ui.theme.ink, 2)
            ui.center(target, 12, (event.price or 0) > 0
                and (money(event.price * count) .. " to " .. tostring(event.host_name))
                or "Free", ui.theme.ink)
            ui.center(target, 13, "Up to " .. room, ui.theme.muted)
            local scene = ui.scene(target)
            scene:button("less", 2, 7, 5, 3, "-", { background = ui.theme.panel,
                disabled = count <= 1 })
            scene:button("more", width - 5, 7, 5, 3, "+", { background = PINK,
                foreground = colors.black, disabled = count >= room })
            scene:button("go", 2, height - 2, width - 2, 2, (event.price or 0) > 0
                and ("Pay " .. money(event.price * count)) or "I'm going",
                { background = PINK, foreground = colors.black })
            backButton(scene)
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "less" then count = count - 1
            elseif action == "more" then count = count + 1
            elseif action == "go" then
                local done, err
                if (event.price or 0) > 0 then
                    local pin = ui.pin(target, "Pay " .. money(event.price * count), true)
                    if not pin then return end
                    done, err = ask("INVT_BUY", { invt_id = event.invt_id,
                        quantity = count, pin = pin })
                else
                    done, err = ask("INVT_JOIN", { invt_id = event.invt_id,
                        quantity = count })
                end
                if not done then return failed("Not this time", err) end
                -- Out of the slot, one after another.
                local slot = math.floor(height / 2) - 4
                ui.clear(target)
                ui.fill(target, 3, slot, width - 4, 1, colors.gray)
                for step = 1, 6 do
                    ticket(4, slot + 1, width - 6, step, PAPER)
                    pause(0.04)
                end
                ui.text(target, 6, slot + 3, "You're going", DEEP, PAPER)
                ui.text(target, 6, slot + 4, count .. (count == 1 and " ticket" or " tickets"),
                    colors.gray, PAPER)
                pause(0.6)
                ui.message(target, "success", "You're going!", event.title, 1.2)
                return true
            end
        end
    end

    -- Hosting ---------------------------------------------------------------------------

    local function invite(event)
        local listed = ask("INVT_FRIENDS")
        local already = {}
        for _, item in ipairs(event.invites or {}) do already[item.account_id] = true end
        local choices = { { mail = true, name = "By FoxMail address" } }
        for _, friend in ipairs(listed and listed.friends or {}) do
            if not already[friend.account_id] then choices[#choices + 1] = friend end
        end
        local who = pick("Invite", event.title, choices, function(item)
            return item.mail and { title = item.name, detail = "Not a friend yet",
                mark = PINK, right = "+" } or { title = item.name, detail = "Friend",
                avatar = item.name, right = "+" }
        end)
        if not who then return end
        local sent
        if who.mail then
            if not ui.form(target, { title = "Invite", hint = event.title, submit = "Invite",
                fields = { { id = "address", label = "Their FoxMail", mode = "email",
                    placeholder = "name@foxy.com", maxLength = 40, minLength = 3 } },
                check = function(values)
                    local err
                    sent, err = ask("INVT_INVITE", { invt_id = event.invt_id,
                        address = values.address })
                    if not sent then return err or "The Bank is not answering" end
                end }) then return end
        else
            local err
            sent, err = ask("INVT_INVITE", { invt_id = event.invt_id,
                account_id = who.account_id })
            if not sent then return failed("Not invited", err) end
        end
        stamp("INVITED", DEEP)
        ui.message(target, "success", "Invited", sent.invited.name
            .. (sent.invited.mailed and " (mailed)" or ""), 1.2)
        return sent.event
    end

    local function checkIn(event)
        while running() do
            local name
            if not ui.form(target, { title = "Check in", hint = event.title, submit = "Check",
                cancel = "Done", fields = { { id = "code", label = "Code on their ticket",
                    kind = "code", maxLength = 6, minLength = 6 } }, check = function(values)
                    local answer, err = ask("INVT_CHECKIN", { invt_id = event.invt_id,
                        code = values.code })
                    if not answer then return err or "The Bank is not answering" end
                    if not answer.valid then
                        return answer.already and (tostring(answer.name) .. " is already in")
                            or "Not a ticket for this"
                    end
                    name = answer.name
                end }) then return end
            stamp("WELCOME", colors.green)
            ui.message(target, "success", "Checked in", name, 1.2)
        end
    end

    local function guests(event)
        local list = {}
        for _, guest in ipairs(event.guests or {}) do
            list[#list + 1] = { title = guest.name, avatar = guest.name, detail = "Going",
                right = guest.count > 1 and (guest.count .. " tickets") or "1 ticket" }
        end
        for _, invited in ipairs(event.invites or {}) do
            if not invited.going then
                list[#list + 1] = { title = invited.name, avatar = invited.name,
                    color = ui.theme.panel, detail = "Invited" }
            end
        end
        pick("Guests", event.taken .. " of " .. event.spots .. " spots", list,
            function(item) return item end)
    end

    -- An event -------------------------------------------------------------------------

    local function eventPage(id)
        local slide = true
        while running() do
            local got, err = ask("INVT_EVENT", { invt_id = id })
            if not got then return failed("Cannot open it", err) end
            local event = got.event
            local width, height = target.getSize()
            local room = width - 11
            if slide then
                rise(5, 7)
                slide = false
            end
            ui.clear(target)
            ui.header(target, "By " .. tostring(event.host_name), (event.public and "Public, "
                or "Private, ") .. (event.left > 0 and (event.left .. " left") or "full"),
                util.formatClock())
            ticket(2, 5, width - 2, 7, PAPER)
            local lines = ui.wrap(event.title, room)
            for index = 1, math.min(2, #lines) do
                ui.text(target, 4, 5 + index, ui.truncate(lines[index], room), colors.black, PAPER)
            end
            ui.text(target, 4, 9, ui.truncate(when(event), room), colors.gray, PAPER)
            local away = util.eventCountdown(event.day, event.time)
            ui.text(target, 4, 10, ui.truncate((away:match("^%d") and "In " or "") .. away, room),
                DEEP, PAPER)
            local cost = price(event)
            ui.text(target, width - 5, 8, ui.truncate(cost, 4), DEEP, PAPER)
            local scene = ui.scene(target)
            ui.wrappedText(target, 2, 13, event.description ~= "" and event.description
                or "Nothing more about it.", width - 2, event.host and 2 or 3, ui.theme.muted)
            if (event.mine or 0) > 0 and not event.host then
                ui.center(target, 16, "You have " .. event.mine
                    .. (event.mine == 1 and " ticket" or " tickets"), PINK)
            end
            if event.host then
                scene:action("invite", "Invite", { background = PINK, foreground = colors.black })
                scene:row("guests", 2, 16, width - 2, { slim = true, title = "Guests", mark = PINK,
                    right = event.taken .. " of " .. event.spots .. " \16" })
                scene:row("checkin", 2, 17, width - 2, { slim = true, title = "Check in tickets",
                    mark = ui.theme.success, right = "\16" })
                scene:row("cancel", 2, 18, width - 2, { slim = true, title = "Cancel it",
                    mark = ui.theme.danger, ink = ui.theme.danger })
            else
                local full = event.left <= 0 or (event.mine or 0) >= (event.limit or 10)
                scene:button("get", 2, height - 2, width - 2, 2, event.left <= 0 and "Full"
                    or (event.mine or 0) >= (event.limit or 10) and "You have the most"
                    or (event.price or 0) > 0 and ("Get tickets, " .. price(event))
                    or "I'm going", { background = PINK, foreground = colors.black,
                        disabled = full })
            end
            backButton(scene)
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            if action == "get" then
                getTickets(event)
            elseif action == "invite" then
                invite(event)
            elseif action == "guests" then
                guests(event)
            elseif action == "checkin" then
                checkIn(event)
            elseif action == "cancel" then
                if ui.confirm(target, "Cancel it?", (event.price or 0) > 0
                    and "Everybody who paid gets it back from you" or "Everybody is told",
                    "Cancel", "Keep") then
                    local done, cancelError = ask("INVT_CANCEL", { invt_id = event.invt_id })
                    if done then
                        ui.message(target, "success", "Cancelled", done.refunded > 0
                            and ("Refunded " .. money(done.refunded)) or event.title, 1.4)
                        return
                    end
                    failed("Not cancelled", cancelError)
                end
            end
        end
    end

    -- Making one: a ticket rises, and you fill it in -------------------------------------

    -- "1830", "830" and "18:30" are all half past six in the evening.
    local function clock(typed)
        local raw = tostring(typed):gsub("[^%d]", "")
        if #raw == 3 then raw = "0" .. raw end
        if #raw ~= 4 then return nil end
        local hour, minute = tonumber(raw:sub(1, 2)), tonumber(raw:sub(3, 4))
        if hour > 23 or minute > 59 then return nil end
        return raw:sub(1, 2) .. ":" .. raw:sub(3, 4)
    end

    local function create()
        rise(4, 12)
        local made
        local filled = ui.form(target, { title = "New event", submit = "Send it out", fields = {
            { id = "title", label = "What is it", maxLength = 30, minLength = 2 },
            { id = "day", label = "Day", kind = "integer", maxLength = 6,
                placeholder = "Today is " .. util.ingameDay() },
            { id = "time", label = "Time", mode = "number", maxLength = 5, value = "1800",
                placeholder = "Like 1830" },
            { id = "about", label = "About it", maxLength = 120, lines = 3, optional = true,
                placeholder = "Where, what to bring" },
            { id = "spots", label = "Spots", kind = "integer", maxLength = 3, value = "10" },
            { id = "price", label = "Price", kind = "number", maxLength = 7, optional = true,
                placeholder = "Free" },
            { id = "who", label = "Who sees it", kind = "choice", options = {
                { id = "public", label = "Everybody" }, { id = "private", label = "Invited" } } },
        }, check = function(values)
            local time = clock(values.time)
            if not time then return "A time, like 1830", "time" end
            local err
            made, err = ask("INVT_CREATE", { title = values.title, day = tonumber(values.day),
                time = time, description = values.about, spots = tonumber(values.spots) or 10,
                price = tonumber(values.price) or 0, public = values.who == "public" })
            if not made then return err or "The Bank is not answering" end
        end })
        if not filled then return end
        stamp(filled.who == "public" and "POSTED" or "CREATED", DEEP)
        if filled.who ~= "public" then
            ui.message(target, "info", "Private", "Now invite people", 1.2)
        end
        return eventPage(made.event.invt_id)
    end

    -- The feed --------------------------------------------------------------------------

    local function feed()
        local state = { offset = 0 }
        while running() do
            local got, err = ask("INVT_FEED")
            local events = got and got.events or {}
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "INVT", got and (#events .. (#events == 1 and " event"
                or " events")) or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = events, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(event, index, y, room)
                    leaf(2, y, event, event.public and PINK or DEEP)
                    local tag = event.host and "Yours" or (event.mine or 0) > 0 and "Going"
                        or event.left <= 0 and "Full" or price(event)
                    scene:row("event:" .. index, 8, y, room - 8, { title = event.title,
                        detail = tostring(event.time) .. ", " .. tostring(event.host_name),
                        right = tag, rightInk = (event.host or (event.mine or 0) > 0) and PINK
                            or ui.theme.muted })
                    scene:hotspot("event:" .. index, 2, y, 6, 2)
                end })
            if #events == 0 then
                ui.empty(target, 5, bottom, got and "Nothing on yet" or "Offline", got
                    and "Start something: a party, a quiz, a game night." or tostring(err
                        or "The Bank is not answering."))
            end
            scene:action("new", "+ New", { background = PINK, foreground = colors.black })
            ui.tabBar(scene, target, TABS, "feed", PINK)
            local action = scene:wait({ tickRate = 10 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then return action end
            if action == "new" then
                create()
            else
                local index = tonumber(action and action:match("^event:(%d+)$"))
                if index and events[index] then
                    eventPage(events[index].invt_id)
                end
            end
        end
    end

    -- Starting ---------------------------------------------------------------------------

    intro()
    local me = type(api.login) == "function"
        and api.login({ name = "INVT", scopes = { "friends" } }) or nil
    while running() and not me do
        local scene = ui.callout(target, { color = PINK, big = "INVT", title = "Events, by anybody",
            body = "Sign in with Foxy: hosts see your name, and you can invite your friends.",
            yes = { "login", "Sign in with Foxy", colors.orange }, no = { "back", "Not now" } })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
        me = api.login({ name = "INVT", scopes = { "friends" } })
    end
    local wanted = type(api.action) == "function" and api.action() or nil
    if wanted == "new" then create() end
    local tab = wanted == "tickets" and "tickets" or "feed"
    while running() do
        local switched = tab == "tickets" and ticketsPage() or tab == "feed" and feed() or nil
        tab = type(switched) == "string" and switched:match("^tab:(.+)$")
        if not tab then return end
    end
end
