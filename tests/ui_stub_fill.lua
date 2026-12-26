-- Everything of lib/ui a test's hand-made ui does not have.
--
-- Most phone tests replace lib/ui with a table of their own that records
-- what is drawn. FoxyOS 19: whatever such a table leaves out is the real
-- library's, loaded for that test alone, and the real one draws through the
-- test's own functions in turn -- a list, a form's page or a tab bar comes
-- out as the texts, buttons and tap areas the test already records and
-- checks. Only what paints cells directly (big writing, rounded boxes,
-- covers) and what waits for a person is replaced here.
--
-- fill(stub, { pocket = false }) -> stub. On top of what a test's scene:wait
-- already takes, a scripted tap can be
--   "__type:<field>=<text>"  type it into a field on the page
--   "__enter:<field>"        Enter in it
--   "__wheel:<rows>"         turn the wheel, up when negative
-- and a form is answered from the test's own text boxes: a string fills the
-- next field, a table ({ id = value }) as many as it names, false cancels.
-- What a page writes with ui.big is not cells wide: seen as a text.
local function quiet(stub, real)
    local function nothing() end
    for _, name in ipairs({ "box", "disc", "avatar", "portrait", "icon", "iconFramed", "cover",
        "progress", "card", "usePalette", "restorePalette", "circleWipe", "circles", "wipe",
        "splash", "boot", "updateFrame" }) do
        if stub[name] == nil then stub[name] = nothing end
    end
    if stub.big == nil then
        stub.big = function(target, x, y, text, color)
            if #tostring(text) > 0 then stub.text(target, x, y, tostring(text), color) end
        end
    end
    stub.clear = stub.clear or nothing
    stub.fill = stub.fill or nothing
end

