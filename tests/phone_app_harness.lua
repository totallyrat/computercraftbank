-- A PUMPE app, run the way the phone runs it, against a real Bank.
--
-- The app gets the same api table the phone hands every installed app, with
-- its Bank calls going to the real Core as whoever is holding the phone.
-- The screen is a stub that bounds checks every draw, runs the real tab bar,
-- and only lets a scripted tap land on something that is actually there.
--
-- A script is four queues -- actions (taps), inputs (text boxes), pins and
-- confirms. An entry can be a function, which runs at that moment (another
-- player doing something, say) and returns the answer.

local phone = {}

local realUi = dofile("../lib/ui.lua")

local function wrap(value, width)
    value, width = tostring(value or ""), math.max(1, width)
    local lines = {}
    for line in (value .. "\n"):gmatch("(.-)\n") do
        while #line > width do
            lines[#lines + 1] = line:sub(1, width)
            line = line:sub(width + 1)
        end
        lines[#lines + 1] = line
    end
    return lines
end

function phone.script()
    -- `more` is what the More page is answered with (12.0): a tap on More
    -- takes the next entry, "tab:<id>" or an extra's id.
    -- `covers` (18.3) answers the Cover Creator: a cover, or nil for Cancel.
    return { actions = {}, inputs = {}, pins = {}, confirms = {}, more = {}, covers = {} }
end

function phone.push(queue, ...)
    for _, entry in ipairs({ ... }) do queue[#queue + 1] = entry end
end

-- options: bank, who (a harness account), file, script, wanted (an app
-- action), width, height, kept (the app's saved table), position, app_id.
function phone.run(options)
    local bank, who, script = options.bank, options.who, options.script
    local WIDTH, HEIGHT = options.width or 26, options.height or 20
    local util = require("lib.util")
    local seen = { frames = {}, messages = {}, inputs = {}, requests = {} }
    local frame = {}
    local surface = { getSize = function() return WIDTH, HEIGHT end }
    local function take(queue, what)
        local entry = table.remove(queue, 1)
        assert(entry ~= nil, "the app asked for an unexpected " .. what)
        if type(entry) == "function" then entry = entry(seen) end
        return entry
    end
    local function box(label, x, y, width, height)
        assert(x >= 1 and y >= 1, label .. " starts outside the screen")
        assert(x + width - 1 <= WIDTH, label .. " is wider than the screen")
        assert(y + height - 1 <= HEIGHT, label .. " is below the screen")
    end
    local function draw(value) frame[#frame + 1] = tostring(value) end

    local ui = { theme = realUi.theme, wrap = realUi.wrap }
    -- 12.0: the bar paints its labels rather than putting them on buttons,
    -- so the tabs it shows -- and More, past four -- are written into the
    -- frame here.
    function ui.tabBar(scene, target, tabs, active, ...)
        local more = #tabs > realUi.TAB_COUNT
        for index, tab in ipairs(tabs) do
            if not more or index < realUi.TAB_COUNT then draw(tab.label) end
        end
        if more then draw("More") end
        return realUi.tabBar(scene, target, tabs, active, ...)
    end
    realUi.usePhoneStyle(true)
    function ui.clear()
        frame = {}
        seen.frames[#seen.frames + 1] = frame
    end
    function ui.fill(_, x, y, width, height) box("fill", x, y, width, height) end
    function ui.card(_, x, y, width, height) box("card", x, y, width, height) end
    -- FoxyOS 17: FoxyCloud's upload and download bars.
    function ui.progress(_, x, y, width) box("progress", x, y, width, 1) end
    -- FoxyOS 18.3: covers, bounds-checked, and the Cover Creator, scripted.
    ui.COVER_WIDTH, ui.COVER_HEIGHT = realUi.COVER_WIDTH, realUi.COVER_HEIGHT
    function ui.cover(_, x, y, cover)
        box("cover", x, y, ui.COVER_WIDTH, ui.COVER_HEIGHT)
        draw(cover and "cover" or "no cover")
    end
    function ui.iconCreator(_, icon, title, kind)
        draw("creator:" .. tostring(kind) .. ":" .. tostring(title))
        local entry = take(script.covers, "Cover Creator: " .. tostring(title))
        if entry == false then return nil end
        return entry
    end
    function ui.truncate(value, maximum)
        return realUi.truncate(value, maximum)
    end
    function ui.header(_, title, subtitle)
        assert(#tostring(title) <= WIDTH - 3, "title clipped: " .. tostring(title))
        assert(#tostring(subtitle or "") <= WIDTH - 3,
            "subtitle clipped: " .. tostring(subtitle))
        draw(title)
        draw(subtitle or "")
    end
    function ui.text(_, x, y, value)
        box("text " .. tostring(value), x, y, math.max(1, #tostring(value)), 1)
        draw(value)
    end
    function ui.center(_, y, value)
        assert(y >= 1 and y <= HEIGHT and #tostring(value) <= WIDTH,
            "centred text off the screen: " .. tostring(value))
        draw(value)
    end
    function ui.wrappedText(_, x, y, value, width, lines)
        box("wrapped text", x, y, width, math.min(#realUi.wrap(value, width), lines or 1))
        draw(value)
        -- As lib/ui: how many lines it took.
        return math.min(#realUi.wrap(value, width), math.max(1, lines or 1))
    end
    function ui.message(_, kind, title, body)
        seen.messages[#seen.messages + 1] = { kind = kind, title = title,
            body = body }
    end
    function ui.input(_, title, spec)
        draw("input:" .. title)
        seen.inputs[#seen.inputs + 1] = { title = title,
            mode = spec and spec.mode, initial = spec and spec.initial,
            suggest = spec and spec.suggest }
        -- { text = , picked = } is a tap on one of the box's suggestions.
        if os.getenv("TRACE") then print("> TYPE " .. title .. ": " .. tostring(script.inputs[1])) end
        local entry = take(script.inputs, "text box: " .. title)
        if type(entry) == "table" and not (spec and spec.form) then return entry.text, entry.picked end
        return entry
    end
    ui.inkOn, ui.searchEntries = realUi.inkOn, realUi.searchEntries
    -- Keeping the phone awake, counted.
    function ui.noteActivity() seen.awake = (seen.awake or 0) + 1 end
    ui.MAIN_COLORS, ui.mainColor = realUi.MAIN_COLORS, "orange"
    function ui.contentBottom() return HEIGHT - 2 end
    -- FoxyOS 19: big writing, seen as the words it says.
    function ui.big(_, x, y, value, _, scale)
        box("big " .. tostring(value), x, y, realUi.bigWidth(value, scale), 2 * (scale or 1))
        draw(value)
    end
    function ui.box(_, x, y, width, height) box("box", x, y, width, height) end
    function ui.avatar(_, x, y) box("avatar", x, y, 3, 2) end
    function ui.resolveTab(_, action, spec)
        if action ~= "tab:more" then return action end
        draw("more:" .. tostring(spec and spec.title))
        seen.more = seen.more or {}
        seen.more[#seen.more + 1] = spec
        return take(script.more, "More page")
    end
    ui.moreMenu = function(target, spec) return ui.resolveTab(target, "tab:more", spec) end
    function ui.pin(_, title)
        draw("pin:" .. title)
        return take(script.pins, "PIN pad: " .. title)
    end
    function ui.confirm(_, title, body, yes, no)
        draw("confirm:" .. title .. " " .. tostring(body))
        local buttonWidth = math.max(8, math.floor((WIDTH - 6) / 2))
        assert(#(yes or "YES") <= buttonWidth - 2
            and #(no or "NO") <= buttonWidth - 2, "confirm label clipped")
        return take(script.confirms, "confirmation: " .. title)
    end
    function ui.scene()
        local scene, tappable = {}, {}
        -- As a real scene carries them: some screens lay out from these.
        scene.width, scene.height, scene.target = WIDTH, HEIGHT, surface
        function scene:button(id, x, y, width, height, label, spec)
            box("button " .. tostring(label), x, y, width, height)
            -- "< Back" on the last row is the mark beside the title.
            assert(#wrap(label, math.max(1, width - 2)) <= height
                or y == HEIGHT and tostring(label):sub(1, 2) == "< ",
                "button label clipped: " .. tostring(label))
            draw(label)
            if not (spec and spec.disabled) then tappable[id] = true end
        end
        function scene:hotspot(id, x, y, width, height)
            box("hotspot " .. tostring(id), x, y, width, height)
            tappable[id] = true
        end
        function scene:wait(spec)
            if os.getenv("TRACE") then
                local ids = {}
                for id in pairs(tappable) do ids[#ids + 1] = tostring(id) end
                table.sort(ids)
                local shown = {}
                for _, value in ipairs(frame) do
                    if value ~= "" and value ~= "\149" then shown[#shown + 1] = value end
                end
                print("  [" .. table.concat(shown, " | ") .. "]\n  {" .. table.concat(ids, " ")
                    .. "}\n> " .. tostring(script.actions[1]))
            end
            local action = take(script.actions, "tap")
            -- FoxyOS 17: { drop = { files } } drops files onto the screen,
            -- each { name = , body = }, the way ComputerCraft hands them over.
            if type(action) == "table" and action.drop then
                assert(spec and spec.files, "files dropped on a screen that does not take them")
                local handles = {}
                for index, file in ipairs(action.drop) do
                    handles[index] = { getName = function() return file.name end,
                        readAll = function() return file.body end, close = function() end }
                end
                self.dropped = { getFiles = function() return handles end }
                return "__files"
            end
            assert(action ~= "__tick" or (spec and spec.tickRate),
                "a tick reached a screen that never asked to refresh")
            assert(action:sub(1, 2) == "__" or tappable[action],
                "tapped " .. action .. ", which is not on the screen: " .. table.concat(frame, " | "))
            return action
        end
        return scene
    end

    -- FoxyOS 13: anything drawn somewhere other than the phone's screen --
    -- a till's customer screen -- is drawn there by the real lib/ui.
    for _, name in ipairs({ "clear", "fill", "card", "text", "center",
        "wrappedText", "header" }) do
        local stub = ui[name]
        ui[name] = function(where, ...)
            if where ~= nil and where ~= surface then
                return realUi[name](where, ...)
            end
            return stub(where, ...)
        end
    end

    local appId = options.app_id or "TESTAPP"
    options.kept = options.kept or {}
    local api = {
        ui = ui, util = util, target = surface, colors = colors,
        money = function(value) return util.money(value, "$") end,
        request = function(action, payload)
            seen.requests[#seen.requests + 1] = action
            local scoped = {}
            for key, value in pairs(payload or {}) do scoped[key] = value end
            scoped.app_id, scoped.session_token = appId, who.token
            local ok, result = pcall(bank.request, action, scoped)
            if ok then return result end
            if type(result) == "table" and result.pumpe then
                return nil, result.message, result.code
            end
            error(result, 0)
        end,
        account = function() return bank.state.accounts[who.id] end,
        refresh = function() end,
        running = function() return true end,
        position = function() return options.position end,
        save = function(value) options.kept.value = util.copy(value) return true end,
        load = function() return util.copy(options.kept.value or {}) end,
        action = function() return options.wanted end,
        -- The phone's web browser, when the test wants to see where it went.
        browse = options.browse,
        -- A bank app's own 3rd Party Bank Server, when the test has one.
        bank = options.bank_app,
        banks = function() return {} end,
        -- FoxyOS 13: customer screens beside a standing computer.
        screens = options.screens and function() return options.screens end or nil,
        -- The owner's PIN, when the test answers it.
        pin = options.pin,
        -- FoxyLogin, when the test signs in.
        login = options.login,
        app_id = appId,
    }
    -- FoxyOS 16: anything else the phone hands this app (notifications,
    -- calls, VerCode), as the test provides it. `api` is passed in so they
    -- can make requests the way the app does.
    for name, make in pairs(options.api or {}) do api[name] = make(api, ui, surface) end
    dofile("ui_stub_fill.lua")(ui)
    assert(loadfile(options.file))()(api)
    for name, queue in pairs(script) do
        assert(#queue == 0, #queue .. " scripted " .. name .. " never used")
    end
    return seen
end

-- Helpers for reading what was drawn and said.
function phone.has(frame, wanted)
    for _, value in ipairs(frame or {}) do
        if tostring(value):find(wanted, 1, true) then return true end
    end
    -- Words wrapped onto more than one row, a row at a time.
    return table.concat(frame or {}, " "):find(wanted, 1, true) ~= nil
end

function phone.last(seen) return seen.frames[#seen.frames] end

function phone.said(seen, title)
    for _, message in ipairs(seen.messages) do
        if message.title == title then return message end
    end
    return nil
end

return phone
