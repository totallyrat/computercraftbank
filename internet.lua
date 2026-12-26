-- PUMPE APP: Internet
-- PUMPE APP ICON: bbbbbbbb/bb0000bb/b0b00b0b/b000000b/b0b00b0b/bb0000bb
-- PUMPE APP ACTION: go | Go to a domain | Type an address
--
-- Reading the web. Type a domain and the phone fetches it, runs it and
-- throws it away again.
--
-- This app does almost nothing on purpose. It is an address bar, the sites
-- you saved and the ones you visited; everything that matters happens in
-- api.browse, on the phone, because running code somebody else wrote is not
-- a thing an app should be able to do on its own.
--
-- 12.0: tabs -- Go, Saved, Recent -- and More, which searches both lists.
-- FoxyOS 15: name.shop is a store, opened by the Pocket as the store itself.
-- What you visited and saved is kept on the phone now; it used to be
-- forgotten every time the app closed.

return function(api)
    local ui, util, target = api.ui, api.util, api.target
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local colors = api.colors

    local NET = colors.lightBlue
    local HISTORY_SIZE = 12
    local saved = type(api.load) == "function" and api.load() or {}
    saved.history = type(saved.history) == "table" and saved.history or {}
    saved.bookmarks = type(saved.bookmarks) == "table" and saved.bookmarks or {}
    local history, bookmarks = saved.history, saved.bookmarks

    local TABS = { { id = "go", label = "Browse" }, { id = "saved", label = "Saved" } }

    local function running() return api.running() end
    local function keep()
        if type(api.save) == "function" then api.save(saved) end
    end

    local function clean(domain)
        return string.lower(util.trim(tostring(domain or "")))
    end

    local function visit(domain)
        domain = clean(domain)
        if domain == "" then return end
        if type(api.browse) ~= "function" then
            ui.message(target, "info", "Not on this Pocket",
                "This phone is on an older release", 2)
            return
        end
        for index = #history, 1, -1 do
            if history[index] == domain then table.remove(history, index) end
        end
        table.insert(history, 1, domain)
        while #history > HISTORY_SIZE do table.remove(history) end
        keep()
        api.browse(domain)
    end

    local function isSaved(domain)
        for index, item in ipairs(bookmarks) do
            if item == domain then return index end
        end
        return nil
    end

    local function star(domain)
        local at = isSaved(domain)
        if at then
            table.remove(bookmarks, at)
        else
            table.insert(bookmarks, 1, domain)
        end
        keep()
    end

    -- FoxyOS 19: the address box is on the page. What you type narrows the
    -- sites you know, right under it; Enter goes there.
    -- FoxyOS 15: a store's address ends in .shop, so there is room for one.
    local field = ui.field({ maxLength = 25, mode = "domain",
        placeholder = "foxden, or a store.shop" })
    field.auto = true
    local wanted = type(api.action) == "function" and api.action() or nil
    field.focused = wanted == "go"

    local function known(tab)
        local list, seen = {}, {}
        local typed = tab == "go" and clean(field.value) or ""
        for _, source in ipairs(tab == "go" and { history, bookmarks } or { bookmarks }) do
            for _, domain in ipairs(source) do
                if not seen[domain] and domain:find(typed, 1, true)
                    and not (typed == "" and tab == "go" and source == bookmarks) then
                    seen[domain] = true
                    list[#list + 1] = domain
                end
            end
        end
        return list, typed
    end

    local tab, state = "go", { offset = 0 }
    while running() do
        local width = target.getSize()
        local bottom = ui.contentBottom(target)
        local list, typed = known(tab)
        ui.clear(target)
        ui.header(target, tab == "go" and "Internet" or "Saved", tab == "go"
            and (typed ~= "" and "Enter to go there" or "Any site, by its name")
            or (#bookmarks .. (#bookmarks == 1 and " site" or " sites")), util.formatClock())
        local scene = ui.scene(target)
        local top = 5
        if tab == "go" then
            scene:composer(field, { id = "address", bottom = 6, color = NET, lines = 1 })
            top = 9
        end
        scene:list({ items = list, top = top, bottom = bottom, pitch = 2, gap = 1, state = state,
            draw = function(domain, index, y, room)
                scene:row("open:" .. index, 2, y, room - 5, { slim = true, title = domain,
                    mark = NET })
                local on = isSaved(domain)
                ui.text(target, room - 2, y, "\3", on and colors.red or ui.theme.panel)
                scene:hotspot("star:" .. index, room - 3, y, 3, 1)
            end })
        if #list == 0 then
            local words
            if tab == "saved" then
                words = { "Nothing saved yet", "Tap \3 beside a site and it stays here." }
            elseif typed ~= "" then
                words = { typed, "Press Enter, or \16, to go there." }
            else
                -- No list of every site on the server. It was a phone book
                -- nobody asked for, and a front page belonging to whoever
                -- happened to publish first.
                words = { "Where to?", "Sites are made in Website Crafter. Stores are at"
                    .. " name.shop." }
            end
            ui.empty(target, top, bottom, words[1], words[2])
        elseif tab == "go" and typed == "" then
            scene:action("clear", "Clear", { background = ui.theme.panel,
                foreground = ui.theme.ink })
        end
        ui.tabBar(scene, target, TABS, tab, NET)
        local action = scene:wait({ tickRate = field.focused and 0.5 or 5 })
        field.clock = action == "__tick" and field.clock + 1 or 0
        if action == "home" or action == "back" or action == "__terminate" then
            return
        end
        local picked = (action or ""):match("^tab:(.+)$")
        local open = tonumber((action or ""):match("^open:(%d+)$"))
        local starred = tonumber((action or ""):match("^star:(%d+)$"))
        if picked then
            tab, state.offset, field.focused = picked, 0, false
        elseif action == "send" or action == "submit:address" then
            if typed ~= "" then
                field.value, field.cursor, field.focused = "", 0, false
                visit(typed)
            end
        elseif action == "clear" then
            if ui.confirm(target, "Clear it?", "The sites you visited are"
                .. " forgotten. Saved ones stay.", "Clear", "Keep") then
                for index = #history, 1, -1 do history[index] = nil end
                keep()
            end
        elseif open and list[open] then
            field.value, field.cursor, field.focused = "", 0, false
            visit(list[open])
        elseif starred and list[starred] then
            star(list[starred])
        end
    end
end
