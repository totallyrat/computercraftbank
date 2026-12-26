-- PUMPE APP: Music for Artists
-- PUMPE APP ICON: 66666666/66f66f66/6f0ff0f6/6ff00ff6/66ffff66/66666666
-- PUMPE APP ACTION: profile | Your Artist Profile | Your songs and listeners
-- PUMPE APP ACTION: upload | Upload a song | Credited, with a genre
-- PUMPE APP ACTION: songs | Your songs | Their covers and genres
--
-- Music for Artists, by Foxy, FoxyOS 18.3. Uploading moved here from the
-- Music app, and grew.
--
--   You       your Artist Profile: a name, a line about you and a cover --
--             and what it adds up to: your songs, today's listeners, plays,
--             and the radios that play you. A profile an upload made for
--             your name, nobody else's yet, becomes yours.
--   Upload    a song (DFPWM1a) from this Pocket, dropped on its screen, or
--             from FoxyCloud: its title, everybody it credits -- each gets a
--             profile if they have none -- its genre (FoxyOS 18.4: one there
--             is, or a new one) and, if you like, a cover drawn here.
--   Songs     FoxyOS 18.4: every song of yours -- the ones you uploaded and
--             the ones that credit your profile, the Music Server's too --
--             to give a cover (square now: 18.3's were wiped) or a genre.
--
-- Everybody's profiles are in the Music app now, on Search and a tap on an
-- artist's name.

return function(api)
    local ui, util, target, colors = api.ui, api.util, api.target, api.colors
    -- A Pocket still on FoxyOS 18 has none of what this draws with.
    if type(ui.form) ~= "function" then
        ui.message(target, "warning", "Update your Pocket", "This needs FoxyOS 19: Settings,"
            .. " Updates, Check now", 3)
        return
    end
    local music, cloud = api.music, api.cloud
    local PINK = colors.pink

    local function running() return api.running() end
    local function ask(action, payload) return music.ask(action, payload or {}) end
    local function said(kind, title, body, seconds)
        ui.message(target, kind, title, body or "", seconds or 1.4)
    end
    local function bottom() return ui.contentBottom(target) end

    local function counted(value, one, many)
        value = tonumber(value) or 0
        return value .. " " .. (value == 1 and one or many)
    end

    -- A cover, and four lines beside it.
    local function top(cover, lines)
        local width = target.getSize()
        ui.cover(target, 2, 5, cover)
        local right = 3 + ui.COVER_WIDTH + 1
        for index, line in ipairs(lines) do
            ui.text(target, right, 4 + index, ui.truncate(line[1], width - right), line[2]
                or ui.theme.muted)
        end
    end

    -- One profile in full: its cover beside its name and numbers, then its
    -- songs and the radios that play it.
    local function profileView(artist)
        local list = { offset = 0 }
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Your profile", artist.claimed and "As everybody sees it"
                or "From credits: nobody's yet", util.formatClock())
            local scene = ui.scene(target)
            top(artist.cover, { { artist.name, ui.theme.ink },
                { artist.listeners_today .. " today", PINK },
                { counted(artist.songs_count, "song", "songs") },
                { counted(artist.plays, "play", "plays") } })
            scene:row("edit", 2, 10, width - 2, { slim = true, title = "Name and bio", mark = PINK,
                right = "\16" })
            scene:row("cover", 2, 11, width - 2, { slim = true, title = "Draw the cover",
                mark = PINK, right = "\16" })
            local lines = {}
            local function line(text, right, ink)
                lines[#lines + 1] = { text = text, right = right, ink = ink }
            end
            for _, words in ipairs(artist.bio and artist.bio ~= "" and ui.wrap(artist.bio,
                width - 2) or {}) do line(words) end
            if #lines > 0 then line("") end
            line("Songs", nil, PINK)
            for _, song in ipairs(artist.songs or {}) do
                line(song.title, counted(song.plays + (song.radio_plays or 0), "play", "plays"))
            end
            if #(artist.songs or {}) == 0 then line("None yet", nil, ui.theme.muted) end
            line("")
            line("On the radio", nil, PINK)
            for _, radio in ipairs(artist.radios or {}) do
                line(radio.name, radio.frequency and string.format("%d.%d",
                    math.floor(radio.frequency / 10), radio.frequency % 10))
            end
            if #(artist.radios or {}) == 0 then line("Not yet", nil, ui.theme.muted) end
            scene:list({ items = lines, top = 13, bottom = height - 1, pitch = 1, state = list,
                draw = function(item, _, y, room)
                    local right = item.right or ""
                    ui.text(target, 2, y, ui.truncate(item.text, room - 3 - #right),
                        item.ink or ui.theme.ink)
                    ui.text(target, room - #right, y, right, ui.theme.muted)
                end })
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return action end
            if action == "edit" or action == "cover" then return action end
        end
    end

    -- Making your profile, or changing it.
    local function editProfile(artist, part)
        local payload = {}
        if not artist or part == "edit" then
            payload = ui.form(target, { title = artist and "Name and bio" or "Your profile",
                hint = "The name on your songs", submit = artist and "Save" or "Next",
                fields = {
                    { id = "name", label = "Artist name", value = artist and artist.name,
                        maxLength = 20, minLength = 2, mode = "text" },
                    { id = "bio", label = "About you", value = artist and artist.bio,
                        maxLength = 120, mode = "text", lines = 4, optional = true },
                } })
            if not payload then return nil end
            payload.bio = payload.bio or ""
        end
        if not artist or part == "cover" then
            payload.cover = ui.iconCreator(target, artist and artist.cover,
                payload.name or artist.name, "cover")
            if not payload.cover and part == "cover" then return nil end
        end
        local saved, err = ask("MUSIC_ARTIST_SAVE", payload)
        if not saved then
            said("error", "Not saved", err, 2)
            return nil
        end
        said("success", saved.artist.name, "Your Artist Profile", 1)
        return saved.artist
    end

    -- You -----------------------------------------------------------------------------------------

    local function profilePage(tabs)
        while running() do
            local mine, err = ask("MUSIC_MY_ARTIST")
            local width = target.getSize()
            ui.clear(target)
            ui.header(target, "Music for Artists", "Your profile", util.formatClock())
            local scene = ui.scene(target)
            if not mine then
                ui.empty(target, 5, bottom(), "Offline", tostring(err
                    or "The Music Server is not running"))
            elseif not mine.artist then
                ui.empty(target, 4, bottom() - 3, "No artist profile yet", "A name, a line about"
                    .. " you and a cover. Songs that already credit your name come with it.")
                scene:button("create", 2, bottom() - 1, width - 2, 2, "Create your profile",
                    { background = PINK, foreground = colors.black })
            else
                local artist = mine.artist
                top(artist.cover, { { artist.name, ui.theme.ink },
                    { counted(artist.songs_count, "song", "songs") },
                    { counted(artist.plays, "play", "plays") },
                    { counted(#artist.radios, "radio", "radios") } })
                local listeners = tostring(artist.listeners_today)
                ui.big(target, 2, 11, listeners, PINK)
                local x = 3 + ui.bigWidth(listeners)
                ui.text(target, x, 11, artist.listeners_today == 1 and "listener" or "listeners",
                    ui.theme.ink)
                ui.text(target, x, 12, "today", ui.theme.muted)
                scene:button("open", 2, bottom() - 1, width - 2, 2, "Open your profile",
                    { background = PINK, foreground = colors.black })
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ tickRate = 10 })
            if action == "home" or action == "__terminate" or (action or ""):match("^tab:") then
                return action
            end
            if action == "create" then
                editProfile(nil)
            elseif action == "open" and mine and mine.artist then
                local artist = mine.artist
                while running() do
                    local next = profileView(artist)
                    if next ~= "edit" and next ~= "cover" then break end
                    artist = editProfile(artist, next) or artist
                end
            end
        end
    end

    -- Uploading -----------------------------------------------------------------------------------

    local function isSong(name) return tostring(name or ""):lower():match("%.dfpwm$") ~= nil end

    local function titleFrom(name)
        local base = tostring(name or ""):match("([^/\\]+)$") or ""
        return util.trim((base:gsub("%.[Dd][Ff][Pp][Ww][Mm]$", ""):gsub("_+", " "))):sub(1, 28)
    end

    -- FoxyOS 18.4: a genre there is, or a new one. Returns its name, or nil.
    local function chooseGenre(current)
        local listed = ask("MUSIC_GENRES")
        local genres, list = listed and listed.genres or {}, { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Genre", current and ("Now " .. current) or "Every song has one",
                util.formatClock())
            local scene = ui.scene(target)
            scene:action("new", "+ New", { background = PINK, foreground = colors.black })
            scene:list({ items = genres, top = 5, bottom = height - 1, pitch = 2, gap = 1,
                state = list, draw = function(genre, _, y, room)
                    scene:row("genre:" .. genre.name, 2, y, room - 2, { slim = true,
                        title = genre.name, mark = genre.name == current and PINK
                            or ui.avatarColor(genre.name),
                        ink = genre.name == current and PINK or nil,
                        right = counted(genre.songs, "song", "songs") })
                end })
            if #genres == 0 then
                ui.empty(target, 5, height - 1, "No genres yet", "Make the first one.")
            end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return nil end
            if action == "new" then
                local typed = ui.input(target, "New genre", { placeholder = "Lo-fi, Sea Shanty...",
                    maxLength = 16, minLength = 2, allowSpace = true, mode = "text" })
                if typed and #util.trim(typed) >= 2 then return util.trim(typed) end
            end
            local picked = action and action:match("^genre:(.+)$")
            if picked then return picked end
        end
    end

    local function upload(name, body)
        local mine = ask("MUSIC_MY_ARTIST")
        local song = ui.form(target, { title = "Your song", hint = tostring(name), submit = "Next",
            fields = {
                { id = "title", label = "Title", value = titleFrom(name), maxLength = 28,
                    mode = "text" },
                { id = "artist", label = "Artists, a profile each", maxLength = 40, mode = "text",
                    value = mine and mine.artist and mine.artist.name,
                    placeholder = "Ana, Kit & Noa" },
            } })
        if not song then return end
        local title, artist = song.title, song.artist
        local genre = chooseGenre(nil)
        if not genre then return end
        local cover
        if ui.confirm(target, "A cover?", "Draw one now, or later from Songs.", "Draw it",
            "Later") then
            cover = ui.iconCreator(target, nil, title, "cover")
        end
        local began, err = ask("MUSIC_UPLOAD_BEGIN", { title = title, artist = artist,
            size = #body, cover = cover, genre = genre })
        if not began then
            said("error", "Not uploaded", err, 2)
            return
        end
        local width = target.getSize()
        ui.clear(target)
        ui.header(target, "Uploading", ui.truncate(title, width - 3), util.formatClock())
        local ok, putError = music.upload(began.plan, body, function(done, total)
            local share = tostring(math.floor(done / math.max(1, total) * 100)) .. "%"
            ui.fill(target, 1, 7, width, 3, ui.theme.background)
            ui.centerBig(target, 7, share, PINK, ui.theme.background)
            ui.progress(target, 2, 11, width - 2, done, total, PINK, ui.theme.panel)
        end)
        if not ok then
            said("error", "Not uploaded", putError, 2)
            return
        end
        local done, doneError = ask("MUSIC_UPLOAD_DONE", { upload_id = began.upload_id })
        if done then
            said("success", "In the Music Library", done.track.title .. ", by " .. done.track.artist,
                1.8)
        else
            said("error", "Not uploaded", doneError, 2)
        end
    end

    local function pick(title, names, empty)
        local list = { offset = 0 }
        while running() do
            local _, height = target.getSize()
            ui.clear(target)
            ui.header(target, title, counted(#names, "song", "songs"), util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = names, top = 5, bottom = height - 1, pitch = 2, gap = 1,
                state = list, draw = function(name, index, y, room)
                    scene:row("pick:" .. index, 2, y, room - 2, { slim = true, title = name,
                        mark = PINK, right = "\16" })
                end })
            if #names == 0 then ui.empty(target, 5, height - 1, "No songs", empty) end
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return nil end
            local index = tonumber(action and action:match("^pick:(%d+)$"))
            if index then return index end
        end
    end

    local function fromPocket()
        local names = {}
        for _, name in ipairs(cloud and cloud.pocketFiles() or {}) do
            if isSong(name) then names[#names + 1] = name end
        end
        local index = pick("From this Pocket", names, "No .dfpwm songs here.")
        if not index then return end
        local body, err = cloud.readPocket(names[index])
        if body then upload(names[index], body) else said("error", "Cannot read it", err) end
    end

    local function fromCloud()
        local listed, err = api.request("CLOUD_FILES", {}, true)
        if not listed then
            said("error", "FoxyCloud", err, 2)
            return
        end
        local songs, names = {}, {}
        for _, file in ipairs(listed.files or {}) do
            if file.kind == "audio" or isSong(file.name) then
                songs[#songs + 1] = file
                names[#names + 1] = file.name
            end
        end
        local index = pick("From FoxyCloud", names, "No .dfpwm songs in your FoxyCloud.")
        if not index then return end
        local body, loadError = cloud.load(songs[index].file_id)
        if body then upload(songs[index].name, body) else said("error", "Cannot open it", loadError) end
    end

    local function uploadPage(tabs)
        local me
        while running() do
            local width = target.getSize()
            me = me or ask("MUSIC_ME")
            ui.clear(target)
            ui.header(target, "Upload a song", "A .dfpwm file", util.formatClock())
            local scene = ui.scene(target)
            scene:row("pocket", 2, 5, width - 2, { title = "From this Pocket",
                detail = "A song saved on it", mark = PINK, right = "\16" })
            scene:row("cloud", 2, 8, width - 2, { title = "From FoxyCloud",
                detail = "A song you keep there", mark = colors.lightBlue, right = "\16" })
            ui.wrappedText(target, 2, 11, "Or drop the file from your real computer onto this"
                .. " screen.", width - 2, 3, ui.theme.muted)
            if me and me.uploads_limit then
                ui.text(target, 2, bottom() - 1, me.uploads .. " of " .. me.uploads_limit
                    .. " today", ui.theme.ink)
                ui.text(target, 2, bottom(), ui.truncate("No limit: FoxyMusic+", width - 2),
                    ui.theme.muted)
            elseif me then
                ui.text(target, 2, bottom(), "Upload all you like", ui.theme.muted)
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait({ files = true })
            if action == "home" or action == "__terminate" or (action or ""):match("^tab:") then
                return action
            end
            if action == "pocket" then fromPocket() me = nil
            elseif action == "cloud" then fromCloud() me = nil
            elseif action == "__files" then
                local ok, files = pcall(function() return scene.dropped.getFiles() end)
                for _, handle in ipairs(ok and files or {}) do
                    local name = handle.getName and handle.getName() or "song.dfpwm"
                    local body = handle.readAll and handle.readAll() or ""
                    pcall(handle.close)
                    if isSong(name) then upload(name, body)
                    else said("error", "Not a song", "Songs are .dfpwm files") end
                end
                me = nil
            end
        end
    end

    -- Songs, FoxyOS 18.4 ------------------------------------------------------------------------
    -- Everything you uploaded and everything that credits you, to give a
    -- cover or a genre.

    local function songsOf(mine)
        local list, seen = {}, {}
        for _, track in ipairs(mine and mine.artist and mine.artist.songs or {}) do
            seen[track.track_id] = true
            list[#list + 1] = track
        end
        for _, track in ipairs(mine and mine.uploads or {}) do
            if not seen[track.track_id] then list[#list + 1] = track end
        end
        return list
    end

    local function editSong(track)
        while running() do
            local width, height = target.getSize()
            ui.clear(target)
            ui.header(target, "Your song", nil, util.formatClock())
            local scene = ui.scene(target)
            top(track.cover, { { track.title, ui.theme.ink }, { track.artist },
                { track.genre or "No genre", track.genre and PINK or ui.theme.warning },
                { counted(track.plays, "play", "plays") } })
            scene:row("cover", 2, 11, width - 2, { title = track.cover and "Draw a new cover"
                or "Draw its cover", detail = track.cover and "It has one" or "None yet",
                mark = PINK, right = "\16" })
            scene:row("genre", 2, 14, width - 2, { title = "Genre", detail = track.genre
                or "None yet", mark = PINK, right = "\16" })
            scene:button("back", 1, height, 8, 1, "< Back", { background = ui.theme.background })
            local action = scene:wait()
            if action == "back" or action == "__terminate" then return end
            local payload = { track_id = track.track_id }
            if action == "cover" then
                payload.cover = ui.iconCreator(target, track.cover, track.title, "cover")
            elseif action == "genre" then
                payload.genre = chooseGenre(track.genre)
            end
            if payload.cover or payload.genre then
                local edited, err = ask("MUSIC_TRACK_EDIT", payload)
                if edited then
                    track = edited.track
                    said("success", payload.cover and "New cover" or "Genre: " .. track.genre,
                        track.title, 1)
                else
                    said("error", "Not changed", err, 2)
                end
            end
        end
    end

    local function songsPage(tabs)
        local state = { offset = 0 }
        while running() do
            local mine, err = ask("MUSIC_MY_ARTIST")
            local list = songsOf(mine)
            ui.clear(target)
            ui.header(target, "Your songs", mine and counted(#list, "song", "songs")
                or "Not answering", util.formatClock())
            local scene = ui.scene(target)
            scene:list({ items = list, top = 5, bottom = bottom(), pitch = 3, gap = 1,
                state = state, draw = function(track, _, y, room)
                    local missing = not track.cover and "No cover" or not track.genre and "No genre"
                    scene:row("song:" .. track.track_id, 2, y, room - 2, { title = track.title,
                        detail = track.artist, mark = missing and ui.theme.warning or PINK,
                        right = missing or counted(track.plays, "play", "plays"),
                        rightInk = missing and ui.theme.warning or nil })
                end })
            if not mine then
                ui.empty(target, 5, bottom(), "Offline", tostring(err
                    or "The Music Server is not running"))
            elseif #list == 0 then
                ui.empty(target, 5, bottom(), "No songs yet", "Upload one. Songs that credit your"
                    .. " profile land here too.")
            end
            ui.tabBar(scene, target, tabs.list, tabs.active, tabs.color)
            local action = scene:wait()
            if action == "home" or action == "__terminate" or (action or ""):match("^tab:") then
                return action
            end
            local id = action and action:match("^song:(.+)$")
            for _, track in ipairs(list) do
                if track.track_id == id then editSong(track) end
            end
        end
    end

    if not music then
        said("error", "Music for Artists", "This Pocket needs the FoxyOS 18.4 update", 2)
        return
    end
    local wanted = type(api.action) == "function" and api.action() or nil
    ui.runTabs({
        target = target,
        list = { { id = "profile", label = "You" }, { id = "upload", label = "Upload" },
            { id = "songs", label = "Songs" } },
        color = PINK,
        start = (wanted == "upload" or wanted == "songs") and wanted or "profile",
        pages = { profile = profilePage, upload = uploadPage, songs = songsPage },
        running = running,
    })
end
