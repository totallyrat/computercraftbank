-- PUMPE APP: FoxMail
-- PUMPE APP ICON: 11111111/11000011/10100101/10011001/10000001/11111111
-- PUMPE APP ACTION: inbox | Inbox | Your mail
-- PUMPE APP ACTION: write | Write an email | To anybody with an address
--
-- Email, new in 11.0, and on every PUMPE.
--
-- Everybody can have one address at foxy.com. A company can have a domain
-- of its own -- revolution.com -- and up to five addresses on it, which its
-- owner reads here beside their own: switching is one tap on the Me tab.
-- The same company mail is on its Service Kiosks, and apps its owner
-- publishes can send from it too.
--
-- The mail itself is kept in the Bank Vault. This app remembers only which
-- address you were last looking at.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end

    local FOX = colors.orange
    -- 12.0 Final: the four FoxMail has, all on the bar -- Me, your
    -- addresses, is no longer behind More.
    -- FoxyOS 19: writing is the button at the top, not a tab.
    local TABS = { { id = "inbox", label = "Inbox" },
        { id = "sent", label = "Sent" },
        { id = "me", label = "Me", hint = "Your addresses" } }

    local saved = type(api.load) == "function" and api.load() or {}
    local me, current

    local function running() return api.running() end
    local function ask(action, payload)
        return api.request(action, payload or {}, true)
    end
    local function keep()
        if type(api.save) == "function" then api.save(saved) end
    end

    -- What this person can read and send as, and which one is showing.
    local function refresh()
        local got, err = ask("MAIL_ME")
        if not got then return nil, err end
        me = got
        local still = false
        for _, entry in ipairs(me.addresses or {}) do
            if entry.address == current then still = true end
        end
        if not still then
            current = nil
            for _, entry in ipairs(me.addresses or {}) do
                if entry.address == saved.current then current = entry.address end
            end
            current = current or (me.addresses[1] and me.addresses[1].address)
        end
        return me
    end

    local function unreadHere()
        for _, entry in ipairs(me and me.addresses or {}) do
            if entry.address == current then return entry.unread or 0 end
        end
        return 0
    end

    -- The address showing, and how much is waiting. The count is the part
    -- that must survive a narrow screen, so the address gives way.
    local function subtitle(width)
        local unread = unreadHere()
        local count = unread > 0 and (" (" .. unread .. ")") or ""
        return ui.truncate(current or "No address yet", width - 3 - #count)
            .. count
    end

    -- Getting an address ---------------------------------------------------------

    -- A form whose button does the asking: a refusal is written in it, and what
    -- was typed is still there.
    local function form(spec, send)
        local done
        spec.check = function(values)
            local why
            done, why = send(values)
            return not done and tostring(why or "It did not work") or nil
        end
        return ui.form(target, spec) and done or nil
    end

    local function use(address)
        current, saved.current = address, address
        keep()
    end

    local function claim()
        local person = api.account() or {}
        local suggestion = string.lower(tostring(person.name or ""))
            :gsub("%s+", "."):gsub("[^a-z0-9%._%-]", ""):sub(1, 16)
        local got = form({ title = "Your address", submit = "Take it",
            hint = "Letters, numbers, dots", fields = { { id = "name", mode = "email",
                label = "Before @" .. tostring(me and me.personal_domain or "foxy.com"),
                maxLength = 16, minLength = 2, value = suggestion } } },
            function(values) return ask("MAIL_CLAIM", { name = values.name }) end)
        if not got then return false end
        use(got.address)
        ui.message(target, "success", "You're in", got.address, 1.6)
        return true
    end

    local function companyDomain(company)
        local got = form({ title = "Company email", hint = company.name, submit = "Register",
            fields = { { id = "domain", label = "Domain", placeholder = "foxgoods.com",
                    mode = "email", maxLength = 24, minLength = 4 },
                { id = "name", label = "First address, before the @", value = "hello",
                    mode = "email", maxLength = 16, minLength = 2 } } },
            function(values)
                return ask("MAIL_DOMAIN", { company_id = company.company_id,
                    domain = values.domain, name = values.name })
            end)
        if not got then return end
        use(got.address)
        ui.message(target, "success", got.domain .. " is yours", got.address, 1.8)
    end

    local function companyAddress(company)
        local got = form({ title = "New address", hint = company.name, submit = "Add",
            fields = { { id = "name", label = "Before @" .. company.domain, mode = "email",
                maxLength = 16, minLength = 2 } } },
            function(values)
                return ask("MAIL_ADDRESS", { domain = company.domain, name = values.name })
            end)
        if got then ui.message(target, "success", "Added", got.address, 1.4) end
    end

    -- Writing ------------------------------------------------------------------------

    -- Returns true when something was sent. `draft` fills in a reply.
    local function compose(draft)
        draft = draft or {}
        if not current then
            ui.message(target, "info", "No address yet",
                "Get one on the Me tab", 1.8)
            return false
        end
        local sent = form({ title = draft.reply_to and "Reply" or "New mail", submit = "Send",
            hint = "From " .. current, start = draft.to and "body" or nil, fields = {
                { id = "to", label = "To", mode = "email", maxLength = 120, value = draft.to,
                    placeholder = "ana@foxy.com" },
                { id = "subject", label = "Subject", maxLength = 40, value = draft.subject,
                    optional = true },
                { id = "body", label = "Message", maxLength = 300, lines = 8, optional = true },
            } }, function(values)
                return ask("MAIL_SEND", { from = current, to = values.to,
                    subject = values.subject, body = values.body, reply_to = draft.reply_to })
            end)
        if not sent then return false end
        ui.message(target, "success", "Sent", "To " .. table.concat(sent.to,
            ", "), 1.4)
        return true
    end

    -- Reading -------------------------------------------------------------------------

    local function readScreen(id, box)
        local got, err = ask("MAIL_READ", { address = current, id = id })
        if not got then
            ui.message(target, "error", "Cannot open it", err, 1.8)
            return
        end
        local message = got.message
        local state = { offset = 0 }
        local who = box == "inbox" and message.from or table.concat(message.to, ", ")
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, box == "inbox" and "Inbox" or "Sent", "Day "
                .. tostring(message.day) .. ", " .. tostring(message.time), util.formatClock())
            local scene = ui.scene(target)
            scene:action("reply", box == "inbox" and "Reply" or "Again",
                { background = FOX, foreground = colors.black })
            ui.avatar(target, 2, 5, who)
            ui.text(target, 6, 5, ui.truncate((box == "inbox" and "" or "To ") .. who,
                width - 6), ui.theme.ink)
            ui.text(target, 6, 6, ui.truncate(message.app_name and ("From the app "
                .. message.app_name) or box == "inbox" and ("To " .. table.concat(message.to,
                    ", ")) or ("From " .. message.from), width - 6), ui.theme.muted)
            local y = 8
            for index, line in ipairs(ui.wrap(message.subject, width - 2)) do
                if index > 2 then break end
                ui.text(target, 2, y, line, FOX)
                y = y + 1
            end
            local body = ui.wrap(message.body ~= "" and message.body
                or "Nothing written.", width - 3)
            scene:list({ items = body, top = y + 1, bottom = height - 2, pitch = 1, state = state,
                draw = function(line, _, row)
                    ui.text(target, 2, row, line, message.body ~= "" and ui.theme.ink
                        or ui.theme.muted)
                end })
            scene:button("delete", width - 8, height, 8, 1, "Delete",
                { background = ui.theme.background, foreground = ui.theme.danger })
            scene:button("back", 1, height, 8, 1, "< Back",
                { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "reply" then
                local subject = message.subject
                if box == "inbox" and not subject:match("^Re: ") then
                    subject = ("Re: " .. subject):sub(1, 40)
                end
                if compose({ to = box == "inbox" and message.from
                    or table.concat(message.to, " "), subject = subject,
                    reply_to = box == "inbox" and message.id or nil }) then
                    return
                end
            elseif action == "delete" and ui.confirm(target, "Delete it?",
                "It is gone from this box for good.", "Delete", "Keep") then
                local deleted, deleteError = ask("MAIL_DELETE",
                    { address = current, id = id })
                if deleted then return end
                ui.message(target, "error", "Not deleted", deleteError, 1.6)
            end
        end
    end

    -- The pages -----------------------------------------------------------------------

    -- Inbox or Sent. Live: it asks again every few seconds.
    local function listPage(box)
        local state = { offset = 0 }
        while running() do
            local width = target.getSize()
            local bottom = ui.contentBottom(target)
            local listed = current and ask("MAIL_LIST",
                { address = current, box = box })
            local messages = listed and listed.messages or {}
            ui.clear(target)
            ui.header(target, box == "inbox" and "Inbox" or "Sent",
                subtitle(width - 7), util.formatClock())
            local scene = ui.scene(target)
            if current then
                scene:action("write", "+ New", { background = FOX, foreground = colors.black })
            end
            scene:list({ items = messages, top = 5, bottom = bottom, pitch = 3, gap = 1,
                state = state, draw = function(message, index, y, room)
                    local fresh = box == "inbox" and not message.read
                    local who = box == "inbox" and message.from
                        or table.concat(message.to, ", ")
                    scene:row("open:" .. index, 2, y, room - 2, { avatar = who, title = who,
                        ink = not fresh and box == "inbox" and ui.theme.muted or nil,
                        detail = message.subject ~= "" and message.subject or "No subject",
                        right = fresh and "\7" or "", rightInk = FOX })
                end })
            if #messages == 0 then
                ui.empty(target, 5, bottom, not current and "No address yet"
                    or listed and (box == "inbox" and "No mail yet" or "Nothing sent yet")
                    or "Offline", not current and "Get one on the Me tab."
                    or listed and (box == "inbox" and "Anybody can write to " .. current .. "."
                        or "What you send is kept here.")
                    or "The Bank is not answering. Trying again.")
            end
            ui.tabBar(scene, target, TABS, box, FOX)
            local action = scene:wait({ tickRate = 5 })
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            if action == "write" then
                if compose() then return "tab:sent" end
            elseif action == "__tick" then
                refresh()
            else
                local index = tonumber(action and action:match("^open:(%d+)$"))
                if index and messages[index] then
                    readScreen(messages[index].id, box)
                    refresh()
                end
            end
        end
        return "home"
    end

    -- Which address is showing, and getting more of them.
    local function mePage()
        local state = { offset = 0 }
        while running() do
            refresh()
            local options = {}
            for _, entry in ipairs(me and me.addresses or {}) do
                options[#options + 1] = { kind = "use", address = entry.address,
                    label = entry.address, detail = (entry.address == current
                        and "Showing now" or (entry.company_name or "Personal"))
                        .. ((entry.unread or 0) > 0
                            and ("  " .. entry.unread .. " new") or "") }
            end
            if me and not me.personal then
                options[#options + 1] = { kind = "claim",
                    label = "Get my address", detail = "Yours, at "
                        .. tostring(me.personal_domain) }
            end
            for _, company in ipairs(me and me.companies or {}) do
                options[#options + 1] = company.domain
                    and { kind = "more", company = company,
                        label = "New address", detail = "@" .. company.domain }
                    or { kind = "domain", company = company,
                        label = "Email for " .. company.name,
                        detail = "Register a domain" }
            end
            ui.clear(target)
            ui.header(target, "Me", me and "Your addresses" or "Offline",
                util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = options, top = 5, bottom = ui.contentBottom(target), pitch = 3,
                gap = 1, state = state, draw = function(option, index, y, room)
                    local showing = option.address and option.address == current
                    scene:row("pick:" .. index, 2, y, room - 2, { title = option.label,
                        detail = option.detail, mark = option.kind == "use" and (showing and FOX
                            or ui.theme.panel) or ui.theme.success,
                        right = showing and "\7" or option.kind ~= "use" and "+" or "",
                        rightInk = showing and FOX or ui.theme.success })
                end })
            ui.tabBar(scene, target, TABS, "me", FOX)
            local action = scene:wait()
            if action == "home" or action == "__terminate" then return "home" end
            if action and action:match("^tab:") then return action end
            do
                local index = tonumber(action and action:match("^pick:(%d+)$"))
                local option = index and options[index]
                if option and option.kind == "use" then
                    current, saved.current = option.address, option.address
                    keep()
                    return "tab:inbox"
                elseif option and option.kind == "claim" then
                    claim()
                elseif option and option.kind == "domain" then
                    companyDomain(option.company)
                elseif option and option.kind == "more" then
                    companyAddress(option.company)
                end
            end
        end
        return "home"
    end

    -- Starting ---------------------------------------------------------------------------

    if not refresh() then
        ui.message(target, "error", "FoxMail is offline",
            "The Bank is not answering", 2)
        return
    end
    if #me.addresses == 0 then
        local width, height = target.getSize()
        ui.clear(target)
        ui.header(target, "FoxMail", "Email for everybody", util.formatClock())
        ui.empty(target, 5, height - 4, "Get your own address", "At "
            .. tostring(me.personal_domain) .. ". Anybody with one can write to you, and you to"
            .. " them.")
        local scene = ui.scene(target)
        scene:button("claim", 2, height - 2, width - 2, 2, "Get my address",
            { background = FOX, foreground = colors.black })
        scene:button("back", 1, height, 8, 1, "< Home",
            { background = ui.theme.background })
        local action = scene:wait()
        if action ~= "claim" or not claim() then
            -- A company owner can start from the Me tab instead.
            if #(me.companies or {}) == 0 then return end
        end
        refresh()
    end

    local tab = "inbox"
    local wanted = type(api.action) == "function" and api.action()
    if wanted == "write" then compose() end

    while running() do
        local switched
        if tab == "me" then
            switched = mePage()
        else
            switched = listPage(tab)
        end
        local nextTab = type(switched) == "string"
            and switched:match("^tab:(.+)$")
        if not nextTab then return end
        tab = nextTab
    end
end
