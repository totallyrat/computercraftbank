-- PUMPE APP: FoxyCloud
-- PUMPE APP ICON: 33333333/33330033/33000003/30000003/30000003/33333333
-- PUMPE APP ACTION: files | FoxyCloud files | Your files, on every device
-- PUMPE APP ACTION: plus | FoxyCloud+ | More room and more perks
-- PUMPE APP ACTION: account | Foxy Account | Your name, PIN and plan
--
-- FoxyCloud, by Foxy, FoxyOS 17: the home for your Foxy Account, and your
-- files on every device you sign in to.
--
--   Files    text, MIDI and songs kept on the Cloud Servers. One is
--            downloaded only to open it, like a website, and let go again
--            after; nothing stays on this Pocket unless you save it here.
--   Plus     FoxyCloud+, two tiers since FoxyOS 17: 25 MB or 50 MB instead
--            of 100 KB, more messages and calls a day, songs without a limit,
--            no Foxy Cash fee, early tickets for the events that offer them
--   Account  your name, your PIN and your plan
--
-- Moving a file's pieces is the Pocket's job (api.cloud), and only this app
-- is given it: the Bank answers file requests from FoxyCloud and from the
-- Pocket itself, and from no other app.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local request = api.request
    local cloud = api.cloud

    local SKY, GOLD = colors.lightBlue, colors.yellow
    local KINDS = {
        text = { mark = "T", color = colors.lightBlue, word = "Text" },
        midi = { mark = string.char(14), color = colors.magenta, word = "MIDI" },
        audio = { mark = string.char(13), color = colors.pink, word = "Song" },
        lua = { mark = "<", color = colors.orange, word = "Program" },
        image = { mark = "#", color = colors.lime, word = "Picture" },
        file = { mark = "?", color = colors.lightGray, word = "File" },
    }
    local MOST = 8000

    local function running() return api.running() end
    local function pause(seconds)
        if type(sleep) == "function" then sleep(seconds) end
    end
    local function ask(action, payload)
        return request(action, payload or {}, true)
    end
    local function said(kind, title, body, seconds)
        ui.message(target, kind, title, body, seconds or 1.4)
    end
    local function kindOf(file) return KINDS[file and file.kind or ""] or KINDS.file end

    -- What a file may be called: what the Bank takes, from whatever a dropped
    -- file was called on somebody's computer.
    local function cleanName(name)
        name = tostring(name or ""):gsub("[^%w _%.%-]", "_"):gsub("^[^%w]+", "")
        if #name > 24 then
            local ending = name:match("(%.%w+)$") or ""
            if #ending > 6 then ending = "" end
            name = name:sub(1, 24 - #ending) .. ending
        end
        return name ~= "" and name or "file"
    end

    -- Animations -----------------------------------------------------------------------------

    -- A cloud: three puffs, then a body under them.
    local function drawCloud(cx, cy, color, step)
        local puffs = { { -3, 0, 4 }, { 0, -1, 6 }, { 3, 0, 4 } }
        for index = 1, math.min(step, #puffs) do
            local puff = puffs[index]
            ui.fill(target, cx + puff[1] - math.floor(puff[3] / 2), cy + puff[2],
                puff[3], 1, color)
        end
        if step > #puffs then
            ui.fill(target, cx - 6, cy + 1, 13, 1, color)
            ui.fill(target, cx - 5, cy + 2, 11, 1, color)
        end
    end

    local function intro(plus)
        local width, height = target.getSize()
        local cx, cy = math.floor(width / 2) + 1, math.floor(height / 2) - 2
        ui.clear(target)
        for step = 1, 4 do
            drawCloud(cx, cy, SKY, step)
            pause(0.07)
        end
        local word = "FoxyCloud" .. (plus and "+" or "")
        local left = math.floor((width - #word) / 2) + 1
        for index = 1, #word do
            local plusSign = plus and index == #word
            ui.text(target, left + index - 1, cy + 4, word:sub(index, index),
                plusSign and GOLD or ui.theme.ink, ui.theme.background)
            pause(0.04)
        end
        ui.center(target, cy + 6, "by Foxy", ui.theme.muted, ui.theme.background)
        pause(0.3)
    end

    -- Sparkles over the screen, for joining FoxyCloud+.
    local function sparkle()
        local width, height = target.getSize()
        local spots = {}
        for index = 1, 14 do
            spots[index] = { math.random(2, width - 1), math.random(3, height - 3) }
        end
        for index, spot in ipairs(spots) do
            ui.text(target, spot[1], spot[2], index % 2 == 0 and "*" or "+", GOLD)
            pause(0.03)
        end
        pause(0.2)
    end

    -- A bar that fills as the pieces of a file go up or come down.
    local function moving(title, name)
        local width, height = target.getSize()
        local y = math.floor(height / 2)
        ui.clear(target)
        ui.header(target, title, ui.truncate(name, width - 3), util.formatClock())
        drawCloud(math.floor(width / 2) + 1, y - 5, SKY, 4)
        ui.center(target, y, ui.truncate(name, width - 2), ui.theme.ink)
        ui.progress(target, 3, y + 2, width - 4, 0, 1, SKY, ui.theme.panel)
        return function(done, total)
            ui.progress(target, 3, y + 2, width - 4, done, math.max(1, total), SKY,
                ui.theme.panel)
            ui.center(target, y + 3, done .. " of " .. total, ui.theme.muted)
        end
    end

    -- The plan and the room ---------------------------------------------------------------------

    local state = { files = nil, plan = nil }

    local function refreshFiles()
        local listed, err = ask("CLOUD_FILES")
        if listed then state.files = listed end
        return listed, err
    end

    local function refreshPlan()
        local plan = ask("CLOUD_PLAN")
        if plan then state.plan = plan end
        return state.plan
    end

    local function plus() return state.plan and state.plan.plan == "plus" end

    local function storageBar(y)
        local width = target.getSize()
        local listed = state.files or {}
        local used, quota = listed.used or 0, math.max(1, listed.quota or 1)
        local over = used > quota
        ui.progress(target, 2, y, width - 2, math.min(used, quota), quota,
            over and ui.theme.danger or plus() and GOLD or SKY, ui.theme.panel)
        ui.text(target, 2, y + 1, ui.truncate(util.sizeText(used) .. " of "
            .. util.sizeText(quota) .. (over and "  Over: nothing new fits" or ""),
            width - 2), over and ui.theme.danger or ui.theme.muted)
    end

    -- Saving ------------------------------------------------------------------------------------

    -- A name already in use is offered as a replacement of that file.
    local function saveAs(name, body, fileId)
        local fields = fileId and { file_id = fileId } or { name = cleanName(name) }
        local saved, err, code = cloud.save(fields, body,
            moving("Uploading", fields.name or name))
        if not saved and code == "NAME_TAKEN" then
            refreshFiles()
            for _, file in ipairs(state.files and state.files.files or {}) do
                if string.lower(file.name) == string.lower(fields.name) then
                    if ui.confirm(target, "Replace?", "You already have "
                        .. file.name .. ". Put this in its place?", "Replace", "Back") then
                        return saveAs(name, body, file.file_id)
                    end
                    return nil
                end
            end
        end
        if not saved then
            said("error", code == "CLOUD_QUOTA" and "No room" or "Not saved", err, 2.2)
            return nil
        end
        refreshFiles()
        said("success", "Saved", saved.file.name .. "  " .. util.sizeText(saved.file.size), 1)
        return saved.file
    end

    -- Text: read, and for a note, write -----------------------------------------------------------

    -- A text file on screen. FoxyOS 19: `editable` is a page to write on --
    -- tap where you want to be and type -- not a line at a time.
    local function textPage(file, body, editable, owner)
        body = tostring(body or ""):gsub("\r\n?", "\n")
        local original = body
        local field = ui.field({ value = body, maxLength = math.max(MOST, #body), breaks = true,
            mode = "text", placeholder = editable and "Start writing" or "Empty",
            focused = editable and body == "" })
        field.cursor = body == "" and 0 or field.cursor
        field.auto = editable
        while running() do
            local width, height = target.getSize()
            local changed = field.value ~= original
            ui.clear(target)
            ui.header(target, file.name, owner and ("From " .. owner) or editable
                and (changed and "Not saved yet" or util.sizeText(#field.value) .. ", tap to write")
                or util.sizeText(#field.value), util.formatClock())
            local scene = ui.scene(target)
            if editable then
                scene:action("save", "Save", { background = changed and ui.theme.success
                    or ui.theme.panel, foreground = changed and colors.black or ui.theme.muted })
            end
            scene:editor("text", field, 2, 5, width - 2, height - 6)
            if not editable then
                for _, entry in ipairs(scene.fields) do entry.field.focused = false end
                scene.fields = nil
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ tickRate = 0.5 })
            field.clock = action == "__tick" and field.clock + 1 or 0
            if action == "back" or action == "__terminate" then
                if not changed or ui.confirm(target, "Leave?", "What you wrote is not"
                    .. " saved.", "Leave", "Stay") then
                    return nil
                end
            elseif action == "save" and changed then
                local saved = saveAs(file.name, field.value, file.file_id)
                if saved then return saved end
            end
        end
    end

    -- A file's own square: what kind it is, in its colour.
    local function badge(kind, x, y)
        ui.box(target, x, y, 4, 2, kind.color)
        ui.text(target, x + 1, y, kind.mark, ui.inkOn(kind.color), kind.color)
    end

    -- A file that is not text: what it is, and where it can be used.
    local function aboutPage(file, owner)
        local width, height = target.getSize()
        local kind = kindOf(file)
        ui.clear(target)
        ui.header(target, file.name, owner and ("From " .. owner)
            or kind.word, util.formatClock())
        ui.empty(target, 5, height - 2, kind.word .. ", " .. util.sizeText(file.size),
            file.kind == "midi"
            and "Play it on a CCG Casino: CCG app, My Casino, a table, Music, FoxyCloud."
            or file.kind == "audio"
            and "Put it in the Music Library from Music for Artists: Upload, From FoxyCloud."
            or "This Pocket cannot open it here. Save it to the Pocket to use it.")
        local scene = ui.scene(target)
        scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
        scene:wait()
    end

    -- Opening: downloaded now, shown, and let go when it is closed.
    local function openFile(file)
        if file.kind ~= "text" and file.kind ~= "lua" then return aboutPage(file) end
        local body, err = cloud.load(file.file_id, moving("Opening", file.name))
        if not body then
            said("error", "Cannot open it", err, 2)
            return
        end
        return textPage(file, body, file.kind == "text")
    end

    -- One file ------------------------------------------------------------------------------------

    local function filePage(file)
        while running() and file do
            local width, height = target.getSize()
            local kind = kindOf(file)
            ui.clear(target)
            ui.header(target, file.name, kind.word .. ", " .. util.sizeText(file.size),
                util.formatClock())
            badge(kind, 2, 5)
            ui.text(target, 7, 5, ui.truncate(file.share and ("Shared, code " .. file.share)
                or "Only you can see it", width - 7), file.share and SKY or ui.theme.ink)
            ui.text(target, 7, 6, "Changed day " .. tostring(file.updated_day
                or file.created_day or "-"), ui.theme.muted)
            local scene = ui.scene(target)
            scene:button("open", 2, 8, width - 2, 2, file.kind == "text" and "Open and write"
                or "Open", { background = SKY, foreground = colors.black })
            local rows = { { "share", file.share and "Stop sharing" or "Share with a code", SKY },
                { "rename", "Rename", ui.theme.muted },
                { "keep", "Save on this Pocket", ui.theme.muted },
                { "delete", "Delete", ui.theme.danger } }
            for index, row in ipairs(rows) do
                local y = 9 + index * 2
                ui.text(target, 2, y, "\149", row[3])
                ui.text(target, 4, y, row[2], row[1] == "delete" and ui.theme.danger
                    or ui.theme.ink)
                ui.text(target, width - 1, y, "\16", ui.theme.muted)
                scene:hotspot(row[1], 2, y, width - 2, 1)
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "open" then
                local saved = openFile(file)
                if saved then file = saved end
            elseif action == "share" then
                if file.share or ui.confirm(target, "Share it?", "Anybody with the code"
                    .. " can open it, but not change it.", "Share", "Back") then
                    local changed, err = ask("CLOUD_SHARE", { file_id = file.file_id,
                        share = file.share == nil })
                    if changed then
                        file = changed.file
                        if file.share then said("success", "Shared", "Code " .. file.share, 2) end
                    else said("error", "Not changed", err) end
                end
            elseif action == "rename" then
                local name = ui.input(target, "New name", { mode = "text", initial = file.name,
                    maxLength = 24, allowSpace = true })
                if name and name ~= file.name then
                    local renamed, err = ask("CLOUD_RENAME", { file_id = file.file_id,
                        name = cleanName(name) })
                    if renamed then file = renamed.file else said("error", "Not renamed", err) end
                end
            elseif action == "keep" then
                local body, err = cloud.load(file.file_id, moving("Downloading", file.name))
                local kept, keepError = body and cloud.keep(file.name, body)
                if kept then
                    said("success", "On this Pocket", kept, 1.6)
                else
                    said("error", "Not saved here", keepError or err, 2)
                end
            elseif action == "delete" then
                if ui.confirm(target, "Delete?", file.name .. " goes from FoxyCloud on"
                    .. " every device.", "Delete", "Keep") then
                    local gone, err = ask("CLOUD_DELETE", { file_id = file.file_id })
                    if gone then
                        refreshFiles()
                        said("success", "Deleted", file.name, 1)
                        return
                    end
                    said("error", "Not deleted", err)
                end
            end
        end
    end

    -- Adding files --------------------------------------------------------------------------------

    -- Drag files onto the Pocket's screen, from the computer you play on.
    local function dropPage()
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Upload", "Drop files", util.formatClock())
            drawCloud(math.floor(width / 2) + 1, 7, SKY, 4)
            ui.empty(target, 10, height - 2, "Drag files here", "From your computer onto this"
                .. " screen. FoxyCloud opens text and MIDI.")
            local scene = ui.scene(target)
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait({ files = true })
            if action == "back" or action == "__terminate" then return end
            if action == "__files" then
                local ok, files = pcall(function() return scene.dropped.getFiles() end)
                local count = 0
                for _, handle in ipairs(ok and files or {}) do
                    local name = handle.getName and handle.getName() or "file"
                    local body = handle.readAll and handle.readAll() or ""
                    pcall(handle.close)
                    if saveAs(tostring(name):match("([^/\\]+)$") or name, body or "") then
                        count = count + 1
                    end
                end
                if count > 0 then return end
            end
        end
    end

    -- Files in this Pocket's Downloads.
    local function pocketPage()
        local names, scroll = cloud.pocketFiles(), { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Upload", "From this Pocket", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = names, top = 5, bottom = height - 2, pitch = 2, state = scroll,
                draw = function(name, index, y, room)
                    ui.text(target, 2, y, "\149", SKY)
                    ui.text(target, 4, y, ui.truncate(name, room - 5), ui.theme.ink)
                    scene:hotspot("pick:" .. index, 2, y, room - 2, 1)
                end })
            if #names == 0 then
                ui.empty(target, 5, height - 2, "Nothing here", "Files you save on this Pocket"
                    .. " from FoxyCloud land in its Downloads.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            local index = tonumber(action and action:match("^pick:(%d+)$"))
            if index and names[index] then
                local body, err = cloud.readPocket(names[index])
                if body then
                    if saveAs(names[index], body) then return end
                else said("error", "Cannot read it", err) end
            end
        end
    end

    local function newNote()
        local name = ui.input(target, "Name the note", { mode = "text", maxLength = 20,
            allowSpace = true, hint = "Like shopping list" })
        if not name then return end
        name = cleanName(name)
        if not name:find("%.") then name = name .. ".txt" end
        return textPage({ name = name }, "", true)
    end

    -- A file somebody shared, by its code.
    local function openCode()
        local code = ui.input(target, "Share code", { mode = "code", maxLength = 6,
            hint = "Six letters and numbers" })
        if not code then return end
        local body, file = cloud.shared(code, moving("Opening", code))
        if not body then
            said("error", "Cannot open it", file, 2)
            return
        end
        if file.kind == "text" or file.kind == "lua" then
            textPage(file, body, false, file.owner_name)
        else
            aboutPage(file, file.owner_name)
        end
        if ui.confirm(target, "Keep a copy?", "Put " .. file.name .. " in your own"
            .. " FoxyCloud?", "Keep", "No") then
            saveAs(file.name, body)
        end
    end

    local function addFiles()
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Add", "To FoxyCloud", util.formatClock())
            local scene = ui.scene(target)
            local choices = {
                { "note", "New note", "Write it here", SKY },
                { "drop", "Drop files", "From your computer", colors.magenta },
                { "pocket", "From this Pocket", "Its Downloads", colors.lime },
                { "code", "Open a share code", "Somebody's file", GOLD },
            }
            for index, choice in ipairs(choices) do
                scene:row(choice[1], 2, 2 + index * 3, width - 2, { title = choice[2],
                    detail = choice[3], mark = choice[4], right = "\16" })
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            if action == "note" then newNote()
            elseif action == "drop" then dropPage()
            elseif action == "pocket" then pocketPage()
            elseif action == "code" then openCode() end
            refreshFiles()
            return
        end
    end

    -- The tabs -------------------------------------------------------------------------------------

    local scroll = { offset = 0 }
    local function filesPage(tabs)
        if not state.files then refreshFiles() end
        while running() do
            local width, height = target.getSize()
            local listed = state.files
            ui.clear(target)
            ui.header(target, "FoxyCloud" .. (plus() and "+" or ""), listed
                and (#listed.files .. " file" .. (#listed.files == 1 and "" or "s"))
                or "Offline", util.formatClock())
            local scene = ui.scene(target)
            if not listed then
                ui.empty(target, 5, ui.contentBottom(target) - 3, "FoxyCloud is offline",
                    "The Bank or its Vault may be down.")
                scene:button("retry", 2, ui.contentBottom(target) - 2, width - 2, 2, "Try again",
                    { background = SKY, foreground = colors.black })
            else
                scene:action("add", "+ Add", { background = SKY, foreground = colors.black })
                storageBar(5)
                local files = listed.files
                scene:list({ items = files, top = 8, bottom = ui.contentBottom(target), pitch = 3,
                    gap = 1, state = scroll, draw = function(file, index, y, room)
                        local kind = kindOf(file)
                        scene:row("file:" .. index, 2, y, room - 2, { mark = kind.color,
                            title = file.name, detail = kind.word .. ", "
                                .. util.sizeText(file.size), right = file.share and "Shared" or "",
                            rightInk = SKY })
                    end })
                if #files == 0 then
                    ui.empty(target, 8, ui.contentBottom(target), "Nothing here yet",
                        listed.servers == 0 and "No Cloud Server is running, so nothing can be"
                            .. " saved." or "Write a note, or drop a text or MIDI file here.")
                elseif listed.servers == 0 then
                    ui.text(target, 2, 7, ui.truncate("No Cloud Server is running", width - 2),
                        ui.theme.danger)
                end
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 30 })
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            if action == "retry" or action == "__tick" then refreshFiles()
            elseif action == "add" then addFiles()
            else
                local index = tonumber(action and action:match("^file:(%d+)$"))
                local file = index and listed and listed.files[index]
                if file then
                    filePage(file)
                    refreshFiles()
                end
            end
        end
    end

    -- FoxyOS 17: two tiers. Tier 1 is 25 MB, Tier 2 is 50 MB and has no daily
    -- limit on messages or calls. Moving up is now, for the difference; down
    -- is at the next charge.
    local TIER_COLORS = { GOLD, colors.magenta }
    local view = { tier = nil }

    local function tierCard(scene, tier, x, y, width, plan)
        local on = view.tier == tier.tier
        local color = TIER_COLORS[tier.tier] or GOLD
        scene:button("tier:" .. tier.tier, x, y, width, 3, "", {
            background = on and color or ui.theme.panel })
        local ink = on and colors.black or ui.theme.ink
        local back = on and color or ui.theme.panel
        ui.text(target, x + 1, y, ui.truncate(tier.short .. (plan.tier == tier.tier
            and " \7" or ""), width - 2), ink, back)
        ui.text(target, x + 1, y + 1, ui.truncate(util.sizeText(tier.bytes), width - 2), ink, back)
        ui.text(target, x + 1, y + 2, ui.truncate(util.money(tier.price, "$"), width - 2),
            ink, back)
    end

    -- What the button at the bottom does for the tier being looked at.
    local function plusChoice(plan, tier)
        if not plus() then
            return "join", "Get " .. tier.short
        elseif tier.tier == plan.tier then
            if plan.ends_day or plan.next_tier then return "join", "Keep " .. tier.short end
            return "cancel", "Cancel FoxyCloud+"
        elseif tier.tier > plan.tier then
            return "join", "Upgrade: " .. util.money(math.max(0, tier.price
                - (plan.price or 0)), "$") .. " now"
        end
        return "join", "Step down at renewal"
    end

    local function plusPage(tabs)
        refreshPlan()
        while running() do
            local width = target.getSize()
            local plan = state.plan
            ui.clear(target)
            ui.header(target, "FoxyCloud+", plan and plan.tier_name or "Get more",
                util.formatClock())
            local scene = ui.scene(target)
            local tiers = plan and plan.tiers or {}
            if not plan or #tiers == 0 then
                ui.wrappedText(target, 2, 5, "The Bank is not answering.", width - 2, 3,
                    ui.theme.muted)
            else
                view.tier = view.tier or math.max(1, plan.tier or 1)
                local tier = tiers[view.tier] or tiers[1]
                local cardWidth = math.floor((width - 3) / #tiers)
                for index, each in ipairs(tiers) do
                    tierCard(scene, each, 2 + (index - 1) * (cardWidth + 1), 5,
                        index == #tiers and width - 1 - (index - 1) * (cardWidth + 1)
                        or cardWidth, plan)
                end
                local status = plus() and (plan.ends_day and ("Ends day " .. plan.ends_day)
                    or plan.next_tier and ("Tier " .. plan.next_tier .. " from day "
                        .. tostring(plan.next_charge_day))
                    or ("Next charge day " .. tostring(plan.next_charge_day)))
                    or ("Billed every " .. tostring(plan.every_days) .. " days")
                ui.text(target, 2, 9, ui.truncate(status, width - 2), ui.theme.muted)
                local y = 11
                local bottom = ui.contentBottom(target) - 1
                for _, perk in ipairs(tier.perks or {}) do
                    if y >= bottom then break end
                    ui.text(target, 2, y, "\7", TIER_COLORS[tier.tier] or GOLD)
                    y = y + ui.wrappedText(target, 4, y, perk, width - 4, 1, ui.theme.ink)
                end
                local id, label = plusChoice(plan, tier)
                scene:button(id, 2, bottom, width - 2, 2, label, {
                    background = id == "cancel" and ui.theme.panel
                        or (TIER_COLORS[tier.tier] or GOLD),
                    foreground = id == "cancel" and ui.theme.ink or colors.black })
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait()
            if action == "home" or action == "__terminate"
                or (action or ""):match("^tab:") then
                return action
            end
            local picked = tonumber(action and action:match("^tier:(%d+)$"))
            if picked then
                view.tier = picked
            elseif action == "join" then
                local tier = plan.tiers[view.tier]
                local wasPlus, before = plus(), plan.tier
                local body
                if not wasPlus then
                    body = util.money(tier.price, "$") .. " now, then "
                        .. util.everyText(plan.every_days) .. " until you cancel."
                elseif tier.tier > before then
                    body = util.money(math.max(0, tier.price - (plan.price or 0)), "$")
                        .. " now. Your next charge day stays day "
                        .. tostring(plan.next_charge_day) .. ", at " .. util.money(tier.price, "$")
                        .. "."
                elseif tier.tier < before then
                    body = tier.short .. " from day " .. tostring(plan.next_charge_day)
                        .. ", at " .. util.money(tier.price, "$") .. ". Nothing changes until then."
                end
                local pin = (body == nil or ui.confirm(target, tier.name, body, "OK", "Not now"))
                    and ui.pin(target, "Confirm with PIN", true)
                if pin then
                    local joined, err = ask("CLOUD_PLUS_JOIN", { pin = pin, tier = tier.tier })
                    if joined then
                        state.plan = joined
                        refreshFiles()
                        api.refresh()
                        if not wasPlus or joined.tier > before then sparkle() end
                        said("success", wasPlus and joined.tier == before and "Keeping it"
                            or (joined.tier_name or "FoxyCloud+"),
                            util.sizeText(joined.quota) .. " is yours", 1.6)
                    else
                        said("error", "Not changed", err, 2)
                    end
                end
            elseif action == "cancel" then
                if ui.confirm(target, "Cancel?", "FoxyCloud+ stays until day "
                    .. tostring(plan.next_charge_day) .. ". Your files are kept.",
                    "Cancel", "Keep") then
                    local cancelled, err = ask("CLOUD_PLUS_CANCEL")
                    if cancelled then state.plan = cancelled
                    else said("error", "Not cancelled", err) end
                end
            end
        end
    end

    local function accountPage(tabs)
        refreshPlan()
        if not state.files then refreshFiles() end
        while running() do
            local width = target.getSize()
            local account = api.account() or {}
            ui.clear(target)
            ui.header(target, "Foxy Account", plus() and "FoxyCloud+" or "FoxyCloud",
                util.formatClock())
            ui.portrait(target, 2, 5, account.name or "?")
            ui.wrappedText(target, 11, 5, account.name or "-", width - 11, 2, ui.theme.ink)
            -- "FoxyCloud+" is over it already, and the two do not fit here.
            ui.text(target, 11, 7, state.plan and (tostring(state.plan.tier_name):gsub(
                "^FoxyCloud%+ ", "")) or "Free", plus() and GOLD or SKY)
            ui.text(target, 11, 8, tostring(account.account_id or "-"), ui.theme.muted)
            local scene = ui.scene(target)
            scene:row("name", 2, 10, width - 2, { title = "Change your name", right = "\16",
                detail = "What everybody sees", mark = SKY })
            scene:row("pin", 2, 13, width - 2, { title = "Change your PIN", right = "\16",
                detail = "Only you know it", mark = ui.theme.danger })
            if state.files then storageBar(16) end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait()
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
                        local ok, err = ask("FOXY_SET_ACCOUNT",
                            { name = values.name, pin = values.pin })
                        return not ok and tostring(err or "Not changed") or nil
                    end })
                if filled then
                    api.refresh()
                    said("success", "Name changed", filled.name, 1.2)
                end
            elseif action == "pin" then
                local function field(id, label)
                    return { id = id, label = label, kind = "integer", mask = true, maxLength = 4,
                        minLength = 4 }
                end
                if ui.form(target, { title = "Change your PIN", submit = "Change",
                    fields = { field("pin", "Now"), field("fresh", "New PIN"),
                        field("again", "New PIN again") },
                    check = function(values)
                        if values.again ~= values.fresh then
                            return "The two do not match", "again"
                        end
                        local ok, err = ask("FOXY_SET_ACCOUNT",
                            { pin = values.pin, new_pin = values.fresh })
                        return not ok and tostring(err or "Not changed") or nil, "pin"
                    end }) then
                    said("success", "PIN changed", "Use it from now on")
                end
            end
        end
    end

    -- The app ------------------------------------------------------------------------------------

    if not cloud then
        said("error", "FoxyCloud", "This Pocket needs the FoxyOS 17 update", 2)
        return
    end
    refreshPlan()
    intro(plus())
    local wanted = type(api.action) == "function" and api.action() or nil
    ui.runTabs({
        target = target,
        list = { { id = "files", label = "Files" }, { id = "plus", label = "Plus" },
            { id = "account", label = "Account" } },
        color = SKY,
        start = (wanted == "plus" or wanted == "account") and wanted or "files",
        pages = { files = filesPage, plus = plusPage, account = accountPage },
        running = running,
    })
end
