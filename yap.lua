-- PUMPE APP: Yap!
-- PUMPE APP ICON: 90000009/90099009/90099009/90000009/90099009/99099999
-- PUMPE APP ACTION: feed | Yap! feed | What everybody is saying
-- PUMPE APP ACTION: chat | Yap! chats | Private messages, behind your PIN
-- PUMPE APP ACTION: map | Yap Map | Where your friends are
--
-- Yap!, by Foxy, FoxyOS 16. Yap and Yap Chat were two apps somebody had to
-- publish; this is one, and every Pocket has it.
--
--   Feed  posts, likes and replies, friends before everybody else
--   Chat  private messages between friends. The tab is behind your PIN,
--         and a message you have read is gone a day later, on both Pockets
--   Map   not a map: your friends' coordinates, when they are in a
--         Coordinate Zone -- somewhere the GPS Anchors can place their
--         Pocket. Only friends who use Yap!, and Hide me takes you off
--
-- Signing up takes your Foxy ID and a VerCode: Foxy sends one to Messages,
-- and the notification it comes with has Paste.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local request = api.request

    local FEED, CHAT, MAP = colors.cyan, colors.magenta, colors.lime
    local FRIEND = colors.lime
    local MAX_POST, MAX_REPLY, MAX_MESSAGE = 140, 100, 120
    local KEEP_DAYS = 1

    local function running() return api.running() end
    local function pause(seconds)
        if type(sleep) == "function" then sleep(seconds) end
    end
    local function ask(action, payload)
        return request(action, payload or {}, true)
    end
    local function plural(count, one, many)
        return count .. " " .. (count == 1 and one or many)
    end

    -- Animations -------------------------------------------------------------------------

    -- A speech bubble, with its tail at the bottom left.
    local function bubble(x, y, width, height, color)
        ui.fill(target, x, y, width, height, color)
        ui.fill(target, x, y, 1, 1, ui.theme.background)
        ui.fill(target, x + width - 1, y, 1, 1, ui.theme.background)
        ui.fill(target, x + width - 1, y + height - 1, 1, 1, ui.theme.background)
        ui.fill(target, x + 1, y + height, 2, 1, color)
        ui.fill(target, x + 1, y + height + 1, 1, 1, color)
    end

    -- Three typing dots, the bubble they become, and Yap! written in it.
    local function intro()
        local width, height = target.getSize()
        local middle = math.floor(height / 2) - 1
        ui.clear(target)
        for dot = 1, 3 do
            ui.text(target, math.floor(width / 2) - 4 + dot * 2, middle, "o",
                FEED, ui.theme.background)
            pause(0.08)
        end
        for step = 1, 3 do
            local bubbleWidth = 6 + step * 4
            bubble(math.floor((width - bubbleWidth) / 2) + 1, middle - step + 1,
                bubbleWidth, step * 2 - 1 + 1, FEED)
            pause(0.05)
        end
        local word = "Yap!"
        local left = math.floor((width - #word) / 2) + 1
        for index = 1, #word do
            ui.text(target, left + index - 1, middle, word:sub(index, index),
                colors.black, FEED)
            pause(0.06)
        end
        ui.center(target, middle + 7, "by Foxy", ui.theme.muted, ui.theme.background)
        pause(0.35)
    end

    -- Switching tabs: the tab's colour sweeps across under the header.
    local function sweep(color)
        local width = target.getSize()
        for column = 1, width, 4 do
            ui.fill(target, column, 4, math.min(4, width - column + 1), 1, color)
            pause(0.012)
        end
    end

    -- A like: a heart that pops, then settles.
    local function heart(x, y)
        for _, mark in ipairs({ ".", "o", "<3", "<3!", "<3" }) do
            ui.fill(target, x, y, 3, 1, ui.theme.background)
            ui.text(target, x, y, mark, colors.red, ui.theme.background)
            pause(0.05)
        end
    end

    -- Posting: the yap rises up the screen as a bubble and is gone.
    local function liftOff(body)
        local width, height = target.getSize()
        local line = ui.truncate(body, width - 6)
        for y = height - 4, 4, -3 do
            ui.clear(target)
            bubble(2, y, width - 2, 2, FEED)
            ui.text(target, 4, y, line, colors.black, FEED)
            pause(0.04)
        end
        ui.clear(target)
        ui.center(target, math.floor(height / 2), "Yapped!", FEED)
        pause(0.3)
    end

    -- The Chat tab's lock: a shackle that lifts.
    local function unlock()
        local width, height = target.getSize()
        local x, y = math.floor(width / 2) - 2, math.floor(height / 2) - 2
        for lift = 0, 2 do
            ui.clear(target)
            ui.fill(target, x, y + 2, 6, 3, CHAT)
            ui.text(target, x + 1, y - lift, "/  \\", CHAT, ui.theme.background)
            ui.text(target, x + 1, y + 1 - lift, "|", CHAT, ui.theme.background)
            if lift == 0 then
                ui.text(target, x + 4, y + 1, "|", CHAT, ui.theme.background)
            end
            ui.text(target, x + 2, y + 3, "**", colors.black, CHAT)
            pause(0.07)
        end
    end

    -- Yap Map: rings spreading out from the middle, like a ping going out.
    local function ping()
        local width, height = target.getSize()
        local cx, cy = width / 2, height / 2
        for radius = 1, 4 do
            for y = 4, height - 3 do
                for x = 1, width do
                    local dx, dy = x - cx, (y - cy) * 1.5
                    local d = math.sqrt(dx * dx + dy * dy)
                    if math.abs(d - radius * 3) < 0.7 then
                        ui.fill(target, x, y, 1, 1, MAP)
                    end
                end
            end
            pause(0.05)
        end
    end

    -- A stamp landing in the middle of the screen.
    local function stamp(word, color)
        local width, height = target.getSize()
        local middle = math.floor(height / 2)
        for inset = 2, 0, -1 do
            ui.fill(target, 3 + inset, middle - 2 + inset, width - 4 - inset * 2,
                5 - inset * 2, color)
            pause(0.05)
        end
        ui.center(target, middle, word, colors.black, color)
        pause(0.45)
    end

    -- Signing in, and signing up ------------------------------------------------------------

    intro()
    local me = type(api.login) == "function"
        and api.login({ name = "Yap!", scopes = { "friends" } }) or nil
    while running() and not me do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Yap!", nil, util.formatClock())
        bubble(math.floor(width / 2) - 5, 5, 12, 3, FEED)
        ui.center(target, 6, "Yap!", colors.black, FEED)
        ui.empty(target, 10, height - 4, "Say it out loud", "Your Foxy name on what you post, and"
            .. " your friends for Chat and Yap Map.")
        local scene = ui.scene(target)
        scene:button("login", 2, height - 2, width - 2, 2, "Sign in with Foxy",
            { background = colors.orange, foreground = colors.black })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
        me = api.login({ name = "Yap!", scopes = { "friends" } })
    end
    if not me then return end

    -- Signing up the first time on this Pocket: a VerCode, from Foxy.
    local saved = type(api.load) == "function" and api.load() or {}
    saved.verified = type(saved.verified) == "table" and saved.verified or {}
    local needsCode = type(api.vercode) == "table" and not saved.verified[me.account_id]
    while running() and needsCode do
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "Yap!", "Sign up", util.formatClock())
        bubble(2, 5, width - 2, 3, FEED)
        ui.text(target, 4, 6, ui.truncate("Hi " .. tostring(me.name), width - 6),
            colors.black, FEED)
        ui.empty(target, 10, height - 4, "One code and you're in", "Foxy sends six digits to"
            .. " Messages. Tap Paste on it, or type it.")
        local scene = ui.scene(target)
        scene:button("send", 2, height - 2, width - 2, 2, "Send my code",
            { background = FEED, foreground = colors.black })
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        local action = scene:wait()
        if action == "back" or action == "__terminate" then return end
        local ok, err = api.vercode.ask("Yap! code")
        if ok then
            saved.verified[me.account_id] = true
            api.save(saved)
            needsCode = false
            stamp("Welcome to Yap!", FEED)
        elseif err then
            ui.message(target, "error", "Not signed up", err, 1.6)
        end
    end

    local friendSet = {}
    for _, friend in ipairs(me.friends or {}) do friendSet[friend.account_id] = true end

    -- Feed ------------------------------------------------------------------------------------

    local function loadFeed()
        local listed = ask("APP_DATA_LIST", { collection = "posts", limit = 40 })
        local mates, others = {}, {}
        -- The Bank hands them back newest first; friends (and you) go on top.
        for _, post in ipairs(listed and listed.records or {}) do
            if friendSet[post.author_id] or post.author_id == me.account_id then
                mates[#mates + 1] = post
            else
                others[#others + 1] = post
            end
        end
        for _, post in ipairs(others) do mates[#mates + 1] = post end
        return mates, listed ~= nil
    end

    local function bodyOf(record)
        return tostring(record.data and record.data.body or "")
    end

    -- Writing one: the page is the text, and it says how much is left.
    local function compose()
        local field = ui.field({ maxLength = MAX_POST, placeholder = "What's happening?",
            mode = "text", focused = true })
        while running() do
            local width, height = target.getSize()
            local typed = util.trim(field.value) ~= ""
            ui.clear(target)
            ui.header(target, "New yap", nil, util.formatClock())
            local scene = ui.scene(target)
            scene:action("post", "Yap", { background = typed and FEED or ui.theme.panel,
                foreground = typed and colors.black or ui.theme.muted })
            ui.avatar(target, 2, 5, me.name)
            ui.text(target, 6, 5, ui.truncate(tostring(me.name), width - 7), ui.theme.ink)
            local tall = ui.fieldHeight(field, width - 5, height - 10)
            scene:field("body", field, 2, 7 + tall, width - 2, height - 10, true)
            local left = tostring(MAX_POST - #field.value)
            ui.text(target, width - #left, 5, left, #field.value > MAX_POST - 20
                and ui.theme.warning or ui.theme.muted)
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 0.5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "back" or action == "__terminate" then return false end
            if (action == "post" or action == "submit:body") and typed then
                local body = util.trim(field.value)
                local posted, err = ask("APP_DATA_PUT", { collection = "posts",
                    data = { body = body } })
                if posted then
                    liftOff(body)
                    return true
                end
                ui.message(target, "error", "Not posted", err, 1.6)
            end
        end
        return false
    end

    -- When it was said: the time today, the day before that.
    local function when(record)
        if record.created_day == util.ingameDay() then return tostring(record.created_time or "") end
        return "day " .. tostring(record.created_day or "?")
    end

    -- How many rows a post takes in the feed.
    local function postLines(post, width, most)
        local lines = ui.wrap(bodyOf(post), width - 5)
        if #lines > most then
            while #lines > most do table.remove(lines) end
            lines[most] = lines[most]:sub(1, width - 7) .. ".."
        end
        return lines
    end

    -- A post: a face, a name, what they said, and its likes under it.
    local function drawPost(post, x, y, width, most)
        local mate = friendSet[post.author_id]
        local lines = postLines(post, width, most)
        local time = when(post)
        ui.avatar(target, x, y, post.author_name)
        ui.text(target, x + 4, y, ui.truncate(tostring(post.author_name), width - 6 - #time),
            mate and FRIEND or ui.theme.ink)
        ui.text(target, x + width - #time, y, time, ui.theme.muted)
        for index, line in ipairs(lines) do ui.text(target, x + 4, y + index, line, ui.theme.ink) end
        ui.text(target, x + 4, y + #lines + 1, "\3 " .. (post.reactions or 0),
            post.reacted and colors.red or ui.theme.muted)
        return #lines + 2
    end

    local function postScreen(post)
        local back, more = 0, false
        local field = ui.field({ maxLength = MAX_REPLY, placeholder = "Reply", mode = "text" })
        field.auto = true
        local replies, stale = {}, true
        while running() do
            local width, height = target.getSize()
            if stale then
                local listed = ask("APP_DATA_LIST",
                    { collection = "comments", parent = post.id, limit = 40 })
                replies, stale = listed and listed.records or replies, false
            end
            ui.clear(target)
            ui.header(target, "Yap", tostring(post.author_name) .. ", " .. when(post),
                util.formatClock())
            local scene = ui.scene(target)
            if post.mine then
                scene:action("delete", "Delete", { background = ui.theme.panel,
                    foreground = ui.theme.danger })
            end
            local tall = drawPost(post, 2, 5, width - 2, 5)
            scene:hotspot("like", 5, 5 + tall - 1, 8, 1)
            local count = plural(#replies, "reply", "replies")
            ui.text(target, width - #count, 5 + tall - 1, count, ui.theme.muted)
            local floor = scene:composer(field, { color = FEED, lines = 3 })
            local list = {}
            -- Oldest first, like a chat: the newest is right over the box.
            for index = #replies, 1, -1 do
                local reply = replies[index]
                list[#list + 1] = { mine = reply.mine, lines = ui.wrap(bodyOf(reply), width - 10),
                    background = reply.mine and FEED or nil,
                    by = not reply.mine and reply.author_name or nil,
                    byInk = friendSet[reply.author_id] and FRIEND or nil }
            end
            if #list == 0 then
                ui.empty(target, 6 + tall, floor, "No replies yet", nil)
            else
                more = ui.bubbles(scene, list, 6 + tall, floor, back)
            end
            scene:button("back", 1, height, 8, 1, "< Feed", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 0.5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "back" or action == "__terminate" then return end
            if action == "__tick" and field.clock % 10 == 9 and ui.typingPause() == 0 then
                stale = true
            elseif action == "like" then
                local toggled = ask("APP_DATA_REACT",
                    { collection = "posts", id = post.id, on = not post.reacted })
                if toggled then
                    if not post.reacted then heart(6, 5 + tall - 1) end
                    post = toggled.record
                end
            elseif action == "send" or action == "submit:message" then
                local body = util.trim(field.value)
                if body ~= "" then
                    local added, err = ask("APP_DATA_PUT", { collection = "comments",
                        parent = post.id, data = { body = body } })
                    if added then
                        field.value, field.cursor, field.top = "", 0, 1
                        back, stale = 0, true
                    else
                        ui.message(target, "error", "Not sent", err, 1.6)
                    end
                end
            elseif action == "older" then
                if more then back = math.min(#replies - 1, back + 1) end
            elseif action == "newer" then back = math.max(0, back - 1)
            elseif action == "delete" and ui.confirm(target, "Delete this yap?",
                "It goes for everybody.", "Delete", "Keep") then
                ask("APP_DATA_DELETE", { collection = "posts", id = post.id })
                return
            end
        end
    end

    local function feedPage(tabs)
        local feed, reached = loadFeed()
        local first = 1
        sweep(FEED)
        while running() do
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            first = math.max(1, math.min(first, math.max(1, #feed)))
            ui.clear(target)
            ui.header(target, "Yap!", reached and plural(#feed, "yap", "yaps")
                or "Offline", util.formatClock())
            local scene = ui.scene(target)
            scene:action("new", "+ Yap", { background = FEED, foreground = colors.black })
            local y, last = 5, first - 1
            for index = first, #feed do
                local post = feed[index]
                local tall = #postLines(post, width - 2, 3) + 2
                if y + tall - 1 > bottom then break end
                drawPost(post, 2, y, width - 2, 3)
                scene:hotspot("post:" .. index, 2, y, width - 2, tall - 1)
                scene:hotspot("like:" .. index, 5, y + tall - 1, 8, 1)
                y, last = y + tall + 1, index
            end
            if #feed == 0 then
                ui.empty(target, 5, bottom, reached and "Nothing here yet"
                    or "Cannot reach the Bank", reached and "Say the first thing." or nil)
            end
            -- The wheel, or the arrows at the edge, one yap at a time.
            if first > 1 then
                ui.text(target, width, 5, "\30", FEED)
                scene:hotspot("prev", width, 4, 1, 3)
            end
            if last < #feed then
                ui.text(target, width, bottom, "\31", FEED)
                scene:hotspot("next", width, bottom - 2, 1, 3)
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 15 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "new" then
                if compose() then
                    feed, reached = loadFeed()
                    first = 1
                end
            elseif action == "prev" then first = first - 1
            elseif action == "next" then first = first + 1
            elseif action == "__tick" then
                feed, reached = loadFeed()
            else
                local liked = tonumber((action or ""):match("^like:(%d+)$"))
                local index = tonumber((action or ""):match("^post:(%d+)$"))
                if liked and feed[liked] then
                    local toggled = ask("APP_DATA_REACT", { collection = "posts",
                        id = feed[liked].id, on = not feed[liked].reacted })
                    if toggled then feed[liked] = toggled.record end
                elseif index and feed[index] then
                    postScreen(feed[index])
                    feed, reached = loadFeed()
                end
            end
        end
    end

    -- Chat ------------------------------------------------------------------------------------

    -- One collection per pair, named from the two account ids: short, and
    -- the same from both sides.
    local function threadFor(friendId)
        local a, b = me.account_id, friendId
        if a > b then a, b = b, a end
        return "dm" .. util.checksum(a .. "|" .. b)
    end

    local function loadThread(friendId)
        local listed = ask("APP_DATA_LIST", { collection = threadFor(friendId), limit = 40 })
        local records, ordered = listed and listed.records or {}, {}
        for index = #records, 1, -1 do ordered[#ordered + 1] = records[index] end
        return ordered
    end

    -- Reading is what starts the one-day clock.
    local function markRead(friendId, messages)
        local unread = {}
        for _, message in ipairs(messages) do
            if not message.mine and not message.read then unread[#unread + 1] = message.id end
        end
        if #unread == 0 then return false end
        ask("APP_DATA_READ", { collection = threadFor(friendId), ids = unread })
        return true
    end

    local function conversation(friend)
        local back, more = 0, false
        local field = ui.field({ maxLength = MAX_MESSAGE, placeholder = "Message",
            mode = "text" })
        field.auto = true
        local messages, stale = {}, true
        while running() do
            local width, height = target.getSize()
            if stale then
                messages, stale = loadThread(friend.account_id), false
                if markRead(friend.account_id, messages) then
                    messages = loadThread(friend.account_id)
                end
            end
            ui.clear(target)
            ui.header(target, tostring(friend.name), "Gone a day later",
                util.formatClock())
            local scene = ui.scene(target)
            scene:action("call", "Call", { background = ui.theme.panel, foreground = CHAT })
            local floor = scene:composer(field, { color = CHAT })
            local list = {}
            for index, message in ipairs(messages) do
                list[index] = { mine = message.mine, lines = ui.wrap(bodyOf(message), width - 10),
                    background = message.mine and CHAT or nil }
            end
            if #list == 0 then
                ui.empty(target, 5, floor, "Nothing here", "Messages you have read disappear a"
                    .. " day later, on both Pockets.")
            else
                more = ui.bubbles(scene, list, 5, floor, back)
            end
            scene:button("back", 1, height, 10, 1, "< Chats",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 0.5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "back" or action == "__terminate" then return end
            if action == "__tick" and field.clock % 8 == 7 and ui.typingPause() == 0 then
                stale = true
            elseif action == "send" or action == "submit:message" then
                local body = util.trim(field.value)
                if body ~= "" then
                    local sent, err = ask("APP_DATA_PUT", {
                        collection = threadFor(friend.account_id), data = { body = body },
                        -- Two people can ever read it, and it goes a day
                        -- after it has been read.
                        audience = { me.account_id, friend.account_id },
                        expire_after_days = KEEP_DAYS,
                    })
                    if sent then
                        field.value, field.cursor, field.top = "", 0, 1
                        back, stale = 0, true
                        -- Their Pocket shows it only if they let Yap! notify them.
                        api.notifications.send({ account_id = friend.account_id,
                            title = tostring(me.name), body = ui.truncate(body, 60) })
                    else
                        ui.message(target, "error", "Not sent", err, 1.6)
                    end
                end
            elseif action == "call" then
                api.call({ account_id = friend.account_id, name = friend.name })
            elseif action == "older" then
                if more then back = math.min(#messages - 1, back + 1) end
            elseif action == "newer" then back = math.max(0, back - 1)
            end
        end
    end

    local unlocked = false
    local function chatPage(tabs)
        if not unlocked then
            -- The whole tab is behind your PIN, once each time Yap! opens.
            if not api.pin("Unlock Yap! Chat") then return "tab:feed" end
            unlocked = true
            unlock()
            api.notifications.ask()
        end
        sweep(CHAT)
        local friends, state = me.friends or {}, { offset = 0 }
        while running() do
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            ui.clear(target)
            ui.header(target, "Yap! Chat", plural(#friends, "friend", "friends"),
                util.formatClock())
            local scene = ui.scene(target)
            if #friends == 0 then
                ui.empty(target, 5, bottom, "No friends yet", "Add some in the Friends app and"
                    .. " they turn up here.")
            end
            scene:list({ items = friends, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(friend, _, y, room)
                    local thread = loadThread(friend.account_id)
                    local last, unread = thread[#thread], 0
                    for _, message in ipairs(thread) do
                        if not message.mine and not message.read then unread = unread + 1 end
                    end
                    scene:row("open:" .. friend.account_id, 2, y, room - 2, {
                        avatar = friend.name, title = tostring(friend.name),
                        detail = last and ((last.mine and "You: " or "") .. bodyOf(last))
                            or "Say something", right = unread > 0 and (unread .. " new") or "",
                        rightInk = CHAT })
                end })
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 8 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            local id = action and action:match("^open:(.+)$")
            for _, friend in ipairs(friends) do
                if friend.account_id == id then conversation(friend) end
            end
        end
    end

    -- Yap Map ---------------------------------------------------------------------------------

    local function coords(spot)
        return spot.x .. " " .. spot.y .. " " .. spot.z
    end

    local function mapPage(tabs)
        sweep(MAP)
        local pinged, dropped, state = false, false, { offset = 0 }
        while running() do
            local map, err = ask("YAP_MAP")
            local width, height = target.getSize()
            local friends = map and map.friends or {}
            local inZone = 0
            for _, friend in ipairs(friends) do
                if friend.in_zone then inZone = inZone + 1 end
            end
            ui.clear(target)
            ui.header(target, "Yap Map", map and (inZone .. " in a zone") or "Offline",
                util.formatClock())
            if not pinged then
                ping()
                pinged = true
                ui.clear(target)
                ui.header(target, "Yap Map", map and (inZone .. " in a zone") or "Offline",
                    util.formatClock())
            end
            local scene = ui.scene(target)
            local bottom = ui.contentBottom(target)
            local here, hidden = map and map.me, map and map.hidden
            scene:action("hide", hidden and "Show me" or "Hide me", { background = hidden and MAP
                or ui.theme.panel, foreground = hidden and colors.black or ui.theme.ink,
                disabled = not map })
            -- Where you are, first.
            local paint = here and MAP or ui.theme.panel
            ui.box(target, 2, 5, width - 2, 2, paint)
            ui.text(target, 4, 5, hidden and "You, hidden" or "You", ui.inkOn(paint), paint)
            ui.text(target, 4, 6, ui.truncate(here and coords(here) or "Not in a zone",
                width - 6), here and colors.black or ui.theme.muted, paint)
            if not map then
                ui.empty(target, 8, bottom, "Offline", tostring(err or "Cannot reach the Bank"))
            elseif #friends == 0 then
                ui.empty(target, 8, bottom, "Nobody to show", "None of your friends use Yap!"
                    .. " yet, or they hide.")
            end
            scene:list({ items = friends, top = 9, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(friend, _, y, room)
                    local away = ""
                    if friend.in_zone and here then
                        local dx, dz = friend.x - here.x, friend.z - here.z
                        away = math.floor(math.sqrt(dx * dx + dz * dz)) .. "m"
                    end
                    scene:row(nil, 2, y, room - 2, { avatar = friend.name,
                        title = tostring(friend.name), ink = not friend.in_zone
                            and ui.theme.muted or nil, right = away, rightInk = MAP,
                        detail = friend.in_zone and coords(friend) or "Not in a zone" })
                    -- The first time, friends drop in one by one.
                    if not dropped then pause(0.04) end
                end })
            dropped = true
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 10 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "hide" and map then
                if hidden or ui.confirm(target, "Hide me", "Friends stop seeing your"
                    .. " coordinates on Yap Map.", "Hide", "Back") then
                    local changed, failed = ask("YAP_MAP_HIDE", { hidden = not hidden })
                    if changed then
                        ui.message(target, "success", changed.hidden and "Hidden"
                            or "On Yap Map again", nil, 1)
                    else
                        ui.message(target, "error", "Not changed", failed, 1.6)
                    end
                end
            end
        end
    end

    -- The app ------------------------------------------------------------------------------------

    local wanted = type(api.action) == "function" and api.action() or nil
    ui.runTabs({
        target = target,
        list = { { id = "feed", label = "Feed" }, { id = "chat", label = "Chat" },
            { id = "map", label = "Map" } },
        color = FEED,
        start = (wanted == "chat" or wanted == "map") and wanted or "feed",
        pages = { feed = feedPage, chat = chatPage, map = mapPage },
        running = running,
    })
end
