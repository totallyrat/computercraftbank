-- PUMPE APP: Website Crafter
-- PUMPE APP ICON: 55555555/55f55f55/5f5555f5/5f5555f5/55f55f55/55555555
-- PUMPE APP ACTION: new | New website | Reserve a domain
-- PUMPE APP ACTION: sites | My websites | Edit what you have made
--
-- Writing a website on a pocket computer. Since 10.1 a website is a program
-- rather than a page of text, so this is a code editor -- one line at a
-- time, which is the only shape that fits twenty-six columns.
--
-- Nobody writes a site here from an empty screen, and they are not meant to.
-- Start from a template, change the words, publish. The Foxy one is the
-- worked example: signing in, drawing, and a button that does something.
--
-- Three places keep three different things, and that separation is the
-- point: the draft is on this phone, the name is at the Bank, and the
-- published program is on an Internet Server.

local TEMPLATES = {
    {
        id = "hello",
        name = "Hello",
        lines = {
            "-- A website is a program that returns a function.",
            "-- The phone calls it with an api table and nothing else.",
            "return function(api)",
            "    local ui, target = api.ui, api.target",
            "    local width, height = target.getSize()",
            "    ui.clear(target)",
            "    ui.header(target, api.domain, \"A website\", \"\")",
            "    ui.wrappedText(target, 2, 6, \"Hello from the web.\",",
            "        width - 2, 3, ui.theme.ink)",
            "    local scene = ui.scene(target)",
            "    scene:button(\"back\", 1, height, 8, 1, \"< Back\",",
            "        { background = ui.theme.panel })",
            "    scene:wait({ tickRate = 5 })",
            "end",
        },
    },
    {
        id = "foxy",
        name = "Foxy",
        lines = {
            "-- foxy.web -- the worked example for the new web.",
            "--",
            "-- A page is a program. It gets a screen, the ui library and",
            "-- Foxy Signin. It gets no filesystem, no network of its own",
            "-- and no way to ask the Bank what you have -- only who you",
            "-- are, and only once you say so.",
            "return function(api)",
            "    local ui, target = api.ui, api.target",
            "    local colors = api.colors",
            "    local FOX = colors.orange",
            "    local me = nil",
            "",
            "    while api.running() do",
            "        local width, height = target.getSize()",
            "        ui.clear(target)",
            "        ui.header(target, \"Foxy\", me and me.name or \"foxy.web\",",
            "            \"\")",
            "        ui.card(target, 2, 5, width - 2, 5, FOX)",
            "        ui.text(target, 4, 5, \"FOXY\", colors.black,",
            "            ui.theme.panel)",
            "        ui.wrappedText(target, 4, 7, me",
            "            and (\"Signed in as \" .. me.name)",
            "            or \"Small bank, big vault.\",",
            "            width - 6, 3, ui.theme.muted, ui.theme.panel)",
            "        ui.wrappedText(target, 2, 11, me",
            "            and \"It knows your name because you told it.\"",
            "            or \"A bank that fits in a pocket.\",",
            "            width - 2, 4, ui.theme.muted)",
            "        local scene = ui.scene(target)",
            "        scene:button(\"in\", 2, height - 5, width - 2, 2,",
            "            me and \"Thanks for visiting\" or \"Sign in with Foxy\",",
            "            { background = me and ui.theme.panel or FOX,",
            "              foreground = me and colors.white or colors.black })",
            "        scene:button(\"back\", 1, height, 8, 1, \"< Back\",",
            "            { background = ui.theme.panel })",
            "        local action = scene:wait({ tickRate = 5 })",
            "        if action == \"back\" or action == \"__terminate\" then",
            "            return",
            "        end",
            "        if action == \"in\" and not me then",
            "            me = api.login({ name = \"Foxy\" })",
            "        end",
            "    end",
            "end",
        },
    },
}

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local request, colors = api.request, api.colors

    local WC = colors.cyan
    local kept = type(api.load) == "function" and api.load() or {}
    kept.sites = type(kept.sites) == "table" and kept.sites or {}

    local function running() return api.running() end

    local function remember()
        if type(api.save) == "function" then api.save(kept) end
    end

    local function templateLines(id)
        for _, template in ipairs(TEMPLATES) do
            if template.id == id then
                local copy = {}
                for index, line in ipairs(template.lines) do
                    copy[index] = line
                end
                return copy
            end
        end
        return { "return function(api)", "end" }
    end

    local function draftFor(domain)
        for _, draft in ipairs(kept.sites) do
            if draft.domain == domain then
                draft.lines = type(draft.lines) == "table" and draft.lines
                    or templateLines("hello")
                return draft
            end
        end
        local draft = { domain = domain, lines = templateLines("hello") }
        kept.sites[#kept.sites + 1] = draft
        return draft
    end

    local function forgetDraft(domain)
        for index = #kept.sites, 1, -1 do
            if kept.sites[index].domain == domain then
                table.remove(kept.sites, index)
            end
        end
        remember()
    end

    local function sourceOf(draft)
        return table.concat(draft.lines, "\n")
    end

    -- Reserving ----------------------------------------------------------------
    -- The one moment this app earns its name. The letters of the domain land
    -- one at a time, then the card turns over and it is yours.

    local function youAreIn(domain)
        local width, height = target.getSize()
        local name = (api.account() or {}).name or "you"
        ui.clear(target)
        local middle = math.max(4, math.floor(height / 2) - 3)
        for count = 1, #domain do
            ui.center(target, middle, domain:sub(1, count) .. "_", WC,
                ui.theme.background)
            sleep(0.06)
        end
        ui.center(target, middle, domain, WC, ui.theme.background)
        sleep(0.25)
        for step = 1, 3 do
            ui.clear(target)
            ui.center(target, middle, domain, step % 2 == 1 and ui.theme.ink
                or WC, ui.theme.background)
            sleep(0.12)
        end
        ui.clear(target)
        ui.center(target, middle - 2,
            ui.truncate("You're in, " .. name, width - 2), ui.theme.ink,
            ui.theme.background)
        ui.box(target, 2, middle, width - 2, 4, WC)
        ui.center(target, middle + 1, ui.truncate(domain, width - 6), colors.black, WC)
        ui.center(target, middle + 2, "Live in two hours", colors.black, WC)
        sleep(2.2)
    end

    -- FoxyOS 19: a name and what to start from, on one page. A website is a
    -- program; both starts work as they are, and the words are yours to change.
    local function reserveScreen()
        local starts, made = {}, nil
        for index, template in ipairs(TEMPLATES) do
            starts[index] = { id = template.id, label = template.name }
        end
        local filled = ui.form(target, { title = "New website", submit = "Reserve it", fields = {
            { id = "domain", label = "Its name", placeholder = "Letters, numbers, -",
                mode = "domain", maxLength = 20, minLength = 3 },
            { id = "start", label = "Start from", kind = "choice", options = starts } },
            check = function(values)
                local err
                made, err = request("WEB_RESERVE", { domain = values.domain }, true)
                if not made then return err or "The Bank is not answering" end
            end })
        if not filled then return false end
        local draft = draftFor(made.domain)
        draft.lines = templateLines(filled.start)
        remember()
        youAreIn(made.domain)
        return true
    end

    -- Writing ------------------------------------------------------------------
    -- FoxyOS 19: the whole program, in one editor. It was one line at a time.

    local function editSource(draft)
        local field = ui.field({ value = sourceOf(draft), maxLength = 8000, breaks = true,
            mode = "text", placeholder = "return function(api)" })
        field.cursor, field.auto = 0, true
        local kept = field.value
        local function put()
            local lines = {}
            for line in (field.value .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
            draft.lines = lines
            remember()
            kept = field.value
        end
        while running() do
            local width, height = target.getSize()
            local count = select(2, field.value:gsub("\n", "\n")) + 1
            ui.clear(target)
            ui.header(target, draft.domain, count .. " lines" .. (field.value ~= kept
                and ", changed" or ""), util.formatClock())
            local scene = ui.scene(target)
            scene:action("check", "Check", { background = WC, foreground = colors.black })
            scene:editor("code", field, 2, 5, width - 2, height - 6)
            scene:button("back", 1, height, 8, 1, "< Back",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 0.5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "back" or action == "__terminate" then
                put()
                return
            end
            if action == "check" then
                put()
                local checked = api.web("WEB_CHECK",
                    { source = sourceOf(draft) })
                if not checked then
                    ui.message(target, "error", "No Internet Server",
                        "Nothing can check it from here", 2.2)
                elseif checked.ok then
                    ui.message(target, "success", "It runs",
                        checked.bytes .. " bytes", 1.6)
                else
                    ui.message(target, "error", "Will not run",
                        ui.truncate(tostring(checked.error), 60), 3)
                end
            end
        end
    end

    -- Publishing ---------------------------------------------------------------
    -- Two servers, in order. The Internet Server takes the program, and only
    -- once it has it does the Bank record the edit -- so a publish that
    -- never landed does not cost the site its half hour of downtime.

    local function publish(draft, live)
        if type(api.web) ~= "function" then
            ui.message(target, "info", "Not on this Pocket",
                "This phone is on an older release", 2)
            return false
        end
        local ticket, ticketError = request("WEB_TOKEN",
            { domain = draft.domain }, true)
        if not ticket then
            ui.message(target, "error", "Cannot publish", ticketError, 2.2)
            return false
        end
        local sent, sendError, code = api.web("WEB_PUBLISH", {
            domain = draft.domain, token = ticket.token,
            source = sourceOf(draft),
        })
        if not sent then
            ui.message(target, "error",
                code == "BAD_SOURCE" and "Will not run" or "Not published",
                sendError or "Nobody is hosting the web", 2.6)
            return false
        end
        request("WEB_EDITED", { domain = draft.domain }, true)
        ui.message(target, "success", "Published",
            live and "Back up in half an hour" or "Live when it opens", 2)
        return true
    end

    -- One website -------------------------------------------------------------

    local function siteScreen(site)
        local draft = draftFor(site.domain)
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Website", site.live and "Live" or "Preparing",
                util.formatClock())
            local back = site.live and ui.theme.success or ui.theme.warning
            ui.box(target, 2, 5, width - 2, 4, back)
            ui.centerBig(target, 6, #site.domain <= 10 and site.domain or "", colors.black, back, 1)
            if #site.domain > 10 then
                ui.center(target, 6, site.domain, colors.black, back)
            end
            ui.center(target, 8, site.live and "Anybody can open it"
                or ("Opens in about " .. math.max(1, math.ceil(site.hours_left or 0)) .. "h"),
                colors.black, back)
            local scene = ui.scene(target)
            scene:row("edit", 2, 10, width - 2, { title = "Write it", detail = #draft.lines
                .. " lines of code", mark = WC, right = "\16" })
            scene:row("domain", 2, 13, width - 2, { title = "Change its name", detail =
                "Off for half an hour", mark = ui.theme.muted, right = "\16" })
            scene:button("delete", 2, 16, width - 2, 1, "Delete it",
                { background = ui.theme.background, foreground = ui.theme.danger })
            scene:button("publish", 2, height - 2, width - 2, 2, "Publish",
                { background = WC, foreground = colors.black })
            scene:button("back", 1, height, 8, 1, "< Back",
                { background = ui.theme.background })
            local action = scene:wait({ tickRate = 5 })
            if action == "back" or action == "__terminate" then return end
            if action == "edit" then
                editSource(draft)
            elseif action == "publish" then
                publish(draft, site.live)
                return
            elseif action == "domain" then
                local filled = ui.form(target, { title = "Change its name", submit = "Change it",
                    hint = "Off for half an hour", fields = { { id = "domain", label = "New name",
                        mode = "domain", maxLength = 20, minLength = 3, value = site.domain } },
                    check = function(values)
                        if values.domain == site.domain then return "That is its name now" end
                        local moved, err = request("WEB_RENAME",
                            { domain = site.domain, new_domain = values.domain }, true)
                        if not moved then return err or "The Bank is not answering" end
                        draft.domain = moved.domain
                    end })
                if filled then
                    remember()
                    ui.message(target, "success", "Renamed", "Back up in half an hour", 2)
                    return
                end
            elseif action == "delete" then
                if ui.confirm(target, "Delete " .. site.domain,
                    "The website and the name both go.", "Delete", "Keep")
                then
                    local gone, err = request("WEB_RELEASE",
                        { domain = site.domain }, true)
                    if gone then
                        if type(api.web) == "function" then
                            local ticket = request("WEB_TOKEN",
                                { domain = site.domain }, true)
                            if ticket then
                                api.web("WEB_UNPUBLISH", {
                                    domain = site.domain,
                                    token = ticket.token,
                                })
                            end
                        end
                        forgetDraft(site.domain)
                        ui.message(target, "info", "Gone",
                            site.domain .. " is free again", 1.8)
                        return
                    end
                    ui.message(target, "error", "Not deleted", err, 2.2)
                end
            end
        end
    end

    -- The app ------------------------------------------------------------------

    local wanted = type(api.action) == "function" and api.action() or nil
    if wanted == "new" then
        reserveScreen()
        return
    end

    local state = { offset = 0 }
    while running() do
        local _, height = target.getSize()
        local mine = request("WEB_MINE", {}, true)
        ui.clear(target)
        local sites = mine and mine.sites or {}
        ui.header(target, "Websites",
            mine and (#sites .. " of " .. mine.limit) or "Offline",
            util.formatClock())
        local scene = ui.scene(target)
        scene:list({ items = sites, top = 5, bottom = height - 1, pitch = 3, gap = 1,
            state = state, draw = function(site, index, y, room)
                scene:row("site:" .. index, 2, y, room - 2, { avatar = site.domain,
                    color = site.live and WC or ui.theme.panel, title = site.domain,
                    detail = site.live and "Live" or ("Opens in about " .. math.max(1,
                        math.ceil(site.hours_left or 0)) .. "h"), right = "\16" })
            end })
        if not mine then
            ui.empty(target, 5, height - 1, "Offline", "The code is on this Pocket, but names are"
                .. " kept at the Bank.")
        elseif #sites == 0 then
            ui.empty(target, 5, height - 1, "Make a website", "Pick a name, start from one that"
                .. " works, and put it on the web.")
        end
        scene:action("new", "+ New", { background = WC, foreground = colors.black })
        scene:button("home", 1, height, 8, 1, "< Home", { background = ui.theme.background })
        local action = scene:wait({ tickRate = 5 })
        if action == "home" or action == "__terminate" then return end
        if action == "new" then
            if not mine then
                ui.message(target, "error", "Offline",
                    "The Bank is not answering", 1.6)
            elseif #sites >= mine.limit then
                ui.message(target, "info", "That is the most",
                    mine.limit .. " websites per account", 1.8)
            else
                reserveScreen()
            end
        else
            local index = tonumber(action and action:match("^site:(%d+)$"))
            local site = index and sites[index]
            if site then siteScreen(site) end
        end
    end
end