return function(stub, options)
    options = options or {}
    local real = dofile("real_ui.lua")
    real.usePhoneStyle(options.pocket ~= false)
    local Scene = getmetatable(real.scene({ getSize = function() return 26, 20 end })).__index
    quiet(stub, real)
    stub.mainColor = stub.mainColor or "orange"
    stub.useMainColor = stub.useMainColor or function() return "orange" end
    stub.hasMainColor = stub.hasMainColor or function() return true end
    stub.saveMainColor = stub.saveMainColor or function() return true end
    stub.setMainColor = stub.setMainColor or function() return true end
    stub.pickMainColor = stub.pickMainColor or function() return nil end
    stub.wordmark = stub.wordmark or function() return false end
    -- FoxyOS 12's update screens: drawn by the real library in its own test.
    stub.updating = stub.updating or function(_, work) return work(function() end) end
    stub.updateReady = stub.updateReady or function() return false end
    stub.typingPause = stub.typingPause or function() return 0 end
    stub.myIdVerifier = stub.myIdVerifier or function(_, ask)
        stub.verified = stub.verified or {}
        stub.verified[#stub.verified + 1] = ask(stub.myIdCode or "MY7K2M9QPA")
    end
    stub.moreMenu = stub.moreMenu or function(_, spec)
        return "tab:" .. tostring(spec and spec.active or "more")
    end
    stub.theme = stub.theme or {}
    for name, color in pairs(real.theme) do
        if stub.theme[name] == nil then stub.theme[name] = color end
    end

    -- A page that is waited on: the test's own scene, with what the real one
    -- can do besides, and fields that can be typed in.
    local function dress(scene, target)
        if getmetatable(scene) then return scene end
        scene.target = scene.target or target or { getSize = function() return 26, 20 end }
        scene.width = scene.width or (scene.target.getSize())
        scene.height = scene.height or select(2, scene.target.getSize())
        scene.buttons = scene.buttons or {}
        for _, name in ipairs({ "button", "hotspot" }) do
            local own = scene[name] or function() end
            scene[name] = function(self, id, x, y, width, height, ...)
                self.buttons[#self.buttons + 1] = { id = id, x1 = x, y1 = y,
                    x2 = x + width - 1, y2 = y + height - 1 }
                return own(self, id, x, y, width, height, ...)
            end
        end
        local own = scene.wait
        scene.wait = function(self, ...)
            local action = own(self, ...)
            if type(action) ~= "string" then return action end
            local id, text = action:match("^__type:([^=]+)=(.*)$")
            local entered = action:match("^__enter:(.+)$")
            local rows = tonumber(action:match("^__wheel:(%-?%d+)$"))
            if rows then
                assert(self:scrollBy(rows), "the wheel moved nothing on this page")
                return "__scroll"
            end
            if not id and not entered then return action end
            for _, entry in ipairs(self.fields or {}) do
                if entry.id == (id or entered) then
                    for _, other in ipairs(self.fields) do other.field.focused = other == entry end
                    if entered then return "submit:" .. entered end
                    entry.field.value, entry.field.cursor = "", 0
                    real.fieldInsert(entry.field, text)
                    assert(entry.field.value == text, "only \"" .. entry.field.value
                        .. "\" of \"" .. text .. "\" went into " .. id)
                    return "__edit"
                end
            end
            error("no field called " .. tostring(id or entered) .. " on this page", 0)
        end
        return setmetatable(scene, { __index = Scene })
    end
    if stub.scene then
        local own = stub.scene
        stub.scene = function(target, ...) return dress(own(target, ...), target) end
    end

    -- A form: its page drawn as the real one draws it, once, and answered
    -- from the queue behind the test's text boxes and PIN pads.
    stub.form = stub.form or function(target, spec)
        target = target or (term and term.current and term.current())
        local width = target and target.getSize and target.getSize() or 26
        stub.clear(target)
        stub.header(target, spec.title, spec.hint and real.truncate(spec.hint, width - 3) or nil)
        local values, by = {}, {}
        for _, field in ipairs(spec.fields) do
            assert(field.id and field.label, "a form field without an id or a label")
            assert(#field.label <= width - 2, "form label clipped: " .. field.label)
            by[field.id] = field
            if field.kind == "choice" then
                values[field.id] = field.value or (field.options[1] and field.options[1].id)
            elseif field.kind == "switch" then
                values[field.id] = field.value == true
            else
                values[field.id] = tostring(field.value or "")
            end
        end
        if os.getenv("TRACE") then
            local names = {}
            for _, field in ipairs(spec.fields) do
                names[#names + 1] = field.id .. ":" .. (field.kind or "text") .. (field.mask
                    and "*" or "") .. "=" .. tostring(values[field.id])
            end
            print("  FORM " .. tostring(spec.title) .. " (" .. table.concat(names, ", ") .. ")")
        end
        local function set(field, value)
            if field.kind == "choice" then
                local known
                for _, option in ipairs(field.options) do known = known or option.id == value end
                assert(known, tostring(value) .. " is not a choice of " .. field.label)
            elseif field.kind == "switch" then
                assert(type(value) == "boolean", field.label .. " is a switch")
            else
                -- Through a real field, so its length and its letters count.
                local typed = real.field({ maxLength = field.maxLength, mode = field.kind
                    ~= "text" and field.kind or field.mode })
                real.fieldInsert(typed, tostring(value))
                value = typed.value
            end
            values[field.id] = value
        end
        local function words(field) return field.kind ~= "choice" and field.kind ~= "switch" end
        local function visible(field) return not field.when or field.when(values) end
        -- Each thing to type, from `from` on. False when it was cancelled.
        local function fillIn(from, only)
            local index = from
            while spec.fields[index] do
                local field = spec.fields[index]
                if words(field) and visible(field) then
                    local answer
                    if field.mask then
                        answer = stub.pin(target, field.label, true)
                    else
                        answer = stub.input(target, field.label, { form = spec.title,
                            mode = field.kind or field.mode, initial = field.value,
                            maxLength = field.maxLength })
                    end
                    if answer == nil or answer == false then return false end
                    if type(answer) == "table" then
                        for id, value in pairs(answer) do
                            assert(by[id], "this form has no field " .. tostring(id))
                            set(by[id], value)
                        end
                        -- A PIN is asked for where the test keeps its PINs.
                        for at = 1, #spec.fields do
                            local other = spec.fields[at]
                            if other.mask and answer[other.id] == nil and visible(other)
                                and (not only or values[other.id] == "") then
                                local pin = stub.pin(target, other.label, true)
                                if not pin then return false end
                                set(other, pin)
                            end
                        end
                        return true
                    end
                    set(field, answer)
                    if only then return true end
                end
                index = index + 1
            end
            return true
        end
        local start = 1
        for index, field in ipairs(spec.fields) do if field.id == spec.start then start = index end end
        local anything
        for _, field in ipairs(spec.fields) do anything = anything or words(field) and visible(field) end
        if not anything then
            local answer = stub.input(target, spec.title, { form = spec.title })
            if not answer then return nil end
            for id, value in pairs(type(answer) == "table" and answer or {}) do set(by[id], value) end
        elseif not fillIn(start) then
            return nil
        end
        while true do
            local why, id, at
            for index, field in ipairs(spec.fields) do
                local least = field.optional and 0 or field.minLength or 1
                if not why and words(field) and visible(field) and #values[field.id] < least
                    and not (field.optional and values[field.id] == "") then
                    why, id = field.label .. " is needed", field.id
                end
                if field.id == id then at = index end
            end
            if not why and spec.check then why, id = spec.check(values) end
            if not why then return values end
            stub.message(target, "warning", why)
            for index, field in ipairs(spec.fields) do
                if field.id == id then at = index end
            end
            for index, field in ipairs(spec.fields) do
                if not at and words(field) and visible(field) then at = index end
            end
            if not fillIn(at, true) then return nil end
        end
    end

    for name, value in pairs(real) do
        if stub[name] == nil then stub[name] = value end
    end
    -- And back: what the library calls on itself is the test's.
    for name, value in pairs(stub) do real[name] = value end
    stub.real = real
    return stub
end
